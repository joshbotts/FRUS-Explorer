# The owner's half of the note to the Office of the Historian (2026-12-22)

**Status: you sent the Office a link to the note on December 30, 2026, and offered to post its findings as issues. It has not answered yet, and no issue is filed.** These notes were Part B of [`OH-Note-2026-12-22.md`](OH-Note-2026-12-22.md) until then. They have a file of their own so that the page the Office opens holds only what was written for it.

- **How the note came about.** It was drafted on 2026-12-22 at your "Yes, draft it" (row L177 of the plan of record from 2026-12-12), added to on 2026-12-30 at your "Yes, add them" (answer 997), and checked against the scanned pages that day at your "Look up the open rows" (answer 998). You approved it the same day (answer 999). It replaces [`OH-Note-2026-11-06.md`](OH-Note-2026-11-06.md), which was finished and never filed: everything in that note that still stands is in this one.
- **Every count in the note comes from one run** of [`office_errors.py`](OH-Note-2026-12-22/office_errors.py), whose printout is [`summary.txt`](OH-Note-2026-12-22/summary.txt). The lists are the CSVs beside it. Three statements come from November's scripts instead, run again on 2026-12-22 with the same result: that every other volume with a list of persons or terms links it (item 9), what most volumes of those years do with a number that stands alone (item 10), and which volumes have no List of Papers (the limits at the end). What item 3 says of #25 comes from reading that issue.

---

## B.1 If the Office asks for issues

Nothing is posted on HistoryAtState/frus until the Office says it wants the issues, and you say to go ahead.

1. **See what still stands first.** The note is right for the Office's files as of December 4, 2026, and on December 30 those were still its newest. If the Office has published since, run the commands below. Then leave out what has been corrected, and change the table where a count has moved.
2. **One issue or several.** One issue is the note as it stands. Its table lets the Office take the items in any order. With an issue for each item, the Office could close each on its own, but each would need the same introduction. Take whichever the Office asks for.
3. **Where.** Each goes on HistoryAtState/frus as a new issue. Nothing goes on #469 (decision 71 of `Completed/Plan-Of-Record-2026-10-14.md`). The note names #469 and #25, so GitHub will list a new issue that has its text on both of their timelines. That is a cross-reference and not a post. The note's words fit both places, its own page and an issue there.

**The Office has the link, so the note stays where it is.** The note, its folder, and the branch `v2` keep their names, and the note does not go to `Completed/` when it is done with. The Office can see any change made to it.

**The note went as it stood,** which settled three choices:

- **The questions are in it.** Items 8 and 10 are mostly questions about the Office's practice, and item 9 is half one. The answers also tell the app what to expect. In the other items, 17 rows are still questions (B.4 lists 14 of them, and the other three are in item 11).
- **So are the two sentences on #469 in item 1.** October's report said "None of this is visible to validation," and counted among those errors a date that contradicts its own text. The Office's own rule does see most of those, so the note says that the report was wrong about dates.
- **So is the sentence that says an AI model did the reading.** Claude read every row, in one session. A second session checked part of that reading (B.5), and no person has. The note asks the Office to change files on the word "confirmed," so it says who gave that word. If you check rows yourself, change the sentence to match.

**To see what still stands,** fetch the Office's latest files into your clone, and then run the check from this repository:

```bash
git -C /Users/jbotts/Development/frus fetch origin
```

```bash
python3 -I Planning/OH-Note-2026-12-22/office_errors.py /Users/jbotts/Development/frus --at origin/master --out ~/Desktop/office-errors-today
```

It prints a table of what stands, what is corrected and what has changed, and writes the same lists with that day's lines. It also names any new date or link that its rules find in the files that changed and that nobody has read.

## B.2 What is new since November

**November's five items all still stand, on the same lines.** Both of its scripts were run again on 2026-12-22 at `e971439bc` and gave the same two CSVs, byte for byte. Since its commit only `volumes/frus1917-72PubDip.xml` has changed.

| November's item | Now |
|---|---|
| 1, papers filed inside others | Item 3. The table of 44 volumes is only in the list now. Its three misreadings in `frus1870` are in item 11 |
| 2, `frus1977-80v27`'s lists | Item 9 |
| 3, `frus1981-88v16`'s `@ana` | Item 9 |
| 4, numbers as source notes | Item 10 |
| 5, dates in `frus1870` and `frus1871`, and two questions | Items 1 and 7. One of its Chinese dates (`frus1870` `d228`, line 34062) is now marked as a slip in the print too: the lunar date was July 25, 1870, and not the printed July 29 |

**New:** 362 of item 1's 383 dates; items 2, 4, 5, 6, 8, 12, and 13 whole; all but five of item 7's dates; and most of item 11.

**Added on December 30, 2026, at your "Yes, add them":** 20 rows of `single-items.csv` (the nine misread words, the five notes that have lost a reference, and the six entries that say "from until"), the line on the register, and the line on misread words under "What the lists cannot show." They were found since December 22, in work on the app. Each kind was then looked for in every volume.

**Settled the same day, at your "Look up the open rows":** the 191 rows that only the page could settle. B.4 says what the pages have. The mark "wrong words" is new, for dates that are stored right.

**Found while the pages were open, and not asked for:** items 12 and 13, and two bullets of item 11 (the paragraph out of its place, and the four page breaks). You approved the note with them in it (answer 999).

**The figures you were given on December 22 have changed,** since each row has now been read:

| What you were told | What reading them gave |
|---|---|
| 272 documents with another day or month | 362 beyond November's 21. The first pass read only a plain "Month D, YYYY" in the first date |
| About 35 where the print may be the slip | 9, and only 2 once the pages had been looked at. Most of the others were settled by a file number, a list, or a reply |
| 95 Zulu times in 6 volumes | 96 in 7 |
| 51 of 53 corrected times keep the uncorrected time | 108 keep it and 2 do not |
| 2 old-style dates (`frus1881`) | 237. Both of the two are errors |
| 16 links in 12 documents of `frus1943CairoTehran` | 2,115 in 1,074 documents of 219 volumes, 33 of them in that volume |
| Three volumes' notes with "August 8" or a wrong year | Four: `frus1969-76v33` says August 8 too |

## B.3 What was left out, and why

- **Everything October's report has.** The script reads its two lists and leaves those rows out. No document in items 1, 4, 5, 6 or 8 is in October's list of dates, and no link in item 2 is in its list of links.
- **`frus1955-57v15` `d334` and `frus1945Malta` `d273`,** which October has; **`frus1901`'s Chapter 4,** which is right; and **`frus1865p4` `d873`,** where the file follows the print.
- **Dates stored less exactly than printed.** About 110 documents print only a month and are stored as its first day, and at least 1,136 print a time that the file leaves out. That looks like practice.
- **Clock times that the Office marks as taken from other research, or from an editor's note.** Its `@ana` says so, and the check leaves them alone.
- **Slips in the print that the file follows.** These are the book's, or the transcription's, and only the page can say. They were found in passing: `frus1879` `d304`, `frus1865p2` `d484`, `frus1871` `d171` (printed 1871 for 1870), `frus1867p1` `d380`, the years "1887" for 1867 in `frus1867p2` `d21` and `d55` and `frus1868p1` `d265`, and lunar and Western dates that disagree in the print, as in `frus1865p3` `d254` and `frus1909` `d216`. One more turned up on December 30: `frus1952-54v13p2` `d1259` prints 3 p.m., and must have been sent at 3 a.m. (its receipt's row in item 7's list says why).
- **Four misspelled names that are the books' own.** "Truman Libary" (`frus1952-54v11p2` `d1013`), "Carter Libary" (`frus1977-80v20` `d226`), "Eisenhower Libratry" (`frus1955-57v19` `d28`) and "President Elsenhower" (`frus1961-63v25` `d82`) are printed that way, on pages 1653, 717, 87 and 147. The files follow the print.
- **Two misread words, seen in passing:** "then feeing in the city of New York" for "being" (`frus1865p2` `d673`, line 63511), and "Pickersgill and Former" for "Forster" (`frus1944Quebec` `d174`, line 27918).
- **Links in indexes, lists and front matter,** which nobody read.
- **November's three findings in passing.** I added one, `frus1871`'s five inclosures (item 11), since the List of Papers settles it. I left out the other two. `frus1870`'s List of Papers gives two wrong page numbers, which is a small thing that only the page can settle. `frus1867p1` `d380` is dated 1861 in the print as well.

## B.4 What the pages settled, and what is left

On December 30 each of the 191 open rows was looked at on its scanned page, on the Office's own site. No page image was downloaded. What each page has was written down without the row's dates in view, and a script then compared it with the file.

| | Rows | The page bears the printed date out | The file's words are wrong | The print is the slip | Still a question |
|---|---|---|---|---|---|
| Documents' own dates | 29 | 19 | 7 | 2 | 1 |
| Dates inside documents | 30 | 20 | 5 | 5 | 0 |
| Clock times | 124 | 97 | 7 | 15 | 5 |
| Papers filed inside others | 8 | – | – | – | 8 |
| **All** | **191** | **136** | **19** | **22** | **14** |

**Three of the questions pointed the wrong way.** For `frus1949v08` `d1375`, `frus1951v03p1` `d169`, and `frus1964-68v32` `d35`, the list suggested the date or time in the file's words. The page has the one that is stored. The other 16 rows with wrong words had been marked as slips in the print.

**One question is now a slip in the print:** `frus1951v06p2` `d363` is printed 5 a.m., and reports a conversation "this morning," so the stored 5 p.m. fits.

**The 14 that are left,** which only the Office can answer:
- **A document's date:** `frus1865p4` `d93`, a Masonic letter dated by the "year of light."
- **Clock times:** `frus1914Supp` `d60`, `frus1916Supp` `d1055`, `frus1952-54v09p1` `d489`, `frus1958-60v05mSupp` `ve_d29`, and `frus1969-76v33` `d45`.
- **Papers filed inside others:** `frus1907p1` `d340`, `frus1911` `d546`, `frus1912` `d498`, `frus1914` `d990`, `frus1916` `d55`, `frus1919Parisv02` `d1` and `d110`, and `frus1919Parisv11` `d246`.

## B.5 How it was checked

- **Every date, link and paper was read where it stands,** with the words around it. The script holds the verdicts and stops when a rule finds a date or a link that has none, or when a verdict names something that is not there. On the way it caught 80 dates and links that had been read as right but not recorded, and a few wrong line numbers.
- **Forty confirmed rows, drawn at random, were read again** as if for the first time. None changed its mark. For one, the reason given was too weak and was replaced (`frus1958-60v03mSupp` `d361`).
- **Forty more links were read again.** None was wrong, but the note that holds one of its neighbors had a wrong link the list had missed. It was added, and a search for others like it found none.
- **A last check of the times that the Office marks as taken from a heading** found nine more wrong clock times, which are in item 6.
- **`frus1881` `d636` was first called right, and is not.** A search for other dates printed only in the old style then found eight more, which are in item 4.
- **All 348 quotations in the lists were looked up in the files at the end.** Three were not word for word, and were corrected.
- **The check at a later commit was tried twice.** On a copy with changes made for the test (dates corrected, lines moved, a paper made a document and every document after it renumbered, and a new error put in), it found each row, said which were corrected, and named the new error. Against the Office's files of September 29, 2025, it found every row but two, whose volumes had no documents in their files yet (`frus1958-60v05mSupp` and `frus1981-88v16`).
- **The 20 rows added on December 30** were each read in the file. The 17 whose volumes have scanned pages were read on the page as well, on the Office's own site. The other three are in volumes that were published online only. That look kept two names out that you had been told would go in as questions: the books have them too (B.3). The dates in the lists of persons, and the volumes that the five lost references name, were looked up in the other volumes' files. The orchestrating session did all of this, and nobody has read these rows a second time.
- **The 191 rows looked up on December 30** were read on the page once, by the same session. So were item 12's stretches, on both sides of each edge. Nobody has read either a second time.
- **How items 12 and 13 were found.** One scan showed page 849 where its break says 853. One page near the end of each of the 537 volumes with numbered scans was then looked at, and the pages on each side of every place where the scan numbers shift against the page numbers (51 volumes). A script listed the 24 places where a page number goes back. All 24 were read in the files: 20 are item 13's pairs, and the other four are the page breaks and the paragraph in item 11.
- **The check at a later commit was tried once more,** on a copy with 13 of the new or changed rows corrected, one made worse, and one stretch of scan numbers mended in part. It named each of them, and said that every other row stands.
- **Which volumes have a List of Papers** was counted twice, by November's script and by a second one with the same definition: 161 have one and 392 have none. The latest that do are four of 1945: `frus1945v01`, `frus1945Malta`, `frus1945Berlinv01` and `frus1945Berlinv02`. From 1946 on, a volume's contents list its topics and not its papers. (November's summary says "after 1945, every volume but four." It means from 1945 on.)
- **Another session checked the note** before it was shown to you. It looked up all 4,159 rows at their lines, read 62 drawn at random with their reasons, and agreed with each. It asked for the reason behind the year of two old-style dates, which the list now gives. Nobody has read the other rows a second time, but for the eighty above.
- **What settles a row:** a file number, a list, a reply, a receipt, a heading, or the same meeting in another volume. A document's place between its neighbors counts only when the printed date fits there and the stored one does not. For a link, it is what the sentence says.

## B.6 The app

Nothing here showed a fault in the app. It shows what the files say, so it has these errors as history.state.gov does, and each correction the Office makes reaches it with the next update of that volume. Item 12 does not touch it, since it does not use the scan numbers. Item 13 does. The app takes a paper's pages from the files' page breaks, so it cites wrong ones for those 40 papers until the order is corrected: it has `frus1948v04` `d192` begin on page 268, and the book prints it on pages 269 and 270.
