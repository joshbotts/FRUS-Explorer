# Plan of record — from 2026-12-12: 1.1.1

**Base:** `v2` @ `906b6915` (2026-12-12, #2209's merge: R12). The tree reads version 1.1, build 1865, which the owner submitted on both platforms on 2026-12-12 and tagged `1.1-release` at `a07411b7`. Readers have 1.0 (1861) until Apple approves 1.1 and the owner releases it. Index **v78**, 553 volumes, 314,616 documents. `v2`'s CI passed at `906b6915`: A, B and C, run 49019579264. No pull request was open when this was drafted, and 61 issues were (§5 places each). The Office of the Historian's corpus stands at `e971439bc` (2026-12-04). Its last new volume came on 2026-09-09.

**Status: LIVE — the plan of record from 2026-12-12.** The owner asked for it that day, once the findings kept for after 1.1 were filed (decision 845). It covers the next version, probably 1.1.1: the open issues, a watch on the Office's corpus, the web edition's place in it, and a release timed for just after the Office next publishes.

The plan before it is `Completed/Plan-Of-Record-2026-12-05.md`, marked superseded in its head. It is the record of decisions 499 to 844, of 1.1's rows from R10c to R13, and of build 1865. R13, the submission, is its last row. Its record from Apple's review on is in §9.

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **1.1.1 is the fixes, the Office's documents, and the owner's additions:** a notice in Browse of what each new version brings, the Office's documents first (decisions 848 and 849, L133); and, since 2026-12-16, a research rail that opens the three Series Maps and a week of Chronology (L147), and links for the documents a collection cites (L134) (decision 886). It holds nothing more, with three exceptions: a new issue that needs a re-index; the Office's next publication slipping into 2027 (decision 850); and the rest of the copy strategy, if Wave 6 is finished before the Office publishes and the owner adds it (decision 859). So whatever has merged can go out at short notice when the Office publishes.
- **55 of the 61 open issues have a row** (§1). Two were done, and are closed (decision 854). Three wait past 1.1.1, each with its reason, and one is the web edition's (§5, §6). Of the twelve filed from 2026-12-13 to 2026-12-16, ten have a row and two are the web edition's (decisions 885 to 887).
- **What needs a re-index comes last, as one batch** (Wave 6). Once everything else has landed, if 1.1.1 isn't out, the owner decides whether to take it.
- **The owner's five come first:**
  - the Person filter (#2210);
  - then the Mac's second look-up (#2211), an export's time (#2212), a zoomed figure's caption (#2213), and the windows that forget their places (#2214).
- **A watch reads the Office's corpus every day,** on GitHub (§2, decision 853). It says what each change means for a reader and for the app, and tells the owner when the Office publishes.
- **1.1.1 is built and checked before the Office publishes** (§3). The release then takes in the Office's documents, repeats the checks that read data, and goes to Apple. That should take about three to five days from the day the Office's file lands, and the release waits for the Office's own date. If 1.1.1 is done first, the owner decides then whether it waits (decision 851).
- **Nothing changes for the web edition** (§4, decision 852). Its own sessions write what it needs, as pull requests for the owner to merge.
- **The calendar is arithmetic, not a promise.**
  - The last sprint merged 35 pull requests in eight days, 18 of them in the first two.
  - At half that pace, the 21 rows before Wave 6 (18 when this plan was written) land in about nine days from 1.1's release. The owner's wordings are what could stretch it.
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

The owner's answers are numbered apart: 1 to 554, and from 564, in `Owner-answers-2026-11-29.md`, and 555 to 563 in `P-answers.md`, both in the side-session notes of 1.1's orchestrator. 1.1.1's orchestrator (decision 858) continues the first in its own.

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
    - **Since answer 566** (859): there is a fourth occasion, with a question of its own. If Wave 6 is finished before the Office's next release, the orchestrator asks whether all, some or none of the rest of the copy strategy goes into 1.1.1 too.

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

### The owner's word since this plan was written

Recorded by R13, whose pull request is the first to land after this plan's own.

857. **1.1's mandate holds for this queue** (answer 564, 00:18:47 UTC on 2026-12-13): "Same as 1.1", over going through its six parts one at a time.
    - The six are answers 200 to 205: merging on green, what a merged row's cleanup may delete, what may be posted unasked, how many sessions run at once, usage, and decisions one at a time.
    - So the orchestrator doesn't ask for it again before the first row starts (*The queue*, below, and §8).

858. **A fresh session runs 1.1.1's queue, and the owner opens it** (answer 565, 00:35:34 UTC): "New session that i will open." A fresh session was the recommendation, over going on in 1.1's.
    - The mandate (857) passes to it, through `Handover-2026-12-13.md` in the side-session notes of 1.1's orchestrator.

859. **The rest of the copy strategy stays after 1.1.1, with one way in** (answer 566, 01:12:48 UTC): "I think current placement is ok. If we finish the reindexing wave 6 before the next office of the historian release, I can choose to fold some or all of that work into 1.1.1 at that time." The recommendation was to add Copy-6 beyond the main paths to 1.1.1, as a wave after Wave 5.
    - So no row of this plan is a Copy row, and Copy-6 beyond the main paths and Copy-7 stay in §6.
    - Once Wave 6 is finished, if the Office still hasn't published, the orchestrator asks the owner whether all, some or none of that work goes into 1.1.1. It is a fourth occasion, beside decision 850's three.
    - Copy-7 waits on the owner's choice D4 either way (`App-Copy-Strategy-2026-12-04.md`, §6).

Recorded by L126's pull request, from the orchestrator's reading of the twelve issues filed from 2026-12-13 to 2026-12-16.

885. **The seven fixes filed since 2026-12-13 go into 1.1.1** (answers 586 and 587, 21:12:15 and 21:21:04 UTC on 2026-12-16). The owner asked the orchestrator to "read the issues filed since Sunday to determine whether they should be added to the plan of record for 1.1.1", and answered its placements "Yes, add all seven", over keeping them after 1.1.1.
    - #2264 to #2268 had gone after 1.1.1 in L124's records (#2269). The owner had been asked only whether to file them (answer 583).
    - **#2264** is a new row, L145, in Wave 2. #2265 goes to L137, #2266 to L142, and #2267 and #2268 to L135.
    - **#2274 and #2275** are a new row, L146, in Wave 4. The web edition's accessibility audit found both in pages the app draws too.

886. **Three features join 1.1.1** (answer 588, 21:37:35 UTC): "Yes, add all three", over adding only #2277's links, and over keeping all three for later.
    - **#2272 and #2276,** the owner's, are a new row, L147, in Wave 4, after L131. The reader's rail opens the three Series Maps, and a tile opens Chronology on the week either side of the document's date.
    - **#2277,** the owner's idea, filed by a web session, goes to L134. *Documents Cited, Not Included* links each document to its page on history.state.gov.
    - The costs were put with the question: L147 asks the owner for a tile's words and how the three maps are offered, and the owner retakes the iPad's and the Mac's captures of the rail.
    - *In brief* changes with it. What hasn't merged when the Office publishes still waits for the next version.

887. **The web edition's two stay with its own sessions** (answer 589, 21:38:47 UTC): "Yes, leave them", over giving #2273's one keyword to L134.
    - #2271 (the app calls the web edition *FRUS Explorer for Teams*, once it ships under that name) and #2273 (`CollectionExportTally.init(documents:options:)` made public) have no row here, by decision 852.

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

### Rules that still bind

**The queue**
- One pull request lands at a time. The orchestrator squash-merges once A and B pass, the branch holds `v2`'s head, and its session recorded its Mac runs. That was 1.1's mandate (answers 200 to 205), and the owner has renewed it for this queue (decision 857). GitHub's auto-merge stays off. `v2` is merged into a branch normally, never `-s ours`.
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

### L124's, 2026-12-13

*The owner kept them all on 2026-12-13: 868 with the rows' other extra fixes (answer 579, "Keep all six", at 22:36:14 UTC, over going through them one at a time), and L124's own choices with the other rows' (answer 582, "Keep them all", at 22:39:42). 863, 866 and 867 are the owner's own (answers 569, 574 and 575).*

860. **Search's Person filter offers people, and filters to the one picked** (#2210, the plan's brief).
    - **A name finds a person by any spelling their volumes print,** in any word order, with or without its accents: *chou en-lai* finds Zhou Enlai, and the row says *Also printed as “Chou En-lai”*. Of the index's 63,661 entries, 29,930 print a name other than their person's main one.
    - **The rows** are those whose main name matches and those a spelling finds, the most mentioned first, 20 at most. Each gives the person's role, years and documents, since 22 people share their main name with someone else. A line says when there are more, when no name matches, and when the app hasn't gathered the people yet.
    - **A pick sets what Facets' *People* sets:** the person, their name and one of their entries in a volume. The chip, the Mac's token and Filters show the name, and never a code or a number.
    - The kit's `personsMatchingName(_:limit:)`, which listed one volume's entries, is gone.

861. **A search finds its person again each time it runs: by the name it keeps, then by the entry, and by the number last.**
    - **Why:** the index numbers its people again whenever a volume is added, removed or corrected, and differently on each device. One volume moves a median of 5,989 of the 18,019 numbers. A saved search kept the number, and from its second run on it could open on someone else under the right name. 1.0 and 1.1 both do it.
    - **The name comes first** because an entry was kept only after such a move, so it can be someone else's. A name that fits one person settles it. Where two have it, the entry decides between them.
    - **Where no volume on the device names the person,** the search keeps its chip and finds nothing. Dropping the filter would widen the search under a name that promises one person. A filter on screen when the index changes is still dropped with the alert that says so (#747).
    - **The same rule for everything that runs a saved search:** Search, the count of new results, smart collections, the Word Cloud, the map's sets and summarization runs.

862. **Two people of one name are told apart without asking the reader.** The orchestrator's note had asked for both to be offered.
    - It concerns 22 people, with 11 names between them. A search that keeps an entry is settled by it.
    - One that keeps none, or whose entry isn't on the device, takes the one of that name whose number is nearest to the number it kept. In a trial on the whole index, with one volume added or removed, that was right 12,672 times and wrong 12. Taking the most mentioned would have been right 9,361 times and wrong 3,323.

863. **Picking the person for an old saved search updates that saved search** (the owner's answer 569, at 02:38:56 UTC on 2026-12-13: "For L124, remember it", the orchestrator's recommendation, over the row's, which was to leave the saved search alone).
    - **What it is for:** a search saved in 1.0 or 1.1 by typing a name holds one volume's code for the person, and 4,309 of the index's 16,421 codes stand for more than one. It runs by the code as it did, its chip reads *One of 8 people*, and Filters ▸ Person lists them.
    - **It writes the person and nothing else,** into every copy stored under the search's id (#1791). Words or filters changed on screen since it was opened stay out of it.
    - **The count of new results is taken again at once,** so a change of filter never reads as new documents.
    - **Anyone in that list is the choice, picked there or found by typing their name** in the field above it. The first build kept only a pick from the list, and the orchestrator found that a typed one was lost, under a sentence that promises it. Typing the name of someone who isn't listed, and a pick in Facets' *People*, where the reader is exploring results, change the search on screen alone.
    - **A wrong pick is put right in the same place:** the list stays, with the chosen person checked, until another search is opened or the filter is cleared or set for someone who isn't in it. Choosing again updates the saved search again.
    - **A device still on 1.1** could open that search on someone else until it is updated. The owner was told so.

864. **Where a code means one person, the search finds them each time, and nothing is written.** No one has asked for a change to the saved search, and a device still on 1.1 would be put at risk for nothing.
    - **The mark a count leaves says which way it was counted** (`SavedSearchFreshness.countedByPerson`, in the mark's own JSON, so no stored property is added). A mark from 1.0 or 1.1 says nothing, which means by the code. Where the two ways differ, the mark is taken again and no badge shows. *berlin* with the code under *Adenauer, Conrad* goes from 154 documents to 873, and without this it would read *+719 since last run*.
    - **A device that can't find the person takes no count:** one whose index hasn't gathered its people yet, as while it indexes its first volumes, or with no volume that names them. The reader's devices share a mark, and a zero kept there would read on the others as every document of the person being new.

865. **My Volume Scopes says how many scopes it holds, *5 saved*,** and nothing of what is applied (#2242). Applying one fills the volume picker, whose own row then counts the volumes.

866. **The filter's new sentences stand as drafted** (the owner's answer 574, at 03:32:18 UTC on 2026-12-13: "Yes, as drafted"). They are a row's three lines, the three lines that can stand under a typed name's matches, the two over the people a saved search can't tell apart, and *5 saved*.

867. **The method appendix says both faults of the old filter:** *filtered by one volume’s code for a person, which can miss that person in other volumes and include other people* (the owner's answer 575, at 03:43:11 UTC on 2026-12-13: "Say both", which was the orchestrator's phrase. This row's named only the people it let in).
    - It replaces *filtered to one person, as one volume spells the name* (decision 724, answer 377). The owner chose that from what they had been told the filter did, and it did something else: it never looked for a spelling. It looked for a code, which other volumes give to other people, and which many volumes don't use for this person. By the code it offered first for *Kennedy, John F.*, it finds 522 of his 4,147 documents, and 4 of other people's.
    - It prints for a search recorded by 1.0 or 1.1 with that filter, and for a saved search until its person is chosen. A person picked in 1.1.1 reads *filtered to one person*, as a pick in Facets does.

868. **On iPhone and iPad, Filters brings the Person field to the top of the form when a typed name has been looked up** (on the orchestrator's word, at 04:35 UTC on 2026-12-13; kept by the owner, answer 579).
    - **Why:** the form brought the field up only as far as the keyboard, so everyone it found was behind the keyboard until the reader dragged the form up, and so was the line that says no name matches. This row's walk on an iPhone found it. 1.1's form is laid out the same way.
    - **Once for a name typed:** the letters after its first change the list, and leave the form where the reader has it. The Mac's form is as it was.
    - **In a commit of its own,** `1f09c1b7`, so that it could be dropped.

### L125's, 2026-12-13

*L125's own choices, where the issues and the brief left them to the row. The owner keeps them all, by two answers of 2026-12-13: 873 to 875 by 579 ("Keep all six", at 22:36:14 UTC), and the rest by 582 ("Keep them all", at 22:39:42), with what 869 changes once, the first time the update opens.*

869. **Every window group has an id of its own, and no id begins another** (#2214; the row's own choice of names).
    - **The names:** `frus.main` for the main window, `frus.document` for a document's own, and `frus.` with what it shows for the rest. The Research Guide's is `frus.guide`, since `frus.researchGuide` would begin with the Research window's `frus.research`. The four groups that had an id keep it, so their windows aren't lost at the update.
    - **Both guards the brief named, not one.** The helper that raises a window (`bringMacWindowToFront`) asks for the whole id now, by a rule of its own (`SceneWindowName`), and a test holds every pair of declared ids to that rule, on each platform.
    - **An id is for good.** It is the name a reader's windows are saved under, so changing one loses their places, as this update does once.

870. **The window that belongs to no document is one value, and only it takes a look-up or a volume** (#2211, on the issue's own suggestion).
    - **One window each:** `SourceExplorerRequest.noDocument` for Window ▸ Source Explorer and **Look Up in NARA**, and `GraphWindowRequest.noDocument` for Window ▸ Cross-Reference Graph and a volume's graph button. macOS keeps one and brings it forward.
    - **A window 1.1 left open from the Window menu has no value.** After the update it comes back on its list and takes no look-up, so that one window answers each.

871. **Every Source Explorer window is titled *Source Explorer*, and a document's own names the document beside it** (#2234, on the issue's own rule).
    - The document is the window's subtitle, by `MacDocumentTitle`'s rule: *1946 v6 · Doc 475*. The Window menu lists the two together, *Source Explorer (1946 v6 · Doc 475)*.
    - The title is the same on all three segments, so **Collections** no longer reads *Archival Collections* there. Browse's own list of collections keeps that title.

872. **A collection file goes to the main window already open, by a line on that window's view and not by the app's delegate** (#2232; the brief expected the delegate's).
    - **Why:** the issue offered both. The view's line was measured first, in small test windows, and is enough: macOS gives the file to the open window and makes no other. Links, Handoff and Spotlight go where they went.
    - **Collections is raised twice.** macOS puts the main window back in front just after the app has the file, so the app raises Collections again once that has passed.
    - **With no main window open,** macOS still makes one, since something has to take the file.

873. **A volume's graph stays that volume's** (the fault this row found; the orchestrator's answer of 02:28 UTC on 2026-12-13, then the owner's 579).
    - **What it changes:** a graph window draws its own document, or the document or volume picked in it. Until now an open window with neither took whichever document last opened a graph, anywhere in the app.
    - **What a reader also sees:** Window ▸ **Cross-Reference Graph** opens on its list of volumes, as the Mac manual says, where it opened on the last document graphed.
    - It is a commit of its own, `71aa918c`.

874. **A window that comes back before the app has started fills once it has** (the second fault this row found; the orchestrator's answers of 07:01 and 07:23 UTC on 2026-12-13, then the owner's 579).
    - **Why it belongs here:** a window left open is drawn at the next launch before the app has opened its index. 1.1 has the fault too, but #2214 brings more windows back, and on an iPad it brings them back with no main window beside them, where the fault is at its worst.
    - **The launch's work belongs to no window.** The observer that dates each change, the word cloud's reference, the meaning vectors and Search by Meaning were started by a main window alone. Any window starts them now, once, the observer first (`finishLaunch()`).
    - **A window that looks for its data once waits for the index,** behind the page the app already has for it, *Preparing your index…*: Cross-Reference Graph on the Mac, and Chronology, Corpus Analytics and Word Cloud on both. Chosen over teaching each view to look again: one line on each window, and a view made after the index is open finds what it looks for.
    - **A ranking waits for the meaning vectors:** Related Documents', and Project Home's suggestions, which are saved, so that a poor ranking stayed until the next refresh.
    - **Whoever asks for the meaning vectors while they load waits for them,** as for the word cloud's reference (#1608) and the series maps (the orchestrator's answer of 10:50 UTC). The launch and a **Series Maps** window that comes back ask at about the same time, and the second was told there was nothing.
    - It is two commits, `7d4867b0` and, for that last wait, `5be5fe5b`.

875. **On an iPad, what comes from outside the app opens in a main window** (the third fault this row found; the orchestrator's answer of 09:17 UTC on 2026-12-13, then the owner's 579).
    - **Why it belongs here:** iPadOS hands a link to the app's window in front, and only a main window listens for one. So a link tapped in another app did nothing while a document's own window was in front, in 1.0 and 1.1 too. #2214 brings such a window back in front after a restart, where 1.1 made it a main one.
    - **The iPad's twelve document and tool windows take nothing from outside the app,** by one line in the modifier they all carry (`AuxWindowOriginModifier`), and iPadOS brings a main window forward, or makes one. Chosen over a listener in each: a link would then open a document over the work in that window, and a collection file has no place there.
    - **The same line covers** a collection file opened from Files, a Spotlight result and Handoff. A link was tried; those were read, not tried.
    - It is a commit of its own, `02bc03e9`, with `f4ce9351` for its test's entry in the runbook and `9889c2e4` for a sentence of the iPad manual.

### L127's, 2026-12-13

*876 to 882 are L127's own choices, where decision 853 and §2 left them to the row. The owner kept them all, with the other rows' (answer 582, "Keep them all", at 22:39:42 UTC on 2026-12-13). 883 and 884 are the owner's own (answers 573 and 576).*

876. **The app's copy of the corpus is the commit `volume-annotations-index.json` names** (`corpusCommit`; the row's own choice).
    - **What it changes:** decision 705 left that file at its stamp, because nothing read the field. The watch reads it now. So a change that takes in any newer file of the Office's makes that file again, even when its counts stand. Otherwise the watch goes on listing what the app already has.
    - **With it:** `corpus_watch.py vocabulary` writes `tools/corpus-watch/vocabulary.json` again, the list of markup the app has met, and the two are committed together. The watch's selftest, which CI's job A runs, fails while they name different commits. L128's runbook has the step.

877. **Five kinds of news get a comment** (the row's own choice): a new volume, documents added, documents renumbered, a file the app may misread, and anything taken out again.
    - **The last isn't in §2's table.** The first comment starts a release, so another has to be able to stop it. `frus1981-88v38` was taken out two days after it landed, in August 2024. Documents count as well as volumes, so a second comment comes when documents go again before the app has taken them in.
    - **News is what came since the last reading and isn't in the app's copy.** So a volume the app has, taken out and put back with a correction, isn't called new, and starts no release.
    - **Everything else is in the issue's description alone:** corrections, documents removed that the app has, and the Office's open pull requests.

878. **"May be misread" means markup or ids the app's parser has never met** (the row's own choice).
    - **Why:** the watch can't run that parser. It looks for a file that isn't well formed, for documents with no id or with one between them, and for a kind of division or an element that no volume had at the app's commit.
    - **What it misses:** markup the app has met, in a place where it hasn't.

879. **The issue remembers how far the watch has read** (the row's own choice), in a line GitHub doesn't show, at the end of the description and of each comment.
    - Only what `github-actions[bot]` wrote is believed, since anybody can comment on a public issue.
    - The comment is posted before the description is written. So a run that stops between the two neither loses the news nor tells it twice.
    - Closing the issue stops nothing. The next news opens it again.

880. **The job that can write never opens a file of the corpus** (the row's own choice).
    - The first job clones the corpus with nobody signed in, reads it, and can write nothing. The second can write issues and nothing else, and all it has of the corpus is the first one's report.
    - **The Office's open pull requests are listed with the first job's read-only token.** Without one, GitHub allows an address 60 requests an hour, and its machines share theirs. They are read in a step of their own, whose failure costs the issue that list alone, since anybody can open one. No word of one is printed.

881. **What tells the owner that the watch has stopped** (the row's own choice).
    - A run that fails sends GitHub's email to whoever last changed the schedule.
    - A run that never starts sends nothing. The issue says when it was last written, and that the watch has stopped if that is more than three days ago.
    - **Offered, not built,** and the owner left it so (answer 582): a check in CI's job A that the watch ran in the last three days. It would fail a pull request for something that isn't its fault, and only while pull requests are being opened.

882. **The Office's subject export isn't watched** (§2 asked for it). The place it comes from isn't public, and the issue says that the watch doesn't follow it. The people registry is watched: the issue says when it last changed, and when the app's copy of it was made.

883. **The watch is turned on, with its text as it stands** (answer 573, 03:05:19 UTC on 2026-12-13): "Yes, turn it on", as recommended, over changes to the text, or landing it without the daily schedule.
    - **They read** the issue as it would stand that evening and on an evening with news, and a comment from a real day for each of the five kinds. No sentence of those has changed since.
    - **That text left out some of the tool's sentences,** and didn't say so. They went to the owner in a second one (decision 884).
    - **Its first run is made by hand** once it has landed, and the owner checks that GitHub's email came.

884. **The watch may use the rest of its sentences** (answer 576, 04:11:22 UTC on 2026-12-13): "Yes, as they stand", as recommended, over changes to them.
    - **They read** every sentence the first text left out: the comment for documents taken out again, which was written after their first answer; the lines for cases that no day in its examples brought up; and the issue's other lines and titles.
    - **From here on,** a new sentence of the watch's, or a change to one, goes to them before it can be posted.


### L126's, 2026-12-13

*The owner's answers 567 and 571, then the row's own choices and what it found. The owner kept every one put to them on 2026-12-13: answers 579, 580 and 582.*

888. **A zoomed map figure's caption opens with the part it shows** (answer 567, "Use the first", at 01:53:32 UTC on 2026-12-13, the recommendation, over the *Timeline* caption's pattern and over the old opening with a sentence added). It settles what answer 550 put off.
    - ***Meaning*:** "The figure shows part of the map, with 21,085 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026."
    - ***Cross-References*:** "The figure shows part of the graph, with …", then "It draws lines to show the cross-references that are established in editorial annotation."
    - **Under a scope with documents outside the figure,** the scope's sentence ends "…, and shows 874 of them." With all of them outside, it is "This figure does not show the 963 documents in …, so it colors none." The owner saw both with the question and changed neither. The graph's say "colors and labels".
    - **A figure of everything keeps its caption.**

889. **Three more lines of a zoomed figure go in as drafted for now, and a future Copy row revisits them** (answer 571, at 02:58:14 UTC on 2026-12-13, in the owner's words: "Use L126's three lines for now. A future Copy row should revisit these revisions in the context of other updates to how the app handles user-facing text on screen or exported outputs.").
    - **A slice's caption:** "The figure shows part of the layout, with 61,935 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026."
    - **The map's frame line,** in the method kept inside the image's file, gives the documents in view beside the size of the view: "… grid units in view, with 21,085 of the map’s 314,616 documents".
    - **The graph's frame line,** which its method didn't have: "Frame: the figure shows part of the graph, with …", and where that part is on the graph's own grid. Of everything, it is "Frame: the figure shows the whole graph."
    - **The map's frame line still says that its numbers are recorded "so this exact view can be restored",** and the app has no place to enter them. The recommendation was to correct it now. It wasn't one of the three lines, so it stays, and goes to the same Copy row.

890. **An export's time is set where its file is made** (#2212; the row's own choice). `SeriesExportBox` sets it as it writes the CSV or draws the figure, whatever time the statement came with, and the file's name takes its date. *Archival Analytics* had its own copy of the box's two functions, so it hands its exports to the box now, and one test drives the one place all fifteen charts pass through.

891. **A CSV's method line is a row of two cells, `#` in the first and the line in the second, quoted** (#2216; the row's own choice, which the owner kept in answer 582).
    - **The mark isn't inside the quotation marks,** because R, pandas and DuckDB skip a line only where the mark is its first character. `"# the line"` in one cell would have mended the spreadsheet and broken the script.
    - **An empty line stays `#`.** A line break inside a line, which a research question can hold, is written as a space: what followed it would begin a line with no mark.
    - **A cell of the table that holds a `#` is quoted,** so that a script told to skip comments doesn't cut its row short.
    - **One function writes them for both files,** the charts' and the query log's method appendix.

892. **A CSV writes its numbers one way in every region** (#2216; the row's own choice, from the issue's *Expected*, which is wider than Keyness; the owner kept it in answer 582): 0 to 9, a point for the decimal, nothing between the thousands, and a percent with its sign (`42.3%`).
    - **On screen** a decimal and a percent keep the reader's region. A year or a count in *About the Series*' tables is written in 0 to 9 there too, as every other chart's table writes it; only a region with digits of its own sees a difference.
    - **The trade-off:** where a region writes decimals with a comma, a spreadsheet may have to be told that the file uses a point. Both manuals say so.

893. **A figure shows the whole map or graph where every document is in view** (#2213; the row's own choice, which the owner kept in answer 582). It is counted from the places the picture is drawn from, and not read off the camera.
    - **So a small zoom that leaves nothing out is still the whole,** and the words can't give a count the picture doesn't hold. `SemanticMapExport.FigureFrame` does the counting, so every host must give it the places.
    - **It mends a sentence that could never print.** The map's method says "the entire map is in frame" for a view 32,768 grid units each way, and the app frames the map at 30,000.
    - **What else follows it:** "It names only their regions." is left out where the figure names none, and a small set's markers are explained only where the figure shows one.

894. **An exported file is named for the reader's own day** (found in this row; the orchestrator's yes at 02:51 UTC on 2026-12-13, and the owner's answer 579, "Keep all six", at 22:36:14 UTC). No issue was filed.
    - **The day was UTC's,** in 1.0 and 1.1, so a chart, a map or a word cloud exported after 7 PM in Washington in winter carried the next day's date in its name. What the file says inside was right.
    - **The name keeps its form,** `FRUS-Analytics-…-2026-12-12.csv`, whatever calendar or digits the reader's region uses, so that names sort.
    - **It names the moment the plate prints.** `filenameStem` has no default date any more, so each caller passes its own statement's, and a word cloud's caption, metadata and name come from one statement.

895. **Under a scope, a region's documents and eras are both counted in the scope, and every region that holds one of its documents is listed** (found in this row; the orchestrator's yes at 06:39 and 06:43 UTC on 2026-12-13, and the owner's answer 579, "Keep all six", at 22:36:14 UTC). No issue was filed.
    - **What was wrong, in 1.0 and 1.1.** The regions' CSV gave a region's documents in the scope beside its eras' counts for the whole series, and VoiceOver's list named the era that held most of the whole region: in Truman's term it said "8,735 documents, mostly 1900–1944" of a region where 8,684 of them are from volumes of 1945–1990. Over the 107 subseries it named the wrong era for 244 of 1,736 regions, and over the 26 presidents' terms with documents on the map for 104 of 704. Both also left out every region with one to four of the scope's documents, without a word.
    - **Five documents are still what a name on the map needs.** The table and VoiceOver's list take every region with one.
    - **The list's opening line counts the scope:** its documents in the regions listed, and its documents that stand between regions. It gave the whole series' two counts.
    - **"Mostly" needs more than half.** A region whose eras are tied, or that has one document, is given no era. The owner kept that in answer 582, over new words such as "1 document, 1945–1990".
    - **A row of the list selects its own region, or a document in it.** It selected whatever the map draws at the region's center, which under a scope is often nothing, and can be another region's name or document. Where it is either, the row opens its own region's card.
    - **Choosing a region on the map still gives the region as the series has it,** on purpose: its card says "in the series", and gives the scope's count beside it.

896. **The cross-references' export says where its citations are counted from** (found in this row; the same yes, and the owner's answer 580, "Use new words", at 22:37:15 UTC on 2026-12-13, over keeping the old sentence until the Copy row that revisits these exports). Under a scope, the table of the most-cited documents and the graph's figure said that "every count in this export is taken inside that scope". A document's citations are counted from the whole series, as the owner decided in answer 304 and the figure's own lines say.
    - **The table, for a scope of volumes:** "The current scope covers 10,476 of them, and this table lists the most cited of those. Their citations are counted from the whole series, not only from these documents."
    - **The table, for a tag, a set or a president's term:** "This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents.", and then the scope's own sentence.
    - **The figure** gives the scope's count, "The current scope covers 10,476 of them.", or the scope's own sentence.

897. **The semantic map's exports claim no more of a scope than is true of them** (found in this row; the orchestrator's yes at 06:53 UTC on 2026-12-13, and the owner's answer 580, "Use new words"). The regions' CSV and the figures of the map and of a slice said the same of every count, over a line that counts the whole map's 140 regions.
    - **The CSV,** whose own rows are the scope's now: "The current scope covers 10,476 of those documents, and this table counts only documents inside it.", or "This table counts only documents inside the current scope.", and then the scope's own sentence.
    - **A figure** gives the scope's count, "The current scope covers 10,476 of those documents.", or the scope's own sentence.
    - **The *Timeline*'s export keeps the old sentence,** which is true of every count in it.

### L128's, 2026-12-13

*898 is #2256's fix. Where its rule went, 899 to 901, and 903's test are L128's own choices, where its brief left them to the row; the owner kept them all with the other rows' (answer 582, "Keep them all", at 22:39:42 UTC on 2026-12-13). 902 to 906 are the owner's own: answers 584, 570, 572 and 581.*

898. **A document whose two dates name one moment is dated to one day, the start's, in the series maps too** (#2256; the row's own choice of where the rule goes).
    - **What a reader sees:** Document 322 of `frus1981-88v13`, Secretary Haig's memorandum to the President from Paris, is drawn on the Timeline at June 4, 1982, the day the rest of the app gives it. It prints no date; an aide noted that it was written at midnight on June 3. 303,031 documents are placed on their day, and 11,165 counted as a span.
    - **Where the rule went:** into `maps_corpus.date_range`, beside the rest of the index's rule, which has the two values as the Office wrote them. The issue pointed at `maps_data.py`, which sees only the two days. Its swap of a backwards range stays there as a guard, with its comment corrected.
    - **The files** were made from `e971439bc`, the Office's newest commit when they were, at 01:46 UTC on 2026-12-13, since the maps' exports say they were (answer 387).

899. **The path for documents added to a published volume is a section of its own in the release runbook, and the four scripts it uses are printed there** (§10b and §10d; the row's own choice).
    - **Why printed:** the brief has the row commit the runbook, its records and #2256's change, and no new tool. One command writes the scripts into a folder, byte for byte the ones the rehearsal ran. They can become files under `tools/` if the owner would rather.

900. **On that path the manifest is made from the local files, not from GitHub** (the row's own choice).
    - **Why:** every run then reads one commit, whatever the Office publishes while they go on. `frus1981-88v16` changed in twelve commits in the 13 days after it landed.
    - **What it gives up:** that run keeps each volume's title and editors as they were. So the two files' are compared first, and the online run is used where one moved.

901. **The rehearsal's starting file was made by hand** (the row's own choice).
    - **Why:** the Office never published `frus1981-88v16` without its Venezuela chapter.
    - **How:** the chapter's 26 documents as pending ones, in the words the Office wrote for the Peru chapter's; its line in the revision record as it stood before; its row, its tag and the volume's last date taken back; and the persons and terms that only the chapter names taken out of their lists.

902. **The rules file's model plate says 303,031, as the proof prints it** (`.claude/rules/copy.md`, the owner's own chronology plate, decision 610; the owner's answer 584, at 22:42:14 UTC on 2026-12-13: "Yes, change it").
    - **Why:** the plate says "as the proofs print them", and the proof prints 303,031 since #2256. The plate is the owner's text, so the row offered the change and didn't make it on its own word.
    - **What changed:** that one number, and nothing else in the file.

903. **1.1.1 asks for the search-by-meaning files as they stood at one commit, not for the newest on `main`** (the owner's answer 570, 2026-12-13, 02:42:30 UTC: "For L128, change it").
    - **Chosen over** leaving the address on `main`, and over naming a tag, which can be moved by mistake.
    - **What a reader sees:** nothing new. After a release that replaces a volume's file, those still on 1.0 or 1.1 can go on finding that volume by meaning, and so can the new version's testers from its first build.
    - **What each release that changes a file does,** before its build: the owner pushes the file under a tag, the app names that commit, and `Scripts/check_semantic_shards.py` reads every file there against the bundled list. `main` keeps the files 1.0 and 1.1 ask for, and a tag whose commit a version names is never moved or deleted.
    - **A forgotten commit fails the unit target** (the row's own choice): `SemanticShardFetcherTests` holds the commit and the list the check last passed on, and only a passing check prints them.

904. **Four bundled archival files are made again for 1.1.1, whether or not the Office has published** (the owner's answer 572, 2026-12-13, 03:03:41 UTC: "Yes, fix it").
    - **The fault, in 1.1 as shipped:** Browse ▸ Archives ▸ Classes lists some classes twice and leaves others out. `462.00-R` (422 documents) and `462.00R` (19) are two rows, where the index has one class of 441. In all, 301 classes fill 618 rows, and 362 classes (1,589 documents) aren't listed under any spelling. A listed class still opens. (The question put to the owner said that 753 were missing. That counted spellings: 389 of them belong to classes that were already listed under another.)
    - **The cause:** `collection-authority.json`, `collection-usage-index.json` and `provenance-flow-index.json` (October 20) and `external-citation-index.json` (November 26) were counted by rules the index has since left (L26, L72). They had been kept for the Office's next volume.
    - **Chosen over** waiting for that volume, which would let 1.1.1 ship with the doubled rows.
    - **Who makes them:** R15 if the Office has published, since its path makes all four. If it hasn't, R14, before its checks begin. The step is in R14's row, with the tests and texts it moves. The website's figure is the owner's to approve.

905. **The tools that make those files read a note's class by its volume's year, as the app's index has since version 77** (L128's finding; the orchestrator's provisional yes at 06:19 UTC on 2026-12-13, and the owner's answer 581 at 22:38:32 UTC: "All three").
    - **The fault:** some volumes of 1913 to 1918 cite a class by its number alone (`File No. 138/55`), and in a volume before 1912 the same form is a case number. So the reading needs the volume's year. The app's index passes it, and the tools didn't: 42 documents were left out of their class, and three early numbers were counted under classes that don't exist.
    - **The change:** `ExportClassification.derivedKeys` takes the year, with no default, and its six callers pass it. A default of `nil` is how the tools fell behind without a test failing.
    - **Proved** by making the usage file once more and comparing it with the app's index (version 78): all 24,149 of its counts agree, over 196,266 notes and 11,122 classes. Without the change 16 counts differ, and they are those 45 documents.
    - **Its commit stood alone, so that it could be dropped.** The owner kept it, so R14 only runs the tools.

906. **A fifth file is made again with those four: `source-provenance-index.json`** (L128's finding; the orchestrator's provisional yes at 06:47 UTC on 2026-12-13, and the owner's answer 581 at 22:38:32 UTC: "All three". Answer 572 had named four files).
    - **The fault, in 1.1 as shipped:** About the Series' chart of where the documents came from puts 83 source notes under *Other / Unclassified*, and 6 under *Other NARA Collections*, that the app's own index files under the central files. That is 89 of 269,288 notes, in 17 volumes: too few to see in the chart, but its numbers and its exports carry them.
    - **The cause:** the file is of October 10, and L72 taught the parser to read those notes on November 29. No row measured the file after that.
    - **The cost:** about two minutes of the lock. No text, proof or picture was found that quotes the figures it moves.
    - **And the Office's notices for documents not yet released leave its count of source notes** (the same answer). The file counts each as a note that cites nothing: 696 when L128 counted them, 397 in `frus1981-88v16` and 299 in `frus1977-80v27`, all under *Other / Unclassified*. The rule that leaves them out isn't written: it is R14's first commit, or R15's if the Office publishes first, unless a row before them opens the tool.

### L135's, 2026-12-17

*L135's own choices, and the go file's, where the issues and the brief left them to the row. They are the owner's to keep or change. 910's sentence is the owner's, as L135 wrote it (answer 598, at 02:57:11 UTC on 2026-12-17), and 913 to 915 are the owner's answers 602 to 604.*

907. **The Collections window's line about other projects sits inside the collection's pane, across its column** (#2220; the row's own choice of where).
    - **What a reader sees:** with a project open, the line *Showing collections from every project, including ones outside “…”* sits just above the collection's two columns, and its gray spans the window. Before, a blank band about 52 points tall lay between them, over the *Contents* label and the first row.
    - **Why there:** on the Mac, `.inspector` wraps its view in a split container, and a view stacked above that container left the columns laid out as though they began under the toolbar. Drawn inside the pane that carries `.inspector`, above its two columns, the line moves the columns down with it.
    - **Its gray spans the column** because the line takes the column's width before its background, as the go file asked. With no collection chosen, the line stays over the page that asks for one. With no project there is no line, and no band, before or after.

908. ***Configure* keeps one line at its own width, and the row's text gives way** (#2233; the issue's first fix, as the go file asked, over its other, the icon alone in a narrow row).
    - **The change:** `ConfigurePill` takes `.lineLimit(1)` and `.fixedSize(horizontal: true, vertical: false)`. A section's *Section defaults* is the same button.
    - **On the Mac,** with the inspector open, the button keeps one line at the window's default width (1,140 points), at 900 and at its narrowest (849). At 849 the row's title wraps and its volume is cut short.
    - **On an iPad:** the iPad mini (A17 Pro) under iOS 27.0, full screen in portrait (744 points). The contents column is about 372 points, *Section defaults* keeps one line, and the heading's text is cut short. There the inspector opens as a sheet, so the column doesn't narrow under it. A window up to about 652 points wide is compact, and shows the row's chevron instead of the button.
    - **Its test hosts the button** as iPhone and iPad lay it out (`ConfigurePillSizeTests`). Without the two modifiers it fails in all four cases: offered 60 points, *Configure* took three lines and *Section defaults* five.

909. **On the Mac, the first run's choice of what to download sits under its question, at its own width** (#2238; the issue's first fix, as the go file offered, over its second, the short labels the iPhone and iPad use).
    - **Before:** the choice sat beside the question in 320 points and drew about 326, past the panel's margin, where the issue measured 368. The question broke onto two lines.
    - **After:** it sits under the question, 368 points wide in a column of 488, and the question keeps one line. The Mac's first run is always 560 points wide, so no window size changes that.

910. **The Ready step reads two facts, and a device that already holds volumes gets a sentence of its own** (#2240; the issue's third sentence, in the row's words, which the owner kept: answer 598).
    - **The facts:** whether the device holds a volume, and whether anything is queued to download, the two the finish stores its outcome from (`OnboardingCompletion.finishedEmpty`). Before, the step read only whether the finish left the reader with nothing to read. So a *Skip* on a device that held volumes was told *Your volumes will download and index automatically. You can start searching in minutes.*
    - **The sentence,** for nothing queued on a device that holds volumes: *Nothing new is downloading. You can search the volumes already on this device. If you don’t have a project yet, one named “My Research” is ready.* The other two are unchanged. A reader meets it after Settings ▸ Data & Recovery ▸ *Fix iCloud Sync*, which keeps the volumes and starts the first run again.
    - **The owner kept the sentence as L135 wrote it** (answer 598, "As L135 wrote it", at 02:57:11 UTC on 2026-12-17). It was chosen over the same sentence with the count the check copy would show, *You can search the 298 volumes already on this device.*, and over words of the owner's own.
    - **It is shared code:** `FRUSCoreKit/Onboarding/OnboardingCopy.swift`, with `readyBodyHeld`, and `readyBody(hasVolumes:hasQueuedDownloads:)` in place of `readyBody(nothingDownloading:)`. So the web edition's note is owed after the merge.

911. **A document's graph window names the document the graph is centered on, under its title** (#2267; the issue's fix, by decision 871's rule).
    - **What a reader sees:** *Cross-References*, with *1961-63 v5 · Doc 10* under it, as the document's own window is titled (`MacDocumentTitle`). The Window menu lists *Cross-References (1961-63 v5 · Doc 10)*, so two graphs read apart there.
    - **It follows the graph.** A double-click on a node, or its menu's *Recenter Graph*, recenters the graph on another document, and *Back* returns it; the window's name moves with it. The row's first build named the document the window opened on, and the row found that by reading its own change. So the subtitle is the graph view's, read from its center, and the window view is `v2`'s.
    - **A volume's graph** (`VolumeConnectionGraphView`) and the window's list of volumes are unchanged.

912. **File ▸ New loses its two odd entries by `.commandsRemoved()`, and the File menu gains *New Project…*** (#2267; the issue's suggestion, which the brief called untried, and the row's own choice of the new item).
    - **Tried here,** on the New Project and About window groups. File ▸ New lists neither, and *About FRUS Explorer*, in the app's menu, and *Research ▸ New Project…* still open their windows.
    - ***File ▸ New Project…*** opens the New Project window under the Research menu item's key and words (`menu.research.newProject`), so it adds no string.
    - **Left:** File ▸ New's *New Project Home Window* and *New Research Note Window*, which open on *No Project Selected* and *No Note Being Composed*. They were offered to the owner, not taken, and are L149's (914).

913. **L135's first finding gets a row of its own, L149, after L135** (answer 602, "A row after L135", at 03:05:00 UTC on 2026-12-17, over leaving the line as it is).
    - **The row:** L149, *Collections' project line fills its width on iPhone and iPad*. No issue is filed: the findings are L135's, in its record.
    - **The finding:** on iPhone and iPad, Collections' line about other projects takes no width before its gray. Scoped to a project with no collection hidden, its gray would be only as wide as its words. L135 read it in the code and didn't see it.
    - **Lands** after L135, which offered to take it but was landing. L135's session builds it once L135 has merged: it sees the line on screen first, then takes the Mac's fix (907) with a test like the Mac's.

914. **L135's second finding joins L149** (answer 603, "Add it to L149", at 03:07:10 UTC on 2026-12-17, over leaving it).
    - **The finding:** on the Mac, File ▸ New lists *New Project Home Window* and *New Research Note Window*, which open on *No Project Selected* and *No Note Being Composed*. Both of L135's walks saw it.
    - **L149** shows the gap first, then puts its remedy to the owner before building it: take the two items out of the menu, or make them open on something.

915. **L135's third finding joins L149** (answer 604, "Add it to L149", at 03:12:25 UTC on 2026-12-17, over leaving it).
    - **The finding:** on the Mac, at the Collections window's narrowest width, 849 points, with the inspector open, the collection's preview column is a few letters wide. Both of L135's walks saw it.
    - **L149** shows it first, then gives the preview a usable width there.

### L134's, 2026-12-17

*922 to 925 are the owner's answers 592 to 596, each put with the row's recommendation first. 592, 593, 594 and 596 kept it, 593 in the wording of the row's addendum, and 595 chose the volume's page over it. 916 to 921 are L134's own choices, where its brief left them to the row; 921 went to the owner with 595, and they did not object.*

916. **The key check's `Backoff` sets the account's deadline, and the key check waits on none** (#2254).
    - The key names no account until Zotero answers, so there is no deadline to wait on before the check. A refused key names none, and sets none.
    - The deadline is capped at `longestWait` (60 s), as a send's is.

917. **A Zotero send clears the sheet's last error, and the file route's offer, as it starts** (#2241), by one helper (`clearLastError()`) that both routes call first: the RIS file's and the library send's.

918. **A short name's trailing range of days goes whole** (#2221). A range of months stays where it is part of what tells a volume apart: six Vietnam volumes, and frus1977-80v09Ed2's "August 1978–December 1980" before its edition. v15 now reads as v14 and v17 do ("Arab-Israeli Dispute"), told apart by the tag.

919. **Printed, every section heading and every text block of the reader's own is kept with what follows it** (#2219), not only one before a document. In the larger collection the blocks alone on pages 6 and 232 stand before generated blocks.

920. **WebKit's residue is left** (#2219): a heading at a page's foot in *R12 L112* ("1946", under the word cloud). A spacer under each heading that WebKit honours fixed it there and, in Chrome, pulled a section's notes onto the word cloud's last page.

921. **A row of one page of a volume that numbers its pages afresh in each document gets no link** (#2277), where the page map says so. The site names a page by its break's id, and those volumes' breaks carry `d1-01` or none. It went to the owner with question 595, and they did not object, so it stands (the answers file's record of 595). A row of several pages of such a volume links to the volume's page, as any row of several pages does (925), since that address needs no page's.

922. **A list whose item holds a comma is joined by semicolons, with one before the last *and*** (#2249; the owner's answer 592, "Use semicolons", at 02:30:30 UTC on 2026-12-17, the recommendation, over each name on a line of its own under *Added:* and over renaming the block *Documents Cited, Not Included*).
    - **Where:** step 2's line after a shortcut, and step 1's line under a template, whose items each hold a comma. `CollectionTemplateWords.joined` writes both, and the outline's offer (*Add …*).
    - **Why:** *Documents Cited, Not Included* holds a comma of its own, so nine blocks read as ten. The voice guide's rule 12 allows semicolons freely, and the *Chicago Manual* separates such items so (6.60).
    - **Chosen over** the names on lines of their own, which make the line taller under the shortcuts, and a block name with no comma, which renames the block in every export, both manuals and EditableContent.
    - **The manuals' own lists of the blocks follow,** where they name that block among others.

923. **Where the Persons Index's rule leaves no one, the index says the rule, in the editors' word** (#2228; the owner's answer 593, "Say the rule, tagged", at 02:44:56 UTC on 2026-12-17, the addendum's wording, over listing everyone where the rule would leave no one).
    - **The row:** "In a collection of four or more documents, FRUS Explorer lists only the people the editors tagged in at least two of them. No one in this collection is tagged in more than one."
    - **Why:** the row it replaces, *None of this collection's documents has anything to list here.*, was untrue in R12's collection, in one of whose four documents the editors tagged ten people.
    - **Why *tagged*:** the line of coverage above it says the editors *tagged* people in one of the collection's two volumes, and the index counts those tags. The 1946 telegrams name people, Stalin among them, whom the editors did not tag, so R12's draft and the row's first wording, both *named*, read false in place (the addendum to 593, received at 02:26:09 UTC).
    - **Not chosen:** listing everyone where the rule would leave no one, which needs an *unless* in both manuals, and still lists one person where one is tagged twice.

924. **An entry that keeps a collection file's passages prints them whenever none of the reader's is chosen** (#2217; the owner's answer 594, "Change the behaviour", at 02:46:27 UTC on 2026-12-17, over keeping the behaviour and changing the words). An exception to decision 281.
    - **What a reader sees:** unchecking the last highlight at *Selected passages* returns such an entry to the file's passages, with their *Left out* marks, as the settings say. "None chosen", which 1.1 stored there, prints them too.
    - **Elsewhere decision 281 stands:** unchecking the last highlight chooses none, and the document prints its heading only. At *Index / outline*, such an entry still prints its heading only.
    - **The rule is the kit's** (`CollectionSelectedPassages.selection(afterSetting:…)` and `choosesNoHighlight(_:)`), so the exports, the file writer, the settings and the web edition read one rule.
    - **The caption over such an entry's highlights says so** (put with question 594 as its addendum, and in the answer's words): "Unselecting every one prints the passages from the collection file instead." Every other entry keeps "Unselecting every one prints the document’s heading only."

925. **Documents Cited, Not Included links each row to what it cites: a document's to the document's page, a row of one page to the page's, and a row of several pages to their volume's page** (#2277, decision 886; the owner's answer 595, "Link the volume", at 02:53:01 UTC on 2026-12-17, over leaving it plain, the issue's recommendation and L134's; and the owner's answer 596, "Print the addresses", at 02:54:56 UTC, the recommendation, over linking the rows in the PDF without printing their addresses).
    - **A row of several pages** (595), such as "*FRUS*, 1943, vol. III, pp. 529 and 531.", has no one page that is the row, so it leads to the volume's page, where the reader can open each.
    - **The PDF prints each link's address under its row** (596), as the bibliography's volumes do: paper carries no link. A row of several pages prints its volume's address, the one the bibliography prints for that volume. That adds 6 lines to R12's four-document collection, and 46 to the owner's collection of 52: 45 documents and one page, counted in R12's index, where the question said "about 45". Neither holds a row of several pages, so 595 adds none.

### L129's, 2026-12-17

*926 and 928 are the row's own choices, where its brief left them to it, provisional until the owner keeps them. 927, 929, 930 and 931 are the owner's: answer 599, which kept the row's draft of the sentence the brief asked for; answer 606, which kept the row's own choice for a number typed with a mark; and answers 608 and 609, on the two findings the row offered.*

926. **A query of exclusions alone is refused with the owner's sentence for it, under the *Search Error* title every refusal has** (#2226; the row's own choice of where it shows).
    - **What a reader sees:** `-Berlin` shows *Search Error* and “A search can’t run on exclusions alone. Add a term to search for.” (decision 753), on iPhone, iPad and the Mac. A phrase of exclusions, several exclusions, `NOT korea`, an excluded group and an excluded term restored alone are the same case. Groups nested more than 32 deep, and a stray quotation mark or parenthesis, keep 1.0's sentence, which points to Search Tips.
    - **Chosen over** showing it under *No Results*: the query never ran, so No Results' last line, which says what a search covered, would describe a search that didn't happen.
    - **How the case is told:** `QueryInspector.refusesExclusionsAlone(_:)` asks the parser what the refusal's own probe asks, with a stand-in phrase beside the reader's words, and finds everything else excluded.

927. **The last line under *No Results* names what a narrowed search ran over: a count of volumes, a working corpus by name, or the documents that pass all of the filters** (#2223; the owner's answer 599, at 02:58:05 UTC on 2026-12-17: "Name what it searched").
    - **Chosen over** one sentence for every narrowed search ("the documents that pass all of your filters"), no last line whenever something narrowed the search, and the owner's own words.
    - **The three sentences:** “No results here means none in what you searched: 27 of the 553 volumes on this device.”, “…: the working corpus “Berlin, the blockade, etc.””, and “…: the documents that pass all of your filters.” Decision 754's sentence stays where nothing narrowed the search, and decision 753's for filters alone, which then take no last line.
    - **Volumes:** a volume selection, a subseries, a saved volume scope or a project's Focus volumes. Only the indexed volumes a selection holds are counted, and a selection of every indexed volume narrows nothing.
    - **A working corpus** is named only where it alone gates the documents: not inside a project's History or Focus scope, and not while a list is held.
    - **The filters:** dates, a person, a subject, tags, the kind of document (a default kind set in Settings counts), front matter left out, a project's History scope, the documents Focus leaves out, or any two at once.
    - **Not counted:** where in a document a search looks (text, summaries, notes); `subjectTagIds`, which no search reads; a subject's name, and a person's label and anchor, which no filter reads alone; and the project whose tags a tag filter offers. `ZeroResultScope` places every stored field of `SearchParameters`, and a test fails when one is added and not placed.
    - **Search Within These Results** shows its own empty state, which names the list, and never this one.
    - **On iPhone and iPad, while the Filters sheet is open,** the line reads the filters as they stand with the words that ran, so behind the sheet it can describe a filter the search hasn't run with yet. The search runs again when the sheet closes. The sentence above it waits for its count, as it did.

928. **The Mac's Search window asks whether a search ran, as iPhone and iPad do, for its count and its zero-result state** (#2227; the row's own choice of what counts as having run).
    - **What a reader sees:** a person's *Find all mentions* lists its documents under a count, and limited to a volume the person isn't in, it says *No Results* where the window was blank. Filters alone show a count. Emptying the field after a search keeps the count of the rows still on screen.
    - **When a search has run:** `MacSearchViewModel.hasSearched` is set wherever a run writes its outcome (its rows, a refusal or a failure, a scope with nowhere to search, a Meaning search with no model) and when a held list's rows are put back. It is cleared where a submitted search has nothing to run: no words and no filter, or a Meaning search with no question.
    - **And after Erase Everything,** which empties the window's field and rows, the window shows its first state, as iPhone and iPad's view model does whenever it takes a search off the screen (`endSearchOnScreen`). In 1.1 it went on showing *No volumes on this Mac yet* under an empty field, for a search no longer on screen. Only the Mac's window reacts to Erase Everything.

929. **A number typed with a mark searches the number, as a word typed with one does** (the brief's *also meets*, taken as a few lines; the owner's answer 606, at 04:30:11 UTC on 2026-12-17: "Search what's typed").
    - **Chosen over** a rule for a mark at a number's end alone (`1945.`, `1945,`), under which a range typed as one word would still be dropped without a word, as in 1.1.
    - **What a reader sees:** `1945.` searches 1945, and `Berlin 1945.` searches both words. Until now `1945.` alone was refused with 1.0's sentence, and `Berlin 1945.` searched Berlin with nothing to say that 1945 was left out: the Query Inspector lists only the words a search reads. `1,000` and `3.5` run as phrases of their parts, as `co-operate` does.
    - **Where:** `FTS5InlineQueryParser.stemBareWord` (parser 6.10). A word with a letter or a number in it is quoted as the tokenizer reads it, and one of marks alone is dropped as before. #1760 (parser 6.8) had left which words run as they were, on purpose; its pin moves, with the reason beside it.
    - **Results move** for a saved search, or a query typed again, that holds such a word: it now runs. In R12's index `1945` finds 16,762 documents, quoted with its period or without. A range typed as one word moves most: `Berlin 1961-1963` searched berlin alone (16,273 documents) and now searches the range as typed, as a phrase (158). `12″ guns` searches 12 and guns, as `12" guns` did.
930. **L129's first finding joins the copy work after 1.1.1** (answer 608, "Copy work after 1.1.1", at 04:32:38 UTC on 2026-12-17, over a short row in 1.1.1, and over leaving the strings as they are).
    - **The finding:** about a dozen strings close a quoted name with the period or comma outside the closing mark, as `Added %1$@ to “%2$@”.` does, where decision 622 sets it inside. §6 lists them by line.
    - **The copy work after 1.1.1** is Copy-6 beyond the main paths and Copy-7 (answer 566, decision 859). Nothing L129 tested changes.
931. **L129's second finding joins the copy work after 1.1.1 too** (answer 609, "Copy work after 1.1.1", at 04:33:23 UTC on 2026-12-17, over a short row in 1.1.1, and over leaving the sentence as it is).
    - **The finding:** 1.0's refusal sentence, `search.error.refusedQuery`, now shows only for the rarer refusals, such as groups nested too deeply or a lone quotation mark, since a query of exclusions alone gets the owner's sentence (decisions 753 and 926). Its first example, "it only excludes words", names a case that no longer leads to it. §6 quotes it.
    - Its new wording goes to the owner with the copy work. Nothing L129 tested changes.

### L131's, 2026-12-17

*932 to 937 are L131's own choices, where the issues and the brief left them to the row, provisional until the owner keeps them. 938 to 940 are the owner's answers 601, 605 and 607.*

932. **On the Mac, a list goes to a row at once, not by an animation** (#2222).
    - **The fault:** a Mac `List` estimates a row it hasn't drawn at 24 points, and Chronology's are about 62. An animated `scrollTo` aims by that estimate and stops short. In a small test app on macOS 27.3, October 24's heading stopped 444 points below the list's top and needed a second click, and October 31's a third.
    - **The change:** `ScrollViewProxy.scrollList(to:anchor:)`, in `FRUSTheme.swift`, scrolls at once on the Mac and with an animation on iPhone and iPad. Chronology's bars and chips call it, and so does the cross-reference graph's list (`ReferenceListPanel`), which scrolled the same way.
    - **Why at once:** in the same test app every unanimated scroll landed on its row at the first click, up or down the list and centred too. It is SwiftUI's own call, where L115's way, asking the table behind the list for the row, reaches into AppKit.
    - **What a reader sees:** on the Mac the list jumps to the day rather than gliding there.

933. **A chip takes the list to its section once the section is in the list** (#2222).
    - **The fault:** a chip showed its section and asked for the scroll in the same action. The list didn't hold the section yet, so the scroll found nothing and the list stayed where it was. Both sections are at the foot of the list, after every day.
    - **The change:** a chip only shows or hides its section. The list goes to it from `.onChange` of the chip's state, on every platform.
    - The chips stay functions (`spanningChip()`, `overflowChip()`), because `ChronologyQueryTests` finds them by that name.

934. **The chart is drawn over what follows it, so that the Mac's card reads to its foot** (#2237).
    - `.zIndex(1)` on the chart's pane. In a small test app, a card 380 points tall showed its top 215 points without it, cut at the list's top, and all of it with it.
    - iPhone and iPad draw no card, and the chart's pane overlaps nothing there.

935. **A volume the chart folds into *Other volumes* is gray on the card too** (#2237).
    - **The rule** is the view model's (`magnifierSeriesKey(for:among:)`), held by a test over values: a volume in the chart's series keeps its color, a folded one takes *Other volumes'* gray, and a bar that is a date, not a volume, keeps the accent color.
    - **Until now** a folded volume was drawn in the accent color, as a date's bar is.

936. **The copy scan reads the counts in `Text(verbatim:)`, with no baseline** (#2235).
    - **The check** (`verbatimTextGroupsItsCounts`): a bare interpolation whose last name is `count` or `total`, or ends in `Count` or `Total`, in a `Text(verbatim:)` literal. On `v2` it read 59 literals and found 14 counts in 13 of them: the issue's nine in Chronology and Corpus Analytics, and five more in four other views. All are grouped here, so it starts with no baseline.
    - **A literal the count scan already reads,** a count before a noun, is left to that scan's baseline, so that one count isn't held to two lists.
    - **The Word Cloud's note takes a new key:** `wordcloud.keyness.caveat.truncated %@`, where it was `… %lld`, as 1.1's copy pass re-keyed the reference's note. Its words are the same, and the new key has an EditableContent block.
    - **What the check leaves alone:** an `Int` interpolated into `String(localized:)`. The reader's locale formats it, so Chronology's headline over a capped list already reads *the first 5,000*. Only a `Text(verbatim:)`, or `String(format:)` of a `%lld`, prints the bare digits.

937. **A key typed in a date field of Chronology's window leaves the pointer shown, so the card goes on following it** (#2236).
    - **The fault is the system's.** On macOS 27.3, AppKit hides the pointer for a typed key until it moves, and once the pointer has come back that way a SwiftUI `.onContinuousHover` follows it no more, until the app is left and returned to. The window still gets each move, and a plain AppKit tracking area in the same window still follows.
    - **How it was found:** with the real pointer, in a test app of one compact date field and one hover area, plain or a chart like Chronology's. With nothing done, a typed digit stopped the hover three times in three tries, and leaving the app and coming back restored it.
    - **The way round:** tell AppKit at once, on the main queue's next turn after the key, that the pointer is shown (`NSCursor.setHiddenUntilMouseMoves(false)`). The hover then followed after a digit, three times, and after Tab, twice. Told at the first move after the key, or with every view's tracking areas made again, the hover stayed stopped.
    - **In the app,** the range bar carries `PointerStaysShownWhileTyping` on the Mac. Its local key monitor does this for a key typed in a date field of its own window, lets every key through, and is taken out when the view leaves the window.
    - **The cost:** while a date is typed in Chronology's window, the pointer stays shown where it is, where the system would hide it until it moved.
    - **Not chosen:** restarting the tracking when the window becomes key, the go file's example. It doesn't apply, since the window stays key throughout.

938. **Chronology's headline count over a capped list is mended in a row of its own after L131: L148** (the owner's answer 601, at 03:02:47 UTC on 2026-12-17: "A row after L131").
    - **Chosen over** mending it within L131, and over leaving it.
    - **The finding, L131's:** once the list passes its cap of 5,000, the headline also counts the documents whose dates reach past the range. In the check copy's library, March 15, 1961 to June 15, 1963 says 7,757 documents, where the list's own rule gives 7,715.
    - **The row:** L148, *Chronology's headline counts what its list counts*, which L131's session builds once L131 has landed (§1, Wave 2). It changes the kit's shared query, and the chart's bars with it.

939. **The bar clicks and the count screens were walked with the owner at the Mac, before the check copy went back** (the owner's answer 605, at 04:16:55 UTC on 2026-12-17: "Yes, now").
    - **Chosen over** walking them later.
    - **When:** the owner said "Go ahead" in L131's own session at 04:04:21 UTC, and answered a macOS pop-up there at 04:09:01. The walks ran from 04:05 to 04:12 UTC, in `v2`'s build and then the row's. "Yes, now", in the answers file, came after they had ended and confirmed them.
    - **What it held up:** L129's scripted walk, which waited for the check copy until L131 handed it back at 04:12 UTC, with both date stamps at 78.

940. **The card that stops after a letter is typed in another window is mended in L148** (the owner's answer 607, at 04:31:38 UTC on 2026-12-17: "Add it to L148").
    - **Chosen over** leaving it, and over an issue for later.
    - **The finding, L131's:** with L131's fix, a letter typed in the Search window's field stops Chronology's card once Chronology is in front again, until the app is left and returned to. L131's fix covers Chronology's own date fields, which is what #2236 names.
    - **The limit:** L148 looks for a way round within Chronology, such as the card following again when Chronology's window comes back to the front. A change for the whole app, such as keeping the pointer shown for a key typed anywhere, waits for the owner's word, and L148 brings it to the orchestrator before building it.

### L136's, 2026-12-17

*941 and 942 are L136's own choices, where its brief left them to the row, and each stands until the owner keeps it or says otherwise; which words 942 puts in the bar is the owner's question 614. 943 and 944 are the owner's own: answers 597 and 600.*

941. **In Research's two panes the bar's title is inline, as it is in Browse's two panes** (#2244; the row's own choice).
    - **What a reader sees:** on an iPad wide enough for Research's two panes, *Research* sits in the bar at its inline size from the start. Choosing a category no longer leaves a large *Research* over the column's rows as they scroll. With the floating tab bar, iPadOS draws no inline title (#1430), so the bar names nothing there; the tab bar's own *Research* names the page, as Browse's does.
    - **Why:** both panes sit under one bar, and a bar shrinks a large title by following one scroll view: the column's while nothing is chosen, and the category's list once one is. That list asked for a large title, so the column scrolled under a title that stayed where it was. History and All Notes, the two panes' other lists, already ask for an inline one, and so does Browse's pair (`BrowserView.twoPaneLayout`). 1.0 had the same large title, since the Research tab was added on 2026-05-31, so this isn't a regression, by reading.
    - **Alternatives:** inline only once a category is chosen, which keeps the large title until then, but makes the column jump about 48 points at the choice (#1430's measurement); or a bar for each pane, with a navigation stack in the detail, which F-2 measured collapsing on the first push (`F-2-two-pane-design.md` §6a).

942. **A volume's title in the bar takes the two lines its view asks for** (#2261; the row's own choice between the brief's two ways, with the words put to the owner as question 614).
    - **What a reader sees:** on an iPhone the bar shows a volume's title on two lines, where it showed one: *Foreign Relations of the United States, / 1961–1963, Volume VI, Kennedy-Khrushc…*, where it showed *Foreign Relations of the United States, 19…*. Most titles still end in an ellipsis. At the iPhone 17's title width, 258 points, 6 of the 553 fit two lines whole, 140 more only if the system shrinks them to 80%, and 407 don't. On an iPad, where one line holds a title, the bar draws it pixel for pixel as before.
    - **The cause:** under iOS 27 the bar offers its principal item about one line's height and draws the height the item takes. A line limit is a ceiling, not a request, so the title took the one line it was offered. The title now asks for the height of its lines (`fixedSize`).
    - **Measured:** with Core Text in the bar's font, 15-point semibold, which gives the device's own 681 points for one title on one line (`VolumeBarTitleTests`' reading).
    - **Alternative, put to the owner:** the title without the series' name, *1961–1963, Volume VI, Kennedy-Khrushchev Exchanges*. 410 titles open with the name, and without it 325 fit two lines whole and 145 still end in an ellipsis. Either way needs two lines, so this change stands under any answer.

943. **When the app couldn't check the iCloud account, its line reads "The app couldn’t check your iCloud account. Make sure you’re online."** (#2259; the owner's answer 597, at 02:56:10 UTC on 2026-12-17, which chose L136's recommendation).
    - **Where it shows:** the iPhone and iPad banner under *iCloud Account Issue*, the Settings ▸ iCloud Sync row under *Account Issue*, and the help of the Mac status bar's chip. It's under a new key, `cloudkit.account.couldNotDetermine.v2`, with an EditableContent block.
    - **Why it changed:** the old line, "Could not determine iCloud account status. Check your network connection and try again.", needed three lines on an iPhone SE, and the banner shows two, so it was cut off after "network connection". The new one fits two lines there. "Try again" had no control behind it: the app checks the account again by itself at launch and each time it comes back to the foreground.
    - **Not chosen:** "The app couldn’t check your iCloud account. Check your network connection." (it fits two lines with less room left, so a small change in the system font could cut it off again); "The app couldn’t reach iCloud to check your account. Check your connection." (which claims a network cause); the owner's own words.
    - **Kept by a test:** `SyncStatusBannerLineFitTests` draws the banner for every state it shows, 375 points wide, and fails a line that needs a third.

944. **With no banner up and the keyboard down, any room below a tab's content is logged as an error** (#2243; the owner's answer 600, at 03:00:08 UTC on 2026-12-17: "Yes, add the logging").
    - **What a reader sees:** nothing. Only the log changes.
    - **Why:** L136 couldn't make the band appear, in one volume's update in place with a document open: four setups on the iPad Pro 13-inch (M5) and five on the owner's model, the iPad Pro 12.9-inch (5th generation), in Full Screen Apps and in four windows. And the owner's sysdiagnose from the next morning held none of the app's lines from that evening. Since L27 the banner's reserve has measured the room below each tab's content once a change settles, and logged an error when the room didn't match the banner. But with no banner up it wrote the room only as a debug line, which the log store doesn't keep, and that is where the owner's band was: about 398 points with the banner gone. Now each tab passes the shell's keyboard state to the reserve (`keyboardIsVisible`, #1070), and with no banner up and the keyboard down the room should be nothing. Any room left is logged as the error L27 writes, *Tab shell room does not match the banner*, with every controller that holds a bottom inset, and a sysdiagnose keeps it. While the keyboard is up, the room is the keyboard's, and isn't judged.
    - **What it leaves:** #2243 stays open until a sysdiagnose names the band. The change is a commit of its own, so it can be dropped.
    - **Not chosen:** leaving the code as it is, and catching the band from Console on a Mac.
    - **Kept by a test:** `TabShellBannerReserveTests` judges a room left with no banner up, by value and in a real host, with the keyboard up and down.

### L132's, 2026-12-17

*945 and 946 are L132's own choices, where its brief left them to the row, and each stands until the owner keeps it or says otherwise. Which of the four findings held in question 624 are taken, and where, is the owner's.*

945. **The Mac's Corpus Browser asks AppState whether a volume is downloaded or indexed, and AppState says when a volume's file arrives or goes** (#2230; the row's own choice of how to build the issue's fix).
    - **What a reader sees:** with the Corpus Browser open on the Mac, a volume downloaded, indexed, put back or removed in another window changes the browser as soon as it's done: a subseries' count (*1961-63 · 25/27 downloaded*), Show downloaded only, a row's marks and its VoiceOver value, and the All Volumes catalogue's marks. Until L132 they went on showing the old state, since the window asked the disk and the index directly, and no view hears either change.
    - **How:** `AppState.isVolumeDownloaded(_:)` reads a counter, `volumeFilesGeneration`, and then asks the disk, as before. The counter moves when a download lands, when a removal deletes a file, at `refreshAfterCorpusChange(context:)`, which a side-load, Index Remaining and every removal end with, at Reset Local Data, and when Download Volume finds a file no download brought. `AppState.isVolumeIndexed(_:)` reads `indexedVolumeIds`, which every pass and removal already keeps, once boot has read it.
    - **Alternatives:** a set of downloaded volumes, as the issue suggested, which every path that writes or deletes a file would have to keep, Reset's sweep and a file put back by hand among them; here the disk stays the one answer, asked again when the counter moves. Or a timer that asks the disk again.
    - **What it leaves:** a file put into the Volumes folder by hand, outside the app, is seen when something next moves the counter.
    - **Kept by a test:** `VolumeFilesSignalTests`, and `CorpusBrowserFollowsTheLibraryWiringTests`, which reads the window's source and fails on a view of it that asks the disk or the index directly.

946. **The volume page follows its volume through other windows** (#2230, with findings (a), (b) and (g); the row's own choice).
    - **What a reader sees:** a removal elsewhere takes the page from the contents back to **Download Volume**. A download started elsewhere reads *Downloading…* on the page while it's queued, as iOS's page does, and leads to the indexing and the contents as the page's own download does; while a failed attempt waits to retry, the volume leaves the queue, and **Download Volume** shows for those seconds, as on iOS. A file put back and indexed elsewhere opens the contents. **Download Volume** on a volume whose file is already here opens it, where it waited on *Downloading…* for good. The banner over the contents follows the index, after the page's own download too, where **Continue** on the summary card led to the contents under *Not Indexed Yet*.
    - **How:** one observer of where the volume stands (`CorpusVolumePresence`: queued, downloaded, indexed, cut short, all from AppState) and one rule over values (`CorpusVolumePageFollow`) that the unit target runs, since nothing on the Mac does. They take the place of the page's observer of the queue, which heard only its own download, and of its progress observer's read of the index at the end of every pass, so the page and its rows read the same set. The page waits for an indexing only after a download the queue held, since the app indexes each download by itself. A file that arrives any other way opens the volume, which shows a pass over it if one is under way.
    - **Kept by a test:** `CorpusVolumePageFollowTests`, and the wiring suite above.

### L145's, 2026-12-17

*947 to 949 are the owner's answers 625 to 627. 625 kept L145's own choice as built, and 626 and 627 answer its brief's two questions. 950 is the owner's answer 624, on L132's findings, and 951 the owner's answers 611 and 633, on L136's #2215: L145 records them as the row that writes #2287's Merged line.*

947. **A run of a saved search on any device clears its badge on every device, as both manuals say** (#2264; the owner's answer 625, at 12:43:05 UTC on 2026-12-17: "Yes, clear everywhere").
    - **What a reader sees:** run a saved search on one device, and its badge goes on every device. Each other device takes a new count the next time it shows the search, and shows nothing new that time. So matches in volumes a device indexes between a run elsewhere and its next look aren't counted as new: run *Berlin* on a Mac with the whole series, then download 1948, Volume II and 1949, Volume III on an iPhone with ten volumes before opening Saved Searches there, and the iPhone shows nothing for their 915 documents.
    - **How:** a run's mark keeps only the count of the device that ran it (`SavedSearchFreshness.run(at:matchCount:indexedVolumeCount:byPerson:device:)`). The run's three values keep their meaning for devices still on 1.0 or 1.1, which read them alone, and a device's look fills in the run's count only where it's empty.
    - **Alternative, not taken:** each device keeps its count until the search is run on that device. The iPhone would then show the 915, but a run on the Mac would no longer clear the iPhone's badge, and both manuals' sentence would change.
    - **Kept by a test:** `SavedSearchFreshnessDeviceTests.aRunClearsEveryCount`, and the evaluator's `twoDevicesOverOneRecord`.

948. **A device goes by a random name it gives itself, kept in its own settings, which never sync** (#2264; the owner's answer 626, at 12:44:13 UTC on 2026-12-17: "A random name").
    - **What a reader sees:** nothing. The name is never shown on screen, and the research export never carries it. iCloud holds each device's count beside its name, inside the saved search's record, about 70 bytes a device, and the name says nothing about the device: not its model, and not the name it was given. Reinstalling the app gives a device a new name, so it takes a new count and shows nothing new that time.
    - **How:** `SavedSearchFreshnessEvaluator.thisDevice` reads `deviceName(in: .standard)`, which makes a random UUID the first time it's asked for and keeps it under `savedSearch.freshness.device` in `UserDefaults.standard`. Those are the device's own settings, not `SyncedPreferences`, and they never sync. They travel in the device's backup, so a device restored from it keeps the name. Reset Local Data leaves them, as it leaves every setting.
    - **Alternatives, not taken:** the name given to the device, which iOS gives an app only as "iPhone" unless Apple grants a special permission, so two iPhones would share one count, and a rename would start a device's count afresh; or the identifier iPhone and iPad give each app maker, which the Mac doesn't have.
    - **Kept by a test:** `SavedSearchDeviceNameTests`: a name is made once and kept; a reinstall's empty settings make a new one, which takes its own count; and the research export carries no device's name or count.

949. **A saved search keeps at most 10 devices' counts, and when an eleventh device takes one, the one taken longest ago goes** (#2264; the owner's answer 627, at 12:46:17 UTC on 2026-12-17: "Keep at most 10").
    - **What a reader sees:** nothing, unless more than 10 devices, counting each reinstall as a new one, look at one search between two runs of it. Then the device whose count was taken longest ago, if it comes back, takes a new count and shows nothing new that time. Every device's count also goes at the next run of the search on any device (decision 947).
    - **How:** `SavedSearchFreshness.keep(_:byPerson:of:)` keeps the last 10 of the list (`deviceCountLimit`), which runs from the count taken longest ago, since a device that takes a count again moves to its end. The run's three values stay, for a device on 1.1.
    - **Alternatives, not taken:** no limit, so a search never run again keeps a count for every device and reinstall that ever looked at it; or a count its device hasn't renewed for six months goes as well, which needs each count's date and shows a reader the same.
    - **Kept by a test:** `SavedSearchFreshnessDeviceTests.atMostTenDevices`.

950. **No short row takes L132's findings (c) to (f): each is filed as an issue after 1.1.1's submission** (the owner's answer 624, at 12:50:06 UTC on 2026-12-17: "File all four").
    - **Chosen over** a short row after L132, in its session, taking (c) and (d), with (e) and (f) filed after the release, which L132 recommended; and a short row taking (c) alone.
    - **The findings, L132's:** four more places that show a volume's old state, which #2230's fix in the Mac's Corpus Browser didn't reach. (c) The Mac's volume page keeps its old contents after Keeping Current updates the volume. (d) The same page stays on *Downloading…* after Cancel All stops its download. (e) Edit Scope's **Add Volumes…** list keeps a volume's old download and index state, on the Mac, the iPhone and the iPad. (f) The iPad's Browse may keep that state too. All four were in 1.1. (c), (d) and (e) are read from the code, and (f) isn't checked on a device.
    - **Where they are:** §3, each as *Found by L132*, with what an issue needs. Each is filed after 1.1.1's submission, with the owner's word on its text (answers 538 to 540).

951. **#2215, Browse's pages showing no name on the iPad with the tab bar, is closed as not reproduced** (#2215; the owner's answers 611, given from 13:27:58 to 13:36:05 UTC on 2026-12-17, and 633, at 13:38:14 UTC: "Close it").
    - **What the owner saw** (answer 611), on the iPad that reported it, an iPad Pro 12.9-inch with 1.1 (1865), held in landscape with the app full screen. With the sidebar showing, a page's name shows twice. With the tab bar showing, a subseries's volumes page names itself, in the owner's words: "Name shows as top row of the main column, above the number of published volumes and the year range of the documents they contain". L136 found the same on a simulator of that iPad under iPadOS 27.2, in 24 window shapes (#2286).
    - **Chosen over** keeping #2215 open with the same comment; checking the other three pages first (a scope's volumes from My Scopes, a working corpus's documents, an annotation layer's page), and portrait, with the tab bar; and hearing more.
    - **Done:** the orchestrator closed #2215 at 13:39:03 UTC as not planned, GitHub's category for an issue that can't be reproduced, with the comment the owner approved, word for word. If a page shows no name again, the issue is reopened with the page, the way the iPad was held, and whether the app filled the screen or sat in a window.
    - **It settles** question 611, which L136's record lists as owed.

### L149's, 2026-12-17

*952 to 955 are L149's. 952 is its own choice, which the owner kept (answer 631); 953 its own choice of how, at the width the owner chose (answer 630); 954 the owner's answer 615; and 955 the owner's answer 629.*

952. **On iPhone and iPad, Collections' line about other projects takes its column's width before its gray** (913; the Mac's fix, decision 907; the owner kept it, answer 631, "Keep it", at 13:04:21 UTC on 2026-12-17).
    - **Seen first,** on the iPhone 17 and the iPad mini (A17 Pro) under iOS 27.0, in a build of `v2` at `0ef3cb79`: scoped to a project with no collection outside it, the line's gray was a centered column as wide as its words: 277 points of the iPhone's 402, and 278 of the iPad's 744 in portrait. It ran from the line to the top of the screen, behind the large title (on the iPad, the tab bar) and the status bar, with white on both sides. Showing every project's collections, or with one hidden, the gray spans the screen. After the change, in a build of the branch, it spans the screen in all four states on both devices, and in the iPad's landscape it spans the column beside the sidebar.
    - **The change** is one modifier, `.frame(maxWidth: .infinity, alignment: .leading)`, before the gray, as the Mac's line has it. The words, and what the line's buttons do, are unchanged.
    - **The test,** `CollectionListBannerSourceTests.theProjectLineSpansTheColumn`, reads the line as iOS compiles it, as `MacCollectionsWindowSourceTests.theBannerSpansTheColumn` reads the Mac's. It fails over `v2`'s file.

953. **On the Mac, the Collections window's live preview keeps 263 points beside Contents** (915; the row's own choice of how; the width is the owner's answer 630, "Lower to 263", at 13:01:23 UTC on 2026-12-17, over the 280 L149 built).
    - **Seen first,** in a check copy of `v2` at `0ef3cb79`: with the inspector open, the window's narrowest is 829 points, and the preview there is 68 points wide. Its notice runs a letter a line, *Render All* is 10 points wide, the page is cut at its edge, and *Show Parts* has lost its label. Narrowed first and then given the inspector, the window grows to 920 points, with the preview at 159.
    - **Why 263:** in the same walk, the preview at 289 points, in a window of 1,050, keeps its notice to two lines and *Render All* whole. At 239 points (a window of 1,000) the notice takes three lines, and at 189 (950) *Render All* is cut. L149 built 280, where the window with the inspector open stopped at 1,041 points: 17 points wider than a 13-inch MacBook Air at its largest text setting, 1,024 points wide. The owner lowered the floor to 263, where the window stops at 1,024 and fits that screen, as 1.1's did (answer 630).
    - **What it costs:** the window stops narrowing sooner. With the inspector open it stops at 1,024 points, where it went to 829, and without it at 604, where it went to 500, as far as the walk asked. Wider than 1,024 points, nothing changes.
    - **The page at the floor,** measured in the preview's web view with the inspector open (L149's measure: each text block's full lines, a new line where the next character's box jumps back to the left or down): at 263 points the collection's own paragraphs hold about 26 characters a line (the median of their full lines), its boxed contents list about 20, and the documents' text about 11. At 280 they hold 28, 23 and 12; at 289, 29, 24 and 14; and at 239, 22, 17 and 8. At 263 the notice keeps two lines, 30 points tall as at 280.
    - **Found, and not changed:** each document's text in the preview sits inside the reader page's own side padding, 48 points a side (`.frus-document` in `ReaderPage.swift`), within the export page's 24. So at 263 it gets 119 of the preview's 263 points, about 11 characters a line: 12 at 280, and 21 with the window at 1,100 points. The floor doesn't cause it, and the reader's page is pinned and shared, so L149 didn't change it. Sent to the orchestrator for an issue after the release.
    - **Not chosen:** hiding the preview, or closing the inspector, when the window narrows. Each takes away a column the reader opened.
    - **The test,** `MacCollectionsWindowSourceTests.thePreviewKeepsAFloor`: the preview's frame takes `MacCollectionManagerView.previewMinWidth`, which is 263 points, held from both sides: no less, the width the owner chose, and no more, so the window fits 1,024 points. It fails over `v2`'s file, and over the branch's 280.

954. **On the Mac, File ▸ New lists neither *New Project Home Window* nor *New Research Note Window*: `.commandsRemoved()` on their two window groups** (914; the owner's answer 615, "Take both out", at 12:22:16 UTC on 2026-12-17, over making each open on something and over hearing more).
    - **Seen first,** in a check copy of `v2` at `0ef3cb79` (pictures `L149-B-1` to `L149-B-4`, sent with question 615): *New Project Home Window* opened *No Project Selected*, with no project and with one active, and *New Research Note Window* opened *No Note Being Composed*, with or without one. Each group's window needs a value File ▸ New can't give, a project or a document's note. The fault is in 1.1 too: the scenes and their hints are unchanged since `1.1-release`.
    - **The change:** `.commandsRemoved()` on the two groups, as decision 912 did for New Project and About, each with its reason above it, where 912's are. After, in a check copy built at `5eaf9bc9`: File ▸ New lists *New Window* and *New FRUS Research Guide Window*, with no project and with one; Research ▸ Project Home opens the active project's home; and a document's Research panel opens the note window from its *Add Note*.
    - **What else opens them,** read in the code: every call that opens either passes its value. Project Home: Research ▸ Project Home (⌘⇧P), the project picker and Settings. The note window: from a document, Document ▸ Add Note… (⌘⇧N), the selection bar and the Research panel, and from the update review. Neither opens by its id alone, neither takes what is opened from outside the app (a main window takes that, since L125), and both are the Mac's alone. A window macOS brings back at relaunch without its value keeps its hint, as answer 615 says.
    - **Found:** the "+" of a window's tab bar. SwiftUI's window controller handles it for every window it makes (`newWindowForTab:`), with a new window of the same group and no value. So where macOS shows a tab bar on one of these windows, its "+" opens *No Project Selected* or *No Note Being Composed* (pictures `L149-B-5` and `L149-B-6`). `.commandsRemoved()` doesn't reach it, and L149 changed nothing it uses. Sent to the orchestrator for the owner, who had it fixed in L149: decision 955 (answer 629).
    - **The test,** `AppSceneSourceTests.projectHomeAndResearchNoteLeaveFileNew`: the Mac's one group for each request type carries `.commandsRemoved()`. Its two cases fail over the scene file before the change, and it shares its reading with L135's test for About and New Project.

955. **On the Mac, the Project Home and Research Note windows take no tabs: `.windowTabbingDisallowed()` on each group's root view** (the owner's answer 629, "Fix it in L149", at 12:59:18 UTC on 2026-12-17, over keeping it for an issue after 1.1.1, which L149 recommended, over leaving it, and over hearing more).
    - **Seen first,** in a check copy at `5eaf9bc9`, B's, run from inside by L125's driver. View ▸ Show Tab Bar, sent as each window's own `toggleTabBar:`, gave Project Home and the note window a tab bar. Its "+", AppKit's `NSTabBarNewTabButton`, opened a second tab: *No Project Selected* and *No Note Being Composed* (pictures `L149-B-7` and `L149-B-8`). With *Prefer tabs: Always*, given to that run alone as an argument, a second project's Project Home joined the first one's tabs by itself, and the "+" opened a third, empty (`L149-B-9`). The "+" asks the window for `newWindowForTab:`, which SwiftUI's window controller answers with a new window of the same group and no value. Nothing L149 changed reaches it, so 1.1's windows do the same.
    - **The change:** each group's root view carries `.windowTabbingDisallowed()`. It mounts an `NSViewRepresentable` whose view sets its window's `tabbingMode` to `.disallowed` as it moves into the window (`viewWillMove(toWindow:)`), before the window is shown, as AppKit asks of that property. The SDK's SwiftUI has no modifier for tabbing: its `windowManagerRole` is for Stage Manager and full screen. `NSWindow.allowsAutomaticWindowTabbing` would turn tabs off for every window in the app.
    - **After,** with the same steps, in a copy built at `5623c9e8`: Project Home and the note window open with their tabbing mode disallowed and in no tab group. Neither offers *Show Tab Bar*, the tab overview, or moving and merging tabs. `toggleTabBar:`, sent anyway, shows no tab bar, so there's no "+" to press. With *Prefer tabs: Always*, the second project's Project Home opens in a window of its own, beside the first. The main window and a document's window still offer the tab bar and the tab overview. SwiftUI's window controller still answers `newWindowForTab:`, but nothing on screen sends it.
    - **What it costs:** two Project Homes, or two notes, can no longer share one window as tabs. Each opens in a window of its own. The main window, and every other window, keeps its tabs.
    - **Other windows, read and not tried** (for an issue after the release): four more of the Mac's window groups open on a value and show a hint without one, so a tab bar's "+" likely opens them empty too. They are a document's own window (*No Document*), Archival Neighbors (*No Archival Source*), Related Documents (*No Document Selected*) and Cross-Volume Provenance (*No Collection*). The cross-reference graph and Source Explorer open on something usable without a value: the graph's volume picker, and Collections. New Project, About and the FRUS Research Guide take a marker value, so a "+" would open another of the same window.
    - **The tests,** in `AppSceneSourceTests`: `projectHomeAndResearchNoteTakeNoTabs`, whose two cases read each group's root view for the modifier and fail over the scene file before the change; and `theNoTabsHookActsBeforeTheWindowShows`, which reads the hook for setting the mode in `viewWillMove(toWindow:)` and fails over `DocumentWindowID.swift` before the change. AppKit puts a window in another's tabs as it shows it, which the gap walk saw, so the mode has to be set first.

### L130's, 2026-12-17

*956 to 958 are the row's own choices, where its brief left them to it, provisional until the owner keeps them. 959 and 960 are the owner's: answer 619, which kept the row's own mend for the Mac's Concordance as built, and answer 618, on the question the brief asked.*

956. **Facets' Archival provenance lists the categories Browse ▸ Archives names, each a stored citation form read with its repository** (#2224; the row's own choice of grain).
    - **What a reader sees:** over *berlin*, in a library of 298 volumes, the rows read Central Decimal File, Presidential Libraries, Lot Files, Subject-Numeric File, Other / Unclassified, Other NARA Collections, Named File Series, Intelligence Records, Central Foreign Policy File, Previously Published and Foreign Archives, where they read `decimal`, `structured`, `lot_file`, `subject_numeric`, `unrecognized`, `named_series`, `cfpf`, `published` and `foreign`.
    - **Chosen over** naming the nine stored forms. One of them, `structured`, holds the notes of the presidential libraries, the CIA and the National Archives, which only the repository tells apart, so it would have stayed one row under no one name. And over Archival Analytics' collections, hundreds of names where the section shows at most eleven rows.
    - **How:** the kit counts the match's notes by stored form and repository and folds the pairs by `SourceProvenanceCategory.from(citationEra:repository:)`, the rule Your Library's cards and the Archives Visit packet read. A form the rule doesn't know is *Other / Unclassified*, as it is there, so no note drops out of the count. Rows go most documents first, and a tie in the order the series' charts give the categories.
    - **Only the rows' names and grain change:** a row still narrows nothing, and the coverage line above the rows is the same.

957. **Facets' Volumes rows name each volume by its topic, then its years and number** (#2224; the row's own choice of name).
    - **What a reader sees:** *Germany and Austria · 1948 v2* where the row read `frus1948v02`, the years and number alone where the title is the series' own (*1864 pt.1*), and the id for a volume the catalogue doesn't hold. In a narrow panel the topic gives way at its end, and the years and number never do, since they tell one volume from another. The filter field matches the name, and *A–Z* sorts by it, so one topic's volumes sit together.
    - **Chosen over** the full title, which runs to two lines and more in the panel, and the years and number alone, which say nothing of the topic. The name is the one Chronology's magnifier gives a volume (`VolumeLabels`).
    - **Where:** in the app's panel, on iPhone, iPad and the Mac, from the catalogue entry its host passes. The kit's rows stay keyed and labelled by the id, which a staged selection applies.

958. **On the Mac, a row in Years or Volumes stands at least 24 points tall; on iPhone and iPad, 44, as before** (#2224; the row's own choice of height).
    - **What a reader sees:** in the Mac's inspector, Years' and Volumes' rows stood 48 points apart, so a page of 25 ran about 1,200 points, where People's and Subjects' rows stand 17 apart. They now stand 28 apart, so 24 rows of Volumes show where 14 did.
    - **Chosen over** People's spacing: a row in Years or Volumes is a check box the reader stages, and 24 points is the least target WCAG 2.2 sets (2.5.8), which the reader's boxes for a list of links keep to as well. iPhone and iPad keep 44, a finger's target.

959. **The Mac's Concordance draws its lines as one scrolling table at every width, and its header draws *Align by* and the segments at their own size** (#2225; the row's own choice of mend, which the owner kept: answer 619).
    - **What was found:** the app kept running through 20 drags and moves of the check copy's window, from 960 to 1,330 points, and none of the 12 pictures taken after them shows the cut row the owner saw. Narrowing the window across 1,004 points in a live resize, with the Concordance open, stopped the app instead, three times in three: from 1,206 points toward 906, from 1,060 toward 965, and from 1,009 toward 914. Below 1,004 points the Concordance swapped its `List` for a table that scrolls sideways, and a `List` taken away during a live resize is asked for a row when the resize ends. Setting the frame across the line didn't stop it, and neither did widening across it. The orchestrator read two of the three crash reports: no frame of the app's is on the stack (`destroyTableView`, `removeFromSuperview`, `_endLiveResize`, `viewDidEndLiveResize`, the table's automatic row heights, `rowViewForItem`, then `ViewListTree.visitItem`'s assertion), and 1.1 shipped `ConcordanceView.swift` and `ConcordanceMetrics.swift` unchanged since the `1.1-release` tag.
    - **The change:** on the Mac the lines are that table at every width, scrolling sideways only where they don't fit, so a resize never takes a list away. iPhone and iPad keep the `List` where the lines fit: the stop is in AppKit's end of a live resize, and the row didn't walk an iPad.
    - **The header:** *Align by* is a text of its own beside the segments, both at their own size. Until now a labelled picker capped at 380 points left the label 34, so it broke after *Align* at every width. The picker keeps *Align by* as its name for VoiceOver. Where the window is too narrow for the control and the count side by side, the count goes under the control.
    - **What a reader sees at a wide width:** the table puts the lines 33 points apart, where 1.1's `List` put them 40, so 15 show at 1,206 points where 11 did at 1,200, each over a divider (`L130-concordance-wide-before.png` and `-after.png`, beside question 618). 1.1's `List` had no selection, menu or keys of its own, so nothing else changes.
    - **Searched, at the orchestrator's word:** no other view the Mac compiles takes a drawn `List` away by width, through an `if` on a width or a `ViewThatFits`. Three rebuild part of themselves at a width, none with a drawn `List`: the word cloud comparison's two columns at 700 points, whose `List` is only each cloud's accessibility representation; the document's Research rail, beside the page or over it at 900, a scroll view; and the co-mention graph's dock at 640, a scroll view. So whether L115's `measuresLastRows()` takes part in the stop wasn't measured: with the Concordance's swap gone, it would matter only for another swap.
    - **The owner kept it as built** (answer 619, "Keep one layout", at 12:57:50 UTC on 2026-12-17), over keeping the `List`'s look in a wide window with the swap held until a resize ends, which would still rebuild the list under the reader's pointer. The row chose it over the issue's other try as well, no width cap, which alone left the swap.

960. **Collocates' note is the list's first row, whole, and the definition of *unpriced* is a row of its own, just above the first word marked so in the order shown** (#2218; the owner's answer 618, "Above the first one", at 12:24:17 UTC on 2026-12-17).
    - **What a reader sees:** over *missile* at ±10 words, in a library of 298 volumes, the note opens the list and scrolls away with it, as the note on printed forms does (#1608): "Measured over every result this search loaded, which is every matching document: 19,215 occurrences of your terms, in 3,453 documents that had indexed text. The app left out 134 more occurrences, so that no single document dominates the ranking." The definition is a row just above *komar*, the 81st word, under *Evidence*, and just above the 1,907th under *Concentration*. A list with no unpriced word has no definition. Nothing is cut on any platform, so the Mac's tooltip, which gave the rest of a cut note, is gone.
    - **Only the placement changes:** no sentence's words change. Both rows take the note on printed forms' size, a step larger than the cut note's, as the question's pictures showed.
    - **Chosen over** the definition at the note's end, in the list or above it, the question's second and third ways.
    - **How:** `CollocationListRow.rows` gives the list's rows in the order shown, each word numbered by its place, with the definition's row before the first word `CollocationOrder.isUnpriced` marks: the one test the order and a row's numbers read too.

### L133's, 2026-12-17

*961 to 972 are L133's own choices, where its brief left them to the row. The owner's answers to its six questions follow them: 612, 613, 617 and 620, its finding 621, and 628.*

961. **The notice and the reader know the copy on the device by its file's size against the catalogue's** (`VolumeCopyState`), not by the index's record of the file (`IndexingPipeline.indexedVolumeFiles()`), which the brief named.
    - **Why:** the reader opens the file, not the index. A volume downloaded again is the new file at once, and the index's record of it waits for the index's pass, which a pass cut short never writes (#1909).
    - **The catalogue's size** is the size of the Office's file the app's catalogue was made from (`VolumeManifestEntry.sizeBytes`). Where the two differ, the copy is almost always the older, so *Update* brings in what the Office has added since. An entry that gives no size never offers it.
    - **Left:** a copy newer than the catalogue's, which a reader who downloaded after the catalogue was made can hold, is offered *Update* too, which downloads the same file again.

962. **Update is offered only for chapters added to a volume whose copy differs from the catalogue's file.** Otherwise the notice offers the volume's page: to download a volume that isn't on the device, and for a new volume however its copy stands, since a copy side-loaded before the catalogue listed it is the reader's own.

963. **A note goes for good once the reader is done with it: dismissed, or its offer taken.** Taking *Update* or *View Volume* is acting on it. The next note, if there is one, takes its place. While the reader's own *Update Volume* runs, the notice still offers *Update*: a tap takes the notice away and queues nothing more, since the download manager turns away a volume already queued.

964. **A new reader's first run marks every bundled note done** (`completeOnboarding()`), so a new reader is told nothing as news. 1.1 kept no record of its version, so a device that finished its first run before 1.1.1 counts as one that updated. The first run a reader meets again once every volume is gone marks them done too: a library started afresh starts from the catalogue as it stands.

965. **A switch keeps the notice out of UI tests and captures.** `FRUS_UI_TEST_MODE` hides it unless `FRUS_UI_TEST_SHOW_WHATS_NEW` is `1`, and a capture launched by hand passes `-FRUSHideWhatsNew YES` (the captures guide's conventions). A debug build also reads a file of notes from `FRUS_UI_TEST_WHATS_NEW_NOTES`, so a look or a UI test can show a note the bundled file doesn't hold.

966. **View Volume opens the volume's page by the hand-off Browse already takes from other windows** (`AppState.openBrowseVolume(_:from:)`): Browse's page on iPhone and iPad, and on the Mac the Corpus Browser's, which it brings forward.

967. **The notice names the volume by its short citation** (`ReaderCopy.volumeName(_:entry:)`: "FRUS, 1981–1988, vol. XVI"), as the reader's own sentences do (the owner's answer 413), and its chapters by the titles the volume prints.

968. **`whats-new.json` is exempt from the bundled artifacts' provenance table** (`BundledArtifactProvenanceTests.exempt`): the release runbook's step A12 writes it by hand, so it has no generator, corpus commit or input to record.

969. **The reader says when the copy on the device doesn't hold a document as published, wherever it was reached from.** A link, a cross-reference, Series Maps, *Continue reading* and Handoff all end in the reader. Seen at `d6d1ae73` on the iPhone 17 under iOS 27.0 (decision 183's pictures, before), the reader drew what the copy held:
    - **A document of a chapter the Office hasn't released:** since September 2026 the Office's files hold each such document as a numbered placeholder with its notice, as v16 holds Argentina's d1 to d78 today. Opening d1 draws "Document 1" and "[This document will be published once its chapter has been cleared for publication…]". After 1.1.1 ships Argentina, a reader who hasn't updated the volume would read that notice under a link to the published document.
    - **A document the copy has no trace of:** the Office's files before September 2026 held a pending chapter's heading alone, as v16 held Venezuela until the Office released it, with three other chapters, that month. Opening such a document said *Failed to Load* and "Document 'd460' was not found in the volume."
  Now:
    - **Where the copy differs from the catalogue's file, and the app's index of the catalogue's files lists the document:** *Not in Your Copy*, "The Office of the Historian published this document after you downloaded FRUS, 1981–1988, vol. XVI. Update the volume to read the document.", and *Update Volume*. The reader shows the document when the update ends: it watches the download queue, and the download manager moves the new file into place before it takes the volume off the queue.
    - **Where the copy has no trace of the document, and nothing the app ships says another copy has it:** *Document Not Found*, "The copy of FRUS, 1981–1988, vol. XVI on this device has no document 999. You can look for a newer copy of the volume with Check for Corrections, in Settings → Volumes & Storage."
    - **A placeholder the catalogue's file keeps as one** still shows the Office's notice: that is the Office's word, whatever else in the copy differs.
    - **The error's own sentence** (`DocumentLoadError.documentNotFound`) is a `String(localized:)` now, with no identifier: "This document isn’t in the copy of its volume on this device."

970. **Search by meaning, Related Documents and Subjects are left as they are.** None of them lists a document the device's index doesn't hold. Search by meaning counts such documents among its close matches and says it doesn't list them ("Of the close matches, 1 isn’t listed: this device’s index doesn’t hold that document."). Related Documents and Subjects leave them out without a word. Every way that opens such a document ends in the reader's sentence (decision 969).

971. **The reader knows what the catalogue's file holds from the search-by-meaning index that ships with the app** (`semantic-vectors-index.json`), which lists every document of each catalogue file by run, and none of a chapter the Office hasn't released: v16's 88, with Venezuela's d460 to d485.
    - **Why:** nothing else the app ships lists each volume's documents, and nothing is read from the network (decision 849). Each version ships its own search-by-meaning files (L128), so a version that adds a chapter lists its documents.
    - **Where that index doesn't list a document,** the reader offers no update and goes on as it did. A version shipped without new search-by-meaning files would show the placeholder, as 1.1 does: the step the release runbook adds says so.

972. **The reader checks only what can be a placeholder.** The parser reads the Office's placeholder as a division with no printed number, as it reads a prose section, so a document with its number opens as fast as it did. For the rest, the check reads the copy's size first, then the index's list, and reads the copy's file only where both say a newer copy has the document.

973. **Each device keeps its own record of the notes it's done with, so a reader dismisses the notice on each device** (the owner's answer 612, at 12:29:20 UTC on 2026-12-17: "No, each device", chosen over the recommendation that a dismissal travel through iCloud's key-value storage).
    - **What it settles:** nothing syncs, and the app still uses no iCloud key-value storage. Decision 848's "not reappear after the user has dismissed it" holds on each device. Taking what the notice offers was always the device's own, since each device has its own copy of the volume.
    - **What it took:** no change to how the record is kept. It was already the device's own settings (`WhatsNewLedger`, read and written by the row's `@AppStorage`), which *Sync Settings Across Devices* doesn't carry. A test now shows that a dismissal outlasts a launch (`WhatsNewTests.aDismissalOutlastsTheLaunch`), and each manual says so after "it doesn't come back": "Closing it on one of your devices doesn't close it on the others." That sentence went to the owner as question 628 (decision 978).

974. **1.1.1's notice shows a second note, of Search's Person filter, after the Office's** (the owner's answer 613, at 12:31:04 UTC on 2026-12-17: "Yes, a second note", the recommended choice, over leaving the fix to the App Store's and TestFlight's notes, over showing it only on a device with a saved search by person, and over hearing more).
    - **What it took:** a note can name a feature of the app (`WhatsNewFeature`), whose sentence and button are the app's. 1.1.1's file holds the Person filter's note, with *Open Search*: the Search tab on iPhone and iPad, and the Search window on the Mac. It goes as the Office's notes go, on each device (answer 612), and a new reader never sees it.
    - **The row's own choices:** within a version, the notice shows the Office's notes first, wherever they sit in the file, so R15 adds 1.1.1's note at the end of the file as step A12 says, and the owner's "after the Office's note" holds without resting on where a note is written. The row's symbol for a feature's note is a magnifying glass, the symbol of where its button goes, in place of the Office's document.

975. **The notice's words and the reader's are the ones built** (the owner's answer 617, at 12:34:49 UTC on 2026-12-17: "These words", the recommended choice, over other words for any line and over hearing more). They were read in place with 1.1.1's likely note, the Argentina chapter of FRUS, 1981–1988, vol. XVI: the notice for a copy that's older, absent or up to date and for a new volume, with *Update* or *View Volume*, and the two-chapter forms; the Person filter's note under the same title, "Search’s Person filter now finds each person in every volume that names them.", with *Open Search*; and the reader's *Not in Your Copy*, with *Update Volume* and "Updating the volume…", and *Document Not Found*.

976. **The notice sits below *Continue reading*** (the owner's answer 620, at 12:39:53 UTC on 2026-12-17: "Below", the recommended choice, over above it and over hearing more).
    - **What it settles:** in Browse on iPhone and iPad, *Continue reading* stays first and the notice follows it. With nothing to continue, the notice stands alone in that place. The Mac keeps the same order in its main window while no document is open.
    - **What it took:** the launch argument that drew the notice above, for the owner's pictures, came out.

977. **Every state of the Mac's document window fills the window, so the window's status bar stays at its foot** (the owner's answer 621, at 12:41:57 UTC on 2026-12-17: "Take it in L133", the recommended choice, over keeping it for after 1.1.1 as an issue and over hearing more).
    - **The finding:** in 1.1 as shipped, *Volume Not Downloaded* and *Could not load document* each sat in the window's middle, with the status bar under it and blank space below. L133's check copy showed it while picturing its own *Not in Your Copy*, which did the same until it took the window's height.
    - **What it took:** the frame *Not in Your Copy* has, on both states. The question asked for the loading state to be pictured too, and changed only if it showed the same fault. It did: with a copy of v16 slow to parse, the spinner sat halfway up the window with the status bar across it. So both spinners, while a document loads and before its load starts, take the window's height as well. That's four lines in `MacDocumentView`.
    - **The check:** `MacChromeHonestyTests.everyReaderStateFillsTheWindow` reads every branch of the reader's body from source, since the unit target runs no Mac code, so a state added later must fill the window too. The check copy pictured each state before the fix, at `0622c5c4`, and after it, at `e1ef3c66`. *Could not load document* was brought up with a copy of v16 cut short before document 399.

978. **Both manuals say a note can name a feature, and that closing the notice on one device doesn't close it on the others** (the owner's answer 628, at 12:48:16 UTC on 2026-12-17: "These sentences", the recommended choice, over other words, over leaving the passages as they were, and over hearing more). The iOS and Mac manuals' passage on what a new version brings gains "The row can also name a feature the update improves, such as Search's Person filter, with a button that takes you to it." and "Closing it on one of your devices doesn't close it on the others." The iOS Quick Start's line stays as it was.

### L148's, 2026-12-17

*979 to 982 are L148's own choices, where its brief left them to the row, and each stands until the owner keeps it or says otherwise. 983 and 984 are the owner's own: answers 610 and 632, and 623.*

979. **Over the list's cap, the chart counts the documents the list keeps** (decision 938).
    - **The fault:** over the cap of 5,000, the headline, the bars and the card add up the kit's `IndexingPipeline.dateBucketVolumeCounts`. It kept every document whose dates overlap the range and span 366 days or less, so it also counted the ones the list sets apart as extending beyond the range. Under the cap, the headline counts the list's own.
    - **The change:** the query starts from the list's own conditions (`chronologyRangeConditions`, which the list's statement is built from) and adds the list's two rules, in SQL, over the same first ten characters of each date: a span of 366 days or less (`ChronologyGrouping.partition`), and both ends inside the range (`splitOverflow`).
    - **In R12's index** of 553 volumes: March 15, 1961 to June 15, 1963 counts 7,771 documents, where it counted 7,813, since 40 begin before the range and 2 end after it. 1945 counts 11,676, where it counted 11,711. Over the whole years 1961 to 1963 the two agree, at 10,029.
    - **Chosen over** loading the rows, which the cap is there to spare, and over a second query for the count alone: the web edition's host sums the same query, and two would drift.

980. **A document's span is counted in whole days, in every time zone.**
    - **The fault:** `ChronologyRow.spanDays` read each of a document's two dates as a day in UTC, then counted the days between them in the device's time zone. Across a change of the clocks the count fell an hour short, and a span of exactly 367 days counted 366.
    - **What it moved:** over every one of the 319,676 dated rows of R12's index, in New York's zone, 2,009 spans count one day fewer than in UTC; in London's, 2,717. Two of them change their place: November 11, 1944 to November 13, 1945, and December 16, 1944 to December 18, 1945. In an American zone or London, the list placed them on its days, where SQL, which counts whole days, sets them apart as spanning more than a year.
    - **The change:** `spanDays` counts in a Gregorian calendar set to UTC, the zone its formatter reads a day in. It then counts what SQL's `julianday` counts, in every zone, and the list, the count and the range save's question (`ChronologyGrouping.kind`, L56) agree.
    - **Chosen over** leaving the device's zone, under which the count and the list would still differ over 1944 and 1945, and over counting in the device's zone in SQL, which can't know it.

981. **On the Mac, the chart follows the pointer with a tracking area of its own** (decision 940).
    - **The fault:** on macOS 27.3, a key typed in a text field hides the pointer until it moves, and once a move brings it back, SwiftUI's `.onContinuousHover` follows it no more until the app is left and returned to. L131's keeper (decision 937) stops that for a key typed in Chronology's own date fields; a letter typed in the Search window's field still stopped the card.
    - **The change:** `PointerTrackingArea`, an AppKit view over the chart, in place of `.onContinuousHover`. It holds one tracking area over its visible rect while the app is active, for the pointer's moves, entries and exits, and never takes a click, so the chart's tap keeps every click.
    - **Why:** in the sitting of 2026-12-17, with the real pointer on macOS 27.3, a test app held a chart with both in one window and a text field in another. After a letter typed in the other window, SwiftUI's hover reported nothing, and the tracking area beside it went on following the pointer. A click in the area still reached the chart, and hiding the app ended the area's hover at once, so no card was left standing. In the check copy over March 15, 1961 to June 15, 1963, with a letter typed in Search's field, the card did not come back at three points before the change and followed the pointer at three after it.
    - **Chosen over** telling AppKit the pointer is shown when Chronology's window comes to the front, which in the test app did not bring SwiftUI's hover back, and over a change for the whole app, which waits for the owner's word (decision 940).

982. **L131's keeper stays.**
    - `PointerStaysShownWhileTyping` keeps the pointer shown while a date is typed in Chronology's window (decision 937). In the test app the tracking area followed the pointer after a digit typed in the chart's own window as well, so the card no longer needs the keeper; the keeper still keeps the pointer in view while a date is typed.
    - **Chosen over** taking it out, which changes what decision 937 chose and what L131's test holds, where the brief asks for neither. The owner may keep it or take it out.

983. **On an iPad, Chronology's hand-offs keep their crossfade, and two tests hold what a reader sees after them** (the owner's answers 610 and 632).
    - **What 610 asked:** to see the hand-offs on an iPad as a reader would, and to make them close Chronology's window, as #1368 meant.
    - **What a reader sees,** on the iPad Pro 13-inch (M5) under iOS 27.2, in Windowed Apps: *Search in this range*, *Word Cloud for this range* and Done each bring the main window forward, then ask to close Chronology's window (`AuxWindowCloseAction`, #1368). iPadOS refuses the close ("Vetoed by request validator") and takes the window out of the app switcher, but keeps it alive behind the main window until the app quits. Reopening Chronology brings it back as it was left. A quit and relaunch opened on the main window after one hand-off, after two with Chronology reopened between them, and after a reboot.
    - **Closing first does close it.** In a build that asked to close the window before bringing the main window forward, iPadOS ran the close, and Chronology reopened as a new window. But the Home Screen showed between the two. On video at 60 frames a second, 25 frames at the hand-off and 19 at Done were far darker than the app's windows, about a quarter second each: Chronology faded onto the wallpaper, then the main window zoomed up from the app's icon. As it ships, the hand-off shows 7 such frames, a dimmed crossfade with no Home Screen. Asking again once the window was in the background was refused as well.
    - **The owner kept the crossfade** (answer 632, asked in L148's session at 13:23:53 UTC and answered at 13:27:28, confirmed at 13:49:11 after the correction: the first question had named an earlier decision on the close, and there is none). It was chosen over closing for real in every window, and over closing for real at the hand-offs alone. Nothing changes in how a window closes.
    - **The tests:** `testSearchInThisRangeBringsTheMainWindowToTheFront` and `testWordCloudForThisRangeBringsTheMainWindowToTheFront`, in `ChronologyRangeHandOffTests`. After each hand-off, each requires the hand-off's mark on screen (Search's chip for the range, or the word cloud's title) and Chronology's *Search in this range* not. The element tree keeps a window behind the main one, so they read what can be tapped, as `AuxWindowCloseTests` does. Without the two closes, both failed on the iPad at that check, each alone on a fresh boot with the app uninstalled first: Search's chip was not in the tree, and the word cloud's title was in the tree but could not be tapped.
    - **The teardown:** the class's teardown dismissed whatever Done was in the tree, and after a hand-off on an iPad that was Chronology's, in the window behind, which XCTest tapped with no point on screen. It now dismisses only for a test that stopped before its hand-off. That is not what L131's iPad runs met. In L131's procedure, each test alone on a fresh boot with the app left installed, the third launch opened on Chronology's window, its Done in the tree and no tab bar, under the old teardown and the new one alike. By hand, a quit and a reboot after each of two hand-offs, with or without an install over the app, left the third launch on the main window. So an iPad run uninstalls the app before each test, as L131's retry did and the landing set does; why a run's third launch opens on Chronology's window, when a reader's does not, was not found.
    - **Chosen over** closing the window for real, which trades the crossfade for the Home Screen, and over leaving what a reader sees after a hand-off on an iPad untested.

984. **Over the cap, each of Chronology's two sections holds every document of its kind in the range** (the owner's answer 623).
    - **The fault:** over the list's cap of 5,000, `ChronologyViewModel.reload()` drew *Spans more than a year* and *Extends beyond this range* from the rows it had loaded: the range's first 5,000 by date, or its last. Each chip counted, and its section listed, only what of its kind those rows held. In the check copy's library over March 15, 1961 to June 15, 1963 it read 645 and 40 oldest first and 53 and 2 newest first, of 684 and 42; in R12's index, 721 and 40, and 53 and 2, of 760 and 42. Over the whole series from 1861, the check copy's chip read 39 oldest first and 100 newest first, of 2,135.
    - **The change:** the kit's `documentsInDateRange` takes a `kind` (`ChronologyRangeKind`, the save's three kinds), `nil` by default, which keeps the documents of that kind by the list's own rules written in SQL (`chronologyKindConditions`). With no kind its statement is the text it was. The chart's counts (decision 979) narrow by the same builder's first kind, in the text they had, so the two can't drift. Over the cap only, `reload()` reads each section by its kind, whole and oldest first, the order the sections are sorted in under the cap. Under the cap nothing changes, and no words change.
    - **What a reader waits:** each read scans the range's dated rows. In R12's index, the widest section, *Spans more than a year* over the whole series from 1861, holds 8,216 documents and reads in 0.22–0.24 s on this Mac; the other read costs the same though it returns none. So Show over the whole series waits about half a second more, and over the walk's range about 0.2 s more. In the check copy's library of 298 volumes, with the change, Show came back in 0.66 s over the walk's range and in 2.1 s over the whole series, and the order's toggle in 0.69 s and 2.0 s. The walk before the change ran first, on a colder cache (0.96 s and 4.4 s), so the two builds' times are not compared.
    - **Chosen over** counting the chips in SQL with new words for what the section lists, keeping it for after 1.1.1, and leaving it (the owner's answer 623).

### L151's, 2026-12-17

*985 to 987 are the owner's: answer 643, on the question L151's brief asked, which says how the owner's answer 616 is built; answer 644, on the line under Facets in the binoculars menu, which 643 brought over lists; and answer 647, on three more lines that name the whole match over a list.*

985. **On iPhone and iPad, Facets opens over a Meaning list and over a ranking, from the binoculars menu, which is offered whenever there are results** (the owner's answer 643, "Yes, from the menu", at 17:50:14 UTC on 2026-12-17, the first of its four choices, on the owner's answer 616, "Short row in 1.1.1", at 13:06:10 UTC).
    - **What a reader sees:** over a Meaning list, the binoculars are no longer dimmed. In the menu, *Read as* stays dimmed, as the Mac dims its Reading picker, and Facets can be checked. The panel opens on the list itself, *Describing the 3 closest matches* over the near question's three rows, with the line under it, *Counted over the results themselves, not the whole corpus. Narrowing to a row shows exactly its documents.* Over a ranking, of the manuals' held list of 212 results for instance, it reads *Describing these 212 results, ranked by your question*, as the Mac has since #1577 lane 5.
    - **On each device,** the panel the keyword match opens: on the iPhone, the *This result set* sheet, whose Done applies a selection in Years or Volumes; on the iPad, a column beside the results, which becomes a sheet in a narrow window. Switching Keywords ⇄ Meaning still closes it, as on the Mac.
    - **No new control and no new text in the app.** The menu's gate (`SearchView.examineOffered`) asks for rows alone. *Read as* keeps the view model's door (`SearchViewModel.offersReadings`, #1577 lane 2), and a reading open when that door shuts still goes back to the list.
    - **Chosen over:** the same, with Facets closed over a ranking, as the iOS manual said, which needs a gate of its own and parts from the Mac; a Facets button of its own in the actions bar, as on the Mac, which risks the bar's measured fit on the iPhone SE at the largest text sizes, and leaves Facets in two places or takes it out of the menu; and hearing more.

986. **In the binoculars menu, Facets names the whole match only over a keyword match** (the owner's answer 644, "Hide it over lists", at 18:02:00 UTC on 2026-12-17, the first of its four choices).
    - **What a reader sees:** over a keyword match, the line under Facets in the menu still reads *The whole match, before any narrowing*. Over a Meaning list, a ranking, or the words found inside a Meaning list, Facets has no line under its name, since it describes the list itself, as the panel's heading says. The line wasn't true there, and over the words found inside a Meaning list it wasn't true before L151 either.
    - **No new text and no new control:** one condition, the route's own `facetsDescribeTheList`. The Mac's Facets help says the same over a Meaning list ("Break the whole match down … before any narrowing you apply") and is unchanged.
    - **Chosen over:** the line as it was, over every list, as the Mac's help reads, with a copy row to word both after 1.1.1; new words for a list, the owner's, on every platform; and hearing more.

987. **Over a list, the facet panel's narrowing tip and Checklist note, and the binoculars' tip, keep their words until the copy row that reaches them** (the owner's answer 647, "Wait for copy row", at 18:30:16 UTC on 2026-12-17, the first of its four choices).
    - **What they say:** the narrowing tip, *Facet Rows Are Filters* (`FacetNarrowTip`, on the panel's preamble, on every platform), ends "the counts always describe the whole match, before any narrowing". The Checklist note reads "These facets still describe the whole match, not the N shown". The binoculars' tip, *Four Ways to Read These Results*, offers to "break the whole match down six ways". None has a rule for the route, so each can show over a list, where the panel counts the results themselves.
    - **Where they showed before L151:** the narrowing tip and the note on the Mac over a Meaning list or a ranking, and on iPhone and iPad over the words found inside a Meaning list. The binoculars' tip is anchored on the menu's label, which was drawn there, dimmed. L151 brings the first two to iPhone and iPad over a Meaning list and a ranking, and one of the binoculars' four ways.
    - **Why they wait:** over a list they are loose rather than false, since the list is what the search matched, and any fix is new words, which answer 643 rules out for this row. The copy row that reaches the facet panel and Search's tips can word them with the Mac's Facets help, which answer 644 kept.
    - **Chosen over:** hiding the narrowing tip over a list, as answer 644 hid the menu's line, which changes the Mac too and loses the tip's two sentences on how to narrow; new words for both, the owner's, on every platform; and hearing more.

### L137's, 2026-12-18

*D-L137-1, D-L137-4 and D-L137-7 are L137's own choices, where its brief left them to the row, and each stands until the owner keeps it or says otherwise. D-L137-2, D-L137-3, D-L137-5, D-L137-6 and D-L137-8 are the owner's answers 650, 652, 654, 651 and 655, to the questions the row asked.*

D-L137-1. **A label keeps clear of the ring drawn around its document at the size the frame draws it** (#2265, decision 885). The kit's label layout takes the ring's diameter in the frame's points (`markerDiameter`, 0 by default). A label above its documents keeps 4 points from the ring's edge, where that's higher than the 10 points it was always set above them, and every label keeps out of every named document's ring, where its radius passes the 6 points of clearance a label always kept.
    - **Why these numbers:** at the screen's 12-point ring they're the old ones (6 + 4 is 10, and 6 is 6), so the screen doesn't move, on any device.
    - **The app passes it** from the renderer, at the frame's scale: the ring is 12 points on the screen and the share of the figure's height that the screen's is of the graph's on a figure (`markerDiameter(inFrameOfHeight:)`), and only when it draws rings, for a scope of 100 documents or fewer.
    - **Left:** a figure made on an iPad or a Mac whose graph is shorter than the figure's 900-point plate moves too: a Mac graph 600 points tall draws an 18-point ring, whose edge was 1 point below the label and is now 4.

D-L137-2. **#2246 was the system's** (the owner's answer 650, choice 1). The app's code is unchanged. On macOS 27.3 the same build, 1.1 (1865), on a clone of T3's library with T3's choices (All indexed volumes, then Administration ▸ John F. Kennedy, 1961–1963), drew every bar's count: 21, 19, 18, 15, 15, 15, 14, 14, 12, 12, 11, 11, 11, 10, 10, and over the whole series 219, 206, 171, 162, 131 and on. A chart of five bars with a trailing annotation, in the app's own composition and seven variants of it, drew every count in a background window, in an active key window, as T3's was, and through ImageRenderer, which makes the exported figure. T3's frame of the same chart under macOS 27.2.1 (26B131) drew none.
    - **The cause under 27.2.1 is inferred, not shown:** this Mac can't run 27.2.1. Only the system differs between the two frames; the binary, the data and the choices are the same. R1's Mac frame of 1861, under an earlier macOS, drew the counts, and the iPad under iPadOS 27.2 draws them.
    - **Pictures:** `L137-2246-1865-on-27.3-kennedy.png` (1865 on macOS 27.3, in the orchestrator's notes folder) and T3's frame, `Docs/screenshots/macos/crossref-analytics-ranking.png` (macOS 27.2.1), which is on the owner's retake list.
    - The PR closes #2246 with the owner's line.

D-L137-3. **Distinctive counts the series' documents alone** (#2239, the owner's answer 652, choice 1, "A, words as written"). On the device, the cloud's one pass counts the scope's documents that the app's bundled list of the series' documents names (the semantic index, which lists the 314,616 documents the keyness reference counted) into a count of their own, and Distinctive ranks it; Frequency counts everything the scope holds, as before, and its counts are the same, word for word. Nothing is regenerated, and the generator is untouched.
    - **The costs the question named:** in the 71 volumes from 1861 to 1932 that open with the President's message to Congress, Distinctive leaves the message out; Paris Peace Conference vol. XIII's Distinctive covers its 24 numbered documents, 21% of its text. The reference counts none of these either. Counted on a clone of R12's index: by the page's heading (*Message…* or *Address of the President…*, front matter, 1861–1932), 77 pages in 71 volumes, 4,755,313 characters, the question's figure; by the page's id (`message…`), 72 pages in 65 volumes. The code names no number ("many volumes from 1861 to 1932").
    - **The owner's words:** the info sheet, after "Frequency vs. Distinctive": "Distinctive counts the documents alone, as the reference data does. It leaves out each volume’s front matter and the editors’ notes that open its chapters." The export's keyness lines: "Distinctive counts the scope’s documents alone, as the reference does. It leaves out each volume’s front matter and the editors’ notes that open its chapters."
    - **The whole series:** a scope that holds every document on the list isn't ranked, whatever the settings, and says, under "No Distinctiveness Ranking": "Distinctive compares a scope with the whole series. This scope holds every document in the series, so there’s nothing to compare it with. Size words by frequency to see its most common words." A library short of a few volumes still ranks.

D-L137-4. **What the series' count changes besides the ranking** (L137's own, provisional).
    - Under Distinctive, the count under the title counts the scope's series documents, the ones ranked.
    - Under a ranking, the export's population line and the figure's caption count them too.
    - A count kept from before 1.1.1, on disk or in memory, has no series' count, and is counted again once where the list loaded, as #1421's index stamp was.
    - Without the list (a bundle whose semantic index won't load), the count is made without it and Distinctive says the bundled reference couldn't be loaded.
    - **Left as it is, and offered:** the collection export's distinctive table counts the collection's texts with no list, so a collection that holds a front-matter page counts it there.

D-L137-5. **A scope that holds none of the series' documents declines Distinctive, and says why** (#2239, the owner's answer 654, (a), "Decline, say why", 20:02:54 UTC). Such a scope (a page of front matter or an editors' note that opens a chapter, opened on its own, or a tag or a collection that holds only such pages) is not ranked, whatever the settings, and says under "No Distinctiveness Ranking": "Distinctive counts the series’ documents alone, as the reference data does. This scope holds none of those documents, only front matter or the editors’ notes that open a chapter. Size words by frequency to see its most common words."
    - It never shows "No word occurs at least 3 times…", which it would have shown, ranking nothing.
    - A scope that holds documents as well ranks its documents, as answer 652 says.
    - A scope with no text at all is ranked over nothing, as before, and says what it said.
    - The collection export's table ranks by another path and can't meet either refusal; were it to, the whole series would say that nothing stands out, and a scope of none of its documents that the reference isn't there.

D-L137-6. **Each decade's line sits under its own strip** (#2245, the owner's answer 651, "Move it, in scope", 19:36:35 UTC, after the five pictures below). On the Timeline and in its exported figure, a decade's line, its densest month and busiest day, sits 4 points under its strip, and the next decade starts 10 points after it. The busiest day's mark stays over its strip, in a lane of 10 points, and the decade's name at the strip's foot. On an iPhone the stacked labels move with the line. Every decade moves, with a scope or without.
    - **Why:** over its strip, the line sat 10 points under the strip above and 10 to 58 over its own, as near the one above, and the decade's name at the foot of its strip; a reader took a decade's line for the one above's. Rows were 81 points apart, and are 85.5 after; the figure gives each 88 (`height(rows:)`), unchanged, and its plate's sentence is unchanged.
    - **The words:** under a scope, a decade with none of the scope's documents reads "No document in scope placed in this decade", since its strip still draws the series' documents in gray. The whole series keeps "No document placed in this decade". The densest month and the busiest day read as they did.
    - **Pictures,** in the orchestrator's notes folder: `L137-2245-check-copy-1865-top.png` (1865 in the Mac check copy), `L137-2245-figure-now-and-recommended.png`, `L137-2245-iphone-now-and-recommended.png`, `L137-2245-mac-now-and-recommended.png` and `L137-2245-mac-moved-words-as-now.png`. The "recommended" halves came from a throwaway harness, not the app.

D-L137-7. **How the line moved** (#2245, L137's own, provisional).
    - The strips say whether they were drawn under a scope (`SeriesChronologyRaster.Strips.isScoped`), so the view and the figure, which both take the model's strips, pick up the words with no new parameter.
    - The rows' constants: the mark's lane (`markerLane`, 10, once `labelSpacing`), the line's gap (`lineGap`, 4) and the space between rows (`rowSpacing`, 10). A strip is tapped as before; the lane and the line take no tap.
    - `SeriesMapsViewsTests` taps a decade at its strip's middle, 34 points under the row's top, where it tapped at four fifths of the row's height, which is now under the strip.

D-L137-8. **A volume the bundled list doesn't name counts its numbered pages that aren't front matter** (#2239, the owner's answer 655, choice 1, "Numbered pages only", 20:12:19 UTC). For a volume the app's list of the series' documents doesn't name, such as one the Office publishes after this build, Distinctive counts the pages the index numbers and doesn't mark as front matter (`IndexingPipeline.numberedPageKeys(among:)`). No new words; Frequency is unchanged.
    - **How near the list the rule comes:** on a clone of R12's full index (553 volumes, 321,749 pages), the rule picks 314,646 pages: every one of the 314,616 documents the list names, and 30 chapters the index numbers by their chapter, 21 of them in Paris Peace Conference vol. XIII, 3 in 1951 vol. III part 1, 2 each in the Cairo–Tehran and Malta–Yalta volumes, and 1 each in 1941–43's conferences volume and 1931–41 vol. I. It leaves out the 1,103 pages of front matter and 6,000 unnumbered chapters.
    - **In a volume the list names, the list alone decides,** as answer 652 has it: a page the list doesn't name there isn't counted, numbered or not.
    - **The whole series is the list's:** a scope holds the whole series when it holds every document the list names, whatever an unnamed volume adds, so an unnamed volume's documents never make a scope short of one of them read as the whole series.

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
| L133 | — | Browse says what a new version brings (848, 849), and the Mac's document window keeps its status bar at its foot | Its words, two sentences and four choices | L125, L128 |
| **Wave 2** | | **Search, Chronology and the volumes' state** | | |
| L129 | #2223, #2226, #2227 | Search says what it looked for, and where | A sentence | — |
| L130 | #2218, #2224, #2225 | Collocates, Facets and the Concordance | Where a note goes | L124 |
| L131 | #2222, #2236, #2237, #2235 | Chronology on the Mac, and counts without commas | — | — |
| L132 | #2230, #2231 | The Corpus Browser shows a volume as it is now | — | L125 |
| L145 | #2264 | A saved search counts what's new on each device | Two choices, and one of its own (answers 625 to 627) | L124 |
| L148 | — | Chronology's headline counts what its list counts, and the card follows the pointer after typing in another window | Two of its own (answers 623 and 632) | L131 |
| L151 | — | Facets over a Meaning list on iPhone and iPad | How it opens, and the lines that name the whole match (answers 643, 644 and 647) | L130 |
| **Wave 3** | | **Collections and the first run** | | |
| L134 | #2217, #2219, #2221, #2228, #2249, #2241, #2254, #2277 | What a collection prints and links, and a send to Zotero | Two sentences and three choices | — |
| L135 | #2220, #2233, #2238, #2240, #2267, #2268 | The Mac's Collections window, and the first run | A sentence | — |
| L149 | — | Collections' project line fills its width on iPhone and iPad | Three choices, and one of its own (answers 615 and 629 to 631) | L135 |
| **Wave 4** | | **iPhone and iPad, figures, Source Explorer** | | |
| L136 | #2215, #2243, #2244, #2259, #2261 | Bars and titles on iPhone and iPad | A line, and two details | — |
| L137 | #2239, #2245, #2246, #2265 | Figures that don't say what they show, and a label in its ring | A choice and a sentence, and three of its own (answers 650 to 652, 654 and 655) | — |
| L138 | #2255, #2258 | Source Explorer's two letters and a despatch | — | — |
| L146 | #2274, #2275 | Two faults the web's accessibility audit found in pages the app draws | — | L134 |
| L147 | #2272, #2276 | The reader's rail opens the three Series Maps and a week of Chronology | A line and a choice | L131 |
| **Wave 5** | | **Sweeps, last because they open many files** | | |
| L139 | #2229 | Counts of one | — | L124, L132, L136 |
| L140 | #2260 | The warning color | The color | L139 |
| **Wave 6** | | **What needs a re-index, if the owner takes it (decision 850)** | | |
| L143 | #2145, #2250 | A whole-library re-index takes less time | An iPhone and an iPad, for a run each | The owner's decision |
| L144 | #2257 | Ten dates, and the central files footnotes cite | — | L143 |
| **Beside the waves** | | | | |
| L142 | #2091, #2193, #2247, #2248, #2251, #2252, #2253, #2266 | The UI tests and their runbook, and the harvest tool's check | — | Before R14 |

**Where rows meet.** By the files the issues cite, most rows change files no other row does, so a wave's rows can be developed side by side. The exceptions set the last column:
- `MainWindowView.swift`: L125, L133.
- `New-Volume-Release-Plan.md`: L128, L133.
- `MacCorpusBrowserWindow.swift`: L125, L132, L139.
- `IndexingPipeline.swift`: L124, L130, L148, and both of Wave 6's.
- `SearchFilterView.swift`: L124, L139.
- `ResearchView.swift`: L136, L139.
- `QueryMethodAppendix.swift`: L126, L139.
- `SavedSearchFreshness.swift`: L124, L145.
- `CollectionItemHTMLRenderer.swift`: L134, L146.
- `ChronologyView.swift`: L131, L147, whose tile opens it, and L148, for its headline and its card.

### Wave 1

**L124. Search's Person filter finds the person** (#2210, #2242). Medium.
- **Start from** the kit's `PersonMentionStore.rollupsMatchingName(_:limit:)` (`:706`), which Person Analytics' picker uses: the people whose name matches, most mentioned first. A pick then sets what Facets' *People* sets (`personRollupId`, `personLabel` and `personAnchor`). Both chips already prefer the name when there is one.
- **Asks the owner:** what becomes of a search saved with a code alone. `SavedSearch.parametersData` keeps it whole, so it would go on running as it did, and 4,309 of the index's 16,421 codes stand for more than one person.
- **Shows:** two people of one name told apart in the list; one person found whole under two codes; and a code that stands for two people finding only the one picked. In the kept index, Kennedy has 4,147 documents in 58 volumes, and Adenauer 2,022 in 55.
- **With it:** #2242's *5 selected*, in the same view, and both manuals' sentence on the filter.
- **Record (2026-12-13, `claude/l124-person-filter`).** From `v2` at `914354a5`, in the worktree `cranky-wright-7b65e3`. Commits: `ac74945f` (the change, with its tests), `058d81f1` (a choice of person drops the count taken for whoever the saved search had before), `d0b4b7ce` (both manuals, EditableContent and the kit's runbook), `bf4982e4` (a listed person picked by typing their name is kept too), `e43a6af4` (a search waits for its person before it begins), `3691c9f2` (answer 575), `9e08114a` (no count on a device that can't find the person), `8b8f7386` (that count, in the shape a wiring test guards), `1f09c1b7` (the people found, above the keyboard), then the records.
  - **The defect, shown first** (decision 183), on a clone of R12's index (553 volumes, version 78), by the statements 1.1 (1865) runs:
    - **The list:** typing *Kennedy* offered 20 rows, none of them John F. Kennedy, since it took the first 20 entries by name. Typing *Chou En-lai* offered one volume's entry.
    - **The search:** a pick was matched as a code in every volume. Kennedy's five commonest codes find 93 to 2,040 of his 4,147 documents, and up to 16 that don't mention him. Adenauer's `p_AK1` finds 1,405, of which 1,331 are his, of 2,022: eight people have that code. `p_AK3`, printed beside *Adenauer, Conrad* in one volume and *Adenauer, Konrad* in eight, finds 207, all his. Of the index's 16,421 codes, 4,309 stand for more than one person, and one for 30.
    - **The chip:** on the Mac, the code. On iPhone and iPad, none at all for a filter set by name.
    - **#2242:** *5 selected* with five scopes saved and none applied, in the code and in R12's capture.
  - **Found here, taken on the orchestrator's word of 02:03 UTC, and kept by the owner (answer 582): a search saved by person can open on someone else,** in 1.0 and 1.1. It keeps `personRollupId`, a place in the index's list of people. The list is numbered again whenever a volume is added, removed or corrected, and each device has its own. With one volume added or removed, a median of 5,989 of the 18,019 numbers move. The app kept the person's entry only after the first such move, so by then it took the entry of whoever had the number. The half of #747 that was to find a stored search's person was written and tested in August, and nothing called it.
  - **The change** (decisions 860 to 868):
    - **The kit:** `PersonMentionStore` finds people by any printed spelling, finds a stored filter's person, and lists whom a code could stand for. `SavedSearchFreshness` marks a count taken by person, and the app takes none on a device that can't find the person. `CountCopy` counts people.
    - **The app's one rule,** `PersonRollupRefresh.filterToRun(_:listed:of:using:)`, which both Search view models run by at each run and `SearchParameters.findingPerson(using:)` applies for a saved search that runs without being opened.
    - **A search waits for its person before it begins** (#1648's rule, which the row's first whole run of the suites caught it breaking): a run is numbered, finds the person, asks whether a later run replaced it, and goes on to the search itself, now a function of its own (`SearchViewModel.search(run:)`, `MacSearchViewModel.performSearch(run:service:)`). Finding the person writes nothing, and takes under 1 ms over the whole index in Release on this Mac. A typed name takes about 20 ms, and 305 ms the first time.
    - **Filters** lists people, and for a code several people have, those people, with the one chosen checked. A pick of one of them, from that list or by typing their name, is the choice: `SavedSearchFreshnessEvaluator.keepPerson` writes it and takes the count again.
    - **A hand-off** says which saved search it opens (`SearchHandoff`), so one opened from the iPad's sidebar keeps the choice too.
    - **On iPhone and iPad** the Person field comes to the top of the form once a typed name has been looked up (`PersonFieldAboveItsPeople`), where the keyboard covered everyone it found.
  - **Followed to everything that reads the filter** (#756 was a recalled search that dropped it):
    - the chip and its clear button on iPhone and iPad, the Mac's token, and the line in Filters: one text, `PersonFilterBinding.shownName(amongPeople:)`;
    - a saved search and its recall, from both Saved Searches lists and the iPad's sidebar; its count of new results; an export and import, whose format is unchanged;
    - smart collections, the Word Cloud, the map's sets and summarization runs;
    - Facets' *People* and *Search Within These Results*, whose members and *Reviewed* marks are keyed by the entry and stay as they were; a search recorded before this change still matches its marks;
    - the Query Inspector, the method appendix and the recorded search, unchanged but for the appendix's phrase for a search by a code (decision 867);
    - Corpus Analytics' hand-offs, which carry no person; Person Analytics' and the People window's, which carry the number and the name, so the run finds the entry.
  - **Files:**
    - the kit: `Models/PersonMentionStore.swift`, `Models/CountCopy.swift`, `Search/SavedSearchFreshness.swift` and `Search/SearchScopeSignature.swift`, with the comments of `SearchParameters.swift`, `FacetSelection.swift` and `FacetNarrowing.swift`;
    - the app: `Models/PersonRollupRefresh.swift` and `SavedSearch.swift`; `Search/SearchFilterView.swift`, `SearchViewModel.swift`, `SearchView.swift`, `SavedSearchesView.swift` and `SavedSearchFreshnessEvaluator.swift`; `App/MacSearchViewModel.swift`, `SearchSheet.swift`, `AppState.swift`, `SidebarShortcuts.swift` and `MacDocumentView.swift`; `DocumentView/DocumentView.swift`; and, for a saved search that runs without being opened, `CollectionContentResolver.swift`, `SmartCollectionSnapshot+App.swift`, `WordCloudScopeResolver.swift`, `WordCloudLoader.swift`, `SemanticMapSpikeView.swift` and `BackgroundSummarizationSettingsView.swift`;
    - the tests: `PersonMentionStoreTests`, `PersonLookupTests` and `PersonFilterIndexTests` (one file), `PersonRollupIdentityTests`, `SavedSearchFreshnessTests`, `CountCopyTests`, `ResearchLayerRulesTests`, `QueryMethodAppendixFixtureTests` and `FilterPersonFieldTests` (in `FilterPanelCollapseTests.swift`), which types into the real panel; `HandoffVisibilityTests`, brought to the hand-off's new text; and `HybridSearchModeTests`, `MacSearchWithinResultsWiringTests`, `ResultSelectionSessionTests`, `ReviewedMarksTests` and `SearchRefusalMessageTests`, which read the two search functions and now read the search where it went, by the same rules.
  - **EditableContent:** nine blocks in `07-Search-and-Browse.md`, with a note on when each shows, and 60 ranges re-pointed: 10 in `05-Analytics.md`, 28 in `07-Search-and-Browse.md`, 13 in `08-Reading-Research-Collections.md` and 9 in `09-Settings-and-App.md`. The proof `Proofs/method-appendix.md` is written again by its suite, for answer 575.
  - **The manuals:** `Docs/iOS-User-Manual.md` and `Docs/macOS-User-Manual.md`, §7.4's *Person* and §7.8's paragraph on a search saved in 1.0 or 1.1.
  - **The kit's runbook,** `Planning/FRUSCoreKit-Runbook.md`: whom a person filter is for, and the saved search's count by person.
  - **Captures it makes stale:** none. No capture under `Docs/screenshots/` shows Filters, a person's chip or *My Volume Scopes*.
  - **Checks:**
    - **The kit:** `swift build --target FRUSCoreKit`, and 81 tests in ten of its suites, at `9e08114a`. No kit file changed after it.
    - **The app:** 1,552 tests in 162 suites on the iPhone 17 under iOS 27.0, at `1f09c1b7`, from a build with the two known warnings alone. The row's first whole run, 2,522 tests in 260 suites at `bf4982e4`, failed two: #1648's rule that a replaced run writes nothing, and the Mac's held list, read after the run's first wait. Both were right. The row's wait for the person had gone into the two search functions, and it moved out of them (`e43a6af4`).
    - **`FilterPersonFieldTests`** fails on the form without its fix.
    - **On an iPhone 17 (iOS 27.0), over a clone of R12's index and its 553 volumes,** with three saved searches as 1.1 keeps them, all for *berlin*:
        - the code eight people have opened as *One of 8 people*, with 633 results. Filters listed the eight. Ayub Khan was chosen from the list, as a wrong pick, and then Adenauer by typing his name: 873 results, and the saved search opened on him when it was opened again;
        - the code only he has opened on him, with 873 results, and Kennedy's old number, which is Keating's now, on Kennedy, with 620;
        - no *+N since last run* showed after it;
        - *chou en-lai*, *smith* and a name no one has read as designed, and *My Volume Scopes* read *5 saved*;
        - the people found stood above the keyboard, four of them at the usual text size and one at the largest.
    - **On an iPad Pro 13-inch (M5, iOS 27.2), over the same:**
        - the same three searches gave the same three counts, from the Saved Searches list, and no *+N since last run* showed after them. Adenauer, chosen for the code eight people have, was kept: the search opened on him again;
        - the first of them, opened from the sidebar, read *One of 8 people* with 633 results. Adenauer, chosen there, made 873, and Filters said that the saved search was updated. It wasn't opened again from there;
        - *chou en-lai*, *smith* and a name no one has read as designed, with four of the people *smith* finds above the keyboard. At the largest text size the first of them stands whole above it, and so does the line for a name no one has.
    - **In the Mac check copy, over the same,** driven from inside the app:
        - the three searches gave the same three counts. The code eight people have took the same two picks, Ayub Khan and then Adenauer by name, and opened on Adenauer again. No *+N since last run* showed after them;
        - the filter row's token named the person, or *One of 8 people*, each time;
        - under *Advanced…*, *chou en-lai*, *smith* and a name no one has read as designed, and *My Volume Scopes* read *5 saved*.
    - **The landing set,** at `8837e0de`, this row's merge of #2263's head, which numbers the decisions, in one `Scripts/heavy.sh` call: the kit alone; `swift test`, 5,976 tests in 712 suites; the whole unit target on the iPhone 17 under iOS 27.0, 9,427 tests in 1,188 suites, none failed and the usual 17 skipped; the Mac build; and hygiene. No warning but the two known ones. The unit target has 34 tests more than 1.1's: 46 new, and 12 gone with the list and the lookup they covered. Only records changed after it.
    - **Not checked:** VoiceOver, which a simulator can't run. The test shows that the field stays the same view and keeps the keyboard when the form moves.
  - **What this row found, and left:**
    - The People window and Person Analytics' picker match a person's main name alone, and not without its accents: *Chou En-lai* finds no one there. The kit's new search would serve both.
    - John F. Kennedy's row reads *Democratic Senator from Massachusetts*: the index takes one volume's description for a person. Changing that needs a re-index.
    - `SavedSearch.copies(of:in:)`'s comment says a run's mark is written to every copy. Opening a search from the list writes it to the copy listed.
    - A saved search's count of new results can be wrong between two devices, in 1.0 and 1.1, by the code. The count at the last run goes to the reader's other devices, and each device counts only its own volumes. So after a run on an iPhone with ten volumes, a Mac with all of them shows the difference as *+N since last run*. `SavedSearchFreshness.verdict` leaves the stored number of volumes out. Not seen on two devices. Filed as #2264 on the owner's word (answer 583), for after 1.1.1.
  - **For the TestFlight notes:** *Search's Person filter finds the person, in every volume that names them. A search you saved by typing a name there may ask once which person you meant.*
  - **Owed after the merge:** the web edition's note, since shared code changed, and the memory hub's record.
  - **Merged** as #2269, `7b52db9d`, a squash onto `4386c547` (#2263, R13's) at 00:03:36 UTC on 2026-12-14, from its head `bdbb4292`, whose tree, `c1ced370`, it keeps; it closed #2210 and #2242. A and B passed on the pull request (B in 57 min 45 s), and C is skipped on pull requests; the landing set ran at `8837e0de` (tree `31167cfa`), after which only records changed, nine files under `Planning/` and `Docs/Website/`. On `v2`, #2263's push run 49175640096 had passed A and B (B in 59 min 19 s), with C still running at 00:05 UTC; #2269's is 49182480559. Recorded by L125, at its head.

**L125. The Mac's windows keep their places, names and contents** (#2211, #2214, #2234, #2232). Medium.
- **One trap the issues don't name.** `MainWindowView.bringMacWindowToFront` raises the first window whose identifier equals an id or begins with it (`:624–668`). So once all 22 window groups have ids, asking for one could raise another whose id merely starts the same way: the Research window is `frus.research`, and `frus.researchGuide` would answer to it. Either no id begins another, held by a test over the declared ids, or the helper stops matching beginnings.
- **After the update, each window whose group gains an id opens once at its default size and place,** since the saved one is under the old name. The TestFlight notes and *What's New* say so in a line.
- **#2232 last.** Its likely fix is the app delegate's, as for Handoff (decision 471). If it isn't small, the row offers it on.
- **Shows:** a second look-up with the first window open, and each window after a quit and reopen, in the check copy. The iPad's half is a restart with a tool window open, the owner's, in R14's pass.
- **A record that didn't hold:** #754's M-21 says a Mac relaunch reopens windows in place. The main window doesn't.
- **Record (2026-12-13, `claude/l125-mac-windows`).** From `v2` at `914354a5` (#2262), in the worktree `l106-cloud-chronology-5b9899`. Commits: `7ebc0200`, the four issues, with their tests and the EditableContent ranges they move; `7faa4191` and `2a8b4ab7`, both manuals; `71aa918c`, the volume graph's fix, alone (decision 873); `7d4867b0`, the windows that came back too early, and `5be5fe5b`, the wait for the meaning vectors' load, each alone (both decision 874); `02bc03e9`, `f4ce9351` and `9889c2e4`, the iPad's lost link, its test's runbook entry and a sentence of the iPad manual, alone (decision 875); `fe723f0b` and `390dfad5`, the iPad suite's relaunch test and the message for a run stopped partway; `29bd80c8`, a line of the Mac manual; `e2afc4e2`, the suite's index and EditableContent's log; then this record, and `2e5c3c77`, which merges L124's tested head and numbers the decisions. `9bd055e9` to `657207ec` hold throwaway walks, which `671fb2a4` takes out. No shared code and no bundled file changed.
    - **The faults, shown first** (decision 183), in 1865 itself, in a Mac check copy under macOS 27.2.1 walked from inside by a driver of the row's own, and in the unchanged app on an iPad Pro 13-inch (M5) simulator under iPadOS 27.2:
        - **#2214, the Mac.** The main window, moved to 120, 90 at 1040 × 720, came back at 255, 136 at 1200 × 800. With macOS told to keep windows over a quit, 29 windows of every kind were left open and 27 came back: not the main window, and not Settings. A document's Source Explorer window came back on the list of collections, without its source note. With the main window alone left open, the app opened with no window at all, at every launch.
        - **#2214, the iPad.** Chronology, left open on April 22, 1962 to April 22, 1963, was gone after a relaunch. In its place was a second main window, on Browse. The saved name held an address, and the new launch's name held another. The suite's new relaunch test, driving the unchanged app, fails with *came back on a main window (#2214)*.
        - **#2211.** A second **Look Up in NARA**, a second volume's graph, and Window ▸ **Source Explorer** or **Cross-Reference Graph** chosen twice each opened one more window, behind the first. With a document's graph open, the document's came forward instead.
        - **#2234.** Source Explorer's windows read *FRUS Explorer* on **Source Note** and **NARA Lookup**, and *Archival Collections* on **Collections**.
        - **#2232.** Each collection file opened left an empty main window in front of Collections, in every state tried: with one main window, with two, with none, with only a tool window, with the main window in the Dock, with Collections already behind, and where the file itself opened the app. A file that couldn't be read left one too.
    - **A fifth, found on the way, and fixed here on the orchestrator's answer** (decision 873): a volume's graph left open turned into a document's graph when that document's own **Graph** was pressed. The window with no document of its own drew `AppState.currentGraphEntry`, which every **Graph** button writes.
    - **The reverse the orchestrator asked about doesn't show in 1865:** with a document's graph open, four volumes' graph buttons in turn each made a new window, which took its volume. It would have shown once #2211 stopped making new windows, so the guard is part of #2211's fix.
    - **A sixth, found by walking #2214's fix, and fixed here on the orchestrator's answer** (decision 874): a window that came back was drawn before the app had opened its index, and some never filled. In 1865, each left open by itself over a quit:
        - Cross-Reference Graph's list of volumes said *No Indexed Volumes*, over 298;
        - Chronology's **Show** did nothing;
        - Related Documents listed 6 documents where it had listed 44, and Project Home's suggestions were ranked again without their meaning;
        - Search had no choice of **Keywords** or **Meaning**, until a main window was opened;
        - an edit kept its old date. With Project Home the only window open, a new research question was saved and the project was still dated October 17; with a main window open too, the same edit was dated the moment it was made. A research import replaces what the device holds only with a newer copy, by that date, and the lists of collections and notes are in its order.

      **Two causes.** The first two looked once, too early. The others needed work that only a main window started, the dates among them. With many windows open the fault hides, because the app has started before the last of them is drawn: a first walk of 28 windows showed none of it, and each kind had to be left open alone.

      **A gap beside it, found by reading:** the launch asks for the meaning vectors' file, and so does a **Series Maps** window that comes back, at about the same time. Whichever asked second was answered at once, with nothing: Search without **Meaning** until the app was opened again, or a map that stayed on *Loading the map…* until its window was. No walk met it, and 1.0 and 1.1 have it too. The second now waits, as for the word cloud's reference (#1608).
    - **A seventh, found by the walks on the iPad, and fixed here on the orchestrator's answer** (decision 875): with a document's own window in front, a link tapped in another app did nothing. The document stayed, and the main window behind it didn't move. Measured on 1.1's code and on this branch's, in an iPad Pro 13-inch (M5) simulator under iPadOS 27.2; 1.0's code has the same gap.
    - **What was built:**
        - every window group has an id (decision 869), and `SceneWindowName`, in a file both platforms compile, says which windows are a scene's;
        - the window that belongs to no document is one value, and the only one to take a hand-off (decision 870);
        - Source Explorer's title and subtitle (decision 871); the list of collections takes its host's title;
        - `.handlesExternalEvents(preferring: ["file:"], allowing: ["file:"])` on the Mac's main window, and Collections raised again (decision 872);
        - a document's Source Explorer window brought back by macOS shows its note again: it is given its value a moment after it is built, and the view had already looked;
        - a graph window's own pick, and `AppState.currentGraphEntry` removed with its writers (decision 873);
        - `finishLaunch()`, the launch's work done once by whichever window comes first; `waitsForBoot()` on the windows that look once; and a ranking that waits for that work (decision 874);
        - `BundledSemanticVectors.prepare()`, which makes whoever asks during the load wait for it (decision 874);
        - `.handlesExternalEvents(preferring: [], allowing: [])` on the iPad's twelve document and tool windows, in `AuxWindowOriginModifier` (decision 875).
    - **Files beyond the issues' own:** `CollectionBrowserView.swift` (the title), `ResearchGuideView.swift` (a comment); for decision 873, `AppState.swift`, and one line each in `ResearchRailView.swift`, `ResearchView.swift` and `SemanticMapSpikeView.swift`; for decision 874, `AppState.swift`, `BootPlaceholderView.swift`, `RelatedDocumentsEngine+App.swift`, `BundledSemanticVectors.swift` and a comment in `ClustersBrowseView.swift`; for decision 875, `AppState.swift`.
    - **Taking one out:** `02bc03e9`, `f4ce9351` and `9889c2e4` come out together with nothing to settle, and so does `5be5fe5b` alone. `7d4867b0`, with `5be5fe5b` taken out first, or `71aa918c` alone leaves the same two places to settle by hand, a version-history line in `AppState.swift` and three ranges in `09-Settings-and-App.md`. With `7d4867b0` out, its change to `MacWindowFrontingTests.swift` stays, since `WindowTargetingTests`' check of the link reads each scene's content by it; and the iPad manual's *or the days you sent to Chronology* (section 4.5) goes, with Chronology's step in R14's pass below, since that window then comes back on *Choose a Date Range*.
    - **What macOS and iPadOS do, measured in small test windows,** and true of any later window here:
        - `WindowGroup(id:for:content:defaultValue:)` crashes at launch when macOS brings back a window saved without a value. So no group here gives a default.
        - A window brought back is built with no value, and gets it a moment later.
        - A window brought back is drawn before the app has an index. A new kind of window is checked by leaving it open alone, quitting and opening the app; `WindowBootTests` fails until it is listed.
        - A window comes back on the value it was opened with. What a reader changes in it afterward isn't kept.
        - A title set inside a `NavigationStack` wins over one set outside it.
        - iPadOS gives a link to the app's window in front without asking whether anything there listens. A window that should leave links alone has to say so, with two empty sets. They don't keep SwiftUI from finding that window when the app asks for it again.
    - **After the update, once:**
        - **On a Mac that closes windows at a quit,** which is how macOS is set unless a reader changes it, the main window opens at its usual size and place the first time.
        - **On a Mac that keeps them,** the windows whose group gained an id don't come back the first time: the main window, a document's own, Archival Neighbors, Related Documents, Cross-Volume Provenance, Project Home, a research note and the Research Guide. The other 21 of 29 did, in place. Where the main window was the only one left open, the app opens with none, as 1.1 does at every launch; one click on its Dock icon opens it. From then on all of them come back.
        - **On an iPad,** a window left open comes back once more as a main window, on Browse (the app's own saved windows from 1865's code, opened by the fixed app).
    - **For the TestFlight notes and *What's New*:** "On the Mac, windows come back where you left them, and on an iPad a window you left open comes back as itself. The first time you open this version, some may not come back, or may open at their usual size and place."
    - **The manuals.** Both said that windows come back with everything as it was. They now say which windows come back, where, and on what. The Mac's names the setting that decides it (System Settings ▸ Desktop & Dock ▸ **Close windows when quitting an application**), and the iPad's says that the app opens on the window that was in front, and that a link opens in a main window.
    - **A record that didn't hold:** #754's M-21 says a Mac relaunch reopens windows in place. The main window didn't, until this row.
    - **Checks,** 2026-12-13:
        - **The Mac check copy,** over 298 volumes, built from `7d4867b0`'s code before two comment lines in it were corrected, and walked by the same steps as 1865:
            - a second look-up, and a second volume's graph, with the first left open: one window, in front, on the second. A volume's graph left open stays that volume's when a document's **Graph** is pressed;
            - a collection file with a document open, with the main window alone, with no window, with the main window in the Dock, with Collections behind, and with the app not running: Collections in front, and nothing added but the one main window macOS makes where there was none. A file that can't be read adds none;
            - 29 windows of every kind left open over a quit: 28 came back, each in its place and on what it was opened for. Source Explorer's from the Window menu had shown the open document's note, and comes back on its collections. The one missing is Settings, which didn't come back in 1865 either;
            - 23 kinds, each left open alone over a quit: every one came back with what it had;
            - with macOS closing windows at a quit, the main window came back at 120, 90 at 1040 × 720, where it had been moved. Search and Source Explorer kept their places when they were closed and opened again, and after the quit;
            - the update, over the windows 1865 had left open: as above, with a document's own window walked by itself;
            - the Window menu and File ▸ New list what they list in 1865.
        - **The iPad,** an iPad Pro 13-inch (M5) simulator under iPadOS 27.2. `AuxWindowCloseTests` passed whole on the fixed app, its 14 cases in two runs, and so did five walks beside it:
            - a document's own window, left in front at a quit, comes back in front as itself (a kept test; it fails over the unchanged app);
            - Chronology, opened on January 1, 1962 with its 6 documents, comes back with both, left in front at the quit or left behind the main window and brought forward later. Before decision 874 it came back on *Choose a Date Range*, with no documents;
            - a link from another app with a document's own window in front opens in a main window: after a relaunch (kept), with no relaunch, and with no main window left, before a relaunch and after one, where iPadOS makes one. Over the app built just before the line, the kept test fails, with the document's window still in front;
            - a window asked for twice is one window, with the line in. A document's own window, and then its graph, each asked for again from the main window, came forward, and the app switcher held no more cards than before;
            - the suite's other twelve cases, most of which close a window with **Done**, as before.
        - **Suites:** 1,943 tests in 183 suites on an iPhone 17 simulator under iOS 27.0 (Xcode 27), every suite that reads a file this row changed or a window, passed with 6 known issues. Each new test was also run over the code it guards as it was: 10 of 85 tests in the five window suites fail over `914354a5`'s sources, 2 over the sources before decision 873, `WindowBootTests` over those before decision 874 (8 issues in 2 of the 5 tests it had then), and the link's check over `AppState.swift` before its line (that test alone, of `WindowTargetingTests`' 55; with the line all 55 pass). For the vectors' wait, every suite that reaches the loaders of the vectors, the map or the series maps passed at its commit, with the source scans: 819 tests in 75 suites, of which 803 passed and 16 were skipped, the same 16 as in the longer run, since each needs something this simulator lacks, such as the query encoder's model. Over the loader as it was, the new test fails: the first of four who ask at once finds the vectors, and the other three don't. `swift test` wasn't owed, since no shared code changed; the whole unit target and the Mac build are the landing set's.
        - **The landing set,** at `2e5c3c77`, this branch with L124's tested head (`8837e0de`) merged in, from 22:35 to 22:55 UTC on 2026-12-13: build-for-testing; the whole unit target on the iPhone 17 under iOS 27.0, 9,447 tests in 1,191 suites, none failed, with 6 known issues and 17 skipped, the same 17 as in L124's set; the Mac build; and hygiene's 6 checks. The builds warn of nothing but the two things `CLAUDE.md` names.
    - **Captures made stale,** the owner's to retake: the Mac's Source Explorer, whose title bar reads *FRUS Explorer* (`Docs/screenshots/macos/source-explorer.png`). The Mac manual, the Mac Quick Start, the website's Quick Start page (which loads it from `v2`) and the store's frame `source-explorer` use it, and the draft `Planning/marketing-drafts/04-editors-source-explorer-mac@0.5x.png` is made from it.
    - **For R14's device pass:** on an iPad, open Chronology from Analysis Tools on a range of days and leave its window open; restart the iPad; open the app. Chronology's window is still one of the app's, in front or in the app switcher, on the same days and with its documents listed. Then, with a document's own window in front, go to the Home Screen, find another document in Spotlight and tap it: it opens in a main window. Do the same with a `frusexplorer://` link in Notes, and with a collection file in Files. On the Mac, move the main window, quit and reopen: it is where it was left.
    - **Found and left** (offered, decision 183; the owner had two issues filed from these, answer 583):
        - every document's graph window is titled *Cross-References*, with no document named, so two open at once read alike in the Window menu (#2267);
        - a collection file that can't be read shows *Couldn’t Open Collection* twice, once on the main window with no reason given (#2268);
        - File ▸ New lists the app's window groups by their titles, *New New Project Window* and *New About FRUS Explorer Window* among them (#2267);
        - days picked in a Chronology window opened from a menu, and a scope or weights changed in Related Documents, aren't kept over a relaunch; the manuals say so now;
        - by reading only: downloads pause and resume with the network through the main window alone, which an iPad that comes back on another window hasn't drawn; and on the Mac a document handed over from another device, or opened from Spotlight, is taken by the main window alone;
        - by reading only: the semantic map's own loader (`BundledSemanticMap.prepare()`) still answers at once whoever asks while the map's two files are being read, about a millisecond in the simulator. Browse's Semantic Clusters asks again until the map is there. **Series Maps** asks once, so it would stay on *Loading the map…* if another view had begun that read in the millisecond before;
        - `AppState.sourceNoteFocusID` has had no writer since W-2b.
    - **Asked by the orchestrator, and settled by reading,** with nothing to do:
        - Project Home's finding beyond the reader's library isn't missed. It's asked for after the project's documents are ranked, and each ranking waits for the launch's work (decision 874). Left open alone, it named the same 5,364 documents before the quit and after it.
        - Indexing in the background can start the app with no window, and so without the observer that dates each change. It needs none: a summary it makes is dated when it's made, and nothing else it saves is a reader's change.
        - Which of two summaries is newer goes by when each was made. The date of change decides only where those are the same, as in two copies of one.
        - Two views that both wait for the vectors now both go on to read the map's two files, where the second used to go without. It's harmless: the second reading gives the same values and takes the first one's place, and nothing counts the readings or compares them. It can happen only when both asked before the vectors had loaded, so once in a launch at most, off the main thread.
    - **Owed after the merge:** nothing for the web edition, since no shared code changed; the memory hub's record.
    - **Merged** as #2270, `28f70bdc`, a squash onto `7b52db9d` (#2269, L124's) at 21:12:33 UTC on 2026-12-16, from its head `4a02f2b8`, whose tree, `083e82a7`, it keeps; it closed #2211, #2214, #2232 and #2234. A and B passed on the pull request (B in 52 min 43 s, at 01:04 UTC on 2026-12-14; the merge then waited for the week's usage to reset), and C is skipped on pull requests; the landing set ran at `2e5c3c77` (tree `bd9744ca`), after which only records changed, nine files under `Planning/` and `Docs/Website/`. On `v2`, #2263's push run 49175640096 passed all three checks (C in 1 h 20 min 4 s), and so did #2269's, 49182480559 (B in 48 min 25 s, C in 1 h 10 min 26 s); #2270's, 49906130482, had passed A, with B and C running, at 21:17 UTC. Recorded by L127, at its head.

**L126. An export says when it was made and what it covers** (#2212, #2213, #2216). Small to medium; shared code.
- **Asks the owner:** the sentence for a zoomed figure, which answer 550 put off to this version's copy.
- **Also meets:** the method appendix's CSV splits across a spreadsheet's columns as #2216's does, since its `#` lines hold unquoted commas (found in W2, never filed). It is the same fault in a second writer.
- **Shows:** a date read from a file exported after its chart was drawn, and the proofs under `Docs/EditableContent/Proofs/`, written again by `ExportProofTests`.
- **Record (2026-12-13, `claude/l126-export-statements`).** From `v2` at `914354a5` (#2262), in the worktree `quizzical-elbakyan-8ea54e`, on the owner's answers 567 (decision 888) and 571 (decision 889); answers 579, 580 and 582 kept every commit and choice put to them after it. Commits: `aec04fed` and `f88fe841`, the gaps shown first; `8a9b1807`, the time; `563f5b42`, the CSV; `beab466c`, the zoomed figure; `bac4e3ba`, the tests and the proofs' builders; `bed3e18f`, EditableContent and the manuals; `e8331658` and `9f7472bc`, the proofs; `21eba2ff`, the graph's frame line and the proofs' copy of the app; `fc9ca92d`, the proofs' word count; `95a65d68`, `60c25ede` and `5c88489d`, the proofs' key names; `06e68f93`, the file name's gap; `ce444b2a`, its mend; `ea787255`, the time tests made steady against another suite's change of time zone; `70c445e3`, the proofs' README; `da832ed0`, the proofs again; then three that can each be dropped, `c3974c09`, a scope's regions, `e716eec0`, the cross-references' sentence, and `73c09b98`, the semantic map's; then this record. Nothing is pushed.
    - **The time** (#2212): `SeriesExportBox` sets the statement's time as it makes the file, and *Archival Analytics* uses the box, whose two functions it had copied (decision 890). **There is no sixteenth chart.** The fifteen are eleven in *About the Series*' four dashboards and four in *Archival Analytics*. Every other export makes its statement when it is pressed.
    - **The CSV** (#2216): a method line is a row of two cells, and one function writes the charts' and the query log's (decision 891). Every number has one form in every region, not Keyness alone (decision 892).
    - **The zoomed figure** (#2213): a figure counts what it shows, and its plate and method say when it is a part (decisions 888 and 893).
    - **A file's name** (found here, decision 894): the day in it was the day in UTC. No other export has the fault: the two that write a day with no time, a Zotero item's access date and an untitled collection's name there, read it in the reader's zone.
    - **What an export says of a scope** (found here, decisions 895 to 897, which the owner kept in answers 579 and 580). A scope's mask counts its regions' documents by era, and the regions' CSV, VoiceOver's list and its opening line all read that count. Five exports had said that every count in them is inside the scope; each says what is true of it now. The *Timeline*'s figure and CSV keep those words, since they are true of both. The owner has the five texts as one question.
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
      - the map's method could never say that the entire map is in frame, since it tested for 32,768 grid units where the app frames the map at 30,000; mended (decision 893);
      - a small set's markers were explained on a figure that shows none of them; mended;
      - a proof named a string for a sentence that a longer string wrote: the zoomed figure's sentence opens as the whole figure's does, so its proof named both. Mended in the proofs' matcher, which takes 35 such names out of seven proofs, five of which this row's text doesn't touch. The screens' proofs had a rule of their own for it (Copy-6m); their 313 texts read the same by the shared one, so the copy is gone;
      - the map's method says its numbers can restore the view, and the app has no place to enter them (the orchestrator's); it goes to a Copy row (decision 889);
      - with a scope on, seven exports said that "every count in this export is taken inside the current scope", and it is true of the *Timeline*'s two alone; mended (decisions 896 and 897);
      - behind one of them, a fault in the numbers and not the words, in 1.0 and 1.1: a region's documents in the scope stood beside its eras' counts for the whole series. VoiceOver's list read the same pair, and named an era that most of a region's documents in the scope are not from for 244 of the 1,736 regions over the 107 subseries, and for 104 of the 704 over the 26 presidents' terms with documents on the map; mended (decision 895);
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
      - the code of the three commits on a scope, 07:23:42 to 07:26:42: the kit's whole suite, 3,848 tests in 474 suites, 2 issues, each a proof it wrote again, whose 54 tests then passed; and the Mac build, exit 0, with the two known warnings alone;
      - the same code, with the two proofs' new sections in the others' form, 07:45:45 to 07:56:05: both proofs written once more, after which the kit's suites for the proofs and the maps' statements passed, 200 tests in 19 suites; and 124 unit suites on the iPhone 17 under iOS 27.0, 1,233 tests, 1,232 passed and one skipped, the film's frames;
      - the app's own exports on the same code, 08:16:43 to 08:33:40: three UI tests that are not committed, all passed, for the 15 files above;
      - the proofs' scope of volumes put right, 09:15:14 to 09:16:23: both proofs written again, after which the same 200 tests in 19 suites passed.
    - **At the head (2026-12-16):** `v2` at `4289f5db` (#2278) merged in. Five files conflicted, and took `v2`'s entries first: the Amendment Log, the session log, the kit's runbook, EditableContent's README, whose sizes were measured again from the merged files, and `05-Analytics.md`, whose sixteen conflicts were line ranges in `SemanticMapSpikeView.swift`, which both sides had moved. Each of those sixteen now starts on its key's line. Against `v2` at `4289f5db` the row still adds 20 blocks and re-points 209 ranges. This row's decisions are 888 to 897, after L127's.
    - **The owner's answers 586 to 589** are decisions 885 to 887, put in by the orchestrator's script. They change *In brief*, *The owner's word since this plan was written*, §1's table, *Where rows meet*, the briefs of L134, L135, L137 and L142, §5's table and §6, and add the briefs of L145, L146 and L147.
    - **The landing set,** at `ac96664a` (tree `e367e2c2`), this branch with `v2` at `4289f5db` (#2278) merged in, from 22:39 to 23:01 UTC on 2026-12-16, under Xcode 27.3 on macOS 27.3: the kit's build; `swift test`, 5,998 tests in 715 suites, all passed, with no proof written again; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones, and there the unit target, 9,477 tests in 1,195 suites: 9,460 passed and 17 skipped, none failed and none run again; the Mac build, with the two known warnings alone; and `Scripts/check_repo_hygiene.py`, seven of seven, the corpus watch's 4,047 checks among them. Only records changed after it.
    - **Owed after the merge:** the web edition's note, on this row's pull request.
    - **Merged** as #2280, `7ac3a9d4`, a squash onto `4289f5db` (#2278, L127's) at 23:49:58 UTC on 2026-12-16, from its head `68770a43`, whose tree, `0c6abee4`, it keeps; it closed #2212, #2213 and #2216. A and B passed on the pull request (B in 44 min 41 s), and C is skipped on pull requests; the landing set ran at `ac96664a` (tree `e367e2c2`), after which only records changed: the plan and the session log. The web edition's note was posted at 23:50 UTC. On `v2`, #2278's push run 49921069212 passed all three checks at 23:55:57 UTC (B in 53 min 32 s, C in 1 h 22 min 10 s), C with one rerun: its first run failed one of 9,446 tests, `InAppBrowserCoordinatorTests/webKitAsksTheCoordinator()`, which timed out waiting for the opening page, a failure of the runner's that C runs again once. #2280's, 49935424410, had passed A, with B and C running, at 00:03 UTC on 2026-12-17. Recorded by L128, at its head.

**L127. The watch on the Office's corpus.** Small to medium; no app code. §2 says what it must report.
- **A classifier,** `tools/corpus-watch/`, standard-library Python: given two commits of the corpus, it lists each volume that changed and how, by §2's table.
- **The Office's files say a good deal themselves.** Every volume's header gives its status, and all but one its date. In the three volumes published in part it gives each chapter's as well, and a chapter still to come is in the file by name, as a `chapter-pending` division. So the report can name the chapter and its date, and not only say that a file grew.
- **Shown first on history with a known answer:** the eight volumes published since August 2024, the 47 documents restored on 2026-10-09, and the corrections of September to December 2026.
- **Then it is set up on GitHub** (decision 853). The web edition's repository has watched `v2` this way since its S12a, with one standing issue that each run updates, so that workflow is the model. The text it would post is shown to the owner before it is turned on, and its first run is made by hand, to see that the notice reaches them.
    - GitHub starts a scheduled run late: half of that watch's 50 runs since 23 October began more than nine hours after the time set for them. But no two were more than 31 and a half hours apart, which is soon enough here.
    - It turns a schedule off after 60 days without activity in the repository.
- **Record (2026-12-13, `claude/l127-corpus-watch`).** From `v2` at `914354a5` (#2262), in the worktree `agitated-wing-4b583f`. Commits: `095c91bb`, the classifier; `8b6deb2e`, the workflow, its daily reading and the text it would post; `6c3aea75`, its checks, each broken on purpose and mended; `27baf3c7` and `4420c4f9`, what running the workflow's steps and reading its texts showed; `7e5a7e70`, this record; `f2211a84`, what counts as news; `8a50a88d`, this record again; `24adf442`, three sentences put right, for the owner's second text; `9f66cbf0`, this record again; `3f01fc99`, the owner's second answer; `1d6809c4`, which merges `v2` at `28f70bdc` (#2270); then the decisions' numbers, #2270's record and the landing set's. No app code, no shared code and no bundled file changed.
    - **The classifier** (`tools/corpus-watch/`, described in its README) reads two commits with git and says, for each volume, what changed, what it means for a reader of the app, and what the app owes. It names the chapter, the documents' numbers and dates, and what is still to come. It gives the day the file landed and the Office's own date. A document that moved is told from a new one by its words.
    - **Shown on the known answers:** the eight volumes published since August 2024, each on the day it came to stay; the 47 documents of 2026-10-09 (`frus1952-54v09p1`, `d900` to `d946`); the corrections of September to December 2026, read against the files by hand; `frus1981-88v38` taken out and back; and, from before, 804 documents renumbered in `frus1865p4` (2017-07-21). December's change to `frus1917-72PubDip` is called one the app may misread, as it did (513).
    - **How often it would have written to the owner:** taken through the Office's 59 changes from July 2024 to December 4, 2026, an evening at a time, it comments on 13 of the 40 days when a volume changed. Nine were for new volumes, one for a volume taken out, and one for the 47 documents. The other two were for markup new to the corpus, which two of the new volumes brought as well.
    - **The workflow** (`.github/workflows/corpus-watch.yml`) runs daily at 22:43 UTC, 5:43 PM in Washington in winter, and by hand. A pull request that changes the watch runs it too, as a dry run that posts nothing.
    - **What it says of the Office's open pull requests,** read on 2026-12-13: `HistoryAtState/frus#437` is new markup or spacing alone, in 61 documents; `HistoryAtState/frus#438` is new text in three documents, and `HistoryAtState/frus#467` in one; `HistoryAtState/frus#479` is the 16 dates R10d found. The other three are drafts or untouched for a year, and aren't read.
    - **The text** it posts was for the owner's word first, as question 573: the issue as it would read that evening, and a comment from a real day for each kind of news. They said yes (decision 883).
    - **What counts as news was mended after that,** when the row read its own code again.
        - **A comment was missing.** Documents the Office adds, and then takes out whole, leave the file as the app has it. So the watch saw nothing to tell, and the release its first comment started would have gone on. Undoing a commit does just this.
        - **A comment was wrong.** A volume the app has, taken out and put back with a correction, was called one the app doesn't have, and started a release.
        - **Every case is checked now:** each three versions of a volume, the one the app has, the one last read and today's, out of eleven states. That makes 1,140 evenings, and what each should say is worked out by the check itself. The code before came out wrong on 386 of them. The Office's history since July 2024 holds none of those.
        - **Every sentence the owner read is the same,** byte for byte, when the tool writes it again from the Office's files.
        - **What they hadn't read** went to them in a second text: the comment for documents taken out again, and the lines for cases that no day in their examples brought up. They said yes to it as it stands (decision 884). The new comment says, for a reader of the app: "nothing changes, unless their copy of the volume has these documents. *Check for Corrections* then offers them the new file. After an update the app keeps what they wrote on a document that went, and *After an Update* counts those documents." For the app: "any release that was waiting only for these documents stops until they are back."
    - **Checks:**
        - `tools/corpus-watch/selftest.py`: 4,047 checks, with no corpus and no network; with the Office's history, 6,390, in two or three minutes beside other rows' builds. It is now the seventh check of `Scripts/check_repo_hygiene.py`, so CI's job A runs it.
        - Each of 153 rules of the tool broken in a copy, one at a time: the selftest noticed every one.
        - The workflow's own commands, taken from its file and run on this Mac: the reading job in under a minute, most of it the pull requests; and the posting job against a stand-in for GitHub, over three real evenings. A request that failed at the title, at the description or at the assignee ended the run with an error, and no news was lost or told twice.
        - Python 3.9 alone, the only one on this Mac.
        - **The landing set,** at `4cbe0b32` (tree `461ec055`), this branch with `v2` at `28f70bdc` (#2270) merged in, from 21:19 to 21:29 UTC on 2026-12-16, under Xcode 27.3 on macOS 27.3: `Scripts/check_repo_hygiene.py`, seven of seven; the selftest, 4,047 checks with warnings as errors, and 6,390 over the Office's history, the clone unmoved; build-for-testing from empty on the iPhone 17 under iOS 27.0, with no warning but the two known ones; and there `CodingStandardsAuditTests`, `FRUSCoreKitBoundaryTests` and `SharedKitsBoundaryTests`, 91 tests in 3 suites, all passed. No package input and no app code changed, so no `swift test`, no unit target and no Mac build. Only records changed after it.
    - **Not seen yet:** a run on GitHub, whose Python is 3.12. The pull request starts the first, which posts nothing.
    - **Owed:** the first run by hand, once this has landed, and the owner's word that its email came. Until then the orchestrator goes on reading `master` (§2). The comments point at the release runbook's paths A and B, the names L128 gives them.
    - **Merged** as #2278, `4289f5db`, a squash onto `28f70bdc` (#2270, L125's) at 22:28:40 UTC on 2026-12-16, from its head `9cc9e7e5`, whose tree, `50e025c2`, it keeps; it closed no issue. A and B passed on the pull request (B in 56 min 9 s), and C is skipped on pull requests; the watch's own dry run, *Read the corpus* (run 49909799250), passed in 1 min 2 s, and *Keep the issue* is skipped on pull requests. The landing set ran at `4cbe0b32` (tree `461ec055`), after which only records changed: the plan and the session log. On `v2`, #2270's push run 49906130482 passed all three checks with no rerun, at 22:23:21 UTC (B in 45 min 27 s, C in 1 h 10 min 37 s, all 9,446 tests in 1,191 suites); #2278's, 49921069212, was queued at 22:28:43 UTC. Recorded by L126, at its head.

**L128. The Office's release, rehearsed** (#2256). Medium; documents, one Python tool, and about two hours of the lock.
- **The runbook brought to today.** `New-Volume-Release-Plan.md` was last rehearsed on 2026-11-26, at index version 76 (L28). Since then the index is at 78, and the series maps joined the chain (its step 12a). Its §3 also gives the person roll-up's version as 10, where it is 15. Its D-c0 says five volumes' vectors lag the corpus, and none has since the store was made again on 2026-10-15. Its D-c3 says an earlier version scores a volume whose shard it refuses "from the bundled tier alone", but the code drops that volume from search by meaning and from Related Documents' semantic axis (*dropped, not scored*, in `SemanticQuerySearcher` and `SemanticSimilarityGenerator`). Several line numbers have moved.
- **A path of its own for documents added to a published volume.** The runbook treats them as a correction. §3 here says what differs.
- **#2256 first,** since the rehearsal runs the tool it mends.
- **A dry run with a known answer.** It treats `frus1981-88v16` as though its Venezuela chapter (26 documents) had just been added, and follows the path from the watch's report to the packed files. The corpus at the end is the one the app ships, so every file should match the bundled one byte for byte. Only that volume's vectors can differ, by a few sign bits.
- **Everything goes to scratch folders.** It commits the runbook, its records and #2256. It spends no National Archives quota and pushes nothing.
- **Offers the owner one small change to the app:** that it ask for its shards by commit, as the web edition does, and not from `main` (`SemanticShardFetcher.defaultBaseURL`). Each version would then go on finding the shards it shipped with, as B4 arranged for each generation, and path A's release would need no order on the day (§3).

**L128's record, 2026-12-13.** Built on `claude/l128-office-release` from `914354a5`.

- **#2256.** One document moves: `frus1981-88v13` d322 is dated to June 4, 1982, and no longer to a span. 303,031 documents are placed on their day, and 11,165 counted as a span.
    - **A control first:** the unmended tool over `216cdb764`, the corpus the files came from, wrote 15 of 15 files byte for byte. The mend then moved that one row, and three places in the graph by one step of its grid.
    - **Read against the app's own index:** a full index at version 78 and the tool give the same two days for all 314,616 documents.
    - **The bundled files** were made from `e971439bc`, the Office's newest commit that day. `series-links.bin` came out the same file.
- **The runbook,** each claim read against the code. Stale were the versions of the index and of the person roll-up, D-c0, D-c3, the watch's command, the relayout's cost, steps 10 and 12a, and about twenty line numbers, which are now names. §10b is the path for documents added to a published volume, and §10d prints the four scripts it uses.
- **The rehearsal** (its §10c). `frus1981-88v16`'s Venezuela chapter, 26 documents, was taken out of a copy of the corpus and put back, and path A followed from the watch's report to the packed files.
    - **What the app ships came out again,** byte for byte, in every file but three kinds: the five archival files below, where the difference is the code's; the volume's own vectors (6 of the 45,472 bytes of its shard, one bit in the bundled file, and the day and the checksum that go with them); and the map, with the six pictures colored by it.
    - **The map is the exception the brief didn't expect.** Two vectors that moved by 0.00003 drew every document in another place, in 131 regions and not 140. So any release that embeds a volume brings new region names to read and new pictures, as R15's table already has it.
    - **The time:** one pass of path A's runs is an hour and five minutes of this Mac, 21 minutes of it the cloud vectors, and the control and two passes of the tests bring that to about two hours and a half. "About a day and a half" for R15 holds, and the reading sets it: what moved, the map's names, the tests, the texts and the pictures.
- **The app asks for its search-by-meaning files by commit** (decision 903, the owner's answer 570, given while the rehearsal ran). `SemanticShardFetcher.defaultBaseURL` names `9be645e9c0d6c5beb6aef998416fd3304de52761`: the same 553 files, so nothing looks different today.
    - **For R15:** the changed file goes up under a tag before the landing set, since `SemanticShardFetcherTests` fails until `Scripts/check_semantic_shards.py` has read every file at the new commit. Staging it, the push and the check are the runbook's step 13.
- **Five archival files are older than the app's index** (decision 904, the owner's answer 572; decision 906 and answer 581 for the fifth). The rehearsal's control run found them, and R14's row has the step.
- **The tools that make them now read a class by the volume's year** (decision 905, in a commit of its own, which the owner kept: answer 581). The usage file made with it agrees with the app's index in all 24,149 of its counts.
- **Three more bundled files were settled by reading,** and owe nothing today: `lot-claimants-index.json`, `series-facts-index.json` and `person-authority-index.json` (the runbook's §3).
- **Found, and offered to the owner:**
    - A document added to a volume can be opened from Series Maps while the copy on the device is the old one, and the reader then says it wasn't found in the volume. It is in L133's brief (the orchestrator, 03:03 UTC).
    - The tool that makes the vectors skips its safety check when it's told to embed one volume alone, and its README's Phases 3 and 4 still give the model before EmbeddingGemma 2. The runbook steers around both.
    - The chronology's model plate in `.claude/rules/copy.md`, which gave 303,030 where the proof prints 303,031. The owner had it changed (decision 902, answer 584).
    - About the Series counts 696 of the Office's notices for unreleased documents as source notes, 8% of its *Other / Unclassified*. The owner wants them left out (answer 581), by one rule in the tool: R14's first commit, or R15's if the Office publishes first.
- **Two pictures in the manuals print the old count,** `ipad/series-chronology` and `macos/series-chronology`: *11,166 dated only to a span* in the header. Neither is in the store or on the website. The next relayout moves both.
- **Checks:** the package's suites (5,966 tests in 711) ran whole over this row's code twice on December 13, with the five archival files in place and then with everything the rehearsal made. Only what those files move failed, besides #2193's locale test in the first run. The year's three tests fail without the change and pass with it. All 553 search-by-meaning files answer at the commit's address with their listed lengths. Hygiene passes. The landing set runs at this record's merge of `v2`, and the pull request gives its counts.
- **At the head (2026-12-16 and 17):** `v2` at `7ac3a9d4` (#2280) merged in, with R13's, L124's, L125's, L127's and L126's pull requests. Three files conflicted, and took `v2`'s entries first: the Amendment Log, the session log and this plan. All 510 ranged blocks of EditableContent hold their keys in the merged files, so none moved. `ExportProofTests` wrote one proof again, `series-cross-references.md`, where a section L126 added gives the series maps' files the date of this row's (December 13); the semantic map's and the chronology's proofs came out as merged. The decisions are 898 to 906, after L126's. The owner's answers 581, 582 and 584 are in them: nothing of the row's is provisional, and `.claude/rules/copy.md` says 303,031. The plan also has #2280's Merged line, with `v2`'s CI at `4289f5db`.
- **The landing set,** at `12815c1b` (tree `b195fb54`), this branch with `v2` at `7ac3a9d4` (#2280) merged in, from 00:04 to 00:25 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build; `swift test`, 6,001 tests in 715 suites, all passed, with no proof written again; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones, and there the unit target, 9,479 tests in 1,195 suites: 9,462 passed and 17 skipped, none failed and none run again; the Mac build, with the two known warnings alone; the shard check's own rules (`Scripts/check_semantic_shards.py --self-test`); and `Scripts/check_repo_hygiene.py`, seven of seven, the corpus watch's 4,047 checks among them. Only records changed after it.
- **Owed after the merge:** the web edition's note, on this row's pull request.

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

**L133's record, 2026-12-17.** Built on `claude/l133-whats-new` from `d6d1ae73`.

- **The gap seen first** (decision 183), on the iPhone 17 under iOS 27.0, with the app built at `d6d1ae73` and copies of v16 made from the Office's own files. The pictures are kept for the owner in `~/Library/Caches/FRUS-Explorer/l133/shots/`, named `before-…`.
    - Argentina's document 1, in the copy every reader who has downloaded v16 since September 2026 holds: "Document 1", then the Office's notice that the document will be published once its chapter is cleared. After 1.1.1 ships the chapter, that notice would stand under a link to the published document.
    - Venezuela's document 460, in the Office's file of February 2026, which held the chapter's heading alone: *Failed to Load*, "Document 'd460' was not found in the volume." Document 999, which no copy has, said the same.
- **After,** on the iPhone 17 and the iPad mini (A17 Pro) under iOS 27.0, with every download held by the seam and the pictures named `after-…`:
    - **The notice,** below *Continue reading*, and, for the owner's question 620, above it by a launch argument that came out with the answer. With a copy older than the catalogue's file it offered *Update*. Once the copy was the catalogue's file it said "Your copy already has the chapter" and offered *View Volume*, the moment the file changed.
    - **Dismissed** with its ✕ on the iPad and by a swipe on the iPhone, it stayed gone after a relaunch, and the next note took its place. On the iPad in landscape, *View Volume* opened vol. XIII's page beside the list, and the notice went.
    - **The Person filter's note** (answers 613 and 617), at `1c6d0db5`. With the bundled file alone, it stood by itself at the top of Browse on the iPhone, and *Open Search* opened the Search tab. Back on Browse it was gone, and it stayed gone after a relaunch. With the Office's note of vol. XVI's Argentina chapter listed after it in a test file, the Office's came first on both devices, and its ✕ brought up the Person filter's under the same title. On the iPhone, a relaunch kept the Office's dismissed and the Person filter's up. On the iPad, *Open Search* opened the Search tab, and neither note came back after a relaunch.
    - **The reader:** *Not in Your Copy* for document 460 in both copies, with *Update Volume*, then "Updating the volume…" while the held transfer waited. With the update's file put in place by hand and the transfer cancelled, the same reader opened document 460 by itself. Document 999 read *Document Not Found*.
- **On the Mac,** in check copies of this branch built on this Mac, with the same copy of v16, run from inside the copy by L124's driver while the app was in the background. The pictures and logs are in `shots/mac/` beside the others:
    - At `9efdca2d`, with two test notes: the notice, at first launch, under the main window's *Search* and *Browse the Corpus*, then below and above *Continue reading*. Its ✕ brought up the second note, and that note's *View Volume* brought the Corpus Browser forward at vol. XIII, on its *Volume Not Downloaded* page.
    - The reader, in a document window of its own: document 460 read *Not in Your Copy*, with *Update Volume*, and document 999 *Document Not Found*. Both left the window's status bar halfway up the window. Framed as the reader's page is (`0622c5c4`), the rebuilt copy drew both at the window's full height.
    - **Before 621's fix,** in the copy at `0622c5c4`, three more states left the status bar halfway up a document window. *Volume Not Downloaded* came up for vol. XIII's document 1. *Could not load document* came up for document 400 of a copy of v16 cut short before document 399, with "XML parsing error: The operation couldn’t be completed. (NSXMLParserErrorDomain error 5.)". And the spinner came up for document 459 of a copy with ten million empty elements before it, so that its parse took seconds; it sat 57% of the way down the window, with the bar across it.
    - **After it,** in the copy at `e1ef3c66`, whose code is `1c6d0db5`'s, with copies of v16 made as before: *Volume Not Downloaded*, *Could not load document*, the spinner and *Not in Your Copy* each filled its window, with the status bar at the window's foot. The spinner stood 54% of the way down the window, clear of the bar. In the main window, three test notes came one at a time below *Continue reading*, each after the one before it was dismissed with its ✕: the Venezuela chapter of vol. XVI, with *Update*; vol. XIII, with *View Volume*; and the Person filter's, with *Open Search*. *Open Search* brought the Search window forward, and left the main window with no note. After a relaunch, none came back.
    - The copy's settings went back as they were after each walk, 187 keys with none added or lost, and both index stamps at 78.
- **Checks during development,** under Xcode 27.3 on macOS 27.3, each one `Scripts/heavy.sh` call:
    - At `df2bec9d`, build-for-testing failed on one access level, a public property whose type was internal, and `32597851` made it internal.
    - At `32597851`: build-for-testing on the iPhone 17 under iOS 27.0, with the two known warnings alone, and every suite that reads a file the row changed, 713 tests in 83 suites. 710 passed and 3 failed, all three reading source. The count scan took the chapters' titles before *chapters* for a count. Four EditableContent ranges had moved by a line. And `MacChromeHonestyTests` pinned the Mac placeholder's call with three closures.
    - At `fea4a4da`, after the fixes: those 4 suites, 126 tests, passed.
    - At `1c6d0db5`, after the owner's six answers, with nothing uncommitted: build-for-testing, with the two known warnings alone; the 28 suites that read a file the row changed, 417 tests, passed, none skipped; and the Mac build, with the same two warnings alone.
- **Merged in before the landing set (2026-12-17):** L130's tested commit `ec62f066` (tree `0e98d27b`), which holds `v2` at `4bc5432f` (#2288, L145's squash) and L149's tested `7587883c`, as `2573beee`, at the orchestrator's word. The records conflicted and took the other rows' entries first, in landing order. No range needed re-pointing: a script that mirrors `EditableContentKeyTests` found all 2,093 ranged blocks holding their keys on the merge. EditableContent's `README.md` and the headers of `07-Search-and-Browse.md` and `09-Settings-and-App.md` now count the merged files: 630 blocks in 07, with L129's three, and 354 in 09, with L136's one, which L130's entry saw. The table rounds a file's size to the nearest KB, so 09 is 161 KB.
- **Pins taken again,** each with its reason beside it: `MacChromeHonestyTests`' call, which hands the placeholder a fourth closure, the notice's *View Volume*; and the count scan's list of literals whose interpolation is no count, one more (its ceiling 4 to 5), since "the \(names) chapters" names the chapters.
- **Where the row left its brief:** the copy on the device is known by its file's size (decision 961), not by the index's record, and the notice is a row of its own (`WhatsNewRow`) below `ResumeReadingRow`. A feature's "way to it" is the note's own button, *Open Search* for the Person filter (decision 974).
- **The landing set,** at `d16ac4b6` (tree `8e8be896`), this branch with L130's tested commit `ec62f066` merged in, in one `Scripts/heavy.sh` call from 15:46 to 16:09 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; there the unit target, 9,600 tests in 1,213 suites: 9,583 passed and 17 skipped, none failed and none run again, 25 tests and 1 suite more than L130's set, 9,575 in 1,212, exactly the 25 tests and the suite this row adds; the Mac build, with the two known warnings alone; and hygiene, seven of seven. The diff names no package input, so no `swift test`. Only records changed after it.
- **At the head (2026-12-17):** `v2` at `2a588a82` (#2290, L130's squash) merged in as `0232947d`. `v2` differed from L130's tested commit, which the landing set held, in the plan and the session log alone, so outside `Planning/` the tree is the landing set's. Those two files were merged over that commit, which keeps the head records of L149 and L130 whole and this row's after them. The decisions are numbered 961 to 978. #2290's Merged line is in L130's record.
- **Owed after the merge:** the memory hub's record. No shared code changed, so no web edition note is owed. The iPhone and iPad Quick Start's paste for the website, `quick-start-ios.txt`, goes up when 1.1.1 is on sale, with the release's other pastes, once the owner approves its text.
- **Merged** as #2291, `ed332f08`, a squash onto `2a588a82` (#2290, L130's) at 18:33:06 UTC on 2026-12-17, from its head `f3045f31`, whose tree, `151729d6c`, it keeps; auto-merge was off, and it closed no issue. Recorded by L148, at its head.

### Wave 2

**L129. Search says what it looked for, and where** (#2223, #2226, #2227). Small to medium.
- All three are the empty state's. iPhone and iPad share one view model and the Mac has its own, so each fix is checked on both.
- **Asks the owner:** the sentence for a search that a filter or a working corpus narrowed.
- **Also meets:** a number typed with a mark (`1945.`) searches nothing, and nothing says so (the 2026-11-25 plan's §5, *Smaller app items*).
- The manuals' §7.2 describes the old message.
- **Record (2026-12-17, `claude/l129-search-empty`).** From `v2` at `fafe77b3`, in the worktree `mystifying-rosalind-e483ad`. Commits: `3920f7c5`, the change, its tests and its texts; and this record.
  - **The defects, shown first** (decision 183):
    - **#2226,** by a failing test: `SearchRefusalMessageTests` on 1.1's code, 9 tests, of which one failed for all five queries of exclusions alone, each showing 1.0's sentence. The owner's sentence for the case (decision 753) was reachable only through the zero-result decomposition, which a refused query never reaches.
    - **#2223,** in 1.1's code and on a clone of R12's index (553 volumes, version 78): `QueryInspectorView` drew decision 754's line with no condition. *zog* finds 50 documents in 13 volumes, none in the 27 volumes of 1961 to 1963, and none of the 900 in the working corpus “Berlin, the blockade, etc.”; under either limit the line said "the 553 volumes on this device".
    - **#2227,** in 1.1's code: the Mac's count showed only with words in the field (`!searchVM.queryText.isEmpty || pinnedBase != nil`), and its zero-result state only for submitted words.
    - **The also-meets,** by a probe of the parser on 1.1's code: `1945.`, `1945,`, `(1945.)` and `=1945.` parsed to nothing, and `Berlin 1945.` to `"berlin"` alone.
  - **The change** (decisions 926 to 929):
    - **The kit:** `ZeroResultScope` and `ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:)`, with three keys; `ZeroResultCopy.exclusionsOnly`, the owner's sentence as a value of its own; `QueryInspector.refusesExclusionsAlone(_:)`.
    - **The app:** `SearchQueryRefusal.exclusionsOnly`; both hosts pass the zero-result view the scope of `submittedSearchParameters` and `workingCorpusNameAlone`; `MacSearchViewModel.hasSearched`, which the Mac's count and zero-result state read.
    - **The parser** (FTS5Store, 6.10): a word with a number in it and no letter is quoted as the tokenizer reads it.
    - **No index version and no new stored property.** The search's statements are the same; a query with a number typed with a mark binds an expression that holds the number.
  - **Files:**
    - the kit: `Search/SearchScreenCopy.swift` and `Search/QueryInspection.swift`; FTS5Store's `FTS5InlineQueryParser.swift`;
    - the app: `Search/SearchModels.swift`, `QueryInspectorView.swift`, `SearchView.swift` and `SearchViewModel.swift`; `App/MacSearchViewModel.swift` and `SearchSheet.swift`;
    - the tests: `QueryInspectionTests` (the classifier, the scope's census and cases, the sentences with real values, an iOS run and the hosts' source), `SearchRefusalMessageTests` (the refusals on iOS, and the Mac's count and zero-result state, read in its source), `SearchQueryRefusalTests` (in `SearchTipsTests.swift`), and `ScreenProofTests`; `FTS5InlineQueryParserTests` (a number with a mark, as typed and against a corpus); re-taken with their reasons: `MacSearchWithinResultsWiringTests`' sort bar, `SearchResultRouteTests`' #1648 check, which reads `hasSearched` among a run's writes, #1760's pin in `FTS5InlineQueryParserTests`, which said a number with a mark runs nothing, and #1298's there, which said `12″` sanitises to nothing; and the proofs' matcher (`ExportProofSupport.swift`, 1.3), which now finds a key whose value holds a closing quotation mark and a period after it, as `insideQuotes` sets them.
  - **EditableContent:** three blocks in `07-Search-and-Browse.md`, with a note on what each covers; two notes changed; 21 ranges re-pointed in the same file; `README.md`'s row; and the screen proof `Proofs/Screens/search.md`, written again by its suite.
  - **The manuals:** both, §7.1's last line and §7.2's refusal; the Mac's §7.1 count.
  - **Captures it makes stale:** none. The zero-result frames (`ipad/semantic-offer`, `ipad/semantic-zero-result-matches` and `macos/search-zero-result-meaning`) show a search of everything, whose last line is unchanged, and no capture shows a refusal, a narrowed search that found nothing, or the Mac's *Find all mentions*.
  - **Asked of the owner:** the three sentences, read in place (`L129-narrowed-sentence.md`, sent 2026-12-17 and queued for the owner as question 599). The owner kept them as built: answer 599, at 02:58:05 UTC on 2026-12-17, "Name what it searched". Then whether a number typed with a mark searches what's typed or a mark at a number's end alone (question 606, asked at 04:21 UTC): the owner kept it as built, answer 606, at 04:30:11 UTC on 2026-12-17, "Search what's typed".
  - **Found, and offered to the owner** as questions 608 and 609. Neither is taken in L129:
    - About a dozen strings close a quoted name with the period or comma outside the closing mark, where decision 622 sets it inside. Answer 608, at 04:32:38 UTC on 2026-12-17, "Copy work after 1.1.1", puts them with the copy work after 1.1.1 (decision 930), and §6 lists them by line.
    - 1.0's refusal sentence, which the other refusals keep, still gives "it only excludes words" as its example, a case that now has its own sentence. Answer 609, at 04:33:23 UTC on 2026-12-17, "Copy work after 1.1.1", puts it with the copy work after 1.1.1 too (decision 931), and §6 quotes it.
  - **Checks:**
    - **In development:** `swift build --target FRUSCoreKit` clean, and the whole `swift test` at `3920f7c5`, 6,007 tests in 715 suites in all 40 test runs, passed, with no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; and there the 19 suites the row touches, 374 tests, all passed. Round two's `FTS5StoreTests` failed #1298's pin, which said `12″` sanitises to nothing; it was re-taken with its reason.
    - **In the Mac check copy,** on a clone of R12's index (553 volumes, version 78), before on L131's build of `fafe77b3` and after on `3920f7c5`. `-Berlin` went from 1.0's sentence to the owner's, under *Search Error*. *zog* limited to a person (Konrad Adenauer) went from "none in what you’ve indexed: the 553 volumes on this device." to "none in what you searched: the documents that pass all of your filters." The person alone, with no words, went from no count over 102 pages to "1–20 of 2,022 results", and John F. Kennedy's *Find all mentions* from no count over 208 pages to "1–20 of 4,147 results". Emptying the field after *zog* left "Page 1 of 3" with no count, and now keeps "1–20 of 50 results". Not walked: a search limited to volumes or to a working corpus, since the filter popover's rows for them would not open from inside a copy running in the background, and Erase Everything, which would empty the clone; those rest on the kit's rule, the source pins and the Mac build. The copy went back at 04:15:12 UTC with both date stamps at 78 and every other preference as found. An earlier hand-back, at 03:42:11 UTC, had put the stamps back at 77, as found (the orchestrator's rule of 03:46 UTC is to hand them back at 78).
  - **TestFlight:** Search's empty state says what it looked in: the volumes, the working corpus or the filters a search was limited to, and a search of excluded words alone asks for a word to search for; on the Mac, a search with no words shows its count; and a number typed with a period or a comma after it is searched, where it was left out.
  - **Merged in before the landing set (2026-12-17):** `v2` at `0ef3cb79` (#2282, L135's) as `61ccab41`, then, at the orchestrator's word, L134's tested commit `7e5f385b` (tree `aa64cfc7`), which lands first, as `ee0804e7`. Each time the records conflicted and took the other row's entries first: the Amendment Log, the session log and this plan, and with L134's, EditableContent's `README.md`, whose rows state the merged files (`07-Search-and-Browse.md` at 262 KB and 614 blocks, `08-Reading-Research-Collections.md` at 426 KB and 777). `ExportProofTests.swift` and both manuals merged on their own and keep both rows' parts. L134 takes decisions 916 to 925, so this row's became 926 to 929. No ranged block is stale in the merged files, and neither proof the two rows changed (`Screens/first-run.md`, `collection-blocks.md`) holds a closing quotation mark beside a period or comma, the only text this row's matcher reads otherwise.
  - **The landing set,** at `ee0804e7` (tree `bf902eaf`), from 04:25 to 04:46 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build; `swift test`, 6,020 tests in 717 suites in all 40 test runs, all passed, with no proof written again; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; there the unit target, 9,515 tests in 1,201 suites: 9,498 passed and 17 skipped, none failed and none run again; the Mac build, with the two known warnings alone; and hygiene, seven of seven. Only records changed after it: these two bullets, the owner's answers 606, 608 and 609 (decisions 929 to 931, the findings above and §6's copy line), and the session log.
  - **At the head (2026-12-17):** `v2` at `d6d1ae73` (#2283, L134's squash) merged in as `b074d63d`. Its tree is L134's head's, which differs from L134's tested commit, merged here before the landing set, only in the plan and the session log. So the four records files that conflicted took this row's side and gained only L134's later lines, and the code is the tested tree's: EditableContent and every file outside `Planning/` are as at `ee0804e7`. #2283's Merged line is in L134's record.
  - **Owed after the merge:** the web edition's note, on this row's pull request, and the memory hub's record.
  - **Merged** as #2284, `9d23b6a7`, a squash onto `d6d1ae73` (#2283, L134's) at 05:56:34 UTC on 2026-12-17, from its head `31aede40`, whose tree, `a5e8a3a3`, it keeps; auto-merge was off, and it closed #2223, #2226 and #2227. Recorded by L131, at its head.

**L130. Collocates, Facets and the Concordance** (#2218, #2224, #2225). Medium; shared code.
- #2225's cause isn't known. It is seen first, by resizing the Search window in the check copy.
- **Asks the owner:** where Collocates' definition of *unpriced* goes, of #2218's three ways.
- **Also meets:** Facets is disabled in Meaning mode on iPhone and iPad, where the Mac offers it (the 2026-09-27 audit, never filed).
- **Record (2026-12-17, `claude/l130-collocates`).** From `v2` at `9d23b6a7`, in the worktree `elegant-morse-e918c6`. Commits: `6110c037`, #2224 and #2225 with their tests, both manuals and EditableContent; `49efb883`, #2218 with its tests, both manuals, EditableContent and Search's proof; and the records.
  - **The defects, shown first** (decision 183):
    - **#2224,** by a failing test and in the Mac check copy. `ResultSetFacetsTests.provenanceRowsAreNamedCategories` failed on 1.1's kit: its rows were the stored forms. In the check copy, on a library of 298 volumes, *berlin*'s Archival provenance rows read `decimal` 5,037, `structured` 1,058, `lot_file` 341, `subject_numeric` 162, `unrecognized` 115, `named_series` 100, `cfpf` 74, `published` 58 and `foreign` 4. Its Volumes rows were ids (`frus1961-63v14`, `frus1939v01`, …), 273 volumes over 11 pages. Years' and Volumes' rows stood 44 points tall and 48 apart, where Archival provenance's stood 17 apart.
    - **#2225,** in the Mac check copy, on 1.1's code: through 20 drags and moves of the window, from 960 to 1,330 points, the label broke after *Align* in each of the 12 pictures taken after them, since the picker's 380-point cap left it 34 points, and none shows the owner's cut row. Narrowing the window across 1,004 points in a live resize stopped the app three times in three (answer 619).
    - **#2218,** in the check copy and by Core Text: over *missile* at ±10 words, the note runs seven lines on an iPhone 17 at the default text size, with the iPhone's words for a search that loaded 1,000 results, and the cut at four falls in its second sentence, at "…in 1,000 documents that had indexed tex…", as in the owner's screenshot. Of the 2,107 words Collocates lists in the Mac check copy, 201 are unpriced: under *Evidence* the first is the 81st, *komar*, and under *Concentration* they're the last 201. `CollocationNoteWiringTests`' three tests failed on 1.1's `CollocationView.swift`, which the branch hadn't changed: the pickers drew the note, the list didn't open with it, the definition had no row of its own, and a line limit cut the note.
    - **The also-meets:** Facets stays closed over a Meaning list on iPhone and iPad by design, since #1577, as both manuals say. Offered to the owner as question 616, as a change of design rather than a fault, with the orchestrator's recommendation to keep it for after 1.1.1 as an issue. The owner chose a short row in 1.1.1 (answer 616, "Short row in 1.1.1", at 13:06:10 UTC on 2026-12-17), over that issue, over leaving it as designed with no issue, and over hearing more: L151, after this row, opens Facets over a Meaning list's results on iPhone and iPad, as on the Mac. Nothing in this row changes for it.
  - **The change** (decisions 956 to 960):
    - **The kit:** the facets' provenance section folds the match's notes by stored form and repository into `SourceProvenanceCategory`, keyed by its raw value and labelled by its name.
    - **The app:** the facet panel names a volume's row from the catalogue entry its host passes, both hosts passing it; the Mac's staged rows stand 24 points tall; the Mac's Concordance draws its table at every width, and its header the label and the segments at their own size; and Collocates draws its note as the list's first row, whole, and the definition of *unpriced* as a row of its own just above the first word marked so, in the order shown (`CollocationListRow`), with nothing in the panel cut at a line count.
    - **No index version and no new stored property.** The search's statements are the same.
  - **Files:**
    - the kit: `Search/IndexingPipeline.swift`, and `Search/ResultSetFacets.swift` and `Search/CollocationCaveatCopy.swift` (comments);
    - the app: `Search/FacetPanelView.swift`, `SearchView.swift`, `ConcordanceView.swift`, `ConcordanceMetrics.swift` (comments) and `CollocationView.swift`; `App/SearchSheet.swift`;
    - the tests: `ResultSetFacetsTests` (the provenance rows, on a fixture of six notes), `FacetPanelControllerTests` (volumes' names from the bundled catalogue), `MacListLastRowsSourceTests` (the census reads a file as either platform compiles it, and the Mac's Concordance compiles no `List`), `CollocationListRowTests` (where the definition's row stands under each order, and none where no word is unpriced or the counts leave nothing out), `CollocationNoteWiringTests` (the note as the list's first row, the definition drawn by its own row alone, and no line limit in the view) and `ScreenProofTests` (Search's proof shows the note without the definition, and the definition as a paragraph of its own).
  - **EditableContent:** 15 ranges re-pointed in `07-Search-and-Browse.md`; for #2218, the notes on the definition of *unpriced* and on an unpriced word's numbers say where the definition now stands, one range is re-pointed, and Search's proof is written again.
  - **The manuals:** both §7.5, the provenance types and the volumes' names, and Collocates' bullet and the Lenses line on printed forms, where each note now stands.
  - **Captures it makes stale:** none. `ios/search-facets` shows Years, whose rows keep 44 points on iPhone, and `macos/search` shows Subjects, with the other sections closed; no capture shows Archival provenance, Volumes, the Concordance or Collocates.
  - **Asked of the owner:** where Collocates' definition of *unpriced* goes, read in place with pictures (`L130-unpriced-question.md`, question 618): a row of its own just above the first word marked so (answer 618, "Above the first one", at 12:24:17 UTC on 2026-12-17), over the note's end, in the list or above it. Then whether the Mac's Concordance keeps one layout at every width, with the wide window before and after (question 619): as built (answer 619, "Keep one layout", at 12:57:50 UTC), over keeping the `List`'s look in a wide window with the swap held until a resize ends.
  - **Checks:**
    - **In development:** at `49efb883`, `swift build --target FRUSCoreKit` clean, and the whole `swift test`, 6,021 tests in 717 suites in all 40 test runs, passed, with no proof written again; the Mac build, with the two known warnings alone; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones, and there `CodingStandardsAuditTests` and `EditableContentKeyTests`, 94 tests, passed; and hygiene, seven of seven. The same at `6110c037`, before #2218, with the same counts. #2218's own run before its commit: `FRUSCoreKitTests`, 3,880 tests in 477 suites, and in the unit target the ten suites it touches, 140 tests, all passed, after `CollocationNoteWiringTests` failed over 1.1's view.
    - **In the Mac check copy,** on a library of 298 volumes, before on 1.1's code, as above, and after on this branch's. Five live resizes across 1,004 points, from 1,206 points down to 911, up to 1,060, down to 969, up to 1,068 and down to 977, and two small ones beside the line, left the app running, its lines in place. The header drew *Align by* on one line at each width the walk read it, 1,206, 911, 1,060, 969, 977, 660 and 1,400 points, with the count beside the control, and at 660 under it, the table scrolling sideways. Facets over *berlin* named its archival categories and its volumes, as decisions 956 and 957 say, with Years' and Volumes' rows 28 points apart. For #2218, on `49efb883`: over *missile* at ±10 words, Collocates' list held 2,109 rows, its 2,107 words, the note and the definition. The note was row 0, and at 900 points it wrapped whole over two lines. The definition was row 81 under *Evidence*, between *verification*, the 80th word, and *komar*, the 81st, and row 1,907 under *Concentration*, between *suspicious*, the 1,906th, and *komar*, the 1,907th. Over *checkpoint charlie*, whose four words at ±10 and one at ±5 include no unpriced word, the list had the note and no definition (`L130-unpriced-after-1-evidence.png` to `-4-no-unpriced.png`).
  - **TestFlight:** Facets names the kinds of archive and the volumes it lists, where it showed codes, and on the Mac its Years and Volumes rows sit closer; resizing the Mac's Search window with the Concordance open no longer stops the app, and *Align by* stays on one line; and Collocates' note is the list's first row, whole on every platform, with what *unpriced* means just above the first word marked so.
  - **Merged in before the landing set (2026-12-17):** `v2` at `941e2062` (#2287, L132's) as `c487cdac`, while L149's landing set ran, at the orchestrator's word; then `v2` at `4bc5432f` (#2288, L145's squash) as `711a50f9`; then L149's tested commit `7587883c` (tree `c724f56a`), which lands first, as `931818f6`. Each time the records conflicted and took the other rows' entries first, in landing order: this plan, the session log and, at the first, the Amendment Log. Both manuals, `07-Search-and-Browse.md` and `ToolbarAccessibilityAuditTests.swift` merged on their own and keep every row's parts. No range needed re-pointing: every range holds its key in the merged tree. #2288 takes decisions 947 to 951 and L149 952 to 955, so this row's become 956 to 960 at its head.
  - **The landing set,** at `ec62f066` (tree `0e98d27b`), from 15:03 to 15:26 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build; `swift test`, 6,030 tests in 718 suites in all 40 test runs, all passed, with no proof written again, one more than L145's set, the one kit test this row adds; build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; there the unit target, 9,575 tests in 1,212 suites: 9,558 passed and 17 skipped, none failed and none run again, 11 tests and 2 suites more than L149's set, 9,564 in 1,210, exactly the 11 tests and the 2 suites this row adds; the Mac build, with the two known warnings alone; and hygiene, seven of seven. Only records changed after it.
  - **At the head (2026-12-17):** `v2` at `1df2f286` (#2289, L149's squash) merged in as `6f3c462d`. `v2` differed from L149's tested commit, which the landing set held, in the plan and the session log alone, so outside `Planning/` the tree is the landing set's. Those two files were merged over that commit, which keeps L149's head records whole and this row's after them. The decisions are numbered 956 to 960. #2289's Merged line is in L149's record.
  - **Owed after the merge:** the web edition's note, on this row's pull request, and the memory hub's record.
  - **Merged** as #2290, `2a588a82`, a squash onto `1df2f286` (#2289, L149's) at 17:30:43 UTC on 2026-12-17, from its head `82422fcf`, whose tree, `888daaa3a`, it keeps; auto-merge was off, and it closed #2218, #2224 and #2225. CI's B got no runner (twice), so it merged on L130's Mac landing set by the owner's answer 642. Recorded by L133, at its head.

**L131. Chronology on the Mac, and counts without commas** (#2222, #2236, #2237, #2235). Medium.
- The first three are one window's (decision 829). #2235 joins because most of its lines are in the same file. The copy scan gains a check for a bare count in `Text(verbatim:)`.
- **#2236 starts in a small test app** with one picker and one hover area, to learn whether the fault is the system's.
- **Also meets:** after a change of time zone the chart may draw each bar a day off until *Show* (L102); and the headline counts one way while the list is under its cap, and another once it is over (L56).
- **Record (2026-12-17, `claude/l131-chronology-mac`).** From `v2` at `fafe77b3` (#2281), in the worktree `zealous-tu-546433`. Commits: `4bb8e6b2`, the tests first for #2222, #2237 and #2235; `65f50a6c`, their fixes, with the Mac manual and EditableContent; `999e95c0` and `c3a9af50`, #2236's test and its fix; and the records.
    - **The case, in the check copy's library** of 298 volumes: October 1–31, 1962 holds 525 documents dated to a day, in 21 volumes. October 24 has 39 of them and October 31 has 29. The range also holds 594 documents dated over more than a year and 25 whose dates reach past it.
    - **The sitting:** each fix was walked in the check copy, `v2`'s build and then the row's, with the owner at the Mac and the real pointer, from 03:51 to 03:57 UTC on 2026-12-17 for the card and the hover and from 04:05 to 04:12 UTC for the bars and the counts (decision 939). The chips and the headline were walked from inside the copy, with no pointer. The pictures are in the notes folder, as `L131-*.jpg`.
    - **#2222, the jump.** On `v2` the first click on October 24's bar took the list to October 16, and a second to October 20. October 31's bar took it to October 27, then October 29. With the fix, each bar's first click put its day's heading at the top, over its first document, and a second click left it there. October 1's bar went back to the top in both. On `v2` a press on either chip left the list at its top. With the fix the list went to *Spans more than a year* (row 492 of 1,091) and to *Extends beyond this range* (row 1,089 of 1,119).
    - **#2237, the card.** October 4's bar mixes six volumes the chart keeps with five it folds into *Other volumes*. On `v2` its card, *October 4, 1962* with 15 documents, was cut off where the list begins, below its seventh row, and the chips' text ran across it. Its two folded volumes still in view, Vietnam v2 and Kennedy-Khrushchev v6, were drawn in the accent blue. With the fix the card read to its eleventh row over the chips and the list, and its five folded volumes were gray, as on the chart.
    - **#2236, the hover.** The sitting with the test app, with the owner at the Mac and the real pointer, from 02:30 to 02:40 UTC on 2026-12-17, under macOS 27.3: in a test app of one compact date field and one hover area, a typed digit stopped the hover in each of three tries with nothing done, and the way round kept it going after a digit three times and after Tab twice (decision 937). The test app and its log are in the notes folder. In the check copy, on `v2`, a click in the From field's day and a typed *5* left no card at October 24 or at October 4, where one had shown a moment before. With the fix the card followed to both after the digit, and again after Tab.
    - **#2235, the commas.** On `v2` the new check read 59 literals in `Text(verbatim:)` and found 14 counts in 13 of them: the issue's nine in Chronology and Corpus Analytics, and five in four other views (Glossary Lookup, Search's Filters, Project Home and the Word Cloud's comparison). All are grouped (decision 936). The Word Cloud's note took a new key, so two baselines fell by one: the `%lld` numbers' ceiling, from 63 to 62, and the coverage ceiling, from 596 to 595.
        - **In the check copy:** over January 1, 1945 to December 31, 1963, Chronology's legend gave *Other volumes* as *8358* on `v2` and *8,358* with the fix. Corpus Analytics' table for *soviet* gave 1961 to 1963 as *1365*, *1657* and *1046*, then *1,365*, *1,657* and *1,046*. Distinctive's note over the volume for 1861 named *this scope’s 1000 most frequent words*, then *1,000*.
        - **Dropped before review:** two commits that grouped the cap in the headline's note over a capped list, after `c3a9af50`. The walk showed that `v2` already prints *list shows the first 5,000*, since an `Int` interpolated into `String(localized:)` is formatted for the reader's locale.
    - **EditableContent:** a block for the Word Cloud's new key. 65 ranges are re-pointed, counted against `fafe77b3`: 32 in `05-Analytics.md`, 19 in `07-Search-and-Browse.md` and 14 in `08-Reading-Research-Collections.md`. The Amendment Log has the row's bullet, and the README gives `05-Analytics.md` as 265 KB and 502 blocks.
    - **Checks:**
        - **Before,** at `4bb8e6b2` with the tests and none of the fixes, on the iPhone 17 under iOS 27.0: 83 tests, and the six that fail are the six the row wrote to show its defects.
        - **After,** at `c3a9af50`, on the same simulator: the 27 suites, 280 tests, all passed, in one `Scripts/heavy.sh` job from 04:49 to 05:04 UTC. The build for testing printed no warning but the two known ones.
        - **Chronology's UI suites,** on the same build: on the iPhone 17 under iOS 27.0, 5 tests, all passed. On the iPad Pro 13-inch (M5) under iOS 27.2, each test alone on a fresh boot, the two hand-off tests passed and the other three failed before Chronology opened: *Could not reach the 'Browse' tab*. The app had opened on Chronology's window, which the second hand-off test left alive (below). Run again each alone on a fresh boot, with the app uninstalled first, all three passed, in 53, 41 and 43 s, from 05:20 to 05:24 UTC. The app was left uninstalled from that simulator.
        - **The Mac build,** at `c3a9af50`: `** BUILD SUCCEEDED **` with the check copy's script, which prints the two known warnings and the check build's own, in `ModelContainer+FRUS.swift` (`tools/mac-check-copy/README.md`).
        - **The landing set,** at `46eae169` (tree `4c73a236`), L131's merge of `v2` at `d6d1ae73` and of L129's head `31aede40`, from 05:30 to 05:50 UTC on 2026-12-17, in one `Scripts/heavy.sh` job under Xcode 27.3 on macOS 27.3: the build for testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; the unit target, 9,526 tests in 1,203 suites, 9,509 passed and 17 skipped, none failed; the Mac build; and the hygiene check, 7 of 7. No kit build and no `swift test`, since the diff names no package input.
    - **The check copy's settings, left at 78:** its two date stamps, `frusExplorer.dateIndexVersion` and `frusExplorer.personRollupDateIndexVersion`, read 77 when L131 took the copy at 03:42 UTC, over a home whose index is at 78: version 78's column, `document_cache.dateline_apparent_typo`, is filled in all 174,776 rows. A copy launched on them would have re-indexed the whole library, since `needsDateReindex` holds whenever a stamp is below `currentDateIndexVersion`, which is 78 on `v2` since L105 (`65366768`). L131 ran at 78 and, on the orchestrator's word, left both at 78 when it handed the copy back at 04:12 UTC. Every other setting went back as it was found.
    - **Captures:** `Docs/screenshots/macos/analytics-table.png` is stale: its 1945 row prints *1323*, which now reads *1,323*. Read and not stale: `macos/chronology.png`, `macos/chronology-save-corpus.png`, `macos/analytics.png`, `macos/word-cloud.png`, iPad's Analytics and Word Cloud captures, and the website's `tour/img/chronology.jpg`.
    - **TestFlight:** "Chronology on the Mac: a click on a bar or a chip takes the list to its day or section, and the card over the chart reads whole and keeps following the pointer after you type a date. Counts in Chronology, Corpus Analytics and the Word Cloud group their digits."
    - **Found, and offered:**
        - **The headline over the cap** counts what the list doesn't: L148, on the owner's answer 601 (decision 938).
        - **A letter typed in another window still stops the card.** With the fix, after a letter in the Search window's field, the card followed neither to October 24 nor to October 4 once Chronology was in front again, until the app was left and returned to. The fix covers what #2236 names, the date fields in Chronology's own window. Keeping the pointer shown for a key typed anywhere in the app would cover the rest, but it changes typing everywhere, so it was offered, not taken. The owner added it to L148 (answer 607, decision 940).
        - **On an iPad, Chronology's window outlives a hand-off.** The suite's note says *Search in this range* closes it (#1368). Yet both hand-off tests' teardowns found its Done still in the tree, with no hit point. The next launch after the second test opened on that window, so the three tests after it failed at Browse. Since L125, an iPad under iOS 27.2 opens the app on the window left in front, as itself (`.claude/rules/ui-tests.md`). The branch touches neither the window nor the hand-off. Whether a reader's iPad opens on Chronology after a hand-off is not checked. It goes to the owner as question 610.
        - **After a change of time zone** (L102): mended by L106, which makes the chart's dates again (`deviceTimeZoneChanged()`). Nothing is owed.
        - **Other views call `scrollTo` without the new helper:** 14 calls in seven files, eight of them inside `withAnimation`. They are `CollectionPreviewView` (five), `CollectionCompositionRows` (three), `CollectionEntryInspector` (two), and one each in `SearchFilterView`, `ResearchRailView`, `CollectionSameSettingsSheet` and `CollectionExportSheet`. An animated one in a Mac `List` may stop short as Chronology's did. None was walked.
        - **A count in the semantic map's debug panel prints bare,** *`\(model.placedCount)` documents* (`SemanticMapSpikeView`, inside `#if DEBUG`). Only a debug build shows it, and the count scan's baseline already lists it.
    - **At the head (2026-12-17):** `v2` at `9d23b6a7` (#2284, L129's squash) merged in as `d5b563f3`. Its tree is L129's head's, which the landing set had merged, so the three records files that conflicted took this row's side, and the whole tree is the tested tree, `4c73a236`. #2284's Merged line is in L129's record, and the decisions are numbered 932 to 940 here.
    - **Owed after the merge:** the memory hub's record. No web edition's note is owed, since the row changes no shared code.
    - **Merged** as #2285, `0d0af88b`, a squash onto `9d23b6a7` (#2284, L129's) at 06:49:29 UTC on 2026-12-17, from its head `e8b7698a`, whose tree, `1809b6f8`, it keeps; auto-merge was off, and it closed #2222, #2235, #2236 and #2237. Besides the records, its head changed one doc-comment line after the tested commit `46eae169`, `ChronologyView.swift`'s citation of decision 937, which the orchestrator read and allowed by name. Recorded by L136, at its head.

**L132. The Corpus Browser shows a volume as it is now** (#2230, #2231). Medium.
- It comes this early because updating a volume is what the Office's release makes a reader do. On the Mac the window then goes on showing the old state.
- **Record (2026-12-17, `claude/l132-corpus-browser`).** From `v2` at `89395e4d` (#2286), in the worktree `agitated-wing-4b583f`. Commits: `b63a9de6`, the change with its tests, the Mac manual and EditableContent; and the records.
    - **The gap, in the check copy of `89395e4d`** (decision 183), walked from inside the copy with the in-process driver and no pointer, from 09:58 to 10:24 UTC on 2026-12-17, over a clone of the shared copy's library of 298 volumes, with the Corpus Browser on 1961–1963 and Settings ▸ Library ▸ Volumes & Storage open beside it:
        - Settings removed 1961–1963 Volumes III and IV (*296 of 553*). The browser's sidebar still read *1961-63 · 27/27 downloaded*, Volume III's open page kept its contents, and both rows still read *Downloaded and indexed*. Opened again, Volume III's page read *Volume Not Downloaded*.
        - Volume III's file put back by hand and indexed with Index Remaining (*297 · all indexed*): its page stayed at *Volume Not Downloaded*. **Download Volume** then read *Downloading… Indexing will begin automatically when the download completes.* for good, and Volume IV's did the same.
        - #2231: 1961–1963 Volume I's document 69 links to page 792 of 1955–1957 Volume I, which isn't on the copy, and the link opened that volume's page in the browser. Its **Open Page 792 on history.state.gov** was drawn in the gray of *Approx. 6 MB* beside it, and the accessibility tree read it as a button.
    - **After,** in a check copy of `b63a9de6`, the same steps from 10:58 to 11:03 UTC, over a new clone of the same library:
        - Settings removed the two volumes (*296 of 553*). The sidebar read *1961-63 · 25/27 downloaded*, Volume III's page went back to *Volume Not Downloaded* with **Download Volume**, and both rows lost their marks.
        - Volume III's file put back by hand and indexed with Index Remaining (*297 · all indexed*): its page opened its contents, the *Vietnam* compilation's 309 documents in 5 sections, with no banner and no **Download Volume**, and the sidebar read *26/27*.
        - Volume IV's file put back by hand left its page at *Volume Not Downloaded*, since nothing tells the app about a file put there by hand. **Download Volume** then opened its contents under *Not Indexed Yet*, with **Index**, and the sidebar read *27/27*, Volume IV's row *Downloaded*.
        - #2231: the same link drew *Open Page 792 on history.state.gov* in the accent blue, and the accessibility tree read it as a link.
    - **Found, and taken** (the orchestrator's call, told to the owner, question 624):
        - (a) the page didn't follow a download started in another window, and (b) a page left on a volume's contents kept them after the volume was removed elsewhere: #2230's own expected behaviour, in its other directions.
        - The All Volumes catalogue's marks, in the same window, which the issue doesn't name.
        - (g), found by reading: after the page's own Download Volume and the indexing that follows, Continue on the summary card led to the contents under *Not Indexed Yet*, since nothing recorded the index's state after a download. The page now records it as it follows its volume, in every phase. A real download waits for the owner's word, so (g) isn't walked: the wiring suite pins the record, and fails on `v2`, which has no such step. Neither is a download started in another window; the rule's tests take both step by step, in the order the app reports them.
    - **Held for the owner's answer to question 624:** (c) an update in place leaves the contents the page read until it's opened again; (d) the page's own download stopped by Cancel All leaves *Downloading…* for good; (e) the Scope editor's rows ask the disk and the index directly, as the browser's did (shared with iOS); (f) iOS Browse's rows do too. All four shipped in 1.1, by reading: since `1.1-release` the files are unchanged, but for L125's graph-window lines in the browser's.
    - **EditableContent:** 11 ranges re-pointed, counted against `89395e4d`: in `FRUSExplorerApp.swift` 5 by 4 lines, in `MacCorpusBrowserWindow.swift` 2 by 52, and in `AppState.swift` 2 by 4 and 2 by 53. The note of *Open Page %@ on history.state.gov* says the Mac draws it as a link. The Amendment Log has the row's bullet. Two blocks' `ships at:` numbers, for `menu.find.search` and `menu.find.search.mac`, were already wrong on `v2` and are left as they were.
    - **Checks:**
        - **The touched suites,** on the iPhone 17 under iOS 27.0: the first run, 258 tests in 23 suites, failed two. One was the EditableContent ranges, as expected before their re-point. The other was a `VolumeUpdateReviewTests` pin, which wants R-5's comment straight after `markVolumeUnindexed(volumeId)` in the boot's removal, where the new line had gone; the line moved below that block, and the pin stands. At `b63a9de6`, 263 tests in 24 suites, three of them new, all passed, from 10:50 to 10:54 UTC, with no warning but the two known ones.
        - **The Mac build,** at `b63a9de6`: `** BUILD SUCCEEDED **` with the check copy's script, at 10:57 UTC, which prints the two known warnings and the check build's own, in `ModelContainer+FRUS.swift`.
        - **Hygiene:** 7 of 7.
        - **The landing set,** at `8d96fd7b` (tree `bd8de936`), on its own base, `v2` at `89395e4d`, from 11:11 to 11:27 UTC: the build for testing, up to date since the code was built at `b63a9de6`, so nothing compiled; the unit target on the iPhone 17 under iOS 27.0, 9,546 tests in 1,207 suites, 9,529 passed and 17 skipped, none failed, with no restart and no retry; the Mac build, 780 compile steps, with the two known warnings alone; and hygiene, 7 of 7.
    - **Captures:** none stale. `macos/browser.png` was read: its counts and contents draw as before, and it shows no *Open Page N*. `macos/browse-all-volumes.png` and `macos/browse-annotations.png` show a settled library, which the row draws as before.
    - **TestFlight:** "On the Mac, the Corpus Browser follows downloads, indexing and removals made in other windows, and *Open Page N on history.state.gov* is drawn as a link."
    - **At the head (2026-12-17):** `v2` was still at `89395e4d`, the branch's base, so nothing was merged in. The decisions are numbered 945 and 946, and #2286's Merged line is in L136's record.
    - **Owed:** the owner's answer to question 624: if they take (c) or (d), a short row after this one takes them, in L132's session. After the merge, the memory hub's record. No web edition's note is owed, since the row changes no shared code.
    - **Merged** as #2287, `941e2062`, a squash onto `89395e4d` (#2286, L136's) at 12:03:09 UTC on 2026-12-17, from its head `39a534ec`, whose tree, `5d58a271`, it keeps; auto-merge was off, and it closed #2230 and #2231. Recorded by L145, at its head.

**L145. A saved search counts what's new on each device** (#2264). Medium; shared code.
- **The stored field stays:** one count for each device, inside `SavedSearch.freshnessData`, so iCloud's schema doesn't change. A device with no count of its own takes one, and shows nothing new that time.
- **Asks the owner:** how a device is named, and what becomes of the count of a device no longer used.
- **After L124,** which changed `SavedSearchFreshness` and has merged. **Tested** with two devices' runs over one stored field, since no simulator here signs into iCloud.
- **Record (2026-12-17, `claude/l145-saved-search-new`).** From `v2` at `941e2062` (#2287), in the worktree `cranky-wright-7b65e3`. Commits: `0173bcfe`, the change with its tests; `ec68892a`, the runbook and this record; `e8b2239e`, answer 625 and both manuals; `83cef284`, a device's name (626) with its tests; `485f57a5`, the limit (627) with its test; and the records.
    - **The gap, shown first** (decision 183), in the kit's own suite over `941e2062`, from 12:14 to 12:16 UTC on 2026-12-17. `SavedSearchFreshnessDeviceTests.eachDeviceCountsItsOwn` plays a Mac with the whole series and an iPhone with fewer volumes over one stored field, as iCloud gives it to both. Ported to `v2`, which names no device, 3 of its checks failed:
        - the iPhone's look after it downloaded two volumes read nothing, where 80 documents were new there;
        - after the iPhone's run, the Mac's look read 3,620 new, where nothing was;
        - after the Mac's own download, its look read 3,645 new, where 25 were.
    - **The example,** counted on a clone of R12's index (version 78, 553 volumes) for a saved search for *Berlin*: the whole series finds 16,273 documents, and ten volumes on the Berlin crises from 1952 to 1972 find 2,584. 1948, Volume II and 1949, Volume III add 915 (535 and 380). In 1.1 a run on an iPhone with the ten makes a Mac with the series show *NEW +13,689 since last run*, and after a run on the Mac, that iPhone shows nothing for the 915 once it downloads the two.
    - **Built:** each device's own count since the last run, kept in the mark iCloud already syncs (`deviceCounts`), with no stored property, so `CloudKitSchemaInventoryTests` stands. A device compares with its own count. Where it has none, it takes one, and shows nothing new that time. A host that names no device, as the web edition, writes and reads the mark as before, byte for byte. With the owner's answers:
        - **A run** on any device clears every device's count, as both manuals say (answer 625, decision 947).
        - **A device's name** is a random UUID it makes the first time it's asked for, kept under `savedSearch.freshness.device` in its own settings, `UserDefaults.standard` (answer 626, decision 948). Those never sync, and they travel in the device's backup, so a device restored from it keeps the name. A reinstall empties them, so the device makes a new name and takes a new count. The name is never shown, and the research export never carries it.
        - **A search keeps at most 10 devices' counts.** When an eleventh device takes one, the one taken longest ago goes, and that device, if it comes back, takes a new one and shows nothing new that time (answer 627, decision 949).
    - **Devices still on 1.0 or 1.1** (read at `1.0-release` and `1.1-release`, whose freshness code is the same):
        - **Reading the new form:** their decoder takes each known key with `try? decodeIfPresent` and ignores the rest. They read the run's three values, which keep their meaning, skip the devices' counts and don't crash, so they compare as 1.1 did, fault and all, until they're updated (`aDeviceStillOn11`).
        - **Writing:** a run there writes the field afresh with its three values, which drops the devices' counts, as a run on any device does. A look there backfills only a run's count that is empty, and a 1.1.1 device's look fills that in first, so it finds no device's count to drop (`aRunWithoutACountOn11`).
        - **A 1.1.1 device reading the old form** finds no count of its own, takes one, and shows nothing new that time: once for each saved search, after the update.
    - **The research export and its import:** the export writes the run's three values alone (`ResearchDataExporter.swift`:714–716), and the import rebuilds a mark of those three (`ResearchDataImporter.swift`:945–951). So the format stays at version 8: an export made before this change reads in 1.1.1 as it did, and one made by 1.1.1 reads in 1.1 as it did. After an import, each device takes its own count the first time it shows the search, and shows nothing new that time. A device's count never leaves the app.
    - **Pins:** none moved. Two tests changed, each with its reason where it is: `newResultsBadge` names the device in its run and its look, since a run that names none is one the looking device didn't count; and `findingThePersonIsNotNews` reads the iPad's own count, 3 by person, while the run's count stays 1 for a device on 1.1, which counts by the id.
    - **The manuals** (§7.8 of each): the sentence that a run clears the badge on every device stays, as answer 625 keeps it. Before it, each gains three: each device searches only the volumes it has indexed and compares with its own count; a device the search wasn't run on takes its count the first time it shows the search after the run, and shows nothing new that time; and matches in volumes it indexes before then count as already seen.
    - **EditableContent:** no block describes the count, and none cites the lines of a changed file.
    - **Checks:**
        - **The kit:** `swift build --target FRUSCoreKit`, in 3.09 s, and `swift test --filter SavedSearchFreshness`, 15 tests in 2 suites, all passed, at 12:24 UTC.
        - **The touched suites,** on the iPhone 17 under iOS 27.0, at `0173bcfe` (tree `4203dc68`): the build for testing, from empty, 1,323 compile steps, from 12:29 to 12:33 UTC, with no warning but the two known ones; then 205 tests in 13 suites, all passed, from 12:33 to 12:37 UTC. They were the five freshness suites (34 tests, 9 of them new), `CloudKitSchemaInventoryTests`, the two boundary suites, the research export's and import's four, and `CodingStandardsAuditTests`.
        - **With the three answers built,** at `485f57a5` (tree `7882e775`), from 13:10 to 13:14 UTC: the kit's build, in 3.18 s, and its two freshness suites, 16 tests, all passed. Then, on the iPhone 17 under iOS 27.0, the build for testing, 24 compile steps, with no warning but the two known ones, and 117 tests in 8 suites, all passed: the six freshness suites, 38 tests, 13 of them new; `ResearchGuideCoverageTests`, which reads the manuals; and `CodingStandardsAuditTests`.
        - **Hygiene:** 7 of 7.
        - **The landing set,** at `ab7a8229` (tree `81a1d6db`), on its own base, `v2` at `941e2062`, from 13:24 to 13:44 UTC: the kit's build, and `swift test`, 6,029 tests in 718 suites, all passed; on the iPhone 17 under iOS 27.0, the build for testing, up to date, then the unit target, 9,559 tests in 1,209 suites, 9,542 passed, 17 skipped and none failed, 13 more than L132's landing set, the 13 this row adds; the Mac build, with the two known warnings alone; and hygiene, 7 of 7.
    - **Captures:** none stale. Each device's badge is drawn as before.
    - **TestFlight:** "A saved search's *+N since last run* counts what's new on each of your devices. A device with other volumes showed matches as new that weren't, or missed ones that were."
    - **At the head (2026-12-17):** `v2` was still at `941e2062`, the branch's base, so nothing was merged in. The decisions are numbered 947 to 949. The owner's answer 624 is 950, and answers 611 and 633 are 951. #2287's Merged line is in L132's record, and L132's four findings are at the end of §3, each to be filed as an issue after 1.1.1's submission. L136's question 611, which its record lists as owed, is settled by 951.
    - **Owed:** after the merge, the web edition's note, which the orchestrator posts, and the memory hub's record.
    - **Merged** as #2288, `4bc5432f`, a squash onto `941e2062` (#2287, L132's) at 14:42:54 UTC on 2026-12-17, from its head `b896003e`, whose tree, `d404a3a5a`, it keeps; auto-merge was off, and it closed #2264. Recorded by L149, at its head.

**L148. Chronology's headline counts what its list counts, and the card follows the pointer after typing in another window** (no issue). Medium; shared code. The owner's answers 601 and 607 (decisions 938 and 940).
- **The finding, L131's:**
  - **Under the list's cap** of 5,000 documents, the headline counts the documents dated inside the range, the ones the list's days hold (`ChronologyGrouping.splitOverflow`).
  - **Over the cap,** it adds up the kit's `IndexingPipeline.dateBucketVolumeCounts`. That query keeps every document whose dates overlap the range and span 366 days or less, so the headline also counts the ones the chip says *extend beyond this range*.
  - **In the check copy's library** of 298 volumes, March 15, 1961 to June 15, 1963 says 7,757 documents, where the list's rule gives 7,715: 40 begin before the range, and 2 end after it. Over the whole years 1961 to 1963 the two agree, at 9,939.
- **And the card, after typing in another window** (answer 607): with L131's fix, a letter typed in the Search window's field stops Chronology's card once Chronology is in front again, until the app is left and returned to. L131's fix covers Chronology's own date fields only.
  - **Look for a way round within Chronology,** such as the card following again when Chronology's window comes back to the front. L131's test app, in the notes folder, is the place to start, with a second window that holds a text field.
  - **No change for the whole app** without the owner's word, such as keeping the pointer shown for a key typed anywhere. If only that works, bring it to the orchestrator before building it.
- **It changes** the kit's query, and the three things the view model makes from it over the cap: the chart's bars (`makeChart(fromCounts:)`), the headline's total, and the card's breakdown (`magnifierBars`). For the card, it changes Chronology's view on the Mac.
- **Done looks like:**
  - Over the cap, the headline, the bars and the card count the documents dated inside the range, as they do under it.
  - A kit test over documents that begin before a range, end after it, and sit inside it.
  - With the real pointer, in the check copy: a letter typed in the Search window's field, then Chronology in front again, and the card follows, where it stopped before.
  - `swift build --target FRUSCoreKit`, `swift test` and the unit target, and the check copy over March 15, 1961 to June 15, 1963, before and after.
  - The web edition's note after the merge, since the query is shared code.
- **Where rows meet:**
  - `ChronologyView.swift`, which draws the headline and the card, and `ChronologyViewModel.swift`: L131 changes both, and L147's tile opens the screen on a week.
  - The kit's `IndexingPipeline.swift`, with L124, L130 and Wave 6's rows.
- **After L131.**
- **Record (2026-12-17, `claude/l148-chronology-headline`).** From `v2` at `0d0af88b` (#2285), in the worktree `zealous-tu-546433`, in L131's session. Commits: `24edac3d`, the kit's tests first; `6c5b659b`, the kit's fix; `a164bb9a`, the card's tests first; `45fbd5ea`, the card's fix, with the manuals and EditableContent; `9a03ae91`, the hover's call spelled as the tap's, which L117's test reads; `dd50cb58`, the sections' tests first, and `e2e94d9d`, their fix (the owner's answer 623); `f2470958`, the hand-offs' tests first, and `4629f655`, their teardown (the owner's answers 610 and 632); `bde61eb0`, the hand-off class's doc, which had named an earlier decision for the close and now names none, and says why an iPad run uninstalls first; `78607805`, the UI tests' index row and runbook entry; and the records.
    - **The headline** (decision 979). Over the list's cap, the headline, the bars and the card count the documents the list keeps: the kit's `dateBucketVolumeCounts` runs the list's own conditions and both of its rules. In R12's index of 553 volumes, at version 78: March 15, 1961 to June 15, 1963 counts 7,771 documents, where it counted 7,813 (40 begin before the range and 2 end after it); 1945 counts 11,676, where it counted 11,711; the whole years 1961 to 1963 count 10,029 both ways. The list of the first range is capped: its dates overlap the range in 8,573 rows.
    - **The span** (decision 980), found while measuring the headline: in a time zone that moves its clocks, `ChronologyRow.spanDays` counted a span across a change of the clocks a day short, so two documents of 367 days were placed on the list and set apart by the count. It counts in UTC now, as SQL does, and the list, the count and the range save's question agree in every zone.
    - **The card** (decision 981). The sitting with the test app, with the owner at the Mac and the real pointer, from 12:08:52 to 12:17:59 UTC on 2026-12-17: in the test app on macOS 27.3, after a letter typed in the other window's field, SwiftUI's hover reported nothing while the tracking area beside it followed the pointer; a digit typed in the chart's own window changed nothing for the area; a click in the area still reached the chart; and hiding the app ended the area's hover at once, and shown again both followed the pointer and both ended as it left, so no card was left standing. Telling AppKit the pointer is shown when the chart's window became key did not bring SwiftUI's hover back. In the check copy over March 15, 1961 to June 15, 1963, with Search's window beside Chronology's and a letter typed in its field, `v2`'s build (`0d0af88b`, 12:11 to 12:16 UTC) showed no card at three points, and the row's (`9a03ae91`, 12:16 to 12:17 UTC) followed the pointer through July 1961, April 1962 and October 1962, left with the pointer, and a click on April 1962's bar took the list to April 1962. The test app is in the notes folder, as `L148-hover-harness.swift` and `L148-hover-harness-build.sh.txt`, with its logs.
    - **L131's keeper** (decision 982) stays: it keeps the pointer in view while a date is typed in Chronology's own window, where the tracking area follows the pointer either way.
    - **The hand-offs on an iPad** (decision 983, the owner's answers 610 and 632). On the iPad Pro 13-inch (M5) under iOS 27.2, as a reader, from 12:19 UTC: each hand-off and Done bring the main window forward, and iPadOS refuses the close that follows, so Chronology's window stays alive behind the main window, out of the app switcher, until the app quits. A relaunch opened on the main window after one hand-off, after two with Chronology reopened between them (13:34 to 13:35 UTC), and after a reboot (13:35:46). Closing first closes the window, but shows the Home Screen for about a quarter second (the experiments' builds, 12:46 to 13:22 UTC, `notes.md`; the frames in the notes folder, `L148-610-closes-ipad.png`). The owner kept the crossfade (answer 632, at 13:27:28 UTC), and confirmed it at 13:49:11 after the correction: the first question had named an earlier decision on the close, and there is none. Two tests hold what a reader sees after each hand-off, and the class's teardown no longer taps the hidden window's Done. It is not what L131's iPad runs met: under both teardowns, a run's third launch with the app left installed opened on Chronology's window, so the iPad's runs uninstall the app before each test (the checks below).
    - **The sections over the cap** (decision 984, the owner's answer 623). Over the list's cap, `reload()` reads *Spans more than a year* and *Extends beyond this range* whole, each by its kind, through the kit's `documentsInDateRange(…, kind:)`, whose statement without a kind is unchanged. Under the cap nothing changes, and no words change. In R12's index, March 15, 1961 to June 15, 1963 holds 760 and 42, which the chips said in neither order (721 and 40 oldest first, 53 and 2 newest first). The two reads, timed on a clone of R12's index with this Mac's Python and SQLite 3.54.0, five runs each: over the walk's range 95 ms each; over the whole series from 1861, 8,216 rows in 215 to 237 ms and none in 239 to 297 ms. In the check copy, through the same driver, from 16:21:54 to 16:23:30 UTC, over the same range: the build before the change (`9a03ae91`) read 645 and 40 oldest first and 53 and 2 newest first, and the row's (`e2e94d9d`) 684 and 42 in both orders. Over the whole series from 1861, where none extends beyond it, they read 39 oldest first and 100 newest first, and 2,135 in both. With the change, Show came back in 0.66 s over the range and in 2.1 s over the whole series, and the order's toggle in 0.69 s and 2.0 s. The walk before the change ran first, on a colder cache (0.96 s and 4.4 s), so the two builds' times are not compared.
    - **Gap first** (decision 183):
        - **The kit,** at `24edac3d` with the tests and none of the fixes, `swift test` over the two suites, from 07:30 to 07:32 UTC: 79 tests, 12 issues. The count's test failed by year, month and day in both of its ranges, and in its wider range the list kept 7 documents where the rule keeps 6, since this Mac's zone placed the 367-day document. The span's test failed on its three spans across a change of the clocks, and its control passed.
        - **The card,** at `a164bb9a`, on the iPhone 17 under iOS 27.0, from 07:49 to 07:52 UTC: 96 tests in 4 suites, and the two that fail are the two the row wrote, with 5 issues: the card's test 3 (the overlay's `.onContinuousHover`, no tracking area, no tracking view) and the hover audit's new case 2.
        - **The sections,** at `dd50cb58`, on the iPhone 17 under iOS 27.0, from 13:02 to 13:04 UTC: `ChronologyCappedSectionsTests`, 1 test of 2 cases, 4 issues. Oldest first, each section held only its early document; newest first, only its late one.
        - **The hand-offs,** on the iPad Pro 13-inch (M5) under iOS 27.2, from 14:06 to 14:16 UTC. The mutant, `f2470958`'s test file over `ChronologyView` without its two `closeWindow(frontingHandOffTo:)`, each new test alone on a fresh boot with the app uninstalled first: both failed at their check, Search's chip not in the tree (69 s), the word cloud's title in the tree but not tappable (79 s). The old teardown in L131's procedure, the four alone on fresh boots with the app left installed: 3 passed, and the third launch opened on Chronology's window, where the test could not reach the Browse tab.
    - **EditableContent:** no block's words change; `chronology.info.cap.detail`, *the summary line reports the true total*, still holds. 17 ranges in `ChronologyView.swift` are re-pointed, counted against `0d0af88b`: 9 in `05-Analytics.md` and 8 in `08-Reading-Research-Collections.md`. The Amendment Log has the row's bullet.
    - **The manuals:** each one's *Choosing a range* says the total, like the chart, counts only the documents dated inside the range, and leaves out those that span more than a year or extend beyond it.
    - **Checks:**
        - **After,** at `45fbd5ea`, from 07:58 to 08:11 UTC: the 20 suites on the iPhone 17 under iOS 27.0, 327 tests, of which one failed. L117's test reads the tap and the hover each calling `bucket(near: location, proxy: proxy, geo: geo)`, and the tracking area's closure named the point `$0`, so `9a03ae91` names it `location`. `swift build --target FRUSCoreKit`, no warning; `swift test`, 6,022 tests in 40 runs, none failing; the after check copy's Mac build, with the copy's known warnings only.
        - **Again,** at `9a03ae91`, from 08:48 to 08:58 UTC: the 20 suites, 327 tests, none failing; the after check copy's Mac build, with the copy's known warnings only.
        - **The sections' fix,** at `e2e94d9d`, from 13:16 to 13:24 UTC: `swift build --target FRUSCoreKit`, no warning; `swift test` over the two Chronology suites, 80 tests in 12 suites; the 21 suites on the iPhone 17 under iOS 27.0, 329 tests, none failing.
        - **The hand-offs,** at `4629f655`, from 14:16 to 14:24 UTC: on the iPad, the four in L131's procedure with the app left installed, 3 passed, and the third launch opened on Chronology's window as under the old teardown; on the iPhone 17 under iOS 27.0, the class in one run, 4 passed in 98 s. At `bde61eb0`, from 16:15 to 16:22 UTC, on the iPad, each alone on a fresh boot with the app uninstalled first: 4 passed, in 59, 54, 49 and 45 s.
        - **The landing set,** at `8c081191` (tree `658d10f8`), this branch with `v2` at `1df2f286` (#2289, L149's squash) and L133's tested commit `d16ac4b6` merged in, in one `heavy.sh` run from 16:33:26 to 17:05:42 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build, with no warning; `swift test`, 6,033 tests in 40 runs, none failing; on the iPhone 17 under iOS 27.0, the build for testing, with no warning but the two known ones, and the unit target, 9,605 tests in 1,214 suites, 9,588 passed and 17 skipped, none failing; on the iPad Pro 13-inch (M5) under iOS 27.2, the hand-off class's four tests, each alone on a fresh boot with the app uninstalled first, 4 passed, in 43, 51, 61 and 54 s; the Mac build, with the known warnings only; and hygiene, its 7 checks passed. EditableContent's ranges, read after the two merges, all hold their keys: 2,591 blocks, 2,093 ranged.
    - **The walk,** in the check copy through L125's in-process driver, which needs no grant, on a clone of the shared check copy's library of 298 volumes, from 08:00 to 08:13 UTC: over March 15, 1961 to June 15, 1963, `v2`'s build read *7,757 documents* and the row's, at `45fbd5ea`, *7,715 documents*, each with *chart shows all; list shows the first 5,000*. The legend's volumes summed to each, with *Other volumes* going from 4,930 to 4,889 and *Western Europe and Canada* from 354 to 353. Over the clone, SQL gives 7,757 for the old count and 7,715 for the list's rules, of 8,441 rows whose dates overlap the range. Over 1945, under the cap, both builds read *912 documents*, the list's own count.
    - **The check copy's settings, left at 78:** both date stamps read 78 when the token was taken at 08:00:15 UTC, as L133 had handed them back; each run put the copy's 187 settings back as found, none differing, and both read 78 when it was dropped at 08:13:27 UTC. So again for 623's walk, after L133's: taken at 16:21:54 UTC and dropped at 16:23:30.
    - **Captures:** none is stale. `macos/chronology.png` and `ipad/chronology.png`, read, and `ios/chronology.png`, by the screenshots' README, are over September 1 to November 30, 1962: *1,154 documents*, under the cap. The two `chronology-save-corpus.png` are over October 1962, under it too, and `ipad/chronology-opened.png` shows no count.
    - **TestFlight:** "Chronology: over 5,000 documents, the count above the chart and its bars count the documents dated inside the range, as they do under 5,000, and the two sections under the chart hold every document of their kind in the range. On the Mac, the card over the chart keeps following the pointer after you type in another window."
    - **Found, and offered:**
        - **The Duo's question has half an answer.** The 2026-11-15 plan's R6b D1 left open whether a window closed with Done keeps its scene session on an iPad as on the iPhone Duo. On an iPad under iOS 27.2 it does, until the app quits; a relaunch opens on the main window (decision 983).
    - **At the head (2026-12-17):** `v2` at `ed332f08` (#2291, L133's squash) merged in as `f12b8ac9`. `v2` differed from L133's tested commit, which the landing set held, in the plan and the session log alone, so outside `Planning/` the tree is the landing set's. The plan, the session log and the Amendment Log were merged over that commit, which keeps the head records of L149, L130 and L133 whole and this row's after them. The decisions are numbered 979 to 984. #2291's Merged line is in L133's record.
    - **Owed after the merge:** the web edition's note, since the two queries are shared code (`L148-web-handover-draft.md` in the notes folder), and the memory hub's record.
    - **Merged** as #2292, `846b1a26`, a squash onto `ed332f08` (#2291, L133's) at 19:01:58 UTC on 2026-12-17, from its head `6d5aedc4`, whose tree, `effc1747c`, it keeps; auto-merge was off, and it closed no issue. CI's B got no runner, so it merged on L148's Mac landing set by the owner's answer 648. Recorded by L151, at its head.

**L151. Facets over a Meaning list on iPhone and iPad** (the owner's answer 616; no issue). Small; iPhone and iPad.
- **L130's also-meets, a row of its own** (answer 616, "Short row in 1.1.1"): on iPhone and iPad, Facets opens over a Meaning list's results, as it does on the Mac. The 2026-09-27 audit found it, and it was never filed, so no issue closes.
- **Closed by design since #1577:** the binoculars menu's one gate, `examineOffered` (`SearchView.swift:1520` at `2a588a82`), offers the menu over a keyword match's rows alone, so it closes Facets with the readings. The panel already counts a Meaning list's own rows on iOS, as on the Mac (`facetDocumentKeys`).
- **Asks the owner,** before it's built: Facets alone or the readings too; over a ranking; and how each device shows it.
- **Shown first** (decision 183), by a test that fails on `v2`.
- **After L130,** in its session and worktree.
- **Record (2026-12-17, `claude/l151-facets-meaning`).** From `v2` at `2a588a82` (#2290, L130's), in the worktree `elegant-morse-e918c6`. Commits: `34d8083a`, the menu's gate with its tests, the iOS manual and EditableContent; `a67f5c1d`, Facets' line in the menu over a list, with its tests; and the records.
  - **The gap, shown first** (decision 183): `MeaningResultsSeamTests.testFacetsOpensOverAMeaningList` asks the near question, waits for its three rows, and opens Facets from the binoculars menu. On `v2`'s app it failed at the menu, after the three rows had come, "The Examine menu is off over a Meaning list, and Facets in it": on the iPhone 17 under iOS 27.0, twice, and on the iPad Pro 13-inch (M5) under 27.0 and under 27.2. With `v2`'s `SearchView.swift`, `ExamineMenuAuditTests`' two new audits failed too.
  - **Asked of the owner:** the brief's three questions, as one (question 643). The owner chose the first, "Yes, from the menu" (answer 643, 17:50:14 UTC), over Facets closed over a ranking, a Facets button of its own, and hearing more (decision 985). Then the line under Facets in the menu, *The whole match, before any narrowing*, which 643 brought over lists it isn't true of (question 644): the owner chose to leave it out over a list, "Hide it over lists" (answer 644, 18:02:00 UTC), over keeping it as the Mac's help reads, new words, and hearing more (decision 986). Last, three more lines that name the whole match over a list, the facet panel's narrowing tip and Checklist note and the binoculars' tip (question 647): "Wait for copy row" (answer 647, 18:30:16 UTC), over hiding the narrowing tip over a list, new words, and hearing more (decision 987).
  - **The change:** `examineOffered` asks for rows alone, and *Read as* keeps its own `.disabled(vm.results.isEmpty || !vm.offersReadings)`. Facets' line in the menu, `ResultReading.facetsDenominatorDescription`, is drawn only where the route's `facetsDescribeTheList` doesn't hold. The comments that called the facet panel a keyword surface now say what closes it on a switch: it describes the rows the switch replaces. The Mac is unchanged: its Facets button already asks only for results, and its help keeps its words.
  - **The hidden twin's pin,** `ExamineMenuAuditTests.hitTwinsFollowTheirMenus`, holds unchanged: the twin and the menu share the one gate, whose text is the same. What changed is the gate's rule, which `examineIsOfferedOverAnyRows` pins with *Read as*'s own door and the Facets item's gate. `facetsNamesTheWholeMatchOnlyOverAKeywordMatch` pins the line's condition, reading the code without its comments.
  - **Files:** the app: `Search/SearchView.swift`. The tests: `ResultReadingTests.swift` (the two audits, and the end of a sentence L18's version entry had lost) and `MeaningResultsSeamTests.swift` (`testFacetsOpensOverAMeaningList`, which also requires *Read as* off and the Facets item naming no whole match, and keeps screenshots of the list's bar, the open menu and the panel).
  - **EditableContent:** 8 ranges re-pointed in `07-Search-and-Browse.md`, all in `SearchView.swift`, and the note on `facets.preamble.rankedByMeaning %@`, which said Facets is shut over a ranking on iPhone and iPad. No text the app shows changed its words; the menu's line has no block.
  - **The manuals:** the iOS manual's §7.5 (Facets reads the list itself over a Meaning list or a ranking), §7.12a (Facets stays available over a Meaning list and describes the closest matches) and §7.12b (over a ranking, Facets describes the ranked results), each on the Mac manual's sentence. The Mac manual already said so.
  - **Captures it makes stale:** `ipad/semantic-search`, the iOS manual's §7.12a figure, also in the marketing shots and the website, shows a Meaning list with the binoculars dimmed; after L151 they are blue. Captures are the owner's.
  - **Left to the copy row that reaches the facet panel and Search's tips** (decision 987, the owner's answer 647): the narrowing tip, *Facet Rows Are Filters*, and the Checklist note still name the whole match over a list, and the binoculars' tip, *Four Ways to Read These Results*, still offers to break it down six ways. None has a rule for the route. They're in that row's findings, for its brief.
  - **No shared code,** no index version and no new stored property.
  - **Checks:**
    - **In development,** in one job at `a67f5c1d` from 18:08 to 18:21 UTC on 2026-12-17, under Xcode 27.3: with `v2`'s `SearchView.swift`, build-for-testing on the iPhone 17 under iOS 27.0; there `ExamineMenuAuditTests`, 13 tests, 11 passed and the two new audits failed; and the gap's test, which failed at the menu. Then with the branch's: build-for-testing, with no warning but the two known ones; there `ExamineMenuAuditTests`, `HybridSearchModeTests`, `SearchResultRouteTests`, `FacetMeaningModeTests`, `SearchViewTests`, `EditableContentKeyTests`, `ResearchGuideCoverageTests` and `CodingStandardsAuditTests`, 191 tests in 8 suites, passed; and on the iPhone 17 under 27.0 and the iPad Pro 13-inch (M5) under 27.2, each booted for it, the gap's test alone passed, then the whole `MeaningResultsSeamTests`, 4 tests, 4 passed. On the iPad, just booted, `v2`'s run stopped before the menu: the tap on Meaning had no hit point, so the question went out as keywords and listed nothing. In a job of its own from 18:33 to 18:35 UTC, a test of the suite first and then the gap's test on one boot, it failed there at the menu. Hygiene, seven of seven.
    - **The landing set,** at `258b444f` (tree `7ffe6b47`), this branch with L148's pushed head `6d5aedc4` merged in, in one `Scripts/heavy.sh` call from 18:49 to 19:13 UTC on 2026-12-17, under Xcode 27.3: build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; there `MeaningResultsSeamTests`, the gap's test alone and then the suite, 4 tests, 4 passed; on the same boot, the app removed first, the whole unit target, 9,607 tests in 1,214 suites, 9,590 passed and 17 skipped, none failing, two more than L148's set, the two audits this row adds; on the iPad Pro 13-inch (M5) under 27.2, booted for it, the gap's test alone and then the suite, 4 tests, 4 passed; the Mac build, with the two known warnings alone; and hygiene, seven of seven.
  - **TestFlight:** on iPhone and iPad, Facets opens over a Meaning search's results and over a ranking, from the binoculars menu, as on the Mac.
  - **Merged in before the landing set (2026-12-17):** L148's pushed head `6d5aedc4` (#2292), which held `v2` at `ed332f08` (#2291, L133's squash), as `258b444f`, at the orchestrator's word. The records conflicted where each row appends, the Amendment Log, the session log and the plan's decisions and rows' table, and took the other rows' lines first, in landing order. Outside this row's ten files the tree was L148's head's.
  - **At the head (2026-12-17):** `v2` at `846b1a26` (#2292, L148's squash) merged in as `ae298e01`. `v2`'s tree was L148's head's, which the landing set held, so outside `Planning/` the tree is the landing set's. The decisions are numbered 985 to 987.
  - **Owed after the merge:** the memory hub's record. No shared code changed, so no web edition note is owed.

### Wave 3

**L134. What a collection prints and links, and a send to Zotero** (#2217, #2219, #2221, #2228, #2249, #2241, #2254, #2277). Medium to large; shared code.
- **#2277 (decision 886):** a cited document's row in *Documents Cited, Not Included* links to its page, and a row of one page to the page's scan. The issue recommends leaving a row of several pages plain, and printing each address in the PDF. Both go to the owner with the rest.
- One row, so that the exports' pins (`CollectionRenderingTests`) are taken again once. The Zotero fixes and the change line are apart from the pins, and can be its first commits.
- **Asks the owner:**
  - for #2217, better words, or the kept passages printed again (an exception to decision 281);
  - the Persons Index's sentence (#2228), for which R12 offered one;
  - how a block whose name holds a comma reads in a list (#2249).
- **Shows:** the same collection printed from Chrome's engine and Safari's, as R12 did.
- **Record (2026-12-17, `claude/l134-collection-prints`).** From `v2` at `fafe77b3` (#2281), in the worktree `frosty-mcclintock-223e50`, on the owner's answers 592 to 596 (decisions 922 to 925, and 921, which went to them with 595). Commits: `d20ac1b4`, the Zotero send (#2241, #2254); `1f1de88f`, the two short names (#2221); `bb132f75`, the printed headings (#2219); `5043cb4a`, Documents Cited's links and the Persons Index's rule (#2277, #2228), which share their file and the suite that showed them first; `89865bc6`, a list whose item holds a comma (#2249); `188f41c5`, a file's kept passages (#2217); `1d36c534`, the three pins; `30de5656`, the send test's comment; `bfc025a9`, the manuals and EditableContent; `ab929bba`, the owner's answers 592 to 596; then this record; `7e5f385b`, which merges L135's head and numbers the decisions; the landing set's record; and `acef0c13`, which merges `v2` at `0ef3cb79` (#2282). Shared code changed, in `FRUSCoreKit/`, with no bundled file, no index version and no stored property.
    - **The Zotero send** (#2241, #2254). Both Zotero rows of the export sheet clear its last error, and the file route's offer, as they start, as an export does (decision 917). The key check holds the account's deadline from a `Backoff` on its answer, at most a minute, as a send's answer does (decision 916). The app's three sends make a client of their own each time, and the deadlines are the process's (`ZoteroBackoffDeadlines.shared`), so the key check's reaches the first send after it.
    - **The two short names** (#2221). The pattern takes a trailing range of days whole (decision 918). Every short name of the 553 manifest volumes was dumped before and after: two changed, `frus1955-57v15` and `frus1955-57v16`. The seven that keep a range of months on purpose are in the suite. `VolumeLabels.topic` is read by Chronology, Corpus Analytics' series by volume, Cross-Reference Analytics' heat matrix (`RankingChartLabels`), Browse's compilation view on the iPad, and Series Maps' cross-references; the Mac's document title and the cross-reference store read the tag alone. The commit's message names those two among the readers; it is mistaken there, and this record is right.
    - **The print** (#2219). `.section-heading` and `.prose-block` keep with what follows them in the collection's own print rules, `CollectionItemHTMLRenderer.printCSS` and the app's `frus-print.css` (decision 919). The reader's stylesheet is untouched. R12's two collections, *R12 L112* and the owner's of 52, printed to US Letter before and after, in Chrome headless and in WebKit by `WKWebView.printOperation(with:)`:
        - Chrome, before: 50 pages, *Tables* alone on page 23 and a heading at the foot of pages 10 and 23; and 236 pages, a block of the owner's text alone on pages 6, 20, 109, 161 and 232. After: 50 and 237 pages, none alone, no heading at a page's foot.
        - WebKit, before and after alike: 51 and 295 pages, none alone; one heading at a page's foot, *1946* in *R12 L112*, under the word cloud. The spacer that mended it in WebKit pulled a section's notes onto the word cloud's last page in Chrome, so it was not taken (decision 920).
    - **Documents Cited's links** (#2277, decision 886). A document's row links to its page, a row of one page to the page's, and a row of several pages to their volume's page, on the owner's answer 595 (decisions 921 and 925). A row of one page of a volume that numbers its pages afresh in each document stays plain. No reference in R12's index cites a page of a microfiche supplement, whose page addresses answer 404. The site answered 200 on 2026-12-17 to a HEAD request for a document's page in a supplement (`frus1961-63v07-09mSupp/d300`), a volume's page, a document's (`frus1961-63v06/d1`) and a page's (`frus1961-63v06/pg_315`); a broken reference's target answered 404, and the block leaves broken references out already.
    - **A list whose item holds a comma** (#2249): semicolons, one before the last *and*, on the owner's answer 592 (decision 922). It moves step 2's line after **All** or **None**, step 1's line under a template, and the outline's offer where its set holds such a block.
    - **The Persons Index** (#2228): its row says the rule where the rule leaves no one, in the editors' word, *tagged*, on the owner's answer 593 (decision 923). A collection whose editors tagged no one keeps its row.
    - **A file's kept passages** (#2217): they print whenever no highlight of the reader's is chosen, and the settings write the kit's rule, on the owner's answer 594 (decision 924).
    - **The gaps, shown first** (decision 183): the kit at `fafe77b3` with the row's tests, to 01:42:55 UTC: 70 tests in 5 suites, 10 issues: #2277 1, #2249 2, #2221 3, #2228 1, #2254 3. #2217's was the kit's own test of 1.1's rule, which held that "none chosen" with a file's passages prints nothing; #2241's is a test of the sheet's source in the app's target, which reads the tree it runs in, so a port of it read `fafe77b3`'s file: both routes failed its first check, one beginning `isExporting = true` and the other `let store = ZoteroAccountStore.shared`, and there was no `clearLastError()`.
    - **Files beyond the issues' own,** told to the orchestrator: `CollectionExporter.swift`, whose joiner every list of the collection's settings reads; `frus-print.css`, the app's copy of the print rules, which `CollectionPageRuleTests` holds to the kit's; and, among the tests, `ExportProofTests.swift` and `CollectionEditorTitleTests.swift`, whose step 2 test quotes the line.
    - **EditableContent:** 2 blocks added, 3 notes changed and 216 ranges re-pointed, all in `08-Reading-Research-Collections.md`, whose header now gives its 777 blocks (it said 772 where it held 775); and a bullet in the Amendment Log. **The proof** `collection-blocks.md` gains an eighth situation. **The pins** are taken again once (history 1.17 of `CollectionRenderingTests.swift`): each of the three HTML pages grows by 82 bytes, the print rule's line exactly, and the packages', BibTeX's and RIS's four hold. The fixtures' generated blocks are Sources & Archives and the Bibliography, given as rows, so #2277 and #2228 reach none of the seven.
    - **The manuals,** both: the Persons Index's rule, Documents Cited's links and the PDF's addresses, a file's kept passages, and the lists of blocks that name *Documents Cited, Not Included*.
    - **Captures:** none stale. Of the most cited documents in R12's index, none of the first 15 is in `frus1955-57v15` or `v16`; the chronology captures are on 1962; and the two collection captures, `macos/collections.png` and `ipad/collections-editor.png`, show the outline and the top of the preview, above any block; the Mac's shows a document's settings at *Summary only*, with no passages from a collection file.
    - **The development jobs,** each one `Scripts/heavy.sh` call through the side-row loop, in UTC:
        - to 01:42:55, the gaps at `fafe77b3` (decision 183), with every short name dumped: 70 tests in 5 suites, 10 issues, as intended;
        - to 01:46:41, every Zotero suite and `ChronologyVolumeLabelTests` with the first fixes, and the names dumped again: 116 tests in 11 suites, passed;
        - 02:20:03 to 02:22:21, the kit's build and the suites the collection's changes reach (`swift test --filter "Collection|ExportProof|ScreenProof|ReaderPage|Zotero|Chronology"`): 773 tests, 4 issues, all expected: the three pages' pins, and the proof `collection-blocks.md`, which it wrote again;
        - 02:35:42 to 02:48:38, on `bfc025a9` with nothing uncommitted: the package's whole `swift test`, 6,011 tests in 716 suites, passed, no proof written; build-for-testing on the iPhone 17 under iOS 27.0, 1,320 compile steps, with no warning but the two known; the unit suites the row reaches, 291 tests in 13 suites, passed, none skipped; `CollectionTemplateStepsTests`' step 2 test, passed in 26.7 s; and the Mac build, 779 compile steps, with the same two;
        - 03:49:10 to 03:50:29, after the owner's answers, the kit's suites they reach, twice under one lock (`swift test --filter "Collection|ExportProof"`): 585 tests in 93 suites. The first pass wrote the proof `collection-blocks.md` again, with *tagged*, its one issue, and the second passed;
        - two more were stopped while they waited, before either held the lock: the collection suites, queued at 01:51:20 and stopped at 01:54:39 for an edit, and the first of 02:20's, queued at 02:03:52 and stopped at 02:10:41.
    - **Before the landing set:** L135's head `8bbc2df7` (#2282, then in CI) was merged in as `7e5f385b`, since L134 lands after it. Three records files conflicted where both rows appended (the Amendment Log, the session log and the plan of record), and they keep both rows' entries, L135's first. EditableContent's `08-Reading-Research-Collections.md` and both manuals merged on their own, with every line either row added and none that either removed; all 2,066 ranged blocks hold their keys. The decisions were numbered 916 to 925 there, after L135's 907 to 915.
    - **The landing set,** at `7e5f385b` (tree `aa64cfc7`), this branch with L135's head `8bbc2df7` (#2282) merged in, from 04:00:26 to 04:21:20 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build, and `swift test`, 6,014 tests in 717 suites, all passed, with no proof written again; build-for-testing on the iPhone 17 under iOS 27.0, with the two known warnings alone; the unit target there, 9,505 tests in 1,201 suites, 9,488 passed and 17 skipped, none failed; the Mac build, with the same two; and hygiene, 7 of 7.
    - **At the head (2026-12-17):** `v2` at `0ef3cb79` (#2282, L135's squash) merged in as `acef0c13`. Its tree is L135's head's, which the landing set's tree already held, so the merge changed no file, and the code is the tested tree's: after the landing set only records changed, the plan and the session log. The Amendment Log, the session log and the plan conflicted where both sides add L135's entries, and took this branch's side.
    - **For the TestFlight notes:** "In a collection, *Documents Cited, Not Included* links each entry to history.state.gov, and the PDF prints each address." With the fixes, in one line: a collection file's passages print again when you uncheck your last highlight; the Persons Index says why it lists no one; a list of blocks no longer splits *Documents Cited, Not Included* in two; a collection's web page printed from Chrome keeps each heading with what follows it; two volumes' short names are no longer cut short; and a Zotero send clears its last error as it starts.
    - **Owed after the merge:** the web edition's note, on this row's pull request, and the memory hub's record.
    - **Merged** as #2283, `d6d1ae73`, a squash onto `0ef3cb79` (#2282, L135's) at 05:04:48 UTC on 2026-12-17, from its head `5170994d`, whose tree, `370703fa`, it keeps; auto-merge was off, and it closed #2217, #2219, #2221, #2228, #2241, #2249, #2254 and #2277. Recorded by L129, at its head.

**L135. The Mac's Collections window, and the first run** (#2220, #2233, #2238, #2240, #2267, #2268). Small to medium.
- **#2267 and #2268 (decision 885):** each graph window names its document, File ▸ New loses its two odd entries, and a damaged collection file's message shows once. `.commandsRemoved()` is untried.
- Walked in the check copy, with the first run in its last launch.
- **Asks the owner:** the first run's closing sentence on a device that already holds volumes (#2240).
- **Also meets:** the inspector column's *Done* closes the whole Collections window (L84's walk, twice in two; the 2026-11-15 review's MAC-11).

**L135's record, 2026-12-17.** Built on `claude/l135-mac-collections` from `fafe77b3`.

- **Each defect seen first,** in a check copy of `v2` at `fafe77b3` built on this Mac, with 298 volumes indexed (decision 183). Then the same steps over this branch, run from inside the copy by L125's driver, with the first run in the copy's last launch. The pictures and logs are kept for the owner in `~/Library/Caches/FRUS-Explorer/l135/walk/`.
    - **#2220:** with a project open, a blank band about 52 points tall lay under the line about other projects, over the *Contents* label and the first row. After: none, and the line's gray spans the window. With no project there is no line and no band, before and after.
    - **#2233:** with the inspector open, *Configure* broke to *Con-fig-ure* at 1,140 points and to a letter a line at 849. After: one line at 1,140, 900 and 849.
    - **#2267, the graphs:** two document graphs were both *Cross-References* in the Window menu. After: *Cross-References (1961-63 v5 · Doc 10)* and *Cross-References (1961-63 v5 · Doc 11)*, with the document drawn under the title. Recentered on Doc 9, by that node's button in the list VoiceOver reads, the window read *Cross-References (1961-63 v5 · Doc 9)* there and drew *1961-63 v5 · Doc 9* under its title; after *Go back*, *Doc 10* again.
    - **#2267, File ▸ New:** it listed *New New Project Window* and *New About FRUS Explorer Window*. After: *New Window*, *New Project Home Window*, *New Research Note Window* and *New FRUS Research Guide Window*. *File ▸ New Project…* and *Research ▸ New Project…* open New Project, and *About FRUS Explorer* opens its window.
    - **#2268:** one message showed, *Couldn’t Open Collection* without its reason, and nothing followed its *OK*. The owner, in 1.1, saw both. After: one message with its reason, *The data couldn’t be read because it isn’t in the correct format.*, which *OK* closes. The main window had declared two alerts on one error, and AppKit attaches one sheet at a time.
    - **#2238:** the choice drew about 326 points in 320, its right edge 2.5 points past the column. After: 367.5 points wide under the question, in a column of 488, with 120.5 to spare; the question on one line.
    - **#2240:** after *Skip*, the held sentence, in the copy's last launch, at 02:59 UTC.
- **Also meets, settled:** the inspector's *Done* closes only the inspector. L109 made it so (#2178, `90ca5d11`), and both walks confirmed it at the window's narrowest.
- **The iPad,** as decision 908 has it: the iPad mini in portrait, *Section defaults* on one line, and the inspector a sheet there. No document row was tried, since that iPad held no volumes, and no window narrower than the screen.
- **Checks during development,** under Xcode 27.3 on macOS 27.3:
    - The kit's build, and `swift test --filter FRUSCoreKitTests`: 3,864 tests in 476 suites, passed, once the first run's proof had been written with the new sentence.
    - On the iPhone 17 under iOS 27.0: 421 tests in 25 suites, every suite that reads a file the row changed, passed. After the subtitle moved into the graph view, 268 tests in 15 suites, every suite that reads either of the graph's views or the ranges that moved, passed.
    - `ConfigurePillSizeTests` over the button without its two modifiers fails in all four cases.
    - The Mac check copy built with no warning but the two known ones and one at `ModelContainer+FRUS.swift:331`, which the copy of `v2` gives too.
- **Found, and offered to the owner** as questions 602 to 604, in this order. None is taken in L135: the owner made all three a row of their own, L149 (answers 602 to 604, decisions 913 to 915).
    - The iPhone and iPad line about other projects (`CollectionListView.projectFilterBanner`) takes no width before its gray. Scoped to a project with no collection hidden, it has no spacer, so its gray would hug the text, centered over the list. Read, not seen.
    - File ▸ New's *New Project Home Window* and *New Research Note Window* open on *No Project Selected* and *No Note Being Composed*.
    - At the Mac's narrowest, 849 points, with the inspector open, the collection's preview column is a few letters wide.
- **Captures made stale, the owner's to retake:**
    - `Docs/screenshots/macos/collections.png`, the blank band: the Mac manual's §12.1, the Mac Quick Start, the website's Mac Quick Start (which loads it from `v2`), and the store's Mac frame `09-collections`.
    - `macos/cross-reference-graph.png`, the graph's title bar: §8.5, the README, and the store's Mac frame `05-cross-reference`. `macos/graph-save-corpus.png` and `macos/graph-save-visit.png` (§8.5) show it too.
    - No capture shows the Mac's first run.
- **At the head (2026-12-17):** `v2` at `fafe77b3`, which this branch already held, so nothing was merged in. No pull request landed before this row's, so its decisions stay 907 to 915.
- **The landing set,** at `306d4f19` (tree `b37a93fc`), from 03:06 to 03:25 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build; `swift test`, 6,004 tests in 716 suites, all passed, with no proof written again; build-for-testing on the iPhone 17 under iOS 27.0, which compiled nothing: no Swift had changed after development's build of the same source, whose only warnings were the two known ones; there the unit target, 9,493 tests in 1,199 suites: 9,476 passed and 17 skipped, none failed and none run again; the Mac build, which compiled, with the two known warnings alone; and hygiene, seven of seven. Only records changed after it: these two bullets, decisions 913 to 915 and L149's row.
- **Owed after the merge:** the web edition's note, on this row's pull request.
- **Merged** as #2282, `0ef3cb79`, a squash onto `fafe77b3` (#2281, L128's) at 04:12:20 UTC on 2026-12-17, from its head `8bbc2df7`, whose tree, `ed1162a6`, it keeps; auto-merge was off, and it closed #2220, #2233, #2238, #2240, #2267 and #2268. Recorded by L134, at its head.

**L149. Collections' project line fills its width on iPhone and iPad** (decisions 913 to 915; no issue). Small to medium; both platforms.
- **Three findings of L135's,** which the owner made one row (answers 602 to 604). Each is seen on screen before it's changed.
- **The project line, on iPhone and iPad** (913), read in the code and not seen: the line about other projects over the Collections list (`CollectionListView.projectFilterBanner`) takes no width before its gray. Scoped to a project with no collection hidden, it has no *Show All* and no spacer, so its gray would be only as wide as its words, centered over the list. Showing every project's collections, or with one hidden, a spacer stretches it across.
    - **Seen first,** on an iPhone and an iPad, scoped to a project, with no collection hidden and with one. If the gray already spans the list, the row says so before it changes anything.
    - **The Mac's fix:** `.frame(maxWidth: .infinity, alignment: .leading)` before its `.background`, as the Mac's line takes it (decision 907).
    - **A test,** as `MacCollectionsWindowSourceTests.theBannerSpansTheColumn` reads the Mac's line: the frame comes before the gray. It fails without the change.
- **File ▸ New's two empty windows, on the Mac** (914): *New Project Home Window* and *New Research Note Window* open on *No Project Selected* and *No Note Being Composed*. Both of L135's walks saw them.
    - **Shown first,** then the remedy goes to the owner, through the orchestrator, before it's built: take the two items out of the menu, as L135 did for New Project and About (decision 912), or make them open on something.
- **The Collections preview at the Mac's narrowest** (915): at 849 points with the inspector open, the collection's preview column is a few letters wide. Both of L135's walks saw it.
    - **Shown first,** then the row gives the preview a usable width there.
- **After L135,** whose fixes and tests it follows. L135's session builds it once L135 has merged.

**L149's record, 2026-12-17.** Built on `claude/l149-collections-follow-ups` from `0ef3cb79`. `v2` was merged in three times during development: L134's squash, `d6d1ae73` (#2283), at 05:42 UTC, with no conflict; L129's, `9d23b6a7` (#2284), at 06:11 UTC, whose decisions met L149's at the end of §0's, where L129's now come first; and `941e2062`, with L131's, L136's and L132's squashes (#2287 the last), at 12:26 UTC, whose decisions and session entries come before L149's too. L132 had taken the scene file's history line 4.49, so B's is 4.50.

- **Each finding seen first,** before anything changed. The pictures and logs are kept for the owner in `~/Library/Caches/FRUS-Explorer/l149/`.
    - **The project line (913),** on the iPhone 17 and the iPad mini (A17 Pro) under iOS 27.0, in a build of `v2` at `0ef3cb79`: as decision 952 gives it, in four states on each: every project's collections; scoped, with one collection hidden and the list empty; the same with a collection of the project's own; and scoped with nothing hidden, made by adding that collection to the seeded project and deleting the seeded one outside it. After, in a build of the branch at `0a41c045`, with the same steps: the gray spans the screen in all four states, on both. In the fourth it runs from one edge to the other, and at each edge its pixels match those of the states that always spanned, where before it was 113 to 608 of the iPhone picture's 721 pixels, and 282 to 615 of the iPad's 896. In the iPad's landscape, with nothing hidden, it spans the column from the sidebar to the screen's edge.
    - **File ▸ New (914),** in a check copy of `v2` at `0ef3cb79` built on this Mac, run from inside by L125's driver. File ▸ New listed *New Window*, *New Project Home Window*, *New Research Note Window* and *New FRUS Research Guide Window*. *New Project Home Window* opened *No Project Selected*, with no project and with one active (*L149 walk*, made with *File ▸ New Project…*), where *Research ▸ Project Home* (⌘⇧P) opened that project. *New Research Note Window* opened *No Note Being Composed*. The remedy went to the owner as question 615, with the pictures, and the owner kept L149's lean, *Take both out* (answer 615). After, in a copy built at `5eaf9bc9`, with the same steps: File ▸ New listed *New Window* and *New FRUS Research Guide Window*, with no project and with *L149 walk* active; Research ▸ Project Home opened *L149 walk*'s home; and in a document opened from *L125 one.fruscollection*, the Research panel's *Add Note* opened *New Research Note* beside it. Document ▸ Add Note… stayed disabled there: the copy runs in the background, where the app's menu commands see no key window. The menu command calls the same function as the panel's button. Then the "+" of each window's tab bar, sent as its action (`newWindowForTab:`) with no tab bar showing, opened a second window of its group with no value: *No Project Selected* and *No Note Being Composed* (decision 954). L149 didn't try the ways a researcher shows a tab bar: System Settings' *Prefer tabs when opening documents* set to Always, or AppKit's tab items, which it adds to the View and Window menus only as they open, so the driver's listing doesn't show them. The copy was handed back at 12:50:47 UTC with every preference as found and both date stamps at 78.
    - **Tabs (answer 629),** in the copy at `5eaf9bc9`, after the owner's answer, with a tab bar shown: as decision 955 gives it. Each walk started from the settled home and preferences, made its own project, and passed `-activeProjectId ""`; the *Prefer tabs: Always* walk passed `-AppleWindowTabbingMode always` as well, which no preference keeps. After, in a copy built at `5623c9e8`, with the same steps: Project Home and the note window had their tabbing mode disallowed and no tab group. Neither offered *Show Tab Bar*, the tab overview, or moving and merging tabs; `toggleTabBar:`, sent anyway, showed no tab bar; and the driver found no "+" in either window to press. With *Prefer tabs: Always*, the second project's Project Home opened in a window of its own. The main window and the document window kept *Show Tab Bar* and the tab overview. The copy was handed back at 13:10:30 UTC after the gap walks, at 13:57:33 UTC after these, and after each of the floor's measures, the last at 14:07:16, each time with every preference as found, no `AppleWindowTabbingMode` left, and both date stamps at 78. The token went back at 14:10:40.
    - **The preview (915),** in the same copy, with the inspector open on *L125 one.fruscollection*'s first document, narrowed from 1,100 points to the window's narrowest. As decision 953 gives it. After, in a copy built at `2452d2b2`, with the same steps and one more: at 1,100 and 1,050 points nothing changed. Asked for 1,000, 950, 900 and 500, the window stopped at 1,041, with the preview at 280 points: its notice on two lines, *Render All* whole at 86 points, the collection's own paragraphs about 28 characters a line (measured later, as decision 953 gives it), and *Show Parts* whole. Without the inspector the window stops at 621, with the preview at 280, and the inspector opens it to 1,041. The copy was handed back at 06:00:58 UTC with every preference as found and both date stamps at 78. After the owner lowered the floor to 263 (answer 630), in a copy built at `5623c9e8`, with the same steps: asked for 1,000, 950, 900 and 500, the window stopped at 1,024 points, with the preview at 263: its notice on two lines, *Render All* whole at 86 points, and *Show Parts* whole. Without the inspector it stops at 604, and the inspector opens it to 1,024. Then the preview's lines were measured in its web view, alike in three copies: the copy of `v2` at `0ef3cb79`, B's at 280 points, and this one. Decision 953 gives the figures. Each walk started from the settled home and preferences, and the copy was handed back as found after each.
- **Two of the findings' records, corrected.** 914 says both of L135's walks saw the two windows: they listed the two entries, and what the windows open on was read in the code (the orchestrator's note to answer 603). L149's walk is the first to open them. And 915's narrowest, 849 points, was L135's, before its own changes; on `v2` at `0ef3cb79` it is 829.
- **For rows that use the check copy:** its preferences are the shared domain's, which named another row's active project. A fresh home holds no such project, and the copy, not a release build, doesn't clear it (`ProjectAdminService.clearActiveProjectIfDeleted` runs in a release build only), so the Collections window's line read *Untitled Project*. L149's walks with no project pass `-activeProjectId ""` at launch, which leaves the shared domain as it was. Its first pictures, taken with that id, were set aside.
- **Manuals and EditableContent:** neither manual describes the line's width or the preview's, and neither names File ▸ New's two entries: the Mac manual's File row and its table of windows give only the routes that stay. Neither says anything about tabs for these two windows: the table of windows already gives the note window as one window per note, and the manual's one mention of tabs is a search result's *Open in New Window*, a document window, which keeps its tabs. So neither changed. EditableContent: ten ranges follow their keys, six for A and C and four in the scene file for B, and no text changed. The changes for 629 and 630 moved nine of them again, the scene file's four and five of C's in `08`.
- **Captures:** none made stale. No capture shows the iPhone's or iPad's list of collections, the Mac's `collections.png` is a window 1,440 points wide, where the floor doesn't bind, and no frame holds the menu bar.
- **Checks during development,** at `0a41c045`, in one `heavy.sh` run from 05:58 to 06:08 UTC: `build-for-testing` on the iPhone 17 under iOS 27.0, exit 0, with no warning but the two known ones; the two new tests over `v2`'s two files, where they fail (3 issues) and their suites' other 8 tests pass; and on the branch, 154 tests in 12 suites, all passing: the two suites, `AppSceneSourceTests`, six more of the collections' suites, `EditableContentKeyTests`, `CodingStandardsAuditTests` and `UnconstructedViewAuditTests`. The Mac copy built at `2452d2b2`, exit 0, with the two known warnings and the copy's own (its `FRUS_MAC_CHECK` branch, which nothing that ships compiles). After L129's merge, EditableContent's ranges were read again: none that cites a file L149 changed had moved. After the merge of `941e2062`, every range that cites a Swift file either side changed was read again, and none had moved.
- **Checks for B,** at `5eaf9bc9`, in one `heavy.sh` run from 12:36 to 12:46 UTC: `build-for-testing`, exit 0, with no warning but the two known ones; `AppSceneSourceTests` over the scene file at `961dc72f`, before B, where the new test's two cases fail (2 issues) and the suite's 3 other tests pass; and on the branch, 225 tests in 14 suites, all passing: the row's three suites, `EditableContentKeyTests`, `CodingStandardsAuditTests`, `UnconstructedViewAuditTests`, `MacToolbarWindowFitTests`, and seven that read the Mac's scenes (`SceneEnvironmentAuditTests`, `MacWindowFrontingTests`, `WindowSceneNameTests`, `MacSharedWindowTests`, `WindowTargetingTests`, `SceneAddressingTests` and `MacContinuationTests`). The Mac copy built at `5eaf9bc9`, exit 0, with the same warnings as before.
- **Checks for answers 629 and 630,** at `5623c9e8`, in one `heavy.sh` run from 13:45 to 13:53 UTC: `build-for-testing`, exit 0, with no warning but the two known ones; `AppSceneSourceTests` and `MacCollectionsWindowSourceTests` over the three files at `55ea68a1`, before the change, where the new tests' four cases fail (4 issues): both of the no-tabs test's cases, the hook's test, and the floor's, since 280 is more than 263; the two suites' other 12 tests pass; and on the branch, 227 tests in the same 14 suites, all passing. The Mac copy built at `5623c9e8`, exit 0, with the same warnings as before. After the walks, three comments that gave the eye's reading of the preview's lines took the measured ones, in as many lines, so no EditableContent range moved. At `c578d293`, with them, in one `heavy.sh` run from 14:24 to 14:28 UTC: `build-for-testing`, exit 0, with no warning but the two known ones, and the same 14 suites, 227 tests, all passing.
- **The landing set,** at `7587883c` (tree `c724f56a`), this branch with L145's head `b896003e` (#2288) merged in, on `v2` at `941e2062`, in one `heavy.sh` run from 14:34:58 to 14:59:09 UTC on 2026-12-17, under Xcode 27.3 on macOS 27.3: the kit's build, which L145's shared code calls for, in 8.5 s, and `swift test`, 6,029 tests in 718 suites, all passed, L145's own count, since this row adds no package test; on the iPhone 17 under iOS 27.0, `build-for-testing`, 528 compile steps, with no warning but the two known ones, then the unit target, 9,564 tests in 1,210 suites, 9,547 passed, 17 skipped and none failed, with no retry and no restart: 5 tests and 1 suite more than L145's landing set, which are this row's, and each of the five passed, both cases of the two that take arguments included; the Mac build, 705 compile steps, with the two known warnings alone; and hygiene, 7 of 7.
- **TestFlight:** "On the Mac, neither File ▸ New nor a tab bar's + opens an empty Project Home or note window anymore. The Collections window's preview keeps a readable width as you narrow the window. On iPhone and iPad, the gray band above your collections, which names your project, spans the list's full width."
- **At the head (2026-12-17):** `v2` at `4bc5432f` (#2288, L145's squash) merged in as `51b6a8ff`. Its tree is L145's head's, which the landing set's tree already held, so the merge changed no file, and the code is the tested tree's: after the landing set only records changed, the plan and the session log. The plan and the session log conflicted where both sides add L145's section and entry after L132's, and took this branch's side, which holds `v2`'s text word for word. The decisions are numbered 952 to 955, and #2288's Merged line is in L145's record.
- **Owed:** after the merge, the memory hub's record. No shared code changed, so no web edition note is owed. The two findings kept for after the release, the four Mac windows a tab bar's "+" may still open empty and the documents' text in the preview at its floor, wait for the owner's word on their issues' text.
- **Merged** as #2289, `1df2f286`, a squash onto `4bc5432f` (#2288, L145's) at 16:07:33 UTC on 2026-12-17, from its head `66dd1875`, whose tree, `c6bc49fed`, it keeps; auto-merge was off, and it closed no issue. Recorded by L130, at its head.

### Wave 4

**L136. Bars and titles on iPhone and iPad** (#2215, #2243, #2244, #2259, #2261). Medium, and partly unknown.
- **Cause first** for all but #2259.
- **#2243, the blank band:** the case to try is one volume's update with a document open. The `TabShellBanner` log has to be read at once: the iPad's sysdiagnose of the next morning held none of the app's lines.
- **Asks the owner:** the account banner's shorter line (#2259); and for #2215, whether the name shows once or twice with the sidebar, and which way the iPad was held.
- **Also meets,** in the same banner and the room kept for it: at accessibility sizes on a small iPhone it leaves 10 to 22 points for Search's results (the review's IPH-6); and an annotation layer's page ends under its top edge (L103).

**L136's record, 2026-12-17.** Built on `claude/l136-bars-titles` from `fafe77b3`.

- **#2261, a volume's title held to one line.** The cause: under iOS 27 the bar offers its centre item about one line's height, and draws the height the item takes. The title's limit of two lines is a ceiling, not a request, so the title took the one line it was offered.
    - **Shown first** by `VolumeBarTitleTests` over `fafe77b3`. On the iPhone 17 under iOS 27.0 it failed: the title view was 258 × 18.0 points against one line of 17.9, for a title 681 points long on one line. On the iPad Pro 13-inch (M5) under 27.2, upright, it passed as a control: the view was 681 × 18.0, one line holding the title.
    - **Built:** the title asks for the height of its lines (`fixedSize(horizontal: false, vertical: true)` in `TwoLineNavTitleView`, decision 942). A compilation's title, with its volume's name under it, keeps its one line. Over the fix, on the iPhone 17 the title view is 258 × 30.7 points, two lines, and this title's second line still ends in an ellipsis (*…Kennedy-Khrushc…*). By Core Text in the bar's font, which gives the device's 681 points for this title, 6 of the 553 titles fit two lines whole at that width, 140 more only if shrunk to 80%, and 407 don't; without the series' name, 325, 83 and 145. The words are put to the owner (question 614). All Volumes' Title list already files each volume by its distinctive words (`distinctiveTitleKey`), which an answer could reuse. On the iPad the title draws pixel for pixel as before; its element now reads 681 × 31.0.
- **#2244, Research's title over its column.** The cause: Research's two panes sit under one bar, which shrinks a large title by following one scroll view: the column's while nothing is chosen, and the category's list once one is. That list asked for a large title, so the column scrolled under a title that stayed put. 1.0 had the same, by reading: the large title dates from the tab's first version (`472a2eb15`, 2026-05-31).
    - **Shown first** by `ResearchColumnTitleTests` over `fafe77b3` on the iPad Pro 13-inch (M5) under 27.2. In run 2a the category's test failed in both representations. With *All Research Documents* chosen, the column's first row rose 140 points while the bar's *Research* stayed at y 89, over two rows. The control, with nothing chosen, passed: there the title rose from y 89 to 37 with the rows. The first oracle, in run 1, judged every *Research* in the bar and failed its own control: UIKit keeps a shrunk large title in the accessibility tree. The oracle judges only a title that stood still.
    - **Built:** the two panes take the inline title, as Browse's do (decision 941). With the fix both tests passed (run 2b). With the sidebar, the bar's *Research* sat inline at y 43 before the drag and after it, while the first row rose 123 points; with the floating tab bar the bar drew no title, as iPadOS draws none inline there (#1430). The two suites that cross the two panes' 820-point gate as the device turns passed on the iPad mini (A17 Pro) under 27.0, in Full Screen Apps.
- **#2259, the iCloud banner's line.** `SyncStatusBannerLineFitTests` draws the banner for each of its eight states at 375 points, as the app draws it and with its line limit lifted. Over `fafe77b3` it failed on one state alone, the account status CloudKit couldn't determine: 85.3 points tall unlimited against 69.3 as drawn.
    - **Built:** the owner's line (answer 597, decision 943), *The app couldn’t check your iCloud account. Make sure you’re online.*, under a new key, `cloudkit.account.couldNotDetermine.v2`, with an EditableContent block; the old key leaves the copy scan's coverage baseline, which goes from 596 to 595. With the new line the suite passes, all eight states (run 2a).
- **#2215, Browse's page names with the tab bar.** Not shown.
    - On the iPad Pro 13-inch (M5) under 27.2: at Default and at More Space, in portrait and landscape, with the sidebar and with the tab bar, a subseries's page named itself.
    - On the owner's model, the iPad Pro 12.9-inch (5th generation) under 27.2, by a scripted trial, since the simulator tool had no access to it: 24 shapes. In Windowed Apps, landscape and portrait at full size, and windows asked 1,180 down to 400 points wide, each in both representations; in Full Screen Apps, both orientations in both. The page named itself in every one: by its heading where the bar draws no title (the floating tab bar, and the sidebar in portrait), by the bar's title in a compact window, and by both with the sidebar in landscape and in windows 683 to 1,049 points wide. `BrowsePageNameTests`' subseries case passed there too.
    - The owner's two details are asked as question 611. The code is left as it is.
- **#2243, the blank band at the reader's foot.** Not shown, in nine setups, each one volume's update in place with a document open, the `TabShellBanner` log streamed at debug level as it ran.
    - On the iPad Pro 13-inch (M5) under 27.2: with the Local Only banner up, with the keyboard up, with that banner quieted (a temporary switch, since removed) so that the indexing banner closed to nothing, as on the owner's iPad, and in the owner's own display: More Space, landscape, the tab bar, Browse's two panes and the rail closed. The room followed the banner every time (155 → 53.5 and 155 → 0 points).
    - On the iPad Pro 12.9-inch (5th generation) under 27.2, the orchestrator's ask: in Windowed Apps the whole screen as launched, again after a drag to the corner, 685 points wide and 375 points wide; and Full Screen Apps as launched. Each time the banner rose (155, 176 or 63.5 points), gave way to the completion card (40.5 points) for its six seconds, and closed. The log matched the reserve to each (band 0.0), and with nothing up read room 0.0 every time it measured, in 32 room lines. The trial's own verdict said 40.5 points of band in the four windows: that was the completion card, which its probe doesn't see, with its last look inside the card's six seconds. In Full Screen Apps its last look came after the card, and the foot was back where it started (25.0 points). Run 2b read one window once more past the card, in Windowed Apps as launched. The reader's foot stood 20.0 points above the window's edge before the update, 175.0 with the banner up and 60.5 under the card, and 20.0 again from the card's close to the last look, six seconds on. The log's room followed it, 155.0, 40.5 and 0.0 points, with no band.
    - **Found:** the room check judged the room only while a banner was up, and wrote a room with none up as a debug line, which the log store doesn't keep. So the sysdiagnose of the morning after couldn't hold the band.
    - **Built, in a commit of its own that can be dropped** (the owner's answer 600, decision 944): each tab passes the shell's keyboard state to the banner's reserve (`tabShellBanner(keyboardIsUp:)`), and with no banner up and the keyboard down, any room below the tab's content is logged as L27's error, with every controller that holds a bottom inset. `TabShellBannerReserveTests` judges it by value and in a real host (8 tests, 8 passed in run 2b), and two mutations failed it: the room judged only while a banner is up, as before, and the keyboard's state left out of an update. On the 12.9-inch it was in the build in both runs, and logged no error in their 37 room lines. #2243 stays open until a sysdiagnose names the band; the PR's check list says what to send.
- **Also meets:**
    - **IPH-6,** the banner at accessibility sizes on a small iPhone: the iCloud banner (Local Only) is 69.3 points tall at 375 points wide at the default size, 91.0 at xxxLarge, 104.3 at AX1, 184.3 at AX3 and 240.0 at AX5, its line held to two lines; on one line, 53.3, 68.0, 77.3, 145.3 and 189.0; with no limit, 69.3, 114.0, 158.3, 379.3 and 699.0. Asked of the owner as question 622, with these figures: a row of its own, or to leave as it is.
    - **An annotation layer's page under the banner's top edge (L103)** is settled: decision 552, the owner's answer 256, from L110's measurement. The last row rests 20 points above the banner once the page is scrolled, and `TabShellBannerClearanceTests`' People tagged scenario guards it. Nothing is owed.
- **Captures made stale:** `Docs/screenshots/ipad/research.png`, the App Store's and the marketing page's iPad *Keep track of your research* (`06-keep-track`), which shows the large *Research* over the column, with the tab bar floating. With the fix that title isn't drawn there. No documented iPhone capture shows a volume's page.
- **For the TestFlight notes:** "On iPhone, a volume's title in the bar now takes two lines instead of one; on iPad, Research's title no longer stays over its list as it scrolls; and the iCloud banner's line fits an iPhone SE."
- **Checks:** the row's suites ran over its code on December 17, on the devices their rows name. On the iPad Pro 13-inch (M5) under 27.2, `ResearchColumnTitleTests` passed 2 of 2, `ResearchSidebarSelectionTests` 2 of 2, `VolumeBarTitleTests` 1 of 1 as a control, and `ResearchReadingStaysInTabTests` 1, with 2 skipped as its row says. On the iPhone 17 under 27.0, `VolumeBarTitleTests` passed 1 of 1, and 134 unit tests in seven suites passed, for the banner's lines and its reserve, the copy scans and EditableContent's keys; Research's suites passed or skipped as their rows say. Two mutations of the reserve's judgment each failed `TabShellBannerReserveTests`. On the iPad mini (A17 Pro) under 27.0, in Full Screen Apps, in a build of the tree as committed, the two suites that cross Research's 820-point gate passed: `ResearchReadingStaysInTabTests` 2, with 1 skipped, and `ResearchReadingDepthTests` 1 of 1, twice. The depth test's first run, the first test on a new simulator, failed at its first tap, before any turn, where a new simulator's first launch indexes the seeded volume. The landing set, at `45edb467` (tree `224cd253`), this record's merge of `v2` at `0d0af88b`, ran from 08:21 to 08:40 UTC on 2026-12-17 in one `Scripts/heavy.sh` job under Xcode 27.3 on macOS 27.3: the build for testing on the iPhone 17 under iOS 27.0, with no warning but the two known ones; the unit target, 9,528 tests in 1,204 suites, 9,511 passed and 17 skipped, none failed; the Mac build, with the same two warnings alone; and the hygiene check, 7 of 7. No kit build and no `swift test`, since the diff names no package input.
- **At the head (2026-12-17):** `v2` at `0d0af88b` (#2285, L131's squash) merged in as `45edb467`, the landing set's commit. The three records files that conflicted kept both sides, `v2`'s rows first. One conflict git didn't see: L131 and L136 each deleted an entry from the copy scans' `coverageBaseline` and lowered its ceiling from 596 to 595 by the same edit, so the merge sets it to 594, the list's count, as the scan requires. #2285's Merged line is in L131's record.
- **Owed:** the owner's answers to questions 611 (#2215) and 614 (#2261), if they're still open at the merge; #2243's sysdiagnose, the next time the band appears; and after the merge, the memory hub's record. No web edition's note is owed, since the row changes no shared code.
- **Merged** as #2286, `89395e4d`, a squash onto `0d0af88b` (#2285, L131's) at 09:37:22 UTC on 2026-12-17, from its head `fe23fa48`, whose tree, `89cc153c`, it keeps; auto-merge was off, and it closed #2244, #2259 and #2261. Recorded by L132, at its head.

**L137. Figures that don't say what they show, and a label in its ring** (#2239, #2245, #2246, #2265). Small to medium.
- **#2265 (decision 885):** in a Cross-References figure made on an iPhone, a document's label starts above its ring. The label's layout learns how large the ring is drawn.
- **Asks the owner:** for #2239, whether *Distinctive* leaves front matter out on the device, or the bundled reference counts it too. The second changes `CloudVectorsGenerator`, whose run the Office's release makes anyway, so that change lands before R15. It also asks for #2245's sentence.
- **#2246 starts from its cause,** on macOS 27.2.1, with a small chart that has a trailing annotation.

**L137's record, 2026-12-18.** Built on `claude/l137-figures` from `ed332f08` (#2291, L133's), in the worktree `busy-pike-485e4a`. `v2` was merged in once during development: L151's squash, `5455d98a` (#2293), as `2429085b`, with no conflict.

- **Commits:** `07be24bc`, #2265's test; `b55f3772`, #2265's change with its tests and EditableContent; `0d50dce5`, #2239's test; `350bdae8`, #2245's test; `2429085b`, the merge; `18efdcd3`, #2245's test naming its two widths' type, as it must to compile; `cbda8a2b`, #2239's change with its tests, both manuals and EditableContent; `428385c8`, #2245's change with its tests, the UI suite's tap, both manuals, the UI runbook and EditableContent; `ad89ec36`, what the first dev runs found of #2239's (the export's proof, two suites' planted clouds, a scan's needle and a two-key block's range); `17fb1aac`, the figure's row as measured; `0ac09ed8`, the Amendment Log and `05-Analytics.md`'s count of its blocks; `09d704be`, the UI suite's runs in its runbook entry; and these records.
- **The gaps, shown first** (decision 183), each by a test that failed on the code before its change:
    - **#2265:** `SeriesViewsPhoneTests.aFiguresLabelsKeepOffTheRings`, 12 issues at `07be24bc`, over `v2`'s code at `ed332f08`: at the iPhone 17's graph (402 by 377.67 points) and with a document's card (402 by 290.67), and the iPhone SE's (375 by 245.5) and with a card (375 by 177), a label lay 10.0 points above its document, inside a ring of 13.5, 17.5 to 18.0, 21.0 and 29.5 points.
    - **#2239:** `DistinctiveSeriesCountTests.frontMatterAndChapterNotesAreLeftOut`, 2 issues at `350bdae8`, before #2239's change: a volume's Distinctive ranked *proclamation*, from its President's message, and *armistice*, from a chapter's note.
    - **#2245:** `SeriesViewsOffscreenTests.eachLineSitsUnderItsStrip`, 36 issues at `18efdcd3`, with `v2` at `5455d98a` merged in, at the figure's rows (1,120 points) and an iPhone 17's (370) alike: words over the 1860s' strip from 2.5 points under its top; each of the eight lines between two strips 12.5 points under the strip above and 11.5 over the strip below, to the words' ink; and no line under the 1940s'.
- **#2265, a label in its ring** (decision D-L137-1): the kit's `SeriesGraph.LabelLayout.place(_:in:avoiding:markerDiameter:)` takes the ring's diameter in the frame's points, and the app passes it from the renderer when it draws rings. After: the labels stand 18.3, 22.6, 26.0 and 34.5 points above their documents at the four graphs, 4 points clear of each ring. At the screen's 12-point ring the numbers are the old ones, so the screen doesn't move.
- **#2246** (decision D-L137-2, the owner's answer 650): closed as the system's, with the owner's line. The app's code is unchanged.
- **#2239, Distinctive** (decisions D-L137-3, D-L137-4, D-L137-5 and D-L137-8; the owner's answers 652, 654 and 655): the word cloud's one pass counts the scope's documents that the app's bundled list names in a tally of their own (`WordCloudResult.series`), and Distinctive ranks it (`KeynessCloud.rank(distinctiveOf:…)`); Frequency counts everything the scope holds, the same word for word. A volume the list doesn't name counts the pages the index numbers outside its front matter (`IndexingPipeline.numberedPageKeys(among:)`). Two refusals are new: a scope of the whole series (`wholeSeries`) and one of no document (`noSeriesDocuments`). A count kept from before is counted again once where the list loaded. The reference and `CloudVectorsGenerator` are untouched, and nothing is regenerated.
- **#2245, the Timeline** (decisions D-L137-6 and D-L137-7; the owner's answer 651): a decade's line sits 4 points under its strip and the next decade starts 10 points after it; the busiest day's mark keeps a lane of 10 points over the strip. Under a scope, a decade with none of the scope's documents reads *No document in scope placed in this decade*. The figure's rows are 85.5 points apart, from 81, within the 88 `height(rows:)` gives each.
- **Files:** the kit: `Semantic/SeriesGraph.swift`, `Analytics/WordCloud/WordCloudScope.swift`, `WordCloudCount.swift` and `KeynessCloud.swift`, `Analytics/Export/WordCloudAnalyticsExport.swift`, `Search/IndexingPipeline.swift`. The app: `Semantic/Map/SemanticMapRenderer.swift`, `Semantic/Series/SeriesGraphView.swift`, `SeriesChronologyView.swift` and `SeriesChronologyRaster.swift`, `Analytics/WordCloud/WordCloudView.swift`, `WordFrequencyService.swift` and `BundledKeynessBaseline.swift`. The tests: `SeriesMapsRulesTests.swift`, `KeynessCloudTests.swift`, `SeriesViewsOffscreenTests.swift`, `WordCloudTests.swift`, `WorkingCorpusCloudTests.swift` and `CountCopyTests.swift`, and, in the UI target, `SeriesMapsViewsTests.swift`. The export's proof, `Docs/EditableContent/Proofs/word-cloud.md`, which `ExportProofTests` wrote.
- **The word cloud's stored counts in the tests:** `WordFrequencyServiceStampWiringTests` and `WordCloudDiskAfterIndexChangeTests` plant clouds that carry the series' tally, as every count the service makes with the list does, so a case that expects a recount gets one for its own reason; a new case, `cloudWithoutTheSeriesTallyIsRecounted`, drives the recount of a cloud without it, from disk and from memory, each half with its control. The first dev run found them: the service, counting with the list in the test host, counted the planted clouds again, and seven cases failed.
- **EditableContent:** 5 blocks added in `05-Analytics.md`, in the owner's words, and `emptyDecade`'s symbol renamed; 50 ranges re-pointed; the file's header and the README recounted (498, stale since L126, to 507); a bullet in the Amendment Log.
- **The manuals:** both manuals' Word Cloud paragraph on Distinctive (what it counts, and in a volume the Office publishes after this version), and the Timeline figure's alt text, the line now under the 1960s' row.
- **The UI tests:** `SeriesMapsViewsTests` taps a decade at its strip's middle, 34 points under the row's top; its runbook entry says so, with the runs below. Its row in `.claude/rules/ui-tests.md` is unchanged.
- **Captures it makes stale** (the owner's): `macos/series-chronology` and `ipad/series-chronology`, which both manuals and the website's tour show; `macos/crossref-analytics-ranking` (#2246), already on the retake list; and `ipad/word-cloud` and `macos/word-cloud`, Distinctive over *Soviet Union 1945-1950*, whose count and words may move.
- **Shared code,** no index version and no new stored property: `swift build --target FRUSCoreKit` and `swift test` in the landing set, and the web edition's note after the merge.
- **For the TestFlight notes:** "The Word Cloud's Distinctive counts a scope's documents alone, as its reference does; on the Timeline, each decade's line sits under its own strip; and in a Cross-References figure made on an iPhone, a document's label keeps clear of its ring."
- **Checks during development,** under Xcode 27.3 on macOS 27.3, each one `Scripts/heavy.sh` call, by its suites' type names and with its counts read back:
    - #2265's change, at `b55f3772`, from 20:04 UTC on 2026-12-17: the kit's 3,891 tests in 478 suites passed, and 6 unit suites named, 93 tests passed.
    - Both of the others' changes, at `428385c8`, from 22:06 UTC: the kit's 3,902 tests in 479 suites, 1 issue, the word cloud's export proof, which the run rewrote with the new line; the unit target's 69 suites named, 541 tests, 9 issues: seven word-cloud cases whose planted clouds had no series' tally, the wiring scan's needle and a two-key block's range. All fixed in `ad89ec36`.
    - At `0ac09ed8`, from 23:28 UTC: `swift build --target FRUSCoreKit` clean, and `swift test --filter FRUSCoreKitTests` 3,902 tests in 479 suites passed, no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, with only the two known warnings; the 69 suites, 542 tests passed, none skipped or failed. The figure's rows measured 85.5 points apart of the 88 each is given. The Mac build (`FRUSExplorerMac`, Debug), at 00:02 UTC on 2026-12-18, 784 compile steps, with only the known warnings; `Scripts/check_repo_hygiene.py`, all 7 checks passed.
    - `SeriesMapsViewsTests` at `0ac09ed8`, from 00:00 to 01:32 UTC on 2026-12-18, each device named by its id: the iPad Pro 13-inch (M5) (`6F46E6FA…`), iOS 27.2, in Windowed Apps, each case alone on a fresh boot, the views 1 of 1 (98 s, its tap at the strip's middle opening the day's card), the cluster 1 of 1 (37 s) and the narrowed window 1 of 1 (67 s); the iPhone 17 (`80CF0F18…`), iOS 27.0, 3 tests, 2 passed (89 s, 28 s) and the narrowed window's skipped; the iPhone SE (3rd generation) (`0D979960…`), iOS 27.0, 3 tests, 2 passed (98 s, 31 s) and the narrowed window's skipped. `09d704be` adds these runs to the suite's runbook entry; hygiene, 7 of 7 again.
- **Owed:** after the merge, the web edition's note, since the row changes shared code, and the memory hub's record.

**L138. Source Explorer's two letters and a despatch** (#2255, #2258). Small.
- **#2258 spends no National Archives quota:** the offline `REPARSE_COUNTRY_ROLLS` is taught to read a roll's place as well as its dates. The file it writes, `central-files-index.json`, owes `swift test` and the unit target.
- **Also meets:** 31 of the index's 6,654 country-series rolls still carry one date (9) or two in the wrong order (22), and so answer for days outside their span. L105 brought them down from 561.

**L146. Two faults the web's accessibility audit found** (#2274, #2275). Small to medium; shared code.
- **In pages the app draws too:** the live preview's *Untitled section* at 3.5:1, under WCAG's 4.5:1; and the reader's classification chip, whose `aria-label` sits on a plain span, at 85% of its note's size, never wrapping. At Medium on an iPhone 17, 50 documents' pages scroll sideways.
- **Reproduced in the app first:** neither issue was.
- **Pins:** the reader's eight heads, and the collection's `everything`, `plain` and `preview`. **After L134,** which takes the collection's pins again too.
- **Owes:** VoiceOver on the chip, by hand in R14's device pass; and after the merge, a hand-over to the web edition, which each issue drafts.

**L147. The reader's rail opens the three Series Maps and a week of Chronology** (#2272, #2276). Medium; both platforms.
- **The owner's two features** (decision 886). *On the Map* offers the Timeline and Cross-References maps as well as Meaning. A new tile opens Chronology on the week either side of the document's date: "what else was happening", in the owner's words, "or similar".
- **Asks the owner:** the tile's words, and whether the three maps are one tile with a choice or more tiles.
- **Owes:** both manuals' §4.2 and their mentions of On the Map; the EditableContent blocks of its strings; and the owner's retake of `ipad/research-rail.png` and `macos/research-strip.png`.
- **After L131,** whose Chronology the tile opens.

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

**Once it is finished,** if the Office still hasn't published, the orchestrator puts one more question to the owner: whether all, some or none of the rest of the copy strategy goes into 1.1.1 too (decision 859).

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

**L142. The UI tests and their runbook, and the harvest tool's check** (#2091, #2193, #2247, #2248, #2251, #2252, #2253, #2266). Medium; test code and documents.
- **#2266 (decision 885):** `harvest_embeddings.py` counts the volumes the store already holds before it skips its check, and its README gives EmbeddingGemma 2's settings. Until then, R15 leaves `VOLUMES` unset (`New-Volume-Release-Plan.md` §4.2).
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

**R14. The candidate, 1.1.1.** It starts when every row before Wave 6 has merged and the owner has decided about Wave 6, or when the owner says. If they take it, R14 follows L144, or the last copy row they then add (decision 859), and the notes and *What's New* say that the first launch re-indexes and how long that takes.
- **The version number is put to the owner then:** "probably" 1.1.1, in their words. The build takes the next free number, 1866 unless 1.1 needs one first.
- **The bump,** by `CLAUDE.md`'s list: the build and version, the README and its mirror, both TestFlight notes (what changed since 1.1, with the fixes in one line), the debug symbols and the CloudKit schema's stamp.
- **First, the rule that leaves the Office's notices for documents not yet released out of About the Series' source notes,** unless R15 or an earlier row has written it (decision 906, the owner's answer 581). `SourceProvenanceIndexGenerator` counts each as a note that cites nothing: 696 when L128 counted them, 397 in `frus1981-88v16` and 299 in `frus1977-80v27`, all under *Other / Unclassified*. A small rule with its test, in a commit of its own. The fifth file below is made with it, and R14 measures what it moves in the chart, its texts and its pictures.
- **Then the five archival files, unless R15 has made them** (decisions 904 and 906, the owner's answers 572 and 581). About 22 minutes of the lock, with no keyed harvest and no index version. The tools already read a note's class by its volume's year (decision 905, which the owner kept), so the step only runs them. L128 made them on 2026-12-13 from the corpus the app ships, and the figures here are that run's, before the rule above.
    - **Two runs of the release runbook's `chain.zsh`** (its §10d), from the repository's root. `<volumes>` is the corpus as the app's files were made from it, and `CACHE_DIR` names the main checkout's `.cache/volume-sources` (the runbook's step 6).
        - **To see that the corpus hasn't moved:** `<scratch>/chain.zsh <volumes> <scratch>/out FRUSExplorer/Resources <corpusCommit> shipped manifest sources`. Both files come out as bundled, byte for byte.
        - **The five, in this order:** `<scratch>/chain.zsh <volumes> <scratch>/out FRUSExplorer/Resources <corpusCommit> <yyyy-MM-dd> authority usage flow external provenance`. The usage, flow and external files read the authority that the first step has just made.
    - **What comes out:** 3,978 collections (from 3,977). Of 264,736 source notes (from 264,598), 76,341 name a collection (76,140) and 196,266 a class (193,192). The list of classes has 11,122 rows (11,041): 672 old spellings go and 753 new ones come. 362 classes are listed for the first time, and those that fill more than one row go from 301 to 47. The 47 stand so in the app's own index too, by a dot or a hyphen in another place (`711.21` and `71.121`) or by case. In About the Series' sources, 89 notes in 17 volumes join the central files, 83 of them from *Other / Unclassified*.
    - **In the same commit:** `collection-authority-report.txt`, at the repository's root, and the proof `Docs/EditableContent/Proofs/archival-analytics.md`, which its suite writes again. Neither label table owes a run. All 753 new spellings are decimal; the letter-led ones, which `subject-numeric-labels.json` is measured against, are the same 1,952; and `decimal-class-labels.json` is made from the National Archives' manuals alone.
    - **Tests to measure again:** two, from a run of the package's 5,966 tests over these five files on 2026-12-13. `ArchivalAnalyticsTests`' source notes of 1948 to 1960 go from 60,019 to 60,127, and `ExportProofTests` writes the archival proof again. The unit target's own suites that read these files check rules and floors, which the new files keep; R14's own unit run settles it.
    - **Texts that quote the old figures,** by the runbook's step 20c: both manuals (3,977 collections), four rows of the Agentic Analysis Guide's §14.11, the generators' runbook and the launch kit.
    - **Pictures that print them:** four of the manuals' on the iPad (Browse ▸ Archives three times, and Archival Analytics), and two on the Mac (Archival Analytics, and Source Explorer). Only the last is in the store and on the website: it says *Cited in 98 volumes*, which becomes 99. The owner decides whether to take them again.
    - **The website:** the tour's 264,598 source notes become 264,736 (the runbook's step 20b). The owner approves the figure and pastes the page.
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
| **The shard push (the owner's)** | Before R15's landing set, under a tag, and never to `main`. L128's change is taken (answer 570), so each version finds its own file. | The same |
| **The semantic map** | Laid out again, and its region names read by the owner (D-2). Last time 47 documents replaced 221 of 570 label terms. | The same |
| **Series maps** | Drawn again, after the map | The same |
| **Counts in text** | The documents' count, wherever the manuals, the guide and the website state it | Those, and "553 volumes" in the listing and on the website |
| **Subjects and people** | Taken if the Office's exports have them, and left to a later version if not (D-4, #1696) | The same |
| **The notice** (L133) | Its note names the chapter, and offers the update | It names the volume, and offers the download |

- **If R14 hasn't yet, the rule for the notices comes first** (decision 906, answer 581): the Office's notices for documents not yet released leave About the Series' source notes before its files are made.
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
- **On path A, one check before the release:** on one device with the version to be released, the app is opened afresh and a new document is found by meaning (the runbook's D-c4). Nothing is pushed on the day, since L128.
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

### Found by L132, to be filed as an issue after 1.1.1's submission: (c)

- **Title:** On the Mac, a volume's page keeps its old contents after Keeping Current updates the volume
- **Found:** by L132, reading the code at `v2` `941e2062` on 2026-12-17. Not seen in the app. The Mac, under macOS 26.0 or later; L132's check copies ran under macOS 27.3.
- **Steps:**
  1. On the Mac, open a volume in the Corpus Browser that is downloaded and indexed, and that the Office has corrected since.
  2. In Settings ▸ Library ▸ Volumes & Storage, under Keeping Current, click **Check for Corrections**, then the volume's **Update**.
  3. Look at the page once the update's download and indexing end.

  Without a correction upstream, a stand-in in a check copy ends the same way: open the page, put another revision of the volume's file in place by hand, then click the volume's **Re-index** in Volumes & Storage. `frus1952-54v09p1` from before 2026-10-09 lacks the 47 documents the Office restored that day, so its two revisions differ.
- **Expected:** once the update's indexing ends, the page reads its contents again: *Loading contents…*, then the updated contents.
- **Actual:** the page keeps the contents it read before the update until it's opened again.
- **In 1.1?** Yes. 1.1's page read its contents again only when its volume became indexed, and L132 kept that rule.
- **Cause:**
  - An update downloads the file again and indexes it again (`enqueueDownload(entry, force: true)`, `FRUSExplorer/Settings/KeepingCurrentModel.swift:243`). The transfer writes over the file in place, so the file never goes away. The Mac's **Re-index** runs the same pass (`FRUSExplorer/Settings/MacVolumesStorageHub.swift:1046`).
  - A finished pass adds the volume to `AppState.indexedVolumeIds`, which already holds it (`markVolumeIndexed`, `FRUSExplorer/App/AppState.swift:3017–3020`). A volume leaves that set only when it's removed. So nothing the page reads changes.
  - While it shows the contents, the page acts only when the file comes or goes, or when the volume becomes indexed (`FRUSExplorer/Browser/CorpusVolumePresence.swift:108–110`). It applies that rule in `follow(from:to:)` (`FRUSExplorer/App/MacCorpusBrowserWindow.swift:1524`), called from its observer at `:1416`.
  - L132's test `anUpdateInPlaceKeepsTheContents` pins today's behaviour (`FRUSExplorerTests/CorpusBrowserFollowsTheLibraryTests.swift:146–152`).
- **Fix:** `AppState` counts the finished indexing passes over each volume, in `markVolumeIndexed`. The page's presence carries its volume's count, and the rule reads the contents again when the count moves. About 40 lines and 2 tests; `anUpdateInPlaceKeepsTheContents` then expects a reload.
- **Why it matters for 1.1.1's timing:** it matters most when the Office adds documents to a published volume, as §3 expects for `frus1981-88v16`'s Argentina chapter. A reader who updates the volume with its page open doesn't see the new chapter there until the page is opened again.
- **Timing:** after 1.1.1's submission (answer 624).
- **Records:** answer 624 ("File all four", 12:50:06 UTC on 2026-12-17); L132's #2287 (`941e2062`), which fixed #2230 in the Corpus Browser. No earlier issue among the 36 open on 2026-12-17 at 13:04 UTC. Related: #2243, the iPad's reader during an update in place from Keeping Current, a different point.

### Found by L132, to be filed as an issue after 1.1.1's submission: (d)

- **Title:** On the Mac, a volume's page stays on *Downloading…* after Cancel All stops its download
- **Found:** by L132, reading the code at `v2` `941e2062` on 2026-12-17. Not seen in the app: seeing it needs a real download. The Mac, under macOS 26.0 or later. The iPhone's and iPad's page isn't affected: it leaves *Downloading…* when the volume leaves the queue (`FRUSExplorer/Browser/VolumeView.swift:218–222`).
- **Steps:**
  1. On the Mac, open a volume in the Corpus Browser that isn't on the Mac, and click **Download Volume**.
  2. While it downloads, in Settings ▸ Library ▸ Volumes & Storage, click **Cancel All**, then **Cancel All Downloads**.
  3. Look at the volume's page.
- **Expected:** the page goes back to **Download Volume**, as it does when a download fails, and as the iPhone's and iPad's page does.
- **Actual:** the page reads *Downloading… Indexing will begin automatically when the download completes.*, with nothing downloading, until it's opened again.
- **In 1.1?** Yes, since L20 (#1920) added Cancel All. 1.1's page left *Downloading…* only when the file arrived or a failure was recorded.
- **Cause:**
  - **Download Volume** puts the page on *Downloading…* (`phase = .downloading`, `FRUSExplorer/App/MacCorpusBrowserWindow.swift:1549–1551`; the view at `:1654–1662`).
  - The page leaves it when the file is in place and out of the queue (`FRUSExplorer/Browser/CorpusVolumePresence.swift:103–104`), or when a failure is recorded (`MacCorpusBrowserWindow.swift:1424–1428`). A cancel is neither.
  - `cancelAll()` reports each volume it takes out of the queue as cancelled (`FRUSExplorer/Downloads/DownloadManager.swift:478–495`). `AppState` hears that and does nothing with it (`case .cancelled: break`, `FRUSExplorer/App/AppState.swift:1460–1461`).
  - Leaving the queue can't be the signal: a failed attempt leaves the queue while it waits for its retry (L20's note, `MacCorpusBrowserWindow.swift:1419–1423`).
- **Fix:** `AppState` counts the cancels for each volume, in `recordDownloadOutcome`'s `.cancelled`. A page on *Downloading…* goes back to **Download Volume** when its volume's count moves. About 25 lines and 2 tests. Only the tests show it, unless the owner allows a real download.
- **Timing:** after 1.1.1's submission (answer 624).
- **Records:** answer 624 ("File all four", 12:50:06 UTC on 2026-12-17); L132's #2287 (`941e2062`), which fixed #2230 in the Corpus Browser; L20's #1920, which added Cancel All. No earlier issue among the 36 open on 2026-12-17 at 13:04 UTC.

### Found by L132, to be filed as an issue after 1.1.1's submission: (e)

- **Title:** In Edit Scope, the Add Volumes… list keeps showing a volume's old download and index state
- **Found:** by L132, reading the code at `v2` `941e2062` on 2026-12-17. Not seen in the app. The Mac, the iPhone and the iPad, under macOS or iOS 26.0 or later: the file is shared. The Mac opens Edit Scope in the Corpus Browser (`FRUSExplorer/App/MacCorpusBrowserWindow.swift:380`), and the iPhone and iPad from a scope in Browse (`FRUSExplorer/Browser/ScopeBrowseView.swift:696`).
- **Steps:**
  1. Start a volume's download, for example from its page.
  2. Open a scope's **Edit Scope**, then click **Add Volumes…**.
  3. Leave the list open until the volume's download and indexing end.

  On the Mac, or on an iPad with two windows, removing a volume in Settings while the list is open shows it too.
- **Expected:** the volume's row shows it downloaded, then indexed. The Corpus Browser's All Volumes list does so since L132.
- **Actual:** the row shows the download, since the rows also read the queue. It doesn't show the index once indexing ends, until the list is opened again. A volume removed elsewhere keeps its marks.
- **In 1.1?** Yes: `ScopeEditorView.swift` is unchanged since `1.1-release`.
- **Cause:** the list's rows ask the disk and the index themselves (`FRUSExplorer/Browser/ScopeEditorView.swift:226–227`). Nothing the list observes changes when a volume is indexed or removed: it observes only the queue (`:228`).
- **Fix:** ask `AppState.isVolumeDownloaded(_:)` and `AppState.isVolumeIndexed(_:)` (`FRUSExplorer/App/AppState.swift:1501`, `:1512`), as L132 made the Corpus Browser's list do (`MacCorpusBrowserWindow.swift:726–727`). Small, by L132's estimate, since 624 gave no size: two lines, and a pin beside L132's in `CorpusBrowserFollowsTheLibraryWiringTests`.
- **Timing:** after 1.1.1's submission (answer 624).
- **Records:** answer 624 ("File all four", 12:50:06 UTC on 2026-12-17); L132's #2287 (`941e2062`), which fixed #2230 in the Corpus Browser. No earlier issue among the 36 open on 2026-12-17 at 13:04 UTC.

### Found by L132, to be filed as an issue after 1.1.1's submission: (f)

- **Title:** On the iPad, Browse may keep showing a volume's old download and index state
- **Found:** by L132, reading the code at `v2` `941e2062` on 2026-12-17. **Not checked on a device**, as #2230 says of its first two faults on an iPad with two windows. The iPad with two windows, under iPadOS 26.0 or later. The same reading says an iPhone moving between the Settings and Browse tabs may show it too, also not checked. The Mac has no Browse (`FRUSExplorer/Browser/BrowserView.swift` is iOS only), and its Corpus Browser is #2230's, which L132 fixed.
- **Steps:**
  1. On an iPad, open the app in two windows. In one, open Browse at a subseries that lists a downloaded, indexed volume.
  2. In the other, remove that volume in Settings ▸ Library ▸ Volumes & Storage.
  3. Look at the first window's row. Then put the volume back, index it, and look again.
- **Expected:** the row loses its download and index marks when the volume is removed, and gains them again when it comes back. The Mac's Corpus Browser does so since L132.
- **Actual, by reading:** the row keeps the marks it had until it's drawn again, by scrolling it away and back or opening the list again. A finished download is drawn, since the rows also read the queue. With Browse showing downloaded volumes only (**Show downloaded volumes only**), a removed volume would stay listed.
- **In 1.1?** Yes: `BrowserViewModel.swift`, `CorpusView.swift` and `SubseriesView.swift` are unchanged since `1.1-release`.
- **Cause:**
  - Browse's rows ask the disk and the index through the view model (`FRUSExplorer/Browser/BrowserViewModel.swift:701–703` and `:859–862`), at `FRUSExplorer/Browser/CorpusView.swift:275–276` and `FRUSExplorer/Browser/SubseriesView.swift:93–94`. The downloaded-only filter does too (`BrowserViewModel.swift:605`, `:638`).
  - Nothing in Browse observes `AppState.indexedVolumeIds` or L132's `volumeFilesGeneration`. The rows observe only the queue (`SubseriesView.swift:95`).
- **Fix:** first see it on an iPad with two windows. Then the reads ask `AppState.isVolumeDownloaded(_:)` and `AppState.isVolumeIndexed(_:)`, as L132's did. The view model holds the download manager and the pipeline, not `AppState` (`BrowserViewModel.swift:525`, `:546`), so its two reads would be handed `AppState`'s. Small once seen, by L132's estimate, since 624 gave no size.
- **Timing:** after 1.1.1's submission (answer 624).
- **Records:** answer 624 ("File all four", 12:50:06 UTC on 2026-12-17); L132's #2287 (`941e2062`), which fixed #2230 in the Corpus Browser; #2230's line on the iPhone and iPad. No earlier issue among the 36 open on 2026-12-17 at 13:04 UTC.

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

All 61 open at 22:37 UTC on 2026-12-12. Two have been closed since (decision 854). The rows' own work found five more faults, filed on 2026-12-13 on the owner's word (answer 583, "File all five"): #2264 to #2268. That made 64 open. Seven more were filed from 2026-12-14 to 2026-12-16, five by the web edition's sessions at the owner's request and two by the owner: #2271 to #2277. The owner placed all twelve on 2026-12-16 (decisions 885 to 887). They are last in the table. **Wrong**: the app states something that isn't so. **Broken**: something doesn't work, or can't be reached. **Looks**: it reads or looks wrong, and nothing is lost. **Ours**: no reader meets it. **New**: a feature, or speed.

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
| #2264 | A saved search's *+N since last run* is wrong between two devices with different volumes | Wrong | L145 |
| #2265 | In a Cross-References figure made on an iPhone, a label runs into the ring around its document | Looks | L137 |
| #2266 | Nothing. The tool that makes the search-by-meaning files skips its safety check when it is given only new volumes | Ours | L142 |
| #2267 | On the Mac, two documents' graphs have the same name, and File ▸ New lists odd ones | Looks | L135 |
| #2268 | A collection file that can't be read shows its message twice, once with no reason | Looks | L135 |
| #2271 | Nothing yet. Once the web edition ships as *FRUS Explorer for Teams*, the app's import screen, the manuals and the guide should call it that | Web | The web edition's own sessions (§4) |
| #2272 | *On the Map* in the reader's rail opens only the Meaning map | New | L147 |
| #2273 | Nothing in the app. The web edition can't make the export sheet's tally | Web | The web edition's own sessions (§4) |
| #2274 | In Collections' live preview, *Untitled section* is too faint to read easily (3.5:1) | Looks | L146 |
| #2275 | A screen reader may skip the classification chip's label, and a long marking runs off an iPhone | Looks | L146 |
| #2276 | Nothing leads from a document to what else happened that week | New | L147 |
| #2277 | *Documents Cited, Not Included* lists documents with no link to them | New | L134 |

---

## 6. After 1.1.1

**Wave 6, the re-index batch,** if the owner leaves it out of 1.1.1. It goes to the next version whole, since a re-index should be spent once.

**Waiting on someone else:** #1696 (the Office's subject export).

**Features, when the owner wants them.** If the Office hasn't published by January 1, 2027, they are named in Wave 6's question (decision 850): #1723; the iCloud switch (decision 264, `iCloud-Sync-Switch-Assessment-2026-11-28.md`); what Waves 7 and 8 and the Collections design offered and did not take; Accessibility Nutrition Labels, which the owner left unpublished for 1.1 (decision 842); and A14, A15, A18b and A19.

**Studies:** the days two presidents share (decision 617, the owner's words); the accessibility sweep (the 2026-11-25 plan's §5, P2); and the rest of the copy strategy, Copy-6 beyond the main paths and Copy-7 (decision 503). The last can come sooner: if Wave 6 is finished before the Office's next release, the owner can fold some or all of it into 1.1.1 (decision 859). It takes with it about a dozen strings that close a quoted name with the period or comma outside the closing mark, where decision 622 sets it inside (decision 930), at these lines as of L129: `FRUSCoreKit/Search/ResultSelectionCopy.swift` 179, 181, 245, 247, 251 and 272; `FRUSCoreKit/Collections/CollectionScreenCopy.swift` 55 and 57; `FRUSExplorer/Export/ResearchDataExportView.swift` 793 and 795; `FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift` 2884; and `FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift` 1232. A search for the form also finds L129's working-corpus sentence in `SearchScreenCopy.swift`, which sets its mark through `SemanticMapPlateScope.insideQuotes`. With them goes 1.0's refusal sentence (`search.error.refusedQuery`, `FRUSExplorer/Search/SearchModels.swift:569` as of L129), whose first example no longer leads to it (decision 931): “This query has nothing it can search for: for example, it only excludes words, or its groups are nested too deeply. See Search Tips for what a search needs.”

**The unfiled findings,** about 80 of them, in the 2026-11-25 plan's §5 (its lines 4015 to 4372). They include the 2026-11-15 review's 35 smaller ones. This plan's briefs take those that sit in a row's files. For the rest, one reading row after 1.1.1 checks each against the code and brings the owner a list to file or drop, as was done on 2026-12-12 for 1.1's.

---

## 8. What only the owner does

- **Before the first row starts:** the orchestrator's mandate. Renewed on 2026-12-13 (decision 857).
- **For 1.1:** releasing each platform once Apple approves it, done on 2026-12-13; then the website's six pastes, done the same day (§9).
- **As rows reach them:** the sentences and choices in §1's fourth column, one at a time, each read with real values.
- **Once every row before Wave 6 has merged, or on January 1:** whether 1.1.1 takes Wave 6 (decision 850).
- **Once Wave 6 is finished, if the Office hasn't published:** whether all, some or none of the rest of the copy strategy goes into 1.1.1 (decision 859).
- **On or after January 1, 2027, whichever version is out:** the promotional text on both version pages, and Home's paste. First a session changes "165 years" to "166 years" in the repository's copies: Home's headline and lead, and the listing (answer 512). The app doesn't say it.
- **Once 1.1.1 is done and checked, if the Office hasn't published:** whether it waits (decision 851).
- **For 1.1.1:** the version number; TestFlight's archives, uploads and tags; the device pass; the map's region names; the shard push; and App Store Connect.
- **Keep until R14 has used it:** `~/Library/Caches/FRUS-Explorer/r11/`.
- **Whenever they like:** deleting R12's test leftovers, and the iPad's sysdiagnose in Downloads, which has been read (the owner's checklist, §5); and archiving R11's session from the sidebar.

---

## 9. Records

- **Merged** as #2262, `914354a5`, a squash onto `906b6915` (#2209, R12's device pass of 1865) at 01:00:51 UTC on 2026-12-13, from its head `42ca41cc`, whose tree, `abb07f75`, it keeps; it closed no issue. A and B passed on the pull request (B in 47 minutes), and C is skipped on pull requests. It changes documents under `Planning/` alone, so no landing set ran: the two conditions of the one test that reads the plan were checked by a script at `42ca41cc`, and C runs that test in `v2`'s push run 49048764913. It landed during the freeze on the owner's "Merge it now" (answer 563, decision 856). Merged with the skill's `bin/merge-on-green.sh`. Recorded by R13, at its head.
- **`v2`'s CI passed at `914354a5`:** run 49048764913, on the merge's push, finished at 02:06:50 UTC on 2026-12-13 with no rerun, A in 16 s, B in 49 min 27 s and C in 1 h 5 min 52 s. C passed all 9,392 tests in 1,186 suites, the plan-of-record test among them.

**In this plan's pull request:**
- **New:** this plan.
- **Moved to `Completed/`:** `Plan-Of-Record-2026-12-05.md`. Its head is marked superseded in one paragraph. Before the move it took R12's Merged line, `v2`'s CI on `906b6915`, R12's cleanup, R13's record as far as it goes with decisions 832 to 844, and the issue each finding became. So its lines after decision 831 have moved down.
- **Pointers updated:** `Completed/README.md`, with the move's entry; the head of `Completed/Plan-Of-Record-2026-11-25.md`; `App-Copy-Strategy-2026-12-04.md`; `Cross-Platform-UI-Adversarial-Review/STATUS.md`; and the status line of `UI-UX-Adversarial-Review-2026-11-15.md`. Dated records are left as they were written.
- **The session log:** an entry at the end of `DEVELOPMENT-PLAN.md`.

**R13's record, from the submission to the release.** The submission itself is in `Completed/Plan-Of-Record-2026-12-05.md`, under R13.
- **Approved by Apple** within about a day of the submission, on both platforms.
- **Released by the owner on 2026-12-13,** by hand and to everyone at once. Apple's public page dates iOS at 21:48:59 UTC and macOS at 21:49:14, and the owner told R13 at 21:49:50 ("1.1 is released"). Apple's lookup still gave 1.0 at 21:51:11. By 21:54:54 it gave 1.1 in all 21 countries asked. So `v2`'s freeze (decision 510) is over, and this pull request is the first after it.
- **The public page holds what the owner approved,** read at 21:55 UTC for iPhone, iPad and Mac: the name, the subtitle, the promotional text, the description and What's New, character for character, and the 25 screenshots in their order, pixel for pixel.
- **Its iPhone screenshots are the 6.3-inch set the owner uploaded,** not the 6.9-inch one scaled. So the next version needs both, which the entry sheet's §4.1 couldn't tell.
- **The website's six pastes** went up on 2026-12-13, after the release. R13's session made them in the Claude app's Browser pane, on the owner's word ("Yes, paste them", 22:08:52 UTC) and with the owner signed in. Each box was checked whole against its file before it was saved, and each public page was read back whole by 22:27 UTC: Support `3b6e41a5`, the quick starts `30390e2f` and `5fb73ee8`, Home `25a52140`, and the tour's two blocks `df39873c` and `b3025a02`. With Privacy's of 12 December, every page is 1.1's. Nothing on the site loads `Planning/website-drafts/tour/img/` now, so it can go in a later change.
- **The shard push:** nothing waited.
- **The web edition's pin:** its own sessions move it to `1.1-release`. Nothing was posted.
- **The owner's answers since this plan was written,** 564 to 566, are decisions 857 to 859. The lines they change: *In brief*, where the answers are kept, *The queue*, decision 850, Wave 6, R14, §6 and §8, and the head of `App-Copy-Strategy-2026-12-04.md`. R13 took no decision of its own, so the next is 860.
- **Its pull request** also brings three things to the repository:
  - the App Store kit as it was submitted: `Planning/Store-Listing-Draft.md`, `Planning/app-store-connect/paste/` and the entry sheet, with two App Review notes where there was one;
  - Home's new question (843);
  - `LICENSE`, with Apache's own text (855): apache.org's copy, with the appendix's one copyright line reading `Copyright 2026 The FRUS Explorer Contributors`.
- **Merged** as #2263, `4386c547`, a squash onto `914354a5` (#2262, this plan) at 22:57:20 UTC on 2026-12-13, from its head `307bbc2f`, whose tree, `40f6f9ec`, it keeps; it closed no issue. A and B passed on the pull request (B in 50 min 34 s), and C is skipped on pull requests. It changes documents, `LICENSE` and `Planning/app-store-connect/build_paste.py`, and no app code, test or bundled file, so no landing set ran. Recorded by L124, at its head.

---

## 10. How this plan was checked

- **The issues:** all 61 read whole. The 166 file-and-line citations in them were checked by script at `906b6915`: each file exists and reaches the line, and the code named is there. The first five issues' causes were then read in the code (#2210 to #2214). The other causes are as the issues give them, so each row shows its defect first.
- **No build, test or app was run.** This plan changes documents alone.
- **The Office's pace and the corpus's state** were read from its history at `e971439bc`, and its 553 volumes' texts compared with the vectors' raw store. No document differs.
- **The bundled catalogue** matches the corpus: 553 entries for 553 files over 20,000 bytes, and no size differs.
- **The notice (L133)** rests on the app's code, read at `906b6915`. Nothing of it has been built or tried.
- **One live plan:** `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` reads the plans at `Planning/`'s root, and fails unless exactly one lacks the superseded marker. This file must never hold that marker's text. A pull request's CI doesn't run that test, so a script repeated its two conditions, and both hold.
- **At its head,** at 00:09 UTC on 2026-12-13: `v2` still stood at `906b6915` with no other pull request open, 59 issues were open, and the Office's `master` still stood at `e971439bc`.
