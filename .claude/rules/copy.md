---
paths:
  - "FRUSExplorer/**/*.swift"
  - "FRUSExplorer/Resources/LaunchScreen.storyboard"
  - "FRUSCoreKit/**/*.swift"
  - "FRUSExplorerWidgets/**/*.swift"
  - "Docs/EditableContent/*.md"
  - "Docs/EditableContent/Proofs/**"
---

# The voice guide: how the app's text reads, on screen and in every export

Claude Code loads this file when a session reads or edits a file its `paths` name: the Swift that
the app, the kit and the widgets are built from, the launch screen, and EditableContent, where the
owner edits the app's text (decision 588 of the plan of record from 2026-12-05). A session that
writes text the app shows or exports without opening one of those files reads this one first.

It holds the owner's voice: D2 and Appendix A of `Planning/App-Copy-Strategy-2026-12-04.md`, as
the voice trial amended them (Copy-2a, decisions 567 to 572), as the owner's revision of three map
plates amended them (Copy-3, decisions 606 to 616), and as the owner's rulings in 1.1's copy pass
amended rule 19 (decision 747), written as rules to apply. From 2026-12-07 this file is the rules'
text (decision 589). The appendix keeps the evidence for each rule and more of the owner's own
before→after pairs.

**These rules are a work in progress** (the owner's answer 270, decision 577):
- Apply them as they stand to the text you write or change. Leave the rest of a file's text to the
  copy row that reaches its screen or export (decision 590).
- Where a rule does not serve a text, propose an amendment to the owner, with the text, the rule,
  and the wording you would use instead. Don't change the rule, and don't break it without saying
  so.
- Each amendment is the owner's word. It is recorded as a decision and made here, in the same
  change. No row amends a rule on its own word.
- An example shows the direction of a change. Don't copy its words into a text it wasn't written
  for. When the owner makes a newer edit of the same kind, it becomes the example, as an amendment
  (the owner's answer 300, decision 616).

## Who the reader is, and how the app speaks (D2, decision 502)

- **The reader** is a researcher, such as a historian, student, teacher, journalist or analyst,
  who knows what FRUS is but not how the app works inside.
- **Write to "you".**
- **Contractions** on screens and the website. None in exports a reader may quote or print.
- **American spelling.**
- **A period or a comma goes inside a closing quotation mark,** on screen and in exports, after the
  app's own words and after a name the reader typed: "Added 31 documents to “Chile.”" A name that
  ends in a question mark or an exclamation point keeps it and gains no period.
- **Numbers:** digits with commas for every count the app computes. Words for numbers that
  structure a sentence ("three ways").
- **The app's name** (decision 568): on screen, "the app" where the app acts in a sentence, and
  "FRUS Explorer" where the name is a name (the welcome, a title, About). In everything that leaves
  the app, "FRUS Explorer". Never "we".

## The rules

They are numbered as in Appendix A, whose numbers the plan's decisions cite. A pair tagged W, EC,
J or P is the owner's own edit, quoted exactly: W is the website, EC an EditableContent pass, J
the owner's June draft of the Research Guide, and P the owner's revision of Copy-3's map plates
(answer 287), whose before is Copy-3's draft. A pair tagged C is a ruling in 1.1's copy pass
(answers 366 to 423): its before is the text the app shipped, and its after is the draft the owner
chose, quoted exactly. A text that "stands" is one the owner kept when the voice trial changed it.

1. **Write to the reader as "you", and say what they can do.** W: "Read it as printed, and mark it
   as you go" → "Add your own annotations as you read". C: "A collection takes up to 1,000
   documents at a time, and 1,204 documents were chosen." → "You chose 1,204 documents, but you can
   add only 1,000 at a time."
2. **Say who did it, and make the doer the subject: the editors, the app, or an AI model** (611).
   P: "The regions are detected by an AI model and a clustering algorithm, not by an editor" → "An
   AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557
   documents in similarity clusters, represented on the map as colored regions." The step before,
   EC: "The regions are found by a clustering algorithm, not by an editor" → "The regions are
   detected by an AI model and a clustering algorithm, not by an editor". Name the app as D2 says:
   in an export, the owner took the trial's "FRUS Explorer's default" for their own "the app's
   default" (568). C: "The headnote to document 470 was written by Apple Intelligence." → "Apple
   Intelligence wrote the headnote to document 470."
3. **Keep what the editors did apart from what the app derived.** EC: "These topics are detected
   automatically from the text, not editorial subject headings" → "These topics are experimental
   enrichment data, not editorial subject headings reviewed as part of the FRUS publication
   process". Name the editors for what they did to the text a reader judges, not as the author of
   each change the app finds in a volume's file: that is "a volume update" (571). Say what the
   app's result is before what it isn't, in a sentence of its own: "These clusters reflect a
   computational measurement, not any editor's judgment." A "not by an editor" added to the end of
   a longer sentence is easy to miss (614).
4. **Name the thing; don't point at it.** EC: "what informed it, what it fed into, …" → "what other
   records informed it, what records it fed into, …". Keep "it" where it can only be what the
   sentence has just named: "Retry below; if it keeps failing, index this volume again" stands
   (570). C: "The top three hold 62% of the match." → "The top three volumes hold 62% of the
   match."
5. **Use plain, literal verbs.** EC: "Every document is given by its citation alone." → "Every
   document is listed by its citation alone." For a model, say what it does, such as detect, match
   or rank, not that it reads or understands: "by what an AI model detects your question to mean"
   stands (572).
6. **Use the profession's terms.** W: "Follow what the editors cited" → "Follow the editors'
   cross-references".
7. **Explain a method by what the reader sees, not by an algorithm's name. For a figure, say in
   plain words what decides where each mark sits, how big it is and what color it takes. An
   everyday comparison can follow as a cue, but it doesn't replace that statement** (612). P: "The
   drawing reads like a clock of dates, running clockwise from 1860 just after twelve o'clock, and
   linked documents tend to sit together." → "Documents are drawn by date, running clockwise from
   1860 just after twelve o'clock, and by citation density, so that linked documents pull each
   other together." The step before, EC: "… is laid out by igraph's DrL algorithm …" → "… the
   drawing reads like a clock of dates, running clockwise from 1860 just after twelve o'clock." A
   technical term is fine when it answers the reader's question: "Search by meaning relies on a
   downloaded embedding model to encode your queries" tells the reader where their words go.
8. **State the condition and the reason. Don't hedge vaguely, and don't editorialize.** W: "The
   link opens that document" → "If the volume is already on your device, the link opens the
   document directly. Otherwise, it offers to download the volume." EC: "… contribute a single
   reference — the gap is itself a finding." → "… contribute a single reference." A reason does
   not replace a case the reader can check (572; see rule 12).
9. **Name the specific: people, years and events.** EC: "15 years under the 1961 directive" → "15
   years under Kennedy's 1961 directive", and "appeared after the war" → "appeared after World War
   II". Not for a volume update (rule 3).
10. **Headings say plainly what the section or step does, using the feature's name as the app shows
    it.** W: "Ask a question in your own words" → "Meaning search mode".
11. **Write full sentences of ordinary length; don't chop them.** In the owner's EditableContent
    edits, sentences average about 18 words, and about one in seven runs over 30. A target near
    ten words does not fit. The average is what the owner's edits showed, not a target. Rule 15
    decides where a sentence ends: split one that joins two or three claims with "and" or a
    semicolon, even when the pieces run near ten words (615). P: "Each row is a decade and each
    column a day, and a column's height counts that day's documents on a square-root scale, so a
    quiet decade still shows its texture." → "Each decade has its own row, with columns for every
    day. Those columns show a scaled count of the documents that were dated to that day."
12. **Use fewer em dashes. Use semicolons, and the serial comma, freely.** J: "global issues —
    terrorism, narcotics, health, the environment —" → "engagement with global issues like human
    rights, terrorism, narcotics, health, and the environment". A dash that names a case stays:
    "— including questions whose words never appear in the documents" (572).
13. **Contractions are fine where the text is conversational.** The owner's own tour headings:
    "Search what you've downloaded", "Track everything you've marked up". Exports take none (D2).
14. **No machine detail where a reader sees it:** no file or attribute names, SQL, table or column
    names, digests or issue numbers. An identifier the reader can use to find a document, such as a
    volume's short form and a document's number, is not machine detail. C: "Artifact: generated
    2026-10-15, provenance 89481b18…" → "Map data: made on October 15, 2026, from a fixed random
    seed, so the same data always draws the same map." And C: "Undo didn’t finish: The library
    could not be saved." → "Undo didn’t finish, because the app couldn’t save the change."
15. **One claim to a sentence, and few sentences over 30 words.**
16. **Every number is a count of a named set, and only the numbers the point needs.** "Three ways"
    is a number too.
17. **Explain a technical term the first time it appears, in the sentence, or don't use it.**
    "found", not "returned" or "hits"; "the volumes' source files", not "TEI". In an export, the
    app's own names (region, lens, scope, working corpus) and a chart's mechanics (a square-root
    scale, stacked colors) are technical terms too. Whoever reads an exported figure hasn't seen
    the screen. Say what the thing is, then the name the figure shows: "similarity clusters,
    represented on the map as colored regions". A scale's name goes to the method: "a scaled
    count" (613). C: "Words occurring fewer than 110 times corpus-wide are unpriced and score as if
    new." → "Unpriced: a word used fewer than 110 times in the whole series has no series-wide
    count, so it scores as if the series never used it."
18. **State each fact once per screen or export.** Before adding a qualifier to answer a review
    finding, check that a neighbouring sentence doesn't already say it.
19. **Put commas in every count.** Use `CountCopy` or `.formatted()`, never `%lld`, for a count
    that can pass 999. **Don't open a sentence on a count's digits.** Recast it: “Of those
    documents, 2 cite …” (the owner's answer 400, decision 747). C: "946 of them are dated to a
    span rather than a day" → "Of them, 946 are dated to a span rather than a day".
20. **Write each string to stand alone, or say in its comment which string it joins.** Read the
    joined result, with real values, before calling it done. An export's proof, under
    `Docs/EditableContent/Proofs/`, shows its text joined; `ExportProofTests` writes the proofs, so
    change the app's text and never a proof.
21. **Write a date in the app's own text month first: "January 1, 1860".** A date the app computes
    is formatted in the reader's region, and a citation keeps the Chicago Manual's form (decision
    161). A string that writes a date day first is rewritten when a copy row reaches it (569). C:
    "dated 1948-06-01..1949-05-31" → "dated June 1, 1948, to May 31, 1949".

## A claim to the whole series (decision 566)

- **On screen,** "whole series" or "entire series" over data that ships with the app stands.
- **A line over the reader's own downloads or index** must not claim, or imply, that it covers the
  series. Name what it counts, in the word the screen already uses: "the volumes you’ve
  downloaded", "All indexed volumes" (574 and 575). A line that compares the reader's text with the
  series says so: "Compared with the whole series, …" (576).
- **In an export,** a claim to the whole series names the day it was counted (answers 260, 261 and
  263).

## Tests that already read the app's text

The scans in `FRUSExplorerTests/CodingStandardsAuditTests+CopyScans.swift` fail the unit target on
a few of these rules' mechanics, and each failure says what to do:
- a count before a noun that doesn't go through `CountCopy` (rule 19), against a baseline that only
  shrinks;
- a year grouped as a count would be ("1,940"), and a space just inside a parenthesis;
- "tap" in text the Mac compiles, and "click" in text iOS compiles;
- one key declared with two texts;
- the device-count lines that say what they count (574 to 576);
- since Copy-4, against baselines that only shrink: a file path, a `frus:` attribute, a digest, an
  issue number or a code identifier in text the reader is shown (rule 14); a `%lld` written in the
  text, whatever word follows it, unless it is a year, a page or another number that is not a
  quantity (rule 19); and a string of six words or more with neither an EditableContent block nor
  a place in a proof (decision 636): give it a block with its key and its text;
- since L169, a period or a comma after a closing curly quotation mark, but for seven strings listed
  by key, each quoting something with a mark of its own;
- since L198, a straight apostrophe in text the reader is shown, and an error's own text on a screen
  (`SystemErrorTextTests.swift`). An error of the app's own is a `ReadableError`, whose sentence says
  what failed and what to do. For any other, the screen gives such a sentence through
  `FailureWords`, and the log gets the error's domain and code.

None of them reads the voice itself. `Planning/app-copy-strategy/proof_metrics.py` reports each
proof's plate against its budget, with its sentences, and fails nothing.

## What a plate carries (D1, decision 591, as the owner's plates amended it)

Under an exported figure, a **short plate** (the owner's answer 284):
- the title line, and the facts line: the scope, the years, the values, the figure's colors, the
  app and the date;
- the body, one or two short paragraphs;
- under a scope, one more sentence, in a paragraph of its own;
- the source line, where the sources allow it (the owner's answer 288, decision 605): "Source:
  Foreign Relations of the United States, Office of the Historian, U.S. Department of State
  (public domain).";
- a pointer to the full method, which goes to the CSV and into the PNG's and the PDF's own
  metadata: "The full method is in the CSV export and the exported image’s metadata."

**The body opens with what the figure covers:** the documents counted, with the day for a claim to
the whole series, and the ones the figure draws. Then it says how to read the figure (606).

**The body is one or two short paragraphs.** The first says what the figure covers and how to read
it. When the figure needs a second, it says how its colors or layout were made, and who made them
(607).

**Over a scope, the plate is the whole series' plate with one more sentence,** in a paragraph of
its own after the series' paragraphs. It says what the scope colors and labels, with the scope's
name or dates and its count: "This figure only colors and labels the 963 documents in the working
corpus “Berlin and the Soviet Union, 1961–1963.”" (609)

**Count the paragraphs only,** not the title, the facts line, the source line or the pointer. A
plate keeps to about 100 words, or 125 with a scope's sentence. Under D3 the check reports a plate
over that, but doesn't fail it (608). A plate states no fact twice. Its names and counts follow
rules 14 and 19, and the checks Copy-4 built fail on an internal name or an ungrouped count (D3,
decision 592).

Copy-3 gave this plate to the three maps' figures (decisions 593 on). Every other figure keeps its
method block until the copy row that reaches it (decision 590).

### The models: the owner's three plates (610)

The owner revised three of Copy-3's drafts (answer 287). Here they are in their final form, over
the whole series, as the proofs print them.

> **Semantic map**
> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15,
> 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but
> distance between far-apart regions means nothing.
>
> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557
> documents in similarity clusters, represented on the map as colored regions. These clusters
> reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each
> cluster’s name from the most distinctive words in a sample of its documents.
>
> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State
> (public domain).
>
> The full method is in the CSV export and the exported image’s metadata.

> **The series’ chronology**
> Whole corpus · 1860–1991 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at
> 12:00 PM
>
> Of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026, the figure
> draws the 303,056 dated to a single day from 1860 on. Each decade has its own row, with columns
> for every day. Those columns show a scaled count of the documents that were dated to that day.
> The colors come from similarity clusters measured by an AI model. Each row marks its densest
> month and busiest day.
>
> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State
> (public domain).
>
> The full method is in the CSV export and the exported image’s metadata.

> **The series’ cross-references**
> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026,
> and draws lines to show the cross-references between them that are established in editorial
> annotation. Blue-gray lines show footnote references, while amber show in-text references (for
> example, those in editorial notes).
>
> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by
> citation density, so that linked documents pull each other together. Text labels identify the 10
> documents most cited across the series.
>
> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State
> (public domain).
>
> The full method is in the CSV export and the exported image’s metadata.
