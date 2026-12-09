# Plan of record — from 2026-12-05: the rest of 1.1

**Base:** `v2` @ `d8fe7403` (2026-12-05, #2170's merge: L100, the last row of the plan before this one). The tree reads version 1.1, build 1864, the third early build: uploaded for both platforms on 2026-12-04 and tagged `build-57` at `d9037ea8`. 1.0 (1861) has been in every storefront since 2026-11-22. Index **v77**, 553 volumes. `v2`'s CI passed at `d8fe7403`: A, B and C, run 47546608935, 1 h 0 m. No pull request is open. 30 issues are open (§3 places each). The Office of the Historian has published no new volume. The corpus's one change since its release 1.1.5 (`216cdb764`, 2026-11-02) is a correction: `HistoryAtState/frus#477`, merged 2026-12-04 as `e971439bc`, which rewrote `volumes/frus1917-72PubDip.xml` (+357 −378).

**Status: LIVE — the plan of record from 2026-12-05.** It holds only what is left of 1.1. The owner asked for it: "in light of the existing plan of record's sprawl, the new planning session should consider writing a new plan of record with my decisions and prioritizations for the rest of the 1.1 work" (decision 500). The owner chose a new plan over a revision of the old one (also decision 500). The owner answered this plan's questions one at a time on 2026-12-05 (decisions 502 to 512).

The plan before it is `Completed/Plan-Of-Record-2026-11-25.md`, marked superseded in its head. It is the record of decisions 145 to 498, of rows L26 to L103, and of the three early builds of 1.1, 1862 to 1864. This plan cites it for that history and for its §5 backlog, and does not copy them. Its R10, the Office's next volume, is not part of 1.1 any more (decisions 499 and 507).

§7 struck: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14, 15. (These are the Visual Marketing Plan's §7 steps that are done, unchanged since 2026-10-21. `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` checks the list. The line names that plan's §7; this file has no §7 of its own.)

**In brief:**
- **1.1 no longer waits for the Office's release** (decision 499). The freeze starts on the owner's word once the work below has merged (decision 510).
- **The early rows are the tone and clarity strategy's first steps** (decision 501). Copy-1 builds proofs and a baseline. Copy-2a, the voice trial, shows the owner the voice applied to the app's existing text before the guide is adopted. D2, the voice, is already taken: all six of Appendix A's choices (decision 502).
- **The trial showed the rules work** (answer 270, decision 577), so Copy-2 to Copy-5 are 1.1 rows, and so are Copy-6's main paths (decision 503). They land as each is ready, alongside the fixes (decision 506). D1 and D3 to D5 are put to the owner before the rows that wait on them (decision 509).
- **Wave 11: ten rows of fixes,** L104 to L113, from all four groups the owner chose (decision 504):
  - wrong data;
  - broken features;
  - accessibility;
  - small polish and features;
  - plus #2145, a faster re-index, which was to land only after a device run (decision 505), and went after 1.1 (answer 275, decision 587).
- **One row bumps the index version: L105, to 78** (answers 210 and 212). #2071's rule stores the Office's typo mark, and the same bump mends `frus1981-88v13` d322's backwards range. No other row bumps it or adds a stored property to a `@Model`, and a row that finds it needs either still stops and asks the owner.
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
    - If that run fails, the row waits for after 1.1 (moved after 1.1 by the owner: answer 275, decision 587).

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

### R10c's, 2026-12-05

513. **R10c folds in the fix for Acknowledgements under the schema's spelling, with no index version** (answer 208, by 19:12:47 UTC: "Yes, fold it in", over "Separate row" and "Leave it", which would have reported the spelling to the Office).
    - **The defect:** `HistoryAtState/frus#477` (`3fc49d440`) respells `frus1917-72PubDip`'s Acknowledgements `subtype` from `acknowledgments` to `acknowledgements`, the spelling of the corpus's schema (`schema/frus.odd`). The index promoted only the first. A reader who downloads or updates the volume now, on 1.0 or on 1.1 as built, gets no row for the section: Search doesn't find it, and Browse lists it under Front Matter, because `<front>` holds it, but opens it to "No documents in this section." Measured by a parse of the volume through the kit's pipeline on `v2`'s code: 61 rows become 60.
    - **The fix:** `acknowledgements` beside `acknowledgments` in the parser's `promotableQuasiDocumentKinds` and in `VolumeSection.frontMatterKinds` and `proseReadableKinds`. A failing test in `CorrectedVolumeReindexTests` shows the defect first, indexing the corrected file's Acknowledgements as printed.
    - **No index version of its own.** At `e971439bc` the new spelling is in one file of the corpus's 744, PubDip's. At `216cdb764`, the corpus 1.1's bundle was built from, it is in none. So the fix changes no parse a device has made, except of the corrected file.
    - **A device that took the correction before this build** holds the corrected file indexed without the row. The file won't change again, so the corrections check won't parse it again. 1.1's launch re-index brings the row back: the owner chose an index bump for 1.1 (answer 210, at 19:17:35 UTC), which L105 makes, 77 → 78, after this row. If that bump were cut, App Store users would still re-index everything moving from 1.0 (index version 75) to 1.1, but a tester on builds 1862–1864 who had taken the correction would need the search index rebuilt. Browse reads the kinds as it draws, so it would offer the page again at once (read from the code); Search would not find the section until then.

### L107's, 2026-12-05

*L107's own choices, made building its row, all three kept by the owner (answer 227, "Keep all three", at 21:32:31 UTC). Drafted from 513 and renumbered at L107's landing base, after R10c's 513:*

514. **L107: printed, a collection's web page hides its notes' popovers and prints each note once, in the list under its document's text, with its number in the text** (the row's own choice, kept by the owner: answer 227). The orchestrator's go at the row's start allowed it, should both engines show the issue's rule printing each note twice; they did. In `printCSS` and the bundled `frus-print.css` alike, one rule, `aside.footnote { display: none; }`, the screen rule's own selector, takes the place of the two that hid each note's call and set each popover in the text, and each call prints as the screen shows it, a note's number or a source note's mark. Measured on a page of three documents of `frus1946v06` (d264, d370 and d453) with 30 notes, each written twice, as a popover inside its document and in the list under its text, printed on US Letter in WebKit (`WKWebView.printOperation(with:)`, as the Mac's File ▸ Print prints, with one-inch margins) and in Chromium (headless Chrome's `--print-to-pdf`, its own margins), and each note's first words counted on every page. As committed, WebKit printed 18 pages with all 30 notes stacked over the first, the collection's title and contents, 6 of them too covered to read back (54 printings), and Chromium 13, with every note stacked at the top of every page over the text and once more in its list, 14 times each (420 printings); both hid the calls. The issue's rule (`aside.footnote { position: static; … }`) prints each note twice in both, after its paragraph's text and in its list: 20 pages and 60 printings in WebKit, 16 and 60 in Chromium. This rule prints each note once in both, in its list: 18 pages and 30 printings in WebKit, 13 and 30 in Chromium, with the calls printed (6 to 9 of them on the third page in each). **Not taken:** the issue's rule, which prints each note twice in both engines; and a change to the serializer's markup, which the reader's page shares under its pins. The break after each document's text is left as it is: §3, *Found by L107, taken into L112*.

515. **L107: on a collection's web page, an index entered twice leads each *See* reference to its entry in the same copy** (the row's own choice, kept by the owner: answer 227). The serializer scopes a list item's id by `idScope`, as it has scoped a note's since #985, and the page passes each copy's anchor: `ix-doc-frus1932v04-index-in2` in the first copy of `frus1932v04`'s index and `ix-doc-frus1932v04-index_2-in2` in its second. `CollectionItemHTMLRenderer.crossReferenceAddresses(of:at:references:anchors:)`, given the copy's anchor by a new parameter whose default is the first copy's, writes each *See* reference's address in the same scope. The reader's scope is empty, so its ids, which its landing script finds, are `ix-in2` as before. **Not taken:** every copy's references leading into the first copy, as a reference to a document entered twice leads to the document's first place (L68; the manuals' *the first where the document is entered twice*). A *See* reference is read inside the index it stands in, and that would send its reader back up the page into another copy.

516. **L107: in Word, a page of the volume turning between two tables prints an empty paragraph, which keeps them two tables** (the row's own choice, kept by the owner: answer 227). The issue's fix, nothing where a page turned between two blocks, would leave two tables touching wherever only a page turn stood between them, and Word joins two tables with nothing between them into one. Word is not on this Mac, so that join was not seen; Pages 16 keeps two such tables two but draws them touching, with no space between, so they read as one, and the empty paragraph sets a line's space between them (L107's check by hand). Exported through the Word exporter, the 553 volumes' documents hold 58 such turns with nothing else printed between the two tables, in 28 volumes: `frus1955-57v06`'s d19 has a table of 4 columns, the page's turn and one of 11, and further on two of 6. Until L107 the paragraph that held the page's break kept them apart. The volumes' markup has 76 turns between two tables, in 39 volumes, 72 of them in documents: there 11 print the second table's caption between the two, as a table short enough for a page does (L94), and 5 stand inside a `<p>`, whose page turns never printed a break, so their tables touched before L107 as after (§3). Two of the 58 follow a table that closes a `<p>` (`</table></p>`, the turn, `<table`), which the markup's count missed. `DocxCollectionExporter.blocksDocxXML` joins a document's blocks, and a container's, and writes the story's empty paragraph there, with no break. **Not taken:** the issue's line alone; an empty paragraph wherever a page turned, which would print a blank line between two paragraphs at each of the volume's pages; and an empty paragraph between every two tables, which would change the 219 pairs Word joins now (§3, *Found by L107, taken into L112*).

### L106's, 2026-12-05

*Two choices L106 made building its row, which the owner kept (answer 228), and the owner's answers 213 and 214 on the two findings it put to them. Numbered after R10c's 513 (#2172) and L107's 514 to 516, which merge first.*

517. **L106: the kit's two Chronology makers take the zone their dates are made in, the process's by default** (the row's own choice, kept by the owner: answer 228). `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)` and `makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)` take `timeZone: TimeZone = .current`, and a bucket key's first moment in a zone is public (`ChronologyGrouping.bucketStart(forKey:in:)`).
    - The app passes `rangeTimeZone`, the device's zone at each read (decision 493).
    - The default keeps every caller that passes no zone where it was, the web edition's among them.
    - A section's and a bar's label reads its key in GMT, which skips no day, so it names its key's day whatever zone the date is made in.
    - Not taken: a zone with no default, which would change the code of every caller for a value most of them have no reason to name; and a key's moment fixed in GMT, which would stand each bar part of a bucket off wherever the chart is drawn in another zone.

518. **L106: a change of the device's zone makes the chart's dates again in the new zone, and nothing is loaded again** (the row's own choice, kept by the owner: answer 228). `ChronologyViewModel.deviceTimeZoneChanged()`, which L102's screen calls on `NSSystemTimeZoneDidChange`:
    - makes the chart's two ends again from the loaded days and granularity (`chartDomain(startISO:endISO:bucket:in:)`, `loadedViewBucket`);
    - makes each section's and bar's first moment again from its key (`ChronologyDateGroup.redated(in:)`, `ChronologyChartBucket.redated(in:)`, kit).

    The screen bins each bar in a calendar of that zone, passed with its date (`chartCalendar`). With no calendar passed, Swift Charts bins a dated bar in the process's own calendar, which the environment's does not change and which need not be the zone the chart's dates are made in: a probe drew one bar in a process set to New York's zone, and it stood over New York's day with the environment's calendar Tokyo's, Los Angeles' or unset; passed Tokyo's calendar, it stood over Tokyo's day whatever the environment's. A later chart of dates made in a chosen zone meets the same rule. Every date the chart draws is then made in the device's zone at the time, as L102 makes the pickers' (decision 493).
    - Not taken: *Show* run again on the change, which costs a query and could change what the list holds if the index has changed since the load.
    - Not taken: the chart left in the zone of its load, with its calendar and its axis held there. It draws the same bars, but keeps a second zone beside the device's for as long as the chart is open.

519. **L106: a removal in Volumes & Storage flushes Corpus Analytics' counts in memory too** (answer 213): "Yes, take it", at 20:19:07 UTC on 2026-12-05, to L106's finding (a). `DownloadedVolumesListModel.removeVolumes(_:in:context:remeasure:)` awaits `CorpusAnalyticsService.invalidateCache()` beside the word cloud's flush (#2104), once each volume's index rows are gone, as the end of a volume's indexing does. Shown first by `CorpusAnalyticsMemoryAfterRemovalTests`.

520. **L106: Chronology's chart draws its bars at the unit of the last load until *Show*** (answer 214): "Yes, take it", at 20:34:04 UTC on 2026-12-05, to L106's finding (b). `ChronologyViewModel.chartUnit` is the granularity the last load bucketed the bars by (`loadedViewBucket`), and before a load the pickers' range's, by the sections' own rule. `ChronologyView.chartUnit` reads it, where it measured the pickers' dates, so moving From or To past 366 days without *Show* drew the loaded days a month or a year wide. Shown first by `ChronologyChartZoneTests.theChartDrawsAtTheLoadedUnit`, a reading of the screen's source.

### L104's, 2026-12-05

521. **L104: a full citation names a volume by its title and by what its id names, read as L49's short form reads the id** (the row's own choice, which the owner kept on 2026-12-05: "Keep both", over "One by one" and "Tell me more", answered at 21:38:01 UTC; answer 229).
    - **What it does:** `VolumeManifestEntry.citationTitle` (FRUSCoreKit) is the manifest's title, its whitespace normalized as before, with what the volume's id names where the title does not say it. Every full citation reads it, through `FRUSVolumeMetadata.init(_:)`.
    - **Where the words go:** where the volumes' own titles place them. An appendix follows the title, as the 1894 and 1902 appendices' titles place theirs: "…, December 3, 1877, Appendix", "…, 1894, Appendix II". "Microfiche Supplement" follows the volume's number, as the other four supplements' titles place it.
    - **One reading of the id:** L49's own functions, `FRUSShortCitation.appendix(volumeId:)` and `namesMicroficheSupplement(volumeId:)`. So the full citation and the short form name the same appendix and supplement, and a new appendix or supplement is named by its id.
    - **The id's words change three of the 553 titles:** `frus1877app`'s, `frus1894app2`'s and `frus1961-63v07-09mSupp`'s. `manifest.json` stays as the generator wrote it, as the brief preferred.
    - **Not chosen:** the manifest's title. A generator rule that appends the TEI's volume number where the title lacks it would change five titles, the three 1873 parts beside two of these, and would not reach `frus1877app`, whose TEI volume number is empty.

522. **L104: Citation Lookup matches a citation's title against the same title** (the row's own choice, which the owner kept on 2026-12-05: "Keep both", over "One by one" and "Tell me more", answered at 21:38:01 UTC; answer 229).
    - **What it does:** `CitationMatchingEngine` (2.4) reads `citationTitle` at its four title reads, where it read the manifest's. So the app's own citations of these volumes find them, and `ownCitationsAreNeverBestGuesses` excuses no volume, where it excused `frus1877app` and `frus1894app2`.
    - **It changes the lookup only where a title changes,** for the eight volumes:
      - "Foreign Relations, 1894, Appendix II" finds `frus1894app2`, where it found 1902's Appendix II;
      - "Foreign Relations, 1877, Appendix" finds `frus1877app`, where it found the 1877 volume;
      - "Foreign Relations, 1894, Affairs in Hawaii" finds `frus1894app2`, where, without decision 523's titles, it found Appendix I.

      "Foreign Relations, 1894" and "Foreign Relations, 1877" find the 1894 and 1877 volumes, as before.
    - **Not chosen:** the engine left on the manifest's title. Read from its rules, not run, the corrected citations would still miss: the 1877 Appendix's would go to the 1877 volume, whose title holds the same words, and 1894's Appendix II's to Appendix I, the one 1894 title that says "Appendix".

523. **L104: six citations add the volume title their complete titles leave out, from a table in the kit** (the owner's answer 209, "Yes, add them", by 19:14:48 UTC, to the orchestrator's question on L104's fourth point, over "Leave them").
    - **The gap:** the TEI holds a volume's own title apart (`<title type="volume">`). Measured in the corpus clone at `216cdb764`, 521 of the 553 catalogue volumes have one. The complete title the manifest carries holds every word of it for 515, five of them in another case or order (`frus1861`, `frus1865p4`, `frus1919Russia`, `frus1941v03`, `frus1943China`), which are left as they are. It leaves out the other six: `frus1894app2`'s "Affairs in Hawaii", and "Papers Relating to the Treaty of Washington" for `frus1872p2v1` to `frus1872p2v5`.
    - **The fix:** `VolumeManifestEntry.volumeTitlesLeftOut` (FRUSCoreKit) holds the six as their TEI reads them. `citationTitle` adds each after the appendix or the number, where the other volumes' complete titles place a volume's own title. With decision 521's three, eight titles change, `frus1894app2`'s by both.
    - **In faq0443's form** (decision 161): a Chicago or Turabian note gives the 1872 parts' title in italics after the locator, as it gives any volume's: "*Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual Message of the President, December 2, 1872*, pt. 2, vol. 4, *Papers Relating to the Treaty of Washington*". It cites 1894's Appendix II whole, as it cites Appendix I, whose complete title names its subjects after "Appendix I".
    - **`manifest.json` stays as it is.** R10c was regenerating it when the question was put, and the manifest carrying every volume's own title was proposed for after 1.1.
    - **The table cannot drift from the corpus:** where the TEI mirror is present, `CitationTitleCorpusTests` fails when a citation title lacks a word of its volume's title, or when the table holds anything but the volumes whose complete title leaves theirs out, each with its TEI title.

### Copy-1's, 2026-12-05

*The row's own choice, made in its session on 2026-12-05 under the orchestrator's go of 19:45 UTC and not asked, drafted as 514 and renumbered at the row's landing base, after L104's 521 to 523. The owner refused it (answer 232) and placed what replaced it (answer 233), which row Copy-1b built; this entry is Copy-1b's rewrite.*

524. **The four analytics exports whose views built their text build it in the kit, and the proofs call the kit's builders** (the owner's answer 232, "Move them into the kit", at about 23:50 UTC, which refused the row's own choice; answer 233, "Copy-1, after #2176", at about 23:51 UTC, which put the move in Copy-1's session after #2176, as row Copy-1b).
    - **The question:** Corpus, Cross-Reference and Person Analytics built their statements for `AnalyticsProvenance` in their views, from the app's own strings, and the Word Cloud built its statement and its image's caption in its view (`WordCloudView.cloudProvenance` and `cloudFigureCaption(drawnTerms:)`). The package's run, the only run that writes a proof, can call no view and reads no app source.
    - **The row's choice, refused:** (a), a copy of each view's wiring and of the app's strings a proof prints, in `ExportProofAppStrings.swift`, held to the app in Xcode's run by keys, facts and SHA-256 digests. #2176 merged it so, and Copy-1b took it out.
    - **What Copy-1b built:** (b), the builders moved into the kit as functions over values, as `SeriesAnalyticsExport` was: `CorpusAnalyticsExport`, `CrossReferenceAnalyticsExport`, `PersonAnalyticsExport` and `WordCloudAnalyticsExport`, public, in `FRUSCoreKit/Analytics/Export/`. They hold every sentence of the four statements and of the caption, 53 strings under 51 keys, each with its key and value as they were, and the rules that decide which sentence prints: whether a chart is normalized, and whether a cloud was counted or compared as printed. Each view passes what its screen holds. It keeps its titles and axis labels, as the series' dashboards and the archival views do, and the rules that turn its state into a builder's arguments: the mode in force, the counting unit, the period grain, and the words the image is offered. The counts are grouped in a locale a host passes, the reader's own by default, as Copy-1's three builders' are. `WordCloudDisplayState`'s names for the moved sentences forward to the kit. The Word Cloud's builder states the floor its ranking carries, which `KeynessCloud.minimumScopeCount(for:)` set (L106's rule, #2080), and restates no rule.
    - **The proofs** call the builders as the views do. Every plate, CSV and caption came out as #2176 merged it, byte for byte; only the four proofs' heads changed, to say they call the kit where they said they copied the view. `ExportProofAppStrings.swift` shrank and stayed: it keeps the app's titles and axis labels a proof prints, the keys each call site passes, the views' defaults, and the digests of the functions that turn a screen's state into a builder's arguments, and it holds each view's call of its builder as a fact where it held the view's wiring by digest. The orchestrator agreed both at the go. The semantic-map film's `provenance.txt` is not proofed: nothing in the app calls it, so no reader gets it.
    - **Not taken:** (c), the four left for Copy-5.

### L115's, 2026-12-05

*L115's own choices, made building its row, all three kept by the owner (answer 251, "Keep all three", at 04:22 UTC). Drafted as 524 to 526, after L104's 523, and renumbered at L115's landing base, after Copy-1's 524.*

525. **L115: a Mac `List` has its last rows measured before a scroll, by a view behind the list** (the row's own choice, kept by the owner: answer 251). `View.measuresLastRows()` (`FRUSTheme.swift`) puts behind the list a view that finds the list's table, has it make the rows a scroll to the end lands among, and tells it their heights have changed (`noteHeightOfRows(withIndexesChanged:)`), with no animation. In L115's self-driving harness on macOS 27.2, the shipped code, read from `FRUSTheme.swift`, had a first drag of the scroll bar stop at the end with 6, 12, 60 and 200 two-line volumes and with 6 one-line ones. The list alone stopped 38, 236 and 500 pt short with the first three, and 8 pt with the one-line rows.
    - Not taken: a grouped `Form` for each list. It ended where it should, but it draws every list as grouped boxes, and a `List`'s selection and row actions would be rebuilt in each.
    - Not taken: a taller estimate. Setting the table's `rowHeight` after it opened changed nothing; a 60 pt `defaultMinListRowHeight` ended right, but stretched every shorter row to 60 pt; and a 40 pt minimum row left 57 pt.
    - Not taken: every row measured. The last 39 rows of 213 took 37 ms, so a long list's every row would cost several times that at each open.

526. **L115: every `List` the Mac compiles applies it as its first modifier, and a scan holds each to that** (the row's own choice, kept by the owner: answer 251).
    - **All of them:** a list ends short wherever its rows are taller than 24 pt, and which those are changes with their text, the text size and the window's width. A short list's rows are measured in about 10 ms.
    - **First:** the view behind the list finds the list's table by having the list's own frame, which a `.padding` or `.frame` before it would change.
    - **On the list's closing line,** `}.measuresLastRows()`, so no line of the 72 files moves, and no EditableContent range is re-pointed. On a line of its own, it would have moved 243.
    - `MacListLastRowsSourceTests` fails on a `List` the Mac compiles that does not open its modifiers with it.

527. **L115: the rows measured are the last two screens' worth, measured again 0.25 s after a change** (the row's own choice, kept by the owner: answer 251).
    - **Two screens,** by the table's present heights: a sheet's short list is measured whole, and a long list from two screens above its end.
    - **Measured again** when rows are added or removed, when the list's width or height changes, and when the table forgets the heights it was given, which SwiftUI's first load of a list does once (seen in the harness: a list measured at 688 pt fell back to 650).
    - **The wait** keeps a reader typing in a list's filter from measuring at each key.
    - **A row's `onAppear` and `task` run when the row is measured,** as when it is drawn. So a list that loads more rows as its last row appears could not take it; L115's survey of the 109 found none.

### L109's, 2026-12-05

*L109's: the owner's answer 230 and the row's own choices, all three kept by the owner (answer 252, "Keep all three", at 04:39 UTC). Drafted from 524 and renumbered at L109's landing base:*

528. **L109: under *Open Documents In*, only a newly opened document takes the setting; a return to its reader's tab and Back to it leave the rail as the reader left it** (the owner's answer 230, "Back keeps it", put by the orchestrator, at about 22:32 UTC, and the same answer to the row's own question, "Back keeps the rail", at 22:41:35 UTC). #2043 left Back to the owner.
    - **The rail is one switch** (`frus.document.researchPanel.visible`), so "as the reader left it" is the rail as the last document left it, not a document's own: under Read, a link's document opens without the rail, and Back shows the document beneath without it too, though the reader had opened it there.
    - **How a reader tells** (`DocumentView.readerStart(builtAgain:openedHere:document:arrivedByBack:)`): a run of its per-open task for the document it last ran for (`openedHere`, which `@State` keeps through a tab's return and through Back uncovering it in a stack) is a return, and so is a run its host marks as Back's. Only Browse's two-pane layout marks one: it draws the path's last level in one reused reader (#1301), which Back hands the document beneath, so it passes `BrowserViewModel.pathWentBack`, true when the path's last change shortened it to a prefix of itself (Back, a stack's pop, the breadcrumb's truncation). A page turn (`.replace`), a link's push, a document opened again from a list (a new reader) and a hand-off are opens. L37's rebuild is unchanged.
    - **The Mac needed no change.** `MacDocumentView` applies the setting in a plain `.task`, and a scratch SwiftUI app on macOS 27.2.1 (Swift 6.4.2), in the shapes of the main window's and a document window's `NavigationStack(path:)`, showed a covered view neither disappearing nor running its task again on Back, nor at the choice of a window's tab (`L109-mac-back-harness.swift.txt` in the orchestrator's notes). So the Mac applied the setting once per pushed document already.
    - **Not taken:** Back applying the setting again, as 1.0 and 1.1 do, with only a tab's return keeping the rail. It needed a record of each window's tab, so a reader could tell a tab's return from a stack's uncovering.

529. **L109: on the Mac, the inspector column's Done closes the column through the close the iPad's settings column already takes** (the row's own choice, kept by the owner: answer 252). `CollectionEntryInspector.onCloseColumn` was the iPad's (L59); the Mac's manager now passes `{ inspectedEntryId = nil }`, which its `.inspector(isPresented:)` reads, and the list's Done calls it where it is given, and `dismiss()` elsewhere, as for a sheet. The iPad's column draws its own header and Done, not the list's, so nothing changes there. **Not taken:** a parameter or an environment action of the Mac's own, which would have been a second way to say the same thing.

530. **L109: *Title override*'s placeholder is the citation as plain text, and the field is named by its own title's key** (the row's own choice, kept by the owner: answer 252). A placeholder draws its text as written and cannot set a run in italics, so it shows the citation through `CitationPlainText.plain`, as Copy Citation does, with the series' name in roman; the export still prints it in italics. The field's VoiceOver name is `collection.inspector.titleOverride`, *Title override*, the string its title already shows, so no string is added; the *Date line* field is named the same way (L43).

531. **L109: Back is not walked in a UI test** (the row's own choice, kept by the owner: answer 252). No fixture document links to another, so a test could go Back only from a document to its compilation, which opens the next document anew. Back's rule is held by unit tests: the reader's (`RailThroughRebuildTests`, a run for its own document, a document Back went to, a rebuild) and Browse's signal (`BrowsePathWentBackTests`: Back, a page turn, a truncation, a write of the same path, another shorter path). The tab's return, which runs the same rule in the reader, is walked (`RailAtCompactWidthTests.testUnderReadReturningToTheReadersTabKeepsTheRail`). A fixture document with a link was judged more than the row needed; R12 walks Back by hand.

### L108's, 2026-12-05

*L108's own choices, made building its row, all three kept by the owner (answer 249, "Keep all three", at 04:10 UTC). Drafted as 524 to 526, and renumbered at L108's landing base, after L109's 528 to 531.*

532. **L108: a 503 is Zotero's maintenance when it carries a `Retry-After`, and is waited as a 429 is** (#2044; the row's own choice, kept by the owner: answer 249). Zotero's documentation gives a 503 a `Retry-After` "when the server is undergoing maintenance" (*Basics*, *Rate Limiting*, read 2026-12-05), and names no wait for any other 503.
    - The `Retry-After` is read as a 429's: its seconds, or those until its date, or 30 when it gives none the client can use. The 503 shares a 429's three retries and its bound of a minute, and each wait says *Zotero is down for maintenance: trying again in 30 seconds…*.
    - One the client can't wait out reaches the caller as a new case, `ZoteroAPIError.unavailable(retryAfter:)`: *Zotero is down for maintenance. Try again later.*, where it was *Zotero returned an unexpected error (HTTP 503).* Connecting an account in Settings says the same and doesn't try again, as for a 429 (L41).
    - It isn't a refusal: Zotero may have taken the write that drew it (#1923's rule for a 5xx). So a stop keeps the write in flight, and a finish sends it again under its token.
    - A 503 with no `Retry-After` is the server error it was, `http(503)`, and isn't tried again.

533. **L108: a write Zotero took though it answered that 503 is settled in the send, as a finish settles one** (#2044; the row's own choice, kept by the owner: answer 249). The retry goes out under the write's own token, which is what makes it safe. Zotero keeps a token only for a request that succeeded (*Write Requests*, `Zotero-Write-Token`), so a 412 on the retry says Zotero took the attempt that drew the 503, as something in front of Zotero might answer when its own wait runs out.
    - Read as the refusal a 412 otherwise is, it would clear the write in flight, and a finish would send the write twice.
    - So the send reads what the write made, as L64's finish does, and goes on.
    - A fourth such write in one send stops it there, as `http(412)`, with that write in flight for a finish to read.

534. **L108: a `Backoff` on a refused attempt runs alongside its `Retry-After`** (#2045; the row's own choice, kept by the owner: answer 249). Both count from the answer, so the retry waits for whichever ends later, never their sum, and each attempt still waits a minute at most. A `Backoff` on a refusal that stops the send holds the account's next request, from this send's finish or the next send, as one on a 2xx does.

### L105's, 2026-12-05

*L105's own choices, made building its row (535 to 537), all three kept by the owner (answer 253, "Keep all three", at 04:59:35 UTC), and the owner's answers 210, 212 and 239 (538). Drafted as 513 to 516 and renumbered at L105's landing base, after L108's 534.*

535. **L105: an Archives Visit lists a central-file class once, however its rows print it** (the row's own choice, kept by the owner: answer 253). #2073's own examples, `740.00119-EW` and `740.00119EW`, and `891.01A` and `891.01a`, have been one spelling in the index since version 77 (L72, decision 340). What that left, over the kept v77 index: 28 classes that the two channels print two or more ways (a source note not worded through the National Archives, and a footnote outside the Foreign Policy File), each one file. A visit of a whole volume listed 15 of them twice, in 14 volumes. Among them:
    - `123.En3` and `123.EN3`, and `710.Tec` and `710.TEC`, which L72 kept as printed, since a word keeps its letters;
    - `740.00112A-EW` and `740.00112-AEW`, where the one spelling puts the dash on either side of the `A`;
    - `POL 27 VIET S` and `POL 27 VIET-S`.

    The packet now lists such a class under the spelling more of its rows print, both channels counted together (`ArchiveVisitTargetKeys.sharedClassKeys`). So a class printed one way keeps its key, and a row stored on another spelling still answers for it (`sameTarget`, through `classFold`). The fold takes out only what the printing changes: the one spelling, in capitals, without its spaces and dashes, except between two digits, where they are the file's subdivision (`POL 1-2 THAI` and `POL 12 THAI` are two files in the index). The index keeps its spellings, so no index version. L72's test that held `710.Consultation` and `710.CONSULTATION` apart as targets now holds them together; the index still stores each as printed. The alternative: a narrower fold, a dash between two letters read as a space, which listed 8 of the 15 once.

536. **L105: a country roll's dates are read from the whole of its title** (the row's own choice, kept by the owner: answer 253). #2070's 406 rolls with one bound and 155 inverted, of 6,654, came from the generator's grammar, not from NARA's titles. `HistoricalDateParser` took the first match of each pattern, so `Volume 64: February 1 - March 31, 1883` lost its start to *Volume 64*. It also missed:
    - a full stop or a comma where the punctuation wavers (`Mar. 7. 1889`, `Nov, 12, 1846`), a month run into its day (`Sept.17, 1784`), or spaced from its stop (`Mar . 19, 1874`);
    - an end that gives its day alone (`Dec. 6-31, 1864`), or a start that names its month alone (`Aug. &-Dec. 31, 1880`);
    - Central America's slash titles, and a register's two-digit end year (`Register- 1814-70`);
    - the catalogue's OCR in years (`l858`, `1.879`, `l.892`, `1S45`), months (`]an.`, `0ct.`, `)une`, `Feburary`, `Jw1e`, 26 forms in all) and days (`Sept. l, 1888`), and U+0096 as a dash.

    Version 1.2 reads each (`HistoricalDateParserTests`, every case a roll's own title). It closes an end on the last day it names (`Apr 30-Jun 1875` ends 30 June) and moves a borrowed year across the New Year (`Nov 11-Jun 20, 1890` began in 1889). A title naming three full dates or more, a register's span with its volumes', runs from the earliest to the latest: read from its first date to its last, such a roll had lost a volume's earlier years or the register's later ones (`Register: August 20, 1828 - July 18, 1906 / Despatches: Volume 1: January 15, 1794 - …` read 1828 to 1841). The end of a span printed backwards is left out of that reading, since it is the misprint in 20 of the 27 two-date titles printed backwards whose neighbours show which (the start in 7).

    Measured over the stored titles with the generator's own code, and with an independent Python model of it, roll for roll: 827 rolls move. The grammar alone leaves 4 rolls with an end alone, 31 with a start alone, 49 inverted and 78 with no date, against 295, 111, 155 and 119. Read again for what a lookup could lose: 559 rolls leave out more than a month of what their shipped dates matched. 397 had one bound and 135 were inverted, so the guards matched them on a whole side or everywhere. The 27 others began on 1 January for a title that names its month or prints its day with a letter (`Nov, 12, 1901-Dec. 31, 1903`, `Sept. l, 1888--Aug. 30, 1889`), and each reads right now. Known limits, each read against its title: `May 5, 1885-)an. 21, 1688` ends on 21 January 1888, where the next roll begins on 1 February 1886, since the century rule reads 1688 as 1888; `Exchequer proceedings: June 22 and June 24, 1863` covers the 24th alone, as it did; `Despatches: July 12, 1904 - July 27, 1900 / Report of the U.S. Consul General, April 18, 1906` ends on 18 April 1906, where its first span probably ran to July 1906. The alternative: read only what the old grammar read and leave the rest to the guards, which is #2070.

537. **L105: a roll its title still cannot date is dated by the rolls beside it in its file unit** (the row's own choice, kept by the owner: answer 253). Within a file unit, rolls in NAID order run in date order for about 98% of adjacent pairs. So `CountrySeriesIndexBuilder.boundedByNeighbours` (the builder's 1.1) reads the rolls on each side, where each one's own title dates it in order:
    - a roll with one date inside a neighbour's span, whose title names one month and day, is that day (an annex: `Volume 82-Germany: Annex Dec. 9, 1904`);
    - any other roll with one date runs across the gap between its neighbours, its date included;
    - of two dates inverted, the one in order with the neighbours stays and the other is theirs (`Despatches: January 3, 1883 - February 15, 1866` ends by 3 April 1886, where the next roll begins).

    A roll with no date, or without a good neighbour on the side it needs, is left as it is. Over the stored titles it dates 53 rolls: 13 single items, 13 one-date rolls across their gap and 27 inverted ones. Each was read against its title and its neighbours', and each covers its title's span but one: `Sept. 7, 1867-Feb. 6, 1866` now ends on 3 January 1868, where its next roll begins, about a month before the 6 February 1868 its end was probably printed for. What is left, 9 rolls with one bound, 22 inverted and 78 with no date, of 6,654, stays in the guards' hands (`CountryRoll.matchesDates`), and a kit test holds a regenerated index to it. The alternative: leave those rolls to the guards, which match them on a whole side or everywhere.

538. **L105: a dateline that misprints its year is read by the Office of the Historian's date in every route, and a document whose two dates name one moment is that one day** (the owner's answers 210 and 212, 2026-12-05: "Rule 2, with bump" at 19:17:35 UTC and "Fold it in" at 19:49:32 UTC; and answer 239, 2026-12-06: "Keep it" at 02:54:17 UTC).
    - **The rule (answer 210).** The Office's date wins over a printed dateline's:
      - where the Office marks the dateline's `<date>` as an apparent typo (`ana="#date_apparent-typo-…"`);
      - or where the printed year is ten or more years outside the years of the volume and the Office's year is inside them (`DatelineMisprint`, in the kit's `SourceExplorerLoadIdentity.swift`).

      Of the 133 documents of 321,749 whose dateline prints a year outside their volume's while the Office's date falls inside, 59 are read wrong, 71 are right datelines and 3 unknown (the row's plan, read by the Office's marks and the neighbouring documents' years). Counted again with the kit's code over a full index at version 78, the rule moves 42 documents' years: 21 by the mark alone, 11 by the ten years alone and 10 by both. They are 41 of the 59 and `frus1872p2v1` d268, whose mark moves its *April 3, 1896* to 1869. Each was wrong as read: 41 misprints, and `frus1941v04` d607, whose 1931 is the year of the footnote its dateline carries (*Foreign Relations, Japan, 1931–1941*). It leaves 18 of the 59 as printed, each unmarked and fewer than ten years out, since nothing tells such a misprint from the runs of another year's letters the annual volumes print. Eight years is the tightest threshold that moves none of the 71 right datelines (`frus1914` d602, *February 11, 1907*, is seven years out); ten keeps a margin.
    - **The Office's year inside the volume's** is the row's reading of the answer: it is the population the answer's figures were measured over, and the recount showed the rule needs it. As first built, without it, the rule read the rolls of 701 documents by the Office's days, each under the note that its dateline misprints its date, where it reads 74 now: 614 of them were papers dated ten or more years outside their volumes whose days the Office's date did not move (`frus1872p2v1` 235, `frus1917` 100, `frus1872p2v5` 88). It also moved 52 documents' years, ten more than now, and nine of the ten were no misprint:
      - `frus1872p2v5`, the Treaty of Washington's papers of 1663 to 1863 in a volume of 1872: five year-alone datelines moved a year back (`[1862]` to 1861, since the index stores such a date from 31 December, the corpus's instant at −04:56, Washington's mean time, read at −05:00); the additional articles of 1807 moved to 1806, the year of the treaty they were added to, whose day the Office gives them; and Charles II's Carolina charter, *March 24, 1663*, moved to 1863, the year the Office's own `<date>` misprints;
      - `frus1902app2`'s two ranges, `[May 1832–April 3, 1845]` and `[December 20, 1852–October 8, 1852]`, moved to their first year.

      The tenth is what the reading costs: `frus1872p2v1` d420's *July 15, 1809*, beside the Office's 1869, is a misprint now left as printed, since the years cannot tell it from the charter. The owner kept this reading (answer 239): d420 stays as printed, and nothing is reported to the Office.
    - **Every route reads it** (#1976):
      - the reader's three routes and the Mac reader's two, through the year of the document they parsed (`DocumentViewModel.sourceExplorerYear`);
      - the Research rail's two;
      - Source Explorer's hydration from the index (`SourceExplorerDocumentContext.hydrate`);
      - the export (`DocumentYearExtractor` 2.1).

      The pre-1906 roll lookup takes the Office's days for such a document (`CountrySeriesRollDates.corrected`) and says so above the rolls, in both views: *This document’s dateline misprints its date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.* 10 of the 42 are before 1906, where the lookup reads the date. The reading takes the Office's days for 74 documents and moves the days of 47, 11 of them before 1906; the other 27 are marked datelines whose day it took from the index already, since the mark is on a time (*1515Z*) or the dateline gives no day a reader takes (*September 1965*, *April 5, 1291*).
    - **Index version 78.** The mark is stored as `document_cache.dateline_apparent_typo` (`IndexingPipeline.extractDatelineApparentTypo(from:)`, read from the dateline alone). Without it, Source Explorer opened from History, a restored window or the Mac's rail would give the 21 that only the mark moves another year than the reader. An index before 78 reads every dateline unmarked. Every device re-indexes once at its first launch of the build that carries it. No `@Model` stored property is added.
    - **d322 (answer 212).** `IndexingPipeline.extractDateRange` gives one day where `frus:doc-dateTime-min` and `-max` name one moment. #1326's rule took each end from its own `<date>`: the start from the dateline's `@when` (the editors' day) and the end from another `<date>`'s `@notAfter` (the attribute's −05:00 day). So `frus1981-88v13` d322 was stored 1982-06-04 to 1982-06-03, the only backwards range among 321,749 dated rows, which no date filter of Search could match. The mend moves that one row and no other (the v78 index against the kept v77 one, every `document_dates` row compared), shown first by a failing test. `AdministrationProfilesIndexGeneratorCore.DocumentDateExtractor` 1.2 mirrors it, so `administration-profiles-index.json` counts d322 among Reagan's point-dated documents (4,060 → 4,061, and his range-dated 304 → 303), and nothing else in it moves. The series maps' tool already orders such a range (its `REVIEW:` line in `figures.json`), and its files stand.
    - **The alternatives offered:** for #2071, rule 1 alone (21 documents, the kit only, no index change), the issue's rule (133 documents, 71 of them made wrong) and no change; for d322, leaving it for after 1.1.

### L114's, 2026-12-05

*L114's own choices, made building its row, all four kept by the owner (answer 254, "Keep all four", at 05:01:38 UTC). Drafted as 524 to 527, and renumbered at L114's landing base, after L105's 535 to 538.*

539. **L114: a network that holds an archival node is laid out by its springs, at any size** (the row's own choice, kept by the owner: answer 254). `CrossReferenceGraphViewModel.rerunLayout` takes the force-directed layout wherever a unit or a central-file class is drawn, as it has wherever a node two hops out is (#1764). `standardLayout`'s three columns place the central document, the documents that cite it and those it cites; a unit or a class got no point there, and the canvas draws no node without one. So d16 of `frus1952-54v02p1` at one hop, eleven documents and four units, drew none of the units (measured at the base over the kept full index); it now draws them, each on its line to the document whose source note names it. Shown first by `CrossReferenceGraphTests.smallNetworkDrawsItsArchivalNodes`.
    - **Not taken:** a fourth column in the three, for the archival nodes. The manuals call Network a layout by connections alone, which the springs are; the columns are a shortcut for a small graph of documents, and the springs draw that too.

540. **L114: the timeline's Undated band takes the width it needs, and the dates end short of it** (the row's own choice, kept by the owner: answer 254). `CrossReferenceGraphDisplay.undatedBand(count:canvasWidth:canvasHeight:)` (kit) gives each parked node its point and the plot its trailing margin:
    - the band's columns stand as the parked nodes stood before: the first 44 pt in from the trailing edge, its rows 52 pt apart from 72 pt down to 60 pt above the axis, each next column 46 pt to the left;
    - the plot's trailing margin, 96 pt with one column, grows by the band's width past its first column, so the last date stands 52 pt short of the band's leftmost column however many columns it takes. Until L114 the margin was 96 pt whatever the band held, and each column past the first stood over the axis's last dates;
    - the columns past the first take at most half the width the plot has beside one column. Past that, the band's rows and columns close to 32 pt, clear of an archival node's 30 pt disc; past that again, its columns share the half evenly and overlap one another. The band's nodes crowd each other, never the dates;
    - `timelineLayout` returns where the axis's line ends, 32 pt past the last date (`axisEndX`), and the canvas draws it there, where it drew it to 64 pt from the trailing edge. `dateClusteredDisplay` takes the canvas's height, to fold the dates under the same margins.

    With one column the timeline is as it was, every point and tick (`TimelineArchivalNodeTests.oneColumnLeavesTheTimelineAsItWas`). At three hops d16 parks 81 archival nodes, 72 units and nine classes. At the base, on a canvas 1,055 pt wide and 861 high, they stood in six columns from x 781, about 1955 on an axis of 1948 to 1957: five of the 19 dated points the timeline drew stood past the band's leading edge, and four of their discs lay under a parked node's. On one 402 pt wide and 640 high, nine columns ran from x −10, past the canvas's leading edge, and their discs lay over all six dated points, twelve times. At the head the wider canvas keeps the band's six columns from x 781, its dates end at x 729 and its axis's line at x 761, and it draws 17 dated points, two fewer, as the narrower plot folds more of them into date clusters; the narrower canvas closes the band to six columns 25 pt apart, its rows 32 pt apart, from x 233, and its four dated points keep the 125 pt from x 56 to x 181. On neither does a disc lie over a date's (measured over the kept full index at `b5d7e1f6`). Shown first by `TimelineArchivalNodeTests.undatedColumnStandsClearOfTheDates`.
    - **Not taken:** a cap on the band, with one node standing for the rest, which would hide on the timeline what the network draws; and the band left over the dates, which is the defect.

541. **L114: under a brushed range, an archival node is parked only while a node it hangs off is drawn** (the row's own choice, kept by the owner: answer 254). `CrossReferenceGraphDisplay.undatedNodes(nodes:edges:dateValues:domain:)` (kit) parks a unit or a class while a node at the other end of one of its edges is dated within the range, or parked itself for having no date. So a range that hides a document hides its teal nodes with it, as the graph's saves already leave them out (`capture(nodes:edges:graph:dateValues:dateWindow:)`), and the band is as wide as what the range shows. An undated document is parked as before, and so is an archival node with no edge. Brushed to 1948–1952, d16's three-hop timeline parks the 29 archival nodes beside the documents it draws, in three columns, and hides the other 52. Shown first by `TimelineArchivalNodeTests.brushedRangeHidesTheArchivalNodesOfHiddenDocuments`.
    - **Not taken:** the band held at its width for the whole span, so that brushing moves no date; it would keep the band's columns, and the margin, for nodes the range hides.

542. **L114: a read of the cross-reference store that fails is an error** (#2083; the row's own choice of the form, kept by the owner: answer 254). `CrossReferenceStore.step(_:)` (kit) gives a row, the statement's end, or `CrossReferenceError.queryFailed` with SQLite's own message for any other result, and each of the store's 20 reads steps through it. A caller that reads with `try` shows the error; one that reads with `try?` gets nothing, where it got the rows read before the failure.
    - **What a reader sees:** where the graph's read fails, the graph's *Graph Error*, "CrossReferenceStore: query failed — database is locked", where it showed what had been read before the failure, perhaps nothing (*No References*). The words are the store's, as a statement that could not be prepared has always shown them (§3, *Found by L114, taken into Copy-6m*).
    - **Not taken:** a step tried again when it finds the file locked; the store's connection already waits five seconds.

    Shown first by `CrossReferenceStoreFailedStepTests`: `unreadablePageIsAnError`, `lockedDatabaseIsAnError` and `everyReadStepsThroughOneCall`.

### L116's, 2026-12-05

*L116's own choices, made building its row, both kept by the owner (answer 256, "Keep all 10", at about 13:17 UTC on 2026-12-06). Drafted as 535 and 536, and renumbered at L116's landing base, after L114's 539 to 542.*

543. **L116: the no-account line names both causes CloudKit reports it for, and no place to go** (#2106; the row's own choice, on the owner's answer 221, kept by the owner: answer 256). The line is *This device isn’t signed in to iCloud, or iCloud is turned off for FRUS Explorer.* (81 characters), under a new key, `cloudkit.account.noAccount.v2`, because its meaning changed.
    - **Why both:** neither CloudKit nor the system tells the two causes apart by any status it documents. The status's header names one cause (`CKContainer.h`: `CKAccountStatusNoAccount`, "The device doesn't have an iCloud account"), and the run of 2026-11-29 measured the other: with iCloud turned off for the app on a simulator signed in to iCloud, `accountStatus()` gave 3, no account (`iCloud-Sync-Switch-Assessment-2026-11-28.md` §7). Nor does anything else the app reads at a launch: with iCloud still off, the next launch's mirroring failed to set up with *Unable to initialize without an iCloud account* (134400), the words of a missing account. Only at the moment the switch went off, in the running app, did the mirroring log another error, CloudKit's *access was denied by user settings* (`CKError` 9 with the code 1002 beneath it), which `CKError.Code` doesn't document and a launch doesn't see. So the app doesn't read it to tell the causes apart.
    - **Why no path:** the line names neither *Settings → Apple ID*, as it did, nor the place where iOS 27 and macOS 27 keep the app's iCloud switch. Neither place was seen in this row: seeing it means signing in to iCloud, which this row may not do on the shared simulator, or turning the switch off on a device with research on it, which purges the research (decision 306). And the iPhone's banner shows two lines of caption: at 375 pt, the iPhone SE and an iPhone at Display Zoom, every wording that also named a place, 90 to 97 characters, took three, and the banner cuts off the third.
    - **Why a cause and not an instruction:** a reader who turned iCloud off for the app on purpose isn't told to turn it on. The line says only what the app knows: it doesn't say research has left the device, since the app can't tell whether the device held any.
    - **Not taken:** *…or iCloud is off for FRUS Explorer* (74 characters), which fits as well but reads less plainly as a switch someone turned.

544. **L116: the Mac's status chip names an account the app can't use as the iPhone's banner does, *iCloud Account Issue*** (#2106, and HCD-7 of the review of 2026-11-15; the row's own choice, kept by the owner: answer 256). The chip read *Not Signed In* for every status but available: restricted, undetermined and temporarily unavailable as well as no account, and so for iCloud turned off for the app. The banner and the chip now take their title from one string, `ICloudAccountCopy.title` (`sync.banner.account.title`). The chip's help is the line beneath the banner's title, as it was.
    - **Not taken:** *Account Issue*, the label of the iPhone's Settings row, which in a status bar with no heading could name any account the app holds; and *iCloud Unavailable*, which would have changed the iPhone's and iPad's titles too.

### L117's, 2026-12-05

*L117's: the row's own choices, and the owner's answer 242 with the row's choice of each fix, all four kept by the owner (answer 256, "Keep all 10", at about 13:17 UTC on 2026-12-06). Drafted from 532 after L109's 528 to 531, renumbered to 539 after L108's 532 to 534 and L105's 535 to 538, and to 545 at the orchestrator's word, after L114's 539 to 542 and L116's 543 and 544:*

545. **L117: a point over Chronology's chart picks the bar whose slot holds it, in the calendar the bars are drawn in** (the row's own choice, kept by the owner: answer 256).
    - **What it does:** `ChronologyViewModel.chartBucket(at:among:unit:calendar:)`, beside `chartDomain`. `ChronologyView.bucket(near:proxy:geo:)` calls it for a tap or a click on the chart, which scrolls the list to that bar's section, and for the Mac's hover, which shows its magnifier.
    - **A bar's slot** is its bucket's day, month or year in `chartCalendar` (decision 518), and the bar is drawn over the whole of it. So a point anywhere over a bar picks that bar, at each unit and in any zone. A day of 23 or 25 hours, or one that begins at 1 a.m., is as long as its bar.
    - **Between two bars,** over a bucket with no documents and so no bar, a point picks the nearer slot, and the earlier bar when the two are as near.
    - **In the app, not the kit:** the chart and its calendar are the app's. The rule was the screen's, moved unchanged at `1bda13d5` so that a test could reach it. The kit's `ChronologyGrouping`, which makes the buckets, is unchanged.
    - **Not taken:** the nearest first moment, with the point moved back half a slot. It would mend the middle of a bar of one length, but not a month or a year of another, a day of 23 or 25 hours, or a point between two bars.

546. **L117: the word cloud's disk cache names the index by its count of documents and the file each volume was indexed from** (the row's own choice, kept by the owner: answer 256).
    - **What it does:** `WordCloudDiskCache.fingerprint(of:)` is the count (`documentCacheCount()`), a colon, and a SHA-256 over the index's records of its files (`indexedVolumeFiles()`, index version 75's). Each record gives a volume's id and the git blob SHA-1 and size of the file its last store pass parsed; they are hashed one line a volume, sorted. A key's `fp=` carries the fingerprint, where it carried the count.
    - **So a new key** for a volume removed and another indexed, or for a volume indexed again from a corrected file, whatever the count. A re-index that writes the text again from the same files keeps the key, and the entry's index-version stamp refuses the old count, as before (#1421).
    - **When the fingerprint cannot be read,** the cloud is counted and not saved. Until L117 a count that could not be read keyed the cloud as an index of no documents.
    - **In the app:** the key and its cache are the app's. The kit's two reads and its reuse rule (`WordCloudCount.isReusable(_:for:indexVersion:)`) are unchanged; only their doc comments name the fingerprint.
    - **The clouds saved before it are not read again,** so each scope is counted once more after the update. Index version 78 (L105) refuses them in the same build in any case, by their stamps.
    - **Not taken:** the count with the volumes' ids, or with a digest of the documents' keys; a corrected file keeps both. A record of each store pass in the index would change its schema, and so its version, which needs the owner's word.

547. **L117: the Mac's magnifier card is centred on the middle of its bar's slot** (the owner's answer 242, "fold both into L117", put by the orchestrator, at 03:20 UTC on 2026-12-06; the fix is the row's choice, kept by the owner: answer 256).
    - **What it does:** `ChronologyViewModel.magnifierAnchor(for:)` gives the middle of the bar's slot, the `chartUnit` of `chartCalendar` that holds the bucket's date (`dateInterval(of:for:)`), and `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)` centres the card there, kept inside the chart as before. It took the bucket's date, the slot's first moment, so the card's middle stood over the bar's left edge.
    - **The slot is the one the pick reads** (decision 545): a month is its own length, and a day of 23 or 25 hours is as long as its bar.
    - **Shown first on the iPhone's drawing:** the Mac's card is drawn only on the Mac, and no test target runs there. So the date moved unchanged to the view model at `a0e7ed12`, where a test draws the same chart on iOS and reads where that date stands; the Mac's placing of the card at it is read from its source.
    - **Not taken:** the card centred on the pointer, which would slide it as the pointer crosses one bar.

548. **L117: a word cloud kept on disk is kept under the index it read** (the owner's answer 242; the fix is the row's choice, kept by the owner: answer 256).
    - **What it does:** the series' count (`WordFrequencyService.corpusTopTerms`) and a subseries' or a subject category's (`WordCloudLoader.load`) read the index's fingerprint (`indexFingerprint()`) before the documents they count, and pass it (`topTerms(…persistentUnder:…)`, where they passed `persistent:`). The count reads the disk under it, and writes there only if the fingerprint reads the same after the count. The count read its own fingerprint after its caller had read the documents.
    - **So** a store pass that finishes between the documents' reading and the count's end leaves the count shown and not saved, and the next open counts again. That covers the gap between the fingerprint's own two reads, its count and then its files, too: read across a pass that keeps the count, the fingerprint is the index's after the pass, whose documents are the ones read next; across one that does not, it names no index, and the count is not saved.
    - **Left as it was:** a pass and its undoing inside one count, a volume removed and its same file indexed again before the count ends, leave the fingerprint as it was, and the count is saved. And the memory's own race, left out of the row by the same answer: a count, or a read from disk, that spans the memory's emptying at a pass's end is put in memory after it.
    - **Not taken:** reading the fingerprint again after the count alone, the finding's first thought. A pass that finished between the documents' reading and the first read of the fingerprint gives the index after it both times.

### L110's, 2026-12-06

*L110's own choices, made building its row, all four kept by the owner (answer 256, "Keep all 10", at about 13:17 UTC on 2026-12-06). Drafted from 539, and renumbered to 549 at L110's landing base, after L114's 539 to 542, L116's 543 and 544 and L117's 545 to 548.*

549. **L110: the four spoken counts L103 found, and the semantic map's three, say their counts through `CountCopy`, each under a key of its own** (the row's own choice, kept by the owner: answer 256).
    - **The keys:** a scope's row and a working corpus's row, whose formats interpolated a count, take `.v2` (`browser.scopes.row.a11y.v2`, `browser.corpora.row.a11y.v2`), as L103's `browser.corpus.subseries.a11y.v2` did; the three `%lld` formats become a `.one` and a `.many` each (`people.row.mentionCount.a11y`, `browser.sources.archivalNeighbors.count.accessibility`, and the map's `semanticMap.a11y.summary.regions` and `.between`), as `CountCopy.phrase` takes them. A key that kept its name would keep a translation's old plural.
    - **Archival Neighbors' label** reads *Archival Neighbors, 1 indexed document*: a comma where it had an em dash (the copy strategy's rule 12). Its zero and its loading labels keep their words.
    - **No EditableContent block** is added for the four labels: none had one, as L103's had none.
    - **Not taken:** the two visible captions beside them (§3, *Found by L110*), which no finding named.

550. **L110: on a slice, the region list's header says what the two directions are, in the caveat's words** (the row's own choice, kept by the owner: answer 256; #2086 asked for "a second sentence for a slice, with an EditableContent block of its own: new copy").
    - *On this slice, left to right is how far each document leans from frus1961-63v05 toward frus1969-76v12. Up and down is the volume’s coverage midpoint, not each document’s own date.* Its first sentence is the caveat's under the slice (`SemanticMapSlice.caveat`), and its second the line the slice's axis draws; the caveat's note that a lean is approximate stays in the caveat, which VoiceOver reads after the list.
    - **The map's sentence keeps its words,** with a semicolon for its em dash: *Position shows similarity, not time; distances between far-apart regions are not meaningful.*
    - **The summary is four strings,** joined by a space, each with a block of its own; the old block is retired.

551. **L110: VoiceOver's Delete on a Collections row is the system's action for the swipe: the swipe's button is hidden from VoiceOver, and the list is drawn anew when VoiceOver turns on or off** (#2085; the row's own choice, kept by the owner: answer 256).
    - **Measured** by `CollectionListRowActionsTests`, alone on the iPhone 17 under iOS 27.0 shut down before each run, with the swipe chosen at launch by a harness commit that was never pushed (`1025cd0c`): as the row was, *Delete, Delete*, then the menu's items; with no swipe, no *Delete* at all; with the swipe's button hidden from VoiceOver (`.accessibilityHidden(true)`), *Delete* once, first; hidden, and *Delete* among the row's own VoiceOver actions as well, *Delete* first and last; with no swipe while VoiceOver runs and *Delete* among the row's actions, *Delete* once, last.
    - So VoiceOver offers a swipe action of itself, whatever else the row offers, and the second *Delete* was the button's own element. The system's action runs the swipe's closure, so it asks before it deletes, as the swipe does; no test can make VoiceOver perform an action, so R12 hears it on a device.
    - **The button hidden alone did not hold.** At `32b08520`, in one run of two on the iPhone 17, the first row VoiceOver reached read *Delete, Delete* and the second *Delete* once; the iPad Pro 13-inch (M5) read each once. The test draws the list before it turns VoiceOver on, and the one variant of the harness whose rows read VoiceOver's state, and so were drawn anew as it turned on, had read *Delete* once. So the iOS list reads VoiceOver's state and takes it as its identity (`.id(voiceOverIsOn)`), and is drawn anew when it changes: at `c22be7aa` the test passed 4 of 4 on the iPhone 17 and 2 of 2 on the iPad Pro 13-inch (M5), each on a simulator shut down before it, every row reading *Delete* once, first.
    - **What a reader may notice:** a list drawn anew starts at its top, so turning VoiceOver on or off with the Collections list scrolled puts it back at its top (read from the code, not seen). Edit, its selection and an open editor are held outside the list, so they stay.
    - *Delete* stays first, where the system puts it: the test requires it once, not its place.
    - **Not taken:** *Delete* among the row's own actions as well, which the system's joins (twice again); and, while VoiceOver runs, no swipe and *Delete* among the row's actions, which reads VoiceOver's state as this does and builds the row two ways, one of them for VoiceOver alone.

552. **L110: L103's banner finding is not a defect, and no layout changes for it** (the row's own choice, kept by the owner: answer 256).
    - **Measured** by `TabShellBannerClearanceTests`' new scenario at `32b08520`: on the iPad Pro 13-inch (M5), under iOS 27.2, where L103 saw it, and under 27.0, People tagged's last row, *Volumes without it*, runs from 913.5 to 965.5 points down before the page is scrolled, its foot 7 points under the banner's top at 958.5, as L103 read it, and rests from 886.5 to 938.5 once the page is dragged to its end, 20 points above, with the tabs as a sidebar and as a tab bar. On the iPhone 17, and at `c22be7aa` on the iPad Pro 11-inch (M5) under 27.0, the row is off the screen before the drags and rests 20 points above the banner after them, at 649.7 to 701.7 against 721.7 and at 688.5 to 740.5 against 760.5.
    - So the reserve (`TabShellBannerReserve`) reaches the two-pane detail column, and the row is under the banner only as the end of any list longer than its room is before it is scrolled.
    - **The scenario stays** as the guard: it reads the page in both tab representations and the row's own frame, before the drags and after them, so a change that took the reserve out of the detail column would fail it.
    - **Not taken:** a larger reserve, or room added under the page's last row, for a page that already rests above the banner.

### The owner's answers of 2026-12-05 and 06, recorded by L110

*Two answers the owner gave the orchestrator, recorded by the next row that wrote this plan (the orchestrator's records-owed list of 2026-12-06):*

553. **#2091, the keyness tests' shared reference, stays out of 1.1** (answer 220, "After 1.1", at 21:09:18 UTC on 2026-12-05, over "Take it" and "Tell me more"). `KeynessCloudTests` loads a fixture reference into the app's loader in the shared test host (`BundledKeynessBaseline.injectForTesting`, through `KeynessFixtureReferences`), so a later test that reads the loader could pass or fail by when it runs. No expectation reads it, nothing is built, and no reader sees it. #2091 stays open, in §3's table and §4.

554. **`CLAUDE.md` is not given Copy-1's sentence on export proofs** (answer 236, "Leave it out", at 02:39:25 UTC on 2026-12-06, over adding it to `CLAUDE.md`, a rules file loaded by path, and "Tell me more"). The rule that a change to an export's text, or to a bundled file a proof reads, owes its proofs (`swift test --filter ExportProofTests`) stays in `Docs/EditableContent/Proofs/README.md` and in the proof suite's failure message (`ExportProofSupport.swift`). `CLAUDE.md` was 58,622 of its 60,000 characters when it was asked.

### L118's, 2026-12-06

*L118's own choices, made building its row on the owner's answer 237 ("A fix row after Copy-1b", at 02:42:24 UTC on 2026-12-06), and from 559 the owner's answers 260 to 266 with the row's choices on them. Drafted from 555. The row's eight own choices, 555 to 558, 560, 561, 564 and 565, were kept by the owner (answer 267, "Keep all 8 decisions", at about 17:44 UTC on 2026-12-06).*

555. **L118: a device covers the catalog when every cataloged volume is indexed, and the catalog is the download browser's** (the row's own choice, on answer 237's "when the device holds every catalogued volume", kept by the owner: answer 267).
    - **The catalog** is the volumes the download browser offers: the live listing's known volumes, or the bundled manifest's until the listing is read, each file of 20,000 bytes or more (`AppState.catalogedVolumeIds`). It is the rule Volumes & Storage's hero counts its denominator by, so an export's *all 553 cataloged volumes* is the number the hero shows. Measured on `v2` at `58ed26ed`: the bundled manifest lists 553 volumes, each id once, none under 20,000 bytes, and the keyness baseline counts 553 too.
    - **Covered** means every cataloged id is among the device's indexed ids (`AnalyticsProvenance.IndexedVolumes`): sets, not counts, so a volume side-loaded from a file outside the catalog does not count toward it. An empty catalog, which a host that could not read its listing passes, covers nothing, and such a host keeps the old sentence.
    - **Not taken:** comparing counts, which a device with two side-loaded volumes would pass with two cataloged ones missing; and the listing without its floor, which a stub in a live listing would leave no device able to cover.
    - **Revised for answer 263** (563 and 564). Covering the catalog no longer claims the whole series by itself. When FRUS Explorer has read the live listing since it launched, the set compared is the published volumes the listing names, and the claim carries the day of the read; when it has not, the set is still the catalog, and the sentence names the volumes this version offers.

556. **L118: on a device that covers the catalog, the four device exports and the archival library's say their counts cover the whole series, and name the catalog's count** (the row's own choice, on answer 237, kept by the owner: answer 267).
    - *Corpus: counts cover the whole FRUS series, because all 553 cataloged volumes are indexed on this device.* (`analytics.export.caveat.corpus.wholeSeries.many`), and in the singular, which only a catalog of one reaches, *Corpus: counts cover the whole FRUS series, because its 1 cataloged volume is indexed on this device.* (`.one`), through `CountCopy` in the host's locale.
    - **New keys,** since the meaning is new. The old sentence keeps its key and its words (`analytics.export.caveat.corpus %@`): where it still prints, on a device that lacks volumes, it is still true.
    - **The catalog's count, not the device's,** because a device that also holds two side-loaded volumes would otherwise say *all 555 cataloged volumes*.
    - **Words** by the copy strategy's D2 (decision 502): American *cataloged*, no contraction in an export, and *because* before the reason. Copy-5 rewrites these exports' words later; this row fixes what they claim.
    - **Revised for answers 260 and 263** (559 and 564). The sentence named no day. It never shipped, so its two keys are re-keyed in place to the whole series *as checked online on* a day, and two more sentences say what this version offers when there was no check.

557. **L118: the archival exports drawn from the whole series state the whole published series, name no count of volumes, and take no count from the device** (the row's own choice, on answer 237's "each archival builder states the whole published series", kept by the owner: answer 267).
    - *Corpus: these figures cover the whole published FRUS series. They are counted from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.* (`archival.export.caveat.corpus`, `ArchivalAnalyticsExport.wholeSeriesCorpusStatement`): the `corpusStatement` of the ranking, the network, the flows and the timeline. *FRUS Explorer*, not *the app*, in text that leaves the app (D2).
    - **No count of volumes:** About the Series' corpus sentence, which names one, writes one population's count into a sentence about another (Copy-1's finding 2, left for Copy-5), and each archival export's own Scope line gives its counts.
    - **Their builders lose `indexedVolumeCount:`,** which only the corpus line read, and so do the three views that held the count only to pass it: the every-unit sheet, the network and the flows. A parameter nothing reads would tell its next caller that it matters.
    - **Revised for answer 260** (559) by 560 and 561. The statement names the count and the day of the file its export's figures came from, under a new key, and claims no whole series without them. It still takes no count from the device, and *FRUS Explorer* stays. Its sentence, its key (`archival.export.caveat.corpus`) and `wholeSeriesCorpusStatement` are gone; none shipped. Copy-1's finding 2, left for Copy-5 above, is taken by L118 after all (answer 261: 562 and 565).

558. **L118: Your library's export reads the same catalog for both its sentences** (the row's own choice, kept by the owner: answer 267).
    - `ArchivalAnalyticsExport.library` takes `IndexedVolumes`, so its corpus line says the series is covered on a complete device, as the four device exports do. Its Scope sentence's *out of N volumes in the series* is the catalog's count, where it was the listing's entries without the floor (the view's `corpusVolumeCount`), so the two sentences cannot name two counts. On the bundled manifest both are 553; they would differ only with a stub under 20,000 bytes in a live listing.
    - **Not changed:** the in-app footer's *more exist* clause, which still reads `corpusVolumeCount` and differs from the export's count only in that same case; and the Scope sentence's *Do not compare them with the figures for the whole series*, which stays on a complete device (§3, *Found by L118*).
    - **Revised for answers 260 and 263** (564). The Scope sentence's *out of 553 volumes in the series* claimed the series with no day. It says *out of the 553 volumes FRUS Explorer offers*, under new keys, with its counts grouped. *Do not compare them with the figures for the whole series* stays.

559. **The owner: a claim that counts cover "the whole series" names the day they were counted** (answer 260, "Date in L118", at about 14:41 UTC on 2026-12-06, over "Merge, date later" and "Tell me more"; the rule was put as a question at about 14:22 UTC). In the owner's words: "Because the scope of the series evolves as new volumes are published, claims to represent "the whole series" are only valid when accompanied with a date."
    - **What it reaches:** every export that says its counts cover the whole series. At `cb200cfa` none named a date: each printed only its own export date (the plate's facts line, the CSV's *Exported:* line), which says nothing of when its data was counted. L118 dates the archival exports drawn from the whole series (560 and 561), the device exports (563 and 564) and About the Series (562 and 565), and 555 to 558 are revised to meet the rule.
    - **The copy strategy carries it,** beside D2 (`Planning/App-Copy-Strategy-2026-12-04.md`, §6), so that Copy-2a and Copy-5 apply it, with the owner's rule for screens (566).

560. **L118: a whole-series archival export names the count and the day of the file its figures came from** (the row's own choice, on answer 260, kept by the owner: answer 267).
    - **The file follows the figures:** the usage index (`collection-usage-index.json`) for the Documents weight on either lens and the class lens's Volumes; the collection authority for the named collections' Volumes, the network and a collection's timeline; the external-citation index for either lens's pointers and the unprinted flows; and the flow index for the flows between printed documents. The ranking carries its file's (`ArchivalCollectionsData.seriesCount(lens:weight:)`, `ArchivalRanking.seriesCount`), the flows theirs (`ArchivalFlowsData.seriesCount`), and the network and the timeline read the authority's (`CollectionAuthorityStore.seriesCount`).
    - **The count** is the file's `coverage.volumesScanned` and **the day** its `generated`, the day its generator ran (`generatorDateStamp()`, in UTC). The authority records no count. Its generator runs before the usage index's, which reads it, so on the day both were counted the usage index's count is the authority's too, and on any other day the authority has none (`CollectionAuthorityIndex.seriesCount(countedWith:)`). The network's CSV writes both measures, the volumes two collections share in the authority's lists and the documents they jointly supplied by the usage index, and that rule covers both. The orchestrator read this same-day rule and found it sound.
    - **As shipped,** the usage index, the authority and the flow index were counted on October 20, 2026, and the external-citation index on November 26, 2026. The usage, flow and external-citation indexes each counted 553 volumes, and the authority, counted on the usage index's day, takes its 553. So the pointer rankings and the unprinted flows name November 26, and the other archival exports October 20.
    - **The day is a calendar day,** read from the stamp's digits and written for a reader with no time (`AnalyticsProvenance.SeriesCount`): placed at noon in the reader's own zone and written there, it is the file's day in every zone. Read as an instant, midnight in UTC, it is October 19 to a reader in Honolulu: the #1326 trap, which `ArchivalCountedDayTests` shows and pins. A stamp that is not a calendar day (`2026-02-30`, `2026-10-20T00:00:00Z`), or that counts no volume, names nothing.
    - **Without a count and a day,** an export claims no whole series (561). No file that ships reaches it.
    - **Not taken:** one day for every export, which would date a file by another's day; and the app's build date, which a file can predate by weeks.

561. **L118: the words** (the row's own choice, by D2, kept by the owner: answer 267).
    - *Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.* (`archival.export.caveat.corpus.counted %@ %@`, `ArchivalAnalyticsExport.corpusStatement(counted:locale:)`). The count goes through `CountCopy` and the day is the reader's long date, both in the host's locale.
    - *As counted on,* because the day is when the file was counted, not a date of the series, which may have grown since: answer 260's own reason. *They come from*, where 557's sentence said *They are counted from*, so the sentence says *counted* once.
    - **Without a count and a day:** *Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.* (`archival.export.caveat.corpus.undated`).
    - `archival.export.caveat.corpus`, 557's key, is dropped outright, since it never shipped.
    - **No line under the corpus line claims the series without the day.**
      - A collection's timeline drops its Scope sentence, *the whole published series, not this device's library*, and opens *What a bar counts:* (`archival.export.caveat.timeline.v3`), as the network's opens *What a link means:*. So the series is said once, with its day (§3's *Found by L118*, its first item).
      - The Flows export's Coverage, Excluded and unprinted Scope sentences count *the 553 volumes counted* where they said *the volumes in the series* or *the whole series* (`archival.export.caveat.flows.coverage.v2`, `.classes.v2`, `.unprinted.scope.v2`). Their volumes go through `CountCopy` and their other counts are grouped: *5,392* and *3,256*, which printed as *5392* and *3256*. The count scan's baseline drops their three entries, 263 to 260.
      - The Coverage sentence's *The figures carry no dates* reads *carry no document dates*, since the corpus line now carries one.
      - New keys, since each sentence's meaning changed. Answer 260 named two older lines, the timeline's Scope and the flows' Excluded. The Coverage and unprinted Scope sentences said *volumes in the series* too, and the row takes them with the two. The orchestrator read the scope and called taking the two and dropping the timeline's Scope within answer 260, as the row's choices.

562. **The owner: About the Series' corpus sentence takes answer 260's rule in L118, with the right count** (answer 261, "Fix in L118", at about 14:46 UTC on 2026-12-06, over "Date only, in L118", "Leave for Copy-5" and "Tell me more"). As the orchestrator relayed it:
    - **A day in every About the Series export:** Administration Profiles from its file's `generated` and `volumesCovered` (`administration-profiles-index.json`, 2026-12-05, 553); Archival Provenance from its own file, its corpus sentence and its *Artifact* line made to agree "rather than say it twice"; production and geography by answer 263's rule; *counted on* a calendar day, pinned by a test.
    - **The right count:** Copy-1's finding 2, *all 523/27/327 cataloged volumes of the series* for a count of volumes with source notes, its form the row's choice (565). 557 left it for Copy-5; it is taken here.
    - **Production and geography's** *a data file that ships with the app* goes, since it is not true of the live listing: "Word it for what they count."

563. **The owner: a device export dates its whole-series claim by the day FRUS Explorer checked online** (answer 263, "Date online check", at about 14:57 UTC on 2026-12-06, over "Reword only", "Date the bundled catalog" and "Tell me more"). The question, "How should the device exports date their whole-series line?", was put with L118's proposal (`L118-device-proposal.md` in the group's notes folder), whose Option 1 the answer chose.
    - **Where it applies:** the four device exports (Corpus, Cross-Reference and Person Analytics, and the Word Cloud), Your library, and About the Series' production and geography, which count the same catalog (answer 261).
    - **The guards,** the proposal's, restated by the orchestrator with the go: the read time is in memory and device-only, with no `@Model` property, CloudKit field or index version; the day is the reader's calendar day of the read, with no time.
    - **Tests for every case,** shown failing first where they can be: complete and checked online; incomplete, including a listed volume the device lacks; offline and complete; offline and incomplete; a listing file under 20,000 bytes ignored. And a proof of the offline case beside the online one.

564. **L118: a device export claims the whole series only with the day FRUS Explorer read the live listing** (the row's own choice, on answer 263, kept by the owner: answer 267).
    - **The facts it rests on,** the proposal's, measured on 2026-12-06:
      - the app's catalog never holds a volume published after this version was built. It is the bundled manifest filtered by the live listing (`ManifestDiffResult.known`), so it can only shrink. A volume published later lands in `newlyAvailable`, which nothing read (decision D-1 of the new-volume plan), and the app cannot download it. So *all 553 cataloged volumes* can be true while a newer volume exists;
      - the listing carries no date and no status. `ManifestStore` reads it at launch and each time Volumes & Storage opens or corrections are checked, when the device is online, and kept no time of reading; `manifest.json` is a bare array with no `generated` field;
      - the listing's other files are placeholders today: the corpus clone at `e971439bc` (2026-12-04) holds 744 XML files, 553 of them in the manifest, and the 191 others are all under 20,000 bytes, the largest 12,281. The download browser already drops files that small.
    - **The rule** (`AnalyticsProvenance.SeriesCatalog.coverage(of:)`, sets, not counts): when FRUS Explorer has read the listing since it launched, a set of volumes claims the whole series if every published volume the listing named is among it, offered by this version or not (`ManifestDiffResult.listedVolumeIds`), on the reader's calendar day of the last successful read (`ManifestStore.listingReadAt`, set beside the diff, in memory; `AnalyticsProvenance.dayText(of:locale:timeZone:)`). When it has not read it: every volume this version offers, if all are among the set. Otherwise the set claims nothing of the series.
    - **The words:**
      - read, complete: *Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. All 553 published volumes are indexed on this device.* (`analytics.export.caveat.corpus.checked.many %@ %@`, and `.one`);
      - not read, complete: *Corpus: counts cover all 553 volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version.* (`analytics.export.caveat.corpus.offered.many %@`, and `.one`);
      - otherwise, as before: *Corpus: counts cover only the 552 volumes indexed on this device, not the entire FRUS series.* (`analytics.export.caveat.corpus %@`). That includes a device holding every volume this version offers when the listing names one published since, which it cannot download yet;
      - Your library's Scope, in every case: *… out of the 553 volumes FRUS Explorer offers.* (`archival.export.caveat.library.offered.one %@ %@ %@`, `.many`), where it said *out of 553 volumes in the series* (558), its counts grouped. The count scan's baseline drops its entry.
      - 556's two sentences never shipped, so `analytics.export.caveat.corpus.wholeSeries.one` and `.many` are re-keyed in place.
    - **The size rule:** a published volume is told from a placeholder by size, 20,000 bytes or more, as the download browser does (`GitHubLiveEntry.volumes(inListing:)`).
    - **The limit:** a placeholder past 20,000 bytes makes a complete device read as incomplete, never the reverse: a wrong *not the entire FRUS series*, never a wrong *whole series*. `WholeSeriesDayTests.placeholderIsNotPublished` pins both sides: a placeholder of 4,213 or 19,999 bytes leaves a complete device complete, and one of 20,000 makes it incomplete.
    - **The day** can differ from the export's own date, which the plate and the CSV print, when the app has stayed open since an earlier day. A launch while offline has no read, so its exports say what this version offers; a read that fails leaves the last good one standing.
    - **Not taken:** the proposal's other options, rewording only, which never tells a complete device's reader that the series is covered, and dating the bundled catalog, a manifest format change shared with the web edition; and keeping the read time in a store, which the guards rule out.

565. **L118: About the Series' corpus lines** (the row's own choice, on answers 261 and 263, kept by the owner: answer 267).
    - **Production and geography** count the volumes this version offers, the dashboard's own catalog, against the listing as FRUS Explorer last read it, by 564's rule, worded for what they count:
      - read, every published volume offered: *Corpus: these figures come from the whole FRUS series as checked online on December 6, 2026, all 553 published volumes.* (`series.export.caveat.corpus.checked.many %@ %@`, and `.one`);
      - read, and the listing names a volume this version does not offer: *Corpus: these figures come from only the 553 volumes this version of FRUS Explorer offers, not the entire FRUS series as checked online on December 6, 2026.* (`.partial %@ %@`);
      - not read: *Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version.* (`.offered.many %@`, and `.one`);
      - each ends *They do not depend on which volumes you have indexed on this device, and they are available before you download anything.*
    - **Administration Profiles** name their file's count and day: *Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 5, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.* (`.documents %@ %@`; `AdministrationProfilesData.seriesCount`).
    - **Archival Provenance** names its file's day and its own count, the volumes whose documents carry source notes: *Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 10, 2026: 523 volumes carry them. That count ships with FRUS Explorer, …* (`.sourceNotes.many %@ %@`, and `.one`; `SourceProvenanceData.seriesCount`). This is finding 2's form: the file's count said as what it is, where the line said *all 523 cataloged volumes of the series*, and under a scope *all 27* or *all 327*, which were the scope's volumes with notes. The scope's own line names the subset, so the corpus line keeps the file's whole count.
    - **The *Artifact* line goes** (`series.export.caveat.artifact %@`). It named the same file by its stamp, *2026-10-10*; the corpus line now names that day once.
    - **A file that names no count or no day** claims no whole series: *Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes you have indexed on this device, and they are available before you download anything.* (`.undated`). No file that ships reaches it.
    - ***Come from*, not *cover*:** a scoped chart is recomputed from its scope's volumes alone, and its scope line says so; *come from the whole series* stays true of it, where *cover* would not. *Every device shows the same numbers* goes, since the day now says when.
    - **The day is the file's calendar day,** as 560's (`AnalyticsProvenance.SeriesCount`); `WholeSeriesDayTests.countedDayIsTheFilesInEveryZone` pins it in Honolulu, UTC and Kiritimati.
    - **The builders** take the catalog (production, geography) or their file's count (administration, provenance) where they took a count of volumes, and pass no device count (`indexedVolumeCount: 0`): nothing read it but the corpus line, which their own statement replaces (§3, *Found by L118*, its third item). `corpusStatement(volumeCount:)` is gone. The count scan's baseline drops its entry, 260 to 258 with Your library's.

566. **The owner: on screen, "whole series" over data that ships with the app stands, and scrutiny goes to claims over what a reader has downloaded and indexed** (answers 262, 264, 265 and 266, 2026-12-06).
    - **Answer 262,** "As copy rows reach them" (about 15:01 UTC), over a short row of its own and exports only: the date rule reaches the app's own screens with no row of its own. Each copy row, Copy-2a to Copy-6, takes the whole-series lines it rewrites.
    - **Answer 264,** unprompted (about 15:06 UTC), in the owner's words: "Looking ahead the on-screen references, I am comfortable with "whole series" or "entire series" when the app is using bundled data that we maintain and update as new volumes are released. Where we should focus scrutiny are the places where the claim could be made against what a user has chosen to download and index."
    - **Answer 265,** "Audit now" (between 15:10 and 15:15 UTC: it arrived mid-turn, and the clock read 15:15:00 at the next command), over "Leave to copy rows": a read-only audit of the device-count screens at `58ed26ed` for claims to the series in other words found 5 that claim it, 5 that imply it and 11 that are ambiguous.
    - **Answer 266,** "Fold into Copy-2a" (about 15:23 UTC), over "As copy rows reach them" and "Tell me more", to "Where should the audit's 10 clear lines get fixed?": the audit's rows 1 to 10, its 5 CLAIMS and 5 IMPLIES, go to Copy-2a, which shows each first, re-checks it at its base, fixes it and records it as taken. The 11 AMBIGUOUS rows stay for the copy rows as they reach each screen (answer 262).
    - **L118 commits the lines and the rule:** `Planning/app-copy-strategy/Whole-series-lines-2026-12-06.md` (the 30 lines that name the series, sorted by what they count, and the audit) and the copy strategy's line beside D2. It changes none of these strings: rows 1 to 10 are Copy-2a's, and a note above the audit's findings says so (answer 266).

### Copy-2a's, 2026-12-06

*Copy-2a's: the owner's rulings on the voice trial (answers 241 and 243 to 248, 03:19 to 03:35 UTC on 2026-12-06), each with the amendment it makes to Appendix A of the copy strategy. Where an answer names a change and not a reason, the amendment is the row's reading of it. Drafted from 567.*

567. **The owner: the voice trial's blind pick took the voice in 24 of its 27 items** (answer 241, at 03:19 UTC on 2026-12-06). Each of the 27 pairs set an item's text as the app has it beside the same text in D2's voice, read with real values, with the sides drawn from seed 20261205 and recorded only in the key. Scored against the key (`Planning/app-copy-strategy/voice-trial/Picks-Scored.md`): the voice 24, the app's text 3, neither 0.
    - **The three kept:** items 2.2 (Browse: a section that would not load), 3.3 (the reader: a document a correction removed) and 3.6 (Search: Meaning search offered after a keyword search finds nothing). A pick takes a whole item, so the owner then named the change rejected in each (570 to 572).
    - **Pair 27,** the semantic map's plate over a working corpus of three volumes (item 1.1), went to the voice "but it is still too long". A plate's length is D1's (decision 509), not the voice's.
    - **Decision 501's condition,** *the rules work*, is the owner's word on the trial's evidence. The pick and the rulings below are that evidence. Copy-2a put the question with its report rather than read the words into the answers. The owner answered it after the report, in 577 (answer 270).

568. **The owner: "the app" on screen where the app acts, the name where it is a name, and "FRUS Explorer" in what leaves the app, the owner's own edits included** (answer 243, "Trial's reading", at 03:25 UTC, over "Use the name" and "Tell me more"; and pair 17's pick, recorded under answer 244). This is D2's sixth choice (decision 502) as the trial applied it:
    - on screen, "the app" where the app acts in a sentence, and "FRUS Explorer" where the name is a name (the welcome, a title, About);
    - in everything that leaves the app, "FRUS Explorer"; never "we".
    - **The owner's own edits:** pair 17's one change, "the app's default" to "FRUS Explorer's default" in an export, was taken.
    - **Item 2.2's text** stays as the app has it ("FRUS Explorer could not read this section…"). The pick kept it, and this answer does not by itself rewrite it.
    - **Appendix A:** rule 2 carries it.

569. **The owner: a date written into the app's own text reads month first, "January 1, 1860"; a date the app computes keeps the reader's region** (answer 244, "American order", at 03:28 UTC, over "American order everywhere", "Spelling only" and "Tell me more"). A citation keeps the Chicago Manual's form (decision 161). A string that writes a date day first now, such as `SeriesMapsExport`'s "on or after 1 January 1860", is rewritten by the copy row that reaches it. **Appendix A:** rule 21, new.

570. **The owner: "it" stays where only one thing can be meant** (answer 246, "Change 3, that", at 03:33 UTC). In item 2.2 the trial wrote "if that keeps failing" for "if it keeps failing" (rule 4, "Name the thing; don't point at it"), and the owner rejected that change. The owner named neither "The app" for the name (D2's sixth choice) nor "couldn't" (D2's third). **Appendix A, rule 4, the row's reading:** keep "it" where it can only be what the sentence has just named. The rule's changes in items 3.3 and 3.6 were not named, and it was taken in 10 of the 13 items it changed.

571. **The owner: a volume's change is "a volume update", not the Office of the Historian's correction** (answer 247, "Change 1, Office", at 03:34 UTC). In item 3.3 the trial wrote "the Office of the Historian's correction removed it" for "a volume update removed it" (rules 3 and 9), and the owner rejected it. Not named: the app as the subject (rule 2), the colon for the dash (rule 12), and "attached to the document stays" (rules 4 and 5). **Appendix A, rules 3 and 9, the row's reading:** name the editors for what they did to the text a reader judges, not as the author of each change the app finds in a volume's file.

572. **The owner: a model's work in a literal verb, and a case kept as a case** (answer 248, "both 1 and 2", at 03:35 UTC). In item 3.6 the owner rejected two changes:
    - "by meaning: an AI model reads what your question means" for "by what an AI model detects your question to mean" (rule 5);
    - "so it can find documents that never use your words" for "— including questions whose words never appear in the documents" (rules 12 and 8).

    Not rejected: "The model is a one-time 310 MB download" for "This needs a one-time 310 MB model download" (rule 4). **Appendix A, the row's reading:** rule 5, say what a model does (detect, match, rank), not that it reads or understands; rule 12, a dash that names a case stays; rule 8, a reason does not turn a case the reader can check into a claim of what the app finds.

*Copy-2a's own choices on the app text the owner folded into the row: two Browse captions (answer 259) and the audit's ten device-count lines (answer 266). Drafted from 573. The four were kept by the owner (answer 271, "Keep all 4", at about 19:27 UTC on 2026-12-06).*

573. **Copy-2a: a scope's and a working corpus's captions say their counts through `CountCopy`** (the row's own choice, on answer 259, kept by the owner: answer 271).
    - **The keys:** the dated scope caption is `browser.scopes.row.caption.v2`, its count through `CountCopy.volumes`. The undated caption and a working corpus's count are `CountCopy`'s phrase alone, so `browser.scopes.row.caption.plain` and `browser.corpora.row.count` are retired. As in 549, a key that kept its name would keep a translation's old plural.
    - **Where a test reads them:** the scope's caption moved out of `ScopeIndexView`, where it was private, to `ScopeAxis.rowCaption(volumes:lastModified:)`, beside `CorporaAxis.rowCaption(_:)`.
    - **Read composed** (`CountCopySiteTests`): "1 volume · edited Dec 6, 2026", "1 volume", "12,067 volumes"; "1 document · Search results · Dec 6, 2026", "3 documents · captured from “Bay of Pigs”". A count past 999 was already grouped. Only the singular was wrong.
    - **The count scan's baseline** loses the three entries, 258 to 255.
    - **EditableContent:** the new dated caption has a block. The three old keys had none.

574. **Copy-2a: the audit's device-count lines say what they count, in the word each screen already uses** (the row's own choice, on answer 266, kept by the owner: answer 271).
    - **Re-checked at the base,** `355e1e31`: each of rows 1 to 10 read as the audit quotes it. Rows 6 and 7 are a bar that five views draw (575).
    - **Search says "downloaded".** Its two prompts search "the volumes you’ve downloaded", the words of Search's own Query Inspector ("Search reads only the volumes downloaded to this device"). They show on iPhone and iPad only; the Mac window has no pre-search prompt.
    - **Analytics, Chronology and the Word Cloud say "indexed",** as their own captions and empty states do ("Only downloaded, indexed volumes are counted"; "No indexed documents fall within this date range").
    - **The lines,** each under a new key, the old one retired:
      - `search.prompt.v2`: "Enter keywords to search the volumes you’ve downloaded."
      - `search.prompt.meaning.v2`: "Ask a question to search by meaning in the volumes you’ve downloaded."
      - `analytics.prompt.detail.v2` and `.mac.v2`: "Type a keyword and tap Search to chart its frequency across the volumes you’ve indexed." The Mac's says "click".
      - `chronology.prompt.detail.v2` and `.mac.v2`: "Pick a start and end date, then tap Show to browse every indexed document from that period." The Mac's says "click".
      - `wordcloud.scope.corpus.v2`: "All Indexed Volumes", in Title Case like the menu it sits in. It is the cloud's heading, its menu item, and its exports' title and file name. #1483's rule, one text at its three declarations, moves to the new key.
      - `wordcloud.info.tap.detail.v2`: "Charts how often that term appears across all the volumes you’ve indexed, in Corpus Analytics; …".
      - `wordcloud.info.shows.detail.v3` and `wordcloud.window.empty.detail.v2`: each list of scopes ends "or all the volumes you’ve indexed".
    - **Contractions:** "you’ve" on screen, by D2 (decision 502).
    - **The test:** `deviceCountLinesSayWhatTheyCount` holds each retired key absent and each new key to its one text at its declarations, and the bar's five hosts each to its choice (575). It failed first, in `98ed86b7` (decision 183).

575. **Copy-2a: the analytics scope bar names its whole scope by what its host counts** (the row's own choice, on answers 264 and 266, kept by the owner: answer 271). The audit read rows 6 and 7, "Whole corpus" and "…or chart the whole corpus.", on Corpus Analytics. The bar, `AnalyticsScopeBar`, is drawn by five views:
    - **Three count the device's index:** Corpus, Person and Cross-Reference Analytics. There the menu's first item, the bar's label and its clear button read "All indexed volumes" (`analytics.scope.indexed`), and so does the "Scope: %@" line on Person and Cross-Reference Analytics. The help reads "Restrict the analysis to a subseries or a single volume, or chart all the volumes you’ve indexed." (`analytics.scope.menu.help.indexed`).
    - **Two read data that ships with the app:** Archival Analytics, over the series as the catalog lists it, and the semantic map, over the bundled map's volumes. There the bar keeps "Whole corpus" and its help, which decision 566 lets stand.
    - **The host says which** (`AnalyticsScopeBar.WholeScope`, `.indexed` or `.series`). There is no default, so a new host must choose.
    - **Not changed:** the exports' Scope line, "Whole corpus" (`analytics.export.scope.wholeCorpus`), which is export text and Copy-5's (§3, *Found by Copy-2a*).

576. **Copy-2a: the "nothing distinctive" lines say what is compared with what** (the row's own choice, on answer 266 and the go's "say what is compared with what rather than drop the series", kept by the owner: answer 271). The audit's row 10 leaned ambiguous. The reference is the series, which ships with the app, and the text compared is the reader's own. Each line now opens with the comparison:
    - `wordcloud.keyness.unavailable.nothingDistinctive.v2`: "Compared with the whole series, no word is used more often in this scope. Its vocabulary is typical of the series." It read "Nothing here is used more than it is across the corpus. This scope’s vocabulary is typical of the series."
    - `search.collocation.unavailable.nothingDistinctive.v2`: "Compared with the whole series, no word is used more often near your matches. That is a real result, not an error: this query sits in ordinary FRUS prose." It read "Nothing near your matches is used more here than across the corpus. …"

*The owner's answer to the question Copy-2a put with its report, decision 501's condition (567).*

577. **The owner: the voice rules work, as improvements, and stay a work in progress** (answer 270, at about 18:25 UTC on 2026-12-06, in the owner's own words, over "They don't" and "Tell me more"). The question put decision 501's condition in its own words: "On the trial's evidence, do the voice rules work effectively?" The owner answered: "They work as improvements and should be folded into 1.1 work. I think there's still room for some additional improvements, so please still consider the voice rules a work in progress."
    - **Decision 501's condition is met,** so Copy-2 onward stay in 1.1, as decision 503 placed them: Copy-2 to Copy-5 whole, and Copy-6 on the main paths.
    - **D2 and Appendix A stay a work in progress:**
      - each copy row applies them as they stand;
      - where a rule does not serve a text, the row proposes an amendment to the owner, as the owner's rulings on the three items the pick kept amended six rules: rule 4 (570), rules 3 and 9 (571), and rules 5, 12 and 8 (572);
      - no row amends a rule on its own word.
    - **The copy strategy** says so in its header, at D2 and at the head of Appendix A.

### L119's, 2026-12-06

*L119's own choices, made building its row on the owner's answer 238 ("Row after L118", at 02:51:39 UTC on 2026-12-06), which left the route to the row: one display title the screens read, or the manifest's own titles. Drafted from 578. The four were kept by the owner (answer 272, "Keep all 4", at about 21:42 UTC on 2026-12-06).*

578. **L119: every screen shows a volume by the title its full citation names, and the manifest's titles stay as they are** (the row's own choice, on answer 238, kept by the owner: answer 272).
    - **What it does:** `VolumeManifestEntry.displayTitle` (FRUSCoreKit) is `citationTitle` (521 and 523), and every screen that showed `title` shows it (579). It is the manifest's title for 545 of the 553 volumes and says more for eight:
      - `frus1877app`: "…, December 3, 1877, Appendix", where `frus1877`'s title is the same without "Appendix";
      - `frus1894app2`: "Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii", where the manifest's stops at "1894";
      - `frus1961-63v07-09mSupp`: "…, Volumes VII, VIII, IX, Microfiche Supplement, Arms Control; National Security Policy; Foreign Economic Policy";
      - the five 1872 Part II volumes: "…, Part II, Volume I, Papers Relating to the Treaty of Washington", to Volume V.
    - **Why one display title, and not the manifest's own titles:**
      - **One rule.** The screens and the citations read one function, so a later change to what a citation adds reaches the screens with it, and the two cannot disagree.
      - **`title` is the TEI's complete title,** the field's contract and its generator's: `ManifestGenerator` reads `<titleStmt>`, and its offline overlay leaves titles as they are. Corrected titles would need a generator rule that does not exist (521's *Not chosen*: appending the TEI's volume number changes five titles and misses `frus1877app`), and an online run that reads every header from GitHub as it stands.
      - **Stored history rows keep matching.** A visit stored under its volume's title holds the manifest's words (#1361), and the history compares them as they are (581).
      - **Nothing on a device changes:** no index version, no stored property, no bundled file. `manifest.json` is as the generator wrote it.
    - **Not chosen:** a display title with words of its own, which would be a third title to keep in step with the citation's and the manifest's.

579. **L119: what reads the shown title, and what still reads the manifest's** (the row's own choice, kept by the owner: answer 272).
    - **Found by the compiler:** `title` was marked deprecated for one build of the app with the kit, both test targets and the Mac app, which named 138 reads in 73 files. The mark was not committed.
    - **95 reads in 56 files show a volume's title** and read `displayTitle` now:
      - Browse's rows and pages, the breadcrumb bar, All Volumes, the subseries, compilation, cluster, subject and source lists, the scope editor, and the Mac's browser window;
      - Search's volume filter and Meaning rows, Citation Lookup's row, Add Documents, and the collection editor, inspector and Mac manager;
      - the analytics' labels and tooltips, Chronology, the word cloud's volume list, the cross-reference graphs and the semantic map;
      - Volumes & Storage on both platforms, Keeping Current, the update review, scopes, Source Explorer, the series dashboards, background summaries, onboarding, Project Home, Related Documents, Research and the reader;
      - the indexing Live Activity's title, and the header a link opens a document with;
      - three of the kit's outputs: an exported document's fallback title (`CollectionContentAssembly`), Meaning search's row for a volume not on the device (`SemanticSearchBackend`), and an Archives Visit packet's volume (`TripPacketBuilder`).
    - **All Volumes' Title order** files a volume by its shown title's distinctive segment. Measured by a port of `distinctiveTitleKey` over the manifest: the five 1872 Part II volumes, which filed under one key, and `frus1877` and `frus1877app`, which filed under another, now each have their own, and the series has 51 keys shared by more than one volume, where it had 53. `frus1894app2` moves from "1894", under #, to "Appendix II, Affairs in Hawaii", under A.
    - **11 reads in 8 files match typed text** and read `titleMatchText` (580).
    - **9 read the manifest's words on purpose,** unchanged:
      - the rule and the decode (`CitationFormatter.swift`, `ManifestModels.swift`);
      - the short citation (`FRUSShortCitation.init(_:)`);
      - Citation Lookup's three reads of a title's printed fields, whether a volume is a microfiche supplement, its number and its years, which L104 left on the manifest's words (522);
      - the reading history's three comparisons (581).
    - **Not readers:** the search index stores no volume's title (`volume_structures` holds section titles); Spotlight's donation names the document and keys it by its ids; the widgets show the Live Activity's title; and no `@Model` stores a volume's title except as a visit's header (581).
    - **The tests' 23 reads:** six compute what a screen shows and follow it to `displayTitle`: an inspector's placeholder, the activity's title, the UI fixture's ranking labels, and the bundled topics' and labels' checks in `ChronologyQueryTests` and `CorpusAnalyticsServiceTests`. The other 17 test the manifest's own words: the citation rule's inputs, side-loaded and seeded volumes, and the history rule's input.

580. **L119: a list's filter matches the shown title and the manifest's** (the row's own choice, kept by the owner: answer 272).
    - **What it does:** `titleMatchText` is the shown title, then the manifest's on a line of its own where the shown one does not contain it. The shown title contains the manifest's whole for 552 volumes; the supplement's puts "Microfiche Supplement" after its volume numbers. A filter field takes one line, so typed text never runs across the break.
    - **So both find a volume:** the words a shown title adds ("Affairs in Hawaii", "Treaty of Washington", "December 3, 1877, Appendix", "IX, Microfiche Supplement"), and what a filter found before. Every manifest title still finds its volume, and "IX, Arms Control", the supplement's own wording, still finds it (`VolumeDisplayTitleTests`' control, which passed on the base).
    - **The 11 reads:** All Volumes; a subseries' volume list, on iPhone and iPad (`CorpusView`) and in the Mac's browser window, with that window's list of a spec's volumes; Add Documents; onboarding's search for one volume; a scope's volume list; and both storage hubs' device list and catalogue.

581. **L119: the reading history refuses a stored title equal to its volume's, in either form** (the row's own choice, kept by the owner: answer 272).
    - **Why:** a link into a volume that is not on the device arrives with the volume's title as its header, and since L119 that is the shown title. The writer stores the header unless it is only the volume's title (#1361), and it compared the header with the manifest's title alone, so a link into one of the eight would have stored the fuller title as the document's own.
    - **What it does:** `ReadingHistoryTitle.documentTitle` refuses the manifest's title and `VolumeManifestEntry.displayTitle(of:volumeId:)`. Its callers still pass the manifest's title, so rows stored before still match.
    - **Shown first** by `VolumeDisplayTitleTests` on the base (8 issues, one for each of the eight). The writer's test, `DocumentViewTests.recordReadingHistoryRefusesTheShownVolumeTitle`, calls `displayTitle`, so it could not be built there. Its teeth were shown at the fix by mutation: with the rule's shown-title arm removed, it failed with 1 issue for `frus1894app2`, and the rule's own test with 8 (L119's record).

### L120's, 2026-12-06

*L120's own choices, made building its row on the owner's answer 240 ("Row after L119", at 02:56:45 UTC on 2026-12-06), which asked the row to measure the Mac's lazy stacks and grids, fix each that stops short, and say how it was checked. Drafted from 582. The four changes, 582 to 585, were kept by the owner (answer 278, "Keep all four", at about 23:50 UTC on 2026-12-06), after the walk (answer 274). 586, the census, was kept by the owner too (answer 281, "Keep it", at 01:56:55 UTC on 2026-12-07).*

582. **L120: the Mac search window's tips are laid out whole, in the lazy grid's own columns** (the row's own choice, on answer 240, kept by the owner: answer 278).
    - **What it does:** `TipColumns` (`SearchSheet.swift`), a `Layout`, places the fifteen items of the Tips panel where `LazyVGrid`'s adaptive columns did: as many columns as fit at 280 points with 16 between them, sharing the width, the items in order, a row as tall as its tallest item. In L120's harness, which ran the app's own `TipColumns` source, every item had the same frame both ways at 640, 900 and 1200 points wide.
    - **Why:** the lazy grid's first jump to its end stopped 102 to 103 points short at 640, the narrowest the window's content can be, 54 to 55 at 900 and 7 to 8 at 1200; a jump from halfway, 16, 5 and 7. Laid out whole: 0 in every run. Fifteen items cost nothing: the main thread's longest wait was 22 ms against the grid's 30.
    - **As the Mac draws it** (the owner's walk, answer 274): in the check copy, with the Search window at 640 points and scroll bars always shown, a first jump to the foot of the panel's bar stopped at 0.9409 of it, about 20 points short, the last note cut after its first line; five notches more brought it to the end. With `TipColumns` the same jump landed at the foot with the note whole, and the panel opened with every item where the grid had put it. (The harness's 102 points was the panel with overlay scroll bars, which take none of its width.)
    - **Not chosen:** a `Grid` of rows counted from a width read back, which lays out one frame late; and the lazy grid kept, since its items all fit in a few rows and nothing is gained by drawing them late.

583. **L120: the series cards' lists are laid out whole** (the row's own choice, kept by the owner: answer 278).
    - **What it does:** the day card's list and the document card's first hop are `VStack`s, where they were `LazyVStack`s, each as wide as the card, as the lazy stack was (`SeriesSelectionCards.swift`).
    - **Why:** lazily, the day's list stopped up to 8 points short (a first jump, 0 to 6 by which of its rows are on the device; a cycle of jumps and drags, up to 8; from halfway or nine tenths, up to 7), and the first hop up to 5 (3 documents cited and 161 citing, after the cycle; 40 and 40, 2). With spacing between rows a lazy stack is not exact even over rows of one height: 81 identical rows stopped 4 points short. Laid out whole: 0 in every run. A day holds 81 documents at most; the most one document cites is 69 and the most that cite one 161 (`series-links.bin`). The main thread's longest wait as a card opens went from 52 to 91 ms for the day and 51 to 89 for the first hop.
    - **A figure taken back:** the harness's 302.5 points short, from nine tenths of the way down, was a document citing 161, which no document does. For the shapes the series holds, the harness's first jumps and jumps from nine tenths reached the end.
    - **As the Mac draws it** (answer 274): in the check copy the base's first jumps reached their ends: 21 July 1945's 81 documents, the most cited document (frus1941v01 d372, cited by 161) and the most citing (frus1933v04 d56, citing 69), d56 also from nine tenths. So the change rests on the harness's cycles, and makes the count exact for any. The walk also caught what the harness did not: laid out whole, d56's list was 232.5 points wide where the lazy stack's was 316, since a stack is only as wide as its widest row and the first hop's rows are short; each stack now fills the card's width (`.frame(maxWidth: .infinity, alignment: .leading)`), and in a second fixed copy d56's list stood 316 points wide, as on the base, and a first jump reached its end.
    - **On iOS,** where the files are shared: nothing changes on screen. At a compact width the list is still at most about four rows tall (`SeriesCardListHeight`), and the rows' height it measures (`rowsHeight`) is now exact for any count, where a lazy stack's was an estimate past the rows on screen.

584. **L120: the Concordance's table stays lazy, with one child per line and no text of a line empty** (the row's own choice, kept by the owner: answer 278).
    - **Why lazy:** a page can hold thousands of lines (100 documents at most, each up to 200). Laid out whole, 2,000 lines held the main thread 853 to 859 ms, against 61 to 73 lazily.
    - **One child per line:** as two children, a line and a 1-point divider, the count drifted: a cycle's last jump over 300 lines stopped 143 to 148 points short, and a first jump over 2,000 lines 21. As one, `VStack(spacing: 0) { line; divider }`, every child is one height, so the count is exact however far the stack has drawn.
    - **No text empty:** an empty `Text` stands a point taller than one that holds anything, so a line with nothing on one side of its match, or no label, was 33 points where the others were 32. In a full index 174,519 of the 321,749 documents' texts end on a word, the signer's name most often (*Dean Acheson* ends 4,963), so a search for a signer gives many lines with nothing to the right. With such lines in those numbers, one child per line alone stopped up to 23 points short over 2,000 lines; with `holdingItsHeight(_:)`, a space where a text is empty, 0 in all 21 runs at 60, 300 and 2,000 lines.
    - **As the Mac draws it** (answer 274): in the check copy at 640 points the base's table reached its end on a first jump over 616 lines (*Rusk*, a page of 100 documents, in left-context order), after the cycle, and over 4,864 (*Soviet*, in right-context order), and the fixed table did the same. The drift needs the shapes the harness measured; the change keeps the count exact for any.
    - **Every script keeps a line's height:** the corpus's only text outside Latin (L120 read the bodies of the 744 files in the TEI mirror: 278 Cyrillic characters in 36, 172 Greek in 24, two check marks in one) and Chinese, Japanese, Korean, Arabic, Hebrew, Devanagari, Thai and emoji, which it does not hold, each left a line at 32 points, and so did line breaks inside a context.
    - **On iOS,** the lazy table is the iPhone's (P-3): the change draws nothing new there either.
    - **Not chosen:** a `VStack` (the 850 ms above), or a `List`, which the table's columns, scrolled sideways as one, cannot be.

585. **L120: onboarding's picker stays lazy, measured, and says so at its stack** (the row's own choice, kept by the owner: answer 278).
    - **The subseries:** 107 rows of one line each, one height, so the count is exact.
    - **The volumes:** 553 rows of one or two lines (219 of 47 points, 12 of 60 and 322 of 61). In the manifest's order, which the picker shows (`ManifestLiveDiff.known` keeps the bundled order), a scroll to the end landed there in every run: a jump, a drag, the cycle, a jump from a quarter, a half or nine tenths of the way, and a drag from halfway; and so it did with 24 two-line volumes added, at the end or one at every fifteenth row from the 200th, as new volumes join the manifest by id. In each of five other orders of the same rows it stopped short, by up to 1,869 points.
    - **Why not changed:** laid out whole, the 553 rows held the main thread about 220 ms as the sheet opened, against 25 to 38 lazily, and on an iPhone, which shares the code, longer; a Mac `List` (with `measuresLastRows()`) was exact and held it about 100 ms, but draws its rows 17 points narrower, which wraps more titles, and changes the sheet's look. The order is the manifest's, which a future generator run keeps (volumes are added by id).
    - **As the Mac draws it** (answer 274): in the check copy a first jump down the volumes landed at frus1989-92v31, the last.
    - **What holds it:** the comment at the stack, and `MacLazyStackSourceTests`' census (586): a change to the order is to be measured again.

586. **L120: a census of the lazy stacks and grids the Mac compiles** (the row's own choice, kept by the owner: answer 281).
    - **What it does:** `MacLazyStackSourceTests` counts them file by file as the Mac compiles them and fails on a file whose count is not the census's, which names what L120's harness found for each. Two tests hold the Concordance's table to one child per line and none of its texts drawn empty. The guard itself, `holdingItsHeight(_:)`, is driven beside the table's width rule, in `ConcordanceMetricsTests`, since the census reads source and does not import the app.
    - **Why a census, not a ban:** a lazy stack is right for a long list that counts exactly (the Concordance) and harmless where every row is on screen when it opens. A new one is a choice to measure.
    - **The other nine,** none short:
      - measured: the map's legend (12 entries under a 48-point cap), Project Home's focus chips (16, nested below the fold), Project Home's summary tiles (4, and one per corpus searched: 0 short with 0, 4, 12 and 30 corpora, 28 runs), Analytics' source legend (6 to 12 entries) and the reading rail's tiles (7);
      - not in a scroll view of their own: Browse's six tiles in a row of a `List`, Chronology's legend, the export sheet's formats on the Mac, and the exported figure's legend, drawn into an image.

### The owner's answer of 2026-12-06, recorded by L120

*An answer the owner gave the orchestrator, unasked, recorded by the next row that wrote this plan (the orchestrator's records owed after L119):*

587. **L111, two parsers for a launch's re-index, goes after 1.1** (answer 275, at about 22:41 UTC on 2026-12-06, unasked, in the owner's own words: "Defer L111 until after 1.1"). It came after the orchestrator listed the rows after L120, where L111 waited for the owner's whole-library run on an iPhone and an iPad.
    - **What it changes:** decision 505 (answer 191) placed L111 in 1.1 with a device run. The row now goes after 1.1, with its device run, and leaves §1's landing order. Its brief stays in §1, and 505's design and L82's measurement (843.9 s → 495.5 s on the Mac, peak memory 443 MB → 588 MB) stand for whoever takes it up.
    - **R12** still times the first launch from 1.0, as the release's own measure, and no longer as L111's test.
    - **#2145 stays open,** and nothing is posted to GitHub: no label or milestone changes without the owner's word.

### Copy-2's, 2026-12-07

*Copy-2's own choices, made writing the voice guide on the owner's answer 280 ("Copy-2 only", at 01:53:36 UTC on 2026-12-07), which started the row from decision 577. Drafted from 588. All three were kept by the owner (answer 282, "keep all three", at 03:37:14 UTC on 2026-12-07).*

588. **Copy-2: the voice guide loads with all the Swift of the app, the kit and the widgets, with the launch screen, and with EditableContent** (the row's own choice, kept by the owner: answer 282).
    - **The globs,** `.claude/rules/copy.md`'s `paths:`, with what each matches (`Planning/app-copy-strategy/guide_paths.py`, on the work tree at the guide's commit, whose Swift is `v2`'s at `d75f698e`):
      - `FRUSExplorer/**/*.swift`: 425 files, 235 of them holding a user-facing string;
      - `FRUSCoreKit/**/*.swift`: 261 files, 106 holding one;
      - `FRUSExplorerWidgets/**/*.swift`: 2 files, 1 holding one;
      - `FRUSExplorer/Resources/LaunchScreen.storyboard`: its two lines, the app's name and "Foreign Relations of the United States · since 1861";
      - `Docs/EditableContent/*.md`: the nine area files, the README and the Amendment Log;
      - `Docs/EditableContent/Proofs/**`: the nine proofs and their README.

      In all, 710 files. A Swift file holds a string when, with its comments taken out, it has a localized call (`String(localized:`, `LocalizedStringResource(`, `LocalizedStringKey(` or `defaultValue:`) or a SwiftUI initialiser or modifier given a string literal that is not pure interpolation.
    - **Why all the Swift there, and not view files by name:** half of it holds a string (342 of 688 files), and the two kinds sit side by side, in 43 of the 52 folders. Globs by name miss many: the copy strategy's §3.1 set (`*View*` in the app; `*Copy*`, `*Export*` and `Provenance/` in the kit) misses 215 of the 342, and 36 name patterns still miss 145. A session that changes a store's error message, a classifier's label or a scope's caption writes copy as much as one that edits a view. Where it loads with a file that holds none, the guide costs its size once (decision 589).
    - **What the globs leave out, and why:**
      - tests, generators, `tools/` and `Planning/`: 45 Swift files there hold a string, but the app shows none of them from there. They are 42 tests, which pin the app's text; a spike under `Planning/`; a generator core whose label goes into a bundled file; and a probe under `tools/`. No glob reaches a test, a generator, a tool, a script, a Planning file or a dated snapshot (the script checks);
      - the bundled JSON under `FRUSExplorer/Resources/`: archival titles, volume titles and authority glosses from the record, which `generators.md` governs and which are never rewritten in the app's voice;
      - the photo library's permission prompt, one sentence in `project.yml`, which a session changes among the build settings around it;
      - EditableContent's dated snapshots under `History/`, which nothing edits;
      - the documents outside the app: the manuals and quick starts, the Research Guide, the website, the support page, the privacy policy and the TestFlight notes, each with rules of its own. Loading the guide with them would be an amendment, the owner's word.

589. **Copy-2: the guide holds the rules from now on, and Appendix A keeps their evidence** (the row's own choice, kept by the owner: answer 282).
    - **The guide carries:**
      - D2's six choices, the sixth as decision 568 applies it;
      - Appendix A's 21 rules, each with its amendment from 568 to 572 and one of the owner's pairs from the appendix, quoted exactly;
      - decision 566's rule for a claim to the whole series;
      - the tests that already read the app's text, the copy scans, by what each holds;
      - the one choice not settled: what a plate carries (D1, decision 509).

      It keeps Appendix A's numbers, which 567 to 572 cite. It leaves out the evidence, the counts of how often the owner's edits moved each way: a session writing text needs the rule and a pair, and the guide loads with every file it names. It is 9,439 characters, under the 40,000 Claude Code reads of a rules file.
    - **Appendix A** is marked adopted as a work in progress (answer 270, decision 577), and stays as adopted, with the evidence and all of the owner's pairs.
    - **An amendment,** which is the owner's word (577), is recorded as a decision and made in the guide in the same change, so the rules have one text.
    - **`CLAUDE.md`** names the guide in one bullet of 437 characters, among *Conventions with no automated check*: the copy scans hold a few of the rules' mechanics, such as rule 19's counts, but none reads the voice. `CLAUDE.md` goes from 58,622 characters to 59,059, under the 60,000 `guideStaysUnderItsBudget` allows.

590. **Copy-2: the guide applies to the text a session writes or changes** (the row's own choice, kept by the owner: answer 282).
    - **What it says:** a session that opens a file for another reason applies the rules to the text it writes or changes, and leaves the rest of the file's text as it is. The copy rows reach each screen and export in turn: Copy-3's pilot, Copy-5's exports and Copy-6m's main paths (decision 503). Each shows the owner what it changes.
    - **Why:** a sweep by each session that opens a file would change text that no one asked to change, in many pull requests at once, and none of it read composed. Each changed key also moves its EditableContent block, which the owner reviews in passes (the copy strategy's §3.5).

### The owner's answers of 2026-12-07

*The owner's answers on the copy rows, recorded by Copy-3 (the orchestrator's records owed after Copy-2, §3). They came on answer 283 ("let's focus on the copy rows. let me provide d1 and d3.", at 03:42:54 UTC on 2026-12-07), given when the orchestrator asked whether to start L112 and L113: the owner put the copy rows first and gave D1 and D3, one at a time, as decision 509 orders.*

591. **D1: a plate carries a short text, and the method goes to the CSV and into the image file's own metadata** (answer 284, at 03:52:22 UTC on 2026-12-07, in the owner's words: "Short + metadata"; the strategy's option (a), with its optional metadata taken).
    - **What a plate carries:** the title line; two or three sentences on what the figure shows and how to read it; one sentence on what the numbers cover; the sources sentence and the credit (the strategy's §3.3). The full method goes to the CSV, as before, and into the PNG's and the PDF's own metadata.
    - **Left to Copy-3:** the owner named no caveat to keep beyond those, so whether the semantic map's "This surface is experimental…" sentence stays on its plate was Copy-3's draft, judged in the blind comparison (597).
    - **What it closes:** decision 509's first item. The voice guide's last section, which said D1 was not settled, now says what a plate carries (Copy-3).

592. **D3: the internal-names scan and the widened count scan fail; coverage, readability and budgets only report** (answer 285, at 03:57:30 UTC on 2026-12-07, in the owner's words: "Names + counts fail"; the strategy's D3 as written).
    - **What Copy-4 builds:** the internal-names scan (file paths, `frus:` attributes, digests, issue numbers and code identifiers in a string's text) and the count scan widened to any count that can pass 999, whatever word follows. Each fails the unit target on a new violation and keeps today's as a baseline that can only shrink. The coverage scan and the readability figures, budgets included, go in a report and fail nothing (decision 9).
    - **Coverage** is put again with D4, before Copy-5.
    - **Until Copy-4 builds them,** a row writes no new internal name and no ungrouped count (the orchestrator's brief for Copy-3).
    - **What it closes:** decision 509's second item, so Copy-4 waits on nothing more from the owner.

### Copy-3's, 2026-12-07

*Copy-3's own choices, made building the pilot on the owner's answer 286 ("Copy-3 now", at 03:59:23 UTC on 2026-12-07), on D1 (591) and D3 (592). Drafted from 593.*

593. **Copy-3: a short plate is a text of its own, not a selection from the CSV** (the row's own choice).
    - **What it does:** `AnalyticsProvenance.Plate` (the kit's `AnalyticsProvenance` 1.9) holds the figure's two or three reading sentences, its coverage sentence and its colors. A figure that sets it prints, in order: the title; the facts line, its colors after the scope and the years; the reading sentences; the coverage sentence; the credit (594); and the pointer to the method (601). A figure that sets none prints the whole method block, as every plate did.
    - **Why:** a plate could print only lines its CSV prints (`plateCaveats`, PV-1), and those are the method's. The corpus statement alone is two to four sentences in a scope, and the two sources' sentences are four, 62 words. Short sentences added to the CSV for the plate to pick would have said each fact twice there (rule 18).
    - **What holds it:** each fact a short plate states, the CSV states at length. The three figures' tests pin each plate's lines (`SeriesMapsRulesTests`' `graphFigurePrintsTheShortPlate` and `chronologyFigurePrintsTheShortPlate`, `SemanticMapHostTests.mapFigurePrintsTheShortPlate`).
    - **Since the owner's plates** (604 and 618): the plate holds the owner's paragraphs and a scope's own paragraph. Its body opens with what the figure covers, and the source line (605) and the pointer follow.

594. **Copy-3: the sources are folded into the credit** (the row's own choice).
    - **What it does:** a short plate whose sources are the volumes and FRUS Explorer's own computation ends on one sentence: *Computed by FRUS Explorer from Foreign Relations of the United States (Office of the Historian, U.S. Department of State; public domain).* (`ProvenanceStatement.plateCredit(for:)`, 1.4). A plate with any other source, a joined partner's or the reader's own, prints its sources' sentences and the credit, as a method block does, until Copy-5 writes its own. The CSV keeps each source's sentence.
    - **Why:** D1 names "the sources sentence and the credit", and the strategy's §3.3 sample folds them into one. Apart, they were four sentences of 62 words, most of the 100 a plate may hold, and a credit of 20 more.
    - **Re-taken under decision 9:** `ProvenanceStatementTests.plateTrimKeepsTheSources` (PV-1) still holds a method block to every source's sentence; `shortPlateKeepsTheSources` holds a short plate to its one sentence, and any other set to its sentences whole.
    - **Since answer 288** (605): the one sentence is a source line, `plateSourceLine(for:)`, key `provenance.plate.source`.

595. **Copy-3: the figure's colors go in the facts line** (the row's own choice).
    - **What it does:** the lens is a fragment after the scope and the years: *Colored by semantic-map region*, *Colored by era*, *Colored by whether downloaded on this device* or *Colored by archival category* (`SemanticMapLens.plateColoring`, 1.2). The series maps' figures are colored by the semantic map's lens, so their builders take the same fragment (`coloring:`).
    - **Why:** the colors are a fact of the figure, as its scope is, and the facts line gives facts in a few words. The CSV keeps the lens's sentence and the region lens's caption.
    - **Since the redraft** (624): the series maps' builders take the lens (`coloringLens:`), which gives the fragment and, on the chronology's plate, the sentence on its colors.

596. **Copy-3: what the numbers cover names the day the map counted the series** (the row's own choice, on decision 566).
    - **What it does:** each plate's coverage sentence names the documents FRUS Explorer counted in the series *on October 15, 2026*, the semantic map's day (its index's `generated`). The series maps' files were generated on 2026-12-01, but they draw the map's documents, and name the day those were counted, the middle field of their `mapLayoutIdentity` (`SeriesMapsExport.countedOn`). In a scope, the sentence counts the scope's documents as well.
    - **The CSV** names the same day in its corpus line (602).
    - **Since the owner's plates** (604 and 618 to 621): the coverage sentence opens the plate, and a scope's count is in a paragraph of its own. The chronology's takes the place of its opening (620).

597. **Copy-3: "This surface is experimental" leaves the plate and stays in the CSV** (the row's own choice, put to the owner in the blind comparison).
    - **Why:** a plate keeps what a reader needs to read the figure. That the map is experimental is the method's to say, and the CSV still says it in the sentence that names who found the regions.
    - **The blind comparison** asks the owner, after the plates, whether the semantic map's plate should say it.
    - **The owner's since answer 287** (604): question 1, "No".

598. **Copy-3: a figure's markers are said on its plate as well** (the row's own choice).
    - **What it does:** a scope of fewer than 100 documents is drawn with markers larger than the map's points, and the figure's CSV says so (L81). Its plate now says so too, among the reading sentences, on the map's figure and the cross-references' (`SemanticMapSpikeView` 1.11).
    - **Why:** a marker is read off the figure, so the sentence tells the reader how to read it. The proofs' scopes hold more than 100 documents, so no proof shows it.
    - **Since the redraft** (618): the markers' sentence joins the scope's paragraph, after the scope's own sentences.

599. **Copy-3: a slice's figure keeps its method block** (the row's own choice).
    - **Why:** the short plate's position sentence says the map has no axis, scale or origin, which is false of a slice, whose figure has two axes. A slice's plate keeps the method block until a row writes its short text.

600. **Copy-3: the method goes into every analytics figure's metadata, not only the pilot's** (the row's own choice; the brief asked which, and why).
    - **What it does:** `AnalyticsFigureMetadata` (`AnalyticsFigureExport.swift` 1.1) writes each figure's title, its method (the CSV's preamble without its `#` marks, `AnalyticsProvenance.methodText(for:)`) and "FRUS Explorer 1.1" into the PNG's Title, Description and Software and the PDF's Title, Subject and Creator. Every figure drawn through `AnalyticsFigureCanvas` gets it. The Word Cloud's image, which has a writer of its own and a caption rather than a plate, does not.
    - **Why every figure:** the exporter is shared, and the text is each figure's own CSV preamble, so every other figure's files gain their method and nothing on their plates changes. Holding it to the pilot would take a flag in the shared exporter, for no reader's gain.
    - **What holds it:** `SemanticMapOffscreenTests.figureFilesCarryTheMethod` writes a figure's PNG and PDF and reads the three fields back from each.

601. **Copy-3: the pointer says the method is in "the original file's metadata"** (the row's own choice).
    - **What it says:** *The full method is in the CSV export and the original file’s metadata.* (`analytics.export.figure.seeMethod`), in place of the CSV pointer, on a short plate only.
    - **Why "the original file":** a plate that is printed, or re-saved by a site that drops an image's metadata, never had the method in its own file, and "this file's metadata" would be false there.
    - **Since answer 287** (604): the owner's wording, *The full method is in the CSV export and the exported image’s metadata.*, on all nine plates.

602. **Copy-3: the three CSVs group the counts in their corpus, coverage and frame lines, date their claim to the whole series, and count a scope once** (the row's own choice, on rules 18 and 19 and decision 566).
    - **New keys, each grouped:** `semanticMap.export.caveat.corpus.counted %@ %@`, which names the day, where `corpus.whole %lld` printed "314616"; `semanticMap.export.caveat.scoped.v2 %@`; `semanticMap.export.caveat.unclustered.v2 %@ %@ %@`, "226,557" and "88,059"; `semanticMap.export.caveat.frame.span.v2 %@ %@`; and `seriesMaps.export.corpus.counted %@ %@`, which names the map's day.
    - **A scope counted once:** where the scope's own sentence follows and counts its documents (a set of the reader's own, or a president's term), the scope line drops its count: `semanticMap.export.caveat.scoped.described`, which the series maps print too.
    - **The count scan's baseline** loses three entries (`corpus.whole`, `frame.span` and `unclustered`), and its ceiling goes from 255 to 252.
    - **Left as written:** the method line's label figures (*41670 read of 226557 clustered*) are the map artifact's own text, from its index, not a string of the app's.

603. **Copy-3: the cross-references' sentences** (the row's own choice).
    - **Position:** *The drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock, and linked documents tend to sit together.* The clock is the owner's wording from the EditableContent pass, as the CSV's sentence on position has it. "Tend to", because the layout draws linked documents together without setting every pair side by side.
    - **Labels:** from the first rank, *Labels name the 10 documents most cited across the series.*; with a rank skipped, *Labels name the most cited documents that fit, ranked 1, 2, and 5 by citations across the series.*; under a scope, "the scope's". Eight forms, by the count and the scope (`plateLabelsSentence(ranks:isScoped:locale:)`).
    - **Spelling:** *blue-gray*, the American spelling (D2), on the plate and in the CSV's sentence on the lines, which said *blue-grey*: the copy strategy's census counted it as the app's one British *grey*.
    - **Since answer 287** (604): the owner's sentences replace these. Position: *Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together.* Labels: *Text labels identify the 10 documents most cited across the series.*, in eight forms (621). The lines: *Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).* *Blue-gray* stays.

### The owner's answers of 2026-12-07, after the blind comparison

*The owner's answers on Copy-3's plates, recorded by Copy-3 at its redraft. The orchestrator put each question and kept each answer with its time by the transcript: the blind comparison's picks (answer 287), the credit (288), the review's eleven amendments to the voice guide, put one at a time on the owner's answer 289 ("One at a time", at 18:50:26 UTC), and a president's last day (301). Drafted from 604.*

604. **The owner's map plates: Copy-3's short plate, as the owner revised it, and over a scope one more sentence** (answer 287, at 18:34:00 UTC on 2026-12-07, written into the owner's copy of the blind comparison: nine pairs, old and new in an order drawn from the seed 20261207).
    - **In the owner's words:** "i added my answers in this file. I made revisions to some of the captions that emerged from the voice rules in the hope they could inform additional improvements for those rules. i didn't answer 8 or 9 because i thought you would be able to extrapolate from my other responses."
    - **Pairs 1, 2 and 5,** the semantic map's, the chronology's and the cross-references' plates over the whole series, which the owner revised in the file. Pair 1: "A is better than B, but review how I revised A and recommend changes to the voice rules that might bring A closer to my version from the beginning." Pair 2 the same, and pair 5 the same of B, Copy-3's there.
    - **Pairs 3, 4, 6 and 7,** the chronology's and the cross-references' plates over a working corpus and over Kennedy's term: "Neither is acceptable." Each, the owner wrote, should take the whole series' plate "as a baseline" and add a sentence "along the lines of" one the owner gave, such as, for pair 4, "This figure only colors and labels the 10,374 documents whose dates fell in the Kennedy administration (January 20, 1961-November 22, 1963)."
    - **Pairs 8 and 9,** the semantic map's over the two scopes: unmarked, for the orchestrator to extrapolate. **Question 1,** whether the semantic map's plate says "This surface is experimental.": "No". **Question 2,** whether anything is missing: "No".
    - **What lands:** in every pair the owner preferred Copy-3's short plate to today's. The three revised plates are the plates over the whole series, with a typo fixed ("a clustering algorithm the measured" → "measured") and a comma added ("on October 15, 2026, and draws"), and the owner's pointer, "the exported image’s metadata", is on all nine. Over a scope, the plate is the whole series' plate with a paragraph of its own (618 to 621). Decision 597 is the owner's.
    - **The review** of the owner's edits recommended ten amendments to the voice guide and a note on its examples. The owner took each (606 to 616).

605. **The plates' credit: a short source line** (answer 288, "Short source line", at 18:48:49 UTC on 2026-12-07; asked at 18:45:40 UTC, with the line as the orchestrator's recommendation).
    - **What it does:** each of the three maps' plates, over every scope, prints *Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).* in the credit's place, after its paragraphs and before the pointer to the method. `ProvenanceStatement.plateSourceLine(for:)` (1.4), with the key `provenance.plate.source`, renames 594's `plateCredit(for:)` and `provenance.plate.computed`, both new in this row.
    - **Why** (the reasons put with the question): the plates' paragraphs already say FRUS Explorer did the counting, so "Computed by FRUS Explorer" said it twice; without a source line, the chronology's and the cross-references' plates never named FRUS or the Office of the Historian; and a copied or uploaded image often loses its metadata.
    - **Unchanged:** the line stands only for the set the maps carry, the volumes with FRUS Explorer's own computation. Any other set prints its sources' sentences and the publisher's credit, as before (`ProvenanceStatementTests.shortPlateKeepsTheSources`, which now reads the line whole). The facts line still names FRUS Explorer and its version.

606. **D1: a plate opens with what the figure covers** (answer 290, "Adopt it", at 18:51:41 UTC on 2026-12-07). *The body opens with what the figure covers: the documents counted, with the day for a claim to the whole series, and the ones the figure draws. Then it says how to read the figure.* It is in the voice guide's D1, and its evidence in the copy strategy's Appendix A, *What your plates amended*, as for 607 to 616.

607. **D1: the body is one or two short paragraphs** (answer 291, "Adopt it", at 18:52:19 UTC). *The body is one or two short paragraphs. The first says what the figure covers and how to read it. When the figure needs a second, it says how its colors or layout were made, and who made them.*

608. **D1: the budget counts the paragraphs only** (answer 292, "Adopt it", at 18:53:19 UTC). *Count the paragraphs only, not the title, the facts line, the source line or the pointer. A plate keeps to about 100 words, or 125 with a scope's sentence. Under D3 the check reports a plate over that, but doesn't fail it.* It replaces D1's "two or three sentences", and its 100 words counted without the title and the credit. "States no fact twice" stays. No test holds a plate to a budget: the report is Copy-4's (D3), and `proof_metrics.py` still counts by the first measure (625).

609. **D1: over a scope, the series' plate plus one sentence** (answer 293, "Adopt it", at 18:53:52 UTC). *Over a scope, the plate is the whole series' plate with one more sentence, in a paragraph of its own after the series' paragraphs. It says what the scope colors and labels, with the scope's name or dates and its count.* Its example is the cross-references' sentence over the proofs' working corpus. The place, a paragraph of its own, was the orchestrator's suggestion.

610. **D1: the owner's three plates are its models** (answer 294, "Adopt it", at 18:54:27 UTC), in their final form: the typo and the comma fixed, "the exported image’s metadata", and 605's source line. With 606 to 616 the guide is 16,506 characters of the 40,000 it may hold (`guideStaysUnderItsBudget`).

611. **Rule 2: make the doer the subject** (answer 295, "Adopt it", at 18:55:08 UTC). *Say who did it, and make the doer the subject: the editors, the app, or an AI model.* Its example is the owner's plate sentence, "An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions.", for Copy-3's "The regions are detected by an AI model and a clustering algorithm, not by an editor". The older EC pair stays as the step before.

612. **Rule 7: say what places each mark before any comparison** (answer 296, "Adopt it", at 18:55:50 UTC). *Explain a method by what the reader sees, not by an algorithm's name. For a figure, say in plain words what decides where each mark sits, how big it is and what color it takes. An everyday comparison can follow as a cue, but it doesn't replace that statement.* Its example is the owner's pair-5 sentence, "Documents are drawn by date, running clockwise from 1860 just after twelve o'clock, and by citation density, so that linked documents pull each other together." The clock pair stays as the step before, and the embedding-model sentence as it is.

613. **Rule 17: in an export, the app's own names are technical terms** (answer 297, "Adopt it", at 18:56:41 UTC). *In an export, the app's own names (region, lens, scope, working corpus) and a chart's mechanics (a square-root scale, stacked colors) are technical terms too. Whoever reads an exported figure hasn't seen the screen. Say what the thing is, then the name the figure shows: "similarity clusters, represented on the map as colored regions". A scale's name goes to the method: "a scaled count".*

614. **Rule 3: what a result is before what it isn't** (answer 298, "Adopt it", at 18:57:08 UTC). *Say what the app's result is before what it isn't, in a sentence of its own: "These clusters reflect a computational measurement, not any editor's judgment." A "not by an editor" added to the end of a longer sentence is easy to miss.*

615. **Rule 11: rule 15, not a target length, decides where a sentence ends** (answer 299, "Adopt it", at 18:57:52 UTC). *The average is what the owner's edits showed, not a target. Rule 15 decides where a sentence ends: split one that joins two or three claims with "and" or a semicolon, even when the pieces run near ten words.* The proposal's "your edits" reads "the owner's edits" in the guide, which speaks to the sessions that use it, as 616's own text does. Its example is Copy-3's chronology sentence of 30 words and three claims, which the owner made two, of 11 and 15.

616. **The guide's opening: an example's words are not copied** (answer 300, "Adopt it", at 18:58:23 UTC). *An example shows the direction of a change. Don't copy its words into a text it wasn't written for. When the owner makes a newer edit of the same kind, it becomes the example, as an amendment.* The lesson behind 611 and 612: two of Copy-3's sentences were rule 2's and rule 7's examples, word for word.

617. **A president's scope names the days counted, and why** (answer 301, typed at 19:02:35 UTC on 2026-12-07; asked at 18:58:58 UTC).
    - **In the owner's words:** "For 1.1, go with your recommendation (name the days counted and why). For later, we should identify the documents whose date is a transition day shared by two presidents and then read through them to determine if there are definitive ways to attribute them to one administration or the other, either through a rule or a bespoke manifest listing each document, its assigned administration, and the justification for assigning it to that administration."
    - **For 1.1:** a term's scope sentence reads *…dated in the Kennedy administration, from January 20, 1961, to November 21, 1963, the day before Johnson took office.*, and a sitting president's *…from* its first day. The days are L97's (#2157; `SemanticMapLens.scopeSummary`), which counts a handover day for the incoming president, so the plate agrees with the line under the map's controls (623). The owner's sentences in answer 287 had said November 22.
    - **After 1.1:** the owner's later work on the days two presidents share, in §4. No issue, and no session now.

### Copy-3's redraft, 2026-12-07

*Copy-3's own choices in redrafting the nine plates on the owner's answers 287, 288 and 301 (604, 605 and 617), each sentence held to what its figure draws. From 618.*

618. **Copy-3: a short plate is its paragraphs, a scope's own paragraph, the source line and the pointer** (the row's own choice, on 604 and 606 to 609).
    - **What it does:** `AnalyticsProvenance.Plate` (1.9) holds `paragraphs`, `scope` and `coloring`. `plateLines(for:)` prints the title; the facts line; each paragraph; a scope's sentences, joined as one paragraph; the source line (605); and the pointer. The whole series' paragraphs are the owner's (604), the same text in every scope but the chronology's opening (620), and a scope adds its paragraph after them.
    - **The markers** (598): under a scope of fewer than 100 documents, the sentence that says the scope is drawn as markers joins the scope's paragraph, after its own sentences.
    - **What it supersedes:** 593's "two or three reading sentences" and "coverage sentence", and their order.

619. **Copy-3: the map's scope paragraph says what it colors, and which regions it names** (the row's own choice, on 604's pairs 8 and 9, read on the render path).
    - **What it says:** *This figure only colors the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963.” It names only the regions they fall in.* (`semanticMap.plate.scope %@`, `semanticMap.plate.scope.regions`). With no document in the scope: *None of the documents is in the working corpus “…,” so this figure colors none.* (`.scope.none %@`).
    - **Why "only colors":** the map draws every other document gray (its luminance × 0.55, at alpha 0.16), so the figure shows the whole series and colors the scope.
    - **Why "names only the regions they fall in", and when:** under a scope the map names only the regions that hold at least five of its documents (`SemanticMapLabelLayout.minimumLabelledInScope`), so the sentence is printed only for a scope of five or more, the least a named region holds.
    - **The lens:** under the regions' lens, the second paragraph says the clusters are *represented on the map as colored regions*; under any other the regions are named but not colored, and it says *named regions* (`semanticMap.plate.regions.named %@`).

620. **Copy-3: the chronology's scope sentence takes the place of its opening** (the row's own choice, on 604's pairs 3 and 7, read on the render path).
    - **Why:** over a scope the chronology draws the scope alone. Its columns count only the scope's documents, and its busiest day sets the scale (`SeriesChronology(dates:colours:scope:)`). The whole series' opening would describe a figure that is not drawn, so the scope's sentence replaces it, and the rest of the owner's paragraph follows.
    - **What it says:** *Of the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963,” the figure draws the 784 dated to a single day from 1860 on.* (`seriesMaps.chronology.plate.scope %@ %@ %@`). Over a term, whose days bound it, "from 1860 on" is dropped: *…the day before Johnson took office, the figure draws the 9,428 dated to a single day.* (`.scope.term %@ %@`). With no document in the scope, *No document FRUS Explorer counted in the series on October 15, 2026, is …, so the figure draws none.* (`.scope.none %@ %@`); with none dated to a single day, `.scope.noneDrawn %@ %@`; and "one" for one (`.scope.oneDrawn`).
    - **Why "draws",** where the owner's pairs 3 and 7 said "colors and labels": the chronology colors every column it draws and labels no document.

621. **Copy-3: the cross-references' scope paragraph takes the labels sentence** (the row's own choice, on 604's pairs 4 and 6, read on the render path).
    - **What it says:** *This figure only colors and labels the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963.” Text labels identify the most cited of them that fit, ranked 1, 2, and 5 by citations across the series.* (`seriesMaps.graph.plate.scope %@`, then the labels sentence's scoped form). With none: *None of the documents is …, so this figure colors and labels none.* (`.scope.none %@`).
    - **Why the labels sentence moves:** under a scope the graph labels the scope's most cited documents, so the whole series' *Text labels identify the 10 documents most cited across the series.* would be false. It leaves the second paragraph and follows the scope's sentence, in eight forms by the count, a skipped rank and the scope (`seriesMaps.graph.plate.labels…`).
    - **The count:** all of the scope's documents, whatever their dates (963, not pair 6's 784, which is the chronology's), since the graph colors each one. Every line is drawn, and a line that leaves or enters the scope more faintly.

622. **Copy-3: a scope's phrase, and the period inside its quotation marks** (the row's own choice, on D2 and rules 19 and 20).
    - **The phrases** (`SemanticMapPlateScope`, in `SemanticMapExport.swift`): *in the working corpus “…”*, *in the collection “…”*, *tagged “…”*, *found by the saved search “…”*, a term's (623), and a set of volumes: *in “…”* for one, *in the 27 volumes of “…”* for several, the count alone for volumes with no name, and *in its volumes* when neither is known (`semanticMap.plate.scope.workingCorpus %@` to `.scope.volumes.unknown`). Each follows its count, through `CountCopy`.
    - **The punctuation:** a period or a comma after a closing quotation mark moves inside it (*…1961–1963.”*), as American usage sets it (`insideQuotes`).

623. **Copy-3: a president's term names the successor by surname** (the row's own choice, on 617).
    - **What it does:** the successor is the administration whose first day is the day this one's count ends (`SemanticMapPlateScope.successor(of:in:)`, over the administration profiles), and is named by surname, without "Jr.", "Sr.", "II", "III" or "IV" (`surname(_:)`), as the owner's "the Kennedy administration" names Kennedy. The same sentence gives the term's days, which tell the two Johnsons, Roosevelts, Harrisons and Bushes apart.
    - **Its forms:** a past term, *…from January 20, 1961, to November 21, 1963, the day before Johnson took office* (`semanticMap.plate.scope.term %@ %@ %@ %@`); a sitting president's, from its first day (`.term.sitting %@ %@`); and a past term whose successor the profiles do not hold, its days alone (`.term.days %@ %@ %@`).

624. **Copy-3: the colors' sentences follow the lens** (the row's own choice, on 604's pair 2 and 613).
    - **The chronology:** the owner's *The colors come from similarity clusters measured by an AI model.* is the regions' lens. Under the others the sentence says what the lens colors: *The colors show each document’s era.*, *…whether each document’s volume is downloaded on this device.* and *…each document’s archival category.* (`SemanticMapLens.plateColorSentence`, 1.2, `semanticMap.lens.<lens>.plateSentence`). The facts line names the lens as before (595).
    - **The map:** its regions sentence (619).

625. **Copy-3: what the redraft measured, and what it leaves to Copy-4** (the row's own choice; the brief asked Copy-3 to say so before changing a test of the 100-word cap, and none exists).
    - **The plates,** counted as 608 counts them, the paragraphs alone, by `proof_metrics.py`, which leaves numbers out: the map 88, 111 and 117 words over the whole series, the working corpus and Kennedy's term; the chronology 68, 69 and 73; the cross-references 78, 102 and 102. Each is within 608's 100, or 125 with a scope's sentence. No plate holds an internal name or an ungrouped count.
    - **Long sentences:** the chronology's opening over Kennedy's term runs 33 words, each number counted as one, or 27 by the script. The script reports one sentence over 30, on the cross-references' working-corpus plate. It is two sentences, of 15 and 19 words, which the script reads as one because it does not end a sentence at a period inside a closing quotation mark (622).
    - **For Copy-4** (§1): the readability report it builds counts by 608 and ends a sentence at `.”`. Until then `proof_metrics.py` counts by D1's first measure, everything but the title and the credit.

### The owner's answers of 2026-12-07, on Copy-3's choices and the copy rows

*The owner's answers recorded by L113, at its head (the orchestrator's records owed after Copy-3, §2 to §2b). The owner went through Copy-3's own choices from 20:57:06 UTC (answer 302, "Go through them"). Ten were already settled by earlier answers and were not put again: 593, 594, 595, 596, 597, 601, 603, 618, 623 and 625. The other nine were put one at a time, each read on `v2` at `030d40d8` before it was put (626 to 634). Then D4, the coverage scan and D5 were put one at a time (answer 312, "Put them now", at 21:27:30 UTC; 635 to 637), and then L113's start (638). Drafted from 626.*

626. **Copy-3's 620 is kept: over a scope, the chronology's scope sentence takes the place of its opening** (answer 303, "Keep it", at 21:00:05 UTC on 2026-12-07).

627. **Copy-3's 621 is reworded: the cross-references' labels sentence over a scope** (answer 304, "Reword it", at 21:09:04 UTC, after the owner asked what "ranked 1, 2, and 5 by citations across the series" meant).
    - **What changes:** the sentence keeps its place in the scope's paragraph, and says that the ranks are among the scope's documents and that the citations are counted across the whole series. The CSV's forms for a skipped rank change with it.
    - **Carried by** Copy-4 (§1).

628. **Copy-3's 619 is kept: the map's scope paragraph says what it colors, and which regions it names** (answer 305, "Keep it", at 21:12:29 UTC).

629. **Copy-3's 624 is corrected: the chronology's color sentences under the era and archival lenses** (answer 306, "Correct them", at 21:15:36 UTC).
    - **What changes:** each says that a document takes its volume's color, which is what those two lenses color by.
    - **Carried by** Copy-4 (§1).

630. **Copy-3's 622 is fixed: a scope's name that ends in punctuation** (answer 307, "Fix it", at 21:18:02 UTC).
    - **What changes:** no mark is added after a name that ends in "?" or "!", and no second period after one that ends in ".", with tests.
    - **Carried by** Copy-4 (§1).

631. **Copy-3's 598 is shortened: a figure's markers are said in a short plate sentence of its own** (answer 308, "Shorten it", at 21:20:06 UTC).
    - **What changes:** the plate says in a short sentence of its own that a small scope is drawn as markers; the CSV keeps its caveat; and a proof of a small scope is added.
    - **The size:** 598 and 618 say "fewer than 100" documents, and the code draws markers for a scope of 100 or fewer. This record states the code's rule, 100 or fewer.
    - **Carried by** Copy-4 (§1).

632. **Copy-3's 599 is kept: a slice's figure keeps its method block, and Copy-5 writes its short plate** (answer 309, "Keep, name Copy-5", at 21:21:51 UTC). **Carried by** Copy-5 (§1).

633. **Copy-3's 600 is kept: the method goes into every analytics figure's file, and Copy-5 adds the Word Cloud's** (answer 310, "Keep, add Word Cloud", at 21:23:53 UTC). The Word Cloud's image takes the same fields. **Carried by** Copy-5 (§1).

634. **Copy-3's 602 is kept: the three maps' CSVs** (answer 311, "Keep it", at 21:25:41 UTC). The method line's "(41670 read of 226557 clustered)" stays as the generator wrote it.

635. **D4: EditableContent is kept by hand for 1.1** (answer 313, "By hand for 1.1", at 21:32:22 UTC).
    - **For 1.1:** the proofs stand beside it as the owner's review surface.
    - **After 1.1,** once Copy-6m's screen proofs exist, the choice is put again between generating EditableContent from the code (Copy-7) and letting the proofs replace it.

636. **The coverage scan fails on new gaps** (answer 314, "Fail on new gaps", at 21:34:49 UTC).
    - **What it does:** answer 285's coverage item becomes a failing scan, with today's gaps as a baseline that can only shrink. A new prose string needs a block in EditableContent (its key and text, with no `lines:` range asked) or a place in a proof.
    - **Measured** on `v2` at `030d40d8`, counting a string of six words or more as prose: 705 of 2,270 prose strings have neither.
    - **It settles** what 592 left to be put again with D4. **Carried by** Copy-4 (§1).

637. **D5: a copy pass once per wave** (answer 315, "Once per wave", at 21:36:44 UTC).
    - **How it runs:** a copy-editing session drafts to the voice guide, and the owner chooses among two or three wordings, each with its word count. The owner's rulings become examples in `.claude/rules/copy.md`.
    - **The row:** *1.1's copy pass*, added to §1, after Copy-5 and Copy-6m land and before R11's freeze, over the proofs changed since `744e8ac7`, the most read first.
    - **Copy-5's start:** with 635 and 637 taken, Copy-5 waits on nothing more from the owner. Answer 286 started Copy-3 and put Copy-4 and Copy-6m after the usage reset, and answer 316 ("Yes, after the reset", at 21:40:04 UTC) puts Copy-5 with them.

638. **L113 starts at once, before the copy rows** (answer 318, "start L113. it doesn't need to hold.", at 21:49:01 UTC on 2026-12-07).
    - **What it does:** asked whether to start L113 on hold for a go at the usage reset, the owner started it at once. It develops before the reset, alone, and then beside Copy-4, Copy-5 and Copy-6m.
    - **Its files** meet Copy-6m's, the Collections inspector and the reader, so whichever lands second merges the other's head.
    - **Ahead of 506's order:** L113 landing before the copy rows is ahead of decision 506's order, which puts the copy rows before L112 and L113.

### L113's, 2026-12-07

*L113's own choices, on #2090 and #2107, where the brief left the offer's design to the row. The owner kept all seven on 2026-12-07, put one at a time (answer 319, "Go through them", at 22:31:13 UTC; answers 320 to 326, each "Keep it"). From 639.*

639. **L113: a document's resolution names the passages it leaves out, as values** (#2090; the row's own choice, on the brief's "carry each passage's status as a value"; kept by the owner: answer 320, "Keep it", at 22:33:22 UTC).
    - **What it does:** `CollectionSelectedPassages.Resolution` (1.1) carries `leftOut`, the offered passages the export leaves out, in the document's order, and `leavesOut(_:)`. `notFound` is their count. Nothing new is stored, and no `@Model` changes.
    - **What it shows:** at *Selected passages*, the document's settings mark each passage left out *Left out* (`collection.passages.mark.leftOut`), under its words, in its highlight's row or among a collection file's passages. The sentence under the list keeps the count and the reason, so the mark says only which (rule 18).
    - **Its look:** a caption with a warning sign, in orange, as the Review Changes sheet marks a highlight that is no longer where it was.

640. **L113: one rule for a printed page's address on history.state.gov** (#2107; on the brief's "keep one URL rule in the kit"; kept by the owner: answer 321, "Keep it", at 22:34:20 UTC).
    - **What it does:** `FRUSCanonicalURL.pageURL(volumeId:page:)` (1.4) writes `https://history.state.gov/historicaldocuments/{volume}/pg_{page}`, and refuses a volume or a page that isn't a safe path component. L68's *Documents Cited, Not Included* (`CollectionCrossReferences`, 1.4) reads it, with the same addresses as before, and so does the reader's offer.

641. **L113: a page link into a catalogue volume not on the device offers the printed page** (#2107; the row's own choice, kept by the owner: answer 322, "Keep it", at 22:35:27 UTC).
    - **What it shows:** Browse's notice that the volume isn't downloaded, which names the page followed, has a button under it, *Open Page 315 on history.state.gov* (`browser.volume.followedPage.printed %@`).
    - **Who meets it:** a link reaches the notice wherever the shipped map of cited pages has no entry for its page. That is 134,350 of the corpus's 173,924 links from one catalogue volume to a numbered page of another: 117,692 in a volume's index, 110,333 of them leading to another part of a volume printed in parts, such as 1952–54 vol. XIII, and 16,658 in documents.
    - **Why without a check:** the device holds no copy to read, and the corpus shows the page is printed. Of the 173,924 links from one catalogue volume to a numbered page of another, 173,906 name a page that volume prints (the corpus at `e971439bc`).
    - **The site,** by HEAD request at 21:56:06 UTC on 2026-12-07, answered 200 for `frus1961-63v06/pg_315`, `frus1955-57v17/pg_313` and `frus1861/pg_5`, and 404 for `frus1961-63v06/pg_9999`; and at 22:22:47 UTC, 200 for `frus1952-54v13p1/pg_76` and `frus1961-63v03/pg_264`.

642. **L113: a page the device can't open is offered on the site only where its copy prints the page** (the row's own choice, kept by the owner: answer 323, "Keep it", at 22:37:37 UTC).
    - **What it does:** for a volume on the device where nothing opens the page, the button shows only when the volume's file holds the page's break (`PageLink.volume(atFile:printsPage:)`), read off the main actor.
    - **Why:** L72 counted 33 of its 177 such links naming a page the volume doesn't print, which the site answers 404. A blank page between a volume's parts is printed, and the site shows it.

643. **L113: no offer for a volume outside the catalogue, or a side-loaded one** (the row's own choice, kept by the owner: answer 324, "Keep it", at 22:38:32 UTC).
    - **Outside the catalogue,** a page link opens the volume's own page on history.state.gov, as before. The corpus holds 9 page links into such volumes, and the site has none of their pages: 6 into `frus1900-18Index`, at pages 202 and 420, which it doesn't print, 2 into `frus1873p2v2` and 1 into `frus1888`, which the site doesn't hold (404 for each, and 200 for `frus1900-18Index` itself).
    - **A side-loaded volume's** pages need not be the site's, so it gets no button.

644. **L113: no offer for a page in Roman numerals into a volume not on the device** (the row's own choice, kept by the owner: answer 325, "Keep it", at 22:39:37 UTC, over "Keep, note for later", so nothing goes to §4).
    - **Why:** the link carries no Roman page there, as Browse's notice names none. The corpus holds 64 such links, each to a page the volume prints, so an offer for them is a later change, not a fix.

645. **L113: the page opens in the app's built-in browser** (on decision 136's host rule, read as the brief asks; kept by the owner: answer 326, "Keep it", at 22:40:46 UTC).
    - **Where:** a sheet with the in-app browser (`InAppBrowserView`), as About's links and the Research tab's Quick Start open, on iPhone, iPad and Mac.
    - **Why:** decision 136 keeps the sheet on the site of the page it opened, so the page's own links, *Show Documents on this Page* among them, stay on history.state.gov, and a link to any other site goes to the system's browser. The reader stays where it was behind the sheet.

### The owner's answers of 2026-12-08

646. **L112 starts ahead of the reset, and stops at a step boundary when the week reaches 99%** (answer 328, "start L112. Set the step boundary at 99%.", at 00:37:55 UTC on 2026-12-08, unprompted). L113's go had said 97%.
    - **Its files** meet Copy-5's, the collection exports and their pins (`CollectionRenderingPinTests`), so whichever lands second merges the other's head and re-takes the pins.
    - **Ahead of 506's order:** L112 landing before the copy rows is ahead of decision 506's order, which puts the copy rows before L112 and L113.

### L112's, 2026-12-08

*L112's own choices, on #2109, #2108 and L107's three findings, where the brief left the design to the row. The owner kept all seven on 2026-12-08, put one at a time (answer 329, "Go through them", at 02:58:49 UTC; answers 330 to 336, each "Keep it"). From 647.*

647. **L112: a section's and a block's contents rows lead to their headings, by the page's own count** (#2109; the row's own choice, on the brief's "what a contents row's link names"; kept by the owner: answer 330, "Keep it", at 03:00:36 UTC).
    - **What it does:** on the web page and the collection's preview, each section's heading carries `id="section-N"` and each block's title `id="block-N"`, numbered in the page's order, and the contents list counts its rows alike (`CollectionItemHTMLRenderer` 1.28). Every heading and block has exactly one row, in order (`CollectionContentsRow.rows(for:style:)`), so the two counts pair. A one-item fragment carries no id. In the PDF, each heading and block title is a destination of the same name, `section-N` and `block-N` (`PDFCollectionExporter` 1.35). Word's rows already led to their bookmarks.
    - **Why the heading:** the issue asks for the row to lead to its heading, and a document's row leads to its section, whose first line is its heading.

648. **L112: a section's and a block's rows keep their look on the web page** (the row's own choice, kept by the owner: answer 331, "Keep it", at 03:01:32 UTC).
    - **What it does:** `nav .toc-section > a { color: inherit; }`, so the rows stay the black labels they were, and only a document's row is blue. A pointer over any row underlines it.
    - **Why:** the PDF and Word draw those rows as before, linked; and the preview's contents list, which two captures show, looks as it did.

649. **L112: the PDF's outline is its contents list** (#2108; the row's own choice, on the brief's "where the outline's entries come from"; kept by the owner: answer 332, "Keep it", at 03:02:18 UTC).
    - **What it does:** `CGPDFContextSetOutline` with the contents rows: a section under a shallower one, a document and a block under the section before them, the rows before the first section at the top. Each entry's title is its row's text, a document's with its number, and it leads to the page its contents row leads to (`outline(rows:pages:title:)`).
    - **Why:** a reader's sidebar then lists what the contents page lists, in its order.

650. **L112: the printed web page turns after a document's section, and its notes may break across pages** (L107's (a), answer 222; the row's own choice, on L107's likely fix; kept by the owner: answer 333, "Keep it", at 03:03:31 UTC, over "Keep, note for later", so nothing goes to §3).
    - **What it does:** with no break chosen, the page breaks before whatever follows a document's section (`section[id^="doc-"] + *`), not after its text. The list of notes may break across pages (`section.footnotes-section { break-inside: auto; }`), where every other section is kept whole, and its heading is kept with its first note (`break-after: avoid`). Run on undoes the break; a new page keeps it.
    - **Measured** on L107's three documents of `frus1946v06` (d264, d370, d453), printed to PDF and read page by page: before, each document's notes began the page after its text, 3 of 3 in Chromium and WebKit; with the break moved alone, still 3 of 3 in Chromium and 1 of 3 in WebKit, since the list, kept whole, moved past what was left of the text's last page; with all three rules, 0 of 3 in each, Chromium in 13 pages as before and WebKit in 17 where it took 18.
    - **Where it falls short:** WebKit keeps no heading with what follows it. A scan of 34 positions of the notes, 30 pixels apart, left the heading alone at the foot of a page at 2 positions in WebKit and 1 in Chromium, and the heading's rule fixed Chromium's.

651. **L112: the line under *Each format's own* says the printed page turns after each document** (the row's own choice, since 650 makes the old line untrue; kept by the owner: answer 334, "Keep it", at 03:04:25 UTC).
    - **What it says:** "A PDF starts each document on a new page, a printed web page starts a new page after each document, and a Word file runs on." It said "after each document's text". The key, `collection.page.break.formatDefault.sentence`, is kept, and its block in `08-Reading-Research-Collections.md` changes with it. The manuals say so too.

652. **L112: an empty paragraph between any two tables printed together, in Word** (L107's (b), answer 223; the row's own choice, on L107's likely fix; kept by the owner: answer 335, "Keep it", at 03:05:00 UTC).
    - **What it does:** decision 516's empty paragraph, which stood only where a page of the volume turned between two tables, stands between any two tables with nothing between them, in the text and inside a paragraph (`DocxCollectionExporter` 1.36). `frus1955-57v06`'s d19, through the exporter: no two tables touch.

653. **L112: a table's leading label rows are Word header rows, carried on the render nodes alone** (L107's (c), answer 224; the row's own choice, kept by the owner: answer 336, "Keep it", at 03:05:46 UTC, over "Keep, note for later", so nothing goes to §3).
    - **What it does:** the parser keeps a `<row>`'s `@role` on `.tableRow`, and the converter marks each cell of a label row (`TableCell.inLabelRow`). Word writes a table's leading run of label rows as header rows, repeated on each page the table runs onto (`w:tblHeader`), kept whole (`w:cantSplit`) and kept with the row after them; a label row below an ordinary row is kept whole and with the next, and not repeated. d19: 8 label rows in 7 tables, 8 header rows; its table in a note has none, and none.
    - **What it leaves:** the reader's HTML, the flat text, `renderingVersion` and the printed text, byte for byte, by a test pinned at `bb91267d` (`labelRowsLeaveTheReaderAsItWas`). No index version: nothing the index stores or the reader draws reads the role.

### The owner's answer of 2026-12-08, recorded by Copy-4

654. **Copy-4 starts ahead of the reset, and stops at a step boundary when the week reaches 99%** (answer 337, "start copy-4 with a stop at 99%", at 03:07:19 UTC on 2026-12-08, unprompted).
    - **Ahead of the reset:** answer 286 put Copy-4 after the weekly usage reset, and answer 317 started it on hold for it. It develops alone, with the stop L112 had (answer 328, 646).
    - **Held:** Copy-5 and Copy-6m stay held until the reset, at 16:00 UTC on 2026-12-09.

### Copy-4's, 2026-12-08

*Copy-4's own choices, on the strategy's §3.4 and its brief's five items (627, 629, 630, 631 and 636), where the brief left the design to the row: how the scans report and keep their baselines, the report's measure, and the texts. Provisional until the owner keeps them. From 655.*

655. **Copy-4: the three scans sit with the copy scans, each against a baseline that can only shrink** (D3, answer 285, and 636; the row's own choice, on the brief's "how the scans report and how their baselines are kept").
    - **Where:** `CodingStandardsAuditTests+CopyScans.swift` (1.30), in a section of their own: `stringsNameNoInternals`, `numbersInProseAreGrouped` and `proseHasABlockOrAProof`, which read `FRUSExplorer/` and `FRUSCoreKit/` as the other copy scans do.
    - **The baselines** are lists in Swift beside the scans, each entry a file and a key (coverage's a key alone, since one block or proof covers a key wherever it is written), each list with a ceiling pinned to its length. A scan fails on a new entry, on an entry the tree no longer has, on one listed twice, and when a list or its exemptions pass their ceiling. So a fix deletes its entry and lowers the ceiling, and no list grows by an edit to the list alone.
    - **A failure says what to do:** each new entry with its file, line and key, and then the reader's words to write instead of an internal name, the way to pass a number (a `%@` fed `formatted()`, or `CountCopy` before a noun), or the block to add.
    - **Re-taking a list:** run the unit target with `TEST_RUNNER_COPY_SCAN_DUMP` naming a folder, and each scan writes there what it flags, one Swift line each, to paste; the coverage scan adds a line of its totals.
    - **What they can't see:** text a string does not hold itself, such as a value passed in (a digest, a count) or the method line the semantic map's artifact carries from its generator (634). The readability report lists those in the composed text, for reading by hand.

656. **Copy-4: what counts as an internal name** (D3; the row's own choice).
    - **What the scan reads:** text the reader is shown, a key's `defaultValue:` or a literal passed where a key is taken.
    - **What it flags:** a path (`~/`, `./`, `../` or `/` before a code name or a code file's extension), a file name with a code file's extension (`.swift`, `.json` and thirteen others), a `frus:` attribute, a hex digest, an issue number (`#2194`), and a `camelCase` or `snake_case` word. Product names written in `camelCase` (iCloud, iPhone, BibTeX and eight others) and web addresses pass.
    - **Three baselined:** the CSV dating lines of About the Series' administrations and of the chronology, which name `frus:doc-dateTime-min` (`series.export.dating.administration.v2`, `seriesMaps.chronology.export.dating %@`), and the Office of the Historian's people data, `HistoryAtState/people` (`provenance.partner.ohPeople`).

657. **Copy-4: the count scan, widened to every number written in a string's text** (D3; the row's own choice).
    - **What it flags:** a `%lld`, `%ld` or `%d` written in a shown string's text, which `String(format:)` fills ungrouped ("12067"). An integer interpolated into `String(localized:)` is formatted for the reader's locale, grouped, so it passes. What the count scan before a noun (`countsBeforeANoun`) flags is left to it.
    - **Not counts:** 29 entries are exempt, each with its kind: a year, a page, an HTTP status code, a format version, a percentage, an ordinal or a small setting, none of which a comma would help.
    - **78 baselined,** About the Series' *Unit: 269288 parsed source notes* among them (`series.export.caveat.provenanceNotes %lld`), which Copy-5's plates reach.

658. **Copy-4: what prose is, and what covers it** (636; the row's own choice, on the brief's "write your definition of prose length").
    - **Prose:** a key's `defaultValue:` of six words or more, a word being a run of letters with any apostrophe or hyphen inside it, once its format specifiers are taken out. The 31 triple-quoted `defaultValue`s are read like any other.
    - **Covered:** a key a SOURCE annotation names in an area file under `Docs/EditableContent/`, or a string a proof writes in backticks.
    - **625 baselined** at `cd21091f`: of 2,182 prose keys, 1,544 have a block, 13 more a place in a proof alone, and 625 neither. 636's 705 was the orchestrator's proxy at `030d40d8`, two rows earlier, which read single-line strings only.

659. **Copy-4: the readability report reads the budgets against 608's measure** (625; the row's own choice, on the brief's "say which measure the budgets are read against").
    - **The measure:** a plate's paragraphs only, not its title, facts line, source line or pointer; a word is a run of letters or a number; a sentence ends at a full stop, a question mark or an exclamation mark, also inside a closing quotation mark (`.”`); the budget is 100 words, or 125 where a paragraph holds a scope's sentence (a key under `.plate.scope`).
    - **Numbers count as words,** since a reader reads "314,616" as one. Copy-1's baseline and Copy-3's figures left them out, so the report runs a little higher than theirs.
    - **The report:** `proof_metrics.py` 1.1 writes it by default (`--first-measure` keeps the first measure's table), and `Planning/app-copy-strategy/Readability-2026-12-08.md` is its first run. It fails nothing (592).

660. **Copy-4: a reworded sentence keeps its key** (627, 629 and 630; the row's own choice).
    - **Why:** the app ships no localization, so every string is its `defaultValue`, and no translation can go stale under a kept key. Each block's text in `05-Analytics.md` changes with its string.
    - **The texts** are drafted from the voice guide, with the owner's readings as directions, not as text to copy.

661. **Copy-4: a figure's markers are said in two short sentences of its own, after the scope's** (631; the row's own choice, on "a short plate sentence of its own").
    - **What it says:** *Each of these documents on the figure is drawn as a ringed marker so that it can be seen. A marker’s size says nothing about its document.*, or, for one, *The document on the figure is drawn as a ringed marker so that it can be seen. The marker’s size says nothing about it.* (`semanticMap.plate.markers.many` and `.one`, `SemanticMapMarkers.plateSentence(markedDocumentCount:)`).
    - **Where:** on the map's figure and the cross-references', at the end of the scope's paragraph, for a scope of 100 documents or fewer. The figure's method, which the image's metadata holds, keeps the longer caveat (`figureCaveat`), which the plate no longer carries.

662. **Copy-4: the proofs' fourth situation, a small collection, with its chronology under the era lens** (631 and 629; the row's own choice, on the brief's "whether a chronology proof should show a lens other than the regions'").
    - **What it is:** a collection named "Reading list" that holds the first 24 documents of `frus1961-63v05` and frames the map: few enough to be drawn as markers, on both figures (`ExportProofSupport`, situation 4). The cross-references label its three most cited documents.
    - **The chronology** of that situation is colored by era, so a proof shows 629's sentence; the other three keep the regions' lens. The archival lens's sentence is held by `SeriesMapsRulesTests` alone.

### The owner's answers of 2026-12-09, recorded by L121

663. **#2199 gets a row of its own, L121, started at once** (answer 354, "Own row now", at 18:05:23 UTC on 2026-12-09, over folding it into Copy-5 and after 1.1).
    - **The row:** L121, *Collections: each region a name of its own where the volume's heading leads*, from `v2` at `831a9b96`, beside Copy-5 and Copy-6m. Whichever is ready first lands first.
    - **The issue:** where a collection's export opens on the volume's heading (J16), each document's section on the web page, its preview and in the tagged PDF is a region, named by the citation's number alone, "Document 1", which every volume repeats. So two documents of one number, or one document entered twice (decision A4), were two regions of one name. The web edition's browser test found it on the preview, as axe-core's `landmark-unique`, and #2199 was filed at the owner's request.

664. **A document's region is named by its short citation, always** (answer 355, "Short citation always", at 18:11:18 UTC on 2026-12-09, over "Only the repeats", the recommendation).
    - **The rule:** every region is named by its document's short citation without italics, the collection's L49 form, such as "FRUS, 1961–1963, vol. VI, doc. 1", and the entry's place is added where one document is entered twice (A4). Every region's name changes, and the kit's test of "Document 475" comes to the new text with its reason (decision 9). The wording follows the voice guide.
    - **The recommendation,** the issue's, kept "Document N" where no other region shared it and named a region by its short citation only where numbers repeat. The owner asked for more first, and was shown one collection under both rules, with each rule's costs.

### L121's, 2026-12-09

*L121's own choices, on #2199, where answer 355 left the name's details, its wording and the cases beyond A4 to the row. Provisional until the owner keeps them. From 665.*

665. **L121: a region is named by the words its contents row names the document by, without their italics or their closing period** (664; the row's own choice, on answer 355's "without italics" and on the orchestrator's note that the plan's own fallback is the full citation, then the title).
    - **What it does:** `CollectionDocumentPlan.regionName(of:)` (1.5) reads `shortForm(of:)`, which a contents row in *Citation* style now reads too: the document's short citation in the collection's style (L49), else its full citation where the caller made no short form, else its title. It takes off the italics' marks (`CitationPlainText`) and the one closing period (`CitationPunctuation`): "FRUS, 1946, vol. VI, doc. 475", or "FRUS, 1946, vol. 6, doc. 475" in a Chicago or Turabian collection.
    - **The fallbacks are the contents row's,** so a region is named by the words a reader sees for it in the contents. The assembly gives every document both citations, so only a host that makes its own documents meets them. A document with none of the three has no name, and its section is written without one.
    - **No closing period:** a name is a label, not a sentence, and where it repeats, its place follows it after a comma (666).

666. **L121: where a name would repeat, each region that shares it adds its place, in words: "…, entry 2 of 2"** (664; the row's own choice, on answer 355's "adding the entry's place").
    - **The text:** `collection.region.entry %@ %@ %@`, "%1$@, entry %2$@ of %3$@", its two counts through `formatted()` (rule 19), with a block in `08-Reading-Research-Collections.md`.
    - **The first entry too** takes its place, so a reader who hears "entry 1 of 2" knows another follows. A region whose name no other shares keeps the short citation alone.
    - **Why words:** a screen reader speaks the name, and a bare "(2)" after "doc. 1" could be heard as part of the number. "Entry" is the app's word for an item of a collection ("the entries under it stay").

667. **L121: any two regions named alike take their places, not only a document entered twice** (the row's own choice).
    - **Who meets it:** two documents of one volume that prints them without numbers, whose short citations are the volume's alone: the Potsdam volume's 217 (`frus1945Berlinv02`), "FRUS, The Conference of Berlin (The Potsdam Conference), 1945, vol. II". Each takes its place, so no two regions share a name, whatever the cause.
    - **What it changes for them:** such a document's region had no name before L121, since its citation names no number. It is now named by its volume's short form.

668. **L121: the export's plan names the regions apart, once, for the web page, the preview and the tagged PDF** (the row's own choice, on the go's "the fix goes in the kit, `CollectionExportPlan`").
    - **What it does:** `CollectionExportPlan.nameRegionsApart(_:)` (1.1) reads every document of the export, in its order, and adds the place where a name would repeat. Only the plan sets `regionName` (`public internal(set)`). The page's sections (`CollectionItemHTMLRenderer`) and the PDF's (`PDFCollectionExporter`, their `/T`) already took their names from the plan, so neither's code changed. A fragment of one item (`itemHTML(_:)`) names its region by the short citation alone.
    - **Word** writes no regions, before L121 or after.

### Rules that still bind

The 2026-11-25 plan's *Rules carried* (its §0, at its line 883) still bind, as amended here:
- **The queue** is the orchestrator's, under the mandate the owner sets with it (skill §1). The last mandate was "I merge on green": the orchestrator squash-merges once A and B pass, the pull request holds `v2`'s head, and its session recorded its Mac runs. It is the model, but it must be given again (`project_orchestrator_merges_on_green.md`).
- **One session per row**, started from this plan, with a brief (§1).
- **A row shows its defect first** (decision 183): a failing test, or the defect seen in 1.0 (1861) or 1.1 (1864), before it changes anything. A claim that does not hold is reported, and the row goes on without it.
- **A candidate is offered, not taken** (decision 183). A finding a row makes stays in §5 of the 2026-11-25 plan's form, here §3, until the owner's word.
- **No index-version bump and no new stored property on a `@Model` without the owner's word.** 1.1 carries index version 78, since L105 (#2180; the owner's answer 210, "Rule 2, with bump", at 19:17:35 UTC on 2026-12-05). Production holds every 1.1 field (decision 311). A new field would reopen `CLAUDE.md`'s CloudKit gate, with a deploy that is the owner's alone, and Production is append-only.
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
| **Copy-1b** | The four views' export builders in the kit | — (answers 232 and 233) | copy, early | yes |
| **R10c** | `frus1917-72PubDip`'s correction taken in | `HistoryAtState/frus#477` | corpus | bundled files, and the kit (decision 513) |
| **Copy-2a** | The voice trial, and the app text folded in | — (answers 259 and 266) | copy, early | the kit's tests |
| L104 | A full citation says which volume it is | #2076 | wrong data | yes |
| L105 | Source Explorer and the Archives Visit read their keys alike | #2070, #2071, #2073 | wrong data | yes |
| L106 | The word cloud and Chronology after a change | #2080, #2104; L102's chart finding | wrong data | yes |
| L107 | A collection's exports laid out as the reader sees them | #2105, #2015, #2077, #2078 | wrong data and broken | yes |
| **Copy-2** | The voice guide, `.claude/rules/copy.md` | — | copy | no |
| L108 | Zotero's 503 and `Backoff` | #2044, #2045 | broken | yes |
| L109 | The reader's rail under Read, and the Collections inspector | #2043, #2084; L84's *Done* finding | broken and accessibility | no |
| L114 | The cross-reference graph's archival nodes, and a store read that fails | #2081, #2083 | broken | yes |
| L115 | A Mac list's first scroll reaches its end | #2088 | broken | no |
| L117 | A Chronology bar answers for its own bucket, and the word cloud's disk cache knows the index's files | L106's findings (c) and (d) (answers 225 and 226), and L117's own two (answer 242) | wrong data and broken | yes (the kit's doc comments) |
| **Copy-3** | Pilot: the three series-map plates | — | copy (D1) | yes |
| L110 | Accessibility: VoiceOver's labels and Browse's counts | #2085, #2086; L103's two findings | accessibility | no |
| L116 | Settings says why iCloud can't sync | #2106 | wrong data | no |
| L118 | The exports say what they counted | Copy-1's findings 1 and 3 (answer 237) and 2 (answer 261); a day for every whole-series claim (answers 260, 261 and 263); L116's count of `06-Archives.md`'s blocks (answer 258) | wrong data | yes |
| L119 | The screens name each volume fully | §3's *Found by L104* (answer 238) | wrong data | yes |
| L120 | A Mac lazy list's first scroll reaches its end | §3's *Found by L115* (answer 240) | broken | no |
| **Copy-4** | The checks | — | copy (D3) | yes |
| **Copy-5** | Rollout to the other exports | — | copy (D4, D5) | yes |
| **Copy-6m** | Screens: the main paths | — | copy | maybe |
| L112 | A collection's exports: polish | #2109, #2108; L55's page order | polish | yes |
| L113 | Left-out passages marked, and a page link to the printed page | #2090, #2107 | polish and feature | yes |
| L121 | Collections: each region a name of its own where the volume's heading leads | #2199 | accessibility | yes |
| **1.1's copy pass** | The owner's wordings, over the proofs changed since `744e8ac7` | — (answer 315) | copy (D5) | maybe |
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
  - **Record (2026-12-05, `claude/wonderful-albattani-6c53f7`).** From `v2` at `42f7521c` (#2171, this plan), in the worktree `wonderful-albattani-6c53f7`; `v2` merged in at `6f075b0a` (R10c, #2172), a fast-forward. The landing base the orchestrator named, merged in that order: `v2` at `5a9e2081` (#2173, L107) as `92dd0fd4`, L106's head `af67654d` (#2174) as `7620d8cf`, and L104's tested head `eafcf6f6` as `a35c131e`, where 514 became 524. Commits: `ba19c9e5` (the change, with its proofs and baseline), `45a206eb` (the records); at the landing base, `b50fa6e6` (the word cloud proof's floor taken from L106's rule, decision 524) and `44e66bb2` (45 EditableContent ranges re-pointed); and these lines. Decision 524 is the row's own choice, provisional until the owner reviews it. No app text changes. Three kit builders take a locale, so the landing set owes `swift build --target FRUSCoreKit` and `swift test`, and the web edition a hand-over after the merge. No CloudKit field changes. Nothing was harvested, packed or pushed.
    - **The proofs.** Nine files in `Docs/EditableContent/Proofs/`, with a README: the semantic map, the series' chronology and cross-references, About the Series, Archival Analytics, Corpus, Cross-Reference and Person Analytics, and the Word Cloud. Together they hold 72 exports in two or three situations each. Each paragraph is followed by its number, its role on the plate and the keys of the strings it was built from, matched from the text (`ExportProofKeyMatcher`). `ExportProofTests` writes them under a fixed host (1.1, en_US, UTC, 5 December 2026 at 12:00 UTC): only the package's run writes, and it fails once, naming each proof it rewrote. Xcode's run compares and never writes.
    - **The locale** (shown first, decision 183). At `42f7521c`, `ExportLocaleTests` failed 3 tests with 7 issues under a German host. `SemanticMapExport.provenance`, `ArchivalAnalyticsExport.ranking` and `.flows` wrote their counts in the machine's locale. Each now takes `locale:`, the reader's own by default as #1973's builders do, so a proof is the same on any machine. Nothing a reader sees changes.
    - **The baseline:** `Planning/app-copy-strategy/Baseline-2026-12-05.md`, measured by `proof_metrics.py`. All 60 plates are over §3.3's 100 words: the shortest has 127 words, the longest 508 and the median 203. The lines every plate carries take 52 to 100 of the budget before it says anything of its own. The Word Cloud's captions are within 40. Eleven sentences run over 30 words, 6 strings print internal names and 11 print counts without commas. Six facts are stated twice.
    - **Findings for the rows that follow** (not fixed here; the baseline's last section has each with its key):
      - every Archival Analytics export drawn from the whole series says its counts "cover only the 3 volumes indexed on this device", because no archival builder passes a corpus statement (taken by L118, on answer 237: decision 557, and dated on answer 260: decisions 560 and 561);
      - About the Series' provenance charts say "all 523/27/327 cataloged volumes of the series" for a count of volumes with source notes (taken by L118, on answer 261: decisions 562 and 565);
      - the same fallback is false on a complete library ("only the 553 volumes indexed…") (taken by L118, on answer 237: decisions 555 and 556, and dated on answer 263: decision 564);
      - the Word Cloud's tuning names a filter of "fewer than 1 time";
      - "Whole corpus" in the facts line reads as the series;
      - Person Analytics' decade-share plate lacks the caveat its CSV carries;
      - the series' cross-reference labels sentence does not parse.
    - **Runs**, as development jobs on the heavy lock (the orchestrator's go: filtered runs while a landing flag is up):
      - shown first, at `42f7521c` under a German host: `ExportLocaleTests` failed 3 tests with 7 issues;
      - `swift test --filter "ExportProofTests|ExportLocaleTests"`: the run that writes failed once by design, with 9 issues, one for each proof it rewrote, and the next passed 13 of 13. The key lists it wrote are the Python model's, all 825 of them;
      - Xcode on the iPhone 17 under iOS 27.0: build-for-testing failed once, because `ExportProofAppStringsTests.figureSizeIsTheApps` read the app's main-actor `AnalyticsFigureExporter.defaultWidth` off the main actor, in code only Xcode compiles. With the test on the main actor, at `ba19c9e5` (22:43:52 to 22:47:50 UTC): build-for-testing, incremental, with the AppIntents note alone, and the three suites alone, 18 tests in 3 suites, all passed;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.
    - **The landing set,** on the orchestrator's flag *landing Copy-1* (raised at 22:50:15 UTC), first as one `Scripts/heavy.sh` call at `b50fa6e6` (tree `dae35948`), 22:55:55 to 23:20:34 UTC, the tree unchanged during it:
      - the kit's build without a warning; `swift test`, 40 runs, 5,816 tests in 698 suites, none failed and no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, and the Mac build, each with the two known residues alone; hygiene, 6 of 6;
      - the unit target there, the app removed first and the TEI mirror set: 9,199 tests in 1,165 suites, 9,180 passed, 17 skipped and 1 expected failure, and **1 failed**, `EditableContentKeyTests`' range gate (#1424), on 45 blocks. All 45 cite the row's three kit files, whose `locale:` and history lines had moved their keys down. The row's development runs had not run that suite;
      - **the ranges,** re-pointed in `44e66bb2`, each to start on its key's line with its length kept: 9 citing `ArchivalCounts.swift`, all down 10; 24 citing `ArchivalAnalyticsExport.swift`, down 2 to 10; and 12 citing `SemanticMapExport.swift`, all down 6. Read against the head, all 45 blocks citing those files start on their key's line, and a port of the gate read all 1,803 ranged blocks clean. The Amendment Log's Copy-1 bullet counts them;
      - **the re-check,** on the orchestrator's word in place of a second whole set, since `44e66bb2` changes only `06-Archives.md`, `08-Reading-Research-Collections.md` and the Amendment Log, which `EditableContentKeyTests` alone reads at run time: one `Scripts/heavy.sh` call at `44e66bb2` (tree `1d04519e`), 23:38:18 to 23:39:28 UTC, under the flag raised again at 23:22:17 UTC. `EditableContentKeyTests`, with test-without-building on the set's build, ran 21 tests in 1 suite, all passed: the 21 the set's unit run had run, 20 passed and 1 failed there. Hygiene passed 6 of 6.

      At the head `v2` at `12a07bcf` (#2175's squash, whose tree is `ecdec858`'s) was merged in as `743a9445`, which changes the plan and the session log alone. A squash keeps no history, so Git merged over #2174's and #2175's squashes and conflicted in the plan, the session log and the Amendment Log; each was taken from `v2` with this row's own lines put back, and outside Planning the tree is `44e66bb2`'s. After it only records changed: this bullet, L104's Merged line and the session log's.
  - **Merged** as #2176, `cbab5b34`, a squash onto `12a07bcf` (#2175, L104) at 00:29:22 UTC on 2026-12-06, from its head `a24adb92`, whose tree, `0f040f92`, it keeps; it closed no issue. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `b50fa6e6` (tree `dae35948`), and its one failure, `EditableContentKeyTests`' range gate (#1424) on 45 blocks, was fixed at `44e66bb2` (tree `1d04519e`) and re-checked 21 of 21, that suite alone on the set's build, after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L115, at its head.

- **Copy-1b: the four views' export builders in the kit** (decision 524; the owner's answers 232 and 233). Corpus, Cross-Reference and Person Analytics, and the Word Cloud, built their export statements in their views, and the Word Cloud its image's caption too. The package's run of Copy-1's proofs can call no view, so #2176 copied each view's wiring into the tests. The owner asked for the builders in the kit instead (answer 232), as a row in Copy-1's session after #2176 (answer 233).
  - **Done:** four builders in `FRUSCoreKit/Analytics/Export/`, public, as `SeriesAnalyticsExport` is: `CorpusAnalyticsExport`, `CrossReferenceAnalyticsExport`, `PersonAnalyticsExport` and `WordCloudAnalyticsExport`. Each view passes what its screen holds and keeps its old names as forwarders. The proofs call the builders as the views do.
  - **Changes no app text.** Every plate, CSV and caption stays byte for byte; only the four proofs' sentences on how they are built change.
  - **Owed:** `swift build --target FRUSCoreKit`, `swift test`, the unit target and the Mac build; EditableContent's ranges, with `EditableContentKeyTests` in the development runs; the web edition's hand-over after the merge, since the kit gains public API.
  - **Who:** Copy-1's session, on the orchestrator's go of 01:37 UTC on 2026-12-06.
  - **Record (2026-12-05, `claude/copy-1b-kit-builders`).** From `v2` at `cbab5b34` (#2176, Copy-1), in the worktree `wonderful-albattani-6c53f7`. Commits: `147d54cd`, the change with its proofs and ranges; `0b3ccf2f`, the row's brief and record, decision 524 and the session log's entry; `48dde816`, `7e4602bf` and `bbba4e89`, the landing base (below); `1dbdc7bc`, `v2` at the head; and these records. Decision 524 is rewritten from the owner's answers. No app text changes. The kit gains four public builders, so the landing set owes `swift build --target FRUSCoreKit` and `swift test`, and the web edition a hand-over after the merge. No `@Model`, CloudKit field or index version changes. Nothing was harvested or packed.
    - **The move.** 53 strings under 51 keys left the views for the kit, each with its key and value as they were: Cross-Reference Analytics' 6, Person Analytics' 4 and the Word Cloud's 43. Corpus Analytics' statement prints no string of its own; its rules moved. With the strings moved the rules that decide which sentence prints: whether a share of documents applies to the axis and whether the chart is drawn as one (`CorpusAnalyticsExport.normalizationApplies(to:)` and `isNormalized(axis:showsChart:unit:mode:)`), and whether a cloud was counted or compared as printed. The views keep their titles and axis labels, and the functions that turn a screen's state into a builder's arguments. Corpus Analytics' chart, table and statement read one property, the view's `isNormalized`, which the statement is passed rather than working it out again. The Word Cloud's builder states the floor its ranking carries (`ranking.minimumScopeCount`, which `KeynessCloud.minimumScopeCount(for:)` set, #2080).
    - **The proofs.** The first `swift test` rewrote four proofs, Corpus, Cross-Reference and Person Analytics and the Word Cloud, and failed once by design with 4 issues. Each changed in its one sentence on how it is built. Every plate, CSV, caption and key list came out as #2176 merged it. `ExportProofAppStrings.swift` keeps what still lives in the views: 51 of its 96 strings, 24 of its 43 digests, its 10 call sites, and 74 facts where it had 65, the nine new ones each view's call of its builder.
    - **The suites that read the views.** The move changed what eleven suites read or copied from the views, and each now reads the kit where the code went: `ExportProofTests`, `ExportProofAppStringsTests`, `CountCopyWiringTests`, `WordCloudRuleWiringTests`, `KeynessWiringAuditTests`, `QuotedPhraseSiteTests`, the copy scans' baseline, `AnalyticsExportSourcesTests` (each builder's sources, by file), `ArchivalCopyRulesTests` (whose guard follows Person Analytics' strings), `AnalyticsDisplayedModeTests` (the share rule's line and the view's eight gates) and `AnalyticsOccurrenceMeasureTests`, which calls the kit's share rule where it restated the view's, and holds each of its terms in a new test.
    - **EditableContent.** 35 blocks moved to the kit file that now holds their key, all in `05-Analytics.md`: Person Analytics' 3, Cross-Reference Analytics' 6 and the Word Cloud's 26. 58 more were re-pointed in the views, whose keys moved up: `AnalyticsView.swift` 8, `CrossReferenceAnalyticsView.swift` 10, `PersonAnalyticsView.swift` 8 and `WordCloudView.swift` 32. Each starts on its key's line with its length kept. A port of the range gate read all 1,803 ranged blocks clean, and the Amendment Log's bullet counts them.
    - **Runs**, as development jobs on the heavy lock, on `147d54cd`'s tree (`0b3ccf2f` after it changed only Planning):
      - the kit's build, incremental, with no warning, and `swift test`, 02:44:56 to 02:49:02 UTC on 2026-12-06: 40 runs, 5,817 tests in 698 suites, the 5,816 #2176 ran and the new test of the share rule. The run that writes failed once by design, with 4 issues, one for each proof it rewrote;
      - one `Scripts/heavy.sh` call, 03:41:37 to 03:50:08 UTC. `swift test --filter "ExportProofTests|ExportLocaleTests"` passed 13 of 13, the proofs as rewritten. Then Xcode on the iPhone 17 under iOS 27.0: build-for-testing, incremental, with the two known residues alone, and the 176 test types declared in the 42 files that read the four views, the moved names or keys, or the source tree: 1,159 tests in 159 suites, all passed, none skipped. Then the Mac build, incremental, with the same two residues alone;
      - a port of `EditableContentKeyTests`' range gate: 1,803 ranged blocks, none failed;
      - `Scripts/check_repo_hygiene.py`: 6 of 6.
    - **The landing set,** on the orchestrator's flag *landing Copy-1b* (raised at 03:55 UTC), as one `Scripts/heavy.sh` call at `bbba4e89` (tree `7752695d`). That commit is the base the orchestrator named: `v2` at `90ca5d11` (#2178, L109) merged in as `48dde816`, #2179's pushed head `908c1562` (L108) after it as `7e4602bf`, and L105's tested head `f8a40232` (tree `4d3250e8`) last as `bbba4e89`. Each merge conflicted in the amendment log and the session log alone, and each was resolved with both sides' lines, in the order `v2` takes the rows: L108's, then L105's, then this row's. On the merged tree every EditableContent range still held its key (1,807 ranged blocks, read by a port of the gate), and `ExportProofAppStrings`' builder digests and its 74 facts still held (read by a port of its checks). It ran from 04:00:37 to 04:24:57 UTC, with the tree unchanged:
      - the kit build, 9 s, with no warning line;
      - `swift test`, 247 s: 40 `Test run with` lines, 5,880 tests in 701 suites (L105's 5,879 and the share rule's new test), none failed, the new test once. No proof was rewritten: `git status --porcelain Docs/EditableContent/Proofs` printed nothing;
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 196 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (3);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 945 s: 9,253 tests in 1,170 suites (L105's 9,252 and the share rule's new test), 9,235 passed, 17 skipped, 1 expected failure (the six known issues, #1606), none failed, the new test once. #1360's colour-picker test needed no second run, and the simulator was shut down after;
      - the Mac build (Debug, unsigned), 43 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` at `65366768` (#2180's squash, whose tree is L105's head `4ca22a60`'s) was merged in as `1dbdc7bc`, which changes no file of the tested tree's outside `Planning/`. The normal merge conflicted in the amendment log, the plan and the session log, where L105's records had reached this branch twice, through its tested head and through its squash. The amendment log is this branch's, which holds L105's head's whole and this row's bullet after it; the plan and the session log take `v2`'s side in each region of L105's and L108's text, with this row's entry after them. After the landing set only records changed: this bullet, #2180's Merged line in L105's entry and the session log.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the PR (the kit gains four public builders), and the memory hub's record.
  - **Merged** as #2181, `b1c42875`, a squash onto `65366768` (#2180, L105) at 05:51:45 UTC on 2026-12-06, from its head `2d6dc081`, whose tree, `14c8dae7`, it keeps; it closed no issue. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `bbba4e89` (tree `7752695d`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L114, at its head.

- **R10c: `frus1917-72PubDip`'s correction taken in** (decision 507). `HistoryAtState/frus#477`, "Remove a non-document div wrapper … which was the source of erroneous date attributes", merged 2026-12-04 as `e971439bc`. It removes an *Online Video Supplement* `div`, which carried `frus:doc-dateTime-min`/`-max` of 1918, and corrects a `subtype` spelling (*acknowledgements*). By the diff, the `div` is front matter and not a document.
  - **The runbook:** `New-Volume-Release-Plan.md` §10, *Phase D for a CORRECTED volume*, and §13.
    - **D-c0 first, read-only:** does the volume's list of document ids change? If it does not, the shard's re-harvest is waived with the numbers, as vol. XVI's was.
    - Then the bundled files keyed to the volume's file are regenerated from the corpus at `e971439bc`. These include every artifact whose provenance names the volume's blob, and the index-derived files that read its dates and structure. The generators' rules file and `Generators-Runbook.md` say which. Each refreshed JSON owes `swift test` and the unit target.
    - The re-packed shard, if any, is pushed only at R11 (the owner's step).
  - **What readers see:** 1.0's and 1.1's corrections check already offers *Update* for the volume to a reader who downloaded it. The row says what the update changes on the reader's screen: the supplement's section, its dates in Chronology and Search.
  - **The queue pauses** while its heavy jobs run (decision 152's form). It runs early, since the correction is already in the corpus.
  - **Owed:** the owner's confirmation before any metered or keyed harvest; the generators' control runs (`env_generator_control_runs.md`).
  - **Record (2026-12-05, `claude/r10c-pubdip-correction-426b65`).** From `v2` at `d8fe7403` (L100, #2170), in the worktree `l17-app-review-checks-4f6817`; `v2` merged in at `42f7521c` (#2171, this plan), a fast-forward. Commits: `b29f3795` (shown first), `27f69b16` (the fix), and these records with the two regenerated files. Decision 513 is the owner's answer 208. One stop was met and answered: the correction needed a fix to the kit, made with no index version (decision 513), so the landing set owes `swift build --target FRUSCoreKit` and `swift test`, and the web edition a hand-over after the merge. No CloudKit field changes. Nothing was harvested, packed or pushed.
    - **The corpus.** `git fetch origin master` in `~/Development/frus` (answer 206): `origin/master` is `e971439bc`. The clone's HEAD and working tree stay at `216cdb764`, whose `volumes/` equal `6170e4b32`'s, the commit the bundled files name. PubDip's blob goes `ba148a871` → `1a730071e`, 530,615 → 527,904 bytes. The runs read a scratch corpus, an APFS clone of `volumes/` holding `e971439bc`'s PubDip, its hash checked.
    - **The diff.** The 44 document `div`s, the `teiHeader` and the whole `<body>` are byte-identical, and so are the 123 `pb`s, 422 `xml:id`s, 58 `ref` targets, 53 `date`s, 47 `source` elements and 182 notes. Whitespace aside, the correction is +8 −29 lines:
      - the seven *online-supplement* wrappers of appendices A.5–A.8 and A.10–A.12 are gone, each one's `<head>` now a `<p rend="sectiontitleital">` with the same text (*Online Video Supplement* twice, *Online Document Supplement* five times);
      - the Acknowledgements' `subtype` is respelt `acknowledgments` → `acknowledgements` (`3fc49d440`).
    - **D-c0: no change.** 44 documents with the same ids, and all 44 texts byte-equal to the store's `text/frus1917-72PubDip.jsonl.gz` rows (89 chunks, 218,105 characters). Nothing to harvest, pack or push, and nothing waived. D-c1 to D-c4 do not apply.
    - **A parse of PubDip alone,** through the kit's pipeline on `v2`'s code (`b29f3795`, release: VolumeAnnotationsIndexGenerator over a one-volume corpus, with `INDEX_DIR`), each pair of indexes read table by table:
      - The wrappers alone change no stored row. `document_cache`, `document_dates` and `document_revisions` (both hashes) are equal in 61 of 61 rows, and so are `division_start_pages` and the outline.
      - The spelling alone drops the Acknowledgements' row, 61 → 60. The other 58 rows' `document_order` moves by one. The outline keeps the section under `front-1`, as `acknowledgements`, with no documents.
      - With the fix (`27f69b16`), the corrected file's parse equals the old file's in all 61 rows. The outline differs in the kind's name alone.
    - **Shown first** (decision 183): `CorrectedVolumeReindexTests.acknowledgementsUnderTheSchemasSpelling` (the suite's 1.2) indexes the Acknowledgements under the old spelling, then as the corrected file prints them (its lines 1343–1366).
      - On `v2`'s code it failed with 4 issues: no front-matter row after the correction, no search hit, the section not a front-matter kind, and not a page (Browse's "No documents in this section.").
      - With the fix its suite passed, 4 tests of 4.
    - **The fix** (decision 513): `acknowledgements` beside `acknowledgments` in `promotableQuasiDocumentKinds` (`FRUSDocumentParser`, 2.19), and in `VolumeSection.frontMatterKinds` and `proseReadableKinds` (`VolumeStructure`, 2.4).
    - **One `Scripts/heavy.sh` call** under the flag *critical R10c* (19:23:24 to 19:42:02 UTC, 1,118 s). It ran the parse and the test on `v2`'s code, restored the fix, ran the test again, and ran the generators on the fixed code from the corrected corpus, each at the shipped file's stamp:
      - `manifest.json` (ManifestGenerator's offline overlay on the shipped file): PubDip's `sizeBytes`, 530,615 → 527,904, and nothing else. The library goes 3,339,186,418 → 3,339,183,707 bytes. Committed.
      - `resolved-edge-index.json` and `cited-page-map.json` (ResolvedEdgeIndexGenerator, `GENERATED_DATE=2026-11-06`, building a full index): the shipped files byte for byte. Not committed.
      - `volume-annotations-index.json` (VolumeAnnotationsIndexGenerator, `INDEX_DB` on that index, `CORPUS_COMMIT=e971439bc`, `GENERATED_DATE=2026-11-08`):
        - `corpusCommit` goes `6170e4b32` → `e971439bc`;
        - the section kinds go 44 → 45 with `acknowledgements` (`frus1917-72PubDipv06` keeps `acknowledgments`);
        - the list is sorted, so the new kind, at 2, moves every volume's raw entry, 553 of 553; decoded, only PubDip's changes, in its kind's spelling;
        - no layer's count moves, since Acknowledgements are not a printed aid the page names;
        - 71,939 → 71,959 bytes. Committed.
      - **Controls** on the clone (`216cdb764`), with the same code and stamps: the manifest and the annotations index both gave the shipped files byte for byte. The edge pair needed none.
      - **Timings:**
        - the release build from empty, 87 s;
        - the test on `v2`'s code, 118 s, and on the fix, 34 s;
        - the rebuilds, 101 s;
        - the manifest, 30 s, and its control, 31 s;
        - the edge pair with its full index, 263 s;
        - the annotations, 132 s, and their control, building its own index, 321 s.

        68 GB was free after.
    - **Which generators the fix reaches.** None reads the three sets. ResolvedEdgeIndexGenerator and VolumeAnnotationsIndexGenerator build their index through the parser, so both ran once, on the fixed code. ManifestGenerator reads no parse. Not run, since their inputs are byte-identical: SourceProvenance, CrossRefValidation, AdministrationProfiles, CloudVectors, the semantic tier, the series maps and Phase B.
    - **The full index against the kept v77 index** (`~/Library/Caches/FRUS-Explorer/l91/runs/full-l91-ios/frus.db`, read immutable):
      - `document_revisions` holds 321,749 rows on both sides, with no hash changed in any volume, PubDip's included;
      - `volume_structures`, read as JSON, differs in PubDip's alone, the `acknowledge` section's kind;
      - PubDip's `document_cache`, `document_dates`, `document_revisions` and `division_start_pages` are equal, 61 rows.
    - **What a reader who updates the volume sees,** on a build with the fix (read from the rows and the code, not seen on a device):
      - The Acknowledgements as before: a row, found by Search, and a page Browse opens under Front Matter.
      - In appendices A.5–A.8 and A.10–A.12, *Online Video Supplement* or *Online Document Supplement* is an ordinary paragraph, where it was a heading in the document heading's style.
      - No change banner and no highlight to review: no document's content hash or body hash moves.
      - No date moves in Chronology or Search: the app read the wrappers as transparent and never read their dates.
      - The catalogue gives the volume as 527,904 bytes once the app is updated.
      - On a build without the fix (1.0, and 1.1's builds 1862 to 1864) the update loses the Acknowledgements' row and page (decision 513).
    - **Answer 210** (19:17:35 UTC): L105 bumps `currentDateIndexVersion` 77 → 78 after this row. 1.1's launch re-index gives the row back to a device that took the correction from live `master` before this build. L105 regenerates `volume-annotations-index.json` from this row's file.
    - **The landing set,** on the orchestrator's flag *landing R10c* (raised at 19:52:17 UTC), as one `Scripts/heavy.sh` call at `37e4e7a6` (tree `f20d84d9`). That commit is `v2` at `42f7521c`, the base the orchestrator named, with this row's commits and two record edits made on its word: #2171's Merged line and the *In brief* line on index versions. No pull request was ahead in CI. The call waited from 19:54:31 UTC behind L107's development job, which had taken the lock at 19:52:09, and ran from 20:02:26 to 20:25:36 UTC with the tree unchanged:
      - `swift build --target FRUSCoreKit`, 4 s, no warning;
      - `swift test`, 178 s: 40 `Test run with` lines, one per test target, 5,783 tests in 694 suites, none failed (XCTest ran none);
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 213 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (3);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 929 s: 9,151 tests (L100's 9,150 and this row's one), 9,133 passed, 17 skipped, 1 expected failure, none failed. The simulator was shut down after;
      - the Mac build, 50 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      After it only records changed: this bullet and the session log's.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the pull request; and step 7, the clone's working tree moved to `e971439bc`, on the orchestrator's word.
  - **Merged** as #2172, `6f075b0a`, a squash onto `42f7521c` (#2171, this plan) at 21:09:48 UTC on 2026-12-05, from its head `8e080375`, whose tree, `00113d77`, it keeps; it closed no issue. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `37e4e7a6` (tree `f20d84d9`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L107, at its head.

- **Copy-2a: the voice trial** (decisions 501 and 502). A gate between D2 and Copy-2. The trial changes no app text and needs no heavy job. The app text the owner folded into the row later does both (answers 259 and 266, and the record of 2026-12-06). A copy-editing session drafts it as a review file, the way the EditableContent passes are made. Copy-1's proofs are used where they exist.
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
  - **Record (2026-12-05, `claude/copy-2a-voice-trial`).** From `v2` at `12a07bcf`, in the worktree `wonderful-albattani-6c53f7`, after Copy-1's pull request was open. One commit, this one. It reads `proof_metrics.py` one folder up, which Copy-1 adds (#2176): until that merges, the branch runs `voice_trial.py` only with Copy-1's file on `PYTHONPATH`. No app text changes, and no heavy job ran. No CloudKit field changes. Nothing was harvested or packed.
    - **The review file:** `Planning/app-copy-strategy/voice-trial/Review.md`. It holds 27 items in §3.5's order: 8 that leave the app, 6 of first-run and error text, 7 captions on the main paths, and 6 popovers and Settings footers. Each gives the text as a reader meets it, with real values, and the text in the voice. Every change is tagged with D2's choice (D2.1 to D2.6, decision 502's order) or Appendix A's rule (A1 to A20). The semantic map's plate is rewritten at its current length (item 1.1), so D1 does not decide the comparison.
    - **The coverage matrix:** every one of D2's six choices and Appendix A's twenty rules changes at least one item. Six rules change only one: A6, A10, A13, A18, A19 and A20. D2's fifth choice has a second half, words for numbers that structure a sentence, which changed nothing: a screen of EditableContent's 2,284 blocks found no digit doing that job.
    - **The figures** (`voice_trial.py`, with `proof_metrics.py`'s functions, so they compare with Copy-1's baseline): 1,611 words become 1,651 (2.5% more). Sentences over 30 words go from 5 to 0, counts without commas from 8 to 0, and facts stated twice from 3 to 0. Internal names go from 6 to none read by hand; the script flags 2, both "iCloud". No item crosses its budget because of the voice. Nine were over before and stay over.
    - **The blind pick:** `Blind-Pick.md`, the 27 pairs in an order and with sides drawn from seed 20261205, and `Answer-Key.md`. No model judge was run.
    - **Three questions the items raise:** D2's sixth choice and the app's name (item 2.1, "Welcome to the app"); D2's fourth choice and dates (item 1.2, "January 1, 1860"); and D2's sixth choice against the owner's own 12-03 wording (item 1.4).
    - **Owed:** the owner's pick and rulings, recorded as decisions, and Appendix A amended by them before Copy-2 writes the guide.
  - **Record (2026-12-06, `claude/copy-2a-voice`).** From `v2` at `355e1e31` (#2186, L118), in the worktree `wonderful-albattani-6c53f7`, on the orchestrator's go after L118 merged (answer 257's order). The trial's commit was taken across from `claude/copy-2a-voice-trial` as `c454110f`, with its session-log entry after L118's; that branch is left as it was, unpushed. Commits:
    - `02c1f995`: part 1, the owner's rulings as decisions 567 to 572, Appendix A amended by them, and `voice-trial/Picks-Scored.md`;
    - `f3e91da7` (shown first, decision 183) and `eb5234ad`: answer 259;
    - `98ed86b7` (shown first) and `a41846a3`: answer 266, with the word cloud's proof and EditableContent;
    - `fa096c1b`: the records of part 2;
    - `f2d9e941`: at the head, #2186's Merged line, L118's eight choices kept (answer 267) and the new-volume question after 1.1 (answers 268 and 269), Planning only. The landing set ran at it;
    - `4dcabec8`, after the landing set, Planning only: the heading over decisions 567 to 577, decision 577 (answer 270) with 567's pointer to it, the copy strategy's D2 and Appendix A, the session log's entry, and the landing set's line;
    - these records, Planning only, on the orchestrator's word: 577 taken into the plan's *In brief*, Copy-2's brief and Copy-2's **Done**.

    Decisions 573 to 576 are the row's own choices on answers 259 and 266, and 577 is the owner's answer 270. No `@Model`, CloudKit field or index version changes. No kit code changes. Two files in the kit's test folder do: the proofs' copy of the app's strings and the proof test's word cloud title. So the landing set owes `swift build --target FRUSCoreKit` and `swift test`. Nothing was harvested or packed.
    - **The row now changes app text** (answers 259 and 266). The brief's "changes no app text and needs no heavy job" held for the trial alone. The app text the owner folded in owes tests first, EditableContent blocks and a landing set, and has them.
    - **Part 1 first,** so part 2 is written in the amended voice. **Decision 501's condition** was left open: the owner had not said *the rules work* in those words, and the row did not read it into the answers (567). The owner answered it after the row's report: the rules work, as improvements, and stay a work in progress (answer 270, decision 577).
    - **Part 2:** a scope's row says "1 volume" and a working corpus's "1 document" (573), and §3's *Found by L110* is taken. The audit's ten device-count lines say what they count (574 to 576), and rows 1 to 10 are marked taken in `Whole-series-lines-2026-12-06.md`. The 11 ambiguous rows and the 5 low ones are not this row's.
    - **Which lines changed, and why:** each line that said "the FRUS corpus", "corpus", "Entire Corpus" or "Whole corpus" over the reader's own downloads now names what it counts (574 and 575). The two lines that compare the reader's text with the series name the series as the comparison (576).
    - **Captures for the owner to retake.** Vision OCR read all 243 captures and frames, in `Docs/screenshots/`, both tours' images, `Planning/marketing-drafts/` and `~/Desktop/store/`. These show the scope bar's "Whole corpus" on a screen that now says "All indexed volumes":
      - on iPad: `analytics`, `crossref-analytics` and `person-analytics-network`;
      - on the Mac: `analytics`, `analytics-table`, `crossref-analytics`, `crossref-analytics-ranking`, `person-analytics-network` and `person-analytics-trends`;
      - the tour's `analytics.jpg` and `table.jpg`, in `Docs/Website/tour/img/` and `Planning/website-drafts/tour/img/`;
      - the store frames built from them (`tools/marketing/shots.json`): `teachers-10-corpus-analytics` and `analysts-13-person-network`, each for iPad and Mac, and `contact-sheet-all`.

      Archival Analytics' and the semantic map's captures keep "Whole corpus", as the app does. No capture shows a changed prompt, the Word Cloud's "Entire Corpus", Chronology's first screen, either "nothing distinctive" line, or either caption at one.
    - **Runs** (iPhone 17 under iOS 27.0, each one `Scripts/heavy.sh` call):
      - answer 259 shown first: the two caption tests failed with 3 issues, of 124 tests in 3 suites;
      - answer 266 shown first: the new test failed with 41 issues, of 125 tests in 3 suites;
      - the fix: `swift test --filter ExportProofTests` rewrote the word cloud's proof (1 issue of 42 tests) and then passed, and 234 tests in 11 suites passed, with the build's two known warnings and no other;
      - the landing set, at `f2d9e941` (tree `4f453c55`) on `355e1e31`, 18:21:23 to 18:40:49 UTC, in one `Scripts/heavy.sh` call on the orchestrator's go, the tree unchanged: the kit's build, which had nothing to compile; `swift test`, 40 runs, 5,918 tests in 706 suites, none failed and no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, which compiled nothing, since only Docs and Planning had changed after the development job's build of 18:07 UTC, whose warnings were the two known residues alone; the unit target, with the app removed first, 9,317 tests in 1,178 suites, 9,299 passed, none failed, 17 skipped and 1 an expected failure, nothing restarted, no retry of the colour-picker test needed, and the row's seven named tests and all 117 of `CountCopyTests.swift` and `WordCloudTests.swift` passed once each; the `FRUSExplorerMac` build, the two known residues alone; and hygiene, 6 of 6. After it, only these records changed.
  - **Merged** as #2187, `bd843643`, a squash onto `355e1e31` (#2186, L118) at 19:17:03 UTC on 2026-12-06, from its head `b4504e98`, whose tree, `705a74b0`, it keeps; it closed no issue. A and B passed on the pull request (B in 29 minutes), and C is skipped on pull requests; the landing set ran at `f2d9e941` (tree `4f453c55`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L119, at its head.

### Wave 11 and the copy rows, interleaved (decision 506)

- **L104: a full citation says which volume it is** (#2076). Three volumes' full citations don't say which volume they are:
  - `frus1877app`, cited as 1877's own volume;
  - `frus1894app2`;
  - the 1961–63 vols. VII–IX microfiche supplement, cited as the three printed volumes.

  The manifest carries the TEI's complete title.
  - **Done:** each volume's citation names it, in every style (Chicago, Turabian, BibTeX, RIS, Zotero), shown first with a failing test.
  - **Files:** `FRUSCoreKit/Citation/CitationFormatter.swift`, and the manifest's title where the row finds the fix belongs there. A regenerated `manifest.json` owes `swift test`, the unit target and its provenance row. Prefer a fix in the kit that leaves the manifest alone.
  - **Owed:** `swift test`; the web hand-over.
  - **Record (2026-12-05, `claude/l104-volume-citations-1f08a2`).** From `v2` at `d8fe7403` (L100, #2170), in L100's worktree, `l100-series-iphone-20f3cc`; `v2` merged in at `42f7521c` (#2171, this plan) as `052c9455`, and at `6f075b0a` (R10c, #2172) as `e327daa0`. Commits: `d555733d` (points 1 to 3 shown first), `e01c409f` (their fix, with the EditableContent ranges), `4c24382e` (point 4 shown first, after the owner's answer 209), `c909d9f7` (the six titles' table), and these records. Decisions 521 and 522 are the row's own choices, which the owner kept (answer 229), and 523 is the owner's answer 209. No stop was met: nothing is stored, no index version or CloudKit field changes, and `manifest.json` is as it was. The kit changes, so `swift build --target FRUSCoreKit` and `swift test` ran, and the web edition's hand-over is owed after the merge.
    - **What it found.** Every full citation read the volume's complete title as the manifest carries it (`FRUSVolumeMetadata.init(_:)`), and three of those titles say less than their ids:
      - `frus1877app`'s is `frus1877`'s, word for word;
      - `frus1894app2`'s stops at *Foreign Relations of the United States, 1894*, where its TEI's volume number reads *Appendix II*;
      - `frus1961-63v07-09mSupp`'s does not say it is a microfiche supplement.

      So a document of the 1877 Appendix was cited as the 1877 volume's document of the same number, and the other two named no appendix and no supplement. The row's fourth point, read from the TEI, found that `frus1894app2`'s complete title also leaves out its volume title, *Affairs in Hawaii*. The orchestrator's scan of the corpus found five more, the 1872 Part II volumes' *Papers Relating to the Treaty of Washington*. The owner had all six added (answer 209, decision 523).
    - **Shown first** (decision 183), twice, each time the tests alone:
      - **Points 1 to 3,** at `d555733d` over `d8fe7403`'s code, with `swift test --filter`, ending 19:05:48 UTC: 7 tests in 2 suites, 6 of them failed, with 46 issues. `frus1877` and `frus1877app` shared all nine forms of a citation (the three styles' notes and entries, BibTeX's `booktitle`, RIS's `T2` and Zotero's `bookTitle`). 27 forms of the three volumes named no appendix or supplement where their ids do. `ownCitationsAreNeverBestGuesses`, excusing no volume, missed `frus1877app` and `frus1894app2` in all ten forms. *Foreign Relations, 1894, Appendix II* and *Foreign Relations, 1877, Appendix* found 1902's Appendix II and the 1877 volume. The control, `titlesPrintedWholeComeFirst`, passed.
      - **Point 4,** at `4c24382e` (tree `a2145ccb`) over `e01c409f`'s code. The kit's half, with `swift test --filter`, from 19:42:04 to 19:43:21 UTC: 83 tests in 3 suites, 5 of them failed, with 35 issues. `citesTheVolumes` failed for `frus1894app2` and `frus1872p2v1` (12 issues), `entriesOfTheVolumes` (4), `citationTitleChangesEightTitles` (12) and `namesTheVolumeTitle` in its six cases (6), and `volumeTitleLeftOutIsFound` found `frus1894app1`. The controls passed: `namesWhatTheIdNames`, `noTwoVolumesShareACitation`, `appendixTheCitationNamesIsFound` and `ownCitationsAreNeverBestGuesses`. The app's half, `CitationTitleCorpusTests` with the TEI mirror, from 21:01:52 to 21:04:18 UTC: its one test failed, naming the six volumes. It ran in a second `Scripts/heavy.sh` call, because the first call's gate took the parser's logged `Parse error` lines for a compile error.
    - **The fix** (decisions 521 to 523). `VolumeManifestEntry.citationTitle` (FRUSCoreKit, `CitationFormatter.swift`) is the manifest's title, its whitespace normalized as before, with three additions where the title does not say them:
      - the appendix the id names, after the title (*…, December 3, 1877, Appendix*; *…, 1894, Appendix II*), read through L49's `FRUSShortCitation.appendix(volumeId:)`;
      - the volume's own title, after the appendix or the number (*…, 1894, Appendix II, Affairs in Hawaii*; *…, December 2, 1872, Part II, Volume I, Papers Relating to the Treaty of Washington*), from a table of six, `volumeTitlesLeftOut`, as the TEI reads it;
      - *Microfiche Supplement*, after the volume's number, where the id ends in `mSupp` (`FRUSShortCitation.namesMicroficheSupplement(volumeId:)`).

      `FRUSVolumeMetadata.init(_:)` reads it, so every full citation does: History at State, Chicago and Turabian, their notes and bibliography entries, and BibTeX, RIS and Zotero. That is every citation built from a manifest entry: the reader's, a collection's notes and bibliography, an Archives Visit's packet and the research export. `CitationMatchingEngine` (2.4) matches a citation's title against it at its four title reads. Of the 553 titles it changes eight. `FRUSShortCitation`'s output is as it was.
    - **What a reader now sees,** composed by the kit from a real document of each volume (a throwaway test, not committed); the pull request gives all eight in every style:
      - `frus1894app2` d10, a Chicago note: "Mr. Ten Eyck to Mr. Buchanan, Office United States Commission, Honolulu, September 3, 1849, in *Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii* (Government Printing Office, 1895), doc. 10.", where the title ended at "1894";
      - `frus1872p2v4` d1, a Chicago note: "Mr. Davis to Mr. Fish, Paris, September 21, 1872, in *Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual Message of the President, December 2, 1872*, pt. 2, vol. 4, *Papers Relating to the Treaty of Washington* (Government Printing Office, 1873), doc. 1.", where it ended at "vol. 4";
      - `frus1877app` d4, a History at State note: "_Papers Relating to the Foreign Relations of the United States_, Transmitted to Congress, With the Annual Message of the President, December 3, 1877, Appendix (Washington, D.C.: Government Printing Office, 1877), Document 4.", where it was the 1877 volume's citation of its own document 4.

      `frus1877` d1, the control, reads as it did in every form.
    - **The tests.**
      - `FullCitationNamesItsVolumeTests` (kit): no two volumes of the manifest share a full citation, in any of nine forms; every form names the appendix or supplement its id names, and each of the six its volume title; the eight volumes' notes and entries pinned in History at State and Chicago, with their records; and `citationTitle` changes the eight titles alone.
      - `CitationMatchingEngineTests` (kit): `ownCitationsAreNeverBestGuesses` excuses no volume, where it excused two; `appendixTheCitationNamesIsFound`, with 1894's Appendix I, 1902's Appendix II and the 1877 volume as controls; and `volumeTitleLeftOutIsFound`, *Foreign Relations, 1894, Affairs in Hawaii*, which finds Appendix II, not Appendix I.
      - `CitationTitleCorpusTests` (Xcode only, with the TEI mirror): every word of each volume's TEI title is in its citation title, and the table is the corpus's six.
    - **EditableContent:** the 12 ranges in `08-Reading-Research-Collections.md` that cite `CitationMatchingEngine.swift`'s `ConfidenceLabels` are re-pointed six lines down, past the engine's new lines, with the Amendment Log's bullet. No block's text changes.
    - **Development checks,** each one `Scripts/heavy.sh` call through the side-row loop, on the iPhone 17 under iOS 27.0 (by its UDID):
      - **Points 1 to 3,** at `e01c409f` (tree `3a19c382`), 19:09:43 to 19:21:45 UTC: `swift build --target FRUSCoreKit`, no warning; the kit's suites (`swift test --filter 'FRUSCoreKitTests\.'`), 3,678 tests in 457 suites, all passed; build-for-testing with the two known residues alone; 27 suites, 432 tests, all passed.
      - **Point 4,** over `4c24382e` with the table (committed unchanged as `c909d9f7`), in the call that showed its app half first, 21:04:18 to 21:12:57 UTC: no warning; the kit's suites, 3,681 tests in 458 suites, all passed, a throwaway composer's suite of one test among them; build-for-testing, the residues alone; 28 suites with the TEI mirror, 436 tests, all passed and none skipped, `CitationTitleCorpusTests`' two and `CollectionRenderingPinTests`' seven among them.
    - **The landing set,** on the orchestrator's flag *landing L104* (raised at 21:59:11 UTC), as one `Scripts/heavy.sh` call at `eafcf6f6` (tree `32e7e7e1`). That commit is the base the orchestrator named, `v2` at `6f075b0a` with L107's pushed head `51b7d443` (#2173) and L106's tested head `df087133` merged in (`cd1a6747`, `eafcf6f6`), and L104's decisions renumbered 521 to 523. The corpus clone was at `e971439bc`. It ran from 22:02:18 to 22:27:42 UTC, after Copy-1's job, with the tree unchanged:
      - `swift build --target FRUSCoreKit`, 8 s, no warning;
      - `swift test`, 248 s: 40 `Test run with` lines, one per test target, 5,803 tests in 696 suites (L106's 5,795 and this row's eight), none failed (XCTest ran none);
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 224 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (2);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 976 s: 9,181 tests in 1,162 suites (L106's 9,171 and this row's ten), 9,162 passed, 17 skipped, 1 expected failure, and 1 failed: `RichTextRestingCapTests.theColorPickerKeepsTheBlockOpen` (#1360), whose Text Color presented no colour picker on the boot's first run. It is the presentation test CI's job C skips by name, which L27's and L33's landings met too, at the base as well in L33's. The simulator was shut down after;
      - the Mac build, 50 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      **The suite alone, rerun** under a second flag *landing L104* (raised at 22:31:15 UTC), as one `Scripts/heavy.sh` call from the same build (`test-without-building` at `eafcf6f6`), three times in one boot of the same simulator, 22:41:02 to 22:43:51 UTC: on the boot's first run the colour picker failed again (20 of 21 passed); the second and third runs passed 21 of 21. That is the pattern `env_fresh_simulator_fails_rich_text_cap_tests` records, so the failure is the simulator's, not this row's, which touches no file the suite reaches.

      At the head `v2` at `351bea22` (#2174's squash, whose tree is `af67654d`'s) was merged in as `90c14b4d`, which changes the plan and the session log alone, with L106's records at its head. A squash keeps no history, so Git merged over L107's and L106's squashes and conflicted in the plan, the session log and the Amendment Log; each is resolved with `v2`'s text for the records L106's head added after `df087133` (the owner's answers 225, 226 and 228, its landing set and #2173's Merged line) and L104's own blocks after them, so that against `v2` the merge adds lines to those three files and removes none. After the landing set only records changed: this bullet, #2174's Merged line, the owner's answer 229 on decisions 521 and 522, and the session log's.
    - **Found, not taken:** the screens show the manifest's title, so on them the eight volumes read as their citations did before (§3, *Found by L104*). Read from the code. **Taken by L119** (answer 238, decisions 578 to 581).
    - **Owed after the merge:** the web edition's hand-over, as a comment on the pull request.
  - **Merged** as #2175, `12a07bcf`, a squash onto `351bea22` (#2174, L106) at 23:39:56 UTC on 2026-12-05, from its head `ecdec858`, whose tree, `07107ad6`, it keeps; it closed #2076. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `eafcf6f6` (tree `32e7e7e1`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-1, at its head.

- **L105: Source Explorer and the Archives Visit read their keys alike** (#2070, #2071, #2073).
  - **#2070:** a country-series roll with one date, or two inverted, matches far more of a lookup than its span (`CountryRoll.matches`; 295 rolls with an end date alone and 111 with a start alone).
  - **#2071:** a dateline's misprinted year reaches the export, as it always reached Source Explorer's roll lookup. 32 records carry a year outside their volume's span. The row proposes a rule, and the rule is the owner's.
  - **#2073:** a central-file class spelled two ways (`740.00119-EW` and `740.00119EW`) is two targets (`ArchiveVisitTargetKeys`).
  - **Files:** `FRUSCoreKit/SourceExplorer/` (`CentralFilesIndex.swift`, the country-series reader), `FRUSCoreKit/TripPacket/`. If a fix belongs in a generator (`CountrySeriesIndexBuilder`), its JSON is regenerated, with a control run.
  - **Owed:** `swift test`; the web hand-over.
  - **Record (2026-12-05, `claude/l105-archival-keys-80325a`).** From `v2` at `d8fe7403` (L100, #2170), in the worktree `l105-archival-keys-80325a`; `v2` merged in at `42f7521c` (#2171, this plan), the base the orchestrator named. Commits: `f6161007` (#2073 shown first) and `18c23171` (its fix); `ead2aa65` (the offline mode, #2070's control), `f54a1060` (shown first) and `7915d931` (the grammar and the neighbour rule), `0c6fe838` (the catalogue's OCR in months, days and stops, shown first), `72b28ae5` (their reading) and `74422594` (a home for a Notes-to roll over a gap the re-dated index still has, and a test holding the residue at 9); `717ffd07` (#2071 shown first) and `ba44cd2d` (the rule, index version 78 and d322's mend); `v2` merged in again at `6f075b0a` (R10c, #2172) as `38cb822b`, before the bump's files were regenerated on its parser; `c304969d` (the parser's version history); `0c52bfd1` (the older papers the recount found, shown first) and `92f6f592` (the ten years read only where the Office's date is in the volume's years); `3cbfdf74` (#2070's regenerated index and the runbook's entry); `f2139910` (the bump's files, the administration profiles and the export); `v2` merged in again at `85cbd31b` (L107, L106, L104, Copy-1 and L115, #2177) as `117e1415`; `c7420a5a` (About the Series' proof, below); `10b2aa0b` (the row's records); L109's pushed head `5a7389ef` (#2178) merged in as `07b0a396`, as the orchestrator directed, with the decisions renumbered 535 to 538 and `DocumentView`'s history at 3.22, after L109's 3.21; L108's tested commit `f1018648` merged in as `f8a40232`, the landing set's base, against which the row re-points the Amendment Log's 77 ranges; and, after the landing set, these records and `v2` merged in at the head. Decisions 535 to 537 are the row's own choices, and 538 records the owner's answers 210, 212 and 239.
    - **Shown first** (decision 183).
      - **#2073,** at `f6161007`, the tests and the fold with the builder unchanged, in one `Scripts/heavy.sh` call that waited on L106's and ended at 14:52 EST: `swift test --filter TripPacketBuilderTests`, 40 tests, **6 failed with 12 issues**: the three classes printed two ways over real rows (`frus1964-68v01`'s `POL 27 VIET S` and `POL 27 VIET-S`, `frus1946v11`'s `740.00112A-EW` and `740.00112-AEW`, and a class printed in two cases, `123.En3` and `123.EN3`), a stored row on another spelling, the graph's visit preview, and L72's test, whose line on `710.Consultation` now expects one target.
      - **#2070,** at `f54a1060`, B's tests on A's code, in one `Scripts/heavy.sh` call (15:25 to 15:28 EST): `swift test --filter 'CentralFilesIndexGeneratorTests|FRUSCoreKitTests.CentralFilesClassifierTests'`, the generator's 180 tests in 19 suites with **17 failed** (45 issues: 13 of `HistoricalDateParserTests`' with 40, and 4 of `CountrySeriesIndexBuilderTests`' with 5), and the classifier's 12 with **1 failed** (5 issues), the dated lookup, which reads the shipped file and passes once it is regenerated. At `0c6fe838`, the OCR's months, days and stops shown first on the grammar before them, in the second development call (21:00 EST): `swift test --filter CentralFilesIndexGeneratorTests`, 182 tests in 19 suites with **3 failed** (26 issues: a month the OCR misread, 18; a day printed with a letter for its 1, 5; a space before a month's full stop, 3), and at `72b28ae5` 182 of 182 passed.
      - **#2071,** at `717ffd07`, the tests with the rule's parts unwired, in one `Scripts/heavy.sh` call with the run at `ba44cd2d` and the Xcode checks (17:27 to 17:41 EST): `swift test --filter 'FRUSCoreKitTests|SourceExplorerExportGeneratorTests|AdministrationProfilesIndexGeneratorTests'`, the kit's 3,687 tests in 457 suites with **7 failed** (19 issues), the export's 25 with **1 failed** (2 issues) and the administration profiles' 25 with **1 failed** (1 issue). Eight of the nine are the row's: the mark stored and carried in a document's facts, a read-only index from before 78 read unmarked, the year in the hydration, a route and the parse, the rolls looked up by the Office's date with their note in the classifier and in the resolution, the export's year, and d322's one day in the pipeline and in `DocumentDateExtractor`. The ninth is #2070's dated lookup, which waits on the regenerated file. At `ba44cd2d`, the same filter: the kit's 3,687 with **3 failing**, #2070's lookup and the two files held to the index version (`PageSpanResolverTests`' shipped map and `VolumeAnnotationsTests`' shipped index), each passing once regenerated (`3cbfdf74`, `f2139910`); the export's 25 and the administration profiles' 25 pass.
    - **The fix.** #2071 (decision 538): `DatelineMisprint` and the year's one rule (`SourceExplorerLoadIdentity.swift` 1.6), the roll lookup's `corrected` days and their note (`CentralFilesClassifier.swift`, `CountrySeriesRollDates` 1.1; `SourceExplorerResolution` 1.4; `SourceExplorerView` 1.23, `MacSourceExplorerView` 1.21), the reader's year (`DocumentViewModel` 1.13, `DocumentView` 3.22, `MacDocumentView` 2.10, `ResearchRailView`), the export's (`DocumentYearExtractor` 2.1, the runner's 1.4), the mark in the AST and the index (`FRUSASTNode` 1.5, `FRUSDocumentParser` 2.20, `IndexingPipeline` 4.76: index version 78, `document_cache.dateline_apparent_typo`), and d322's one day (`extractDateRange`; `DocumentDateExtractor` 1.2). #2073: `ArchiveVisitTargetKeys.classFold(_:)` and `sharedClassKeys(_:)` (the kit's `ArchiveVisitDerivation.swift`, 1.5), which `TripPacketBuilder` (1.19) applies once both channels' keys are read, and `CrossReferenceGraphVisitPreview` (1.2) counts by. #2070: `HistoricalDateParser` 1.2 and `CountrySeriesIndexBuilder` 1.1 in `CentralFilesIndexGeneratorCore` (decisions 536 and 537), `CountryRollReparse` and the runner's `REPARSE_COUNTRY_ROLLS` mode, and `CountryRoll.matchesDates`' doc comment in the kit, whose guards stay for the residue.
    - **The regenerated file,** `central-files-index.json`, through the new offline mode (`REPARSE_COUNTRY_ROLLS=1`, the generators runbook's entry):
      - **The control** at `ead2aa65`, the grammar as it shipped, over the shipped file at its stamp (2026-09-10), in the call of B's tests: 8 of 6,654 rolls move, the 8 with a bound outside 1780–1911, which the builder has dropped since `fa07580a` (2026-07-17), and the rest of the file is as shipped (30 lines of `diff`, the stamp not among them). Under the kit's 1780–1911 guard the file counts as the shipped one does, so the 8 change nothing a reader sees.
      - **The first run** at `7915d931`, in the same call: 810 rolls move, 52 of them dated by their neighbours.
      - **The new run** at `72b28ae5`, with the OCR's forms read, stamped 2026-12-05, in the second development call: 827 of 6,654 rolls move (diplomatic despatches 569, notes from foreign missions 132, consular despatches 110, instructions 11, domestic letters 4, notes to foreign missions 1), 53 of them dated by their neighbours. Under the kit's guard 9 rolls are left with one bound, 22 inverted and 78 with no date (406, 155 and 119 in the shipped file), and no bound is outside 1780–1911.
      - Only country rolls' dates moved: every roll's other fields, the series' heads, the Numerical File and the lot files are as shipped, and each series is in the order of its starts. The new dates equal the Python model's, roll for roll (0 of 6,654 differ from its port with the OCR's forms).
      - Nothing downstream regenerates: `VolumeSourcesIndexGenerator`, the authority, the lot claimants and the digitized ranges read the lots and the Numerical File alone, and `SourceExplorerExportGenerator` never resolves a country roll. Its provenance row (`BundledArtifactProvenance`) names the generator and needs no change.
    - **The bump's files,** on the corpus at `e971439bc` with `v2`'s R10c merged in, in one `Scripts/heavy.sh` call (23:39 to 00:08 UTC), in a detached worktree, each output written to scratch and read against the shipped file:
      - **The controls** at `6f075b0a` (`v2` with R10c), each with the shipped file's stamp: `administration-profiles-index.json` byte for byte the shipped file. The export's is not, and could not be: L72 (`e09f2f4c`, index version 77) taught the decimal class reader its one spelling and what 76 refused after the export was last made (L31, `e3260a95`), so 88 records move strategy (`unrecognized` 2,222 → 2,140) and 45 of the sample's 1,324 change their `decimalClass` (`514.2A2a` → `514.2A2A`, `123G98` → `123.G98`). The new run is read against this control.
      - **`ResolvedEdgeIndexGenerator`** at `c304969d`, with `INDEX_DIR` and the shipped stamp: `resolved-edge-index.json` byte for byte the shipped file, and `cited-page-map.json` different in `indexVersion` alone (77 → 78). The full index it built and kept is at version 78 in every row, 553 volumes. Against the kept v77 index, one `document_dates` row differs, d322's, no backwards range is left, and 63 documents in 43 volumes carry the Office's mark.
      - **`VolumeAnnotationsIndexGenerator`** over that index (`CORPUS_COMMIT=e971439bc`, the shipped stamp): `indexVersion` alone; the corpus commit was R10c's already.
      - **`AdministrationProfilesIndexGenerator`**, stamped 2026-12-05: d322 alone moves, from range-dated to point-dated (Reagan's 4,060 → 4,061 and 304 → 303; the totals 303,450 → 303,451 and 11,166 → 11,165).
      - **`SourceExplorerExportGenerator`**, stamped 2026-12-05, against its control: 30 records change year, 15 of them across a decade (`frus1949v09` d28, 1919 → 1949), every one a document the rule moves, and one changes outcome with its year: `frus1910` d91, whose File No. 21614/4 is in the Numerical File's roll 21588–21650 again, which #1976 had taken from it by its dateline's 1914 (`resolvedVolumeSources` → `resolvedNumericalFile`). Nothing else changes, in 264,736 records, and none of the sample's records. The run at `92f6f592`, after the ten years were narrowed, gave the run at `c304969d` byte for byte (the summary, the sample and the full export): the ten documents the narrowing stops moving carry no source note, so the export has no record of them. The 30 are the rule's 42 that carry one, each at the recount's year.
    - **The rule recounted with the kit's code** over the v78 index (`~/Library/Caches/FRUS-Explorer/l105/index-v78/frus.db`, kept, the go note's item 6), at `92f6f592` in the second development call, by a throwaway suite over the kit's `sourceExplorerFacts` for every dated document (never committed): 321,749 documents; 63 marked on the dateline the index reads, 32 of them keeping their year; 42 years move, 21 by the mark alone, 11 by the ten years alone and 10 by both, 10 of them before 1906; the Office's days are read for 74 documents, and the days of 47 move, 11 of them before 1906. On the rule as first built, at `c304969d`, the same suite gave 52 years and 701 readings (decision 538).
    - **Development checks,** in the #2071 call: `swift build --target FRUSCoreKit` at `ba44cd2d`, no warnings; at `c304969d`, build-for-testing on the iPhone 17 (iOS 27.0, pinned by UDID), `** TEST BUILD SUCCEEDED **` with no source warning; 23 suites of the unit target without building (`TEST_RUNNER_FRUS_TEI_MIRROR` exported), 309 tests with **1 failing**, #2070's dated lookup (regenerated at `3cbfdf74`), and the simulator shut down; the Mac build, `** BUILD SUCCEEDED **`. The second development call (21:00 to 21:15 EST, one `Scripts/heavy.sh` call in the detached worktree): #2070's tests shown first and passing, and its new run (above); G's classifier suite at `74422594` with the shipped file, 12 tests with **1 failed** (5 issues), the dated lookup, which reads the regenerated file; `anOlderPaperIsReadAsPrinted` shown first at `0c52bfd1`, 21 tests with **1 failed** (4 issues); at `92f6f592`, `swift build --target FRUSCoreKit` with no warnings, the export and the recount (above); then, with every regenerated file in place (the tree of `3cbfdf74` and `f2139910`), `swift test --filter` over the kit's suites and the seven generators' whose files the row moves or reads: 4,005 tests in 8 runs, all passed (the kit's 3,689 in 457 suites). The third (21:37 to 21:40 EST, at `117e1415`, in the detached worktree): Copy-1's proofs rewritten where they differ, `swift test --filter ExportProofTests`, 13 tests in 2 suites with **1 failed** (1 issue), About the Series, whose proof names each bundled file it reads with its stamp, so the administration profiles' moved from 2026-10-10 to 2026-12-05. A proof prints each figure's plate and its CSV's preamble, not the counts d322 moves, so nothing else in it moves, and the eight other proofs are as committed (`c7420a5a`). Then, with that proof in place, the kit's suites and the seven generators' again: 4,038 tests in 8 runs, all passed (the kit's 3,722 in 461 suites). After the merge every one of the 1,804 ranged blocks of `Docs/EditableContent/` still holds its key (`EditableContentKeyTests`' range check, ported to a script).
    - **The landing set,** one `Scripts/heavy.sh` call at `f8a40232` (tree `4d3250e8`), 03:16:42 to 03:41:08 UTC on 2026-12-06, under the orchestrator's flag *landing L105*, from the detached worktree `l105-show` at the same commit, the tree unchanged during it:
      - `swift build --target FRUSCoreKit`, no warnings;
      - `swift test`: 40 runs, 5,879 tests in 701 suites, none failed (the kit's 3,742 in 461), and the proofs left as committed;
      - build-for-testing on the iPhone 17 under iOS 27.0, pinned by its UDID, with no warning but the two known residues;
      - the unit target there, the app removed first and the TEI mirror set: 9,252 tests in 1,170 suites, 9,234 passed, 17 skipped and 1 expected failure (`SyncDiagnosticsEntryTests`' six known issues), none failed, with no restart and no retry of #1360's colour-picker test, and the simulator shut down after;
      - the Mac build (`FRUSExplorerMac`), with the two known residues;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.
    - **Found, not taken** (decision 183): four, read from the code, the index and the TEI, in §3, *Found by L105*: the addressee rule still reads a misprinted dateline's year; the series maps' tool still counts d322's two days; ten year-alone dates are stored from 31 December of the year before; and Argentina's despatch rolls are keyed by their file unit's title, so no dated lookup finds them.
  - **Merged** as #2180, `65366768`, a squash onto `502ee476` (#2179, L108) at 05:02:38 UTC on 2026-12-06, from its head `4ca22a60`, whose tree, `14ab89a2`, it keeps; it closed #2070, #2071 and #2073. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `f8a40232` (tree `4d3250e8`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-1b, at its head.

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
  - **Record (2026-12-05, `claude/l106-cloud-chronology-5b9899`).** From `v2` at `d8fe7403` (L100, #2170), in the worktree `l106-cloud-chronology-5b9899`; `v2` at `42f7521c` (this plan, #2171) merged in at `34bc89ee`. Commits: `46a8bf0a` (the three defects shown first), `a31415ba` (their fixes, the kit's suite, the manuals and EditableContent), `e809ef1a` (finding (a) shown first, on the owner's answer 213), `61766b59` (its fix), `d27308da` (finding (b) shown first, on the owner's answer 214) and `a97501f5` (its fix), then these records. Decisions 517 and 518 are the row's own choices, which the owner kept (answer 228); 519 is the owner's answer 213 and 520 the owner's answer 214. No stop was met: nothing is stored, and no index version or CloudKit field changes. Kit code changed (`KeynessCloud`, `ChronologyGrouping`), so `swift build --target FRUSCoreKit` and `swift test` ran, and the web edition's hand-over is posted on the pull request after the merge.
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
      - **Finding (a)** (app, the same step; decision 519): it also awaits `CorpusAnalyticsService.invalidateCache()`, the second flush the end of a volume's indexing makes. The service's own doc already asked for it after a volume is "indexed or deleted".
      - **Chronology's chart** (kit and app; decisions 517 and 518):
        - `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)` and `makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)` (kit, 1.4) make each section's and bar's first moment in the zone passed, the process's by default; `bucketStart(forKey:in:)` is public, and replaces the private `sortDate(forBucketKey:)`. A label reads its key in GMT.
        - `ChronologyViewModel` (1.16) passes `rangeTimeZone`, the device's zone at each read (decision 493), and keeps the granularity it loaded (`loadedViewBucket`). `deviceTimeZoneChanged()`, which L102's screen calls on `NSSystemTimeZoneDidChange`, makes the chart's two ends again from the loaded days (`chartDomain(startISO:endISO:bucket:in:)`) and each section's and bar's first moment from its key (`redated(in:)`, kit), loading nothing.
        - `ChronologyView` (1.12) bins each bar in `chartCalendar`, a calendar of that zone, passed with its date (`.value("Date", bucket.date, unit: chartUnit, calendar: vm.chartCalendar)`). With no calendar passed, Swift Charts bins a dated bar in the process's own calendar, whatever calendar the environment holds, so the shown-first drawing, which set only the environment's, could not move its bars. A probe showed it: one bar drawn with `ImageRenderer` in a process set to New York's zone (a throwaway `swiftc` build on macOS 27.2, 20:28 UTC) stood over New York's day with the environment's calendar Tokyo's, Los Angeles' or unset, and over Tokyo's day when Tokyo's calendar was passed, whatever the environment's. A later chart of dates made in a chosen zone meets the same rule.
      - **Finding (b)** (app; decision 520): `ChronologyViewModel.chartUnit` (1.17) is the unit of the last load's granularity (`loadedViewBucket`), and before a load the pickers' range's, by the sections' own rule (`ChronologyGrouping.bucket(forDaysBetween:and:calendar:)`). `ChronologyView.chartUnit` reads it, where it measured the pickers' dates. The chart's two ends were already the last load's (`chartDomainStart`, `chartDomainEnd`), so the whole chart is now the last *Show*'s until the next.
    - **Tests.**
      - The kit: `KeynessCloudTests.theStatedFloorHeld(minimumCount:)`, 6 cases; `ChronologyBucketZoneTests` (new, in `ChronologyQueryTests.swift`), 5 tests over six zones: a key's first moment in each, São Paulo's 4 November 2018 (whose midnight the clocks skip) at 01:00, sections and capped bars with the same labels in every zone, `redated(in:)`, and with no zone passed the process's.
      - The app: `WordCloudMemoryAfterRemovalTests` and `CorpusAnalyticsMemoryAfterRemovalTests`; `ChronologyChartZoneTests` (1.3 with the fixes): its two tests over the six changes, the drawing passing each bar the view model's chart calendar as the screen does; `theChartBinsInTheViewModelsCalendar` and `theChartDrawsAtTheLoadedUnit`, which read the screen's one `BarMark` and its unit from its source, since no unit test makes the view; and `theChartKeepsTheLoadedUnitUntilShow`, the view model's unit by behaviour: a day before a load over 1969, a day after October 1962 is loaded by day and still a day with the bars unchanged once the pickers hold 1962–63, then a month after *Show*.
    - **Development checks,** each one `Scripts/heavy.sh` call, the unit runs on the iPhone 17 under iOS 27.0 with the TEI mirror set:
      - **The three fixes and (a),** at `e809ef1a`, then at `61766b59` (20:39:05 to 20:53:58 UTC). At `e809ef1a`: `swift build --target FRUSCoreKit`, no warning; `swift test` over the kit's suites the row reaches (Keyness, Chronology and the printed-form fallback), 164 tests in 22 suites, passed; build-for-testing, the two known residues alone; 51 unit suites by type, 397 tests, 2 issues, both (a)'s, shown first. At `61766b59`: build-for-testing; the removal's seven suites and the five gates (`CodingStandardsAuditTests`, `EditableContentKeyTests`, `FRUSCoreKitBoundaryTests`, `SharedKitsBoundaryTests`, `AppSourceTreeTests`), 152 tests in 12 suites, passed.
      - **(b),** at `d27308da`, then at `a97501f5` (20:55:57 to 21:01:51 UTC). At `d27308da`: build-for-testing, the two known residues alone; `ChronologyChartZoneTests`, 4 tests, 2 issues, both the new test's, shown first. At `a97501f5`: build-for-testing; the 15 Chronology suites and `AnalyticsWindowValueTests`, with four gates (`CodingStandardsAuditTests`, `EditableContentKeyTests`, `AppSourceTreeTests`, `UnconstructedViewAuditTests`), 205 tests in 20 suites, passed.
    - **The landing set,** on the orchestrator's flag (*landing L106*, raised at 21:18:45 UTC), one `Scripts/heavy.sh` call at `df087133` (tree `db800083`), the base the orchestrator named: L107's tested head `e9d759e9` (tree `d6170194`), which holds R10c's head `8e080375` (#2172), merged at `8cf52ca4`, where L106's decisions became 517 to 520 after L107's 514 to 516; then `v2` at `6f075b0a` (R10c's squash), merged at `df087133` with the tree unchanged. The corpus clone at `e971439bc` (R10c's move). 21:37:35 to 21:58:38 UTC, every step exit 0:
      - `swift build --target FRUSCoreKit`, no warning;
      - the whole of `swift test`, 192 s, 40 `Test run with` lines, 5,795 tests in 695 suites, none failed, #2080's 6 cases and `ChronologyBucketZoneTests` among them;
      - build-for-testing on the iPhone 17 under iOS 27.0, the two known residues alone;
      - the full unit target there, the app removed first and the TEI mirror set, 923 s, 9,171 tests in 1,160 suites, none failed, 17 skipped and 6 known issues: L107's 9,158 and this row's 13;
      - the Mac build (Debug, unsigned), the known residues alone;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` at `5a9e2081` (#2173's squash, whose tree is `51b7d443`'s) was merged in as `7a58de71`, which changes the plan and the session log alone, with L107's records at its head. A squash keeps no history, so Git merged over R10c's squash and conflicted in the plan, the session log and the Amendment Log; each is resolved as the three-way merge over L107's tested head `e9d759e9`, which both sides hold. After it only records changed: this bullet, #2173's Merged line, the owner's answer 228 on decisions 517 and 518 and answers 225 and 226 on §3's (c) and (d), and the session log's.
    - **Not run:** a change of zone under the running app, on a simulator, a device or the Mac. The owner left the Mac's zone alone here (answer 216, 20:37:00 UTC): the walk is owed to R12's device pass, beside L102's (*By hand (R12)* above). The row's evidence is its tests and the offscreen chart probe.
    - **The manuals:** the iOS manual's §15.2 and the Mac's say *Distinctive* never ranks a word below the minimum count set in Settings, where that is higher than three; their §15.7 *distribution chart* that each bar stays over its own day, month or year when the device's (the Mac's) time zone changes, and that until *Show* is tapped (clicked) again the chart keeps the days of the last *Show*, with the same bars, even with From or To moved since.
    - **EditableContent:** no block's text changes, and none is added or retired. 19 ranges re-pointed, with the Amendment Log's bullet: 17 in `ChronologyView.swift`, each 2 lines down (nine in `05-Analytics.md`, eight in `08-Reading-Research-Collections.md`); `chronology.spanning.header` in `ChronologyGrouping.swift`, 9 down; `settings.hub.measureFailed` in `StorageHubModel.swift`, 2 down. Findings (a) and (b) move none: their edits keep the line counts of `StorageHubModel.swift` above its ranged blocks and of `ChronologyView.swift`, and no ranged block cites `ChronologyViewModel.swift`.
    - **Found, taken into L117 by the owner** (§3, *Found by L106*): (c) the word cloud's disk cache knows the index by its document count alone (answer 226); (d) a tap or a hover on a Chronology bar's right half picks the next bucket (answer 225). Read from the code, not seen in the app.
  - **Merged** as #2174, `351bea22`, a squash onto `5a9e2081` (#2173, L107) at 22:57:47 UTC on 2026-12-05, from its head `af67654d`, whose tree, `4ed9b7d8`, it keeps; it closed #2080 and #2104. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `df087133` (tree `db800083`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L104, at its head.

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
  - **Record (2026-12-05, `claude/l107-collection-exports-71a474`).** From `v2` at `d8fe7403` (L100, #2170), in the worktree `l107-collection-exports-71a474`, beside L104 to L106 and through R10c's pause; `v2` merged in at `42f7521c` (#2171, this plan) as `098ef909`, and R10c's head, `8e080375` (#2172), as the landing base the orchestrator named. Commits: `2994792f` (shown first), `5fb2d2eb` (the test that two tables stay two), `f98e4f0f` (the fixes, the pins, the manuals and EditableContent), and these records, with `blocksDocxXML`'s comment brought to the count through the exporter. Decisions 514 to 516 are the row's own choices, drafted as 513 to 515 and renumbered in that merge, after R10c's 513. No stop was met: nothing is stored, and no index version or CloudKit field changes. The kit changes (the serializer, the renderer, the Word exporter and a doc comment of `CollectionCrossReferences`), with one new parameter that has a default, `crossReferenceAddresses(of:at:references:anchors:)`'s `at:`, and `printCSS` no longer private. So `swift test` runs, and the web edition's hand-over goes on the pull request, which unblocks #2015 there.
    - **Measured first,** on the real corpus (`216cdb764`) at `d8fe7403`, by a throwaway test never committed:
      - **#2015:** decision 514's counts. As committed, the printed page stacks the notes' popovers over its text, over the first page in WebKit and over every page in Chromium, and hides their calls.
      - **#2105:** a page of `frus1932v04`'s index, `frus1932v05`'s and `frus1932v04`'s again writes 279 entry ids, 103 distinct, 102 of them more than once, and 1,104 *See* references, every one to an unscoped `#ix-inN`, so each in the second and third index leads into the first.
      - **#2077:** the three documents of `frus1946v06` in Word write 7 page-break paragraphs under each choice (none, *Run on* and *A new page for each*): 1 is the package's own, between the contents and the body, and 6 stand where a volume's page turned between two blocks.
      - **#2078:** read from the code. The query log's first line was drawn at the bottom margin, the foot of the page in Core Graphics' space, and each line after it above the one before.
    - **Shown first** (decision 183), at `5fb2d2eb`, the tests alone (`2994792f` and the tables' test), as the development job's first step:
      - **The kit's suites** (`swift test --filter`, 125 tests in 7 suites with the throwaway test) failed 5 tests with 10 issues, each one of the defects: `wordVolumePageTurns` under each of the three choices, `wordPageTurnBetweenTables` (the page's break between the tables), `listItemIdsTakeTheScope`, `webPagePrintsEachNoteOnce` (3 issues) and `pageIndexEntries` (2). `bundledPrintStylesheetIsThePagesOwn` passed: the two stylesheets were alike before as after.
      - **The app's `CollectionPagePDFTests`** (9 tests, after a `build-for-testing` from empty) failed `queryLogReadsDown` alone, with 82 issues: the heading 706 points below its page's top, at its foot; 78 lines each drawn above the one before; 2 pages of the log whose first line was not at the top; and the page count the test then asked for, 2, where the log takes 3 (corrected with the fix, below).
    - **Measured again under the fix,** by the same throwaway test: **#2015**, each of the 30 notes once in both engines (decision 514); **#2105**, 279 entry ids, all distinct, and the 1,104 *See* references each within its own copy, none to an id the page lacks; **#2077**, 1 page break under each choice, the package's own, and *A new page for each*'s 2 before its second and third documents; and under *Run on*, in `frus1955-57v06`'s d19, the 2 page breaks between tables are 2 empty paragraphs, and the one pair the volume prints touching is as it was; in `frus1969-76ve16`'s d11 the breaks are gone and each second table's caption stands between, as before. Over the corpus, the 191 documents where the markup puts two tables together, with nothing or only a page's turn between, exported under *Run on*: 58 empty paragraphs between tables, in 28 volumes, all where a page turned (decision 516), and 219 pairs of tables touching, in 79 volumes, none at a turn the fix reaches (§3).
    - **The fixes:**
      - **#2105:** `FRUSRenderNodeHTMLSerializer` (1.20) writes a list item's id as `ix-`, the scope and its id. `CollectionItemHTMLRenderer` (1.27) passes each document's place on the page to `crossReferenceAddresses(of:at:references:anchors:)`, which writes an index entry's address in that scope (decision 515).
      - **#2015:** `printCSS` (1.27) and `frus-print.css` (1.1): `aside.footnote { display: none; }` in place of the two rules that hid the calls and set each popover in its text (decision 514). The bundled file's head now names the renderer as the rules' source, where it named `HTMLCollectionExporter.swift`, which no longer exists.
      - **#2077:** `DocxCollectionExporter` (1.35): a page of the volume turning between two blocks writes nothing, as one in a run, a list or a note always has. Between two tables it prints the story's empty paragraph, which keeps them two tables, as the break's paragraph did (`blocksDocxXML`, decision 516). The export's own breaks stand: before the word cloud's page and before the body, and before each document under *A new page for each*.
      - **#2078:** `PDFCollectionExporter` (1.34): the query log's lines start at the page's top margin and go down, and a log too long for its page goes on at the top of the next.
    - **The tests:**
      - `FRUSRenderNodeHTMLSerializerTests.listItemIdsTakeTheScope`: a list item's id takes the scope, and the reader's is unscoped.
      - `CrossReferenceLinkTests.pageIndexEntries` (1.2): two volumes' indexes, parsed from TEI as the app opens an index, and one of them entered twice. Every id is written once, and each *See* reference leads to its entry in its own copy.
      - `CollectionPageRuleTests` (1.1): `wordVolumePageTurns`, under each of the three choices; `wordPageTurnBetweenTables`, a paragraph and no break between two tables a page turned between (committed at `5fb2d2eb`, after the first tests: it holds the issue's own fix to account); `webPagePrintsEachNoteOnce`, the page's print rules read as the reader-page suites read them; and `bundledPrintStylesheetIsThePagesOwn`, `frus-print.css` held to `printCSS`.
      - `CollectionPagePDFTests.queryLogReadsDown` (1.1): a log's heading and 80 lines read back with PDFKit, the heading at the top margin, each line below the one before, and each page after the first starting at its top. Its 81 lines take 3 pages of 32 on Letter, 20 points apart; the test as first committed asked for 2, which its run under the fix showed wrong, and asks for more than one since `f98e4f0f`.
    - **The pins** (`CollectionRenderingPinTests` 1.14): the three pages re-taken from the failures, each 192 bytes shorter (51,805 to 51,613, 32,923 to 32,731 and 32,446 to 32,254), the print rules' change exactly. The packages, BibTeX and RIS hold no stylesheet, and their four pins hold.
    - **The manuals:** each format table's **HTML** row says that printed, each footnote prints once, in the list under its document's text, with its number in the text; and the cross-references paragraph says that in the web page a *See* reference leads to its entry in its own index, in the same copy where the index is entered twice. Both in the iOS and the macOS manual.
    - **EditableContent:** 18 ranges re-pointed in `08-Reading-Research-Collections.md`, all citing the renderer, and the Amendment Log's bullet. No block's text changes.
    - **By hand,** 20:37 to 20:46 UTC, by Computer Use on the owner's grant at the Mac (answer 215), each file opened from the row's scratch folder and closed after. Word is not on this Mac, so Pages read the Word files.
      - **Word, in Pages 16.0 (Pages Creator Studio):** `frus1946v06`'s three documents under *Run on*: d264's text runs on past *…the granting of any credits to the Govt, of Poland.* to *When Mr. Olszewski…* on the same page, where before the fix that page ended at the sentence, its notes at its foot and the rest of it blank, and the text went on at the next. `frus1955-57v06`'s d19: the *Pipeline Analysis* table, a line's space and the *IBRD and Ex-Im Bank* table as a table of its own, and the two *Public Law 480 Agreements* tables, Titles I and II, the same, where before each second table began a new page. A file made for the check, two tables with nothing between them and two with an empty paragraph between: Pages kept the first two apart (the first, selected, is 1 row and 1 column) but drew them touching, so they read as one, and the empty paragraph set a line's space between the other two (decision 516).
      - **The PDF, in Preview:** `queryLogReadsDown`'s log of a heading and 80 lines: *Method* at the top of its page and Queries 1 to 31 down it, then Queries 32 to 63 from the next page's top.
      - **The web page printed, in Preview:** Chromium's print of the three documents under the fix. Page 1 holds the title and contents alone; pages 2 and 3 d264's text, with its notes' numbers 1 to 9 in it, page 3 half blank after the signature (§3); page 4 its notes, each once, the source note's and 1 to 9; page 5 d370. WebKit's print was read back by PDFKit alone (decision 514).
    - **Development checks,** through `Scripts/heavy.sh`: one job, 19:52 to 20:02 UTC on 2026-12-05, after R10c's pause and L104 to L106's runs. The fixes were applied by script to the tests' commit; `swift build --target FRUSCoreKit` printed no warning; the kit's suites ran 132 tests in 8 suites with the three page pins alone failing, re-taken, then 131 tests in 7 suites passing. `build-for-testing` from empty, on the iPhone 17 under iOS 27.0 (`80CF0F18`), printed only the `GeneratedSummary` residue. Twelve app suites ran 176 tests (the PDF's, the page's, L48's gap, the pins, L68's three, the serializer's, the method appendix's, the export's contrast, `EditableContentKeyTests` and `FRUSCoreKitBoundaryTests`), all passing but `queryLogReadsDown`'s page count. A second job, 20:34 to 20:37 UTC, at `f98e4f0f`, with the count corrected: `swift build --target FRUSCoreKit` printed no warning, the incremental `build-for-testing` only the `GeneratedSummary` residue, and `CollectionPagePDFTests` and `CollectionPageRuleTests` ran 23 tests, all passing. A third, 20:54 to 20:56 UTC, counted the corpus's tables through the Word exporter by a throwaway test, never committed and removed after its run: 191 documents exported, its 1 test passing (decision 516, §3). `blocksDocxXML`'s comment was corrected after it, in its words alone.
    - **The landing set,** on the orchestrator's flag *landing L107* (raised at 21:03:01 UTC), as one `Scripts/heavy.sh` call at `e9d759e9` (tree `d6170194`): `v2` at `42f7521c` with R10c's head, `8e080375` (#2172), merged in as the base the orchestrator named, and the decisions renumbered in that merge. The call waited from 21:08:39 UTC behind L104's job and ran from 21:12:57 to 21:35:01 UTC with the tree unchanged, the TEI clone at `216cdb764` throughout:
      - `swift build --target FRUSCoreKit`, 6 s, no warning;
      - `swift test`, 241 s: 40 `Test run with` lines, one per test target, 5,789 tests in 694 suites (R10c's 5,783 and this row's six), none failed (XCTest ran none);
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 68 s, with the two known residues alone: `GeneratedSummary`'s conformance (2 lines) and the AppIntents note (2);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 937 s: 9,158 tests in 1,156 suites (R10c's 9,151 and this row's seven), 9,140 passed, 17 skipped, 1 expected failure (the sync event monitor's, with its 6 known issues), none failed. The simulator was shut down after;
      - the Mac build, 57 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` at `6f075b0a` (#2172's squash, whose tree is `8e080375`'s) was merged in as `d12b9ab2`, which changes no file. After it only records changed: this bullet, #2172's Merged line, the owner's answers 222 to 224 and 227, and the session log's.
    - **For R11's notes:** an exported web page printed from a browser shows each footnote once, in the list under its document; a Word file no longer breaks its page where the printed volume's page turned; a PDF's query log reads from the top down; and in the web page an index's *See* references stay in their own index.
    - **By hand at R12:** a collection's web page printed from Safari and from Chrome, a footnote's number in the text and the note once in its list; its Word file under *Run on* in Pages and Word, no page broken mid-document; and a PDF with a long query log in Preview.
    - **Found, taken into L112 by the owner** (answers 222 to 224): with no break chosen, each document's notes print on the page after its text, measured in both engines; two tables a volume prints together are one table in Word, 219 pairs in 79 volumes; and a table's label row is an ordinary row in Word, 362 tables in 67 volumes (§3, *Found by L107, taken into L112*).
  - **Merged** as #2173, `5a9e2081`, a squash onto `6f075b0a` (#2172, R10c) at 22:12:36 UTC on 2026-12-05, from its head `51b7d443`, whose tree, `daf604a8`, it keeps; it closed #2015, #2077, #2078 and #2105. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `e9d759e9` (tree `d6170194`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L106, at its head.

- **Copy-2: the voice guide.** `.claude/rules/copy.md`, from Appendix A as the trial amends it (decision 502). The guide marks its rules a work in progress, and says that a row proposes an amendment to the owner rather than making it, each amendment being the owner's word (answer 270, decision 577).
  - **Done:** the rules file is merged, loaded by path for every file that holds user-facing strings, and Appendix A is marked adopted as a work in progress, each amendment the owner's word (answer 270, decision 577).
  - **Waits on:** Copy-2a's rulings.
  - **Owed:** `CLAUDE.md`'s budget test, if a paragraph there names the file; hygiene.
  - **Record (2026-12-07, `claude/copy-2-voice-guide`).** From `v2` at `d75f698e` (#2189, L120), in the worktree `wonderful-albattani-6c53f7`, on the owner's answer 280 ("Copy-2 only", at 01:53:36 UTC on 2026-12-07). Commits: `17941c88`, the change (the guide, `CLAUDE.md`'s bullet, decisions 588 to 590, the copy strategy and `guide_paths.py`); `99dae744`, four wording fixes to the guide after a re-read against Appendix A, with its size where 589 and the strategy's §3.1 state it; `12586b2d`, these records; `dab40fef`, the records owed after L120, at the head the landing set tested; and the landing set's record after it. Decisions 588 to 590 are the row's own choices. No app code, test, kit file or bundled file changes, and no `@Model`, CloudKit field or index version. So the landing set owes neither the kit's build nor `swift test`, and the web edition no hand-over.
    - **The guide,** `.claude/rules/copy.md`, 9,439 characters, its paths matching 710 files (588). It holds D2's six choices, Appendix A's 21 rules as the trial amended them, each with one of the owner's pairs, decision 566's rule, the copy scans and D1 (589). A session applies it to the text it writes or changes (590).
    - **`CLAUDE.md`:** one bullet of 437 characters among the conventions with no automated check; 58,622 to 59,059 characters.
    - **The copy strategy:** its status and header say Appendix A is adopted as the voice guide; §3.1 has an as-built note; Appendix A is retitled *The voice guide as adopted*, and its head says the guide holds the rules' text from 2026-12-07, each amendment the owner's word.
    - **Checks by reading:**
      - the guide's 59 quotations: 52 of their fragments are in the copy strategy or this plan word for word, the app's "the volumes you’ve downloaded" among them (decision 574 quotes it), and "1,940" is in the copy scans;
      - section drift against `d75f698e`: 0 lines in this plan and in `CLAUDE.md`; in the copy strategy, only the six opening lines of Appendix A, under its new title;
      - no new line holds either string the plan of record's test reads, the superseded status or the struck-step line; the decisions run from 499 to 590 with none repeated, and the plan's 47 headings have no duplicate.
    - **The development job,** one `Scripts/heavy.sh` call at `17941c88` (tree `6a2333a5`), before the wording fixes, 02:12:00 to 02:17:55 UTC on 2026-12-07, the tree unchanged:
      - build-for-testing from empty on the iPhone 17 under iOS 27.0: 1,304 compile steps, exit 0, the two known residues alone (4 lines of `GeneratedSummary`'s redundant conformance, 3 of the AppIntents note);
      - `CodingStandardsAuditTests` there: 68 tests in 1 suite, all passed, `guideStaysUnderItsBudget` and the plan of record's test among them;
      - the `FRUSExplorerMac` build from empty: 766 compile steps, the residues alone (4 lines and 1);
      - hygiene, 6 of 6.
    - **The landing set,** at `dab40fef` (tree `1411da58`) on `d75f698e`, 02:26:11 to 02:42:04 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing Copy-2*, the guide's wording fixes included:
      - build-for-testing on the iPhone 17 under iOS 27.0: nothing to compile since the development job's;
      - the unit target, with the app removed first: 9,329 tests in 1,180 suites, 9,311 passed, none failed, 17 skipped and 1 an expected failure. Nothing restarted, the colour-picker retry was not needed, and the row's two tests, `guideStaysUnderItsBudget` and the plan of record's, passed once each;
      - the `FRUSExplorerMac` build: nothing to compile since the development job's;
      - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the memory hub's record. The web edition is owed nothing, since no shared code changed.
  - **Merged** as #2190, `3477e9f2`, a squash onto `d75f698e` (#2189, L120) at 03:32:40 UTC on 2026-12-07, from its head `1878f485`, whose tree, `9e4f417d`, it keeps; it closed no issue. A and B passed on the pull request (B in 47 minutes), and C is skipped on pull requests; the landing set ran at `dab40fef` (tree `1411da58`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-3, at its head.

- **L108: Zotero's 503 and `Backoff`** (#2044, #2045).
  - A 503 during maintenance carries a `Retry-After` and is waited, not reported as an unexpected error.
  - A `Backoff` on a 429 or a 5xx sets the account's next deadline, as on a 2xx.
  - **Files:** `FRUSCoreKit/Zotero/ZoteroAPIClient.swift` (`checkStatus`), with L41's and L64's tests.
  - **Owed:** `swift test`; the web hand-over.
  - **Record (2026-12-05, `claude/l108-zotero-retry`).** From `v2` at `6f075b0a` (R10c, #2172), in the worktree `hopeful-mahavira-f54813`. Commits: `f35b5b5e` (shown first), `b3158af0` (the fix), `532e0bd4` (the row's decisions and the amendment log's bullet), `9957fc5c` and `8125160e` (the runs' records), `4238b276` and `f1018648` (the landing base, below), `12eb3cb3` (`v2` at the head) and these records. Decisions 532 to 534 are the row's own choices (§2). Kit code changed, so the landing set owes `swift build --target FRUSCoreKit` and `swift test`, and the web edition a hand-over after the merge. No index version, no `@Model` or CloudKit field, no bundled file. Nothing was sent to Zotero: every test answers through a stand-in.
    - **Zotero's documentation,** read 2026-12-05: a `Backoff` "can be included in any response, including successful ones", and a `Retry-After` comes with a 503 "when the server is undergoing maintenance" (*Basics*, *Rate Limiting*). A write token is kept for a request that succeeded, and "If a request fails, the write token will not be stored" (*Write Requests*).
    - **Shown first** (decision 183), at `f35b5b5e`: four tests in L41's `ZoteroRetryWaitTests` (the suite's 1.2).
      - #2044: `maintenanceWaitedOut`, a 503 with `Retry-After: 5` to every attempt, which must wait 5 s three times and send four; and `maintenanceThenWrite`, a 503 with `Retry-After: 2` and then a success, which must wait 2 s and write the item.
      - #2045: `backoffOnARetriedRefusal`, a 429 with `Retry-After: 1` and `Backoff: 5`, whose retry must wait 1 s and then the 4 s left of the pause; and `backoffOnARefusalHoldsTheNextSend`, over five refusals that stop a send, each with `Backoff: 5` (a 429 past the longest wait, a 500, a 502, a 503 with no `Retry-After` and a 403), where the next send, 2 s later by a new client, must wait the 3 s left.
      - **On `v2`'s client:** `swift test --filter ZoteroRetryWaitTests` at `f35b5b5e`, from a detached worktree so that the queued job tested `v2`'s client, 6 December 02:28:25 to 02:30:32 UTC, with its build from empty (115 s). 30 tests in 1 suite: the four failed with 11 issues, and the suite's other 26 passed. `maintenanceWaitedOut` failed on its three waits and its four requests (2 issues), `maintenanceThenWrite` on its wait, its item and its two requests (3), `backoffOnARetriedRefusal` on its waits, `[1, 4]` (1), and `backoffOnARefusalHoldsTheNextSend` in each of its five cases, on the events the next send must show, the pause's status and its 3 s wait among them (5); its item and its two requests held.
    - **The fix** (decisions 532 to 534):
      - `ZoteroAPIError.unavailable(retryAfter:)` (`ZoteroAPIModels` 1.3): a 503 with a `Retry-After`, its seconds read as a 429's are. It says *Zotero is down for maintenance. Try again later.* A 503 with none stays `http(503)`.
      - `ZoteroAPIClient` (1.5): `checkStatus` throws it; `exchange` waits it out as it does a 429, within the same three retries and the same minute, saying *Zotero is down for maintenance: trying again in 30 seconds…* before each wait; and it reads an answer's `Backoff` before its status, so a refusal's pause sets the account's deadline as a success's does.
      - A write Zotero took though it answered the 503 (decision 533): a 412 on the retry, once a maintenance wait has run, is a private marker, `EarlierAttemptTaken`. `send` settles that write through L64's finish path and goes on, three times in a send at most; a fourth stops the send as `http(412)`, with the write in flight for a finish.
      - `isRefusal(_:)` is unchanged: `unavailable` falls to its default, so a stop on one keeps the write in flight.
    - **Tests:** 15 in `ZoteroRetryWaitTests`, the four above and eleven more, over the bounds, the unusable `Retry-After`s, a 503 with none, the retries a 429 and a 503 share, the reports and their copy, the account, and a `Backoff` beside a `Retry-After`; and 5 in L64's `ZoteroSendResumeTests` (its 1.2), whose stand-in can now take a write and answer it with a status, and refuse with headers.
    - **What a reader sees** (read from the code and the tests, not seen against Zotero): during Zotero's maintenance a send says *Zotero is down for maintenance: trying again in 30 seconds…* and goes on, where it stopped at once with *Zotero returned an unexpected error (HTTP 503).*; a maintenance that outlasts a minute, or three waits, stops it with *Zotero is down for maintenance. Try again later.*, which connecting an account says too; and a pause Zotero asks for as it turns a request away holds the app's next request to Zotero. The Share tile's paragraph in both manuals says so. `08-Reading-Research-Collections.md` gains three blocks and re-points seven (633 blocks), with the amendment log's bullet.
    - **Found:** §3, *Found by L108*.
    - **Runs,** each its own `Scripts/heavy.sh` call under the side-row loop:
      - **The unit target's suites the row touches,** at `532e0bd4` (tree `9084eebc`), on the iPhone 17 under iOS 27.0, 22:47:50 to 22:55:55 UTC, 485 s with the build from empty: 14 suites, 203 tests (530 runs with the parameterized cases), none failed or skipped. L41's suite ran 41 (26 and the row's 15), L64's 26 (21 and the row's 5), the progress store's 8, the host's 6 and the four model suites 10; `EditableContentKeyTests` 21, `ResearchGuideCoverageTests` 4, `CodingStandardsAuditTests` 67, the two boundary suites 13 and 5, and `AppSourceTreeTests` 2. The log's warnings were the two known residues alone.
      - **The kit build and `swift test`,** at `532e0bd4` (tree `9084eebc`), 6 December 02:23:28 to 02:28:25 UTC. `swift build --target FRUSCoreKit` exited 0 in 18 s with no warning line. `swift test` exited 0 in 279 s: 40 `Test run with` lines, one per test target, 5,803 tests in 694 suites, none failed. `FRUSCoreKitTests` ran 3,693 tests in 456 suites, each of the row's 20 once and passed (the parameterized ones with 4, 4, 5, 5 and 4 cases). The log's 12 warning lines are six diagnostics, each printed twice, in five generator files the row doesn't touch.
      - **Each part of the fix taken out alone,** at `532e0bd4` in the control's worktree, 6 December 02:43:45 to 02:44:56 UTC, with `swift test --filter 'ZoteroSendResumeTests|ZoteroRetryWaitTests'` each time. As committed, 67 tests in 2 suites passed.
        - With `send`'s go-around never taken (`takenSettled < 0`), 4 failed with 7 issues: `aBatchTakenThoughAnswered503`, `aCollectionTakenThoughAnswered503`, `notesTakenThoughAnswered503` and `aFourthTakenWriteStopsTheSend`.
        - With the 412 after a maintenance wait read as the refusal it otherwise is, the same four failed, with 4 issues.
        - With `unavailable` a refusal in `isRefusal(_:)`, 1 failed with 2 issues: `aLongMaintenanceStopsWithTheWriteInFlight`.
        - The worktree was left clean.
    - **The landing set,** on the orchestrator's flag *landing L108* (raised at 02:46:35 UTC), as one `Scripts/heavy.sh` call at `f1018648` (tree `981abb83`). That commit is the base the orchestrator named: `v2` at `85cbd31b` (#2177, L115) merged in as `4238b276`, then L109's pushed head `5a7389ef` (tree `8abc41c7`) merged after it, where this row's decisions are renumbered 532 to 534. Both merges conflicted in the plan and the amendment log alone, and each was resolved with both sides' lines, the earlier rows' first. Every EditableContent range still held its key on the merged tree (1,806 ranged blocks, read by a port of the gate). It ran from 02:49:46 to 03:14:26 UTC, with the tree unchanged and the clone at `e971439bc`:
      - the kit build, 9 s, with no warning line;
      - `swift test`, 241 s: 40 `Test run with` lines, 5,836 tests in 698 suites, none failed, each of the row's 20 once;
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 201 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (3);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 957 s: 9,235 tests in 1,169 suites (L109's 9,215 and this row's 20, in suites that were there), 9,217 passed, 17 skipped, 1 expected failure (`SyncEventMonitorTests`' six known issues, #1606), none failed, each of the row's 20 once. #1360's colour-picker test needed no second run, and the simulator was shut down after;
      - the Mac build (Debug, unsigned), 55 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` at `90ca5d11` (#2178's squash, whose tree is L109's head `5a7389ef`'s) was merged in as `12eb3cb3`, which changes no file. The normal merge conflicted in the plan and the amendment log, which were taken from the merge over `5a7389ef`, the head this branch had merged: its tree is the tested tree. After the landing set only records changed: this bullet, #2178's Merged line and the session log.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the PR (kit code changed), and the memory hub's record.
  - **Merged** as #2179, `502ee476`, a squash onto `90ca5d11` (#2178, L109) at 04:03:20 UTC on 2026-12-06, from its head `908c1562`, whose tree, `70b4c3d2`, it keeps; it closed #2044 and #2045. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `f1018648` (tree `981abb83`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L105, at its head.

- **L109: the reader's rail under Read, and the Collections inspector** (#2043, #2084; the 2026-11-25 plan's §5, *Found by L84*).
  - **#2043:** under *Open Documents In: Read*, returning to a reader's tab applies the setting again and closes a rail the reader opened (measured once, on an iPad Pro 13-inch (M5) under iOS 27.2). In `DocumentView.swift`, the `.task(id:)`.
  - **#2084:** a document's *Title override* field shows and speaks the exporters' italic marks in its placeholder, and has no label (`CollectionEntryInspector.derivedTitlePlaceholder`; `CitationPlainText.plain`).
  - **L84's finding:** on the Mac, the inspector column's *Done* closes the whole Collections window (`CollectionEntryInspector.inspectorList`'s `dismiss()`).
  - **Files:** `FRUSExplorer/DocumentView/DocumentView.swift`, `FRUSExplorer/Collections/CollectionEntryInspector.swift`.
  - **Owed:** the Mac's *Done* walked in the check copy; VoiceOver on the field, at R12.
  - **Record (2026-12-05, `claude/l109-rail-inspector`).** From `v2` at `5a9e2081` (L107, #2173), in the worktree `magical-dijkstra-86bc0c`, beside L108. Commits: `80f954ba` (the gaps' tests alone, decision 183), `8ea053b5` (the fixes, their tests, the manuals and EditableContent), and the records after them. Decisions 528 to 531 are the owner's answer 230 and the row's own choices, drafted from 524 and renumbered at the landing base, after Copy-1's 524 and L115's 525 to 527.
    - **The Mac's *Done* is not walked here: it is owed to R12** (the owner's answer 231, "Land without it", at about 22:42 UTC). Computer use could not be granted the check copy over Remote Control, where the copy's name is the installed app's. No test sees the Mac's window stay open: no test target runs on macOS, and `MacInspectorColumnDoneScanTests` reads the source.
    - **Shown first** (decision 183), as job 1: `v2` at `5a9e2081` built from empty in a detached worktree, with the branch's two UI test files and `MacChromeHonestyTests.swift` copied in, from 18:20 to 18:38 EST:
      - **L84's finding:** `MacInspectorColumnDoneScanTests` failed both its tests (Swift Testing's count; XCTest's line reads 0): the manager's call gives the column no close that clears its entry (`MacChromeHonestyTests.swift:1247`), and the list's *Done* has no branch but `dismiss()` (`:1259`).
      - **#2084:** the facts suite's new test failed on the iPhone 17 (66 s) and the iPad Pro 13-inch (M5) (133 s), both under iOS 27.0, at its placeholder check (`CollectionEditorTitleTests.swift:2906`), after its wait for the citation had passed: the placeholder read `_Foreign Relations of the United States_, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges, ed. Charles S. Sampson (Washington, D.C.: Government Printing Office, 1996), Document 1.` The suite stops a test at its first failure, so the label's check, after it, was not reached on the base.
      - **#2043:** the rail suite's new test failed on the iPad Pro 13-inch (M5) under iOS 27.2, in Windowed Apps (245 s), at its verdict (`ResearchReadingStaysInTabTests.swift:1956`): the window was wide enough not to skip, the document opened under Read without its rail, its toggle opened the rail, and after Search and Browse again the rail was closed.
      - **Back on the Mac,** read in a scratch SwiftUI app (decision 528): no gap. A covered view's task does not run again on Back, nor at the choice of a window's tab, so `MacDocumentView` applied the setting once per pushed document already.
    - **The fixes:**
      - **#2043** (`DocumentView` 3.21, its ledger's doc 1.1; `BrowserViewModel` 1.17; `BrowserView` 2.25): the reader's per-open task applies *Open Documents In* at an open alone (`ReaderStart`, `readerStart(builtAgain:openedHere:document:arrivedByBack:)` and `railSetting(for:isPhone:start:)`). A run for the document the reader last ran for (`openedHere`) is a return, and so is one that Browse's two-pane layout marks as Back's (`arrivedByBack`, from `pathWentBack`). L37's rebuild is unchanged, and an iPhone still closes the rail at every start (#404).
      - **#2084** (`CollectionEntryInspector` 1.22): the placeholder is `titlePlaceholder(citation:volumeTitle:volumeId:documentId:)`, the citation through `CitationPlainText.plain`, and the field is named *Title override* (decision 530). `CitationPlainText` is the kit's, called from the app, so no kit code changed.
      - **L84's finding** (`CollectionEntryInspector` 1.22, `MacCollectionManagerView` 1.37): the Mac's column is given `onCloseColumn`, `{ inspectedEntryId = nil }`, and the list's Done calls it before `dismiss()` (decision 529).
    - **The tests:**
      - `RailThroughRebuildTests` (1.1, 14 tests): the rail's rule takes the start; a first run and another document are opens; a run for the reader's own document is a return, and so is a document Back went to; a rebuild is a rebuild whatever else is true.
      - `BrowsePathWentBackTests` (5 tests): Back went back and an open did not; a page turn did not; a breadcrumb's truncation did; a write of the same path changes nothing; another shorter path did not.
      - `TitleOverridePlaceholderTests` (2 tests): each style's citation, from the manifest's `frus1952-54v01p1` d41, comes without its marks and loses nothing else; without a citation the placeholder names the volume and the document.
      - `MacInspectorColumnDoneScanTests` (2 tests): the Mac's column is given a close that clears its entry, and the list's Done calls the column's close before it dismisses anything.
      - `CollectionFactsAccessibilityTests.testTheDocumentsTitleOverrideSpeaksItsNameAndAPlainPlaceholder` (1.2) and `RailAtCompactWidthTests.testUnderReadReturningToTheReadersTabKeepsTheRail` (1.4).
    - **The manuals:** the iOS manual's §4.4 says the setting applies only as a document opens, and Back or a return to its tab leaves the rail as you left it; the macOS manual's inspector paragraph says **Done** closes it.
    - **EditableContent:** 44 ranges re-pointed, 40 in `08-Reading-Research-Collections.md` and 4 in `09-Settings-and-App.md`, and the Amendment Log's bullet. No block's text changes.
    - **The runbook and the rules:** the two suites' entries in `Planning/UI-Test-Destinations-Runbook.md` and their rows in `.claude/rules/ui-tests.md`.
    - **Development checks** (jobs 2 and 3, at `8ea053b5`, in this worktree's own build folder):
      - build-for-testing on the iPhone 17 under 27.0, with no warning but the known `GeneratedSummary` one;
      - the twelve unit suites the change touches, by `-only-testing`: 183 tests in 12 suites passed (103 s), `CodingStandardsAuditTests` and `EditableContentKeyTests` among them;
      - `CollectionFactsAccessibilityTests`: 3 passed on the iPhone 17 (470, 108 and 50 s) and on the iPad Pro 13-inch (M5) (517, 119 and 46 s), both under 27.0;
      - job 2 was stopped there at the orchestrator's word, for L115's walk at the Mac, and job 3 ran the rest from the same build: `RailAtCompactWidthTests`' new test (207 s), L37's Read test (253 s) and L19's toggle test (202 s) passed on the iPad Pro 13-inch (M5) under 27.2, none skipped;
      - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned): succeeded, with no warning but the known `GeneratedSummary` one;
      - `Scripts/check_repo_hygiene.py`: 6 of 6.
    - **By hand at R12:**
      - **The Mac** (answer 231), on the first build with L109: in the Collections window, a document row's **Configure**, then the inspector's **Done**: the column closes, and the window stays open with the collection in it. Before L109 the window closed.
      - **VoiceOver** on an iPhone and an iPad: a document's *Title override* reads *Title override*, then its placeholder, the citation with no underscores.
      - **Back under Read,** on an iPad and on the Mac: a document whose text links to another, the link followed, the second document's rail opened, then Back: the rail stays open on the first.
    - **The landing set,** on the orchestrator's flag *landing L109* (raised at 01:14 UTC), as one `Scripts/heavy.sh` call at `767a1f32` (tree `06eaa632`). That commit is the base the orchestrator named: `v2` at `cbab5b34` (#2176, Copy-1) merged in as `b5af6cb3`, then L115's tested head `3dfbb6e6` (tree `8fd1e724`) merged after it, where L109's decisions are renumbered 528 to 531; every EditableContent range still held its key on the merged tree (1,803 ranged blocks). It ran from 01:35:15 to 01:58:21 UTC, after L115's set, with the tree unchanged:
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 200 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (2);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 939 s: 9,215 tests in 1,169 suites (L115's 9,202 and this row's thirteen, in three new suites), 9,197 passed, 17 skipped, 1 expected failure (`SyncDiagnosticsEntryTests`' six known issues, #1606), none failed. The simulator was shut down after;
      - the Mac build (DirectDistribution, unsigned, on job 3's build folder), 233 s, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      No package input changed, so no `swift test` was owed.

      At the head `v2` at `85cbd31b` (#2177's squash, whose tree is L115's head `535e70a4`'s) was merged in as `8d78c74b`. That head had gained records after the tested commit this branch holds, so each of the two conflicted records, the plan and the session log, was merged over `3dfbb6e6`: against the tested commit it adds what L115's head added after its test, and against `v2` it adds L109's lines alone. After the landing set only records changed: this bullet, #2177's Merged line and the session log's.
    - **Owed after the merge:** the memory hub's record. No web hand-over: no shared code changed.
  - **Merged** as #2178, `90ca5d11`, a squash onto `85cbd31b` (#2177, L115) at 03:02:00 UTC on 2026-12-06, from its head `5a7389ef`, whose tree, `8abc41c7`, it keeps; it closed #2043 and #2084. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `767a1f32` (tree `06eaa632`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L108, at its head.

- **L115: a Mac list's first scroll reaches its end** (#2088; the owner took it on 2026-12-05, "Take it": answer 219).
  - **The defect:** a Mac `List` counts a row it has not drawn as 24 pt, and measures the row only when it draws it. A first drag of the scroll bar to its foot stops where that estimate ends, and the last rows stay out of sight until a second scroll. L38 saw it on the Berlin crisis subject sheet: 51 pt short, with the area door under the Done bar. L115's harness, with the sheet's shape, measured 38 pt short with six two-line volumes, 236 pt with twelve and 500 pt with sixty. A grouped `Form` ended where it should.
  - **The fix:** `measuresLastRows()`, the first modifier of each of the 109 `List`s the Mac compiles, in 72 files. A view behind the list has the list's table measure the rows a scroll to the end lands among, before the reader scrolls (decisions 525 to 527).
  - **Shown first** by `MacListLastRowsSourceTests`, failing on all 109 before the modifier went on them.
  - **Files:** `FRUSExplorer/Theme/FRUSTheme.swift`; each Mac `List`'s closing line; `FRUSExplorerTests/ToolbarAccessibilityAuditTests.swift`.
  - **Walked** in the check copy at `2296d381` with the owner at the Mac, 2026-12-05. One drag of the scroll bar to its foot reached the end of three lists, and a second scroll moved nothing:
    - the Berlin crisis sheet: its six volumes, *Show all 76 volumes* and the footer all sat above the Done bar;
    - the Subject Index's 491 subjects;
    - the same list filtered to *war*.
  - **Record (2026-12-05, `claude/l115-mac-list-scroll`).** From `v2` at `12a07bcf` (#2175, L104), in the worktree `cranky-wright-7b65e3`. Commits: `7a933b41` (the modifier and the scan), `2296d381` (the 109 lists), `0fa1aa02` (the comments say what was measured) and `4dfb5210` (the records). `v2` was merged in at `cbab5b34` (#2176, Copy-1) as `3dfbb6e6`, which conflicted in the plan and the session log alone: each was taken from `v2`, with this row's lines put back after Copy-1's and its decisions renumbered 525 to 527.
    - **Runs**, as development jobs on the heavy lock: the scan twice in one call (109 of 109 lists failed it before the change, and it passed after); the Mac build (DirectDistribution), with the two known residues; hygiene, 6 of 6. The harness built and ran outside the lock, about 5 s a build.
    - **The landing set,** one `Scripts/heavy.sh` call at `3dfbb6e6` (tree `8fd1e724`), 01:13:19 to 01:34:00 UTC, under the orchestrator's flag *landing L115* (raised at 00:58:02 UTC), the tree unchanged during it:
      - build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known residues;
      - the unit target there, the app removed first and the TEI mirror set: 9,202 tests in 1,166 suites, 9,184 passed, 17 skipped and 1 expected failure (`SyncDiagnosticsEntryTests`' six known issues), none failed, and #1360's colour-picker test needed no second run. Copy-1's set ran 9,199 tests in 1,165 suites at `b50fa6e6`; this row adds one suite of three, `MacListLastRowsSourceTests`, which passed with its census's 10 cases;
      - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned, as the dev job built it), with the two known residues;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      After the landing set only records changed: this bullet, #2176's Merged line and the session log's checks.
    - **Owed after the merge:** the memory hub's record. No web hand-over: no shared code changed.
  - **Merged** as #2177, `85cbd31b`, a squash onto `cbab5b34` (#2176, Copy-1) at 02:28:10 UTC on 2026-12-06, from its head `535e70a4`, whose tree, `85609cb3`, it keeps; it closed #2088. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `3dfbb6e6` (tree `8fd1e724`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L109, at its head.

- **L114: the cross-reference graph's archival nodes, and a store read that fails** (#2081, #2083). The owner took #2081 as a row, placed after L109 with the fixes of what is broken (answer 217, "Take it as a row", at 20:38:47 UTC), and folded #2083 into it (answer 218, "Take it", at 20:42:47 UTC). Both stood in §3's *Not in 1.1* row.
  - **#2081:** a network of 21 nodes or fewer with nothing two hops out is laid out by `standardLayout`, whose three columns place no archival unit or class: d16 of `frus1952-54v02p1` at one hop draws none of its four units. At three hops the timeline parks d16's 81 archival nodes in columns that cover the axis from about 1955 to its end, over the dated documents drawn there; and under a brushed range it parks the archival nodes of documents the range hides. In `CrossReferenceGraphViewModel.rerunLayout` and `CrossReferenceGraphDisplay.timelineLayout`.
  - **#2083:** `CrossReferenceStore`'s batch reads loop `while sqlite3_step(stmt) == SQLITE_ROW`, so a step that fails (the file locked past the store's five seconds, a page that cannot be read) returns what was read so far, with no error. The fix reports a failed step instead.
  - **Files:** `FRUSExplorer/CrossReference/CrossReferenceGraphViewModel.swift` and `CrossReferenceGraphView.swift`; `FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift` and `CrossReferenceStore.swift`.
  - **Owed:** `swift test`; the manuals where they describe the layouts; the graph seen on the iPad; the web hand-over. A walk of the timeline on the Mac goes to R12 if the row cannot make it (answer 231's precedent).
  - **By hand (R12):** on the Mac, in the check copy, the graph's window on d16 of `frus1952-54v02p1`:
    - Network at one hop draws the four teal units, each on its line to its document.
    - Timeline at three hops, at the window's default size and widened, ends the axis and its dates before the Undated column.
    - A range dragged across the strip hides the teal nodes of the documents it hides, and the clear button brings them back.
    - The row saw the same on the iPad simulator, not on the Mac.
  - **Record (2026-12-05 and 06, `claude/l114-xref-archival`).** From `v2` at `351bea22` (L106, #2174). The work began in a second worktree on `claude/l114-dev`, whose commits this branch carries, and `v2` at `12a07bcf` (L104, #2175) was merged in at `6a5469dc`. Commits:
    - `c382e882`: the tests, shown first;
    - `661f8bda`: the fixes, with the manuals and 40 EditableContent ranges;
    - `c372cf70`: this row, its brief, decisions 539 to 542 and §3's finding;
    - `b5d7e1f6`: three assertions bound to a local first;
    - `09253466`: d16's figures after the fix;
    - then this record.
    - **Shown first** (decision 183), the tests alone at `c382e882`:
      - **The kit,** through `swift test --filter` over the two new suites and a throwaway measurement, in one `Scripts/heavy.sh` call (01:58:38 to 02:00:39 UTC on 2026-12-06): 6 tests in 3 suites, 14 issues.
        - Both tests in `TimelineArchivalNodeTests` failed. In `undatedColumnStandsClearOfTheDates`, over 36 archival nodes and 13 dated documents, the band's leading discs reached the last date's disc; in `brushedRangeHidesTheArchivalNodesOfHiddenDocuments`, 10 archival nodes were parked beside hidden documents.
        - All three tests in `CrossReferenceStoreFailedStepTests` failed: a page made unreadable partway through a scan, a write lock held past the store's five seconds, and a read of the store's source for a loop of its own.
        - The measurement passed. It ran over the kept full index and wrote d16's figures in decisions 540 and 541, and it was never committed.
      - **The app,** built for testing on the iPhone 17 under iOS 27.0 with the two known residues alone (217 s), then `CrossReferenceGraphTests` and the two kit suites by type (02:16:28 to 02:21:22 UTC): 29 tests in 3 suites, 15 issues.
        - `CrossReferenceGraphTests.smallNetworkDrawsItsArchivalNodes` failed: in a network of six documents, the three columns gave its three archival nodes (two units and a central-file class) no point.
        - The suite's other 23 tests passed, and the kit's five failed again.
        - The app half waited for space. The kit half's `swift test` left the Mac at 38 GB free, under the floor of 40, and the app half ran once the orchestrator found room (02:14 UTC).
    - **The fixes.**
      - **A small network** (app, `CrossReferenceGraphViewModel.rerunLayout`; decision 539): a network that draws a unit or a class (`terminatesWalk`) takes the force-directed layout at any size, as a network with a node two hops out has done since #1764.
      - **The Undated band** (kit, `CrossReferenceGraphDisplay.undatedBand(count:canvasWidth:canvasHeight:)`; decision 540):
        - The columns stand as before: the first 44 pt in, rows 52 pt apart and columns 46 pt apart.
        - The plot's trailing margin is 96 pt plus the band's width past its first column, so the last date stands 52 pt short of the band.
        - The columns past the first take at most half the width the plot has beside one column (`max(W − 56 − 96, 1) / 2`). Past that, rows and columns close to 32 pt; past that again, the columns share the half evenly.
        - `timelineLayout` takes the edges and returns `axisEndX`, 32 pt past the last date, where `CrossReferenceGraphView` ends the axis's line. `dateClusteredDisplay` takes the canvas's height.
        - With one column, every point and tick is as it was.
      - **A brushed range** (kit, `CrossReferenceGraphDisplay.undatedNodes(nodes:edges:dateValues:domain:)`; decision 541): an archival node parks only while a node at the other end of one of its edges is drawn, either dated within the range or parked itself.
      - **A failed read** (kit, `CrossReferenceStore.step(_:)`; decision 542): each of the store's 20 reads steps through one call, which returns a row or the statement's end, or throws `CrossReferenceError.queryFailed` with SQLite's message.
    - **Tests.**
      - The kit's `TimelineArchivalNodeTests` (6 tests): the two shown first; the axis's line past the last date and short of the band; one column, drawn as before; an iPhone's canvas, where the band takes at most half the plot; and date clusters, which change nothing in the band.
      - The kit's `CrossReferenceStoreFailedStepTests` (3 tests).
      - The app's `CrossReferenceGraphTests.smallNetworkDrawsItsArchivalNodes`, inside `#if !SWIFT_PACKAGE`.
      - `CrossReferenceHostTests` passes the new arguments.
      - Three assertions did not compile at first, because Swift Testing's macros take two forms apart: an optional chain in a `#require`'s receiver, and a key path passed to `contains(where:)` in an `#expect`. Each is now bound to a local first (`b5d7e1f6`).
    - **Development checks** at `b5d7e1f6` (tree `4876dbac`), each in one `Scripts/heavy.sh` call:
      - **02:30:32 to 02:37:36 UTC:**
        - `swift build --target FRUSCoreKit`, no warning;
        - build-for-testing on the iPhone 17 under iOS 27.0, incremental, with the AppIntents note alone;
        - 21 suites by type, 189 tests, all passed: `CrossReferenceGraphTests`, `CentralFileClassNodeTests`, `VolumeConnectionHoverSelectionTests`, `VolumeConnectionGraphRecentreTests`, `VolumeConnectionLabelTests`, `CrossReferenceGraphHelpTests`, `NetworkAtThreeHopsTests`, `CrossReferenceGraphCaptureTests`, `TimelineArchivalNodeTests`, `CrossReferenceHostTests`, `CrossReferenceStoreTests`, `WholeVolumeReferenceRowTests`, `UndatedEndpointTests`, `CrossReferenceStoreFailedStepTests`, `ReduceMotionTests`, `CollectionExportParityTests`, `ResearchRowHeadsTests`, `UITestCrossReferenceMatrixSeederTests`, `PrintedDocumentNumberExportTests`, `DocumentsCitedGapTests` and `EditableContentKeyTests`.
        - That call's `swift test` crashed in the throwaway measurement, which formatted a band that a range had emptied (`Int(.nan)`). Swift Testing runs a target's suites in one process, so the trap stopped the whole target.
      - **02:40:28 to 02:43:45 UTC:** the whole of `swift test`, 40 `Test run with` lines, 5,813 tests in 699 suites, none failed. That is L104's landing set's 5,803 in 696, this row's 9 in 2, and the measurement's 1.
      - `Scripts/check_repo_hygiene.py`: 6 of 6.
    - **On the iPad** (one `Scripts/heavy.sh` call, 03:50:08 to 03:56:21 UTC): the iPad Pro 13-inch (M5) simulator under iOS 27.2, with the build of `b5d7e1f6` and the 27 volumes that d16's three-hop graph reaches indexed on it. d16's graph was opened from the reader's Research rail, as a sheet. The positions below were read off its screenshots.
      - **Network, one hop:** the eleven documents and four teal units, each unit on its line to its document, laid out by the springs.
      - **Timeline, one hop:** its one Undated column, as before.
      - **Timeline, three hops:**
        - at the sheet's 1,032 pt, the 81 teal nodes in five columns from x 804, the last date at x 752, and the axis's line ending at x 784;
        - with the details pane open (711 pt), five columns from x 483 and the last dates at x 431;
        - in a window about 899 pt wide, the same.
      - **A range:** dragged across the strip from March 1948 to early 1953, it left 37 teal nodes in two columns, and the clear button brought the five columns back.
      - **Not reached:** a canvas under about 520 pt, where d16's five columns close up. The 402 pt figures in decision 540 are the measurement's.
    - **The manuals:** the iOS and macOS manuals' *Layouts* paragraph says that the Undated column stands at the right with the teal nodes, that the axis ends before it, and that a zoomed range hides the teal nodes of the documents outside it.
    - **EditableContent:** no block's text changes. 40 ranges are re-pointed, with the Amendment Log's bullet: 22 in `05-Analytics.md` citing `CrossReferenceGraphDisplay.swift`, and 18 in `05-Analytics.md` and `08-Reading-Research-Collections.md` citing `CrossReferenceGraphView.swift`.
    - **Found** (§3, *Found by L114, taken into Copy-6m*): the graph's error state shows the store's type name and SQLite's message. This was read from the code, not seen. The owner put it into Copy-6m (answer 255).
    - **The landing set,** on the orchestrator's flag *landing L114* (raised at 04:02:50 UTC), as one `Scripts/heavy.sh` call at `e7c9c2fb` (tree `c9d15eb8`). That commit is the base the orchestrator named: `v2` at `502ee476` (#2179, L108) merged in as `1502922c`, then Copy-1b's tested commit `bbba4e89` (tree `7752695d`, which holds L105's tested head `f8a40232` and #2179's head `908c1562`) merged after it as `daba4924`, with this row's decisions renumbered 539 to 542 in `e7c9c2fb`. Both merges conflicted in the plan, the session log and the amendment log alone, and each was resolved with both sides' lines, the earlier rows' first. Every EditableContent range still held its key on the merged tree (1,807 ranged blocks, read by a port of the gate, which had read a dry merge of `bbba4e89` the same before it was made). It ran from 04:26:06 to 04:50:38 UTC, with the tree unchanged and the clone at `e971439bc`:
      - the kit build, 8 s, with no warning line;
      - `swift test`, 243 s: 40 `Test run with` lines, 5,889 tests in 703 suites (Copy-1b's 5,880 in 701, and this row's 9 in its two new suites), none failed, each of the row's 9 once;
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 198 s, with the two known residues alone: `GeneratedSummary`'s conformance (4 lines) and the AppIntents note (3);
      - the full unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 950 s: 9,263 tests in 1,172 suites (Copy-1b's 9,253 in 1,170, and this row's 10: the nine and `CrossReferenceGraphTests.smallNetworkDrawsItsArchivalNodes`), 9,245 passed, 17 skipped, 1 expected failure (`SyncEventMonitorTests`' six known issues, #1606), none failed, each of the row's 10 once. #1360's colour-picker test needed no second run, and the simulator was shut down after;
      - the Mac build (Debug, unsigned), this worktree's first, 57 s for 766 Swift files, with the residues alone (4 lines and 1);
      - `Scripts/check_repo_hygiene.py`, 6 of 6;
      - then, in the same call (04:50:38 to 04:54:32 UTC), the shared iPad Pro 13-inch simulator's FRUS Explorer window put back to the full screen. After the simulator's boot the app came up in a window filling the screen, 1,032 by 1,376 pt; the d16 reader window this row's check had opened and narrowed to about 899 pt, among the app's hidden windows since, was closed from the app's window overview.

      At the head `v2` at `b1c42875` (#2181's squash, whose tree is Copy-1b's head `2d6dc081`'s, onto #2180's `65366768`, whose tree is L105's head `4ca22a60`'s) was merged in as `06bf21b9`, which changes no file of the tested tree's outside `Planning/`. The normal merge conflicted in the amendment log, the plan and the session log, where L105's and Copy-1b's records had reached this branch twice, through their tested commits and through their squashes. The amendment log is this branch's, which holds every line of `v2`'s and this row's bullet after them. The plan and the session log take `v2`'s side in each region of L105's and Copy-1b's text, with this row's own blocks after theirs; §4's bullet keeps both changes to it, L105's, which took L76's d322 range out, and this row's, which took #2081 and #2083 out. After the landing set only records changed: the owner's answer 254 (decisions 539 to 542 kept) and answer 255 (the finding into Copy-6m), this bullet, #2181's Merged line in Copy-1b's entry and the session log.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the PR (kit code changed), and the memory hub's record.
  - **Merged** as #2182, `3b00bfe2`, a squash onto `b1c42875` (#2181, Copy-1b) at 06:32:00 UTC on 2026-12-06, from its head `43f75f06`, whose tree, `ae25f27f`, it keeps; it closed #2081 and #2083. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `e7c9c2fb` (tree `c9d15eb8`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L116, at its head.

- **L117: a Chronology bar answers for its own bucket, and the word cloud's disk cache knows the index's files** (§3, *Found by L106*: (d) on the owner's answer 225, "Take it", at 21:25:05 UTC, and (c) on answer 226, "Into L117", at 21:26:49 UTC, on 2026-12-05; and §3, *Found by L117*: both on answer 242, "fold both into L117", at 03:20 UTC on 2026-12-06).
  - **(d):** a tap or a click on a bar of Chronology's chart, and the Mac's hover, picked the bucket whose first moment was nearest the point (`ChronologyView.bucket(near:proxy:geo:)`). A bar is drawn over its bucket's whole slot, so past the bar's middle the next bucket's first moment was nearer. The list scrolled to the next section, and the magnifier showed the next bucket's breakdown.
  - **(c):** the word cloud's disk cache knew the index by `documentCacheCount()` alone. An index changed to as many documents built the key of the index before it: a volume removed and another of as many documents indexed, or a volume indexed again from a correction that keeps its count. The series' cloud, read from disk in a later launch, then gave the old index's words.
  - **The magnifier** (answer 242): on the Mac, the hover's card was centred on the bucket's first moment, the start of the bar's slot, so its middle stood over the bar's left edge.
  - **The kept count** (answer 242): a cloud kept on disk read the index's fingerprint for its key after its caller had read the documents. A store pass that finished in between had the documents from before it counted and kept under the index after it, and a later launch's cloud was read from that.
  - **Files:** `FRUSExplorer/Chronology/ChronologyViewModel.swift` and `ChronologyView.swift`; `FRUSExplorer/Analytics/WordCloud/WordCloudDiskCache.swift`, `WordFrequencyService.swift` and `WordCloudLoader.swift`; doc comments in the kit's `IndexingPipeline.swift`, `WordCloudCount.swift` and `WordCloudScope.swift`.
  - **Owed:** each defect shown first (decision 183); `swift build --target FRUSCoreKit`, `swift test` and the web hand-over, since kit files change; the EditableContent ranges the change moves.
  - **Record (2026-12-05 and 2026-12-06, `claude/l117-chronology-cloud`).** From `v2` at `85cbd31b` (#2177, L115), in the worktree `zealous-satoshi-363db3`, while L109 landed. Commits: `1bda13d5` ((d) shown first), `5f749462` ((c) shown first), `7e85ec80` (both fixes, the kit's doc comments and the EditableContent re-point), `33e79463` (`v2` at `90ca5d11`, #2178, L109, merged in, the Amendment Log's two bullets kept with L109's first), `fdbf0ae0` (the first records), `a0e7ed12` (the magnifier and the kept count shown first), `ed3f92fa` (their fixes), and these records. Decisions 545 and 546 are the row's own choices, and 547 and 548 the owner's answer 242 with the row's choice of each fix. No stop was met: nothing is stored, and no index version or CloudKit field changes. The evidence relies on no walk in the check copy.
    - **The fixes:**
      - **(d)** (`ChronologyViewModel` 1.18 and 1.19, `ChronologyView` 1.13): the screen's rule moved unchanged to the view model as `chartBucket(at:)`, then picks by the slot that holds the point (decision 545). The tap and the hover both call it.
      - **(c)** (`WordCloudDiskCache` 1.3, `WordFrequencyService` 1.9, and `WordCloudLoader` 1.2 in its doc alone): `fingerprint(of:)` and `fingerprint(documentCount:files:)`, which `topTerms` reads for a saved scope's key (decision 546).
      - **The magnifier** (`ChronologyViewModel` 1.20 and 1.21, `ChronologyView` 1.13): the card's date moved unchanged to the view model as `magnifierAnchor(for:)`, then gives the middle of the slot (decision 547).
      - **The kept count** (`WordFrequencyService` 1.10 and 1.11, `WordCloudLoader` 1.3 and 1.4, `WordCloudDiskCache` 1.4 in its doc alone): `topTerms` takes its caller's fingerprint (`persistentUnder:`, read by `indexFingerprint()`); then the callers read it before the documents, and the count is kept only while it reads the same after it (decision 548).
      - **The kit,** doc comments alone: `IndexingPipeline` 4.77 (`documentCacheCount()` as half of the app's fingerprint, with `allDocumentKeys()`'s own doc put back above it), `WordCloudCount` 1.1 (`isReusable(_:for:indexVersion:)`) and `WordCloudScope` 1.5 (`WordCloudResult.indexVersion`).
    - **The tests:**
      - **`ChronologyChartPickTests`** (`AnalyticsWindowValueTests.swift`). `aPointOverABarPicksItsBucket`, in New York's zone and Kolkata's, draws the chart's bars as the screen does: a month by day, two years by month and 26 years by year, with bars side by side. As it draws, the chart's proxy gives the date at the middle of each column of the plot, read as the screen reads a tap there, and every column inside a bar's slot, a pixel clear of each edge, must pick that bar. `theScreenPicksByTheViewModelsRule` reads the screen's source: the tap and the hover go through `bucket(near:)`, which asks the view model. Three tests over values, each asked of the bars in both orders: `aDatePicksTheSlotThatHoldsIt`, `aDayWithoutItsMidnight` (São Paulo's 4 November 2018, 23 hours from 1 a.m.) and `betweenTwoBars`. For the magnifier, `theMagnifierCentresOnItsBar`, in both zones, draws the same charts and reads where the view model's date for each bar stands, which must be within a pixel and a half of the bar's middle; `theMagnifierIsPlacedByTheViewModelsDate` reads the Mac's source, which places the card at that date.
      - **`WordCloudDiskAfterIndexChangeTests`** (`WorkingCorpusCloudTests.swift`), over two fixture volumes of three documents. A cloud is saved at the key the index's fingerprint gives, and a new launch's series cloud reads it back, the control. `aVolumeReplacedByOneOfAsManyDocuments` then removes `vol2` through Volumes & Storage's model and indexes `vol3`, of three documents. `aCorrectedVolumeOfAsManyDocuments` indexes `vol2` again from a file of the same size, one word changed (*treaty* to *accord*). Each requires the count of documents and the index version unchanged, then a new launch's series cloud must be the new index's. For the kept count, `aStorePassDuringTheCount` reads the fingerprint and the documents, then removes `vol2` and indexes `vol3`, keeping the count, then counts the documents it read under the fingerprint it read, as a count that would be kept (`.fullyWorking`). Nothing may be kept under either index's key, and a new launch's series cloud must hold `vol3`'s word; a count with nothing changed before it, the control, is kept at the key. `theFingerprintIsReadBeforeTheDocuments` reads the two callers' source.
      - **`WordCloudTests.fingerprintNamesTheFiles`:** the count leads, and the records' order does not matter; another volume, another file, another size, a missing record or another count each give another fingerprint. L106's `WordCloudMemoryAfterRemovalTests`, `WordFrequencyServiceStampWiringTests` and the key's round trips build their keys from the fingerprint.
    - **Runs,** as one development job on the heavy lock through the side-row loop, 05:53:57 to 06:06:35 UTC on 2026-12-06, on the iPhone 17 under iOS 27.0, the tree clean at each step:
      - **(c) and (d) shown first,** at `5f749462` (tree `36e30bf4`): build-for-testing with the two known residues alone; 11 tests in 5 suites, 3 failed with 14 issues. `aPointOverABarPicksItsBucket` had 10, five in each zone: over the right half of each bar with a bar beside it, `1962-10-01` by day, `1962-09` and `1962-10` by month and `1961` and `1962` by year, 19 to 25 columns picked the next bar. `aVolumeReplacedByOneOfAsManyDocuments` and `aCorrectedVolumeOfAsManyDocuments` had 2 each: the old index's planted word came back from disk, and the new index's word (*embargo*, *accord*) was missing.
      - **Answer 242's two shown first,** at `a0e7ed12` (tree `0b0a06f7`): 28 tests in 6 suites, 3 failed with 24 issues. `theMagnifierCentresOnItsBar` had 20, every bar in both zones: the card stood left of its bar's middle by 20 points by day, 25.3 to 26.5 by month and 23.5 to 24.2 by year, about half a slot. `aStorePassDuringTheCount` had 2: the count of the documents read before the pass was kept under the index after it, and a new launch's series cloud lacked `vol3`'s word; nothing was kept under the index before it, and the control was kept at its key. `theFingerprintIsReadBeforeTheDocuments` had 2, one for each caller. The (c) and (d) tests, whose fixes the commit holds, and `theMagnifierIsPlacedByTheViewModelsDate`, whose move it made, passed.
      - **The fixed head,** at `327f5b87` (tree `364f79f5`): `swift build --target FRUSCoreKit` with no warning; build-for-testing with the two known residues alone; 89 suites by type, 662 tests (1,025 with each argument counted), all passed, the row's 12 among them. The suites: Chronology's, the word cloud's, the printed forms', language analysis's, the counts' copy and the exports', with `CodingStandardsAuditTests`, `EditableContentKeyTests`, `AppSourceTreeTests`, `UnconstructedViewAuditTests` and both boundary suites.
      - **Not run in development:** the Mac build, whose one Mac-only line is the card's date in `magnifierOffsetX`, and `swift test`, since the kit's change is its doc comments alone. Both are the landing set's.
    - **The landing set,** on the orchestrator's flag *landing L117*, one `Scripts/heavy.sh` call at `4d3f3b26` (tree `5b081766`), 06:32:11 to 06:56:48 UTC on 2026-12-06, the tree clean throughout. Its base was the one the orchestrator named: `v2` at `b1c42875` (#2179, #2180 and #2181) merged in as `fb11d9a0`, L114's head `43f75f06` (#2182) as `8ae784cb`, and L116's head `3394103b` as `b247a036`; then this row's decisions were renumbered 545 to 548 (`4d3f3b26`).
      - the kit's build, 9 s, with no warning line; `swift test`, 286 s: 40 `Test run with` lines, 5,889 tests in 703 suites, none failed;
      - build-for-testing on the iPhone 17 under iOS 27.0 (by its UDID), 169 s, with the two known residues alone;
      - the unit target there (`-only-testing:FRUSExplorerTests`), the app removed first and the TEI mirror set, 948 s: 9,279 tests in 1,175 suites, 9,261 passed, 17 skipped and 1 expected failure, none failed, with #1606's six known issues. The row's 12 passed once each, and #1360's colour-picker test needed no second run;
      - the Mac build (Debug, unsigned), 47 s, with the two known residues alone;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      **The merges** conflicted where the orchestrator's preview said they would:
      - `v2`'s outside Planning only in `IndexingPipeline`'s version history: L105's 4.76 was kept, and this row's entry is now 4.77;
      - in the Amendment Log, the plan and the session log, at each of the three merges.

      Each row's added text was kept, earlier rows first. Where one side held a later version of another row's own text, that version was kept. L116's head had Copy-1b's last records line after L114's entry; it stays at the end of Copy-1b's entry, where `v2` has it, and the orchestrator confirmed L116's push does the same. A port of `EditableContentKeyTests`' range rule read 1,808 ranged blocks after the merges, and none failed.

      At the head `v2` at `871be1ea` (#2183's squash, whose tree is L116's head `ea6f3fa4`'s, onto #2182's `3b00bfe2`, whose tree is L114's head `43f75f06`'s) was merged in as `149060cf`, which changes no file of the tested tree's outside `Planning/`. The normal merge conflicted in the amendment log, the plan and the session log, where L116's records had reached this branch twice, through its head `3394103b` and through its squash, which holds them in later versions. The amendment log is this branch's, the tested one, which holds every line of `v2`'s. The plan and the session log take `v2`'s side in each region of L116's text (its paragraph on its head, its records lines in the session log, and L114's Merged line, which it recorded), with this row's own blocks after theirs. After the landing set only records changed: this bullet, the session log's checks and records, L116's Merged line, and a blank line before L114's paragraph on its head, which had none.
    - **The manuals:** unchanged. Neither describes the chart's tap, the card's place or the disk cache. The macOS manual's §15.7, "A hover magnifier breaks any bar down one level finer", is now true over the whole bar.
    - **EditableContent:** five ranges in `08-Reading-Research-Collections.md` re-pointed, each 2 lines down (`chronology.summary.chartFull`, `chronology.prompt.detail.mac`, `chronology.prompt.detail`, `chronology.empty.detail` and `chronology.chart.a11y`), with the Amendment Log's bullet. `ChronologyView.swift`'s history gained 2 lines and `bucket(near:)` lost 2, so its ten ranged blocks below that stand. No block's text changes. The fold-ins keep `ChronologyView.swift`'s length, its 1.13 rewritten in place, and no block cites by range the other files they change; the 17 ranged blocks that cite `ChronologyView.swift` hold their keys.
    - **Found** (§3, *Found by L117*): two, read from the code, not seen: the Mac's magnifier card centred on its bar's left edge, and a cloud counted from the documents read before a store pass kept under the index after it. The owner had the row take both (answer 242).
  - **Merged** as #2184, `32079571`, a squash onto `871be1ea` (#2183, L116) at 08:01:34 UTC on 2026-12-06, from its head `7e379ca0`, whose tree, `7f3008a5`, it keeps; it closed no issue. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `4d3f3b26` (tree `5b081766`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L110, at its head.

- **Copy-3: the pilot, the three series-map plates.** The strategy's §4, *Copy-3 in detail*.
  - **Waits on:** D1, put to the owner first (decision 509), and Copy-1 and Copy-2.
  - **Done:**
    - the proofs show the new text;
    - the owner compares old and new blind (§5 of the strategy);
    - the pins named there are re-taken with their reasons;
    - EditableContent's blocks in `05-Analytics.md` are re-pointed.
  - **Owed:** kit code: `swift test`, the web hand-over.
  - **Record (2026-12-07, `claude/copy-3-plates`).** From `v2` at `3477e9f2` (#2190, Copy-2), in the worktree `wonderful-albattani-6c53f7`, on the owner's answer 286 ("Copy-3 now", at 03:59:23 UTC on 2026-12-07), after D1 and D3 (decisions 591 and 592). Commits: `bda3395b`, the change; `7cecf59d`, the proof copy's four digests; `c99f16c0`, the proofs as the development job wrote them, the corpus test's grouped count and the manuals; then these records.
    - **The plates, as first drafted:** Series Maps' three figures print a short plate (593 to 599), 85 to 100 words in each of the proofs' three situations against 306 to 508 before, with no internal name and no ungrouped count. The full method goes to the CSV and into every analytics figure's PNG and PDF metadata (600 and 601). The three CSVs group the counts in their corpus, coverage and frame lines and name the day the series was counted (602).
    - **The blind comparison:** nine pairs, old and new in an order drawn from a fixed seed, the key kept apart, sent to the orchestrator for the owner before the landing set, with two questions after them: whether Meaning's plate should say the map is experimental (597), and whether a reader needs anything the new plates leave out.
    - **EditableContent, at the first draft:** in `05-Analytics.md`, 22 blocks added, 1 retired and 101 ranges re-pointed; in `08-Reading-Research-Collections.md`, 12 added, 3 retired and 11 re-pointed; the README's rows, a bullet in the Amendment Log, and the proofs' README.
    - **The voice guide, at the first draft:** *What a plate carries* replaces the note that D1 was not settled.
    - **The manuals:** both say, in the map's Export bullet and in 15.8, what Series Maps' short plate carries and that a figure's file carries its method.
    - **Checks by reading, at the first draft:**
      - the plates measured with `Planning/app-copy-strategy/proof_metrics.py`: 85 to 100 words, and one sentence over 30 words, the regions' sentence on Meaning's plates, at 31 (rule 15 asks for few);
      - no new line of this plan holds either string the plan of record's test reads, the superseded status or the struck-step line; the decisions run from 499 to 603 with none repeated, and the plan's 49 headings have no duplicate.
    - **The development job,** one `Scripts/heavy.sh` call at `7cecf59d` (tree `9fbe61ca`), 04:55:18 to 05:08:51 UTC on 2026-12-07:
      - `swift build --target FRUSCoreKit`: exit 0, no warning;
      - `swift test --filter ExportProofTests` twice: the first rewrote the three map proofs and failed, as it must; the second passed, 42 tests in 5 suites;
      - `swift test`: 40 test runs, 5,923 tests in 706 suites, one failure, `SemanticMapExportTests.corpusStatementDescribesTheBundledArtifact`, which read the corpus count ungrouped; re-taken at `c99f16c0` (602);
      - build-for-testing from empty on the iPhone 17 under iOS 27.0: 1,304 compile steps, exit 0, the two known residues alone (4 lines of `GeneratedSummary`'s redundant conformance, 3 of the AppIntents note);
      - the row's 21 suites there: 329 tests, 328 passed and the same one failed; each of the 21 ran 2 or more;
      - the `FRUSExplorerMac` build: 766 compile steps, exit 0, the residues alone (4 lines and 1);
      - hygiene, 6 of 6.
    - **After the fix,** one `Scripts/heavy.sh` call at `2f16e410` (tree `b797dd66`), with these records, 05:37:47 to 05:45:08 UTC on 2026-12-07:
      - `swift test --filter SemanticMapExportTests`: 11 tests in 1 suite, passed;
      - build-for-testing: 6 compile steps, exit 0, the residues alone;
      - `SemanticMapExportTests`, `CodingStandardsAuditTests`, `ResearchGuideCoverageTests` and `EditableContentKeyTests` there, counted back by type: 11, 68, 4 and 21, 104 tests, all passed, the plan of record's test among them;
      - hygiene, 6 of 6.
    - **The landing set,** at `75fc74a6` (tree `62c184a9`) on `3477e9f2`, 05:47:56 to 06:18:58 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing Copy-3*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 test runs, 5,923 tests in 706 suites, all passed, and no proof rewritten;
      - build-for-testing on the iPhone 17 under iOS 27.0: nothing to compile since the follow-up's;
      - the unit target, with the app removed first: 9,335 tests in 1,180 suites, 9,316 passed, 1 failed, 17 skipped and 1 an expected failure. The failure was #1360's colour-picker test, which passed alone twice more in the same boot (21 tests each), as the retry allows; nothing restarted. The row's eight tests passed once each;
      - the `FRUSExplorerMac` build: 3 compile steps, exit 0, the residues alone (2 lines of `GeneratedSummary`'s redundant conformance, 1 of the AppIntents note);
      - hygiene, 6 of 6. After it, only these records changed.
    - **The redraft,** on the owner's answers 287, 288 and 290 to 301 (604 to 617), which came after the first landing set while Copy-3 held its push. Commits: `b1812e41`, the three maps' plates in the owner's text, with a scope's own paragraph (618 to 625); `52962d4d`, the source line (605), the voice guide's amendments (606 to 616) and these records; then the proofs as the development job wrote them, and its record.
      - **The plates:** the owner's three plates over the whole series, and over a scope the same with a paragraph of its own; the source line; the pointer to *the exported image’s metadata*. Their paragraphs run 68 to 117 words, within 608's budget, with no internal name and no ungrouped count (625).
      - **The voice guide:** D1 as amended, with the owner's three plates as its models, and rules 2, 3, 7, 11 and 17 and the opening as amended (606 to 616), in 16,506 characters. The copy strategy's Appendix A holds their evidence, and its §6 records D1 and D3 as taken.
      - **EditableContent:** against `v2`, in `05-Analytics.md` 31 blocks added, 1 retired and 100 ranges re-pointed; in `08-Reading-Research-Collections.md` 22 added, 3 retired and 11 re-pointed; the Amendment Log's bullet restated, the README's rows and the proofs' README.
      - **The manuals:** 15.8 in both says what the plate carries, the source line among it.
      - **Checks by reading:** every EditableContent range holds its key's literal (1,886); no new line of this plan holds either string the plan of record's test reads; the decisions run from 499 to 625 with none repeated, and the plan's 51 headings have no duplicate.
      - **The development job,** one `Scripts/heavy.sh` call at `52962d4d` (tree `17a33c93`), 19:30:30 to 19:41:10 UTC on 2026-12-07:
        - `swift build --target FRUSCoreKit`: exit 0, no warning;
        - `swift test --filter ExportProofTests` twice: the first rewrote the three map proofs, the source line in the credit's place and its key, and failed, as it must; the second passed, 42 tests in 5 suites;
        - `swift test`: 40 test runs, 5,923 tests in 706 suites, all passed;
        - build-for-testing on the iPhone 17 under iOS 27.0: 551 compile steps, exit 0, the two known residues alone;
        - the row's 21 suites there, named by type and counted back by name: 329 tests, all passed, each of the 21 running 2 or more;
        - the `FRUSExplorerMac` build: 68 compile steps, exit 0, the residues alone;
        - hygiene, 6 of 6.
      - **The landing set,** at `70a87404` (tree `3bbefc0c`) on `3477e9f2`, 19:43:14 to 20:02:13 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing Copy-3*:
        - `swift build --target FRUSCoreKit`: exit 0;
        - `swift test`: 40 test runs, 5,923 tests in 706 suites, all passed, and no proof rewritten;
        - build-for-testing on the iPhone 17 under iOS 27.0: nothing to compile since the development job's;
        - the unit target, with the app removed first: 9,335 tests in 1,180 suites, 9,317 passed, 17 skipped and 1 an expected failure; none failed, so #1360's retry was not needed, and nothing restarted. The row's eight tests passed once each;
        - the `FRUSExplorerMac` build: nothing to compile, exit 0;
        - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the web hand-over, since kit code changed, and the memory hub's record.
  - **Merged** as #2191, `030d40d8`, a squash onto `3477e9f2` (#2190, Copy-2) at 20:55:47 UTC on 2026-12-07, from its head `f519ce6e`, whose tree, `d5031df9`, it keeps; it closed no issue. A and B passed on the pull request (B in 49 minutes), and C is skipped on pull requests; the landing set ran at `70a87404` (tree `3bbefc0c`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L113, at its head.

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
  - **Record (2026-12-06, `claude/l110-voiceover-counts`).** From `v2` at `90ca5d11` (L109, #2178), in the worktree `fervent-lewin-59241f`. Commits: `78408127` (the tests alone, decision 183), `00fd2e1e` (the counts and the map's list, with EditableContent), `8bb3b923` (#2085, the swipe's button hidden), `32b08520` (the banner scenario reads the row's frame), `2bd4ae65` (`05-Analytics.md`'s count of its blocks), `93bc46db` (#2085, the list drawn anew), `c22be7aa` (the banner suite's runbook entry and rules row) and the records after them. A harness commit, `1025cd0c` on `claude/l110-harness`, chose #2085's swipe at launch for the measurement and was never pushed. Decisions 549 to 552 are the row's own choices, drafted from 539 and renumbered at the landing base.
    - **Shown first** (decision 183), as job 1, one `Scripts/heavy.sh` call at the harness commit, built from empty in this worktree (218 s), from 05:09:53 to 05:30:42 UTC on 2026-12-06:
      - **L103's four counts and #2086:** all six of `CountCopySiteTests`' new tests failed on the iPhone 17 under iOS 27.0, with 10 issues; the two suites' other 29 tests passed, `CountCopyWiringTests`' new sites among them, so each view reads its seam. At one the labels read *Berlin, 1 volumes*, *Cuba, 1 documents*, *1 mentions* and *Archival Neighbors — 1 indexed documents*; a person's and Archival Neighbors' `%lld` forms said *12067* where the test wants *12,067*; the map's list read *Semantic map: 1 regions covering 1 documents. 1 more sit between regions and are not listed.*, and *Position shows similarity, not time* on a slice too.
      - **#2085:** `CollectionListRowActionsTests`, alone on the iPhone 17 under 27.0 shut down before it (216 s), failed at its count of *Delete* (`CollectionEditorTitleTests.swift:2514`): VoiceOver read each row's actions as *Delete, Delete*, then the menu's. The harness's variants, one run each on the same build: with no swipe (169 s), no *Delete*; with the swipe's button hidden (179 s), *Delete* once, first, and the test passed; hidden, with *Delete* among the row's own actions (204 s), *Delete* first and last; no swipe while VoiceOver runs, with *Delete* among the row's actions (181 s), *Delete* once, last.
      - **The banner,** as job 2, on job 1's build, 06:06:36 to 06:32:10 UTC: the new scenario on the iPad Pro 13-inch (M5) under 27.2, where L103 saw the row's foot under the banner, skipped (273 s): before any drag the last row's text, 929.2 to 949.8 points down, was above the banner's top at 958.5, and the scenario as first written read the text alone. On the iPad Pro 11-inch (M5) under 27.0 the suite passed, 7 of 7 (1,054 s), People tagged's last text resting at 704.2 to 724.8 with the tabs either way against the banner's 760.5, the room the Browse root and Archives rest with; on the iPhone 17 the scenario passed, 665.5 to 685.8 against 721.7. `32b08520` made the scenario read the row's own frame, before the drags and after them, and job 3 ran it (below).
    - **The fixes:**
      - **The counts** (`ScopeAxis` 1.4 and `ScopeIndexView` 1.2 in `ScopeBrowseView.swift`; `CorporaAxis` 1.6 and `CorporaIndexView` 1.4 in `CorpusBrowseView.swift`; `PersonIndexView` 1.6; `VolumeSourcesView` 1.9): each label reads a static the tests call, which says its count through `CountCopy` under a new key (decision 549): `browser.scopes.row.a11y.v2` with `CountCopy.volumes`, `browser.corpora.row.a11y.v2` with `CountCopy.documents`, and a `.one` and a `.many` each for `people.row.mentionCount.a11y` and `browser.sources.archivalNeighbors.count.accessibility`.
      - **#2086** (`SemanticMapSpikeView` 1.10): `spokenSummary(regions:covered:between:slice:)` joins four strings: the counts (`semanticMap.a11y.summary.counts`, with `.regions.one` and `.many`), the documents between regions (`.between.one` and `.many`), and the position's sentence, the map's (`.position.map`) or, on a slice, the slice's, which names its two volumes (`.position.slice`; decision 550).
      - **#2085** (`CollectionListView` 1.16): the swipe's Delete button is hidden from VoiceOver, and the iOS list reads `accessibilityVoiceOverEnabled` and takes it as its id, so it is drawn anew when VoiceOver turns on or off (decision 551).
      - **The banner:** none (decision 552).
    - **The tests:**
      - `CountCopySiteTests`, six new tests: each label at one in the singular and past 999 grouped, the map's list at one and at its shipped counts, and on a slice the slice's sentence and not the map's. `CountCopyWiringTests` holds each view to its static.
      - `CollectionListRowActionWiringTests` (1.1): the swipe's button is the row's Delete and is hidden from VoiceOver, and the list takes VoiceOver's state as its id.
      - `CollectionListRowActionsTests` (1.1): *Delete* once on each row, where it was required among the actions.
      - `TabShellBannerClearanceTests` (1.1): `testAnnotationLayerPageRestsAboveTheBanner`, People tagged's page in both tab representations on an iPad, its text and its last row's frame; `dragListsToTheirEnd(_:skipsWhenShort:)` is the scenarios' shared drag.
    - **The count scan:** five baseline entries gone, the ceiling 268 → 263 (`CodingStandardsAuditTests+CopyScans` 1.25).
    - **The manuals:** unchanged. Neither describes a spoken count, the region list's header or a Collections row's VoiceOver actions; the iOS manual's swipe to delete a collection is unchanged.
    - **EditableContent:** in `05-Analytics.md` the region list's block retired and seven blocks added, one per string, with the file's count of blocks (378 → 385) and its row in `README.md`; the README's count of retired blocks, which said ten where eleven stood, now twelve; 32 ranges re-pointed (`05-Analytics.md`, `06-Archives.md`, `07-Search-and-Browse.md` and three in `08-Reading-Research-Collections.md`); and the Amendment Log's bullet.
    - **The runbook and the rules:** the two suites' entries in `Planning/UI-Test-Destinations-Runbook.md` and their rows in `.claude/rules/ui-tests.md`.
    - **Development checks,** two jobs, each one `Scripts/heavy.sh` call in this worktree's own build folder:
      - **Job 3,** at `32b08520`, 06:56:59 to 07:43:21 UTC:
        - build-for-testing on the iPhone 17 under iOS 27.0 (52 s), with the two known residues alone; the unit suites in every file that reads a source the row touches, by `-only-testing`, 1,086 tests in 113 suites, none failed (306 s);
        - `CollectionListRowActionsTests`, alone on a simulator shut down before it: failed on the iPhone 17 (191 s), the smart collection's row, the first VoiceOver reached, reading *Delete, Delete* and the unattached one's *Delete* once; passed on the iPad Pro 13-inch (M5) (202 s), each row reading *Delete* once;
        - `TabShellBannerClearanceTests`: on the iPhone 17, 7 tests, 6 passed and the sidebar scenario skipped (382 s), the row off the screen before the drags and at 649.7 to 701.7 after them, against the banner's 721.7; the People tagged scenario alone on the iPad Pro 13-inch (M5) under 27.2, passed (550 s), and under 27.0, passed (578 s), each reading the row at 913.5 to 965.5 before the drags and at 886.5 to 938.5 after them, against 958.5, with the tabs either way; on the iPad Pro 11-inch (M5) under 27.0 the suite read nothing (209 s), `backboardd` aborting in Metal 22 seconds into the scenario and again in the next test (#1620's frames), after which the runner timed out waiting for accessibility to load;
        - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned; 275 s), with the two known residues; `Scripts/check_repo_hygiene.py`, 6 of 6.
      - **Job 4,** at `c22be7aa`, 07:46:12 to 08:36:01 UTC:
        - build-for-testing on the iPhone 17 under iOS 27.0 (50 s), with the two known residues alone; job 3's unit suites and `UnreferencedDeclarationAuditTests`, 1,087 tests in 114 suites, none failed (305 s);
        - `CollectionListRowActionsTests`, alone on a simulator shut down before each run: 4 of 4 on the iPhone 17 (175, 167, 173 and 178 s) and 2 of 2 on the iPad Pro 13-inch (M5) (190 and 207 s), every row reading *Delete* once, first, then the menu's;
        - the suites that swipe a Collections row, tap its Delete or open its menu (`CollectionListManagementTests`, `CollectionListSwipeDeleteTests`, `CollectionListExportTests`), with VoiceOver off: 7 of 7 on the iPhone 17 (379 s) and 7 of 7 on the iPad Pro 13-inch (M5) (465 s), the swipe and the menu's Delete each asking first;
        - the People tagged scenario alone on the iPad Pro 11-inch (M5) under 27.0, on a simulator booted for it: passed (436 s; the test 386 s), the row off the screen before the drags and at 688.5 to 740.5 after them, against the banner's 760.5, with the tabs either way, and no `backboardd` abort;
        - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned; 214 s), with the two known residues; `Scripts/check_repo_hygiene.py`, 6 of 6.
    - **By hand at R12,** VoiceOver on an iPhone and an iPad:
      - Browse ▸ My Scopes, a scope of one volume: *…, 1 volume*; Browse ▸ Working Corpora, a corpus of one document: *…, 1 document*;
      - Browse ▸ People, a person with one mention: *1 mention*, and one with more than 999 mentions read grouped;
      - a volume's Sources, *Archival Neighbors*: *Archival Neighbors, N indexed documents*, *1 indexed document* at one;
      - the semantic map's region list: its header's counts in the singular at one, the map's sentence on the map, and on a slice between two volumes the slice's, naming them;
      - a Collections row: its actions read *Delete* once, then the menu's, and VoiceOver's *Delete* asks before it deletes; and turning VoiceOver on with the list scrolled, which draws the list anew at its top.
    - **Stale captures:** none. No view Browse draws changed.
    - **The landing set,** one `Scripts/heavy.sh` call at `bf885c27` (tree `7645d3b3`), 08:48:48 to 09:08:03 UTC on 2026-12-06, under the orchestrator's flag *landing L110*, the tree unchanged during it. Its base was the one the orchestrator named: `v2` at `32079571` (#2184, L117), merged in as `bf885c27`. Each conflict kept both sides, `v2`'s first and this row's last: `CountCopyWiringTests`' history (Copy-1b's 1.4, this row's now 1.5), the Amendment Log, the plan's decisions and §3's *Found* sections, and the session log. This row's decisions, drafted as 539 to 542, became 549 to 552, after L114's 539 to 542, L116's 543 and 544 and L117's 545 to 548. On the merge, job 5 ran first (08:42:39 to 08:47:57 UTC): build-for-testing (169 s), with the two known residues alone; `EditableContentKeyTests`, `CodingStandardsAuditTests` and `CountCopyTests.swift`'s seven suites, 141 tests in 9 suites, none failed; hygiene, 6 of 6. The landing set:
      - build-for-testing on the iPhone 17 under iOS 27.0, with nothing to compile after job 5's build of the same head;
      - the unit target there, the app removed first and the TEI mirror set: 9,285 tests in 1,175 suites, 9,267 passed, 17 skipped and 1 expected failure (`SyncDiagnosticsEntryTests`' six known issues), none failed, and #1360's colour-picker test passed on its first run, so it needed no second;
      - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned), with the two known residues;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` was still at `32079571`, so nothing more was merged in. After the landing set only records changed: this bullet, the session log's checks, L117's Merged line, and the owner's answers on the orchestrator's records-owed list of 2026-12-06: decisions 525 to 537 marked kept (answers 249, 251, 252 and 253), §3's *Found by L108* after 1.1 with its bullet in §4 (answer 250), and decisions 553 and 554 (answers 220 and 236).
    - **Owed after the merge:** the memory hub's record. No web hand-over: no shared code changed.
  - **Merged** as #2185, `58ed26ed`, a squash onto `32079571` (#2184, L117) at 09:54:36 UTC on 2026-12-06, from its head `5b8a24a7`, whose tree, `5792078b`, it keeps; it closed #2085 and #2086. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `bf885c27` (tree `7645d3b3`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L118, at its head.

- **L116: Settings says why iCloud can't sync** (#2106; the owner took it on 2026-12-05, "Take it": answer 221, at 21:12:43 UTC).
  - **The defect:** with iCloud turned off for FRUS Explorer, the iCloud status told a reader who is signed in to iCloud *Not signed in to iCloud — notes, highlights, and collections won’t sync. Sign in via Settings → Apple ID.*, because CloudKit reports no account for both (`iCloud-Sync-Switch-Assessment-2026-11-28.md` §7, measured 2026-11-29). The line shows in three places:
    - the iPhone and iPad Settings root's iCloud Sync row, under **Account Issue**;
    - the iPhone and iPad workspace banner, under **iCloud Account Issue**;
    - the Mac status bar chip's help, under a label of the chip's own, **Not Signed In**, which it showed for every account status but available.

    On the iPhone, at 375 and 402 pt, the banner cut the line off in its second line, before it said where to sign in.
  - **The fix:** the line names both causes and no settings path, *This device isn’t signed in to iCloud, or iCloud is turned off for FRUS Explorer.*, under a new key (decision 543, which says how the row knows the system can't tell the two apart). The Mac chip's label is the banner's title, *iCloud Account Issue*, one string the two share (decision 544). That settles HCD-7 of the review of 2026-11-15 too, which the 2026-11-25 plan's §5 kept unfiled: the Mac's *Not Signed In* for every such status, and *Settings → Apple ID* on both platforms.
  - **Shown first** by `ICloudNoAccountLineTests` at `69d93efe`: `noAccountLineNamesBothCauses` fails on the line; `noStringNamesTheAccountAlone`, a scan of every string the app declares for one that says a device isn't signed in without naming the app's switch, fails on the line and on the chip's label; and the third test, of the scan's readings, passes. The fix adds `oneAccountTitle`, which holds the banner's and the chip's titles to one string.
  - **As a reader meets it,** the banner's line in 12-pt caption at the default text size, on a replica of the banner's layout with Core Text's line breaks (not seen on a device):
    - at 375 pt, before: *Not signed in to iCloud — notes, highlights, / and collections won’t sync. Sign in via Se…*; after: *This device isn’t signed in to iCloud, or / iCloud is turned off for FRUS Explorer.*
    - at 402 pt, the iPhone 17, before: *Not signed in to iCloud — notes, highlights, and / collections won’t sync. Sign in via Settings →…*; after: *This device isn’t signed in to iCloud, or iCloud is / turned off for FRUS Explorer.*
    - at 440 pt, before, the line whole on two lines; after, as at 402 pt.

    VoiceOver reads the banner as *iCloud Account Issue. This device isn’t signed in to iCloud, or iCloud is turned off for FRUS Explorer.* On the Mac the chip reads **iCloud Account Issue**, where it read **Not Signed In**, and its help is the new line.
  - **Files:** `FRUSExplorer/App/AppState.swift` (the line), `ICloudStatusSummary.swift` (`ICloudAccountCopy`), `SyncStatusBanner.swift` and `SupportingViews.swift` (the chip), and a comment in `FRUSExplorerApp.swift`; `FRUSExplorerTests/ICloudStatusSummaryTests.swift`; `Docs/EditableContent/09-Settings-and-App.md`, a block re-keyed and one added, with 11 ranges re-pointed in three files; both manuals.
  - **Not seen on a device.** The new text shows only on a device with no iCloud account, or with iCloud turned off for the app, which purges the device's research (decision 306), so the row leaves no such step. The Mac chip has no runtime test, since the unit target runs on iOS alone; the Mac build compiles it. Whether to see it on a device is the owner's to choose.
  - **Record (2026-12-05, `claude/l116-icloud-status`).** From `v2` at `502ee476` (#2179, L108), in the worktree `xenodochial-tu-687842`. Commits: `69d93efe` (the defect shown first), `f76be0b2` (the fix, its documents and records), `0edbf120` (the runs' records) and `ee4c8e85` (its decisions renumbered 543 and 544). Merged in, at the landing base the orchestrator named: `v2` at `65366768` (#2180, L105) as `a36b97b1`, Copy-1b's head `2d6dc081` (#2181) as `8d79c046`, and L114's head `c98570b1` as `a4fdcc6d`. Each conflicted in the plan, the session log and the amendment log alone, where two rows add text: the earlier row's kept first, then this row's.
    - **Runs,** as one development job on the heavy lock, 04:54:51 to 05:09:53 UTC on 2026-12-06, after L114's landing set:
      - at `69d93efe` (tree `fa49a9d5`): build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known residues; `ICloudNoAccountLineTests`, 3 tests in 1 suite, 2 failed, on the line (`AppState.swift:852`) and on the chip's *Not Signed In* (`SupportingViews.swift:644`), and the scan's readings passed;
      - at `f76be0b2` (tree `240afec8`): build-for-testing, with the two known residues alone; the 17 suites the row touches or that read its files, 187 tests, none failed or skipped, `ICloudNoAccountLineTests` 4 of 4; the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned), with the two known residues; `Scripts/check_repo_hygiene.py`, 6 of 6.
    - **EditableContent's ranges,** by a port of `EditableContentKeyTests`' rule run on the tree after the last Swift edit: 1,807 ranged blocks read, none failing, 11 of them re-pointed.
    - **The landing set,** one `Scripts/heavy.sh` call at `ee4c8e85` (tree `00ef8bec`), 05:30:43 to 05:53:34 UTC on 2026-12-06, under the orchestrator's flag *landing L116*, behind L110's show-first job, the tree unchanged during it:
      - build-for-testing on the iPhone 17 under iOS 27.0, with no warning but the two known residues;
      - the unit target there, the app removed first and the TEI mirror set: 9,267 tests in 1,173 suites, 9,249 passed, 17 skipped and 1 expected failure (`SyncDiagnosticsEntryTests`' six known issues), none failed, and #1360's colour-picker test needed no second run;
      - the Mac build (`FRUSExplorerMac`, DirectDistribution, unsigned), with the two known residues;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.

      At the head `v2` at `3b00bfe2` (#2182's squash, whose tree is L114's head `43f75f06`'s, onto #2181's `b1c42875`) was merged in as `6ebaeaa0`, which changes no file of the tested tree's outside `Planning/`. The normal merge conflicted in the amendment log, the plan and the session log, where L114's records had reached this branch twice, through its head `c98570b1` and through its squash. The amendment log is this branch's, the tested one, which holds every line of `v2`'s. The plan and the session log take `v2`'s side in each region of L114's text, which `v2` holds in later versions, with this row's own blocks after L114's; §3's *Not in 1.1* row and §4's bullet are this branch's, which took #2106 out. After the landing set only records changed: this bullet, §3's second finding (*Found by L116*), Copy-1b's last records bullet put back at the end of Copy-1b's entry in the session log, the session log's checks and L114's Merged line.
    - **Owed after the merge:** the memory hub's record. No web hand-over: no shared code changed.
  - **Merged** as #2183, `871be1ea`, a squash onto `3b00bfe2` (#2182, L114) at 07:16:45 UTC on 2026-12-06, from its head `ea6f3fa4`, whose tree, `6ac2dd75`, it keeps; it closed #2106. A and B passed on the pull request, and C is skipped on pull requests; the landing set ran at `ee4c8e85` (tree `00ef8bec`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L117, at its head.

- **L118: the exports say what they counted** (Copy-1's findings 1 to 3; the owner's answer 237, "A fix row after Copy-1b", at 02:42:24 UTC on 2026-12-06, whose *Lands* line puts this entry in §2: this plan's rows are its §1; §3's *Found by L116*, its second item, folded in by the owner's answer 258, "Fold into 118", at about 13:21 UTC; and the owner's answers 260, "Date in L118", at about 14:41 UTC, 261, "Fix in L118", at about 14:46 UTC, and 263, "Date online check", at about 14:57 UTC, whose rules are decisions 559, 562 and 563).
  - **The defects** (`Planning/app-copy-strategy/Baseline-2026-12-05.md`, *Statements the proofs show wrong or misleading*):
    - **1:** every Archival Analytics export drawn from the whole series (the ranking's figure and CSV, its every-unit list's CSV, the network's CSV, both flows' CSVs and a collection's timeline CSV) said *Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series*, though each is counted from the bundled indexes of the whole series. No archival builder passed a corpus statement, so `AnalyticsProvenance.corpusCaveat(for:)` fell back to the device's count;
    - **2:** About the Series' source-provenance charts said *covers all 523 cataloged volumes of the series*, where the other dashboards say 553, and under a scope *all 27* or *all 327*: each the scope's volumes that carry source notes, written into a sentence about the whole catalogue (taken on answer 261);
    - **3:** on a device that has indexed all 553 volumes, the same fallback said *only the 553 volumes indexed on this device, not the entire FRUS series*, in the Word Cloud and in Corpus, Cross-Reference and Person Analytics;
    - **and no day** (answer 260): no export that said its counts cover the whole series named when they were counted. Each printed only its own export date, which says nothing of when its data was counted (decision 559).
  - **The fix,** in the kit, as functions over values that the views and the proofs both call:
    - `AnalyticsProvenance.SeriesCatalog` holds the volumes this version offers and the live listing as FRUS Explorer last read it (`SeriesCatalog.Listing`: the published volumes the listing names, `ManifestDiffResult.listedVolumeIds`, files of 20,000 bytes or more; and when it was read, `ManifestStore.listingReadAt`, in memory alone). Its `coverage(of:)` gives a set of volumes a `SeriesCoverage`: the whole series with the day of the read, every volume this version offers, or nothing (decisions 563 and 564);
    - `AnalyticsProvenance.IndexedVolumes` sets the device's indexed volumes against the catalog, and its `seriesCoverage` gives the corpus line its sentence (decisions 555, 556 and 564);
    - the four device builders and the archival library's take it where they took a count, and the app passes `AppState.indexedVolumes`, read against `seriesCatalog` (decision 558 for the library, whose Scope counts the volumes FRUS Explorer offers: 564);
    - the archival builders drawn from the whole series pass `ArchivalAnalyticsExport.corpusStatement(counted:locale:)`, which names the count and the day of the file their figures came from (`AnalyticsProvenance.SeriesCount`: the ranking's `ArchivalRanking.seriesCount`, the flows' `ArchivalFlowsData.seriesCount`, and for the network and the timeline `CollectionAuthorityStore.seriesCount`), and take no count from the device (decisions 557, 560 and 561);
    - About the Series' builders pass `SeriesAnalyticsExport.corpusStatement(catalog:locale:timeZone:)` for production and geography, which count the catalog by 564's rule, and `corpusStatement(documentsCounted:)` and `corpusStatement(sourceNotesCounted:)` for administration profiles and source provenance, which name their file's count and day (`AdministrationProfilesData.seriesCount`, `SourceProvenanceData.seriesCount`). The provenance plate's *Artifact* line goes, and `corpusStatement(volumeCount:)` with it (decisions 562 and 565);
    - a moment's day is `AnalyticsProvenance.dayText(of:locale:timeZone:)`, the reader's calendar day with no time, and a file's day `SeriesCount.dayText(locale:timeZone:)`, its stamp's calendar day in every zone (560 and 564).
  - **As a reader meets it,** in the proofs, under their fixed host (1.4: en_US, UTC, exported at noon UTC on December 5, 2026, the listing read that day):
    - the archival exports drawn from the whole series, on every device: *Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.*, the pointer rankings and the unprinted flows with November 26, 2026, where they said *Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.* Under it, no line claims the series without the day: a collection's timeline opens *What a bar counts:*, without its Scope sentence, and the flows count *the 553 volumes counted* (decision 561);
    - the Word Cloud at 553 of 553: *Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.*, and beside it, on a device that could not check online, *Corpus: counts cover all 553 volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version.*, where both said *only the 553 volumes indexed on this device, not the entire FRUS series*. At 552 of 553 it keeps that sentence with 552, as Corpus, Cross-Reference and Person Analytics' proofs keep it with 3;
    - Your library's Scope: *… across the 3 indexed volumes that carry them, out of the 553 volumes FRUS Explorer offers.*, where it said *out of 553 volumes in the series*. Its corpus line keeps *only the 3 volumes indexed on this device*;
    - About the Series' production and geography: *Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.*, and beside production's, the same device offline: *… come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. …* Each said *Corpus: these figures come from a data file that ships with the app and covers all 553 cataloged volumes of the series. … Every device shows the same numbers, …*;
    - administration profiles: *… come from the documents of the whole published FRUS series, 553 volumes, as counted on December 5, 2026. That count ships with FRUS Explorer, …*;
    - source provenance, under every scope: *… come from the source notes of the whole published FRUS series, as counted on October 10, 2026: 523 volumes carry them. …*, where it said *covers all 523 cataloged volumes of the series*, and *all 27* or *all 327* under a scope, with an *Artifact:* line naming the file's stamp, *2026-10-10*, which goes.
  - **Shown first,** each set of tests alone on the commit before it, under `swift test --filter`:
    - **answer 237's** by `ExportCorpusStatementTests` at `586045fc`, on `58ed26ed`, the package built from empty, ended 13:36:37 UTC: 2 tests in 1 suite failed, with 20 issues. The archival test's two expectations failed on each of its five statements (two rankings, the network, the flows and the timeline), each saying *only the 3 volumes indexed on this device*; the device test's two failed on each of Corpus, Cross-Reference and Person Analytics, the Word Cloud and Your library at 553 of 553;
    - **answer 260's** by `ArchivalCountedDayTests` at `40a79bc5`, on `cb200cfa`, 14:54:43 to 14:55:05 UTC: 2 tests in 1 suite failed, with 20 issues. Each of the eight exports (four rankings, the network, both flows and the timeline) named neither its file's count nor *counted on* its day, 16 issues, and four lines below them claimed the series without the day: the timeline's Scope and the flows' Coverage, Excluded and unprinted Scope;
    - **answers 261's and 263's** by five of `WholeSeriesDayTests`' tests at `7de4ccea`, on `83eed64e`, 15:31:45 to 15:32:07 UTC: 5 tests in 1 suite failed, with 48 issues. At 553 of 553 with no read of the listing, each of the five device statements claimed the whole series with no day and named nothing this version offers, 10 issues; Your library's Scope said *out of 553 volumes in the series*, 2; each of About the Series' twelve exports (four dashboards under three scopes) claimed the series with no day, 12; production and geography named a data file and not the volumes FRUS Explorer offers, 12; administration profiles named neither their file's count nor its day, and source provenance neither its day nor its volumes with notes as such, and said *cataloged volumes of the series*, 12;
    - **the nine case tests** of `WholeSeriesDayTests` call the catalog, so they could not be built at `83eed64e`. Their teeth were shown at the fix by mutation, made to the two kit files alone and restored after, the diff's hash read back unchanged, at 16:04:10 to 16:04:37 UTC. With the listing ignored (`if false, let listing`), 4 failed with 24 issues: checked online and complete, checked online and incomplete, the placeholder, and production and geography after the check. With the 20,000-byte floor dropped and the day written in UTC, 3 failed with 6 issues: the placeholder, the reader's day of the check, and the file's day in every zone (Kiritimati). Offline and complete was shown failing first above, by `deviceExportsDateTheirClaim`; offline and incomplete pins a sentence that was already right, and a file with no count or day a sentence no shipped file reaches.
  - **The proofs:** `swift test` rewrote the ones that moved, the run that writes failing once by design and the one after it passing. Nothing else moved.
    - answer 237's (2 issues, then 20 tests in 3 suites): `archival-analytics.md` (finding 1), every whole-series corpus line, in §1 to §3 (the ranking's three figures and the CSVs that print their paragraphs), §5 (the network's CSV), §6 (the flows') and §7 (the timeline's); and `word-cloud.md` (finding 3), §1, the whole corpus, and §2, the working corpus, on a device that holds all 553, with §2's variant on a device missing one volume keeping the old sentence with 552. The proofs' device is set against the bundled manifest by the app's rule (`ExportProofTests.catalogedVolumeIds`);
    - answer 260's: `archival-analytics.md` again, its seven whole-series corpus lines dated October 20, 2026, and the unprinted variant November 26, 2026; the flows' Coverage, Excluded and unprinted Scope sentences with *the 553 volumes counted* and grouped counts (*5,392*, *3,256*); and the timeline's *What a bar counts:*;
    - answers 261's and 263's (3 issues, then 67 tests in 8 suites): `word-cloud.md`, its complete device *as checked online on December 5, 2026*, and beside it the same device offline; `archival-analytics.md`, §4, Your library's Scope; `about-the-series.md`, every corpus line under its new key, production's offline variant beside its online one, and the provenance plate without its *Artifact* line, its paragraphs renumbered.
  - **Files:**
    - the kit: `AnalyticsProvenance.swift`, `ArchivalAnalyticsExport.swift`, `SeriesAnalyticsExport.swift`, `CorpusAnalyticsExport.swift`, `CrossReferenceAnalyticsExport.swift`, `PersonAnalyticsExport.swift` and `WordCloudAnalyticsExport.swift`; `CollectionUsageIndex.swift`, `CollectionAuthority.swift`, `ExternalCitationIndex.swift`, `ProvenanceFlowIndex.swift`, `ArchivalCollectionsData.swift` and `ArchivalFlowsData.swift` (answer 260); `AdministrationProfilesData.swift`, `SourceProvenanceData.swift` and `ManifestLiveDiff.swift` (answers 261 and 263);
    - the app: `AnalyticsProvenance+App.swift` (the catalog and the listing), `ManifestStore.swift` (the read's time), the four device views, `ArchivalAnalyticsView.swift`, `ArchivalAllUnitsSheet.swift`, `ArchivalNetworkView.swift`, `ArchivalFlowsView.swift`, `SourceExplorer/CollectionDetailView.swift`, `CollectionAuthorityStore.swift`, `ArchivalCollectionsData+App.swift` and the four About the Series dashboards;
    - the tests: 13 files, among them `ExportProofTests.swift`, which holds `ExportCorpusStatementTests`, `ArchivalCountedDayTests` and `WholeSeriesDayTests`, and `CodingStandardsAuditTests+CopyScans.swift`, whose count scan's baseline goes from 263 to 258; and three proofs;
    - `Docs/EditableContent/`: answer 237's 3 blocks added and 135 ranges re-pointed; answer 260's corpus block re-keyed, 5 added, 4 retired and 77 re-pointed; answers 261's and 263's 2 re-keyed in place, 13 added, 3 retired and 131 re-pointed (`Amendment-Log.md`'s last three bullets);
    - `Planning/app-copy-strategy/Whole-series-lines-2026-12-06.md` (answers 265 and 266) and the copy strategy's line beside D2 (566).
  - **L116's finding** (answer 258): `Docs/EditableContent/06-Archives.md`'s header and its row in the README's table say 276 blocks, the file's count by its `<!-- SOURCE:` comments, where both said 275 since L105 (#2180) added `centralFiles.rolls.correctedNote`. The row adds no block to that file.
  - **Not seen in the app.** The exports are files: the proofs call the builders as the views do, and `ExportProofAppStringsTests` holds each view's call to the proofs', and `ManifestStore`'s setting of the read's time beside the diff. No export was made in the app, online or off, on a device that holds every volume.
  - **Record (2026-12-06, `claude/l118-export-scope`).** From `v2` at `58ed26ed` (#2185, L110), in the worktree `cranky-wright-7b65e3`. Commits: `586045fc` (answer 237's tests alone, shown first), `e8f80b49` (its fix, proofs and EditableContent), `cb200cfa` (its records), `40a79bc5` (answer 260's tests alone), `83eed64e` (its fix), `7de4ccea` (answers 261's and 263's tests alone), `17a4cba6` (their fix, proofs and EditableContent), `5647173e` (the records), `6cfe2993` (answer 266's note) and the landing set's record after it.
    - **Runs,** as development jobs on the heavy lock:
      - each set shown first, as above;
      - answer 237's: the kit and the proofs, 13:49:12 to 13:49:44 UTC; then one job, 13:59:30 to 14:10:11 UTC: the kit's build, without a warning; `swift test`, 40 runs, 5,896 tests in 704 suites, none failed and no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, with the two known residues alone; and the 22 suites the row touches or whose scans read its files, 262 tests, none failed or skipped;
      - answer 237's landing set, at `cb200cfa` on `58ed26ed`, 14:16:07 to 14:35:48 UTC: `swift test`, 5,896 tests in 704 suites, and the unit target, 9,292 tests in 1,176 suites, none failed in either; the Mac build with the two known residues alone; and hygiene, 6 of 6. Answers 260 to 265 came after it, so the row lands on a later set;
      - answer 260's, on its fix before its commit, 15:13:06 to 15:22:58 UTC: the kit's build; `swift test`, 40 runs, 5,904 tests in 705 suites, none failed; build-for-testing, the two known residues alone; and the suites the row touches, 497 tests, none failed or skipped;
      - answers 261's and 263's, on their fix before its commit: the kit's build, without a warning, and `swift test`, 15:56:30 to 15:59:45 UTC, 40 runs, 5,918 tests in 706 suites, none failed but the three proofs that moved, rewritten by design, and the proof suites read back, 67 tests in 8 suites, passed; then one job from 16:04:10 UTC: the mutations above; build-for-testing, the two known residues alone; and the unit target, 16:06:12 to 16:21:44 UTC, with the app removed first: 9,314 tests in 1,178 suites, 9,296 passed, none failed, 17 skipped and 1 an expected failure, nothing restarted, and the row's 29 tests passed once each;
      - the landing set, at `6cfe2993` (tree `cff3674c`) on `58ed26ed`, 16:26:20 to 16:45:50 UTC, in one `Scripts/heavy.sh` call: the kit's build, without a warning; `swift test`, 40 runs, 5,918 tests in 706 suites, none failed; build-for-testing on the iPhone 17 under iOS 27.0, the two known residues alone; the unit target, with the app removed first, 9,314 tests in 1,178 suites, 9,296 passed, none failed, 17 skipped and 1 an expected failure, nothing restarted, no retry of the colour-picker test needed, and the row's 29 tests passed once each; the `FRUSExplorerMac` build, the two known residues alone; and hygiene, 6 of 6. After it, only these records changed;
      - `Scripts/check_repo_hygiene.py`, 6 of 6.
    - **EditableContent's ranges,** by a port of `EditableContentKeyTests`' rule run on the tree after the last Swift edit: every ranged block holds its key, none re-pointed by hand. The 25 that hold their key without starting on it are the base's own.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the PR, and the memory hub's record.
  - **Merged** as #2186, `355e1e31`, a squash onto `58ed26ed` (#2185, L110) at 17:35:24 UTC on 2026-12-06, from its head `cda1c985`, whose tree, `1aff57a5`, it keeps; it closed no issue. A and B passed on the pull request (B in 46 minutes), and C is skipped on pull requests; the landing set ran at `6cfe2993` (tree `cff3674c`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-2a, at its head.

- **L119: the screens name each volume fully** (§3's *Found by L104*; the owner's answer 238, "Row after L118", at 02:51:39 UTC on 2026-12-06, which left the route to the row; decisions 578 to 581).
  - **The defect:** since L104 (#2175), a full citation names eight volumes more fully than the manifest's `title` does, and every screen that shows a volume's title showed `title`. So on screen:
    - `frus1877app` read as `frus1877`, word for word;
    - `frus1894app2` read as *Foreign Relations of the United States, 1894*;
    - `frus1961-63v07-09mSupp` never said it is the microfiche supplement;
    - the five 1872 Part II volumes read by their part and number alone, without *Papers Relating to the Treaty of Washington*.
  - **The fix:**
    - **the kit:** `VolumeManifestEntry.displayTitle` is `citationTitle`, and `displayTitle(of:volumeId:)` gives the same from a title and an id (`ManifestModels.swift` 1.2). `titleMatchText` is the text a list's filter matches. `CitationFormatter`'s rule moved into `citationTitle(of:volumeId:)`, its output unchanged, and three of the kit's outputs read `displayTitle` (decisions 578 and 579);
    - **the app:** 95 reads in 56 files that show a volume's title read `displayTitle` (579); 11 in 8 files that match typed text read `titleMatchText` (580); and the reading history refuses a stored title equal to its volume's in either form (581);
    - **unchanged:** `manifest.json`, `title`, the index and every saved row. No index version, no stored property, nothing for CloudKit.
  - **As a reader meets it,** seen in the simulator at `9766e7ba`, 20:04:30 to 20:13:50 UTC, the app installed over the one there:
    - **the iPhone 17 under iOS 27.0:**
      - in All Volumes, *Treaty of Washington* lists the five 1872 Part II volumes, each ending *Papers Relating to the Treaty of Washington* on six lines;
      - *Affairs in Hawaii* finds `frus1894app2`, which Title order files under A as *Appendix II, Affairs in Hawaii*;
      - its page's header names it in full, and its breadcrumb's last crumb is truncated at its cap (#237);
      - Browse's search finds it under *Volumes (1)*;
      - the 1961–1963 subseries lists the supplement in full, between Volumes VII and VIII;
    - **the iPad Pro 13-inch (M5) under iOS 27.2,** in the two-pane Browse:
      - the same two filters in All Volumes' detail column, each 1872 row on three lines;
      - Title order files `frus1894app2` under A and the five 1872 volumes under T, each with its own key;
      - the pages of `frus1894app2` and `frus1872p2v1` name each volume in full in its header;
      - no breadcrumb shows at a regular width (#238);
    - **on both,** the page's navigation title drew one line (§3, *Found by L119*).
  - **The Mac:** checked by its build, not seen, and the check copy was not needed. Decision 579's census took in the Mac app's build, and its screens read `displayTitle` as iOS's do. The eight shown titles run 76 to 211 characters, and the manifest already holds titles of up to 498 (`frus1865p4`), which the same views draw.
  - **Shown first** (decision 183) by `VolumeDisplayTitleTests` alone at `7b808b0c`, the tests on `bd843643`, 19:32:46 to 19:35:25 UTC: 4 of its 5 tests failed, with 26 issues:
    - no two volumes share a shown title: 1 issue, `frus1877` and `frus1877app`;
    - Browse shows each volume by its citation's title: 9;
    - the citation's words find the volume, in All Volumes and in onboarding: 8, four queries finding nothing in either;
    - a stored title naming the volume is refused in either form: 8, one for each of the eight;
    - the control passed, as it must: every manifest title still finds its volume, and so does the supplement's own wording.
  - **The writer's test,** `DocumentViewTests.recordReadingHistoryRefusesTheShownVolumeTitle`, calls `displayTitle`, so it could not be built on the base. Its teeth were shown at the fix by mutation, 20:14:08 to 20:16:41 UTC:
    - with the rule's shown-title arm removed from `HistoryPaneSnapshot.swift`, it failed with 1 issue: a failed load from a link into `frus1894app2` stored the shown title as the visit's. The rule's own test failed with 8, and the 15 other tests of the two suites passed;
    - the file was restored from its saved copy, and its hash and the tree's diff read back unchanged;
    - on the fixed source, the two suites and `ExportProofAppStringsTests` passed, 22 tests in 3 suites.
  - **The tests:**
    - **new:** `VolumeDisplayTitleTests` (5 tests); `FullCitationNamesItsVolumeTests.displayTitleIsTheCitationTitle`, in the kit's `CitationFormatterTests.swift` (`displayTitle` and `displayTitle(of:volumeId:)` equal `citationTitle` for all 553 volumes, and only the supplement's `titleMatchText` has two lines); and `DocumentViewTests.recordReadingHistoryRefusesTheShownVolumeTitle`;
    - **moved:** six test reads in five files that compute what a screen shows now read `displayTitle`;
    - **re-taken:** `ExportProofAppStrings`' digest of the semantic map's `exportGraphCSV()` (1.6). Its table names a volume by `displayTitle`, and the proof prints the preamble alone.
  - **The manuals:** both said a citation the app made resolves to its document "for all but two of the 553 volumes", untrue since L104 (`ownCitationsAreNeverBestGuesses` excuses no volume). Both now say *in any of the 553 volumes* (`Docs/iOS-User-Manual.md`, *Find by citation*; `Docs/macOS-User-Manual.md`, *Paste Citation*).
  - **Captures:** none needs a retake. Those that show volume titles show none of the eight: `ipad/browse-all-volumes` and `macos/browse-all-volumes` (Published order, the 2020s), `ipad/browse-corpus-drill`, `ipad/browse-scopes-editor`, `ipad/onboarding-volumes`, `ipad/citation-batch`, `ipad/citation-paste` and `macos/browser`.
  - **EditableContent:** no key, value or range changes. The row changes what the views pass to `Text`, not their strings, and `EditableContentKeyTests` passed at the fix.
  - **Files:**
    - the kit: `ManifestModels.swift`, `CitationFormatter.swift`, `CollectionContentAssembly.swift`, `SemanticSearchBackend.swift` and `TripPacketBuilder.swift`;
    - 57 app files;
    - the tests: `VolumeDisplayTitleTests.swift` (new), `CitationFormatterTests.swift`, `DocumentViewTests.swift`, the five files of the moved reads and `ExportProofAppStrings.swift`;
    - both manuals.
  - **Record (2026-12-06, `claude/l119-volume-titles`).** From `v2` at `bd843643` (#2187, Copy-2a), in the worktree `l100-series-iphone-20f3cc`. Commits: `7b808b0c` (the tests alone, shown first), `9766e7ba` (the fix), `8aa0b655` (the map's pin and the manuals), `00e75495` (the records) and the landing set's record after it.
    - **Runs,** as development jobs on the heavy lock:
      - shown first, as above;
      - at `9766e7ba` (tree `50a32d0e`), 19:47:19 to 20:04:10 UTC, in one job:
        - the kit's build, without a warning;
        - `swift test`: 40 runs, 5,919 tests in 706 suites, none failed;
        - the `FRUSExplorerMac` build, and build-for-testing on the iPhone 17 under iOS 27.0, each with the two known residues alone;
        - 393 of the unit target's suites, those that read the row's files and the source scans: 3,090 tests, 3,082 passed, 7 skipped and nothing restarted. One failed, `ExportProofAppStringsTests`' pin of the map's `exportGraphCSV()`, re-taken after the run;
      - the simulator check, 20:04:30 to 20:13:50 UTC, one job holding the lock while the screens were looked at: the iPhone with that build, then the iPad with the app built for it (85 s). Each simulator was shut down after;
      - the mutation, as above, in one job;
      - `Scripts/check_repo_hygiene.py`, 6 of 6;
      - **the landing set,** at `00e75495` (tree `f0b463f9`) on `bd843643`, 20:23:27 to 20:43:08 UTC, in one `Scripts/heavy.sh` call under the flag *landing L119*:
        - the kit's build, with nothing to compile since the development job's;
        - `swift test`: 40 runs, 5,919 tests in 706 suites, none failed, and no proof rewritten;
        - build-for-testing on the iPhone 17 under iOS 27.0, with nothing to compile since the mutation's;
        - the unit target, with the app removed first: 9,324 tests in 1,179 suites, 9,306 passed, none failed, 17 skipped and 1 an expected failure. Nothing restarted, the colour-picker retry was not needed, and the row's 7 tests passed once each;
        - the `FRUSExplorerMac` build, with the two known residues alone;
        - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the web edition's hand-over, as a comment on the PR, and the memory hub's record.
  - **Merged** as #2188, `8fcf1afe`, a squash onto `bd843643` (#2187, Copy-2a) at 21:32:31 UTC on 2026-12-06, from its head `80d82ca6`, whose tree, `d073da90`, it keeps; it closed no issue. A and B passed on the pull request (B in 43 minutes), and C is skipped on pull requests; the landing set ran at `00e75495` (tree `f0b463f9`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L120, at its head.

- **L120: a Mac lazy list's first scroll reaches its end** (§3's *Found by L115*; the owner's answer 240, "Row after L119", at 02:56:45 UTC on 2026-12-06; decisions 582 to 586).
  - **The defect:** on the Mac, a lazy stack or grid in a scroll view counts the rows it has not drawn by the ones it has, and a jump or a drag of the scroll bar to its foot stops where that count ends. An over-count is cut back at the end, so only an under-count stops short. L115 (#2177) fixed the Mac's lists and tables; it named four lazy stacks it did not reach. L120 measured each one the Mac compiles, 15 in 11 files at its base, in a harness that runs the app's own rows at the app's counts and scrolls itself (swiftc into a Mac app, built from L115's). On the base:
    - **the Search window's Tips panel** (a `LazyVGrid` under a 180-point cap): a first jump to its end stopped 102 to 103 points short at 640 points wide, the window's narrowest, 54 to 55 at 900 and 7 to 8 at 1,200, and a jump from halfway 16, 5 and 7;
    - **Series Maps' day card:** up to 8 points short, by which of the day's rows are on the device (81 at most);
    - **the document card's first hop:** up to 5 points short after a cycle of jumps and drags, with 3 documents cited and 161 citing (the most that cite one document; the most one cites is 69), and 2 with 40 and 40. A first figure, 302.5 points from nine tenths of the way down, was for a document citing 161, which none does, and is taken back (583);
    - **the Concordance's table,** the Mac's when the window is narrower than its columns (and the iPhone's): a cycle of jumps and drags over 300 lines ended 143 to 148 points short; with lines empty on one side, as a search for a signer gives, a first jump over 2,000 lines stopped 21 to 23 short.
  - **The fix:**
    - the Tips panel: `TipColumns` (`SearchSheet.swift`), a `Layout` that places each item where the grid's adaptive columns did, laid out whole. In the harness, which ran its source, all 15 items had the same frames both ways at 640, 900 and 1,200 points (582);
    - the cards' two lists are `VStack`s, each as wide as the card, as the lazy stack was (583);
    - the Concordance stays lazy, with one child per line, the line and its divider, and no text of a line empty (`ConcordanceView.holdingItsHeight(_:)`, a space where it is empty), so every child is one height and the count is exact (584);
    - onboarding's picker stays lazy, measured, with a comment at its stack (585);
    - `MacLazyStackSourceTests`, a census of the lazy stacks and grids the Mac compiles (586).
  - **After the fix,** 0 short in every run: the part-way matrix (a jump from a quarter, a half and nine tenths, and a drag from halfway, over every list and its variants), 115 runs; the Concordance with empty sides, 21 runs at 60, 300 and 2,000 lines; and the 161-cited case from nine tenths, 5 of 5.
  - **Measured and not short:** the map's legend (12 entries), Project Home's focus chips (16) and summary tiles (4 and one per corpus searched: 0, 4, 12 and 30 corpora, 28 runs), Analytics' source legend (6 to 12) and the rail's tiles (7). **Not in a scroll view of their own:** Browse's six tiles in a `List` row, Chronology's legend, the export sheet's formats on the Mac, and the exported figure's legend, drawn into an image.
  - **Onboarding's picker** (585): its 107 subseries are one line each. Its 553 volumes are one or two lines, and in the manifest's order, which it shows, every scroll reached the end, as it did with 24 two-line volumes added at the end or through the list in id order. Five other orders of the same rows stopped short by up to 1,869 points. Laid out whole, the rows held the main thread about 220 ms as the sheet opened, against 25 to 38 lazily.
  - **The cost** (the main thread's longest wait as a list opens, on the M5 Air): the day card 52 → 91 ms, the first hop 51 → 89, the Tips panel 30 → 22; the Concordance, kept lazy, 61 to 73 ms for 2,000 lines, where laid out whole it took 853 to 859.
  - **On the iPhone and iPad,** which share three of the four files:
    - the Tips panel is the Mac's alone (`SearchSheet.swift` compiles only for macOS);
    - the cards draw the same rows, each list as wide as the card as before: on an iPhone a card's list stands at most 96 points tall (`SeriesCardListHeight`), and the rows' height it reads (`rowsHeight`) is now exact for any count. `SeriesMapsViewsTests`, which reads each card's list against its rows (`seriesMaps.debug.cardRows`), passed on the iPhone 17 and the iPhone SE (3rd generation) under iOS 27.0, and on the iPad Pro 13-inch (M5) under iOS 27.2, its views case and its narrowed window's case each alone on a fresh boot. At every compact width each list stood 316 points wide, the card's width inside its padding, and exactly as tall as its rows: the day's 14.3 and the document's 75.3 points on the iPhone 17, 14.5 and 57.5 on the SE, and 51.5 and 57.5 in the narrowed iPad window;
    - the Concordance's lazy table is the iPhone's (P-3): a line draws as before, and a space stands where a side was empty, which draws nothing;
    - onboarding: a comment only.
  - **As the Mac draws it,** walked in the check copy (the owner's answer 274, "Walk"), scroll bars always shown, the first move a jump to the foot of the bar (an Option-click), read through accessibility (1.0 is the foot) and then five notches more:
    - **the Tips panel** at 640 points: on the base 0.9409, about 20 points short, the last note cut after its first line; fixed, at the foot with the note whole, every item where the grid had put it as the panel opened;
    - **the Concordance** at 640: on the base and fixed, at the end, over 616 lines (*Rusk*, a page of 100 documents), after the harness's cycle, and over 4,864 (*Soviet*);
    - **the day card** (21 July 1945, 81 documents): at the end on the base and fixed;
    - **the document card:** on the base at the end for the most cited document (frus1941v01 d372) and the most citing (frus1933v04 d56), d56 also from nine tenths. Laid out whole, d56's list stood 232.5 points wide where the lazy stack's was 316, a stack being only as wide as its widest row; with each stack filling the card's width, a second fixed copy drew it 316 points wide and a first jump reached its end;
    - **onboarding's picker** (unchanged): a first jump down the volumes landed on the last.
    - So the Mac's own screens confirm the Tips panel; the cards and the Concordance stopped short in the harness's cycles and shapes, and their change makes the count exact for any. The owner kept all four changes after the walk (answer 278, "Keep all four", at about 23:50 UTC).
  - **Shown first** (decision 183) by `MacLazyStackSourceTests` alone at `97b25f1d`, the tests on `8fcf1afe`, 23:18:48 to 23:23:04 UTC: build-for-testing on the iPhone 17 under iOS 27.0, with the two known residues alone, then the suite: 4 tests, 3 failed with 8 issues. The census differed on `App/SearchSheet.swift` and `Semantic/Series/SeriesSelectionCards.swift`; the Concordance's line was two children, the first a `Button`; and the row drew `line.left`, `line.right` and `sourceLabel(line)` as they are (6 issues). The census reader's 5 cases passed. The guard's test calls `holdingItsHeight(_:)`, which the base lacks, so it cannot fail there; the source test that holds the row to the guard is the one shown failing.
  - **The tests:** `MacLazyStackSourceTests` (4 tests, one of them 5 cases), in `ToolbarAccessibilityAuditTests.swift` beside L115's `MacListLastRowsSourceTests`; and `ConcordanceMetricsTests.theGuardPutsASpaceForNothing`, which drives the guard where the app is imported, since the census reads source alone.
  - **The manuals and EditableContent:** neither manual says how these lists scroll, so neither changes. No EditableContent key or value changes. 21 ranges moved with their lines, 13 in `05-Analytics.md` (`SeriesSelectionCards.swift`) and 8 in `07-Search-and-Browse.md` (`SearchSheet.swift`), re-pointed by a port of `EditableContentKeyTests`' rule: every ranged block holds its key, and each of the four files' starts on it.
  - **Captures:** none needs a retake. `macos/search-tips` shows the Tips panel's items at its top, where `TipColumns` places them as the grid did; the walk opened the panel at 640 points on the base and fixed, with every item in the same place.
  - **Files:** `SearchSheet.swift`, `SeriesSelectionCards.swift`, `ConcordanceView.swift` and `OnboardingView.swift`; `ToolbarAccessibilityAuditTests.swift` and `ConcordanceMetricsTests.swift`; `Docs/EditableContent/05-Analytics.md`, `07-Search-and-Browse.md` and `Amendment-Log.md`.
  - **Record (2026-12-06, `claude/l120-lazy-scroll`).** From `v2` at `8fcf1afe` (#2188, L119), in the worktree `l106-cloud-chronology-5b9899`. Commits: `97b25f1d` (the tests alone, shown first), `bd5ebaaa` (the fix, its tests and EditableContent's ranges), `d891efab` (the records; the tested commit, tree `4f1d09c9`) and the landing set's record after it.
    - **Runs,** as jobs on the heavy lock:
      - shown first, as above;
      - the walk (answer 274), on check copies built through `Scripts/heavy.sh`: the base at `8fcf1afe` and the fix at walk commit `7e3a417b`, 22:46 to 22:54 UTC, then the fix at walk commit `340e0ccf`, 23:23 to 23:27 UTC, both walk commits on no branch. The fix, `bd5ebaaa`, carries `340e0ccf`'s `FRUSExplorer/` tree (`d93ccde0`), as each fix commit before it did. The copy was quit after, its preferences restored (187 keys, none differing) and full control released;
      - a first development set, at `39d89055`, stopped at build-for-testing (23:36:10 UTC): the guard's test sat in the census's suite, which does not import the app. It moved to `ConcordanceMetricsTests`, and the fix was amended to `8d59b674`;
      - the development set at `8d59b674` (tree `c0012dcf`), 23:37:16 UTC on 2026-12-06 to 00:09:31 UTC on 2026-12-07, in one job:
        - the `FRUSExplorerMac` build, with nothing to compile since the first set's at `39d89055`, whose app tree it shares, and which had the two known residues alone;
        - build-for-testing on the iPhone 17 under iOS 27.0: one new warning, the guard's test calling a view's static, which is the main actor's, from a nonisolated test (4 lines). The test runs on the main actor since;
        - the unit target, with the app removed first: 9,329 tests in 1,180 suites, 9,310 passed, 17 skipped and 1 an expected failure, and nothing restarted. One failed: `SearchTipsWiringTests.macPanelChrome`, which read the lazy grid's `.adaptive(minimum:)` and now reads `TipColumns(minimumWidth:)`. The row's five tests passed;
        - `SeriesMapsViewsTests` on the iPhone 17: 3 tests, 2 passed and the narrowed window's skipped, as on an iPhone (512 s);
        - its views case on the iPad Pro 13-inch (M5) under iOS 27.2, alone on a fresh boot in Windowed Apps: 1 of 1 (413 s);
        - `Scripts/check_repo_hygiene.py`, 6 of 6;
      - the two test fixes amended into the fix, `bd5ebaaa`, whose app tree is the same;
      - at `bd5ebaaa` (tree `a5993c22`), 00:11:03 to 00:28:27 UTC on 2026-12-07, in one job:
        - build-for-testing on the iPhone 17 under iOS 27.0, its one warning line the known AppIntents note;
        - the row's three suites there, the app removed first: `MacLazyStackSourceTests`, `ConcordanceMetricsTests` and `SearchTipsWiringTests`, 29 tests, all passed;
        - `SeriesMapsViewsTests` on the iPhone SE (3rd generation) under iOS 27.0, by its id: 3 tests, 2 passed and the narrowed window's skipped (593 s);
        - its narrowed window's case on the iPad Pro 13-inch (M5) under iOS 27.2, alone on a fresh boot in Windowed Apps: 1 of 1 (332 s);
      - **the landing set,** at `d891efab` (tree `4f1d09c9`) on `8fcf1afe`, 00:31:38 to 00:47:40 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing L120*:
        - build-for-testing on the iPhone 17 under iOS 27.0, with nothing to compile since the development job's;
        - the unit target, with the app removed first: 9,329 tests in 1,180 suites, 9,311 passed, none failed, 17 skipped and 1 an expected failure. Nothing restarted, the colour-picker retry was not needed, and the row's 5 tests passed once each;
        - the `FRUSExplorerMac` build, with nothing to compile since the development jobs';
        - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the memory hub's record. No shared code changed, so the web edition is owed nothing.
  - **Merged** as #2189, `d75f698e`, a squash onto `8fcf1afe` (#2188, L119) at 01:42:21 UTC on 2026-12-07, from its head `fb0035f8`, whose tree, `915b6d12`, it keeps; it closed no issue. A and B passed on the pull request (B in 49 minutes), and C is skipped on pull requests; the landing set ran at `d891efab` (tree `4f1d09c9`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-2, at its head.

- **Copy-4: the checks.** The strategy's §3.4: three scans and the readability report.
  - **Waits on:** D3, put to the owner first.
  - **Done:** the scans and baselines are merged, and the report runs.
  - **Owed:** `swift test` where the scans read kit code.
  - **Found by Copy-3** (decision 625): the report counts a plate's paragraphs only, against about 100 words, or 125 with a scope's sentence (608), where `Planning/app-copy-strategy/proof_metrics.py` still counts everything but the title and the credit. And it ends a sentence at a period inside a closing quotation mark (`.”`), which every quoted scope name now puts there (622), and where the script's splitter does not.
  - **Carries** the owner's answers on Copy-3's choices and the coverage scan, which its brief's additions list as items 1 to 5: the labels sentence reworded (627), the era and archival color sentences corrected (629), a scope's name that ends in punctuation (630), the markers' plate sentence (631), and the coverage scan, failing on new gaps (636).
  - **Record (2026-12-08, `claude/copy-4-checks`).** From `v2` at `cd21091f` (#2194, L112), in the worktree `wonderful-albattani-6c53f7`, on the owner's answer 337 ("start copy-4 with a stop at 99%", at 03:07:19 UTC on 2026-12-08; 654). Commits: `02ca54f8`, `42e8f25b`, `d44eae12`, `3fed5043` and `49394620`, the change; `82788515`, this record; `48d3754b`, the fix the first landing set asked for, the tested commit; then the landing sets' record.
    - **The scans:** no text the reader is shown names an internal (656), writes an ungrouped number (657), or is prose with neither a block nor a proof (658), each against a baseline that can only shrink (655): 3, 78 (and 29 exempt) and 625 entries at `cd21091f`.
    - **The report** runs, by 608's measure with 625's two findings settled (659).
    - **The texts:** the labels sentence over a scope (627), the era and archival color sentences (629), a scope's name that ends in punctuation (630), and the markers' own sentences (631, 661), each key kept (660). **The proofs:** a fourth situation on the three maps, a small collection, its chronology under the era lens (662).
    - **The gaps, shown first** (decision 183):
      - the scans, 03:20:20 to 03:23:10 UTC, before their baselines were written: `CodingStandardsAuditTests`, 73 tests in 1 suite, 3 failed, the three scans of the tree, which flagged 4 internal names, 107 numbers and 625 prose keys. One of the 4 was the rule's own (*export BibTeX/RIS* read as a path), which the rule now passes and a fixture holds;
      - the texts, at `cd21091f` with only the row's `SeriesMapsRulesTests.swift`, in a copy of the tree, 03:35:58 to 03:37:50 UTC, the package built from empty: 33 tests in 1 suite, 13 issues in 5 tests: 6 in the two tests of a name that ends in punctuation (630), 5 in the labels sentence's two (627), and 2 in the chronology's plate, the era and archival color sentences (629);
      - the markers (631), read from the code and the proofs: at `cd21091f` both figures put the CSV's caveat on the plate whole (`SemanticMapSpikeView`, `figureCaveat`), and no proof drew a scope small enough to show it.
    - **Measured:** the proofs, by `proof_metrics.py` 1.1, at `cd21091f` and at the change (§3, *Found by Copy-4*).
    - **EditableContent:** in `05-Analytics.md`, 9 blocks' texts changed with their strings and 2 blocks added; 134 ranges re-pointed, 123 in `05` and 11 in `08-Reading-Research-Collections.md`; a bullet in the Amendment Log.
    - **The manuals:** both say a figure with markers says so on its plate, where they said among its caveats.
    - **Checks by reading:** the decisions run from 499 to 662 with none repeated, and the plan's 60 headings have no duplicate; no new line of this plan holds either string the plan of record's test reads.
    - **The development jobs,** each one `Scripts/heavy.sh` call by the side-row loop:
      - 03:14:07 to 03:17:13 UTC: build-for-testing from empty on the iPhone 17 under iOS 27.0, exit 0, the two known residues alone;
      - 03:20:20 to 03:23:10 UTC: the scans before their baselines (above);
      - 03:26:28 to 03:28:23 UTC: `swift build --target FRUSCoreKit`, exit 0, no warning; `swift test --filter` on `SeriesMapsRulesTests`, `SemanticMapMarkersTests` and `ExportProofTests`, 81 tests in 7 suites, 3 issues: the three map proofs rewritten, which `d44eae12` holds;
      - 03:28:43 to 03:32:12 UTC: build-for-testing, exit 0; six app suites, 145 tests, 1 failed: the range gate, naming 10 blocks whose lines in `SemanticMapLens.swift` the lens's history and color sentences had moved;
      - 03:35:58 to 03:37:50 UTC: the texts' gaps at `cd21091f` (above);
      - 03:42:45 to 03:49:13 UTC, at `49394620`, with Planning being written: `swift build --target FRUSCoreKit`, exit 0, no warning; `swift test`, 40 runs, 5,934 tests in 708 suites, all passed, and no proof rewritten; build-for-testing, exit 0; eight app suites (`CodingStandardsAuditTests`, `EditableContentKeyTests`, `ResearchGuideCoverageTests`, `ArchiveVisitMacToolbarFitTests`, `AppSourceTreeTests`, `SeriesMapsRulesTests`, `SemanticMapMarkersTests` and `ExportProofTests`), 158 tests, all passed, the scans writing their lists and the coverage totals;
      - hygiene, 6 of 6, at 03:49 UTC.
    - **The first landing set,** at `82788515` (tree `4062fd67`) on `cd21091f`, 03:51:07 to 04:11:21 UTC on 2026-12-08, in one `Scripts/heavy.sh` call under the flag *landing Copy-4*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,934 tests in 708 suites, all passed, and no proof rewritten;
      - build-for-testing on the iPhone 17 under iOS 27.0: 3 compile steps, exit 0, the AppIntents note alone;
      - the unit target, with the app removed first: 9,354 tests in 1,183 suites, 9,335 passed, 1 failed, 17 skipped and 1 an expected failure, and nothing restarted. The row's five scan tests passed by name. The failure was `ExportProofAppStringsTests`' *Each function whose wiring a proof copies is the source it copied*, which holds a digest of each app function a proof copies: the row had changed two, `exportMapFigure` and `exportGraphFigure`, and no development job had run that suite;
      - the `FRUSExplorerMac` build from empty: 766 compile steps, exit 0, the residues alone (4 lines of `GeneratedSummary`'s redundant conformance, 1 of the AppIntents note);
      - hygiene, 6 of 6.
    - **The fix,** read by the orchestrator before the second set: the proofs' copy already held the new wiring (`ExportProofTests`, the markers' caveat to the figure's method and their sentences to the plate), so the two entries in `ExportProofAppStrings.builders` are re-taken from the failure's own lines, 51 and 30 lines, with the file's history (1.2), at `48d3754b`.
    - **The second landing set,** at `48d3754b` (tree `6c46b06a`) on `cd21091f`, 04:13:47 to 04:34:02 UTC on 2026-12-08, in one `Scripts/heavy.sh` call under the flag *landing Copy-4*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,934 tests in 708 suites, all passed, and no proof rewritten; none failed, so #2193's retry was not needed;
      - build-for-testing on the iPhone 17 under iOS 27.0: 5 compile steps, exit 0, the AppIntents note alone;
      - the unit target, with the app removed first: 9,354 tests in 1,183 suites, 9,336 passed, 17 skipped and 1 an expected failure; none failed, so #1360's retry was not needed, and nothing restarted. The row's five scan tests passed by name, and so did `ExportProofAppStringsTests`. The scans' totals: 2,182 prose keys, 1,544 with a block, 13 more in a proof alone, 625 with neither;
      - the `FRUSExplorerMac` build: nothing to compile, exit 0;
      - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the web hand-over, since kit code changed, and the memory hub's record.

- **L111: two parsers for a launch's re-index** (#2145, decision 505). **After 1.1** (answer 275).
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

  - **Copy-2a's finding:** with no scope chosen, the exports of Corpus, Person and Cross-Reference Analytics print *Scope: Whole corpus*, where their scope bar now reads *All indexed volumes* (decision 575). §3, *Found by Copy-2a, taken into Copy-5*, has what it reads.
  - **Waits on:** Copy-3, which has landed (#2191). D4 and D5 are taken (635 and 637).
  - **Starts** after the usage reset, with Copy-4 and Copy-6m (answer 316, 637).
  - **Carries** the owner's answers on Copy-3's choices, which its brief's additions list as items 1 and 2: a slice's short plate (632), and the Word Cloud image's method fields (633).
  - **Done:** each surface's proof at its budget, or the gap stated.
  - **Owed:**
    - kit code: `swift test` and the web hand-over;
    - pins re-taken (`CollectionRenderingPinTests`, after L107 and before or after L112, whichever lands second re-takes);
    - EditableContent re-pointed.

- **Copy-6m: screens, the main paths** (decision 503).
  - **Scope:** Search, the reader, Collections and the first run. String assembly moves out of the views there, and the once-per-release census of visible text gets its first run.
  - **L114's finding** (answer 255): the cross-reference graph's *Graph Error* gives a reader's words in place of the store's (`CrossReferenceStore: query failed — …`). §3, *Found by L114, taken into Copy-6m*, has what it reads.
  - **Waits on:** Copy-1 and Copy-2.
  - **Files:** it meets L109's and L110's files, so it lands after them.
  - **Owed:** proofs for those paths; EditableContent; the stale captures it makes, named for T3.

- **L112: a collection's exports, polish** (#2109, #2108; the 2026-11-25 plan's §5, *Found by L55*).
  - **#2109:** a section's and a block's contents rows link to their headings, as a document's row does.
  - **#2108:** a collection's PDF carries an outline of its documents (`CGPDFContextSetOutline`).
  - **L55's finding:** the web page prints its word cloud before its contents list, where Word and the PDF print it after (`CollectionItemHTMLRenderer.pageHTML`).
  - **L107's findings** (answers 222 to 224): printed with no break chosen, the web page's notes begin the page after each document's text; two tables Word joins into one, 219 pairs in 79 volumes; and a table's label row written as an ordinary row in Word, 362 tables in 67 volumes. §3, *Found by L107, taken into L112*, has each one's measurement.
  - **Files:** L107's.
  - **Owed:** pins re-taken; `swift test`; the web hand-over.
  - **Record (2026-12-08, `claude/l112-collection-exports-polish`).** From `v2` at `bb91267d` (#2192, L113), in L113's worktree, `l113-passages-page-link-61c8e1`, on the owner's answer 328 ("start L112. Set the step boundary at 99%.", at 00:37:55 UTC on 2026-12-08; 646). Commits: `981e2eec`, the change; `b85f84f7`, this record, the tested commit; then the landing set's record.
    - **#2109:** a section's and a block's contents rows lead to their headings, on the web page, the preview and the PDF, as a document's row does (647), and look as they did (648). **#2108:** the PDF's outline is its contents list (649). **L55's finding** no longer holds: the web page has printed its word cloud after the contents list since L68 (#2089, decision 321), as Word and the PDF do, so nothing changed for it. **L107's findings:** with no break chosen, the printed web page turns after each document's section, its notes with it (650 and 651); in Word, two tables printed together stay two (652), and a table's leading label rows are header rows (653).
    - **The gaps, shown first** (decision 183), at `bb91267d` with only the new tests:
      - 00:52:09 to 00:53:57 UTC, the package built in 96 s: `swift test --filter CollectionExportPolishTests`, 5 tests in 1 suite, 24 issues. The four gap tests failed with 19: no section's or block's row led anywhere, the printed page broke after each document's text, two tables touched in Word, and no label row was a header row. The fifth, `labelRowsLeaveTheReaderAsItWas`, shows no gap: its 5 issues were its empty pins, which took their values from that run;
      - 00:55:22 to 00:59:59 UTC: build-for-testing on the iPhone 17 under iOS 27.0, then `CollectionPDFPolishTests`, 2 tests in 1 suite, both failed: the PDF's contents led to 8 places for its 11 rows, and the PDF had no outline.
    - **Measured:** the printed web page in Chromium (headless Chrome's print to PDF) and in WebKit (`WKWebView.printOperation(with:)`, the call the Mac's File ▸ Print makes), on US Letter, read page by page with PDFKit (650); `frus1955-57v06`'s d19 through the Word exporter (652 and 653). The pages and the package were written from the corpus at `e971439bc` by a throwaway suite, deleted before the commit.
    - **EditableContent:** in `08-Reading-Research-Collections.md`, one block's text changed with its string (`collection.page.break.formatDefault.sentence`, 651); 19 ranges re-pointed, 18 in `08` and 1 in `07-Search-and-Browse.md`; a bullet in the Amendment Log.
    - **The manuals:** both say each contents row leads to its document, section heading or apparatus block in the PDF, the web page and Word; that the PDF's outline lists the same rows; that a printed web page starts a new page after each document; and that Word keeps two tables two and repeats a table's label rows on each page it runs onto.
    - **Checks by reading:** the decisions run from 499 to 653 with none repeated, and the plan's 57 headings have no duplicate; no new line of this plan holds either string the plan of record's test reads. `CollectionExportContrastTests` meets no new colour: the rows' rule is `color: inherit`, which it skips, and they are drawn in the colour, and on the panel, they were. Four comments that said an absent page choice prints as 1.0 did, no longer so for the printed web page, now say each format's own.
    - **The development jobs,** each one `Scripts/heavy.sh` call by the side-row loop, on the change before its commit:
      - 01:00:54 to 01:01:36 UTC: `swift test --filter` on the row's package suites with the throwaway suite, 523 tests in 74 suites, 18 issues in 9 tests: the three page pins, and six tests that read the pages' old print rules, contents rows and block titles. Each was brought to the change;
      - 01:14:47 to 01:22:23 UTC: the row's package suites, 522 tests in 73 suites, 3 failed, the three page pins, each page 123 bytes over the interim pins, the two print rules added since; build-for-testing on the iPhone 17 under iOS 27.0, exit 0, the two known residues alone; the row's app suites, 53 types named, 515 tests in 52 suites, 5 issues in 3 tests: L48's gap test, which read the old print rule, and two of the tagged PDF's, which counted its links and pages as they were. Each was brought to the change;
      - 01:24:37 to 01:34:44 UTC: the three page pins re-taken from their own failure lines, with the reason above them (`CollectionRenderingTests` 1.15: 492, 300 and 340 bytes over `bb91267d`'s, each change's bytes exactly); `swift build --target FRUSCoreKit`, exit 0, no warning; `swift test`, 40 runs, 5,931 tests in 708 suites, all passed, and no proof rewritten; build-for-testing, 29 compile steps, exit 0, the two known residues alone; the row's 11 app suites, named by type, 275 tests in 11 suites, all passed; the `FRUSExplorerMac` build, exit 0, 766 compile steps, the residues alone (4 lines and 1); hygiene, 6 of 6.
    - **The landing set,** at `b85f84f7` (tree `869c0db7`) on `bb91267d`, 01:37:12 to 01:57:34 UTC on 2026-12-08, in one `Scripts/heavy.sh` call under the flag *landing L112*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,931 tests in 708 suites, all passed, and no proof rewritten; none failed, so #2193's retry was not needed;
      - build-for-testing on the iPhone 17 under iOS 27.0: 7 compile steps, exit 0, the two known residues alone;
      - the unit target, with the app removed first: 9,346 tests in 1,183 suites, 9,328 passed, 17 skipped and 1 an expected failure; none failed, so #1360's retry was not needed, and nothing restarted. The row's two suites passed by name;
      - the `FRUSExplorerMac` build: nothing to compile, exit 0;
      - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the web hand-over, since kit code changed, and the memory hub's record.
  - **Merged** as #2194, `cd21091f`, a squash onto `bb91267d` (#2192, L113) at 02:54:12 UTC on 2026-12-08, from its head `1f3f4068`, whose tree, `5193a2f4`, it keeps; it closed #2108 and #2109. A and B passed on the pull request (B in 54 minutes), and C is skipped on pull requests; the landing set ran at `b85f84f7` (tree `869c0db7`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by Copy-4, at its head.
  - **The owner kept all seven** of its choices, 647 to 653, one at a time (answer 329, "Go through them"; 330 to 336, each "Keep it").

- **L113: left-out passages marked, and a page link to the printed page** (#2090, #2107).
  - **#2090:** a document's settings say how many passages are left out and mark which.
  - **#2107:** a page link into a volume not on the device offers history.state.gov's page, `…/historicaldocuments/{volume}/pg_{n}`, which shows the scan with *Show Documents on this Page*. Its filer measured 200 for `frus1961-63v06/pg_315`, and 404 for a page the volume does not have and for a microfiche supplement's `pg_1`.
  - **Files:** `CollectionEntryInspector.swift` (after L109), `FRUSCoreKit/TEI/` (`PageLink`), the reader's link handling.
  - **Owed:** `swift test`; the web hand-over; the in-app browser's host rule (decision 136) read before opening a page.
  - **Starts** at once, before the copy rows (answer 318, 638).
  - **Record (2026-12-07, `claude/l113-passages-page-link`).** From `v2` at `030d40d8` (#2191, Copy-3), in the worktree `l113-passages-page-link-61c8e1`, on the owner's answer 318 ("start L113. it doesn't need to hold.", at 21:49:01 UTC on 2026-12-07; 638). Commits: `5cacd478`, the change; this record.
    - **#2090:** the kit's resolution names the passages it leaves out (639), and the document's settings mark each one *Left out*. **#2107:** one address rule (640); Browse's notice of a followed page offers the printed page in the built-in browser sheet, for a catalogue volume not on the device and for a page the device's copy prints but can't open (641, 642 and 645), and nowhere else (643 and 644).
    - **The gaps, shown first** (decision 183): #2090 at `030d40d8` with only the new test, where `swift test --filter CollectionLeftOutPassagesTests` failed, *Expectation failed: one != other* (22:03:00 UTC, the package built from empty in 98 s); #2107 read from the code and measured, where a link in 1952–54 vol. XIII, part 2's index to page 76 of part 1, with part 1 not on the device, landed on Browse's notice with the download alone, and the site answers 200 for the page.
    - **Measured:** the corpus at `e971439bc`, by script, and history.state.gov by HEAD request alone (641 to 644).
    - **EditableContent:** in `08-Reading-Research-Collections.md`, 2 blocks added; 60 ranges re-pointed, 2 in `07-Search-and-Browse.md`, 54 in `08` and 4 in `09-Settings-and-App.md`; the README's row and a bullet in the Amendment Log.
    - **The manuals:** both describe the mark, the button and where it opens, and name a volume's index first among the links that reach Browse's notice.
    - **Checks by reading:** the decisions run from 499 to 645 with none repeated, and the plan's 55 headings have no duplicate; no new line of this plan holds either string the plan of record's test reads.
    - **The development jobs,** each one `Scripts/heavy.sh` call by the side-row loop, on the change before its commit; the Swift is unchanged since the first:
      - 22:06:24 to 22:06:57 UTC: `swift build --target FRUSCoreKit`, exit 0; `swift test --filter` on the row's package suites, 37 tests in 8 suites, passed;
      - 22:07:33 to 22:15:38 UTC: build-for-testing on the iPhone 17 under iOS 27.0, exit 0, the two known residues alone (4 lines of `GeneratedSummary`'s redundant conformance, 3 of the AppIntents note); the row's 11 suites there, named by type, 142 tests: 141 passed and 1 failed, the range gate, before the re-point. The row's four tests passed by name;
      - 22:17:50 to 22:24:15 UTC: the kit build, exit 0, no warning; `swift test`, 40 runs, 5,926 tests in 707 suites, all passed, and no proof rewritten; the `FRUSExplorerMac` build from empty, 766 compile steps, exit 0, the residues alone (4 lines and 1); the three gates, 93 tests, 1 failed, the range gate, naming three blocks without a symbol field that the re-point's script had not read;
      - 22:25:12 to 22:27:38 UTC, at the change's tree, `3e40db9e`: `EditableContentKeyTests`, `CodingStandardsAuditTests` and `ResearchGuideCoverageTests`, 93 tests in 3 suites, all passed;
      - hygiene, 6 of 6.
    - **The first landing set,** at `7feb367f` (tree `d97ecee6`) on `030d40d8`, 22:29:39 to 22:48:53 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing L113*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,926 tests in 707 suites, all passed, and no proof rewritten;
      - build-for-testing: nothing to compile since the development job's;
      - the unit target, with the app removed first: 9,339 tests in 1,181 suites, 9,320 passed, 1 failed, 17 skipped and 1 an expected failure, and nothing restarted. The row's four tests passed by name. The failure was `MacSheetToolbarPlacementAuditTests`: Browse's notice presents `InAppBrowserView` in a sheet on the Mac, and the audit's entry for that view did not list it. The development jobs had not run that suite;
      - the `FRUSExplorerMac` build: nothing to compile, exit 0;
      - hygiene, 6 of 6.
    - **The fix,** on the orchestrator's word: the entry lists `Browser/VolumeView.swift` among the view's presenters, and its reason names Browse's notice, presented by the form of About's link sheets, as not itself checked on a Mac. With it, the owner's answers on 639 to 645 (320 to 326) and §3's finding.
    - **The second landing set,** at `b35febf4` (tree `916ed276`) on `030d40d8`, 22:51:57 to 22:54:57 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing L113*:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,926 tests in 707 suites, 1 run failed with 3 issues, all in Chronology's locale suite, and no proof rewritten. It is a race between suites, already on `v2` (§3, *Found in L113's landing*). The set stops at a failure, so nothing after it ran.
    - **The third landing set,** at `bdc5c22d` (tree `ecc83819`) on `030d40d8`, 22:59:27 to 23:19:12 UTC on 2026-12-07, in one `Scripts/heavy.sh` call under the flag *landing L113*, the tree unchanged. On the orchestrator's word, the race was recorded first, in Planning alone, and not fixed here:
      - `swift build --target FRUSCoreKit`: exit 0;
      - `swift test`: 40 runs, 5,926 tests in 707 suites, all passed, and no proof rewritten;
      - build-for-testing on the iPhone 17 under iOS 27.0: 3 compile steps, exit 0, the AppIntents note alone;
      - the unit target, with the app removed first: 9,339 tests in 1,181 suites, 9,321 passed, 17 skipped and 1 an expected failure; none failed, so #1360's retry was not needed, and nothing restarted. The row's four tests passed by name, and so did `MacSheetToolbarPlacementAuditTests`;
      - the `FRUSExplorerMac` build: nothing to compile, exit 0;
      - hygiene, 6 of 6. After it, only these records changed.
    - **Owed after the merge:** the web hand-over, since kit code changed, and the memory hub's record.
  - **Merged** as #2192, `bb91267d`, a squash onto `030d40d8` (#2191, Copy-3) at 00:26:01 UTC on 2026-12-08, from its head `8d5cdc44`, whose tree, `aa656ef7`, it keeps; it closed #2090 and #2107. A and B passed on the pull request (B in 53 minutes), and C is skipped on pull requests; the third landing set ran at `bdc5c22d` (tree `ecc83819`), after which only Planning changed. Merged with the skill's `bin/merge-on-green.sh`. Recorded by L112, at its head.

- **L121: Collections: each region a name of its own where the volume's heading leads** (#2199; the owner's answers 354 and 355, decisions 663 and 664).
  - **#2199:** where a collection's export opens on the volume's heading (J16), each document's section on the web page, its preview and in the tagged PDF is a region, named by the citation's number alone. Two documents of one number, or one document entered twice (A4), then share a name, and a reader moving by landmarks hears "Document 1" twice. The web edition's browser test found it on the preview, as axe-core's `landmark-unique`.
  - **Files:** `FRUSCoreKit/Collections/CollectionDocumentPlan.swift` (`CollectionExportPlan`, `CollectionDocumentPlan.regionName`), which the web page (`CollectionItemHTMLRenderer`) and the PDF (`PDFCollectionExporter`) read.
  - **Owed:** `swift test`; the pins run; EditableContent; the manuals; the web hand-over.
  - **Starts** at once, beside Copy-5 and Copy-6m (answer 354, 663).
  - **Record (2026-12-09, `claude/l121-region-names`).** From `v2` at `831a9b96` (#2198, FRUS Explorer Light's S32a), in the worktree `wonderful-albattani-6c53f7`, on the owner's answer 354 ("Own row now", at 18:05:23 UTC on 2026-12-09; 663), with the rule of answer 355 ("Short citation always", at 18:11:18 UTC; 664). The rule was built from the answer as the answers file records it; the orchestrator's message, which brought it word for word after the first development job had started, matched it, and its note on the plan's own fallback became 665's. Commits: `edaa92ae`, the change; `6249c9d4`, this record, the tested commit; then the landing set's record.
    - **#2199:** a region is named by the words its contents row names the document by, its short citation, without their italics or their closing period (665). Where a name would repeat, each region that shares it adds its place, in words, "entry 2 of 2" (666), whatever the cause (667). The export's plan names the regions apart once, for the web page, the preview and the PDF (668).
    - **The gaps, shown first** (decision 183), at `831a9b96` with only the new tests:
      - 18:11:58 to 18:13:52 UTC, the package built from empty in 103 s: `swift test --filter CollectionRegionNameGapTests`, 2 tests in 1 suite, both failed with 6 issues. The plan, the export and the preview each named two regions "Document 1", for document 1 of two volumes and for one document entered twice;
      - 18:16:57 to 18:21:56 UTC: build-for-testing from empty on the iPhone 17 under iOS 27.0, 1,304 compile steps, exit 0, the two known residues alone; then `CollectionRegionNameGapTests` and `TaggedPDFTests`, 13 tests in 2 suites, 3 failed with 7 issues: the gap suite's 6, and the PDF's four sections titled "Document 1", "Document 1", "Document 475" and "Document 1".
    - **EditableContent:** in `08-Reading-Research-Collections.md`, 1 block added (`collection.region.entry %@ %@ %@`) and 6 ranges re-pointed; the README's row and a bullet in the Amendment Log.
    - **The manuals:** both say, at *Opening*, that where the volume's heading leads, the web page and the PDF name each document's section by its short citation, and that a document added twice has its place added to each name.
    - **Checks by reading:** the decisions run from 499 to 668 with none repeated, and the plan's 62 headings have no duplicate; no new line of this plan holds either string the plan of record's test reads. No collection the rendering pins draw opens on the volume's heading, and no proof quotes a region's name.
    - **The development jobs,** each one `Scripts/heavy.sh` call by the side-row loop, on the change before its commit:
      - 18:28:31 to 18:36:00 UTC: `swift build --target FRUSCoreKit`, exit 0; `swift test`, 40 runs, 5,941 tests, all passed, and no proof rewritten; build-for-testing on the iPhone 17 under iOS 27.0, 48 compile steps, exit 0, the residues alone; the row's 14 app suites, named by type, 185 tests, all passed;
      - 18:36:25 to 18:44:36 UTC, after 665's fallback to the title, the contents row's own (the orchestrator's note), and the range re-point it moved: `swift build --target FRUSCoreKit`, exit 0; `swift test`, 40 runs, 5,941 tests, all passed, and no proof rewritten; build-for-testing, 46 compile steps, exit 0, the residues alone; the same 14 suites, 185 tests, all passed. The 14: the gap suite and the rule's, `CollectionDocumentPlanTests`, `CollectionFactsPlanTests`, `CollectionDocumentCopyAnchorTests`, `CollectionPartMarkTests`, `CollectionRenderingPinTests`, `TaggedPDFGapTests`, `TaggedPDFTests`, `CollectionExportParityTests`, `EditableContentKeyTests`, `CodingStandardsAuditTests`, `MethodAppendixRenderingTests` and `ProvenanceStatementTests`;
      - 18:45:56 to 18:46:54 UTC, at the change's commit, `edaa92ae` (tree `9f257937`): the `FRUSExplorerMac` build from empty, 766 compile steps, exit 0, the residues alone (4 lines and 1);
      - hygiene, 6 of 6.
    - **The landing set,** at `6249c9d4` (tree `cf85ddf0`) on `831a9b96`, 18:51:32 to 19:10:55 UTC on 2026-12-09, in one `Scripts/heavy.sh` call under the flag *landing L121*:
      - `swift build --target FRUSCoreKit`: nothing to compile, exit 0;
      - `swift test`: 40 runs, 5,941 tests in 710 suites, all passed, and no proof rewritten; none failed, so #2193's retry was not needed;
      - build-for-testing on the iPhone 17 under iOS 27.0: nothing to compile, exit 0;
      - the unit target, with the app removed first: 9,362 tests in 1,185 suites, 9,344 passed, 17 skipped and 1 an expected failure; none failed, so #1360's retry was not needed, and nothing restarted. The row's two kit suites and its PDF test passed by name. The scans' totals are Copy-4's: 2,182 prose keys, 1,544 with a block, 13 more in a proof alone, 625 with neither; the new key has its block, and at two words it is not prose to the scan, which counts six or more;
      - the `FRUSExplorerMac` build: nothing to compile, exit 0;
      - hygiene, 6 of 6. After it, only these records changed, with the decision numbers the row's own text cites, renumbered at the head to follow `v2`'s last decision: one line of the Amendment Log among them.
    - **Owed after the merge:** the web hand-over, since kit code changed, and the memory hub's record.

- **1.1's copy pass** (decision 637).
  - **What it does:** a copy-editing session drafts to the voice guide over the proofs changed since `744e8ac7`, the most read first, and the owner chooses among two or three wordings, each with its word count. The owner's rulings become examples in `.claude/rules/copy.md`.
  - **Waits on:** Copy-5 and Copy-6m, landed. It lands before R11's freeze.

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
    - Copy-2a's, whose scope bar now reads *All indexed volumes* (decision 575): `ipad/analytics`, `ipad/crossref-analytics` and `ipad/person-analytics-network`; `macos/analytics`, `macos/analytics-table`, `macos/crossref-analytics`, `macos/crossref-analytics-ranking`, `macos/person-analytics-network` and `macos/person-analytics-trends`; the tour's `analytics.jpg` and `table.jpg`; and store frames 10 and 13 for iPad and Mac, with the contact sheet;
    - and any a row here names.
  - **What's New in This Version,** drafted into `app-store-connect/paste/` for the owner. It says the iPhone has the series' two views.

- **R12: the release candidate's device pass,** on an iPhone, an iPad and the Mac; the owner's.
  - Its guide is written in the form of `R9c-device-pass-guide.md`.
  - It holds every walk by hand that the 2026-11-25 plan's R12 and §4 name, and this plan's rows' walks by hand.
  - It includes the first launch from 1.0, timed.
  - It includes the correction's volume updated in place on a device that held it.

- **R13: the submission.** The owner submits, a manual release as for 1.0, and tags the commit `1.1-release` (decision 113). On approval:
  - the website's figures and pastes: the tour's second block and the Mac Quick Start (decision 308; L96);
  - the shard push if it waited;
  - the web edition's pin.

---

## 2. What only the owner does

- **Decisions as the rows reach them:** the trial's rulings; D1 before Copy-3; D3 before Copy-4; D4 and D5 before Copy-5; #2071's rule (L105); and each row's own choices, kept or changed by row.
- **Reviews:** the trial's review file, the blind pick, Copy-3's blind comparison, and each copy row's proofs.
- **Device runs:** R12. L111's whole-library run went after 1.1 with its row (answer 275).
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
| #2088 | L115 (answer 219) |
| #2085, #2086 | L110 |
| #2106 | L116 (answer 221) |
| #2145 | L111, after 1.1 (answer 275) |
| #2108, #2109 | L112 |
| #2090, #2107 | L113 |
| #2199 | L121 (answer 354) |
| #2081, #2083 | L114: offered one at a time before the freeze, and taken (answers 217 and 218) |
| #2091 (keyness tests' shared reference) | After 1.1 (§4): offered one at a time before the freeze, and kept out (answer 220, decision 553) |
| #1723 (A7, App Intents and Siri) | After 1.1 (§4) |
| #1696 | Waits for the Office's subject export (decision 71) |
| #234 | Deferred indefinitely (decision 92) |
| #1972 | Waits for the web edition (decision 210) |

**The 2026-11-25 plan's §5 backlog stays there,** in `Completed/Plan-Of-Record-2026-11-25.md` §5. It holds the unfiled findings by row, P2, *Parked*, *Deferred* and *Closed*. Its five findings this plan takes are named in the rows above: L102's, L84's, L55's and L103's two. The rest wait for a triage after 1.1. A finding a row here makes goes in this plan's §3, under a heading *Found by LNN*, until the owner's word.

### Found by L107, taken into L112

Taken into L112 by the owner (answers 222 to 224, "Into L112" each, at 21:18:04, 21:19:10 and 21:20:38 UTC). L112 shows each first (decision 183).
- **With no break chosen, a printed web page puts each document's notes on the page after its text.** `printCSS`'s `.frus-document { page-break-after: always; }` (Session 146, which L48 keeps where no break is chosen, by the third Collections review's J28) breaks after `div.frus-document`, which holds the document's text alone. So the list of its notes, and the source note, *See also* and research note after it, begin a new page. Measured by L107 under its fix (decision 514), on the page of three documents of `frus1946v06` with 30 notes, for 3 documents of 3 in both engines. In Chromium the text ends on pages 3, 6 and 12 and the lists begin on 4, 7 and 13; in WebKit the text ends on 4, 8 and 17 and the lists begin on 5, 9 and 18. Chromium's page 3 is half blank after the signature. Under either of L48's choices the rule is `page-break-after: auto`, and the list follows the text. A document's text and all its parts stand in one `<section id="doc-…">`, so a break after that section rather than after its text would keep them together. That was read from the page, not tried. The manuals' line *a printed web page starts a new page after each document's text* is true of the rule as it stands.
- **Two tables a volume prints one after the other, with nothing between them, are one table in Word.** The Word exporter writes a table's `<w:tbl>` with no paragraph after it, and Word joins two tables with nothing between them into one. Word was not on this Mac to see it; Pages 16 keeps the two tables two but draws them touching, so they read as one (L107's check by hand). Exported through the Word exporter, the 553 volumes' documents print 219 such pairs, in 79 volumes, counted by L107 (`frus1955-57v06`'s d19 holds one): 214 that the volume prints together, and 5 where a page turned between two tables inside a `<p>`, whose turns never printed a break. The volumes' markup has 254 pairs of tables with nothing between them, `</table>` followed by `<table`, in 85 volumes; of the 229 in documents, the other 15 print the second table's caption between, as a table short enough for a page does (L94). The web page and the PDF print them as two. Where a page turned between two tables outside a `<p>`, L107 keeps them apart (decision 516); the likely fix for the rest is the same empty paragraph between any two tables.
- **A table's first row that the volume marks as a label is an ordinary row in Word.** The render nodes keep no row's `role`, so the Word exporter writes a `<row role="label">`, a title across the table or its column headings, as it writes any row: not a header row, so kept with no row after it and repeated on no page the table runs onto. In Pages 16, `frus1955-57v06`'s d19 drew the *Public Law 480 Agreements—Title I* table's title row alone at a page's foot, and the *Pipeline Analysis* table's with its *Area-Wide* row, each table's other rows from the next page (L107's check by hand; Word not seen). L94 keeps a table's caption, its `<head>`, with its rows (`captionRowXML`); a title the volume writes as a row is outside that rule. 362 of the corpus's 21,501 tables begin with a label row, in 67 volumes: 35 with a title across the table, in 19, and 327 with column headings, in 60, counted by L107 on the TEI.

### Found by L106, taken into L117 by the owner (answers 225 and 226)

Read from the code, not seen in the app. L106 put two findings to the owner during the row, through the orchestrator, and the owner had the row take both: Corpus Analytics' counts after a removal in Volumes & Storage (answer 213, decision 519) and Chronology's chart drawn at the pickers' unit until *Show* (answer 214, decision 520). The owner had a new row, L117, take the two below: (d) on answer 225 ("Take it", at 21:25:05 UTC) and (c) on answer 226 ("Into L117", at 21:26:49 UTC). **L117 took both** (decisions 545 and 546), each shown first by a failing test.

- **(c) The word cloud's disk cache knows the index by its document count alone.** Its key holds `documentCacheCount()`, and an entry is reused while its index version is the installed one (#1421). Remove a volume and index another with the same number of documents, or re-index a volume after a correction that keeps its number of documents, and the count is as it was. The series' cloud, read from disk after a relaunch, then gives the words of the index as it was.
- **(d) A tap or a hover on a bar's right half picks the next bucket.** `ChronologyView.bucket(near:proxy:geo:)` picks the bucket whose first moment is nearest the point. A bar is drawn in the middle of its bucket's slot, so past the slot's middle the next bucket's first moment is nearer, wherever the next bucket has a bar. A tap there scrolls the list to the next section, and the Mac's magnifier shows the next bucket's breakdown.

### Found by L104, taken into L119 by the owner (answer 238)

The owner had a new row, L119, take it (answer 238, "Row after L118", at 02:51:39 UTC on 2026-12-06). **L119 took it** (decisions 578 to 581), each part shown first by a failing test: every screen shows a volume by the title its citation names (`displayTitle`), and the manifest's titles are as they were.

- **The screens show the manifest's title, which says less than eight volumes' citations now do.** Since L104 a full citation names `frus1877app` as 1877's Appendix, `frus1894app2` as 1894's Appendix II, *Affairs in Hawaii*, `frus1961-63v07-09mSupp` as a microfiche supplement, and the five 1872 Part II volumes as *Papers Relating to the Treaty of Washington*. Every screen that shows a volume's title still shows the manifest's (`VolumeManifestEntry.title`). These include:
  - Browse's volume rows and pages, the breadcrumb bar and the Mac's browser window;
  - Search's volume filter and Add Documents;
  - Citation Lookup's row (`CitationLookupView.swift:772`) and a collection entry's inspector (`CollectionEntryInspector.swift:1654`);
  - Volumes & Storage, Keeping Current, scopes, Source Explorer, the series views, the word cloud's volume list, the indexing card and onboarding.

  So on those screens the 1877 Appendix reads as the 1877 volume, 1894's Appendix II as *Foreign Relations of the United States, 1894*, and the 1872 parts by their part and number alone. Where a screen shows the id beside the title, the id is the only difference. Read from the code, not seen. Not taken: the brief asked for the citations. A fix would show `citationTitle`, or a display title of its own, on those screens.

### Found by L115, taken into L120 by the owner (answer 240)

The owner had a new row, L120, take it (answer 240, "Row after L119", at 02:56:45 UTC on 2026-12-06). **L120 took it** (decisions 582 to 586), shown first by failing tests. It measured each lazy stack and grid the Mac compiles, 15 in 11 files, in a harness that runs the app's own rows, and changed the four lists that stopped short there: the Search window's Tips panel, Series Maps' two card lists and the Concordance's table. In the check copy (answer 274) the Tips panel stopped about 20 points short on the base, and the other three reached their ends.

- **On the Mac, a `LazyVStack` in a `ScrollView` can stop a first scroll short too, by SwiftUI's own estimate of the rows it has not drawn.** In L115's harness, 60 two-line rows in one stopped a first drag of the scroll bar 285 pt short, and a second 75 pt short; the third reached the end. Six rows, all on screen when it opened, ended where they should. `measuresLastRows()` does not reach such a stack, which has no table to measure. The Mac compiles the app's four lazy stacks, in `ConcordanceView.swift` (line 74), `SeriesSelectionCards.swift` (lines 155 and 281) and `OnboardingView.swift` (line 438), and its lazy grids may do the same. Not measured in the app.

### Found by L108, after 1.1 (answer 250)

- **A `Backoff` Zotero gives when an account is connected holds nothing.** `ZoteroAPIClient.resolveAccount(key:)` reads no `Backoff`, on a success or a refusal, so one on the answer to `GET /keys/<key>` sets no deadline for the account's first send. Zotero's documentation says a `Backoff` "can be included in any response". Read from the code beside the documentation, not seen. It matters only when a send follows a connection within the pause, at most a minute as the client bounds it.

### Found by L105

- **The addressee rule still reads a misprinted dateline's date** (#1300's D7: the dateline's own date, never the index's, which #2071 leaves as it was). Two Department letters of the rule's documents are judged against the printed year: `frus1867p1` d36, *Mr. Seward to Mr. Adams*, printed *February 15, 1857*, and `frus1881` d458, *Mr. Blaine to Mr. Morgan*, printed *June 16, 1811*. Neither minister was at post in that year (by the bundled register, Adams in London from 16 May 1861 to 13 May 1868, Morgan in Mexico from 21 April 1880 to 6 June 1885), so `decide` finds no chief, and each letter is left undecided between instruction and note, as before; at the Office's date each would match its minister. A fix reads the date in `decide` through `DatelineMisprint`. Read from the code and the register, not seen in the app.
- **The series maps' tool still counts d322's two days.** Its port of the date rule (`tools/series-maps/maps_data.py`) orders a backwards range as a span, where index version 78 stores the document's one day. Its files, made at `216cdb76`, stand (the go note's item 3), and the app's Series Timeline reads them (`SeriesChronology`, over `series-maps-index.json` and `series-dates.bin`), so it and its export (Copy-1's proof, `series-chronology.md`) still count d322 among the 11,166 documents dated to a span, beside the 303,030 placed on their day. Porting the mend to `maps_data.py` before the tool's next run moves d322 to its one day: 303,031 and 11,165 on the same corpus. Read from the tool's code and the bundled files, not run.
- **Ten year-alone dates are stored from 31 December of the year before.** `frus1872p2v4` and `frus1872p2v5` give a year-alone `<date>`'s `@notBefore` at −04:56, Washington's mean time (`when="1862" notBefore="1862-01-01T00:00:00-04:56"`), which the corpus's build writes as `frus:doc-dateTime-min` 1861-12-31T23:56:00-05:00, and the index keeps that day: `[1862]` runs from 1861-12-31. All 10 are in those two volumes; the 109 other year-alone dates run from 1 January. A date filter or Chronology meets the day before, and so does Source Explorer's pre-1906 roll lookup, which reads such a document's days from the index (`[1862]` from 1861-12-31, as before this row). Its year is the dateline's, 1862: decision 538's ten years leave the Office's date alone where it is outside the volume's years, which the rule as first built did not, moving each of these a year back. Read from the v78 index and the TEI; a fix is a re-parse.
- **Argentina's despatch rolls are keyed by their file unit's title.** The 40 rolls of *Despatches from United States Ministers to Argentina, 1817-1906* (file unit 177380735) carry the place `despatches from united states ministers to argentina`, since `CountrySeriesParser.despatchesCountryKeys(fromParent:)` strips *U.S. Ministers to* and not *United States Ministers to*. The 27 rolls keyed `argentina` are single telegrams with no date. So no dated lookup of Argentina's despatches finds a roll: about 259 documents of 35 volumes are dated at Buenos Aires before 1907. A fix: the lead's pattern, and `REPARSE_COUNTRY_ROLLS` reading places as well as dates (it keeps places as stored by design), or a keyed harvest. Read from the bundled index and the code, not seen in the app.

### Found by L114, taken into Copy-6m

- **The graph's error state shows the store's words.** Where a read fails, *Graph Error* gives "CrossReferenceStore: query failed — database is locked": the store's type name, and SQLite's message as it stands. Since L114 a failed step reaches it as a statement that cannot be prepared always has (decision 542). Not taken: the row writes no copy. A fix would give the error state a reader's words, in Copy-6m's screens or a row of its own; the owner chose Copy-6m (answer 255, "Into Copy-6m", at 05:08:54 UTC). Read from the code and the tests' errors, not seen in the app.

### Found by L116

- **On an iPhone SE, the account banner cuts off an undetermined account's line.** The banner draws its line in 12-pt caption on two lines at most (`SyncStatusBanner.swift`, `.lineLimit(2)`), 245 pt wide on a 375-pt screen. *Could not determine iCloud account status. Check your network connection and try again.* (87 characters, `cloudkit.account.couldNotDetermine`) takes three there, so the banner shows *Could not determine iCloud account / status. Check your network connection a…*. Each of the banner's other lines fits two at 375, 402 and 440 pt. Measured on the replica L116 drew its own line on, at the default text size, and not seen on a device; a larger text size cuts more.
- **`Docs/EditableContent/06-Archives.md` says it holds 275 blocks, and holds 276.** Since #2180 (L105) added `centralFiles.rolls.correctedNote`, the file holds 276 blocks, counted by their opening `<!-- SOURCE:` comments, while its header (*In this file:* 275 blocks) and its row in `Docs/EditableContent/README.md` (275) say one fewer. L116 found it at its landing base (`ee4c8e85`), checking the README's table against every file after the merges, since its own row changes `09-Settings-and-App.md`'s count: the other eight files' headers and rows match their blocks and their sizes. No test reads the counts. Not changed here: it waits for the owner's word. **Taken by L118** (answer 258, "Fold into 118", at about 13:21 UTC on 2026-12-06): the header and the README's row say 276.

### Found by L117, taken into L117 by the owner (answer 242)

Read from the code, not seen in the app. The owner had the row take both, on answer 242 ("fold both into L117", at 03:20 UTC on 2026-12-06), and it did (decisions 547 and 548), each shown first by a failing test.
- **The Mac's magnifier card is centred on its bar's left edge.** `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)` centres the card on `proxy.position(forX: bucket.date)`, the first moment of the bucket's slot, where the bar is drawn over the whole slot. So the card's middle stands over the bar's left edge; its doc says it "centres the magnifier card over the hovered bar". Since L117 the hover picks the bar under the pointer, so the card follows the right bar, offset. The likely fix is the middle of the slot, `chartCalendar.dateInterval(of: chartUnit, for: bucket.date)`, as the pick reads it.
- **A cloud counted from the document keys read before a store pass finished can be saved under the fingerprint read after it.** `WordFrequencyService.corpusTopTerms` reads `allDocumentKeys()`, and `topTerms` then reads the fingerprint, in turns of their own on the pipeline. A store pass that finishes between the two reads leaves a cloud of the documents before it saved under the key of the index after it. The two reads of the fingerprint, the count and then the files, leave the same gap where a pass keeps the count. Before L117 the count alone had the same gap. The likely fix is to read the fingerprint again after the count, and save only while it is the one the key was built from.

### Found by L110

- **Two visible captions beside the spoken counts still say *1 volumes* and *1 documents*.** A scope's row in My Scopes prints its count as *1 volumes · edited …* (`browser.scopes.row.caption`, and `.caption.plain` without the date; `ScopeIndexView.rowCaption(_:)` in `ScopeBrowseView.swift`), and a working corpus's row as *1 documents · …* (`browser.corpora.row.count`, `CorporaAxis.rowCaption(_:)` in `CorpusBrowseView.swift`). All three are entries of the count scan's baseline. Read from the code, not seen in the app. L110 left them: its brief named the spoken labels, and a caption is copy a reader sees, which is the owner's to take. The fix would be the labels' own: each count through `CountCopy` under a new key, and the baseline three entries shorter. **Taken by Copy-2a** (answer 259, "Fold into Copy-2a", at about 13:23 UTC on 2026-12-06; decision 573): each count goes through `CountCopy`, and the baseline is three entries shorter.

### Found by L118

Read from the proofs and the code, not seen in the app. None states a wrong count. The first and the last are taken by L118; the second is for Copy-5, which rewrites these exports' words.
- **A fact stated twice.** A collection's timeline CSV now says the whole series in its corpus line and in its Scope line (*Scope: the whole published series, not this device’s library*). **Taken by L118** (answer 260, decision 561): the timeline drops its Scope sentence and says the series once, in its corpus line, with its day.
- **Your library on a complete device** keeps *These figures change as you index more volumes. Do not compare them with the figures for the whole series.* under a corpus line that says its counts cover the whole series (decision 558).
- **A doc comment names a reader the count does not have.** `SeriesAnalyticsExport.corpusStatement(volumeCount:)` says the series' count is passed as `indexedVolumeCount` "so the figure caption's volume count is the corpus rather than the device". Nothing in `AnalyticsProvenance` reads that count but the corpus line, which the series' statement replaces, here and at `58ed26ed`. **Taken by L118** (answer 261, decision 565): the function and its doc comment are gone, and the four builders pass no device count.

### Found by Copy-2a, taken into Copy-5

Read from the code, not seen in the app. Export text, so it is Copy-5's, under decision 559's rule.
- **The analytics exports still say "Whole corpus".** With no scope chosen, the exports of Corpus, Person and Cross-Reference Analytics print *Scope: Whole corpus* (`analytics.export.scope.wholeCorpus`, `AnalyticsProvenance.scopeDescription`), where the bar on screen now reads *All indexed volumes* (decision 575). The Word Cloud's export takes the cloud's title, *All Indexed Volumes*. Each export's corpus line already says what its counts cover (L118), so no count is misstated; only the two names differ.

### Found by L119, after 1.1 (answer 273)

Seen in the simulator, not on a device. Why the bar draws one line was not looked into.
- **A volume's page draws its title on one line in the navigation bar, where its view asks for two.** `TwoLineNavTitleView` (`NavBarFullTitle.swift`, #237) gives a title with no parent line two lines, so that a volume's distinctive words show past *Foreign Relations of the United States, …*. In the simulator it drew one:
  - on the iPhone 17 under iOS 27.0, *Foreign Relations of the United States, 19…*, for `frus1894app2` and for Afghanistan's volume of 1977–1980 (`frus1977-80v12`), at about 20:06 UTC on 2026-12-06;
  - on the iPad Pro 13-inch (M5) under iOS 27.2, `frus1894app2`'s title whole, since it fits one line there, and `frus1872p2v1`'s only as far as *…the Annual Message of the President, Decemb…*, at about 20:13 UTC.

  The page's header names each volume in full on both, and the view's VoiceOver label carries the whole title (read from the code), so the title is not lost. But the bar shows none of the words that tell the eight apart, and on the iPhone no volume's subject. It was so before L119: Afghanistan's title gains no words from the row. Not taken: the row changes what a title says, not how the bar draws it.

---

### Found while L113's choices were put

- **The app's warning orange reads below the reader's contrast.** The *Left out* mark (639) takes the app's usual warning colour, `.foregroundStyle(.orange)`, written in 49 places across 29 files on `030d40d8`, the Review Changes sheet's among them. In light mode the system's orange, `#FF9500`, reads at 2.20:1 against white, below the 4.5:1 the reader's page is held to. It is app-wide, so 639 keeps it (answer 320). Unfiled, and offered for after 1.1 (decision 183).

### Found in L113's landing

- **A kit suite changes the time zone of the whole `swift test` process, and Chronology's locale tests can run while it does.** `LegacyDatelineZoneTests` (*Indexing's legacy dateline read, in a zone whose clocks skip the day's midnight*, `SkippedMidnightDayTests.swift:291`, L72, #2046) sets `TZ` to the zone a test names, such as `America/Sao_Paulo`, with `setenv` and `NSTimeZone.resetSystemTimeZone()` (lines 296 to 301), and restores it after. `.serialized` orders that suite's own tests only, and the package runs its suites in parallel. *FRUSCoreKit — Chronology's labels, in the locale a caller passes* (`ChronologyQueryTests.swift:1425`) reads the zone in force, so a test of it that runs during the change can meet two zones.
  - **The run:** L113's second landing set (`landing-20261207T225157Z`), `swift test` at `b35febf4`, 22:51:59 to 22:54:57 UTC on 2026-12-07. *The locale changes the labels alone* failed at lines 1476 and 1477: each British and German section's midnight was at UTC−3, São Paulo's, and each American one at New York's. *With no locale passed, as the app calls them, the labels are the reader's own, as they were* failed at line 1528, reading "March 1969" back as "February 1969". The zone suite ran from line 4,995 of the run's log to line 16,162, and the three issues are at lines 7,415 to 7,435. The same tests passed in the first landing set, at `7feb367f`, 25 minutes earlier, and in the third, at `bdc5c22d`, which changed Planning alone.
  - **The other suite that sets the zone,** *Corpus analytics — By Day is zone-consistent* (`ByDayTimeZoneTests`, `CorpusAnalyticsServiceTests.swift:703`, with `setenv` at line 709), has been inside `#if !SWIFT_PACKAGE` since S24a (2026-11-11), for this reason, so it runs in Xcode's unit target alone. The same guard on L72's suite is one way to end the race.
  - A race between suites, already on `v2`, and not this row's to fix. Offered (decision 183), and **filed as #2193** on the owner's word of 2026-12-07 (answer 327, "File it").

### Found by Copy-4

Read from the proofs by the readability report's measure (659), not seen in the app. None fails a check (592); each is for the owner.
- **A small scope's plates run over their budget.** In the proofs' fourth situation, a collection of 24 documents drawn as markers (662), the semantic map's plate is 139 words of its 125, and the cross-references' 136 of 125. The markers' sentences are 27 of those words (661); without them the two would be 112 and 109.
- **The labels sentence over a scope is longer** (627): a scoped cross-references plate went from 112 words at `cd21091f` to 123 of its 125.
- **A president's term's map plate was over before this row,** 126 words of 125, at `cd21091f` as now, once numbers count as words (659).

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
- **#2091,** the keyness tests' shared reference (answer 220, decision 553). #2081 and #2083 are L114's, and #2106 is L116's (§3).
- **Connecting a Zotero account reads no `Backoff`** (§3, *Found by L108*; the owner's answer 250, "After 1.1"). `ZoteroAPIClient.resolveAccount(key:)` reads none, on a success or a refusal. Read from the code beside Zotero's documentation, not seen. It matters only when a send follows a connection within the pause, a minute at most. No issue is filed without the owner's word.
- **A complete library when the Office publishes a volume this version does not offer** (the owner's answer 268, at about 17:44 UTC on 2026-12-06, and answer 269, "After 1.1", at about 17:52 UTC). The question, in the owner's words: "A future row should answer how the app would handle a situation where a user has downloaded all the volumes available and then another volume is released that the app has not been updated to include." It starts from `New-Volume-Release-Plan.md` §1, the owner's D-1 ("Leave the gap silent"), decisions 148 and 152, and L118's 564. It is not a 1.1 row and takes no row number. For 1.1 nothing changes: D-1's silence stands, as decision 148 left it.
- **A volume's page draws its title on one line in the navigation bar** (§3, *Found by L119*; the owner's answer 273, "After 1.1"). `TwoLineNavTitleView` (`NavBarFullTitle.swift`, #237) asks for two. In the simulator, on the iPhone 17 under iOS 27.0, the bar reads *Foreign Relations of the United States, 19…* for every volume looked at, and on the 13-inch iPad Pro under iOS 27.2 a long title stops mid-word. The page's header names each volume in full, and VoiceOver reads the whole title. Why the bar draws one line was not looked into. No issue is filed without the owner's word.
- **L111, two parsers for a launch's re-index** (#2145; decision 505; the owner's answer 275, "Defer L111 until after 1.1"). On devices with about 6 GB of memory or more, `indexAllVolumes` runs two parsers; L82 measured 843.9 s → 495.5 s on the Mac, with peak memory 443 MB → 588 MB. It lands only once a whole-library run on an iPhone and an iPad holds. Its brief stays in §1.
- **The days two presidents share** (the owner's answer 301, at 19:02:35 UTC on 2026-12-07; decision 617). In the owner's words: "For later, we should identify the documents whose date is a transition day shared by two presidents and then read through them to determine if there are definitive ways to attribute them to one administration or the other, either through a rule or a bespoke manifest listing each document, its assigned administration, and the justification for assigning it to that administration." Until then the app counts a handover day for the incoming president (L97, #2157). A plan entry, not an issue; no session starts on it before 1.1.

---

## 5. This plan's own checks

- **One live plan.** `CodingStandardsAuditTests.planOfRecordMatchesTheVisualMarketingPlan` reads the `Plan-Of-Record-*.md` files at `Planning/`'s root, and fails unless exactly one lacks the superseded status marker. This file is the only one there; the 2026-11-25 plan is in `Completed/`. This file must never contain that marker's literal text.
- **The struck-steps line** above names 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 14 and 15. These are the struck rows of `Visual-Marketing-Plan.md` §7, read on 2026-12-05.
- **A pull request's CI runs A and B only.** The unit target, check C, runs after a merge. So the orchestrator runs `CodingStandardsAuditTests` before it merges the planning pull request, or reads both conditions as above (decision 511).

## 6. The documents, as this change leaves them

- **Merged:** #2171 as `42f7521c`, a squash onto `d8fe7403` at 19:05:45 UTC, keeping head `cf323cb9`'s tree `ba47dc09`; it closed no issue. The orchestrator merged it on green (answer 200's first use, decision 511). Recorded by R10c, the first row to land.
- **New:** this plan.
- **Moved to `Completed/`:** `Plan-Of-Record-2026-11-25.md`. Its head is marked superseded in one paragraph, so its lines keep their numbers. L100's Merged line was written at the end of L100's record first, from the last orchestrator's records item 42.
- **Pointers updated:**
  - `.claude/skills/orchestrate-sprint/SKILL.md`;
  - `Completed/README.md`, with the move's entry;
  - `App-Copy-Strategy-2026-12-04.md` (status, §4's Copy-2a, §5's trial, §6's D2 and D6);
  - `Cross-Platform-UI-Adversarial-Review/STATUS.md`.
- **Left as written:** dated records (`DEVELOPMENT-PLAN.md`'s entries, the archived plans' bodies, the reviewers' reports), which name the 2026-11-25 plan at `Planning/`. They find it in `Completed/`.
