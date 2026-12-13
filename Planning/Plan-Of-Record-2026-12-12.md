# Plan of record — from 2026-12-12: 1.1.1

**Base:** `v2` @ `906b6915` (2026-12-12, #2209's merge: R12). The tree reads version 1.1, build 1865, which the owner submitted on both platforms on 2026-12-12 and tagged `1.1-release` at `a07411b7`. Readers have 1.0 (1861) until Apple approves 1.1 and the owner releases it. Index **v78**, 553 volumes, 314,616 documents. `v2`'s CI passed at `906b6915`: A, B and C, run 49019579264. No pull request was open when this was drafted, and 61 issues were (§5 places each). The Office of the Historian's corpus stands at `e971439bc` (2026-12-04). Its last new volume came on 2026-09-09.

**Status: LIVE — the plan of record from 2026-12-12.** The owner asked for it that day, once the findings kept for after 1.1 were filed (decision 845). It covers the next version, probably 1.1.1: the open issues, a watch on the Office's corpus, the web edition's place in it, and a release timed for just after the Office next publishes.

The plan before it is `Completed/Plan-Of-Record-2026-12-05.md`, marked superseded in its head. It is the record of decisions 499 to 844, of 1.1's rows from R10c to R13, and of build 1865. R13, the submission, is its last row and is still open (§9).

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **1.1.1 is the fixes, the Office's documents, and one addition of the owner's:** a notice in Browse of what each new version brings, the Office's documents first (decisions 848 and 849, L133). It holds nothing more, unless a new issue needs a re-index or the Office's next publication slips into 2027 (decision 850). So whatever has merged can go out at short notice when the Office publishes.
- **55 of the 61 open issues have a row** (§1). Two were done, and are closed (decision 854). Three wait past 1.1.1, each with its reason, and one is the web edition's (§5, §6).
- **What needs a re-index comes last, as one batch** (Wave 6). Once everything else has landed, if 1.1.1 isn't out, the owner decides whether to take it.
- **The owner's five come first:**
  - the Person filter (#2210);
  - then the Mac's second look-up (#2211), an export's time (#2212), a zoomed figure's caption (#2213), and the windows that forget their places (#2214).
- **A watch reads the Office's corpus every day,** on GitHub (§2, decision 853). It says what each change means for a reader and for the app, and tells the owner when the Office publishes.
- **1.1.1 is built and checked before the Office publishes** (§3). The release then takes in the Office's documents, repeats the checks that read data, and goes to Apple. That should take about three to five days from the day the Office's file lands, and the release waits for the Office's own date. If 1.1.1 is done first, the owner decides then whether it waits (decision 851).
- **Nothing changes for the web edition** (§4, decision 852). Its own sessions write what it needs, as pull requests for the owner to merge.
- **The calendar is arithmetic, not a promise.**
  - The last sprint merged 35 pull requests in eight days, 18 of them in the first two.
  - At half that pace, the 18 rows before Wave 6 land in about eight days from 1.1's release. The owner's wordings are what could stretch it.
  - The candidate's checks take about three days more. So 1.1.1 could stand ready in the first half of January, if 1.1 is out by about December 20, and Wave 6 would come to the owner at about the turn of the year.

---

## 0. Decisions, and the rules that still bind

**Decisions carried.** Decisions 1 to 844 keep their numbers and their text where they are:
- 1 to 83 in `Completed/Plan-Of-Record-2026-10-14.md`;
- 84 to 125 in `Completed/Plan-Of-Record-2026-10-21.md`;
- 126 to 144 in `Completed/Plan-Of-Record-2026-11-15.md`;
- 145 to 498 in `Completed/Plan-Of-Record-2026-11-25.md`;
- 499 to 844 in `Completed/Plan-Of-Record-2026-12-05.md`.

Code comments and `CLAUDE.md` cite decisions by number across plans, so this plan continues at 845 and never restarts the numbering. A row drafts its decisions after `v2`'s last and renumbers them at its head.

The owner's answers are numbered apart: 1 to 554 in `Owner-answers-2026-11-29.md`, and from 555 in `P-answers.md`, both in the orchestrator's side-session notes.

### The owner's word of 2026-12-12

845. **A plan of record for the next version** (the owner's own word, unasked, read at 22:21:10 UTC): "after the issues are filed, let's create a new plan of record to address the open issues systematically, keep watch for upstream corrections, and support development of the web edition. the next version will probably be numbered 1.1.1 and be timed for just after the office of the historian releases a new volume or adds additional documents to a partially published volume." This file is that plan.

846. **R12's full index is kept** (answer 552, "Keep R12's index", 19:18:36 UTC). It is `~/Library/Caches/frus-mac-check-r12/home/Library/Application Support/FRUSExplorer/frus.db`, with its `-wal` and `-shm`.
    - The app built it itself, at index version 78, from 1865's code: 553 volumes, and 193,162 cross-references, 86,922 of them with a page resolved and 34 broken.
    - It is deleted only on the owner's word. A row that needs a full index clones it (`cp -c`) and never opens it in place.

847. **The findings kept for after 1.1 are 52 issues, #2210 to #2261** (answers 553, "Take all four", 22:06:04 UTC, and 554, "File all 52", 22:16:02 UTC).
    - The choices: one issue for each finding, naming the row it could join; R11's six UI-test fixes as one checklist (#2251); #1620's return as an issue of its own (#2253); and the findings of unclear status filed too.
    - The orchestrator filed them from 22:17:11 to 22:21:32 UTC, and read each one back. This carries out decision 830.
    - The question of a newly published volume is not filed. It stays in the plan (§3, *A reader who holds the whole series*).

848. **The app tells its readers when the Office has published** (answer 556, the owner's own word, unasked, sent at 23:01:29 UTC): "Include in the plan a way for the app to inform users of a new volume's release or new documents added to previous partial release. This notification should appear beside the surface that currently invites readers to resume reading the last-opened document. The notification should be dismissible, and not reappear after the user has dismissed it. Perhaps the same notification surface could be used to flag new and upgraded features in future releases."
    - It is row L133. It moves to Wave 1, so that 1.1.1 never goes out without it.
    - It takes the place of the three lines this plan's draft proposed for Settings' *Keeping Current*.

849. **The notice comes with the app's updates** (answer 557, 23:27:57 UTC). The owner's choice, "With app updates", over the recommendation, which was to show it as soon as the Office publishes.
    - Each version carries a note of what it brings: the Office's new volume or added documents, and later new and improved features.
    - So D-1 stands (`New-Volume-Release-Plan.md` §11): from the Office's publication to the app's update, the app says nothing of it, and §3 keeps that time short.
    - The app asks GitHub for nothing it doesn't ask for today, so the Privacy Policy stands.

850. **1.1.1 holds nothing more, with two exceptions, and what needs a re-index comes last** (answer 555, 23:34:19 UTC): "Nothing more unless new issues are opened that require a re-index or the Office's next publication is delayed into 2027. Current issues that require re-indexing should be batched together late in the plan. If everything that doesn't require a re-index is finished before the next release, present me with a decision at that time about whether to incorporate the additional work and the user-facing re-indexing"
    - What needs a re-index is Wave 6: two rows, after all the others.
    - The orchestrator puts that decision to the owner at the first of three things: every other row has merged and the Office hasn't published; January 1, 2027 comes and it hasn't; or a new issue needs a re-index.
    - On January 1 the limit on features lifts too, so the question then names them (§6).

851. **Whether a finished 1.1.1 waits for the Office is decided when it is done** (answer 558, 23:40:49 UTC): "I will decide when 1.1.1 is done, including re-index rows, if it should wait or not." The recommendation was four weeks from the day its candidate is checked.
    - Wave 6's question still comes first (decision 850). If the owner takes it, 1.1.1 is done once those rows are in and checked.

852. **For the web edition, only what happens today** (answer 559, 23:46:20 UTC): "Only what happens today". The recommendation was to make its requests for the shared code rows here.
    - Its sessions write what it needs, as pull requests for the owner to merge. So row L141 leaves this plan, and its issue, #2197, stays open for them.
    - Sessions here keep `CLAUDE.md`'s four rules. They also go on posting a note on each merged pull request that changes shared code, as they have since November.
    - `CLAUDE.md` stays as it is, so question 4 falls away.

853. **The watch runs on GitHub, daily** (answer 560, 23:52:02 UTC): "On GitHub", as recommended, over reading the corpus only in sessions, or a daily task on this Mac.
    - It keeps one public issue in this repository. It comments there only when the Office publishes, or when the app owes a fix at once.
    - The owner reads the issue's text before it is turned on (L127).

854. **#1972 and #2196 are closed** (answer 561, 23:54:40 UTC): "Close both", as recommended, #1972 as not planned and #2196 as completed, at 23:54 UTC. Each has a comment whose text the owner read first.

855. **`LICENSE` gets Apache's own text, with the copyright line kept** (answer 562, 23:59:32 UTC): "Replace it", as recommended.
    - The file is headed Apache License 2.0, but its terms are about 300 words shorter than Apache's, with 23 differences, and have been since Session 01. The sentence that ends the patent license for anyone who sues over patents is one of the things missing.
    - It lands in R13's pull request, once 1.1 is released (§9).

856. **This plan lands at once, before 1.1 is released** (answer 563, 00:08:56 UTC on 2026-12-13): "Merge it now", as recommended. It changes documents under `Planning/` alone, and `1.1-release` stays on `a07411b7`. Nothing else lands until then (decision 510).

### Put to the owner with this plan

Put one at a time on the evening of 2026-12-12. All nine are answered, and the plan is written to the answers.

| # | The question | Recommended | Answered |
|---|---|---|---|
| 1 | Beyond the notice (848), what may 1.1.1 hold? | Fixes and the Office's documents only | Nothing more, with two exceptions; what needs a re-index comes last (850) |
| 2 | How long does a finished 1.1.1 wait for the Office? | Four weeks from the day its candidate is checked, then the owner decides | The owner decides when 1.1.1 is done (851) |
| 3 | What does supporting the web edition cover here? | Its asks of the shared code as rows; a hand-over after each merge that changes shared code; a tag and its three-volume export at each release | Only what happens today (852) |
| 4 | `CLAUDE.md`'s two sentences that say otherwise | Reworded, if question 3's answer needs it, with the exact text shown | Not needed (852) |
| 5 | Where does the watch run? | A daily check on GitHub, in this repository, which keeps one standing issue | On GitHub (853) |
| 6 | Does the notice appear when the Office publishes, or with the app's updates? | When the Office publishes | With the app's updates (849) |
| 7 | Close #1972 and #2196? | Yes: both are done | Both closed (854) |
| 8 | `LICENSE`'s text | Replace it with Apache's own, keeping the copyright line | Replaced, in R13's pull request (855) |
| 9 | Does this plan land before 1.1 is released? | Yes: it changes documents alone | Yes (856) |

### This plan's own choices

They are the planning session's, and the owner can change any of them.
- **A row is one screen or one file's worth of fixes.** Two rows then seldom meet in a file, and one check by hand covers a row. The issues' own suggestions are followed, with three changes:
  - #2256 goes with the release runbook (L128), whose tool it mends, and not with L105's other findings;
  - #2257 waits for the re-index (Wave 6);
  - #2235 and #2229 are apart. The first is in files Chronology's row opens. The second is in 92 files, and goes near the end.
- **A correction is read within a day and taken in at the release** (§2). Nothing made from it reaches a reader before then, and each taking-in re-measures the same tests. A correction the app would show wrongly is the exception.
- **R13's debts to the repository land as a pull request of R13's own,** the first after 1.1 is released: the paste kit, the entry sheet, the listing draft and Home's new question. R13's session made those texts and is open until then, so a second session would only re-read them.
- **If the Office publishes early, its documents don't wait for the fixes** (§3).
- **1.1.1 is released no earlier than the Office's own date** for what it brings (§2, R17).

### L126's, 2026-12-13

*The owner's answers 567 and 571, then the row's own choices, which the owner can change.*

D-L126-1. **A zoomed map figure's caption opens with the part it shows** (answer 567, "Use the first", at 01:53:32 UTC on 2026-12-13, the recommendation, over the *Timeline* caption's pattern and over the old opening with a sentence added). It settles what answer 550 put off.
    - ***Meaning*:** "The figure shows part of the map, with 21,085 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026."
    - ***Cross-References*:** "The figure shows part of the graph, with …", then "It draws lines to show the cross-references that are established in editorial annotation."
    - **Under a scope with documents outside the figure,** the scope's sentence ends "…, and shows 874 of them." With all of them outside, it is "This figure does not show the 963 documents in …, so it colors none." The owner saw both with the question and changed neither. The graph's say "colors and labels".
    - **A figure of everything keeps its caption.**

D-L126-2. **Three more lines of a zoomed figure go in as drafted for now, and a future Copy row revisits them** (answer 571, at 02:58:14 UTC on 2026-12-13, in the owner's words: "Use L126's three lines for now. A future Copy row should revisit these revisions in the context of other updates to how the app handles user-facing text on screen or exported outputs.").
    - **A slice's caption:** "The figure shows part of the layout, with 61,935 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026."
    - **The map's frame line,** in the method kept inside the image's file, gives the documents in view beside the size of the view: "… grid units in view, with 21,085 of the map’s 314,616 documents".
    - **The graph's frame line,** which its method didn't have: "Frame: the figure shows part of the graph, with …", and where that part is on the graph's own grid. Of everything, it is "Frame: the figure shows the whole graph."
    - **The map's frame line still says that its numbers are recorded "so this exact view can be restored",** and the app has no place to enter them. The recommendation was to correct it now. It wasn't one of the three lines, so it stays, and goes to the same Copy row.

D-L126-3. **An export's time is set where its file is made** (#2212; the row's own choice). `SeriesExportBox` sets it as it writes the CSV or draws the figure, whatever time the statement came with, and the file's name takes its date. *Archival Analytics* had its own copy of the box's two functions, so it hands its exports to the box now, and one test drives the one place all fifteen charts pass through.

D-L126-4. **A CSV's method line is a row of two cells, `#` in the first and the line in the second, quoted** (#2216; the row's own choice).
    - **The mark isn't inside the quotation marks,** because R, pandas and DuckDB skip a line only where the mark is its first character. `"# the line"` in one cell would have mended the spreadsheet and broken the script.
    - **An empty line stays `#`.** A line break inside a line, which a research question can hold, is written as a space: what followed it would begin a line with no mark.
    - **A cell of the table that holds a `#` is quoted,** so that a script told to skip comments doesn't cut its row short.
    - **One function writes them for both files,** the charts' and the query log's method appendix.

D-L126-5. **A CSV writes its numbers one way in every region** (#2216; the row's own choice, from the issue's *Expected*, which is wider than Keyness): 0 to 9, a point for the decimal, nothing between the thousands, and a percent with its sign (`42.3%`).
    - **On screen** a decimal and a percent keep the reader's region. A year or a count in *About the Series*' tables is written in 0 to 9 there too, as every other chart's table writes it; only a region with digits of its own sees a difference.
    - **The trade-off:** where a region writes decimals with a comma, a spreadsheet may have to be told that the file uses a point. Both manuals say so.

D-L126-6. **A figure shows the whole map or graph where every document is in view** (#2213; the row's own choice). It is counted from the places the picture is drawn from, and not read off the camera.
    - **So a small zoom that leaves nothing out is still the whole,** and the words can't give a count the picture doesn't hold. `SemanticMapExport.FigureFrame` does the counting, so every host must give it the places.
    - **It mends a sentence that could never print.** The map's method says "the entire map is in frame" for a view 32,768 grid units each way, and the app frames the map at 30,000.
    - **What else follows it:** "It names only their regions." is left out where the figure names none, and a small set's markers are explained only where the figure shows one.

D-L126-7. **An exported file is named for the reader's own day** (found in this row; the orchestrator's yes at 02:51 UTC on 2026-12-13, provisional until the owner says otherwise). No issue was filed.
    - **The day was UTC's,** in 1.0 and 1.1, so a chart, a map or a word cloud exported after 7 PM in Washington in winter carried the next day's date in its name. What the file says inside was right.
    - **The name keeps its form,** `FRUS-Analytics-…-2026-12-12.csv`, whatever calendar or digits the reader's region uses, so that names sort.
    - **It names the moment the plate prints.** `filenameStem` has no default date any more, so each caller passes its own statement's, and a word cloud's caption, metadata and name come from one statement.

D-L126-8. **Under a scope, a region's documents and eras are both counted in the scope, and every region that holds one of its documents is listed** (found in this row; the orchestrator's yes at 06:39 and 06:43 UTC on 2026-12-13, provisional until the owner says otherwise). No issue was filed.
    - **What was wrong, in 1.0 and 1.1.** The regions' CSV gave a region's documents in the scope beside its eras' counts for the whole series, and VoiceOver's list named the era that held most of the whole region: in Truman's term it said "8,735 documents, mostly 1900–1944" of a region where 8,684 of them are from volumes of 1945–1990. Over the 107 subseries it named the wrong era for 244 of 1,736 regions, and over the 26 presidents' terms with documents on the map for 104 of 704. Both also left out every region with one to four of the scope's documents, without a word.
    - **Five documents are still what a name on the map needs.** The table and VoiceOver's list take every region with one.
    - **The list's opening line counts the scope:** its documents in the regions listed, and its documents that stand between regions. It gave the whole series' two counts.
    - **"Mostly" needs more than half.** A region whose eras are tied, or that has one document, is given no era.
    - **A row of the list selects its own region, or a document in it.** It selected whatever the map draws at the region's center, which under a scope is often nothing, and can be another region's name or document. Where it is either, the row opens its own region's card.
    - **Choosing a region on the map still gives the region as the series has it,** on purpose: its card says "in the series", and gives the scope's count beside it.

D-L126-9. **The cross-references' export says where its citations are counted from** (found in this row; the same yes, provisional, and its wording is the owner's to decide). Under a scope, the table of the most-cited documents and the graph's figure said that "every count in this export is taken inside that scope". A document's citations are counted from the whole series, as the owner decided in answer 304 and the figure's own lines say.
    - **The table, for a scope of volumes:** "The current scope covers 10,476 of them, and this table lists the most cited of those. Their citations are counted from the whole series, not only from these documents."
    - **The table, for a tag, a set or a president's term:** "This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents.", and then the scope's own sentence.
    - **The figure** gives the scope's count, "The current scope covers 10,476 of them.", or the scope's own sentence.

D-L126-10. **The semantic map's exports claim no more of a scope than is true of them** (found in this row; the orchestrator's yes at 06:53 UTC on 2026-12-13, provisional, and its wording is the owner's to decide). The regions' CSV and the figures of the map and of a slice said the same of every count, over a line that counts the whole map's 140 regions.
    - **The CSV,** whose own rows are the scope's now: "The current scope covers 10,476 of those documents, and this table counts only documents inside it.", or "This table counts only documents inside the current scope.", and then the scope's own sentence.
    - **A figure** gives the scope's count, "The current scope covers 10,476 of those documents.", or the scope's own sentence.
    - **The *Timeline*'s export keeps the old sentence,** which is true of every count in it.

### Rules that still bind

**The queue**
- One pull request lands at a time. The orchestrator squash-merges once A and B pass, the branch holds `v2`'s head, and its session recorded its Mac runs. That was the last mandate (answers 200 to 205), and it doesn't carry over by itself: the orchestrator asks the owner for it again before the first row starts. GitHub's auto-merge stays off. `v2` is merged into a branch normally, never `-s ours`.
- One fresh session for each row, started from its brief here and its issues, and ended at the merge.
- **`v2` could be released at every merge.** A row lands whole, or it waits.
- **Nothing lands until 1.1 is released** (decision 510), but this plan (decision 856). A row can be developed before then, on its branch.

**A row's work**
- **It shows its defect first** (decision 183): a failing test, or the defect seen in 1.1 (1865), before it changes anything. A claim that doesn't hold is reported, and the row goes on without it.
- **A finding is offered, not taken** (decision 183). A brief's *Also meets* names unfiled findings in the row's own files. The row takes one only if it is a few lines in code the row already changes, and says so in its pull request. A finding becomes an issue on the owner's word.
- **No index version and no new stored property on a `@Model`** without the owner's word. Either would change what 1.1.1 asks of a reader (decision 850).
- **Tests are scoped while developing.** The landing set owes the rest, in one `Scripts/heavy.sh` call: `swift build --target FRUSCoreKit` and `swift test` where the diff names package input, build-for-testing with the OS pinned, the unit target (`-only-testing:FRUSExplorerTests`), the Mac build and `Scripts/check_repo_hygiene.py`.
- **Shared code:** `CLAUDE.md`'s four rules, and after the merge a note for the web edition on the row's own pull request.
- **The app's text** follows `.claude/rules/copy.md`. A new sentence goes to the owner, read with real values. A row edits the manuals where it changes what they describe, and keeps the *AI Generated* notice (decision 94). It re-points the EditableContent ranges it moves. A test that pins language is a reminder, not a bar (decision 9).

**House rules,** which the orchestrator passes to each row
- One heavy job at a time on this Mac, through `Scripts/heavy.sh` (`CLAUDE.md`). Start no build from empty under about 40 GB free.
- Never `devicectl --remove-existing-content` on a device. Never launch the installed Mac app or `open frusexplorer://`; use the check copy. Never drive the owner's TestFlight apps, and never enter credentials.
- Never sign the shared iPhone 17 simulator (iOS 27.0, UDID `80CF0F18-4AA2-4F46-93D0-6821B64E2C47`) into iCloud. Never launch the app on a cloned simulator before installing it there.
- A keyed or metered harvest (the National Archives', for one) needs the owner's confirmation first. So does a download, with its file, source and size.
- Delete only regenerable build products. Never delete source, uncommitted work, shared caches, the owner's caches or the two kept indexes: decision 846's, and `~/Library/Caches/FRUS-Explorer/l91/runs/full-l91-ios/frus.db` (v77).
- Anything posted outside this Mac needs the owner's word and the exact text: issues, comments, closes, labels, tags. There are two exceptions: the web edition's note on a merged pull request, as today (decision 852), and the watch's issue, once the owner has approved its text (decision 853). **Nothing links one of the Office's pull requests outside a code span** (decision 706), and nothing is posted to HistoryAtState/frus without the owner's word.
- Archives, uploads, tags and shard pushes are the owner's. Never deploy or reset the CloudKit schema. Never run CI by hand.
- Don't touch the owner's main checkout without their word.
- The website never mentions the web edition (decision 844).

---

## 1. The rows, in landing order

Each issue's body holds its cause, its lines and its fix, read at `906b6915`. A brief here holds what the issues don't: what else the row meets, what it asks the owner, and what it must show.

**Where an issue and the plan before this one disagree, the issue is right.** Drafting the issues corrected these claims of that plan's §3 and of R12's guide:
- History's *1 results* is at `HistoryView.swift:390–391`, not in the session log.
- *Configure* breaks in three, not two.
- Kennedy's 20 rows hold three of his five codes.
- #2024 is closed.
- The lines cited for F1, F5, F18, F19 and F22 had moved by a few.

| Row | Issues | What it mends | Asks the owner | After |
|---|---|---|---|---|
| **Wave 1** | | **The owner's five, and the ground for the Office's release** | | |
| L124 | #2210, #2242 | Search's Person filter finds the person | A saved search that holds a code | — |
| L125 | #2211, #2214, #2234, #2232 | The Mac's windows keep their places, names and contents | — | — |
| L126 | #2212, #2213, #2216 | An export says when it was made and what it covers | A sentence | — |
| L127 | — | The watch on the Office's corpus (§2) | Its issue's text | — |
| L128 | #2256 | The Office's release, rehearsed (§3) | — | — |
| L133 | — | Browse says what a new version brings (848, 849) | Its words, its place, and a reader's other devices | L125, L128 |
| **Wave 2** | | **Search, Chronology and the volumes' state** | | |
| L129 | #2223, #2226, #2227 | Search says what it looked for, and where | A sentence | — |
| L130 | #2218, #2224, #2225 | Collocates, Facets and the Concordance | Where a note goes | L124 |
| L131 | #2222, #2236, #2237, #2235 | Chronology on the Mac, and counts without commas | — | — |
| L132 | #2230, #2231 | The Corpus Browser shows a volume as it is now | — | L125 |
| **Wave 3** | | **Collections and the first run** | | |
| L134 | #2217, #2219, #2221, #2228, #2249, #2241, #2254 | What a collection prints, and a send to Zotero | Two sentences and a choice | — |
| L135 | #2220, #2233, #2238, #2240 | The Mac's Collections window, and the first run | A sentence | — |
| **Wave 4** | | **iPhone and iPad, figures, Source Explorer** | | |
| L136 | #2215, #2243, #2244, #2259, #2261 | Bars and titles on iPhone and iPad | A line, and two details | — |
| L137 | #2239, #2245, #2246 | Three figures that don't say what they show | A choice and a sentence | — |
| L138 | #2255, #2258 | Source Explorer's two letters and a despatch | — | — |
| **Wave 5** | | **Sweeps, last because they open many files** | | |
| L139 | #2229 | Counts of one | — | L124, L132, L136 |
| L140 | #2260 | The warning color | The color | L139 |
| **Wave 6** | | **What needs a re-index, if the owner takes it (decision 850)** | | |
| L143 | #2145, #2250 | A whole-library re-index takes less time | An iPhone and an iPad, for a run each | The owner's decision |
| L144 | #2257 | Ten dates, and the central files footnotes cite | — | L143 |
| **Beside the waves** | | | | |
| L142 | #2091, #2193, #2247, #2248, #2251, #2252, #2253 | The UI tests and their runbook | — | Before R14 |

**Where rows meet.** By the files the issues cite, most rows change files no other row does, so a wave's rows can be developed side by side. The exceptions set the last column:
- `MainWindowView.swift`: L125, L133.
- `New-Volume-Release-Plan.md`: L128, L133.
- `MacCorpusBrowserWindow.swift`: L125, L132, L139.
- `IndexingPipeline.swift`: L124, L130, and both of Wave 6's.
- `SearchFilterView.swift`: L124, L139.
- `ResearchView.swift`: L136, L139.
- `QueryMethodAppendix.swift`: L126, L139.

### Wave 1

**L124. Search's Person filter finds the person** (#2210, #2242). Medium.
- **Start from** the kit's `PersonMentionStore.rollupsMatchingName(_:limit:)` (`:706`), which Person Analytics' picker uses: the people whose name matches, most mentioned first. A pick then sets what Facets' *People* sets (`personRollupId`, `personLabel` and `personAnchor`). Both chips already prefer the name when there is one.
- **Asks the owner:** what becomes of a search saved with a code alone. `SavedSearch.parametersData` keeps it whole, so it would go on running as it did, and 4,309 of the index's 16,421 codes stand for more than one person.
- **Shows:** two people of one name told apart in the list; one person found whole under two codes; and a code that stands for two people finding only the one picked. In the kept index, Kennedy has 4,147 documents in 58 volumes, and Adenauer 2,022 in 55.
- **With it:** #2242's *5 selected*, in the same view, and both manuals' sentence on the filter.

**L125. The Mac's windows keep their places, names and contents** (#2211, #2214, #2234, #2232). Medium.
- **One trap the issues don't name.** `MainWindowView.bringMacWindowToFront` raises the first window whose identifier equals an id or begins with it (`:624–668`). So once all 22 window groups have ids, asking for one could raise another whose id merely starts the same way: the Research window is `frus.research`, and `frus.researchGuide` would answer to it. Either no id begins another, held by a test over the declared ids, or the helper stops matching beginnings.
- **After the update, each window whose group gains an id opens once at its default size and place,** since the saved one is under the old name. The TestFlight notes and *What's New* say so in a line.
- **#2232 last.** Its likely fix is the app delegate's, as for Handoff (decision 471). If it isn't small, the row offers it on.
- **Shows:** a second look-up with the first window open, and each window after a quit and reopen, in the check copy. The iPad's half is a restart with a tool window open, the owner's, in R14's pass.
- **A record that didn't hold:** #754's M-21 says a Mac relaunch reopens windows in place. The main window doesn't.

**L126. An export says when it was made and what it covers** (#2212, #2213, #2216). Small to medium; shared code.
- **Asks the owner:** the sentence for a zoomed figure, which answer 550 put off to this version's copy.
- **Also meets:** the method appendix's CSV splits across a spreadsheet's columns as #2216's does, since its `#` lines hold unquoted commas (found in W2, never filed). It is the same fault in a second writer.
- **Shows:** a date read from a file exported after its chart was drawn, and the proofs under `Docs/EditableContent/Proofs/`, written again by `ExportProofTests`.
- **Record (2026-12-13, `claude/l126-export-statements`).** From `v2` at `914354a5` (#2262), in the worktree `quizzical-elbakyan-8ea54e`, on the owner's answers 567 (D-L126-1) and 571 (D-L126-2). Commits: `aec04fed` and `f88fe841`, the gaps shown first; `8a9b1807`, the time; `563f5b42`, the CSV; `beab466c`, the zoomed figure; `bac4e3ba`, the tests and the proofs' builders; `bed3e18f`, EditableContent and the manuals; `e8331658` and `9f7472bc`, the proofs; `21eba2ff`, the graph's frame line and the proofs' copy of the app; `fc9ca92d`, the proofs' word count; `95a65d68`, `60c25ede` and `5c88489d`, the proofs' key names; `06e68f93`, the file name's gap; `ce444b2a`, its mend; `ea787255`, the time tests made steady against another suite's change of time zone; `70c445e3`, the proofs' README; `da832ed0`, the proofs again; then three that can each be dropped, `c3974c09`, a scope's regions, `e716eec0`, the cross-references' sentence, and `73c09b98`, the semantic map's; then this record. Nothing is pushed.
    - **The time** (#2212): `SeriesExportBox` sets the statement's time as it makes the file, and *Archival Analytics* uses the box, whose two functions it had copied (D-L126-3). **There is no sixteenth chart.** The fifteen are eleven in *About the Series*' four dashboards and four in *Archival Analytics*. Every other export makes its statement when it is pressed.
    - **The CSV** (#2216): a method line is a row of two cells, and one function writes the charts' and the query log's (D-L126-4). Every number has one form in every region, not Keyness alone (D-L126-5).
    - **The zoomed figure** (#2213): a figure counts what it shows, and its plate and method say when it is a part (D-L126-1, D-L126-6).
    - **A file's name** (found here, D-L126-7): the day in it was the day in UTC. No other export has the fault: the two that write a day with no time, a Zotero item's access date and an untitled collection's name there, read it in the reader's zone.
    - **What an export says of a scope** (found here, D-L126-8 to D-L126-10, each provisional). A scope's mask counts its regions' documents by era, and the regions' CSV, VoiceOver's list and its opening line all read that count. Five exports had said that every count in them is inside the scope; each says what is true of it now. The *Timeline*'s figure and CSV keep those words, since they are true of both. The owner has the five texts as one question.
    - **On a Mac:** no changed line sits in a platform's own branch, so the iPhone's files speak for the Mac's, and the Mac build compiles the same code.
    - **The gaps, shown first** (decision 183):
      - the kit, to 01:55:56 UTC: 37 tests in 5 suites, 5 issues in 4 tests: the method lines of the charts' file and of the query log's split, a Keyness with a comma, and the map's figure "covering all" from inside a zoom, with a method that doesn't say the entire map is in frame when it is. The graph's statement took no frame, so it could say nothing else at any zoom;
      - the app, `ExportTimeTests` at `f88fe841` on the iPhone 17 under iOS 27.0, to 02:11:58 UTC: 2 tests, both failed, 6 issues: a CSV, a figure's plate and its metadata each gave the time their chart was drawn;
      - the app, `AnalyticsExportDeliveryTests` at `06e68f93` on the same simulator, to 03:13:59 UTC: 5 tests, one failed: a file exported at 11:30 PM in Washington was named for the next day;
      - a scope's counts, printed by the kit at `da832ed0` (to 07:21:33 UTC) and again by the new code (to 07:24:11 UTC), by a suite that is not committed. In Truman's term the regions' table had 98 rows, and in none did the four eras add up to the row's documents. It has 118 now, and all of them add up.
    - **Who reads these files back:** nothing of the app's. It imports JSON, and no tool, script or guide in the repository reads a CSV's `#` lines. `tools/map-film/README.md` reads them from `provenance.txt`, a text file whose form is kept.
    - **Read back from the app** (the iPhone 17 under iOS 27.0, the app's clock set to Honolulu's): 15 files at `5c88489d`, to 06:30:08 UTC, and 15 on the last three commits' code, to 08:33:15 UTC. Five CSVs, nine PNGs and a PDF came first: the archival ranking and the provenance chart; the map whole, zoomed and on a tag, with its regions; a slice whole and zoomed; the graph on a tag; and a word cloud. Then six CSVs and nine PNGs: the whole graph; the map and its regions on a tag of three documents; the map, its regions, the graph and its most cited in Truman's term and over the 27 volumes of 1961–63, with the *Timeline*'s table over those; and a slice, whole and on the tag.
      - Each prints the minute it was made, not the minute its chart was drawn: the ranking was drawn at 8:13 PM and says 8:15. Each is named for the 12th, Honolulu's day, where UTC's was the 13th.
      - A strict reader finds every method line of every CSV whole, in one cell beside its `#`, and no number with a comma. macOS's own reader, Quick Look, shows the same of the query log and of a table of regions.
      - A zoomed figure's count is the data file's own for the same frame, counted again by a script that shares no code with the app: 10,724 on the map and 1,335 on the graph; and in Truman's term 10,783 on the map, 7,342 of them the term's, and 1,335 on the graph, with 72.
      - Every row of the five tables made under a scope, 383 in all, is that script's, in the same order: the regions' on the tag (1), in Truman's term (118) and over 1961–63 (64), and the most cited in the last two (100 each). The four eras add up in all 183 rows of regions. What VoiceOver read under the three scopes is the script's too: the opening line, the number of regions and the first rows.
      - A figure of part of the map with two of the tag's three documents says "and shows 2 of them", and one with none, "This figure does not show the 3 documents tagged “UI Test Tag,” so it colors none."
      - The exports that changed their words under a scope print the new ones, and the *Timeline*'s table keeps its own.
    - **The query log 1.0 made,** of 2026-11-21, was the CSV's real *before*: 25 rows of four widths, eight method lines split across two or three cells. The same file made by the app at `da832ed0` has 14 rows of three widths: one cell for an empty line, two for a method line, which is whole, and the table's twelve.
    - **EditableContent:** 20 blocks added, one retired, 7 notes changed, 209 ranges re-pointed, and a bullet in the Amendment Log. **The proofs:** ten written again. `semantic-map.md` and `series-cross-references.md` gain a figure of part of the map, the slice and the graph, and a scope of volumes.
    - **The plates' length,** by `proof_metrics.py`: 96 to 99 words for a zoomed figure with no scope, 103 for a zoomed slice, and at most 127 with a scope, against 100 and 125. Over a scope of volumes, the map's and the graph's are 111 each.
    - **The manuals:** what a CSV holds and how to read it, the map's export, and the maps' short plate. Both had said that Numbers, Excel, R and pandas skip `#` lines by themselves. None does unless told.
    - **Captures:** none stale. No capture shows a map's or a graph's figure, an exported CSV or a file's name.
    - **Files beyond the issues' own,** told to the orchestrator: in the kit, `ChartInspectorData`, `ChartInspectorAdapters`, `ArchivalNetworkData`, `SemanticMapFraming` and `SemanticMapMarkers`, `QueryMethodAppendix`, which the go message named, and for a scope's counts `SemanticMapLens` and `SemanticMapLabels`. In the app, `SemanticMapFrameSequence` and `SemanticMapSpikeView`, and for the file's name `AnalyticsExportDelivery`, `AnalyticsView`, `PersonAnalyticsView`, `CrossReferenceAnalyticsView` and `WordCloudView`.
    - **What this row found:**
      - the map's method could never say that the entire map is in frame, since it tested for 32,768 grid units where the app frames the map at 30,000; mended (D-L126-6);
      - a small set's markers were explained on a figure that shows none of them; mended;
      - a proof named a string for a sentence that a longer string wrote: the zoomed figure's sentence opens as the whole figure's does, so its proof named both. Mended in the proofs' matcher, which takes 35 such names out of seven proofs, five of which this row's text doesn't touch. The screens' proofs had a rule of their own for it (Copy-6m); their 313 texts read the same by the shared one, so the copy is gone;
      - the map's method says its numbers can restore the view, and the app has no place to enter them (the orchestrator's); it goes to a Copy row (D-L126-2);
      - with a scope on, seven exports said that "every count in this export is taken inside the current scope", and it is true of the *Timeline*'s two alone; mended, provisionally (D-L126-9 and D-L126-10);
      - behind one of them, a fault in the numbers and not the words, in 1.0 and 1.1: a region's documents in the scope stood beside its eras' counts for the whole series. VoiceOver's list read the same pair, and named an era that most of a region's documents in the scope are not from for 244 of the 1,736 regions over the 107 subseries, and for 104 of the 704 over the 26 presidents' terms with documents on the map; mended (D-L126-8);
      - a row of that list could select another region's document or name, or nothing, under a scope; mended with it;
      - the app's own files showed a mistake in this row's proofs: their scope of volumes held the three volumes of 1961–63 that the proofs' device has indexed, and gave the caption no count of volumes. The map's *By Subseries* takes every volume of the subseries, 27 here, whatever the device has indexed, and its caption counts them. The proofs' scope is made by the scope bar's own rule now;
      - left alone, and in 1.1 as well: a figure of the cross-references under a scope says that it "colors and labels" the scope's documents where it is zoomed to a part that holds none of its labels;
      - left alone: `ChartInspectorAdapters.wholePercent` has no caller; two EditableContent notes have been out of date since Copy-5 (08's on the map's short plate, "A slice's figure keeps the method above", and 05's, "The cross-references' coverage sentence is the semantic map's"); and the graph's markers line says "documents on the map".
    - **The development jobs,** each one `Scripts/heavy.sh` call, in UTC:
      - the two on the code before the change, above; a build of the kit, to 02:24:22;
      - the kit's whole suite at `bed3e18f`, 02:34:30 to 02:37:14: 3,838 tests in 472 suites, 10 issues, each a proof it wrote again;
      - the proofs at `21eba2ff`, 02:49:24 to 02:50:42, and at `06e68f93`, with the file name's failing test, 03:07:39 to 03:14:01;
      - the Mac build at `5c88489d`, 03:40:18 to 03:41:32: exit 0, 779 compile steps, the two known warnings alone;
      - at `5c88489d`, 04:39:33 to 04:50:22: the kit's whole suite, 3,841 tests in 473 suites, 7 issues, each a proof it wrote again, whose 54 tests then passed; and 123 unit suites on the iPhone 17 under iOS 27.0, 1,224 tests, 1,223 passed and one skipped, the film's frames, which run only on request;
      - the app's own exports at `5c88489d`, 06:12:00 to 06:30:15, and at `da832ed0`, 07:06:23 to 07:17:00, of which the query log's two files and the whole graph's figure are used here;
      - the three provisional commits' code, 07:23:42 to 07:26:42: the kit's whole suite, 3,848 tests in 474 suites, 2 issues, each a proof it wrote again, whose 54 tests then passed; and the Mac build, exit 0, with the two known warnings alone;
      - the same code, with the two proofs' new sections in the others' form, 07:45:45 to 07:56:05: both proofs written once more, after which the kit's suites for the proofs and the maps' statements passed, 200 tests in 19 suites; and 124 unit suites on the iPhone 17 under iOS 27.0, 1,233 tests, 1,232 passed and one skipped, the film's frames;
      - the app's own exports on the same code, 08:16:43 to 08:33:40: three UI tests that are not committed, all passed, for the 15 files above;
      - the proofs' scope of volumes put right, 09:15:14 to 09:16:23: both proofs written again, after which the same 200 tests in 19 suites passed.
    - **Owed after the merge:** the web edition's note, on this row's pull request.

**L127. The watch on the Office's corpus.** Small to medium; no app code. §2 says what it must report.
- **A classifier,** `tools/corpus-watch/`, standard-library Python: given two commits of the corpus, it lists each volume that changed and how, by §2's table.
- **The Office's files say a good deal themselves.** Every volume's header gives its status, and all but one its date. In the three volumes published in part it gives each chapter's as well, and a chapter still to come is in the file by name, as a `chapter-pending` division. So the report can name the chapter and its date, and not only say that a file grew.
- **Shown first on history with a known answer:** the eight volumes published since August 2024, the 47 documents restored on 2026-10-09, and the corrections of September to December 2026.
- **Then it is set up on GitHub** (decision 853). The web edition's repository has watched `v2` this way since its S12a, with one standing issue that each run updates, so that workflow is the model. The text it would post is shown to the owner before it is turned on, and its first run is made by hand, to see that the notice reaches them.
    - GitHub starts a scheduled run late: half of that watch's 50 runs since 23 October began more than nine hours after the time set for them. But no two were more than 31 and a half hours apart, which is soon enough here.
    - It turns a schedule off after 60 days without activity in the repository.

**L128. The Office's release, rehearsed** (#2256). Medium; documents, one Python tool, and about two hours of the lock.
- **The runbook brought to today.** `New-Volume-Release-Plan.md` was last rehearsed on 2026-11-26, at index version 76 (L28). Since then the index is at 78, and the series maps joined the chain (its step 12a). Its §3 also gives the person roll-up's version as 10, where it is 15. Its D-c0 says five volumes' vectors lag the corpus, and none has since the store was made again on 2026-10-15. Its D-c3 says an earlier version scores a volume whose shard it refuses "from the bundled tier alone", but the code drops that volume from search by meaning and from Related Documents' semantic axis (*dropped, not scored*, in `SemanticQuerySearcher` and `SemanticSimilarityGenerator`). Several line numbers have moved.
- **A path of its own for documents added to a published volume.** The runbook treats them as a correction. §3 here says what differs.
- **#2256 first,** since the rehearsal runs the tool it mends.
- **A dry run with a known answer.** It treats `frus1981-88v16` as though its Venezuela chapter (26 documents) had just been added, and follows the path from the watch's report to the packed files. The corpus at the end is the one the app ships, so every file should match the bundled one byte for byte. Only that volume's vectors can differ, by a few sign bits.
- **Everything goes to scratch folders.** It commits the runbook, its records and #2256. It spends no National Archives quota and pushes nothing.
- **Offers the owner one small change to the app:** that it ask for its shards by commit, as the web edition does, and not from `main` (`SemanticShardFetcher.defaultBaseURL`). Each version would then go on finding the shards it shipped with, as B4 arranged for each generation, and path A's release would need no order on the day (§3).

**L133. Browse says what a new version brings** (decisions 848 and 849; no issue). Medium; both platforms.
- **What a reader sees** after an update: one row beside *Continue reading*, at the top of Browse on iPhone and iPad, and in the Mac's main window when no document is open (`ResumeReadingRow`, drawn by `CorpusView` and `DocumentPlaceholderView`). It shows whether or not there is anything to continue.
  - It names the volume the Office has published, or the chapter it has added to one.
  - A close button dismisses it, or a swipe on iPhone and iPad, and it never comes back.
  - It is a row in the app, not a system notification, so it asks for no permission.
- **What it offers:**

| What the version brings | What the row offers |
|---|---|
| Documents added to a volume on this device | *Update*, which brings them in at once; or the volume, if the reader has already updated it |
| Documents added to a volume not on this device | The volume's page, to download it |
| A new volume | The volume's page, to download it |
| Later, a new or improved feature | The way to it |

- **Where its words come from:** a small file bundled with the app, new, with a note for each version. R15 writes 1.1.1's, with the volume or the chapter by name. The row reads nothing from the network to know what to show. The catalogue has the new file's size and the index has the size of the copy on the device (`IndexingPipeline.indexedVolumeFiles()`), so it can tell whether a volume is still to be updated.
- **Who sees a note:**
  - A reader who updates the app. One note shows at a time, the newest first, so a reader who skips a version still hears what it brought.
  - Not a new reader: their first run marks every note as seen.
  - 1.1 keeps no record of its version, so a device that had already finished the first run counts as one that updated.
- **It goes** when the reader dismisses it or takes what it offers, and never comes back.
- **What stays silent** (decision 849): the days from the Office's publication to the app's update. *Check for Corrections* offers a volume that gained documents in that time, as it does today.
- **What it owes:**
  - a step in the release runbook that writes the note;
  - the manuals' passages on *Continue reading*: the iPhone and iPad manual's lines 227 and 315, the Mac's 221, and the iPhone and iPad Quick Start's 80;
  - a switch that keeps the row out of UI tests and captures, as the tips have. Every suite starts with the first run finished, so each would count as an update, and Browse's first page stands in most of the iPad captures of Browse.
- **Asks the owner:**
  - its words;
  - above or below *Continue reading*, from pictures;
  - whether dismissing it on one device dismisses it on the others. iCloud's key-value storage could carry that with no schema change: the app is entitled to it, and uses it for nothing today;
  - whether 1.1.1 also names the Person filter, which will find the documents it missed (L124).
- **Also meets:**
  - On the Mac, *Continue reading* can't be dismissed. Its *Dismiss* is a swipe, and the Mac draws the row where nothing swipes (read in the code).
  - After an update that adds documents to a volume, Settings says only *Updated*, and *After an Update* leaves them out: the index gives a new document no change date (`auxUpsertDocumentRevisions`), and the list counts only documents that have one (`VolumeUpdateReview.summaries`).

### Wave 2

**L129. Search says what it looked for, and where** (#2223, #2226, #2227). Small to medium.
- All three are the empty state's. iPhone and iPad share one view model and the Mac has its own, so each fix is checked on both.
- **Asks the owner:** the sentence for a search that a filter or a working corpus narrowed.
- **Also meets:** a number typed with a mark (`1945.`) searches nothing, and nothing says so (the 2026-11-25 plan's §5, *Smaller app items*).
- The manuals' §7.2 describes the old message.

**L130. Collocates, Facets and the Concordance** (#2218, #2224, #2225). Medium; shared code.
- #2225's cause isn't known. It is seen first, by resizing the Search window in the check copy.
- **Asks the owner:** where Collocates' definition of *unpriced* goes, of #2218's three ways.
- **Also meets:** Facets is disabled in Meaning mode on iPhone and iPad, where the Mac offers it (the 2026-09-27 audit, never filed).

**L131. Chronology on the Mac, and counts without commas** (#2222, #2236, #2237, #2235). Medium.
- The first three are one window's (decision 829). #2235 joins because most of its lines are in the same file. The copy scan gains a check for a bare count in `Text(verbatim:)`.
- **#2236 starts in a small test app** with one picker and one hover area, to learn whether the fault is the system's.
- **Also meets:** after a change of time zone the chart may draw each bar a day off until *Show* (L102); and the headline counts one way while the list is under its cap, and another once it is over (L56).

**L132. The Corpus Browser shows a volume as it is now** (#2230, #2231). Medium.
- It comes this early because updating a volume is what the Office's release makes a reader do. On the Mac the window then goes on showing the old state.

### Wave 3

**L134. What a collection prints, and a send to Zotero** (#2217, #2219, #2221, #2228, #2249, #2241, #2254). Medium to large; shared code.
- One row, so that the exports' pins (`CollectionRenderingTests`) are taken again once. The Zotero fixes and the change line are apart from the pins, and can be its first commits.
- **Asks the owner:**
  - for #2217, better words, or the kept passages printed again (an exception to decision 281);
  - the Persons Index's sentence (#2228), for which R12 offered one;
  - how a block whose name holds a comma reads in a list (#2249).
- **Shows:** the same collection printed from Chrome's engine and Safari's, as R12 did.

**L135. The Mac's Collections window, and the first run** (#2220, #2233, #2238, #2240). Small to medium.
- Walked in the check copy, with the first run in its last launch.
- **Asks the owner:** the first run's closing sentence on a device that already holds volumes (#2240).
- **Also meets:** the inspector column's *Done* closes the whole Collections window (L84's walk, twice in two; the 2026-11-15 review's MAC-11).

### Wave 4

**L136. Bars and titles on iPhone and iPad** (#2215, #2243, #2244, #2259, #2261). Medium, and partly unknown.
- **Cause first** for all but #2259.
- **#2243, the blank band:** the case to try is one volume's update with a document open. The `TabShellBanner` log has to be read at once: the iPad's sysdiagnose of the next morning held none of the app's lines.
- **Asks the owner:** the account banner's shorter line (#2259); and for #2215, whether the name shows once or twice with the sidebar, and which way the iPad was held.
- **Also meets,** in the same banner and the room kept for it: at accessibility sizes on a small iPhone it leaves 10 to 22 points for Search's results (the review's IPH-6); and an annotation layer's page ends under its top edge (L103).

**L137. Three figures that don't say what they show** (#2239, #2245, #2246). Small to medium.
- **Asks the owner:** for #2239, whether *Distinctive* leaves front matter out on the device, or the bundled reference counts it too. The second changes `CloudVectorsGenerator`, whose run the Office's release makes anyway, so that change lands before R15. It also asks for #2245's sentence.
- **#2246 starts from its cause,** on macOS 27.2.1, with a small chart that has a trailing annotation.

**L138. Source Explorer's two letters and a despatch** (#2255, #2258). Small.
- **#2258 spends no National Archives quota:** the offline `REPARSE_COUNTRY_ROLLS` is taught to read a roll's place as well as its dates. The file it writes, `central-files-index.json`, owes `swift test` and the unit target.
- **Also meets:** 31 of the index's 6,654 country-series rolls still carry one date (9) or two in the wrong order (22), and so answer for days outside their span. L105 brought them down from 561.

### Wave 5

**L139. Counts of one** (#2229). Medium, by count: 240 strings in 92 files.
- **Takes with it** the captions and spoken counts that L103 and L110 recorded in the same list, and *Adds all 0 generated summaries* (the review's IPA-13).
- **Corrects** the list's own header, which still says "303, in 99 files" (line 24).

**L140. The warning color** (#2260). Medium, by count: about 50 uses in 30 files.
- **Asks the owner:** the color, seen beside today's orange on an iPhone and on the Mac, in both appearances.
- **Also meets:** caveats in the system's palest gray, at about 1.8:1 (the review's IPS-2 and IPA-8).

### Wave 6, if the owner takes it

**When it is put to them** (decision 850): at the first of these.
- Every other row has merged, and the Office hasn't published.
- January 1, 2027 comes, and it hasn't.
- A new issue needs a re-index.

**What the question says:**
- **The re-index:** at 1.1.1's first launch every reader's library would index again. For the whole series, 1.1 takes about 20 minutes on an iPhone or iPad, and several minutes on a Mac. A reader who came from 1.0 will have waited through it once already, for 1.1.
- **The work:** the two rows below, and a whole-library run on an iPhone and an iPad.
- **What it mends:** ten documents' dates; 1,434 citations in footnotes, whose central file the index mostly misses; and one whose file it misreads.
- **The web edition:** its server would refuse 1.1.1's exports until its own sessions move its pin.
- **Left out,** the batch goes to the next version as it stands.

**While it is built,** both rows stay on their branches until both are ready, so that `v2` can still go out without a re-index. If the Office publishes meanwhile, the owner says whether 1.1.1 waits for them.

**L143. A whole-library re-index takes less time** (#2145, #2250). Medium; shared code. It changes no stored row, so it owes no index version.
- **#2250 first,** since its cause isn't known: the app's work counted over one re-index on the Mac, with each document donated to Spotlight and without, and with the hold on App Nap kept through the passes that follow.
- **#2145:** two parsers in place of one where a device has the memory, about 6 GB or more. At iOS's settings on the Mac, that took 41% off the time and wrote the same rows.
- **Shows:** time and peak memory for the whole library on an iPhone and an iPad; a full index the same as one parser's, table by table; and the times for the TestFlight notes and *What's New*.

**L144. Ten dates, and the central files footnotes cite** (#2257). Medium; shared code. Index version 79, once.
- **#2257:** ten documents of 1862, dated by their year alone, start on December 31, 1861.
- **Two findings of L72's, never filed,** which the owner's answer takes in:
  - 1,434 clauses in 71 volumes cite a central file with a qualifier before its serial (`396.1–GE/`), and the index holds hardly any of them;
  - one footnote, in `frus1919Parisv08`'s `d5`, stores the Paris commission's class as the Department's.
- **The generators use these rules too.** The date rule has copies in `AdministrationProfilesIndexGeneratorCore` (`DocumentDateExtractor`) and in the series maps' tool, and `ExternalCitationIndexGenerator` reads the footnotes' grammar. Each file they make is made again, beside a control.
- **Shows:** a full index at 79 against the kept one at 78 (decision 846), where every change is one of these.
- **A new issue that needs a re-index joins this row.**

### Beside the waves

**L142. The UI tests and their runbook** (#2091, #2193, #2247, #2248, #2251, #2252, #2253). Medium; test code and documents.
- **Before R14,** which runs every UI suite. It can be developed at any time, and needs simulators more than the lock.
- **#2193** takes the guard the other zone-setting suite has had since S24a: `#if !SWIFT_PACKAGE`.
- **#2247 and #2248 may be the app's.** The row makes a test that can tell, and brings back what it learns.
- **Stale lines to correct:** the runbook's `:524`, which waits on #2024, closed on 2026-11-30; and `.claude/rules/ui-tests.md`'s `:60` and `:75`.

---

## 2. The watch on the Office's corpus

**What is watched,** read-only:
- **HistoryAtState/frus, `master`,** for changes under `volumes/`. It took 60 of them from June 2024 to today. They brought eight new volumes and restored 47 documents. The rest were corrections, and planned volumes' placeholders.
- **The Office's open pull requests that touch `volumes/`,** since each is a change on its way. Seven are open today. All of them change files already there, and none adds one.
    - `HistoryAtState/frus#479` dates 16 divisions, and its whole effect is known: 15 file sizes in `manifest.json` (R10d, decisions 703 to 705).
    - `HistoryAtState/frus#437`, open since May, changes about 450 lines of `frus1964-68v29p1`. Nobody here has read what it would change in the app.
    - Two change a line or three each (`HistoryAtState/frus#438` and `HistoryAtState/frus#467`). The other three have stood open since 2019 and 2021.
- **Two other clocks,** which often run behind a volume: the Office's subject export, which #1696 waits for, and the people registry.

### What a change means

| What changed in the corpus | What a reader of the app already out gets | What the app owes | When |
|---|---|---|---|
| Text, notes or markup in a published volume, with the same documents | *Check for Corrections* offers the volume. Updating it replaces the text and keeps their notes, highlights and tags, and *After an Update* lists what to review. | The volume's old and new files parsed and compared, row by row (the runbook's D-c0). Then its bundled files. | Read within a day. Taken in at the next release. |
| The same, but the app reads the new file wrongly | The update, shown wrongly | A fix, as a row at the head of the queue (R10c was one) | At once |
| Documents added to a published volume | The same offer. The new documents can be read, searched by word, cited and collected at once. They have no place on the maps, no match by meaning and no subjects. | **1.1.1's release,** path A (§3) | The trigger |
| Documents removed | The update. *After an Update* counts the ones that carry their research as no longer in the volume, and keeps what they wrote. | Path A, at the next release | Read within a day |
| Documents renumbered | The update. Research is kept by a document's number, so a note would stay on the number while its document moved. | A reading of how many notes could be caught, put to the owner, then path A | At once |
| A new volume (its file passes 20,000 bytes) | Nothing. The app's list of volumes is built in. The file can be side-loaded, with nothing derived from it. | **1.1.1's release,** path B (§3) | The trigger |
| A planned volume's placeholder, or nothing under `volumes/` | Nothing | Nothing | — |

Both manuals already tell a reader what an updated volume lacks until the app's next version (the iPhone and iPad manual's line 307, the Mac's 290).

**From 1.1.1 on, each version says what it brings** (L133): a new volume, or the chapter added to one, is named beside *Continue reading*. Until a reader updates the app, nothing in it speaks of a new volume (decision 849).

**A file can land before the Office's date for it, and can be taken out again.**
- The header's date was nine days after the file for `frus1981-88v16`, two for `frus1989-92v31` and one for `frus1977-80v27`.
- `frus1981-88v38` came on 2024-08-14, was taken out two days later, and came back on 2024-08-30, four days before its date.
- So the watch reports both days. R15 starts when the file lands, and the days between are a head start. 1.1.1 is released no earlier than the Office's date.

**When an index version is owed:** only when the app's parse has to write something different for a file it already reads. A new or corrected volume is indexed as it is taken in, so neither owes one. A fix that does owe one is put to the owner first, because it makes every reader's library index again, and the web edition's server refuses exports at the new version until its pin moves.

**What the bundle already lags,** so that the watch doesn't report it as new:
- `manifest.json` and `volume-annotations-index.json` describe the corpus at `e971439bc`. The other files that follow it describe `216cdb764` (2026-11-02). The one change between the two is front and back matter in `frus1917-72PubDip`, which those files don't read.
- The vectors lag nothing. The runbook's D-c0, run again on 2026-12-12, finds every document of the 553 volumes in the raw store with the corpus's number and text.

### How it runs

**A daily check on GitHub, in this repository** (decision 853). A scheduled workflow runs L127's classifier over the corpus's `master` and the commit the bundle names, and keeps one standing issue up to date.
- The issue is assigned to the owner, so its comments reach them. It gets one only when the Office publishes, or when the app owes a fix at once.
- It runs whether or not a session is open or the Mac is awake. The orchestrator's own reading at each re-arm stops when no orchestrator is running, and 1.1.1 may wait for weeks.
- It names the Office's pull requests and commits in code spans alone (decision 706), and posts nothing outside this repository.
- Until L127 lands, the orchestrator goes on reading `master` and the Office's open pull requests at each re-arm, as it does now.

---

## 3. 1.1.1, timed for the Office's next release

### What the Office is likely to publish

- **By its own files, one chapter in 2026,** which leaves under three weeks: Argentina, in `frus1981-88v16` (*South America*), with 78 documents' numbers already reserved. Two volumes say 2027 (`frus1977-80v14` and `frus1981-88v28`). No other file gives a year.
- **By its pace, any week.** Eight volumes have come since August 2024, from three weeks to almost seven months apart, and three and a half months on average. The last was 94 days ago. The longest of those gaps would end on 2027-03-31.
- **A chapter would be a first.** In that time the Office has added none to a partly published volume. The nearest case is the 47 documents it restored to `frus1952-54v09p1` on 2026-10-09. The app took them in the next day: 17 bundled files and 7 tests' figures changed.

### Made ready ahead

**R14. The candidate, 1.1.1.** It starts when every row before Wave 6 has merged and the owner has decided about Wave 6, or when the owner says. If they take it, R14 follows L144, and the notes and *What's New* say that the first launch re-indexes and how long that takes.
- **The version number is put to the owner then:** "probably" 1.1.1, in their words. The build takes the next free number, 1866 unless 1.1 needs one first.
- **The bump,** by `CLAUDE.md`'s list: the build and version, the README and its mirror, both TestFlight notes (what changed since 1.1, with the fixes in one line), the debug symbols and the CloudKit schema's stamp.
- **The checks R11 made:** the unit target on iOS 27.0 and 27.2, `swift test`, clean builds with no warning, and every UI suite on the devices its index names (182 runs on 13 simulators, in about 27 hours). R11's scripts are in `~/Library/Caches/FRUS-Explorer/r11/`, uncommitted, so that folder stays until R14 has used it.
- **The owner's device pass,** from a guide in R12's form: each row's walk, and a restart of the iPad and the Mac with tool windows open. It can take what 1.1 left unwalked, if the owner wants it: the VoiceOver walks (answer 520), and Word's half of L107's and L112's exports (answer 521).
- **Screens** are retaken only where a row changed one that the store or the website shows. The website's Quick Starts load them from `v2`, so a retaken one shows there from its merge.
- **Then `v2` is frozen,** as it was for 1.1. It takes what the checks send back, the Office's documents, and records. The next version's rows are developed on their branches.
- **Whether it then waits for the Office** is the owner's decision (851). The orchestrator asks once the candidate is checked, and says what readers go without meanwhile, the Person filter above all, and what the Office's files and its pace suggest of its next publication. If 1.1.1 goes first, the Office's documents are the next version's.

### When the Office publishes

**R15. The Office's documents, taken in at once, with the queue paused** (decision 152). About a day and a half, by `New-Volume-Release-Plan.md` as L128 leaves it.

| | Path A: documents added to a published volume | Path B: a new volume |
|---|---|---|
| **Readers until 1.1.1** | They have the documents as soon as they update the volume, with nothing derived | They don't have the volume |
| **First** | The old and new files parsed and compared: every older document unchanged, and the new ones whole | The file parsed, and its structure swept for anything the parser doesn't know |
| **Bundled files** | All 25 that follow the corpus, in 14 runs. Each is compared with a control run on the old corpus, so that every difference is the Office's. | The same |
| **Vectors** | The volume's entry moved aside, and the whole volume embedded again. Its shard is replaced. | The new volume embedded. Its shard is added. |
| **The shard push (the owner's)** | On release day, just before the release (R17), unless L128's change is taken. Until the push, 1.1.1's testers can't find that volume by meaning. After it, a reader of an earlier version who downloads the volume can't. | Before R16's check, since no earlier version asks for it |
| **The semantic map** | Laid out again, and its region names read by the owner (D-2). Last time 47 documents replaced 221 of 570 label terms. | The same |
| **Series maps** | Drawn again, after the map | The same |
| **Counts in text** | The documents' count, wherever the manuals, the guide and the website state it | Those, and "553 volumes" in the listing and on the website |
| **Subjects and people** | Taken if the Office's exports have them, and left to a later version if not (D-4, #1696) | The same |
| **The notice** (L133) | Its note names the chapter, and offers the update | It names the volume, and offers the download |

- **Tests' figures are measured again, never loosened** (the runbook's §8).
- **No index version is owed,** by either path.
- **It also looks at** Archives Visit plans made from the updated volume, which the 2026-09-27 audit says go stale.

**R16. The final build.** The next free number, and about a day.
- **It shows that only data changed since the candidate:** the difference between the two commits lists bundled data, records, documents, tests' figures and the build number, and nothing else.
- **Then it repeats only what reads data:** the unit target, `swift test`, the Mac build, and the UI suites that count the library.
- **On one iPhone and the Mac:** the volume updated or downloaded, and a new document read, found by word, cited and seen on the map. On path B it's found by meaning too; on path A that waits for the push. One of the two starts from 1.1, so that the notice is seen, used and dismissed.

**R17. The submission.** The owner's, as R13 was.
- *What's New*, and on path B the counts in the listing. The other texts stand unless a row changed what they say.
- The release settings are asked again. For 1.1 they were a manual release, to everyone at once, with the rating kept (decisions 837, 838 and 840).
- **No earlier than the Office's own date** for what 1.1.1 brings (§2). 1.1 was set to be released by hand on both platforms. 1.1.1 should be too, so that a build Apple approves early can wait.
- **On path A, release day has an order:** the shard is pushed; the app is opened afresh on one device, which fetches the new shard (the runbook's D-c4), and a new document is found by meaning; then the owner releases.
- The tag `1.1.1-release`, then the website's figures (`Planning/website-drafts/build_site.py` recounts them) and the shards repository's own record.

**How long:** about two and a half days for R15 and R16, and Apple's review after that. So a reader has 1.1.1 about three to five days after the Office's file lands, which can be before the Office's own date (§2).

### If the Office publishes early

- **While 1.1 is in review:** nothing about 1.1 changes. R15 starts once 1.1 is out.
- **Before the candidate is ready:** R15 goes to the head of the queue at once. Wave 1 lands beside it, so that 1.1.1 never goes out without the Person filter or the notice. Whatever else has merged goes with it, the candidate's checks run on that build, and the other rows go to the next version.
- **While Wave 6 is being built:** the owner says whether 1.1.1 waits for it.

### A reader who holds the whole series

The question is the owner's, of 2026-12-06 (answers 268 and 269), kept in the plan by answer 553: "A future row should answer how the app would handle a situation where a user has downloaded all the volumes available and then another volume is released that the app has not been updated to include."
- **Before the app is updated,** nothing tells them, and that stays so (decision 849). Their exports already stop short of claiming the whole series, once the app has read the Office's list (decision 564).
- **After it is updated,** they hold 553 volumes of 554. L133's notice names the new one, and offers it.

---

## 4. Supporting the web edition

FRUS Explorer Light compiles this repository's shared kits at a pinned commit. Its own plan is in its own repository, and its phase 5 has been paused since 9 December by the owner's choice, with twelve rows not started.

**From here, only what happens today** (decision 852):
- **Sessions here keep `CLAUDE.md`'s four rules,** and post a note on each merged pull request that changes shared code, with its new public declarations and the sentences that changed.
- **Its own sessions write what it needs,** as pull requests for the owner to merge. One request waits for them: #2197, for the sentences that say "this device" where the web edition means a server.
- **Its own rows stay in its repository:** the pin, its server and its screens.

**What the releases mean for it,** when its sessions resume:
- **1.1:** the tag exists, so its pin can move to `1.1-release`. The move also repairs its one known break, a name in its own `SemanticMapTools.swift`.
- **1.1.1:** its image takes the app's data files from the pin, and the shards from the commit those files name. So one pin move brings the new map, the vectors and the catalogue. Without Wave 6, its server goes on accepting exports from 1.1 and 1.1.1 alike. With it, the server refuses 1.1.1's until that pin move.

---

## 5. Where every open issue goes

All 61 open at 22:37 UTC on 2026-12-12. Two have been closed since (decision 854), so 59 are open. **Wrong**: the app states something that isn't so. **Broken**: something doesn't work, or can't be reached. **Looks**: it reads or looks wrong, and nothing is lost. **Ours**: no reader meets it. **New**: a feature, or speed.

| Issue | What a reader meets | Kind | Goes to |
|---|---|---|---|
| #2210 | The Person filter finds one volume's code for a person, and misses most of their documents | Wrong | L124 |
| #2242 | Search's filters say *5 selected* when no scope is applied | Wrong | L124 |
| #2211 | On the Mac, a second Look Up in NARA brings back the first window | Broken | L125 |
| #2214 | The Mac's main window forgets its place; the iPad's tool windows come back as Browse | Broken | L125 |
| #2232 | Opening a collection file puts an empty main window in front | Looks | L125 |
| #2234 | Every Source Explorer window is titled *FRUS Explorer* | Looks | L125 |
| #2212 | Some charts' exports give the time the chart was drawn | Wrong | L126 |
| #2213 | A zoomed figure's caption says it covers the whole series | Wrong | L126 |
| #2216 | An analytics CSV splits its method lines, and Keyness values carry commas | Broken | L126 |
| #2256 | The Timeline counts one single-day document as a span | Wrong | L128 |
| #2223 | *No Results* says none of the volumes has the words, when a filter narrowed the search | Wrong | L129 |
| #2226 | Searching only for excluded words shows *Search Error* | Broken | L129 |
| #2227 | On the Mac, a search with no words shows no count, or a blank window | Broken | L129 |
| #2218 | Collocates' note opens with a definition of *unpriced*, and iOS cuts it off | Looks | L130 |
| #2224 | Facets shows codes (`lot_file`) in place of names | Looks | L130 |
| #2225 | Resizing the Mac's Search window breaks the Concordance's *Align by* row | Looks | L130 |
| #2222 | Clicking a Chronology bar on the Mac stops the list short of that day | Broken | L131 |
| #2236 | Chronology's hover card stops appearing after a date is typed | Broken | L131 |
| #2237 | The hover card can't be read to its foot, and shows gray volumes as blue | Looks | L131 |
| #2235 | Chronology and Corpus Analytics print *79227* | Looks | L131 |
| #2230 | The Mac's Corpus Browser shows a volume's old download and index state | Wrong | L132 |
| #2231 | A button on the Mac looks like plain text | Looks | L132 |
| #2217 | A collection file's kept passages say they print again, and don't | Wrong | L134 |
| #2219 | Printed from Chrome, a heading or note can sit alone on a page | Looks | L134 |
| #2221 | Two volumes' short names end in half a date range | Looks | L134 |
| #2228 | A Persons Index can read as empty when a document names ten people | Wrong | L134 |
| #2241 | After a finished send, the old connection error still shows in red | Wrong | L134 |
| #2249 | A change line reads as ten blocks where nine were added | Looks | L134 |
| #2254 | Connecting an account ignores Zotero's request to wait | Broken | L134 |
| #2220 | A blank strip covers the Contents label and the first row | Looks | L135 |
| #2233 | *Configure* wraps to *Con-fig-ure* | Looks | L135 |
| #2238 | On the Mac's first run, the download choice runs past its panel | Looks | L135 |
| #2240 | After *Skip*, the first run promises downloads to a device that holds its library | Wrong | L135 |
| #2215 | On the iPad with the tab bar, Browse's pages don't show their names | Looks | L136 |
| #2243 | On the iPad, a blank band stays at the reader's foot | Broken | L136 |
| #2244 | On the iPad, Research's title covers its rows as they scroll | Broken | L136 |
| #2259 | On an iPhone SE, the iCloud banner cuts off its line | Looks | L136 |
| #2261 | A volume's title shows on one line, where its view asks for two | Looks | L136 |
| #2239 | The whole library's *Distinctive* cloud is led by front matter's words | Wrong | L137 |
| #2245 | Under a scope, the Timeline calls decades empty that its strip shows full | Wrong | L137 |
| #2246 | On the Mac, a chart's bars have no counts | Looks | L137 |
| #2255 | Source Explorer can't tell instruction from note for two letters | Wrong | L138 |
| #2258 | Source Explorer finds no roll for a despatch from Buenos Aires before 1907 | Wrong | L138 |
| #2229 | Counts of one read as plurals | Looks | L139 |
| #2260 | The orange warning text is hard to read in light mode | Looks | L140 |
| #2247 | A window closed with *Done* was listed after a relaunch, once | Broken | L142 |
| #2248 | On iPadOS 26.5, *Done* can take two taps | Broken | L142 |
| #2091 | Tests that share a reference can fail one another | Ours | L142 |
| #2193 | A test changes the time zone under others | Ours | L142 |
| #2251, #2252, #2253 | The UI tests' six fixes, the runbook's gaps, and the simulators' Metal abort | Ours | L142 |
| #2197 | Nothing in the app. The web edition prints "this device" for a server. | Web | The web edition's own sessions (§4) |
| #1972 | Nothing. The web edition has its own words, and says it needs none from here. | Web | Closed (854) |
| #2196 | Nothing. Copy-6m built it (decision 692, #2202), and its hand-over is posted. | Web | Closed (854) |
| #2257 | Ten year-only dates of 1862 start on December 31, 1861 | Wrong | L144 |
| #2145 | A whole-library re-index could be about 40% faster | New | L143 |
| #2250 | On the Mac, a re-index takes 1.4 times its bench's time | New | L143 |
| #1723 | Siri and App Intents | New | §6: a feature |
| #1696 | 47 documents have no subject tags | Wrong | §6: waits for the Office's export |
| #234 | People in the series' first decades | New | §6: deferred (decision 92) |

---

## 6. After 1.1.1

**Wave 6, the re-index batch,** if the owner leaves it out of 1.1.1. It goes to the next version whole, since a re-index should be spent once.

**Waiting on someone else:** #1696 (the Office's subject export).

**Features, when the owner wants them.** If the Office hasn't published by January 1, 2027, they are named in Wave 6's question (decision 850): #1723; the iCloud switch (decision 264, `iCloud-Sync-Switch-Assessment-2026-11-28.md`); what Waves 7 and 8 and the Collections design offered and did not take; Accessibility Nutrition Labels, which the owner left unpublished for 1.1 (decision 842); and A14, A15, A18b and A19.

**Studies:** the days two presidents share (decision 617, the owner's words); the accessibility sweep (the 2026-11-25 plan's §5, P2); and the rest of the copy strategy, Copy-6 beyond the main paths and Copy-7 (decision 503).

**The unfiled findings,** about 80 of them, in the 2026-11-25 plan's §5 (its lines 4015 to 4372). They include the 2026-11-15 review's 35 smaller ones. This plan's briefs take those that sit in a row's files. For the rest, one reading row after 1.1.1 checks each against the code and brings the owner a list to file or drop, as was done on 2026-12-12 for 1.1's.

---

## 8. What only the owner does

- **Before the first row starts:** the orchestrator's mandate, asked again (§0, *The queue*).
- **For 1.1:** releasing each platform once Apple approves it, then the website's six pastes, with R13.
- **As rows reach them:** the sentences and choices in §1's fourth column, one at a time, each read with real values.
- **Once every row before Wave 6 has merged, or on January 1:** whether 1.1.1 takes Wave 6 (decision 850).
- **On or after January 1, 2027, whichever version is out:** the promotional text on both version pages, and Home's paste. First a session changes "165 years" to "166 years" in the repository's copies: Home's headline and lead, and the listing (answer 512). The app doesn't say it.
- **Once 1.1.1 is done and checked, if the Office hasn't published:** whether it waits (decision 851).
- **For 1.1.1:** the version number; TestFlight's archives, uploads and tags; the device pass; the map's region names; the shard push; and App Store Connect.
- **Keep until R14 has used it:** `~/Library/Caches/FRUS-Explorer/r11/`.
- **Whenever they like:** deleting R12's test leftovers, and the iPad's sysdiagnose in Downloads, which has been read (the owner's checklist, §5); and archiving R11's session from the sidebar.

---

## 9. Records

**In this plan's pull request:**
- **New:** this plan.
- **Moved to `Completed/`:** `Plan-Of-Record-2026-12-05.md`. Its head is marked superseded in one paragraph. Before the move it took R12's Merged line, `v2`'s CI on `906b6915`, R12's cleanup, R13's record as far as it goes with decisions 832 to 844, and the issue each finding became. So its lines after decision 831 have moved down.
- **Pointers updated:** `Completed/README.md`, with the move's entry; the head of `Completed/Plan-Of-Record-2026-11-25.md`; `App-Copy-Strategy-2026-12-04.md`; `Cross-Platform-UI-Adversarial-Review/STATUS.md`; and the status line of `UI-UX-Adversarial-Review-2026-11-15.md`. Dated records are left as they were written.
- **The session log:** an entry at the end of `DEVELOPMENT-PLAN.md`.

**In R13's own pull request,** after 1.1's release:
- `Planning/Store-Listing-Draft.md`, `Planning/app-store-connect/paste/` and the entry sheet brought to what was submitted. That means two App Review notes where `build_paste.py` writes one, the second category, the age rating's answers, and §4.1's screenshots.
- Home's new question: `R13-paste/home-faq.patch`, made at `906b6915`.
- `LICENSE`, with Apache's own text (decision 855): apache.org's copy, with the appendix's one copyright line reading `Copyright 2026 The FRUS Explorer Contributors`. The file is ready beside R13's notes, as `P-LICENSE-for-R13.txt`.
- R13's record from here to the release. Any decision it drafts after 844 is renumbered at its head, after this plan's last.

---

## 10. How this plan was checked

- **The issues:** all 61 read whole. The 166 file-and-line citations in them were checked by script at `906b6915`: each file exists and reaches the line, and the code named is there. The first five issues' causes were then read in the code (#2210 to #2214). The other causes are as the issues give them, so each row shows its defect first.
- **No build, test or app was run.** This plan changes documents alone.
- **The Office's pace and the corpus's state** were read from its history at `e971439bc`, and its 553 volumes' texts compared with the vectors' raw store. No document differs.
- **The bundled catalogue** matches the corpus: 553 entries for 553 files over 20,000 bytes, and no size differs.
- **The notice (L133)** rests on the app's code, read at `906b6915`. Nothing of it has been built or tried.
- **One live plan:** `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` reads the plans at `Planning/`'s root, and fails unless exactly one lacks the superseded marker. This file must never hold that marker's text. A pull request's CI doesn't run that test, so a script repeated its two conditions, and both hold.
- **At its head,** at 00:09 UTC on 2026-12-13: `v2` still stood at `906b6915` with no other pull request open, 59 issues were open, and the Office's `master` still stood at `e971439bc`.
