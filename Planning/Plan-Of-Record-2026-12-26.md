# Plan of record — from 2026-12-26: the version after 1.1.1

**Base:** `v2` @ `c43039b7` (2026-12-26, #2434's merge: six kit members made public and two kit tests mended, by the web edition's sessions). The app is still 1.1.1's. The tree reads version 1.1.1, build 1867, which the owner submitted on both platforms on 2026-12-26 and tagged `1.1.1-release` at `4313ab3a`. Apple approved it for iPhone and iPad on the evening of 2026-12-26. The owner held that for the Mac's until 2026-12-29, and released it that day without waiting (answer 928). The Mac's was still in Apple's queue then, and went out on 2026-12-30 (answer 996, §9). Index **v81**, 553 volumes, 314,616 documents. `v2`'s run at `c43039b7` (52007142121) passed A and B, and C was cancelled at its four-hour limit. No pull request was open, and 97 issues were (§5 places each). The Office of the Historian's corpus stands at `e971439bc` (2026-12-04), and so does the app's copy. Its last new volume came on 2026-09-09.

**Status: LIVE — the plan of record from 2026-12-26.** The owner asked for it once the findings kept for after 1.1.1 were filed (decision 1549), and approved it the same day, as the page they read shows it (decision 1550).

The plan before it is `Completed/Plan-Of-Record-2026-12-12.md`. It is the record of decisions 845 to 1548, of 1.1.1's rows from L124 to T4, and of builds 1866 and 1867. R17, the submission, is its last row.

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **One version, in 24 rows and seven waves.** It holds 80 of the 82 issues filed on 2026-12-26 from what 1.1.1 left, the eight filed since, the six features the owner approved on 2026-12-22 that aren't built yet (decision 1156), and one re-index at the end, if the owner takes it.
- **Seven rows joined after the approval,** on the owner's answers of December 28 and 29: L205 to L211. §1 has each, and its last part, *What has changed since the approval*, says what the other rows gained.
- **Seven more joined on December 31,** L212 to L218. The owner asked for a list of what the rows had found and left, "to pack what we can into this one", and took 39 of its 44 items (answer 1100, "1-39"). Three of those need the re-index, so that answer takes it too.
- **The worst faults come first.** Wave 1 has the five that the owner's page put at its head: a visit that joins two unrelated boxes (#2347), the search log's false zeros (#2348), Kennedy's description (#2349), Chou En-lai (#2350), and the concordance and Collocates over an exact word (#2352).
- **Then by screen, faults before features.** The features are in Waves 2 to 4, after the faults in the same files.
- **What needs a re-index comes last, as one row** (L204). The owner took it on December 31 (answer 1100).
- **It doesn't wait for the Office.** If the Office publishes first, whatever has merged goes out with its documents (§3). So `v2` is kept fit to release at every merge.
- **The nine ideas that weren't filed** are the owner's to decide, each with the row that opens its files (§1).
- **The calendar is arithmetic, not a promise.**
  - 1.1.1's sprint merged 61 pull requests on eleven days, 27 of them on its two busiest. At half its average for those days, 24 rows take about nine days from 1.1.1's release.
  - From its last planned row to its submission, 1.1.1 took two days and two hours, with every check, the device pass and the pictures in them.
  - So this version could stand ready about eleven days after 1.1.1 is out. What could stretch that is the words and pictures that the owner reads.
  - Usage: the middle one of 31 rows measured on 2026-12-18 took 2.5% of a week's limit. Several of these rows are larger, so the whole comes to most of one week's.

---

## 0. Decisions, and the rules that still bind

**Decisions carried.** Decisions 1 to 1548 keep their numbers and their text where they are:
- 1 to 83 in `Completed/Plan-Of-Record-2026-10-14.md`;
- 84 to 125 in `Completed/Plan-Of-Record-2026-10-21.md`;
- 126 to 144 in `Completed/Plan-Of-Record-2026-11-15.md`;
- 145 to 498 in `Completed/Plan-Of-Record-2026-11-25.md`;
- 499 to 844 in `Completed/Plan-Of-Record-2026-12-05.md`;
- 845 to 1548 in `Completed/Plan-Of-Record-2026-12-12.md`.

Code comments and `CLAUDE.md` cite decisions by number across plans, so this plan continues at 1549 and never restarts the numbering. A row drafts its decisions after `v2`'s last and renumbers them at its head.

The owner's answers are numbered apart. Those from 564 are in `Owner-answers-2026-11-29.md`, in the side-session notes of 1.1.1's orchestrator.

### The owner's word of 2026-12-26

1549. **A plan for the version after 1.1.1, drafted while Apple reviews 1.1.1** (answer 920, "Draft it now", at 04:46:30 UTC, the recommended choice, over waiting for the release and over hearing more first). Nothing was to be built from it until the owner had approved it.

1550. **The plan stands as its page shows it** (answer 921, "Approve it", at 05:06:03 UTC on 2026-12-26, the recommended choice, over changing something and over hearing more first). The page put five choices, each as recommended:
    - **One version with all of it,** in §1's order: the faults first, then the six features, and the re-index last. Not a version of the faults alone first.
    - **It doesn't wait for the Office.** It goes when it's ready, and takes the Office's next documents in if they come first.
    - **The re-index (L204) is built last,** and the owner is asked before it starts. If the answer is no, it goes to the version after.
    - **Its number is asked when it's ready to test:** 1.1.2 or 1.2.
    - **A new session runs it, which the owner opens, on 1.1.1's terms:** decision 857's six, with GitHub's runners (answer 648) and no test cut to save usage (answer 707). 1.1.1's own session keeps its release day.
    - The nine ideas, D4, and each row's words and pictures are still to be asked.
    - **`v2` opens before the Mac's 1.1.1 is approved** (answer 928, at 14:25:37 UTC on 2026-12-29, unasked): "can we proceed with the 1.1.1 release on iOS and make the website updates assuming that mac version will be approved promptly? i'd like to unblock the rows that will go into the next version." As approved, the plan let nothing but records land until 1.1.1 was released.
    - **Eight issues came after the page,** #2429 to #2431 and #2435 to #2439, filed on 2026-12-26 and 27 by the web edition's sessions at the owner's request. Each joins the row that has its files, by *The queue*'s rule below: L183, L187, L188, L190 and L198. No row was added, and L190 has grown the most, since four of them are about one graph.

### Put to the owner with this plan

One page held the plan in plain words (`Next-version-plan.html`, in the notes of 1.1.1's orchestrator), with these five as it recommended them, and one question. All five are answered as recommended (1550).

| # | The question | Recommended, and answered | Instead |
|---|---|---|---|
| 1 | What does this version hold? | All of it, in one version, in §1's order | The faults alone as a version of their own, and the features in the next. Each version costs the owner a device pass, two uploads, App Store Connect and the website's pages. |
| 2 | Does it wait for the Office's next documents? | No. It goes when it's ready, and takes them in if they come first. | Time it for the Office's release |
| 3 | Is the re-index in it? | It's built last, and the owner is asked when everything else has merged | Decide now, either way |
| 4 | What is it called? | Asked when the candidate is ready, as for 1.1.1 | 1.1.2 or 1.2, now |
| 5 | Who runs it, and on what terms? | A new session that the owner opens, on 1.1.1's terms (decision 857) | 1.1.1's session goes on; or other terms |

### This plan's own choices

They are the planning session's, and the owner can change any of them.
- **A row is one screen's or one file's work.** Two rows then seldom meet in a file, and one check by hand covers a row. Each row costs a session, a landing set and a merge, so small issues share one.
- **In the same files, a fault goes before a feature.** So L188 mends the word cloud before L194 gives it a new menu item.
- **The nine ideas are asked with the row that opens their files,** and before it starts. Idea 2 would otherwise move the names in a visit twice.
- **What makes the archival files again goes with the re-index** (#2364, #2377, #2402), since #2361 owes them anyway.
- **Sweeps go last.** They open many files, and meet every row before them.
- **1.1.1's orchestrating session keeps its release day** (R17): the website's pages, the Privacy Policy's date and the last records. The new session starts with this plan.
- **This plan lands with R17's records of the submission,** on 2026-12-29, before the Mac's 1.1.1 was approved (answer 928). The release has a record of its own, which follows. Both change documents alone.

### The nine ideas

Each is a choice about how the app works, so none was filed as an issue. The numbers are the owner's page's of 2026-12-26.

| # | The idea | Asked with |
|---|---|---|
| 1 | *Flows*, in Archival Analytics, draws the central files' classes | L188 |
| 2 | An Archives Visit groups documents by series, and not by box | L182 |
| 3 | Person Analytics gives a person's share of the documents that could name them | L183 |
| 4 | The semantic map moves in on a range of dates, or on a term | L189 |
| 5 | A search for a very common word stops listing your own notes and summaries first | L184 |
| 6 | Opening a shared collection drops a summary prompt this device doesn't have | L191 |
| 7 | *Look Up in NARA*'s general search shows more than its one best match | L187 |
| 8 | A file on a country's export trade names the exporting country | L187 |
| 9 | Chronology's days and Related Documents' settings outlast a relaunch | L196 |

**Decided on December 28 and 29:**
- **1, yes.** *Flows* gets a choice, collections or central files (answer 947; L188). And a row of its own connects the two (969; L208).
- **2, by series** (930; L182).
- **3, yes.** A share is of the dated documents in volumes whose editors tagged people (954; L206).
- **4, yes, everywhere:** on a range, a term, a volume or a subseries (968; L189).
- **5, the documents' own text** sets the order for a very common word (939; L184).
- **6, drop it** (935; L191).
- **7 and 8, both** (934; L187).
- **9, keep the reader's changes** (946; L196).

### Rules that still bind

**The queue**
- One pull request lands at a time. The orchestrator squash-merges once A and B pass, the branch holds `v2`'s head, and its session recorded its Mac runs. That was 1.1.1's mandate (decision 857), and the owner has renewed it for this queue (decision 1550). GitHub's auto-merge stays off. `v2` is merged into a branch normally, never `-s ours`.
- **C hasn't passed on `v2` since 2026-12-18.** GitHub's Xcode 27 image starves the simulator (`actions/runner-images` issue 15553), and 1.1.1 went out on the Mac's landing sets instead (decision 1487). Until the image is mended, each row's landing set stands for C. Where GitHub gives B no runner at all, the landing set stands for B too (answer 648).
- One fresh session for each row, started from its brief here and its issues, and ended at the merge.
- **A new fault joins the row that has its files.** One that loses a reader's work, or that 1.1.1's readers report as broken, goes to the head of the queue.
- **`v2` could be released at every merge.** A row lands whole, or it waits.
- **`v2` is open to the rows from this plan's merge on** (answer 928). If Apple needs a new build of 1.1.1, it comes from `4313ab3a`'s code, on a branch cut from the tag `1.1.1-release`, and `v2` takes the same change.

**A row's work**
- **It shows its defect first** (decision 183): a failing test, or the defect seen in 1.1.1 (1867), before it changes anything. A claim that doesn't hold is reported, and the row goes on without it.
- **A finding is offered, not taken** (decision 183). A finding becomes an issue on the owner's word.
- **No index version and no new stored property on a `@Model`,** except where this plan names one: L193's setting (answer 764), and L204's index version 82 once the owner has said so.
- **Tests are scoped while developing.** The landing set owes the rest, in one `Scripts/heavy.sh` call: `swift build --target FRUSCoreKit` and `swift test` where the diff names package input, build-for-testing with the OS pinned, the unit target (`-only-testing:FRUSExplorerTests`), the Mac build and `Scripts/check_repo_hygiene.py`. **No row cuts a test or a check to save usage** (answer 707).
- **Shared code:** `CLAUDE.md`'s four rules, and after the merge a note for the web edition on the row's own pull request. 17 rows change it: L182, L183, L185, L186, L187, L188, L189, L191, L193, L194, L195, L197, L198, L199, L201, L203, L204. L184 joins them, since answer 939, and so do L205 to L211.
- **The app's text** follows `.claude/rules/copy.md`. A new sentence goes to the owner, read with real values. A row edits the manuals where it changes what they describe, and keeps the *AI Generated* notice (decision 94). It re-points the EditableContent ranges it moves. A test that pins language is a reminder, not a bar (decision 9).
- **A layout is looked at from an iPhone SE to a full iPad,** before and after, before the owner sees its page.

**House rules,** which the orchestrator passes to each row
- One heavy job at a time on this Mac, through `Scripts/heavy.sh` (`CLAUDE.md`). Start no build from empty under about 40 GB free, and no UI run under 25.
- Never `devicectl --remove-existing-content` on a device. Never launch the installed Mac app or `open frusexplorer://`; use the check copy, one at a time. Never drive the owner's TestFlight apps, and never enter credentials.
- Never sign the shared iPhone 17 simulator (iOS 27.0, UDID `80CF0F18-4AA2-4F46-93D0-6821B64E2C47`) into iCloud. Never launch the app on a cloned simulator before installing it there.
- A keyed or metered harvest (the National Archives', for one) needs the owner's confirmation first. So does a download, with its file, source and size.
- Delete only regenerable build products. Never delete source, uncommitted work, shared caches, the owner's caches or the kept indexes: version 81's, `~/Library/Caches/FRUS-Explorer/l171/idx81/frus.db`; R12's at version 78 (decision 846); and `~/Library/Caches/FRUS-Explorer/l91/runs/full-l91-ios/frus.db` (v77). Clone one to use it (`cp -c`), and never open it in place for writing.
- Anything posted outside this Mac needs the owner's word and the exact text: issues, comments, closes, labels, tags. There are two exceptions: the web edition's note on a merged pull request (decision 852), and the watch's issue (decision 853). **Nothing links one of the Office's pull requests outside a code span** (decision 706), and nothing is posted to HistoryAtState/frus without the owner's word.
- Archives, uploads, tags and shard pushes are the owner's. Never deploy or reset the CloudKit schema. Never run CI by hand.
- Don't touch the owner's main checkout without their word. Any use of the Mac's screen, keyboard or pointer is asked for first.
- The website never mentions the web edition (decision 844).

### L181's, 2026-12-28

*1551 is the owner's (answer 936). The others are this row's own choices, and the owner can change any of them.*

1551. **`CLAUDE.md` loses its clause on the test that CI left out, and the ten test files stay** (answer 936, "Both as recommended", at 01:34:11 UTC on 2026-12-28; L181 read the owner's own message, and the question it answers, in the orchestrator's transcript). Chosen over changing the app's code so that the ten can be mended, and over hearing more first. Issue 2412 stays open for that part.

1552. **A row of the UI suites' index holds what a run is read against, and nothing else.** What a suite checks, how it reads the screen, what it measured and which code it fails on go in its runbook entry. The other way was to cut only the longest rows, which would have left the next rows to do this again.

1553. **A late try of the cancelled download's test isn't judged, and is made again with more time.** Not one long wait instead: that would only move the moment at which a busy Mac fails it, and the test would take as long every time.

1554. **The walk closes the guide where it meets it, and doesn't wait for the indexing banner at each launch,** as the issue has it. The banner that the other suites wait for, *Volume N of M*, never shows on that launch. So only the wait's fixed four seconds would have helped, at every launch of three suites.

1555. **The full-width window's case skips in a whole run, and isn't moved ahead of the one that narrows a window.** Moved, both would run. But the cases that now follow the narrowing test what the teardown does with narrow windows (L153), and would lose that.

1556. **The layout's record was completed, not made again.** Making the layout again gives the same bytes and a new date, and nothing else.

1557. **`AuxWindowCloseTests`' check of the app in front goes by XCTest's own wait.** Not by a Browse tab that reads as hittable, though the failed run's log showed one: with the Home Screen in front one reads so too, and the check would have passed #1368's defect.

### L184's, 2026-12-28

*1558 to 1561 are the owner's (answers 938 to 940). The others are this row's own choices, and the owner can change any of them.*

1558. **The Mac's three texts are as this row's page had them** (answer 938, "Yes to all", at 01:37 UTC on 2026-12-28).

1559. **The same words searched and then asked keep a row each, on iPhone, iPad and Mac** (938). Chosen over one row that holds whichever ran last.

1560. **For a very common word the documents' own text sets the order** (answer 939, "The documents' own text", at 01:38 UTC). Chosen over scaling the notes down to the best document, which left one of them first in most of these searches, and over leaving the order as it was.

1561. **A question's count in the log says "closest matches"** (answer 940, "Yes", at 01:55 UTC), as Search's header does, and in rows already there. Chosen over leaving "results".

1562. **A search is kept as it was sent, and what describes the results reads that.** The other way was to write the row's filters down apart from the search, which would have mended the log and left *No Results* and Facets describing filters that hadn't run.

1563. **Whether a search is kept is asked of how its run ended,** by one rule both view models call. A check for the missing model alone would have been a line, and the next way for a search not to run would have needed another.

1564. **The switch over a held list is front matter's alone.** The rest of *Search Scope* says what words are looked for in, and a question reads none of it.

1565. **A search weighs its notes whenever one holds the words, and otherwise runs the statement it ran.** The orchestrator asked for an ordinary search's statement to stay as it was, if it could. It could, by asking first whether a note beats the documents, but that cost an ordinary phrase up to a quarter more time. So the statement stays where no note holds the words, and elsewhere the list stays, row for row.

1566. **A user's store attached to the web edition's server keeps the order it had.** Its notes are scored over every user's rows, none of them empty, so a note there can beat every document for an ordinary word too, and the rule would reach much further than it does in the app.

### L185's, 2026-12-28

*1567 and 1568 are the owner's (answer 945), and 1577 is the orchestrator's word, which the owner was told of. The others are this row's own choices, and the owner can change any of them.*

1567. **What the Concordance and Collocates say, in the owner's words** (answer 945, "Yes to all / Every sentence as written. VoiceOver says a score first, then the counts", at 05:24:52 UTC on 2026-12-28). *No Lines* and its sentence; the line for a page where some documents have none, for one and for more; Collocates' sentence when it finds nothing; the two for a search with filters and no words; the two sentences of answer 836 go from the note at the top of Collocates; and three passages in both manuals. All as `L185-page.md` has them. Chosen over changing a sentence.

1568. **VoiceOver says a Collocates row's score first, under Evidence** (the same answer): "Score 7,835.1. 30× more often here · 1,630 nearby · 31,228 series-wide". Under Concentration nothing changes, since the row's multiple comes first already. Chosen over the score last, and over *Log-likelihood* for *Score*.

1569. **What a match is, for all three, is what the search counted.** A phrase is one match, from its first word to its last. A word marked `=` matches its own spelling alone, and one with a `*` whatever opens so. *Rejected:* one list of stems with a flag on each, which is what let a phrase's words stand alone.

1570. **Of three words near one another, each needs both of the others, and a word given twice is near itself.** It's FTS5's own rule (`fts5ExprNearIsMatch`): a set of one place for each part, with no more than N words between the end of any and the start of the one that starts last, and every place in some such set counts. Its tests ask FTS5 the same.

1571. **A document's heading is read where its text has nothing.** 883 headings are parted by a footnote in the text, and the index keeps them whole.

1572. **Around a phrase, Collocates counts its words from the phrase's two ends,** so "within 10 words" means ten on each side of it.

1573. **Every word a search looks for is left out of Collocates' ranking, near its match or not:** a *crisis* beside "missile crisis" too. The brief asked for the query's own words, and an opening such as `militar*` has more of them than were typed.

1574. **The passage shows a phrase whole, and the search's rarest word still decides where it starts** (#1760). A phrase is as rare as the rarest of its words. A word that the search leaves out is never marked.

1575. **The page says nothing of a document whose volume has been removed since the search ran.** Its text is gone, so the reason under the lines wouldn't be so.

1576. **A search with filters and no words has a sentence of its own on both pages,** since the other blames the reader's notes. A person's *Find all mentions* is one.

1577. **The app's stemmer is SQLite's** (the orchestrator's word, 01:28 UTC on 2026-12-28; the owner was told). It works on a word's bytes, by the C code's own order of rules. A suite compares it with SQLite's tokenizer at run time, over every ending the rules name, so nobody has to trust a list. *Rejected:* asking SQLite for each stem, which would need a connection in every scan.

1578. **The matcher's cost is guarded by its read alone, against stemming every word.** *Rejected:* a lower limit on the old comparison, which a scan with its gates taken out would have passed on a text of few words (2.2 to 2.4 times, where the limit would have been 2).

### L183's, 2026-12-28

*1579, 1580 and 1585 are the owner's (answers 932 and 941). The others are this row's own choices, and the owner can change any of them.*

1579. **A person's line is the office that wins a vote of their volumes** (answer 932, "Every volume votes", at 01:25:35 UTC on 2026-12-28). Each volume votes for the office it gives, with the square root of its documents that name the person, and the office is shown as most volumes word it. Chosen over the office with the most documents behind it, which had 98 of the hundred right and none wrong, but 87 against 93 by the first words, which is what a row in People shows; and over hearing more first.

1580. **The Office's own line on a person's page shows only where no volume says the same for them** (the same answer). Compared as the rule compares two offices, and a line cut short is read as the beginning of a longer one.

1581. **The description and the role come from one entry.** The other way was to vote on each, and they could then name two offices.

1582. **A note that only points elsewhere has no vote while there's a real description.** *See Ngo Dinh Diem* tells a reader of the volume where to look, and tells a reader of the app nothing.

1583. **People and the merge list look through names held in memory; Person Analytics and Search ask the index.** The first two hold everyone already, and answer each letter without a wait. The kit's tests hold the two answers together.

1584. **The kit's older lookup by main name alone is gone** (`rollupsMatchingName`), since nothing calls it. The web edition doesn't either.

1585. **The entries that stand under the wrong person are separated in this row,** in a commit of their own (answer 941, "Yes, in L183", at 02:01:33 UTC on 2026-12-28), each after it's read against its volume. Grouping version 16 carries both this and decision 1579.

1586. **An entry stays where its documents name the person it stands under,** though its list names someone else. An entry is two things, a line in a list and the documents tagged with it, and a reader who opens a person comes for the documents.

### L186's, 2026-12-28

*1587, 1588 and 1602 are the owner's (answers 942 to 944). The others are this row's own choices, and the owner can change any of them.*

1587. **A volume's new documents are named in *After an Update*, in the words and on the screens that the owner was shown** (answer 942, "Yes, as shown", at 05:11:57 UTC on 2026-12-28). A row for the volume, *47 new documents*; its list, **New Documents**, with "A volume update added these 47 documents."; and **Mark Reviewed**, with "Mark Reviewed takes this list out of After an Update. With iCloud sync, it goes from your other devices too." Chosen over also saying the count on the update's own row in Keeping Current, over other words, and over hearing more first. They knew that **Mark Reviewed** stands in the list and not in the bar, where it cut the title short at larger text sizes. They were told of the update that lands with the app closed (1597), and didn't say no.

1588. **Browse's button for downloaded volumes has the filter's picture, three lines in a circle, filled while it's on, and All Volumes' tile has a list's** (answer 943, at 05:22:32 UTC on 2026-12-28). Chosen over a disk, over a filter that opens a menu, and over changing something. With it came the words on iPhone and iPad while it's on: "5 downloaded volumes by era, 1894–1981" on the Subseries tile, "This list shows only subseries with downloaded volumes." over the subseries, and "This list shows downloaded volumes only." over one subseries's volumes. The Mac has the picture alone.

1589. **A document that an update adds has a kind of its own, `added`, in the table that already holds the changes.** Chosen over a new column, which needs an index version, and over working it out later from the order of the rows, which a re-index can change.

1590. **All of an update's new documents are recorded before its first batch.** A batch can be cut short, and the pass that finishes it is no update by the rule, so a document left to its own batch could go unnamed.

1591. **A volume removed and downloaded again names what it gained while it was away,** as the changed ones do (R-5).

1592. **A document that comes back is new, whatever its hashes say.** It was called changed, which it wasn't.

1593. **Only documents are named.** A chapter's own text and a page of front matter have rows too, and an update can add one, but neither is a document the volume prints.

1594. **New documents and changed ones are marked reviewed apart.** A reader who has gone over the changes may not have seen what came.

1595. **Each list says what it leaves out, in a sentence of its own.** The subseries' line can't be the volumes' one: a subseries in the list still counts all its volumes, so "This list shows downloaded volumes only." wouldn't be true over it.

1596. **Each of the three pages keeps what's on the screen until its new contents are ready,** and its rows keep their identities, so the reader's place doesn't jump.

1597. **Every downloaded file is written down before it's put in place, whether or not anything is there to hear of it.** The orchestrator had proposed doing it where nothing hears. This also catches a file that waits its turn when the app is closed, and the web edition's server had come to the same rule by itself.

1598. **The mark is a file of its own for each volume, beside the volumes.** Not a list in the app's settings, which a download and a pass could each write over the other's change. The kit can read it, so the rule stays in one place.

1599. **Marked before the move, not after.** An app closed between the two then owes a pass that changes nothing.

1600. **After an Update hears Keeping Current's own count of ended updates.** Chosen over the count of finished passes that the three pages follow, since a rebuild of the whole library would have it read 553 times while the page is open, and over the rows themselves, which would draw it again at each step of every download.

1601. **A settings row's button goes under its words at the accessibility text sizes, in the shared row.** The owner decided it for a row's value (answer 854), and the button is the same case. Chosen over a layout for this row's own button, since the three rows it reaches on iPhone and iPad are all on this page.

1602. **The line for changes that carry none of the reader's research has a Mark Reviewed** (answer 944, "Yes, add it", at 14:50:35 UTC on 2026-12-28). Pressed, the line goes, and so does the note over each of those documents, on the reader's other devices too with iCloud sync. It asks nothing first, since nothing of the reader's is at stake. Where a changed document carries their research, its volume's own **Mark Reviewed** stays the only one. Chosen over leaving the line as it was.

1603. **One press writes its reviews in one go.** The ledger was read once for each document marked, which is as slow as the square of their number, and a line over every volume can mark thousands. It's read once now, for a volume's button and for a list of new documents too.

### L182's, 2026-12-28

*1604, 1620, 1627, 1634, 1635 and 1641 are the owner's (answers 930, 950, 949, 964, 965 and 966), and 1634 made 1605 to 1633 theirs too. The other seven are this row's own choices, and the owner can change any of them.*

1604. **The owner's: an Archives Visit lists the National Archives' records by series, and each series lists its boxes** (answer 930, "By series", at 01:13:50 UTC on 2026-12-28), as this row's brief has it. Chosen over by box, with unrelated boxes kept apart. Records that print an accession number and no series go by that number, a tier or a note belongs to the whole series, and the 601 documents with no series stored come apart.

1605. **A printed accession decides the entry,** whatever office the note names before it, since one shipment is one set of boxes. *OSD Files* and *OSD/Admin Files* print FRC 69 A 7425 for the same shipment. The entry is called by the name more than half of its notes print, then by the number: *OSD Files, FRC 330–76–0197, RG 330, National Archives*. **An embassy's files are the exception:** they go by the embassy, because one accession can hold the files of several (66 A 878 has Saigon's and Phnom Penh's).

1606. **What makes two printed accessions one:** leading zeros, dashes, an *A* some volumes leave out, and a record group printed apart. **Any other letter, part or digit keeps them apart.** Each pair joined was read.

1607. **What makes two printed series one:** punctuation, spacing, capitals and a short second year (*1970–73*, *1970–1973*). A name that differs by a word stays two. Two record groups never share a series: *Executive Secretariat* is the State Department's in Record Group 59 and the Treasury's in 56, and each entry says which.

1608. **A long name is read whole.** The parse stops at 60 characters, which left 207 notes with no series. A note that names nothing but a record group goes by it (five notes, all of Record Group 263).

1609. **Which boxes share a line.** One line for an accession, for a lot, and for an entry number of NARA's finding aids, since boxes are numbered within each. Any others share a line only where the notes print the same words before the box. The words are the notes' own, and nothing is guessed. A line is never cut. The longest of the National Archives' has 18 boxes, and the longest of a library's 78 (*NSC Files*, in `frus1969-76v06`).

1610. **"Acc." and "Accession" stay words.** 55 notes print the number that way. They name their series too, or the number stands as its name already.

1611. **A key moves only where it must.** A series keeps the key it had, which is the one its boxes 1 to 9 used, so a choice saved on it stays put. Where notes print a name two ways, the key is the one most of them give.

1612. **A choice saved on a box shows on its series:** the tier and the note, which opens with its box there ("Box 29: Ask for this one first"), since it was written of that box, and where two boxes have their own, the series' own row first, then the one made first. The other is listed under Stored targets.

1613. **An excluded box doesn't take its series out of the packet,** unless every box of it that the visit reaches was excluded. It would hide boxes the reader wanted. The box's row stays under Stored targets and says that it was excluded.

1614. **A change to an entry that shows an older choice is written to a row of its own,** which starts from what it showed: a series that shows one box's choice, and any entry that shows one saved on a key no entry has now (*Box 70*, *National Archives*, *Central Intelligence Agency*, or a series and its box). The older row is left as it is, so a device still on 1.1.1 finds it, and it's under Stored targets here. Written to the older row, a new choice would leave the entry as soon as a document from another job, or another shipment's Box 70, joined the visit.

1615. **A choice whose documents are now in several entries shows on none of them.** It's kept under Stored targets, which names them. "Box 70", and 1.1.1's shared "National Archives", are such.

1616. **The access line's color.** It warns where a series is restricted, and where NARA records no status for one of the series that claim the lot, since both mean asking. It doesn't for "Unrestricted", or for a divided lot whose series are all recorded as unrestricted.

1617. **At an accessibility text size, an entry's name stands over its tier,** and not beside it, where it broke inside its words. At every other size the row is as it was.

1618. **On the Mac, what a group says under its heading is the group's first row,** since a Mac list draws a heading on one line and cut the sentence short. The Department of State's group has it too.

1619. **A central-file entry** says why it has no box numbers only for the documents whose notes print none. Some 20 notes of nearly 6,000 print one.

1620. **The owner's: the CIA's records stand in a group of their own, with an entry for each job number, and D3 changes for the CIA** (answer 950, "An entry per job", at 13:42:59 UTC on 2026-12-28). Each job number has its own entry, tier and note, in a group outside College Park's section and outside the email. D3 sent the CIA's records to College Park because CREST was read there. That ended on January 17, 2017, when the CIA put CREST online, nine years before D3 was written, and CREST holds copies of what's released, not the job files. The reader is told instead that *FRUS*'s editors found the records at the CIA, that CREST is at cia.gov/readingroom, and how to ask for the rest. `ResearchFacilityTests.ciaRoutesToCollegePark` held D3, and is `ciaRecordsAreAtTheCIA` now. D3 stands for the Department of State. Decisions 1621 to 1626 are what the row chose within it.

1621. **What makes two printed job numbers one:** dashes and spaces, leading zeros, and a letter *O* printed for a zero (*80–BO1676R*). A letter that one of them lacks keeps them apart (*80–B01285* and *80–B01285A*). The entry has the form that most of its notes print.

1622. **An entry is called by its files, its number and the CIA:** *DDO Files, Job 79–01228A, Central Intelligence Agency*. The files are named where more than half of the job's notes print one name for them. The word "Files" or "Records" alone isn't a name.

1623. **The notes that print no job number share one entry,** *No job number, Central Intelligence Agency*. It stands in the group by the alphabet, as every entry does.

1624. **A tier, a note or an exclusion on the old entry** follows to the job where a visit cites one, and is under Stored targets, by decision 1615's rule, where it cites more. The notes with no number count as one of them, which answer 950 leaves unsaid: in four of the 138 volumes, a visit cites one job and has such notes too, and the choice was made on both.

1625. **The group comes after the Department of State's,** in the plan and in the packet, and like it is no repository: the summary doesn't count it, an export of one repository leaves it to the full plan, and the email has nothing of it.

1626. **The group's line names two ways to ask,** the Freedom of Information Act and mandatory declassification review, since the law lets the CIA leave its operational files out of a search under the first (50 U.S.C. § 3141), and *FRUS* cites some of those.

1627. **The owner's: a library's collection lists its boxes** (answer 949, "Yes, list them", at 13:14:38 UTC on 2026-12-28), as a National Archives series does, each under the words its notes print before it. Decisions 1628 to 1631 are what the row chose within it.

1628. **Six lines, then a button.** Nine in ten of the libraries' entries need no more in a visit of a whole volume. The button is **Show all boxes**, with no number, since a line can hold several boxes and one box can stand on two lines. The packet has no such limit, and neither has the email in it.

1629. **A box is listed as its note prints it,** with a space at a dash closed up (*H –117* is *H–117*). "Boxes H–67 and H–68" are two, "H–176 and 177" are H–176 and H–177, and a span, *570–573*, is one entry. Two forms that differ in a dash, a space or a zero before the number are one box (*SR 94* and *SR–094*), in the form most of the notes print, and a list goes by the letters and then the number. One box in the series has a name in place of a number, *President's Evening Reading*, and is listed by it.

1630. **Two wordings of one file are two lines** (*Nuclear Testing, General, Vol. I* and *Nuclear Testing—General, Vol. 1*). Nothing in the notes says they're one.

1631. **The list is of the documents *FRUS* published.** A box that a footnote cites stays with its citation.

1632. **One rule for every entry** (the orchestrator's yes of 13:37 UTC, told to the owner). A lot cited through the Department of State and an agency's own files list their boxes as a library's collection does, each under the words its notes print before it, and say of how many documents the notes print none. A lot inside a National Archives series keeps decision 1609's one line.

1633. **Suitland's line** (the orchestrator's yes of 08:57 UTC). An entry says that *FRUS* cites it at the Washington National Records Center where a document's own citation opens with the center's name, whichever archive the index gives it. A later mention of a copy there doesn't count. The entry stays under College Park, whose staff can say where the records are now, and the email asks. An entry that is not all there says how many are.

1634. **The owner's: an Archives Visit is as it was shown, with every new sentence** (answer 964, "Yes, as shown", at 20:25:22 UTC on 2026-12-28), on a page with pictures of 1.1.1 beside the new version. Decisions 1605 to 1633 are the owner's with it. The orchestrator had three words mended after it: "so neither shows" of two entries, the H-Files' line without its parentheses, and the count in decision 1643.

1635. **The owner's: a document whose note gives a shipment's number goes to the entry with that number** (answer 965, "By number", at 20:51:42 UTC on 2026-12-28), though the note prints no archive or record group: into the entry that has it, where the visit has one, and into one of its own where it doesn't. Two record groups with one number stay apart. Chosen over leaving such entries by their files' name. Decisions 1636 to 1640 are what the row chose within it.

1636. **Which notes it reaches:** the 112 whose own citation opens with the records center's name. 135 more documents, in 25 entries (*ECA Telegram Files*, *MSA–FOA Director's Files*), print a number and name no place. They stay as they were, by their files' name, with the number over their boxes. So do the ten that the parse reads nothing in, under *Confirm before you travel*.

1637. **A misprinted number is left alone.** *FRC 330–4–083* (`frus1969-76v24` d157) keeps its files' name, since a guess at the number would send a reader to another shipment.

1638. **The embassy's rule holds here too** (decision 1605): *Bangkok Embassy Files*, FRC 68 A 5612, keeps the embassy's name.

1639. **What the entry is called.** Where a National Archives note cites the shipment, the entry keeps the archive and the record group, and all of its notes count for the name. Where none does, it's called by its files and its number, *OSD Files, FRC 330–780002*, with no archive or record group, since no note gives one. A comma that a volume prints inside the number isn't kept (*FRC 330–73A, 1975* is *FRC 330–73A–1975*), since a comma parts the names in a label.

1640. **A choice saved on the files' name** follows its documents to their shipment, and is under *Stored targets* where they are from several, by decision 1615's rule. Its exclusion doesn't take the National Archives' documents out with it, by decision 1613's. Where a document of the visit still goes by the files' name, the choice stays there. A choice made on a shipment stays with it when a note with the record group joins the visit, and the entry's key changes.

1641. **The owner's: the draft email to an archive names the reader's tiers first, and then the files with the most documents** (answer 966, "My tiers first", at 20:56:08 UTC on 2026-12-28). The tiers go in the reader's order, and of two files with as many documents, the one that more footnotes cite is first. Chosen over the most documents whatever their tier, and over the alphabet. Decisions 1642 and 1643 go with it.

1642. **The rest of the draft keeps that order:** the files it asks for help to locate, and its questions. The packet's own list stays by tier and then by the alphabet, since it leaves nothing out.

1643. **"6 targets."** A visit whose records are at no repository gives their number and no more, since the headings under it say where they are. The owner was told, and didn't object.

### L191's, 2026-12-28

1644. **A collection's file leaves out a summary prompt that this device doesn't have** (answer 935, "Drop it", 01:32:43 UTC on 2026-12-28). The section or the document follows the collection's prompt. One that the device has is kept. The kit asks its host, by `holdsPrompt`, and a host that says nothing keeps every id. Where the store can't be read, the app keeps them all.

1645. **A file of the reader's own, opened on a new device before its prompts have come, loses them, and nothing waits for iCloud.** *Rejected:* waiting for the first import, since nothing says that it has ended; and keeping the id with a mark, which is what stopped a colleague's export.

1646. **With no prompt chosen, the export sheet says the export's own sentence before Export, as a line of its own under what prints** (answer 952, "Yes to all", 14:53:27 UTC on 2026-12-28). It's said with a prompt that's gone where a collection has both, a paragraph each. The error an export stops with is unchanged.

1647. **Cancel in the save panel leaves Export Complete as it was.** Nothing else happens on the way out: the file stays in its temporary folder, and **Save To…** can be pressed again.

1648. **In a page under 600 px a document's text closes up its side margins, and at 504 px they're gone** (answer 952). By degrees, so that nothing jumps as a window narrows; and in the collection's own sheet, since only there do two pairs of margins stand one inside the other. *Rejected:* the change in `ReaderPage`, which the issue names: the reader has one pair, and its lines hold 40 characters or more.

1649. **In WebKit a heading asks for room below itself, and only WebKit reads that rule.** 5rem for a heading, and 16 for a section's, since a document's title, citation, address and own heading follow it, with 4 more for each heading straight under it. *Rejected:* one rule for both engines (L134's, decision 920); `break-before` on what follows, which moves whole documents; and a script that measures the page, since an exported page has none.

1650. **A document closes on one margin of 6rem, on paper,** where it closed on 48 px of padding and a margin of 3rem. The space is the same, and it no longer takes a page of its own.

1651. **A block of the text that prints nothing makes no paragraph in a Word file, and no line in a PDF.** A table's cell and a list's item still make theirs: Word asks for one in each cell, and an item has its bullet.

1652. ***Show Parts* outlines and names every part of the page that a reader can change, and a click opens what changes it** (answer 952). A heading and a note open in Contents, ready to type in, since their words are all that a reader changes there. What **Apparatus** prints opens at its switch. The project's lines and the query log come with the rest, though the issue doesn't name them: without them they'd be the only lines on the page with no outline. *Left unmarked:* a passage, which nothing in the app changes, and the contents list, whose links would lead nowhere.

1653. **Pointing at a heading or a note on the Mac does what a click there does.** A heading's row is selected and its title is edited in its own white field. A note's words take the caret, and whatever row was selected stays selected. The inspector stays as it is in both cases: it holds a section's defaults, and a reader who points at words wants the words. *Rejected:* selecting a note's row too, as the first form did, since a selected row is drawn in the accent color, where the note's words stay black (3.84 to 1, where the app keeps to 4.5). That is so today for a reader who clicks beside a note's words, and is a finding.

1654. **A row takes a request for the keyboard once, within a second of the click.** A list builds a row as it comes into view, so the request has to stand for a moment, and must be gone before the reader scrolls back to it.

### L189's, 2026-12-28

*1655, 1657 to 1659 and 1661 to 1664 rest on the owner's answers (760, 955, 958, 959, 967 and 968) and on the pages they read. 1656 and 1660 are this row's own choices. The owner can change any of them.*

1655. **A map keeps at least a third of the page with no card open,** on every device and at every text size (answer 967, "One line", at 23:36:15 UTC on 2026-12-28). The introduction folds first, then what stands under the map. A Mac folds nothing: its text has one size. Chosen over controls that stay in a third of the page and scroll there.

1656. **What stands under a map is told from its text's line height, not measured,** since it can't be measured while it's folded. The figures are the walk's, for the map that needs the most, so the three maps fold alike.

1657. **The folded line says what's shown,** *Whole corpus · Color by Regions*, and not "Controls" (967). The sheet opens at half height, so the map stays in view behind it, and holds the graph's key and the map's own line as well.

1658. **A name is one that historians use,** in books, finding aids or the volumes' own notes, for that document, with its year (answer 760, "Yes, use names", at 02:02:51 UTC on 2026-12-22). A paper with a number goes by the number. Where two of a graph's ten have one name, as the Yalta communiqué's two printings do in the 1940s, each label adds its volume. The owner took all 564, over the hundred that show for the whole series, a president or a decade, and reworded 29 of them: two in their own words (answer 955), fifteen (958, "Make all 15") and twelve (959, "Yes, all 12"), from 16:19 to 16:29 UTC on 2026-12-28. So a name is added, reworded or struck only on their word.

1659. **A label with a name leaves out the document's volume and id,** which are on the card, in the table and in VoiceOver's words. That gives a phone's graph room for six of the ten, where an iPhone SE had one.

1660. **A name may take three quarters of the graph's width where there's room,** and otherwise what a volume's topic may: two fifths, 260 points at most. On an iPad, a Mac and a saved picture none is cut.

1661. **Region names give way to the larger region's.** The largest keeps its name, and one that would touch it is left out. The table and VoiceOver's list have every region, as before.

1662. **A slice's way back is under it on an iPhone,** upright or sideways, and in an iPad's narrow window. On an iPad and a Mac the card has room beside the slice, and stays.

1663. **A range, a term and a scope of volumes never move the camera by themselves.** The button offers it, where it brings the map four times closer at least (answer 968, "Yes, everywhere", at 23:37:39 UTC on 2026-12-28). Chosen over the button on a range and a term alone, the growing points alone, and leaving the map as it was. It works on every set of whole volumes, a subject's and a reader's own list among them: "everywhere" covers both (the orchestrator, 23:56 UTC), and the page can't tell a subseries from the same volumes chosen by hand. One control, one rule. A set of the reader's own is framed whole when it's chosen, as before, and has no button.

1664. **A point grows by the square root of the zoom,** eight times at most, so no view is more crowded than the whole map (968). A marker keeps its size, as before.

### L206's, 2026-12-29

*1665 and 1666 are the owner's (answers 954 and 960), and 1668 is the orchestrator's choice, which the owner was told of. 1667 is this row's own. The owner can change any of them.*

1665. **A person's share is of the dated documents in volumes whose editors tagged people** (answer 954, "Yes, change it", at 15:38:08 UTC on 2026-12-28). Chosen over leaving it as it was, with the line that says people from before 1952 are undercounted, and over offering both, since the two differ only where the old one misleads.

1666. **A year or a decade with fewer than 15 of them has no share** (answer 960, "Yes, at least 15", at 16:41:11 UTC on 2026-12-28). Any number from 14 to 42 leaves out the same years and decades of the series, and a low one is kinder to a scope of one small volume. It's tested once a decade is added up.

1667. **The kit's two older counts are gone,** and FRUS Explorer Light's build stops where it reads them. Left in place, they'd have let it go on dividing by the old count under sentences, which are the kit's, that describe the new one.

1668. **A person whom Person Analytics goes on showing is found again before anything is read for them, by Search's rule** (the orchestrator's choice, at 07:40 UTC on 2026-12-29; the owner was told of it that morning). Chosen over a row of its own right after this one, which would cost another landing set, and over keeping it with the findings. Someone whom no volume names any more leaves without a sentence, where Search has an alert.

### L188's, 2026-12-29

1669. ***Flows* draws the central files as a layer of its own, from one menu of three** (the owner's answers 947 and 969, which took the page and every sentence of it as shown). Joining the two kinds is row L208's. "Between printed documents" is "Between collections", since it was true of both. *Rejected:* a second control beside the first, since the choices don't combine: a citation to an unprinted document in a central file is counted by volume, and not by the file that cites it.

1670. **A file is drawn as it's cited, and never folded.** `POL 27 VIET S` is a file, where the ranking has `POL 27`. A chart of twelve bars has to fold. A diagram of what leads where doesn't, and folding would turn every reference from the war's file to Vietnam's elections into one from a group to itself.

1671. **Where a file's years reach two of the Department's manuals, its name is what they agree on, in *Flows* and in the ranking of central files alike** (the owner's answer 970). It's the rule that the Subject-Numeric File's two handbooks have (decision 68). For 1948–1960 the ranking gains 702 names, over 18,947 documents, those of six of its chart's twelve files among them. They show in the full list and in the table saved from it, and VoiceOver reads them with the bars. The bars show numbers alone, as in 1.1.1, until row L209 puts each file's name under its number (the owner's answer 985).

1672. **A file's card opens its Archival Neighbors, and its page in Browse.** A file cited in several filing periods has a page for each, since a number's meaning can change with the period, so the button asks which. The hand-off to Browse is in three files outside the analytics: `AppState.swift`, which holds the page asked for (`pendingBrowseArchives`), and `BrowserView.swift` and `MacCorpusBrowserWindow.swift`, which open it on an iPhone or iPad and on the Mac.

1673. **The list of files is searched by number, by name and by another name of the country,** with spaces, case and accents left out. A document's whole number finds its file.

1674. **A control is a menu where its names don't fit side by side, and buttons where they do** (the owner's answer 972). The system makes each segment as wide as the others and draws its name at 13 points whatever the text size, so the row is measured by its widest name. *Rejected:* a menu on every iPhone, since an iPhone 17 has room for Browse's three.

1675. **On an axis with no room for every label, a range goes before a single number,** so the bar after 9 says it's 10–19; and "Through 1947" takes two lines.

1676. **A drag that stays between two bars changes nothing.**

1677. **Both clouds of a comparison are sized by one measure** (the owner's answers 956 and 973), and words hidden from either are left out of both. A word left out of one alone would look like a word that only the other uses.

1678. **A library with nothing in it is read again too,** each time the page is shown and each time the index changes. It was read once, so a reader who indexed their first volume with the page open went on reading *No Source Notes Yet*.

1679. **The saved table of collections says of how many in the screen's own words,** and in a server's words on one.

1680. **VoiceOver stops at each decade of a chart over years, and each line of a chart has stops of its own** (#2401, L206's finding, and the owner's answer 975). They're the chart's accessibility children, which take the place of the system's. *Rejected, each after a probe on the running app:* labels and values on the marks, which nothing reads once a chart has more than a few; a format on the axis, a locale on the chart and a descriptor, which change nothing; and dates, which read "Jan 1940 to Jan 1960" and would reach the drag, the axes and the exports. A stop a year was too many over the whole series: 130 for one term. **On a chart by year that shows ten or fewer, each year is a stop,** since a decade to a stop would leave 1961–1963 as one. The system makes a stop to a year there too. *What this rule gives up:* detail on charts of roughly 11 to 30 years. Over 1948–1962 the system made eight stops, of two years each, and this rule makes three. The years one by one are in the audio graph. The limit stays at ten years, as the owner approved it (answer 975); they were told of this afterward, on 2026-12-29. *Rejected:* a limit of twenty. **Each stop stands over the years it names,** halfway to the mark on either side, by the places the chart itself gives, which are read as the chart is drawn and not only once VoiceOver asks.

1681. **A stop says the decade's own figure, in the words the marks had.** A share is the decade's counts over its totals. The years one by one are the audio graph's, which is untouched.

1682. **A row of controls gives each its own width, and the system says how wide segments are.** A width worked out here was wrong by two points and cut three names. *Kept:* the finer rule for Browse's three, which fit an iPhone 17 by a hair and did before.

1683. **In *Focus File* a whole word comes before a part of one,** so "russia" opens with the Soviet Union's files and not Sakhalin's "Russian portion."

1684. **A menu's button has one arrow on the Mac, its label's,** and a picker that's all a menu holds lists its choices there. The label's is the arrow that every device draws, and *Focus*, beside two of these menus, has the same one. *Rejected:* the Mac's own, since *Focus* opens a sheet and can't have it, so one row would have two kinds.

### L187's, 2026-12-28

1685. **The page's five parts are as it showed them** (answer 957, "Yes to all", at 16:25:20 UTC on 2026-12-28):
    - *General keyword search* "lists up to five records".
    - A foreign envoy's letter that names no legation says "The writer represented Great Britain in Washington at the time, so this is a note from that mission."
    - A roll whose title in the NARA Catalog misprints a year says so, with the days it covers, only where the right year is proved.
    - A file on export trade is named with the exporter's own controls, over *Export trade* for all.
    - Four passages go in the iPhone and iPad manual, and three of them in the Mac's, which doesn't describe the link for a series cited by name alone.

1686. **A number of the decimal file shows the main name that its own filing manual prints** (answer 953, "Yes to all", at 15:19:16 UTC on 2026-12-28). The manual of its own years decides, though the name is an old one to a reader today, since the file is the Department's and its name is evidence. The exceptions are in `L187-codes.md`: `56C`, `70E` and `94C` take the combined table's words, and the brackets stay on *Arabia (Arab League)* and *Tripoli (Libya or Libia)*. Names that the shown one says already aren't listed beside it.

1687. **A file under 400 names its exporter, the country after the point** (answer 934). The heading's own zeros name no place, as answer 708 had it.

1688. **A letter from a Central American state has the rolls whose titles name that state, or name none.** Where its own mission's roll has no title in the Catalog, it has none. A wrong roll marked *Likely* is worse than none.

1689. **A letter that names no legation is a foreign envoy's note where its heading says so, or where the volumes print other notes of that name from one country, and only one, that year.** It's marked *Possible*. A name isn't enough without the rest: Mr. Herbert of 1894 was the Secretary of the Navy.

1690. **A roll whose title misprints a year has the year in which it follows on from the roll beside it, within a month.** A year that only fits is no evidence. A title that runs backwards has the one reading, a 6 for an 8 or an 8 for a 6, that puts it in order between its neighbors.

1691. **The names of countries come from the files that footnotes cite as well as those of source notes.** New outlines and abbreviations still come from the source notes' files alone, since each is a page of the scan to read, and a country is a line.

1692. **The Department's link asks one rule in the kit,** which looks in both tables of places and at the series' own name.

1693. **The Catalog's part of the page has six states, one rule in the kit for both views,** and says nothing it doesn't know. A search that leaving the page cut short says nothing.

1694. **Every search of the Catalog sends the names of the National Archives' own specification of version 2,** in a commit of its own. By the specification, and not seen live.

1695. **Whether a document's file is the Numerical File is SourceNoteKit's rule,** which the views, the client and the export for developers ask.

1696. ***69, Part 2* of the despatches from Central America ends on December 8, 1900, the one day its title gives.** A correction of that roll alone, and no rule for a title of one date: the eight others with one date stay open, since nothing says what they hold.

1697. **An enclosure's rolls are those of the day its own dateline prints.** One that prints no full date (*French Consulate, Ningpo, August, 1862*) keeps the day it was given before, the last printed under its number, which puts the three of that kind on their right rolls.

### L198's, 2026-12-29

*Answers 977, 978, 980, 983, 984 and 1067 are the owner's. The rest are L198's own.*

1698. **The app's own error keeps its sentence, and for any other the caller gives one.** `ReadableError` marks the first kind, since the system's errors are `LocalizedError`s as well. The other way was a table that turns each of the system's errors into a sentence, in one place. It can say that a disk is full, but not what the reader was doing, which is the half they need.

1699. **A cause is read from an error's codes, down to the error beneath it, and never from its text.** A failed save says only that a file couldn't be saved. The error inside it says that the disk is full.

1700. **A sentence is split by cause only where the reader would do something else.** So a full disk has its own, and a file that's missing and one that's locked share theirs. Four causes are told apart, and everything else is one.

1701. **A reset goes on, and says at its end what is left.** Stopping where the index failed would have left the rest of the reader's research in place. A shrink that didn't finish is said like an index that wasn't cleared: either way the words are still in the file, and the same step takes them.

1702. **What couldn't be saved is taken out of memory,** in one place (`addingAllOrNothing`). Leaving it there was worse than losing it, since it came back later, by itself.

1703. **A volume's file that can't be read is a failure at every read.** An empty one counts as damaged: it opens, and there's no volume in it.

1704. **The scan lists the places that may read an error's text,** exactly, and fails when one goes as well as when one comes. A rule in the guide alone would have let the next one in.

1705. **Where a Concordance can't be read, it says so under its own title,** *No Lines*, as Collocates does under *No Collocates*, and counts nothing.

1706. **The Mac counts results only for a search that looked.** One that failed is left out along with the model's offer.

1707. **A path in a log is private, and not dropped.** A developer with Xcode attached still reads it, and so does the admin of a server that runs the same code, whose log ignores the mark. Dropping it would have left a line that says only that something opened.

1708. **The list that *Check Integrity* makes stays SQLite's own, under what to do about it.** The owner's page says that it stays, for a report. So it's one text that can be copied, and it isn't the first thing a reader meets.

### L197's, 2026-12-29

1709. **On an iPad with the Research rail open, a bar under the reader's own column turns the page** (answer 979, "The bar / Under the text, naming the documents on either side, as on the Mac", 14:01:16 UTC on 2026-12-29). *Rejected:* the edges' arrows, which an iPad has with the rail closed. A touch near one while the reader selects or annotates turns the page, and with the iPad upright each lies over the first letter of every line.

1710. **The bar is there whether or not *Edge-Tap Page Turn* is on.** The setting is for a touch near an edge that turns the page by accident, and a button can't be pressed so. The keyboard's commands don't follow it either.

1711. **The bar names a page by the Mac's rule, and never cuts a number,** since *Doc 4…* names another document. Where there's no room, this page's own number goes first, and a section's heading is cut at its end. A long press shows it whole at the largest text sizes, and VoiceOver reads it whole.

1712. **A summary's line says its part, in the words a batch run has, wherever one summary of a document is made** (answer 981, "Yes to both / The line and Stop as drawn, and “Summarized in parts.”", 14:57:52 UTC on 2026-12-29): the rail on iPhone, iPad and the Mac; over the page on an iPhone or an iPad while the rail is out of sight, for a first summary too; and in the review of a changed document. VoiceOver reads it when it's asked, and isn't told of each part.

1713. ***Stop* asks nothing, and frees the page at once.** Nothing of that summary is kept, the ones there were stay, and no error is shown.

1714. **A summary being made belongs to its document.** It goes on when the reader leaves the page and is saved, as before. A page or a sheet that opens on that document shows it, and a second press finds the one that's going on.

1715. **The corrected types an index was given are listed with the pipeline's stamps.** *Rejected:* a table in the index, which every export of it would have to leave out; and a list kept by the app's own layer, which a pass that stores a volume goes around.

1716. **No floor for an empty set of corrections,** as the notes' sweep has. One document corrected and then undone leaves an empty set, and that's the ordinary case. What tells an undo from a store that hasn't come yet is the settled import.

1717. **A finished summary of a long document says *Summarized in parts*** (answer 981), on iPhone and iPad, where it said *in sections*. The line above says "part," and a batch run always has.

1718. **At the accessibility text sizes, an earlier summary over the page steps aside while another is being made.** The two don't fit an iPhone SE's screen at the largest. The rail scrolls, and shows both. *Rejected:* one line of the earlier summary, which says nothing at that size.

1719. **In an iPad's rail the line is set a step smaller, so that *Stop* stands beside it,** up to 99 parts. Where that isn't enough the button goes under the line, which wraps and is never cut.

1720. **A page opened again during a summary ends as the page that asked for it does:** with the new summary shown, or with the reason there is none.

1721. **What a model marks as bold in a summary shows as bold, on screen and in exports, and plain text loses the marks** (answer 982, "Show it as bold / Bold on screen and in exports. Plain text loses the marks", 15:01:43 UTC on 2026-12-29). What's stored is as the model wrote it. A heading's # goes and its line is bold; a list's numbers and dashes stay. *Rejected:* taking the marks out with nothing in bold, and leaving them.

1722. **Only what Markdown itself calls bold is read so,** and only bold and headings are read. An asterisk that marks nothing is the text's own. *Rejected:* taking out every pair of asterisks, which would change "2 \*\* 3"; and italics, links and code, which none or nearly none of the 6,645 has.

1723. **The list of corrected types goes when the index is emptied or its files are deleted, and stays where they stay.** Without it, a type of the reader's would be left in the index with nothing to say so. *Rejected:* dropping it at every reset, which is what this row did until L198 could tell whether the files had gone.

### L205's, 2026-12-29

1724. **A volume's day begins at midnight in Washington,** wherever the reader is. A year or a month alone has come once it's over, and a file that gives neither isn't listed. *Rejected:* the reader's own midnight, since a reader in Tokyo would be told 13 hours before the Office publishes.

1725. **A file has to be the volume it's named for, with a title.** Otherwise it isn't listed, and it's asked for again only when it changes.

1726. **What the app reads is kept on the device,** in `new-volumes.json` beside the index, out of backups and out of iCloud, and is read before the files on disk are matched. *Rejected:* iCloud, since each device can read it for itself, and a stored property would need a schema change.

1727. **A later copy of a file can move the day, or take back one that hasn't come.** It takes nothing away when it can't be read, or when it drops a day that has come: a reader may have the volume by then.

1728. **The store has one answer to which volumes the app offers,** `catalogueEntries`, and a test fails where another place writes its own.

1729. **A count of the volumes a reader can open goes up with a new volume, and one that comes from data made with the app doesn't** (the owner's answer 990). Two sentences say more exactly what they count, so that they stay true beside it: on People and Person Analytics, and on Subjects.

1730. **A file that waits for its day is not a published volume** for an export's claim. One that gives no day, or can't be read, counts as one, since the claim must never be wrong the other way.

1731. **When an update covers the volume, the bundled entry stands, what was kept goes, and the volume is indexed once more,** once, by L186's mark. Its references to printed pages of other volumes were settled without the pages it alone cites.

1732. **The note comes before what a version itself brings, the newest day first,** and it's told once: not again on that device, nor by a later version's note of the same volume. A new reader's first run marks the volumes then listed.

1733. **The app looks again when the reader comes back to it and as a day begins.** That asks nothing of the network. It asks for the list again at most once a day (the owner's answer 991).

1734. **The release runbook begins with a reading of the file on the day it lands** (step 0), since readers can now open a volume before anyone here has.

### L211's, 2026-12-29

1735. **A chapter is new when its line in the Office's file says published and our own list doesn't,** from midnight in Washington on the day the line gives. *Rejected:* telling a chapter by its documents, since the app would have to read the whole file, up to 9 MB, to know.

1736. **Our list of volumes carries the chapters,** so that a chapter that came out between our build and a device's first reading isn't missed. *Rejected:* comparing with what the device read last, which a new device hasn't.

1737. **A file is read again only when its size isn't our list's.** A chapter takes the place of a short notice, so it can't leave the size as it was.

1738. **Several chapters of one volume are one piece of news.** The days are left out where they differ.

1739. **A chapter that came with its volume isn't news,** where the volume itself is newer than the app: only one with a later day is.

1740. **The copy itself says which chapters it holds,** by its own beginning. Its size can't: a correction changes that too. A copy that says nothing of chapters is taken to lack the new ones alone.

1741. **A volume's count of documents is left out from the chapter's day,** in every row, until an app update. The volume's page gives the copy's own once it has the chapter. A subseries' total stays as it was.

1742. **"Another chapter"** is for one whose title the app doesn't have, which can only be in a volume newer than the app. *Rejected:* reading the title from the reader's copy, since three sentences more would serve a case that may never come.

### L192's, 2026-12-30

1743. **A letter typed in the Mac's Collection settings draws the field, the window's title and the page's own text, and nothing else.** The pane's texts are in an object that its body doesn't read, it holds no query, and it's compared before it's drawn. *Rejected:* making each reading faster and leaving the drawing, since a letter drew the pane two or three times and built its toolbar and rows each time.

1744. **What's typed there is saved a second after the reader pauses,** and at once when they close the popover, go to another app or quit. *Rejected:* a save at each letter, which draws everything on the screen that reads a stored model; and no save of its own, which leaves it to the system's autosave.

1745. **A reading of a collection's entries is kept until something it read changes,** by the same means that SwiftUI uses to know when to draw a view. So an entry from iCloud or another window is noticed as before. *Rejected:* a count or a date of the last change, which something has to remember to move.

1746. **Text Color asks for its picker again every 3.2 seconds, five times in all, while the reader waits there.** *Rejected:* asking once more, which a process held back four seconds outlasted; starting the picker's process as a text is opened, for readers who never color a word; and a line that says the picker is on its way, since most of the time it comes at once.

1747. **A menu that is a row of a list answers wherever the row is tapped, on iPhone and iPad.** One view does it (`MenuRow`), for all three. *Rejected:* a button that opens the choices in a dialog, which looks and reads differently from every other menu in the app.

1748. **The sheet is as the owner's answers 771 and 962 have it.** A color chooses and never hides. *Choose All* and the colors leave out what the collection has. Only colors with something to choose are offered, and where one color would choose everything, *Choose All* stands alone.

1749. **A passage is in the collection already when the same words of the same document are.** Where words stand in a document twice, their places tell them apart, but only while the document's text is the one both were taken from. A color says nothing about it, since a reader can change a highlight's color after it went in.

1750. **A note's words can be read whatever they stand on, and what's stored for them, and for what's typed among them, doesn't change.** On the Mac a chosen note's words stand on a text field's ground. And words with no color of their own, or a fixed black, are shown in the text's own color, which is white in the dark appearance. *Rejected:* turning a chosen note's words white, as a heading's title does, since they can have colors that the reader gave them; and AppKit's color mapping for the dark appearance, which turns the reader's own colors around as well.

### L190's, 2026-12-30

*1751, 1752, 1754, 1755 and 1761 rest on the owner's answers and on the page they read. 1753 is the orchestrator's, by the owner's rule on second editions. The rest are this row's own, and 1763 to 1765 come from its looks. The owner can change any of them.*

1751. **Volume Connections draws every volume where it can be seen and chosen,** blue where it cites the volume at the center, orange where it's cited by it, and half of each for both, with a line for each way and a key (answer 1005, "Yes, as drawn", at 19:14 UTC on 2026-12-29). Chosen over keeping green. Circles are drawn at 18 points, and down to 9 where a sheet can't hold them.

1752. **A volume that the catalog doesn't list goes by the name its id gives,** "FRUS, 1981–1988, vol. XII", and its card says "The app’s catalog doesn’t list this volume, so you can’t download it here." (answer 1006, "Yes, as drawn", at 19:18 UTC). Chosen over the charts' short form, and over a line that says why.

1753. **An edition that the catalog leaves out counts as the later one it lists** (the orchestrator, at 19:14 UTC, by the owner's rule of November 2 on second editions). One rule where a volume's graph is read, for any volume whose later edition alone is listed. A first edition that a reader added from a file of their own stays a volume of its own.

1754. **VoiceOver says a volume's references both ways,** "70 references to this volume, 13 from it." (answer 1007, "Yes, with the counts", at 19:19 UTC). Chosen over the direction alone.

1755. **A document's graph draws in groups what its canvas has no room for,** and leaves nothing out (answer 1014, "In groups", at 19:53 UTC). Chosen over a cap of the nearest and most cited, and over leaving it. It's whole where each circle has 60 points a side, about where half the circles have room for a name, and otherwise it takes the finest of four groupings that gives each 70.

1756. **A group is of one kind and one basis.** Documents that cite the center, those it cites and farther ones are never together, so a group has their color. A group of years whose documents are all of one volume is that volume's. On the network a group's line shows no footnote, since it stands for many. On the timeline it shows its documents'.

1757. **An opened group may need a sheet larger than the screen,** up to four times as wide, which is as far as the graph zooms out. It's shown whole, and *Reset view* shows it whole again. That holds for the timeline too, and there for a canvas too low for the circles of one date, such as an iPhone SE's with the sheet at half height.

1758. **Past one hop, only the line that leads each circle back to the center pulls it.** The center and its direct references are pushed apart twice as hard as the rest (5 to 2.5, archives at 2), chosen over 24 sets of weights on 173 drawings: the first tried, 6, 3 and 2, cost direct references their names.

1759. **The list opens a group for the document chosen there, and closes it for the next.** A reader going down a list of hundreds would open them all. A group the reader opened stays open until *Close Groups*, a new depth or another document at the center.

1760. **Where the three columns of a one-hop graph don't fit, or one of them holds a group, it's placed as a network.** They keep 60 points between two circles however low the canvas is, and a group's name takes two or three lines.

1761. **The short key says "Further hops",** on a second row where one can't hold the words (answer 1020, "Further hops", at 20:02 UTC). Chosen over *Farther* and *Cited document* on one row. Its text, and the line's over a graph in groups, stop growing at the first accessibility size, as a bar's does (answer 671).

1762. **A circle takes a touch as far as 24 points from its middle, and never over another circle.**

1763. **On the timeline no circle leaves its date.** It moves up or down, and where the date is full the timeline is larger. The first mend pushed circles to the side there, as the network's step does, and measured over real graphs it put some as far as 906 points along the axis, among another year's.

1764. **A group of dates is settled before any is opened,** so that opening one changes no other. An opened group's archives widen the *Undated* column. While the groups were made again for that width, in this row's own first version, a tap on NSC 68's largest group left it closed.

1765. **The drawing is the canvas's size, however large the graph's sheet.** It scales what it draws, and the hit areas over it are scaled as views. A sheet drawn as a view of its own size came out blank on a simulated 13-inch iPad. It was 8,444 pixels wide, and the simulator allows one surface 8,192. It wasn't tried on a device, where a drawing of that size would take over 200 MB.

### L208's, 2026-12-30

*1766, 1768 to 1770, 1772, 1773 and 1775 rest on the owner's answers and on the page they read. The rest are this row's own. The owner can change any of them.*

1766. **A document counts under the file its source note gives, and under its collection only where the note gives no number** (answer 1003, "Yes"). Chosen over counting only what no diagram had, 8,749 references, which leaves out nearly everything after 1960, when the editors wrote "Central Files" before nearly every number.

1767. **The references between a collection and a file are a list of their own in `provenance-flow-index.json`, with its own collections and files,** so that the two shipped lists stay byte for byte. Chosen over adding to the shipped vocabularies the 61 collections and 412 files that they lack, which renumbers every row. The file's schema version stays 1, since an app made before the list reads the new file, and one made after it reads the old.

1768. **The entry is called "Between collections and central files," and stands third, before *To unprinted material*** (answer 1011, "The full name").

1769. **One list has collections and files, with one search** (answer 1012, "Yes"), which is L188's. A collection is found by its name, by who holds it, and by its lot's number, however typed. What follows a slash is cut only after a number, or "S/S" would be looked for as "S".

1770. **The diagram is laid out from its words, on every layer and device** (answer 1004, "Yes / On every device, for every kind of reference"), and its numbers are the kit's, `ArchivalFlowGeometry`, since the web edition draws the same one.

1771. **A name that three lines don't hold is cut in its last line's middle, by the system.** Chosen over the Network's cut, which keeps a lot's number whole: it counts characters, and the room here is in points.

1772. **The info item on citations counted in neither diagram gives way to one that says a document can count in two** (answer 1013, "Yes"). It had a number typed by hand, and the page prints it from the data now.

1773. **An Archives Visit asks `NamedFileSeriesRouting` before it says College Park** (answers 1066 and 1070, "Yes, all three"). Papers at a place that has no page in a visit are under *Confirm before you travel*, as a note that names that place is. Chosen over a page for the Library of Congress, for Princeton and for Yale, whose addresses and hours nobody has confirmed.

1774. **"Traman Papers" is the Truman Papers in that table,** since the printed pages say "Truman". The two files of the papers that the 1948 volume cites by name, the President's Secretary's File and the Official File, are in it too. Only a bare name counts: two notes of 1950 name the Elsey Papers and their library, and they're read as before.

1775. **Archival Analytics draws, saves and searches a repository's name, and groups and colors by its keyword** (answer 1071, "Full names"). The two older lists are searched by one rule in the kit, `AuthorityCollectionRecord.isFound(by:)`: each name begins with its keyword, so either form finds the same collections, and a test holds that for all 26 repositories. Chosen over giving the authority the full names as its keywords, since they're part of each record's id.

### L194's, 2026-12-31

*1776 to 1779, 1781 to 1786, 1788 and 1793 rest on the owner's answers and on the page they read. The rest are this row's own. The owner can change any of them.*

1776. **The reader's own sets are in the scope's own menu, under *Your Research*,** and not in a second control beside it (answers 1015, "Yes, as drawn", and 1016, "Yes"). Person, Cross-Reference and Archival Analytics don't take them.

1777. **A chart counts a set whole, and only what's indexed here, and says so** (answer 1018, "Yes"). A saved search is counted past the first 1,000 results that the maps and the clouds take. A tag's documents are its own list's and not the index's copy of it: the two agree but for the moment after a tag is given. An open chart follows its set's records, and reads what's indexed again at its next load.

1778. **A chart opened from a search counts the documents that the search looked in, whatever narrowed it** (answer 1019, "Yes, always"). With one volume scope, one set or one tag, that is the chart's scope, and whole years are its years. With any other filter, or two of those, the scope is the search itself, dates among its filters. The chart is of the search on screen as it ran, and is offered over the results of words alone.

1779. **Every chart opens on its scope's own years** (answer 1028, "Yes, everywhere"): the first and last year of its documents, less a preface or a list of sources, which is dated when its editors wrote it. Years that the reader sets stay through a change of scope, until *Reset*. Years set back to the scope's own are none set, so they follow the next scope. A document from before 1861 is on no chart, so it doesn't stretch the years.

1780. **A chart takes its years from what opened it, or its scope's own, and never from the chart before.** On the Mac, whose window stays open, a search with no dates had opened on the years of the search before it. A saved chart keeps the years it was saved with, so one that 1.1.1 saved over a volume opens on 1861–1992. A recent entry is written once its years are known, so it comes back on them.

1781. **The axis has half a year of room at each end, and a chart of ten years or fewer has a mark at each** (answer 1028's page).

1782. **A cloud's word is charted, or searched for, inside the cloud's own documents by two items of its menu, worded for what the cloud is made of** (answers 751 and 1016). *Search within this saved search* looks in all of its results, as the chart does, where the cloud counts the first 1,000. The search items keep *Search for this term*'s reach, the reader's notes and summaries among it.

1783. **Each item looks for every form that the cloud counts** (answer 1017, "Yes, all the items / The older two items as well, and a tap on the word"). The forms are a table in the kit, 343 forms of 269 words. A form is in it where it finds more of the documents that clouds counted than it adds others. *Proceeding* stays out, as the owner was shown. Chosen over a tally from each cloud's own count: a cloud kept from before has none, and with a table every device looks for the same.

1784. **A name of several words goes in quotation marks** (answer 1024, "Yes").

1785. **A question in the log is asked again on Meaning, from its words alone** (answers 951 and 1021, "Yes / Ask it on Meaning, where the app offers the model"). In the moment after a launch when there's no engine to ask, its row looks for its words, as every row did.

1786. ***Person id* gives way to the address of the person's entry in a volume's list of persons** (answer 1022, "The entry's address"): the entry that most documents name them by. Three volumes print their list in a section with another name (`frus1873p1v1`, `frus1873p1v2` and `frus1945Berlinv02`), and the address goes there. In three more the file gives the list no place of its own (`frus1917Supp02v02`, `frus1918Supp01v02` and `frus1932v04`), so the address is the volume's.

1787. **On the ranking's axis, two people of one name are told apart by the volume that names each most,** where the app's own number did it. Eleven names are shared, by 22 people.

1788. **A search saved inside a working corpus is counted inside it** (answer 1037, "Yes, everywhere"). L195 has Search go back inside.

1789. **A set handed to Search takes the place of a corpus the reader had chosen in Filters, and that corpus doesn't come back when the set is left.** The bar over the results says at each moment which it is. Filters shows a set in a section of its own whenever its list of working corpora can't: a collection, a saved search, another search's documents, or a corpus deleted since.

1790. **A smart collection's word cloud reads the first 1,000 results of its saved search,** as a saved search's own cloud does, and says so.

1791. **A figure's facts line has the set's bare name,** as the maps' has, and the method's *Scope* line says what it is.

1792. **A cloud whose set has nothing to look in says why, and Search isn't opened.** The words are the first sentence of what the chart says of the same set.

1793. **Thirteen variants of approved sentences stand as written** (answer 1072, "As written"), for a set of one document, a search with no name, and a half-sentence in each manual.

1794. **Where the line on a set would take the chart's room, it scrolls in a strip two rows tall,** as the word cloud's note does. At the largest text size it takes five rows of an iPhone SE's screen, and the chart had 13 points left. It has 108 now.

### L210's, 2026-12-31

*The owner's answers 984, 1068 and 1069 are what this row was made on. These are its own. The owner can change any of them.*

1795. **Each store of the index has one function that steps a statement, and it throws where a row can't be read.** A scan holds that, with a list of the ten places that may step one themselves, each with its reason. *Rejected:* a check at each of the 83 places, which the next statement to be written wouldn't have.

1796. **A table or a column that an index hasn't got is "none," and no failure,** where SQLite says so as it prepares the statement. Every other error is one. *Rejected:* taking that for a failure too, since a page can open an index that an earlier version made, and would call it damaged.

1797. **Where a place wasn't on the owner's page and an approved sentence says exactly what failed there, it takes that sentence.** A read that only leaves a gap goes on, with a line in the log. A gap is a failure where a reader would take it for an answer.

1798. **A page link whose page can't be read asks the bundled map all the same where it's a citation,** and not where it's a line of a volume's Contents. A volume on the device with no index open counts as one that can't be read.

1799. **A suggestion is judged gone only by a device whose index holds the suggestion's own volume, whole.** An addition to answer 1068, whose words are about the documents that led to it. Every candidate comes from this device's index, so without it a phone that has the project's volumes and not that one would go on deleting what a Mac found.

1800. **A suggestion that is in the project now goes wherever its volume is, unless it was dismissed. A document that has left the project has no more say in what it led to.** So a device with few volumes can list more than 24.

1801. **A collection's blocks and a visit's packet go on asking through functions that don't throw.** What asks for them remembers the first failure and refuses the whole (`IndexReads`). *Rejected:* making the functions throw, since a hundred places conform to them, the web edition's among them.

1802. **A collection with documents in it isn't resolved where the index wouldn't open.** The Zotero file's mark for an editorial note doesn't stop an export.

1803. **A write of an indexing pass that fails stops the pass, as a read does.**

1804. ***Meaning Search* waits for the app's files as *Match Files* does.** It had the same fault, on the same page.

1805. **A volume waiting to be tried again is in the queue that every page reads.** The manager's own list says which ones wait.

1806. **The one-time move of tags out of the index is done when they've been read and saved,** and no sweep of the index's tags runs before.

1807. **A table of people whose addresses can't be read isn't saved,** as a collection isn't made of what could be read (answer 1069's text 65). The page's alert has the people's sentence.

1808. **Where the index can't say whether a volume, or a list of its, is in it, what the app last knew stands, and the page goes on to ask for what it shows.** Only that read says what is wrong. *Rejected:* the sentence at the question too, which would stand over a chapter that can be read.

### L193's, 2026-12-31

*The owner's answers 764, 981, 1043 to 1050, 1052, 1074 and 1075 are what this row was made on. These are its own. The owner can change any of them.*

1809. **A document's number is counted in one place,** `CollectionDocumentNumbering`, over the collection's entries before its repeats are dropped. So a document added twice has two numbers, and a preview that shows part of a collection gives the whole collection's.

1810. **The number is said once.** Where a title or the citation leads, it's inside that heading. Where the volume's heading leads, it's in the name of the document's region, and the printed line is hidden from VoiceOver.

1811. ***Items* prints the word given to *Item* until it has one of its own,** and the Note lists that word once.

1812. **A click or a tap on a number, with *Show Parts* on, opens the collection's settings at the switch,** and never the document's, since the number is the collection's to change.

1813. **In a list across volumes, a volume's documents share its name,** at the place of the first of them, and semicolons part the volumes.

1814. **Every source note's dot goes to the heading's end,** one under the heading too, and so does a numbered note's mark that stands over it (83 documents). A space parts it from a mark that ends the heading already. A number goes before that mark and a dot after it: in each of the 46 headings that have a number at their end too, the one over the heading is the lower. This goes further than answer 1050's words, by the same rule.

1815. **A PDF's marks are raised by 0.28 of the text's size,** the most that makes no line taller at any size the exporter uses. *Rejected:* the third in the owner's picture, at which a heading's line grows by a point and pages move.

1816. **An opening and a closing are the volume's lines in the PDF as in Word,** by one rule, `CollectionPageText.letterParts`.

1817. **A table's box is the outermost table's alone.** It takes the keyboard's focus, so that it can be scrolled without a pointer, and does nothing on paper. The word cloud's tables stand in it too.

1818. **The setting is no template's, and isn't in *Same Settings for Others*.** A template holds how documents are presented, and this is how the collection names them.

1819. ***Opening, as it prints* draws the number too.**

1820. **The research export's version 9 is the version after 1.1.1's,** and a later row of that version adds its fields there.

1821. **Both manuals take the words of answers 1074 and 1075 where they describe the import,** though they don't quote a whole text. They had repeated the old ones, and said *record* where the screen now says *items*.

1822. **A headnote's draft is kept under the collection's entry,** and not under the document, which may be summarized in its own page meanwhile.

1823. **A headnote is drafted from the volume's file where the index can't be read,** since the file has the same text. Only where neither can be read does the card say so.

1824. **On paper a number asks for the room that a section's heading asks for,** 16rem, in Safari's engine, so that it goes to the next page with the document's heading where that doesn't fit. *Rejected:* 20rem, at which none of 182 heads was left alone at a page's foot, where 16 leaves 1: it's over a quarter of a page, and a short document would leave all of that blank.

### L196's, 2026-12-31

*1825 to 1831 and 1837 rest on the owner's answers. The rest are this row's own, and the owner can change any of them.*

1825. **Back and Forward are the Document menu's first two items on the Mac,** over a divider (answer 1029, "Yes as drawn"). Chosen over the View menu, and over a menu of their own.

1826. **People and Subjects are rows of the Corpus Browser's sidebar, and the order and the filter are on the *Subseries* heading** (answer 1031, "And add Subjects").

1827. **An iPad's View menu has the five tabs, ⌥⌘F leaves the cursor in Search, and Help has the Mac's items in the Mac's words** (answer 1030, "Yes, all of it").

1828. **The five small things in the Mac's menus** (answer 1035, "Yes, all five").

1829. **Settings, Chronology, Related Documents and Archival Neighbors come back as they were left** (answer 1036, "Yes, all four"). A window's own state is kept with the window, so one that the reader closed starts afresh.

1830. **A copy from the App Store opens its own version's manual, under the release's tag. Every other copy opens the branch's** (answer 1040). Which it is, the app tells from its own copy, with nothing asked of the network, and where it can't tell it says that it isn't.

1831. **The words** (answer 1041, "Yes").

1832. **Forward is read from what a window's path does, not from the menu.** So the toolbar's ‹ leaves something to go forward to, and a page opened by any other way lets go of it. Another choice in a sidebar, and an editor closed with *Done*, are no steps back.

1833. **A menu's key leaves the page alone while another screen is over it.** Chosen over changing the tab beneath a sheet, which ⌥⌘F did and still does. It no longer goes back to the results or takes the cursor there.

1834. **What a reader changes in a window is kept beside the window's value, and never put into it.** The value finds the window again (#357), and on the Mac it finds the window that a list was opened from.

1835. **An iPad's guide is presented over whatever its window shows,** a sheet included. SwiftUI's own sheet would wait, and open by itself once the reader had closed the other.

1836. **A menu that is one picker lists its choices on the Mac alone** (`listedInMacMenu()`): an iPhone and an iPad list them already, and in that style they'd put a name over them.

1837. **Every search in the Mac's History menu ends with its count** (answer 1081, "Yes, every line"). The words go in whole: macOS lets a menu take 60% of its display's width and cuts a longer line in the middle, so a long question keeps its count, and VoiceOver reads all of it. Chosen over shortening the words in the app.

1838. **An iPad's menus ask the app which of its windows is in front,** where the Mac's read a focused value. With a keyboard attached as the app opens, iPadOS has the app write its menus once, and a focused value that changes later doesn't have them written again. In front is the app's only window on the screen or, of several, the one that UIKit says has the keyboard. As a window opens or closes, iPadOS changes the windows' states, their looks and the keyboard one after another, in another order in each of its two modes, and says nothing of the keyboard. So after each change the menus look at once, and again in a quarter of a second, in half a second and in one. The question is `UIApplication.keyWindow`, which UIKit deprecates because it answers for all of an app's windows at once, as is wanted here. *Rejected:* items that never dim, which would look as if they could be chosen in a document's window; and leaving the five keys out.

### L199's, 2026-12-31

*The last two are the owner's. The others are this row's own, and the owner can change any.*

1839. **Searches are put to a second pipeline over the same file, and not to a connection of the first one's.** The pipeline's actor does one thing at a time, so a search has to be somebody else's work. The kit could open such a pipeline already, for the web edition. Chosen over moving the search's code out of `IndexingPipeline`, which would have been thousands of lines for the same effect, and over running it off the actor on `auxDb`, where it would read what the grouping hasn't committed.

1840. **A question that the second pipeline can't answer is put to the first.** So whatever goes wrong with the new connection, a search does no worse than it did. The log says when that happens.

1841. **A search waits for what someone has just done, and for nothing else that the pipeline does.** That is a note, a summary, a tag, a corrected type, or the removal of a volume, counted from the moment it's asked for. It waits for those before it and for none after. What a launch or an iCloud import writes again isn't waited for.

1842. **It also waits while the index is emptied, while the text index is made again, and while the documents' subjects are numbered again by a new version's list.** Each leaves the index wrong or empty until it ends, and a search waited for each of them before.

1843. **A search during a grouping reads the people as they were grouped before.** The new grouping comes as one commit, so no search reads half of it.

1844. **A question of several statements reads one state of the index.** It holds for the app's reader and for the web edition's live connection. The pipeline that writes has no need of it.

1845. **A pass puts a table's new rows in the place of the old ones in one commit, one table at a time, and a removal is one commit.** One commit for all of a pass's tables was ruled out long ago: it would hold the index for half a minute.

1846. **Past 64 MB the index's log is emptied after each volume, and new questions wait meanwhile.** Behind one search after another SQLite can't empty it at all, and trying held each volume up for five seconds. A question that takes longer than a second is left alone, and the next volume tries again.

1847. **A reset waits up to two minutes for the search being answered,** where five seconds is the rule. A search for an exact word as common as *government* takes a minute over the whole series, and a reset that gave up would leave what it erased in the file.

1848. **The reader isn't among the stores that are opened again after a rebuild.** Everything that replaces the index writes into the same file, and the reader keeps no read open between two questions.

1849. **On every device, Return on the words already searched searches them again, unless their search is under way.** *Search Error* tells the reader to try again, and on the Mac Return did nothing. A search under way is left alone, since it would only begin again, and one for a common exact word takes a minute. On iPhone and iPad it's the same search only with the same filters and engine, since Return can be what sends a change of those.

1850. **`CLAUDE.md` says how a search reads** (answer 1076, "Add it"): by a second pipeline over the same file, so each table it reads is rewritten in one transaction. The orchestrator wrote the commit.

1851. **The line under *Compact Database* says that you can go on searching while it runs** (the owner's "Yes, change it" of December 31, at 16:45:57 UTC, in this session). It reads: "Rewrites the search index to return its unused space to your device. It usually takes a few seconds, longer on a large library, and you can go on searching while it runs. Nothing you’ve written changes." Both manuals: "You can go on searching while it runs, which usually takes seconds; nothing you have written is touched". The key stays. A test holds a compaction as it begins and asks each question a search asks.

### L195's, 2026-12-31

*The last but one rests on the owner's answers 1077 and 1120. The others are this row's own, and the owner can change any.*

1852. **Which documents each set gives.** A collection gives each of its documents once, with the ones it only quotes from. A tag gives the documents that are tagged themselves, as Search, the maps and the word clouds count it, and not those with the tag only on a note. The item is dimmed for a set that gives none. Documents in volumes that aren't indexed are kept.

1853. **A saved search's corpus takes everything it finds, up to the 15,000 a corpus holds.** So does a smart collection's, though the collection itself prints only its search's first 1,000.

1854. **Where a search can't run, Search's own words say why,** for one that has nothing to look for or a *NEAR* that can't be searched. For anything else the sentence says to try again. A read of the reader's records that fails says that the corpus couldn't be saved, and never that there's nothing to save.

1855. **A line says what the app is doing only after 0.4 seconds.** Most searches are done sooner, and a line that came and went under a closing menu would only flash.

1856. **The menus of Research's and Saved Searches' rows are VoiceOver actions too,** as the collections' are.

1857. **Nothing new is stored to say which corpus a search was saved in.** The search already holds the corpus's documents, and a corpus's documents never change, so the corpus with exactly those is the one. Of two with the same documents, the newest is named. Chosen over a new field, which would have needed an iCloud schema change and said nothing of the searches already saved.

1858. **A search saved inside a corpus keeps the whole corpus's list,** and not only the part indexed on that device, so it opens by name on another device and once more volumes are indexed. With the project's *History* on as well, it keeps what the whole corpus and the *History* both hold. The count in *Inside 282 documents saved with this search* is of all of them, for the same reason.

1859. **What a saved search leaves out has a line of its own over the results and a row in Filters.** Its ✕ takes it off, and a project's scope chosen in Filters takes its place. If the search is saved again from there, the new one keeps the same list under its own day.

1860. **In a list of citations, a page with no number comes after its volume's numbered documents,** by its place in the volume.

1861. **A list is recorded once it's saved or handed to the share sheet,** and not when the reader cancels. Its kind is kept as *Citations (RIS)*, words that an app which doesn't know it shows as they are.

1862. **A file that took a moment to write opens its save panel from the run loop** (`AnalyticsExportDelivery.deliverWritten`), so the rest of the app goes on while the reader chooses a place.

1863. **Two CSV files keep no mark:** the broken cross-references' report, which matches the Office's own byte for byte, and the map film's sidecar, which a script reads by its first column's name.

1864. **A line at the top of the screen stays up 0.3 seconds for each word, and never under 2.6,** the time every line had. A line too tall for the screen, at the largest text size on the smallest iPhone, is made smaller until the whole of it shows.

1865. **The seven texts that say what History keeps name lists of citations too** (the owner's answer 1077, "Yes"): five in *Research Sessions*, *Export as JSON*'s footer and *Erase Everything*'s list. The approved sentences in the singular were named with them. **Browse's help text for *Working Corpora* says what they’re for,** on an iPhone and an iPad, where it named two of the places they come from (answer 1120, "Yes, as written"). **One sentence is gone from the iPhone's manual,** by this row: that a corpus is a snapshot of an actual result, and that Browse makes none from nothing. A tag's documents are no result, and a cluster in Browse makes one.

1866. **A list of citations asks the index as a search does,** through the app's search service, and what it asks of one volume is one read. So a list doesn't wait while the app groups its people, and no document has the date of one moment and the title of another. Where there is no service, which is where no index is open, there is no list.

### L209's, 2027-01-01

*These are this row's own. The owner can change any.*

1867. **What follows a second country is a subject only where all of its figures are a heading's.** `312.52611` is `312.52/611` with its slash lost, so it names Spain and Mexico and stops. By the longest heading that fits, it would have been on cemeteries.

1868. **In the manual's classes on claims and extradition, two countries stand alike where the smaller number comes first and no case's mark follows,** since that's where it files a treaty and letters on the claims of both. A mark, as in `422.11G93`, makes it one country's claim against the other.

1869. **A letter after a second country is the country's only where nothing, a figure or initials follow it.** So `793.94Commission` is Japan's and not Kwantung's, and in claims `11G` is a case of the United States' and not the Virgin Islands'.

1870. **The plain `740.0011` and `740.00111` aren't World War II's.** They hold Locarno, the Four Power Pact and the neutrality of 1936 to 1939, and keep the manual's heading. Every other number under `740.0011` was read by its documents' years.

1871. **A World War's file lists no other places.** "World War I, and 1 other" would have been Austria-Hungary.

1872. **A country printed twice is said once in relations and in trade,** where it's a misprint, and twice in a claim or a protection, which can be a country's own citizens'.

1873. **Where a file's years reach two manuals that agree on both countries and not on the subject, it has both countries.** It had the first alone.

1874. **`51K` is Vietnam in the table for the 1950s too,** though that decade's manual gives it to French Oceania. The number changed hands in 1960, and ten files, with 277 documents, begin in volumes from before that. None of them is about Oceania. The link beside the name still says that the number was Oceania's.

1875. **A search's other names for a file aren't counted as other places,** so "and 1 other" doesn't grow by them.

1876. **The chart's rows are as tall as their type,** measured in the reader's own size, and a name beside the bars takes two lines at most. A saved picture has the names beside the bars at the standard size, whatever the page shows.

1877. **A tap is read by the middle of a name and its bar,** 7.5 points over the bar's own, so that a tap on the top of a name doesn't open the file above it.

1878. **At the five largest text sizes the ranking is a list of buttons,** and each opens what its bar would.

1879. **An older table reads as it did.** The three new lists are optional in the reader, so a host that keeps the older file has the older names, and nothing fails.

1880. **VoiceOver still says "the State Department's decimal classification schedule" of the source label in Source Explorer.** That label stands beside decimal files alone, so it's exact there, and the owner's answer 1082 was about a picture and its tables. The two were one string in the code, and are two now.

### L207's, 2027-01-01

*These are this row's own. The owner can change any.*

1881. **A tap where two highlights overlap is on the one whose color is on top,** and of two in one color on the later. The card says a color and can change it, so it has to be the one the reader sees.

1882. **All text in an exported highlight is black,** as on the reader's page. On the web page only links were until now: a person's name on purple would be 2.47 to 1, and a dateline 4.34. In Word a highlighted dateline kept its style's gray, 3.47 to 1 on purple. The PDF's text was black already.

1883. **A color that this version doesn't know is gray,** on the page, in every list, and in an export, and *Gray* chooses it in *Add Highlighted Passages…*. What's stored stays as it is.

1884. **The two dots and ⇧⌘H go by when each highlight was made.** Nothing is stored for them, and a highlight made on another device counts. A passage that moves to another color keeps its time, so only the newest one's move counts. The two dots stand in the colors' usual order.

1885. **The card closes once a color or *Remove Highlight* is chosen,** so that the passage is seen as it is now, and *Remove Highlight* asks nothing more: it's two taps, as the question was.

1886. **A name can be anything, of any length, and two colors can share one.** A menu shows its first 40 characters. A name with nothing in it, or the color's own, is no name.

1887. **The names stay through *Erase Everything*,** with the app's other preferences, as its text says. They go with *Export as JSON*, and an older file leaves them alone.

1888. **On iPhone and iPad at an accessibility text size, the colors in *Add Highlighted Passages…* fold under one row, *By Highlight*,** which is Research's word for them. At the largest size three of them and *Choose All* filled an iPhone SE's first screen (L192's looks). The count goes under a name that leaves it no room. The owner has it as question 1141, as it's built, with two pictures, and hasn't answered yet. If they want it otherwise, L216 changes it.

1889. **In Settings a name is kept a moment after the last letter, and at once when the field or the page is left.** A save at each letter would have every open list read its records again.

1890. **A passage that needs review prints in amber,** as the page shows it, and not in its own color: its words may not be the ones that were highlighted. Where two highlights overlap, paper has the upper color alone, where the screen shows a mixture of the two.

### L200's, 2027-01-01

*These are this row's own. The owner can change any.*

1891. **The rows over the results always scroll on a phone on its side,** and upright only where they leave a result less than 100 points (more with larger text). The rule measures each part by itself and never the room that's left, which depends on the answer, and it holds still while the keyboard is up.

1892. **The field takes the title's place there** (`.toolbarPrincipal`), chosen over the drawer that hides: the room is the same at the standard size, and the words stay in sight. Not while the reader is typing: it moves once they've stopped.

1893. **After a turn, the result at the top is the first with half of itself, or two lines, in sight.** Where *Checklist Mode* has hidden that one since, the next takes its place. A list at its own top stays there.

1894. **The line about iCloud keeps its sentence on its side only where there's room beside the title,** and *Details* still says it.

1895. **While the results are being selected, the selection's bar stays over them** where the other rows scroll, since it acts on picks all the way down the list.

1896. **The Mac's *Collocates* takes all the room there is when it has nothing to list,** as its list does.

1897. **Back from the packet keeps a topic that's still being typed,** as *Done* did.

1898. **What a search by meaning found under a search that found nothing stands** when the phone is turned, and when the reader comes back from a document, where it ran again each time. Another search, or the same one asked for again, runs it.

### L201's, 2027-01-01

*These are this row's own. The owner can change any.*

1899. **A document's four sizes are held back together** where its text would pass the app's own, so a heading stays larger than the text under it. None is smaller than *Document Text Size* alone makes it.

1900. **The page's sizes grow by the sizes of iOS's own styles:** the text as *Body*, a heading as *Title 2*, the dateline as *Subheadline*, and the footnotes as *Footnote*. `UIFontMetrics` goes by the height of a line, and a document would have outgrown the lists beside it.

1901. **At the five sizes for accessibility the bar is there whether or not *Edge-Tap Page Turn* is on,** as an iPad's is with its rail open. With the edges gone it's the only way on.

1902. **An iPad's window as narrow as an iPhone gets the same page and the same bar.** A page counts as narrow up to 600 points, on any device. A Mac's window 900 points wide with its rail open has a page of 600, so a footnote's card there is as wide as the page.

1903. **A larger text size is for the screen.** A printed page and every export have the reader's own choice.

1904. **At the sizes for accessibility a footnote's card takes two fifths of the screen at most,** and scrolls, so that the text it belongs to is still there.

1905. **VoiceOver hears of a highlight half a second after it's made,** when the menu has closed, and it interrupts what's being said, as the app's toasts do. A highlight's own color chosen again says nothing.

1906. **A page remembers the letter it landed by** as long as that stands where it landed. Without that, a reader climbed a line in four changes of text size.

1907. **On an iPad the ⓘ at the head of the rail moves 20 points to the left,** so that it and the window's button have 44 points each and share none. It's drawn as that one is, in the plain style, on iPhone and iPad. The ⓘ of every other page stays as it was.

1908. **No control of the app may have another element in its place,** which a test reads from the source on both platforms.

### L216's, 2027-01-01

*These are this row's own. The owner can change any.*

1909. **A row whose passage the page no longer has opens the review.** An update that makes a document shorter can leave a highlight's places past the text's end, and then the page draws none of it. There's nowhere to go. The review can find the words elsewhere, or take the highlight off.

1910. **A row chosen before the document is there waits for it.** On iPhone and iPad the rail opens while a document is still being read, and where its volume isn't on the device. The page goes to the passage once it has loaded.

1911. **A row takes no more than 240 characters of its passage, and ends between two words.** That's more than its two lines hold on any device, and about a quarter of a minute of VoiceOver.

1912. **Of two highlights that begin at one letter the shorter comes first,** and of two over the same words the older. The review lists them in this order too. It went by where a passage begins alone, so two that begin together could change places from one look to the next.

1913. **After "+30 more" VoiceOver is on the first of the rows that came.** The button is gone then, and VoiceOver would have to look for its place.

1914. ***Add Note to Highlight* goes when its highlight does,** and it stays while a note is added to another highlight from that one's row.

1915. **With VoiceOver on, a row takes VoiceOver to its passage as well,** on iPhone and iPad: to the start of the paragraph that it's in, from where VoiceOver reads on. It gets there a second later, once an iPhone's rail has closed: VoiceOver goes to the top of the screen by itself then. A reader without VoiceOver keeps the keyboard where it is. On a Mac VoiceOver stays on the row, since nothing here could try it there.

### L214's, 2027-01-02

*These are this row's own. The owner can change any.*

1916. **An envoy is known by his title and country, or by his name in a year he served.** Where one of our own ministers had that name on that day, a surname alone can't tell them apart and the letter is offered both ways: Reginald Tower had charge of the British embassy in 1899, and Charlemagne Tower was our minister to Russia (`frus1899` d292).

1917. **In a foreign legation's chapter, a letter of the Department's is a note to it unless it says otherwise.** It says otherwise where it's to our own minister, by the register, or to a governor, a citizen or another department at home.

1918. **Germany's ministers from before January 18, 1871, are Prussia's too,** and the three names of the place (*Germany*, *German States*, *Prussia*) have one set of rolls. From that day the chapters on Prussia have none of the Empire's, as the test has always asked.

1919. **Colorado's list is used for the twelve rolls with no title, and for no other.** The Catalog's own titles stand where there are any, though the list differs from seven of them.

1920. **The Baltic is *Baltic Provinces* for the files before 1950 and *Baltic States* for the one after,** as *FRUS* and the later manuals print it. The owner's answer named the first.

1921. **Two names under one lot or entry number are one series where all that one says, the other says too,** leaving out "the", "Files", "Records of", years, months, and the lot's own number. The number alone isn't enough: lot 83 D 66 is *Muskie Papers* and *Office of the Secretariat Staff* in `frus1977-80v22`, and those stay two. A choice saved in 1.1.1 is found under either name.

1922. **A file that only footnotes cite is named from the years of their volumes,** by the rule that names a file from its documents' volumes. Where any document of the era is from the file, its documents decide, so a file has one name whatever the ranking counts.

1923. **An iPhone keeps its column of six controls when it's held upright.** On its side it has the two rows, since they fit.

### L215's, 2027-01-02

*These are this row's own. The owner can change any.*

1924. **Which numbers were two files is decided once, by the year each document was filed in,** in the flow index's generator, and the ranking and *Flows* both go by its list. The filing year is the file number's own date (`868.00/3–747` is March 1947), or else the document's. Where the two give one day of two years, the volume's years say which is the misprint.

1925. **A meaning is a name that a manual gives after reading the number to its last figure.** A manual that only knows the country gives no meaning of its own, so `656.9813` is one file. A volume whose years reach both meanings is evidence of neither.

1926. **Each meaning's years are the manuals' and not the documents':** 1950 to 1963, though Yugoslavia's papers in `868.00` are from 1950 to 1959.

1927. **Where one era of the ranking has only one of a number's two files, its years go unsaid.** `868.00` is *Greece — Political affairs* in the volumes through 1947. Anything else said beside a name goes in the bracket of its years: *(1910–1949; 61 also names Russia)* in a saved table, and *(1910–1949; also Russia)* in the list for *Focus*.

1928. **Where most of a file's documents decide, they need more than half.** That is the case that's left: a host with no list of renumbered files. An even split keeps what the manuals agree on.

1929. **A number that only one of the manuals reads to its last figure is that manual's.** `888.2553` is petroleum in 1950's edition and nothing in the other's.

1930. **A class that the app has no table for counts as one that might read the number otherwise.** So a file of class 3 used on both sides of 1950 isn't named by the later manual alone, unless most of its documents are from those years.

1931. **The names of 1950 to 1959 are one schedule with two editions inside it,** so that Browse keeps its one section and nothing stored by period moves.

1932. **A form ends at the country:** *United States — Bases in the Philippines* takes the article that English needs, by the same rule as L209's longer names. Where the country inside is The World, the brackets that the manual prints are left out.

1933. **The conferences' and organizations' files list no other places,** since they aren't about one.

### L213's, 2027-01-02

*These are this row's own. The owner can change any.*

1934. **Pages read by a pipeline of their own, and not by the searches'.** That one is held for as long as a search's panel is counted: 1.1 seconds for *treaty* over the whole series, and 3.6 for *government*. A document opened from the results would stand behind it.

1935. **A read has a twin of the same name for pages, and no page changes.** Chosen over changing 60 files to ask in another way, which a later page could forget. Swift takes the twin from outside the pipeline and the plain read inside it, and code inside that forgets doesn't compile. A test names each read that a page asks and that has no twin, unless it's listed with a reason.

1936. **The main thread's three small questions have a connection to themselves.** Put to the pages' reader, one could be answered from the state that a longer question had begun with, and a page would be told that a volume isn't indexed a moment after it was.

1937. **A page waits for less than a search does.** Each write says what it changes. A note saved during a grouping would otherwise have made the next document wait for the grouping.

1938. **A question that a write overtakes is asked again.** After three tries it stands in the pipeline's line, as all of them did, where no write can end meanwhile. A search isn't asked again: one can take a minute, and a long pass stores a volume every second or two.

1939. **Whatever writes goes on waiting,** and so does what the app reads to decide what to index next.

### L218's, 2027-01-02

*These are this row's own. The owner can change any.*

1940. **A pair is left out by what the data says of the two, and not by the reason it was recorded under.**

1941. **A merge made before keeps the entries it has.** Where the data has moved one of them since, the app can't tell whom the reader meant, and moving the rest would be a write to iCloud from every device, for merges that work.

1942. **A volume that waits to be tried again comes after the ones in line,** as it does when its wait is over.

1943. **In the years' box the line gives way, and never a field or *Reset*.**

### L212's, 2027-01-02

*The owner's answers 935 and 1100 are what this row was made on. These are its own. The owner can change any of them.*

1944. **What others write is brought into what the screens hold,** by a look at the store's history before each save here and after each of theirs, before whatever the reader does next. *Rejected:* a query over the entries, the brief's own idea. It would show the change and not keep a save from undoing it, and L192 took queries out of the Mac's pane so that typing stays quick.

1945. **What's typed or chosen here and not yet saved stays, and is saved last. Once it's saved, the window follows the store,** even with the insertion point left in the note. **Where another's change lands in the very moment in which a record is first changed here, the whole record stays as it is here,** since nothing says yet which part of it was typed. *Rejected:* keeping the reader's words for as long as the note stands open. A Mac left open would undo newer words from an iPhone, and two open devices would answer each other forever. *Rejected* too, for that one moment: theirs, which the first version took. A reader could have lost what they had typed or pasted, which 1.1.1 never did. What can be lost there now is what 1.1.1 loses every time, in a window of some milliseconds.

1946. **Nothing on the screen says that a note was changed elsewhere.** The system saves a change 14.5 seconds after it's made. Someone who has paused in a note for that long sees a change made to that same note elsewhere take its place, which is iCloud's own rule.

1947. **What changed here is found by comparing, and no screen has to say it. It covers every kind of record that the app stores,** on the orchestrator's word (18:29 UTC on December 31), and not collections alone. SwiftData doesn't tell which fields of a model changed. So the app reads the store's copy of a model when something in it first changes, and later compares the two. What is one thing to the reader counts as one: a note's words with their formatting, a highlight's words with where they stand. *Rejected:* a mark at each control. My first version had one at each of the six texts, and none at the switches and pickers. A setting can wait 14.5 seconds for the system's save, and in that time another device's older change to the same setting turned the reader's choice back. A field that a later screen adds would have needed a mark too, and nothing would have said that it lacked one.

1948. **A form keeps what it opened with, and saves what differs from that.** A list is saved as what was added to it and taken from it. What nobody has changed in the form follows the record. A summary prompt's text, format and fields are saved as one. **A note, a volume scope or a summary prompt that was deleted while its form stood open is kept at Save where something was changed there,** with the same id and day, so that a highlight, a search or a summary that still names it finds it. Where nothing was changed it stays deleted. The orchestrator's word for the last two (21:39 UTC on December 31). *Not a project:* deleting one unlinks what was filed in it. *Rejected:* a note with an id of its own, which nothing would point to.

1949. **A row that others add or delete is put into the list here, or taken out of it, at once,** with something unsaved beside it. **One that they move to another collection stays in the list it leaves.** A row's position is written only where it changes. *Rejected:* their list in place of ours, which is shorter. A row taken out here that others have only moved ends in neither collection, on every system measured, and a row added here and not yet saved would go too.

1950. **On paper a document's first lines ask for 20rem, and a section's heading over a document for 24,** in Safari's engine, and in Chrome each is kept with what follows it. A document that prints none of its text asks for 5rem at most, so that a list of citations fills its pages. **A document's last paragraph is left to break where it falls,** and its signature or last note keeps the *Source:* line. *Rejected:* the last paragraph kept whole. It's over 400 letters in four of ten documents, and would leave half a page empty.

1951. **A PDF's document is set in type before the heading over it is drawn,** so that the heading can ask how much room it needs. Never does a page end at its own first line, so every page has something on it.

1952. **An attachment is kept whole where it fits on a page,** when a document is printed from the reader. A table that is one keeps its rows whole with it.

1953. **A note's *Ibid.* has a row of its own only where it gives a box or film number that the note's words don't.**

1954. **A prompt travels by its name, and only the app's own. The collection's own prompt goes in the file too,** which it never did. Where a device has two of the same name, before the app has made them one, the import takes the one it will keep.

1955. **In Word the number is part of its document's heading,** on a line of its own by a line break inside the paragraph, with a space before it, so that the two don't run together where Word gives the heading on one line. **Where the volume's heading leads, the number is a heading by itself, and that heading is one level under it,** as it is under a title. *Rejected:* the number hidden in the heading and shown beside it, which Word's list leaves out.

### L217's, 2027-01-02

*These are this row's own. The owner can change any.*

1956. **A kind of source narrows the maps' scope, and is no second filter.** Everything already goes by the scope's one mask, so nothing can say something else.

1957. **The menu leaves out a kind with no document in the scope,** *Foreign Archives* among them today, and *Too few source notes*, which is no kind of source.

1958. **Another choice in *Color by* shows every kind again.** A kind belongs to its lens.

1959. **Handoff and a window that opens again show the same kind.** A build without it shows them all.

1960. **A range of days runs from the first day's start to the last day's end, in the device's own time zone,** which is how the timeline dates a document. It can be a single day, where a drag stops at 2% of the graph's years.

1961. **After a drag, *Dates* shows the days whose documents are in view.** The drag's own range stays until a day is changed.

1962. **Dark words are measured against the lightest of a note's dark grounds,** an iPhone's Research in a sheet, so a word has one color wherever it's read. With Increase Contrast on, against that setting's lighter ground.

1963. **A stop on a chart over days has at most fourteen beside it,** as many as the whole series has decades.

1964. **A table on paper may use the page's side margins,** and has narrower cells, before its type is made smaller. One that the text's column has room for on an ordinary page (468 points) is left alone, whatever paper is picked: on a smaller paper, WebKit makes the page smaller for it, as it did.

1965. **A kind within one volume keeps "in volumes whose…" after the volume's name.** Answer 1135's "those of" needs more than one volume, and a sentence that called this one a volume of the kind would be false where it isn't.

1966. **At the text sizes for accessibility the menu of the kinds counts among a map's controls,** so they fold to their line where it would take some of the map's third. It counts only while it's there, as a scope's line does. So on an iPhone 17 Pro Max at the first of those sizes, a choice of *Provenance* folds the controls that it was made in.

1967. **The row that a Mac's keyboard is at belongs to the list, and not to the window.** Research gathers its documents again each time the window is drawn (#1196), and each press of ↓ would have it do so.

1968. **A click in Research still chooses no row.** In the Search window it does. The owner's page said that nothing changes with a mouse (answer 1142).

1969. **A footnote's card is never wider than half the page,** so that one side of its number always has room for it. That's less than the 340 points it has today only on a page between 600 and 680 points wide, and a narrower page has the card as wide as itself (answer 1111).

1970. **A small button of iOS's own style stands in front of a hidden one of 44 points,** as the menus in Search have since #1918. The shape stays on a plain button's label, where it works. In Search no touch tells the difference today. A style of our own would have taken the touches too, and would have changed the frames that four UI suites measure.

1971. **With VoiceOver on, the footnote or index entry that a link leads to takes the keyboard's focus,** a second after the page, on iPhone and iPad. The page is given the keyboard first, which one that a link has just opened doesn't have. Half a second later the app asks where VoiceOver stands. While that's on something outside the page it's done again, twice at most, so that nobody is called back for ever. VoiceOver goes where that goes, and not where a page is scrolled to. Nobody else's keyboard moves. The Mac is left as it is, since VoiceOver can't be tried there without turning it on over the owner's work. As L216 does for a highlight, and by the same script.

1972. **Each tap on a link is new, and the footnote that a document is opened at is one and the same.** On iPhone and iPad the document's view names that footnote again each time the reader comes back to the document. If that counted as new, each return would take them to it. So the page goes there once, and not at all once it has gone to any other footnote. A page that's drawn again stays where the reader is, as since L201.

---

## 1. The rows, in landing order

Each issue's body holds its cause, its lines and its fix, read at `1f224be9`, or at `c43039b7` for those from #2436 on. A brief here holds what the issues don't: what comes first, what the row asks the owner, and what it must show.

| Row | Issues and answers | What it does | Asks the owner | After |
|---|---|---|---|---|
| **Wave 1** | | **What could mislead a reader, and the ground for the rest** | | |
| L181 | #2412 | Tests and records | — | — |
| L182 | #2347, #2389 | Archives Visits name the right box | By series, or by box (idea 2) | — |
| L183 | #2349, #2350, #2429 | People, by any spelling and with one fair description | The rule for a person's line, from a list; a person's share (idea 3) | — |
| L184 | #2348, #2351, #2371, #2385 | The search log says what was asked, and Filters what it filters | Two lines; a very common word's order (idea 5) | — |
| L185 | #2352, #2353, #2372, #2399 | The concordance and Collocates find what the search found | VoiceOver's words for a score | — |
| L186 | #2355, #2356, #2367, #2368, #2378, #2421 | Browse after a volume's update | Words for a new document; a button's picture | — |
| **Wave 2** | | **Archives, analytics and maps** | | |
| L187 | #2358, #2359, #2362, #2390, #2391, #2430 | Source Explorer, and what files are called | More than one match (idea 7); an exporter's name (idea 8) | — |
| L188 | #2354, #2369, #2382, #2383, #2394, #2400, #2401, #2406, #2431 | Analytics and word clouds | *Flows*' classes (idea 1); *Distinctive* in a comparison; a sentence; a minute with VoiceOver | L183 |
| L189 | #2380, #2392, #2393; answer 760 | Series Maps, and the names historians use | A design, from pictures; the list of names; moving in (idea 4) | — |
| L190 | #2384, #2427, #2436, #2437, #2438, #2439 | The two cross-reference graphs | A design, from pictures; new colors and a key | L188 |
| L206 | answers 954, 960 and 961 | A person's share is of the documents that could have named them | The fewest documents for a share; its words | L183 |
| L208 | answer 969 | *Flows* connects collections and central files | What it counts; its words, from pictures | L188 |
| L209 | answers 971 and 976 | What a central file on two countries, on a war, or on a claim is called | How a claim's and a protection file's name reads | L187, L188 |
| **Wave 3** | | **Collections** | | |
| L191 | #2373, #2374, #2395, #2396, #2397, #2426 | What a collection prints | A prompt this device lacks (idea 6) | — |
| L192 | #2366, #2398, #2409; answer 771 | A collection's editor | Its words | — |
| L193 | answer 764 | A collection's own numbers | How the number looks; **an iCloud deploy** | L191, L192 |
| **Wave 4** | | **Working corpora, and what they open** | | |
| L194 | answers 748, 749 and 751 | Corpus Analytics takes a scope, and a cloud's word is searched inside its documents | Its words | L184, L188 |
| L195 | answers 753 and 755 | Working corpora from more places, and out to a list of citations | Its words | L194 |
| **Wave 5** | | **The app around them** | | |
| L196 | #2376, #2405, #2415, #2418, #2423, #2424, #2425 | The Mac's menus and windows | The menu items' names; what outlasts a relaunch (idea 9) | L184 |
| L197 | #2370, #2375, #2417, #2422 | The reader and its rail | A progress line; how a page turns | — |
| L198 | #2357, #2403, #2404, #2407, #2408, #2435 | What the app says when something fails | Every sentence, on one paper | — |
| L199 | #2410 | A search right after indexing | — | L183, L185 |
| L200 | #2365, #2387, #2388, #2419, #2420 | Search's room, and three more on iPhone and iPad | How three screens open, from pictures | L182, L194 |
| L205 | answer 933 | A new volume on the Office's own day | Its words; the Privacy Policy's clause | L186 |
| L207 | answer 963 | Seven highlight colors, and a name for each | How seven dots fit, from pictures; **a field in L193's iCloud deploy** | L191, L192, L197 |
| L210 | answer 984 | A read of the index that fails says so | Its sentences | L187, L188, L198 |
| L211 | answer 994 | A new chapter on the Office's own day | Its words; one sentence of the Privacy Policy covers both this and L205 | L205 |
| **Wave 6** | | **Sweeps, last because they open many files** | | |
| L201 | #2428 | Accessibility, tried and mended | A walk with VoiceOver; the reader's page, from pictures | Waves 1 to 5 |
| **Added on December 31** | | **What the rows had found, and had no row** (answer 1100) | | |
| L212 | — | A collection that another device changed, and what prints | How a collection's number looks in a PDF's bookmarks and in Word's list of headings | L193, L207 |
| L213 | — | What still waits while the app groups its people | — | L199 |
| L214 | — | Eleven small finds in Source Explorer, Archives Visits and Archival Analytics | A sentence for letters whose rolls have no title; three countries' names; two layouts, from pictures | L209 |
| L215 | — | What the files of 1955 to 1959 are called | Whether it's worth it, from a count; the names | L214 |
| L216 | — | A list of a document's highlights in the Research rail | A design, from pictures; its words | L207 |
| L217 | — | Accessibility, the rest of what was found | The semantic map's key without color, and a dark blue word in the dark, from pictures | L201 |
| L218 | — | People, downloads and Search, seven small faults | The words of three chips and two sentences | L200 |
| **Wave 6, the rest** | | | | |
| L202 | #2379, #2381 | Gray lines, and the largest text sizes | — | L212 to L218 |
| L203 | #2412's last part, #2413, #2414 | Unused code, texts with no key, and what's ours alone | Whether the editing files are made from the code (D4) | L202 |
| **Wave 7** | | **What needs a re-index, in one batch** | | |
| L204 | #2360, #2361, #2363, #2364, #2377, #2386, #2402 | What the app reads from the volumes' notes | Whether this version re-indexes: yes (1100) | Every other row |

**Where rows meet.** Most rows change files that no other row does, so a wave's rows can be developed side by side, five at a time. The last column has the orders that matter. 30 files are opened by two rows, and these by three or more, where landing one at a time settles the rest:
- `SearchSheet.swift`: L184, L194, L196, L200, L201, L203
- `CollectionEditorView.swift`: L192, L193, L196, L198, L202
- `IndexingPipeline.swift`: L183, L186, L199, L204
- `AppState.swift`: L186, L194, L203
- `ArchiveVisitEditorView.swift`: L182, L200, L202
- `CollectionExportSheet.swift`: L191, L196, L202
- `MacCollectionManagerView.swift`: L192, L193, L203
- `ProjectHomeView.swift`: L198, L200, L202
- `ResearchRailView.swift`: L196, L197, L201
- `SearchFilterView.swift`: L184, L196, L202
- `SearchView.swift`: L194, L200, L202
- `WordCloudView.swift`: L188, L194, L202

### Wave 1: what could mislead a reader, and the ground for the rest

**L181. Tests and records** (#2412). Small.
- **First, because later rows need the room.** `.claude/rules/ui-tests.md` is 64 characters under the 40,000 that a rules file may hold, so the next row to add a UI suite would fail the test that guards it.
- **The map's packer** can't run on the layout in the repository, for want of two entries in its record. A new layout has both (`tools/semantic-map/build_layout.py:196–197`), so the Office's next documents don't wait for this.
- The eleven items are the issue's. The app's code changes in one comment (`FRUSExplorer/Models/SavedSearch.swift:302`).
- **With it, from January 1:** `Docs/Agentic-Analysis-Guide.md:3347` says *165 years*, and is 166 then (answer 903). Replaced on 2026-12-31: it says *130 years* (answer 999c).
- **Shows:** each test failing, or passing for the wrong reason, before its change; and the packer's run giving the shipped files byte for byte.

**L181's record, 2026-12-28.** Built on `claude/l181-tests-and-records` from `v2` at `c43039b7` (#2434), in its own session and in the worktree `l166-test-timing-ae6401`. Tests, tools and records. In the app's own code one comment changes. No bundled file, index version, stored property or shared code does, and nothing a reader sees.

- **Ten of issue 2412's eleven items are mended, and part of the other:** two of its twelve settings files, with ten left on the owner's word (answer 936). So the issue stays open for that part.
- **The index of UI suites has room for the rows to come.** `.claude/rules/ui-tests.md` went from 39,936 characters to 22,230, of the 40,000 that a rules file may hold.
    - **What a row holds now:** the devices, the counts, the skips, the time to allow, and what the run needs first. The file says so, and most rows are under 250 characters.
    - **Nothing was lost.** 188 clauses went out of the rows or changed. A script matched each to the words in the runbook that keep it, 396 quotes in all. Eleven facts stood only in the index, and are in the entries now: L20's four on the older code, and why `UIObstructionTests`' two paged-tab cases skip, among them. `ResearchReadingStaysInTabTests` had no entry, and has one.
    - The orchestrator compared all 88 rows with `v2`'s by a script of its own, and sent back two that had lost the version of iPadOS they run on.
- **A cancelled download's test no longer depends on the Mac being quick.** The volume has to be cancelled while its retry waits, and with 723 tests running at once the test itself got no turn for those 400 ms (L170). Each try reads the clock now. A cancel that came too late isn't judged, and the next try has ten times as long: 400 ms, 4 s, then 40. What a cancel in time must do is as strict as it was.
- **Each session of the match files' stand-in has replies of its own,** at an address of its own. Two suites wrote one set. In the run that shows it, the old code also lost a test that nobody had set up to fail.
- **The check on the ways into a collection's import is required now.** Until then the test went on after it failed, and cut a range that ran backward, which ended the whole run.
- **`MacSettingsViewTests.swift` is deleted.** It was for the Mac alone, where no unit test runs, and named a view that's gone. Its other two tests read back what they had just written, so there was nothing to keep.
- **Two suites have settings of their own,** `DownloadManagerTests` and `SeriesViewsOffscreenTests`.
    - **The first was more than the issue's two lines.** 27 of its 30 download managers took the app's real settings by default. A manager keeps its queue there and starts with whatever it finds, so one test could begin another's downloads. One test left two made-up downloads for the app to try at its next launch on that simulator.
    - **Sharing them did fail tests,** though the issue knew of none. In `v2`'s file, six tests beside the deletion's notice failed now and then where many ran at once, on the Mac (the table below). Two of them write the setting for cellular downloads at the same moment. The other four met a download that another test had left in the saved queue, and one asked for a second volume's images. Xcode runs the unit tests one at a time, so it never shows this.
    - **Four more managers were built so in three files the issue doesn't name:** `CollectionTests`, `StorageRemovalPlanTests` and `VolumeUpdateCheckerTests`. They're mended too, and a new test fails on the next one.
    - **Ten files are left,** since the types they test read the settings by name: `AppState` (`AccessibilityTests`, `AppStateTests`, `CorpusBrowserFollowsTheLibraryTests`, `MainTabViewTests`, `OnboardingScopeResolverTests`, `SemanticStorageReportTests`), `SearchDefaults` (`SearchViewTests`), `SettingsSyncCoordinator` (`SettingsSyncTests`), `ProjectLeadsService` (`ProjectLeadsTests`) and `WordCloudSettings` (`WordCloudPrecomputeRemovalTests`). About 90 lines of the app's code would let them all take a store. The owner keeps them as they are (936). None of the ten is known to have failed for it.
- **`VolumeAnnotationsSectionTests` passes its first run on a new iPad.** What took that run isn't what the issue says.
    - **The indexing banner takes no tap.** The FRUS Research Guide opens by itself and lies over the page. The app's first launch on a simulator indexes the test volume twice, once for the test's own preparation and once in the pass that every new installation makes. The queue counts both, and a queue of two opens the guide. The banner under it says only *Finalizing index…*, so a wait for *Volume 1 of 2* would see nothing.
    - **No reader meets this:** a release build prepares no test volume.
    - **The walk to the volume's page closes the guide now, wherever it meets it.** Two more suites take the same walk, `VolumeSectionFoldVoiceOverTests` and `VolumeBarTitleTests`.
    - **A second fault, seen once:** the first keyboard after the iPad started came and went, and the test typed into nothing. It taps until the field keeps the keyboard now. The fault didn't come back in three more runs, so that second tap hasn't been seen at work.
- **The full-width window's case judges a full-width window** (`AuxWindowCloseTests`). It skips on a narrower one, and says why. In a run of the whole suite it skips, since the case before it narrows a window and iPadOS opens every later one at that width. Alone on an erased iPad it runs.
- **Two more faults of the same kind, in files this row was changing already,** a few lines each, which the orchestrator's rules for rows allow:
    - **`AuxWindowCloseTests` could fail with the app right.** Its check that the app comes forward after Done read `XCUIApplication.state` between sleeps. XCTest hears of a change on the test's run loop, which a sleeping thread doesn't turn. On an iPad just erased, the main window was in front within a second, by the recording, and the state said *background* for all 12 seconds of the wait. XCTest does the waiting now. It still fails when the Home Screen is in front, which is what it's for (#1368).
    - **"deleteVolume posts frusVolumeDeleted notification"** waited 20 ms and read the last deletion that any test had announced. It has a volume of its own now, and needs no wait.
- **GitHub's job C runs the color picker's test again.** L166 made the test ask up to five times. The runner's own failure was never traced to what L166 found on the Mac, so `ci.yml` says to read this test in C's next runs. `CLAUDE.md` no longer says that one test is left out (936, decision 1551).
- **The map's packer runs on the layout in the repository.** Its record, `Planning/semantic-map/layout-meta.json`, has the two entries that the packer asks for, in the form `build_layout.py` writes: which store's vectors were laid out, and the SHA-256 of `layout.bin`. L61 had run the tool over that store and got the shipped layout, so both are known to be right. A new package test holds the record to the vectors and the map that ship.
- **Four sentences that weren't so:** the queue test's history has its end; a saved search's comment says which copy a run marks; the editing file's block has the app's words; and `CLAUDE.md` counts 19 Swift files with no license header.

- **Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| The index's budget | 64 characters left, so the next suite's row fails `guideStaysUnderItsBudget` | 17,770 left |
| The cancelled download, with the test kept waiting 0.6 s on purpose | Fails, both cases | Passes, both at the second try |
| Two sessions made at once | The first is answered with the second's replies | Each with its own |
| An import's call that no function holds | Ends the run: *Range requires lowerBound <= upperBound* | One failure, which names the file, and the run goes on |
| A second download manager, after one with a volume waiting | Begins with that volume | Begins with nothing |
| Managers over the real settings | 31, listed by the new scan | None of 61 |
| `VolumeAnnotationsSectionTests`' tag test as the app's first launch on an erased iPad (27.2) | Fails (67 s): *No 1961–63 subseries row after three taps*, the guide over it | Passes (89 s) |
| The same walk, with the guide made to open 5 seconds into it | Fails: *The seeded volume's row did not appear* | Passes. So it does at 0.2 and 2.5 seconds |
| The full-width case after the floating one | Passes on a window 899 points wide | Skips, and says why. Alone on an erased iPad, passes at 1,032 |
| The app in front while the test's thread sleeps | The state says *background* for the nine seconds left of the sleep | *Foreground*, once the run loop has turned for 0.2 s |
| The deletion's notice, in 24 runs of `v2`'s file and 24 of this row's, taking turns by fours on the Mac | Fails in 10 | Fails in none |
| The file's other tests, in the same runs | In 12 of the 24, one or more of six fail | None fails |
| The map's packer on the repository's layout | Refuses, exit 1, nothing written | Exit 0, and its five files are the shipped ones by SHA-256 |
| The new test of the layout's record | Fails on `v2`'s record, in the packer's own words | Passes |

- **Checked,** on the last code:
    - **The changed unit suites, and `RichTextRestingCapTests`,** which job C runs whole again: 243 tests in 15 suites, none failed, on the iPhone 17 under iOS 27.0.
    - **The package:** the 91 tests of `SemanticVectorsGeneratorTests`' folder.
    - **An iPad Pro 13-inch (M5) made for the row,** iPadOS 27.2, erased first: `VolumeAnnotationsSectionTests` 7 of 7, `VolumeBarTitleTests` 4 of 4, and `VolumeSectionFoldVoiceOverTests` alone, 1 of 1. Erased again: `AuxWindowCloseTests`, 15 tests, 14 passed and 1 skipped. The iPad is deleted.
    - **The iPhone 17 under iOS 27.0:** 7 of 7, 3 passed and 1 skipped, and 1 of 1.
    - **No simulator:** the 209 text and source scans, and the hygiene check. The build for testing has the two known warnings and no other.
    - **The landing set, at `2415af348`** (07:29 to 07:54 UTC on 2026-12-28), with no retry: the Mac build from empty, with the two known warnings; the kit's build; `swift test`, 6,669 tests in 785 suites, none failed; the unit target, 10,609 tests in 1,348 suites, 10,592 passed, 17 skipped and none failed; and hygiene, all 7. Those are `v2`'s 6,668 and 10,607, with this row's one and two.
- **Not run:** CI. `ci.yml`'s change can only be tried by GitHub, so the test it lets back in ran on the Mac's iPhone 17 simulator instead.
- **For the TestFlight notes:** none. **For the device pass:** nothing. **Pictures it makes stale:** none.
- **Offered** (`L181-findings.md` in the orchestrator's notes, part 2), and given to row L200: 20 other UI suites ask for a test volume and show no step that closes the guide, so any of them could lose its first test on a new simulator. L184 has found three more since. A few lines of the app's test-only code would cover them all.
- **Owed:** `Docs/Agentic-Analysis-Guide.md:3347` says *165 years*, and is 166 from January 1 (answer 903). This row came to its head on December 29, so the line goes to a row that lands after that day. Settled on 2026-12-31, by 1.1.1's orchestrator: it says *130 years*, the history the documents cover, and not 166 (answer 999c). No note to the web edition, since no shared code changed.
- **At the head (2026-12-29):** `v2` at `efde71d5` (#2440, R17's records and this plan) merged in as `ee268594`, with no conflict. It changes documents alone, so outside `Planning/` and `Docs/` the tree is the landing set's. On the result, hygiene passes. The 209 text and source scans passed at 14:54 UTC over a rehearsal of it, which had this record but neither #2440's last corrections nor the last lines of the plan's update. Two things go in with this record:
    - **This plan's own update,** written by the orchestrator's script: the rows that joined after the approval, what the owner decided of the nine ideas, and *What has changed since the approval*, at the end of §1.
    - **One sentence of this row's in the runbook, which was too sure** (`VolumeAnnotationsSectionTests`' entry). It said that a launch which prepares no test volume keeps the guide from opening at the next. That holds only if the launch lasts until the app has recorded its first pass as done. One of 5.8 seconds didn't (L184). After two of 6.9 and 7.4 seconds, the next suite passed (L185).
- **Merged** as #2441, `c4260989`, a squash onto `efde71d5` (#2440) at 16:41:03 UTC on 2026-12-29, by the orchestrator, from its head `d2e9f00b`, whose tree, `50468bf74`, it keeps; auto-merge was off, and it closed no issue. A passed. B got no runner in 15 minutes, so it merged on the Mac's landing set at `2415af34` (answer 648). Recorded by L184, at its head.

**L182. Archives Visits name the right box** (#2347, #2389). Medium; shared code.
- **Start from** `TripPacketBuilder.targetKey` (`FRUSCoreKit/TripPacket/TripPacketBuilder.swift:609–614`), whose key is the repository and the series' name. `ArchiveVisitTargetKeys` already lets a stored tier, note or exclusion follow a target's notes to a new key (`textKeys(of:)`), and the box's new key uses that.
- **Asks the owner before it starts** (idea 2): whether a visit groups by series and not by box. Today 91 series are split over 1,792 documents, and Central Files 1970–73 has 71 targets for 122 documents. Both changes move the same keys, so a reader's choices should move once.
- **Shows:** the two Defense boxes apart; and a visit made in 1.1.1, with a tier and a note on *Box 70*, keeping both where one box answers for them, and listing them under Stored targets where two do.

**L182's record, 2026-12-28.** Built on `claude/l182-visits-by-series` from `v2` at `c43039b7`, in its own session and in the worktree `l182-visits-by-series-6bbe06`. Shared code: `SourceNoteKit/ArchivalPlace.swift`, which is new, `SourceNoteParser.swift` beside it, `FRUSCoreKit/TripPacket/`, and a few lines of `CollectionGeneratedBlocks.swift` and `NARACatalogClient.swift`. No index version, no stored property, no iCloud schema change and no bundled file.

- **An Archives Visit lists the National Archives' records by series, and a series lists its boxes** (issue 2347; the owner's answer 930). In a visit of *Iran, 1951–1954*, *Tehran Embassy Files* was eleven entries and is one, and the volume's 28 entries for the National Archives are nine.
    - **Why it went by box.** The index stores a series and its box as one name, and a visit keyed on that name (`TripPacketBuilder.targetKey`). So each box from 10 up was an entry, boxes 1 to 9 were the series', and the notes with no series stored shared one entry, or one for each box number. That's how "Box 70" came to hold a paper from FRC 330–76–0197 (`frus1969-76v24` d30) and one from FRC 330–79–0049 (`frus1969-76v27` d158).
    - **The note itself is read when a visit is built** (`SourceNoteParser.place(of:parsed:)`): its series, or the records center's accession number that it prints, or its record group alone; its box; and the words before the box. Everything else that reads a note gets what it got, so no volume is indexed again.
    - **Boxes share a line only where they're surely numbered together** (decision 1609): within one accession, one lot or one entry number of NARA's finding aids, or under the same printed words. *Tehran Embassy Files* has a box 10 of 1950–1952 and another of 1953–1955, on two lines.
    - **The 10,173 notes of the National Archives, at index version 81.** The index has a series alone for 8,584, a series and a box for 803, a box alone for 185, and nothing for 601. The kit reads a series in 8,579, an accession in 1,589 (208 different numbers, in 129 volumes), and a record group alone in five. 2,073 print a box.
    - **Each volume as a visit of its own,** by `v2`'s kit and by this one: 1,581 entries become 1,257. 82 volumes get shorter, 74 stay as long, and 21 get longer, since notes that shared one entry come apart (`frus1964-68v10`, *National Security Policy*, from 8 to 21). The brief's figures, 91 series split and 71 targets for *Central Files 1970–73*, were index version 80's. At 81 the old kit split a series 116 times in those visits, into 449 entries, and *Central Files 1970–73* had five.
- **A library's collection, a lot and an agency's own files list their boxes too** (answer 949, and the orchestrator's yes for the last two, which the owner was told of). Each box stands under the words that its notes print before it. At a library those are all that tells one box from another: in *China, 1977–1980* the Carter Library's *National Security Affairs* has three boxes 38, in three files. The plan opens on six lines, with **Show all boxes**, and the packet prints them all.
    - 16,889 of the libraries' 30,314 notes print a box. (The question to the owner said 16,147, which missed "Box CL 344", "Box TS 71" and "Box H –116".) 727 of their 1,981 entries list boxes, in 2,253 lines. Nine in ten of those need six lines or fewer, and the most is 54.
    - 1,543 documents that cite a lot through the Department of State print one, in 111 volumes, and 450 from agencies' own files, in 59.
- **The CIA's records have a group of their own, with an entry for each job number** (answer 950). They were one entry, listed at College Park, and the email to the National Archives asked for them. The group says that *FRUS*'s editors found them at the CIA, to look first in its CREST database, with a link, and how to ask for a record that isn't there.
    - 2,562 documents, in 138 volumes. 2,320 of their notes print a job number, 290 jobs in all, and 242 print none. In a visit of each volume they're 690 entries, where they were 138: 651 for jobs, and 39 for notes with no number.
    - The parse stops a job number at its first space, so the index has 25 documents under a job "80" and 13 under a job "79". The kit reads the whole number.
- **A shipment of an agency's files is one entry, however its notes cite it** (answer 965). 112 notes name the Washington National Records Center and no record group, so the index gives them no archive. They were 55 entries, in 38 volumes, each by its files' name whichever shipments it held: *OSD/ISA Files*, in *Vietnam, 1958–1960*, was seven documents from three, and said neither.
    - They're 44 now. 42 go by their shipment's number, with 74 documents, and two keep their files' name (decisions 1637 and 1638). The other 36 documents joined 22 of the National Archives' entries, which had the same numbers. Nothing else moved.
- **A visit says which records *FRUS* cites in Suitland** (the orchestrator's yes, which the owner was told of). 1,824 notes put their document at the Washington National Records Center, and 1,814 of those documents stood under College Park, with nothing said. The entry says so now, and to ask staff where the records are. The email asks it too.
- **The draft email names the reader's tiers first, and then the files with the most documents** (answer 966). It names twelve at most, and took them by the alphabet. In the 463 drafts that leave files out, the twelve held 16% of the documents, and hold 68%.
- **A visit with nothing at a repository says "6 targets."** It said that none of them was placed at one, over a group that tells the reader where they are.
- **What a reader has saved follows its documents, and no saved key is rewritten.**
    - A tier or a note saved on a box shows on its series, and the note opens with its box there: "Box 29: Ask for this one first". Where two boxes had their own, the series shows one, and the other is under *Stored targets*.
    - A choice whose documents are now in several entries, as "Box 70"'s are, shows on none of them. It's under *Stored targets*, which names them.
    - An excluded box doesn't take its series out of the packet, unless every box of it that the visit reaches was excluded.
    - A change made to an entry that shows an older choice goes to a row of its own. So a device still on 1.1.1 finds the older one, and a document that joins the visit later can't take the new one away.
    - **On a device still on 1.1.1,** a choice made here on a series shows on the series' entry there, where the visit has a document from boxes 1 to 9 or with no box. Otherwise it's under *Stored targets*, by a name that can be read (*FRC 330–76–0197, National Archives*). That's worked out from the code, and nobody has seen it.
- **The access line warns only where it asks something of the reader** (issue 2389): where a series is restricted, or where NARA records no status for one. "Access: Unrestricted." is gray. Over the whole series 1,863 of the 3,493 access lines say so, and each was drawn as a warning.
- **Two mends of the same screen,** found in its pictures. On the Mac, what a group says under its heading was cut to one line, the Department of State's in 1.1.1 too, and it wraps now. And at the accessibility text sizes an entry's name stands over **Set tier**, and not beside it, where it broke inside its words ("Em-bassy").

- **Shown first** (decision 183). The counts are `v2`'s own kit's, over every volume, before anything changed. *Iran*'s entries, the access line and the cut sentence were seen in 1.1.1's own app too.

| What | 1.1.1 | This row |
|---|---|---|
| *Tehran Embassy Files*, in a visit of *Iran, 1951–1954* | eleven entries | one, with its boxes in five lines |
| Two papers, one from FRC 330–76–0197 and one from FRC 330–79–0049, in one visit | one entry, *Box 70* | two, *OSD Files* and the number of each, and each with its own box 70 |
| *Iran*'s 199 documents from the CIA | one entry, at College Park and in the email to the National Archives | 22, in the CIA's own group, and none in the email |
| *OSD/ISA Files* in *Vietnam, 1958–1960* | one entry for three shipments, which names none | each document in its own shipment's entry, which the visit had already by its number |
| The email's twelve files for *Iran* | ten are central-file classes that only footnotes cite | *Central Files 1950–1954* (93 documents), *Tehran Embassy Files* (24), and so on down |
| Records that *FRUS* cites in Suitland | listed at College Park, and nothing says so | the entry says so, and the email asks |
| "Access: Unrestricted." | orange, as a warning | gray |
| What *Still at the Department of State* says, on the Mac | cut to one line, just where it says what to do | whole |

- **Checked:**
    - **Every volume as a visit, twice.** A program compiled against the kit builds a visit of each of the 553 volumes, with `v2`'s kit and with this one, and compares them entry by entry. Every document is in exactly one entry of its kind, as before, and nothing moved but what is said above.
    - **Each document's own box is in a line of its own entry:** 2,072 documents of the National Archives', 16,871 of the libraries', 1,543 in lots and 450 in agencies' files. For 18 more of the libraries' and five of an agency's, the box is in the entry's name (*Box 1039, Nixon Presidential Materials*).
    - **The CIA's 2,562 notes were read a second time,** by rules written apart, in Python. None differs.
    - **The kit,** at `9c132f428`: 522 tests in 51 suites, the packet's proof among them, and SourceNoteKit's 518 in 52.
    - **iPhone 17, iOS 27.0,** at `44db0f661`: 1,410 tests in 135 suites. They're the ones that open a file this row changed by its name, the ones that search the sources, and this row's own. Three failed, each for a fault of this row's (below). After the mends, those suites and the row's own pass: 437 in 20.
    - **`ArchivesVisitPlanTests`,** on clean installs: 8 of 8 on the iPhone 17, and 8 of 8 on an iPad Pro 13-inch (27.2).
    - **By eye, over the real volumes,** with a visit whose tiers and notes are saved as 1.1.1 saves them: 1.1.1's app and this one side by side, on an iPhone 17 and in a hidden Mac copy; and this one on an iPhone SE (27.0) and the iPad. The iPhones and the iPad at the standard text size and at the largest.
    - **On the Mac, Show all boxes was clicked** in the hidden copy: the entry's 17 lines came up, and it stayed closed. To VoiceOver an entry is one item, with **Set tier** and **Show all boxes** among its actions, by the window's own labels.
- **The landing set,** at `873e9ec48` (tree `074aa2478`), which is L186's tested head with this row merged, on 2026-12-29 from 00:43 to 01:15 UTC. All of it passed.
    - `swift test`: 6,819 tests in 797 suites, 92 more than L186's. No proof was rewritten.
    - The whole unit target on the iPhone 17 under iOS 27.0: 10,764 tests, 10,747 passed and 17 skipped. That's 57 more than L186's. The same 17 skip.
    - The test build and the Mac build, with only the two known warnings. Hygiene: 7 of 7. Both apps say 1.1.1 (1867).
- **What my own checks found on the way:**
    - **The page told the owner more than the packet did.** It said that each document's line ends with its box. For 25 documents, in five volumes, it didn't, since what their file is called takes the box's place (*FRC 56 A 632*, of a note that goes on "box 1"). The packet's own proof showed it, after the answer had come. They do now.
    - **A new choice could have left its entry.** Made on an entry that shows an older one, it was written to the older row, and would have gone to *Stored targets* with it as soon as another shipment's document joined the visit. Found by reading, before anything was compiled.
    - **Boxes out of order.** *FRUS* prints "SR 94", "SR–094" and "SR—070" in one volume, and the list sorted by the mark before the number. 12 lines of 3,707 were out of order, and two gave one box twice.
    - **The three failures of the 1,410.** The rule that joins shipments asked its question of more keys than it was written for, though no visit can reach the difference. The new suite's head wasn't the one that the kit's suites share. And a scan couldn't see a button's style behind the Mac's own branch.
    - **My first comparison with 1.1.1 wasn't a fair one.** The UI test of a tier's **Delete** failed six times of six with this app, while it was indexing a library, and passed six of six with 1.1.1's, which had nothing left to index. From the same start, each fails five of five (the first of those offered, below).
- **Not run:** a physical device; a sync between this version and 1.1.1; and VoiceOver by ear.
- **To know:**
    - An exclusion that 1.1.1 saved on a series' own entry covered its boxes 1 to 9 alone. It covers the whole series now, since nothing in the row tells the one from the other.
    - One number still stands on two entries in nine of the 553 visits. Four have it with two letters (*FRC 60 A 1025* and *60 B 1025*) and two under two record groups, which are kept apart on purpose. One has an embassy spelled two ways (*Habana*, *Havana*). And in three, one of those four among them, it's in a note that the parse reads nothing in, which stands by itself under *Confirm before you travel*.
- **Offered, and not taken:**
    - **While the app is indexing, *Priority Tiers* can't be edited on an iPhone.** In *Edit* the rows slide aside and back, and a row's **Delete** is gone before it can be tapped. In 1.1.1 too, and swiping a row's **Delete** out works. L200 has it.
    - One series under two names is still two entries, 37 times in 24 volumes, though the two share a lot or an entry number: *Records of Deputy Secretary of State Charles W. Robinson* and *Records of the Deputy Secretary…*. An entry number alone can't be trusted to join them, since some notes give an office as the series, and an office has many entries.
    - A lot cited through the National Archives in one note, and through the Department of State in a footnote, is two entries. It has been since issue 1692, by its design.
    - 19 documents' notes at the Nixon materials print the box before the file's name, or run the two together, so their entry is called by the box: the 18 above, and one that has it on a line as well. Mending it changes the parse, and so it needs an index version.
    - Footnotes print boxes too, and their boxes stay with their citations, as both manuals say. In 178 of the libraries' entries they name 723 boxes that none of the entry's own documents is in.
    - The app ships `accession-series-index.json`, 619 KB, and no code of the app's reads it. It could name a series for 24 of the 208 accessions that *FRUS* cites by themselves, 151 of 1,589 documents, and none of them is Defense's.
- **For the TestFlight notes:** *An Archives Visit now lists the National Archives' records by series and the CIA's by job number, and every entry lists its boxes, so a visit you've already made will look different. Your tiers and notes are kept. Where the app can't tell which new entry one belongs to, it's under Stored targets.*
- **For the device pass:** open a visit you made in 1.1.1 that has National Archives records. Check that its tiers and notes are where you'd expect, and look under *Stored targets*. If it has records from the CIA, they're in a group of their own near the end, by job number, and the group's link opens cia.gov/readingroom.
- **Pictures it makes stale:** none. I looked at the three that the brief names, `ipad/trip-packet`, `ipad/trip-packet-options` and `macos/trip-packet`. They show *The Long Telegram and Its Readers*, whose State Department lots and decimal files this change leaves as they were, and each access line in them says "Restricted". The App Store's frame and the website's `packet.jpg` are of the same visit.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** #2445 (L186) merged in at its pushed head, `5859d084`, as `6c0de583`, since GitHub checks the finished rows side by side (the owner's answer 986). Nothing but documents came in, so the app, the kit and the tests are the landing set's. Both sides change two of those documents, `.claude/rules/ui-tests.md` and the UI suites' runbook, in different places.
- **Merged** as #2446, `3f522bdd`, a squash onto `7ee18034` (#2445) at 17:45:02 UTC on 2026-12-29, by the orchestrator, from its head `da919aed`, whose tree, `411be6919`, it keeps; auto-merge was off, and it closed #2347 and #2389. A passed on that head. GitHub had no machine for B on its first push, `138e8c34`, and dropped it after 27 minutes, so it merged on the Mac's landing set at `873e9ec4` (answer 648). Only this plan changed between its two pushes (answer 986). Recorded by L191, at its head.

**L183. People, by any spelling and with one fair description** (#2349, #2350, #2429). Medium; shared code.
- **#2349** needs a rule before code. The two in the issue are a start: the description most volumes give, or the one from the volumes that name the person most.
- **#2350:** both screens ask `peopleMatchingName`, as Search's Person filter does since L124, and show the spelling that matched. Person Analytics' picker is `FRUSExplorer/Analytics/PersonAnalyticsView.swift:1511`.
- **#2429:** a saved search keeps the record that most documents name the person by, and not the first in order of volume. The web edition tried it on 143 people, and it adds 5 ms at most to a list of 20. A search already saved keeps the record it has.
- Each device groups its people again once, by a version of its own. **No re-index.**
- **Asks the owner:** the rule, from a list of what it gives for the hundred people FRUS names most; and idea 3, whether Person Analytics' share divides by the documents that could name a person. Before 1952 only 42 of 302 volumes tag people.
- **Shows:** Kennedy, Reagan and Franklin D. Roosevelt before and after; Zhou Enlai and Gromyko found by the spellings their volumes print; and the grouping's time, before and after.

**L183's record, 2026-12-28.** Built on `claude/l183-people` from `v2` at `c43039b7`, in its own session and in the worktree `l162-stale-volume-state-053efb`. Shared code, both apps' screens, both manuals. No index version, stored property or iCloud schema changes. Two bundled files were made again, `person-authority-index.json` and `pocom-index.json`. **Each device groups its people once more,** at version 16.

- **Who a person is, in one line (issue 2349).** It was the first of their volumes' descriptions by the alphabet, so Kennedy was *Democratic Senator from Massachusetts*. Now every volume votes for the office it gives, and a volume that names the person in more documents has a bigger vote, by the square root of their number. The office that wins is shown as most volumes word it. The owner chose this rule among seven that I measured (answer 932).
    - **Of the hundred people *FRUS* names most,** 97 have the office a historian would know them by, 2 a lesser one, and one is wrong: William Bundy, whose office the volumes word in several ways. The alphabet had 56, 21 and 23. The next hundred have none wrong and 3 lesser. I read all two hundred.
    - **4,331 of 18,019 people change,** 3,699 of them by more than dates and small words. Of the 1,023 people in 100 or more documents, 877 do. The rule changes no one's name, years or counts.
    - **The role comes from the same volume's entry.** The two were chosen apart, and for 24 people they came from two entries.
    - **A note that only points elsewhere,** *see Ngo Dinh Diem*, is shown only where a person has nothing else: 43 people had one, and 31 do.
- **The Office's own line under it,** on a person's page, shows only where no volume says the same: on 1,086 pages, where it was on 5,786. Otherwise Kennedy's page would have said *Democratic Senator from Massachusetts* again under his new line. A line that the app's file cuts short is read as the beginning of a longer one. It's worked out once the person's records are read, so it never shows and then goes.
- **A person is found by any spelling a volume prints (issue 2350),** with or without its accents and in any order of words, as Search's Person filter has since L124. The row says which spelling it was: *Also printed as “Chou En-lai”*. This is so in **People**, in both of **Person Analytics'** fields, and in the list that ***Merge with another person…*** and a scope's ***Add Volumes by Person*** open. The issue names the first two, and the orchestrator added the third, since it had the same fault.
    - Of the 25,913 names that volumes print, 8,512, of 5,066 people, found no one in People. Now every one finds its own person. On 300 texts taken at random from the volumes' names, the list finds whom the index finds, by the same spelling, each time.
    - **People and the merge list hold everyone,** so they look through names read once, when the list opens, and answer each letter at once: 17 ms for a name, where 1.1.1 took 13. The names take 0.1 s to read. Person Analytics asks the index after a short pause, and a slow answer to an earlier letter no longer takes the place of a later one's.
- **A saved search keeps the person's main record (issue 2429),** the one that most documents name them by. It was the first in order of volume, which for 5,448 of the 8,532 people with more than one record is another, and for 1,467 is one that no document uses. *Separate* takes such a record out of the person, and a search that kept it went with it. A search already saved keeps the record it has, with the same signature and no new count.
- **32 entries stand with their own person (the owner's answer 941).** Sixteen people's records held another person's, for thirteen of them because the Office's register gives two people one number, and for three by the other data file or by name. I found them while reading the two hundred lines. Each entry was read against its volume first: its line in the list of persons, and every document tagged with it.
    - **Eleven joined their own person's record:** Franklin D. Roosevelt, Jr., Crown Prince Hassan (three), Robert Haldeman of Kennecott Copper, Congressman John M. Murphy, General Mohamed Fawzi, Mohamed Riad, William J. Burns (two) and Ramsey Clark.
    - **Twenty-one belong to people the register doesn't have,** who now stand on their own: Charles Edward Wilson (seven), Congressman Charlie Wilson, Reza Shah, Michel Leroy-Beaulieu (four), Vasco da Cunha of Portugal (two), John B. Cabell, James M. Vardaman, S. A. Karim (two) and Abdul Rahman Arif (two).
    - **Six of the 32 weren't in the table that the owner saw:** Charles Edward Wilson's four of 1951, and Michel Leroy-Beaulieu's two of 1952–54.
    - **Ten entries stay where they are.** Three of the table's: Howard D. Jones, whom his volume tags in 76 documents, 74 of which name Ambassador Howard P. Jones; and Charles Edward Wilson in 1952–54 volumes II Part 2 and VI Part 2, where 13 of 15 documents name the Secretary of Defense. Moving them would have taken those documents from the person who is in them. And seven more: 1952–54 volume VIII's Wilson, whose list joins the two men; 1964–68 volumes XVIII's and XX's Fawzi, whose lists mix two; William Clark, Jr., of the Japan desk, in 1981–88 volumes I and XLI, three of whose four documents name Judge William P. Clark; and *Iran, The Shah-in-Shah of* in the two Berlin volumes, which tags the word *Iran*.
    - **What came with them:** three records no longer show the other man's words under their own line (John E. Murphy and the two foreign ministers, Mahmoud Fawzi and Mahmoud Riad), and Franklin D. Roosevelt, Jr.'s no longer links to his father's page on Wikidata. The two Burnses have a **Career** from the register of principal officers.
    - **The lines.** None of the hundred moves. John E. Murphy's is *Deputy Administrator, U.S. Agency for International Development* again, in 1 document where it was 24. King Hussein's is *King of Jordan*, and Charles Erwin Wilson's *Secretary of Defense until October 8, 1957*, in 883 documents where it was 921.
    - **What a reader has saved.** *A search* finds its person by name first, so each of the sixteen keeps theirs, without the other person's documents, and a search for Howard P. Jones is as it was. *A merge* names each person's first entry in order of volume. For fifteen of the sixteen that entry stays. For William P. Clark, Jr., it was Ramsey Clark's of 1967, so someone merged with him in 1.1.1 joins Ramsey Clark after the update. *Corrections* in People shows it, and undoes it. *Separate* still holds: an entry that a reader took out stays on its own.
    - **The generator had no way past the register,** which wins every disagreement with the other file, so its corrections file has a new list, `separated`. A run stops when the register no longer gives an entry to the record it's taken from, so a mend at the Office's end is noticed. Nothing was sent to the Office.
- **Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| Kennedy, Reagan, Franklin D. Roosevelt | *Democratic Senator from Massachusetts*, *Governor of California (Republican)*, *Assistant Secretary of the Navy of the United States* | *President of the United States, January 20, 1961–November 22, 1963*, *President of the United States*, *President of the United States from March 4, 1933, until April 12, 1945* |
| “Chou En-lai” in People and in Person Analytics | no one | Zhou Enlai |
| “Gromyko, Andrei”, “Schroder”, “John Kennedy”, “Mao Tse-tung” there | no one | their people |
| A search for Rusk, whose first record is separated as someone else's (a test, on the old kit and the new) | follows that record | stays with him |

- **Timed** on a full index, in an optimized build on the Mac, the old and the new in turn: the whole grouping takes 4.8 s, and took 4.6 (9.6 and 8.9 the first time, with the index not yet in memory). After a correction it's 1.5 s, and was 1.1.
- **Checked:**
    - **Shown failing first.** On the old kit, the two new tests for issue 2429 fail and the other 16 of their suite pass. On 1.1.1's own app, over the same library, *Chou En-lai* finds no one in People, in either field of Person Analytics or in the merge list.
    - **The kit:** the people suites, 150 tests in 12 suites. The whole kit, 4,353 tests in 523 suites, failed only in three suites that measure waits, while another session's job had paused mine for 13 minutes. All 94 of their tests pass alone.
    - **The generators:** the control at `c43039b7` gives `person-authority-index.json` byte for byte, and so does the new code over the old corrections. The control of `pocom-index.json` does too. The new files change what's listed above and nothing else, which a second working-out of the file in Python also gives. 135 package tests pass.
    - **The grouping:** over a full library of 553 volumes and 63,661 entries, 32 change person, each to the one named above. **The app's own grouping agrees.** On an iPhone 17 it took 1.1.1's index, saw the new version and grouped everyone again by itself. Its people, their lines and their counts are the ones I measured, but for 1932, Volume IV, which a debug build removes at each launch, since a UI test writes a small file under that volume's id.
    - **iPhone 17, iOS 27.0,** on `e5f2b3724`: 2,496 tests in 215 suites. They are the people suites, the 58 that search the sources and the 145 of the kit's folder that only Xcode runs. 2,485 pass and none fails. The other 11 skip themselves: they read files of search by meaning that the repository doesn't hold. The build has no warning but the two known ones.
    - **The Mac:** the app's module compiles. In a hidden copy over a full library, beside 1.1.1: People, three pages, the merge list, both fields of Person Analytics, and the people who were parted.
    - **The text scans:** 209 tests in 29 suites.
    - **By eye, beside 1.1.1, over a full library:** an iPhone 17 (27.0) and an iPad Pro 13-inch (27.2), in People, a person's page, the merge list, Search's Person filter and both fields of Person Analytics. The people who were parted were all looked at on the iPhone, and the Wilsons on the iPad. The lists of people found were looked at again at larger text sizes, on those two and on an iPhone SE. *Also printed as “Chou En-lai”* wraps, and is never cut. **At the accessibility sizes an iPhone's keyboard covers the people found,** until the list is scrolled. The layout is 1.1.1's, and a mend is offered below.
    - **The UI tests of these screens:** all 6 on an iPhone 17 (27.0) and all 8 on an iPad Pro 13-inch (27.2). They cover Person Analytics' two fields with the device turned, the line on which volumes tag people, People's title, the two-column Browse, and closing Person Analytics' window.
- **The landing set,** at `052d5abd3` (tree `eaf743791`), which is L185's tested head with this row merged, on 2026-12-28 from 13:27 to 13:55 UTC. All of it passed.
    - `swift test`: 6,704 tests in 792 suites, 17 more than L185's.
    - The whole unit target on the iPhone 17 under iOS 27.0: 10,665 tests, 10,648 passed and 17 skipped. That's 20 more than L185's: 21 new ones of this row's, and one gone with the lookup that it tested. The same 17 skip.
    - The test build and the Mac build, with only the two known warnings. Hygiene: 7 of 7. Both apps say 1.1.1 (1867).
    - **A first set, at `49db93bdb`, built the Mac app from empty and then stopped at the package tests,** on one of the 6,704. It counts the notes on how posts ended in the bundled careers, and the two Burnses' careers had moved its counts: eight posts had come and none gone, and two of the eight have a note. The app was right. I had run the suites whose code I'd touched again, and not every suite that reads the two new files.
- **Not run:** a physical device, and iOS 26. On the Mac, Search's Person filter wasn't seen, though its sentence comes from the same place as the lists that were.
- **Idea 3 became a row of its own, L206:** what Person Analytics' *% of documents* is a share of. This row drew the pictures and counted the figures for the question, and the owner answered "Yes, change it" (954).
- **To know:** my simulators' app fetched the library's 553 figure images by itself, from static.history.state.gov, 141 MB on each of two, as it does at launch on any device that holds volumes. No one had asked for it. The third was given clones. And at 02:18:29 UTC a window of my hidden Mac copy was on the display for about a second, before its guard ended it: its driver was missing. It then refused to start without one.
- **For the TestFlight notes:** *A person is now described by the office most volumes give them, so John F. Kennedy is President, and People and Person Analytics find a person by any spelling a volume prints, such as Chou En-lai. Some people who shared one record, such as the two Charles E. Wilsons of the 1950s, now have their own. The app sorts its people once more after the update, which can take some seconds if you have many volumes.*
- **For the owner's device pass:** in People, type *Chou En-lai* and then *Gromyko, Andrei*; open John F. Kennedy; type *Wilson, Charles*, which lists five men, with Charles Edward and Charles Erwin apart; and in Person Analytics, add Mao Tse-tung to a comparison.
- **Pictures it makes stale:** `ipad/people-list.png` and `macos/people-list.png`, where the line of *Aaron, David Laurence* changes. Both are marked in `Docs/screenshots/README.md`. Person Analytics' three pictures stay right: none of the nineteen people whose counts change is in them.
- **A few lines taken with code I was changing:** in Person Analytics on an iPhone, the field *Add a person to compare…* now rises to the top while names are listed, as Search's Person filter does, since the keyboard covered them.
- **Offered, and not taken:**
    - A person's page still offers to merge back someone the app's data holds apart, as *Possibly the Same Person*: eight pairs over the whole series, such as Adlai Stevenson II and III, and now the two Charles Wilsons. The line under the name reads *held apart from reconciled identities; possibly the same person*, which is the code's own wording.
    - A merge that a reader makes names each person by their first record in order of volume, where a saved search now takes the main one. The first is often a minor one, and a wrong one can hide there, as Ramsey Clark's did.
    - **At the accessibility text sizes, an iPhone's keyboard covers the people found,** so a reader could think that a name found no one. The line on which volumes tag people stands above them and takes the room. In People it's so from the first of those sizes on an iPhone SE, and at the largest on an iPhone 17, where the first covers half the row. In Person Analytics it's so at the largest, on both. In People a few lines would mend it: bring the list to the people found, as Search's Person filter and Person Analytics do. In Person Analytics the line isn't in the part that scrolls, so it would have to give way while a name is typed.
    - In Person Analytics' Network on an iPhone, with the keyboard up, the empty panel's sentence runs over the legend. Seen on 1.1.1.
    - In the list a person is merged from, the line under a name is cut at large text sizes, since it's held to one line. So are People's rows. Both are 1.1.1's.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** L185's pushed head, `94260c8d` (#2443), merged in as `870da9d2`. Nothing but documents came in, so the app, the kit and the tests are the landing set's. GitHub checked the finished rows side by side (the owner's answer 986), so this pull request was opened over L185's, to go in after it.
- **Merged** as #2444, `641689d8`, a squash onto `cb42623f` (#2443) at 17:33:54 UTC on 2026-12-29, by the orchestrator, from its head `63106fa1`, whose tree, `5e208c71d`, it keeps; auto-merge was off, and it closed #2349, #2350 and #2429. A passed on that head. B passed on its first push, `f05c813a`, in 62 minutes, and only this plan changed between the two (answer 986). Recorded by L186, at its head.

**L184. The search log says what was asked, and Filters what it filters** (#2348, #2351, #2371, #2385). Small to medium.
- iPhone and iPad share one view model and the Mac has its own, so #2348 is mended and checked in both.
- **Asks the owner:** the Mac's two lines (#2385); and idea 5, the order of results for a very common word. There a reader's own notes and summaries come first today (`FRUSCoreKit/Search/IndexingPipeline.swift:5847`): measured on a full library with notes and summaries, *president* has eight of them in its first twenty results. If the owner takes it, the ranking is a commit of its own with its own measures.
- **Shows:** the log and the method appendix after a question on a device with no search model, and after a filter changed in the middle of a run.

**L184's record, 2026-12-28.** Built on `claude/l184-search-log` from `v2` at `c43039b7` (#2434), in its own session and in the worktree `l184-search-log-e9f781`. All four issues are mended, and three things the owner chose are built with them. No index version, no stored property on a `@Model`, no iCloud schema change and no bundled file changes. Shared code changes in four files of `FRUSCoreKit`.

- **A question that never ran leaves no row (issue 2348), and the worse case was real.** *Berlin* searched in Keywords put a row in the log that said 292 results. One click on **Meaning**, on a Mac with no search model, and that same row said 0, under a method that said the words had been ranked by meaning. Now the row stays as it was. How a run ended is one rule for both view models, `SearchHistoryWriter.Ending`: it ran, it failed, or it never ran, and only the first is kept.
- **The log keeps both searches** (answer 938). The same words searched and then asked are two searches, with a row each. A changed filter goes on updating the row it changes, and turning back to Keywords updates the first row.
- **On iPhone and iPad a row names the filters its search ran under (issue 2351).** The view model keeps the search as it was sent: words, filters and working corpus. Until then the row read the Filters sheet as the row was written. Everything that describes the results on screen reads the kept search now:
    - the log and its method appendix;
    - *No Results*, which goes on describing the search that found nothing until another has run;
    - **Facets**, which broke down words typed since and not yet searched, under the count of the ones that had been. I took this one, and the row's working corpus, as extras. Each has its test.
- **On iPhone and iPad front matter can be left out of a list that a question ranks (issue 2371).** Filters has one switch there, *Include front matter*, under *Search Scope*. A question asked of the whole series still has none, since it never finds front matter.
- **On the Mac the sentence beside + Filter says what the search covers, and Advanced…'s help names what its panel has (issue 2385),** in the owner's words (938). No filter's sentence is now one of three: a search for words has the one it had, a question says *no filters — documents and editorial notes*, and inside a held list it's *no filters*.
- **A question's count in the log says "closest matches"** (answer 940), in Research ▸ History and Complete History, Project Home's Recent Searches, and a session. A question that ranked a held list keeps "results". The three lists had a line each; they share one now, `RecordedSearch.countLine`, in the header's own words and by its keys. Rows already in the log change too, since the row's own signature decides.
- **For a very common word, the documents' own text sets the order** (answer 939, idea 5). In a commit of its own.
    - **What it was.** A document was placed by the better of two scores: its own text's, and its summary's or note's. A word counts for next to nothing once about half the documents hold it. Among a reader's summaries it's rare, so there it still counted. In the owner's library, with 6,609 summaries, *government* opened on twenty documents that had one, whatever their own text said.
    - **What it is.** When the best summary or note would beat every document, all of them are put behind the documents. A document that both find is placed by its own text. One that only a summary or a note finds is still listed, after the rest. Counts don't change.
    - **Every other search lists what it did, row for row.** The app first asks whether a summary or a note holds the words at all. If none does, as for every reader who has none, the search runs the very statement it ran before. If one does, the statement weighs the two, and where a document has the best score its list comes out the same.
    - **Over the 71 searches I measured for the owner's page, run again on the finished code:** 21 lists change, and 50 are the same row for row, over 602,848 rows. In the 21, a summary or a note had placed 281 of the first 420 rows, and places none of them now. Each list is in the order the rule gives when it's worked out by hand from the two halves' own scores. Both tables are at the end of this record.
    - **Its cost, in a release build, for a full list of 15,000:** at most 0.055 s, for *secretary*, which 73% of the documents hold, on a search that takes 0.79 s. It's 0 to 0.011 s in an ordinary search, 0.02 s for *"department of state"*, and nothing where no note holds the words. **I had told the owner up to 0.03 s, so the commonest words cost more than I said,** though under 8% of the search anywhere. I counted instructions, since the Mac was too busy for a clock to be trusted.
    - **I built it once another way, and changed it.** That one asked whether the best note beat the documents, so that an ordinary search kept its old statement even where a note held the words. Counting showed that it made *"under secretary of state"* a quarter slower for nothing, because FTS5 counts every row that holds a phrase before it scores the first. The lists are the same either way.

- **Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| *Berlin* in Keywords, then one click on **Meaning**, no model (the Mac's look copy) | 292 results becomes 0 | 292 results stays, and no second row |
| The same on an iPhone 17, one build driving both apps, read in Research ▸ History | 6 results becomes 0 | 6 results stays |
| The same with a stand-in for the model | one row, *3 results* | two, *3 closest matches* and *6 results* |
| A question alone with no model, through the iPhone's and iPad's view model | a row, 0 results | no row; one when the model is there |
| A filter changed while words are searched, the same way | the row has the new filter and corpus | the row has those it was sent with |
| Facets opened after typing other words, the same way | breaks down the typed words | breaks down the search on screen |
| *No Results* after a change of filter | stops saying which word is in no document | goes on describing the search that found nothing |
| A list with a preface in it, held and ranked by a question (a new UI test, one build driving both apps, on an iPhone 17 and an iPad Pro) | *Filters offers no "Include front matter"* on either | 9 results becomes 8 with it off, on both |
| *President*, and *"secretary of state"*, in the Mac app itself, over the whole index with 6,609 made-up summaries | each opens on eight others, placed by their summaries | each opens on the eight that the index lists with no notes at all, in their order |
| *Government* over the owner's index, by the kit's own search | its first twenty are placed by a summary, all of them | the documents' own text places them all |

    - All eight tests of the new suite `SearchLogKeepsWhatRanTests` fail on 1.1.1's code (21 issues), and its three neighbors pass. That was seen twice, the second time with the tests as they are now.

- **Checked,** with my own scripts and by `Scripts/heavy.sh`:
    - **The kit:** all of its suites on the Mac, 4,347 tests in 522 suites, passed. Nothing in the app or the kit draws a new warning in a clean build for the simulator, or in a type-check of every changed file for iPhone, iPad and Mac that reads data races too.
    - **The app's unit suites,** on the iPhone 17 under iOS 27.0: the 325 suites that my change can reach, 2,583 tests. At the first run 2,573 passed. The other ten were four faults of a helper of mine, four of a fixture, a ceiling to lower and the statement pin, and each has passed since. Then, on the final code, 92 suites with 1,039 tests, every suite I changed and the 58 that search the whole source among them: all passed. And 315 tests in 27 suites on the Mac.
    - **The finished Mac app, walked in the look copy:** with no model, *berlin* stays at 292. With a stand-in for one, Complete History has *96 closest matches*, *292 results*, and *292 results* for a question that ranked the held list. The sentence beside **+ Filter** is right in Keywords, in Meaning and inside the held list. `L184-look-log-mac.png`, in the orchestrator's side-session notes with this row's other pictures, shows the log.
    - **The Mac's own view model,** which no unit test runs: a throwaway test drives it through four cases, on the Mac, and passes. No model, the same words both ways, words before the index opens, and a question inside a held list.
    - **UI, iPad Pro 13-inch (M5), iOS 27.2:** `SearchWithinResultsTests` (7), `FilterSheetDoneTests` (3), `FilterVolumeListTests` (1), `FilterDateRangeHandOffTests` (2), `SearchWithinTheWholeMatchTests` (1) and `MeaningResultsSeamTests` (5): all 19 passed, in two runs.
    - **UI, iPhone 17, iOS 27.0, on the build that lands:** `SearchWithinResultsTests`, all 7 passed in one run (194 s). `FilterSheetDoneTests`, all 3 passed in a run of their own (109 s). In that suite's first run on this build one test had failed, as below.
    - **Before that,** each of the same 19 had passed on the iPhone too, over three runs of the app as it stood before the last change to the search's statement (decision 1565). The iPad's 19 are of that app as well. The kit's and the unit suites came after the change.
    - **What failed on the way, none of it the app's.** The new test failed once, when its volume had no front matter that a search lists. And the first test of `FilterSheetDoneTests` failed in three runs on the iPhone, each time as it went to type in a search field that something covered. The third run's recording shows what: the guide that opens while a library is first indexed. My runner had removed the app each time, so the suite's first launch was the first to index a volume, and that brings the guide up. The test passed in both runs where another launch had indexed one before it. The last of them is the one on the build that lands: its warm-up indexes the volume, and the guide failed the warm-up instead, which isn't counted.
    - **Looked at:** the new switch at five text sizes on the iPhone SE and the iPhone 17, and at three on the iPad, and nothing of it is cut. `L184-look-filters-iphone.png`, `L184-look-filters-se-ipad.png` and `L184-look-log-iphone.png` show it, and the log on an iPhone.
    - **The search's statements:** the record in `SearchStatementTextTests` has 48 questions more, and its 48 lists are weighed, since a note in that fixture holds the words of each. With the questions taken out and the old clause put back, its SHA-256 is the old one, so no other statement moved.
- **The landing set,** at `cf05650f5` (tree `75f39ce2f`), which is L181's tested head with this row merged, on 2026-12-28 from 08:24 to 08:54 UTC. All of it passed.
    - `swift test`: 6,677 tests in 786 suites, 8 more than L181's.
    - The whole unit target on the iPhone 17 under iOS 27.0: 10,635 tests, 10,618 passed and 17 skipped. That's 26 more than L181's passed, all of them this row's, and the same 17 skipped.
    - The Mac app built from empty, and the test build, with only the two known warnings. Hygiene: 7 of 7. Both apps say 1.1.1 (1867).
- **Not run:** a device, and iOS 26. `SearchLayerBaseRowFitTests` and `MeaningStripFitTests` weren't run, since nothing they measure changed. The iPad's log wasn't walked: my walk couldn't leave Search there, whose field hides the tab bar while it's active. The view model and the History screen are the iPhone's.
- **What I changed for each reader of the search last sent** (`submittedSearchParameters`, iPhone and iPad): the log's row and appendix (filters and corpus as sent); *No Results*' last line and its breakdown of terms (both stay with the search that ran); the concordance and Collocates (they read the words alone, so a phrase or a prefix restored with a saved search no longer drops out after **Clear Filters**); Facets. Unchanged: Save as Working Corpus and the offer to search by meaning (the words alone), and Checklist's and a selection's fallback. Live by design: the Query Inspector and **Save this search**, which describe the search about to run.
- **For the TestFlight notes:** "The list of your searches keeps a word and a question apart, and leaves out a question that never ran. When a question ranks a list on iPhone or iPad, Filters can leave out its front matter."
- **For the device pass:** search a word, turn to **Meaning** with the same word, and open Research ▸ History: two rows, one with *results* and one with *closest matches*. Then search *preface*, **Sort** ▸ **Closest to a Question…**, ask anything, and turn off *Include front matter* in Filters: the count goes down.
- **Pictures it makes stale, marked in `Docs/screenshots/README.md`:** two.
    - `macos/search-meaning`, the kit's frame 12, which the App Store's Mac set uses. Beside **+ Filter** it has the old sentence over a question.
    - `ipad/research-history`, whose first row is a question and says *100 results*.
- **At the head (2026-12-29):** L181's pushed head, `d2e9f00b` (#2441), merged in as `78de3630`, with no conflict. It brings documents alone, so the app, the kit and the tests are the landing set's.
    - **This row's pull request was opened while L181's was still being checked,** so that GitHub could check the two side by side. A row goes in without a second full check there when only its records have changed since the first (the owner's answer 986).
    - **Once #2441 has merged, `v2` goes in too,** from that same head, the last commit that both sides hold. A squash hides it from git, and a plain merge can then conflict in files that agree, as L125 found. #2441's Merged line is written then.
    - **Two rows of `.claude/rules/ui-tests.md` change with this record,** which isn't under `Planning/` or `Docs/`: `SearchWithinResultsTests` has seven tests, and `FilterSheetDoneTests` says to leave the app installed. Their entries in the runbook say why.
    - Hygiene passes on the result. The 209 text and source scans passed at 15:06 UTC over a rehearsal of it, which had earlier versions of these documents. The one scan that reads any of them, for the live plan, was made again by hand.

**Found in passing, and offered.** Each was seen in the look copy, or read in the code where it says so. None is taken here, and none is an issue on GitHub. The orchestrator gave each to the row that has its files.

1. **A question's row in the log runs its words, not the question.** Tap a row in History that says *100 closest matches* and Search looks for its words in Keywords. A hand-off that names something to find has always gone to Keywords. It matters more now that a row says it was a question. *Read in `applyHandoff(_:savedSearch:)`, on both.* The owner wants it to ask the question again (answer 951), and **L194** builds that.
2. **On the Mac, the window says *No results* over the offer to download the model,** though the question never ran. *Seen.* **L198.**
3. **On the Mac, + Filter offers *Front matter* for a question asked of the whole series,** where it does nothing. *Seen.* **L196.**
4. **On iPhone and iPad, front matter left out has no chip in *Narrowed by*,** so once Filters is closed only the Filters glyph says that something is set. *Read.* **L200.**
5. **On the Mac, words sent in a launch's first moment, before the index opens, may never run,** even on a second Return. I couldn't make it happen. *Read only.* **L199,** beside issue 2410, a search right after indexing.
6. **On an iPhone SE at the two largest text sizes, *Preview length* in Filters cuts its value in the middle:** *Same…Settings*. *Seen, and the same in 1.1.1.* **L202.**
7. **L181's finding about the guide reaches three more UI suites** (`L181-findings.md`, part 2). Where the app has just been installed, the guide that opens while a library is first indexed can fail a suite's first test. L181 counts the suites that ask for the test volume by name. Three ask for the spoken-row volume instead, and have no step that closes the guide either: `FilterSheetDoneTests` and `FilterDateRangeHandOffTests`, which have both failed so, and `SearchResultVoiceOverTests`, by its code. L181's one change to the app's test-only code would cover all three. `L184-guide-over-search.png` has such a launch, two frames a second. *Seen.* **L200,** with L181's.

**The 71 searches (answer 939).** The owner's index, as a copy: 321,749 rows, 6,609 summaries and 135 notes. Counts only. Each search was run by 1.1.1's kit and by the finished one, at a list's full 15,000 rows.

| Search | Results | In what share of documents | Of the first 20, placed by a summary or a note: before | after | New in the first 20 |
|---|---:|---:|---:|---:|---:|
| secretary | 234,589 | 73% | 20 | 0 | 18 |
| government | 196,511 | 61% | 20 | 0 | 20 |
| “secretary of state” | 193,746 | 60% | 20 | 0 | 20 |
| department | 186,444 | 58% | 20 | 0 | 20 |
| state department | 183,610 | 57% | 20 | 0 | 20 |
| washington | 182,295 | 57% | 20 | 0 | 20 |
| telegram | 176,173 | 55% | 20 | 0 | 20 |
| “united states” | 149,234 | 46% | 20 | 0 | 20 |
| foreign | 142,964 | 44% | 20 | 0 | 20 |
| general | 136,831 | 42% | 20 | 0 | 20 |
| nationalism | 128,924 | 40% | 20 | 0 | 20 |
| united states government | 121,140 | 38% | 20 | 0 | 20 |
| minister | 120,441 | 37% | 3 | 0 | 3 |
| president | 115,561 | 36% | 8 | 0 | 8 |
| ambassador | 113,538 | 35% | 1 | 0 | 1 |
| meeting | 101,968 | 32% | 2 | 0 | 2 |
| agreement | 89,977 | 28% | 1 | 0 | 1 |
| secretary president | 83,258 | 26% | 20 | 0 | 20 |
| foreign minister | 76,310 | 24% | 4 | 0 | 4 |
| telegram embassy | 56,089 | 17% | 1 | 0 | 1 |
| president meeting | 53,863 | 17% | 1 | 0 | 1 |

**The same list, row for row, for the other 50** (all their results, or the first 15,000, which is what a list holds): “department of state” (99,021); military (84,042); security (82,888); policy (80,895); embassy (78,926); political (77,819); war (74,893); international (71,254); national security (61,400); soviet (58,709); military government (57,857); economic (55,256); foreign policy (50,569); defense (50,063); peace (49,742); treaty (48,686); china (45,951); war department (44,576); president policy (42,078); policy meeting (41,509); containment (39,780); france (38,436); trade (34,427); communist (34,070); congress (32,070); foreign ministers meeting (31,736); economic policy (30,977); “soviet union” (27,551); japan (27,294); prime minister (24,660); general assembly (17,312); berlin (16,274); oil (14,571); kissinger (13,421); vietnam (13,050); dulles (12,332); cuba (11,341); vice president (10,641); israel (10,076); iran (9,872); president kennedy (7,487); nuclear weapons (6,372); détente (5,304); “human rights” (3,752); “cold war” (1,771); famine (1,084); suez crisis (728); “covert action” (658); “missile crisis” (316); skybolt (72).

- **Merged** as #2442, `6de9ee10`, a squash onto `c4260989` (#2441) at 17:23:12 UTC on 2026-12-29, by the orchestrator, from its head `a918a11e`, whose tree, `82ba70198`, it keeps; auto-merge was off, and it closed #2348, #2351, #2371 and #2385. A passed on that head. B passed on its first push, `ef601db3`, in 63 minutes, and only this plan changed between the two (answer 986). Recorded by L185, at its head.

**L185. The concordance and Collocates find what the search found** (#2352, #2353, #2372, #2399). Medium to large; shared code.
- **One matcher for all four.** `KWICBuilder` and `CollocationWindow` match word stems alone. They need to match an exact word, a wildcard and a run of words, as `keywordAnchors(from:)` reads them (`FRUSCoreKit/Search/SearchService.swift:1222`).
- **Collocates reads everything the reader can page to,** up to 15,000 documents since L178, until its budget of matches is spent. So it's timed over a full list before and after.
- When it's mended, the sentence that explains it away goes (`FRUSCoreKit/Search/CollocationCaveatCopy.swift:69`), and both manuals' passages with it.
- **Asks the owner:** VoiceOver's words for the score (#2372).
- **Shows:** the concordance of *=containment*; *“missile crisis”* read around the phrase alone, where 1,144 of today's 1,918 places aren't it; and a phrase's result showing the phrase.

**L185's record, 2026-12-28.** Built on `claude/l185-concordance` from `v2` at `c43039b7` (#2434), in its own session and in the worktree `l185-concordance-2ec118`. Issues 2352, 2353, 2372 and 2399, and one fault found on the way (the stemmer), taken on the orchestrator's word at 01:28 UTC on December 28. Shared code. No index version, no stored property on a `@Model` and no iCloud schema change. The search itself is as it was: this row changes no statement it runs.

- **One matcher, `KeywordMatcher` (`FRUSCoreKit/Search/KeywordMatcher.swift`), finds a search's words for all three:** the passage in a result's row, the concordance, and the places Collocates reads around. It takes what the search looks for from the parse the search itself runs, and counts a word where SQLite counts it. Until now the passage had one scan of its own, and the other two looked for each word as it was typed, by its stem alone.
- **It was held to SQLite's own answer.** `highlight()` marks exactly the places FTS5 counted. Over the full index (version 81), 135 searches (twenty each of exact words, wildcards, words without their accents, words with a hyphen, phrases and `NEAR`, and fifteen plain or mixed), up to 3,000 documents each: **2,823,928 places in 260,080 documents, and none differs.** A suite asks the same of 27 searches over 400 made-up texts at each run.
- **Every document a search finds by its own words has a line.** The ones without a line have one thing in common: only the reader's own note or summary has the words. Two more things looked like exceptions and aren't. A phrase that runs across an end of the heading isn't a match of the search's either (L170, decision 1142). And in 883 of the series' 321,749 documents a footnote parts the heading's words in the text, so the heading itself is read where the text has nothing.
- **The stemmer was wrong for one word in a hundred.** The app's own copy of the Porter rules gave 3,520 of the series' 337,565 different words another stem than the index has, 3,040,124 of its 225 million words. Two rules were wrong: it counted a vowel at the end of a word's beginning as a syllable of its own, and it went on to a shorter ending where the rules stop at the longest. So *statement* was read as *state*, and *alliance* as *allied*. Written again as SQLite's own rules, it differs on none of the 337,565, nor on any of 900,010 made-up words.

**Shown first** (decision 183), over the full index at version 81:

| What | Before | After |
|---|---|---|
| The concordance of *=containment* (352 documents found), its first 100 documents | no line, 100 documents without | 260 lines, none without |
| *=policy*, *=alliance* | no line | 1,963 (85 more past 200 a document) and 1,052 |
| *Khrushch\** (3,510), *communis\** (39,155) | no line | 2,590, and 4,785 (153 more past 200 a document) |
| *negotiat\** (42) | 3 lines, 39 documents without | 43 lines, none without |
| *detente* (5,302), *attache* (43,836), typed without their accents | 317 and 431 lines, 29 and 25 documents without | 702 and 804, none without |
| *Lopez Mateos* (88), the same | 594 lines | 698 |
| *co-operate* (2,356), *vice-president* (7,636), *Sino-Soviet* (1,799) | no line | 361, 1,834 and 521 |
| "missile crisis" (310), "most favored nation" (2,948), "flexible response" (127) | 576, 2,282 and 652 lines, one for each word | 147, 653 and 162, one for each phrase |
| `NEAR(missile cuba, 10)` (441) | 2,010 lines, wherever the two words stand | 899, where they stand near one another |
| *statement*, with the stemmer mended | 1,889 lines, *States* and *State* among them | 1,481 |
| *Cuba*, a common word | 2,196 lines | the same 2,196 |
| Collocates of *=containment*, *Khrushch\**, *co-operate* | nothing: "couldn't find your words" | 576, 14,555 and 3,793 places read; first *policy*, *Kennedy* and *organisation* |
| Collocates of "missile crisis" | 1,918 places, 1,144 of them not the phrase; *Cuban*, *Cuba*, *Soviet*, *site* | 387, all of them the phrase; *Cuban*, *reproduce*, *aftermath*, *Cuba* |
| Collocates of *detente* | 7,228 places | 10,285 |
| Collocates of *Cuba* | 21,369 places | the same places, and the same scores to the last figure |
| Under a result for "most favored nation" (`frus1923v01/d58`) | "… which allows discriminations in **favor** of one or more nations" | "… some problems presented by the **most-favored-nation** principle" |
| Under a result for "flexible response" (`frus1969-76v35/d92`) | "… our adoption of a **flexible** nuclear response strategy" | "… our new **flexible response** strategy" |
| Under a result for *alliance* (`frus1920v02/d419`) | "… has given the **Allied** and Associated Powers options" | "… undertakings the Textile **Alliance** has become experienced" |
| VoiceOver on a Collocates row, under **Evidence** (read in the code) | the word, its multiple and its two counts | the same, with the score first |

- **What it costs: the matching takes less time everywhere.** A release build over the full index, 04:25 to 04:34 UTC on December 28 and, for the exact word and the wildcard, 05:49 to 05:53, with no other heavy job. The matching alone, one thread, the middle of three runs:

| Search, and documents read | For the Concordance | For Collocates | For the passages |
|---|---|---|---|
| *government*, 15,000 | 13.99 s, now 0.61 | 10.15 s, now 0.57 | 2.25 s, now 1.51 |
| "united nations", 15,000 | 15.31 s, now 0.41 | 11.59 s, now 0.51 | 2.69 s, now 1.45 |
| *statement*, 15,000 | 12.95 s, now 0.33 | 10.43 s, now 0.43 | 1.96 s, now 1.39 |
| *=policy*, an exact word, 15,000 | 10.99 s, now 0.54, for nothing found before | 7.62 s, now 0.75 | 2.36 s, now 1.78 |
| *communis\**, a wildcard, 15,000 | 21.11 s, now 0.64, for 2 places found before | 17.13 s, now 0.74 | 2.88 s, now 1.86 |
| `NEAR(missile cuba, 10)`, 441 | 1.11 s, now 0.02 | 0.94 s, now 0.03 | 0.10 s, now 0.08 |

  The most that process held was 103 MB, and 104 before (149 and 152 for the last two, whose documents are longer). Collocates as the app runs it, which stops at about 200,000 words, takes about the two seconds it did, for about two thirds of the processor's work (*government*: 2.06 s of it, where it was 3.1), and at its peak holds no more than it did (57 MB against 58, 67 against 74). In that time it reads further through a phrase's results: 2,400 of them for "united nations", where it read 800. For *=policy* and *communis\** it used to work for 1.7 and 3.3 seconds, on seven processors at once, and find nothing to rank. Now it ranks them in three seconds, on one, and its peak is 75 and 79 MB, where it was 66 and 64 with nothing to hold.
- **Which passages move.** The first 25 results of 140 searches, 3,479 passages. For the eighty searches of an exact word, a wildcard, a word without its accent or one with a hyphen, none moves: those were already found by L172's rules. For the twenty phrases, 468 of 500 do, and for the twenty `NEAR` searches, 260 of 479.
- **Twenty real searches read before and after the stemmer** (the orchestrator's condition): fourteen don't move by it. *Alliance* moves 4 of 25, each from *Allied* or *allies* to *Alliance*; *document* 3, to *documentation*, which the index counts as the same word; *settlement* 1; *military alliance statement* 2. *Settlement movement* moves all 25: *movement* is the rarer word by the index's own stems, so its passages start there. *Documentation* moves 22, most of which had no word marked. Each is right by the index.
- **A guard had to be set again.** `SearchSnippetCostTests` holds a failed search to a tenth of what stemming every word costs. The stemmer is thirteen times as fast now, so the same comparison came to 4 with nothing lost. It times the matcher's own read now, over a text in which no word comes twice: 75 to 90 times as fast as stemming every word, and 1.3 to 1.4 with the matcher's gates taken out, measured in a debug build on the Mac. The limit is still 10. A row's whole passage is 3.1 to 4.3, and 0.9 to 1.1 without the gates, so it's held to 2.
- **Checked, while developing:**
  - the kit's build, no warning; 191 of its tests in 20 suites, and 27 of FTS5Store's in 4; the 209 text and source scans;
  - the app's build for testing and the Mac build, each with `v2`'s two known warnings and no other;
  - 294 of the unit target's types on an iPhone 17 (iOS 27.0): 3,121 tests, 3,107 passed, 11 skipped. Three failed: a quoted line, the guard above, and a scan of the rules folder that my build copy had left out. The three suites again, on the last code: 96 tests, none failed.
  - the first commit by itself, since the owner could still have left the stemmer out: the kit's build, and 414 tests, none failed;
  - the web edition's 482 test searches over its three sample volumes, before and after;
  - `ResultSelectionBarFitTests`, which opens Collocates at five text sizes: 6 of 6 on an iPhone 17 and on an iPhone SE, both under iOS 27.0;
  - `MeaningResultsSeamTests`' test of the binoculars menu, which opens the Concordance: passed on the iPhone 17 and on the iPad Pro 13-inch (M5), under iOS 27.0, from 09:18 to 09:20 UTC. Its first try failed on both, and the app had no part in it. My script had removed the app after its warm-up run, so the test met a new installation's first launch, which opens the FRUS Research Guide by itself, over the field the test types in;
  - the Mac check copy (Xcode's build of this row's code, one doc comment short of `40f1984b7`), walked at 06:01 UTC and again at 09:15, with nothing on the owner's display, over a library of eleven volumes. *=containment* has 12 lines and a ranking (*regime*, *policy*, *military*). "Missile crisis" has 16 lines in 10 documents, every one on the phrase itself, a ranking that *Cuban* opens, and the phrase highlighted whole in each of the seven passages the window shows. *Khrushch\**, *detente* and *co-operate* have 536, 49 and 26 on their first page, and *detente*'s show *détente*. Nine pictures, looked at. The sentence for a search with filters and no words wasn't seen there: the walk chose *Documents only*, which can't run a search by itself. It was seen in every one of the simulator's windows, and the Mac draws the same view.
- **Looked at:** both pages in eight states, at the default text size and the largest, in windows the size of an iPhone SE, an iPhone 17, and a third, a half and the whole of an iPad: 80 pictures. Every new sentence reads whole at the default size, in all five. At the largest, the iPad's half and whole windows hold them too, and the three narrow ones have the faults named below, which the app has today.
- **The landing set,** at `43143e701` (tree `152de2c3a`), which is L184's tested head with this row merged, on 2026-12-28 from 09:33 to 10:08 UTC. All of it passed.
  - `swift test`: 6,687 tests in 790 suites, 10 more than L184's.
  - The whole unit target on the iPhone 17 under iOS 27.0: 10,645 tests, 10,628 passed and 17 skipped, the same 17 as in L184's.
  - The test build and the Mac build, with only the two known warnings. Hygiene: 7 of 7. Both apps say 1.1.1 (1867).
- **Not run:** a device, and iOS 26. The two UI suites ran before L184's head was merged.
- **Found, and left:**
  - **At the largest text sizes, on an iPhone and in an iPad window a third of the screen wide,** the Concordance's sort menu breaks inside its words, the lines under its list are cut, and either page with nothing to show runs off the screen and doesn't scroll. **L202** takes it (`L185-findings.md` in the orchestrator's notes, with a picture).
  - **A concordance that can't be read shows an empty page.** Both hosts build it with `try?`, so an index that doesn't answer gives a page with "0 occurrences" and nothing said. **L198** takes it.
  - **VoiceOver doesn't read a Collocates row's place** (1, 2, 3), which stands at its start. **L201** takes it, and listens before it changes anything.
  - **A long phrase takes its room from the far ends of its lines, where the table has to scroll sideways.** The table keeps 140 points for the match, which is about 17 letters. A phrase of 45 leaves 46 letters on each side, of the 60 there are. The words nearest to the phrase are the ones that stay (`ConcordanceMetrics`, whose notes intend it).
  - 134 of the series' 225 million words are divided or folded otherwise than by SQLite, each with a Greek or a Cyrillic letter in it. They stay (the orchestrator, 01:28 UTC).
- **For the TestFlight notes:** "The Concordance and Collocates now work for exact words (=), wildcards, words with a hyphen and words typed without their accents, and they treat a phrase as one. A search for *statement* no longer highlights *State*."
- **For the device pass:** with VoiceOver on, open Collocates for any word: each row says its score after its word.
- **Pictures it makes stale:** none. No picture shows the Concordance or Collocates. The three that show a list of results search *Berlin blockade*, and none of its first 25 passages moves.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** L184's pushed head, `ef601db3` (#2442), merged in as `b8b06b28`, with no conflict. Nothing but documents came in, so the app, the kit and the tests are the landing set's. Both sides change two of those documents, `.claude/rules/ui-tests.md` and the UI suites' runbook, in different places. This row's pull request opened over L184's, so that GitHub could check the two side by side (the owner's answer 986).
- **Merged** as #2443, `cb42623f`, a squash onto `6de9ee10` (#2442) at 17:25:21 UTC on 2026-12-29, by the orchestrator, from its head `7309c98c`, whose tree, `f7e0b9098`, it keeps; auto-merge was off, and it closed #2352, #2353, #2372 and #2399. A passed on that head. B got no runner in 15 minutes on its first push, `94260c8d`, so it merged on the Mac's landing set at `43143e70` (answer 648), and only this plan changed between its two pushes (answer 986). Recorded by L183, at its head.

**L186. Browse after a volume's update** (#2355, #2356, #2367, #2368, #2378, #2421). Medium; shared code.
- **#2356 comes first.** It's what the Office's next documents need: without it, a reader who updates *South America* isn't told what arrived (R15). It needs no index version: `document_revisions` can hold a new kind of change, and a whole re-index records none (`.rebaseline`).
- **The case to show it on** is `frus1952-54v09p1`. Its file from before 2026-10-09 lacks the 47 documents that the Office restored, so the old file is indexed and then updated.
- The rest are Browse's own, each small.
- **Asks the owner:** the review's words for a new document, and the picture for the button (#2421).

**L186's record, 2026-12-28.** Built on `claude/l186-browse-after-an-update` from `v2` at `c43039b7`, in its own session and in the worktree `l186-browse-after-an-update-f053ef`. Shared code: `FRUSCoreKit/Search/IndexingPipeline.swift` and `FRUSCoreKit/Settings/VolumeUpdateReview.swift`. No index version, no stored property, no iCloud schema change and no bundled file.

- **An update's new documents are named** (issue 2356). *After an Update*, in Volumes & Storage, has a row for each volume that updates have added documents to: its title, and how many came. The row opens **New Documents**, a page on iPhone and iPad and a sheet on the Mac: the documents under the headings the volume prints, each of which opens. **Mark Reviewed** puts the list away.
    - **How the index knows:** `document_revisions` has a fourth kind, `added`. An update used to write a new document's row as a first index does, with no change, so nothing could tell them apart. The pass now records what it brings before it stores anything else, in the transaction that withdraws the volume's record. So an update cut short has named all its new documents, or none.
    - **What counts as an update:** a pass that follows a new file, over a volume whose documents are on record at this version of the parser, where the pass before it finished. Each half has a test in which it alone keeps a document from being called new.
    - **A document that comes back** is a new one. It was called changed, in a sentence that says its footnotes changed and its text didn't.
    - **What lists or counts changes leaves the new ones out:** the changed documents' summary, *Changed by an update* in Research, the banner over a document, and its sheet.
    - **The section reads again as each update ends** (found by this row, in the iPad's pictures). It read again only when the whole queue was done, which the app says two seconds after its last volume. So a volume's row said *Updated* over "No changes waiting," and after **Update All** it stayed so until the last of them.
    - **The mark goes to the reader's other devices** through `AnnotationReview`, whose kind of change is a string. A device on 1.1 or 1.1.1 matches nothing with it, and shows nothing wrong.
- **An update that finishes downloading while the app is closed is indexed at the next launch** (found by this row; the orchestrator's go at 03:21 UTC on 2026-12-28). On an iPhone or an iPad it never was. iOS starts the app in the background to hand over the file, and nothing there indexes it; and the launch's own pass took only volumes with no documents, or whose last pass was cut short. So the new documents weren't in Browse or Search, the changed ones weren't flagged, and Keeping Current called the volume current, since its file was.
    - **Each file is written down just before it's put in place,** by an empty file named for its volume, and the pass that stores it takes that away. It covers files that wait their turn when the app is closed, as in **Update All**, as well.
    - **Volumes that are stuck already** are known by their file's size, which the index has kept since version 75. The orchestrator counted what that misses: 1,759 of the 37,807 times the Office changed a volume's file in the corpus's history (4.7%).
    - **After that pass the reader's reviews are gone over again,** as after a download's, and *After an Update* reads what there is.
    - **A volume cut short is the reader's to index, as before. A volume with no record of its file** isn't taken for one whose file changed. **A file that can't be parsed** is tried once: its pass fails, and the volume is among those that need attention from then on.
- **Keeping Current says "Updated"** beside its green check. On an iPhone the check stood alone (the orchestrator's go, the same time).
- **At the accessibility text sizes a settings row's button goes under its words** (found by this row, on an iPhone SE at the largest size). Beside *Mark Reviewed*, *Updates changed documents* read "Up- / date / s / cha / nge / d", and *Updated* left its volume's title four letters wide. A row's value has gone under its title at those sizes since L174 (the owner's answer 854), and this is the same rule in the row above it. Four rows in the app give the shared row a button: this section's two, *Re-index* on the same page, and the Mac's, where text has no such sizes. The control of a volume's row in Keeping Current does the same.
- **A search in All Volumes that finds nothing says so** (issue 2355), in the words of Browse's own search. *Add Volumes*, in a scope, is the same list.
- **On the Mac, *Continue reading* has a close button** (issue 2367), as the note of what's new has beside it. The row stands in no list there, where a swipe does nothing.
- **Three pages follow an update while they're open** (issue 2368): a volume's list of persons, its list of sources and a visit's packet. Each reads again when a pass over its volume ends, and keeps what's on the screen until the new contents take its place. The branches a reader closed in a list of sources stay closed.
- **A volume's page on the Mac leaves "Preparing…" when an update fails** (issue 2378). The rule heard a cancelled download and not a failed one. It goes back to the contents of the file that's here.
- **Browse's button for downloaded volumes has a filter's picture** (issue 2421), as the owner chose, on iPhone, iPad and the Mac. On iPhone and iPad a list it narrows says so at its head, with a ✕ that turns it off, and the Subseries tile counts the downloaded volumes. The tile of All Volumes had the filter's picture, with nothing filtered, and has a list's now. On the Mac the sidebar's three buttons have names, for VoiceOver and for the toolbar's » menu, which listed them blank. They were the last three that `ToolbarAccessibilityAuditTests` let go without one, and its list of exceptions is empty now.
- **The line for changes that carry none of the reader's research has a Mark Reviewed** (found by this row; the owner's answer 944). It had no button and nothing listed its documents, so it stayed until each had been opened and marked on its own page, and its count grew with each update. My page to the owner said that it stays for good, which was too strong.

- **Shown first** (decision 183):

| What | 1867's code | This row |
|---|---|---|
| `frus1952-54v09p1`, from its file of 899 documents to its file of 946, through the kit | 47 rows added, none with a change; the review lists nothing | the 47, `d900` to `d946`, under one heading; nothing changed |
| The same update in the app, on an iPhone 17 | *No changes waiting*, and no row for the volume (by the old rule, in this row's build) | *47 new documents*, 5 seconds after **Update** |
| An update's file put in place while the app is closed: `frus1952-54v09p1` again, 9,876,428 bytes on disk and 9,468,521 in the index | the next launch would index nothing, and `d946` isn't in the index | the launch lists the volume and indexes it, and `d946` is there |
| All Volumes, searched for *zebra* | a blank list | "No volume title or number matches this search." |
| A volume's list of persons, open when an update brings nine more | 90 people until it's opened again | 99, in the same place |
| A volume's list of sources, open when an update brings one more | 41 rows until it's opened again | 42, in the same place |
| A visit's packet, open when an update changes the lot a document came from | names the old lot until it's opened again | names the new one |
| On the Mac, the page of a volume never indexed, open when an update of it fails | waits for a pass that nobody starts, until it's opened again | goes back to the contents of the file that's here |
| *After an Update*, on the page, when one volume of a queue is updated | "No changes waiting" until the queue is done | what it brought, as its row says *Updated* |
| *Updates changed documents* with a button beside it, on an iPhone SE at the largest text size | words and button both break inside a word, and the row is 1,561 points tall | the button is under the words, which stand whole, and the row is 834 points tall |
| The Subseries tile, with the filter on | "4 volumes by era, 1861–1969" | "2 downloaded volumes by era, 1917–1969" |

The small ones, and the index's own rule, were shown by switches that put the old rules back: 20 tests of the 8 suites that read them fail there, and all of them pass on the new. The switches were in a copy of the tree, never in the branch. The test of the list of persons failed on both at first. Its people had numbers in their names, which the parser takes for lines of an index, so the list was empty. With letters it fails on the old rule alone.

- **Checked:**
    - **The kit,** before the merge: its package builds by itself, and its 4,362 tests in 523 suites pass. This row's part of it hasn't changed since.
    - **iPhone 17, iOS 27.0,** before the merge: 2,624 tests in 228 suites. They are this row's 34, the ones that search the sources, and the kit's that only Xcode runs. One failed, on the launch (below). With that mended, the 16 suites of the files changed since pass, 202 tests. With L183's head merged, this row's 34 pass again, 402 tests.
    - **The text scans,** on the merged code: 209 tests in 29 suites.
    - **The Mac:** the app builds, with only the two known warnings. A hidden copy was walked through the new documents and their sheet, the line's button, the filter's picture, the » menu and the ✕ of *Continue reading*.
    - **An update driven for real,** from the Office's old file to its new one, handed over by a throwaway switch in place of the network: on an iPhone 17, an iPhone SE and an iPad Pro 13-inch. The two rows whose button moves were drawn at five text sizes, at an iPhone 17's width and an SE's. At the two ordinary sizes the SE's are the same as before, byte for byte.
    - **The UI suites that reach a screen this row changes:**
        - iPhone 17 (27.0): 57 tests in 15 suites, 48 passed and 9 skipped, as their rows say. Eleven suites ran on the code before the merge: `UpdateReviewNewDocumentsTests`, `BrowseFilterWordsTests`, `BrowseNestedSectionTests`, `BrowsePageNameTests`, `IndexSeeLinkTests`, `AnnotationsAxisBrowseTests`, `CompilationDocumentsTests`, `DownloadCancelAllTests`, `VolumeDownloadFailureTests`, `OnboardingBackCancelsDownloadsTests` and `VolumeRemovalTests`. Four ran on the merged code: `VolumeAnnotationsSectionTests`, `VolumeBarTitleTests`, `VolumeSectionFoldVoiceOverTests` and `ResearchRailMapsTests`.
        - iPad Pro 13-inch (27.2): 53 tests in 14 suites, 50 passed and 3 skipped, as their rows say. Six suites ran on the code before the merge: `UpdateReviewNewDocumentsTests`, `BrowseNestedSectionTests`, `BrowsePageNameTests`, `BrowseRootSelectionTests`, `IndexSeeLinkTests` and `CompilationDocumentsTests`. Eight ran on the merged code: `BrowseFilterWordsTests`, `VolumeAnnotationsSectionTests`, `AnnotationsAxisBrowseTests`, `DownloadCancelAllTests`, `VolumeDownloadFailureTests`, `OnboardingBackCancelsDownloadsTests`, `VolumeRemovalTests` and `TwoPaneDocumentTests`.
        - iPad mini (27.0): 5 of 5: `BrowseNestedSectionTests`' two-pane gate and `ToolbarOverflowAccessibilityTests`.
        - iPad Pro 11-inch (26.4): 11 of 11: `BrowseWithinScopeTests` and `VolumeRemovalTests`.
        - iPhone 17 Pro (26.4): 6 of 6: `UpdateReviewNewDocumentsTests`, `BrowseFilterWordsTests` and `BrowseWithinScopeTests`.
    - **What those runs found in the tests, and not in the app:** the volume page's walk tapped the middle of a row that this row's new line had pushed half under the banner, at the largest text size. The search of All Volumes was looked for as a field where an iPad folds it into a button. And Browse's suite never chose its tab, so it failed where a simulator had been left on Settings. All three are mended. `BrowseFilterWordsTests` ran again on the last code, on the two iOS 27 devices and the iPhone under 26.4, right after a test that leaves the app on Settings.
- **The landing set,** at `7211696d1` (tree `4b84d4eb8`), which is L183's tested head with this row merged, on 2026-12-28 from 17:48 to 18:13 UTC. All of it passed.
    - `swift test`: 6,727 tests in 794 suites, 23 more than L183's.
    - The whole unit target on the iPhone 17 under iOS 27.0: 10,707 tests, 10,690 passed and 17 skipped. That's 42 more than L183's, all this row's. The same 17 skip.
    - The test build and the Mac build, with only the two known warnings. Hygiene: 7 of 7. Both apps say 1.1.1 (1867).
    - **A first set, at `58bfb0eeb`, failed on three of the 10,707 unit tests,** and the app was right in each. Two open one source file by its name and read a pattern in it. A comment of this row's stood inside one pattern, and the other read past the footer it judges, into code that differs by platform. The third was this row's own, for issue 2378. It looked before the page had opened: the failure is reported before the queue lets the volume go, so the page reads *Downloading…* for a moment first. Each was mended, the third ran 20 times over, and 105 suites passed, 1,059 tests, before the second set. One of the first two then measured what it's for: *All Volumes* fits beside its new picture in the narrowest tile, with Bold Text too.
    - **Why my checks had missed two of them:** I had run the suites that search the whole tree, and one that opens a single file isn't among those. `l186/tools/named.py` lists the suites that name a file the branch changed: 345, for this row.
- **What my own checks found on the way:**
    - The color audit allows each line that names the system's orange by its file and its count, and the row over a narrowed list is a second one with a scope's wash. `SystemOrangeAuditTests`' entry for `ScopeBrowseView.swift` says two now, with the reason.
    - The toolbar audit failed on its own list, which still let the Mac sidebar's three buttons go unnamed.
    - `LiveActivityLifecycleTests` failed on the launch. A pass there says when it has ended, and until it does, an activity left on the Lock Screen by an earlier run isn't cleared. This row had it say so only after the reviews had been gone over again. It says so first now.
    - `Scripts/check_repo_hygiene.py` failed on the iPhone's Quick Start, whose website copy and paste kit are made from it. So that sentence waits for this version's release day, below. All seven of its checks pass.
    - **A last read of the whole change found two gaps in the list of new documents,** both only where one volume gains documents twice while Volumes & Storage is open. The list would have kept its first documents under the second number, and on the Mac its sheet could have opened by itself. Both are mended, and neither was seen.
- **Not run:** a physical device, where iOS itself closes the app in the middle of a download; a **Mark Reviewed** that iCloud carries to a second device; and VoiceOver by ear, though what it reads was read from the screen's own labels. The Mac copy wasn't walked again after the last mends: one is read from the code, and the other draws nothing new on a Mac, whose text has no such sizes. `AuxWindowCloseTests` and the two Read tests of `RailAtCompactWidthTests` go through Browse's narrowed list to a document, as `TwoPaneDocumentTests` does, and weren't run.
- **To know:** at about 02:09:20 UTC a window of my hidden Mac copy was on the display for a second or two. And two of my type-checks ran beside another row's run on the iPad, before the Mac had one queue.
- **Offered, and not taken.** The plan has placed four of the five with rows to come:
    - Browse's tiles keep their names at 16 and 14 points, whatever text size the reader has set (`CorpusView.swift`). The smallest names on the page are then the ones a reader who needs large text has to press. L202 has it.
    - The Mac's Corpus Browser opens with its sidebar 170 points wide, so its three buttons are behind the toolbar's » menu until it's widened. The width is a look for the owner, and L196 has it.
    - At the largest ordinary text size on an iPhone SE, *Already downloading…* leaves its volume's title about four letters of room in Keeping Current. L202 has it.
    - Browse's filter narrows Subseries alone, and its button is in an iPad's bar over every page of Browse. The orchestrator has it stay so.
    - `AnnotationsAxisBrowseTests` fails when it's the first thing a new installation runs, since the Research Guide opens over its walk. L181 mended that in the suite beside it, and L200 has it for the others, about 25 suites.
- **For the TestFlight notes:** "When you update a volume, **Settings ▸ Volumes & Storage ▸ After an Update** lists the documents it gained."
- **For the device pass:** update `frus1952-54v09p1` from a copy older than October 9, 2026, if a device still has one. Its row should say *47 new documents*. Or, with any volume: turn on the filter in Browse, quit, open the app again, and see that Subseries says so.
- **Pictures it makes stale:** 34. In 31 of the iPad's and 3 of the Mac's, the button for downloaded volumes has its old picture. `Docs/screenshots/README.md` lists them, under *Stale since L186*. No picture shows Volumes & Storage, nor *Continue reading* on the Mac.
- **For this version's release day, with the owner's word:** the iPhone's Quick Start still calls Browse's filter "the arrow". `l186/tools/quickstart.py <worktree>` changes it to "three lines in a circle", makes the website's page and the paste kit from it, as L133 and L169 did, and runs the hygiene check. It changes what the website's page says, so it waits until the app that it describes is out.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** GitHub checked this row beside the ones before it (the owner's answer 986). So L183's pushed head, `f05c813a` (#2444), came in first, as `b79409cc`, and `v2` once L183 was in it. Nothing but documents came in, so the app, the kit and the tests are the landing set's. Both sides change two of those documents, `.claude/rules/ui-tests.md` and the UI suites' runbook, in different places.
- **Merged** as #2445, `7ee18034`, a squash onto `641689d8` (#2444) at 17:35:49 UTC on 2026-12-29, by the orchestrator, from its head `a6c1b79f`, whose tree, `60a8ebdfe`, it keeps; auto-merge was off, and it closed #2355, #2356, #2367, #2368, #2378 and #2421. A passed on that head. GitHub had no machine for B on its first push, `5859d084`, and dropped it after 25 minutes, so it merged on the Mac's landing set at `7211696d` (answer 648). Only this plan changed between its two pushes (answer 986). Recorded by L182, at its head.

### Wave 2: archives, analytics and maps

**L187. Source Explorer, and what files are called** (#2358, #2359, #2362, #2390, #2391, #2430). Medium; shared code.
- **It spends no National Archives quota.** The films' file is made again offline (`REPARSE_COUNTRY_ROLLS`), with a correction for one title, as L175 made for eleven.
- **#2362's table ships only when each changed label has been read against the handbook's scan** (the owner's decision of 2026-10-11). It moves no index.
- **#2358:** the 31 letters in chapters are small. The 79 by envoys who name no legation need more than a surname, and what can't be told apart stays unanswered and says so.
- **#2430** is in the export that the web edition checks itself against, and no reader sees it. Its rule becomes the one both views ask, and the sample is made again.
- **Asks the owner:** idea 7, whether the general search shows more than one record (`FRUSCoreKit/SourceExplorer/NARACatalogClient.swift:829`); and idea 8, whether a file on a country's export trade names the exporter.
- **Shows:** the letters' films before and after, counted; and the Leahy Papers' page without the Department's link.

**L187's record, 2026-12-28.** Built on `claude/l187-source-explorer` from `v2` at `c43039b7`, with L188's tested head `0ecaaebf8` merged at 17:49 UTC on 2026-12-29, in its own session and in the worktree `l187-source-explorer-56ca05`. Issues 2358, 2359, 2362, 2390, 2391 and 2430, the owner's answers 934, 953 and 957, and the faults found on the way, taken on the orchestrator's word. Shared code. No index version, stored property or iCloud schema changes. Three bundled files are new: `central-files-index.json`, `decimal-class-labels.json` and `subject-numeric-labels.json`. **No National Archives quota was spent, and no key was used.**

- **Letters from before 1906 find their roll (issue 2358).** *FRUS* printed no source notes then, so the app works out a letter's roll of microfilm from its date line and its chapter. Of the 40,120 letters it looks up, **681 gain an answer, 116 lose a wrong one and 2,158 lose a roll that wasn't theirs** and keep the right one. Of the rolls whose dates moved, every one that a letter lost can't hold its day and every one it gained can, 2,313 and 57, checked by script. I read all the envoys' letters, all 116, and samples of the rest.
    - **The five Central American states.** The Archives keeps our papers with them under *Central America*, and a chapter that names one state never looked there. 309 letters gain one: 28 of the issue's 31, in the legations' chapters, and 281 in the states' own chapters, which the same line of code had cost. Most are instructions to our ministers.
    - **Envoys who name no legation.** The issue counts 79 who wrote from outside Washington. Most of the rest say only *Washington*, Lord Lyons and Sir Julian Pauncefote among them. **345 that had no roll have one now,** marked *Possible*, and three of Mr. Romero's have Mexico's in place of France's. A surname isn't enough. The letter has to go to the Department, from Washington, elsewhere in the United States or no place it says, and from no other office here. The writer has to be named as an envoy in the heading, or be the one envoy of that name whose notes the volumes print that year. The table of names was read from the notes themselves.
    - **Three date lines whose editors correct the year's last figure,** *January 4, 1861 [2.]*, are read as they mean. One is Lord Lyons's note on Prince Albert's death.
- **A letter from Central America gets its own mission's roll (found here).** Each of the 93 rolls there is one mission's, by its title, and they were matched by date alone. Of 869 letters given one, 389 had rolls beside their own that can't hold them, and **86 had only such rolls, marked *Likely*.** Those 86 have none now, and the page says so. For 85 of them, their own is one of twelve rolls that the Catalog calls *No Title*, and the last falls in the three weeks between two rolls.
    - **One roll of the set is closed by a correction of its own.** *69, Part 2* holds one despatch of December 8, 1900, and its papers, by its title. It stands between two untitled rolls, so nothing beside it says where it ends, and it was offered to every later letter from Nicaragua, Costa Rica and El Salvador: 79 in 1.1.1. It ends on its day now, so 15 letters that had no other roll have none, which is true.
- **An enclosure's roll is that of its own day (found here).** The app looked every enclosure up by the last date printed under its number, and most print no number, or one that an appendix uses again. So a letter from the consulate in London of January 1863 (*1863*, Part 1, document 60) was offered all 66 rolls filed under London, 1790 to 1906, since the last enclosure there prints no year, and one from Honolulu of July 1880 had the roll of 1876 to 1879. Of 1,107 enclosures with a roll, **24 in 21 documents change:** 19 get their own, 4 that had none get one, and one has none now, since its roll begins the next day by its title. An enclosure that prints no full date is read as before.
- **Rolls whose title misprints a year (issue 2359).** The issue is about Greece's roll of 1876, titled 1878. Its neighbors prove its year, and I asked the same of all 4,890 rolls that have one on each side.
    - **46 have the year in which they follow on from the roll beside them within a month.** Great Britain's notes of 1880 were titled *1860*, and stood on the lists of 554 letters of the 1860s and 1870s. A year that only fits is left alone: 13 of my first 29 were right as they stood.
    - **30 whose title runs backwards are read by the rolls beside them.** The Catalog takes a 6 for an 8, so Venezuela's *June 18, 1882-Dec. 15, 1863* is of 1862. Nine had no dates in order, and 21 had one borrowed from a neighbor. 421 letters lose one they shouldn't have had. 13 rolls still run backwards, where nothing proves a year.
    - All 76 were read beside their neighbors. `L187-films.md` lists them. With *69, Part 2*, 77 of the 6,654 rolls move.
- **A roll says which days it covers, where its title misprints a year (answer 957).** 165 rolls, under 1,003 letters, 832 of which have no other roll: *The NARA Catalog’s title for this roll misprints a year. The roll covers February 26 to August 19, 1876.* No roll whose days run backwards can have it: the generator marks none, the app refuses one, and tests hold both.
- **Files that only a footnote cites name their country (issue 2362).** `DEF 19-8 US-CHILE` read by its subject alone. 110 endings more have a name, each read against the footnote, and against the words that the citing volume's own list of sources has for the file. Seven are settled by hand (*ARA* is the Bureau of Inter-American Affairs, not Arabia), and two are refused, a misprint and two files run together. Of the 1,517 such files that footnotes cite with a country, 253 had no name and 133 have none now.
- **53 numbers of the decimal file by the name that the Department's own manual gives them first** (answer 953), and West Germany's `62A` with them. The generator took the shortest name, so Palestine's files read *Israel* in 1,252 documents, Thailand's *Siam*, and Libya's *Barca*. Every number that a document or a footnote cites was compared with the manual of its own years. The tables change 79 names: the 53, 62A's in two manuals, and 24 that are the same places in years when nothing cites them.
- **A file under 400 names the country whose export trade it is** (answer 934), with the exporter's own controls where its number has one (answer 957): `400.119` is *United States — Export controls*. 38 documents.
    - **L188's *Flows* and its ranking read these files the same way,** and that's where the two rows met: L188 asks each manual that a file's years reach, and `400.119` is in volumes from 1950 to 1963, which two manuals cover. L188 settled the one source file that clashed, and a test of this row's holds the result. With both rows, 2,868 of the 3,643 decimal files in the ranking of 1948 to 1960 have a name, where 2,855 had, and none lost its own.
- **The Leahy Papers (issue 2390).** The link to the Department of State's records shows only for a series that neither of the app's two tables places. It stood over 1,788 documents that are placed.
- **The key (issue 2391).** On iPhone and iPad the page asked for a key that was saved, until it had read its index. The key is read first now, and the Catalog's part of the page shows a spinner with no words until the key is known and the Catalog has answered. Three of its kind were mended with it: Look Up in NARA's flash of its warning, on all three devices; the Mac's *No matching record found* before it had looked; and *The app couldn't reach the NARA Catalog* on the way back from a page pushed over this one.
- **The National Archives' own names in every search (found here).** Its published specification of version 2 of the Catalog's API has `limit` and `recordGroupNumber`. The app sent `rows` and `description.recordGroupNumber`, which aren't in it, and version 2 ignores a name it doesn't know. So *Keywords in RG 59* and *Keywords in RG 84*, and the page's own search for about 3,700 documents, looked in every record group. **That's by the specification, not seen live.** The three harvest tools here that page with `limit` got what they asked for. The harvest client's three smaller calls send the same names, and no harvest has run with them.
- ***General keyword search* lists up to five records** (answer 934), as its two neighbors do, and asks version 2 as they do.
- **The export for developers (issue 2430)** asks the same rule as the two views before it reports a roll missing: SourceNoteKit's `NumericalFileCitation.isNumericalFile(year:fileIdentifier:)`. **329 of its 263,644 records move** against a control of the unchanged generator: 327 of 1910 report no gap any more, and two of *FRUS*, 1907, Part 1, which cite a case and are dated 1904 and 1905, have its roll. Nobody had made the export again since L105, so the control says what other rows had moved, and the README has both.

- **Shown first** (decision 183), on 1.1.1's own code over every letter, and in its own app:

| What | Before | After |
|---|---|---|
| Lord Lyons to Mr. Seward, October 17, 1861 (*1861*, 100) | no roll | the notes from Britain for that day, *Possible* |
| General Read from Athens, August 3, 1876 (*1876*, 174) | no roll | his own roll |
| Mr. Riotte from San José, Costa Rica, September 1862 | four rolls, three of them other missions' | his own |
| Mr. Baker from Managua, 1896 and 1897 | the roll of the legation in Guatemala, *Likely* | none, and the page says so |
| Britain's notes of 1861 to 1879 | a roll that starts in 1880 beside the right one | the right one |
| Mr. Morse's from the consulate in London, January 1863, among a letter's enclosures (*1863*, Part 1, 60) | 66 rolls, 1790 to 1906 | one, January to June 1863 |
| The Leahy Papers | the Department's link over Record Group 218's card | no link |
| `867N.01`, `762A.00` | *Israel*, *Saar Basin* | *Palestine*, *Federal Republic of Germany* |

- **Checked, while developing,** on 2026-12-28 and 29. The runs from 18:14 UTC on December 29 are over L188's head, at `678462d9b` and `f13eca132`, which have the same app; the last is at `847e98ca7`, which mends one view.
    - **The letters and the enclosures,** all 40,120 and 9,176, were looked up by 1.1.1's code and by this row's, and compared one by one. After L188's merge each gives what it gave before.
    - **The three data files** are what their generators write, byte for byte, and each generator, unchanged, wrote 1.1.1's own file so.
    - `swift test`: 6,908 tests in 803 suites. Twelve of them, in four suites, read files that my copy of the code had left out. With the files there, those suites pass.
    - 662 unit suites on an iPhone 17 under iOS 27.0: 5,698 tests, 5,685 passed, 11 skipped (search by meaning's) and two failed, both by timing. One is this row's and is mended. The other is L191's `CollectionRowFocusTests`, which passed in four runs after that.
    - The build from empty, with no warning but the two known ones.
    - Nine UI tests that open these screens on the iPhone, and twelve on a 13-inch iPad under iPadOS 27.2, L188's walk through *Flows* among them. All twelve passed, and eight of the nine. The ninth, L188's, lost a tap by timing, and passed when it ran again.
    - The app beside 1.1.1's, on an iPhone 17, the iPad and the Mac: five documents in Source Explorer, Look Up in NARA, Browse's *Classes*, and the whole ranking; and on the iPhone at the largest text size. **That last look found a fault of this row's own:** the line under a roll's title had cut the title to "Aug. 24-…". It's whole now at every size (`847e98ca7`), as a second look over three documents showed at two of the largest, and a test holds it. That test fails on the view as it was, from the second accessibility size up.
    - **With three of 1.1.1's behaviors put back,** five of this row's tests fail. The page asks for a key before it knows of one (two tests), says that the app couldn't reach the National Archives' catalog when the reader comes back from another page (one), and offers the Department's link beside the place where a series is held (two).
- **The landing set,** 20:21 to 20:54 UTC on December 29, at `847e98ca7` (tree `7184544fd`) over `0ecaaebf8`, all passing: `swift test`, 6,908 tests in 803 suites; the unit target on the shared iPhone 17 (iOS 27.0), 10,903 tests in 1,380 suites, 17 of them skipped; the Mac build, with the two known warnings; the kit's build; and hygiene, 8 of 8. No proof was rewritten.
- **Not run:** a physical device, and iOS 26. **Nothing asked the National Archives anything,** since that takes the owner's own key. The device pass below has the check.
- **To know:** an envoy who names no legation is known by a table of 59 names from 27 countries, read from the volumes' own notes at index version 81. A volume that *FRUS* adds before 1906 would need its envoys added.
- **For the TestFlight notes:** *Source Explorer finds the right roll of microfilm for more letters from before 1906, and lists fewer wrong ones. Try a letter from the British legation, or one from Central America.*
- **For the owner's device pass:** open *1861*, document 100, and *1876*, document 174: a roll each. Open *1897*, document 404: none, and the page says so. Then, with your own key saved, choose **Look Up in NARA** on any words and search for *Leahy* three times. *Keywords in RG 59* and *Keywords in RG 84* should each list five records or fewer, and the first one's page in the Catalog should name that record group. *General keyword search* should list two to five, from any.
- **Pictures it makes stale:** none. Every picture of these screens was looked at.
- **Offered, and not taken:**
    - 1,146 of the Secretary's own notes to a legation, in 22 volumes, are offered as an instruction as well as a note, both *Possible*, though both manuals say a note. About half a day (Plan-changes 28).
    - With no key saved, a document from a presidential library that the app's own list knows says *NARA Catalog API Key Required* for a moment, before the list answers it with no key.
    - **The twelve untitled rolls of Central America stand in order,** so each has its place: 51 to 53 for Guatemala from October 1904, 61 to 68 for Nicaragua, Costa Rica and El Salvador from 1896 to 1900, and 70 up to July 1902. A letter could be sent to its group, *one of eight rolls that the Catalog hasn't titled*. It would take a new sentence, and help 88 letters.
    - Fourteen memoranda whose headings name a legation have no roll, and the Hanseatic cities' two letters have none.
    - Thirteen towns share a name with another that had a consulate, such as London, England, and London, Canada. Four letters and three enclosures are offered both.
- **Merged** as #2451, `e7ec4aee`, a squash onto `c8f97eed` (#2450) at 21:16:52 UTC on 2026-12-29, by the orchestrator, from its head `8185b38e`, whose tree, `4bf0d6590`, it keeps; auto-merge was off, and it closed #2358, #2359, #2362, #2390, #2391 and #2430. A passed on that head. GitHub had no machine for B, and dropped it at 21:13:30 UTC with no step run, so it merged on the Mac's landing set at `847e98ca` (answer 648) and its 209 text scans on that head. Recorded by L198, at its head.
- **Two of the orchestrator's merged after it,** both by the owner's answer 1040. #2452, `87c03903`, at 23:20:47 UTC on 2026-12-29: both user manuals say at their top that they're the next version's, and link to 1.1.1's own. It's documents alone, and A and B passed. #2453, `7a9af69b`, at 23:38:51 UTC: the website's links to the manuals open 1.1.1's own. It's documents and the script that writes the website's pages, `Scripts/build_website_pages.py`. A passed, GitHub had no machine for B, and B has passed since on `v2`, at that commit. Recorded by L198, at its head.

**L188. Analytics and word clouds** (#2354, #2369, #2382, #2383, #2394, #2400, #2401, #2406, #2431). Medium; shared code.
- **#2401 is heard first,** by the owner on an iPhone. If VoiceOver says the comma, the years become dates on every such chart.
- **#2431:** *Your Library* says that it couldn't read the source notes, in the words People has for the same thing, and tries again.
- **#2382 and #2383** follow what L170 and L176 did for *Document Type* and for Corpus Analytics' axis.
- **Asks the owner:** idea 1, whether *Flows* draws the central files' classes (`FRUSExplorer/Analytics/ArchivalFlowsView.swift:693`); what *Distinctive* does when a cloud of people is compared (#2369); and #2406's sentence, if it's words.
- **Shows:** each control and axis on an iPhone SE, an iPhone 17 and a narrow iPad window.

**L188's record, 2026-12-29.** Built on `claude/l188-analytics-and-word-clouds` from L191's tested head, `d6ba31851`, in its own session, with L206's tested head, `aed8b1e81`, merged at 13:16 UTC. Issues 2354, 2369, 2382, 2383, 2394, 2400, 2401, 2406 and 2431, and the owner's answers 947, 956, 969 to 975 and 985. Shared code. No index version, no stored property and no iCloud change, and no bundled file changes.

**Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| *Flows* and the State Department's central files (947) | A sentence said that they were left out | A third entry of **References** draws them: the whole series' pairs, or one file's references, both ways |
| A drag over the 1950s' bar, by decade (2354) | 1946–1963 | 1950–1959 |
| *Compare with…*, from a cloud of people (2369) | Two clouds of every word | Two clouds of people, and the page says so |
| The same, under *Distinctive* (956) | Two clouds by frequency | Two by *Distinctive*, or both by frequency with the reason |
| Four controls on an iPhone (2382) | "Ti…", "Raw co…", "Provenance Typ…" | Whole, or a menu |
| Three charts' axes on an iPhone (2383) | "1…", "…." and "Through 1…" | Whole, or left out |
| *Network*'s last line (2394) | At the window's edge | At the page's margin |
| *Flows*' choice on the Mac (2394) | In a gap of about 150 points | Beside *Focus*, and *Outgoing* and *Incoming* as wide as their names |
| The analytics' menus on the Mac (found on the way) | Two arrows on 11 buttons, and five menus that opened to one item, with the choices a level below it | One arrow, and the choices at once |
| A message in a chart's place on the Mac, such as *No Dated Mentions* (L206's find) | At the window's left | In the middle |
| A central file's page in Browse, on an iPad (found on the way) | "52 volumes cite this class," and nothing says which: the tabs stand where the bar would draw the title | The page begins with its name, and so does a type of source's |
| *Your Library*'s saved table of collections (2400) | Twelve rows and no total | "These are the 12 collections your source notes name most, of 1,721." |
| A saved search's cloud under *Distinctive* (2406) | "the first 1,000", over a smaller count | "the 981 documents among the first 1,000" |
| *Your Library* when it can't be read (2431) | *No Source Notes Yet*, and it never reads again | It says so, and reads again |
| VoiceOver on a chart of years (2401): *Berlin*, by year | "1,940 to 1,960, varies between 6 and 1,323, 7 Volumes" | "1940s, 4,055 documents," then "1950s, 2,663 documents" |
| The same, *Berlin* and *Cuba* compared | "1,940 to 1,960, varies between 18.5 and 0.7, 2 series" | "Berlin, 1950s, 5.6 percent of documents," on to the end of its line, and then Cuba's |
| The timeline over a search's results, 1948 to 1962 | "1,948 to 1,950, 300 to 337, 2 values" | "1950s, 1,163 documents" |
| *Berlin*, 1958 to 1962 | "1,958 to 1,958.5, varies between 10 and 235, 5 Volumes" | "1958, 235 documents" |
| Person Analytics, Kissinger and Nixon | "1,960 to 1,980, varies between 1 and 2,004, 2 series" | "Kissinger, Henry A., 1970s, 11,172 documents" |
| The two together | "1,960 to 1,980, starts at 18, varies between 1,580 and 6, ends at 6, 13 values" | "1970s, 6,291 documents" |

- **What *Flows* draws, counted:** 28,092 references over 15,079 pairs of files, in 370 of 553 volumes, and 39,832 more that stay inside one file. There are 5,785 files to choose from, 519 of them with twenty references or more.
- **How many have a name,** with L187's table: 4,473 of the 5,785, and 427 of the 519. The ranking's rule alone names 3,923 and 317. Of the 1,312 with none, about 1,180 are on subjects the app doesn't name: conferences, embassies and consulates, claims, extradition, and the protection of citizens. The rest are in no manual or only some, or were given to another country in 1950 (26). **Classes 2, 3 and 4 go by country until 1949, and the app's table doesn't say so:** 545 files with 9,206 documents have a country in their number and no name (part 3 of the page). A country that was renamed counts as one where either manual lists the other's name for it: that names three files, 792.00, 892.00 and 856D.00, which L187's better names would have left bare.
- **Their pages in Browse:** 5,149 files have a page under one filing period, 453 under two and 30 under three. 153 have none, since every volume that cites them crosses two periods, and their card has no button.
- **A finding for the owner** (`L188-findings.md`, 1): a file on two countries, with a subject after them, is called by the first alone. 675 files, 28,295 documents. It's row L209's, with the classes above (the owner's answer 971).
- **Checked, while developing,** on 2026-12-29. `swift test` at `0e3a0cb0e`, and the kit hasn't changed since: 6,873 tests in 40 runs, all passed. At `613ba04c3`: 510 unit suites on an iPhone 17 under iOS 27.0, 4,628 tests, 4,617 passed, 11 skipped (search by meaning's), none failed; the build and the Mac app, with no warning but the two known ones; and this row's two UI suites, 4 of 4 on the iPhone and 4 of 4 on a 13-inch iPad under iPadOS 27.2. The parts of nine older UI suites that cross these screens, at `850c3b2fb`: 15 of 15 on the iPhone and 14 of 14 on the iPad, none skipped (`BrowseNestedSectionTests`, `TabShellBannerClearanceTests`, `UIObstructionTests`, `AnalyticsCompareFromTableTests`, `AnalyticsRotationTests`, `CrossReferenceRankingChartTests`, `WorkingCorpusCloudUITests`, `AuxWindowCloseTests` and `BrowseRootSelectionTests`). VoiceOver's stops were read in the running app on every page that has them, on the iPhone and on the Mac, and each stop's frame was drawn over its bars or compared with the axis under it.
- **Not looked at:** the iPad's page that begins with its name. The UI test reads the name there, and the row is the one a scope's page has.
- **The landing set,** 17:12 to 17:46 UTC on 2026-12-29, at `0ecaaebf8` (tree `49f6fc51f`) over `aed8b1e81`: `swift test` 6,873 in 802 suites; unit 10,883 in 1,379 suites, 10,866 passed and 17 skipped; the Mac build; hygiene, eight of eight.
- **Not run:** a device, and VoiceOver by ear.
- **For testers:** "Archival Analytics ▸ Flows: set **References** to **Between central files** to see where the editors' footnotes lead from one State Department file to another. And a comparison of two word clouds keeps the kind of word you're looking at."
- **For the owner's device pass:** on an iPhone, Archival Analytics ▸ **Flows** ▸ **References** ▸ **Between central files**. Choose *793.94*, tap *893.00*, and then **Show Volumes in Browse**.
- **The Mac's menus, and which of them 1.1.1 has.** The orchestrator saw two arrows on *References*: its label's, and the one that the Mac adds to a menu.
  - **Two arrows in 1.1.1, on 11 menus:** *Administration*, *Era*, *Show* and *Count by*, over Archival Analytics' ranking; *Link strength* and *Central Files*, over its network; the scope that Archival Analytics, Corpus Analytics and Series Maps share (*Whole corpus*, *All indexed volumes*); Corpus Analytics' *By Year*; the *Scope* bar of Person Analytics and Cross-Reference Analytics; and About the Series' *Scope* and *Categories*.
  - **One item and the choices a level below it, in 1.1.1, on five:** *Era*, *Show*, *Count by*, *Link strength* and *Central Files*.
  - ***References* is this row's.** It was two segments in 1.1.1, so it had neither fault until it became a menu here.
  - All are mended. Four menus elsewhere have one fault or the other, and they're row L196's (`L188-findings.md`, 9).
- **Messages on the Mac.** L206 saw three in Person Analytics at the window's left: *No Dated Mentions*, *No Shared Documents* and its own *No Shares for These Years*. The Mac makes such a message only as wide as its words, and a page set from the left puts it there. Five more had it, on pages this row changes: *Flows*' *No References to Show*, *Your Library*'s two, Cross-Reference Analytics' *No Data*, and Corpus Analytics' message for a chart by month or by day with nothing in the years chosen. Two of the eight are new since 1.1.1, L206's and *Your Library Didn’t Load*.
- **Two pages in Browse name themselves on an iPad.** *Flows*' card opens a central file's page, past the row that names it. Row L101 made the rule: a page whose caption doesn't name it begins with its name there (`VolumeListSpec.namesItselfInPage`). It gave that to a scope's page, and L103 to an annotation layer's. Archives' two, for a class and for a type of source, say "this class" and "this type of source," and had been missed, in 1.1.1 too. It's one argument for each, in two files this row changes anyway, and no new words. No picture in the manuals shows either page.
- **Pictures it makes stale:** eleven of the Mac's, each by one small arrow on a menu's button, and no reason for a sitting by itself: `analytics`, `analytics-table`, `archival-analytics`, `crossref-analytics`, `crossref-analytics-ranking`, `person-analytics-network`, `person-analytics-trends`, `semantic-map`, `series-chronology`, `series-cross-references` and `series-production`. **None of the App Store's pictures shows it:** the Mac's third is made from `semantic-map` and is cut above the menus. Four frames that aren't uploaded do, 13 to 16. The ledger has all of this. No other picture: none shows *Flows*, a comparison of clouds, a control on a narrow screen or an axis that changed, and the ranking's axis on a full iPad is as the manual's picture has it.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** `v2` at `47f60dcc`, with all nine rows before this one, merged in as `734de99f` from `aed8b1e8`, the last commit that both sides held. Nothing but documents came in, so the app is the one that the landing set tested.
- **Merged** as #2450, `c8f97eed`, a squash onto `47f60dcc` (#2449) at 18:33:49 UTC on 2026-12-29, by the orchestrator, from its head `ed92a58e`, whose tree, `a78257c74`, it keeps; auto-merge was off, and it closed #2354, #2369, #2382, #2383, #2394, #2400, #2401, #2406 and #2431. A passed on that head. GitHub had no machine for B, and dropped it at 18:31:22 UTC with no step run, so it merged on the Mac's landing set at `0ecaaebf` (answer 648). Recorded by L187, at its head.

**L189. Series Maps, and the names historians use** (#2380, #2392, #2393; answer 760). Medium to large; shared code.
- **Pictures first,** for #2380: what folds away at the largest sizes, and how much of the screen the map keeps.
- **The names** (answer 760): the series' graph of cross-references names a document as historians do, where it has such a name. Ten are in `tools/series-maps/maps_graph.py` (`HUBS`, `:45`). One table in the kit serves the app and the website's pictures, and a test checks each name against its document's heading. The export gives the name and the volume both. Every other label stays as decision 370 has it.
- **Asks the owner:** the design; the full list of names; and idea 4, whether the map moves in on a range of dates or on a term. A range of 304 documents mostly falls in a patch 8 points wide on an iPhone.
- **Its pictures may owe the website and the store new ones** (T5).

**L189's record, 2026-12-28.** Built on `claude/l189-series-maps` from `v2` at `c43039b7`, in its own session and in the worktree `l189-series-maps-fb53ef`. Issues 2380, 2392 and 2393, the owner's answers 760, 955, 958, 959, 967 and 968, and this plan's idea 4. Shared code, in `FRUSCoreKit/Semantic/`: `SeriesDocumentNames.swift` (new), `SeriesGraph.swift`, `SeriesMapsExport.swift`, `SemanticMapLabels.swift` and `SemanticMapFraming.swift`. No index version, no stored property, no iCloud change and no bundled file.

**Shown first** (decision 183). Each map's share of the page under the bar on an iPhone 17, read from the app's own frames, in 1.1.1 / now:

| Text size | *Meaning* | *Timeline* | *Cross-References* |
|---|---|---|---|
| Standard | 39% / 39% | 54% / 54% | 53% / 53% |
| XL | 26% / 54% | 44% / 44% | 40% / 40% |
| XXL | 14% / 50% | 37% / 37% | 36% / 48% |
| AX1, the first accessibility size | 38% / 80% | 28% / 78% | 32% / 78% |
| AX3 | 24% / 76% | 19% / 72% | 20% / 73% |
| AX5, the largest | 26% / 75% | 22% / 72% | 23% / 73% |
| Standard, held sideways | 0% / 80% | 15% / 78% | 21% / 78% |

- **Issue 2380 was wider than it says.** Held sideways, *Meaning* had no map at all at the standard size. And it began at ordinary text sizes: on an iPhone SE *Meaning* had 17% of the page at the standard one, 5% at XL and 2% at XXL, and has 51%, 43% and 84%. With a range of dates chosen it had 8% there at the standard size, and a slice 7%, all of it behind its card.
- **Issue 2392 holds.** The screen drew a slice's years, and a saved picture gave the first and the last alone, in words.
- **Issue 2393 holds.** The *Axis* card covered the slice's lower third, the names of its two volumes, and what its strip holds.
- **Idea 4: a range of dates lies close together on the map more often than not,** with a few documents far away. October 16 to 28, 1962: 304 documents reach over 82% of the map's height, and 204 of them lie within 3% of its width, six points on an iPhone 17. Moving in on them showed almost nothing, since each document was two pixels wide at every zoom. 831 of the 1,560 months from 1861 to 1990 gather so, and 514 of the 553 volumes. So do Lincoln's term to Taft's, Reagan's and George H. W. Bush's. Wilson's to Carter's don't.
- **Region names ran into one another on *Meaning*'s map** from AX1 up. They were kept apart by the distance between their centers, 72 points, whatever their size.

**What it does now:**

- **Each map keeps a third of the page** (`SeriesMapsRoom`; answer 967). The introduction gives way first, to a line, and then what stands under the map, to a line that says what the map covers and what colors it. Each opens in a sheet. Both ask one question: does the map keep a third with the two of them as they'd be drawn? A scope's own line, a slice's way back and the menu of a reader's own sets each count, since each takes a row.
- **The graph names 564 documents as historians do** (answers 760, 955, 958 and 959): 254 texts, and 310 papers by their number. The graph's labels, its cards, VoiceOver, the exported table (a column, *Known as*) and the pictures that `tools/series-maps` draws for the website and slides (`maps_names.py`) read the one table. A label gives the name, its year and how many documents cite it. The volume and the id are on the card, in the table and in what VoiceOver says. Those pictures stand: their ten names were the table's already.
- **A name is whole where there's room for it,** up to three quarters of the graph's width, and cut only where there isn't (`SeriesGraph.LabelLayout.Candidate.narrower`). An iPhone SE names six of the ten, where it named one.
- **Region names are measured** at the reader's text size, so none touches another and none runs off the map (`SemanticMapLabelLayout.labels(…measure:)`).
- **A slice on an iPhone has nothing over it.** *Back to the map* stands under it. Where its strip has no room for its label, the line under the map says what it holds, as it has since L179.
- **A saved slice has its years** (`SemanticMapSliceYears`), by the screen's rule at the picture's own scale.
- **A button moves in on a scope's documents** (`SemanticMapFraming.gathering`, `SemanticMapZoomButton`; answer 968): *Zoom In on 204 of 304*, over the map's corner, where two thirds of them lie within a quarter of the map. It comes with a range, a term, a volume and a subseries. The page holds those last two as the same kind of scope as a subject's volumes and a reader's own list, so those have it by the same rule: 514 of the 553 volumes, 62 of the 107 subseries and 128 of the 438 subjects.
- **The points grow as the map comes closer,** by the square root of the zoom and eight times at most, on *Meaning* and *Cross-References*, on the screen and in a saved picture (968).
- **The bar's picker** on an iPhone, and in an iPad's narrow window, is a menu with a label of its own, so *Meaning* stays on one line. A line limit on the picker does nothing, as L170 had measured.

**Checked:**

- **Before and after, in one build that switches between them:** an iPhone SE at seven text sizes, an iPhone 17 at seven upright and five sideways, and an iPad Pro 13-inch at five, in its narrowest window and full. 717 pictures, each looked at: 549 for the choice of a design, 106 of the final one, and 62 after its last two mends. The Mac's window was walked hidden, before and after.
- **Each name against its document** in the corpus at `e971439bc`: the volume holds the document, and its heading begins as the table says, its printed number aside. By script on December 28, and by `SeriesDocumentNamesCorpusTests` on an iPhone 17 on December 29. That suite was seen to refuse first: with two names moved to the documents before theirs (`frus1941v01` d371 and `frus1911` d312), it failed on those two and on no other. Nine documents are printed with no heading, and each is held to the *[Untitled]* that the Office's file has there. Each of the 254 texts was read for the name or for what it is.
  - **What that suite can't see:** a name that comes to stand on a document headed alike. If every document of a volume moved by one place, it would refuse 545 of the 564 names one way and 535 the other, in 253 and 250 of the 258 volumes (by script). In all, 38 names stand beside a document with the same heading, such as two despatches from Mr. Maynard to Mr. Evarts, or two papers with no heading.
- **The UI tests,** on the app as it lands: `SeriesMapsViewsTests` on an iPhone 17 and an iPhone SE under iOS 27.0, six of its seven cases on each, and on an iPad Pro 13-inch under 27.2, five. The rest are another device's, and skip. With them, `UIObstructionTests`' case that the iPad isn't given the phone's page. `ResearchRailMapsTests` and `SemanticMapReaderSetScopeTests` passed on the iPhone 17 and the iPad at `c09e463f5`. The app changed once after that (`2d2b2aa88`), in where a folded line sets its words for VoiceOver, which neither suite reads.
- **The landing set,** at `2f24efd24` (tree `78f394e32`) over `d6ba31851`, 11:49 to 12:17 UTC on December 29, all passing: `swift test`, 6,845 tests in 799 suites; the unit target on the shared iPhone 17 (iOS 27.0), 10,819 tests in 1,369 suites, 17 of them skipped; the Mac build; the kit's build; and hygiene, 8 of 8. None of the 17 is this row's: they need the search model, the volumes' vectors or a folder to draw in. The Mac build had nothing to compile, since the set that was stopped at 10:42 (below) had built the same app code. No proof was rewritten.
- **Not run:** a device, and VoiceOver by ear.

**What the pictures and the tests found in this row's own work,** all mended before it landed. The session's entry has how.

- The rule for the page asked about each part alone, and left *Timeline* 28% and *Cross-References* 32% at AX1. It didn't count a chosen scope's line, a slice's way back or a reader's own sets, either. With a set, an iPhone 17 folds at XXXL and an iPhone SE at XL, and each map keeps 38% of the page or more.
- "Declaration by United…, 1942" was cut on an iPhone 17 with room beside it, and at AX5 an iPad cut "Five-Power Tre…, 1922". A name's widest was in points at the standard size, and it's a share of the graph now.
- The sheet cut names in the key: "Between regio…" on an iPhone held sideways at XXXL, and *Central Foreign Policy File* from AX4 up. All twelve that *Provenance* colors by are whole now, at AX1 and AX5, upright and sideways.
- The map's proof counted a figure's region names by the old rule (`c09e463f5`). The app leaves out a name that would touch a larger region's: a figure has 11 for a president's term and for a scope of volumes, where it was 12, and 5 for the range of dates, where it was 6.
- *Meaning*'s folded introduction reached up behind the bar for VoiceOver (`2d2b2aa88`). 1.1.1 has that at its largest text sizes.
- **The test of the names against the volumes had never run** (`ca27e1bd8`; L206 found it). The project didn't name its file, so Xcode never compiled it, and my draft had named it as run. The first landing set was stopped for it, at 10:42 UTC.

**Taken beside the row,** on the orchestrator's word:

- **`Scripts/check_repo_hygiene.py` has an eighth check** (`2f24efd24`): each Swift file that Xcode should compile is in the project. It reads the source folders from `project.yml`, fails at the commit where the names' test file was missing (`d7b27ccb2`), and finds no other.
- **The editing surface's counts match its files again** (`dff7cc3e2`). L186's eight new blocks weren't counted, nor L191's six, and four files' own heads were behind. No test reads any of it. `l189/docs/ec_log.py` counts every file each time it's run.
- **A DEBUG build's readouts no longer draw the maps' page again at each step of a move** (`04bf5ba15`). Six seconds after a touch on *Zoom In*, an iPhone 17's simulator had come a third of the way. They're a view of their own now (`StatsOverlay`). A release build has none of them.

**Found, and left.** Both are so in 1.1.1 too.

- **On an iPhone at the largest text size, the graph draws none of its ten names.** Held upright it can't at any zoom: the line under a name, "Cited by 161 documents", is never cut, and at that size it takes 421 points where an iPhone 17 has 394. Held sideways, a name's two lines take more than half of the map's 170 points, and the ten documents lie close together in its middle. At AX3 an iPhone 17 names three upright and three sideways, and at AX1 three and six, where 1.1.1 named none at any of these. VoiceOver and the exported table have all ten. A label of the name alone would fit there. L202 has it.
- **On an iPad and a Mac the *Axis* card covers the near volume's name at a slice's foot.** The card gives both names itself, and issue 2393 is about an iPhone.

**For what comes next:**

- **For testers:** "Series Maps has room at large text sizes and on an iPhone held sideways, *Cross-References* gives well-known documents their names, such as *Atlantic Charter, 1941*, and *Meaning* can move in on the dates or the volume you choose."
- **For the owner's device pass:** an iPhone held sideways on each of the three maps, at your own text size: touch each line, and pan the map. Then *Dates*, October 16 to 28, 1962, on *Meaning*: touch *Zoom In on 204 of 304*, touch one of the documents, and touch *Fit the Map*.
- **Pictures it makes stale:** `series-cross-references`, in `ipad/` and `macos/`, whose ten labels are all names now. Both manuals' alt text says that they're "labeled by their volume", so it changes with the frame. Marked in `Docs/screenshots/README.md`. No store frame, tour crop or other capture shows the series' graph, a slice, a scope on *Meaning*, or a map at a large text size, and the website's tour has no screen of the graph.
- **Owed:** the two captures, with T5's; and the web edition's note, after the merge.
- **At the head (2026-12-29):** L191's pushed head, `ced09cfa` (#2447), merged in as `aefa406c`, with no conflict. It brings documents alone, so the app, the kit and the tests are the landing set's. Both sides change two of those documents, `.claude/rules/ui-tests.md` and the UI suites' runbook, in different places. Hygiene passes on the result, 8 of 8.
- **Merged** as #2448, `07faa582`, a squash onto `fd285817` (#2447) at 17:50:58 UTC on 2026-12-29, by the orchestrator, from its head `b57a8766`, whose tree, `f172225ed`, it keeps; auto-merge was off, and it closed #2380, #2392 and #2393. A passed on that head. GitHub had no machine for B on its first push, `7fceb50e`, and dropped it after 23 minutes, so it merged on the Mac's landing set at `2f24efd2` (answer 648). Only this plan changed between its two pushes (answer 986). Recorded by L206, at its head.

**L190. The two cross-reference graphs** (#2384, #2427, #2436, #2437, #2438, #2439). Medium, then large.
- **The names first** (#2384 and #2439): `volumeName(of:)` gives most of them already. For the 57 volumes that the catalog doesn't list, both graphs take the short form that the kit reads out of a file's name.
- **Then Volume Connections** (#2436 to #2438), which is one file, `FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift`. The web edition tried its mends in the app's own code: over 601 graphs, circles that no longer hide one another; and on a few, the two lines side by side and the colors of a document's graph. A key goes with the colors.
- **Then a design for three hops** (#2427), drawn from real documents. NSC 68 (`frus1950v01` d85) has about 3,200 pairs of circles that overlap. The choices to draw are groups, or a cap on what's shown with a line that says what was left out.
- **Asks the owner** to choose from pictures, and to see Volume Connections' new colors and key. If neither design is wanted, #2427 stays open and the row lands with the rest.

**L190's record, 2026-12-30.** Built on `claude/l190-the-two-graphs` from `v2` at `e7ec4aeee`, in L189's session and worktree, with L192's head (which holds L198, L197, L205 and L211) merged in on December 30: `c89fe0b9f` as `2f448d709`, and `3839bfa4f` as `99de2f133`. Issues 2384, 2427, 2436, 2437, 2438 and 2439, and the owner's answers 1005, 1006, 1007, 1014 and 1020. Shared code: `FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift` (new), `CrossReferenceGraphDisplay.swift` and `CrossReferenceStore.swift`; `Analytics/GraphNodeLabels.swift`; and `Citation/CitationFormatter.swift`. No index version, no stored property, no iCloud change and no bundled file.

**Shown first** (decision 183), over a full index at version 81:

- **Volume Connections hid volumes (2436).** Of the 97 volumes linked to *FRUS*, 1907, pt. II, 39 lay wholly under others in the Mac's window, 89 on an iPhone as the sheet opens, and 71 with it pulled up. A tap reached the top one alone. 198 of the 601 volume graphs hid one on an iPhone, and 13 on the Mac. A circle lay under the center's name in 61 of them on an iPhone 17 as the sheet opens, and in 263 on an iPhone SE.
- **Its colors said nothing (2437, 2438).** Blue, green and purple had no key, blue and purple are one color in Dark Mode to a reader who can't see green, and two volumes that cite each other shared one line.
- **57 volumes went by their files' names (2439),** in the graphs of 49 volumes. Fifty are of 1977 and later, six are microfiche supplements, and one is a first edition whose second the catalog lists. None of the 1,260 references to them names a document, so none becomes a circle in a document's graph.
- **A document's graph at three hops was a pile (2427, 2384).** NSC 68 had 1,285 circles on a 13-inch iPad. All but 3 touched another, and 9 had a name. Its timeline's *Undated* column was full of archives, and a group called "542 docs · Feb 1952" held documents of November 1950 to December 1953.
- **Its timeline hid circles too, which no issue said.** Over the timelines of 96 real graphs, a circle stood behind the center's name 63 times on an iPhone 17, 77 in the Mac's window and 78 on an iPad. With an iPhone SE's sheet at half height, 146 ran past the top and 78 stood on the axis. A group that a reader opened was a pile: 178 of 213 on an iPhone had circles lying on one another, and 206 of 268 on the Mac.
- **And its center was loose, which no issue said.** Above 30 direct references the graph drew folders, one for each volume, and past one hop it drew the same documents again among the farther ones, with no line to the center: 33 of NSC 68's 39. Only 14 of its 1,285 circles led back to it. That was so for 215 documents, the ones with the most references.

**What it does now:**

- **Every volume can be seen and chosen** (1005). Circles that would lie on one another move apart as the layout's last step, and clear of the center's name. Where a sheet can't hold them at 18 points they're drawn smaller, down to 9, until it's pulled up: 23 of the 601 graphs on an iPhone 17 as it opens, 200 on an iPhone SE, and none on the Mac.
- **Blue cites the volume at the center, orange is cited by it, and half of each is both,** with a line for each way, side by side, and a key under the graph.
- **A volume that the catalog doesn't list has a name** (1006): "FRUS, 1981–1988, vol. XII", read from its id, and its card says that you can't download it here. The first edition of 1977–1980, volume IX, counts with the second.
- **VoiceOver says how often each volume cites the one at the center, and is cited by it** (1007).
- **A document's graph is whole where each circle has 60 points a side, and in groups where it hasn't** (1014): the farther documents by volume first, then the direct references, then by their volumes' years. A line over it says how many documents and pages it holds. A tap or a click opens a group in place, and *Close Groups* closes them all, which nothing did.
- **The list, VoiceOver and the two saves have every document,** whatever's in groups. The rule of 30 is gone. A document chosen in the list opens the group that holds it.
- **On the timeline a group holds documents of one kind,** those that cite the center, those it cites, or farther ones, in that kind's color, and it's named for the years or months it spans. An archive goes with its document.
- **Every circle on the timeline can be seen, at its own date.** One that would stand on another, or behind the center's name, moves up or down to the nearest free place. Where a date is full, the timeline is laid out larger and shown whole, and the documents of an opened group are drawn smaller where even that isn't enough. Over the timelines of 96 real graphs on nine canvases, none has two dated circles touching as it opens, one behind the center's name, or one past the top or on the axis. A group that's opened stays open, and changes no other. Of 275 groups opened on an iPhone 17, 259 are drawn with nothing touching. The other 16 have more documents within a few days than the largest timeline is high, as the conferences of 1943 and 1945 do.
- **Past one hop a graph is placed by the lines that lead back to the center.** Over 173 drawings of real graphs that are drawn whole, no two circles touch, where 1,062 pairs did, and 82 names in 100 fit, where 72 did. NSC 68 at three hops on a 13-inch iPad is 137 circles, none touching another, and 85 of its 121 documents and groups have a name.
- **At one hop,** ten or more references on one side no longer run off an iPhone's canvas at both ends, and a graph in groups gives its groups their names: the Atlantic Charter's stood in a column with room for two names of ten.
- **A touch or a click takes the circle you see,** in both graphs.
- **VoiceOver says how far each document is.** It said "3 hops" of every farther one at three hops: 194 of NSC 68's 902 are two away.
- **The short key says what gray is,** *Further hops* (1020), on a second row where an iPhone's graph has archives too. It names the archives of a graph whose only ones are central files, which neither key did. It and the line over the graph stop growing at the first accessibility size, by the owner's rule for bars (671).
- **Volumes go by their names in a document's graph too:** its cards, its list, the strip of documents visited, and Browse ▸ *Semantic Clusters*.

**Checked:**

- **The code that ships, over the full index's own graphs,** in a small program that compiles the kit's files and both view models: all 601 volume graphs at eight sizes of canvas, and 95 documents' graphs, with NSC 68's, Kennedy's letter's of October 27, 1962 (1961–1963, vol. XI, Doc. 95) and the Atlantic Charter's, on an iPhone's, an iPad's and the Mac's canvases. No volume is hidden on any, and every circle stands clear but on an iPhone SE at the largest text size as the sheet opens: 42 of the 601 graphs have some touching there, and none once it's pulled up.
- **The new tests were seen to fail.** 98 rules were broken one at a time in a copy, and the suites run over each. The first time through, twelve breaks failed nothing. One of them changes nothing that a reader could see, and for the other eleven a test was sharpened or added, and seen to fail.
- **Both graphs in the app, over the full index:** 106 pictures from an iPhone 17, an iPhone SE and a 13-inch iPad, in simulators, and 24 of the Mac app, in a hidden copy. They're at text sizes from the default to the largest, with the sheet at half height and pulled up, on the iPad with the list and without it, and in light and dark. The walks tapped and clicked groups, volumes, *Close Groups* and *Explore connections*. What they found is in the session's entry, and all of it is mended.
- **While developing:** the 431 suites that call, name or search what this row changes, on an iPhone 17 under iOS 27.0. The first run failed 2 of 4,336 tests, both for something in the test. The last passed 4,334 of 4,346 and skipped 12. Two UI tests passed: `SeriesMapsViewsTests/testTheViewsBesideTheMap` on an iPhone 17, which opens a document's graph over the maps, and `AuxWindowCloseTests/testCrossReferenceGraphDoneReturnsToTheDocument` on an iPad Pro 13-inch under iOS 27.2.
- **The landing set,** at `84b02ac21` (tree `ab4cb8edc`) over `3839bfa4f`, 21:03 to 21:39 UTC on December 30, all passing: `swift test`, 7,022 tests in 814 suites; the unit target on the shared iPhone 17 (iOS 27.0), 11,188 tests in 1,416 suites, 17 of them skipped; the Mac build, with the two known warnings; the kit's build; and hygiene, 8 of 8. No proof was rewritten.
- **Not run:** CI before the pull request, a device, and VoiceOver by ear.

**Found, and left:**

- **On the timeline, opening a group could narrow the range to its dates.** Kennedy's letter of October 27, 1962, has a group of 93 documents of a few weeks. Opened in place on an axis of 35 years, they make one column from the top of an iPad to its foot. The strip under the graph spreads them out when the reader narrows it by hand. That would be another design than the one approved, so it's left.
- On an iPhone, VoiceOver can't reach the card of a document chosen on the graph, with its *Recenter* and *View Document*: the graph's list stands in for the card too. In *List* it can. It was so before.
- References to the first editions of two volumes that the catalog lists in both, `frus1951-54Iran` (2) and `frus1969-76ve15p2` (23), aren't among the unbroken links between volumes, so no volume graph draws them.
- **In *Undated*, circles can still touch where the column holds about 40.** They do in 2 of the 96 timelines on an iPhone 17 and in the Mac's window, where they did in 29 and in 25, and in none on an iPad. The column's rule is as it was (#2081). It holds fewer, since an archive goes with its document's group: 42 at most, where NSC 68's held 351.

**L192's head, merged:** six files conflicted, one of them code, and that was two lines of the graph window's version history. The graphs now take their volumes from `catalogueEntries` and `citableEntries` (L205), so a volume published since the app was made has its name in both, and what they say when they can't be read is L198's sentence.

**For what comes next:**

- **For testers:** "The cross-reference graphs can be read at any size. A document with hundreds of references two or three hops out is drawn in groups, by volume, by years or by date, and a tap opens one. Volume Connections shows every volume, blue if it cites the one at the center and orange if it's cited by it."
- **For the owner's device pass:** NSC 68 (*FRUS*, 1950, vol. I, Doc. 85), *Graph*, three hops, in *Network*: tap a group, zoom in, tap *Close Groups*. Then *Timeline*. Then *Cross-Volume Connections* on *FRUS*, 1907, pt. II, on an iPhone: tap a few volumes with the sheet at half height, and pull it up.
- **Pictures it makes stale:** `cross-reference-graph`, `graph-save-corpus` and `graph-save-visit`, in `ipad/` and `macos/`. The first is the store's frame 06 on both, and the tour's step 12 is cut from the iPad's. Neither manual pictures Volume Connections. They're listed in `Docs/screenshots/README.md`, under *Stale since L190*.
- **Owed:** those captures, which are the owner's to decide with T5's, and the web edition's note, after the merge.
- **At the head (2026-12-30):** `v2` at `5f1579d21` (#2459, the note to the Office, over #2458, the release's record, and #2457, L192) merged in as `9690ebda1`, from L192's tested head, `3839bfa4f`, the last commit that both sides hold. Seven documents conflicted, all records: this branch had `v2`'s older copies, so `v2`'s were taken whole. What came in is documents and the website's page script, so the app, the kit and the tests are the landing set's.
- **Merged** as #2460, `7aba185c`, a squash onto `5f1579d2` (#2459) at 22:41:37 UTC on 2026-12-30, by the orchestrator, from its head `a12ac077`, whose tree, `d895aaa98`, it keeps; auto-merge was off, and it closed #2384, #2427 and #2436 to #2439. A and B passed on that head. Its landing set ran at `84b02ac2`. Recorded by L208, at its head.

**L206. A person's share is of the documents that could have named them** (answers 954, 960 and 961; idea 3). Small; shared code.
- *% of documents* in Person Analytics divided by every dated document of the year, though the app can only count a name where the volume's editors tagged people. For the years before 1952 few did. Now it divides by the dated documents in volumes whose editors tagged people, and a year or a decade with fewer than 15 of those has no share.
- **It mends a fault it found** (the orchestrator's choice): after the index numbered its people afresh, the page drew someone else's documents under the name the reader chose. 1.0, 1.1 and 1.1.1 have it, and #747 mended Search alone.
- Built by L183's session, on a branch of its own.

**L206's record, 2026-12-29.** Built on `claude/l206-a-persons-share` from L182's tested head, `873e9ec48`, by L183's session in L183's worktree, with L191's tested head, `d6ba31851`, merged before the app was first built, and L189's, `2f24efd24`, before the landing set. It's idea 3 of L183's brief: what *% of documents* is a share of, in Person Analytics. Shared code, both apps' screens, both manuals. No index version, bundled file, stored property or iCloud schema changes.

- **What a share is of (the owner's answer 954).** It was every dated document of the year. The app can only count a name where the volume's editors tagged people, as they did in 288 of the 553 volumes, so for the years before 1952 most of those documents could name no one. Now it's the dated documents in volumes whose editors tagged people. Stalin's for 1943 was 175 of 8,202, 2.1%, and is 175 of 622, 28.1%. From 1955 on nothing moves that a reader could see. A decade's share is its own documents over its own, and in a scope both sides are the scope's.
- **A year or a decade with fewer than 15 such documents has no share (answer 960).** The line breaks there, *Raw count* still shows the year, and a saved table keeps its row with both counts and an empty *Plotted value*. Over the whole series that's eleven years before 1931, and the 1920s. Counted: 50 of 51,154 shares by year, of 41 people, and 19 of 22,364 by decade, of as many. Eleven people are left with none by year, and five with none by decade. In a scope of one small volume it leaves out more. Volume XVI of 1981–1988, which the owner's page named, has 88 dated documents over eight years, and only 1981 has 15: by year, 71 of its 117 people have no share, and by decade everyone has one. Robert Lansing's line, which would have been highest in 1920 on 3 of 7 documents, runs from 1914 to 1919.
- **Someone who is named only in such years** has *No Shares for These Years* where the chart would be. The app would otherwise have said *No Dated Mentions*, which isn't so. Eleven people are, each in one document of 1929 or 1930.
- **What the app says (answer 961).** The line under a chart of shares, the help on the control, a saved table's column and three of its notes, the sentence under a saved picture on how high a line stands, and two passages in both manuals. Corpus Analytics' help on the same control changed with it: both spoke of a corpus that doesn't "masquerade as a rising" person or term.
    - **In a scope of later years,** a saved file's sentence on a year left out stands beside the one on what a share is of, since "such volumes" are named there. The words are the approved ones.
    - A picture's two paragraphs come to 137 words, where they were 129.
- **A chart that turned into someone else's (the orchestrator's choice, at 07:40 UTC on 2026-12-29).** This row's walks found it in today's app, and 1.0, 1.1 and 1.1.1 all have it. The index gives everyone another number whenever its people change, and Person Analytics read again by the numbers it had: a chart of Stalin became one of Grigory Sokolnikov's three documents, under Stalin's name. Taking away one volume of 1932 changes 15,132 of the 18,029 numbers. #747 mended it for Search in August, and had this screen only read again, which is what drew the wrong person. Now everyone on it is found again first, by Search's own rule: the people compared, with their saved table, their picture and the documents two of them share, and *Network*'s center and each step *Back* returns to. Someone whom no volume names any more leaves, without a word. It's a commit of its own, `28e6d11f1`, that can come out alone.
    - **When a reader can meet it:** with someone chosen in Person Analytics while a volume comes, goes or is updated, or while two people are merged or separated in People. Updating from 1.1 to 1.1.1 moves no one's number. The code that gives the numbers and the bundled list of people are the same in both, and 1.1.1's orchestrator measured that all it reads is the same in the kept indexes of both (versions 78 and 81).
    - **This version would have shown it more.** L183 changed how people are grouped, so every device numbers them again once, just after a launch.
    - Nothing saved holds an old number, and choosing the person again puts the chart right.
    - **1.1.1 was released with it, on the owner's word** (answer 927, "Yes, release it", at 14:17:58 UTC on 2026-12-29). The other way was to mend it first, in a build 1868 that Apple would have reviewed again on every platform.
- **Two counts became one.** The store answered every dated document by year, and apart from it the years that volumes with tags have. Now one query answers those volumes' documents by year, and its years are the years where a line of counts stands at zero. The two old functions are gone, not left beside it.
- **Shown first** (decision 183): the old behaviour put back into the branch's kit, where 21 expectations of 7 tests fail, and today's app beside this one's on the iPhone 17, the SE, the iPad and the Mac. For the chart that turned into someone else's: the old way put back, where all eight new tests fail, in 30 expectations; and the same steps on the iPhone 17 over the whole library, Stalin chosen and then a volume's download ending while his chart is open. Both apps numbered their 63,228 entries again about 11 seconds later. Today's then drew Sokolnikov's three documents under Stalin's name, and this one Stalin's.
- **The control:** *Raw count* doesn't change for anyone. The counts and lines of all 16,671 people with a dated mention, by year and by decade, come out byte for byte the same from the base's kit and this one's, over the whole series and in four scopes: the 1961–63 subseries, three volumes of the wartime conferences, Volume XVI of 1981–1988, and Volume I of 1941, which tags no one.
- **Timed** on the full index, in an optimized build on the Mac, the old and the new in turn: over the whole series a chart of one person takes 57 ms, the median of 15, where it took 97, and one of five people 150 to 154, where it took 197 to 205. In the 1961–63 subseries it's 25 and 32 ms, where it was 26 to 27 and 34, and in one volume 16 to 17, as it was. One query does the work of two.
- **Checked:** the kit's suites that this reaches (203 tests in 25 suites), the source scans, and 303 unit suites on an iPhone 17 (3,069 tests, 11 of them skipped). Person Analytics' UI tests, four on the iPhone 17 and five on an iPad Pro 13-inch. By eye, today's app beside this one over the whole library: on the iPhone 17 at the usual and the largest text, on the SE and the iPad, and on the Mac with its windows off the display. The help on *Raw count* and *% of documents* wasn't seen on the Mac, since a tooltip needs a pointer. The saved tables and pictures of three people. What VoiceOver reads on the chart is in `L206-found.md`.
    - Two of these failed first, for what this row's own pictures had left on the simulators. The iPad opened the app on a window of theirs, and with the app taken off first the test passes. And the unit tests' host found their library, and was indexing it behind the tests when `LaunchReindexWakeTests` asked that nothing hold Auto-Lock off, as that pass does. Run alone on a fresh install, three seconds after the launch, it meets the same pass over an empty library. In the landing set, where that pass has long ended, it passes.
- **The landing set,** from 12:40 to 13:14 UTC on December 29, at `aed8b1e81` (tree `837b0f52e`) over L189's `2f24efd24`: hygiene 8 of 8; the Mac build; the kit's build; `swift test`, 6,851 tests in 799 suites; and the unit target on the shared iPhone 17 under iOS 27.0, 10,837 tests in 1,370 suites, of which 10,820 passed and 17 were skipped. No warning but the two known ones, and no proof was written again.
- **Not run:** a physical device, and iOS 26.
- **For the TestFlight notes:** *In Person Analytics, a person's share of documents now counts only the volumes whose editors tagged people, so people from before 1952 no longer seem to be barely mentioned.* And: *A person's chart or network there no longer turns into someone else's when a volume is added or removed, or two people are merged.*
- **For the owner's device pass:** in Person Analytics, add *Stalin, Joseph* and *Lansing, Robert*, choose *% of documents*, and read the line under the chart. Then choose *Raw count*. On the Mac, with Stalin in the chart, merge two people in People whose names come before his: the chart stays his.
- **Pictures it makes stale:** none. The Mac manual's picture of Person Analytics shows *Raw count*, and no other shows a person's share.
- **Put right on the way:** the table in EditableContent's README counts files 07, 08 and 09 again. It was three, six and five blocks short of them, since L186 and L191. And 05's own header is counted again with it, at 603 blocks, where it said 578.
- **Offered, and placed elsewhere** (`L206-found.md`)**:** what VoiceOver reads on that chart, *1,940 to 1,960, varies between 0.406 and 0.003, Stalin, Joseph, Stalin, Joseph, 12 values*, which L188 has with #2401; and the heading that stays put, which leaves the charts no room on an iPhone SE at the largest text, which L202 has.
    - A volume that comes or goes still puts *Network* back to whoever it opened on, as #1433 chose when the numbers it had explored could be someone else's. That reason is gone, and L202 has it.
    - A saved table's column *Person id* is that number, which is another person's after the next change. L194 has it, as a question for the owner.
    - On the Mac, a message in a chart's place stands at the left of the window: *No Dated Mentions*, *No Shared Documents*, and this row's own. An iPhone and an iPad center it. L188 has it, since it opens the same view for #2401.
- **Offered, and not taken:** the headers of EditableContent's files 06 to 09 say 411, 714, 889 and 476 blocks, and the files hold 413, 717, 900 and 481.
- **Found while merging L189's head, and told at 10:41 UTC:** Xcode didn't compile L189's new test file, `SeriesDocumentNamesTests.swift`, so its check of the 564 names against the volumes had never run. The names were right, all 564 of them. L189's landing set was stopped, and its next head has the file in the project, holds the nine documents printed without a heading to the Office's own word for that, and gives the hygiene script a check that every Swift file is in the project.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** L189's pushed head, `7fceb50e` (#2448), merged in as `8dd2aec2`. Nothing but documents came in, so the app, the kit and the tests are the landing set's. GitHub checked the finished rows side by side (the owner's answer 986), so this pull request was opened over L189's, to go in after it.
- **Merged** as #2449, `47f60dcc`, a squash onto `07faa582` (#2448) at 18:01:16 UTC on 2026-12-29, by the orchestrator, from its head `6f87c6c4`, whose tree, `ec596f5cc`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub had no machine for B on its first push, `e2ee47d1`, and dropped it at 17:03:34 UTC, so it merged on the Mac's landing set at `aed8b1e8` (answer 648). Only this plan changed between its two pushes (answer 986). Recorded by L188, at its head.

**L208. *Flows* connects collections and central files** (answer 969). Medium; shared code.
- L188 draws references between collections, and between central files, and none that cross. 9,053 do, over 3,100 pairs, by index version 81.
- **It counts first.** From 1950 on, many notes name the Central Files and a file's number both. A reference to one of those is drawn between collections today, as a reference to the Central Files whole, and the number is lost.
- `provenance-flow-index.json` doesn't hold the references that cross, so its generator runs again. No National Archives quota, and no index version.
- **It also mends where an Archives Visit sends a reader for papers that a note names without a library** (answers 1066 and 1070). A visit lists them at the National Archives in College Park, though Source Explorer says where they are, in the editors' own words. 1,203 documents: the Roosevelt, Hopkins, Truman, Hull, Clifford, Forrestal, Stimson and Elsey Papers. Papers at a place that has no page in a visit stand under *Confirm before you travel*. 1.1.1 has it too.
- **Asks the owner:** what it counts, from both counts; the choice's name; the page, on each device; and its words.

**L208's record, 2026-12-30.** Built on `claude/l208-flows-collections-and-files` from L198's pushed head (`503fb15c6`), in L188's session and worktree, with L190's head, which holds L197, L205, L211 and L192, merged in twice on December 30: `dc0dba3fb` as `0a5abf74f`, and its tested head, `84b02ac21`, as `76dad62cd`. No issue: the owner's answers 969, 1003, 1004, 1011 to 1013, 1066, 1070 and 1071. Shared code, all under `FRUSCoreKit/`: `Analytics/Archival/ArchivalFlowsData.swift`, `ArchivalNetworkData.swift` and `ArchivalCollectionsData.swift`; `Analytics/Export/ArchivalAnalyticsExport.swift`; `SourceExplorer/ProvenanceFlowIndex.swift`, `CollectionAuthority.swift` and `NamedFileSeriesRouting.swift`; and `TripPacket/ResearchFacility.swift`. The flow index's generator, too. One bundled file, `provenance-flow-index.json`. No index version, no stored property, no iCloud change and no National Archives quota.

**Shown first** (decision 183):

- **What runs between a collection and a central file was in no diagram,** and the ⓘ said so. From 740.00119, 418 references run to the Truman Papers and 365 run back.
- **In a wide window a diagram's ribbons were a knot at the edge of an empty block.** The focus's block took all the width but 48 points, and each ribbon reached in 60 from both ends, so it bent back on itself. On an iPhone 17, by the fonts' own measure, 4,053 of the 6,618 names between collections were cut to one line, 61%.
- **An Archives Visit sent a reader to College Park for papers that are held elsewhere.** A note such as "Roosevelt Papers" gives no library, and eight such sets of papers, 1,203 documents', were listed at the National Archives there.
- **Two holders went by a keyword.** Archival Analytics said "Nixon" for the Nixon Library's 82 collections, and "Naval Historical" for the Naval Historical Center's 9. A search for "Nixon Library" found none of the 31 in the Network's list and none of the 17 in *Flows*'.

**What it does now:**

- ***References* ▸ *Between collections and central files*** draws them: 16,307 references over 6,714 pairs, from 322 of the 553 volumes. Until a focus is chosen, the page lists the fifteen pairs with the most. A collection leads to files, and a file to collections, both ways.
- **A document counts under its file where its source note gives a number** (1003). From 1950 on, most notes that give one name the Department's Central Files too. *Between collections* counts such a document under the Central Files, so 7,558 of the 16,307 are in both diagrams, and the page and the ⓘ say so.
- **One list to choose from** (1012): 723 collections and 2,105 files, the ones with the most references first, with one search over both. A lot is found however its number is typed: `54D270`, `54 D 270` and "Lot 54–D270" each find *Lot 54–D270*.
- **The diagram is laid out from its words** (1004), on every layer and device. The focus's block is as wide as its words, up to a third of the page. Each ribbon leaves it from its own place and is as thick where it's steep as where it's flat. A name takes up to three lines.
- **An Archives Visit lists papers at the library that holds them** (1066 and 1070), since it asks Source Explorer's table. The Roosevelt and Hopkins Papers are at the Roosevelt Library, and the Truman, Clifford and Elsey Papers at the Truman Library. The Hull Papers (the Library of Congress), the Forrestal Papers (Princeton) and the Stimson Papers (Yale) are under *Confirm before you travel*, since none of those places has a page in a visit. A saved visit's priorities and notes stay where they are.
- **Source Explorer places four of them for the first time,** the Truman, Clifford, Elsey and Forrestal Papers, 195 documents'. It still says that the citation doesn't state the repository, which is so. Under that it has *Where This Series Is Held*, with the editors' own sentence and a link to the library's page on those papers, where it had a link to the National Archives' page on the State Department's records.
- **Archival Analytics names both holders in full** (1071), in *Flows*' blocks and lists, the Network and its list, Your Library, the ranking where two collections share a name, *Top collections* in About the Series, and their saved tables. A collection's page and Browse have since 1.1.1. A search finds a collection by either form.
- **The data.** `provenance-flow-index.json` has a list of its own for the new layer, `crossing`, with its own collections and files. The rest is the file that shipped, byte for byte but for its day: 704,022 → 908,358 bytes.

**Checked:**

- **The index,** by two programs. The generator, run at the shipped file's day, gave the shipped file byte for byte once the new list is taken away. The new list is pair for pair the one a port in Python had measured for the owner's page, and that port's own file is the generator's, byte for byte.
- **While developing:** all of `swift test`, 7,051 tests in 817 suites, of which two failed. One was the export proof, which that suite rewrites and this row commits. The other had a wrong value in the test. Then the whole unit target at `62ac8c609`, on an iPhone 17 under iOS 27.0: 11,214 tests in 1,418 suites, 11,197 passed, none failed, 17 skipped. And the UI tests, the four of `ArchivalFlowsFilesTests`, on an iPhone 17 under iOS 27.0 and an iPad Pro 13-inch under iOS 27.2. One failed the first time on the iPad, for a fault of the test's own, and passed on both once that was mended.
- **The pages in the app:** 294 pictures on an iPhone and 202 on an iPad, in simulators, in windows from an iPhone SE's to a full iPad's, at the usual text size, the largest ordinary one and the largest of all. The visit, Source Explorer and the holders' names are there before and after. What they found is in the session's entry, and all of it is mended. And the Mac app in a hidden copy, walked twice with nothing on the display: a wide window and a narrow one, in light and dark, with every layer, the one list, a file and a collection both ways, a card, and the Network's list, where "Nixon Library" finds its 31 collections.
- **The landing set,** at `b0afe3847` (tree `e8d3f1825`) over `84b02ac21`, 23:14 to 23:52 UTC on December 30, all passing: `swift test`, 7,051 tests in 817 suites; the unit target on the shared iPhone 17 (iOS 27.0), 11,214 tests in 1,418 suites, 17 of them skipped; the Mac build, with the two known warnings; the kit's build; and hygiene, 8 of 8. No proof was rewritten.
- **Not run:** CI before the pull request, a device, iOS 26, and VoiceOver by ear.

**Found, and left:**

- **"Traman Papers" is a slip in the Office's files,** not a misprint: page 309 of the first Potsdam volume and pages 528 and 654 of the second print "Truman Papers" (documents 250, 710a-151 and 755). It's on the plan's list for the note to the Office. The app's list of collections still has it as one of its own (L204).
- **Four more slips of the same kind,** in notes in which the app reads no library: "Elsenhower Library" in `frus1952-54v13p1`, documents 202, 636 and 785, where pages 419, 1150 and 1381 print "Eisenhower Library"; and "Kennedy Libary" in `frus1961-63v24`, document 35, where page 94 prints "Kennedy Library". They could join the first on that list. A fifth, "Truman Libary" (`frus1952-54v11p2`, document 1013), is the printed volume's own, on page 1653. All five pages were read on their scans.
- **The two older lists of collections are blank when a search finds nothing,** in the Network and in *Flows* between collections. The new list says that there are no results, as the list of files does. A few lines in each would mend it.
- **The two older lists of pairs could look like the new one,** with each end's color and who holds it. *Between collections* cuts its names at one line on an iPhone. Both are as they were, since the owner was shown only the new one's.

**For what comes next:**

- **For testers:** "*Flows*, in Archival Analytics, draws what runs between collections and the State Department's central files, and its diagrams have room for their ribbons and their names. An Archives Visit lists the Roosevelt and Truman Papers, and others like them, at their libraries." And one fix that isn't described: the two holders' full names.
- **For the owner's device pass:** *Archival Analytics* ▸ *Flows* ▸ **References** ▸ *Between collections and central files*. Choose **Focus**, search "laos", and choose 751J.00. Turn it to *Incoming*, and tap *National Security Files*. Then choose another focus from the same list, and turn an iPhone sideways with the diagram up. And *Network* ▸ **Focus**, with a search for "nixon library".
- **Pictures it makes stale:** none. No manual, ledger or website picture shows *Flows*, or a visit with these papers. The two of Archival Analytics (`ipad/` and `macos/archival-analytics`) are the 1948–1960 ranking, which names neither holder.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-30):** `v2` at `7aba185cd` (#2460, L190) merged in as `380024d8d`, from L190's tested head, `84b02ac21`, the last commit that both sides hold. There was no conflict. What came in is records and the website's page script, so the app, the kit and the tests are the landing set's.
- **Merged** as #2461, `9d7e0d3b`, a squash onto `7aba185c` (#2460) at 00:13:18 UTC on 2026-12-31, by the orchestrator, from its head `1c381057`, whose tree, `54ba9aec0`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub gave B no machine, so it merged on the Mac's landing set (answer 648). Recorded by L194, at its head.

**L209. What a central file on two countries, on a war, or on a claim is called** (answers 971 and 976). Medium; shared code.
- **Two countries.** `724.3415` is Bolivia, Paraguay and boundary questions, the Chaco dispute, and the app calls it "Bolivia". 675 files, with 28,295 documents, are like it. The subjects are the Department's own, from its manual of 1910 to 1949.
- **The two World Wars' files go by the war** (answer 976): *World War I — Termination of war*, *World War II in Europe*. The plain `740.0011` isn't a war's file: it has Locarno and the Four Power Pact as well.
- **Claims, extradition, and the protection of citizens** have a country in their number too, and show no name at all: 545 files, with 9,206 documents.
- **Archival Analytics' ranking shows the names** under its bars' numbers (answer 985), where the chart has had numbers alone.
- **Asks the owner:** how a claim's, an extradition's and a protection file's name reads, and the ⓘ's sentence on what the app names.
- **Shows:** every other file's name as it was, by a dump before and after.

**L209's record, 2027-01-01.** Built on `claude/l209-central-files-names` from L194's head (`05b696a43`), in L187's session and worktree. It took L195's head in twice, `8f3b35119` and then the tested one, `35e7b2193`, with L196's, L193's, L210's and L199's in it. The owner's answers 970, 971, 976, 985, 1051, 1053 to 1057 and 1082. Shared code: nine files of `FRUSCoreKit`, one of them new (`Analytics/DecimalFileNames.swift`). No index version, no stored property and no iCloud change. One bundled file is made again, `decimal-class-labels.json`.

**Shown first:**

- **The reader took a number's second country only where nothing follows it.** `724.3415`, the Chaco dispute's, read "Bolivia". The brief had this of class 7. It was so of trade between two countries too, 745 files with 9,521 documents, and the owner took those in (1055).
- **Two of the brief's examples were read against the manual, and it says otherwise.** `411.12` is the file of the claims of the United States and Mexico against each other, by the manual's rule for a treaty, and not a claim of Mexico's. `211.65` is an extradition treaty.
- **The manual of 1950 was revised in 1955,** and renumbered trade. The app reads the first edition for all ten years. A name read from it alone would have been wrong for 1955 to 1959, so a subject in trade is given only where both editions have it.

**What it does now:**

- **2,168 of the 9,158 decimal files that *FRUS* cites read differently, with 51,563 documents, and none loses its name.** A file on two countries has both, with its subject. Protection, claims and extradition say what each country is there. The World Wars' files go by the war.
- **The ranking of central files shows the names,** over the bars on an iPhone and under the numbers elsewhere, in the picture saved from it and in its table. At the five largest text sizes it's a list, a file to a row.
- **A picture of that ranking says in one line where its names come from** (answer 1082). It would have taken 75 words, as 1.1.1's does where it counts unprinted pointers. The saved tables name the Department's filing manuals, where they named the decimal schedule alone.
- **A search in *Flows* finds a file by the name *FRUS* prints for it,** and by either of its countries.
- **On the Mac, *Classes* gives each filing period its own count and name** (L187's find 17, in 1.1.1 too).
- **A page of a volume's front matter goes by its numeral** in a document's graph (from L190).
- **Four small mends from L208:** two lists say when a search finds nothing; a block in *Flows* says who holds it once; and at the largest text sizes the Network's slider and *Your Library*'s keys are whole.

**Checked:**

- **The table:** the base's own code gives the file it ships, byte for byte. The new one is the rule's in all 24 comparisons, and the subject-numeric table over it comes out as it ships.
- **The suites, while developing:** the source scans (212 tests), the kit's (4,800), both generators' (59 and 92), 170 of the app's tests on a Mac, and 281 suites on an iPhone 17 under iOS 27.0 (2,510 tests). Two tests failed, and the app was right both times. One expected a file to be found by the name that *FRUS* prints, where the manual's own name has the same words; it's mended. The other is an iPad's, run on a Mac by mistake.
- **Mistakes put in, one at a time:** 22, each caught, 16 in the kit, three in the app on a Mac and three on an iPhone. With a 23rd, five of 20 taps on the chart opened the wrong file, and without it none did.
- ***Flows* as a reader comes to it:** its UI suite's four tests passed.
- **The pictures:** 206, all looked at: an iPhone 17, an iPad Pro 13-inch under 27.2 and a hidden Mac copy, and windows of an iPhone SE's size, in the light and in the dark, up to the largest text size. Nothing of the Mac copy was on a display.
- **The landing set,** on `f44cf092f` over `35e7b2193`, all passing (00:39 to 01:19 UTC on 2027-01-01): `swift test`, 7,220 tests in 843 suites; the unit target on an iPhone 17 under iOS 27.0, 11,557 tests in 1,470 suites, 17 of them skipped; both apps, with no new warning; and the repository's eight checks.

**Found, and left** (`L209-findings.md`):

- **1955 to 1959 could have a table of its own,** from the revised manual. I haven't read its classes 7 to 9 for changes.
- **78 numbers have a slash that fell out in print,** and each makes a file of its own. The index could know them, and that's an index version.
- **Three countries' names have two spellings and a slash,** such as *Argentine Republic/ Argentina*. They're on about 2,400 documents' files now.
- **"and 1 other" can follow a subject,** though it's about the country: about 1,000 files.
- **About ten documents of the 1950s have a subject in trade that both editions print,** and that the typed table leaves out.
- **Counted by *Unprinted pointers*, a file that none of the era's documents comes from has no name:** 1,503 decimal files that the manuals do name, with 2,016 pointers. They're in *All Classes* and none is on the chart. It's so in 1.1.1.
- **Both manuals still say that a saved figure prints the table's whole method,** which most have not done since row Copy-5.
- **At the largest text sizes the Network's first controls can't be reached on an iPhone,** and *Your Library*'s second chart draws its counts over each other. Both were so before this row, which gave that chart its bars back. For L202.
- ***About the Series ▸ Archival Sourcing* may have its key cut at the largest text sizes,** as *Your Library* had. By the code; not seen.

**For what comes next:**

- **For testers** (approved, answer 1057): "Central files have fuller names. `724.3415` is *Bolivia and Paraguay — Boundary questions. Composition of differences*, where it was *Bolivia*. The app names the World Wars' files for the war. Claims, extradition, and the protection of citizens have names for the first time. The names are on the ranking's chart too."
- **For the owner's device pass:** the ranking of central files on the iPhone, a tap on a name, and the same page at the largest text size.
- **Pictures it makes stale:** one, `ipad/browse-archives.png`, for four of its ten names. No website picture and no App Store frame shows one.
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-01):** `v2` at `5b3e01ee9` (#2470), merged from L195's tested head, `35e7b2193`, which both sides hold. Two documents conflicted, the analysis guide and the captures' ledger, and both keep both sides. Then `v2` at `cbdaaeb13` (#2471), two documents. Outside the documents the tree is the tested one, `f44cf092f`.
- **Merged** as #2472, `63b3b0549`, a squash onto `cbdaaeb13` (#2471) at 02:26:47 UTC on 2027-01-01, by the orchestrator, from its head `2b8a42e04`, whose tree, `096d0d1bf`, it keeps; auto-merge was off, and it closed no issue. A passed on that head, and B on the push before it, `b14930675`, in an hour; only documents changed between the two. Its landing set ran at `f44cf092f`. Recorded by L207, at its head.
- **The analysis guide's third change merged after it,** as #2473, `b49bb881c`, a squash onto `63b3b0549` (#2472) at 03:13:11 UTC on 2027-01-01, by the orchestrator, on the owner's "Yes, merge", from its head `7d8bf161c`, whose tree, `81a261924`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub had no machine for B, and nothing that a test reads had changed. Two documents. Recorded by L207, at its head.

### Wave 3: collections

**L191. What a collection prints** (#2373, #2374, #2395, #2396, #2397, #2426). Medium to large; shared code.
- **One row, so that the exports' pins and the reader's page's are taken again once** (`CollectionRenderingTests`, `ReaderPageTests`).
- **#2397** needs a rule that both browsers keep: the mend that worked in Safari moved other text in Chrome.
- **Asks the owner:** idea 6, whether opening a shared collection drops a prompt this device doesn't have (`FRUSCoreKit/Collections/NativeCollectionFormat.swift:1036`), so that its export doesn't stop.
- **Shows:** the same collection printed from Safari's engine and Chrome's, as L134 did; and a Word file with no empty paragraph over a heading.

**L191's record, 2026-12-28.** Built on `claude/l191-what-a-collection-prints` from `v2` at `c43039b7`, in its own session. Issues 2373, 2374, 2395, 2396, 2397 and 2426, and the owner's answer 935. Shared code. No index version, no stored property and no iCloud change, and no file format changes.

**Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| A collection that prints summaries, with no prompt chosen (2373) | The sheet says nothing, and **Export** stops | The sheet says the export's own sentence before **Export** |
| The Mac's save panel, **Cancel** (2374) | *Export Complete* closes | It stays |
| A document's text in the preview (2395), characters a line at 263, 339, 393 and 480 points | 13, 24, 32 and 44 | 27, 38, 45 and 58; from 600 points up, as it was |
| *Christmas in the Diplomatic Record* as a Word file (2396) | 26 empty paragraphs over 52 headings | none |
| The same as a PDF, from the owner's own export | 26 headings stand 37 points under their address, and 25 stand 25 | a heading stands no lower for its note: in the row's test, 48 points became 36, as without one |
| Two collections printed from WebKit, 16 prints (2397) | 27 pages end on a heading, and 20 are blank | none |
| The same from Chrome, 4 prints | 1 page ends on a heading | none |
| *Show Parts* (2426): a click on a heading, a note, a list, the project's lines, the query log or the colophon | nothing | its row in Contents, or its switch under **Apparatus** |
| A section's prompt in a file from someone else (answer 935) | *Prompt not found*, and an export with a summary to write stops | the section follows the collection's prompt |

- **Issue 2397 was wider than its one heading.** L134 counted section headings, and found one. Read by the page's own marks, *Footnotes* ended a page too (page 12 of *R12 L112* and two of the 295), with an attachment's heading and a list's at other margins. L134 missed the first because the page draws it in capitals. A collection whose documents run on had 5 to 11 in every print.
- **And there were blank pages,** which nobody had reported: pages 154 and 237 of the 295 on US Letter with one-inch margins, and up to three in the other prints. WebKit drops a margin that crosses a page's foot and keeps a padding, and a document closed on both.
- **Why the rule that Chrome keeps does nothing in Safari.** WebKit reads `break-after: avoid`, and `@supports` says that it knows it. It doesn't keep it. It keeps `break-inside: avoid`, so a heading there asks for room below itself: a clear box after its words, with a negative margin that gives the height back. It stands under `@supports (font: -apple-system-body)`, a font that no other engine knows, so Chrome never reads it. That's how it differs from the mend L134 tried and left, which moved text in Chrome.
- **Printed again with the finished rules,** word for word as the source has them, at 11:16 to 11:18 UTC on December 28 (macOS 27.3; Chrome 159.0.8154.113), on US Letter and A4, and in WebKit at margins of 36, 54 and 72 points and macOS's own:

| | US Letter, pages | A4, pages | Page ends that moved |
|---|---|---|---|
| *R12 L112*, Chrome | 50, still 50 | 46, still 46 | none |
| *R12 L112*, WebKit | 53, 52, 51 and 53, now 52, 51, 51 and 53 | 49, 48, 46 and 49, now 48, 47, 45 and 49 | 1, 0, 4 and 12; 6, 0, 17 and 1 |
| *Christmas*, Chrome | 237, now 236 | 224, now 222 | 4; none |
| *Christmas*, WebKit | 245, 271, 295 and 312, now 242, 270, 294 and 310 | 233, 264, 285 and 298, now 233, 261, 284 and 297 | 12, 17, 12 and 9; 11, 14, 12 and 19 |

  Every print holds the text it held. In one, WebKit used to draw a table's line across two pages, with *LOANS* at the foot of one and at the top of the next, and draws it once now. One hit remains in the count and isn't a heading: "Notes", a word in a table (*R12 L112*, A4, 54 points, page 40), before and after.
- **And at every place on a page.** A heading of each kind was set at every tenth pixel of a page, in 12 arrangements, 1,212 places: WebKit left 166 at a page's foot and 72 pages blank, and Chrome 3 at a page's foot. Neither leaves any.
- **What the width does elsewhere** (the brief asked): an exported web page changes with the preview, on a phone and in a narrow window. A narrow iPad window and an iPhone gain what the Mac does. **The reader's page doesn't change,** on any device: it has one pair of margins, not two, and holds 40 to 54 characters a line between 374 and 480 points. So `ReaderPage` is untouched, and its pins stand.
- **The PDF had 2396's fault too,** and was mended with it, in a commit of its own (the orchestrator's yes, 11:28 UTC on December 28): the same call drew a line break of its own.
- **Nothing new runs past a phone's edge.** Both collections' pages were measured at nine widths from 320 to 640 points, every box of them. Lists stay inside at each, before and after. Wide tables ran past already, and run past by less.
- **Issue 2396's cause:** the call of a source note that the volume prints above its document's heading, where the file number stands. The export prints that note once, in the *Source:* line, so its call printed nothing, in a paragraph of its own. About 188,000 of the series' 314,616 documents, in 262 volumes, have the shape.
- **How likely answer 935 is to drop a prompt of the reader's own.** Not very. A new device whose prompts haven't come from iCloud yet drops them only when the reader opens a collection's *file* there before the first import has ended, or with iCloud off, where they'd never come. The collection itself comes by iCloud too, with every choice as it was. There's no flag that says the first import has ended, so I accept it, and the import's comment says so. A file that's opened again once they've arrived keeps them.
- **Pins, taken again once:** three of `CollectionRenderingPinTests`' seven, the web pages' (history 1.21), after the owner's answer. Each page grows by 1,417 bytes (53,008 to 54,425, 34,062 to 35,479, 33,727 to 35,144), and the source's own stylesheets grow by the same: 392 for the narrow window and 1,025 for print (29 for one rule where there were two, 224 for the margin a document closes on, 772 for WebKit's part). The Word files', BibTeX's and RIS's four hold, since no fixture document prints its source note above its heading. `ReaderPageTests`' and `ReaderAnnotationScriptTests`' stand, and so does every proof under `Docs/EditableContent/Proofs/`.
- **Checked, while developing,** on this row's code over the rows before it (`e8c7bd006`, which holds `873e9ec48`), except where another commit is named:
  - 3,594 tests in 375 suites on an iPhone 17 (iOS 27.0): every suite of the test files this row changed, every one that names a file it changed, the source scans, the kit's types that only Xcode compiles, the owner's blocks and the proofs. A clean build, with the two known warnings.
  - The kit's suites that this row's code reaches, on the Mac: 277 tests in 46 suites. With each of the kit's mends undone, in this row's first full build (`7c4ca4a0`, not on the branch), 15 of its tests fail, every new one that should among them, and the three pages' pins print the digests they had, so nothing else on a page moved.
  - With every mend undone, the app's and the kit's, on the iPhone 17: 25 of 261 tests fail. They are 21 of this row's new and changed tests, the three pages' pins, and the check that the app's print stylesheet has the page's rules. The rest of the row's are controls, or test code that didn't exist before.
  - `CollectionSettingsColumnTests` on an iPad Pro 13-inch (M5) under iOS 27.2: 9 of 9, in 187 s. On an iPad Air 11-inch (M4) under iOS 26.5, its two new tests: 2 of 2.
  - The suites on what these changes could reach. The export sheet's fit, a template's steps, the line of coverage, a section's pills and **Apparatus**' switches: 11 of 11 on the iPhone 17, and 8 of 8 on the iPad without the sheet's. The sheet's again on an iPhone SE: 3 of 3. A note's block at rest, under iOS 26.5: 5 of 5 on the same iPad Air, and on an iPhone Air.
  - The Mac's app of `v2` and of this row, each walked in a hidden copy by the same steps (`ef62eaa0`, this row's code before the rows before it were merged in).
  - Both apps' screens, side by side, on an iPhone SE, an iPhone 17 and the iPad, at sizes from the default to the largest.
- **The landing set,** at `d6ba31851` (tree `23165b863`) over `873e9ec48`, 04:33 to 05:08 UTC on December 29, all passing: `swift test`, 6,832 tests in 798 suites; the unit target on the shared iPhone 17 (iOS 27.0), 10,792 tests in 1,366 suites, 17 of them skipped; the Mac build, with the two known warnings; the kit's build; and hygiene, 7 of 7. No proof was rewritten.
- **Not run:** a device, VoiceOver by ear, a page printed by hand from Safari, and Microsoft Word, which isn't on this Mac.
- **Found, and left.** The first five are so in 1.1.1 too. L193 has the first three, the fourth if it has room, and the sixth if its own change to a collection's file makes that small. L192 has the fifth.
  - A wide table makes an exported web page scroll sideways on a phone: 8 of the 11 tables in *R12 L112* at 393 points, the widest by 302 points in 1.1.1, and by 254 now.
  - A line break in a signature prints as an empty line in Word.
  - At the largest text size, the export sheet's warning triangle touches the line under it. The sheet's two other warnings do the same.
  - Where a volume's notes print, a Word file and a PDF have a • alone over the document's heading. It's the source note's call.
  - On the Mac, a click beside a note's words in Contents selects its row, and the words are black on blue, at 3.84 to 1.
  - A colleague has the app's standard prompts, but never by their ids, so a section that names *General Summary* loses it with the rest. The file could carry a standard prompt's name.
- **For testers:** "Collections: the export sheet now asks for a summary prompt before you export, not after. A page printed from Safari no longer ends on a heading. And with **Show Parts** on (iPad and Mac), a tap or a click on a heading or a note opens it for editing, and on a list or the colophon opens its switch."
- **For the owner's device pass:** on an iPad, open a collection with a note and a colophon, turn on **Show Parts**, and tap each. The keyboard comes up over the note, with the cursor after its words; the colophon opens **Collection settings** at its switch. With VoiceOver on, each says what opened.
- **Pictures it makes stale:** none. `ipad/collections-editor` has a preview about 915 points wide, and `macos/collections` shows the title page and the contents list, which don't change. *Show Parts* is off in both, and no other picture shows a collection's preview.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-29):** L182's pushed head, `138e8c34` (#2446), merged in as `489d6c63`, from L182's tested head, the last commit that both sides hold. Nothing but documents came in, so the app, the kit and the tests are the landing set's. Both sides change two of those documents, `.claude/rules/ui-tests.md` and the UI suites' runbook, in different places.
- **Merged** as #2447, `fd285817`, a squash onto `3f522bdd` (#2446) at 17:47:50 UTC on 2026-12-29, by the orchestrator, from its head `714734b2`, whose tree, `359e74c24`, it keeps; auto-merge was off, and it closed #2373, #2374, #2395, #2396, #2397 and #2426. A passed on that head. GitHub had no machine for B on its first push, `ced09cfa`, and dropped it after 19 minutes, so it merged on the Mac's landing set at `d6ba3185` (answer 648). Only this plan changed between its two pushes (answer 986). Recorded by L189, at its head.

**L192. A collection's editor** (#2366, #2398, #2409; answer 771). Medium.
- **#2409:** sort, fingerprint and count when an entry changes, and not when a letter does. No mend has been tried, so it's timed first on R14's collection of 307 documents.
- ***Add Highlighted Passages…*** (answer 771) gains *Choose All* and a choice by color, on every platform (`FRUSExplorer/Collections/CollectionExcerpts.swift:219`). It offers only the colors the list holds.
- **Asks the owner:** its words; and whether *Choose All* skips a passage already in the collection.

**L192's record, 2026-12-30.** Built on `claude/l192-a-collections-editor` from L186's tested head (`7211696d1`), with L182's (`873e9ec48`), L191's (`e8c7bd006`) and L205's (`48f7f25b7`) merged in, in its own session. L205's holds L189, L206, L188, L187, L198, L197 and L211. L191's met it in seven of the app's files, where both rows had added lines in one place, and both rows' lines were kept. The other two met it in no code of the app's or the kit's. Issues 2366, 2398 and 2409, and the owner's answers 771, 962 and 963. No shared code, no index version, no stored property, no iCloud change, and no bundled file.

**Shown first** (decision 183):

| What | Before | After |
|---|---|---|
| On the Mac, a letter of the name, typed at a normal pace in a collection of 307 documents (2409) | on the screen after 240 to 271 ms, and 15 to 20 of each 20 to 24 later than the next key; the pane drawn twice | after 24 to 26 ms, and none late; the pane not drawn |
| The same with one of the two steps open | 490 to 580 ms | 26 to 29 ms |
| The same in a collection of 12 | 47 to 48 ms | 24 to 28 ms |
| The app's work for a letter, at 307 documents | 217 ms | 27 to 36 ms |
| How often a letter reads the 307 entries one by one | 18 times, 99 ms of the 217 | never |
| *Text Color*, first tap, with the picker's process held back 4 s (2366) | nothing in 14 s | the picker, after 6.5 s |
| A tap beside the words of *Sort by Date* (2398), *Suggested for…* and *Add Volumes By…*, at six points of each row | one of the six, on the words | all six |
| Every yellow passage in a collection (answer 771) | a tick for each | one tap |
| A passage the collection has already | nothing says so, and it goes in twice | *In collection*, and left out unless the reader chooses it |
| The sheet over 1,000 highlights, in the app's own processor time: opening it, and a tick | iPhone 17: 0.43 s, 64 ms; iPad Pro 13-inch: 1.26 s, 122 ms | 0.45 s, 54 ms; 0.82 s, 83 ms |
| On the Mac, a chosen note's words (L191's finding 10) | black on blue, 3.84 to 1 | on a text field's ground: 21 to 1 in light, 16.7 in dark |
| In the dark appearance on a Mac, a note's words that have no color or a fixed black; and each collection's Note in ⚙ *Collection* | 1.26 to 1; 1.41 | 16.7; 14.9 |
| On an iPhone and an iPad, in dark: the same words, and every word typed on a Mac | 1.2 to 1; in Research 1.5 | 17.0; 13.9 |
| On the Mac, *Link to Saved Search…* once the reader has typed in the settings | the settings close, and nothing comes | the list of saved searches |

- **Why a letter was slow.** The issue names three walks over the entries: the pane's sort, the preview's fingerprint and the two steps' counts. They were there. But mending them alone would have gained nothing, for a reason that nobody had seen. **While any `@Query` is on the screen, one `save()` tells everything that watches a stored model that every property of every model has changed.** The settings saved at each letter. So each letter drew every view on the screen that had read any model, and any reading that had been kept was let go. Measured on macOS 27.3 in a small program of its own, and then in the app, optimized as it ships, with letters posted as a typist's, 213 ms apart.
- **So the mend has two halves, and each is useless alone.** A reading of the entries is kept until something it read changes (`KeptReading`), and what the reader types is saved once they pause for a second (`SaveAfterTyping`).
- **And the pane isn't drawn at all.** Its four texts moved into an object that its body only hands on. It holds no query. And the window above it, which holds four, is drawn at each letter and compares the pane before drawing it.
- **That took two more mends, which the first walk of the app showed.** It still drew the pane at each letter: a SwiftUI binding reads the text it's made for, and the body made four for what follows other writers. Those are made in a modifier of its own now. And each letter still sorted the entries twice, since the window makes a new pane each time it's drawn, and a new pane read every entry for the outline it starts from. The window keeps that reading now.
- **What still draws it:** an entry that iCloud brings or another window changes. `TypingInALongCollectionTests` types letters in all five texts over 137 documents and counts the readings: none. Then it changes an entry, and another context adds one, and each is seen. With the reading not kept, in the red run, six letters read all 137 entries 48 to 180 times.
- **That test's first run failed, and was right.** With *Apparatus* open beside the name, each letter still read every entry six times. The step works out whether the Note on the Text would say anything from a copy of the whole collection, its name included, so what it had read was let go. A copy can leave out the typed texts now. Neither the Note nor the seven settings used them.
- **What another device changes in an entry that's here already never reaches an open window,** before this row or after it. SwiftData brings in what the screen's queries fetch, and they fetch collections. An entry added elsewhere comes through its collection (measured on macOS 27.3).
- **What a reader could lose:** the last second of typing, and only if the app is stopped outright. Closing the popover, going to another app and quitting all save at once.
- **A sort read two positions at each comparison,** about 5,000 reads for 307 entries. Each is read once now, before the sort. It's the same order, and iPhone and iPad gain by it too.
- **iPhone and iPad are quick enough, and still save each letter,** as issue 1415 promised. Twenty letters in the name, in the app's own processor time, in debug builds on simulators, the middle of five:

| | Before | Now |
|---|---|---|
| iPhone 17, 307 documents | 1.04 s | 0.61 s |
| The same, 6 documents | 0.55 s | 0.56 s |
| iPad Pro 13-inch, 307 documents | 1.34 s | 1.26 s |
| The same, 6 documents | 0.69 s | 0.70 s |

  So the kept readings help an iPhone, and on an iPad nothing can be told from the noise: its five runs went from 1.0 to 1.6 s on either app. That's 63 ms a letter there, where a quick typist leaves 100 or more. **A first timing had said otherwise,** 2.50 s before and 1.20 now on the iPad. It ran while the simulators were still settling, and the second didn't bear it out. In that first one, a build whose save waits too took off about a third more. It would change what issue 1415 promised, so it wasn't taken there.
- **Text Color:** iOS gives its picker's process three seconds, then drops the picker and says nothing. The process goes on starting, so the app asks again every 3.2 seconds, five times in all, until a picker has come. It stops where the reader has moved on: typed, chosen other words, put the keyboard away, opened something else or left the app. The color goes to the words that were chosen at the tap. **Asking once more wasn't enough:** with the process held back four seconds, the simulator's log has iOS dropping the second ask half a second before the process was ready.
- **Notes in the dark appearance** came up through the row's own pictures. AppKit and UIKit draw words that carry no color black, whatever the appearance. Letters typed in the editor carry the text's own color by its name, so typing never showed it. What did: a collection's Note, which is stored as plain text; text from a file or a script; a Research note saved without formatting; and a note typed on a Mac and changed on an iPhone since, because UIKit reads the Mac's name for the color as black. Those words are shown in the text's own color now, on every platform and in Research's note editor too, and what's stored gets back what they came with (`RichTextOwnColor`). **What's typed among them is stored as they are too.** AppKit hands a typed letter the mark of the letter before it. UIKit leaves it out, so on iPhone and iPad the editor marks the letter within the edit that brings it. Without that, a letter typed on an iPhone cut a run of words in two, and an export, which looks for a blank line within a run, could miss a new paragraph. **AppKit's own setting for it was my first mend, and I took it out:** it turns every color around, so pink fell from 11.0 to 2.3 to 1, and a light yellow picked in dark was shown as olive. 1.1.1 has the fault too, and stays as it is (the owner's answer 1073, "Next version").
- **Closing the settings.** SwiftUI says that a popover's content has gone (`onDisappear`) only with the window's next update once the reader has typed in it. So my save as the settings close never ran, and neither did the older hook beside it, which opens the list of *Link to Saved Search…*. Both follow AppKit's word now. Seen in a hidden copy of the app, before this row and with it, and never on a screen.
- **Three menus, one mend.** A `Menu` in a list's row answers on its label alone, and a button's row answers anywhere. The label takes the row's width, and a second menu of the same items stands behind it, for the margins that the list keeps. The issue named *Sort by Date*. *Suggested for…* and *Add Volumes By…* are the only others in the app, and were taken with it on the orchestrator's yes.
- **The sheet** is as the owner's page has it. It asks the kit for its colors and for their names, and lists none by hand, for L207. On the Mac the line of colors was drawn with seven, with names longer than *Yellow*: they stand on two lines at the sheet's least width, and a name longer than the line is cut short with its number kept.
- **Checked, while developing:** the compile check for the simulator and the Mac; 2,617 unit tests in 339 types on an iPhone 17 under iOS 27.0, of which three failed and were right to (the letters typed on an iPhone, above), and then 1,371 in 138 types on the code as it is; twelve faults put back in copies, each caught by the test meant for it; the two new UI suites on the app from before, where all four tests fail for the fault they name, and on this; the collection editor's other 13 UI suites on an iPhone 17 and an iPad Pro 13-inch (M5), 25 tests on each; four suites under iOS 26.5, on an iPad Air 11-inch (14 passed, 4 skipped) and three on an iPhone Air (9 passed); and the Mac app walked in hidden copies, optimized for the timing and in debug for the pictures, for each way of leaving the settings and for notes of every kind in light and in dark.
- **The landing set,** at `3839bfa4f` over `48f7f25b7`, on December 30: 6,984 package tests in 811 suites, run since the row carries L205's patch to `FRUS-API.openapi.yaml`; 11,122 unit tests (11,105 passed, 17 skipped, none failed); both builds; hygiene 8 of 8. Nothing was run twice.
- **Not run:** CI, a device, VoiceOver by ear, bold in a note on the Mac in dark, and iCloud bringing an entry while a letter is typed: the tests change an entry through another context.
- **A test of L191's could fail on a fling, and is mended** (L198's finding 6, on the orchestrator's word). `CollectionSettingsColumnTests` drags the preview up to a heading before it taps it. A fast drag goes on as a fling of 300 points or more however short it is, and in one run of three that carried the heading past the page's top, where the test never dragged back. My first mend, half the distance and either way, came from a calculation and failed in 2 of 5 runs. It drags slowly now, the whole distance to the page's middle. It passed five times running on an iPad Pro 13-inch, and in its suite each time since.
- **Found, and left:** on an iPhone each color takes a row above the passages, so L207's seven would stand ahead of the first passage (`L192-findings.md`, 4). In dark a word that the reader colored dark blue is as hard to read as before, at 1.1 to 1, since a color is shown as it was chosen. And an export can miss a new paragraph in a note where the formatting changes between two Returns, bold turned off for one: it looks for a blank line within a run of words alike (`CollectionProse.append`). That's older than this row, it's in the kit, and no issue covers it (`L192-findings.md`, 9).
- **For testers:** "Collections: **Add Highlighted Passages…** can choose every passage at once, or every passage of one color, and says which ones the collection has already. On the Mac, typing in a long collection's settings keeps up with you. In the dark appearance, notes can be read wherever you typed them: on an iPhone or an iPad those from your Mac, and on the Mac a collection's own Note."
- **For the owner's device pass:** restart an iPhone or an iPad, open a collection with a note, and tap **Text Color** in the first minute: the picker comes, if only after three or four seconds. Then highlight a few passages in two colors, in documents of one collection, and choose them by color.
- **Pictures it makes stale:** none. No picture shows the sheet, and the settings and the preview look as they did.
- **Owed:** the web edition's note, after the merge. No shared code changed, but its parity tests look for 11 strings of the app's own that are gone from six files of this row: the words of the sheet's button, and lines that they mirror.
- **Merged** as #2457, `d627a40a`, a squash onto `d0a9d81b` (#2456) at 19:14:30 UTC on 2026-12-30, by the orchestrator, from its head `254fb5cf`, whose tree, `6a1b784ab`, it keeps; auto-merge was off, and it closed #2366, #2398 and #2409. A and B passed on that head. Its landing set ran at `3839bfa4`. Recorded by L190, at its head.

**L193. A collection's own numbers** (answer 764). Medium to large; shared code.
- A setting, off until a reader turns it on (answer 764). It changes decision 164's item 3.
- **It stores one new setting, so the owner deploys an iCloud schema change** before any build with it ships (`CLAUDE.md`, *CloudKit schema-deploy gate*).
- It also changes both editors, every export, `.fruscollection`, the research export, templates and *Duplicate*.
- **Asks the owner:** how the number looks, from pictures, since nobody should mistake it for the volume's own; and, with the setting off, whether an index that spans volumes names them by the short form and not by their ids.

**L193's record, 2026-12-31.** Built on `claude/l193-a-collections-own-numbers` from L192's head, `254fb5cf4`, with L210's `3ea20a42b` merged on December 31, which holds L190, L208 and L194 too. No issue. The owner's answers 764, 981, 1043 to 1050, 1052, 1074 and 1075. Shared code. **One new stored property and one new iCloud field, `CD_Collection.CD_numbersDocuments`, a Boolean,** which waits for the owner's deploy with L207's. The research export goes to version 9. No index version and no bundled file changes.

- **What it adds.** *Number the documents*, under *Citations & wording*, off until someone turns it on. An export then prints *Item 1*, *Item 2* and so on over each document, in the collection's own word where it has one, and every list names a document by the same number. They are the contents list's numbers, which it has printed since #1993.
- **With it off, an export is what it was, to the byte,** but for the owner's answers 1048 to 1050 and the mends below. Two of the seven pins moved, for the box a table stands in: 322 bytes of style on a page that has a table, and 45 for each box. The everything page grew by 502 and the plain page by 367. The preview's page, the Word files, BibTeX and RIS hold.
- **Lists that cross volumes named each one by its file's name,** *Document 330 (frus1964-68v29p1)*. They name it as a citation does, *(1964–1968, vol. XXIX, pt. 1)*, with or without the setting (1048).
- **The Note on the Text says which numbers it uses** (1047, 1049). It called documents by the contents list's numbers and didn't say so, and its proof had the volumes' numbers in it, which the app never gives.
- **A dot no longer stands alone over a heading** in a PDF and in Word (1050). It goes to the heading's end, where the volumes from 1955 on have theirs. 188,958 documents of 267 volumes have such a mark over the heading. 1,411 have one under the heading, the opening or the dateline, 305 of them both, and that one moves too.
- **A PDF's note marks are raised.** They never were: Helvetica ignores the request that the exporter made. They're raised by 0.28 of the text's size and not by the third in the owner's picture, because at a third a heading's line grows by a point, and pages would move.
- **A signature prints as the volume's lines,** in Word and in the PDF. This was wider than L191's finding, an empty line in Word. Each piece of an opening or a closing was a paragraph, so *J. W. G[erard]* stood on three lines, and a title stood apart from the name over it. 53,910 of the volumes' 279,852 closings are in more than one piece, and 13,443 of their 386,670 openings.
- **A wide table scrolls in a box of its own** on a web page, a document's and the word cloud's alike, so a phone's page stays put. The owner's own export *R12 L112* was 302 points wider than a phone's 393. With its documents' nine tables boxed it was still 104 too wide, because of the word cloud's, and with those two boxed as well it's 0, at 320 points too. The second kind was found by measuring the whole page, after my own test had asked about documents' tables alone. On the finished code a page of thirteen real documents is no wider than its window at 320, 393 or 1,000 points, with the numbers off and on.
- **The export sheet's warning mark is part of its words** at the accessibility text sizes, so it no longer runs into the line under it.
- **A headnote's draft says which part it's on, and can be stopped** (981). The line is the reader's own, from L197, and stands in the place of the card's three buttons. The draft goes on if the settings close, and they find it again.
- **And it says when the document's text couldn't be read.** Over an index that couldn't be read, with the volume's file not on the device, or over a damaged file, the card said *This document has no text available to summarize*. It says what couldn't be read now, in sentences the owner had approved for the same things. Found by looking for L210's fault, a failed read taken for nothing, in this row's own files (decision 1823). The row's new code asks the index nothing: a collection's numbers come from its entries.
- **An import's report says what an older file lacks in the owner's words** (1074). Version 9 has one field more, so every file made with 1.1 or 1.1.1 now meets the sentence: “This file is from an earlier version of the export, which doesn’t include whether a collection numbers its documents. Anything the import replaces keeps what it has here, and anything new takes the app’s defaults.” It said *cannot carry*, *a record* and *keeps them as they are here*. Its own commit, `8629d61d7`. The owner asked what *record* meant, so the screen's four other texts lost it too (1075, `05292c824`): *This library already has everything in the file*, *Anything already here is replaced only by a newer copy*, *Importing 5 of 20 items…* and *What you imported reaches your other devices*.
- **A blank line isn't lost between two runs** (L192's finding 9). A bold title, a Return, Bold turned off and another Return made one paragraph of the title and the text under it. Its own commit, `b3915b830`.
- **Three things differ from the approved page,** and the orchestrator found each right (20:24 UTC on 2026-12-30): a PDF's marks are raised by 0.28 of the text's size, not a third (decision 1815); a dot under a heading moves to its end too (decision 1814); and a signature is mended in the PDF as well as in Word (decision 1816).
- **Shown first** (decision 183): over a copy of the kit with this row's seven mends undone, 14 of the 72 tests that hold them fail, at least one for each.
- **Checked before the landing set:** the kit's suites, whole, on the Mac (4,728 tests in 565 suites), with the text scans. The first run found one test's own mistake, two pins to take again and one proof to write again. Then 434 of the app's suites on an iPhone 17 (3,597 tests), which are those that name something this row changed and the 81 that search the sources, and five UI tests on an iPhone and an iPad. Four of this row's own new tests failed there, each because it asked the wrong thing: for a date before the save that sets it, for a source note's dot with the notes left out, through a selector that its own quotes broke, and for *Item 1* where WebKit names the element as it's drawn, *ITEM 1*. The app was right in each, and mended they pass. Last, eight UI suites whole, those that drive the screens this row changed: 20 tests on an iPhone 17, 13 on an iPad and 3 on an iPhone SE, all passing.
- **Read whole:** one collection of thirteen real documents from nine volumes, made by the app's own resolver with the setting off and on: the PDF (28 pages, and 33 with the word cloud in it), the Word file's paragraphs, and the web page, at a phone's width and printed from Safari's engine at three margins. Every list has the approved forms, but for the *Thematic Index*, which was empty, since these documents have no tags: its form is in the proof of the generated blocks. No dot stands alone, and each signature is on its line. **Reading them found two faults in this row's own code,** both mended. 1947, vol. I, document 36 ended its heading with the marks 2 and 1: the volume's note 1 stands over the heading, and it had been put after the heading's own (decision 1814). And a printed page could end on a number, its citation and its address, with the document's heading on the next (decision 1824).
- **Looked at:** the settings, *Wording*, a document's drawn opening and the export sheet, on an iPhone SE, an iPhone 17 and an iPad, at text sizes from L to AX5. The Mac, hidden: the switch and the two fields in the popover; a click on the number in the preview, which opens it with the switch in view, twice over; a document's drawn opening, from a click on its citation; and the settings and the opening in dark.
- **The landing set,** on `44ed6c5fb` over `3ea20a42b`, all passing: `swift test`, 7,141 tests in 836 suites; the unit target on an iPhone 17 under iOS 27.0, 11,376 tests in 1,450 suites, 17 of them skipped; both apps built, with the two known warnings; and the hygiene checks, 8 of 8.
- **Not run:** a physical device, VoiceOver by ear, and Microsoft Word, which isn't on this Mac.
- **For testers:** "A collection can number its documents in an export: turn on **Number the documents** in its settings, and *Item 1*, *Item 2*, and so on appear over each document and in the indexes."
- **For the owner's device pass:** on an iPhone, open a collection, turn on **Number the documents**, and share its PDF. Then, on the iPad with **Show Parts** on, tap a number: *Collection settings* opens with the switch in view.
- **Pictures it makes stale:** none. No picture in the manuals shows *Collection settings*, and the two that show a preview have the setting off.

**The owner's iCloud step, once L207 is in too** (`CLAUDE.md`, *CloudKit schema-deploy gate*):

1. Run a Development build of `v2` on a device that is signed in to iCloud, and turn on **Number the documents** in any collection. That creates `CD_numbersDocuments` in the Development schema. L207's step creates its own.
2. In the CloudKit Dashboard, choose the container, then **Schema** ▸ **Deploy Schema Changes to Production**, and check that the list is those two fields and nothing else.
3. Tell the orchestrator. `identifiersAwaitingDeploy` is then cleared, the suite's count and digest are pasted, and `check_cloudkit_schema.py` reads Production before the archive.

Until step 2, a build with the field must not ship: a collection saved with it wouldn't sync.

**Done on 2027-01-01,** by a shorter way than step 1: the orchestrator added both fields to Development with `cktool import-schema`, and the owner deployed them (answers 1145 and 1146). Recorded by L212, with the list, the count and the digest.

**Found on the way, and left:**

1. **A PDF's bookmarks and a Word file's headings don't carry the number.** The owner's page has it on a line of its own, and a bookmark lists headings.
2. **BibTeX, RIS and Zotero records leave the numbers out,** as the page says. A record's *note* field could carry one.
3. **Printed from Safari, a page can end on a document's citation and address with the numbers off too:** 10 of 182 documents set at random heights of a page. The rule that this row gives its number would do for the citation. A *Source:* line can also be alone on a page.
4. **In a PDF whose documents run on, a section's heading can end a page,** and so can a volume's heading of two lines.
5. ***Archival Files Cited* can list one note twice for one file,** where the note cites the file and then says *Ibid.* of it: 1969–1976, vol. XLI, document 101, note 4.

**What's left:**

- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-31):** `v2` at `7a9387807` (#2465, documents alone, over L210's squash, `12c2c11fc`, #2464) merged in as `7d07fd5f8`, from what both sides hold: L192's pushed head, `254fb5cf4`, and L210's tested head, `3ea20a42b`, merged from L192's own merge of `v2`, `e9fd7b24e`. There was no conflict. What came in is records, the website's pages and one line of the analysis guide, so the app, the kit and the tests are the landing set's.
- **Merged** as #2466, `70d8742f2`, a squash onto `7a9387807` (#2465) at 16:00:34 UTC on 2026-12-31, by the orchestrator, from its head `9741b0564`, whose tree, `4338c631c`, it keeps; auto-merge was off, and it closed no issue. A passed, and B passed in 63 minutes, both on its one push. Its landing set ran at `44ed6c5fb`, and only documents changed after it. Recorded by L196, at its head. Three of its numbers are put right there too, in decision 1824, in its log entry and in a comment.

### Wave 4: working corpora, and what they open

**L194. Corpus Analytics takes a scope, and a cloud's word is searched inside its documents** (answers 748, 749 and 751). Large; shared code.
- **The scope** is a working corpus, a tag, a collection or a saved search. Person, Cross-Reference and Archival Analytics take none. *Search for this term* stays as it is, across the series (decision 301).
- **What's there:** `SemanticMapScopeReader` turns each of the four into documents (`FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift:326`). Corpus Analytics' counts take a set of volumes, and would take a set of documents (`matchedDocsAndDates`, `FRUSCoreKit/Analytics/CorpusAnalyticsService.swift:574`; `documentTotalsByYear`, `:907`).
- **One trap:** the reader takes a saved search's first 1,000 results alone (`SavedSearchCut.limit`), where Search lists 15,000 since L178. The chart must read the search whole, or say where it stops.
- **What isn't there:** a name for the set in Search. A tapped bar and the cloud's new menu item both open Search inside the set. A search can carry a list of documents already (`SearchParameters.documentIds`, which *Project History* uses), but the hand-over (`AppState.openSearch`, `:4646`) says nothing of the corpus, tag, collection or search it came from. So Search couldn't name it beside the results, or in the log.
- A tag, collection or search that's been deleted reads as no documents, and never as the whole series.
- The scope's name, and how much of it this device has indexed, go in the saved query, the method block and the export.
- **Asks the owner:** the words.

**L194's record, 2026-12-31.** Built on `claude/l194-corpus-analytics-takes-a-scope` from L197's pushed head (`640609a79`), in L185's session and worktree, with L208's head, which holds L205, L211, L192 and L190, merged in twice on December 30: `62ac8c609` as `9cbc449f9`, and its tested head, `b0afe3847`, as `db698b27a`. No issue: the owner's answers 748, 749, 751, 951, 1015 to 1019, 1021 to 1024, 1028, 1037 and 1072. Shared code, 22 files under `FRUSCoreKit/`. New: `Analytics/CorpusAnalyticsScope.swift`, `CorpusAnalyticsSet.swift` and `AnalyticsYears.swift`; `Analytics/Export/CorpusAnalyticsExport+CountedSet.swift`; `Analytics/WordCloud/CloudWordSearch.swift`; and `Search/NamedDocumentSet.swift`. Changed: `Analytics/CorpusAnalyticsService.swift`, `AnalyticsSearchHandoff.swift`, `ChartPeriods.swift` and `PersonAnalyticsMath.swift`; `Analytics/Export/CorpusAnalyticsExport.swift`, `PersonAnalyticsExport.swift`, `AnalyticsChartTables.swift` and `AnalyticsProvenance.swift`; `Browser/VolumeStructure.swift`; `Citation/CitationFormatter.swift` and `FRUSCanonicalURL.swift`; `Models/PersonMentionStore.swift`; and `Search/IndexingPipeline.swift`, `SearchService.swift`, `SearchScopeSignature.swift` and `SearchScreenCopy.swift`. No index version, no stored property, no iCloud change and no bundled file.

**Shown first** (decision 183), each so in 1.1.1:

- **A chart opened from a search counted more than the search did.** *Visualize in Corpus Analytics* took a search's words and years. A search in one volume, or in a working corpus, opened a chart of every volume on the device, and nothing said so.
- **A search for a cloud's word missed much of what the cloud had counted.** A cloud counts *said* under *say*, and the index keeps the two apart. In a working corpus of 282 documents on the Berlin airlift the cloud counts *say* in 164, and a search for *say* found 109. A name was the other way about: *West Berlin* found 176 documents there, and the cloud counts 82.
- **A chart of one volume opened on 132 years.** Of the series' 553 volumes, 357 cover four years or fewer, so their bars stood in a thirtieth of the page. A chart of a single year had a bar and no year under it.
- **A question in the search log was run as words.** The row said *100 closest matches*, and a tap on it opened the 59 documents that have every word of the question.
- ***Person id*, in two of Person Analytics' saved tables, was a number of the app's own,** and another person's after the next change to who is who.
- **A smart collection's *Word Cloud* came out empty,** since it read the collection's own entries, which a smart collection doesn't use.
- **Two working corpora of one name both had the check mark in Search's Filters.** On the Mac, choosing the second where the two are the same size changed nothing.
- **A tapped subseries bar opened every indexed volume of that subseries,** whatever the chart was kept to.
- **A chart of one or two documents had half a document on its axis:** 0.5 and 1.5. Small sets make such charts common.
- **VoiceOver didn't call a word in a cloud's list a button,** and on the Mac it gave no count and couldn't press it.
- **A chart opened from another screen kept its word in the term field,** so a second word typed there was joined to it.

**What it does now:**

- **Corpus Analytics charts one of the reader's own sets.** Its *Scope* menu lists tags, collections, working corpora and saved searches under *Your Research* (1015). The chart counts that set's documents alone, a share is a share of those, and a line under the chips says how many there are: “Counts 3 of the working corpus’s 4 documents. The other one is in a volume you haven’t indexed.” It's in amber where some are missing.
- **A chart keeps up with its set** (1018). Tag another document, and the chart counts it. A saved search is run again each time and counted whole. A corpus stays as it was saved. A set that's deleted is said to be, and never turns into the whole library.
- **Its link opens Search inside the same set,** which Search names over its results, as *Inside “Berlin airlift”*, until the reader leaves it. For a tag it's Search's own tag filter. Until now a working corpus was the only set that Search could be inside.
- **A chart opened from a search counts what the search looked in** (1019), whatever narrowed it. Volumes, one set or one tag become the chart's scope. With any other filter, or with two, the scope reads *Your search*.
- **Every chart opens on its scope's own years** (1028), for a volume, a subseries, a subject and a set alike. The reader's own years stay through a change of scope, and *Reset* goes back to the scope's. Each end of the axis has half a year of room, and a chart of ten years or fewer has a mark at each.
- **A word of a cloud can be charted, or searched for, inside the cloud's own documents** (751 and 1016), by two items that are worded for what the cloud is made of. And every item of the menu, with a tap on the word, looks for each form that the cloud counts (1017): **say OR said**. A name of several words goes in quotation marks (1024).
- **A question in the log is asked again** on Meaning (951 and 1021), in History and from the Mac's *Research* ▸ *History*.
- **The two saved tables give each person's entry in a list of persons,** as an address on history.state.gov (1022).

**Checked:**

- **The old behaviors put back.** With eight of them in the kit, its new suites fail, with 325 issues in the 92 tests run. With nine more in the app, 11 of 85 tests in eight suites fail, at least one for each.
- **Search's count and the chart's are one,** by the kit in a release build over the full index of 553 volumes. A working corpus of 282 documents, a tag on 41, a collection of 8, a saved search's 900 and a set of 15,000, each with six terms, *say OR said*, *"West Berlin"* and *treaty -peace* among them: none of the 30 counts differs from Search's own inside the same set.
- **A chart of a set is quicker than one of everything.** *Berlin* takes 505 ms over all 553 volumes, 295 over 15,000 documents and 265 over 282 (the median of seven, each with nothing kept from before). A saved search of 58,679 documents is read whole in 27 ms. The years of all 553 volumes: 43 cover one, 357 four or fewer, and 528 ten or fewer.
- **While developing:** the 212 compiled scans, and all of the kit's suites, 4,675 tests in 555 suites. They rewrote three proofs, which this row commits, and then passed. Then 983 of the unit target's 1,428 types on an iPhone 17 under iOS 27.0: 8,375 tests, of which two failed at their first run and 13 were skipped, since a simulator has no search model. The two were wrong themselves. Corrected, they passed among 2,412 tests of the 299 types that read what changed since.
- **UI tests:** ten suites on an iPhone 17 under iOS 27.0, 43 tests, and three on an iPad Pro 13-inch (M5) under 27.2, 13 tests. All pass. Four didn't at first, and none for the app's sake: a step of this row's own test looked for Search where an iPhone shows Browse; an older Search test fails at a new installation's first launch, on both devices, as the UI runbook says; and on the iPad the suite before had left its window in front. Each passed when it was run again.
- **The pages in the app:** on an iPhone SE at the standard and the largest text size, an iPhone 17 and an iPad Pro 13-inch, and in a hidden copy of the Mac app over eleven real volumes. The Mac's walks chart each kind of set, open Search inside it and leave it, chart that search, and ask a question of the log again, from *Research* ▸ *History* and from the History window. The pictures led to four fixes: a set's line that took the chart's room, half documents on an axis, a cloud's words that weren't buttons, and a word left in the term field. Not seen: a word's menu at the largest text size.
- **The landing set,** on `a29c056ba` over `b0afe3847`, from 05:36:40 to 06:14:36 UTC on December 31, passed the first time: the kit's build; 7,088 package tests in 826 suites; both builds; the unit target on an iPhone 17 under iOS 27.0, 11,292 tests in 1,434 suites, with none failed and 17 skipped; and the hygiene checks, 8 of 8.
- **Not run:** CI before the pull request, a device, iOS 26, and VoiceOver by ear.

**Found, and left:**

- **A chart that 1.1.1 saved over a volume opens on 1861–1992.** Every chart opened on those years, so they were saved with it, and “A saved chart keeps the years it was saved with.” *Reset* goes to the volume's own.
- **On the Mac, *Research* ▸ *History* ▸ *Searches Executed* can list the same words twice,** once asked and once searched for, with nothing to tell them apart. Since this row they do different things. The History window has their counts, *93 closest matches* and *13 results*. The orchestrator put it to the owner as question 1081.
- **At the largest text size on an iPhone SE** the chart's link is cut (“View 2 docu…”), and so are three lines of a word cloud's header. Both are so without this row. L202 has them.
- **On the Mac, VoiceOver probably can't press the template cards of a collection's settings** (`CollectionCompositionRows.swift`). They have the modifier that this row took off the cloud's words, which in a small program of its own left a button that couldn't be pressed. Not tried in the app. L201 has them, with a second control of the same kind (lines 382 and 1139).
- **“Rotate to landscape for a wider chart” stands over *No Results*** and *Nothing to Count*, where there's no chart. L202 has it.

**For what comes next:**

- **For testers:** “Corpus Analytics charts your own sets: a tag, a collection, a working corpus or a saved search. A chart opens on the years of what it counts, and one that you open from a search counts the documents the search looked in. In a word cloud, a word can be searched for inside the cloud’s own documents, in every form that the cloud counts.” And in one line, fixes: a question in the search log is asked again, and a smart collection's word cloud is no longer empty.
- **For the owner's device pass:** *Corpus Analytics* ▸ **Scope** ▸ *Your Research* ▸ one of your own corpora, then **View N documents**. Tag a document with a tag that a chart is open on, and watch the chart. Open the same corpus's word cloud, hold a word, and choose **Search within this corpus**. In Search, set two filters and choose **Visualize in Corpus Analytics**. And in *History*, tap a question.
- **Pictures it makes stale: one,** `macos/analytics`, the chart of *Berlin* from 1944 to 1975. Its first bar hangs half off the plot and its last stands on the axis's “0”, and both have room now. Nothing else in it changes. The other two of Corpus Analytics stand: the iPad's draws lines over 132 years, where half a year can't be seen, and the Mac's second is the table. The ledger, `Docs/screenshots/README.md`, says so.
- **Owed to L195:** Search goes back inside the corpus that a saved search was saved in (1037). `L194-notes.md` has the hand-over: `AppState.openSearch(_:savedSearch:inside:isQuestion:from:)` takes a `NamedDocumentSet`, by its kind, its id and its name, or the documents alone where the corpus has been deleted.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-31):** `v2` at `34940a285` (#2462) merged in as `c565b62f7`, from L208's tested head, `b0afe3847`, by name. The session log and the plan are `v2`'s, with these records added. What came in is records, the website's pages, the manuals' first lines and the website's page script, so the app, the kit and the tests are the landing set's.
- **Merged** as #2463, `5dcca492`, a squash onto `34940a28` (#2462) at 07:21:18 UTC on 2026-12-31, by the orchestrator, from its head `437042d3`, whose tree, `54559b859`, it keeps; auto-merge was off, and it closed no issue. A and B passed on that head. Its landing set ran at `a29c056b`. Recorded by L210, at its head.

**L195. Working corpora from more places, and out to a list of citations** (answers 753 and 755). Medium to large; shared code.
- ***Save as Working Corpus…*** (answer 753) on a collection, a tag and a saved search, on every platform. The rule is a kit type beside `ChronologyRangeSave`: the name, where it came from and on what day, the cut, and what it left out. A saved search is read past 1,000 results, and a collection's documents go in once each. **No schema change.**
- **A corpus exports as a list of citations** (answer 755): CSV, BibTeX and RIS. It's headed by its name, where it came from and the day it was saved, and each document has its address on history.state.gov. One in a volume this device hasn't indexed is cited by volume and number alone, and the file says how many are.
- **Four texts say where a corpus comes from,** and change with it: `CorpusBrowseView.swift:305` and `:315`, `WorkingCorporaView.swift:134` and `BackgroundSummarizationSettingsView.swift:367`.
- **Shows:** the time at 15,000 documents, and the files opened in Numbers, Excel and Zotero.

**L195's record, 2026-12-31.** Built on `claude/l195-working-corpora` from L194's head (`fa66cd3a3`), in L184's session and worktree. It landed with L199, in one pull request, on this branch, which took L199's head `0410b4373` on 2026-12-31 (`6cfb1266a`), with L196's, L193's, L210's and L194's code in it; L196's last head, `65f76402a`, came by a small merge of its own (`5faff7f8b`). The owner's answers 755, 1025 to 1027, 1032 to 1034, 1037 to 1039, 1042, 1077, 1078 and 1120. Shared code: twelve files of `FRUSCoreKit`, two of them new (`Models/WorkingCorpusSetSave.swift`, `Citation/CitationList.swift`). No index version, no stored property, no iCloud change and no bundled file.

**Shown first:**

- **One saved search gave two answers.** *withdraw*, saved inside a corpus of 282 documents, had a word cloud of 68 and opened on 26,600. The saved search holds the corpus's documents, and Search dropped them where the cloud, the maps, the *NEW* mark and a smart collection kept them.
- **A line at the top of an iPhone's screen could touch both edges where it wrapped,** and at the largest text sizes its letters ran out of its round ends. As it was drawn then, this row's longest line would have touched them on an iPhone SE, and stood 9.5 points off on an iPhone 17. Drawn at four sizes and two widths.
- **A save panel opened from the task that had written its file held the rest of the app still.** Another task on the main actor ran 0 times in the 0.6 seconds that the panel's loop was open, and 23 times when it was opened as a button opens one. This was in the row's own first draft, and never in a build.

**What it does now:**

- **A collection, a tag and a saved search can each be kept as a working corpus,** from the menu of its row and, on the Mac, from the *Collection* menu. The question says where the documents come from, how many are indexed here, and that the corpus keeps them. A tag's documents are the ones tagged themselves, and the question counts those that have it only on a note. A saved search is run first, and the corpus takes what it finds, up to 15,000.
- **A search opens inside the set it was saved in:** its corpus by name, renamed or not; the documents alone, where the corpus is gone or the set was a project's *History*; and without what *Only new to this project* left out that day. A search saved outside any set runs inside the corpus that's applied, as before.
- **A corpus's documents go out as a CSV, a BibTeX file or an RIS file,** by volume and then by number, with a citation or a record each and an address on history.state.gov. History keeps each list that's saved or shared, and its section is *Exports*. A list is asked for as a search is, so it doesn't wait while the app groups the people in its index (L199).
- **The app's CSV files begin with the byte order mark that Excel needs.** Both manuals give R's setting for it.
- **A line at the top of the screen** has a margin, holds its letters, shows whole at every text size, and stays up for 0.3 seconds a word, never under 2.6.
- **One year reads "year 1948".**

**Checked:**

- **The files:** the six approved ones byte for byte. 15,000 records of RIS and of BibTeX read by Zotero 9.0.6's own import code. **The owner then imported the RIS file of 282 documents into Zotero itself, and it looks right** (answer 1078, 2026-12-31): the collection named for the file, the count, and the fields of a numbered document, an editorial note and one that isn't indexed. The BibTeX file was read by that code alone.
- **A list of 15,000,** from 468 volumes of the kept full index: 1.7 seconds at first and about one after, on the M5, with 25 to 50 MB of memory. Not timed on an iPhone.
- **Mistakes put in, one at a time:** 26 in the list's writer, each caught. And 39 in the row's other code, 20 of them for the kit, 16 for the app and three for the Mac alone: a test fails for every one.
- **While developing:** every suite of the kit once, 4,785 tests, over `325270f56`, where two of this row's failed and four of L193's, all mended since. Then this row's own over `15b552e05`, 48 tests of the kit and 97 on the Mac, and all pass. **The app's whole unit target once,** 11,521 tests on an iPhone 17 (iOS 27.0), over `15b552e05`: 21 failed. Twenty are mended by the rows before this one, whose last heads weren't in yet. The other was this row's: an export's proof holds the function that names a corpus by its digest, and the function had changed without its answer. Mended in `6b4e59521`. Both apps build with no warning.
- **The walks, the first time** (`WorkingCorpusSetsUITests`, over `15b552e05`): two of three passed on an iPhone 17 (iOS 27.0) and one of three on an iPad Pro 13-inch (27.2). Each failure was the walk's own. It looked for a smart collection in Research, which lists none, and on the iPad it pressed the project's menu for *Back*. Mended in `6b4e59521`. **The second time,** over that: all three pass on the iPad, and two on the iPhone, where the third measured the plate of the line at the top by a number meant for the words inside it. Mended in `3972fa0ba`. **The third time,** over the merged tree at `35e7b2193`: the iPhone's third walk passes too (31 seconds), and with it the 171 unit tests of every type that had failed in the first run, or that a mend touched. So all six walks have passed: the iPad's three and two of the iPhone's over `6b4e59521`, and this one.
- **Looked at:** the pictures of all three runs, and one thing was wrong, in the first. The sheet that hands a file over on iPhone and iPad was made for a chart's table, and drew a table over a RIS file. It shows the symbol of the file's kind now.
- **The landing set, both rows together,** on `35e7b2193` over `65f76402a`, all passing (22:47 to 23:21 UTC on 2026-12-31): `swift test`, 7,198 tests in 840 suites; the unit target on an iPhone 17 under iOS 27.0, 11,530 tests in 1,466 suites, 17 of them skipped; both apps, with no new warning; and the repository's eight checks. No proof was written anew.
- **Not run:** a device, iOS 26, EndNote, LaTeX, Excel, R and pandas. None of the last five is on this Mac.
- **Read whole by the orchestrator** at `c5b8f225f`. It found one thing: a corpus that holds a document twice, as *Import from JSON* can leave it, was never found by its name. Mended in `54e86cae4`.
- **Found by its own test, at the first run:** a search saved inside a corpus, with the project's *History* on, kept the whole corpus where every document of it that's indexed was in the *History*. One that isn't indexed, and isn't in the *History*, came with it. Mended in `15b552e05`, before anything was built for a device.

**Found, and left:**

- **The Privacy Policy and the website's tour say what History keeps, and leave out lists of citations** (`Docs/Privacy-Policy.md`, *Your research trail*; `Docs/Website/tour/tour.html`, line 878). Both gain the words on this version's release day, by the owner's answer 1077.
- **The tour's passage on where a corpus comes from** (line 618) gains a collection, a tag and a saved search on the same day, in words the owner approves then. It also calls a corpus "a snapshot of one set of results", which one from a tag or a collection isn't.

**For what comes next:**

- **For testers** (approved, answer 1042): "Keep the documents of a collection, a tag, or a saved search as a working corpus, from its row's menu, and export any working corpus as a list of citations for a spreadsheet, LaTeX, or Zotero. A search that you saved inside a working corpus now opens inside it. Excel now shows the accents and dashes in the app's CSV files."
- **For the owner's device pass:** keep a tag as a corpus, export it as RIS to Files, and open the search saved inside a corpus. On an iPhone, look at the bar over a corpus's documents, which has a third item.
- **Pictures it makes stale:** six of the iPad's captures and one of the website's tour, by the words of all 150 pictures, read by machine, and by looking. `Docs/screenshots/README.md` has a section on them. `browse-working-corpora` and `browse-working-corpora-select` have the old words under the list, and so has `working-corpus-combine-question`, behind its question. `browse-corpus-drill` lacks the third item in its bar. `research-history` has the heading *Collections Exported*, and `data-recovery-export` the old words under *Export as JSON*. The tour's `browse.jpg` is cut from the first.
- **Owed:** the web edition's note, one for both rows, after the merge.
- **At the head (2026-12-31):** `v2` at `98e0b2a59` (#2468), merged from L196's tested head, which both sides hold, with no conflict; and on January 1 `v2` at `35ada8a42` (#2469), two documents. Outside the documents the tree is the tested one, `35e7b2193`.
- **Merged** with L199, in #2470 (its line has the facts).

### Wave 5: the app around them

**L196. The Mac's menus and windows** (#2376, #2405, #2415, #2418, #2423, #2424, #2425). Medium.
- Walked in the check copy. #2418 is the iPad's, and joins because its line is in the same file.
- **#2415 is nine jumps to press** in long lists. Where one stops short, `scrollList(to:)` is the mend.
- **#2425 starts with a press of Escape,** since it may work already.
- **Asks the owner:** the menu items' names; and idea 9, whether Chronology's days and Related Documents' settings outlast a relaunch (`FRUSExplorer/App/FRUSExplorerApp.swift:1620` and `:1931`).

**L196's record, 2026-12-31.** Built on `claude/l196-the-macs-menus-and-windows` from L190's head, `a12ac0770`, in its own session. L193's heads are merged in, `20708a38d`, `f7fbaae1e` and `44ed6c5fb`, which hold L208, L194 and L210 too. Issues #2376, #2405, #2415, #2418, #2423, #2424 and #2425, and the owner's answers 1029, 1030, 1031, 1035, 1036, 1040, 1041 and 1081. No index version, stored property, iCloud change or bundled file. In the shared code, two comments.

**What it does now:**

- **On the Mac, *Back* (⌘[) and *Forward* (⌘]) are in the Document menu,** for the main window, a document's own window and the Corpus Browser (#2423). *Forward* returns to what *Back* left, and to what the toolbar's ‹ left. In a graph, a network and a compared word cloud, *Back* does what the button on the screen does (1029).
- ***Show Sidebar* (⌃⌘S)** is in View. *Show Research Rail*, *Show Preview* and *Show Parts* are named *Hide …* while the thing is showing.
- **People and Subjects are rows in the Corpus Browser's sidebar,** and the order and the filter stand on the *Subseries* heading. The three buttons had been behind a » until the reader made the sidebar wider (1031).
- **On an iPad with a keyboard, ⌥⌘F puts the cursor in Search,** and ⌘1 to ⌘5 open the five tabs (#2418). They act on the window in front, and are dimmed in a document's or a tool's window, which has no tabs. *Help* has the Mac's five items (1030).
- **The user manual is in Help, and a released copy opens its own version's** (1040).
- **Each search in *Research ▸ History ▸ Searches Executed* ends with its count,** as the History window words it: *berlin airlift (282 results)*, *how did Kennedy answer Khrushchev on Berlin (93 closest matches)* (1081).
- **Chronology comes back on the days you last showed** (#2424), in their order and with or without the chart. Related Documents keeps its scope and weights, Archival Neighbors its scope, and the Mac's Settings their page (1036).
- **Five small things** (#2405, 1035): *Chart colors* and *Add Documents*' preview length open to their choices, **+ Filter** has its outline and offers a question no *Front matter*, *Set tier* has one arrow, and two lines of help that no menu drew are gone.
- **What another device hands over opens on a Mac with no main window open,** and an iPad pauses its downloads as the network goes, whichever of its windows is open (#2376).

**Found while building, and mended:**

- **With a keyboard attached as the app opens, an iPad's menu keys were dead, and 1.1.1's are.** iPadOS has the app write its menus then, once, before a window has a tab or a document to give them. SwiftUI doesn't write them again when a focused value changes, and a dim item takes its key and does nothing. So this row's ⌘1 to ⌘5 did nothing, and on 1.1.1's menus ⌘⇧N, ⌘F, ⌥⌘↓ and ⌘⇧R do nothing over an open document (measured on this row's app with 1.1.1's menus put back). No issue had it. An iPad's menus follow the window in front now (decision 1838).
- **A tool's window that was closed kept the menus.** Their first form did so in Windowed Apps, and once that was mended, in Full Screen Apps, where iPadOS changes the windows' states and the keyboard in another order. Both were found in the simulator, before anyone met them.
- **⌥⌘F goes back to Search's results, and a menu's key works under a sheet.** A note half written over a document would have gone with the document. While another screen is over the page, neither ⌥⌘F nor a tab's key changes it.
- **What a window keeps stands beside its value, never in it.** A row in Related Documents finds the window that it was opened from by that value.

**Two issues needed no code,** and the pull request closes them with the rest. Escape already closes the sheets of a person and of an abbreviation, and a person's record in People (#2425). Of the nine jumps (#2415), five were pressed on the Mac, in long lists, and each stopped with its line in view, in a hidden copy where a list built as Chronology's was in 1.1 does stop short. The research rail isn't a list and knows its rows' heights, and three are an iPhone's or an iPad's alone. Both were tried on the code before this row's, and again on this row's own: the jumps, and Escape in a person's sheet.

**Checked before the landing set:**

- **The suites:** the text scans (212 tests), the 81 suites that search the sources (821), and the 434 others that name what this row changed (3,593). Three failed, each a test that reads the sources, and none for what the app does. They're mended, and passed when run again.
- **On the Mac, in a copy that is never on the display:** Back and Forward by their keys in every window that has them, 51 checks of 51, twice; the History menu's lines against Search and the History window, 14 of 14; the Corpus Browser; **+ Filter** in light and dark; Settings' page; a document handed over with no main window; and #2415's jumps.
- **On an iPad Pro 13-inch under iPadOS 27.2:** `IPadMenuBarUITests`, 6 of 6 in Windowed Apps, on a calm fresh boot with a keyboard there from the start, and its two tests of the keys in Full Screen Apps; and Chronology after a quit, with a window that floats and in Full Screen Apps. Two suites were run before the menus' last form: `ChronologyFirstRangeTests`, and `AuxWindowCloseTests` whole, at `0c7f51c17`, where 14 of 16 passed and one was skipped, as it should be. The sixteenth, this row's own, had ended the app before iPadOS had saved anything of its window. It opens another app first now, and passes.
- **The landing set,** on `65f76402a` over `44ed6c5fb`, all passing: `swift test`, 7,141 tests in 836 suites; the unit target on an iPhone 17 under iOS 27.0, 11,443 tests in 1,459 suites, 17 of them skipped; both apps built, with the two known warnings; and the hygiene checks, 8 of 8. The suites that read the sources had been run again just before it: 893 tests, all passing.
- **Not run:** a physical device, VoiceOver by ear, a relaunch of the Mac app, which a hidden copy can't show, the way back to a window by the app switcher, whose rule a unit test has, and two of the app's windows side by side on an iPad. *Help* wasn't opened in Full Screen Apps, where the test found no way to the menu bar.
- **What a floating window keeps** on an iPad is saved once the reader opens another app, as was tried, or locks the iPad, which wasn't. Home alone only uncovers the Home Screen there, and the app stays in front.

**For what comes next:**

- **For testers, on the Mac** (approved, 1041): "Menus and windows: *Back* (⌘[) and *Forward* (⌘]) are in the Document menu, and the manual is in Help. In the Corpus Browser, People and Subjects are rows in the sidebar. Settings open on the page you used last. Chronology and Related Documents come back as you left them, if your Mac keeps windows when you quit."
- **For testers, on the iPad** (approved, 1041): "With a keyboard on an iPad, ⌥⌘F puts the cursor in Search, and ⌘1 to ⌘5 open the five tabs. The menu bar's Help has the quick start, the manual, and the Research Guide. Chronology and Related Documents windows come back as you left them."
- **For the owner's device pass:** attach the iPad's keyboard first, then open the app, press ⌘2, open a result, and press ⌘⇧N. Close the note, press ⌥⌘F, and type. Then leave Chronology open on other days than it opened with, restart the iPad, and look at it again.
- **Pictures it makes stale, all on the Mac:** `browser`, `browse-all-volumes`, `browse-annotations`, `search`, `search-meaning`, `search-tips`, `search-zero-result-meaning` and `saved-searches`. Each is on an earlier list too. The store's frames 01 and 12, the quick start and the repository's README use some of them.
- **Owed at the release:** the version's tag before it goes on sale, or the link to the manual opens a page that isn't there; and *People* and *Subjects* in the Mac's quick start.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-31):** L193's pushed head, `9741b0564`, merged in, and then `v2` at `70d8742f2` (#2466), whose tree is that head's. Outside the documents, the tree is this row's tested head, `65f76402a`.
- **Merged** as #2468, `98e0b2a59`, a squash onto `70d8742f2` (#2466) at 23:01:58 UTC on 2026-12-31, by the orchestrator, from its head `e40c9c428`, whose tree, `b7e328b81`, it keeps; auto-merge was off, and it closed #2376, #2405, #2415, #2418, #2423, #2424 and #2425. A passed. GitHub had no machine for B ("The job was not acquired by Runner of type hosted even after multiple attempts", 22:57:54), so it merged on the Mac's landing set (answer 648), which ran at `65f76402a`. Only documents changed after it. Recorded by L195, at its head.
- **The analysis guide's corrections merged after it,** as #2469, `35ada8a42`, a squash onto `98e0b2a59` (#2468) at 00:14:17 UTC on 2027-01-01, by the orchestrator, on the owner's "Yes, merge", from its head `ff24602e8`, whose tree, `6471192b1`, it keeps; auto-merge was off, and it closed no issue. A passed on that head, and B on the push before it, `1985dd004`. Two documents. Recorded by L195, at its head.

**L197. The reader and its rail** (#2370, #2375, #2417, #2422). Medium; shared code.
- **#2370** changes the reader's selection script, so its pin is taken again (`ReaderAnnotationScriptTests`), and the web edition hears of it in the merge's note.
- **Asks the owner:** the progress line and *Stop* (#2422); and how a page turns while the rail is open (#2417), from two pictures.
- **Shows:** a document's type corrected on one device and undone on another with the app closed, by two stores in a test (#2375).

**L197's record, 2026-12-29.** Built on `claude/l197-the-reader-and-its-rail` from L189's tested head, `2f24efd24`, with L206's, `aed8b1e81`, L188's, `0ecaaebf8`, and L198's, `e7b051eac` and then `103c5901b`, merged since, in its own session. L188's shares no Swift file with this row, and clashed in three records. L198's holds L187's, `847e98ca7`, and clashed in ten files, on December 30 (`e7eba36b4`). Its second head clashed in three, all of EditableContent (`d5cbd9bf4`). Issues 2370, 2375, 2417 and 2422, and the owner's answer 982. Shared code: the reader's offset script, the indexing pipeline, a value type, and how a summary is read and printed. No index version, no stored property, no iCloud change and no bundled file.

**Shown first** (decision 183):

| What | 1.1.1's code | This row |
|---|---|---|
| A passage that ends on a dead link's † (2370), in `frus1904/d284` and in the index of `frus1961-63v10` | no offsets, so the menu has only *Look Up in NARA* and *Note* | it ends after the link's words, and can be highlighted and excerpted |
| A † in a footnote (`frus1933v04/d68`) | no offsets, which is what sends it to a lookup | the same |
| A document's type, corrected here and undone on another device while this one was closed (2375) | keeps the reader's type until its volume is indexed again | has FRUS's own type after the first import that settles |
| A long summary (2422) | a spinner, and "Summarizing…" | "Summarizing part 2 of 3…", with *Stop* |
| A page opened again while its summary is being made | nothing says so, and *Regenerate* starts a second | the line, and its *Stop* |
| A summary in which the model wrote Markdown (answer 982), "1. \*\*Topics:\*\* Laos." | the asterisks, on every screen, in every export and in the index | "1. **Topics:** Laos." Where only plain text fits, "1. Topics: Laos." |
| An iPad with the rail open, and no keyboard (2417) | nothing turns the page | a bar under the text, *Doc 86*, *Doc 87*, *Doc 88* |

- **How rare a dead link's † is** (the brief's count, taken again over the corpus at `e971439bc`): 300 dead links. Of these, 266 are in the indexes of 19 volumes, 29 in footnotes and 5 in the text of three documents. Three of the 266 have a malformed target and draw no †. So 268 can end a selection.
- **Nothing stored moves.** The † was never in the flat text, so `renderingVersion` is as it was, and so is every highlight. The script is 9,464 bytes, from 9,218, and its pin is taken again with the reason.
- **The failing order** (issue 2375): the undo is in the store already when the launch reads it. L173 compared with what this session had applied, and the launch had just replaced that with the store's own set. So nothing said that the index still had the reader's type. An undo that came after the launch was found, as L173 has it.
- **Where the list is kept:** with the pipeline's stamps, not in a table of the index. Every writer of a type goes through the pipeline, so it can't be missed there. A table would have to be left out of each export of the index, and the web edition's servers would meet it. The list can only name a document too many, and putting back a type that's there already changes nothing.
- **An empty store isn't an undo,** and a test holds it. With iCloud off for the app, no import settles, so nothing is put back. After *Fix iCloud Sync*, an import can settle before the corrections have come, and those documents have FRUS's type until the next one.
- **What it can't find:** a correction that was undone before the first launch of this version, since the list begins there.
- **How long after a launch:** the owner's own log on the Mac has nine launches, each with an import that settled 1 to 4 seconds after iCloud was set up. The app waits 8 seconds after an import, so an undo is found about ten seconds in.
- ***Stop* ends the model's call at once.** Measured on the Mac (macOS 27.3, Apple's on-device model, 13:20 UTC on December 29) on `frus1961-63v05/d87`, 56,642 characters: cancelled 0.3, 1.1, 3.0 and 6.4 seconds into a part, the call ended in under a hundredth of a second each time, with a `CancellationError`. A one-word question right after took 0.1 to 2.2 seconds, against 0.1 to 1.0 with nothing cancelled. The whole summary took 23 seconds in 3 parts.
- **How often a reader meets the line:** by the service's own estimate over the full index, 8,123 of 320,646 texts (1 in 40) are over one call on an 8K model like the Mac's, and 6,095 of those take two parts. On a 4K model it's 28,567 (1 in 11). The longest, `frus1872p2v4/d39`, takes more than 60. On the owner's Mac 1,733 of 6,654 summaries were made in parts.
- **A run belongs to its document** (`SummaryRuns`), and not to the page that started it. That is what lets a page opened again say which part it's on, and what keeps a second press from asking the model twice.
- **A page that comes back takes the summary, or says why there is none** (`DocumentViewModel.follow(_:context:)`). The first form of this row's code took the line away when a summary failed, with no word, since only the page that had asked was told.
- **A reader watches the page's model and the summary together** (`DocumentViewModel.summaryToFollow`), and not only whether there is a summary. Either can change while the other stands. The Mac's reader makes a page's model as the page is created, and another as it loads. So a Mac page that came back to a summary followed it with the first model, and the one on the screen never had it. Seen in a small page made for it, whose model is made twice: one that watches whether there is a summary ends with none, and one that watches both ends with the new one. And on the Mac with the real model: a page left in the first part and come back to had the line at the third, and then the new summary as the first of two. An iPad's reader in two panes goes on to the next document in place, and a summary of that one may be being made too. And the run tells its pages before it leaves the register, so a page is never drawn with neither the line nor the new summary.
- **What L198's rules asked of this row's code,** at the merge:
    - **A summary that fails is told in the app's own words** (`SummarizationError.sentence(for:)`). L198 gave them to the two places that asked for a summary, and this row had moved that line into a third, the run. So git saw no conflict there, and the system's own text would have been back on the screen. The run asks once for every page that follows it, and the log has the failure once. The test reads both kinds of sentence on both pages: an error of the app's own, and any other.
    - **Summarize Again** in the review of a changed document is never off now, since the line with *Stop* takes its place. So it isn't one of L198's buttons whose icon dims, and that list has sixteen, where it had seventeen.
    - **Where a reset can't delete the index's files, the list of corrected types stays with them.** L198 made the app say whether they've gone. The list is what says which types in them are the reader's, and with the correction erased, the document has *FRUS*'s type again once an import settles. A test holds it.
- **The bar, looked at** on a full iPad, both ways up, and in the narrowest window that keeps the rail as a column: 682 points on an iPad Pro 13-inch, where the reader's own column is 401. It takes 48 points, about two lines of text. Beside *United States Interest in Promoting a Reduction of Tension Between the Arab States and Israel…*, a chapter whose heading runs to 298 characters, the heading is cut and both numbers stand, at the usual and the largest text. A window under 678 points or so has a compact width, where the rail is a sheet and the page's edges are there already.
- **The line, looked at** on an iPhone 17, an iPhone SE, an iPad and the Mac, in the rail, over the page and in the review of a changed document, at the usual and the largest text (the Mac has one size). Three things were mended by the pictures: *Stop* fell under the line in an iPad's rail; over an iPhone's page at the largest size the line was cut to "Summarizing…"; and on an iPhone SE at that size, the line and an earlier summary together ran under the page's title and under the tab bar.
- **The marks in a summary** (answer 982). Apple's model answers in Markdown now and then. The kit reads what Markdown calls bold, two asterisks or three on each side with no space inside them, and a line that opens with `#`, and nothing else (`StructuredSummaryDisplay.pieces(_:)`). So a lone asterisk, "\*\*\*", "2 \*\* 3 \*\* 4", and a line that starts with a number or a dash come through untouched.
    - **Tried over the owner's own summaries,** read only and by count: of 6,645 plain ones it changes the 297 that have marks and no other. None still shows two asterisks, and none loses anything but its marks. 2,402 pieces come out bold.
    - **Every place a summary's text goes.** Bold: the rail on iPhone, iPad and the Mac; the strip over the page; the note editor's list of summaries; a document's headnote and summary in a collection's settings; and the web page, its preview and its print, Word and the PDF. Marks out: the rail's closed preview line; a note made from a summary; the text a headnote is edited from; and the search index, which feeds Search's rows, Related Documents and *Suggested Next*. As stored: the research export, a collection's file, and iCloud. BibTeX, RIS and Zotero carry no summary, the review of a changed document shows only how many there are, and nothing copies one to the clipboard.
    - **The index mends itself.** Each launch compares a summary's row with what it should hold (`GeneratedSummary.reconcileSummaryText`), so the 297 are written again at the first launch, with no index version and no volume indexed again. A search found the same words before, since the index doesn't read an asterisk. A test holds it.
- **Pins and lists taken again:** the offset script's, and L198's list of the buttons that dim, above. No other pin moved. `VolumeUpdateReviewTests` looks for the document's run in the review's sheet now, where it looked for the service's own call.
- **Checked, while developing:**
    - **The unit tests, on 1.1.1's code and on this row's** (one build of `c7ab5b853` with a switch, iPhone 17, iOS 27.0, about 18:00 UTC on December 29). On 1.1.1's, 17 of the 55 in this row's seven suites fail, each for its own fault: 3 on the †, 4 on an undone type, 4 on a stopped summary and 6 on the model's marks. On this row's, 249 of 250 pass, with eleven more suites. The one that fails is the switch's own doing: it moves the lines of a file that the editing surface cites, and the commit's own ranges are right.
    - **The kit by itself** (`c7ab5b853`, nothing added): 4,505 tests in 536 suites pass, and it builds.
    - **The bar's UI test** (iPad Pro 13-inch, iOS 27.2, Windowed Apps): passes in 73 s. Without the bar it fails in 93 s, at its first look for one: *With the rail beside the document nothing on the screen turns the page.* The first such run had ended in its setup, where the FRUS Research Guide came up as a row was tapped, and took the tap. The suite makes a lost tap again now.
    - **The merges with L198** (`e7eba36b4` and `d5cbd9bf4`), before any build of them: every app and kit file that either row changed (129) compiles for the iPhone and for the Mac, with no warning, and so do the 58 changed test files and the kit without the app. L198's three scans hold by a port of their rules, which finds L198's own list of 15 places on its head and the same 15 here. No test lost a line that it quotes. This row found that nine proofs and a test's three expected lines still had words that L198 had replaced, and L198 took the mend.
    - **Which suites to run** was listed from what the row's changed files declare, by a script (`suitesof.py`), and not by hand: 610 of the unit target's suites name something in them. So the whole target ran, and no list.
    - **The rail is open by default on an iPad,** so the bar stands under the page in every UI suite that opens a document there, and a search for the bar's own words finds none of them. Three such walks were added to this row's own: Browse's three columns (`TwoPaneDocumentTests`), a link that scrolls within a volume's index (`IndexSeeLinkTests`), and a document's own window (one case of `AuxWindowCloseTests`).
    - **The package, whole** (`d5cbd9bf4`): `swift test` passes, 6,930 tests in 806 suites and all 40 targets, with the corpus to read. No proof was written again.
    - **This row's own drafts put back,** in one build with switches: 7 of the two suites' 22 tests fail, the ones written for those drafts, each on its own fault. With the line taken off the page 9 of the run's 15 fail, and with the source broken in three places the two that read it do.
    - **The whole unit target** (`d5cbd9bf4`, iPhone 17, iOS 27.0): 10,999 tests in 1,395 suites, of which 10,981 pass, 17 are skipped and one failed. It holds the tests themselves to a rule: one of this row's read the app's source without the kit's. That test goes by the shared walker since `59a3e0f53`, and both suites pass, 17 tests.
    - **The UI suites on an iPad Pro 13-inch,** iPadOS 27.2 (`d5cbd9bf4`): 19 tests, of which 17 pass and two are for another device. They're the rail's five, in Windowed Apps; the selection's menu; reading from Research; Browse's three columns; a link within an index; a tool opened from a document's own window; and the rail's maps, each on a fresh boot. The runs' pictures show the bar over the sync banner, upright and on its side, and no bar in a sheet or in a window of compact width.
    - **The UI suites on an iPhone 17,** iOS 27.0 (`d5cbd9bf4`): 14 tests of the rail's maps, reading from Research, the selection's menu, and a headnote written by hand. Two are for an iPad, 11 pass and one failed: `testAHeadnoteWrittenFromABlankStartIsTheCompilers`, first in its suite on a new installation. **It isn't this row's.** Its recording shows the FRUS Research Guide opening over its walk, as it tapped the collection's row. L186 found that, and L200 mends it. With a test of another suite before them, the suite's three pass (`59a3e0f53`).
    - **The Mac** (`59a3e0f53`): the app builds, with no warning but the two known ones. A hidden copy summarized `frus1961-63v05/d87` with Apple's own model: its three parts in turn, a summary stopped, one left and come back to, and two pages at once, each with its own line.
    - **The source scans** (`59a3e0f53`): 209 tests in 29 suites pass.
- **The landing set,** at `59a3e0f53` (tree `59b0e0ce5`) over `103c5901b`, on December 30 from 06:03 to 06:38 UTC, all passing: `swift test`, 6,930 tests in 806 suites, and no proof written again; the unit target on an iPhone 17 under iOS 27.0, 10,999 tests in 1,395 suites, of which 10,982 passed, 17 were skipped and none failed; both apps built, with no warning but the two known ones; the eight hygiene checks; and 1.1.1 (1867) read back from the iPhone and iPad app, its widgets and the Mac app.
- **Not run:** a device, iOS 26, VoiceOver by ear, two real devices on one iCloud account, and a summary stopped on an iPhone or an iPad with its own model.
- **Found, and left** (`L197-findings.md`): a headnote's draft in a collection has no part and no *Stop*; on a Mac window under 900 points only the keyboard turns the page with the rail open; and at the largest text sizes the rail breaks its words, which is L202's.
- **For testers:** "On an iPad with the Research rail open, a bar under the text turns the page. A long summary says which part it's on, and you can stop it. And a summary's list has its labels in bold, where it showed asterisks."
- **For the owner's device pass:** on two devices, correct a document's type on one, and close the app there. Restore the type on the other, wait a minute, and open the first: the document is what FRUS says again within about ten seconds. And stop a long summary on an iPhone, to feel how soon the page is free.
- **Pictures it makes stale:** six on iPad, which each show the rail beside a document: `research-rail`, `cite-sheet`, `stage-manager`, `document-change-banner`, `document-change-review` and `cite-sheet-actions`. The last four are stale since L186 already. The App Store's iPad frame and the tour's `rail.jpg` are cut above where the bar stands, so they hold. `Docs/screenshots/README.md` says so, in the branch.
- **Owed:** the web edition's note, after the merge. And for this version's release day, with L186's: the iPhone's and iPad's Quick Start, under *Open a Document*, says how to turn the page with the rail hidden, and nothing of the rail open. The Mac's has a sentence for it already, and the iPad's would be the same: "On an iPad with the rail open, a bar under the text names the neighbors instead (*Doc 474*, *Doc 476*)." It changes the website's page and the paste kit, so the owner approves it with that day's text.
- **Merged** as #2455, `99b7fc60`, a squash onto `a02a0f30` (#2454) at 07:47:04 UTC on 2026-12-30, by the orchestrator, from its head `640609a7`, whose tree, `64e6b45a9`, it keeps; auto-merge was off, and it closed #2370, #2375, #2417 and #2422. A and B passed on that head. Its landing set ran at `59a3e0f5`. Recorded by L205, at its head.

**L198. What the app says when something fails** (#2357, #2403, #2404, #2407, #2408, #2435). Medium, by its words; shared code.
- **It starts with a list.** #2403 names ten places in Settings, and says that more than fifteen outside it print an error's own words, which nobody has sorted.
- One rule for all of them: the app's sentence first, and the system's in the log.
- **#2435** is a comma outside its quotation mark, new in 1.1.1. The issue has the mend, tried on 60,000 lists.
- **Asks the owner:** every new sentence, on one paper, each read with a real failure.

**L198's record, 2026-12-29.** Built on `claude/l198-when-something-fails` from L206's tested head, `aed8b1e81`, with L188's, `0ecaaebf8`, and L187's, `847e98ca7`, merged on December 29. Issues 2357, 2403, 2404, 2407, 2408 and 2435, and two screens the orchestrator added. Shared code, both apps' screens, both manuals. No index version, bundled file, stored property or iCloud schema changes.

- **Every sentence is the owner's:** 56 of them, by answers 977, 978 and 980 ("Yes to all" each time), 983 ("Yes, as written") and 1067 ("Yes"). They're on `L198-page.md`, `L198-page-2.md`, `L198-page-3.md` and `L198-page-4.md`, and in EditableContent's §18.16.
- **One rule for every failure (#2403).** An error of the app's own keeps its sentence. For any other, the screen says what failed and what to do, and the log gets the error's domain and code, and not its text. Where two causes need two answers, the app tells them apart by code: no space, not allowed, a dropped connection, no answer.
    - **What a reader read until then:** *The operation couldn’t be completed. (FRUSExplorer.IndexingError error 2.)* where Search couldn't read its index, *You can’t save the file “frus-research-export.json” because the volume “Stick” is out of space* for the folder's name and the file's at once, *XML parsing error: The operation couldn’t be completed. (NSXMLParserErrorDomain error 5.)* over a volume cut short.
    - **It ends the *Couldn’t save the export:* lead,** which stood before a sentence that said so again.
- **Something that couldn't be saved is not there later (#2403).** A collection, a snapshot or a scope that failed to save stayed in memory, and the app's next save stored it, after telling the reader that nothing was added. Trying again then stored two. Now it's all or nothing. An import from JSON keeps what it had saved, as before, and says so.
- **Both resets say what they couldn't take (#2357):** the search index, which holds the words of the reader's notes; the volumes; and, after *Erase Everything*, their research. The erase itself goes on, as it did. It's said over the welcome: *seen* for both resets on an iPhone 17 and an iPad Pro, and for *Erase Everything* on the Mac. A shrink that didn't finish counts, since what was deleted stays in the file until it's written again.
    - **On the Mac the welcome is in the main window, behind Settings,** where the reader is. The hidden look has that window in front with its message, and in the earlier app last, with none. It has the same order with the app's own lines for it taken out: the alert brings its window forward by itself. The lines stay for a main window in the Dock, *which wasn't tried*, since that would have put one in the owner's.
    - SwiftData gave no sign that an erase had failed: over a full disk `delete(model:)` throws nothing, nor does the save after it, and the records stay. So the app counts them again.
- **A volume's file that is missing, locked or empty is a failure,** and it wasn't. The system's parser says nothing of any of them, so the app took each for a volume with no documents, and told the reader that their document isn't in the volume. *Found by the row's own tests.* Every one of the corpus's 744 files still reads (22,450,863 elements, each file read twice; none refused). A document that stands whole before the cut in a damaged file still opens.
- **Four screens say when the index can't be opened (#2407),** and *Free Up Space* no longer promises the index's share of a volume that isn't in one.
- **Five texts (#2404):** a batch's *It already had the other 6*, the export's table of distinctive words (six sentences and a heading), a smart collection's explanation, Zotero's *Connected to your library*, and 31 texts whose straight apostrophe is curly now.
- **A dimmed row's icon dims with its words (#2408),** by one modifier on seventeen buttons, on iPhone and iPad. Two of them are bordered, **Check Integrity** and **Index Now**, and it took the walk's pictures to find them. **The words didn't dim either:** iOS 27 turns them black at full strength and leaves the icon blue, so such a button looked ready to be touched. Both are 7F7F7F on white now, as the app's other dimmed rows are.
- **What the hidden look at the Mac found:** a title that isn't true, and the 56th text in its place (answer 1067). After **Index** failed on a volume that was open, its page said *Couldn’t Open This Volume*. It says *Couldn’t Index This Volume* there. And the page's message stood at its left, where a number had stood before it. It's in the middle now.
- **What the walk on the iPhone found besides, none of it with a new text:**
    - **A prominent button in a list had no icon to see.** iOS draws it in the button's own blue, so **Retry** and **Download Volume**, on a volume's page, and a section's **Read…** began with an empty place. The place measured one color in all its 8,125 pixels. In 1.1.1 too.
    - **What to do about a damaged index stood under up to a hundred red lines** in SQLite's words. It comes first now. The list stays, as the owner agreed, since it's there for a report. It couldn't be selected, so it couldn't be copied into one, and now it can.
    - **"Measuring…" went on** under *Could not measure storage*, with its spinner. It's left out then.
    - **At the largest text sizes *Add Documents* cut its message,** and the end is the part that says what to do: on an iPhone SE, *The app couldn’t read this volume’s documents f…*. It scrolls now, by the helper that the Mac's Corpus Browser had for itself.
    - **Four other pages needed nothing, and the row first said that they did.** The reader's page, a collection's preview, a search that failed and a Concordance draw the system's own page, which ran past the screen in the walk's pictures. A picture can't tell a page that is cut from one that can be dragged. The control in the row's own test failed, and a small app then measured it on iOS 26.3 and 27.0: the system's page leaves its icon out where it's short of room, and scrolls to its last word. So the four are as they were, and `PageMessageRoomTests` holds both kinds of page.
    - Where a page's own controls leave it no room, a message still can't be read: on an SE at that size, Search's leave a **Concordance** none at all. That's L200's.
- **The comma goes inside the mark after a name in Arabic or Hebrew (#2435),** as the issue has it.
- **Two more screens (the orchestrator, 14:31 UTC).** A Concordance that the index can't be read for says so, where it was blank under *0 occurrences*. Collocates already did, but for the first read after the damage, which told the reader that their words aren't in these results: one read beneath both took an error for the end of the list. And on the Mac, *No results* is gone from over the offer to download the search model. **It's gone from over a search that failed as well,** where it was just as wrong.
- **Six log lines gave a folder's path in public (the orchestrator, 15:03 UTC),** and on a Mac that has the account's name in it. They're private now, and `LoggedPathTests` reads every log line of the app and its shared code for the next one.
- **Three lists of a volume's documents, and a volume's page (the orchestrator, 14:54 UTC).** Each looked like a list with nothing in it when the index couldn't be read:
    - *Add Documents* ▸ **Browse** was blank. The Mac's Cross-Reference Graph ▸ **Browse Documents** said *No Documents. No documents were found for this volume in the index.* Both have a sentence of their own now, the 55th, and the graph's page has a title for it, *Couldn’t Read the Documents* (answer 983).
    - A section's page in the Mac's Corpus Browser said *This volume isn’t indexed yet.* It has the row that iPhone and iPad have had since #1301, with **Retry**.
    - On iPhone and iPad, a volume's page said *Failed to load volume structure.* over a damaged file. It says what the reader's page says, 20 or 21.
- **A volume that's on its way is not one that can't be opened.** Every page asks whether the volume is on the device before it reads its file, and keeps its own words for one that's downloading. A finished download is moved into its place whole, so no half of a file stands there.
- **Shown first** (decision 183). Each failure was made to happen on an iPhone 17 in the app before this and in this one, and the Mac's own in hidden copies there, and the screens were read side by side. An iPad Pro 13-inch had each of them in this app, and five in the one before it. An iPhone SE had the longest messages, at the usual and the largest text size. And 17 of the mends were switched off one at a time in one program on the Mac: with none off its 180 tests pass, and with any one off a test fails. The comma's test (#2435) was in a suite that this run had left out, so it was run by itself: it passes, and fails with the comma's mend off.
- **A scan fails on the next system sentence.** `SystemErrorTextTests` lists the 15 places that may read an error's own text, each with its reason, and holds every `LocalizedError` of the app's to be a `ReadableError`. `StraightApostropheTests` does the same for apostrophes, and found the last one itself.
- **Checked before the landing set:**
    - Every suite of the kit, in one program on the Mac: 4,528 tests in 537 suites. Two failed, in a suite that still expected an error's own text on the page. It's mended, with a test for the other case.
    - The iPhone 17's unit suites, by the types and files the row touches: 6,477 tests, of which two failed. One was the scrolling's control. The other was the rule for a kit suite's header, which one of the row's own suites lacked. Both are mended. **That list was made partly by hand, and it had holes,** so a second was made from the changed files' own types: 107 more of the app's suites, and 91 of the kit's that have parts only Xcode compiles. Of their 1,287 tests one is skipped, and the rest passed. So did the 166 tests about what changed after that.
    - The text and source scans, 227 tests with the kit's boundary rules among them.
    - UI suites, on the code that lands: 46 tests in 13 suites on an iPhone 17 under iOS 27.0, of which 44 passed, one is for an iPad alone and one failed; and 46 in 12 on an iPad Pro 13-inch under iPadOS 27.2, of which 45 passed and one failed. **Neither failure is this row's:**
        - `AnnotationsAxisBrowseTests.testAVolumeRowOpensItsLayerWithTheVolumeFirst`, on the iPhone, was the first test of a new installation. Its recording shows the Research Guide opening over its walk, which L186 found and L200 mends. It passed once another test had gone first.
        - `CollectionSettingsColumnTests.testATapOnANoteOrAHeadingOpensItsRowForTyping`, on the iPad, drags the preview once, and the drag ends as a fling. This time it moved the page by 491 points, and the heading passed the top. In L191's own runs, from the same place to a tenth of a point, it moved by 426 to 434, which leaves 14 to 22 points to spare. It passed twice by itself.
- **The landing set,** at `103c5901b` (tree `349213aff`) over `847e98ca7`, on December 30 from 03:53 to 04:26 UTC, all passing: `swift test`, 6,923 tests in 805 suites, and no proof written again; the unit target on an iPhone 17 under iOS 27.0, 10,962 tests in 1,391 suites, of which 10,945 passed, 17 were skipped and none failed; both apps built, with no warning but the two known ones; the eight hygiene checks; and 1.1.1 (1867) read back from the iPhone and iPad app, its widgets and the Mac app.
- **Not run:** a physical device, iOS 26, and VoiceOver by ear.
- **Not seen:** a reset's message on an iPhone SE, or at the largest text size on any iPhone; *Reset This Device*'s on the Mac; at the largest text size, *Check Integrity*'s list.
- **For the TestFlight notes:** *When something fails, such as a full disk or a dropped download, the app says what happened and what to do, in plain words.* And: *Erase Everything tells you if anything was left behind.*
- **For the owner's device pass:** on the phone, rename a small text file in Files so that it ends in `.fruscollection`, and open it: *This file isn’t a FRUS Explorer collection, or it’s damaged.* On the Mac, export research as JSON to `/System`: *The app can’t save in “System.” Choose another folder.* Most of the others need a full disk or a damaged index, and the looks have them.
- **Pictures it makes stale:** none to take again. `ipad/browse-annotations` has one apostrophe that is curly now.

**Found on the way, and row L210 takes both.** The owner's answer 984: "Yes, in this version / A piece of work of its own, right after L198 and in its session." No issue covers them. The places are in `L198-findings.md`.

1. **66 more reads in the index take an error for the end of the list,** or for *none*, in 59 functions of `IndexingPipeline.swift`. It's the fault #2083 mended in the cross-references' store, by one function that all its reads go through. The search itself is safe. *Read in the code.* Two of them were the Concordance's and the volumes' lists', and are mended here.
2. **43 reads in the app drop their error and go on with nothing.** Some are right. Others stand behind a page that a reader takes at its word: People, two of the analytics, Chronology, a volume's Sources, what an update left to review. *Read in the code, and not gone through one by one.*
- **Merged** as #2454, `a02a0f30`, a squash onto `7a9af69b` (#2453) at 05:33:08 UTC on 2026-12-30, by the orchestrator, from its head `503fb15c`, whose tree, `e60a18482`, it keeps; auto-merge was off, and it closed #2357, #2403, #2404, #2407, #2408 and #2435. A and B passed on that head, its one push. Its landing set ran at `103c5901`. Recorded by L197, at its head.

**L199. A search right after indexing** (#2410). Medium; shared code.
- **Searches get a connection of their own,** as the MATCH strip's counts have (`FTS5Store`'s). The handler that stops a cancelled search sits on today's (`SearchStatementStop`), and a connection has only one, so it moves with them.
- What a search must not miss on its own connection: a note saved a moment ago, and an index just replaced.
- **Shows:** a search sent during the grouping, timed before and after, on an iPhone simulator and in the check copy.

**L199's record, 2026-12-31.** Built on `claude/l199-a-search-right-after-indexing` from L210's head (`4f8afd6ab`), in L184's session and worktree. It landed with L195, in one pull request, on `claude/l195-working-corpora`, which took this branch's head `0410b4373` on 2026-12-31 (`6cfb1266a`). L196's head `e522e3bf1` was in it by then, with L194's, L210's and L193's code; L196's last head, `65f76402a`, came by a small merge of its own (`5faff7f8b`). Issue 2410, and the owner's answers 921 and 1076. Shared code, three files under `FRUSCoreKit/Search/`: `IndexingPipeline.swift`, `SearchService.swift` and `SearchService+Collocation.swift`. No index version, no table or column, no stored property, no iCloud change and no bundled file. One sentence of the app's has other words (decision 1851).

**Shown first** (decision 183), over L198's compiled kit and a clone of the full index:

- **A search sent while the app groups the index's people waited for all of it.** Sent 0.2 seconds into a grouping of 10.3, it answered after 11.4. With the grouping held half way, it never answered.
- **A connection of its own wouldn't have helped it.** The grouping and the search were two calls of one actor, and the grouping never pauses, so the search couldn't begin. A second pipeline over the same file answered in 0.87 seconds in the middle of three, where the same search takes 0.8 with nothing else going on.
- **A volume whose file is a link was indexed again at every launch.** The size of the link was compared with the size of the file.
- **On the Mac, Return on the words already searched did nothing,** under *Search Error* as well, which says to try again and has no button for it. In a hidden window with the app's two pieces, the field reported all eight Returns, and the search ran for the first alone.
- **On iPhone and iPad a second Return sent a search that was still running back to its beginning,** its first page gone. One for *=government* takes a minute.

**What it does now:**

- **A search doesn't wait for a grouping,** after a download, after a volume comes or goes, or after two people are joined or split. Nor does anything else Search shows: the count, the lines under the results, the facets, the tags' counts, the concordance, the collocates, the timeline and *Semantic matches*.
- **It finds what the reader has just written,** a note, a summary, a tag or a corrected type, and nothing of a volume they've just removed, even where a grouping stands before the write.
- **During a grouping it reads the people as they were grouped before,** and during a pass the documents as they come in, as always.
- **A cancelled search still stops,** and a question that has no stop is answered, as it was.
- **A linked file is indexed once.**
- **Return has one rule on every device:** it searches again for the words already searched, and leaves their search alone while it's under way. On iPhone and iPad a filter or an engine that has changed since counts as another search.

**Checked:**

- **The old behaviors put back.** 20 of them, one at a time, and tests fail for every one (18:06 to 18:30 UTC on 2026-12-31).
- **Return, on this Mac.** The Mac's own suite, 17 tests that the unit target doesn't compile, passes. With either of two old behaviors put back, it fails.
- **The same answers.** L184's 71 searches over the full index, both ways: 917,716 rows with the same order and scores, the same counts and first lines, and the same facets for the 12 that were asked for them.
- **Timed.** On the M5, a release build, over the full index, a search sent 0.2 seconds into a grouping of three seconds (7.4 the first time): *berlin airlift* 7.2 seconds before and 7 ms now, *treaty* 3.5 and 0.37, *government* 4.1 and 1.1. By themselves they take 6 ms, 0.34 and 1.1. **On an iPhone 17 simulator** (iOS 27.0), a debug build over the same index, where a grouping takes 5.3 seconds and took 9.9 the first time: *treaty* 10.0 seconds before and 0.41 now, *berlin airlift* 5.2 seconds and 40 ms. By themselves they take 0.34 seconds and 37 ms there.
- **Ordinary searches, by instructions.** Six of them take between 3.6% fewer and 0.4% more than put to the pipeline. The first list from a file nobody has read takes 1.5 to 1.7 seconds either way. The second connection takes 0.4 MB: 38.0 MB at the peak after a list, against 37.6.
- **The index's log.** Twenty volumes indexed again over the full index, in an iPhone's batches of 50: 28.1 and 29.0 seconds with no search going, 28.8 with one every two seconds, 31.0 with four a second, and 32.3 with one after another. The log at its longest was 6, 37, 66 and 71 MB. The merge that ends a whole library's pass is one write of 655 MB, as it always was, and the log is empty after it.
- **While developing:** every suite of the kit once, 4,785 tests, over `325270f56`. Six failed and none was this row's: four were L193's, which its branch had mended by then, and two were L195's, mended since. **The app's whole unit target once,** 11,521 tests on an iPhone 17 (iOS 27.0), over `15b552e05`: 21 failed, and none was this row's. Twenty are mended by the rows before it, whose last heads weren't in yet, and one was L195's, mended since. Both apps build with no warning.
- **The landing set, both rows together,** on `35e7b2193` over `65f76402a`, all passing (22:47 to 23:21 UTC on 2026-12-31): `swift test`, 7,198 tests in 840 suites; the unit target on an iPhone 17 under iOS 27.0, 11,530 tests in 1,466 suites, 17 of them skipped; both apps, with no new warning; and the repository's eight checks. No proof was written anew.
- **Not run:** a device, iOS 26, and the Mac app itself with a whole library.

**Found, and left:**

- **Browse, Corpus Analytics, word clouds, Chronology and a document's own page still wait for a grouping.** L213 has them.
- **A document opened from a search's results no longer waits while the panel beside them is counted.** Nobody had asked for it, and it was seen while L213 was written: in 1.1.1 both asked one pipeline. The document's first read came after 1.1 seconds for *treaty* and 4.0 for *government*, as long as the panel took, and comes in under a millisecond now.
- **One sentence of the app's stopped being true:** *Compact Database* said that you can't search while it runs. It was seen while L213 was written, and nobody had looked for it here. The owner answered "Yes, change it" (decision 1851), and it's mended in this row, on L195's branch (`325270f56`). An index of the whole series took 26 seconds to compact, and 144 searches were answered meanwhile, the slowest in 0.28 seconds.
- **In the first launch after an update that brings a new list of subjects,** a search by subject reads the old list's numbers until the launch comes to that pass. It was so in 1.1.1, by its code, and hasn't been seen.
- **L184's words sent in a launch's first moment** can't be lost: the Mac's Search window has no field until the index is open.

**For what comes next:**

- **For testers:** "After a download, or after you join two people, a search no longer waits a few seconds while the app groups the people in its index." And among the fixes: "On the Mac, Return searches again for the words you've already searched, after a Search Error for one. On any device, pressing Return again no longer sends a search that's still running back to its beginning."
- **For the owner's device pass:** in People, join two people, and search for *treaty* at once. Then save a note with a rare word in it, and search for that word.
- **Pictures it makes stale:** none.
- **`CLAUDE.md`:** one sentence on how a search reads, at the end of *Key Data Flows*' **Search** paragraph, on the owner's answer 1076 ("Add it"). The orchestrator wrote that commit, `c4cc0cd6d`, since the owner's word was given to it.
- **Owed:** the web edition's note, one for both rows, after the merge.
- **At the head (2026-12-31):** `v2` at `98e0b2a59` (#2468), merged from L196's tested head, which both sides hold, with no conflict; and on January 1 `v2` at `35ada8a42` (#2469), two documents. Outside the documents the tree is the tested one, `35e7b2193`.
- **Merged** as #2470, `5b3e01ee9`, a squash onto `35ada8a42` (#2469) at 00:35:11 UTC on 2027-01-01, by the orchestrator, from its head `d008d4e24`, whose tree, `9e2e2896c`, it keeps; auto-merge was off, and it closed #2410. A passed on that head, and B on the push before it, `cf20d6aa9`, in 64 minutes; only documents changed between the two. Its landing set ran at `35e7b2193`. Recorded by L209, at its head.
- **The analysis guide's second change merged after it,** as #2471, `cbdaaeb13`, a squash onto `5b3e01ee9` (#2470) at 01:48:59 UTC on 2027-01-01, by the orchestrator, on the owner's "Yes, merge", from its head `a72b8b971`, whose tree, `64ae08548`, it keeps; auto-merge was off, and it closed no issue. A and B passed on that head. Two documents. Recorded by L209, at its head.

**L200. Search's room, and three more on iPhone and iPad** (#2365, #2387, #2388, #2419, #2420). Medium, partly unknown.
- **Look again first** at #2365: its page has changed in six pull requests since it was seen.
- **Cause first** for #2387. #2243 is another band, and isn't this row's.
- **Asks the owner:** #2420, from pictures, since it changes how three screens open.

**L200's record, 2027-01-01.** Built on `claude/l200-searchs-room` from L194's `437042d37`, in L181's session and worktree, with L207's `f1bf83992` merged in on December 31 (`9e65ee3b9`), which holds L210, L193, L196, L199, L195 and L209, and its later heads on January 1, the last of them the pushed one, `ea90946d6` (`3da031efb`), with `v2` at `b49bb881c` in it. The owner's answers 1085 to 1089. Issues 2365, 2388, 2419 and 2420. 2387 stays open. Shared code: two files of `FRUSCoreKit` (`Search/SearchService.swift`, `Search/QueryInspection.swift`). No index version, no stored property, no iCloud change and no bundled file.

**Shown first:**

- **On an iPhone SE on its side no result could be read,** at any text size, while the line about iCloud showed. The rows over the results took 153 of the 179 points between the field and the tabs, and the line 53 more. From the second accessibility size up, the choice of *Keywords* or *Meaning* was behind the field and couldn't be tapped.
- **The strip under the buttons came 83 ms after the list** and moved the first result from 300 to 331 points. An iPhone 17, a search that comes with its words.
- **1.1.1 closes when the last document or heading of a collection is deleted,** by a swipe or in *Edit*, on an iPhone and an iPad, and so when it's the only one. The first of several is deleted as it should be, and so is a note block at the end. The deletion is saved first, so nothing else is lost: eight stores compared before, after and once opened again. The Mac's app stays open in each of the four cases tried: the only document, the last of three, and a heading and an empty note at the end, each by its row's trash, once.
- **In *Edit*, a visit's tiers slid aside four times a second while the app was indexing,** and a tier's *Delete* was gone 1.2 seconds after it began, in 1.1.1 too.
- **On the Mac, every row over the results sank by 58 points** when *Collocates* had nothing to list.

**What it does now:**

- **Search on a phone on its side** (1085): the choice and the buttons share a line, the line about iCloud is one line in every tab, and what stands over the results scrolls away with them. Once it has, the results have 200 points between the field and the line about iCloud on an iPhone SE at the standard text size, 134 at the third accessibility size and 106 at the largest. The field stays in the title's place under iOS 27. Under iOS 26 it stays while it's in use, and otherwise a pull at the top brings it back. Upright, the rows scroll only where they leave a result no room: on an SE, from the first accessibility size.
- **Turning the phone keeps the reader's place:** the result at the top, a concordance's line and how far it was moved aside, the collocates, and the Timeline's list. So does a document read with the phone turned. A reading that has to read the index again first is put back once its list is up. On an iPhone 17 at the standard text size, with 89 results, the list and the Concordance come back to the point, Collocates to within a row, and the Timeline to within two. At the third accessibility size each shows the same rows, to the pixel.
- **And it keeps what's open over the results.** On its side what stands over them is in the list, so a turn makes it anew, and four parts of it held something of their own: the sheet that the Meaning strip's ⓘ opens, the selection's last outcome, which VoiceOver would have said again, a search model's download, and what a search by meaning had found under a search that found nothing. The page holds all four now. 1.1.1 lost none of them, since nothing there moves.
- **The offer of the search model joins a download that Settings began,** and shows its progress. In 1.1.1 its button is still there meanwhile, and says that the model couldn't be downloaded (by the code; not run).
- **The strip's first line comes with the search,** from the code that makes the search's own expression, so the list arrives under it and stays.
- **The Lock Screen says *Volume 3 of 20*** (1088) while a queue is indexed, and nothing of it once indexing has stopped.
- **A visit's packet is a page of the visit's own sheet** (1086), called *Packet*, on iPhone and iPad. The Mac keeps its sheet.
- **An iPad says *Working on:* in a line over the results** (1087), in Search and in Browse, as an iPhone does. It was under the page's title, and while the tabs float iPadOS draws neither on Search or on Browse's lists. Browse's two columns have one line over both. A document opened in another tab keeps the question under its title. Seen on an iPad Pro 13-inch and an iPad mini: one line on every page of Browse, on its side and upright, at the standard text size and the largest. It costs 20 points.
- **A finger on that line stays on it.** In Browse it opened *People* when that row had been scrolled under the line: on an iPad mini each time, and on an iPhone 17 at the largest standard text size, where the line is the one 1.1.1 has. The line has a tap of its own now (`e553f0a2f`).
- **The last row of a collection is deleted, and the app goes on.** Each row reads its entry from the copy of the outline it was listed from, and the row is deleted once it has closed.
- **A list in *Edit* stays put while the app is indexing.** Research read the batch in its own body, so each step drew it and every sheet over it again. Now a modifier waits for the batch's end, and the two sheets that have *Edit* hold it themselves.
- **The note editor's list of projects stays open.** Opened from *All Notes* on an iPhone, it closed by itself about a second after it came up: three times of three in 1.1.1, and eight of eight here with its sheet where it was. That sheet hung on a section of the form, which hands it to its heading and to its row alike. It hangs on the row's button now, and stayed four times of four. The list of tags is the same view.
- ***No front matter* is a chip in *Narrowed by*** (1088), as a year is.
- **The Research Guide doesn't open by itself in a UI test** that doesn't ask for it (`FRUS_UI_TEST_SHOW_GUIDE`).

**Checked:**

- **By walks on simulators:** an iPhone SE and an iPhone 17 under iOS 27.0 at eight text sizes, an SE under iOS 26.5, and an iPad Pro 13-inch under 27.2, each beside the app as it was. The Mac in a hidden copy. On the SE with one, two and all of the lines that can stand over the results, at three text sizes in both positions, a scroll brings up a result each time.
- **The UI suites that reach what changed:** on an iPhone 17 under iOS 27.0, 107 tests of 25 suites: 93 passed, none failed, and 14 skipped, which are the iPad's own. On an iPad Pro 13-inch under 27.2, 118 tests of 29 suites: 107 passed, none failed, and 11 skipped: nine that are the iPhone's or another iPad's, and two whose lists are too short there to reach the banner. The suites whose rows name a smaller iPad ran there as well: the banner's on an iPad Pro 11-inch (7 of 7), and on an iPad mini under 27.0 the bar's overflow (4 of 4), the paged tab bar (2 of 2) and Browse's turn from one column to two (1 of 1). There this row's own test of *Working on:* failed, which is how the finger that goes through was found. With the mend, every scenario that shows the line passed on the mini, the 13-inch and the iPhone 17 (7 tests), and the app before it fails the mini's. And on both an iPhone SE and an iPhone 17, `SearchOnItsSideTests` (9), `SearchLayerBaseRowFitTests` (5), `MeaningStripFitTests` (6), `SearchActionsBarFitTests` (6), `ResultSelectionBarFitTests` (6) and `SearchHitAreaTests` (7), all passed.
- **Unit and kit, before the landing set:** the 509 suites that name what changed, 4,411 tests, in which six failed. Five read lines this row had moved, and pass since (`d1f988083`). The sixth was L207's, unsteady, and is mended in its own row. `swift test` whole: 7,234 tests, none failed.
- **The landing set,** at `1c4cca7d9` over `ea90946d6`, passed the first time: 7,234 package tests with none failed; 11,625 unit tests, of which 11,608 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones.
- **Not run:** a device. Under iOS 26 only Search on an iPhone SE's side was walked (26.5).
- **What this row's own runs found in it, and it mended:** where the rows scroll they stand in the list, and a list draws a glyph that names no font at the reader's own size, past the row's cap. So the Meaning row's glyph was 55 points wide at the largest text size, and on an iPhone SE its words took two lines; the row that names a held list had the same. `MeaningStripFitTests` found the first, and `SearchLayerBaseRowFitTests` asks for both now. And `SearchOnItsSideTests` read one result where any will do, with a finger that let go in motion: on an SE at the standard size the list ran on past that one. `f74cc001e`. And its own test of *Working on:* failed on an iPad mini, for a reason that wasn't so: XCTest called the line not hittable, with only a row under it. Looking into that found the finger that goes through.
- **Read whole by the orchestrator** at `7a77c67c2`. It found one thing: turning the phone lost the reader's place in the results. Mended in `50c2223ef`, and for the three readings beside the list, and what a turn makes anew, in the commits up to `de97e4247`.

**Found, and left:**

- **2387, the empty band on an iPad, never showed:** about 28 launches under iPadOS 27.2 in Windowed Apps, opened on Search and by T4's own steps. Eight of them were the app as it was before this row, with a project that has a question. The band stood where the title and the question have their room, and this row takes the question out of the bar on that page. Whether that ends it can't be shown, so it stays open.
- **Three switches of *Search Scope*, and a project's scope, light the *Filters* button and have no chip.**
- **Other bars that stand over a list weren't tried for a finger that goes through:** the breadcrumbs', the line over *Working Corpora*, and the bars at the foot of a few sheets. Search's own rows over its results let none through on an iPhone 17.
- **The steps that about a dozen UI suites have for closing the guide are needless now.** They do no harm.
- **The first page a new simulator pushes takes 3 to 6 seconds,** whichever page it is and in the older app too, so a walk shouldn't time that one.
- **On its side a label over the results is drawn as a list draws one:** the icon of *Visualize in Corpus Analytics* is a little larger, and its words begin 16 points further in. The owner's pictures for 1085 had it so.

**For what comes next:**

- **For testers, as the owner approved it** (1117, "Yes, as written"), on iPhone and iPad: "Turn your iPhone on its side in Search, and the results have the page: what stands over them scrolls away, and you keep your place. A visit's packet is the next page of the visit, with an arrow back. While you index several volumes, the Lock Screen says which one it's on, such as *Volume 3 of 20*. On an iPad, the question you're working on stands over Search's results and over Browse."
- **The crash goes under fixes, with no words of its own,** since the owner has every fix in one line.
- **For the owner's device pass:** turn an iPhone on its side in Search, scroll, and turn it back; open a visit's packet and go back; delete the last document of a collection by a swipe; and look at the Lock Screen while a few volumes are indexed.
- **Pictures it makes stale:** eight of the iPad's in the manual, six of Search and two of the packet, and the 31 that L186 had dated already. *Stale since L200*, in `Docs/screenshots/README.md`, has them, with the store's four frames.
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-01):** `v2` at `f174afe6e` (#2474), merged as `e1fcbe066` from L207's pushed head, `ea90946d6`, which both sides hold, with no conflict. Outside the documents the tree is the tested one.
- **Merged** as #2475, `6376c0f1f`, a squash onto `f174afe6e` (#2474) at 12:24:14 UTC on 2027-01-01, by the orchestrator, from its head `8790b6a79`, whose tree, `4e6155f1a`, it keeps; auto-merge was off, and it closed #2365, #2388, #2419 and #2420. A passed. GitHub had no machine for B, so it was merged on the Mac's landing set, by answer 648. That set ran at `1c4cca7d9`: 7,234 package tests in 40 targets with none failed, and 11,625 unit tests, of which 11,608 passed, none failed and 17 were skipped, with no new warning. Recorded by L201, at its head.

**L205. A new volume on the Office's own day** (answer 933, "List and announce it"). Medium; shared code.
- The app reads GitHub's list of files at each launch, and finds a new volume there. No screen shows it. This row lists it from the day the Office gives in the file, and says so in Browse. It changes D-1 of `New-Volume-Release-Plan.md`, decision 849 and answer 557.
- What the device has learned of a volume is kept, and read first at the next launch, so that it isn't taken for a side-loaded one.
- **What isn't there yet is said on the volume's page:** its place on the maps, search by meaning, its subjects.
- **When it lands, §2's row for a new volume and §3's path B change with it.**
- **Asks the owner:** the note in Browse, the line on the page, the counts, the Privacy Policy's clause, and what the website's Support page tells readers of the versions before.

**L205's record, 2026-12-29.** Built on `claude/l205-a-new-volume-on-its-day` from L188's tested head, `0ecaaebf8`, in its own session. It goes in with L211, in one pull request, from `claude/l211-a-new-chapter-on-its-day`, after L197's tested head, `59a3e0f53`, was merged into that branch on December 30 (`c72077572`). The owner's answer 933, "List and announce it", and 988 to 994. Shared code. No index version, no stored property and no iCloud change, and no bundled file changes.

**What a reader meets, with Volume XVI of 1981–1988,** which the Office published on September 18, 2026, in an app made before it:

| | 1.1.1 | This version |
|---|---|---|
| The day before | Nothing | Nothing, though the file has been there for eight days |
| The day | Nothing | *New in the series* in Browse, with the volume's title and its day, and **View Volume** |
| The volume | In no list, until an update of the app | In every list and count, from midnight in Washington. It's downloaded, searched, cited and exported as any volume is |
| Its page | | A line says what waits for an update: meaning searches, Series Maps and Subjects |
| The next launch, with no network | | The same. The app keeps what it read |
| A reader who had added the file by hand | *Side-loaded*, and its citations have no link | It's the Office's volume. Their copy and their work stay |
| An update that brings the volume's data | It's a volume like the others | The same, and it's indexed once more by itself, once |

- **How many places ask which volumes there are:** outside the store, 51 had each written `diffResult?.known ?? bundledEntries`, in 35 files, and twelve more read the bundled list alone. All but three now read one of the store's lists: `catalogueEntries` for what the app offers, `citableEntries` for what a citation can name, `browsableEntries` for those with the reader's own files. The three that keep the bundled list speak of data that ships with the app, and a test names each with its reason.
- **What the app asks for:** GitHub's list, as before, and the beginning of each new file, once for each copy of it: about 8 KB for half of the 553 files, 441 KB at most. A file that names another volume, has no title, gives no day or can't be read is not listed, and isn't asked for again until it changes. Where the network or the host fails, the next read of the list asks again.
- **The day,** counted over the 553 files (`e971439bc`): 86 give a day, 466 a year alone, and one nothing. The three volumes since August 2025 each gave their day from the first complete file, which landed one, two and nine days ahead of it.
- **What a new volume doesn't have yet costs no failed request.** The app asks for a volume's match file only where its own list of them has one.
- **An export's claim to the whole series** was wrong for days in 1.1 and 1.1.1: it stopped when a file landed, not when the volume came out. A file that waits for its day isn't a published volume now.
- **Found on the way, and mended here,** since the lines were this row's to change: with no network, a cross-reference graph took every volume for one that isn't downloaded. Two places had fallen back to an empty list where the other 49 had the bundled one (`DocumentView.downloadedVolumeIds`, and the iPad's graph window).
- **A reader who had added a volume's file by hand before any version knew it** gets it indexed once more too, when a version covers it. The file's own record, beside it, is what says so.
- **Volume XVI's own people are linked by name today,** since the Office's register has no list of them yet. So nothing on that count changes for it.
- **Asked of the owner:** part 1 (988) and part 2 (989) of `L205-page.md`, both as drawn, part 3 (990), "Yes to all", part 4 (991), "Yes to both", part 5 (992), "Yes, put it up now", and the two sentences for a file with no day (993), "Yes". Announcing chapters (994) is "Yes, in this version": it's row L211, in the same session. The second page: the manuals' text (1001), with one sentence in the owner's own words, and the watch's two sentences, on release day (1002), "Yes".
- **Shown running, against the Office's own repository,** in simulators whose clock the walk set, with Volume XVI taken out of the bundled list. On an iPad Pro 13 (iOS 27.2) and an iPhone 17 (iOS 27.0): the day before, the day, a download, the index, a document read and cited, a keyword search, a collection, a launch with no network, a version that has the volume, and a copy the reader had added by hand. The collection was exported as a web page on the iPad alone. The web page carries the volume's citation and its documents' links to history.state.gov. On the Mac, in a hidden copy: the note, and the volume's page with and without the file. The note and the page were read at four text sizes, on an iPhone SE, an iPhone 17 and an iPad.
- **Checked, while developing, both rows together:** 6,984 package tests, all passed. 7,782 unit tests in the 918 suites that the change can reach: 7,770 passed, 12 skipped, none failed. `NewVolumeNoteTests`, four UI tests, on an iPhone and an iPad. Eight suites of Browse beside it on each device, nine in all: every test passed in the end (the next point).
- **The landing set, both rows together,** passed whole at `48f7f25b7`, over L197's tested `59a3e0f53` (10:17 UTC on December 30): 6,984 package tests in 811 suites, 11,081 unit tests in 1,402 suites (11,064 passed, 17 skipped, none failed), both builds, hygiene 8 of 8.
- **What the runs found:**
  - **Two sentences could have shown two periods,** where a volume's title ends in one. No title that ships does. They set their mark as every other sentence that quotes a name does now.
  - **At the largest text size, *View Volume* took two centered lines** under text that starts at the left, on an iPhone SE. So did *Open Search* on an iPad, in 1.1.1's own note. Both start at the left now.
  - **The app's guide opens over the screen at a device's first index,** and took the taps of the new suite, and of `AnnotationsAxisBrowseTests` on a fresh install. Both wait it out.
  - **One lookup had a regex literal with three quotation marks in it,** which put two source scans out of step for the rest of the file. It's written without one. Nothing else in the app's code had to change.
- **What the walk can't show:** an app that really is older. It takes the volume out of the bundled list alone, so the data files of the version it runs still have its 88 documents and its annotations. A reader's older app shows no count and no *Editors’ Annotations* for it.
- **For testers:** "When the Office of the Historian publishes a volume, the app lists it that day, and Browse tells you. You don't have to wait for an update."
- **For the owner's device pass:** nothing to try by hand until the Office publishes a volume. On that day, open the app and look at the top of Browse.
- **Pictures it makes stale, for T5:** seven, each by one line at its top. `people-list` and `person-analytics-network` in `ipad/` and `macos/`, and `person-analytics-trends` in `macos/`, by the sentence on how many volumes tag their people. `topic-index` in `ipad/` and `macos/`, by the one on what the subject counts describe. None is on the website or among the App Store's uploaded pictures. The ledger has them.
- **Owed:** the web edition's note, after the merge.
- **Found, and row L210 takes both** (the orchestrator, 2026-12-30): the reader's *Not in Your Copy* page (row L133) goes back to **Update Volume** when an update fails, and doesn't say why. The volume's page says why, with **Retry** (L198, and L211 for a chapter). It was so before this row. And between a failed attempt and the next one (5 seconds, then 10) no screen says that a download goes on: its button comes back for that long.
- **For this version's submission:** a sentence for Apple's reviewers, in both platforms' notes, after the one that names where the volumes come from: "When that repository's list names a volume newer than this version of the app, or shows a change in one that comes out in parts, the app reads the beginning of its file, and tells the reader from the day the Office publishes the volume or the chapter." `python3 ~/Library/Caches/FRUS-Explorer/l205/tools/listing.py <worktree>` puts it in and makes the paste files. The iPhone's and iPad's notes come to 3,740 of Apple's 4,000 bytes with it, and the Mac's to 3,849.
- **For this version's release day, with the owner's word:** four texts change together, each approved word for word on 2026-12-29. The four scripts below were run on a copy of `v2` at `99b7fc60` with these rows in it, and each did what it says. Copies are in the orchestrator's shared notes, in `tools/L205-release-day`.
  1. **The Privacy Policy's two sentences, and its date** (answer 991; L211 makes the second true). They wait in the header comment of `Docs/Privacy-Policy.md`, which the website's page leaves out.
     - At the end of *The list of published volumes*: "If the app stays open, or opened offline, it asks again later, at most once a day."
     - At the end of *Volumes*: "It reads the beginning of a file by itself when the list names a volume newer than your version of the app, or when a volume that comes out in parts has changed. That gives it the title, the editors, and the day the Office publishes the volume or its new chapter."
     - `python3 ~/Library/Caches/FRUS-Explorer/l205/tools/privacy.py <worktree> "Month D, YYYY"` puts them in with the day, adds what each rests on to the table in `Docs/Website/README.md`, and makes the website's page and its paste file. Then the live page.
  2. **The Support page's first sentence on a new volume** (answer 992), in both copies: "The app lists it on the day the Office publishes it, and Browse tells you. In version 1.1.1 or earlier, a new volume comes with an update of the app." `python3 ~/Library/Caches/FRUS-Explorer/l205/tools/support.py <worktree> release` changes it in both, and makes the paste file. Then the live page.
  3. **The corpus watch's two sentences on a new volume** (answer 1002), and 4. below: `python3 ~/Library/Caches/FRUS-Explorer/l205/tools/watch.py <worktree>` changes both in `tools/corpus-watch/wording.py`, with a check of each case in `selftest.py`, and runs it: 4,069 checks passed on a copy.
     - For a reader of the app, today: "nothing yet. The app’s list of volumes is built in, so a new volume waits for the app’s next version." Then: "the app lists it from the Office’s date, with no match by meaning, no place on the maps, and no subjects until the app’s next version. Readers of 1.1.1 or earlier see it once they update."
     - What the app owes, today: "a release that adds it, starting now, by path B of …" Then: "first, a reading of the file as readers’ apps will show it, before the Office’s date. Then a release that adds its data, by path B of …"
  4. **Its two sentences on a new chapter** (row L211, answer 1010), only where a chapter came out in a volume the Office publishes in parts. Documents added any other way keep today's words.
     - For a reader of the app, today: "*Check for Corrections* offers the new file. Once they update the volume, …" Then: "Browse names the chapter from the Office’s date, and offers the update. In 1.1.1 or earlier, *Check for Corrections* offers it. Once they update the volume, …" The rest is as today.
     - What the app owes, today: "a release that takes them in, starting now, by path A of …" Then: "first, a reading of the file as readers’ apps will show it, before the Office’s date. Then a release that takes them in, by path A of …"
- **Merged** as #2456, `d0a9d81b`, a squash onto `99b7fc60` (#2455) at 11:41:50 UTC on 2026-12-30, by the orchestrator, from its head `b7c1738b`, whose tree, `c5d901e7b`, it keeps; auto-merge was off, and it closed no issue, since both rows came from the owner's answers, 933 and 994. A and B passed on that head. Its landing set ran at `48f7f25b`. Recorded by L192, at its head.

**L207. Seven highlight colors, and a name for each** (answer 963, on the owner's own request of December 28). Medium; shared code.
- Purple, teal and gray join yellow, green, blue and pink, and a reader can name each color.
- **It stores the names in one new field that syncs,** which goes in L193's iCloud deploy.
- Before L201 and L202, which measure what it draws.
- **Asks the owner:** how seven dots fit in an iPhone's menu, and its words.

**L207's record, 2027-01-01.** Built on `claude/l207-seven-highlight-colors` from L193's head (`05292c824`), in L197's session and worktree, and merged with L209's head twice, which holds every row before it: `f1bf83992` with its `5ff001d8f`, and `6e0dbce4d` with its `f44cf092f`, which has L195's tested head in it. The owner's answers 963, 1058 to 1064, 1074, 1084, 1098, and 1099. Shared code: fourteen files of `FRUSCoreKit`, one of them new (`ReaderPrinting.swift`). No index version and no bundled file. **One stored property, `SyncedPreferences.highlightNamesJSON`,** in the one iCloud deploy with L193's.

**Shown first, in 1.1.1:**

- **A color's list in Research could show none of that color.** A document's row has its three newest passages, of any color.
- **On the Mac a blue dot can't be seen in a chosen row,** which is blue too.
- **In Word a quotation's bar was always gray,** though both manuals say that an export gives it its highlight's color, and blue came out as cyan, which is nearer the app's new teal than its blue.
- **A tap where two highlights overlap was on the older,** whichever color was on top.
- **On the Mac, *File ▸ Print…* printed a document without its highlights.** WebKit leaves what the CSS Custom Highlight API draws off the paper. A page with twelve highlights had 0 pixels of any of their colors in the PDF.
- **A document read in the dark printed in a pale gray,** 2.05 to 1 on white, and its dateline at 1.50. WebKit leaves out the dark background and prints the light text nearly as it is. Found while the first was being mended.
- **A footnote's card left open printed over the text.** Found the same way.
- **A document printed while its images were still coming had none of them on paper:** 0 of the 4 charts of `frus1977-80v04` d95. The orchestrator asked for that moment. The panel waits for them now, and for the highlights, which the reader paints once a page has loaded.
- **A color that a version doesn't know wasn't painted on the page, and was yellow in the lists.** So a passage highlighted in purple on an updated iPhone looks unmarked on an iPad with 1.1.1. The manuals say so.

**What it does now:**

- **Seven colors.** Purple, teal, and gray stand apart from the first four and from the amber of a passage that needs review, on the page and in an editorial note, light and dark, for a reader who sees every color and for one who can't see red or green. With *Differentiate Without Color*, each color but gray has a line of its own under the words.
- **A name of the reader's own for each,** given in *Settings ▸ Research ▸ Highlight Colors* or with *Rename* on the color in Research. It shows wherever the color does, and VoiceOver says both where there's only a dot. No export prints one.
- **On iPhone and iPad the menu over a selection has two dots and *Highlight*.** The Mac's bar has seven, *Document ▸ Highlight Selection* has all seven by name, and ⇧⌘H is on the color used last.
- **A tap on a highlight opens its card:** the color's name, the seven colors, and *Remove Highlight*.
- **Every export paints with the reader's own tints,** Word's by shading, and a quotation's bar has the color at full strength.
- **On the Mac, *File ▸ Print…* prints the highlights in their colors** (answer 1084), with black words over them and with the lines where *Differentiate Without Color* is on. **It always prints in light mode** (answer 1098), so a document read in the dark prints exactly as in the light, and a note's open card stays off the paper. A copy of the page prints, which only paper shows and which goes once the panel has closed, so the page keeps its place, a selection, its highlights and a tap on one, while the panel is open too. A document printed the moment it opens has its charts and its highlights as well. **No iPhone or iPad prints a document.**

**Checked:**

- **Before any build:** every changed file type-checks on both platforms, and every suite against the sources. The reader page's eight pins and the script's were worked out from the source, by a reading that gives the old ones exactly (`l207/tools/headpins.py`), and so were the bytes each exported page and Word file gains (`exportbytes.py`): 490, 337 and 337 for the three pages, and 256 for the package. WebKit drew the page and an exported page from the code as written, with no window. In five cases of overlapping highlights the color it paints on top is the one the script takes. And a small program with the real menu, card and anchor over the reader's page, hidden, showed that the dots keep their colors in the Mac's menu, that ⇧⌘H moves to the color used last, and that the card points at the letter that was clicked (23 checks, all right). **Printing** was run in such a program too, by the app's own code, with the print panel answered and never shown: 32 checks, all right, over a real document. Its paper was read from the PDF's pixels: of each color 0 before, and from 10,674 of gray to 30,447 of green after. A page with no highlights and one with a figure print pixel for pixel as they did.
- **While developing,** on `6e0dbce4d` and the commits after it. Every suite of the kit, 4,813 tests in 572 suites: the only failures were the four export pins that waited for this run, each at the size worked out (55,471, 36,183 and 35,481 bytes for the pages, and 49,994 for the Word package). 309 tests that read the sources. 135 of the app's tests on the Mac, and 4,679 on an iPhone 17 (iOS 27.0). Two failed by the test's own fault and were put right: one of this row's, and one that read an alert up to the next alert in the file, which this row had taken away. A third read test data that is in no branch. The edit menu's six UI tests and L192's, on the iPhone 17 and an iPad Pro 13-inch (27.2), 7 of 7 on each. **34 mistakes put back one at a time, and each was caught,** one of them only once its test had been mended. Four walks of a hidden Mac copy, 77 checks, all right, with what it printed read from the PDFs' pixels. And one collection with all seven colors as a Word file, a web page and a PDF.
- **Looked at:** every picture, on the iPhone 17, an iPhone SE, the iPad and the Mac, from the usual text size to the largest, in light and dark. **That found what no test had.** The 27 systems leave a menu item's picture out unless the app asks for it, so *Highlight Selection* had no dots in an iPad's menu bar, nor, by AppKit's own header, on a Mac with macOS 27. At the largest size on an iPhone SE the count beside a color's name broke *Policy* and *Letters* in two. Once the dots were asked for, the iPad's menu bar drew them in black, since it fills a system symbol with the menu's ink: they're drawn as pictures now. And behind the edit menu's › on an iPhone, at an accessibility size, iOS leaves the pictures out, so the two untitled dots were two blank rows (1.1.1 has four, by its code): each has its name there now, from iOS 27 on. Each form was seen once in one build before one was kept.
- **The landing set,** on `c3e45d86a` over `f44cf092f` (05:50 to 06:30 UTC on January 1): `swift test`, 7,233 tests in 844 suites, none failed; the unit target on an iPhone 17 under iOS 27.0, 11,596 tests in 1,475 suites, 17 skipped and one failed; both apps, with no new warning; and the repository's eight checks. **The one that failed is a test of this row's, and the fault was the test's:** it reads the page beside its paper copy. It had passed in its first large run, and then failed in the next two, L200's and this one. L200 repeated it by itself on an idle iPhone 17, and it failed in ten runs of twenty. The page said that it was at the top, before any copy was made, or it had said 40 and didn't stay as it was. The test scrolled with the page's own script straight after the load, and until the scroll view has made such a scroll, it can put the page back. `6867e36ba` mends the test alone: it scrolls in the scroll view, where a finger does, and waits until the two agree. The orchestrator merges once that suite has passed twenty times by itself.
- **Not run:** a device, and iOS 26. **Not seen:** an iPad's menu bar in the dark. L216, which has this row in it, looks at the last two.

**Found, and left:**

- **An import doesn't bring a moved passage's new color** to a library that has the passage. A highlight has no date of change, so the library's copy stays, as it does for a highlight confirmed after an update. iCloud brings it.
- **Without red, today's green looks like the amber of a passage that needs review** (1.0 to 1.4 apart). It's so in 1.1.1. The banner over the page says that something needs review.
- **On an iPad at the largest text size, a collection's *Contents* column breaks nearly every word,** since it's as narrow as at any other size. Seen behind the passages sheet. Not this row's.
- **On paper a chart's heading can stand at the foot of a page, with its chart on the next** (`frus1977-80v04` d95, *Chart 2* and *Chart 3*). In 1.1.1 too.

**For what comes next:**

- **For testers** (approved, answer 1064), on iPhone and iPad: "Highlights have seven colors, and you can give each a name of your own, such as Policy, in Settings ▸ Highlight Colors or by touching and holding the color in Research. The menu over a selection starts with the two colors you used last, and Highlight lists all seven." On the Mac: "Highlights have seven colors, and you can give each a name of your own, such as Policy, in Settings ▸ Highlight Colors or by right-clicking the color in Research. ⇧⌘H highlights in the color you used last." And for printing (approved, answer 1099): "File ▸ Print… always prints a document in light mode, with your highlights in their colors."
- **For the release day,** each for the owner's word then: both Quick Starts' "four color dots", the website's copies of them, the tour's "highlighting in four colors", and the marketing frames' "Highlights come in four colors" (`tools/marketing/shots.json`, three lines, and `Planning/Launch-Marketing-Kit-2026-10-13.md`). **And one the page didn't have:** the Privacy Policy lists what syncs through iCloud under *Your research*, and says that the app's settings sync only if you turn that on. The names of the colors are given in Settings and sync all the same. **The owner's words, answer 1083:** "Notes, highlights and the names you give their colors, tags, collections and the collection templates you save, projects, …" (`Docs/Privacy-Policy.md`, line 35, and `Docs/Website/privacy.html`). It goes in on the release day, and not from this row.
- **For the owner's device pass:** highlight in teal from *Highlight*; name a color on the iPhone and find the name on the iPad; and turn on *Differentiate Without Color*.
- **Pictures it makes stale:** one, `macos/settings-working-corpora-combine`, which is stale already.
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-01):** `v2` at `b49bb881c` (#2473), merged as `1cef56b0c` from L209's tested head, `f44cf092f`, which both sides hold, with no conflict. Outside the documents the tree is the tested one, `c3e45d86a`, but for the one test that `6867e36ba` mends.
- **Merged** as #2474, `f174afe6e`, a squash onto `b49bb881c` (#2473) at 07:41:39 UTC on 2027-01-01, by the orchestrator, from its head `ea90946d6`, whose tree, `6c8e12983`, it keeps; auto-merge was off, and it closed no issue. A passed, and B in an hour, both on its one push. Its landing set ran at `c3e45d86a`: 7,233 package tests with none failed, and 11,596 unit tests with one failed, the unsteady `thePageStaysAsItWas()`. That test was mended after it, and its suite ran 880 repetitions on `ea90946d6` with none failed. Recorded by L200, at its head.

**L210. A read of the index that fails says so** (answer 984). Medium; shared code.
- L198 read in the code that a failed read often looks like one that found nothing: 66 reads in the index take an error for the end of the list, and 43 in the app's pages drop it. It takes a damaged index or a failing disk, so it's rare. 1.1.1 has it too.
- **The worst run inside a volume's store pass.** If one stops early, some of the volume's cross-references stay unresolved, and the volume is marked finished.
- It mends the 66, fifteen more of the kind in the files beside them, and those of the 43 that would tell the reader something untrue. A cancelled search says nothing, as now.
- **No file is made of a collection that the app couldn't read whole** (answer 1069, with nine new texts). Today one is made with parts missing, and it says that the collection has nothing there.
- **A project no longer forgets the suggestions its reader dismissed** (answer 1068, "Mend both"). Opening it makes *Suggested Next* again from this device's index, and deletes what isn't found there this time, dismissed ones too. The deletion syncs. It takes a failed read, or only a device that hasn't indexed the project's volumes. A suggestion goes only when the documents that led to it could be looked at again, and a dismissal is never forgotten.
- Built by L198's session, which has the harness that damages an index on purpose. Before L204, which opens the same file. No index version.
- **Asks the owner:** its sentences, in the form they've approved.

**L210's record, 2026-12-31.** Built on `claude/l210-a-read-that-fails` from L205's and L211's head, `b7c1738b0`, with L194's `a29c056ba` merged, which holds L192, L190 and L208 (`d97c301a7` and `49714ec95`). No issue. The owner's answers 984 ("Yes, in this version"), 1068 ("Mend both") and 1069 ("As written"). Shared code, both apps' screens, both manuals. No index version, bundled file, stored property or iCloud schema changes.

- **The fault.** SQLite ends a statement with one code when it has no more rows, and with others when it can't read the next one. 83 places took them all for the end. A page that couldn't be read then made a volume with no sources, a person nobody mentions, or a day on which nothing happened. Each store of the index has one step now, which throws (decision 1795), and `RawStepScanTests` fails on the next statement that is stepped by itself.
- **What a reader meets:** 27 places. 26 say what couldn't be read, where they said that there was nothing, or nothing at all. The other goes by what the app knows of the volume. Nine sentences are new, all the owner's (1069). **Ten of the places weren't on the owner's page:** seven were found when the app's dropped errors were gone through one by one, two by the walk on an iPhone, and one at the merge with L194. None needed a new sentence: each has one that the owner had approved for the same thing (decision 1797). The table is below, every read in it.
- **A volume isn't finished that couldn't be read back.** A pass stores a volume's page links and then settles each one from the volume's pages. Where those couldn't be read it stored a part of them, or none, and marked the volume as finished, so nothing ever indexed it again. It stops now, and the volume is in *Needs Attention*, with its amber mark, until it's indexed again. Five writes of the same passes were lost in the same way.
- **Suggested Next (66).** The leads sync, and each device ranks over its own index alone. One that wasn't found again was deleted whatever the reason. So an index that couldn't be read emptied the list on every device, and so did a phone without the project's volumes, each time the project was opened there. A dismissal went with it, and the document came back as a new lead. Now a dismissed lead stays. Another goes only where this device could judge it: **its own volume is in this index, whole, and so is each of the project's documents that led to it, and each was read.** The first of these is the row's own addition to the answer's words (decision 1799): every candidate comes from this device's index, so a lead in a volume that isn't in it can't be found again here, and without the condition a phone would still have deleted a Mac's list.
- **The reader's oldest tags.** Versions before the tag model kept a document's tags in the index alone. A launch copies them into the model once, notes that it has, and then sweeps the index. A copy that couldn't read the index was noted as done too, and the sweep took the only ones there were. Found on the way. Everyone who had such tags was moved long ago, so no reader is known to have lost any.
- **A collection isn't made of what could be read (65),** and no packet of an Archives Visit is. The preview has **Retry**: until now it was made again only by an edit.
- **An index from an earlier version isn't a damaged one** (decision 1796). A host can open one to read it, and what it hasn't got is still "none."
- **Match Files, and Meaning Search beside it,** said *Not available* until a launch had loaded its files. It was worse than L198 saw: nothing read the section again, so it said so for as long as the page was open. Each has a spinner until then, with no new words. **How long a launch takes to load them:** 0.11 to 0.19 seconds after it lets the reader in, 0.13 on average, over 92 launches of an iPhone 17 simulator, the first after an install no slower than the rest. So the spinner is hardly seen. What stood there before was: opened in that moment, the page went on saying *Not available*, 12 seconds later and until it was opened again.
- **Two from L205's walk.** *Not in Your Copy* says why an update failed, with **Retry**, as the volume's page does. And a volume whose attempt has failed is still in the queue for the 5 or 10 seconds before the next one, so no page offers to download it meanwhile. Where the device had gone offline by the last failure, nothing said that the volume had left the queue, and its page went on saying that it was downloading. That was in the same function, and is mended with it.
- **The walk found what the tests had missed.** A volume's list of persons, or of sources, whose table can't be read said *Not Indexed Yet* on its own page, with **Index Now**. The page asks the index first whether it has the list, and took a failure for no, so the approved sentence behind it could never be read. The tests drew each list by itself; they draw the page now. The same question stood behind a chapter, a volume's page on the Mac and the volumes in Volumes & Storage: what the app knows of the volume stands there now (decision 1808).
- **The four rows before it were gone through for the same fault** when they were merged. Two reads of L194's hid it. One matters: a table of people saved from Person Analytics ends with the address of each person's entry, and where those couldn't be read it was saved with that column empty, under a method that says what the column gives. No file is made now, and the page says that the app couldn't read the people (decision 1807).
- **A read that is passed over leaves a line in the log,** with the error's domain and code, and what the app was doing.
- **Shown first** (decision 183), in the kit: `UnreadIndexTests` asks 123 questions of the index's readers, each over a copy with one table ruined. On L194's head, 100 of them hid the failure, 99 by saying that there was nothing and one by giving a part, and 23 threw already. The pass over a volume whose pages can't be read back said that it had finished, with its page link unresolved. Here all 123 throw, and that volume is left unfinished. **In the app,** a throwaway stage wrote over the first page of one table of the app's own index while it ran, as a disk that fails leaves it, and put it back when the walk asked: 31 places on an iPhone 17 and an iPad Pro 13-inch, L194's head and this one. Each says what failed, where L194's said that there was nothing. **Retry** brought each list back once its table was sound. The messages were looked at up to the largest text size. Each failure leaves a line in the log, such as *Reading the people failed: SQLite 11*, where L194's left none. **On the Mac,** in a hidden copy with nothing on the owner's display, 23 pages were looked at, and all but one were reached: the same there. L194's showed *Abbreviations* as a blank page, and exported a collection whose dates couldn't be read as *Export Complete*, a PDF without them. The one is the page behind Research's *Changed by an update*, which the tool that drives the copy didn't open. Its row stands in the sidebar now, where L194's had none, and the page is the one looked at on the iPad. **Retry** was pressed on eight of the Mac's pages and brought each back. On six others it stands where the tool couldn't press it, so there it was only looked at. A click on the same kind of button in a list's row, **Add the 60 citing documents…**, was taken.
- **What it costs:** nothing that shows. A Release build of the kit read the whole index at version 81, 321,749 documents, eight times by turns, L194's head and this one, on the owner's Mac. The middle of seven passes, before and after: `allDocumentRowidKeys` 20.9 and 20.7 ms; `allDocumentDates` 60.7 and 60.9; `allDocumentKeysWithDates` 113.2 and 114.3; every dated document from 1861 to 1992, 152.4 and 152.1; `datesByDocumentKey` for 2,000 documents, 5.1 and 5.2. In instructions, which don't move with what else the Mac is doing, the most any of them grew is 0.15%.
- **Checked before the landing set:** the kit's suites by themselves, 4,691 tests in 559 suites; the 212 text scans, of which one failed, on a comment that named a caller this row had moved; and the app's changed suites on the Mac, of which two failed. One read 700 characters of a function that now takes 713. The other was this row's own, and worth the telling: it opened the index in a way that couldn't read the sound one either, so its half over a damaged index had passed for the wrong reason. The app's code was right, and the test names the failure it wants now. **The whole unit target on an iPhone 17,** 11,323 tests in 1,440 suites: 11,303 passed, 17 were skipped, as they are wherever the files they need aren't given, and three failed. Each of those reads the app's source, and pinned the shape of a line that this row had changed, while the rule behind it held: a visit's derivation that a newer one has replaced writes nothing, a failed send to Zotero offers the file, and the places that log an error's own text only grow fewer. They read the rule now, and passed when they ran again, on the Mac, with the scans. **13 UI suites on the iPhone,** 45 tests passed and 6 skipped, **and 6 on the iPad,** 16 passed, each with the counts that `ui-tests.md` gives. By hand: every string of a test that quotes a changed line was looked up (`litcheck.py`), and five suites were brought to the new text.
- **What can't be made to happen:** an index that fails as its tables are looked at on opening (the statements before it fail first); a version that can't be read in a file that opens; a check of an exported copy that breaks off. Each is mended by reading the code.
- **The landing set,** on `3ea20a42b` over `a29c056ba`, all passing: `swift test`, 7,104 tests in 830 suites; the unit target on an iPhone 17 under iOS 27.0, 11,323 tests in 1,440 suites, 17 of them skipped; both apps built, with the two known warnings; and the hygiene checks, 8 of 8.
- **Not run:** a device, iOS 26, and VoiceOver by ear.

**Every read, what a reader saw when it failed, and what became of it.** *Tested* is by the unit suites this row adds. The numbers 57 to 66 are the owner's page (1068, 1069).

**The rule each was judged by:** would a reader take the gap for an answer? *Not found in indexed documents* is an answer. A row without its second line isn't one. The first kind says that it couldn't be read. The second goes on as it did, with a line in the log (`FailureWords.passingOver`, `FailureCause.note`).

***Reads whose answer decides something***

| Read | What it decides | When it failed | Now |
|---|---|---|---|
| `resolvePageBasedCrossReferences` (3), `resolveCrossVolumePageReferences` (1) | which document a page link in the text names | A part of them, in a volume marked as finished | **Mended.** The pass throws before it writes the volume's record, so the volume is unfinished and is indexed again. Tested. |
| `markBrokenCrossReferences`, `applyBrokenRefsIndex`, `resolvePageBasedCrossReferences`: five writes | which links are dead, and what a page link names | The write was lost without a word | **Mended.** They throw. Found on the way. |
| `applyDocumentSubjects` (2) | which volumes' subject rows are made | Volumes were made again, or all skipped | **Mended.** It throws; a pass goes on without them, as it always has, and the launch comes back to it. |
| `documentsWithUserTags`, at the launch's one-time move of tags out of the index | whether the reader's oldest tags are copied before the index is swept of them | "None," noted as done, and the sweep then took them | **Mended.** Found in this pass. It isn't noted as done until they've been read and saved, and no sweep runs before. Tested. Everyone who had such tags has long been moved, so no reader is known to have met it. |
| `RelatedDocumentsEngine.rank` for Suggested Next | which leads are deleted, on every device | The list and its dismissals went | **66, mended both ways.** Tested on a small library, a damaged index and no index. |
| `columnExists`, `tableExists`, as an index opens | whether a table of an old form is dropped and made again | The table was dropped | **Mended.** The index doesn't open. *Can't be made to happen in a test:* the statements before it fail first. |
| `FTS5Connection.userVersion`, `tableExists` | whether the search table is dropped and made again | It was | **Mended,** the same. *Can't be made to happen either:* the version stands in the file's first page, without which nothing opens. |
| `allIndexedVolumeIds`, `volumesWithUnfinishedStore`, `isVolumeIndexed`, `isStoreUnfinished`, `indexedVolumeFiles` | what a launch or the background task indexes | A short list, so hours of indexing again | **Mended.** They throw, and no work is begun on a list that couldn't be read. |
| `vanishedDocumentKeys` and the four other reads of `document_revisions` | nothing that is deleted | see 63 | They throw. *Mark as Reviewed* for new documents puts none away where they can't be read: put away here alone, they'd have stayed on the other devices. |
| `documentsWithNoteText`, `documentsWithUserTagIds` | which rows of the index are cleared | Fewer were | Harmless. The next launch or sync does it. |
| `IndexRemainingSelection` | which volumes **Index Remaining** takes | One that can't be asked about is taken | Kept, as #1689 decided: indexing it again is what mends it. |
| `verify` in the export of the index | whether a copy is called whole | A check that broke off passed | **Mended,** with the text it had for a check that couldn't run. *Not made to happen.* |

***Screens that said something untrue***

| Where | What it said | What it says now |
|---|---|---|
| Browse ▸ People, and the Mac's window | No People Indexed | 57 over the people's sentence. Tested on the screen. |
| Merge With…, and a scope's Person… | nothing, or No Results | the same. Tested. |
| A volume's list of persons | …did not publish a list of persons | the people's sentence, a row with **Retry**. Tested. |
| Someone on that list, their page | *0 documents*, and that only the list names them | the people's sentence, with **Retry**. **Found in this pass.** Tested. |
| The same page, **Merge** | nothing happened | the people's sentence under the button, spoken too. **Found in this pass.** |
| Someone selected in a document | *Not found in indexed documents* | the people's sentence. **Found in this pass.** Tested on the rule. |
| A volume scope, Add Volumes By ▸ Person… | no volume was added, without a word | the people's sentence under the menu. **Found in this pass.** |
| Person Analytics: ranking, trajectories, relationship, network, search | No People in These Years, No Dated Mentions, …never co-mentioned…, no one | the people's sentence; over a chart, under *This Chart Didn't Load*. The rule tested. |
| A volume's Sources | No Sources Listed | 58. Tested. |
| Abbreviations | No Results | 57 over 59. Tested. |
| Search's Timeline, and a collection's | No Dated Documents | 60, under *These Dates Didn't Load*. Tested. |
| The rail's Meanwhile | This document has no date… | 61. The rule tested. |
| Related Documents | No Related Documents | 57 over 62, where nothing was found and an axis failed. Over documents beyond the library it's a row, with **Retry** too. Tested. |
| After an Update, in Settings | No changes waiting, with a check mark | 63 and its label. Tested. |
| Research ▸ Changed by an update | none has changed | 57 over 63. The sidebar row has no number. |
| A page link | No document or section… is printed on that page | 64. Tested, over the four kinds of link. |
| A collection's preview and its files | parts missing, *has anything to list here*, all under *Undated* | 65, and no file; **Retry** in the preview. Tested. |
| A document's settings in a collection | No archival source note indexed | the source notes' sentence. **Found in this pass.** |
| An Archives Visit, and its packet | This document carries no source note | 57 over the source notes' sentence, and no packet. The rule tested. |
| A collection of the archives', **Add the N citing documents…** | nothing happened | the source notes' sentence under the button. **Found in this pass.** |
| A batch over a saved search | Nothing to summarize | the search's own sentence, and no run starts. The form's order tested. |
| Cross-Reference Analytics, a chart's names | documents "not on this device" | the chart's own sentence (L176's) |
| The meaning list under a keyword search | documents here offered for download | *Semantic search could not run. Try again.* |
| The graph, past its first circle | a document here drawn as one that isn't | *The Graph Didn't Load*, as for the first circle. **Found in this pass.** |
| A volume's Persons and its Sources, on their own page | *Not Indexed Yet*, with **Index Now**, over a volume that is indexed: the page asks first whether the index has the list, and took a failure for no | the list, whose own read says that it failed. **Found by the walk on an iPhone.** Tested on the page, and as a rule. |
| A chapter's page, a volume's page on the Mac, and the volumes in Volumes & Storage | the same of the volume | what the app knows of the volume stands. **Found with it.** |
| A table of people, saved from Person Analytics | nothing: its last column, the address of each person's entry, was empty, under a method that says what it gives | no file, and the people's sentence under *Export Failed*. **Found at the merge:** the column is L194's. Tested. |

**The seven marked "found in this pass," the two that the walk found and the one found at the merge weren't on the owner's page.** Each takes a sentence that the owner had approved for the same thing (the people, 838; source notes, 973), so no new text was needed.

***Lists cut short, whose caller had a sentence already***

Chronology, word clouds, Corpus Analytics, Archival Neighbors and Source Explorer's list, Your Library, a volume's documents, Browse's sections, the country series, a saved search's list. Each of these reads throws now, where it gave what it had read, so the sentence its screen already had is reached. No code of theirs changed.

***Harmless, with a line in the log***

| Read | Why |
|---|---|
| `spellings`, `rollupIdsWithCandidates`, `candidates`, `members`, `volumeMentionCounts` | extras on a person's page or row; none says that there are none. The search field goes on finding people by the names in the rows. |
| `documentSnippets`, and the lines of a search's results | a row without its lines |
| `documentHeader`, `personName` in the two Corrections lists | the row shows the key |
| `effectiveIsEditorialNote` | the block isn't shown |
| `connectionCounts`, `externalCitations` in the graph | the dots' sizes, and the archive markers |
| `dateBucketVolumeCounts` | Chronology's chart falls back to the list's own days, and says so already |
| `archivalNeighborCounts` in Sources | no number on the row's button |
| `externalCitationSparsity` | the line isn't shown |
| `documentDates` for one document's year | the document's own dateline is used |
| `allPersons`, `allTerms`, `cachedVolumeStructure`, `readingSequence` in the reader | the file is read instead, or the two buttons aren't there |
| `documentRevision` | no banner; 63 says it for the list. An excerpt "could not be checked". |
| Titles and dates in Clusters, Corpora, a collection's outline, Add Documents, Research | the row shows "Document 12", and opens it |
| `mainEntries(of:)` for the ranking's namesakes (L194's) | two people of one name have one name, as they had before L194 |
| `excludedBrokenCount`, `referencesToNoDocumentCount` | a caption without one sentence. The charts are whole without it, and read the same rows, so one of them says so. |
| `documentDatesInDateRange` from Series Maps | the whole year opens |
| `searchCount` for a subject, a saved search's badge, a batch's line | *Not counted*, no badge, no line |
| `applyAnnotationReviews`, `reviewedDocumentRevisions`, the reconciles | taken up at the next launch or sync |
| `holder(ofPageBreak:)` in a collection | the link goes to the page on history.state.gov |
| The research state's two lists, a note's citation in its Markdown | an empty list there "is visibly not an answer," by its own comment; the note is written without the citation, as for a volume that isn't indexed |
| `documentBodyTextsByKey` for the shared-word chips | rows without the chips |
| `hasUngroupedPeople` | a list that can't be read has its own sentence |
| The debug build's probes | no reader |

***The statements stepped by themselves***

At `b7c1738b0`, 98 statements were stepped in the shared code and the app (by script, and each line read):

- **83 reads** took a failure for the end. One of them is the step behind 28 reads of the people.
- **5 writes** of the indexing passes lost theirs.
- **1** is ignored on purpose, as a function is registered.
- **9** handled it already.

Now ten places call SQLite's own step, each on `RawStepScanTests`' list with its reason.

***What the four rows before this one added***

Gone through on 2026-12-31, at the merge: every line they added, for a raw step, a `try?`, an empty answer in a failure's place, and a call to anything that throws since this row.

| Row | What it reads of the index | What was found |
|---|---|---|
| L192, a collection's editor | nothing: `KeptReading` keeps what a view worked out from stored records | nothing |
| L190, the two graphs | `CrossReferenceStore.holdsDocuments(ofVolume:)`, for an edition the catalog leaves out | It goes by the store's one step, and throws. The graph has its sentence. |
| L208, *Flows* | nothing: bundled files | nothing |
| L194, Corpus Analytics takes a scope | `mainEntries(of:)`, `documentKeysAllowed(by:)`, `documentYears(scope:within:)`, and the dates of every document with a type of their own | They throw. **Two callers hid it:** `PersonAnalyticsExport.entryAddresses`, mended, and the ranking's namesakes, harmless. |

- **A saved search that a chart or a cloud is of** has L194's own sentence where it can't run. The one `try?` in `CloudWordPlace.handover` can hide a stop and nothing else, since what it calls throws only that.
- **No raw step.** `RawStepScanTests`' ten places are the same.

**Found on the way, and offered:**

1. **On the Mac, the reader's *Volume Not Downloaded* page** shows nothing while its **Download Volume** runs, and doesn't say why it failed. `App/MacDocumentView.swift`, about line 246. The volume's page and *Not in Your Copy* do both.
2. **A volume waiting to be tried again isn't in the saved queue.** An app closed in those 5 or 10 seconds forgets it. `DownloadManager.persistQueue()`.
3. **Deleting a project leaves its leads in the store,** where nothing shows them. `ProjectAdminService.delete` removes the project alone, on purpose, for what's the reader's own.
4. **A device without match files takes away a lead that only the meaning axis found.** Not mended: a reader who keeps those downloads off would keep stale leads for good.
5. **A project whose own records can't be read reads as an empty one** in `ProjectLeadsService.gatherSeed`, and its leads that aren't dismissed are cleared. It's SwiftData's store and not the index.
6. **`CrossReferenceError.queryFailed` carries SQLite's message and not its code,** so the log says only that a query failed.
7. **An export whose volumes have to be downloaded waits its five minutes out** where the index can't say whether they're indexed (`CollectionContentResolver.prepareVolumesForExport`), and is refused after.
8. **Related Documents, over *Beyond your library*,** says "as close to this one as the matches ranked above" where there are none above: where the library has no match, and now where it couldn't be looked in. `RelatedDocumentsView.offIndexSection`.

**For what comes next:**

- **For testers:** *When the app can't read its index, it says so and offers Retry. It used to say that there was nothing there.* And: *A suggestion you dismiss in a project stays dismissed, and a device without a project's volumes no longer clears what your other devices found.*
- **For the owner's device pass:** in a project, dismiss a suggestion on the Mac, open the project on the phone, and look on the Mac again: it's still gone, and the others are still there.
- **Pictures it makes stale:** none.
- **Owed:** the web edition's note, after the merge.
- **At the head (2026-12-31):** `v2` at `5dcca4920` (#2463, L194) merged in as `1c9341892`, from what both sides hold: L205's and L211's pushed head, `b7c1738b0`, and L194's tested head, `a29c056ba`, merged. From `a29c056ba` alone git stops at records that both sides have. There was no conflict. What came in is records and the website's pages, so the app, the kit and the tests are the landing set's.
- **Merged** as #2464, `12c2c11f`, a squash onto `5dcca492` (#2463) at 13:17:14 UTC on 2026-12-31, by the orchestrator, from its head `3999dd79`, whose tree, `47b590e5`, it keeps; auto-merge was off, and it closed no issue. A passed on that head, and B in 53 minutes on GitHub's machine. Its landing set ran at `3ea20a42`. Recorded by L193, at its head.

**L211. A new chapter on the Office's own day** (answer 994). Small; shared code.
- Three volumes come out in parts: `frus1981-88v16`, `frus1977-80v27` and `frus1969-76ve10`. L205 announces a whole new volume alone, and the Office's own file marks the *Argentina* chapter of Volume XVI as due in 2026, so a chapter may well come first.
- When the Office's list says that one of the three has changed, the app reads its beginning, which has a line for each chapter with its state and its day. A correction changes none of those lines.
- The same note in Browse tells the reader, with **Update**. Built by L205's session, right after it. No index version, and nothing new in iCloud.
- **Asks the owner:** the note's words, for a reader who has the volume and for one who doesn't.

**L211's record, 2026-12-29.** Built on `claude/l211-a-new-chapter-on-its-day` over L205's branch. The owner's answers 994 and 1008 to 1010. Shared code. No index version, no stored property and no iCloud change. One bundled file gains a field: `manifest.json` gives the chapters of the three volumes that come out in parts.

**What a reader meets, with Volume XVI's Venezuela chapter,** in an app made before it. (The Office published it with the volume, so the "before" is a copy made without it, as the release plan's rehearsal did.)

| | 1.1.1 | This version |
|---|---|---|
| The day before | Nothing | Nothing |
| The day, with an older copy of the volume | Nothing, unless they press *Check for Corrections*, which says only that there's an update | *New in the series* in Browse names the chapter and the day, with **Update** |
| The day, without the volume | Nothing | The same row, with **View Volume** |
| The volume's page | "88 documents", whatever the volume holds by then | The chapter and its day, with **Update Volume** while the copy lacks it. Then what waits for an app update, and the copy's own count of documents |
| A link to one of the chapter's documents, in the older copy | The Office's notice that it "will be published" | *Not in Your Copy*, with **Update Volume** |
| An app update that brings the chapter's data | A note of it | None for a reader who has been told, and the volume is indexed once more by itself |

- **How the app knows.** `manifest.json` gives every chapter of the three volumes, with its title and the day it came out: 41 chapters, 14 of them still to come (`e971439bc`). When GitHub's list gives another size for one of those three files, the app reads the file's beginning once. A chapter that it calls published, and the list doesn't, is new. With no change to the three files, a launch reads nothing more than before.
- **A correction is no news.** Of the Office's 15 corrections to the two volumes begun since August 2025, none changed a chapter's line. The tests hold the four forms those lines have had, and one more thing the third volume's file once did: a year on a chapter that was still being cleared.
- **The list of volumes takes the titles from the volume's text.** A file's beginning names a chapter by its number alone, and can leave one out: `frus1977-80v27`'s text has a ninth chapter still to come, *United Kingdom*, that its header doesn't.
- **No document's number changes.** The Office's files hold the numbers of the chapters to come, 696 in the two recent volumes. So a reader's notes, highlights and citations stay where they are.
- **What shows first** where there's more than one piece of news: the newest day. A volume's chapters are told together, and only those the copy lacks, where it lacks any.
- **A copy can hold a chapter before its day,** by *Check for Corrections*, since the Office puts the file in place early. The row still waits for the day, and then says that the copy has it.
- **The page's button outlasts the app update,** since the app updates itself and a volume waits for the reader.
- **Asked of the owner:** the note (1008), "Yes, as drawn", ending "Update the volume to read the chapter."; the volume's page (1009), "Yes, as drawn", with the button; the manuals' words and the watch's (1010), "Yes to both".
- **Shown running, against the Office's own repository,** with an app that takes Volume XVI's Venezuela chapter for one still to come, over a copy of the volume from before it. On an iPad Pro 13 (iOS 27.2) and an iPhone 17 (iOS 27.0): the day before, the day, the note's **Update**, the page and its contents after it, document 460 before and after, the 26 new documents under *Venezuela* in Settings, a launch with no network, a version that has the chapter, that version over the older copy, and a device without the volume. On the Mac, in a hidden copy: the note, the page and the document, over an older copy and over one that has the chapter.
- **Checked, while developing, and the landing set:** with L205, in its record. The generator makes the branch's `manifest.json` again from the 553 files at `e971439bc`, byte for byte: 197 lines added, none taken away.
- **What the walk can't show:** the day before, a document of the chapter reads *Not in Your Copy*, and an app that really was made before the chapter shows the Office's own notice that it will be published. The walk's app has the chapter's data and knows better. `NewChapterNoticeTests` holds the notice.
- **For testers:** "Some volumes come out a chapter at a time. When a new chapter does, Browse names it that day and offers to update your copy."
- **For the owner's device pass:** nothing to try by hand until the Office publishes a chapter.
- **Pictures it makes stale:** none.
- **Owed:** the web edition's note, after the merge. The corpus watch's two sentences on release day, in L205's list for it.
- **What the next release has to do** when it takes a chapter in: `manifest.json` gives the chapter its day (the generator does), and one test, `VolumeChapterParserTests.theShippedManifest`, is changed to say so. The release plan's §8 and §10b have both.
- **Merged** with L205, in #2456 (its line has the facts).

### Wave 6: sweeps, last because they open many files

**L201. Accessibility, tried and mended** (#2428). Medium, in two steps; shared code.
- **First, each point is tried with the setting on:** in a simulator where that can tell, and in a short walk of the owner's for what VoiceOver says. A small one that's confirmed is mended here. The rest get an issue each, on the owner's word.
- **Then the reader's text follows the system's size.** It doesn't today, and stops at 19 points (`FRUSCoreKit/TEI/TextSizePreference.swift:38`). It changes the kit, its pinned pages and both manuals.
- **Asks the owner:** the walk; and the reader's page at the largest sizes, from pictures, before it's built.

**L201's record, 2027-01-01.** Built on `claude/l201-accessibility` from L207's head (`f1bf83992`), in L185's session and worktree. L200's pushed head `8790b6a79` is in since 12:32 UTC on January 1, 2027, with L207's pushed head and `v2` at `b49bb881c` in it. Three earlier ones came before it: `ce64c30c3` at 01:56 UTC, `b4137d7f1` at 09:09, and `1c4cca7d9` at 11:17. The owner's answers 1090 to 1096, and 1111. Shared code: eight files of `FRUSCoreKit`. No index version, no stored property, no iCloud change, and no bundled file. Part of issue #2428: its highlights' list is L216's, and *Provenance* without color is L217's.

**Tried first, in the app as it was,** on an iPhone 17 under iOS 27.0, with VoiceOver itself where a simulator lets a test hear it:

- **A document's text stopped at 19 points** while the app's own lists grew to 53.
- **A highlight was made, and VoiceOver said nothing** for eight seconds. It then read the passage like any other.
- **One row of Research was ten stops,** none of them a button. One read *All Mailboxes*, the name of a symbol. Pressed through the tree, the title did nothing.
- **The rail's ⓘ** is 14 points across, and iOS widens it by itself to about 44 by 32. A touch 18 points under it opened the tile below, which begins 23 points under its middle. On an iPad a touch 14 points to its left opened *Source Explorer*, from the same tile, in a window of its own, where one at 10 points and one at 18 opened *Document tools*: iOS gives a near miss to one neighbor or another.
- **A collection's step and its template's card answered no to a press,** on the iPhone and in a small program on the Mac. A touch opened both.
- ***Collocates* didn't say a word's place,** which it draws.
- **A wide table took the page 299 points sideways,** at the usual text size, and the text went off with it.
- **A footnote's card could be out of sight,** which no issue had. With its number on the last line in view, 12 of a memorandum's 13 cards opened wholly below the screen, on an iPhone, and in WebKit on an iPad's and a Mac's page too. And a number near its line's end left its card a column: one was 113 points wide and 808 tall, in a view of 635.
- **The Mac's three buttons** said by their color alone that they were on. The tree gave *Research rail* and *Facets* no value, beside a *Checklist* that says *Off*.

**One point didn't hold.** *Timeline* and Chronology's chart each have an audio graph, which Swift Charts makes. VoiceOver says "Audio graph available" on the first. Nothing is changed there.

**What it does now:**

- **A document's text grows with the text size set in iOS's Settings,** on iPhone and iPad, on top of *Document Text Size*: at *Medium* from 14 points to 44, and at *Extra Large* to 53. A Mac's own text size reaches only the apps that its Settings list.
- **At iOS's five sizes for accessibility, on an iPhone held upright,** the page's margins are 16 points, a bar under the text turns the page in place of its edges, and a summary is one line that opens it in the rail.
- **A table wider than the page slides by itself,** under a title that stays, at every size, on the Mac too.
- **A footnote's card stays on the screen:** above its number where there's no room below, and as wide as the page on a narrow one.
- **VoiceOver says** *Highlighted in yellow*, or *Highlighted as Policy, blue*, and *Highlight removed*; a word's place in *Collocates*, with *Copy* as its action; and *On* or *Off* for the Mac's rail and *Facets*.
- **A document in Research is one button,** with the rest of its menu as VoiceOver's actions. **A collection's steps and templates answer a press.** And the two small buttons at the rail's head have 44 points each.
- **A page that's drawn again keeps the reader's line,** whatever changed: iOS's text size, the app's own, the width, or the dark. It went to the document's top.

**Checked:**

- **Before any build,** in WebKit on the Mac, with the page as the kit writes it: 13 footnotes at three places on the screen, at five sizes and three widths, none off the screen or over its own number; a footnote inside a table that has been slid; and the reader's line through seven sizes and back, in two documents at two places each, within a point.
- **The tests' own pages were tried in WebKit too, before the tests had run once:** every card of `LargeTextRenderTests` at three places, six sizes and three screens; the line of `SameDocumentDrawnAgainTests` through its nine sizes; and nine of the planned mistakes. That found one expectation that was wrong, and one mistake that nothing would have caught.
- **The closed issues and the merged pull requests, by each screen's name** (04:41 UTC on January 1). Nothing that this row undoes: #2006's four mends of Collections stand, its cards' among them, and none of the six places in #2381, which is open, is on a page that it changes. #2137 had the one thing I'd missed, which is under *Found, and left*.
- **On paper, a boxed table is the table it was.** The Mac's print operation was run on two documents with the box and without it, with L207's printed copy and L212's page breaks: up to 27 pages each, in the light and in the dark, and not a pixel differs.
- **On an iPhone 17 and an iPhone SE,** the owner's memorandum at five of iOS's sizes: the sizes are the page's, it never slides sideways, the bar turned Document 95 to 96, and the summary's line opened the rail.
- **On an iPad Pro 13-inch** (iPadOS 27.2), a collection's step and a template's card each answer yes to a press through the tree, where an iPhone's had answered no before. A document in Research was ten elements there too, and a press on its title answered no and opened nothing; it's one now, answers yes, and the document opens (`4c-again`, 08:42 to 09:08 UTC on January 1). The owner's memorandum at five of iOS's sizes: the page never slides sideways, each card is on the screen, and the same letter stays at the top through four changes of size while it's open. The window's button at the rail's head opens the window from 22 points to either side of its middle and below it, where a touch 14 points below it had opened *Source Explorer*. **The ⓘ took none of its 44 points at first:** see *What went wrong*. Now each touch within 18 points of its middle opens *Document tools*, 16 of 16 on the iPad and 10 of 10 on the iPhone 17, and each within 18 of the button beside it opens the document's window, 5 of 5 (`10-phone`, 12:43 to 12:54 UTC).
- **In the Mac app itself,** hidden (`5-mac`, 03:42 to 03:53 UTC on January 1): the rail's button says *On*, *Off*, and *On* again; a collection's step and a template's card answer yes to a press, and VoiceOver is sent what the card changed; a table of 656 points slides in its box while the page stays; a page that turns dark keeps its line; *Collocates* gives "1, unit"; and *Timeline* and Chronology have their audio graphs. `4c-again` had what was missing (08:39 to 08:42 UTC, and 09:34): the same button in a document's own window; *Checklist*, *Select* and *Facets*, each saying *Off*, *On*, and *Off* again as it's pressed, with the last two in the » menu of a window 1,240 points wide; *Highlighted as Letters, purple* and *Highlight removed*, as VoiceOver is sent them; and a document in Research, which is one button whose press opens it, with *Show Cross-References* as VoiceOver's action. Every window stayed off the display.
- **466 unit suites that the change can reach,** in an iPhone 17 (`6-app`, 09:24 to 09:34 UTC on January 1, at `58d614328`): 3,949 tests passed of 3,955, and one skipped itself. Three of the five that failed read the helper that I put in the app for the walks, which no build of ours ships. Two were this row's own, and wrong: one counted a new place, and one guessed a height. They're put right in `e95344958`, and passed in `8-faults` with the 72 other tests of their seven suites (12:14 UTC, at `46b5a6593`). Then the 214 that the commits since can reach (`10-phone`, 12:26 to 12:33 UTC, at `46b5a6593`): 1,885 tests passed of 1,889, and one skipped itself. The three that failed read the same helper.
- **The suites that read the sources, and the kit's own** (`7-check`, 09:07 to 09:20 UTC, on the tree before L200's newest head): 8 failures, and the 4,818 tests of the kit otherwise passed. Seven were waiting in the merge, as tests that L200 and L207 had put right since. One was mine: a place in *Collocates* written as a bare number (`58d614328`).
- **The branch's own UI suite** (`9-pad`, at `7ab5f5a52`): 3 of 3 on an iPhone 17 and 3 of 3 on an iPhone SE, both under iOS 27.0. **The suite for the rail's two buttons:** 1 of 1 on the iPhone 17 and on the iPad Pro 13-inch (`11-head`, 13:01 and 13:03 UTC, at `a86016f2a`).
- **On the iPhone 17, the suites that open a document from Research's list, make a highlight, or press a collection's steps and cards** (`10-phone`, 12:33 to 12:43 UTC): 17 passed, and 2 that are an iPad's skipped themselves. The one that listens to VoiceOver from such a row on passed too.
- **On an iPad Pro 13-inch** (iPadOS 27.2), eleven suites that open a document from Research's list, or read the page, the rail's head, or a collection's steps: in Full Screen Apps 26 passed, 5 skipped, and 1 failed; in Windowed Apps 5 passed and 2 failed. **On an iPad mini** (27.0), 2 of 2. None of the three failures is this row's. One expected the names that L207's dots had before they had subtitles, and is put right (`4e246af08`). Two started on a document's window that another suite had left, with no tabs in it. All three passed in `8-faults`, the two on a fresh app (12:09 to 12:12 UTC).
- **The Mac's copy of this tree,** hidden (10:18 to 10:22 UTC): the buttons and the announcements, 15 of 15; Research, 10 of 10; and a document of 20 notes, whose cards at the end of a line are the question in `L201-page-3.md`.
- **Twenty-nine mistakes put back, to see each caught** (`8-faults`, 12:14 to 12:22 UTC, at `46b5a6593`). Twenty went into one build, each asleep until a run named it, and were tried one at a time: 19 failed the tests that are for them. Nine went into the sources' text at once, for the tests that read it: eight were caught. The two others are under *What went wrong*. `11-head` saw both caught, each by the one test that's for it (13:04 UTC, at `a86016f2a`).
- **The landing set,** at `a86016f2a` over `8790b6a79`, passed the first time (13:05 to 13:47 UTC on January 1): 7,238 package tests in 40 targets with none failed; 11,655 unit tests, of which 11,638 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones.
- **Not run:** a device, and VoiceOver on one, which `L201-walk.md` has for the owner. And nothing ran under iOS 26, which the app still supports.

**Found, and left:**

- **A footnote's card at the end of a line is still a narrow column on an iPad and a Mac,** and where it doesn't fit above its number either, it runs off the screen: 19 of 412 notes on an iPad Pro with its rail open, and 37 in the Mac's narrowest window. The owner would have it open to the left (answer 1143, 12:47 UTC on January 1). That goes into L217, since this row's landing set was already waiting.
- **On a Mac no key opens a document in the Research window,** before this row or after it. A list there takes the keyboard as a whole, and Tab reaches no button in its rows, as #2137 found in two other lists. The owner: both of Research's lists get ↑, ↓ and Return, in L217 (answer 1142). At least 15 more of the Mac's lists are the same (`L201-findings.md`, 6), and stay for a later version.
- **VoiceOver reads Chronology's daily bars in spans of two weeks, with the hour:** "Apr 9, 1961 at 12 AM to Apr 23, 1961 at 12 AM varies between 1 a…". Offered for L217's item 26 (`L201-findings.md`, 4).
- **Four small buttons of Search** haven't the 44 points that #1918 meant for them (`L201-findings.md`, 7). L217 gives them to them.
- **The banner over a document that has changed** is cut at iOS's largest text size (`L201-findings.md`, 8). It's one line in L217 (answer 1144).
- **The cross-reference graph's date range and its list button** are L217's (`L201-findings.md`, 1 and 2).
- **A very wide table is cut on the Mac's paper,** as it was: 51 tables, in 36 documents, lose words on US Letter (`L201-findings.md`, 5). It's L217's.

**For what comes next:**

- **For testers** (approved, answer 1096), on iPhone and iPad: "A document's text grows with the text size you've set in iOS's Settings, up to the largest."
- **For the owner's device pass:** `L201-walk.md`, five things to listen to, in about six minutes.
- **Pictures it makes stale:** the six iPad captures with the rail in them, which are stale since L197 already (`Docs/screenshots/README.md`).
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-01):** `v2` at `6376c0f1f` (#2475), merged as `4b6418835` from L200's pushed head, `8790b6a79`, which both sides hold, with no conflict. Outside the documents the tree is the tested one.
- **Merged** as #2476, `abc727fd4`, a squash onto `6376c0f1f` (#2475) at 15:05:40 UTC on 2027-01-01, by the orchestrator, from its head `735f5a865`, whose tree, `f442ef976`, it keeps; auto-merge was off, and it closed no issue. A passed, and B in an hour, both on its one push. Its landing set ran at `a86016f2a`: 7,238 package tests in 40 targets with none failed, and 11,655 unit tests, of which 11,638 passed, none failed and 17 were skipped, with no new warning. Recorded by L216, at its head.

**L212. A collection that another device changed, and what prints** (answer 1100, items 1 and 29 to 34). Medium; shared code. By L193's session.
- **First, a note that another device changed.** L192 found, in a small program with two contexts over one store, that such a change doesn't reach a collection that's open. A save there could then send the older text back over the newer. It's shown in the app before anything is mended, and then asked of a research note, a project's page and an Archives Visit.
- **What prints:** a page that ends on a citation or a heading, from Safari, in a PDF and from the Mac; one note listed twice in *Archival Files Cited*; a collection's own numbers in a PDF's bookmarks and Word's headings; and a shared collection that keeps its choice of a standard summary prompt.

**L212's record, 2027-01-02.** Built on `claude/l212-a-collection-elsewhere-and-in-print` from L207's `a81612f1e` with L193's `9741b0564` merged into it, and on January 1 L201's head, twice. The first, `9352c2ee6`, was merged from the branch's own starting commit by name, since git had three common ancestors to choose from: 11 files clashed and not 17, four of them in EditableContent's line ranges alone. The second, `a86016f2a`, is the head that L201's landing set ran on, with L200's pushed head and L207's squash in it, and nothing clashed. On January 2 L218's head came in as it moved, three times: `b26b6d3f8`, `bf059c756` and `ccb2098ad`, the commit that its own landing set ran on, with L213, L214 and L215, and L216 in it. Git had one common ancestor for the first, L201's head, and seven files clashed there: four of the editing files, in ranges and counts, and three where two rows had written at one spot. Nothing clashed after that. This row's own change is what it was, line for line, but for two version numbers. L218 landed while the last job ran. Its squash, `1de94fbd8`, came in as `293b2e913`, two documents, merged over `ccb2098ad` by name, since a squash hides from git that both sides have it. That's the commit the landing set ran on. No issue: the owner's answer 1100, items 1 and 29 to 34. Shared code. No index version, no stored property and no bundled data file. It adds nothing to iCloud, and it records the one deploy that this version needed (below). The collection file (`.fruscollection`) gets two optional keys and stays at version 2.

- **What another device changed in an open collection didn't show, and could be lost.** The editor went on showing the note, the heading and the settings it had opened with. SwiftData saves every field of a model that has changed, so any change here to the same entry then put the old note back over the new one, on this device and, by iCloud, on the other. Turning that document's footnotes on was enough: nobody had to type in the note. Moving one row did it to every row of the collection, since each was numbered again. It needs no iCloud either: an import of a research file writes in the same way. 1.1.1 has the same code. **An Archives Visit had the same fault,** and so, more narrowly, had a research note's editor and a project's form, which wrote every part of theirs at **Save**.
- **On an iPhone and an iPad too,** in the app itself, with the mend off (`3-app`, 13:52 to 14:29 UTC on January 1): a collection stood open, another device changed its heading and its note and added a heading, and then a heading was added here. The store had the old heading and the old note again. With the mend on it had the new ones, on both.
- **A row that another device added can drop out of its collection, on both, but not where a collection is left open.** Under iOS 26.3 to 27.0, a save of a collection that has changed puts its whole list of rows back as this device last read it, and a row added since is then in no collection. iOS 27.2 and macOS 27.3 don't do it, and no other version was at hand. Small programs showed it, once this row's own tests had failed under iOS 26.5, where the orchestrator had asked for them: they'd passed on this Mac, whose system is 27.3. **In the app it didn't happen.** In the same four runs the added row came onto the open screen in about a second, and every row still had its collection after the change here. The list of collections stays behind the open one and reads it again, and 1.1.1 opens a collection from that list alone. What's left is a change made here in that second. The mend covers it. The owner's library shows no sign of it: all 1,369 of its entries have their collection.
- **Shown first,** in the Mac's app itself, in a hidden copy with another writer inside it (21:51 UTC on December 31, at `70105a998`). The other writer changed a note, a heading and a document's title. With the mend off, the window went on showing the old ones, and one **Move Up** put all three back in the store. With it on, the window showed all three, and the same **Move Up** kept them. A letter typed next joined the new note, and words typed and not yet saved stayed and were saved last. The iPhone's own screens, each by itself with the mend off: 10 tests, 9 failed. At the head the Mac's two walks go as they did on January 1, line for line: the old words put back with the mend off, and the new ones kept with it on (06:48 to 06:52 UTC on January 2).
- **Now the app looks before each save, and after anyone else's before the reader's next tap or key is handled,** at what the store's own history says others changed, and brings that into what its screens hold (`OtherWriters`, new). What the reader has typed or chosen and not yet saved stays, and is saved last. **The first version of this could give up typed words,** and `3-app` found it on the iPad: it noted what was typed only when the app's main loop was about to rest, which it can go without for as long as a page loads. It notes after every pass now. **And its second could still put another device's words back,** which `6-mends` found under iOS 26.5: the store's notice of a save comes from another thread and at no set time, and can come after the app has gone on to the next tap. Core Data tells of a save too, before the save returns, so the app listens to both (measured on iOS 26.3, 26.4, 26.5, 27.0 and 27.2 and macOS 27.3; whether an iCloud import is told of in the first way couldn't be asked). A row that others have added is put into the collection's list, and one they've deleted is taken out, with something unsaved beside it or not. iCloud's own imports name that list in the history each time: all 17 in the owner's library that brought entries, 763 of them. The note's own field loads again when its words change elsewhere, and so do the *Introduction* and the Mac's *Note*. Numbering the rows changes only those that move. It covers all 24 kinds of record that the app stores, and a test fails if one is added and forgotten. Another device can now take the last row out of an open collection, which is where the app ended when a reader deleted it (L200): each row falls back on the entry it was drawn for, and a test deletes the last rows elsewhere, one of them while it's being typed in. They leave the screen on all three systems. With nothing changed elsewhere, a look takes a tenth of a millisecond, however much the app itself has saved (on this Mac, optimized). What's erased stays erased, with a row of it still changed on the screen. Where the history can't be read the app saves as before, and says so in its log.
- **The forms save only what was changed in them:** a note's editor, a project's, a summary prompt's, both of a scope's, a tag's name, a visit's name on an iPhone and an iPad, Project Home's question, the sliders for its leads, and the topic line and the switches of a visit's packet. A tag added in the editor joins one that another device gave the note meanwhile. What nobody has changed in one follows the record while it stands open: the Mac's note editor is a window, which can stand open for days, and one letter typed there saved the older words over the newer. **A note, a scope or a summary prompt that's deleted while its form stands open keeps what was changed there:** **Save** stored nothing and said nothing.
- **Typing in a long collection is as quick as L192 left it:** in the Mac's app, 399 letters in 19 runs, in collections of 307 documents and of 12, all whole with the mend off and with it on. The slowest reached the screen in 91 ms with it and in 95 without. On an iPhone under iOS 27.0, letters typed in a collection's five texts read none of its 137 entries, and a change to one is still seen, as is one added elsewhere (`TypingInALongCollectionTests`).
- **Printed, a collection keeps a document's first lines with what they head** (29). In Safari, 49 of 936 documents set at random heights of a page left the citation and the address at its foot, with the heading on the next. Now 2 do, both at margins of half an inch. The *Source:* line had a page to itself 25 times in 168, and 4 in 42 in Chrome. Now it never does. A collection takes 1% more pages.
- **No page of a PDF whose documents run on ends on a heading** (30), a section's or the volume's own, and inside a document no page ends on one either. L193's collection of thirteen real documents, run on, had two such pages of 20: a section's heading, and an *Editorial Note* with its text on the next page. Now none has, on 21 pages (`4-files`, 15:25 UTC on January 1).
- **A document printed from the Mac keeps a chart with its title** (31). `frus1977-80v04` d95, printed 24 times with its text moved down by 40 px more each time, left a title or a heading behind on 74 of 524 pages, and cut a table's row in two 15 times. Now neither happens, on 557 pages, and it's the same with L201's boxes around the tables. A collection's web page was right already, at 34 heights.
- ***Archival Files Cited* lists a note once** (32). It was wider than the one note L193 saw: in the whole index, at version 81, 969 notes stood twice for one file, the second time with nothing beside them, and 259 more rows only gave a box number again, 1,228 in all. In 12 the *Ibid.* gives another number, and they stay.
- **A shared collection keeps the app's own summary prompt** (34), *Standard Summary*, *Meeting Record* and the rest, for the collection, a section and a document. The file has the prompt's name, and the other person's device finds its own by it. **The collection's own prompt wasn't in the file at all,** so that came too. A prompt that the reader wrote is still left out (answer 935).
- **Word's list of headings has the collection's number** (33; the owner's answer 1112, "Yes", 19:17 UTC on December 31), its Navigation pane: *Item 1 Dec 23, 1954 — Dulles to Collins, Saigon*. The number is the first line of its document's heading. Where the volume's heading leads, the citation stands between the two, so the number has a line of its own in the list, with that heading under it. The page looks as it did, but for two points less under the number. A file without numbers is as it was, to the byte. A PDF's bookmarks have had the number since L193, whose record said otherwise.
- **Taken along,** since the lines were open: an attachment's label, *Tab A*, alone at the foot of a page, as 32,090 attachments of the series have one over their heading; a blank last page after a document printed from the Mac; a list's title without its first row in a PDF; and a blank last page after a collection printed from Safari, where its last document ends near a page's foot. That came with L191, whose rule against it was the weaker of two: 4 prints of 41, and none now.
- **This version's two iCloud fields are in Production since January 1:** L193's `CD_Collection.CD_numbersDocuments` and L207's `CD_SyncedPreferences.CD_highlightNamesJSON`. The orchestrator added both to Development with `cktool import-schema` at 12:52 UTC, on the owner's "Yes" (1145), and the owner deployed them (1146, 13:10:36 UTC), the fourteenth promotion. Production, read at 13:10 UTC, gained those two and nothing else. So `identifiersAwaitingDeploy` is empty, and Settings and the sync log say that the schema is up to date. The count and the digest (294) are the ones the suite printed. The build number beside the date is the project's own on the day, 1867, which is the rule that the suite states and that each promotion before this one followed. That's 1.1.1's build, which has neither field.
- **Checked:** in six jobs on the Mac, from December 31 to January 2. The first five found what's told here and in the log, so what counts is the last, over the code that landed.
  - **`5-ui`** (05:50 to 06:52 UTC on January 2, at `e533429bb`): the build, with no new warning. The 41 tests of what another device writes, under iOS 26.5, 27.0 and 27.2. A collection's own 171, with the pins on its exports and where its pages end. 1,642 more, in the 169 suites where this row meets the five before it. And 63 UI tests on two iPhones and two iPads, under the same three systems: 59 passed, and 4 were skipped that don't fit the iPad's layout. None failed.
  - **The service by itself,** in small programs: 31 tests, all passing on iOS 26.3, 26.4, 26.5, 27.0 and 27.2 and on this Mac. Each part of it undone by itself fails at least one, but for the line that wakes a sleeping app.
  - **What prints, and what a file carries:** with those rules taken out, each has a test that fails (`2-kit`). Three pins moved, those of a collection's three web pages, by 1,620 bytes each, which is the new print rules' own length.
  - **The 742 suites that name what this row changed, or that read the sources,** ran on January 1 (`3-app`), where most of the faults came out, and once more in the landing set.
- **The landing set:** at `293b2e913` over `1de94fbd8`, was clean the first time (06:53 to 07:40 UTC on January 2): 7,319 package tests in 40 targets with none failed; 11,832 unit tests, of which 11,815 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones. It started by itself, once a script had found every run of the last job as it should be.
- **Not run:** two real devices over iCloud, which can't be tried here, and Microsoft Word, which isn't on this Mac.
- **For testers:** "When you share a collection as a file, it keeps the app's own summary prompt that you chose for it, such as *Meeting Record*." "In a collection that numbers its documents, Word's **Navigation** pane lists each one by its number." The rest goes under fixes.
- **For the owner's device pass:** open a collection on the Mac. On the iPhone, change one of its notes. In a minute the Mac shows the new words. Then change a setting of that same row on the Mac: the note keeps its new words on both. On an iPhone or iPad with iOS 26 or 27.0, open a collection, add a document to it on the Mac, and add another on the iPhone: both stay, on both.
- **Pictures it makes stale:** none. Nothing on a screen changes.

**Found on the way, and left:**

1. **A project that's deleted while its form stands open takes with it what was typed there,** and so does a tag its name (`L212-findings.md` 1 and 2). A project is a question first: deleting one also unlinks what was filed in it, so a new one of its id would be empty.
2. **An open collection or visit that another device deletes goes on being shown,** and what's typed there then is kept nowhere (`L212-findings.md` 3).
3. **An entry that another device moves to another collection can be moved back,** where something in it, or in the collection it leaves, is unsaved here in that same moment. Only the pass that merges duplicate collections moves one.
4. **An import of a research file works in a context of its own for some seconds.** Under iOS 26.3 to 27.0 a row that iCloud adds in that time, to a collection that the file changes too, can still drop out (`L212-findings.md` 4).
5. **What's typed in a note block that another device deletes goes with it,** since the last save, 14.5 seconds at most (`L212-findings.md` 6). In 1.1.1 it's lost too. Keeping it would bring back a note that someone has just deleted, so it's a question first.
6. **In a collection whose documents each begin a page, a section's heading has a page to itself in the PDF,** as it always has.
7. **A comment says more than its test holds.** The header of `CollectionFollowsOtherDevicesTests` ends by saying that the iPhone's run guards the row that another device adds. In the app that row stays with the mend off too, and the test stops at the heading (`3-app`). So both tests guard the words, and `OtherWritersTests` holds the row. The runbook and the index say so. I saw it after the tested commit, so the comment is for the next row that opens the file (`L212-findings.md` 7).

- **Merged** as #2481, `7da0cb910`, a squash onto `1de94fbd8` (#2480) at 08:42:53 UTC on 2027-01-02, by the orchestrator, from its head `70423974b`, whose tree, `a9a1ef8c5`, it keeps; auto-merge was off, and it closed no issue. A and B both passed on that head (B from 07:42 to 08:40 UTC). Its landing set ran at `293b2e913`: 7,319 package tests in 40 targets with none failed, and 11,832 unit tests, of which 11,815 passed, none failed and 17 were skipped, with no new warning. Recorded by L217, at its head.

**L213. What still waits while the app groups its people** (answer 1100, item 2). Medium; shared code. By L199's session.
- About ten seconds over a whole library on a Mac, after volumes are indexed. A search no longer waits for it, since L199. Browse, Corpus Analytics, word clouds, Chronology and a document's page still do.

**L213's record, 2027-01-02.** Built on `claude/l213-nothing-waits-for-a-grouping`, in L199's session and worktree. Begun from L207's head (`a81612f1e`), it took in the heads of the rows that landed before it, each with `v2` as it stood then: L201's `735f5a865` (`abc727fd4`), and L214's with L215's, `410e205d1` (`b5b59af38`). No file of code clashed. The owner's answer 1100, item 2. Shared code: `FRUSCoreKit/Search/IndexingPipeline+Pages.swift`, new, with `IndexingPipeline.swift` and `Citation/CitationList.swift`. No index version, no stored property, no iCloud change, and no new words.

**Shown first,** over the finished kit and a clone of the full index, on a Mac, by a build for debugging:

- **A document's text waited for a grouping of the index's people, and not only its rail.** Its page asks the index which type the document has before it draws. Sent 0.2 seconds into a grouping, that was answered after 6.4 seconds. On an iPhone or an iPad the page asks before that what an update changed, and only then reads the volume's file, so *Opening document…* stood there for all of it.
- **Browse, Chronology, Corpus Analytics and the word clouds waited as long,** and so did everything else that asks the pipeline: 55 reads, asked from 60 files.
- **The main thread stood still for up to 0.74 seconds,** where a list of volumes asked whether each is indexed while the longest statement of a grouping ran.
- **A grouping runs once for each queue,** two seconds after its last volume, and after a removal, a merge or a separation. It also runs at the first launch after an update that groups by another rule, as this version's does (16, where 1.1.1's is 15). On the M5 a release build takes 0.14 seconds for 20 volumes, 0.6 for 50, 1.1 for 100 and 2.9 for the whole series, and 7.2 the first time after the index is opened.

**What it does now:**

- **Every page is answered beside the pipeline,** by a reader of the pages' own. No screen had to change, and a new one can't forget: each read has a twin of the same name, which Swift takes wherever it's asked from outside the pipeline.
- **The main thread's small questions have a connection to themselves.**
- **A page waits only for a write that changes what it reads:** a volume removed, and a corrected type, a tag or a summary where it reads one.
- **No page keeps an answer from before a volume was stored or removed.**
- **A volume that's indexed again keeps its list of sources, and the types its reader corrected, all the while.**

**What still waits:** whatever writes. A corrected type, *Mark Reviewed*, a summary just made, a volume removed or indexed, and a merge itself show when the grouping before them is over. People, a person's page and Person Analytics never waited: they read by a store of their own.

**Checked:**

- **The old behaviors put back:** 42 faults, 23 of this row's and L199's 19 on this tree, each caught by a test that passes without it.
- **The same answers.** Each of the 54 reads in the kit is asked both ways over an index with a row in every table.
- **Timed.** On the M5, a release build, over the full index, each page's questions sent 0.2 seconds into a grouping: a document's text and its rail 2.6 seconds before and 0.7 ms now, a chapter in Browse 2.9 and 0.5 ms, a month in Chronology 2.7 and 46 ms, *treaty* by year in Corpus Analytics 3.2 and 0.23, a word cloud's texts 3.0 and 2 ms, and *Your Library* in Archival Analytics 3.2 and 0.11. Each of these takes about as long as it does alone. Source Explorer with a document's neighbors in the archives, for three documents: 2.7 to 2.8 seconds before, and 0.19, 0.06 and 0.59 now, where they take 0.08, 0.04 and 0.01 alone (*Found, and left*). A small question of the main thread's waited 0.64 seconds at the longest, and 0.1 ms now. While the index is compacted, for 19 seconds, a chapter takes 27 ms at the longest.
- **On an iPhone 17's simulator** (iOS 27.0), a build for debugging over the same index, where a grouping takes 5.7 seconds and took 10.5 the first time: a document 6.2 seconds before and 3 ms now, a chapter 5.7 and 2 ms, a month in Chronology 6.4 and 59 ms, *treaty* by year 6.4 and 0.23. A small question waited 0.54 seconds at the longest, and 0.2 ms now.
- **By instructions and memory.** Every page's questions once take 0.9% fewer instructions than put to the pipeline. The pages' two connections take 0.3 MB once every page has asked: 100.2 MB at the peak, against 99.9.
- **The index's log.** Twenty volumes indexed again over the full index, in an iPhone's batches of 50: 27.5 and 27.7 seconds with no page asking, 27.7 with every page asking once a second, and 28.5 with one after another. The log at its longest was 6, 46 and 80 MB, and it's empty after each.
- **While developing:** every suite of the kit once, 4,873 tests, over `3f7bcb287`. Five failed: four were L214's and L215's, mended there before they landed, and one was this row's own, where the test's guard was wrong and not the app. 55 of the app's tests passed on the Mac. On the iPhone 17, 2,988 tests in the 414 suites that this row reaches, over `6018ebdd4`: that same test failed, and nothing else. It's mended since (`775ff0efb`). L204's run of the whole package over this code failed another of this row's: the test had a grouping held for ten seconds at most, and on a busy Mac its 54 answers took longer. The hold has five minutes now (`e35b9b040`).
- **The landing set,** on `e35b9b040` over `b5b59af38`, all passing (02:53 to 03:35 UTC on January 2): `swift test`, 7,311 tests in 849 suites; the unit target on an iPhone 17 under iOS 27.0, 11,741 tests in 1,489 suites, 17 of them skipped; both apps, with no new warning; and the repository's eight checks. It started by itself once a script had found every run before it as it should be, and began with this row's suite and L199's alone, 43 tests, and with one fault put back that only the hold's own limit can show.
- **Not run:** a device, iOS 26, and the Mac app itself with a whole library.

**Found, and left:**

- **A document's neighbors in the archives take longer beside a grouping than alone,** by 0.02 to 0.58 seconds over four documents, and no other page does. It isn't a wait for the grouping, which goes on for two seconds more. What slows that page isn't known yet.
- **A word cloud counted while a volume is removed keeps its count for the session,** a mix of before and after. Corpus Analytics can too, in a narrower moment. It's so in 1.1.1.
- **The grouping could give up its turn** between reading the people, comparing them and writing them, so that what a reader writes meanwhile waits half as long.

**For what comes next:**

- **For testers** (a new sentence, for the owner): "While the app groups the people in its index, after a download, after you merge two people, and the first time you open this version, documents, Browse, Chronology, Corpus Analytics and word clouds open as quickly as ever."
- **For the owner's device pass,** with fifty volumes or more: in *People*, merge two people, and open a document at once.
- **Pictures it makes stale:** none.
- **Owed:** the web edition's note, after the merge. `CLAUDE.md`'s line on searches could say that pages read so too, which is for the owner to decide.
- **At the head (2027-01-02):** `v2` at `b5b59af38` (#2478), merged as `f060e0146` from L214 and L215's pushed head, `410e205d1`, which both sides hold. One document conflicted, the kit's runbook, where each row adds a section at the end, and both stay. Outside the documents the tree is the tested one, `e35b9b040`.
- **Merged** as #2479, `e98e84f19`, a squash onto `b5b59af38` (#2478) at 04:40:14 UTC on 2027-01-02, by the orchestrator, from its head `726b2ee6d`, whose tree, `5badf4e35`, it keeps; auto-merge was off, and it closed no issue. A and B both passed on that head. Its landing set ran at `e35b9b040`: 7,311 package tests in 40 targets with none failed, and 11,741 unit tests, of which 11,724 passed, none failed and 17 were skipped, with no new warning. Recorded by L218, at its head.

**L214. Eleven small finds in Source Explorer, Archives Visits and Archival Analytics** (answer 1100, items 10 to 20). Medium; shared code. By L209's session.
- **Two give a wrong answer or none:** 1,146 of the Secretary's own notes to a legation are offered as instructions too, and 88 letters from Central America have no roll, though the untitled rolls stand in order.
- The rest: a key asked for that isn't needed; one series listed twice in a visit; names for 1,503 files that only unprinted documents cite; *and 1 other* after a subject; three countries with two names at once; two lists of pairs; a list that opens on the last search; the ranking's controls on an iPad held upright; and a sentence in both manuals.

**L214's record, 2027-01-02.** Built on `claude/l214-archives-small-finds` from L207's head (`a81612f1e`) with L209's (`a0059abc6`), in L209's session and a worktree of its own. It landed with L215, whose branch holds all of it from `2d303e36e` on: one branch, one set of runs and one pull request. The owner's answers 1100 to 1106, and the orchestrator's word of 16:02 UTC on the letters to Berlin. Shared code: thirteen files of `FRUSCoreKit`, none of them new, `SourceNoteKit/ArchivalPlace.swift`, and four of `CentralFilesIndexGeneratorCore`, one of them its copy of the kit's place names, which a test holds to the kit's line for line. No index version, no stored property and no iCloud change. Two bundled files are made again, `central-files-index.json` and `decimal-class-labels.json`.

**Shown first:**

- **The letters that find 10 is about had two rolls because the app asked only where a letter was printed.** It never asked who it was to. The volumes print a note to Mexico's minister in a chapter on the French legation, and a note to the British ambassador in one on Spain.
- **The twelve untitled rolls can't be told apart by the rolls on either side of them.** A rule made that way would have sent the letters of 1901 to the wrong one. The University of Colorado's list has each roll's days, and by it every letter falls on one roll.
- **The register files every minister at Berlin under Germany,** though there was no Germany until 1871. The app kept them all out of the chapters on Prussia, and a test held it to that, so an instruction to Mr. Judd in Berlin was offered as a note to a legation here.

**What it does now:**

- **A letter to a foreign envoy is his mission's note alone** (answer 1101): 1,151 letters, by his name and the years he served, with the owner's sentence. In the chapters of foreign legations, 1,184 letters in 24 volumes read differently: the Department's are notes, but for those to our own ministers, which say so, and those to someone at home.
- **A letter from Central America on an untitled roll has that roll** (1106): 114 letters, one roll each. The roll is called *Untitled roll*, and a line under it gives its days and whose list they're from. A letter from another country, printed in a Central American state's chapter, no longer gets a roll of that state's.
- **An instruction to our minister in Berlin, 1861 to 1870, is one:** 59 letters. Nine more, to our chargé Kreismann, are offered both ways, since the register doesn't have him.
- **In all, 2,519 of the 40,120 letters before August 1906 changed,** in 63 volumes, and 36,344 have an answer where 36,006 had. All were read. Thirteen lost the only answer they had, and each was wrong.
- **A library's document doesn't ask for a NARA key before the app has looked in its own list.**
- **An Archives Visit has one entry for a series that a volume names two ways under one number:** 29 of 37 numbers. The other eight stay two, since their names don't plainly say the same.
- **What else a file's number names is on a line of its own** (1102): *61 also names Russia*, for 2,372 files. The list under it gives the owner's new reason, and a saved table says it in parentheses.
- **Eight names have the spelling *FRUS* prints** (1103), on 225 files, and a search in *Flows* takes the other. Vietnam's files don't count Oceania.
- **Counted by *Unprinted pointers*, 1,518 more files have their names,** from the manual of the years the pointing volumes cover.
- **Three things in Archival Analytics** (1104): *Flows*' two older lists of pairs have whole names and holders, and VoiceOver says the holder there and on a block of the diagram; the lists for *Focus* open whole; and on an iPad held upright the ranking's six controls are two rows of three.
- **Both manuals say what a saved figure prints** (1105).

**Checked:**

- **Every letter that changed was read,** beside what it says and who signed it. The answers for enclosures are the same, byte for byte.
- **The twelve rolls' days:** of the 81 rolls that do have a title, 73 agree with Colorado's list, and each of the twelve lies between the titled rolls on either side of it on the film.
- **The runs were one set for both rows,** and L215's record has them, with the landing set.

**Found, and left** (`L214-findings.md`):

- **716 letters to our own chargés could have one roll, and have two.** The volumes say who they were, since they signed the legation's letters within the year. It's the same kind of work as this row's, and wants a sentence of the owner's.
- **Some 25 more envoys' names would settle about 400 letters more,** with the sentence there is.
- **195 letters from another country's capital are guessed to be the chapter's despatches,** such as one from Paris in the chapter on Mexico. All are *Possible*.
- **Two notes in the British legation's chapters are Brazil's and Spain's.**
- **The Catalog's title for roll 188454862 begins fourteen months late.** No letter meets it.

**For what comes next:**

- **For testers** (new sentences, for the owner): "Source Explorer finds more letters from before 1906. A letter to a foreign envoy in Washington is offered as a note to his legation alone, and letters from Central America have their microfilm roll." "An Archives Visit lists a series once where a volume names it two ways."
- **For the owner's device pass:** Source Explorer for a letter from Managua in *FRUS* 1896; *All Classes* and a tap on a blue line; and the ranking on an iPad held upright.
- **Pictures it makes stale:** `ipad/browse-archives.png` again, for one more of its ten names. No website picture and no App Store frame shows what changed.
- **Owed:** the web edition's note, after the merge.
- **At the head:** L215's record has it, for both rows.

**L215. What the files of 1955 to 1959 are called** (answer 1100, item 39). Small to medium; shared code. By L209's session, after L214.
- The Department revised its manual for the 1950s in 1955, and the app reads the 1950 edition for all ten years. **It's read whole and counted first,** and the owner sees what it would gain before any code.
- **A central file number that had two meanings counts as two files in Archival Analytics,** each with its own years and name (the owner's answer 1122, "As two files", December 31): 102 numbers, 97 of them across 1950, with 22,359 documents, by the year each was filed in. (The answer was given on a count of 155 and 25,504, which compared the names by the volumes' years.) *Flows*' data file is made again. L214 and L215 run and land as one.

**L215's record, 2027-01-02.** Built on `claude/l215-files-1950-1963` from L214's head, in L209's session and a worktree of its own. The branch holds all of L214. It took in the heads of the rows that landed before it, each with `v2` as it stood then: L209's `2b8a42e04` (`63b3b0549`), L201's `735f5a865`, with L207's and L200's in it (`abc727fd4`), and L216's `feffae263` (`f4fb0f8d4`). No file of code clashed in the last two. The owner's answers 1100 (item 39), 1113, 1118, 1119, 1121, 1122 and 1138. Shared code: one new file, `FRUSCoreKit/Analytics/DecimalFileReading.swift`, and ten that change, two of them in a comment alone. Two generators have a new file each: `LaterNames.swift`, with the names as typed, and `DocumentFilings.swift`, with the year each document was filed in. No index version, no stored property and no iCloud change. Two bundled files are made again: `decimal-class-labels.json` (with L214's names in it), from 70,535 to 108,628 bytes, and `provenance-flow-index.json`, schema 2, from 908,358 to 915,842.

**The row was larger than its brief.** The brief asked for a table of 1955 to 1959. Reading that manual beside its neighbors showed that such a table gives 115 files a subject, on 268 documents, and that the app left out what a file is *about* for 20,588 documents of 1950 to 1963 and named no file at all for 5,402 more. The page said so, and the owner answered "All of them" (1113).

**Shown first:**

- **`795.00` was *Korea*, on 1,446 documents, and nothing said that it's about political affairs.** The table held a country for every number of 1950 to 1963 and a subject for none, except between two countries.
- **`396.1-GE`, with 884 documents on the conferences at Geneva, had no name.** Class 3 was left out of the table whole.
- **The manual was revised on January 1, 1955,** and classes 3, 4 and 9 were renumbered. Read by the edition of 1950, `974.7301`, the Suez Canal's file, has another subject.
- **The National Archives' typed copy of the 1910 to 1949 manual has slips,** and the app showed them: *Mooring towns* on the airfields' files of Saudi Arabia, Liberia and Greenland, *ect*, and *of country \*\* not*.

**What it does now:**

- **A file on one place says what it's about:** *Iran — Petroleum*, *Germany — Political affairs*, *Egypt — Rivers and canals*. The words are the manuals' own headings, 191 of them over the three.
- **Conferences, the United Nations, other organizations, official visits, the Department and its missions have names from 1950 on:** *United Nations Security Council*, *Visits of Vice President Nixon*, *American embassy or legation in Czechoslovakia — Personnel*. There are 243 such numbers and 65 forms with a country inside them (`711.56396`, *United States — Bases in the Philippines*).
- **A number with two meanings is two files, each with its own years, name, documents and references** (1122, whose "155 numbers, 25,504 documents" is 102 and 22,359 by the year each document was filed in; 675 of those counted under the other meaning). `868.00` was one file with no name. It's *Greece — Political affairs (1910–1949)*, with 647 documents, and *Yugoslavia — Economic matters (1950–1963)*, with 18. There are 102 such numbers, with 22,359 documents: 97 changed in 1950 and five in 1960. It holds in *Flows*, in the ranking of central files, and in what's saved from either.
  - **The note in *Flows*, a table saved from it and both manuals say it in the owner's words** (1138, "Yes, both", on the drawing of two files with one number): *A number with two meanings counts as two files here, each with its own years and name*. They end *For some, the manuals don't list the file*, where they said that some manuals disagree: where two manuals disagree, the number is two named files now.
  - **The years stand beside the name only where the number has two files.** In the ranking that is one era, 1948 to 1960.
  - **A search for 868.00 in Focus finds both,** and a year finds one of them. *Show Volumes in Browse* opens that file's own period at once, and *Show Archival Neighbors* lists its own documents.
  - **It takes the place of 1118's rule, that most of a file's documents name it,** in those two places. The rule stays for a collection's document whose volume crosses 1950, and for a host with no list of such numbers.
- **Browse keeps one section for 1950 to 1959,** and reads each file by the years of the volumes that cite it.
- **Libya is *Libya* in every period, and the Soviet Union is *the Soviet Union* inside a longer name** (1119). On its own, or beside another country, *Union of Soviet Socialist Republics* stays. **That amends 953 (decision 1686), which kept *Tripoli (Libya or Libia)*, and 1053,** whose 18 files on protection, claims and extradition said *in the Union of Soviet Socialist Republics*. A search in *Flows* still finds both by the older names.
- **Eleven slips of the 1910 to 1949 list are mended,** on 45 files with 271 documents.
- **Counted by *Unprinted pointers*, 1,765 files that no document of the era is from have their names,** where L214 alone had 1,518 of them.
- **In all, 2,334 files with documents have another name or their first,** on 48,595 documents. The series' 9,158 decimal numbers are 9,260 files now, and 7,841 of those have a name, where 7,228 numbers had. Of the 35,365 documents dated 1950 to 1963 that are in one, 27,875 have a name for their file or a better one, and 177 have none.

**The counts that 1122 moved, and those that it didn't:**

| | Before | After |
|---|---|---|
| The ranking of 1948 to 1960: files, and those with a name | 3,643; 3,388 | 3,696; 3,442 |
| *Flows* between central files: files, and pairs of them | 6,186; 17,996 | 6,249; 18,023 |
| The same, pairs of two files | 15,079 | 15,085 |
| *Flows* between collections and files: files, and pairs | 2,105; 6,714 | 2,121; 6,715 |
| Files that *Focus* lists | 5,785 | 5,845 |
| Files with 20 references or more | 519 | 523 |
| **References between two files, inside one, and the volumes they come from** | 28,092; 39,832; 370 | **the same** |

No reference in the series runs from one file of a number to its other, so no total moved.

**The split by each document matters to five documents.** The ranking counts by volume, so it goes by the volumes' years, and the owner saw that on the page with the drawing and left it so. Of the 22,359 documents, five fall under the other file that way (`793.00`, two of `790.00`, two of `310`). Counting the ranking by document would move those five and nothing else, and would need a bundled file of its own. **What does matter there is which numbers are two files:** the volumes' years alone would have split two more, `761.5211` and `810.20`, wrongly. So the flow index says which they are, from every document's own year, and the ranking takes its list.

**How the names were made:** typed from the pages, never parsed. Each word that isn't in the manuals was found by script, and those stood apart on the owner's page with the reason (`L215-names-page.md`). The volumes' own lists of sources gloss 726 of these numbers, and were read as a second witness.

**How the data file was checked before its generator ran:** a second program, written from the kept index alone, gives the shipped `provenance-flow-index.json` byte for byte, and then the new one (`l215/tools/flowsplit.py`). The kit's own rule gives the same years on all 204 files. I read 44 documents that stand alone in their half of a number: the filing year decided rightly on 42. One has a misprinted date, which its volume's years now correct, and one a misprinted number (`848.00`).

**Checked:**

- **The three bundled files,** each made by its own generator, after the base's own code had given the file that ships, byte for byte (`1-tables`, 22:06 to 22:21 UTC on 2027-01-01). The names and the flow index come out as the branch has them, byte for byte, and the subject-numeric table, made over the new names, as it ships. The rolls' file differed in its date alone, since the branch held a trial's copy, and the branch took the generator's.
- **The suites, while developing** (`2-suites`, 23:21 to 23:57 UTC, at `25e0fffc9`): the source scans (215 tests), the kit's (4,858), SourceNoteKit's (522), four generators' (204, 67, 92 and 25), and 158 of the app's tests on a Mac. On an iPhone 17 under iOS 27.0 (`3-app`, 00:04 to 00:15 UTC on January 2), 335 of the app's suites: 3,126 tests passed and one skipped.
- **Before that, L213's run of the kit over this tree** failed four tests of these rows. One was the exports' proof, which was expected. In the other three the app was right, and each test had claimed something of what stands beside its subject.
- **Mistakes put in, one at a time:** 40 in the kit, in SourceNoteKit and in the flow index's generator. 39 were caught. The other made a ranking over several eras read the years of the first alone, which no page of the app asks for, and its test had numbers where the first era says what both do. It has a second set now, and catches it. Four more in the app were each caught by the test that is for it: three in Browse's sections, and one in *Flows*.
- **A hidden Mac copy,** walked three ways (23:52 to 23:57 UTC): *All Classes*, and the ranking's controls in a narrow window; *Flows*' pairs, its list for *Focus* searched and opened again, and a file's card; and the files of 1948 to 1960, with both of `868.00`'s. 22 pictures, all looked at. Nothing of it was on a display.
- ***Flows* as a reader comes to it:** its UI suite's five tests passed on the iPhone, in 238 seconds, and on an iPad Pro 13-inch under 27.2, in 231.
- **The pictures:** 179, all looked at: 102 on the iPhone and 77 on the iPad, with windows of an iPhone SE's size and of two narrower iPads', in the light and in the dark, up to the largest text size.
- **The landing set,** on `0dc7daf00` over `f4fb0f8d4`, all passing (00:34 to 01:18 UTC on January 2): `swift test`, 7,296 tests in 848 suites; the unit target on an iPhone 17 under iOS 27.0, 11,722 tests in 1,487 suites, 17 of them skipped; both apps, with no new warning; and the repository's eight checks. It started by itself after `3-app`, once a script had found every run as it should be. It differs from what the jobs built in two test files, those of the mistake that had got past.

**Found, and left** (`L215-findings.md`):

- **The manual of 1910 to 1949 has the names of about 14,900 more documents' files,** in four parts that the app doesn't read: conferences and the first years of the United Nations (182 files, 8,344 documents), the Department and its missions (640 files, 4,216), other countries' diplomats and consuls (317 files, 1,770), and class 0 (62 files, 539).
- **49 numbers used both before and after 1950 stay one file,** with 851 documents, since the app can't read what the older manual says of 38 of them (classes 0, 1 and 5), and the other 11 mean the same in both periods or are named by one manual alone. The part of the manual above would settle those 38.
- **177 documents of 1950 to 1963 have a file with no name.** Most of the numbers are misprinted, or in no manual.
- **At the largest text size *All Classes* breaks its numbers in two:** a count on an iPhone (*4,95 / 9*), and on an iPad the rank from the tenth row on. The rank's column is 44 points wide at every size. It's older than these rows, and L202 has been told.

**For what comes next:**

- **For testers** (the page of answer 1121): "In Archival Analytics, in Browse ▸ Archives, and in an exported collection, the State Department's central files from 1950 to 1963 now say what they're about: *Korea — Political affairs*, *International conferences at Geneva*, *United States — Bases in the Philippines*."
- **For the analysis guide:** its versions are L209's 1.70, L214's 1.72 and this row's 1.73, since the guide's own changes take 1.68, 1.69 and 1.71 (#2473). This branch has them all since the merge of `v2` at `abc727fd4`.
- **For the owner's device pass:** *Flows* between central files, *Focus*, 868.00, and both of its files' cards; *Archival Analytics*, *Central-file classes*, *1948–1960*; Browse's section *1950–1959*; and *Flows*' ⓘ on a file's name.
- **Pictures it makes stale:** none beyond L214's. `ipad/browse-archives.png` was held beside this branch's own picture of that page: the same ten files, with the same counts.
- **Owed:** the web edition's note, after the merge, one for both rows.
- **At the head (2027-01-02):** `v2` at `f4fb0f8d4` (#2477), merged the evening before as `4b02b5cef` from L216's pushed head, `feffae263`, which both sides hold. Two documents conflicted, the editing files' log and the captures' ledger, and both keep both sides. Outside the documents the tree is the tested one, `0dc7daf00`.
- **Merged** as #2478, `b5b59af38`, a squash onto `f4fb0f8d4` (#2477) at 02:29:13 UTC on 2027-01-02, by the orchestrator, from its head `410e205d1`, whose tree, `cd37306b3`, it keeps; auto-merge was off, and it closed no issue. A and B both passed on that head. Its landing set ran at `0dc7daf00`: 7,296 package tests in 40 targets with none failed, and 11,722 unit tests, of which 11,705 passed, none failed and 17 were skipped, with no new warning. Recorded by L213, at its head.

**L216. A list of a document's highlights in the Research rail** (answer 1100, items 21 and 27). Medium; shared code. By L207's session.
- A highlight is only a color on the page, so a reader who uses VoiceOver or a keyboard can't find one, recolor it or take it off. L201 found it, and would have filed it for later.
- With it, a mark that tells the amber of a passage that needs review from the green, without red.

**L216's record, 2027-01-01.** Built on `claude/l216-highlights-in-the-rail` from L207's head (`a81612f1e`), in L207's session with a worktree of its own. L207's later heads are in it, and L201's, which landed before it, the last of them the pushed one, `735f5a865` (`5c6945ad9`, 14:37 UTC on January 1), with L200's pushed head and `v2` at `6376c0f1f` in it. The owner's answers 1100 and 1107 to 1110, with 1095 for what VoiceOver says of a change. Shared code: three files of `FRUSCoreKit`, one of them new (`HighlightLanding.swift`). No index version, no bundled file, no stored property, and no iCloud change. No pin moves: not the page's eight, the scripts' three, or the exports' three.

**Shown first, in 1.1.1:**

- **A highlight was a color on the page and nothing else.** To find one again, a reader scrolled until it showed. VoiceOver reads a highlighted passage like any other (L201's find), so its reader couldn't find one at all, and couldn't take one off, since that needs a tap on the page.
- **A passage that needs review doesn't answer a tap,** so only the review's sheet could take it off.
- **Its amber is hard to tell by itself.** On a light page it's closer to yellow than any other two of the eight colors are to each other (OKLab distance × 100: 5.8, and 7.8 for the next pair). Without red it looks like green (1.1 to 1.4).
- **A note could be attached to a highlight only right after it was made.**
- **VoiceOver wasn't told whether a section of the rail was open.** It read "Notes, 1" either way.
- ***Add Note to Highlight* outlived its highlight.** Make one, take it off, and the rail still offered a note on it, which would then belong to nothing.

**What it does now:**

- **The Research rail has *Highlights*, between *Notes* and *Tags*,** on iPhone, iPad and Mac. It's folded at first, with its count. It lists the document's highlights in the order of the page, ten at first and the rest behind "+30 more". A row has a bar in the highlight's color, the passage's first words, the color's name (the reader's own, where they've given one), and *Note* and *Needs review* where they apply.
- **A row goes to its passage,** which stands where a footnote's entry lands, and flashes. Where the rail covers the page, it closes.
- **Its … has the seven colors, *Open Note* or *Add Note*, and *Remove Highlight*.** So has the row itself, touched and held or right-clicked. On iOS 27 a swipe to the left offers the removal too.
- **To VoiceOver a row is one button,** and the menu's items are its actions. After a removal it's on the next row. On iPhone and iPad a chosen row takes VoiceOver to the passage too, to the start of its paragraph, from where it reads on.
- **A passage that needs review has a line over its words,** for every reader, on the page and on the Mac's paper. Its row says *Needs review*, and *Review…* in its menu opens the review.
- **All six sections of the rail say whether they're open.**

**Checked:**

- **Before any build:** the way to a passage was run in WebKit on two real documents, 15 cases, all right: two paragraphs, the page's top and its end, a wide table five ways, the dark, Reduce Motion, two rows in a moment, and places that aren't in the text, where nothing moves. No letter's place changed, and no page grew. The amber's line was drawn there too, on the page, in the dark and in a printed copy: 3.64 to 1 at the least against the tint. The … of a row was drawn on the Mac in four wrappings at two text sizes. All the scans that need no build pass. The section's own file was then run in a small hidden Mac program beside the telegram's page, with the guard watching: its rows, both its menus, the way to a passage and the words for VoiceOver, all right (13 checks).
- **On the Mac, with no build of the app** (`1-types`, 15:27 to 15:37 UTC on January 1, at `5c6945ad9`): the compiler over every file this row wrote, for both systems, with nothing to say; the 314 tests that read the sources; and the 48 tests of the kit's five suites that it touches, all passed.
- **Its own unit suites** in an iPhone 17 under iOS 27.0 (`2-app`, 15:43 UTC): 96 tests, of which one failed, every time: it counted a page's sheets of paper and then chose a row on the same page, which stays laid out for paper (`7f8107bdd`). The three suites that scroll a page then ran 20 times over, 460 repetitions in all, and nothing else failed in any of them. At `b3db6eeb9`, from which only the swipe's UI test has changed since, the 421 suites that the change can reach: 3,374 tests, all passed (`4-last`, 17:49 to 18:00 UTC).
- **Its UI suite,** first at `5c6945ad9`: 3 of 4 on an iPhone 17 (iOS 27.0) and 3 of 4 on an iPad Pro 13-inch (27.2). The fourth gave up on "+3 more", which was in plain sight (`055dc2bcf`). At `b3db6eeb9` 4 of 4 on each, in 127 and 100 seconds (`4-last`, 18:12 to 18:32 UTC).
- **The UI suites that meet the rail,** at `b3db6eeb9`, this row's own among them: on the iPhone 19 passed and 2 that are an iPad's skipped; on the iPad 13 passed and 2 skipped in Full Screen Apps, then the rail's four map tests one by one, and in Windowed Apps the rail's five and four of the auxiliary windows'. One of the map tests met the window that the one before it had left, and passed on a fresh app (`6-map`, 18:55 UTC).
- **Looked at on the Long Telegram** (`2-app`, 15:58 to 16:32 UTC), with none, three, five and forty highlights: an iPhone 17 at the usual text size, at the largest ordinary one and at the first and the largest for accessibility, and on its side; an iPhone SE at the usual size and the largest; and the iPad at the usual size and the largest, and on its side. Nothing is cut that the owner's page doesn't cut. A row's passage stands 30% down the page on each, also when it's chosen again, and on a page that the reader has pinched larger. The menu is the same from the … and from a touch that's held, with its dots in their colors and a check at the row's own. Each … takes touches in 44 points by 44 at least. A full swipe takes nothing off by itself.
- **With VoiceOver itself,** on the iPhone and the iPad: a row is one button, "Policy, blue. degree of cohesion, firmness and vigor which Western World can muster", with "Has a note", "Goes to the passage" and its actions. *Remove Highlight* from the menu, and as an action, says "Highlight removed", and VoiceOver is then on the next row. **After a row was chosen it went to the iPhone's Back button,** since the rail closes, and on the iPad it stayed on the row. The paragraph that the passage begins in takes the focus now (`6f53c0d1f`), and VoiceOver was there each time: after waits of 0.6, 1 and 1.5 seconds on the iPhone, and of 0.3 and 1 on the iPad (`3-mac`, 17:08 to 17:24 UTC). The next steps read on from there: "(2)", "Gauged against Western World as a whole, …", "(3)". And once more with the rail closing at its usual pace, where VoiceOver went straight there (18:25 UTC).
- **In the dark,** the section and the amber on the page, on the iPhone and the iPad (17:14 and 17:24 UTC). `2-app`'s own pictures of it had come out light: the script had set the simulator's look at its start, and that held against the test's own change.
- **Forty rows** scroll at 60 frames a second. In the walk, under XCTest, four drags through them had held the main thread for 2.7 seconds in all. So the app scrolled its own rail, on the iPad and with no test about: 573 to 575 frames over 3,498 points, 16.7 to 17.4 ms apart in the mean, and in the last of three runs none over 25 ms (17:42 to 17:46 UTC). On the iPhone, under XCTest, the rail opens in 0.1 second of the main thread with the section folded and in 0.15 to 0.19 with forty rows in it, ten rows unfold in about 0.1, and the other thirty in 0.17 to 0.26.
- **Under iOS 26.5,** which L207 hadn't run either, on an iPhone 17 and an iPad Pro 13-inch (16:34 to 16:52 UTC): the section, its menus, the way to a passage and the sizes are as under 27, and the swipe isn't there, since a row can swipe in a list alone before iOS 27. A finger that's drawn sideways over a row counts as a tap, as on any button, and the page goes to the passage. L207's edit menu (6 tests), its card, its list at two sizes and *Add Highlighted Passages…* are as under 27 too. The menu bar of an iPad under 26.5 wasn't reached.
- **L207's last look:** *Document ▸ Highlight Selection* in an iPad's menu bar in the dark has each dot in its color, and ⇧⌘H highlights in the color used last.
- **In the Mac app itself,** hidden (`3-mac`, 17:31 to 17:35 UTC, at `6f53c0d1f`): three walks, 45 checks, all right, and nothing on a display. The section is folded at first, with its count, and has ten rows and then forty. A row's passage stands 30% down the page, and the rail stays. In a window 780 points wide, where the rail lies over the page, it closes. The menu is the same from the … and a right-click, with the dots in their colors. *Open Note* opens the note in its window. VoiceOver is sent "Highlighted as Succession, teal" and "Highlight removed". *Review…* and a row whose words are gone each open the review. *File ▸ Print…* puts the amber on paper with its line (1,757 pixels of it), and the page is as it was afterwards.
- **Thirty-one mistakes put back one at a time** (`4-last` and `7-swipe`, 18:00 to 18:59 UTC), each asleep in its build until a run named it. Each failed the test that is for it, 24 in the unit suites and seven in the UI suite. Before the set started, a script had read every run of the last jobs, and it was tried first on results made up to be wrong in sixteen ways.
- **The landing set,** at `63748b539` over `abc727fd4`, passed the first time (19:02 to 19:45 UTC on January 1): 7,247 package tests in 40 targets with none failed; 11,685 unit tests, of which 11,668 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones.
- **Not run:** a device, VoiceOver on a Mac, Tab through the rows there, and an iPad's menu bar under iPadOS 26.5.

**Found, and left:**

- **VoiceOver isn't taken along by the app's two older landings:** a footnote's entry, where a link leads to a note, and an index's entry, where a *See* link leads. By the code, and not tried. The way this row does it would serve both. Offered for L217.
- **One part of `paragraphTakesTheFocus()` can't fail,** as L217's session found: that the paragraph has no ring. WebKit draws none on a page that isn't in front, and a test's page isn't: with the style taken out of the script it's the same. L217 mends it there, since it came after the landing set.
- **A page that's drawn again lands a second time once its images are in,** also where the reader has scrolled by hand meanwhile (since L173). This row lets go of that place only for a reader who has chosen a highlight, and `placeIsLetGo()` holds both.

**For what comes next:**

- **For testers** (approved, answer 1110), on iPhone, iPad, and Mac: "The Research rail lists a document's highlights. Choose one to go to its passage, or use its menu to change its color, open its note, or remove it."
- **For the release day,** for the owner's word then: both Quick Starts name the rail's sections (`iOS-Quick-Start.md:124`, `macOS-Quick-Start.md:117`).
- **For the owner's device pass:** open *Highlights* in the rail, tap a row, and see the page go there; then a row's …, *Teal*, and look at the page.
- **Pictures it makes stale:** eight in the manuals, all with the rail or an amber passage in them, of which six are stale already; the second frame of the App Store's sets for the iPad and the Mac; and the website tour's picture of the rail. The list is in `Docs/screenshots/README.md`.
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-01):** `v2` at `abc727fd4` (#2476), merged as `631cc915a` from L201's pushed head, `735f5a865`, which both sides hold, with no conflict and no file changed.
- **Merged** as #2477, `f4fb0f8d4`, a squash onto `abc727fd4` (#2476) at 20:08:08 UTC on 2027-01-01, by the orchestrator, from its head `feffae263`, whose tree, `6f87105eb`, it keeps; auto-merge was off, and it closed no issue. A passed. B got no machine on GitHub ("not acquired by Runner of type hosted"), so it was merged on the Mac's landing set (the owner's answer 648). That set ran at `63748b539`: 7,247 package tests in 40 targets with none failed, and 11,685 unit tests, of which 11,668 passed, none failed and 17 were skipped, with no new warning. Recorded by L214 and L215, at their head.

**L217. Accessibility, the rest of what was found** (answer 1100, items 22 to 26 and 28). Medium; shared code. By L201's session.
- *Provenance* on the semantic map without color; the cross-reference graph's dates, its card and its list button; comparisons by month and by day in VoiceOver; and a dark blue word in the dark appearance.
- **On the Mac, *File ▸ Print…* cuts a table that's too wide for the paper** (L201's finding 5, December 31). 82 tables in 58 documents of 37 volumes lose their last columns, and nothing says so: WebKit shrinks a page to half its size at most. 1.1.1 does the same. It lands after L207 and L212, whose rules for paper it goes into.

**L217's record, 2027-01-02.** Built on `claude/l217-accessibility-the-rest`, from L201's head (`f4b21911f`), which is on `v2` as `abc727fd4`, in the same session, in a worktree of its own. L212's head (`109156031`) came in for the rule about paper, and its newer one, `6e20e81bc`, with L201's code, L200's and L207's in it, and L201's landing head `a86016f2a`. L216's pushed head `feffae263` came in next, whose files are `v2`'s at `f4fb0f8d4`, and on January 2 L212's head, `583346679`, with L218's, L213's, and L214 and L215's in it, and then the commit that L212 landed on, `293b2e913`, with `v2` at `1de94fbd8`. The owner's answers 1126 to 1129, 1135, 1142 to 1144, and 1153. Two of its changes began as findings of L201's (7 and 8). Shared code: `Semantic/`, `CrossReference/`, `Analytics/` and `TEI/ReaderPrinting.swift`. No index version, no stored property, no iCloud change, and no bundled file. The rest of issue #2428, with a finding of L201's.

**Tried first, in the app as it was:** On an iPhone's graph, a document chosen in VoiceOver's list opened its card, and the card's *Recenter* and *View Document* were nowhere in VoiceOver's reach. Two terms compared by month or by day had one stop for both: "1941 to 1961, varies between 0 and 43, 4 series". Chronology's chart, over three months, read "Apr 9, 1961 at 12 AM to Apr 23, 1961 at 12 AM, varies between 1 and" so many (L201's trial).

**What it does now:**

- **One kind of source, era or download is shown alone on the three maps,** from a menu beside *Color by*. The rest turns gray, as under a scope. The key gives the kind and its count, and what's saved or exported is what's in color.
- ***Dates* opens from a calendar at the end of the strip** under a document's cross-references, and holds the timeline to exact days. The graph's saves follow.
- **VoiceOver goes to the card of a document chosen on an iPhone's graph,** which the graph's own list had hidden. On an iPad and the Mac, the button that shows the list says whether it's open, by its blue and with *On* or *Off*. On an iPad that comes after the button's name, since a bar there hands VoiceOver the name and nothing else.
- **Charts over days have stops for VoiceOver,** in Chronology and *Corpus Analytics*, each as long as leaves fourteen or fewer, and one for each term compared. With its stops Chronology's chart lost the audio graph that Swift Charts makes, so it has one of its own now: all the documents of each bar, and then each volume's, by the legend's names, where Swift Charts had their files' (*frus1961-63v10*).
- **A note's words in a dark color are drawn lighter in the dark,** in their own hue, until they reach 4.5 to 1. The color chosen is what's stored, copied, exported and shown in the pickers.
- **A table wider than the paper prints whole,** in smaller type, and the text around it keeps its size.
- **On an iPad and a Mac a footnote's card keeps its own width,** and opens to the left of its number where there's no room on the right.
- **From a Mac's keyboard, ↑ and ↓ go through the Research window's documents and its *All Notes*,** and Return opens the one you're on. Each line of that row has the title's white on the blue.
- **On an iPhone at iOS's five text sizes for accessibility, the banner over a document that has changed** is its sign and *Review…* on one line, and VoiceOver reads the sentence from it.
- **With VoiceOver on, a link to a footnote or to an index's entry takes VoiceOver there too,** on iPhone and iPad, a second after the page. Only the page went there (L216's find). A document that a link has just opened is given the keyboard first, since VoiceOver isn't told of a focus in a page without it. A highlight chosen in the rail has the same (L216's).
- **A link to a footnote of the document on the page leads there each time it's followed.** A second tap on the same one did nothing, since the page knew a footnote by its name alone. That's 1,434 links, in 1,189 documents, and it's in 1.1.1 too, by its code. On an iPhone, an index's *See* had the same fault once after each return from another document or tab. And there a document opened at a footnote went back to it when the reader came back, if they had followed a link to another of its notes meanwhile. None of the three is so now. On an iPad with Browse's list beside the page, the page is made anew when the reader comes back from another document, so it stands where it was first opened, now as before.
- **Nine small buttons have a hidden one of 44 points behind them,** since the shape that #1918 gave them did nothing: *Filter*, *Checklist* and the two page arrows in Search, *Clear* and *Apply* under its facets, the two under a document, and a summary's *Stop*. In Search no touch tells the difference: where nothing else is as near, iOS gives a button a touch beside it by itself. The hidden ones hold the 44 points if something comes to stand there.
- **Besides:** the comment over `CollectionFollowsOtherDevicesTests` says now which test holds the row that another device adds (L212's finding 7).

**Checked:**

- **Before any build:** the paper's rule in WebKit, on US Letter, A4 and turned paper. The brief's count of the tables that are cut was mine, and wrong: printed one by one, 51 lose words, in 36 documents of 25 volumes, and not 82. Now the five widest lose no letter, 258 of the 269 wide ones are in type of 6 points or more, and five in type under 5. A document with no wide table is the same, pixel for pixel (five of them, on the three papers, read again on January 2 over L212's rules).
- **The paper again, with L212's page breaks beside it** (January 2, before any build). The fitting needs a size container, and the first version put every table in one. WebKit leaves room between two rows where a page ends, and in a container it kept that room after L212's rule had moved the attachment to the next page whole. So two rows stood up to a line apart, and in two prints an attachment's last line went to a page of its own. L212's own sweep showed it: `frus1977-80v04` d95, at 24 heights, took 562 pages where L212's rules alone take 557. Any container does it, wherever it stands, and nothing else can go by the paper's width: a media query has the window's. So only a table wider than the text's column on an ordinary page is fitted now. The 358 tables that I had measured, each of 499 points or more, come out as they did, on five settings, and a document without one prints as by L212's rules alone. `anAttachmentsRowsKeepTheirPlaces` holds it, and fails with the first version.
- **The dark colors,** by the app's own file, in a text view on the Mac that was never shown: the eight colors of the owner's page to one step in 256, a letter typed into navy stored in navy, and navy again in the light.
- **The kinds' counts,** worked out twice: by the colors, and by the volumes.
- **The graph's days in 16 time zones,** over every day from 1861 to 1992: a day chosen is the day drawn, on the 114 that don't begin at midnight too (#1327).
- **The closed issues, by each screen's name.** #2380 gives each map of Series Maps a third of the page, and its rule didn't know of the new menu. It does now, and a UI test looks with the menu on.
- **A footnote's card,** in WebKit on the Mac, over 412 notes of 62 documents, each with its number on the last line in view. Under 200 points wide, then off the screen: on an iPad Pro with the rail open 62 and 19, and now none and none; on an iPad mini held upright 63 and 23, and none; on a Mac in a window of 1,180 by 800 with the rail open 37 and 6, and now none and 2; and in the Mac's narrowest window 65 and 37, and now none and 3. Those that are left are notes of 600 letters or more. In Chrome's engine too, where the web edition may use it: none off the screen and none under 200, on a phone's page, a tablet's and a laptop's.
- **The chosen row's lines on the blue,** in a list of the Mac's own, in a small program that was never shown. SwiftUI's two grays read 3.52 and 1.94 to 1 in the light, and 3.96 and 2.06 in the dark. Where each line asks what it's drawn on, each reads 5.46 and 6.32 like the title, and a passage, on a ground of its own, 4.68 and 5.37. Every other row is the same, pixel for pixel.
- **Six styles of button, each with seven real touches,** on an iPhone 17 under iOS 27.0. Only the plain style and one of our own take a touch in the whole of their label's 44 points. iOS's own, the borderless and the two bordered ones gave a touch 18 points under their middle to the tile below.
- **VoiceOver after a link,** first in WebKit with no window: a real document's twelfth note and an index's tall entry each take the focus once, and the page stands where the link alone leaves it. Then with VoiceOver itself, on an iPhone 17: in the app as it was it went to *Back*, to the document's title, or to the heading *Index*. Now it's at the entry after each of five links: a footnote of another document, one of the same document twice, and an index's *See* twice. On an iPad Pro 13-inch under 27.2 the same five, and the same three before (11:05 UTC on January 2). With the note's focus alone VoiceOver stayed on *Back* after the first of them; ten ways in were tried, and the page has to have the keyboard first.
- **The same link again,** in the app as it was and as it is, by touch, on Document 256 of *1958–1960, Volume XII*, whose note 3 says "See footnote 5 below". On an iPhone 17, in the app as it was, the second and the third tap did nothing, coming back from Document 254 the page was at note 1 again, and an index's *See* did nothing after a return. Now each tap leads there, the page is where it was left, and the *See* works. On an iPad Pro 13-inch under 27.2 the second and the third tap did nothing either, and lead there now; coming back from Document 254, its page is made anew at note 1, before and now. On the Mac, too, the second and the third tap did nothing before and lead there now.
- **Before any simulator,** at `179aa094c`: the compiler over 34 files of the app and the kit, for iOS and for the Mac, and the 29 test files with them, with no warning; the 318 tests that read the sources; and the kit's own 4,898 on the Mac. Three of those are proofs of the maps' exports, which wrote their new lines once, 463 and none removed.
- **Unit suites, before the landing set,** on an iPhone 17 under iOS 27.0: the 541 that call, name or scan what the row changed, 4,600 tests at `179aa094c`. 4,594 passed and one was skipped. Two failed for a fault of this row's own, the chosen row's grays, and three find the walks' helper, which no build of ours ships. After each mend the suites that it can reach ran again, 227 with 1,898 tests and 132 with 1,358, and the last suite with its two neighbors. Nothing fails now but those three.
- **UI suites:** `SeriesMapsViewsTests`, 8 passed and 1 skipped on each of an iPhone 17 and an iPhone SE (3rd generation) under iOS 27.0, and 7 of 7 on an iPad Pro 13-inch (M5) under 27.2, each by itself on a fresh boot of an erased simulator. `SearchHitAreaTests`, 10 of 10 on all three. `SearchActionsBarFitTests`, 6 of 6 on both phones. The new test of `AuxWindowCloseTests`, on that iPad.
- **Looked at, by a walk of this row's own,** on both phones and the iPad: one kind of source and its key at three text sizes; *Dates* in the light and the dark, a day chosen in it, and what the timeline then shows; the card of a document chosen on the graph; two terms and one compared by month and by day, and Chronology over three months; a note's eight colors in the dark, copied and pasted; the banner over a changed document at three text sizes, and what *Review…* opens; every footnote's card of two documents, with the rail open and without it; and the two buttons under a document, touched up to 21 points off their middle. On the iPad, one kind of source at the ordinary size, and at the largest by `SeriesMapsViewsTests`, whose picture has *Central Decimal File* alone.
- **In the Mac app itself,** hidden, over the whole series (11:38 to 12:05 UTC on January 2). *Lot Files* alone is 2,500 documents in 8 volumes, on each of the three maps, and presidential libraries inside 1961–63 are 3,951 in 9. On the graph of Kennedy's letter to Khrushchev of October 27, 1962 (`frus1961-63v11` d95, three hops, 260 documents) *Dates* showed October 16 to November 20, 1962, then a span with 8 of them and a day with none. The list's button says *On* as the graph opens, *Off*, and *On*. *File ▸ Print…* put all 392 words of 1891's table of 20 columns on the paper, and the 169 of another document's; that one printed the same pages in the dark, from a narrow window. In the dark, navy reads 5.45 to 1 in a collection's note and 4.97 in Research's, and red 5.26 and 4.84, while the note keeps the color that was chosen. ↑, ↓ and Return went through both of Research's lists, and the row was still chosen after a document had opened from it. Its lines read 5.46 to 1 in the light and 6.32 or more in the dark, and a passage's 4.68 and 5.38. A footnote's card is 340 points wide beside the rail and half the page in the narrowest window, and none of 22 leaves it. A link to a footnote led there three times of three, where the older app did once. From the last commit (12:50 to 12:57 UTC), Chronology's chart has its stops there and an audio graph of all its documents and each of four volumes, and the graph's walk was right again, 14 of 14.
- **Each guard was seen to fail** (12:29 to 12:50 UTC on January 2, and 13:05 for a footnote's card): thirty-nine mistakes put back one at a time, and thirteen more in the text of the sources, each caught by the tests meant for it. The finished code had passed those 119 tests first. One guard hadn't held: with the card's own width taken away its test still passed, since the one note in it was so long that it went to the left by itself. It has a short note as well now. On an iPad, the state of the list's button as a value fails the test that reads the bar. **One thing no test can tell:** with the hidden buttons put away, the ten touches of `SearchHitAreaTests` pass just the same.
- **The landing set,** at `ea5fb06e5` over `7da0cb910`, was clean the first time (13:06 to 13:54 UTC on January 2): 7,336 package tests in 40 targets with none failed; 11,883 unit tests, of which 11,866 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones. It started by itself, with the 318 tests that read the sources in front of it, once a script had found every run before it as it should be or accounted for. At 12:57 the same script had refused, for the two mistakes that nothing had caught.
- **Not run:** a device, and VoiceOver by ear on one (`L201-walk.md`, steps 6 to 11).

**Found, and left:**

- **A document's undated references stay in the timeline's *Undated* column** whatever days are chosen, as after a drag. *Dates* doesn't count them, and doesn't say so.
- **McNamara's table of Soviet forces (`frus1961-63v08` d112) is wide only because its file has four rows of headings in one.** It prints in type of 3.4 points. A row for the note to the Office.
- **Two rows of a table that is fitted can still stand up to a line apart on paper,** where it's in an attachment that fits on a page and moves to the next. Of the 269 wide tables that I could find again in the files, 192 stand in an attachment, in 111 documents. Before this row such a page was printed smaller, or cut.
- **At least 15 more of the Mac's lists open their rows by a click alone** (`L201-findings.md`, 6). The owner keeps them for a later version (answer 1142).
- **The chosen result in the Mac's Search window has the same two grays on the same blue** (`L217-findings.md`, 3). SwiftUI's own read 3.52 and 1.94 to 1 in a list of that kind. I haven't measured it in the window itself, and it's as it was. L202 takes it.
- **On an iPhone SE at the largest text size the notice over a document's graph takes the whole page,** and the graph, its strip and *Dates* stand below the screen's edge (`L217-findings.md`, 1). It was so before, and the sheet doesn't scroll. At the same size "Provenance" is cut in *Color by* (2). L202 takes both.
- **Of a button that it draws itself, an iPhone's or an iPad's bar tells VoiceOver the name and nothing more** (`L217-findings.md`, 6). So each hint that the app gives such a button is lost, and so is the "Selected" of the Research rail's own: on an iPad held sideways only its blue says that the rail is open. It was so before, and it's left as it is.
- **On an iPhone, a document drawn again in the dark sends VoiceOver to the tab bar** (`L217-findings.md`, 5). On an iPad it stays in the page. It was so before.

**For what comes next:**

- **For testers,** if the owner wants a line: "On Series Maps, a menu shows one kind of source at a time."
- **Pictures it makes stale:** none that isn't already. The six of a document's graph are since L190, and have this row's two changes too: the list's button is blue while the list is open, and the Mac's timeline ends in a calendar (`Docs/screenshots/README.md`).
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-02):** `v2` at `7da0cb910` (#2481), merged as `a4aade7be` from L212's pushed head, `70423974b`, which both sides hold, with no conflict. The landing set ran on a later commit of the same branch, `ea5fb06e5`, so outside the documents the tree is the tested one.

**L218. People, downloads and Search, seven small faults** (answer 1100, items 3 to 9). Small to medium; shared code. By L200's session.
- Eight pairs that a person's page offers to merge back; the name after a reader's merge; the Mac's *Volume Not Downloaded*; a download forgotten between two tries; filters with no chip; a sentence in Related Documents that isn't always true; and a word on the two fingers that narrow a chart's years.

**L218's record, 2027-01-02.** Seven small faults, items 3 to 9 of the owner's answer 1100. In L181's session. Shared code: five files of `FRUSCoreKit` (`Search/PersonClusterer.swift`, `Search/IndexingPipeline.swift`, `Models/PersonMentionStore.swift` and `Search/SearchLayering.swift` in a comment, `RelatedDocuments/SimilarityModel.swift`). **Each device groups its people once more, at version 17.** No index version, stored property or iCloud change.

- **3. People whom the app's data holds apart aren't offered as one.** Thirteen pairs of the 169 that a full library offers, where L183 counted eight. L183 counted by the reason that was recorded. The rule asks the data now: is one of the two held apart by it, and the other reconciled? That takes in five that were left undecided for another reason.
    - **The eight:** Adlai Stevenson II and III; Hamilton Fish, Secretary of State, and the congressman of 1979; Charles Erwin and Charles Edward Wilson; Richard Hallock Davis and Richard Davis; M.J.L. Greene and Myles Greene; James D. Hughes and James Hughes; Franklin Murphy and Frank Murphy; and two officials named Donald S. MacDonald.
    - **The five:** Hamilton Fish and Hamilton Fish, Jr.; Earle G. Wheeler and E. Romney Wheeler; William McChesney Martin, Jr. and William F. Martin; and the later Donald S. MacDonald with Donald Macdonald and with Donald A. MacDonald.
    - Someone held apart is still offered with a person the data doesn't have (three pairs), and so is a pair that the tie rule left.
- **4. A merge is kept under each person's main entry** and not their first in order of volume, as a saved search is since L183. A separation is applied before a merge, so separating a merge's own entry took the merge with it. **Merges already made stay as they are** (decision 1941).
- **5. The Mac's *Volume Not Downloaded* shows its download as it goes, and says why one failed,** with *Retry*. The three states are one view now, `ReaderVolumeDownload`, which *Not in Your Copy* draws too.
- **6. A download that waits to be tried again is in the saved queue,** so an app that closes in those 5 or 10 seconds goes on with it. Offline a failure wasn't saved either.
- **7. Whatever fills in the *Filters* button is said on the screen** (1114): six chips in *Narrowed by* on an iPhone and an iPad, *No document text*, *No summaries*, *No research notes*, *Project history*, *Project focus*, and *Project focus, only new*. The button no longer fills in for *any of these words*, which no search has read since June 2026, or in *Meaning* for a saved search's phrase, word's beginning or excluded words, which a question doesn't read. A test has a row for each of 21 causes, with who says it.
- **8. *Beyond your library*, with nothing above it** (1115): "94 documents in 19 volumes you haven’t downloaded may be related to this one." It said that they read as close as the matches ranked above.
- **9. The years' box says that the chart takes them too** (1116), for one term by year or by decade: "You can also spread two fingers over the chart to choose its years", and "drag across" on the Mac. It's there whole at every text size, as the box opens. The box doesn't scroll, so the line gives way where there's no room for it and *Reset* both: on an iPhone SE at the largest size once the years are narrowed, and on a phone on its side with the keyboard up. Its text stops growing at the first accessibility size, since at the largest it would be 357 points tall over fields that take 252.
- **Shown first:** with each item's older behavior put back, the tests that should catch it fail, 14 by a switch and five by the older files, and with the row's code they pass. The older rule offers the thirteen pairs, over the whole series. And the Mac's page, in a hidden copy, kept its button and said nothing while a download failed.
- **A view that only just fits can go missing at one text size and not at the next.** The line in the years' box wasn't drawn on an iPhone 17 at three of six sizes, the standard one among them, since the box comes back a rounding error short of the height that it asked for and `ViewThatFits` compares exactly. On the Mac it was never drawn, since a popover there takes the least height that its content allows. It's `YearsNote` now, with a point to spare, and by itself on the Mac.
- **Checked over the whole series:** the people of all 553 volumes, grouped by the older rule and by this one: the same 18,029 people, with the same names, records and counts; 169 pairs offered before and 156 now, and the thirteen that go are those above. The one grouping takes about 8 seconds here.
- **Unit and package tests, before the landing set:** the 568 suites that call, name or scan what the row changed, 4,832 tests with none failed and 11 skipped (at `4113ca762`), and after the years' box was mended the 90 that the mend reaches, 902 tests, none failed. `swift test` whole: 7,314 tests in 849 suites, none failed, and no proof written anew.
- **UI suites:** `YearRangeFieldWidthTests`, 6 of 6 on each of an iPhone 17 and an iPhone SE under 27.0, an iPad Pro 13-inch under 27.2, and an iPad mini (A17 Pro) under 27.0 and 26.5. On the iPhone 17 and the iPad Pro, those of the downloads and of *Filters*: `VolumeDownloadFailureTests`, `DownloadCancelAllTests`, `OnboardingBackCancelsDownloadsTests`, `MeaningResultsSeamTests`, `FilterSheetDoneTests` and `FilterDateRangeHandOffTests`, 14 of 14 on each. On the mini, `KeyboardDismissBarReachTests` and `AnalyticsKeyboardTests`, 5 of 5, and the year range's under 26.5: one tap on *Done* still closes the box and the keyboard together.
- **Looked at:** the six chips on an iPhone 17, an iPhone SE and an iPad Pro 13-inch, by themselves, together and with one turned off in Settings, and by the switch in *Filters* on both phones and an iPad mini; the years' box at four text sizes, and on the phones on their side. There an SE's box is better off: without the line it stands over the chip and cuts its own title and *Reset* once the keyboard is up, and with it the box opens beside the chip, whole. The Mac in a hidden copy: a download that fails, and *Retry*, before and after; and the years' box at rest, with the years narrowed, and over a table.
- **The landing set,** at `ccb2098ad` over `e98e84f19`, was clean the first time: 7,314 package tests in 40 targets with none failed; 11,758 unit tests, of which 11,741 passed, none failed and 17 were skipped; and both apps built, with no warning but the two known ones. The source scans and a last walk of the Mac's years' box stood in front of it.
- **Not run:** a device.
- **Owed:** the web edition's note, after the merge.
- **At the head (2027-01-02):** `v2` at `e98e84f19` (#2479), merged as `ccb2098ad` over `775ff0efb`, the last commit of L213's that both sides held, with no conflict. The landing set ran on that merge, so outside the documents the tree is the tested one.
- **Merged** as #2480, `1de94fbd8`, a squash onto `e98e84f19` (#2479) at 06:51:47 UTC on 2027-01-02, by the orchestrator, from its head `4ff4fbf45`, whose tree, `27b493561`, it keeps; auto-merge was off, and it closed no issue. A and B both passed on that head, B from 05:50 to 06:47 UTC. Its landing set ran at `ccb2098ad`: 7,314 package tests in 40 targets with none failed, and 11,758 unit tests, of which 11,741 passed, none failed and 17 were skipped, with no new warning. Recorded by L212, at its head.

**L202. Gray lines, and the largest text sizes** (#2379, #2381). Medium, by count.
- **Late, because the two issues open at least 15 files** that other rows change.
- **#2379:** `CaptionStyle`, and a scan that fails on the next line drawn in `Color.secondary`.
- **Shows:** each place at the setting that showed it, before and after, on an iPhone SE and an iPad.

**L203. Unused code, and texts with no key** (#2413, #2414). Small to medium; shared code.
- After the rows that open the same four Mac files.
- #2413's last piece is checked at today's index before it goes.
- **What's ours alone goes with it** (answer 1100, item 35): the five types whose tests write the app's real settings, which is #2412's last part; two tests that can fail by timing; the guide's steps that a dozen UI suites no longer need; and four small things that L210 left.
- **Asks the owner:** D4, whether `Docs/EditableContent/` is made from the code (`App-Copy-Strategy-2026-12-04.md`, Copy-7). If so, it's a row of its own after this one.

### Wave 7: what needs a re-index, in one batch

**L204. What the app reads from the volumes' notes** (#2360, #2361, #2363, #2364, #2377, #2386, #2402). Large; shared code. **The owner took it on December 31** (answer 1100, whose items 36 to 38 need it).
- **Three more pieces go in:** 40 documents of 1948 to 1951 whose page is wrong, since two papers stand in the wrong order in the Office's files (the note to the Office lists them); 78 file numbers whose slash fell out in print, 121 documents; and eight volumes that describe their sources in the front matter.
- **Index version 82, once.** Four of the seven need it (#2360, #2361, #2363 and #2386). The other three need the archival files made again, which #2361 owes anyway.
- **Measure #2386 before writing it.** The rule for the space also joins every document's stored text, and a note's text is part of some keys in an Archives Visit.
- **What it costs a reader:** each device indexes its volumes again at the first launch. For the whole series 1.1.1 takes about 13 minutes on a recent iPhone or iPad, and several minutes on a Mac.
- **What it costs the web edition:** its server refuses exports at a new index version until its sessions move its pin.
- **Shows:** a full index at 82 against the kept one at 81 (`~/Library/Caches/FRUS-Explorer/l171/idx81/frus.db`), where every change is one of these; and each file it makes, beside a control.
- **A new issue that needs a re-index joins this row.**
- **It also reads what an editorial note cites in its own text** (the owner's answer 1123, December 31): 4,404 of 8,476 editorial notes name an archival file there, and 4,377 of those have no row today. Its words may need the owner.
- **It also stores six things that the volumes mark** (answer 1125, "Store, no screens"): who wrote a document and to whom, a memo's subject line, who was at a meeting, where it was written, what a passage belongs to, and the hour. No screen shows them in this version. The re-index itself is settled in the owner's own words (1124).

### What has changed since the approval

As of December 31. The orchestrator placed each of these with the row that has its files, and none is an issue on GitHub unless it says so. A row that has landed, or whose landing set has passed, tells in its own record what it gained: L181 to L189, L191, L197, L198, L205, L206 and L211 so far.

- **L188** draws a file that was cited both before and after 1950 by what its manuals agree on, in *Flows* and in the ranking (answer 970).
- **L190** starts once L188 has landed, as before.
- **L193** gains, from L191 and L197: a wide table scrolls in a box of its own on an exported web page; a line break in a signature stops printing as an empty line in Word; the export sheet's warning triangle keeps clear of its line at the largest text size; and a headnote's draft says which part it's on and can be stopped. L207's field goes in its iCloud deploy.
- **L194** gains answer 951: a question's row in the search log asks the question again. And it asks what becomes of *Person id*, a column of Person Analytics' two saved tables, which is a number the app gives a person only until its people next change.
- **L196** gains, from L184, L186 and L188: *+ Filter* offers *Front matter* for a question to the whole series, where it does nothing; the Corpus Browser opens with its sidebar too narrow for the three buttons over it; and four menus on the Mac open to one item, or draw two arrows.
- **L197** gains answer 982: bold that Apple's model marks with asterisks in a summary shows as bold.
- **L198** gains, from L184 and L185: a concordance that can't be read shows a blank page; and on the Mac the window says *No results* over the offer to download the search model. By its own finds, three lists of a volume's documents say so when they can't be read (answer 983).
- **L199** looks at words sent in a launch's first moment on the Mac, before the index opens. L184 read in the code that they may never run. It also takes a small mend from L186: a volume whose file is a symbolic link is indexed again at every launch, since the app reads the link's size.
- **L200** gains, from L181, L182 and L184: a list in *Edit* loses its taps while the app is indexing; front matter left out has no chip in *Narrowed by*; and the Research Guide opens over the first test of about 25 UI suites on a new simulator. From L198: the Mac's rows of controls in Search sink by about 50 points when *Collocates* has nothing to show, and at the largest text size on an iPhone SE those controls leave a message almost no room.
- **L201** listens first to a Collocates row, whose place in the ranking VoiceOver doesn't read (L185).
- **L202** gains what the other rows saw at the largest text sizes: the Concordance and Collocates (L185); *Preview length* in Filters (L184); Browse's tiles and *Already downloading…* (L186); Person Analytics' heading, which leaves the charts no room on an iPhone SE (L206); the graph of cross-references' names (L189); and the Research rail's tiles, which break their words (L197). And *Network* in Person Analytics can stay where the reader took it when a volume comes or goes (L206). From L183: an iPhone's keyboard covers the people found in People and in Person Analytics, *Network*'s empty panel runs under it, and two lists cut the line under a name. From L198, three to look at on an SE at the largest size: the end of a collection's preview that failed, the reset's message over the welcome, and *Check Integrity*'s list.
- **L203** gains `accession-series-index.json`, 619 KB that the app ships and never reads (L182).
- **L204** gains 19 documents at the Nixon materials whose notes print the box before the file's name, if it's small beside the rest (L182). And the bundled lists of collections gain the holders of the papers that L208 places, so that the analytics and Browse say the same (L208).
- **L210** also shows a spinner in *Match Files* until the app has loaded its files, where it says for some seconds after an install that this version can't match documents by subject (L198).
- **What had no row has one since December 31** (answer 1100, "1-39"). The rows' records call these finds left, or offered and not taken: L212 to L218 have them now, L203 what's ours alone, and L204 what needs the re-index. L183's, L187's, L188's, L190's, L192's, L193's, L199's, L200's, L201's, L207's, L208's, L209's and L210's are among them.
- **Five stayed out,** as the orchestrator advised: §6 has them.
- **For this version's release day:** the Quick Start's sentence on Browse's filter (L186), and its "four color dots" (L207), with the owner's word on each.
- **And the line at the top of both user manuals comes off that day** (the owner's answer of December 29, 1040). It says that the manual on `v2` is the next version's, and links to 1.1.1's own at the tag `1.1.1-release`: the released apps' About opens `blob/HEAD/Docs/…`, which is `v2`. The website's 39 links to the manuals name the tag as well, since the same evening, so they take the new one then: `RELEASED_TAG` in `Scripts/build_website_pages.py`, the two links in `Docs/Support.md`, and the same lines on the site. When the work on the version after begins, the line goes back, with the new tag. Row L196 has About and Help open a version's own manual from this version on.

---

## 2. The watch on the Office's corpus

**It runs by itself, daily, on GitHub** (decision 853, `.github/workflows/corpus-watch.yml`), and keeps issue #2279 up to date. It comments there only when the Office publishes, takes something out, or changes something the app has to answer at once. If the issue's own date is more than three days old, the watch has stopped. GitHub turns a schedule off after 60 days without activity in the repository.

**Where it stands,** as it read on 2026-12-26: the Office's `master` is still at `e971439bc`, and the app has every change. Seven of the Office's open pull requests touch volumes, and none adds one. Of the four it reads:
- `HistoryAtState/frus#479` gives new dates to 16 divisions in 15 volumes;
- `HistoryAtState/frus#437` changes markup or spacing alone, in 61 documents of `frus1964-68v29p1`;
- `HistoryAtState/frus#438` and `HistoryAtState/frus#467` give new text to three documents and to one.

### What a change means

| What changed in the corpus | What a reader of the app already out gets | What the app owes | When |
|---|---|---|---|
| Text, notes or markup in a published volume, with the same documents | *Check for Corrections* offers the volume. Updating it replaces the text and keeps their notes, highlights and tags, and *After an Update* lists what to review. | The volume's old and new files parsed and compared, row by row (the runbook's D-c0). Then its bundled files. | Read within a day. Taken in at the next release. |
| The same, but the app reads the new file wrongly | The update, shown wrongly | A fix, as a row at the head of the queue | At once |
| Documents added to a published volume | The same offer. The new documents can be read, searched by word, cited and collected at once. They have no place on the maps, no match by meaning and no subjects. In 1.1.1 nothing names them. From the version after it, Browse names a chapter of a volume that comes out in parts on the Office's own day, with the update (L211), and *After an Update* names the documents (L186). | R15, path A | The trigger |
| Documents removed | The update. *After an Update* counts the ones that carry their research as no longer in the volume, and keeps what they wrote. | Path A, at the next release | Read within a day |
| Documents renumbered | The update. Research is kept by a document's number, so a note would stay on the number while its document moved. | A reading of how many notes could be caught, put to the owner, then path A | At once |
| A new volume (its file passes 20,000 bytes) | In 1.1.1 and before, nothing: the app's list of volumes is built in, and the file can be side-loaded. From the version after it, the volume is in every list from midnight in Washington on the day its file gives, and Browse says so (L205). It can be read, searched by word, cited and collected at once. It has no place on the maps, no match by meaning and no subjects, and its page says so. | R15, path B | The trigger |
| A planned volume's placeholder, or nothing under `volumes/` | Nothing | Nothing | — |

**A file can land before the Office's date for it, and can be taken out again.** `frus1981-88v16`'s came nine days before its date, and `frus1981-88v38`'s was taken out for two weeks. So R15 starts when the file lands, with a reading of the file as readers' apps will show it on the day (L205, L211), and the version that takes it in is released no earlier than the Office's date.

---

## 3. The release

### What the Office is likely to publish

- **By its own files, one chapter in 2026:** Argentina, in `frus1981-88v16` (*South America*), with 78 documents' numbers reserved, 31 to 108. Two whole volumes say 2027 (`frus1977-80v14` and `frus1981-88v28`). No other file gives a year.
- **By its pace, any week.** Eight volumes have come since August 2024, from three weeks to almost seven months apart. The last came 108 days before this plan. The longest of those gaps would end on 2027-03-31.
- **A chapter would be a first.** The nearest case is the 47 documents the Office restored to `frus1952-54v09p1` on 2026-10-09.

### R18. The candidate

It starts when L204 has merged, or when the owner has left it out and every other row is in, or when the owner says.
- **The version number is put to the owner then.** The build takes the next free number, 1868 unless 1.1.1 needs it first.
- **The bump,** by `CLAUDE.md`'s list: the build and version, the README and its mirror, both TestFlight notes (what changed since 1.1.1, with the fixes in one line), the debug symbols and the CloudKit schema's stamp. L193's setting is in Production before any archive.
- **The checks 1.1.1 had:** the unit target on iOS 27.0 and 27.2, `swift test`, clean builds with no warning, and every UI suite on the devices its index names. For 1.1.1 that was 206 runs on 12 simulators, in 18 and a half hours. Start from its scripts, `~/Library/Caches/FRUS-Explorer/r14/ui/`.
- **The app's own note** (*What's New* in Browse), in the owner's words.
- **The owner's device pass,** from a guide with one line for each row that changed something they can see.
- **T5, the pictures,** where a row changed a screen that the store, the manuals or the website shows: L189's maps for certain. Both store composes follow, and both iPhone sets.
- **Then `v2` is frozen** until the version is out. It takes what the checks send back, and records.

### R19. The submission

The owner's, as R13 and R17 were: *What's New*, the listing where a row changed what it says, the release settings asked again, the tag, and the website's pages. The Privacy Policy's date is set on release day, and L205's record has the texts that change with it.

### When the Office publishes

**R15. The Office's documents, taken in at once, with the queue paused** (decision 152). About a day and a half, by `New-Volume-Release-Plan.md`: §10b for documents added to a volume, and §10 for a new one.

| | Path A: documents added to a published volume | Path B: a new volume |
|---|---|---|
| **Readers until that version** | They have the documents as soon as they update the volume, with nothing derived. Browse names a chapter on the Office's day (L211) | They have the volume from the Office's day, with nothing derived (L205). Readers of 1.1.1 and before don't |
| **First** | The file read as readers' apps will show it, on the day it lands (the runbook's A0). Then the old and new files parsed and compared: every older document unchanged, and the new ones whole | The file read as readers' apps will show it, on the day it lands (the runbook's step 0). Then parsed, and its structure swept for anything the parser doesn't know |
| **Bundled files** | All 25 that follow the corpus, in 14 runs. Each is compared with a control run on the old corpus, so that every difference is the Office's. The runbook was last rehearsed at index version 78, so the control run is also what shows that the chain is whole at 81. | The same |
| **Vectors** | The volume's entry moved aside, and the whole volume embedded again. Its shard is replaced. | The new volume embedded. Its shard is added. |
| **The shard push (the owner's)** | Before R15's landing set, under a tag, and never to `main` (answer 570) | The same |
| **The semantic map** | Laid out again, and its region names read by the owner (D-2) | The same |
| **Series maps** | Drawn again, after the map | The same |
| **Counts in text** | The documents' count, wherever the manuals, the guide and the website state it | Those, and "553 volumes" in the listing and on the website |
| **Subjects and people** | Taken if the Office's exports have them, and left to a later version if not (D-4, #1696) | The same |
| **What the reader is told** | The version's own note names the chapter and offers the update, to those whose app hadn't told them already, and *After an Update* names the documents (L186) | The version's own note names the volume and offers the download, to those whose app hadn't told them already |
| **What the version owes those who have it already** | The runbook's list at the end of its §10: what their app's page promised them, and what they no longer need to be told | The same |

- **Tests' figures are measured again, never loosened** (the runbook's §8). **No index version is owed,** by either path.

**R16. The final build.** The next free number, and about a day. It shows that only data changed since the candidate, and repeats only what reads data: the unit target, `swift test`, the Mac build, and the UI suites that count the library. On one iPhone and the Mac, the volume is updated or downloaded, and a new document is read, found by word, cited and seen on the map.

**It's released no earlier than the Office's own date** for what it brings (§2).

### If the Office publishes before the candidate

- **R15 goes to the head of the queue,** once 1.1.1 is out. L186 lands beside it, so that a reader is told what a volume gained.
- **Whatever else has merged goes with it.** R18's checks run on that build. The rows that haven't landed go to the version after.
- **While L204 is being built,** the owner says whether the Office's documents wait for it.

---

## 4. Supporting the web edition

**Only what happens today** (decision 852). Sessions here keep `CLAUDE.md`'s four rules, and post a note on each merged pull request that changes shared code. The web edition's own sessions write what it needs, as pull requests for the owner to merge.

- **Its sessions are at work,** and wrote #2434 for the kits' build and tests on Linux. They also filed the eight newer issues. Several say what the web edition did about the same fault, so a row reads that first.
- **They run on this Mac too, in another account,** whose heavy jobs take a lock of their own (`Scripts/heavy.sh` keeps it under each account's home). Until both accounts take one lock, look at the Mac's load before a UI run.
- **Its server refuses 1.1.1's exports until the pin moves,** since the index version moved. L204 would do the same again.
- **#2271 waits for it:** the app takes the web edition's new name once a release of it has that name.

---

## 5. Where every open issue goes

All 97 open at 22:36 UTC on 2026-12-27. The kinds are the owner's page's, and the eight newer ones follow them. **Fault:** a reader is told something wrong, or something doesn't work. **Flaw:** it looks or reads wrong, and nothing is lost. **Speed.** **Ours:** no reader meets it. **New:** an improvement that answer 747 kept for after 1.1.1.

| Issue | What it says | Kind | Goes to |
|---|---|---|---|
| #2347 | An Archives Visit can put papers from unrelated boxes under one “Box 70” | Fault | L182 |
| #2348 | The search log keeps a Meaning search that never ran as one that found nothing | Fault | L184 |
| #2349 | John F. Kennedy is described as “Democratic Senator from Massachusetts” | Fault | L183 |
| #2350 | People and Person Analytics can’t find “Chou En-lai,” as FRUS prints the name | Fault | L183 |
| #2351 | On iPhone and iPad, the search log can name a filter its search didn’t use | Fault | L184 |
| #2352 | The concordance and Collocates find nothing for an exact word (=) or some wildcards | Fault | L185 |
| #2353 | Collocates counts a phrase’s words wherever they stand, not only in the phrase | Fault | L185 |
| #2354 | Dragging across a By Decade chart takes in too many years | Fault | L188 |
| #2355 | A search in All Volumes that finds nothing leaves the list blank | Fault | L186 |
| #2356 | After a volume’s update, nothing names the documents it gained | Fault | L186 |
| #2357 | Erase Everything doesn’t say when it couldn’t empty the search index | Fault | L198 |
| #2358 | Source Explorer finds no film for about 110 letters from before 1906 | Fault | L187 |
| #2359 | Two letters from Athens in 1876 find no film, because a film’s year is misprinted | Fault | L187 |
| #2360 | Almost 5,000 source notes lose the name of the file whose lot they cite | Fault | L204 |
| #2361 | Six kinds of citation aren’t read from the volumes’ notes | Fault | L204 |
| #2362 | About 250 file classes that footnotes cite don’t name their country | Fault | L187 |
| #2363 | 33 documents that print a classification don’t show it | Fault | L204 |
| #2364 | A collection’s page lists whole sentences among its other names | Fault | L204 |
| #2365 | On an iPhone SE on its side, Search has no room for results at the largest text size | Fault | L200 |
| #2366 | Text Color’s first tap can do nothing | Fault | L192 |
| #2367 | On the Mac, Continue reading can’t be dismissed | Fault | L186 |
| #2368 | A list of persons, a list of sources or a packet left open keeps its old contents after an update | Fault | L186 |
| #2369 | Compare with… turns a word cloud of people into one of every word | Fault | L188 |
| #2370 | A selection that ends on a dead link’s † can’t be highlighted | Fault | L197 |
| #2371 | On iPhone and iPad, front matter can’t be left out while a question ranks a list | Fault | L184 |
| #2372 | VoiceOver doesn’t read the score that Collocates ranks by | Fault | L185 |
| #2373 | A collection that prints summaries with no prompt chosen says so only when its export stops | Fault | L191 |
| #2374 | On the Mac, Cancel in the save panel closes a finished export | Fault | L191 |
| #2375 | A document type corrected, then undone on another device, can stay on this one | Fault | L197 |
| #2376 | With no main window open, a handed-over document waits, and downloads don’t pause | Fault | L196 |
| #2377 | A file cited in 1950 reads “Outer Space” | Fault | L204 |
| #2378 | On the Mac, a volume’s page can stay on “Preparing…” after an update fails | Fault | L186 |
| #2379 | Some gray lines ignore Increase Contrast on iPhone and iPad | Flaw | L202 |
| #2380 | At the largest text sizes, Series Maps still cuts words and leaves its maps little room | Flaw | L189 |
| #2381 | At the largest text sizes, six places break words or cut them | Flaw | L202 |
| #2382 | An iPhone cuts the names in four controls at the usual text size | Flaw | L188 |
| #2383 | An iPhone cuts the numbers and names on three charts’ axes | Flaw | L188 |
| #2384 | A document’s cross-reference graph names volumes by their file names | Flaw | L190 |
| #2385 | On the Mac, two lines in Search name things that aren’t there | Flaw | L184 |
| #2386 | Source notes print a space that FRUS doesn’t: “EUR /RPE Files” | Flaw | L204 |
| #2387 | On an iPad, an empty band can stand over Search’s field | Flaw | L200 |
| #2388 | Search’s MATCH strip pushes the results down as it arrives | Flaw | L200 |
| #2389 | An Archives Visit shows “Access: Unrestricted.” in the color for warnings | Flaw | L182 |
| #2390 | A series that Source Explorer can place keeps the link for one it can’t | Flaw | L187 |
| #2391 | On iPhone and iPad, “NARA Catalog API Key Required” shows first even with a key saved | Flaw | L187 |
| #2392 | A saved slice of the semantic map has no years along its side | Flaw | L189 |
| #2393 | On an iPhone, the Axis card covers the lower third of a slice | Flaw | L189 |
| #2394 | Two pages of Archival Analytics are laid out wrongly | Flaw | L188 |
| #2395 | A document’s text is very narrow in the Mac’s collection preview | Flaw | L191 |
| #2396 | A Word export leaves an empty line above some headings | Flaw | L191 |
| #2397 | A collection printed from Safari can leave a heading alone at a page’s foot | Flaw | L191 |
| #2398 | On an iPhone, a collection’s Sort by Date opens only from its words | Flaw | L192 |
| #2399 | A phrase’s result can show only one of its words | Flaw | L185 |
| #2400 | Your Library’s saved table doesn’t say how many collections there are | Flaw | L188 |
| #2401 | VoiceOver reads a chart’s years with a comma: “1,940 to 1,960” | Flaw | L188 |
| #2402 | Nineteen archival files are listed twice at one archive | Flaw | L204 |
| #2403 | The system’s own error sentences reach the screen | Flaw | L198 |
| #2404 | Five texts wait for new words | Flaw | L198 |
| #2405 | On the Mac, two things in menus are never drawn | Flaw | L196 |
| #2406 | A saved search’s word cloud can count fewer documents than its own sentence says | Flaw | L188 |
| #2407 | If the search index can’t be opened, four screens don’t say so | Flaw | L198 |
| #2408 | A dimmed button in a list keeps a bright blue icon | Flaw | L198 |
| #2409 | On the Mac, typing in a long collection’s settings still costs 0.2 seconds a letter | Speed | L192 |
| #2410 | The first search after indexing waits while the app groups its people | Speed | L199 |
| #2411 | Nobody has timed the first word cloud on a new iPhone or iPad | Speed | §6: it waits for a device |
| #2412 | Tests and records: eleven small fixes found while building 1.1.1 | Ours | L181, and L203 for its last part |
| #2413 | Eight pieces of code that nothing uses, or that only tests use | Ours | L203 |
| #2414 | About 50 texts in the Mac’s windows have no key for a translation | Ours | L203 |
| #2415 | Nine animated jumps in the Mac’s lists, to be walked | Ours | L196 |
| #2416 | Summaries have never been tried on an iPhone 15 Pro or 16, or on iOS 26 | Ours | §6: it waits for a device |
| #2417 | iPad: turn to the next document while the Research rail is open | New | L197 |
| #2418 | iPad keyboard: ⌥⌘F puts the cursor in Search’s field | New | L196 |
| #2419 | iPhone: the Lock Screen says which volume of the queue is being indexed | New | L200 |
| #2420 | A project, its Archives Visit and the visit’s packet open as three stacked sheets | New | L200 |
| #2421 | Browse’s button for downloaded volumes looks like a Download button | New | L186 |
| #2422 | Summaries: say which part of a long document is being read, and offer Stop | New | L197 |
| #2423 | The Mac’s menu bar: Back, Forward and the User Manual | New | L196 |
| #2424 | The Mac’s Settings open on the page used last | New | L196 |
| #2425 | The Mac: close the person and term sheets with Escape | New | L196 |
| #2426 | Show Parts marks a collection’s headings and notes | New | L191 |
| #2427 | The cross-reference graph can’t be read at three hops on an iPad | New | L190 |
| #2428 | Accessibility: L161’s list, for a study of its own | New | L201 |
| #2429 | A saved search for a person can go to someone else when a record is separated | Fault | L183 |
| #2430 | The Source Explorer export reports missing rolls for decimal files of 1910 | Ours | L187 |
| #2431 | If Your Library can’t be read, it says “No Source Notes Yet” | Fault | L188 |
| #2435 | In a list of quoted names, the comma stays outside the quotation mark after a name with an Arabic or a Hebrew letter | Flaw | L198 |
| #2436 | Volume Connections piles volumes on one another, and those underneath can’t be seen or chosen | Fault | L190 |
| #2437 | Volume Connections draws both lines on one path where two volumes cite each other | New | L190 |
| #2438 | Volume Connections doesn’t say what its colors mean, and blue and indigo look alike | New | L190 |
| #2439 | Volume Connections names 57 volumes by their files’ names, because the catalog doesn’t list them | New | L190 |
| #2243 | On the iPad, a blank band at the foot of the reader | Older | §6: it waits |
| #2248 | On iPadOS 26.5, Done in Corpus Analytics’ year range can take two taps | Older | §6: it waits |
| #1696 | 47 documents have no subject tags | Older | §6: it waits |
| #2271 | The app’s name for the web edition | Older | §6: it waits |
| #1723 | Siri and Shortcuts | Older | §6: not taken |
| #234 | People in the series’ first seventy years | Older | §6: not taken |
| #2279 | The watch on the Office's corpus | — | §2: it stays open, and the watch writes it |

---

## 6. After this version

**Waiting for something this queue can't give:**
- **#2411:** nobody has timed the first word cloud on a new iPhone or iPad. It takes a device that was just erased, or one that has never opened the app.
- **#2416:** summaries have never been tried on an iPhone 15 Pro or 16, or on iOS 26. It takes one of those devices.
- **#2243:** a blank band at the foot of the iPad's reader. Nine setups didn't bring it back. Since 1.1.1 the app logs what made it, so it waits for the next time it's seen.
- **#2248:** *Done* that takes two taps on iPadOS 26.5. It was seen once, and a test watches for it.
- **#1696:** the Office's subject export.
- **#2271:** the web edition's new name (§4).

**Features left until the owner wants them:** #1723, Siri and Shortcuts (decision 57); a switch in the app that turns iCloud off (decision 264); Apple's Accessibility Nutrition Labels (decision 842), which L201's results bear on; and #234, people in the series' first seventy years (decision 92).

**Copy-7,** if the owner takes D4 (L203).

**Packs of newer data between the app's updates** (answer 937, "Decide later"). It's asked again once the Office has published a new volume while readers have L205's listing.

**What the owner left out on December 31** (answer 1100; items 40 to 44 of the list they chose from):
- **An import that brings a moved highlight's new color.** A highlight has no date of change, so the library's own copy stays. It would take a new field in iCloud.
- **A tap on a group in a document's timeline that narrows the dates to it.** It's a new design (L190).
- **More room for a long phrase in a concordance.** It takes its room from the ends of the lines, on purpose (L185).
- **Small misses that touch a few documents each:** fourteen memoranda and two letters from the Hanseatic cities with no roll; seven letters offered two towns' consulates; 25 references to two first editions that no volume graph draws; a lot cited through two agencies that is two entries in a visit (#1692's design); and a search by subject in the first seconds after an update that brings a new list of subjects.

---

## 8. What only the owner does

- **For 1.1.1:** done. iPhone and iPad's went out on 2026-12-29 and the Mac's on 2026-12-30, and the website has 1.1.1's words (R17's record of the release, §9), Home's since 2026-12-31.
- **The promotional text, on both version pages:** enter the one in `app-store-connect/paste/promotional-text.txt`, with *130 years* for *165*. Answer 999c, of 2026-12-31, replaced the 166 that was to come on January 1 (answers 512 and 903), since the volumes cover 1861 to 1991. Home has it since 13:50 UTC that day, `2bc0ccfb`.
  - **Merged** as #2465, `7a938780`, a squash onto `12c2c11f` (#2464) at 14:41:01 UTC on 2026-12-31, by 1.1.1's orchestrator, from its head `1f65d605`, whose tree, `caceb2c6`, it keeps; auto-merge was off, and it closed no issue. A and B passed on that head. Recorded by L196, at its head.
  - **Done:** the owner had put it in by 13:57 UTC on 2026-12-31, and the App Store's public pages have *130 years* since 14:02:46 (iPhone), 14:02:57 (the Mac) and 14:13:05 UTC (iPad).
- **Once the Office of the Historian answers:** posting the findings of the note to it (`OH-Note-2026-12-22.md`) as issues, if it wants them. The owner sent it a link on December 30, 2026, and offered that (answer 999a). `OH-Note-2026-12-22-Owner-Notes.md` says in B.1 what to do then. The Office has the link, so the note, its folder, and `v2` keep their names and places, and the note never goes to `Completed/`.
  - **Merged** as #2459, `5f1579d2`, a squash onto `d29ec4f6` (#2458) at 21:32:56 UTC on 2026-12-30, by 1.1.1's orchestrator, from its head `9ef32445`, whose tree, `f045080e6`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub had no machine for B, which was cancelled after 15 minutes, so it merged on A (answer 648). Recorded by L190, at its head.
  - **Merged** as #2462, `34940a28`, a squash onto `9d7e0d3b` (#2461) at 04:14:03 UTC on 2026-12-31, by 1.1.1's orchestrator, from its head `58332106`, whose tree, `f368d2605`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub had no machine for B, which was cancelled after 15 minutes, so it merged on A (answer 648). Recorded by L194, at its head.
- **To start:** opening the new session, whenever they like (decision 1550).
- **As rows reach them:** §1's fourth column, one at a time.
- **For L193 and L207:** done. The owner deployed both fields on 2027-01-01 (answer 1146; L212's record).
- **For L188 and L201:** two short walks with VoiceOver on an iPhone.
- **For R18 and R19:** the version number, TestFlight's archives, uploads and tags, the device pass, and App Store Connect.
- **For R15:** the map's region names, and the shard push.
- **Whenever they like:** saying that the two device logs of 2026-12-23 can go (675 MB).

---

## 9. Records

**In this plan's pull request:**
- **New:** this plan.
- **Moved to `Completed/`:** `Plan-Of-Record-2026-12-12.md`, with R17's record and its head marked. Its §6 says what each finding became, by the issue's number.
- **Pointers updated:** `Completed/README.md`, `App-Copy-Strategy-2026-12-04.md`, and any live document that names the plan of 2026-12-12.
- **The session log:** an entry at the end of `DEVELOPMENT-PLAN.md`.

**In the same pull request:** R17's record of the submission, with decisions 1545 to 1548. **In one of its own:** R17's record of the release, below, the Privacy Policy's date, and what the website holds.

**R17's record of the release: iPhone and iPad's on 2026-12-29, the Mac's on 2026-12-30.** On `claude/r17-release-records`, in R14's own session and worktree. Documents alone: no code, no build, no index version, no stored property and no iCloud change. Its record of the submission is in the plan before this one.

- **iPhone and iPad's went out on 2026-12-29,** by the owner's hand and to everyone at once, ahead of the Mac's (answer 928, decision 1545). Apple's public page gives 14:32:51 UTC, and the owner said so at 14:38:56 (answer 995). Apple's lookup still gave 1.1 at 14:34:40, and gave 1.1.1 in all 21 countries asked by 14:41:15.
- **The Mac's went out on 2026-12-30,** the same way. Apple's lookup and its public page give 18:39:37 UTC, and the owner said at 18:39:44, "mac version was approved and i released it" (answer 996). The lookup had it in all 21 countries by 18:45:54, and the US page by 18:48.
- **Neither long text on the App Store is the approved one.** *What's New* is the owner's own edit of it, one for each platform: 2,630 characters on iPhone and iPad and 2,483 on the Mac, for 2,887. Each speaks of its own devices alone. The description is 1.1's on all three, without decision 1530's two changes, and it changes only with a new version. The name, the subtitle and the promotional text are the kit's, character for character. `Planning/Store-Listing-Draft.md` has the differences (§2 and §3).
- **The pictures there are 1.1.1's.** The orchestrating session had looked at iPhone and iPad's by 15:03 UTC on 2026-12-29, for what only 1.1.1's show. On the iPad, the reader's rail has eight tiles, *Meanwhile* among them, Chronology's list stands at October 22, 1962, and the citation found has its document's title. On the iPhone, Chronology counts 1,155 documents. The same session looked at the Mac's ten between 18:46 and 18:48 UTC on 2026-12-30, on the page in Great Britain, whose pictures have the US page's addresses. It compared each, as it showed on the screen, with the two kept sets, where 1.1's and 1.1.1's differ: nine are 1.1.1's, and the sixth, *Keep track*, is the same picture in both. None was compared pixel for pixel, as 1.1's were.
- **The website has 1.1.1's words since 2026-12-29, but for Home.** The orchestrating session changed 54 lines in six blocks in the Claude app's Browser pane, from 14:42 to 14:49 UTC, on the owner's word ("Yes, update them", answer 929) and with the owner signed in to Squarespace. It checked each block's whole text before the edit and again before saving. Each block was read back whole from the live page by 14:49 UTC: Privacy `465811d5`, Support `5566695a`, the quick starts `7dac3012` and `542dff20`, and the tour's two large blocks, `ee4c9e07` and `46a30e95`. The Mac's quick start went up with the rest, ahead of the Mac's 1.1.1, as the owner knew when they said yes. **Support and the quick starts changed again that day,** on the owner's word: at 19:02 UTC Support gained how to add a new volume by hand (answer 992), and by 22:52 UTC the site's 39 links to the two user manuals opened 1.1.1's own, at the tag `1.1.1-release`, since `v2`'s manuals describe the next version (answer 1040). Support is now `db035512`, and the quick starts are `0a237e3f` and `9541f676`.
- **The Privacy Policy is dated December 29, 2026,** the day 1.1.1 went out on iPhone and iPad (decision 1541). The site and the repository have the same page.
- **Home,** `8e109010`, says *166 years*, which is true from January 1, 2027, so it waits for that day. The site keeps 1.1's, `25a52140`, until then. (It never went up. Home is `2bc0ccfb` since 2026-12-31, with *130 years*: answer 999c.)
- **`v2` opened to this plan's rows** when #2440 merged as `efde71d5f` at 15:59:55 UTC on 2026-12-29 (answer 928).
- **R17 took no decision of its own here,** and nothing was posted.
- **Left after this:** the promotional text's *166 years*, Home's paste, and the note to the Office (§8, where the first two are *130 years* since 2026-12-31).
- **Merged** as #2458, `d29ec4f6`, a squash onto `d627a40a` (#2457) at 19:32:03 UTC on 2026-12-30, by 1.1.1's orchestrator, from its head `2988f3d6`, whose tree, `9e606d304`, it keeps; auto-merge was off, and it closed no issue. A passed on that head. GitHub had no machine for B, which was cancelled after 15 minutes, so it merged on A and the Mac's text scans (answer 648). Recorded by L190, at its head.

**Kept for the new session,** in the notes folder of 1.1.1's orchestrator: `Issues-filed-after-1.1.1.md` (each issue, its number and the row that found it), `After-1.1.1-findings-gathered.md` (what became of the other findings), and the handover.

---

## 10. How this plan was checked

- **The issues:** all 82 were written on 2026-12-26 from findings read again that day. A script checked their 223 cited lines at `1f224be9`, and each filed text against the one the owner read. The code behind all 32 faults, and behind nearly every other issue, was read as well. The eight newer ones were read whole on 2026-12-27, and not checked in the code.
- **The features' claims** were read again at `1f224be9`, since decision 1156's were made at `bb54ab91`. Three had moved or changed: the four texts of L195, the line of the scope's reader, and what a search can already carry (L194).
- **Each issue has one place,** checked by script: 88 in a row, two that wait for a device, eight older ones that wait or aren't taken, and the watch's own. At `c43039b7`, every line cited here still stands.
- **Where rows meet** comes from the files the issues and the features name, by script. A row can still open a file that no issue names.
- **The Office's state** was read on GitHub at 04:50 UTC on 2026-12-26, and by the daily watch at 01:53 on 2026-12-27, and its headers in the corpus at `e971439bc`.
- **No build, test or app was run.** This plan changes documents alone.
