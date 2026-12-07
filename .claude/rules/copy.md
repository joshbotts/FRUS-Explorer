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
the voice trial amended them (Copy-2a, decisions 567 to 572), written as rules to apply. From
2026-12-07 this file is the rules' text (decision 589). The appendix keeps the evidence for each
rule and more of the owner's own before→after pairs.

**These rules are a work in progress** (the owner's answer 270, decision 577):
- Apply them as they stand to the text you write or change. Leave the rest of a file's text to the
  copy row that reaches its screen or export (decision 590).
- Where a rule does not serve a text, propose an amendment to the owner, with the text, the rule,
  and the wording you would use instead. Don't change the rule, and don't break it without saying
  so.
- Each amendment is the owner's word. It is recorded as a decision and made here, in the same
  change. No row amends a rule on its own word.

## Who the reader is, and how the app speaks (D2, decision 502)

- **The reader** is a researcher, such as a historian, student, teacher, journalist or analyst,
  who knows what FRUS is but not how the app works inside.
- **Write to "you".**
- **Contractions** on screens and the website. None in exports a reader may quote or print.
- **American spelling.**
- **Numbers:** digits with commas for every count the app computes. Words for numbers that
  structure a sentence ("three ways").
- **The app's name** (decision 568): on screen, "the app" where the app acts in a sentence, and
  "FRUS Explorer" where the name is a name (the welcome, a title, About). In everything that leaves
  the app, "FRUS Explorer". Never "we".

## The rules

They are numbered as in Appendix A, whose numbers the plan's decisions cite. A pair tagged W, EC
or J is the owner's own edit, quoted exactly: W is the website, EC an EditableContent pass, and J
the owner's June draft of the Research Guide. A text that "stands" is one the owner kept when the
voice trial changed it.

1. **Write to the reader as "you", and say what they can do.** W: "Read it as printed, and mark it
   as you go" → "Add your own annotations as you read".
2. **Say who did it: the editors, the app, or an AI model.** EC: "The regions are found by a
   clustering algorithm, not by an editor" → "The regions are detected by an AI model and a
   clustering algorithm, not by an editor". Name the app as D2 says: in an export, the owner
   took the trial's "FRUS Explorer's default" for their own "the app's default" (568).
3. **Keep what the editors did apart from what the app derived.** EC: "These topics are detected
   automatically from the text, not editorial subject headings" → "These topics are experimental
   enrichment data, not editorial subject headings reviewed as part of the FRUS publication
   process". Name the editors for what they did to the text a reader judges, not as the author of
   each change the app finds in a volume's file: that is "a volume update" (571).
4. **Name the thing; don't point at it.** EC: "what informed it, what it fed into, …" → "what other
   records informed it, what records it fed into, …". Keep "it" where it can only be what the
   sentence has just named: "Retry below; if it keeps failing, index this volume again" stands
   (570).
5. **Use plain, literal verbs.** EC: "Every document is given by its citation alone." → "Every
   document is listed by its citation alone." For a model, say what it does, such as detect, match
   or rank, not that it reads or understands: "by what an AI model detects your question to mean"
   stands (572).
6. **Use the profession's terms.** W: "Follow what the editors cited" → "Follow the editors'
   cross-references".
7. **Explain a method by what the reader sees, with an everyday comparison where one helps, not by
   an algorithm's name.** EC: "… is laid out by igraph's DrL algorithm …" → "… the drawing reads
   like a clock of dates, running clockwise from 1860 just after twelve o'clock." A technical term
   is fine when it answers the reader's question: "Search by meaning relies on a downloaded
   embedding model to encode your queries" tells the reader where their words go.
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
    ten words does not fit.
12. **Use fewer em dashes. Use semicolons, and the serial comma, freely.** J: "global issues —
    terrorism, narcotics, health, the environment —" → "engagement with global issues like human
    rights, terrorism, narcotics, health, and the environment". A dash that names a case stays:
    "— including questions whose words never appear in the documents" (572).
13. **Contractions are fine where the text is conversational.** The owner's own tour headings:
    "Search what you've downloaded", "Track everything you've marked up". Exports take none (D2).
14. **No machine detail where a reader sees it:** no file or attribute names, SQL, table or column
    names, digests or issue numbers. An identifier the reader can use to find a document, such as a
    volume's short form and a document's number, is not machine detail.
15. **One claim to a sentence, and few sentences over 30 words.**
16. **Every number is a count of a named set, and only the numbers the point needs.** "Three ways"
    is a number too.
17. **Explain a technical term the first time it appears, in the sentence, or don't use it.**
    "found", not "returned" or "hits"; "the volumes' source files", not "TEI".
18. **State each fact once per screen or export.** Before adding a qualifier to answer a review
    finding, check that a neighbouring sentence doesn't already say it.
19. **Put commas in every count.** Use `CountCopy` or `.formatted()`, never `%lld`, for a count
    that can pass 999.
20. **Write each string to stand alone, or say in its comment which string it joins.** Read the
    joined result, with real values, before calling it done. An export's proof, under
    `Docs/EditableContent/Proofs/`, shows its text joined; `ExportProofTests` writes the proofs, so
    change the app's text and never a proof.
21. **Write a date in the app's own text month first: "January 1, 1860".** A date the app computes
    is formatted in the reader's region, and a citation keeps the Chicago Manual's form (decision
    161). A string that writes a date day first is rewritten when a copy row reaches it (569).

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
- the device-count lines that say what they count (574 to 576).

None of them reads the voice itself.

## What a plate carries (D1, decision 591)

Under an exported figure, a **short plate** (the owner's answer 284):
- the title line, and the facts line: the scope, the years, the values, the figure's colors, the
  app and the date;
- two or three sentences on what the figure shows and how to read it;
- one sentence on what its numbers cover, naming the day for a claim to the whole series;
- the sources and the credit, in one sentence where the sources allow it;
- a pointer to the full method, which goes to the CSV and into the PNG's and the PDF's own
  metadata.

A plate runs to 100 words at most, not counting its title and its credit, and states no fact
twice. Its names and counts follow rules 14 and 19, and a check Copy-4 builds will fail on an
internal name or an ungrouped count (D3, decision 592). Copy-3 gave this plate to the three maps'
figures (decisions 593 on). Every other figure keeps its method block until the copy row that
reaches it (decision 590).
