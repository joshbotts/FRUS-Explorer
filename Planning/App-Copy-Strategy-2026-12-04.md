# App copy: straightforward, conversational and clear, on screen and in every export

**Status: PROPOSED, 2026-12-04; D2 and D6 taken on 2026-12-05; Appendix A adopted as the voice
guide on 2026-12-07; D1 and D3 taken on 2026-12-07.** Written on your word ("Yes, write it up"). Base: `v2` at `cddb606e`.
Nothing in the app changes because of this document.
The plan of record from 2026-12-05, now `Completed/Plan-Of-Record-2026-12-05.md`, took its rows, and
Copy-1 to Copy-6m have merged. What is left, Copy-6 beyond the main paths and Copy-7, waits past 1.1.1
(`Plan-Of-Record-2026-12-12.md` §6). You can fold some or all of it into 1.1.1 if that version's
re-index is finished before the Office's next release (its decision 859). As the earlier plan took them:
- Copy-1 and the voice trial, Copy-2a, are early rows (its decision 501).
- If the trial shows the rules work, Copy-2 to Copy-5 and Copy-6's main paths go into 1.1 (503).
  You said they do, as improvements, on 2026-12-06 (answer 270, decision 577).
- D2 is all six of Appendix A's choices (502); D1 and D3 to D5 wait for the trial (509).

§6 records each answer. D2 and Appendix A are a work in progress (answer 270, decision 577): a
copy row applies them as they stand, and each amendment is your word. Copy-2 wrote the guide
from Appendix A as the trial amended it: `.claude/rules/copy.md`, on 2026-12-07 (the plan's
decisions 588 to 590), which holds the rules' text from then on.

**What you asked.** You want the app's user-facing text, export text included, to read
"straight-forward and conversational" and clear. Your EditableContent passes have been the way to
get there, and you named three things that make them hard:

1. keeping up with EditableContent as the app's text grows;
2. picturing where each block actually appears in the app;
3. seeing when several strings are joined into one paragraph, so that you can trim what they say
   together. Your example was the captions of the three series-map exports.

You asked for planning and strategy, not revisions. You then asked that the voice guide also draw
on your own writing: your first draft of the Research Guide in June, your EditableContent passes
since, and your revisions of the website on 6 November. Appendix A is that draft guide.

**How this was made.** Read-only, on `v2` at `cddb606e`. The figures come from `git grep` and the
four scripts in `Planning/app-copy-strategy/`; §8 gives each command.

---

## 1. In brief

- **All three difficulties have one cause.** EditableContent shows templates, one block at a time.
  Readers see finished text with real numbers, often joined from several strings. Four kinds of
  problem show only in the finished text:
  - one fact stated by two strings;
  - a count printed without its comma;
  - a fragment that reads right only beside its neighbour;
  - one string's grammar leaning on another's.
- **Two of the problems are rules in code, not drift.** Every analytics plate prints the CSV's
  whole method block, because `AnalyticsProvenance.plateCaveats` is `nil` ("print them all") and no
  export sets it. And a count formatted with `%lld` never gets its comma.
- **There is more text than one person can line-edit after the fact.** The app has 6,566 string
  keys, against 5,402 on 1 October. 571 were added in the 13 days between 1.0 and your 12-03 pass.
- **Sessions write in the voice they read all day**: CLAUDE.md and the code's comments. "Cite it
  as the app's output, not the record's" ships in the method statement of every export whose
  figure the app computed with a model or its word lists.
- **So the strategy moves your effort to two places.** Upstream, a short voice guide that every
  session writing copy loads. And downstream, *proofs*: generated files that show the finished
  text with real values, for you to review instead of blocks.
- **Your own edits make a clear voice guide.** Across 318 of your before→after pairs you:
  - write to "you" more;
  - say who did what (the editors, the app, an AI model);
  - replace pronouns and jargon with the names of things;
  - dropped every "given" (11 → 0);
  - keep full explanatory sentences of about 18 words.

  #794's sweep went the other way on length. It cut its strings' sentences to 12.6 words on average
  and took out nearly every semicolon, which your own edits keep.
- **Six decisions are yours (§6).** The first two, what a plate carries and the voice, shape
  everything else. One row, Copy-1, needs no decision and can start whenever you want.

---

## 2. What was found

### 2.1 How much text there is

| Date | Commit | Distinct string keys | EditableContent blocks |
|---|---|---:|---:|
| 2026-06-01 | `ea1d0a18` | 1,198 | — |
| 2026-08-01 | `1cb65b69` | 3,608 | 139 |
| 2026-09-01 | `f93f84bd` | 4,931 | 549 |
| 2026-10-01 | `dc17d945` | 5,402 | 1,252 |
| 2026-11-01 | `36195234` | 5,662 | 1,491 |
| 2026-11-20 | `1.0-release` | 5,990 | 1,797 |
| 2026-12-03 | `744e8ac7` | 6,561 | 2,281 |
| 2026-12-04 | `cddb606e` | 6,566 | 2,284 |

- The app's 7,739 `defaultValue` literals hold about 56,000 words. 179 of them run to 40 words or
  more.
- **Pace:** 1,164 keys in the 64 days since 1 October, or 18 a day. In the 13 days from 1.0 to
  your 12-03 pass, 571, or 44 a day.
- Your 12-03 review file held 527 blocks, 491 of them new. The chronology plate's "Dating:"
  sentence was block 132 of the 527.

### 2.2 The three plates, traced to the code

Each plate's text comes from `AnalyticsProvenance.plateLines(for:)`
(`FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift:363`): the caption lines, then the
caveats, then the credit and a pointer to the data. What each plate's builder puts in:

**The series' cross-references** (`SeriesMapsExport.graphProvenance`,
`FRUSCoreKit/Semantic/SeriesMapsExport.swift:336`):
- **The footnote count is stated twice.** The summary sentence says it
  (`seriesMaps.graph.summary.whole`, :205: "…; %3$@ of the links stand in footnotes."). Then the
  footnotes sentence you edited on 12-03 says it again (`seriesMaps.graph.export.footnotes`, :351).
  It is still doubled on `v2`.
- The layout sentence used to wrap the app's words around a note the generator writes for its own
  maintainers. L93 fixed that (`seriesMaps.graph.export.layout.v2`, :360).
- The labels sentences (:405–420) name each document "using its short form volume and id".
- The files sentence prints a corpus commit and the map's layout identity: "Files: generated %1$@
  from corpus %2$@, in the row order of the semantic map %3$@." (`seriesMaps.export.artifact`,
  :491).

**The series' chronology** (`SeriesMapsExport.chronologyProvenance`, :278):
- **The "Dating:" sentence names a TEI attribute.** It reads "…read from its
  frus:doc-dateTime-min and -max by the app's own rule for a day…"
  (`seriesMaps.chronology.export.dating`, :300).
- **It also repeats the summary.** The summary sentences (:147–150) already say each document is
  placed on the day it is dated.

**The semantic map** (`SemanticMapExport.provenance`, `FRUSCoreKit/Semantic/SemanticMapExport.swift:145`):
- **The "Corpus:" paragraph is four strings from two files, joined with spaces**
  (`corpusStatement`, :182):
  - `caveat.corpus.whole` (:187);
  - `caveat.corpus.reach` (:194);
  - `caveat.scoped` (:200);
  - the screen's own scope sentence (`scopeExportSentence`,
    `FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift:3361`).

  Two of them state the scope's size. In your screenshot of 2026-12-04 the size appears once
  without a comma ("2211", from `caveat.scoped`'s `%lld`) and once with one ("2,211").
- **Counts without commas.** `caveat.corpus.whole`, `caveat.unclustered` and `caveat.frame.span`
  are already listed as known debt in the count scan's shrink-only baseline
  (`FRUSExplorerTests/CodingStandardsAuditTests+CopyScans.swift:961–963`). `caveat.scoped`
  ("covers %1$lld of those documents") is not listed, because the scan looks for a noun right after
  the number.
- **"No axis, no scale and no origin" is said twice**, by `caveat.layout` (:215) and by
  `caveat.frame` (:275).
- **Some lines are for maintainers, not readers of a picture:**
  - "Method: %1$@ from %2$lld dimensions (neighbors %3$lld), clustered with %4$@." (:226);
  - "Artifact: generated %1$@, provenance %2$@." with the artifact's digest (:231);
  - "Frame: rendered at %1$lld × %2$lld points, centered on grid (%3$lld, %4$lld)…" (:275).

### 2.3 Why EditableContent cannot show these

- **A block is a template**: `%lld` and `%@` where the numbers go, one key at a time, in the
  order of its area file. The joining happens in code, and no file shows its result.
- **The tests check keys, not text.** `EditableContentKeyTests` checks that each block's key exists
  and that its `lines:` range still holds the key's literal. It never compares a block's text with
  the code's.
- **A string can ship with no block.** The reverse check, that every shipped key has a block,
  covers only Search Tips (`FRUSExplorerTests/EditableContentKeyTests.swift:71`). Measured
  2026-12-04:
  - 14 of `SemanticMapExport.swift`'s 26 keys have no block;
  - 13 of `AnalyticsProvenance.swift`'s 20 have none;
  - most of those are CSV column names and field labels, but the phrases the frame sentence puts
    in, and the CSV preamble's method line, are among them;
  - every key in `SeriesMapsExport.swift` and `ProvenanceStatement.swift` has a block.

### 2.4 How long a plate is, is a rule

- **`AnalyticsProvenance.plateCaveats` (:145) chooses which caveats a plate prints.** Its doc
  comment (:136) gives the default's reason: `nil` means print them all, "and that default is the
  safe direction," since a figure published without its caveats can mislead.
- **A list keeps more than it names.** `plateCaveatLines` (:349) keeps the listed caveats plus the
  corpus sentence and every sources sentence, so the sentences that say where the data came from
  always print.
- **No export sets it.** Outside its own file, only tests name it:
  `FRUSExplorerTests/FRUSCoreKit/AnalyticsExportTests.swift:179` and
  `FRUSExplorerTests/ProvenanceStatementTests.swift:212`. So every plate prints the whole method
  block the CSV preamble prints, and shortening a plate is a decision (D1), not a copy edit.
- **The image files carry no metadata.** The PNG is written with no properties
  (`FRUSExplorer/Analytics/Export/AnalyticsFigureExport.swift:170`) and the PDF page with none
  (:187). A shorter plate could carry the full method inside its own file, where it travels with
  the image.

### 2.5 Where the voice comes from

- **Sessions write in the register they read.** That is about 59,000 characters of CLAUDE.md on
  every request, and dense code comments all day. Two strings in
  `FRUSCoreKit/Provenance/ProvenanceSource.swift` show it, and `ProvenanceStatement` carries them
  into plates, collection exports, the trip packet and the query method appendix:
  - :145, "The join is this app's; a record it could not match is absent rather than wrong."
  - :149, "Computed by this app rather than read from a source — a model or a scoring rule stands
    between the volumes and this figure. Cite it as the app's output, not the record's."

  On the website you revised the same idea from "The match is the app's." to "The app joins and
  reconciles these data sources."
- **Qualifiers only ever get added.** A review round answers a finding by adding one, and nothing
  in the process takes one out.
- **Spelling.** The app's copy is American, with a few British spellings carried in from the
  documentation:

  | American | count | British | count |
  |---|---:|---:|---:|
  | color | 37 | colour | 1 |
  | catalog | 117 | catalogue | 9 |
  | gray | 5 | grey | 1 |
  | canceled | 0 | cancelled | 2 |

### 2.6 A one-time sweep does not hold

- **#794** (`9b62f332`, 2026-08-09) rewrote 126 of the longest strings in plainer language. In the
  128 literal pairs its diff yields:
  - words per sentence went from 19.8 to 12.6;
  - sentences over 30 words went from one in seven to none;
  - semicolons went from 39 to 2, and em dashes from 107 to 3.
- **Later strings did not follow it.** The table counts every single-line `defaultValue` literal,
  in sentences of six words or more:

  | | Before #794 | After #794 | 2026-10-01 | 1.0 | Today |
  |---|---:|---:|---:|---:|---:|
  | Sentences over 30 words | 51 (3.4%) | 5 (0.3%) | 44 (1.8%) | 54 (1.9%) | 71 (2.3%) |
  | Sentences over 40 words | 20 | 0 | 11 | 15 | 14 |
  | Mean words per sentence | 12.8 | 11.5 | 12.5 | 12.6 | 12.7 |
  | Semicolons per 1,000 words | 2.5 | 1.4 | 1.7 | 1.9 | 2.1 |

- **The lesson is where to apply a rule, not what the rule says.** Your own edits do not aim for
  #794's short sentences (§2.7). Whatever the target, new strings follow the habits of whoever
  writes them. So the guide has to sit where strings are written, and the checks where they land.

### 2.7 What your own edits show

Three sets of your before→after pairs:
- your six EditableContent write-backs, from June to 3 December;
- your revisions of the website's Home page and tour on 6 November;
- for contrast, #794's sweep.

| Before → after | Your EditableContent passes (318 pairs) | Your website revisions (117) | #794's sweep (128) |
|---|---|---|---|
| "you", "your" | 194 → 227 | 81 → 104 | 74 → 90 |
| editors, historians, editorial | 98 → 125 | 28 → 24 | 29 → 28 |
| "AI", "model" | 18 → 31 | 8 → 13 | 2 → 2 |
| it, its, this, these, those | 452 → 413 | 97 → 90 | 187 → 207 |
| "given" | 11 → 0 | 0 → 0 | 0 → 0 |
| "never" | 19 → 11 | 4 → 4 | 8 → 10 |
| em dashes | 133 → 101 | 0 → 0 | 107 → 3 |
| colons | 88 → 72 | 20 → 26 | 45 → 41 |
| semicolons | 67 → 71 | 0 → 4 | 39 → 2 |
| contractions (n't, 're, 'll, 've, 'd, 'm) | 13 → 18 | 21 → 21 | 5 → 1 |
| words per sentence | 18.1 → 18.6 | 12.8 → 14.8 | 19.8 → 12.6 |
| sentences over 30 words | 13% → 14% | 1% → 3% | 15% → 0% |
| words in all | 15,759 → 16,882 | 3,440 → 3,898 | 6,605 → 6,946 |
| strings made longer / shorter | 183 / 86 | 69 / 30 | 85 / 30 |

- **Words you took out most often:** "it" 41 times, "its" 25, "them" 16, "one" 14 and "given" 11.
- **Words you put in most often:** "FRUS" 40, "documents" 32, "volumes" 26, "archival" 19,
  "editorial" 18, "tagged" 16, "records" 15 and "historians" 11.
- **Your edits make text longer more often than shorter.** You add the actor, the reason and the
  condition. Brevity comes from what a surface is for (§3.3), not from cutting your sentences.
- **Read the counts as your direction, not as a pure sample of your typing.** A few pairs in each
  write-back are session fixes you approved, or wordings you chose among drafts, as on 12-03. The
  8 website pairs that were session proposals you applied with "Apply all" are left out.

Appendix A turns these into rules, with your own pairs as the examples.

---

## 3. The strategy: five moves

### 3.1 A voice guide that sessions write to

- **Form:** a rules file, `.claude/rules/copy.md`, that Claude Code loads by path, as it loads
  `reader-page.md` and `generators.md`: whenever a session reads or edits a matching file.
- **Which files load it:** the files that hold user-facing strings:
  - view files under `FRUSExplorer/`;
  - the kit's copy and export files (`*Copy.swift`, `*Export*.swift`, `Provenance/`);
  - `Docs/EditableContent/`.

  A guide matched to every Swift file would load in nearly every session.
- **Size:** about 5,000 characters, well under the 40,000 a rules file may hold. It is twelve or so
  rules, each with one before→after pair from the app's own strings, and the plate policy once D1
  is decided.
- **Its seed is Appendix A**, which combines:
  - R1 of the October style review, which you adopted for the Agentic Analysis Guide (v1.40) after
    a blind rewrite test preferred it in 7 of 8 pairs;
  - the rules your own edits show;
  - three rules the plates in §2.2 call for.
- **It grows from your reviews.** Each ruling you make becomes an example in it, so the same
  question is not put to you twice.
- **CLAUDE.md needs at most one sentence naming it**, since the file loads itself. CLAUDE.md stands
  at 58,622 of the 60,000 characters `guideStaysUnderItsBudget` allows.

*As built by Copy-2 on 2026-12-07* (the plan's decisions 588 to 590):
- **Which files load it:** all the Swift of the app, the kit and the widgets, the launch screen,
  and EditableContent's area files and proofs. Half that Swift holds a user-facing string, and
  the two kinds share most folders, so the files named above would miss 215 of the 342 files
  that hold one.
- **Size:** 9,439 characters, carrying all 21 rules of Appendix A, each with one of your pairs.
- **CLAUDE.md** names it in one bullet, which takes it to 59,059 characters.

### 3.2 Proofs: review the finished text, not templates

A **proof** is a markdown file, generated from the code and committed, holding the exact text a
reader gets.
- **One proof per export or screen**, each with two or three situations: the whole series, a
  working corpus of a few volumes, and a president's term.
- **Each sentence carries the keys it came from.** A key is matched by turning its template into a
  pattern, with each `%@` or `%lld` matching any text. So your edits still go back by key, as they
  do now.
- **A suite under `FRUSExplorerTests/FRUSCoreKit/` generates them**, with a fixed
  `AnalyticsProvenance.Host`: locale `en_US`, a fixed date and a fixed version. Then `swift test`
  and the unit target produce the same text.
  - Only the package's run writes the files, inside `#if SWIFT_PACKAGE`, because the simulator
    cannot write to the repository.
  - Both runs compare their text with the committed proofs and fail on a difference, printing it.
- **Committed, so a pull request that changes a caption shows the old and new finished text in its
  diff.** That diff is where the doubled footnote count would have been seen. The SHA-256 pins
  (`ReaderPageTests`, `CollectionRenderingPinTests`) say *that* the output changed; a proof shows
  *what* changed.
- **Exports come first**, because a plate's text is one kit call, `plateLines(for:)`, and needs no
  simulator.
- **Screens come later**, in two ways:
  - Move a screen's string assembly out of the view into plain functions, as #1374 did for counts.
  - For screens that is hard for, run a UI pass once per release that records each screen's
    visible text. A UI run is a heavy job, so not per pull request.
- **Where they live:** `Docs/EditableContent/Proofs/`, a subfolder the key tests skip as they skip
  `History/`.

An illustration of one proof entry. The template text is the code's; the values are invented:

```markdown
### Semantic map plate — a working corpus of three volumes

Corpus: the map is a bundled artifact covering all 314616 documents in the published series,
and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this
device can be opened from it. The current scope covers 2211 of those documents; every count in
this export is taken inside that scope. …
  ↳ semanticMap.export.caveat.corpus.whole · …corpus.reach · …caveat.scoped · (the screen's
    scope sentence)

Words: 412 · sentences over 30 words: 3 · counts without commas: 2 · internal names: 2
```

### 3.3 Decide what each kind of text is for, then give it a word budget

**Plates first.** My recommendation for D1:
- **On the plate:**
  - the title line;
  - two or three sentences on what the figure shows and how to read it;
  - one sentence on what the numbers cover;
  - the sources sentence and the credit.
- **In the CSV:** everything else, in the method block the plate already points to.
- **Optionally, in the image file's own metadata as well**, so the method travels with the
  picture (§2.4).

**What that would look like.** This rewrite of the cross-references plate is an illustration only,
not checked against the code. Your screenshot's plate runs to about 340 words; this runs to about
100:

> Each line is a cross-reference printed in one document that points to another: blue-grey in a
> footnote, amber in an editorial note or the text. Documents that cite each other tend to sit
> close together. Dates run clockwise like a clock, from 1860 at twelve o'clock; documents with no
> links sit on the rim. The map covers all 314,616 documents in the series, downloaded or not.
> Labels name the three most-cited documents.
> *Drawn by FRUS Explorer from Foreign Relations of the United States (Office of the Historian,
> U.S. Department of State; public domain). The full method and the numbers are in the CSV
> export.*

**Then word budgets for each kind of text.** These are proposals: Copy-1 measures where today's
text stands against them, and they are reported, never enforced (decision 9).

| Kind of text | Budget |
|---|---:|
| Plate, without its title and credit | 100 words |
| Chart caption | 40 words |
| Info popover | 80 words |
| Settings footer | 40 words |
| Alert | 35 words |
| Empty state | 25 words |

### 3.4 Automated checks only for clear-cut errors

**Three new scans**, in `CodingStandardsAuditTests+CopyScans.swift`. Each has a shrink-only
baseline like the count scan's (whose ceiling is 269 today, :872). New violations fail at once;
old ones stay visible as debt that can only shrink.
- **Internal names in a `defaultValue`:** file paths, `frus:` attributes, hex digests, issue
  numbers, `snake_case` and `camelCase` identifiers.
- **Counts:** any `%lld` in prose that can pass 999, whatever word follows it. This closes the gap
  `caveat.scoped` sits in.
- **Coverage:** every key of prose length has an EditableContent block or appears in a proof.

**A readability report, not a gate.** Words per sentence, sentences over 30 words and words per
surface go in a report over the proofs, as `style_metrics.py` did in October: a trend for you to
watch, not text for you to read.

### 3.5 Your role: from line editor to editor-in-chief

- **What a pass covers:** the proofs whose finished text changed since your last base (today
  `744e8ac7`), instead of every changed block.
- **In what order,** most-read first:
  1. anything that leaves the app: plates, PDF and Word exports, citations, trip packets;
  2. first-run and error text;
  3. captions on the main paths;
  4. popovers and Settings footers.
- **Who drafts:** a copy-editing session drafts rewrites to the guide first. You then choose among
  two or three wordings with word counts, as you did on 12-03.
- **What your rulings become:** examples in the guide.
- **How often:** once per wave, not per pull request, since subagents are already most of the
  usage.

---

## 4. Proposed rows

From 2026-12-05 these were rows of `Completed/Plan-Of-Record-2026-12-05.md` (its §1). Copy-2a, the voice
trial, was added there on your suggestion (its decision 501). Copy-1 needs no decision and starts at
once.

| Row | What | Waits on | Done when |
|---|---|---|---|
| **Copy-1** | **Proofs and a baseline.** The proof suite; proofs for the plates and CSV preambles of every export built on `AnalyticsProvenance`, the three map plates among them; a metrics report against §3.3's budgets | — | Proofs committed; the suite passes under `swift test` and the unit target; the report is in `Planning/app-copy-strategy/` |
| **Copy-2a** | **The voice trial:** 25 to 30 items of existing text, by kind in §3.5's order, each composed with real values, before and after D2's choices and Appendix A's rules, each change tagged with the rule that made it; a plate rewritten at its current length, so D1 doesn't decide it; §5's figures per item; a blind pick | D2, Copy-1 (proofs where they exist) | Your rulings recorded and Appendix A amended; a rule that fails is changed or dropped |
| **Copy-2** | **The voice guide**, `.claude/rules/copy.md`, from Appendix A as you amend it | D2, Copy-2a | The rules file merged; Appendix A marked adopted |
| **Copy-3** | **Pilot: the three map plates**, rewritten to the guide and the plate policy | D1, D2, Copy-1, Copy-2 | The proofs show the new text; you compare old and new blind (§5); pins re-taken with their reasons |
| **Copy-4** | **Checks:** the three scans of §3.4 and the readability report | D3 | Scans and baselines merged; the report runs |
| **Copy-5** | **Rollout to the other exports**, in §3.5's order: the analytics plates, the collection exports' generated blocks, the trip packet, the query method appendix, the provenance statement's lines | Copy-3 | Each surface's proof at its budget, or the gap stated |
| **Copy-6** | **Screens:** string assembly moved out of the views on the main paths; the once-per-release census of visible text | Copy-1 | Proofs for the main paths; the census's first run recorded |
| **Copy-7** | *(Optional)* EditableContent generated from the code, from a hand-kept list of surfaces | D4 | Generated area files; no `lines:` range for a session to re-point |

**Copy-3 in detail.**
- **What it fixes:** the findings in §2.2.
- **Tests that read these strings**, to re-take with a reason under decision 9 where a pin moves:
  - `SeriesMapsRulesTests`, `SemanticMapSurfaceTests` and `SemanticMapHostTests` (the kit's);
  - `SemanticMapOffscreenTests`, whose first caveat must contain "How to read position" (:320);
  - `ProvenanceStatementTests`, which checks that a plate keeps every sources sentence and the
    corpus sentence (:212–215);
  - the count scan's baseline entries (:961–963), deleted as each is fixed, with the ceiling
    lowered;
  - the EditableContent blocks for every changed key, in `05-Analytics.md` and
    `08-Reading-Research-Collections.md`, their ranges re-pointed.
- **Its kit code** owes `swift build --target FRUSCoreKit` and `swift test`, then the unit target
  and the Mac build.

---

## 5. Measuring

- **Before and after, on the proofs**, for each surface:
  - words;
  - sentences over 30 words;
  - internal names;
  - counts without commas;
  - facts stated twice. These are read by hand: no script finds a repeated fact reliably.
- **A blind comparison, as in October.** The pilot's old and new plates go side by side in a
  seeded order, and you choose without knowing which is which. A model judge can run first on your
  rubric; your choice decides.
- **The voice trial (Copy-2a), before any of this.** The same figures for each of its items, old
  and new, then a blind pick in a seeded order. Unlike Copy-3's comparison, it tests the voice
  alone: a plate is rewritten at its current length, so the plate policy (D1) can't decide it.
  It covers more than the plates: §3.5's kinds of text, chosen so that each of D2's choices and
  Appendix A's main rules changes something.
- **Targets for the pilot:**
  - each of the three plates at its budget;
  - no internal names;
  - every count grouped;
  - no fact stated twice;
  - your preference in the blind comparison.

---

## 6. Decisions only you can make

**D1. What a plate carries.** *Taken on 2026-12-07: (a), with the metadata* (the plan's decision
591, your answer 284). *Amended by your revision of three of Copy-3's plates* (answers 287, 288 and
290 to 294, decisions 604 to 610): Appendix A's last section has the evidence, and the voice guide
the text.
- (a) **Recommended:** a short plate (§3.3), the full method in the CSV, and optionally in the
  image file's metadata.
- (b) As now: the whole method block on every plate.
- (c) A short plate, with a second page carrying the method in PDF exports only.

Under (a) or (c), the sources sentence and the "what the numbers cover" sentence stay on every
plate, one sentence each. `plateCaveatLines` already keeps them whatever a list names.

**D2. The voice.** *Taken on 2026-12-05: all six as recommended below* (the plan's decision 502,
your answer 188). *A work in progress, with Appendix A, since 2026-12-06* (below). The voice
trial tests them before Copy-2 adopts Appendix A. Appendix A is the draft. Within it, six
choices are yours:
- **The reader:** a researcher, such as a historian, student, teacher, journalist or analyst, who
  knows what FRUS is but not how the app works inside. *Recommended.*
- **"You":** yes. Your edits add it.
- **Contractions:** yes on screens and the website, where you already write them. In exports that
  a reader may quote or print, your call; my lean is no.
- **Spelling:** American, as the app's copy already is (§2.5), and as the Department of State's
  publications are.
- **Numbers:** digits for every count the app computes, always with commas. Words for numbers that
  structure a sentence ("three ways").
- **What the app calls itself:** "the app" on screen; "FRUS Explorer" in text that leaves the app,
  where the reader may not know which app made it; never "we".

**D2 and Appendix A, a work in progress** (your answer 270, 2026-12-06; the plan's decision
577). In your words: "They work as improvements and should be folded into 1.1 work. I think
there's still room for some additional improvements, so please still consider the voice rules a
work in progress." So each copy row applies them as they stand. Where a rule does not serve a
text, the row proposes an amendment to you, as your rulings on the three items the trial's pick
kept amended six rules (decisions 570 to 572). No row amends a rule on its own word.

**Beside D2: "the whole series" names its day** (your answers 260 to 266, 2026-12-06; the plan's
decisions 559 and 562 to 566, built by row L118). In your words: "Because the scope of the series
evolves as new volumes are published, claims to represent "the whole series" are only valid when
accompanied with a date." In exports, a whole-series claim names the date it was counted (260, 261
and 263). On screen, "whole series" or "entire series" over bundled data stands, and scrutiny goes
to claims over the reader's own downloads and index (262 and 264). Each copy row takes the lines it
rewrites. The on-screen lines that name the series, and the audit of the device-count screens that
claim it in other words (265), are in `Planning/app-copy-strategy/Whole-series-lines-2026-12-06.md`.
The audit's ten clear lines go to Copy-2a (266); its ambiguous ones wait for the copy rows (262).

**D3. How strict the checks are.** *Taken on 2026-12-07: as written* (the plan's decision 592,
your answer 285).
- *Recommended:* the clear-cut errors fail the build: internal names and counts without commas.
- Readability figures and budgets only report.

**D4. EditableContent's future.**
- (a) *Recommended for now:* keep maintaining it by hand, with proofs beside it as your review
  surface.
- (b) Generate it from the code, from a hand-kept list of surfaces (Copy-7). Sessions would stop
  re-pointing line ranges, and no string could go missing from it.
- (c) Let proofs replace it for review, and keep blocks only for writing back.

**D5. Cadence, and who drafts.** *Recommended:* once per wave. A copy-editing session drafts to
the guide, and you choose among two or three wordings.

**D6. Where it goes in the plan.** *Answered on 2026-12-05* (the plan's decision 501, your answer
187): "if the voice rules work effectively, then implementing the tone and clarity strategy will
be a priority for 1.1." Copy-1, D2 and the voice trial come early. If the trial shows the rules
work, Copy-2 to Copy-5 and Copy-6's main paths go into 1.1 (decision 503), and they land alongside
the fixes (506). You said they work, as improvements, on 2026-12-06 (decision 577, your answer
270). Copy-6's rest and Copy-7 come after 1.1. What was recommended here:
- Copy-1 as soon as you like, since it changes no app text.
- The rest as a short wave after 1.1, starting with the pilot.

---

## 7. Risks, and what not to do

- **Don't rewrite all 56,000 words before the guide exists.** New text arrives at 18 to 44 keys a
  day, so a sweep's gains regrow, as #794's did (§2.6).
- **Don't let readability figures fail the build.** Decision 9 treats tests of wording as
  reminders; budgets are the same kind of thing.
- **Don't chop sentences.** Your own sentences run about 18 words and keep their semicolons.
  Clarity comes from naming the actor, the thing and the reason (Appendix A), not from length.
- **Don't drop a disclosure the research depends on.** The sources sentence and the corpus
  sentence stay on every plate. Method detail moves to the CSV; it is not deleted.
- **Keep proofs readable.** A proof is for reading. If it grows too long, with too many
  situations, it becomes one more pin that only says *that* something changed.
- **The kit is compiled twice.** The proof suite writes only from the package's run, and compares
  in both.
- **One key in two places needs one text.** `archival.info.weights.detail.v2` sits in two sections
  of `06-Archives.md`, and you edited the copies differently on 11-20. A proof should list a
  shared key once.
- **The app ships in English only**, so a `defaultValue` is the text. Keys stay as they are; only
  the values change.

---

## 8. How the figures were measured

All read-only, from the repository root, on `v2` at `cddb606e`.

**String keys at a commit:**

```bash
git grep -h -o -E 'localized: *"[^"]+"' <ref> -- 'FRUSExplorer/*.swift' 'FRUSCoreKit/*.swift' 'FRUSExplorerWidgets/*.swift' | sort -u | wc -l
```

**EditableContent blocks at a commit** (`:(glob)` keeps `History/` out):

```bash
git grep -h -c '<!-- SOURCE:' <ref> -- ':(glob)Docs/EditableContent/*.md' 'Docs/EditableContent.md' | paste -sd+ - | bc
```

**Words, long literals and spelling:**
- Every `defaultValue:` literal, single-line and `"""`, under `FRUSExplorer/`, `FRUSCoreKit/` and
  `FRUSExplorerWidgets/`.
- Words are runs of letters. The spelling counts are case-insensitive matches at a word's start.

**§2.6's trend:** the same `git grep -o` over single-line `defaultValue` literals at
`9b62f332^`, `9b62f332`, `95bfc706`, `1.0-release` and `cddb606e`. Sentences are split at a
full stop, question or exclamation mark followed by a capital, and only those of six words or more
are counted.

**Keys without a block:** for each `localized:` key in a file, `grep -F` for it in
`Docs/EditableContent/0*.md`.

**The pairs (§2.7 and Appendix A):**

```bash
D=Planning/app-copy-strategy; R=<scratch folder>
for c in 4429e786 9657e8d6 f563b2cf 95bfc706 115ff410 744e8ac7 9b62f332; do python3 $D/extract_pairs.py "$PWD" $c > $R/pairs-$c.jsonl; done
git show 3d0ef2c0^1:Planning/website-drafts/page-drafts.html > $R/web-pre-home.html
git show 3d0ef2c0:Planning/website-drafts/page-drafts.html > $R/web-post-home.html
git show 3d0ef2c0^1:Planning/website-drafts/tour/tour.html > $R/web-pre-tour.html
git show 3d0ef2c0:Planning/website-drafts/tour/tour.html > $R/web-post-tour.html
git show 3d0ef2c0:Planning/website-drafts/Revisions-proposed-2026-11-06.md > $R/proposals.md
python3 $D/web_pairs.py $R/web-pre-home.html $R/web-post-home.html home $R/proposals.md > $R/pairs-web-home.jsonl
python3 $D/web_pairs.py $R/web-pre-tour.html $R/web-post-tour.html tour $R/proposals.md > $R/pairs-web-tour.jsonl
python3 $D/evidence.py "owner-EC=<the six owner files>" "owner-website=<the two web files>" "794=<9b62f332's file>"
python3 $D/stats.py "owner-EC=<the six owner files>" "owner-website=<the two web files>" "794=<9b62f332's file>"
```

What the scripts do:
- **`extract_pairs.py`** reads each changed Swift file at a commit's first parent and at the
  commit. It takes every prose literal of six words or more, aligns the two lists, and pairs each
  replaced literal with its most similar replacement (similarity 0.30 to 0.999).
- **`web_pairs.py`** does the same for the website's HTML blocks. Given the proposals file, it
  leaves out a pair whose new text shares eight words in a row with that file: 8 of the tour's
  125 pairs.
- **`stats.py`** reports length and punctuation, and the words taken out and put in most often.
- **`evidence.py`** counts each marker in Appendix A.

**The six owner commits:**

| Commit | Date | What |
|---|---|---|
| `4429e786` | 2026-06-07 | Your return of the first EditableContent extraction (`dbd768f2`): About, onboarding and the indexing education pages, which that commit made the Research Guide window |
| `9657e8d6` | 2026-07-11 | About, the Research Guide and the series analytics |
| `f563b2cf` | 2026-08-02 | Your editorial pass (#655) |
| `95bfc706` | 2026-10-01 | Your review of 2026-09-21 (#1544) |
| `115ff410` | 2026-11-20 | Your review for 1.0 (#1959) |
| `744e8ac7` | 2026-12-03 | Your review for 1.1 (#2154) |

---

## Appendix A. The voice guide as adopted, from your own edits and October's R1

**Adopted as a work in progress** (your answer 270, 2026-12-06; the plan's decision 577). Copy-2
wrote these rules into the voice guide, `.claude/rules/copy.md`, on 2026-12-07 (the plan's
decisions 588 to 590), and the guide holds their text from then on. A copy row applies the rules
as they stand. Where one does not serve a text, the row proposes an amendment to you; each
amendment is your word, made in the guide and recorded as a decision. This appendix stays as it
was adopted. Each rule gives what to do, the evidence (how often your edits moved that way, from
§2.7's counts), and your own before→after pairs, quoted exactly.

**Amended by the voice trial** (2026-12-06, Copy-2a; the owner's answers 241 and 243 to 248,
decisions 567 to 572). Your picks took the voice in 24 of the 27 items. Where you rejected a change,
the rule that made it says so: rules 2, 3, 4, 5, 8, 9 and 12. Rule 21, the date order, is new.

Sources, as tagged in the examples:
- **J**: your June return of the first EditableContent extraction (`4429e786`).
- **EC**: your later EditableContent passes, by the date written back.
- **W**: your website revisions of 2026-11-06 (`3d0ef2c0`).
- **R1**: the October rule, adopted in the Agentic Analysis Guide.

### The rules your edits show

**1. Write to the reader as "you", and say what they can do.**
- *Evidence:* "you" and "your" went from 194 to 227 in EC, and from 81 to 104 in W.
- *Examples:*
  - W: "Read it as printed, and mark it as you go" → "Add your own annotations as you read".
  - EC 10-01: "Whatever a search returns, you can see its shape before you read a page of it:" →
    "Whatever a search returns, you can use facets to break down the results:".

**2. Say who did it: the editors, the app, or an AI model.**
- *Evidence:* "editors", "historians" and "editorial" went from 98 to 125 in EC. "AI" and "model"
  went from 18 to 31 in EC and from 8 to 13 in W.
- *Examples:*
  - W: "The match is the app's." → "The app joins and reconciles these data sources."
  - EC 10-01: "The regions are found by a clustering algorithm, not by an editor" → "The regions are
    detected by an AI model and a clustering algorithm, not by an editor".
- *Amended by the trial* (answer 243, decision 568): on screen, "the app" where the app acts in a
  sentence, and the name where it is a name (the welcome, a title, About). In what leaves the app,
  "FRUS Explorer", your own edits included: the trial's "the app's default" → "FRUS Explorer's
  default" was taken (pair 17). Never "we".
- *Amended by the plates* (answer 295, decision 611): make the doer the subject. P: "The regions
  are detected by an AI model and a clustering algorithm, not by an editor, and their names are the
  most distinctive words in a sample of each region's documents." → "An AI model and a clustering
  algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters,
  represented on the map as colored regions. … FRUS Explorer assigned each cluster's name from the
  most distinctive words in a sample of its documents." The EC 10-01 pair above is the step before.

**3. Keep what the editors did apart from what the app derived.**
- *Examples:*
  - EC 10-01: "These topics are detected automatically from the text, not editorial subject
    headings" → "These topics are experimental enrichment data, not editorial subject headings
    reviewed as part of the FRUS publication process".
  - EC 11-20: "The first two measure where documents were drawn from;" → "The first two measure
    where FRUS historians found the documents they printed;".
- *Amended by the trial* (answer 247, decision 571): not for an update. A change the app finds in
  a volume's file is "a volume update". The trial's "the Office of the Historian's correction
  removed it" for "a volume update removed it" was rejected (item 3.3): name the editors for what
  they did to the text a reader judges, not as the author of each change to a file.
- *Amended by the plates* (answer 298, decision 614): say what the app's result is before what it
  isn't, in a sentence of its own. P: "…, not by an editor, and their names are …" → "These clusters
  reflect a computational measurement, not any editor's judgment."

**4. Name the thing; don't point at it.**
- *Evidence:* in EC, "it", "its", "this", "these" and "those" fell from 452 to 413 while the text
  grew 7%.
  - Taken out most: "it" 41 times, "its" 25, "them" 16, "one" 14.
  - Put in most: "FRUS" 40, "documents" 32, "volumes" 26, "records" 15.
- *Example:* EC 10-01: "what informed it, what it fed into, including the archival material its
  footnotes cite but the series never printed" → "what other records informed it, what records it
  fed into, including archival material cited in its footnotes but not printed in the series".
- *Amended by the trial* (answer 246, decision 570): not where only one thing can be meant.
  "Retry below; if it keeps failing, index this volume again" stands; the trial's "if that keeps
  failing" was rejected (item 2.2). Keep "it" where it can only be what the sentence has just
  named. The rule was taken in 10 of the 13 items it changed.

**5. Use plain, literal verbs.**
- *Evidence:* in EC, "given" went from 11 to 0, "says" and "say" from 18 to 13, and "never" from
  19 to 11.
- *Examples:*
  - EC 12-03: "Every document is given by its citation alone." → "Every document is listed by its
    citation alone."
  - EC 10-01: "An Archives Visit turns documents' source notes into a research-trip plan." → "An
    Archives Visit uses information drawn from documents' source notes to generate a draft
    research-trip plan."
  - EC 11-20: "so their redactions cannot be told from the editors' omissions" → "so
    declassification redactions cannot be distinguished from editorial omissions".
  - EC 12-03: "The compiler's own word stands for the app's in one label" → "One label uses the
    collection author's own word in place of the app's default".
- *Amended by the trial* (answer 248, decision 572): for a model, the literal verb. "By what an AI
  model detects your question to mean" stands; the trial's "an AI model reads what your question
  means" was rejected (item 3.6). Say what a model does, such as detect, match or rank, not that it
  reads or understands.

**6. Use the profession's terms.**
- *Examples:*
  - W: "Follow what the editors cited" → "Follow the editors' cross-references".
  - W: "built from notes like this one" → "built from these editor-asserted connections among FRUS
    documents".
  - EC 10-01: "to trace how its archival base changed" → "to trace how its archival provenance
    changed".
  - EC 11-20: "redactions made in the declassification process" → "redactions made for policy
    reasons during a clearance or declassification process".

**7. Explain a method by what the reader sees, with an everyday comparison where one helps, not by
an algorithm's name.**
- *Example:* EC 12-03:
  - before: "How to read position: the largest connected group of documents, the central web, is
    laid out by igraph's DrL algorithm and turned so that its eras run clockwise; …"
  - after: "How to read position: the drawing reads like a clock of dates, running clockwise from
    1860 just after twelve o'clock. Documents linked by citations tend to sit near one another,
    since each citation pulls two documents together like a spring while every document pushes
    the others away."
- *A technical term is fine when it answers the reader's question.* W: "Search by meaning is still
  experimental." → "Search by meaning relies on a downloaded embedding model to encode your
  queries." The question there is where the reader's words go.
- *Amended by the plates* (answer 296, decision 612): say in plain words what decides where each
  mark sits, how big it is and what color it takes; a comparison can follow as a cue, but doesn't
  replace that. P: "The drawing reads like a clock of dates, running clockwise from 1860 just after
  twelve o'clock, and linked documents tend to sit together." → "Documents are drawn by date,
  running clockwise from 1860 just after twelve o'clock, and by citation density, so that linked
  documents pull each other together." The EC 12-03 pair above is the step before.

**8. State the condition and the reason. Don't hedge vaguely, and don't editorialize.**
- *Evidence:* "because" went from 11 to 14 in EC.
- *Examples:*
  - W: "The link opens that document" → "If the volume is already on your device, the link opens
    the document directly. Otherwise, it offers to download the volume."
  - EC 11-20: "They are never added together." → "They are never added together because they
    measure different things."
  - EC 11-20: "So its total is smaller than your indexed document count, and volumes with no source
    notes add nothing." → "Its total may be smaller than your indexed document count because
    volumes with no source notes add nothing."
  - EC 10-01: "Only %1$lld of the %2$lld volumes in the series contribute a single reference — the
    gap is itself a finding." → "Only %1$lld of the %2$lld volumes in the series contribute a
    single reference."
- *Amended by the trial* (answer 248, decision 572): a reason does not replace a case. See rule 12.

**9. Name the specific: people, years and events.**
- *Examples:*
  - EC 10-01: "15 years under the 1961 directive, 20 under the 1972 directive, and 30 under the
    1985 directive" → "15 years under Kennedy's 1961 directive, 20 under Nixon's 1972 directive,
    and 30 under Reagan's 1985 directive".
  - EC 10-01: "appeared after the war" → "appeared after World War II".
  - J: "Prepared by the Office of the Historian under a federal statute" → "Today, the Office of the
    Historian at the Department of State produces the series under a 1991 federal statute", linked
    to the statute and quoting it.
- *Amended by the trial* (answer 247, decision 571): not for an update. See rule 3.

**10. Headings say plainly what the section or step does, using the feature's name as the app
shows it.**
- *Evidence:* W only. You changed eleven of the tour's twenty step headings yourself; two more
  changes came from the proposals you applied.
- *Examples:*
  - "Ask a question in your own words" → "Meaning search mode".
  - "Go from footnote to archive shelf" → "Follow footnotes to archives".
  - "Lay out a crisis day by day" → "Look at how documents fall across a timeline".
  - "Build a reader for next week" → "Build your own curated document collections".

**11. Write full sentences of ordinary length; don't chop them.**
- *Evidence:*
  - Your EC sentences averaged 18.1 words before your edits and 18.6 after. About one in seven ran
    over 30 words, both before and after.
  - On the website, your sentences went from 12.8 words to 14.8.
  - #794 went from 19.8 to 12.6 and left no sentence over 30 words.
- *So:* R1's "few sentences over 30 words" fits your writing. A target near ten words does not.
- *Amended by the plates* (answer 299, decision 615): the average is what your edits showed, not a
  target, and rule 15 decides where a sentence ends. P: "Each row is a decade and each column a
  day, and a column's height counts that day's documents on a square-root scale, so a quiet decade
  still shows its texture." (30 words, three claims) → "Each decade has its own row, with columns
  for every day. Those columns show a scaled count of the documents that were dated to that day."
  (11 and 15)

**12. Use fewer em dashes. Use semicolons, and the serial comma, freely.**
- *Evidence:* in EC, em dashes went from 133 to 101 and colons from 88 to 72, while semicolons went
  from 67 to 71. On the website, semicolons went from 0 to 4 and colons from 20 to 26.
- *Serial comma:* your own prose uses it. In J you wrote "the CIA, other U.S. Government agencies,
  and sometimes even the private papers of key policymakers". You put one in three times in W and
  once in EC. None of the three commas you took out before "and" or "or" in EC was a serial comma:
  each joined two clauses that you rewrote as one.
- *Example:* J: "global issues — terrorism, narcotics, health, the environment —" → "engagement
  with global issues like human rights, terrorism, narcotics, health, and the environment". The
  dashes go, and the serial comma comes in.
- *Amended by the trial* (answer 248, decision 572): a dash that names a case stays. "— including
  questions whose words never appear in the documents" stands; the trial's "so it can find
  documents that never use your words" was rejected (item 3.6). Rule 8's reason clause turned a
  case the reader can check into a claim about what the app finds.

**13. Contractions are fine where the text is conversational.**
- *Evidence:* 13 → 18 in EC; 21 kept in W. Your own tour headings use them: "Search what you've
  downloaded", "Track everything you've marked up".
- *Exports:* D2 decides.

### R1's rules, as they apply to the app

**14. No machine detail where a reader sees it.** That means no file or attribute names, SQL,
table or column names, digests or issue numbers. An identifier the reader can use to find a
document, such as a volume's short form and a document's number, is not machine detail. Rule 7's
example is your own case of taking an algorithm's name out.

**15. One claim to a sentence, and few sentences over 30 words.**

**16. Every number is a count of a named set, and only the numbers the point needs.** "Three
ways" is a number too.

**17. Explain a technical term the first time it appears, in the sentence, or don't use it.**
R1's examples: "found", not "returned" or "hits"; "the volumes' source files", not "TEI".
- *Amended by the plates* (answer 297, decision 613): in an export, the app's own names and a
  chart's mechanics are technical terms too. P: "The regions are detected …" → "… similarity
  clusters, represented on the map as colored regions"; "… on a square-root scale, so a quiet
  decade still shows its texture" → "a scaled count"; "A column's colors stack its documents, …" →
  "The colors come from similarity clusters measured by an AI model."

### Rules the plates call for (§2.2)

**18. State each fact once per screen or export.** Before adding a qualifier to answer a review
finding, check that a neighbouring sentence doesn't already say it.

**19. Put commas in every count.** Use `CountCopy` or `.formatted()`, never `%lld`, for a count
that can pass 999.

**20. Write each string to stand alone, or say in its comment which string it joins.** Read the
joined result, with real values, before calling it done.

### Rules the trial settled (Copy-2a)

**21. Write a date in the app's own text month first: "January 1, 1860".** A date the app
computes is formatted in the reader's region, as now, and a citation keeps the Chicago Manual's
form (decision 161). A string that writes a date day first is rewritten when a copy row reaches
it (answer 244, decision 569).

### What your plates amended (Copy-3)

Your revision of three of Copy-3's map plates (answer 287, 2026-12-07) amended D1 and the guide's
opening as well as rules 2, 3, 7, 11 and 17 (answers 290 to 300, each adopted on its own,
decisions 606 to 616). The rules' pairs are above; the rest of the evidence is here. The voice
guide holds the text, and the three plates themselves as D1's models.
- **D1, coverage first** (answer 290, decision 606): Copy-3 put the coverage sentence after the
  reading sentences, in the order D1 listed the parts; all three of your plates open with it. P,
  the map's first sentence: "Documents near each other are alike in meaning, but distance between
  far-apart regions means nothing; the map has no axis, scale, or origin." → "The figure covers all
  314,616 documents FRUS Explorer counted in the series on October 15, 2026."
- **D1, paragraphs** (answer 291, decision 607): Copy-3 gave each sentence a paragraph of its own,
  five on the map's plate; you joined them into one or two paragraphs of connected prose.
- **D1, the budget** (answer 292, decision 608): by D1's first measure, everything but the title
  and the credit, your plates ran 120, 102 and 111 words, and a scope's sentence added 17 to 28;
  their paragraphs alone ran 92, 73 and 83. As the app prints them, counted by
  `proof_metrics.py`, which leaves numbers out, the paragraphs run 88, 68 and 78 words over the
  whole series, and 111 and 117, 69 and 73, and 102 and 102 under the proofs' two scopes.
- **D1, a scope's sentence** (answer 293, decision 609): your answers on pairs 3, 4, 6 and 7 of the
  blind comparison, each "Neither": the whole series' plate, with a sentence "along the lines of"
  "This figure only colors and labels the 10,374 documents whose dates fell in the Kennedy
  administration (January 20, 1961-November 22, 1963)."
- **D1, the models** (answer 294, decision 610): D1 listed a plate's parts, and Copy-3 guessed how
  they fit together.
- **The opening** (answer 300, decision 616): two of Copy-3's sentences were rule 2's and rule 7's
  examples, word for word: "The regions are detected by an AI model and a clustering algorithm,
  not by an editor" and "The drawing reads like a clock of dates, running clockwise from 1860 just
  after twelve o'clock".
