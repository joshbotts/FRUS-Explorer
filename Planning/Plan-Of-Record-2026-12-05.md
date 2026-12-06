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

*L115's own choices, made building its row. Drafted as 524 to 526, after L104's 523, and renumbered at L115's landing base, after Copy-1's 524.*

525. **L115: a Mac `List` has its last rows measured before a scroll, by a view behind the list** (the row's own choice). `View.measuresLastRows()` (`FRUSTheme.swift`) puts behind the list a view that finds the list's table, has it make the rows a scroll to the end lands among, and tells it their heights have changed (`noteHeightOfRows(withIndexesChanged:)`), with no animation. In L115's self-driving harness on macOS 27.2, the shipped code, read from `FRUSTheme.swift`, had a first drag of the scroll bar stop at the end with 6, 12, 60 and 200 two-line volumes and with 6 one-line ones. The list alone stopped 38, 236 and 500 pt short with the first three, and 8 pt with the one-line rows.
    - Not taken: a grouped `Form` for each list. It ended where it should, but it draws every list as grouped boxes, and a `List`'s selection and row actions would be rebuilt in each.
    - Not taken: a taller estimate. Setting the table's `rowHeight` after it opened changed nothing; a 60 pt `defaultMinListRowHeight` ended right, but stretched every shorter row to 60 pt; and a 40 pt minimum row left 57 pt.
    - Not taken: every row measured. The last 39 rows of 213 took 37 ms, so a long list's every row would cost several times that at each open.

526. **L115: every `List` the Mac compiles applies it as its first modifier, and a scan holds each to that** (the row's own choice).
    - **All of them:** a list ends short wherever its rows are taller than 24 pt, and which those are changes with their text, the text size and the window's width. A short list's rows are measured in about 10 ms.
    - **First:** the view behind the list finds the list's table by having the list's own frame, which a `.padding` or `.frame` before it would change.
    - **On the list's closing line,** `}.measuresLastRows()`, so no line of the 72 files moves, and no EditableContent range is re-pointed. On a line of its own, it would have moved 243.
    - `MacListLastRowsSourceTests` fails on a `List` the Mac compiles that does not open its modifiers with it.

527. **L115: the rows measured are the last two screens' worth, measured again 0.25 s after a change** (the row's own choice).
    - **Two screens,** by the table's present heights: a sheet's short list is measured whole, and a long list from two screens above its end.
    - **Measured again** when rows are added or removed, when the list's width or height changes, and when the table forgets the heights it was given, which SwiftUI's first load of a list does once (seen in the harness: a list measured at 688 pt fell back to 650).
    - **The wait** keeps a reader typing in a list's filter from measuring at each key.
    - **A row's `onAppear` and `task` run when the row is measured,** as when it is drawn. So a list that loads more rows as its last row appears could not take it; L115's survey of the 109 found none.

### L109's, 2026-12-05

*L109's: the owner's answer 230 and the row's own choices. Drafted from 524 and renumbered at L109's landing base:*

528. **L109: under *Open Documents In*, only a newly opened document takes the setting; a return to its reader's tab and Back to it leave the rail as the reader left it** (the owner's answer 230, "Back keeps it", put by the orchestrator, at about 22:32 UTC, and the same answer to the row's own question, "Back keeps the rail", at 22:41:35 UTC). #2043 left Back to the owner.
    - **The rail is one switch** (`frus.document.researchPanel.visible`), so "as the reader left it" is the rail as the last document left it, not a document's own: under Read, a link's document opens without the rail, and Back shows the document beneath without it too, though the reader had opened it there.
    - **How a reader tells** (`DocumentView.readerStart(builtAgain:openedHere:document:arrivedByBack:)`): a run of its per-open task for the document it last ran for (`openedHere`, which `@State` keeps through a tab's return and through Back uncovering it in a stack) is a return, and so is a run its host marks as Back's. Only Browse's two-pane layout marks one: it draws the path's last level in one reused reader (#1301), which Back hands the document beneath, so it passes `BrowserViewModel.pathWentBack`, true when the path's last change shortened it to a prefix of itself (Back, a stack's pop, the breadcrumb's truncation). A page turn (`.replace`), a link's push, a document opened again from a list (a new reader) and a hand-off are opens. L37's rebuild is unchanged.
    - **The Mac needed no change.** `MacDocumentView` applies the setting in a plain `.task`, and a scratch SwiftUI app on macOS 27.2.1 (Swift 6.4.2), in the shapes of the main window's and a document window's `NavigationStack(path:)`, showed a covered view neither disappearing nor running its task again on Back, nor at the choice of a window's tab (`L109-mac-back-harness.swift.txt` in the orchestrator's notes). So the Mac applied the setting once per pushed document already.
    - **Not taken:** Back applying the setting again, as 1.0 and 1.1 do, with only a tab's return keeping the rail. It needed a record of each window's tab, so a reader could tell a tab's return from a stack's uncovering.

529. **L109: on the Mac, the inspector column's Done closes the column through the close the iPad's settings column already takes** (the row's own choice). `CollectionEntryInspector.onCloseColumn` was the iPad's (L59); the Mac's manager now passes `{ inspectedEntryId = nil }`, which its `.inspector(isPresented:)` reads, and the list's Done calls it where it is given, and `dismiss()` elsewhere, as for a sheet. The iPad's column draws its own header and Done, not the list's, so nothing changes there. **Not taken:** a parameter or an environment action of the Mac's own, which would have been a second way to say the same thing.

530. **L109: *Title override*'s placeholder is the citation as plain text, and the field is named by its own title's key** (the row's own choice). A placeholder draws its text as written and cannot set a run in italics, so it shows the citation through `CitationPlainText.plain`, as Copy Citation does, with the series' name in roman; the export still prints it in italics. The field's VoiceOver name is `collection.inspector.titleOverride`, *Title override*, the string its title already shows, so no string is added; the *Date line* field is named the same way (L43).

531. **L109: Back is not walked in a UI test** (the row's own choice). No fixture document links to another, so a test could go Back only from a document to its compilation, which opens the next document anew. Back's rule is held by unit tests: the reader's (`RailThroughRebuildTests`, a run for its own document, a document Back went to, a rebuild) and Browse's signal (`BrowsePathWentBackTests`: Back, a page turn, a truncation, a write of the same path, another shorter path). The tab's return, which runs the same rule in the reader, is walked (`RailAtCompactWidthTests.testUnderReadReturningToTheReadersTabKeepsTheRail`). A fixture document with a link was judged more than the row needed; R12 walks Back by hand.

### L108's, 2026-12-05

*L108's own choices, made building its row, each the owner's to keep or change (§2). Drafted as 524 to 526, and renumbered at L108's landing base, after L109's 528 to 531.*

532. **L108: a 503 is Zotero's maintenance when it carries a `Retry-After`, and is waited as a 429 is** (#2044; the row's own choice). Zotero's documentation gives a 503 a `Retry-After` "when the server is undergoing maintenance" (*Basics*, *Rate Limiting*, read 2026-12-05), and names no wait for any other 503.
    - The `Retry-After` is read as a 429's: its seconds, or those until its date, or 30 when it gives none the client can use. The 503 shares a 429's three retries and its bound of a minute, and each wait says *Zotero is down for maintenance: trying again in 30 seconds…*.
    - One the client can't wait out reaches the caller as a new case, `ZoteroAPIError.unavailable(retryAfter:)`: *Zotero is down for maintenance. Try again later.*, where it was *Zotero returned an unexpected error (HTTP 503).* Connecting an account in Settings says the same and doesn't try again, as for a 429 (L41).
    - It isn't a refusal: Zotero may have taken the write that drew it (#1923's rule for a 5xx). So a stop keeps the write in flight, and a finish sends it again under its token.
    - A 503 with no `Retry-After` is the server error it was, `http(503)`, and isn't tried again.

533. **L108: a write Zotero took though it answered that 503 is settled in the send, as a finish settles one** (#2044; the row's own choice). The retry goes out under the write's own token, which is what makes it safe. Zotero keeps a token only for a request that succeeded (*Write Requests*, `Zotero-Write-Token`), so a 412 on the retry says Zotero took the attempt that drew the 503, as something in front of Zotero might answer when its own wait runs out.
    - Read as the refusal a 412 otherwise is, it would clear the write in flight, and a finish would send the write twice.
    - So the send reads what the write made, as L64's finish does, and goes on.
    - A fourth such write in one send stops it there, as `http(412)`, with that write in flight for a finish to read.

534. **L108: a `Backoff` on a refused attempt runs alongside its `Retry-After`** (#2045; the row's own choice). Both count from the answer, so the retry waits for whichever ends later, never their sum, and each attempt still waits a minute at most. A `Backoff` on a refusal that stops the send holds the account's next request, from this send's finish or the next send, as one on a 2xx does.

### L105's, 2026-12-05

*L105's own choices, made building its row (535 to 537), each the owner's to keep or change (§2), and the owner's answers 210, 212 and 239 (538). Drafted as 513 to 516 and renumbered at L105's landing base, after L108's 534.*

535. **L105: an Archives Visit lists a central-file class once, however its rows print it** (the row's own choice, the owner's to keep or change, §2). #2073's own examples, `740.00119-EW` and `740.00119EW`, and `891.01A` and `891.01a`, have been one spelling in the index since version 77 (L72, decision 340). What that left, over the kept v77 index: 28 classes that the two channels print two or more ways (a source note not worded through the National Archives, and a footnote outside the Foreign Policy File), each one file. A visit of a whole volume listed 15 of them twice, in 14 volumes. Among them:
    - `123.En3` and `123.EN3`, and `710.Tec` and `710.TEC`, which L72 kept as printed, since a word keeps its letters;
    - `740.00112A-EW` and `740.00112-AEW`, where the one spelling puts the dash on either side of the `A`;
    - `POL 27 VIET S` and `POL 27 VIET-S`.

    The packet now lists such a class under the spelling more of its rows print, both channels counted together (`ArchiveVisitTargetKeys.sharedClassKeys`). So a class printed one way keeps its key, and a row stored on another spelling still answers for it (`sameTarget`, through `classFold`). The fold takes out only what the printing changes: the one spelling, in capitals, without its spaces and dashes, except between two digits, where they are the file's subdivision (`POL 1-2 THAI` and `POL 12 THAI` are two files in the index). The index keeps its spellings, so no index version. L72's test that held `710.Consultation` and `710.CONSULTATION` apart as targets now holds them together; the index still stores each as printed. The alternative: a narrower fold, a dash between two letters read as a space, which listed 8 of the 15 once.

536. **L105: a country roll's dates are read from the whole of its title** (the row's own choice, the owner's to keep or change, §2). #2070's 406 rolls with one bound and 155 inverted, of 6,654, came from the generator's grammar, not from NARA's titles. `HistoricalDateParser` took the first match of each pattern, so `Volume 64: February 1 - March 31, 1883` lost its start to *Volume 64*. It also missed:
    - a full stop or a comma where the punctuation wavers (`Mar. 7. 1889`, `Nov, 12, 1846`), a month run into its day (`Sept.17, 1784`), or spaced from its stop (`Mar . 19, 1874`);
    - an end that gives its day alone (`Dec. 6-31, 1864`), or a start that names its month alone (`Aug. &-Dec. 31, 1880`);
    - Central America's slash titles, and a register's two-digit end year (`Register- 1814-70`);
    - the catalogue's OCR in years (`l858`, `1.879`, `l.892`, `1S45`), months (`]an.`, `0ct.`, `)une`, `Feburary`, `Jw1e`, 26 forms in all) and days (`Sept. l, 1888`), and U+0096 as a dash.

    Version 1.2 reads each (`HistoricalDateParserTests`, every case a roll's own title). It closes an end on the last day it names (`Apr 30-Jun 1875` ends 30 June) and moves a borrowed year across the New Year (`Nov 11-Jun 20, 1890` began in 1889). A title naming three full dates or more, a register's span with its volumes', runs from the earliest to the latest: read from its first date to its last, such a roll had lost a volume's earlier years or the register's later ones (`Register: August 20, 1828 - July 18, 1906 / Despatches: Volume 1: January 15, 1794 - …` read 1828 to 1841). The end of a span printed backwards is left out of that reading, since it is the misprint in 20 of the 27 two-date titles printed backwards whose neighbours show which (the start in 7).

    Measured over the stored titles with the generator's own code, and with an independent Python model of it, roll for roll: 827 rolls move. The grammar alone leaves 4 rolls with an end alone, 31 with a start alone, 49 inverted and 78 with no date, against 295, 111, 155 and 119. Read again for what a lookup could lose: 559 rolls leave out more than a month of what their shipped dates matched. 397 had one bound and 135 were inverted, so the guards matched them on a whole side or everywhere. The 27 others began on 1 January for a title that names its month or prints its day with a letter (`Nov, 12, 1901-Dec. 31, 1903`, `Sept. l, 1888--Aug. 30, 1889`), and each reads right now. Known limits, each read against its title: `May 5, 1885-)an. 21, 1688` ends on 21 January 1888, where the next roll begins on 1 February 1886, since the century rule reads 1688 as 1888; `Exchequer proceedings: June 22 and June 24, 1863` covers the 24th alone, as it did; `Despatches: July 12, 1904 - July 27, 1900 / Report of the U.S. Consul General, April 18, 1906` ends on 18 April 1906, where its first span probably ran to July 1906. The alternative: read only what the old grammar read and leave the rest to the guards, which is #2070.

537. **L105: a roll its title still cannot date is dated by the rolls beside it in its file unit** (the row's own choice, the owner's to keep or change, §2). Within a file unit, rolls in NAID order run in date order for about 98% of adjacent pairs. So `CountrySeriesIndexBuilder.boundedByNeighbours` (the builder's 1.1) reads the rolls on each side, where each one's own title dates it in order:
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

*L116's own choices, made building its row, each the owner's to keep or change (§2). Drafted as 535 and 536, and renumbered at L116's landing base, after L114's 539 to 542.*

543. **L116: the no-account line names both causes CloudKit reports it for, and no place to go** (#2106; the row's own choice, on the owner's answer 221). The line is *This device isn’t signed in to iCloud, or iCloud is turned off for FRUS Explorer.* (81 characters), under a new key, `cloudkit.account.noAccount.v2`, because its meaning changed.
    - **Why both:** neither CloudKit nor the system tells the two causes apart by any status it documents. The status's header names one cause (`CKContainer.h`: `CKAccountStatusNoAccount`, "The device doesn't have an iCloud account"), and the run of 2026-11-29 measured the other: with iCloud turned off for the app on a simulator signed in to iCloud, `accountStatus()` gave 3, no account (`iCloud-Sync-Switch-Assessment-2026-11-28.md` §7). Nor does anything else the app reads at a launch: with iCloud still off, the next launch's mirroring failed to set up with *Unable to initialize without an iCloud account* (134400), the words of a missing account. Only at the moment the switch went off, in the running app, did the mirroring log another error, CloudKit's *access was denied by user settings* (`CKError` 9 with the code 1002 beneath it), which `CKError.Code` doesn't document and a launch doesn't see. So the app doesn't read it to tell the causes apart.
    - **Why no path:** the line names neither *Settings → Apple ID*, as it did, nor the place where iOS 27 and macOS 27 keep the app's iCloud switch. Neither place was seen in this row: seeing it means signing in to iCloud, which this row may not do on the shared simulator, or turning the switch off on a device with research on it, which purges the research (decision 306). And the iPhone's banner shows two lines of caption: at 375 pt, the iPhone SE and an iPhone at Display Zoom, every wording that also named a place, 90 to 97 characters, took three, and the banner cuts off the third.
    - **Why a cause and not an instruction:** a reader who turned iCloud off for the app on purpose isn't told to turn it on. The line says only what the app knows: it doesn't say research has left the device, since the app can't tell whether the device held any.
    - **Not taken:** *…or iCloud is off for FRUS Explorer* (74 characters), which fits as well but reads less plainly as a switch someone turned.

544. **L116: the Mac's status chip names an account the app can't use as the iPhone's banner does, *iCloud Account Issue*** (#2106, and HCD-7 of the review of 2026-11-15; the row's own choice). The chip read *Not Signed In* for every status but available: restricted, undetermined and temporarily unavailable as well as no account, and so for iCloud turned off for the app. The banner and the chip now take their title from one string, `ICloudAccountCopy.title` (`sync.banner.account.title`). The chip's help is the line beneath the banner's title, as it was.
    - **Not taken:** *Account Issue*, the label of the iPhone's Settings row, which in a status bar with no heading could name any account the app holds; and *iCloud Unavailable*, which would have changed the iPhone's and iPad's titles too.

### L117's, 2026-12-05

*L117's: the row's own choices, and the owner's answer 242 with the row's choice of each fix. Drafted from 532 after L109's 528 to 531, renumbered to 539 after L108's 532 to 534 and L105's 535 to 538, and to 545 at the orchestrator's word, after L114's 539 to 542 and L116's 543 and 544:*

545. **L117: a point over Chronology's chart picks the bar whose slot holds it, in the calendar the bars are drawn in** (the row's own choice).
    - **What it does:** `ChronologyViewModel.chartBucket(at:among:unit:calendar:)`, beside `chartDomain`. `ChronologyView.bucket(near:proxy:geo:)` calls it for a tap or a click on the chart, which scrolls the list to that bar's section, and for the Mac's hover, which shows its magnifier.
    - **A bar's slot** is its bucket's day, month or year in `chartCalendar` (decision 518), and the bar is drawn over the whole of it. So a point anywhere over a bar picks that bar, at each unit and in any zone. A day of 23 or 25 hours, or one that begins at 1 a.m., is as long as its bar.
    - **Between two bars,** over a bucket with no documents and so no bar, a point picks the nearer slot, and the earlier bar when the two are as near.
    - **In the app, not the kit:** the chart and its calendar are the app's. The rule was the screen's, moved unchanged at `1bda13d5` so that a test could reach it. The kit's `ChronologyGrouping`, which makes the buckets, is unchanged.
    - **Not taken:** the nearest first moment, with the point moved back half a slot. It would mend the middle of a bar of one length, but not a month or a year of another, a day of 23 or 25 hours, or a point between two bars.

546. **L117: the word cloud's disk cache names the index by its count of documents and the file each volume was indexed from** (the row's own choice).
    - **What it does:** `WordCloudDiskCache.fingerprint(of:)` is the count (`documentCacheCount()`), a colon, and a SHA-256 over the index's records of its files (`indexedVolumeFiles()`, index version 75's). Each record gives a volume's id and the git blob SHA-1 and size of the file its last store pass parsed; they are hashed one line a volume, sorted. A key's `fp=` carries the fingerprint, where it carried the count.
    - **So a new key** for a volume removed and another indexed, or for a volume indexed again from a corrected file, whatever the count. A re-index that writes the text again from the same files keeps the key, and the entry's index-version stamp refuses the old count, as before (#1421).
    - **When the fingerprint cannot be read,** the cloud is counted and not saved. Until L117 a count that could not be read keyed the cloud as an index of no documents.
    - **In the app:** the key and its cache are the app's. The kit's two reads and its reuse rule (`WordCloudCount.isReusable(_:for:indexVersion:)`) are unchanged; only their doc comments name the fingerprint.
    - **The clouds saved before it are not read again,** so each scope is counted once more after the update. Index version 78 (L105) refuses them in the same build in any case, by their stamps.
    - **Not taken:** the count with the volumes' ids, or with a digest of the documents' keys; a corrected file keeps both. A record of each store pass in the index would change its schema, and so its version, which needs the owner's word.

547. **L117: the Mac's magnifier card is centred on the middle of its bar's slot** (the owner's answer 242, "fold both into L117", put by the orchestrator, at 03:20 UTC on 2026-12-06; the fix is the row's choice).
    - **What it does:** `ChronologyViewModel.magnifierAnchor(for:)` gives the middle of the bar's slot, the `chartUnit` of `chartCalendar` that holds the bucket's date (`dateInterval(of:for:)`), and `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)` centres the card there, kept inside the chart as before. It took the bucket's date, the slot's first moment, so the card's middle stood over the bar's left edge.
    - **The slot is the one the pick reads** (decision 545): a month is its own length, and a day of 23 or 25 hours is as long as its bar.
    - **Shown first on the iPhone's drawing:** the Mac's card is drawn only on the Mac, and no test target runs there. So the date moved unchanged to the view model at `a0e7ed12`, where a test draws the same chart on iOS and reads where that date stands; the Mac's placing of the card at it is read from its source.
    - **Not taken:** the card centred on the pointer, which would slide it as the pointer crosses one bar.

548. **L117: a word cloud kept on disk is kept under the index it read** (the owner's answer 242; the fix is the row's choice).
    - **What it does:** the series' count (`WordFrequencyService.corpusTopTerms`) and a subseries' or a subject category's (`WordCloudLoader.load`) read the index's fingerprint (`indexFingerprint()`) before the documents they count, and pass it (`topTerms(…persistentUnder:…)`, where they passed `persistent:`). The count reads the disk under it, and writes there only if the fingerprint reads the same after the count. The count read its own fingerprint after its caller had read the documents.
    - **So** a store pass that finishes between the documents' reading and the count's end leaves the count shown and not saved, and the next open counts again. That covers the gap between the fingerprint's own two reads, its count and then its files, too: read across a pass that keeps the count, the fingerprint is the index's after the pass, whose documents are the ones read next; across one that does not, it names no index, and the count is not saved.
    - **Left as it was:** a pass and its undoing inside one count, a volume removed and its same file indexed again before the count ends, leave the fingerprint as it was, and the count is saved. And the memory's own race, left out of the row by the same answer: a count, or a read from disk, that spans the memory's emptying at a pass's end is put in memory after it.
    - **Not taken:** reading the fingerprint again after the count alone, the finding's first thought. A pass that finished between the documents' reading and the first read of the fingerprint gives the index after it both times.

### L110's, 2026-12-06

*L110's own choices, made building its row, each the owner's to keep or change (§2). Drafted from 539, and renumbered to 549 at L110's landing base, after L114's 539 to 542, L116's 543 and 544 and L117's 545 to 548.*

549. **L110: the four spoken counts L103 found, and the semantic map's three, say their counts through `CountCopy`, each under a key of its own** (the row's own choice).
    - **The keys:** a scope's row and a working corpus's row, whose formats interpolated a count, take `.v2` (`browser.scopes.row.a11y.v2`, `browser.corpora.row.a11y.v2`), as L103's `browser.corpus.subseries.a11y.v2` did; the three `%lld` formats become a `.one` and a `.many` each (`people.row.mentionCount.a11y`, `browser.sources.archivalNeighbors.count.accessibility`, and the map's `semanticMap.a11y.summary.regions` and `.between`), as `CountCopy.phrase` takes them. A key that kept its name would keep a translation's old plural.
    - **Archival Neighbors' label** reads *Archival Neighbors, 1 indexed document*: a comma where it had an em dash (the copy strategy's rule 12). Its zero and its loading labels keep their words.
    - **No EditableContent block** is added for the four labels: none had one, as L103's had none.
    - **Not taken:** the two visible captions beside them (§3, *Found by L110*), which no finding named.

550. **L110: on a slice, the region list's header says what the two directions are, in the caveat's words** (the row's own choice; #2086 asked for "a second sentence for a slice, with an EditableContent block of its own: new copy").
    - *On this slice, left to right is how far each document leans from frus1961-63v05 toward frus1969-76v12. Up and down is the volume’s coverage midpoint, not each document’s own date.* Its first sentence is the caveat's under the slice (`SemanticMapSlice.caveat`), and its second the line the slice's axis draws; the caveat's note that a lean is approximate stays in the caveat, which VoiceOver reads after the list.
    - **The map's sentence keeps its words,** with a semicolon for its em dash: *Position shows similarity, not time; distances between far-apart regions are not meaningful.*
    - **The summary is four strings,** joined by a space, each with a block of its own; the old block is retired.

551. **L110: VoiceOver's Delete on a Collections row is the system's action for the swipe: the swipe's button is hidden from VoiceOver, and the list is drawn anew when VoiceOver turns on or off** (#2085; the row's own choice).
    - **Measured** by `CollectionListRowActionsTests`, alone on the iPhone 17 under iOS 27.0 shut down before each run, with the swipe chosen at launch by a harness commit that was never pushed (`1025cd0c`): as the row was, *Delete, Delete*, then the menu's items; with no swipe, no *Delete* at all; with the swipe's button hidden from VoiceOver (`.accessibilityHidden(true)`), *Delete* once, first; hidden, and *Delete* among the row's own VoiceOver actions as well, *Delete* first and last; with no swipe while VoiceOver runs and *Delete* among the row's actions, *Delete* once, last.
    - So VoiceOver offers a swipe action of itself, whatever else the row offers, and the second *Delete* was the button's own element. The system's action runs the swipe's closure, so it asks before it deletes, as the swipe does; no test can make VoiceOver perform an action, so R12 hears it on a device.
    - **The button hidden alone did not hold.** At `32b08520`, in one run of two on the iPhone 17, the first row VoiceOver reached read *Delete, Delete* and the second *Delete* once; the iPad Pro 13-inch (M5) read each once. The test draws the list before it turns VoiceOver on, and the one variant of the harness whose rows read VoiceOver's state, and so were drawn anew as it turned on, had read *Delete* once. So the iOS list reads VoiceOver's state and takes it as its identity (`.id(voiceOverIsOn)`), and is drawn anew when it changes: at `c22be7aa` the test passed 4 of 4 on the iPhone 17 and 2 of 2 on the iPad Pro 13-inch (M5), each on a simulator shut down before it, every row reading *Delete* once, first.
    - **What a reader may notice:** a list drawn anew starts at its top, so turning VoiceOver on or off with the Collections list scrolled puts it back at its top (read from the code, not seen). Edit, its selection and an open editor are held outside the list, so they stay.
    - *Delete* stays first, where the system puts it: the test requires it once, not its place.
    - **Not taken:** *Delete* among the row's own actions as well, which the system's joins (twice again); and, while VoiceOver runs, no swipe and *Delete* among the row's actions, which reads VoiceOver's state as this does and builds the row two ways, one of them for VoiceOver alone.

552. **L110: L103's banner finding is not a defect, and no layout changes for it** (the row's own choice).
    - **Measured** by `TabShellBannerClearanceTests`' new scenario at `32b08520`: on the iPad Pro 13-inch (M5), under iOS 27.2, where L103 saw it, and under 27.0, People tagged's last row, *Volumes without it*, runs from 913.5 to 965.5 points down before the page is scrolled, its foot 7 points under the banner's top at 958.5, as L103 read it, and rests from 886.5 to 938.5 once the page is dragged to its end, 20 points above, with the tabs as a sidebar and as a tab bar. On the iPhone 17, and at `c22be7aa` on the iPad Pro 11-inch (M5) under 27.0, the row is off the screen before the drags and rests 20 points above the banner after them, at 649.7 to 701.7 against 721.7 and at 688.5 to 740.5 against 760.5.
    - So the reserve (`TabShellBannerReserve`) reaches the two-pane detail column, and the row is under the banner only as the end of any list longer than its room is before it is scrolled.
    - **The scenario stays** as the guard: it reads the page in both tab representations and the row's own frame, before the drags and after them, so a change that took the reserve out of the detail column would fail it.
    - **Not taken:** a larger reserve, or room added under the page's last row, for a page that already rests above the banner.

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
| **Copy-1b** | The four views' export builders in the kit | — (answers 232 and 233) | copy, early | yes |
| **R10c** | `frus1917-72PubDip`'s correction taken in | `HistoryAtState/frus#477` | corpus | bundled files, and the kit (decision 513) |
| **Copy-2a** | The voice trial | — | copy, early | no |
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
  - **Record (2026-12-05, `claude/wonderful-albattani-6c53f7`).** From `v2` at `42f7521c` (#2171, this plan), in the worktree `wonderful-albattani-6c53f7`; `v2` merged in at `6f075b0a` (R10c, #2172), a fast-forward. The landing base the orchestrator named, merged in that order: `v2` at `5a9e2081` (#2173, L107) as `92dd0fd4`, L106's head `af67654d` (#2174) as `7620d8cf`, and L104's tested head `eafcf6f6` as `a35c131e`, where 514 became 524. Commits: `ba19c9e5` (the change, with its proofs and baseline), `45a206eb` (the records); at the landing base, `b50fa6e6` (the word cloud proof's floor taken from L106's rule, decision 524) and `44e66bb2` (45 EditableContent ranges re-pointed); and these lines. Decision 524 is the row's own choice, provisional until the owner reviews it. No app text changes. Three kit builders take a locale, so the landing set owes `swift build --target FRUSCoreKit` and `swift test`, and the web edition a hand-over after the merge. No CloudKit field changes. Nothing was harvested, packed or pushed.
    - **The proofs.** Nine files in `Docs/EditableContent/Proofs/`, with a README: the semantic map, the series' chronology and cross-references, About the Series, Archival Analytics, Corpus, Cross-Reference and Person Analytics, and the Word Cloud. Together they hold 72 exports in two or three situations each. Each paragraph is followed by its number, its role on the plate and the keys of the strings it was built from, matched from the text (`ExportProofKeyMatcher`). `ExportProofTests` writes them under a fixed host (1.1, en_US, UTC, 5 December 2026 at 12:00 UTC): only the package's run writes, and it fails once, naming each proof it rewrote. Xcode's run compares and never writes.
    - **The locale** (shown first, decision 183). At `42f7521c`, `ExportLocaleTests` failed 3 tests with 7 issues under a German host. `SemanticMapExport.provenance`, `ArchivalAnalyticsExport.ranking` and `.flows` wrote their counts in the machine's locale. Each now takes `locale:`, the reader's own by default as #1973's builders do, so a proof is the same on any machine. Nothing a reader sees changes.
    - **The baseline:** `Planning/app-copy-strategy/Baseline-2026-12-05.md`, measured by `proof_metrics.py`. All 60 plates are over §3.3's 100 words: the shortest has 127 words, the longest 508 and the median 203. The lines every plate carries take 52 to 100 of the budget before it says anything of its own. The Word Cloud's captions are within 40. Eleven sentences run over 30 words, 6 strings print internal names and 11 print counts without commas. Six facts are stated twice.
    - **Findings for the rows that follow** (not fixed here; the baseline's last section has each with its key):
      - every Archival Analytics export drawn from the whole series says its counts "cover only the 3 volumes indexed on this device", because no archival builder passes a corpus statement;
      - About the Series' provenance charts say "all 523/27/327 cataloged volumes of the series" for a count of volumes with source notes;
      - the same fallback is false on a complete library ("only the 553 volumes indexed…");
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
    - **Found, not taken:** the screens show the manifest's title, so on them the eight volumes read as their citations did before (§3, *Found by L104*). Read from the code.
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

- **Copy-2: the voice guide.** `.claude/rules/copy.md`, from Appendix A as the trial amends it (decision 502).
  - **Done:** the rules file is merged, loaded by path for every file that holds user-facing strings, and Appendix A is marked adopted.
  - **Waits on:** Copy-2a's rulings.
  - **Owed:** `CLAUDE.md`'s budget test, if a paragraph there names the file; hygiene.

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
    - **The landing set** {{…}}
    - **Owed after the merge:** the memory hub's record. No web hand-over: no shared code changed.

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
| #2088 | L115 (answer 219) |
| #2085, #2086 | L110 |
| #2106 | L116 (answer 221) |
| #2145 | L111 |
| #2108, #2109 | L112 |
| #2090, #2107 | L113 |
| #2081, #2083 | L114: offered one at a time before the freeze, and taken (answers 217 and 218) |
| #2091 (keyness tests' shared reference) | Not in 1.1: not in the groups put to the owner, or in none of them by its kind. Each can be offered to the owner as a row before the freeze, one at a time. |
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

### Found by L104

- **The screens show the manifest's title, which says less than eight volumes' citations now do.** Since L104 a full citation names `frus1877app` as 1877's Appendix, `frus1894app2` as 1894's Appendix II, *Affairs in Hawaii*, `frus1961-63v07-09mSupp` as a microfiche supplement, and the five 1872 Part II volumes as *Papers Relating to the Treaty of Washington*. Every screen that shows a volume's title still shows the manifest's (`VolumeManifestEntry.title`). These include:
  - Browse's volume rows and pages, the breadcrumb bar and the Mac's browser window;
  - Search's volume filter and Add Documents;
  - Citation Lookup's row (`CitationLookupView.swift:772`) and a collection entry's inspector (`CollectionEntryInspector.swift:1654`);
  - Volumes & Storage, Keeping Current, scopes, Source Explorer, the series views, the word cloud's volume list, the indexing card and onboarding.

  So on those screens the 1877 Appendix reads as the 1877 volume, 1894's Appendix II as *Foreign Relations of the United States, 1894*, and the 1872 parts by their part and number alone. Where a screen shows the id beside the title, the id is the only difference. Read from the code, not seen. Not taken: the brief asked for the citations. A fix would show `citationTitle`, or a display title of its own, on those screens.

### Found by L115

- **On the Mac, a `LazyVStack` in a `ScrollView` can stop a first scroll short too, by SwiftUI's own estimate of the rows it has not drawn.** In L115's harness, 60 two-line rows in one stopped a first drag of the scroll bar 285 pt short, and a second 75 pt short; the third reached the end. Six rows, all on screen when it opened, ended where they should. `measuresLastRows()` does not reach such a stack, which has no table to measure. The Mac compiles the app's four lazy stacks, in `ConcordanceView.swift` (line 74), `SeriesSelectionCards.swift` (lines 155 and 281) and `OnboardingView.swift` (line 438), and its lazy grids may do the same. Not measured in the app.

### Found by L108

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
- **`Docs/EditableContent/06-Archives.md` says it holds 275 blocks, and holds 276.** Since #2180 (L105) added `centralFiles.rolls.correctedNote`, the file holds 276 blocks, counted by their opening `<!-- SOURCE:` comments, while its header (*In this file:* 275 blocks) and its row in `Docs/EditableContent/README.md` (275) say one fewer. L116 found it at its landing base (`ee4c8e85`), checking the README's table against every file after the merges, since its own row changes `09-Settings-and-App.md`'s count: the other eight files' headers and rows match their blocks and their sizes. No test reads the counts. Not changed here: it waits for the owner's word.

### Found by L117, taken into L117 by the owner (answer 242)

Read from the code, not seen in the app. The owner had the row take both, on answer 242 ("fold both into L117", at 03:20 UTC on 2026-12-06), and it did (decisions 547 and 548), each shown first by a failing test.
- **The Mac's magnifier card is centred on its bar's left edge.** `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)` centres the card on `proxy.position(forX: bucket.date)`, the first moment of the bucket's slot, where the bar is drawn over the whole slot. So the card's middle stands over the bar's left edge; its doc says it "centres the magnifier card over the hovered bar". Since L117 the hover picks the bar under the pointer, so the card follows the right bar, offset. The likely fix is the middle of the slot, `chartCalendar.dateInterval(of: chartUnit, for: bucket.date)`, as the pick reads it.
- **A cloud counted from the document keys read before a store pass finished can be saved under the fingerprint read after it.** `WordFrequencyService.corpusTopTerms` reads `allDocumentKeys()`, and `topTerms` then reads the fingerprint, in turns of their own on the pipeline. A store pass that finishes between the two reads leaves a cloud of the documents before it saved under the key of the index after it. The two reads of the fingerprint, the count and then the files, leave the same gap where a pass keeps the count. Before L117 the count alone had the same gap. The likely fix is to read the fingerprint again after the count, and save only while it is the one the key was built from.

### Found by L110

- **Two visible captions beside the spoken counts still say *1 volumes* and *1 documents*.** A scope's row in My Scopes prints its count as *1 volumes · edited …* (`browser.scopes.row.caption`, and `.caption.plain` without the date; `ScopeIndexView.rowCaption(_:)` in `ScopeBrowseView.swift`), and a working corpus's row as *1 documents · …* (`browser.corpora.row.count`, `CorporaAxis.rowCaption(_:)` in `CorpusBrowseView.swift`). All three are entries of the count scan's baseline. Read from the code, not seen in the app. L110 left them: its brief named the spoken labels, and a caption is copy a reader sees, which is the owner's to take. The fix would be the labels' own: each count through `CountCopy` under a new key, and the baseline three entries shorter.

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
- **#2091.** #2081 and #2083 are L114's, and #2106 is L116's (§3).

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
