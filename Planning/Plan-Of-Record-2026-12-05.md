# Plan of record — from 2026-12-05: the rest of 1.1

**Base:** `v2` @ `d8fe7403` (2026-12-05, #2170's merge: L100, the last row of the plan before this one). The tree reads version 1.1, build 1864, the third early build: uploaded for both platforms on 2026-12-04 and tagged `build-57` at `d9037ea8`. 1.0 (1861) has been in every storefront since 2026-11-22. Index **v77**, 553 volumes. `v2`'s CI passed at `d8fe7403`: A, B and C, run 47546608935, 1 h 0 m. No pull request is open. 30 issues are open (§3 places each). The Office of the Historian has published no new volume. The corpus's one change since its release 1.1.5 (`216cdb764`, 2026-11-02) is a correction: `HistoryAtState/frus#477`, merged 2026-12-04 as `e971439bc`, which rewrote `volumes/frus1917-72PubDip.xml` (+357 −378).

**Status: LIVE — the plan of record from 2026-12-05.** It holds only what is left of 1.1. The owner asked for it: "in light of the existing plan of record's sprawl, the new planning session should consider writing a new plan of record with my decisions and prioritizations for the rest of the 1.1 work" (decision 500). The owner chose a new plan over a revision of the old one (also decision 500). The owner answered this plan's questions one at a time on 2026-12-05 (decisions 502 to 512).

The plan before it is `Completed/Plan-Of-Record-2026-11-25.md`, marked superseded in its head. It is the record of decisions 145 to 498, of rows L26 to L103, and of the three early builds of 1.1, 1862 to 1864. This plan cites it for that history and for its §5 backlog, and does not copy them. Its R10, the Office's next volume, is not part of 1.1 any more (decisions 499 and 507).

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **1.1 no longer waits for the Office's release** (decision 499). The freeze starts on the owner's word once the work below has merged (decision 510).
- **The early rows are the tone and clarity strategy's first steps** (decision 501). Copy-1 builds proofs and a baseline. Copy-2a, the voice trial, shows the owner the voice applied to the app's existing text before the guide is adopted. D2, the voice, is already taken: all six of Appendix A's choices (decision 502).
- **If the trial shows the rules work,** Copy-2 to Copy-5 are 1.1 rows, and so are Copy-6's main paths (decision 503). They land as each is ready, alongside the fixes (decision 506). D1 and D3 to D5 are put to the owner before the rows that wait on them (decision 509).
- **Wave 11: ten rows of fixes,** L104 to L113, from all four groups the owner chose (decision 504):
  - wrong data;
  - broken features;
  - accessibility;
  - small polish and features;
  - plus #2145, a faster re-index, which lands only after a device run (decision 505).
- **No row bumps the index version or adds a stored property to a `@Model`.** A row that finds it needs either stops and asks the owner.
- **One corpus row, R10c,** takes in `frus1917-72PubDip`'s correction (decision 507). A later correction before the freeze is taken the same way. A new volume waits for the update after 1.1.
- **Then the release:** R11 (the freeze, the checklist, the release candidate, T3), R12 (its device pass) and R13 (submission).
- **The calendar is arithmetic, not a promise.** Pace from the last plan:
  - a row takes 2 to 6 hours to develop;
  - its landing set takes 20 to 25 minutes under the lock;
  - check B takes about 45 minutes per pull request;
  - pull requests land one at a time, about one an hour at best.

  The fix rows could all merge in about four working days. The copy rows wait on the owner's reviews (the trial, D1, D3 to D5, each pilot), which adds about a week and a half. So the freeze would come around 2026-12-15 to 12-17, and submission around 2026-12-18 to 12-22. App Review ran slowly from 20 to 26 December in 2024.

---

## 0. Decisions, and the rules that still bind

**Decisions carried.** Decisions 1 to 498 keep their numbers and their text where they are:
- 1 to 83 in `Completed/Plan-Of-Record-2026-10-14.md`;
- 84 to 125 in `Completed/Plan-Of-Record-2026-10-21.md`;
- 126 to 144 in `Completed/Plan-Of-Record-2026-11-15.md`;
- 145 to 498 in `Completed/Plan-Of-Record-2026-11-25.md`.

Code comments and `CLAUDE.md` cite decisions by number across plans, so this plan continues the numbering at 499 and never restarts it. A row drafts its decisions after `v2`'s last and renumbers them at its head.

The owner's answers are numbered separately, in the orchestrators' answers file (`Owner-answers-2026-11-29.md`, side-session notes). They run 1 to 199 so far. Each decision below names its answer.

### The owner's direction of 2026-12-05, given to the last orchestrator at handover

499. **1.1 no longer waits for the Office of the Historian's release** (answer 185, the owner's own word, unasked, at 15:17:03 UTC): "version 1.1 no longer waits for the office of the historian release." This replaces the Office's half of decision 148. Decision 148 was one update, 1.1, "when both are done": the Office's next volume taken in, and the Collections overhaul built. It also removes the freeze's wait for R10 (the old plan's §1, *When the Office publishes*). The freeze starts on the owner's word (decision 510).

500. **A new plan of record for the rest of 1.1** (answer 186, the owner's own word, unasked, the same message): "in light of the existing plan of record's sprawl, the new planning session should consider writing a new plan of record with my decisions and prioritizations for the rest of the 1.1 work." Asked by the planning session, the owner chose "New plan (Recommended)" over a revision of the 2026-11-25 plan (answer 194, at about 18:26 UTC). This file is that plan.
    - The 2026-11-25 plan is marked superseded in its head and moved to `Completed/`.
    - The orchestration skill's path to it is fixed in the same change.

501. **The tone and clarity strategy's steps up to and including the voice trial are early rows; the rest is a 1.1 priority if the voice rules work** (answer 187, the owner's own word, unasked, the same message): "if the voice rules work effectively, then implementing the tone and clarity strategy will be a priority for 1.1. the planning session should make the steps up to and including the voice trial early rows in the updated/new plan."
    - It answers `App-Copy-Strategy-2026-12-04.md`'s D6 on a condition. The strategy had recommended Copy-1 whenever the owner liked and the rest as a short wave after 1.1.
    - It adopts the voice trial (Copy-2a, §1). The owner suggested the trial at 15:02:32 UTC: "that could be a useful way for me to confirm the voice decisions, as applied, will actually advance my goals". It sits between D2 and Copy-2.

### The owner's answers of 2026-12-05, to the planning session

Asked one at a time with AskUserQuestion, after the session's report. Each was the recommendation unless it says otherwise.

502. **D2, the voice: all six of Appendix A's choices** (answer 188, at about 18:21 UTC): "All six (Recommended)", over taking them one at a time, leaving contractions open, or more detail first. The six:
    - the reader is a researcher (a historian, student, teacher, journalist or analyst) who knows what FRUS is, but not how the app works inside;
    - write to "you";
    - contractions on screens and the website, and none in exports a reader may quote or print;
    - American spelling;
    - digits with commas for every count the app computes, and words for numbers that structure a sentence ("three ways");
    - "the app" on screen, "FRUS Explorer" in text that leaves the app, and never "we".

    The voice trial tests these six with Appendix A's rules. The owner's rulings in the trial may still amend Appendix A before Copy-2 merges it.

503. **How much of the strategy goes into 1.1 if the trial shows the rules work** (answer 189): Copy-2 to Copy-5 whole, and Copy-6 on the main paths only. The main paths are Search, the reader, Collections and the first run. The rest of Copy-6, and Copy-7, come after 1.1. The owner chose "2–5, Copy-6 main paths (Recommended)", over all of Copy-2 to Copy-6 (submission into January) and exports only.

504. **Wave 11 takes all four groups of fixes** (answer 190, a multiple choice): "Wrong data", "Broken features", "Accessibility" (each marked recommended) and "Small polish and features". §1 places each issue and finding in a row. Not offered in that question, and not in 1.1:
    - #2088, the Mac list's short first scroll;
    - L76's finding, d322's range, whose clean fix is an index bump;
    - §5's accessibility sweep;
    - the large features (§4).

505. **#2145, two parsers for a launch's re-index on devices with about 6 GB of memory or more, with a device run** (answer 191): "Yes, with device run (Recommended)", over "After 1.1". The row is L111.
    - It builds a memory gate and compares the full index table by table with one parser's.
    - It lands only after a whole-library run on an iPhone and an iPad shows that peak memory holds.
    - If that run fails, the row waits for after 1.1.

506. **Copy alongside the fixes** (answer 192, the owner's order; not the recommendation). The order:
    1. Copy-1 and the trial come first.
    2. Copy-2 to Copy-5 then land as each is ready, interleaved with Wave 11's fixes, rather than after them.
    3. Copy-6's main paths come with them.
    4. Polish and small features come last.

    The owner was offered "Fixes, then copy (Recommended)" (wrong data, broken features, accessibility, #2145, then the copy rows, Copy-6, polish), "Accessibility first" and "Tell me more". Among the fixes, this plan keeps that recommended order: wrong data, then broken features, then accessibility, then #2145. §1's table is the landing order, and what is cut first if the freeze comes early is read from its foot.

507. **Corrections taken in before the freeze; new volumes not** (answer 193, the owner's choice of "Corrections only", over "Take both in (Recommended)" and "Neither"; it answers answer 185's question).
    - `HistoryAtState/frus#477`'s correction to `frus1917-72PubDip` is taken in as R10c.
    - A later correction that arrives before the freeze is taken in the same way, one at a time with the queue paused (D-5).
    - A new volume the Office publishes before the freeze waits for the update after 1.1.

508. **Wave 10's rows' own choices are kept as built** (answer 195): L98's 459–460, L97's 461–467, L99's 468–470, L96's 471–474, L101's 476–478, L100's 481–488 and 498, L103's 490–491 and L102's 493–496. That is 34 decisions. The question said 37, a miscount; the ranges it named are these. Nothing changes in the app, and R12's walks still check each on a device.

509. **D1 and D3 to D5 after the trial** (answer 196). Each is put one at a time before the row that waits on it:
    - D1 (what a plate carries) before Copy-3;
    - D3 (how strict the checks are) before Copy-4;
    - D4 (EditableContent's future) and D5 (cadence, and who drafts) before Copy-5.

510. **The freeze starts on the owner's word** (answer 197). There is no date. The orchestrator tells the owner when every chosen row has merged, or earlier if a cut looks likely.

511. **The new orchestrator merges this plan's pull request** (answer 198) once its mandate is set:
    - it checks the plan-of-record test's two conditions by reading the files (§5);
    - it merges on green with `merge-on-green.sh`.

512. **GitHub deletes a merged pull request's head branch** (answer 199): the repository's *Automatically delete head branches* is on, set by the planning session with `gh api` and read back true. A session's local branch is not deleted.

### L106's, 2026-12-05

*Two choices L106 made building its row, each the owner's to keep or change (§2), and the owner's answers 213 and 214 on the two findings it put to them. Numbered after R10c's 513 (#2172), which merges first.*

514. **L106: the kit's two Chronology makers take the zone their dates are made in, the process's by default** (the row's own choice, the owner's to keep or change, §2). `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)` and `makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)` take `timeZone: TimeZone = .current`, and a bucket key's first moment in a zone is public (`ChronologyGrouping.bucketStart(forKey:in:)`).
    - The app passes `rangeTimeZone`, the device's zone at each read (decision 493).
    - The default keeps every caller that passes no zone where it was, the web edition's among them.
    - A section's and a bar's label reads its key in GMT, which skips no day, so it names its key's day whatever zone the date is made in.
    - Not taken: a zone with no default, which would change the code of every caller for a value most of them have no reason to name; and a key's moment fixed in GMT, which would stand each bar part of a bucket off wherever the chart is drawn in another zone.

515. **L106: a change of the device's zone makes the chart's dates again in the new zone, and nothing is loaded again** (the row's own choice, the owner's to keep or change, §2). `ChronologyViewModel.deviceTimeZoneChanged()`, which L102's screen calls on `NSSystemTimeZoneDidChange`:
    - makes the chart's two ends again from the loaded days and granularity (`chartDomain(startISO:endISO:bucket:in:)`, `loadedViewBucket`);
    - makes each section's and bar's first moment again from its key (`ChronologyDateGroup.redated(in:)`, `ChronologyChartBucket.redated(in:)`, kit).

    The screen bins each bar in a calendar of that zone, passed with its date (`chartCalendar`). With no calendar passed, Swift Charts bins a dated bar in the process's own calendar, which the environment's does not change and which need not be the zone the chart's dates are made in: a probe drew one bar in a process set to New York's zone, and it stood over New York's day with the environment's calendar Tokyo's, Los Angeles' or unset; passed Tokyo's calendar, it stood over Tokyo's day whatever the environment's. A later chart of dates made in a chosen zone meets the same rule. Every date the chart draws is then made in the device's zone at the time, as L102 makes the pickers' (decision 493).
    - Not taken: *Show* run again on the change, which costs a query and could change what the list holds if the index has changed since the load.
    - Not taken: the chart left in the zone of its load, with its calendar and its axis held there. It draws the same bars, but keeps a second zone beside the device's for as long as the chart is open.

516. **L106: a removal in Volumes & Storage flushes Corpus Analytics' counts in memory too** (answer 213): "Yes, take it", at 20:19:07 UTC on 2026-12-05, to L106's finding (a). `DownloadedVolumesListModel.removeVolumes(_:in:context:remeasure:)` awaits `CorpusAnalyticsService.invalidateCache()` beside the word cloud's flush (#2104), once each volume's index rows are gone, as the end of a volume's indexing does. Shown first by `CorpusAnalyticsMemoryAfterRemovalTests`.

517. **L106: Chronology's chart draws its bars at the unit of the last load until *Show*** (answer 214): "Yes, take it", at 20:34:04 UTC on 2026-12-05, to L106's finding (b). `ChronologyViewModel.chartUnit` is the granularity the last load bucketed the bars by (`loadedViewBucket`), and before a load the pickers' range's, by the sections' own rule. `ChronologyView.chartUnit` reads it, where it measured the pickers' dates, so moving From or To past 366 days without *Show* drew the loaded days a month or a year wide. Shown first by `ChronologyChartZoneTests.theChartDrawsAtTheLoadedUnit`, a reading of the screen's source.

### Rules that still bind

The 2026-11-25 plan's *Rules carried* (its §0, at its line 883) still bind, as amended here:
- **The queue** is the orchestrator's, under the mandate the owner sets with it (skill §1). The last mandate was "I merge on green": the orchestrator squash-merges once A and B pass, the pull request holds `v2`'s head, and its session recorded its Mac runs. It is the model, but it must be given again (`project_orchestrator_merges_on_green.md`).
- **One session per row**, started from this plan, with a brief (§1).
- **A row shows its defect first** (decision 183): a failing test, or the defect seen in 1.0 (1861) or 1.1 (1864), before it changes anything. A claim that does not hold is reported, and the row goes on without it.
- **A candidate is offered, not taken** (decision 183). A finding a row makes stays in §5 of the 2026-11-25 plan's form, here §3, until the owner's word.
- **No index-version bump and no new stored property on a `@Model` without the owner's word.** 1.1 carries index version 77. Production holds every 1.1 field (decision 311). A new field would reopen `CLAUDE.md`'s CloudKit gate, with a deploy that is the owner's alone, and Production is append-only.
- **Scoped tests while developing; the landing set owes the rest:** `swift build --target FRUSCoreKit` and `swift test` where the diff names package input, build-for-testing with the OS pinned, the full unit target (`-only-testing:FRUSExplorerTests`), the Mac build and `Scripts/check_repo_hygiene.py`, in one `Scripts/heavy.sh` call.
- **The freeze** (decision 129's shape): from R11's start until R13, `v2` takes only what the checklist and the device pass send back. The queue also pauses for R10c and for any later correction (decision 507). A pull request from the web edition waits likewise.
- **Manuals** are edited where a row changes what they describe, and keep the *AI Generated* notice (decision 94).
- **A test that pins specific language is an advisory reminder** (decision 9). The copy rows will meet many such tests: each is brought to the new text in the same change, with the reason written where the test is.
- **The web edition:** `CLAUDE.md`'s four rules. A row that changes shared code runs `swift build --target FRUSCoreKit` and `swift test`, and posts the hand-over as a comment on its pull request after the merge. The last mandate let that one posting go without asking.
- **The EditableContent range gate stays exact.** A row that moves lines in a cited Swift file re-points the ranges.
- **App copy, until Copy-2 merges:**
  - every row writes copy by D2's six choices (decision 502) and memory `feedback_app_copy_voice.md`;
  - it reads its copy composed, with real values;
  - it says in its pull request what a reader will now see.
- **A finding is filed as an issue on the owner's word.**

**House rules,** which bind every session; the orchestrator passes them to each row:
- One heavy job at a time on this Mac, through `Scripts/heavy.sh` (`CLAUDE.md`). A sequence that must run unbroken goes in one call: the lock's waiters are not served in order.
- Never `devicectl --remove-existing-content` on a device.
- Never launch the installed Mac app or `open frusexplorer://`. Use the check copy.
- Never drive the owner's TestFlight apps with Computer Use, and never enter credentials.
- Never sign the shared iPhone 17 simulator (iOS 27.0, UDID `80CF0F18-4AA2-4F46-93D0-6821B64E2C47`) into iCloud.
- A keyed or metered harvest (NARA, for one) needs the owner's confirmation first.
- Delete only regenerable build products (DerivedData, `.build`). Never delete source, uncommitted work, shared caches or the owner's caches. The kept full index, `~/Library/Caches/FRUS-Explorer/l91/runs/full-l91-ios/frus.db` (v77, 553 volumes), stays until the owner says otherwise.
- Outward postings need the owner's word and the exact text: issues, comments, closes, labels, tags. The web edition's hand-over as a pull-request comment is the exception, if the new mandate keeps it.
- GitHub's auto-merge stays off. Merge `v2` into a branch normally, never `-s ours`.
- Never deploy or reset the CloudKit schema. Never run CI by hand. Archives, uploads and tags are the owner's.
- Don't touch the owner's main checkout without their word; read-only checks are fine. It sits at `v2` `d9037ea8`. When the owner archives from it, fast-forward it to the exact SHA, never the branch (skill §11).
- Downloads need permission, naming the file, its source and its size.
- Disk: start no build from empty under about 40 GB free. 48 GB was free at 18:18 UTC on 2026-12-05, and `CoreSimulator/Devices` held 334 GB. Simulators fill the disk faster than builds do.

---

## 1. The rows, in landing order

The order is decision 506's. Rows are developed side by side where their files do not meet, and they land one at a time. Copy rows land as soon as each is ready, in the gaps between fixes. Rows that move `CollectionRenderingPinTests` (L107, L112, Copy-5) land one after another, and the second re-takes the pins with its reason. Each brief below gives the task, what done means, the files where the code starts, and what is owed. **Every issue's claim is read from its filing, made from the code on 2026-11-26 to 2026-11-29 and not seen in the app unless it says so.** The row shows it first (§0).

| Row | What | Issues and findings | Group | Shared code |
|---|---|---|---|---|
| **Copy-1** | Proofs and a baseline | — | copy, early | yes |
| **R10c** | `frus1917-72PubDip`'s correction taken in | `HistoryAtState/frus#477` | corpus | bundled files |
| **Copy-2a** | The voice trial | — | copy, early | no |
| L104 | A full citation says which volume it is | #2076 | wrong data | yes |
| L105 | Source Explorer and the Archives Visit read their keys alike | #2070, #2071, #2073 | wrong data | yes |
| L106 | The word cloud and Chronology after a change | #2080, #2104; L102's chart finding | wrong data | yes |
| L107 | A collection's exports laid out as the reader sees them | #2105, #2015, #2077, #2078 | wrong data and broken | yes |
| **Copy-2** | The voice guide, `.claude/rules/copy.md` | — | copy | no |
| L108 | Zotero's 503 and `Backoff` | #2044, #2045 | broken | yes |
| L109 | The reader's rail under Read, and the Collections inspector | #2043, #2084; L84's *Done* finding | broken and accessibility | no |
| **Copy-3** | Pilot: the three series-map plates | — | copy (D1) | yes |
| L110 | Accessibility: VoiceOver's labels and Browse's counts | #2085, #2086; L103's two findings | accessibility | no |
| **Copy-4** | The checks | — | copy (D3) | yes |
| L111 | Two parsers for a launch's re-index | #2145 | speed | yes |
| **Copy-5** | Rollout to the other exports | — | copy (D4, D5) | yes |
| **Copy-6m** | Screens: the main paths | — | copy | maybe |
| L112 | A collection's exports: polish | #2109, #2108; L55's page order | polish | yes |
| L113 | Left-out passages marked, and a page link to the printed page | #2090, #2107 | polish and feature | yes |
| | **The release** | | | |
| R11 | The freeze, the checklist, the release candidate, T3 | — | | |
| R12 | The device pass | — | | |
| R13 | The submission | — | | |

### The early rows (decision 501)

- **Copy-1: proofs and a baseline.** The strategy's §3.2 and §4. It needs no decision, and starts at once.
  - **The task, in the owner's words:** "review the finished text, not templates". The proofs are generated files that show the finished text with real values, as a reader meets it, for the owner to review instead of EditableContent's blocks.
  - **Done:**
    - the proof suite, under `swift test` and the unit target;
    - proofs committed for the plates and CSV preambles of every export built on `AnalyticsProvenance`, the three series-map plates among them;
    - a metrics report against §3.3's budgets in `Planning/app-copy-strategy/`. Per surface it gives: words, sentences over 30 words, internal names, counts without commas, and facts stated twice (read by hand).
  - **Files:** `FRUSCoreKit/Analytics/Export/` (`AnalyticsProvenance`, `SeriesAnalyticsExport`), the series maps' export (`SeriesMapsExport`), the kit's test folder. The strategy's §8 names the scripts it measured with.
  - **Changes no app text.** Owes `swift build --target FRUSCoreKit`, `swift test`, the unit target and the web hand-over, since the proofs run kit code.
  - **Who:** the session that wrote the strategy, *App tone and clarity strategy* (`local_c912421a-1d7b-49aa-87b2-61a3387e3269`, idle, with the context; skill §3: reuse the session that has the context). Check its context with `get_usage` first.

- **R10c: `frus1917-72PubDip`'s correction taken in** (decision 507). `HistoryAtState/frus#477`, "Remove a non-document div wrapper … which was the source of erroneous date attributes", merged 2026-12-04 as `e971439bc`. It removes an *Online Video Supplement* `div`, which carried `frus:doc-dateTime-min`/`-max` of 1918, and corrects a `subtype` spelling (*acknowledgements*). By the diff, the `div` is front matter and not a document.
  - **The runbook:** `New-Volume-Release-Plan.md` §10, *Phase D for a CORRECTED volume*, and §13.
    - **D-c0 first, read-only:** does the volume's list of document ids change? If it does not, the shard's re-harvest is waived with the numbers, as vol. XVI's was.
    - Then the bundled files keyed to the volume's file are regenerated from the corpus at `e971439bc`. These include every artifact whose provenance names the volume's blob, and the index-derived files that read its dates and structure. The generators' rules file and `Generators-Runbook.md` say which. Each refreshed JSON owes `swift test` and the unit target.
    - The re-packed shard, if any, is pushed only at R11 (the owner's step).
  - **What readers see:** 1.0's and 1.1's corrections check already offers *Update* for the volume to a reader who downloaded it. The row says what the update changes on the reader's screen: the supplement's section, its dates in Chronology and Search.
  - **The queue pauses** while its heavy jobs run (decision 152's form). It runs early, since the correction is already in the corpus.
  - **Owed:** the owner's confirmation before any metered or keyed harvest; the generators' control runs (`env_generator_control_runs.md`).

- **Copy-2a: the voice trial** (decisions 501 and 502). A gate between D2 and Copy-2. It changes no app text and needs no heavy job. A copy-editing session drafts it as a review file, the way the EditableContent passes are made. Copy-1's proofs are used where they exist.
  - **The task, in the owner's words:** "a useful way for me to confirm the voice decisions, as applied, will actually advance my goals".
  - **The sample:** 25 to 30 items of existing text, by kind, in the strategy's §3.5 order:
    1. what leaves the app: a plate, an export's generated block, a citation, a trip packet's lines;
    2. first-run and error text;
    3. captions on the main paths;
    4. popovers and Settings footers.

    They are chosen so that each of D2's six choices and each of Appendix A's main rules changes something somewhere.
  - **Each item, as a reader meets it,** with real values, before and after. Use Copy-1's proofs where they exist; elsewhere, read the assembly from the code, as the strategy's §2.2 did. Each change is tagged with the choice or rule that made it, so the owner sees what each does.
  - **The voice kept apart from the plate policy:** a plate is rewritten in the voice at its current length, so that D1 does not decide the comparison.
  - **A choice still open** is shown both ways. D2 left none open (decision 502), but a rule the owner questions in the trial may be.
  - **The figures for each item, before and after:** words, sentences over 30 words, internal names, counts without commas, and facts stated twice.
  - **Then a blind pick**, old against new in a seeded order. A model judge may run first on the owner's rubric; the owner's pick decides.
  - **Done:**
    - the review file is in the owner's hands;
    - the owner's rulings are recorded as decisions;
    - Appendix A is amended by them. A rule that fails the trial is changed or dropped.

    *The rules work* when the owner says so on the trial's evidence. If the owner says they do not, Copy-2 onward leave 1.1 (decision 501's condition), and the orchestrator asks what replaces them.
  - **Who:** the strategy's session, after Copy-1.
  - **Where it lives:** `Planning/app-copy-strategy/voice-trial/`. The strategy's §4 and §5 carry it (this plan's change).

### Wave 11 and the copy rows, interleaved (decision 506)

- **L104: a full citation says which volume it is** (#2076). Three volumes' full citations don't say which volume they are:
  - `frus1877app`, cited as 1877's own volume;
  - `frus1894app2`;
  - the 1961–63 vols. VII–IX microfiche supplement, cited as the three printed volumes.

  The manifest carries the TEI's complete title.
  - **Done:** each volume's citation names it, in every style (Chicago, Turabian, BibTeX, RIS, Zotero), shown first with a failing test.
  - **Files:** `FRUSCoreKit/Citation/CitationFormatter.swift`, and the manifest's title where the row finds the fix belongs there. A regenerated `manifest.json` owes `swift test`, the unit target and its provenance row. Prefer a fix in the kit that leaves the manifest alone.
  - **Owed:** `swift test`; the web hand-over.

- **L105: Source Explorer and the Archives Visit read their keys alike** (#2070, #2071, #2073).
  - **#2070:** a country-series roll with one date, or two inverted, matches far more of a lookup than its span (`CountryRoll.matches`; 295 rolls with an end date alone and 111 with a start alone).
  - **#2071:** a dateline's misprinted year reaches the export, as it always reached Source Explorer's roll lookup. 32 records carry a year outside their volume's span. The row proposes a rule, and the rule is the owner's.
  - **#2073:** a central-file class spelled two ways (`740.00119-EW` and `740.00119EW`) is two targets (`ArchiveVisitTargetKeys`).
  - **Files:** `FRUSCoreKit/SourceExplorer/` (`CentralFilesIndex.swift`, the country-series reader), `FRUSCoreKit/TripPacket/`. If a fix belongs in a generator (`CountrySeriesIndexBuilder`), its JSON is regenerated, with a control run.
  - **Owed:** `swift test`; the web hand-over.

- **L106: the word cloud and Chronology after a change** (#2080, #2104; the 2026-11-25 plan's §5, *Found by L102*).
  - **#2080:** the *Distinctive* caveat can name a floor that did not hold (`Keyness.defaultMinimumScopeCount` against `tuning.minimumCount`).
  - **#2104:** a volume removed from the index leaves the cloud's memory as it was (`StorageHubModel.removeVolumes` never calls `WordFrequencyService.invalidateCache()`).
  - **L102's finding:** after a change of the device's zone, Chronology's chart may draw each bar a day, a month or a year off until the next *Show* (`ChronologyGrouping.sortDate(forBucketKey:)`, the chart's domain). It is L102's twin, and L99's and L102's records hold the method.
  - **Files:** `FRUSExplorer/Analytics/WordCloud/WordCloudView.swift`, `WordFrequencyService`, `FRUSExplorer/Settings/StorageHubModel.swift`, `FRUSCoreKit/Chronology/ChronologyGrouping.swift`, `ChronologyView`.
  - **Owed:** `swift test` and the web hand-over for the kit's half; the Mac's Chronology walked in the check copy with its zone changed.
  - **By hand (R12):**
    - On the Mac, in the check copy, beside L102's walk (the 2026-11-25 plan's L102, *By hand (R12)*: the Mac's zone changed in System Settings with Chronology's window open), in the same change: Chronology's window on October 1962 by day after *Show*; the Mac's zone changed in System Settings ▸ General ▸ Date & Time from New York's to Los Angeles', the window left open, then back. The chart begins with October 1's bar whole and ends with October 31's, each bar over its own day, and the sections, their chips and the magnifier keep their names. Then by month over 1962–63 and by year over 1950–75. The owner left it to R12 (answer 216, 20:37:00 UTC): the row did not change the Mac's zone.
    - On an iPhone, the same, with *Set Automatically* off and a city picked in Settings ▸ General ▸ Date & Time, beside L102's walk at Tokyo's time.
    - Chronology on October 1962 by day after *Show*, then From and To moved to 1962–63 without *Show*: the chart's bars stay day bars, each over its own day, until *Show*, which draws month bars (answer 214).
    - The word cloud's *Distinctive* with the minimum count at 5 (Settings → Research → Word Cloud): the line under the control says *at least 5 times*.
    - Volumes & Storage: the series' cloud and a term's chart in Corpus Analytics opened, a volume removed, both opened again: neither counts the removed volume.
  - **Record (2026-12-05, `claude/l106-cloud-chronology-5b9899`).** From `v2` at `d8fe7403` (L100, #2170), in the worktree `l106-cloud-chronology-5b9899`; `v2` at `42f7521c` (this plan, #2171) merged in at `34bc89ee`. Commits: `46a8bf0a` (the three defects shown first), `a31415ba` (their fixes, the kit's suite, the manuals and EditableContent), `e809ef1a` (finding (a) shown first, on the owner's answer 213), `61766b59` (its fix), `d27308da` (finding (b) shown first, on the owner's answer 214) and `a97501f5` (its fix), then these records. Decisions 514 and 515 are the row's own choices; 516 is the owner's answer 213 and 517 the owner's answer 214. No stop was met: nothing is stored, and no index version or CloudKit field changes. Kit code changed (`KeynessCloud`, `ChronologyGrouping`), so `swift build --target FRUSCoreKit` and `swift test` ran, and the web edition's hand-over is posted on the pull request after the merge.
    - **Shown first** (decision 183): the three tests alone over `d8fe7403`, then committed as `46a8bf0a`, one `Scripts/heavy.sh` call, 19:43:21 to 19:50:08 UTC.
      - **#2080:** `KeynessCloudTests.theStatedFloorHeld(minimumCount:)` (the kit's, by `swift test`): a ranking over a count whose minimum is 4, 5 or 20 stated a floor of 3, though no word under the minimum had been counted; 3 issues. At 1, 2 and 3 it passed.
      - **#2104:** `WordCloudMemoryAfterRemovalTests` (new, in `WorkingCorpusCloudTests.swift`): two volumes of three documents each, the second removed in Volumes & Storage through the routing both hubs call (`DownloadedVolumesListModel.removeVolumes(_:in:context:remeasure:)`). The index then held three documents, but the series' cloud and the removed volume's, opened again, gave 6 and 3 from memory; 2 issues. The other volume's control passed.
      - **L102's finding:** `ChronologyChartZoneTests` (new, in `AnalyticsWindowValueTests.swift`), over L99's six changes of zone (`SearchDateFilterZoneTests.zoneChanges`), with a month by day, two years by month and twenty-six years by year. The bars and sections kept their first moments in the process's zone, and the chart's two ends the zone of the load, so after each change the ends cut off the first or last bar or showed part of a bucket outside the range: 290 issues in `aChangeOfZoneDatesTheChartAgain`. Drawn as the screen drew it, each bar ran past its bucket's slot in the new zone: 13 issues in `theBarsAreDrawnOverTheirBuckets`, which draws the chart with `ImageRenderer` and reads the bars from its pixels.
      - `swift test --filter KeynessCloudTests`: 21 tests, 3 issues. Build-for-testing on the iPhone 17 under iOS 27.0, the two known residues alone; there, 14 unit suites by type: 76 tests, 308 issues, all in the three suites above.
    - **Finding (a) shown first,** on the owner's answer 213: `CorpusAnalyticsMemoryAfterRemovalTests` (new, beside #2104's suite), at `e809ef1a`, the test alone over the fixes. Over the same two volumes, *admirals* counted by volume over the series and over each volume, then the second removed the same way. After the removal the index held three documents, but the series' counts still gave both volumes, two documents each (`["vol1": 2, "vol2": 2]`), and the removed volume's gave its two (`["vol2": 2]`), from memory; 2 issues. The other volume's control passed. One `Scripts/heavy.sh` call with the fix's run after it, 20:39:05 to 20:48:21 UTC for this half: the kit's build; `swift test` over the row's kit suites, 164 tests in 22 suites; build-for-testing with the two known residues alone; and 51 unit suites by type, 397 tests, 2 issues, both in this suite. The two suites now share their index, `TwoVolumeRemovalFixture`, lifted from #2104's suite, which holds Corpus Analytics too.
    - **Finding (b) shown first,** on the owner's answer 214: `ChronologyChartZoneTests.theChartDrawsAtTheLoadedUnit`, at `d27308da`, the test alone over (a)'s fix. No unit test makes the view, so it reads the screen's rule from its source, as `theChartBinsInTheViewModelsCalendar` reads the bars' calendar. On `61766b59`'s code it failed with 2 issues: the rule measured the pickers' dates (`vm.rangeStart`, `vm.rangeEnd`), and read no unit of the view model's. The suite's other three tests passed: 4 tests, 2 issues (20:55:57 to 20:58:00 UTC, one `Scripts/heavy.sh` call with the fix's run after it).
    - **The fixes.**
      - **#2080** (kit, `KeynessCloud.swift` 1.5): `KeynessCloud.minimumScopeCount(for:)` is the higher of `Keyness.defaultMinimumScopeCount` (3) and the tuning's minimum count. The tuning overload of `rank(…)` ranks with it and states it when it is passed no floor (`minimumScopeCount: Int? = nil`). The screen's ranking passes none (`BundledKeynessBaseline`), and the export, which already passed the higher of the two (decision 268), calls the rule (`WordCloudExport`).
      - **#2104** (app, `StorageHubModel.swift`, `DownloadedVolumesListModel` 1.4): the removal flushes the word cloud's counts in memory (`WordFrequencyService.invalidateCache()`) once each volume's index rows are gone, as the end of a volume's indexing does. The disk cache needed nothing: its key holds the index's document count, which the removal changes.
      - **Finding (a)** (app, the same step; decision 516): it also awaits `CorpusAnalyticsService.invalidateCache()`, the second flush the end of a volume's indexing makes. The service's own doc already asked for it after a volume is "indexed or deleted".
      - **Chronology's chart** (kit and app; decisions 514 and 515):
        - `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)` and `makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)` (kit, 1.4) make each section's and bar's first moment in the zone passed, the process's by default; `bucketStart(forKey:in:)` is public, and replaces the private `sortDate(forBucketKey:)`. A label reads its key in GMT.
        - `ChronologyViewModel` (1.16) passes `rangeTimeZone`, the device's zone at each read (decision 493), and keeps the granularity it loaded (`loadedViewBucket`). `deviceTimeZoneChanged()`, which L102's screen calls on `NSSystemTimeZoneDidChange`, makes the chart's two ends again from the loaded days (`chartDomain(startISO:endISO:bucket:in:)`) and each section's and bar's first moment from its key (`redated(in:)`, kit), loading nothing.
        - `ChronologyView` (1.12) bins each bar in `chartCalendar`, a calendar of that zone, passed with its date (`.value("Date", bucket.date, unit: chartUnit, calendar: vm.chartCalendar)`). With no calendar passed, Swift Charts bins a dated bar in the process's own calendar, whatever calendar the environment holds, so the shown-first drawing, which set only the environment's, could not move its bars. A probe showed it: one bar drawn with `ImageRenderer` in a process set to New York's zone (a throwaway `swiftc` build on macOS 27.2, 20:28 UTC) stood over New York's day with the environment's calendar Tokyo's, Los Angeles' or unset, and over Tokyo's day when Tokyo's calendar was passed, whatever the environment's. A later chart of dates made in a chosen zone meets the same rule.
      - **Finding (b)** (app; decision 517): `ChronologyViewModel.chartUnit` (1.17) is the unit of the last load's granularity (`loadedViewBucket`), and before a load the pickers' range's, by the sections' own rule (`ChronologyGrouping.bucket(forDaysBetween:and:calendar:)`). `ChronologyView.chartUnit` reads it, where it measured the pickers' dates. The chart's two ends were already the last load's (`chartDomainStart`, `chartDomainEnd`), so the whole chart is now the last *Show*'s until the next.
    - **Tests.**
      - The kit: `KeynessCloudTests.theStatedFloorHeld(minimumCount:)`, 6 cases; `ChronologyBucketZoneTests` (new, in `ChronologyQueryTests.swift`), 5 tests over six zones: a key's first moment in each, São Paulo's 4 November 2018 (whose midnight the clocks skip) at 01:00, sections and capped bars with the same labels in every zone, `redated(in:)`, and with no zone passed the process's.
      - The app: `WordCloudMemoryAfterRemovalTests` and `CorpusAnalyticsMemoryAfterRemovalTests`; `ChronologyChartZoneTests` (1.3 with the fixes): its two tests over the six changes, the drawing passing each bar the view model's chart calendar as the screen does; `theChartBinsInTheViewModelsCalendar` and `theChartDrawsAtTheLoadedUnit`, which read the screen's one `BarMark` and its unit from its source, since no unit test makes the view; and `theChartKeepsTheLoadedUnitUntilShow`, the view model's unit by behaviour: a day before a load over 1969, a day after October 1962 is loaded by day and still a day with the bars unchanged once the pickers hold 1962–63, then a month after *Show*.
    - **Development checks,** each one `Scripts/heavy.sh` call, the unit runs on the iPhone 17 under iOS 27.0 with the TEI mirror set:
      - **The three fixes and (a),** at `e809ef1a`, then at `61766b59` (20:39:05 to 20:53:58 UTC). At `e809ef1a`: `swift build --target FRUSCoreKit`, no warning; `swift test` over the kit's suites the row reaches (Keyness, Chronology and the printed-form fallback), 164 tests in 22 suites, passed; build-for-testing, the two known residues alone; 51 unit suites by type, 397 tests, 2 issues, both (a)'s, shown first. At `61766b59`: build-for-testing; the removal's seven suites and the five gates (`CodingStandardsAuditTests`, `EditableContentKeyTests`, `FRUSCoreKitBoundaryTests`, `SharedKitsBoundaryTests`, `AppSourceTreeTests`), 152 tests in 12 suites, passed.
      - **(b),** at `d27308da`, then at `a97501f5` (20:55:57 to 21:01:51 UTC). At `d27308da`: build-for-testing, the two known residues alone; `ChronologyChartZoneTests`, 4 tests, 2 issues, both the new test's, shown first. At `a97501f5`: build-for-testing; the 15 Chronology suites and `AnalyticsWindowValueTests`, with four gates (`CodingStandardsAuditTests`, `EditableContentKeyTests`, `AppSourceTreeTests`, `UnconstructedViewAuditTests`), 205 tests in 20 suites, passed.
    - **Not run:** a change of zone under the running app, on a simulator, a device or the Mac. The owner left the Mac's zone alone here (answer 216, 20:37:00 UTC): the walk is owed to R12's device pass, beside L102's (*By hand (R12)* above). The row's evidence is its tests and the offscreen chart probe.
    - **The manuals:** the iOS manual's §15.2 and the Mac's say *Distinctive* never ranks a word below the minimum count set in Settings, where that is higher than three; their §15.7 *distribution chart* that each bar stays over its own day, month or year when the device's (the Mac's) time zone changes, and that until *Show* is tapped (clicked) again the chart keeps the days of the last *Show*, with the same bars, even with From or To moved since.
    - **EditableContent:** no block's text changes, and none is added or retired. 19 ranges re-pointed, with the Amendment Log's bullet: 17 in `ChronologyView.swift`, each 2 lines down (nine in `05-Analytics.md`, eight in `08-Reading-Research-Collections.md`); `chronology.spanning.header` in `ChronologyGrouping.swift`, 9 down; `settings.hub.measureFailed` in `StorageHubModel.swift`, 2 down. Findings (a) and (b) move none: their edits keep the line counts of `StorageHubModel.swift` above its ranged blocks and of `ChronologyView.swift`, and no ranged block cites `ChronologyViewModel.swift`.
    - **Found, not taken** (§3, *Found by L106*): (c) the word cloud's disk cache knows the index by its document count alone; (d) a tap or a hover on a Chronology bar's right half picks the next bucket. Read from the code, not seen in the app.

- **L107: a collection's exports laid out as the reader sees them** (#2105, #2015, #2077, #2078).
  - **#2105:** an index's entries keep unscoped ids on a collection's page (`ix-in2`), so a *See* reference can lead to another index's entry. Scope them as a note's are (#985).
  - **#2015:** printed, a collection's web page shows every footnote on every page. The web edition waits for this. The fix is the issue's own rule, in `printCSS` and `FRUSExplorer/Resources/frus-print.css` alike. Measured in Gotenberg's Chromium by its filer; the row measures it in WebKit's print as well.
  - **#2077:** a Word file breaks its page wherever the volume's page turned between two blocks, even under *Run on* (`DocxCollectionExporter.blockNodeToDocxXML`).
  - **#2078:** the PDF's query log prints from the foot of its page up (`PDFCollectionExporter.buildPDF`).
  - **Files:**
    - `FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift`
    - `FRUSCoreKit/TEI/FRUSRenderNodeHTMLSerializer.swift`, the index's ids. The reader's page uses this serializer, so read `.claude/rules/reader-page.md` first.
    - `FRUSCoreKit/Collections/DocxCollectionExporter.swift`
    - `FRUSExplorer/Collections/PDFCollectionExporter.swift`
    - `FRUSExplorer/Resources/frus-print.css`
  - **Owed:**
    - `CollectionRenderingPinTests` re-taken with reasons;
    - `swift test`, and the web hand-over, which unblocks #2015 there;
    - a Word file and a PDF opened by hand, recorded in the row.

- **Copy-2: the voice guide.** `.claude/rules/copy.md`, from Appendix A as the trial amends it (decision 502).
  - **Done:** the rules file is merged, loaded by path for every file that holds user-facing strings, and Appendix A is marked adopted.
  - **Waits on:** Copy-2a's rulings.
  - **Owed:** `CLAUDE.md`'s budget test, if a paragraph there names the file; hygiene.

- **L108: Zotero's 503 and `Backoff`** (#2044, #2045).
  - A 503 during maintenance carries a `Retry-After` and is waited, not reported as an unexpected error.
  - A `Backoff` on a 429 or a 5xx sets the account's next deadline, as on a 2xx.
  - **Files:** `FRUSCoreKit/Zotero/ZoteroAPIClient.swift` (`checkStatus`), with L41's and L64's tests.
  - **Owed:** `swift test`; the web hand-over.

- **L109: the reader's rail under Read, and the Collections inspector** (#2043, #2084; the 2026-11-25 plan's §5, *Found by L84*).
  - **#2043:** under *Open Documents In: Read*, returning to a reader's tab applies the setting again and closes a rail the reader opened (measured once, on an iPad Pro 13-inch (M5) under iOS 27.2). In `DocumentView.swift`, the `.task(id:)`.
  - **#2084:** a document's *Title override* field shows and speaks the exporters' italic marks in its placeholder, and has no label (`CollectionEntryInspector.derivedTitlePlaceholder`; `CitationPlainText.plain`).
  - **L84's finding:** on the Mac, the inspector column's *Done* closes the whole Collections window (`CollectionEntryInspector.inspectorList`'s `dismiss()`).
  - **Files:** `FRUSExplorer/DocumentView/DocumentView.swift`, `FRUSExplorer/Collections/CollectionEntryInspector.swift`.
  - **Owed:** the Mac's *Done* walked in the check copy; VoiceOver on the field, at R12.

- **Copy-3: the pilot, the three series-map plates.** The strategy's §4, *Copy-3 in detail*.
  - **Waits on:** D1, put to the owner first (decision 509), and Copy-1 and Copy-2.
  - **Done:**
    - the proofs show the new text;
    - the owner compares old and new blind (§5 of the strategy);
    - the pins named there are re-taken with their reasons;
    - EditableContent's blocks in `05-Analytics.md` are re-pointed.
  - **Owed:** kit code: `swift test`, the web hand-over.

- **L110: accessibility, VoiceOver's labels and Browse's counts** (#2085, #2086; the 2026-11-25 plan's §5, *Found by L103*).
  - **#2085:** VoiceOver offers Delete twice on a Collections list row.
  - **#2086:** on a semantic-map slice, the regions list's spoken summary says *Position shows similarity, not time* (`SemanticMapSpikeView.accessibilitySummary`).
  - **L103's counts:** four more spoken counts are not made singular. Each is an entry of the count scan's baseline, deleted as it is fixed:
    - `browser.scopes.row.a11y` (`ScopeBrowseView.swift`);
    - `browser.corpora.row.a11y` (`CorpusBrowseView.swift`);
    - `people.row.mentionCount.a11y` (`PersonIndexView.swift`);
    - the source's Archival Neighbors label.

    They go through `CountCopy`, as L103's `browser.corpus.subseries.a11y` did.
  - **L103's banner:** on the iPad, with the *Local Only* banner up, a layer's page ends under the banner's top edge (`TabShellBannerReserve`, `MainTabView.swift`). Seen in L103's runs, and not looked into: the row shows it first.
  - **Owed:**
    - EditableContent re-keyed where a key changes;
    - a change to Browse on the iPad may make iPad captures stale, so the row names any it does;
    - VoiceOver's speech heard on a device at R12.

- **Copy-4: the checks.** The strategy's §3.4: three scans and the readability report.
  - **Waits on:** D3, put to the owner first.
  - **Done:** the scans and baselines are merged, and the report runs.
  - **Owed:** `swift test` where the scans read kit code.

- **L111: two parsers for a launch's re-index** (#2145, decision 505).
  - On iOS devices with about 6 GB of physical memory or more, `indexAllVolumes` runs two parsers. Below that it runs one, as now (Session 54's cap).
  - Measured by L82 on the Mac: 843.9 s → 495.5 s, 41% less; peak memory 443 MB → 588 MB.
  - **Done:**
    - the gate on `ProcessInfo.processInfo.physicalMemory`, and what a device below it does;
    - the full index compared table by table with one parser's (byte for byte where the rows are);
    - a whole-library run on an iPhone and an iPad, timed, with peak memory read. This is the owner's device run, or a session's on the owner's device by its rules (never `--remove-existing-content`). The L91 and L82 records hold the method;
    - it lands only if the device run holds, and otherwise waits for after 1.1.
  - **Files:** the pipeline's batch driver in `FRUSCoreKit/Search/` (`IndexingPipeline`) and its iOS configuration in the app.
  - **Owed:** `swift test`; the web hand-over (its server's parser count is its own); R12 times the first launch of the release candidate from 1.0.

- **Copy-5: rollout to the other exports.** The strategy's §3.5 order:
  1. the analytics plates;
  2. the collection exports' generated blocks;
  3. the trip packet;
  4. the query method appendix;
  5. the provenance statement's lines.

  - **Waits on:** Copy-3, and D4 and D5 put first.
  - **Done:** each surface's proof at its budget, or the gap stated.
  - **Owed:**
    - kit code: `swift test` and the web hand-over;
    - pins re-taken (`CollectionRenderingPinTests`, after L107 and before or after L112, whichever lands second re-takes);
    - EditableContent re-pointed.

- **Copy-6m: screens, the main paths** (decision 503).
  - **Scope:** Search, the reader, Collections and the first run. String assembly moves out of the views there, and the once-per-release census of visible text gets its first run.
  - **Waits on:** Copy-1 and Copy-2.
  - **Files:** it meets L109's and L110's files, so it lands after them.
  - **Owed:** proofs for those paths; EditableContent; the stale captures it makes, named for T3.

- **L112: a collection's exports, polish** (#2109, #2108; the 2026-11-25 plan's §5, *Found by L55*).
  - **#2109:** a section's and a block's contents rows link to their headings, as a document's row does.
  - **#2108:** a collection's PDF carries an outline of its documents (`CGPDFContextSetOutline`).
  - **L55's finding:** the web page prints its word cloud before its contents list, where Word and the PDF print it after (`CollectionItemHTMLRenderer.pageHTML`).
  - **Files:** L107's.
  - **Owed:** pins re-taken; `swift test`; the web hand-over.

- **L113: left-out passages marked, and a page link to the printed page** (#2090, #2107).
  - **#2090:** a document's settings say how many passages are left out and mark which.
  - **#2107:** a page link into a volume not on the device offers history.state.gov's page, `…/historicaldocuments/{volume}/pg_{n}`, which shows the scan with *Show Documents on this Page*. Its filer measured 200 for `frus1961-63v06/pg_315`, and 404 for a page the volume does not have and for a microfiche supplement's `pg_1`.
  - **Files:** `CollectionEntryInspector.swift` (after L109), `FRUSCoreKit/TEI/` (`PageLink`), the reader's link handling.
  - **Owed:** `swift test`; the web hand-over; the in-app browser's host rule (decision 136) read before opening a page.

### The release

- **R11: the freeze and the release candidate.** One session from `v2`, on the owner's word (decision 510).
  - **The corpus read again.** If a file under `volumes/` changed since R10c, the corrected-volume steps run for it first (decision 507). A re-packed shard is pushed now: the owner's step.
  - **CloudKit:** nothing is to be added since R8b. The R-7 suite and `./Scripts/check_cloudkit_schema.py` confirm it.
  - **The checklist** as R8 and R8c ran it, on the frozen tree:
    - a clean build-for-testing;
    - the unit target on iOS 27.0 and 27.2 (decision 134);
    - `swift build --target FRUSCoreKit` and `swift test`;
    - the Mac build;
    - hygiene;
    - and the UI suites once, which the owner left to R11 when R8 skipped them on 2026-11-28 (`project_orchestrator_merges_on_green.md`). That is 12 to 15 hours of the lock by R8's estimate, so it is planned around the rows' last landings.
  - **The bump:** the build number the owner names, the README line and its mirror, both TestFlight notes (changes since 1.0, each fix in one line, at most 4,000 characters by `len()`), and `fetch-llama-dsyms.sh`.
    - The notes say that the series' *Timeline* and *Cross-References* now reach the iPhone (L100).
    - They say what Wave 11 and the copy rows changed that a reader would notice.
    - They say that a library on 1.0 re-indexes once, to 77.
  - **The archive card,** the owner's archives and uploads, and the tag at the owner's word.
  - **Sitting T3** (decision 88): every screen the rows changed, on the iPad simulator with the full library and in the Mac check copy. It includes the stale captures named in the 2026-11-25 plan's §4:
    - L98's `ipad/browse-clusters-detail.png`;
    - L101's `ipad/browse-corpus-drill.png`;
    - L100's `ios/semantic-map` and store frame 03 at iphone-6.9;
    - and any a row here names.
  - **What's New in This Version,** drafted into `app-store-connect/paste/` for the owner. It says the iPhone has the series' two views.

- **R12: the release candidate's device pass,** on an iPhone, an iPad and the Mac; the owner's.
  - Its guide is written in the form of `R9c-device-pass-guide.md`.
  - It holds every walk by hand that the 2026-11-25 plan's R12 and §4 name, and this plan's rows' walks by hand.
  - It includes the first launch from 1.0, timed, which is L111's real test.
  - It includes the correction's volume updated in place on a device that held it.

- **R13: the submission.** The owner submits, a manual release as for 1.0, and tags the commit `1.1-release` (decision 113). On approval:
  - the website's figures and pastes: the tour's second block and the Mac Quick Start (decision 308; L96);
  - the shard push if it waited;
  - the web edition's pin.

---

## 2. What only the owner does

- **Decisions as the rows reach them:** the trial's rulings; D1 before Copy-3; D3 before Copy-4; D4 and D5 before Copy-5; #2071's rule (L105); and each row's own choices, kept or changed by row.
- **Reviews:** the trial's review file, the blind pick, Copy-3's blind comparison, and each copy row's proofs.
- **Device runs:** L111's whole-library run on an iPhone and an iPad (or a session's, on the owner's word); R12.
- **The freeze's word** (decision 510).
- **For the release:**
  - the release candidate's build number, above 1864;
  - *What's New in This Version*;
  - the archives, uploads and tag;
  - any shard push;
  - App Store Connect's page.
- **Apart from any row** (carried from the 2026-11-25 plan's §4):
  - the Feedback to Apple on Core Graphics 27's tagged PDF (decision 327);
  - the corrected Privacy Policy on the live site, if it is not up yet (decision 306);
  - the website's pastes: Home's block and the tour's first whenever the owner likes, and the tour's second and the Mac Quick Start at 1.1's release (decision 308);
  - the stale captures for T3 (§1, R11);
  - when the iCloud switch gets a row (decision 264), after 1.1.
- **Walks by hand owed from Wave 10 and earlier:** they are in the owner's checklist (`Owner-checklist-2026-11-28.md`, carried to the new orchestrator's notes), in the 2026-11-25 plan's §4 under each row, and in R9c's guide. R12 gathers them.
- **Sessions left open that no orchestrator started:**
  - *App tone and clarity strategy*, reused for Copy-1 and Copy-2a;
  - *Build 1864 marketing assets*, with 34 uncommitted changes;
  - *Plan of record*, with one;
  - *Where are we?*, in another repository.

  Each is the owner's to keep or archive.

---

## 3. Where the open issues go

| Issue | Where |
|---|---|
| #2076 | L104 |
| #2070, #2071, #2073 | L105 |
| #2080, #2104 | L106 |
| #2105, #2015, #2077, #2078 | L107 |
| #2044, #2045 | L108 |
| #2043, #2084 | L109 |
| #2085, #2086 | L110 |
| #2145 | L111 |
| #2108, #2109 | L112 |
| #2090, #2107 | L113 |
| #2081 (the cross-reference network's archival nodes), #2083 (`CrossReferenceStore`'s batch reads stop silently), #2088 (a Mac list's first scroll), #2091 (keyness tests' shared reference), #2106 (the iCloud status with iCloud off for the app) | Not in 1.1: not in the groups put to the owner, or in none of them by its kind. Each can be offered to the owner as a row before the freeze, one at a time. |
| #1723 (A7, App Intents and Siri) | After 1.1 (§4) |
| #1696 | Waits for the Office's subject export (decision 71) |
| #234 | Deferred indefinitely (decision 92) |
| #1972 | Waits for the web edition (decision 210) |

**The 2026-11-25 plan's §5 backlog stays there,** in `Completed/Plan-Of-Record-2026-11-25.md` §5. It holds the unfiled findings by row, P2, *Parked*, *Deferred* and *Closed*. Its five findings this plan takes are named in the rows above: L102's, L84's, L55's and L103's two. The rest wait for a triage after 1.1. A finding a row here makes goes in this plan's §3, under a heading *Found by LNN*, until the owner's word.

### Found by L106

Read from the code, not seen in the app. L106 put two findings to the owner during the row, through the orchestrator, and the owner had the row take both: Corpus Analytics' counts after a removal in Volumes & Storage (answer 213, decision 516) and Chronology's chart drawn at the pickers' unit until *Show* (answer 214, decision 517). These two wait for the owner's word.

- **(c) The word cloud's disk cache knows the index by its document count alone.** Its key holds `documentCacheCount()`, and an entry is reused while its index version is the installed one (#1421). Remove a volume and index another with the same number of documents, or re-index a volume after a correction that keeps its number of documents, and the count is as it was. The series' cloud, read from disk after a relaunch, then gives the words of the index as it was.
- **(d) A tap or a hover on a bar's right half picks the next bucket.** `ChronologyView.bucket(near:proxy:geo:)` picks the bucket whose first moment is nearest the point. A bar is drawn in the middle of its bucket's slot, so past the slot's middle the next bucket's first moment is nearer, wherever the next bucket has a bar. A tap there scrolls the list to the next section, and the Mac's magnifier shows the next bucket's breakdown.

---

## 4. After 1.1

- **The rest of the tone and clarity strategy:** Copy-6 beyond the main paths, and Copy-7 (decision 503).
- **The 2026-11-25 plan's §3, *After the update*:**
  - #1723 (A7) with its device check;
  - the iCloud switch (decision 264, `iCloud-Sync-Switch-Assessment-2026-11-28.md`);
  - what Waves 7 and 8 offered and did not take;
  - the Collections design's untaken candidates;
  - Accessibility Nutrition Labels;
  - the carried A14, A15, A18b and A19.
- **The accessibility sweep** (the 2026-11-25 plan's §5, P2).
- **The Office's next volume,** by `New-Volume-Release-Plan.md`, in the update after 1.1 (decision 507).
- **#2081, #2083, #2088, #2091, #2106,** and L76's d322 range, whose clean fix is an index bump.

---

## 5. This plan's own checks

- **One live plan.** `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` reads the `Plan-Of-Record-*.md` files at `Planning/`'s root, and fails unless exactly one lacks the superseded status marker. This file is the only one there; the 2026-11-25 plan is in `Completed/`. This file must never contain that marker's literal text.
- **The struck-steps line** above names 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14 and 15. These are the struck rows of `Visual-Marketing-Plan.md` §7, read on 2026-12-05.
- **A pull request's CI runs A and B only.** The unit target, check C, runs after a merge. So the orchestrator runs `CodingStandardsAuditTests` before it merges the planning pull request, or reads both conditions as above (decision 511).

## 6. The documents, as this change leaves them

- **New:** this plan.
- **Moved to `Completed/`:** `Plan-Of-Record-2026-11-25.md`. Its head is marked superseded in one paragraph, so its lines keep their numbers. L100's Merged line was written at the end of L100's record first, from the last orchestrator's records item 42.
- **Pointers updated:**
  - `.claude/skills/orchestrate-sprint/SKILL.md`;
  - `Completed/README.md`, with the move's entry;
  - `App-Copy-Strategy-2026-12-04.md` (status, §4's Copy-2a, §5's trial, §6's D2 and D6);
  - `Cross-Platform-UI-Adversarial-Review/STATUS.md`.
- **Left as written:** dated records (`DEVELOPMENT-PLAN.md`'s entries, the archived plans' bodies, the reviewers' reports), which name the 2026-11-25 plan at `Planning/`. They find it in `Completed/`.
