# Plan of record — from 2026-12-12: 1.1.1

**Base:** `v2` @ `906b6915` (2026-12-12, #2209's merge: R12). The tree reads version 1.1, build 1865, which the owner submitted on both platforms on 2026-12-12 and tagged `1.1-release` at `a07411b7`. Readers have 1.0 (1861) until Apple approves 1.1 and the owner releases it. Index **v78**, 553 volumes, 314,616 documents. `v2`'s CI passed at `906b6915`: A, B and C, run 49019579264. No pull request is open, and 61 issues are (§5 places each). The Office of the Historian's corpus stands at `e971439bc` (2026-12-04). Its last new volume came on 2026-09-09.

**Status: LIVE — the plan of record from 2026-12-12.** The owner asked for it that day, once the findings kept for after 1.1 were filed (decision 845). It covers the next version, probably 1.1.1: the open issues, a watch on the Office's corpus, what the web edition needs from here, and a release timed for just after the Office next publishes.

The plan before it is `Completed/Plan-Of-Record-2026-12-05.md`, marked superseded in its head. It is the record of decisions 499 to 844, of 1.1's rows from R10c to R13, and of build 1865. R13, the submission, is its last row and is still open (§9).

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **1.1.1 is the fixes and the Office's documents** (question 1). It takes no new feature, no re-index of a reader's library, and no change to what iCloud stores. So whatever has merged can go out at short notice when the Office publishes.
- **53 of the 61 open issues have a row,** in five waves and one row beside them (§1). Two are done and wait to be closed. Six wait past 1.1.1, each with its reason (§5, §6).
- **The owner's five come first:**
  - the Person filter (#2210);
  - then the Mac's second look-up (#2211), an export's time (#2212), a zoomed figure's caption (#2213), and the windows that forget their places (#2214).
- **A watch reads the Office's corpus every day** (§2, question 5). It says what each change means for a reader and for the app, and tells the owner when the Office publishes.
- **1.1.1 is built and checked before the Office publishes** (§3). The release then takes in the Office's documents, repeats the checks that read data, and goes to Apple. That should take about three to five days from the Office's publication.
- **The web edition's asks of the shared code become rows here** (§4, question 3). Its own rows stay in its own repository.
- **The calendar is arithmetic, not a promise.**
  - The last sprint merged 35 pull requests in eight days, 18 of them in the first two.
  - At half that pace, §1's 19 rows land in about nine days from 1.1's release. The owner's wordings are what could stretch it.
  - The candidate's checks take about three days more. So 1.1.1 could stand ready in the first half of January, if 1.1 is out by about December 20.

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

### Put to the owner with this plan

One at a time, in this order. Each is written into the plan as recommended, and changes if the answer does.

| # | The question | Recommended |
|---|---|---|
| 1 | What may 1.1.1 hold? | Fixes and the Office's documents only |
| 2 | How long does a finished 1.1.1 wait for the Office? | Four weeks from the day its candidate is checked, then the owner decides |
| 3 | What does supporting the web edition cover here? | Its asks of the shared code as rows; a hand-over after each merge that changes shared code; a tag and its three-volume export at each release |
| 4 | `CLAUDE.md`'s two sentences that say otherwise | Reworded, if question 3's answer needs it, with the exact text shown |
| 5 | Where does the watch run? | A daily check on GitHub, in this repository, which keeps one standing issue |
| 6 | Does Keeping Current say what is new? | Yes, as L133 |
| 7 | Close #1972 and #2196? | Yes: both are done |
| 8 | `LICENSE`'s text | Replace it with Apache's own, keeping the copyright line |
| 9 | Does this plan land before 1.1 is released? | Yes: it changes documents alone |

### This plan's own choices

They are the planning session's, and the owner can change any of them.
- **A row is one screen or one file's worth of fixes.** Two rows then seldom meet in a file, and one check by hand covers a row. The issues' own suggestions are followed, with three changes:
  - #2256 goes with the release runbook (L128), whose tool it mends, and not with L105's other findings;
  - #2257 waits for an index version (§6);
  - #2235 and #2229 are apart. The first is in files Chronology's row opens. The second is in 92 files, and goes near the end.
- **A correction is read within a day and taken in at the release** (§2). Nothing made from it reaches a reader before then, and each taking-in re-measures the same tests. A correction the app would show wrongly is the exception.
- **R13's debts to the repository land as a pull request of R13's own,** the first after 1.1 is released: the paste kit, the entry sheet, the listing draft and Home's new question. R13's session made those texts and is open until then, so a second session would only re-read them.
- **If the Office publishes early, its documents don't wait for the fixes** (§3).

### Rules that still bind

**The queue**
- One pull request lands at a time. The orchestrator squash-merges once A and B pass, the branch holds `v2`'s head, and its session recorded its Mac runs. That was the last mandate (answers 200 to 205), and it doesn't carry over by itself: the orchestrator asks the owner for it again before the first row starts. GitHub's auto-merge stays off. `v2` is merged into a branch normally, never `-s ours`.
- One fresh session for each row, started from its brief here and its issues, and ended at the merge.
- **`v2` could be released at every merge.** A row lands whole, or it waits.
- **Nothing lands until 1.1 is released** (decision 510), but this plan, if the owner says so. A row can be developed before then, on its branch.

**A row's work**
- **It shows its defect first** (decision 183): a failing test, or the defect seen in 1.1 (1865), before it changes anything. A claim that doesn't hold is reported, and the row goes on without it.
- **A finding is offered, not taken** (decision 183). A brief's *Also meets* names unfiled findings in the row's own files. The row takes one only if it is a few lines in code the row already changes, and says so in its pull request. A finding becomes an issue on the owner's word.
- **No index version and no new stored property on a `@Model`** without the owner's word. Either would change what 1.1.1 asks of a reader (question 1).
- **Tests are scoped while developing.** The landing set owes the rest, in one `Scripts/heavy.sh` call: `swift build --target FRUSCoreKit` and `swift test` where the diff names package input, build-for-testing with the OS pinned, the unit target (`-only-testing:FRUSExplorerTests`), the Mac build and `Scripts/check_repo_hygiene.py`.
- **Shared code:** `CLAUDE.md`'s four rules, and a hand-over note for the web edition as a comment on the row's own pull request after the merge.
- **The app's text** follows `.claude/rules/copy.md`. A new sentence goes to the owner, read with real values. A row edits the manuals where it changes what they describe, and keeps the *AI Generated* notice (decision 94). It re-points the EditableContent ranges it moves. A test that pins language is a reminder, not a bar (decision 9).

**House rules,** which the orchestrator passes to each row
- One heavy job at a time on this Mac, through `Scripts/heavy.sh` (`CLAUDE.md`). Start no build from empty under about 40 GB free.
- Never `devicectl --remove-existing-content` on a device. Never launch the installed Mac app or `open frusexplorer://`; use the check copy. Never drive the owner's TestFlight apps, and never enter credentials.
- Never sign the shared iPhone 17 simulator (iOS 27.0, UDID `80CF0F18-4AA2-4F46-93D0-6821B64E2C47`) into iCloud. Never launch the app on a cloned simulator before installing it there.
- A keyed or metered harvest (the National Archives', for one) needs the owner's confirmation first. So does a download, with its file, source and size.
- Delete only regenerable build products. Never delete source, uncommitted work, shared caches, the owner's caches or the two kept indexes: decision 846's, and `~/Library/Caches/FRUS-Explorer/l91/runs/full-l91-ios/frus.db` (v77).
- Anything posted outside this Mac needs the owner's word and the exact text: issues, comments, closes, labels, tags. The hand-over note is the exception, if the new mandate keeps it. **Nothing links one of the Office's pull requests outside a code span** (decision 706), and nothing is posted to HistoryAtState/frus without the owner's word.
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
| **Wave 2** | | **Search, Chronology and the volumes' state** | | |
| L129 | #2223, #2226, #2227 | Search says what it looked for, and where | A sentence | — |
| L130 | #2218, #2224, #2225 | Collocates, Facets and the Concordance | Where a note goes | L124 |
| L131 | #2222, #2236, #2237, #2235 | Chronology on the Mac, and counts without commas | — | — |
| L132 | #2230, #2231 | The Corpus Browser shows a volume as it is now | — | L125 |
| L133 | — | Keeping Current says what's new (question 6) | Three lines | L132 |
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
| L141 | #2197 | The kit says "this server" on a server (question 3) | The wording | L126, L134, L139 |
| **Beside the waves** | | | | |
| L142 | #2091, #2193, #2247, #2248, #2251, #2252, #2253 | The UI tests and their runbook | — | Before R14 |

**Where rows meet.** By the files the issues cite, most rows change files no other row does, so a wave's rows can be developed side by side. The exceptions set the last column:
- `MacCorpusBrowserWindow.swift`: L125, L132, L139.
- `IndexingPipeline.swift`: L124, L130.
- `SearchFilterView.swift`: L124, L139.
- `ResearchView.swift`: L136, L139.
- `AnalyticsProvenance.swift` and `SemanticMapExport.swift`: L126, L141.
- `QueryMethodAppendix.swift`: L126, L139, L141.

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

**L127. The watch on the Office's corpus.** Small to medium; no app code. §2 says what it must report.
- **A classifier,** `tools/corpus-watch/`, standard-library Python: given two commits of the corpus, it lists each volume that changed and how, by §2's table.
- **Shown first on history with a known answer:** the eight volumes published since August 2024, the 47 documents restored on 2026-10-09, and the corrections of September to December 2026.
- **Then where it runs** (question 5). The web edition's repository has watched `v2` this way since its S12a, with one standing issue that each run updates, so that workflow is the model. GitHub may start a scheduled run late, and turns the schedule off after 60 days without activity in the repository. The text it would post is shown to the owner before it is turned on.

**L128. The Office's release, rehearsed** (#2256). Medium; documents, one Python tool, and about two hours of the lock.
- **The runbook brought to today.** `New-Volume-Release-Plan.md` was last rehearsed on 2026-11-26, at index version 76 (L28). Since then the index is at 78, and the series maps joined the chain (its step 12a). Its §3 also gives the person roll-up's version as 10, where it is 15. Its D-c0 says five volumes' vectors lag the corpus, and none has since the store was made again on 2026-10-15. Its D-c3 says an earlier version scores a volume whose shard it refuses "from the bundled tier alone", but the code drops that volume from search by meaning and from Related Documents' semantic axis (*dropped, not scored*, in `SemanticQuerySearcher` and `SemanticSimilarityGenerator`). Several line numbers have moved.
- **A path of its own for documents added to a published volume.** The runbook treats them as a correction. §3 here says what differs.
- **#2256 first,** since the rehearsal runs the tool it mends.
- **A dry run with a known answer.** It treats `frus1981-88v16` as though its Venezuela chapter (26 documents) had just been added, and follows the path from the watch's report to the packed files. The corpus at the end is the one the app ships, so every file should match the bundled one byte for byte. Only that volume's vectors can differ, by a few sign bits.
- **Everything goes to scratch folders.** It commits the runbook, its records and #2256. It spends no National Archives quota and pushes nothing.
- **Offers the owner one small change to the app:** that it ask for its shards by commit, as the web edition does, and not from `main` (`SemanticShardFetcher.defaultBaseURL`). Each version would then go on finding the shards it shipped with, as B4 arranged for each generation, and path A's release would need no order on the day (§3).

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

**L133. Keeping Current says what's new** (question 6; no issue). Small to medium. Each line fills a gap read in the code at `906b6915`:
1. **After an app update that brings a volume:** the volume named, with *Download*. Today a reader who held the whole series isn't told that it grew.
2. **After a volume's update that adds documents:** how many. Today the row says only *Updated*. The index records a new document with no change date (`auxUpsertDocumentRevisions`), and *After an Update* counts only documents that have one (`VolumeUpdateReview.summaries`). The count can be taken as the update runs, so it needs no new index version.
3. **When the Office has published a volume this version doesn't offer:** its name, and that an app update will bring it. The app already reads this (`ManifestDiffResult.newlyAvailable`), and no screen shows it.

- **Asks the owner:** the three lines' words. The third ends D-1's silence (`New-Volume-Release-Plan.md` §11) for a reader who looks.
- It stores nothing in iCloud. The last catalogue seen is a setting on the device.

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

**L141. The kit says "this server" on a server** (#2197; question 3). Small to medium; shared code.
- It comes after L126, L134 and L139, which change some of the same sentences.
- **The app's own text doesn't change by a byte,** and the proofs show it.
- **Asks the owner:** each server sentence's wording.

### Beside the waves

**L142. The UI tests and their runbook** (#2091, #2193, #2247, #2248, #2251, #2252, #2253). Medium; test code and documents.
- **Before R14,** which runs every UI suite. It can be developed at any time, and needs simulators more than the lock.
- **#2193** takes the guard the other zone-setting suite has had since S24a: `#if !SWIFT_PACKAGE`.
- **#2247 and #2248 may be the app's.** The row makes a test that can tell, and brings back what it learns.
- **Stale lines to correct:** the runbook's `:524`, which waits on #2024, closed on 2026-11-30; and `.claude/rules/ui-tests.md`'s `:60` and `:75`.

---

## 2. The watch on the Office's corpus

**What is watched,** read-only:
- **HistoryAtState/frus, `master`,** for changes under `volumes/`. It took 60 of them from June 2024 to today: eight were new volumes, one restored 47 documents, and the rest were corrections and planned volumes' placeholders.
- **The Office's open pull requests that touch `volumes/`,** since each is a change on its way. `HistoryAtState/frus#479` is one today. It dates 16 divisions, and its whole effect is known: 15 file sizes in `manifest.json` (R10d, decisions 703 to 705).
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

**When an index version is owed:** only when the app's parse has to write something different for a file it already reads. A new or corrected volume is indexed as it is taken in, so neither owes one. A fix that does owe one is put to the owner first, because it makes every reader's library index again, and the web edition's server refuses exports at the new version until its pin moves.

**What the bundle already lags,** so that the watch doesn't report it as new:
- `manifest.json` and `volume-annotations-index.json` describe the corpus at `e971439bc`. The other files that follow it describe `216cdb764` (2026-11-02). The one change between the two is front and back matter in `frus1917-72PubDip`, which those files don't read.
- The vectors lag nothing. The runbook's D-c0, run again on 2026-12-12, finds every document of the 553 volumes in the raw store with the corpus's number and text.

### How it runs

Recommended (question 5): **a daily check on GitHub, in this repository.** A scheduled workflow runs L127's classifier over the corpus's `master` and the commit the bundle names, and keeps one standing issue up to date.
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

**R14. The candidate, 1.1.1.** It starts when Waves 1 to 4 have merged, or when the owner says.
- **The version number is put to the owner then:** "probably" 1.1.1, in their words. The build takes the next free number, 1866 unless 1.1 needs one first.
- **The bump,** by `CLAUDE.md`'s list: the build and version, the README and its mirror, both TestFlight notes (what changed since 1.1, with the fixes in one line), the debug symbols and the CloudKit schema's stamp.
- **The checks R11 made:** the unit target on iOS 27.0 and 27.2, `swift test`, clean builds with no warning, and every UI suite on the devices its index names (182 runs on 13 simulators, in about 27 hours). R11's scripts are in `~/Library/Caches/FRUS-Explorer/r11/`, uncommitted, so that folder stays until R14 has used it.
- **The owner's device pass,** from a guide in R12's form: each row's walk, and a restart of the iPad and the Mac with tool windows open. It can take what 1.1 left unwalked, if the owner wants it: the VoiceOver walks (answer 520), and Word's half of L107's and L112's exports (answer 521).
- **Screens** are retaken only where a row changed one that the store or the website shows. The website's Quick Starts load them from `v2`, so a retaken one shows there from its merge.
- **Then `v2` is frozen,** as it was for 1.1. It takes what the checks send back, the Office's documents, and records. The next version's rows are developed on their branches.
- **How long it waits** is question 2. Recommended: four weeks from the day the candidate is checked. Then the owner chooses between sending the fixes as 1.1.1, with the Office's documents as 1.1.2, and waiting on.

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

- **Tests' figures are measured again, never loosened** (the runbook's §8).
- **No index version is owed,** by either path.
- **It also looks at** Archives Visit plans made from the updated volume, which the 2026-09-27 audit says go stale.

**R16. The final build.** The next free number, and about a day.
- **It shows that only data changed since the candidate:** the difference between the two commits lists bundled data, records, documents, tests' figures and the build number, and nothing else.
- **Then it repeats only what reads data:** the unit target, `swift test`, the Mac build, and the UI suites that count the library.
- **On one iPhone and the Mac:** the volume updated or downloaded, and a new document read, found by word, cited and seen on the map. On path B it's found by meaning too; on path A that waits for the push.

**R17. The submission.** The owner's, as R13 was.
- *What's New*, and on path B the counts in the listing. The other texts stand unless a row changed what they say.
- The release settings are asked again. For 1.1 they were a manual release, to everyone at once, with the rating kept (decisions 837, 838 and 840).
- **On path A, release day has an order:** the shard is pushed; the app is opened afresh on one device, which fetches the new shard (the runbook's D-c4), and a new document is found by meaning; then the owner releases.
- The tag `1.1.1-release`, then the website's figures (`Planning/website-drafts/build_site.py` recounts them), the shards repository's own record, and the web edition's pin (§4).

**How long:** about two and a half days for R15 and R16, and Apple's review after that. So a reader has 1.1.1 about three to five days after the Office publishes.

### If the Office publishes early

- **While 1.1 is in review:** nothing about 1.1 changes. R15 starts once 1.1 is out.
- **Before the candidate is ready:** R15 goes to the head of the queue at once. Wave 1 lands beside it, so that 1.1.1 never goes out without the Person filter. Whatever else has merged goes with it, the candidate's checks run on that build, and the other rows go to the next version.

### A reader who holds the whole series

The question is the owner's, of 2026-12-06 (answers 268 and 269), kept in the plan by answer 553: "A future row should answer how the app would handle a situation where a user has downloaded all the volumes available and then another volume is released that the app has not been updated to include."
- **Before the app is updated,** nothing tells them. Their exports already stop short of claiming the whole series, once the app has read the Office's list (decision 564).
- **After it is updated,** they hold 553 volumes of 554, and nothing tells them that either.
- **L133 is the recommended answer** to both (question 6).

---

## 4. Supporting the web edition

FRUS Explorer Light compiles this repository's shared kits at a pinned commit. Its own plan is in its own repository, and its phase 5 has been paused since 9 December by the owner's choice, with twelve rows not started.

**Recommended for this plan** (question 3):
- **Its asks of the shared code are rows here.** #2197 is the only one open (L141). A later one is filed as an issue, as it has been since 8 December, and placed here on the owner's word.
- **A hand-over note after every merge that changes shared code,** with the new public declarations and the sentences that changed.
- **At each release, the tag and the three-volume export** that its reference files are made from. A session here can make the export, so it needn't be the owner's errand.
- **Its own rows stay in its repository,** with its own sessions: the pin, its server and its screens.

**What each release does for it:**
- **1.1:** the tag exists, so its pin can move to `1.1-release`. That is its next row when the owner resumes it. The move also repairs its one known break, a name in its own `SemanticMapTools.swift`.
- **1.1.1:** its image takes the app's data files from the pin, and the shards from the commit those files name. So one pin move brings the new map, the vectors and the catalogue. With no new index version, its server goes on accepting exports from 1.1 and 1.1.1 alike.

**`CLAUDE.md`** says that sessions here follow four rules "and do nothing else for it". If the owner takes the recommendation, two sentences there change, with their exact text shown first (question 4). The file has 926 characters left under its budget.

---

## 5. Where every open issue goes

All 61 open at 22:37 UTC on 2026-12-12. **Wrong**: the app states something that isn't so. **Broken**: something doesn't work, or can't be reached. **Looks**: it reads or looks wrong, and nothing is lost. **Ours**: no reader meets it. **New**: a feature, or speed.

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
| #2197 | Nothing in the app. The web edition prints "this device" for a server. | Web | L141 |
| #2247 | A window closed with *Done* was listed after a relaunch, once | Broken | L142 |
| #2248 | On iPadOS 26.5, *Done* can take two taps | Broken | L142 |
| #2091 | Tests that share a reference can fail one another | Ours | L142 |
| #2193 | A test changes the time zone under others | Ours | L142 |
| #2251, #2252, #2253 | The UI tests' six fixes, the runbook's gaps, and the simulators' Metal abort | Ours | L142 |
| #1972 | Nothing. The web edition has its own words, and says it needs none from here. | Web | Close (question 7) |
| #2196 | Nothing. Copy-6m built it (decision 692, #2202), and its hand-over is posted. | Web | Close (question 7) |
| #2257 | Ten year-only dates of 1862 start on December 31, 1861 | Wrong | §6: needs an index version |
| #2145 | A whole-library re-index could be about 40% faster | New | §6: before the next index version |
| #2250 | On the Mac, a re-index takes 1.4 times its bench's time | New | §6: before the next index version |
| #1723 | Siri and App Intents | New | §6: a feature |
| #1696 | 47 documents have no subject tags | Wrong | §6: waits for the Office's export |
| #234 | People in the series' first decades | New | §6: deferred (decision 92) |

---

## 6. After 1.1.1

**The next index version,** as one group, since a re-index should be spent once:
- first, what makes it faster: #2145 (two parsers, with its whole-library runs on an iPhone and an iPad) and #2250 (measured before it is mended);
- then what needs it: #2257's ten dates; the 1,434 footnote clauses whose central file has a qualifier before its serial, in 71 volumes; and one footnote that stores the Commission's class as the Department's (both L72's).

**Waiting on someone else:** #1696 (the Office's subject export).

**Features, when the owner wants them:** #1723; the iCloud switch (decision 264, `iCloud-Sync-Switch-Assessment-2026-11-28.md`); what Waves 7 and 8 and the Collections design offered and did not take; Accessibility Nutrition Labels, which the owner left unpublished for 1.1 (decision 842); and A14, A15, A18b and A19.

**Studies:** the days two presidents share (decision 617, the owner's words); the accessibility sweep (the 2026-11-25 plan's §5, P2); and the rest of the copy strategy, Copy-6 beyond the main paths and Copy-7 (decision 503).

**The unfiled findings,** about 80 of them, in the 2026-11-25 plan's §5 (its lines 4015 to 4372). They include the 2026-11-15 review's 35 smaller ones. This plan's briefs take those that sit in a row's files. For the rest, one reading row after 1.1.1 checks each against the code and brings the owner a list to file or drop, as was done on 2026-12-12 for 1.1's.

**From January 1, 2027:** "165 years" becomes "166 years" where the app, the website and the listing say it (answer 512).

---

## 8. What only the owner does

- **Now:** this plan's questions (§0).
- **For 1.1:** releasing each platform once Apple approves it, then the website's six pastes, with R13.
- **As rows reach them:** the sentences and choices in §1's fourth column, one at a time, each read with real values.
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
- `LICENSE`, if the owner says so (question 8).
- R13's record from here to the release. Any decision it drafts after 844 is renumbered at its head, after this plan's last.

---

## 10. How this plan was checked

- **The issues:** all 61 read whole. The 166 file-and-line citations in them were checked by script at `906b6915`: each file exists and reaches the line, and the code named is there. The first five issues' causes were then read in the code (#2210 to #2214). The other causes are as the issues give them, so each row shows its defect first.
- **No build, test or app was run.** This plan changes documents alone.
- **The Office's pace and the corpus's state** were read from its history at `e971439bc`, and its 553 volumes' texts compared with the vectors' raw store. No document differs.
- **The bundled catalogue** matches the corpus: 553 entries for 553 files over 20,000 bytes, and no size differs.
- **One live plan:** `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` reads the plans at `Planning/`'s root, and fails unless exactly one lacks the superseded marker. This file must never hold that marker's text. A pull request's CI doesn't run that test, so the two conditions were read by hand.
