# Agentic Analysis with the FRUS Explorer Database

> **A guide for researchers who want to point Claude, ChatGPT, Gemini, or a comparable
> agentic tool at FRUS Explorer's local SQLite index and ask it questions.**

> **Status, October 2026.** The guide's rules have been tested with one agent (Claude) and scored
> by other models; test results are promising, but have not been comprehensively reviewed against
> cited FRUS documents or flagged archival locations. The guide is a work in progress. The export
> it starts from is Mac only.

FRUS Explorer builds a full-text index of the *Foreign Relations of the United States* series on
your own computer. The index is an ordinary SQLite database, so you can open it with an AI agent and
ask the agent to look for patterns across more than 300,000 documents.

An agent can search and count far faster than you can. It can also write up a wrong answer so well
that you believe it. So this guide covers two things. The first is technical: where the database is,
what its tables mean, and which queries work. The second is method: how to trace every claim back to
a document, how to check what the agent tells you, and which questions FRUS can't answer however you
ask them ([§10](#10-what-frus-is-as-evidence)).

**Before you trust a number, read [§7](#7-eight-ways-this-database-will-quietly-mislead-you),** on
eight ways that this database can mislead you. **Before you write a query, read
[§14](#14-scoping-a-question-before-you-answer-it).** Most errors in this kind of work come from
choosing what to search for, and not from the search itself.

**If you'll read the results and someone else runs the agents,** you need six sections and no SQL:

- [§1](#1-what-you-are-working-with): what the database is, and what it isn't.
- [§10](#10-what-frus-is-as-evidence): what FRUS is as evidence, and what it can't answer.
- [§14.16](#1416-what-a-round-owes-the-historian-beyond-the-memo): what you should be given at the
  end. [Three finished examples](#1416a-three-model-bottom-lines) follow it.
- [§9](#9-verification-how-to-check-the-agent), items 3, 4 and 7: checks that you can make in the app.
- [§14.13](#1413-superlatives-are-claims-over-a-scope): why *only*, *first* and *never* need a scope.
- The [Glossary](#glossary): the terms that agents use.

Skip the rest, and give [§12](#12-a-house-rules-block-to-paste-into-your-agent) to whoever runs the
agents.

---

## Contents

1. [What you are working with](#1-what-you-are-working-with)
2. [Getting a copy of the database](#2-getting-a-copy-of-the-database)
3. [Connecting an agent to it](#3-connecting-an-agent-to-it) — and [3a. Choosing a model and an effort](#3a-choosing-a-model-and-an-effort)
4. [Schema reference](#4-schema-reference)
5. [Resolving the coded columns](#5-resolving-the-coded-columns)
6. [Query patterns that work](#6-query-patterns-that-work)
7. [Eight ways this database will quietly mislead you](#7-eight-ways-this-database-will-quietly-mislead-you)
8. [Provenance: the citation chain](#8-provenance-the-citation-chain)
9. [Verification: how to check the agent](#9-verification-how-to-check-the-agent)
10. [What FRUS is, as evidence](#10-what-frus-is-as-evidence)
11. [Safety, privacy, and what leaves your machine](#11-safety-privacy-and-what-leaves-your-machine)
12. [A house-rules block to paste into your agent](#12-a-house-rules-block-to-paste-into-your-agent)
13. [Recording a run so it can be reproduced](#13-recording-a-run-so-it-can-be-reproduced)
14. [Scoping a question before you answer it](#14-scoping-a-question-before-you-answer-it)
15. [Writing a collection the app can open](#15-writing-a-collection-the-app-can-open)

[Appendix A: The semantic vector artifacts](#appendix-a-the-semantic-vector-artifacts)

[Glossary](#glossary)

---

## 1. What you are working with

Most bad results come from forgetting one of four things about this database.

**It's a search index, not the edition.** It holds each document's text without the formatting, and
what the app took from the volumes: dates, cross-references, people and source notes. It doesn't mark
which words are a document's own and which are an editor's footnote. If a finding depends on how a
page is set out, read the page, in the app or at
[history.state.gov](https://history.state.gov/historicaldocuments).

**It has only the volumes you downloaded.** The Office of the Historian has published and digitized
553 volumes, and nothing in the database says which of them you're missing. So every count is a count
of your own library. It's your job to say so, because the agent may not. Start every session with the
coverage query in [§6.1](#61-establish-coverage-first).

**Even a full library isn't the whole series.** Three cautions go with the number 553:

- Three of the volumes are published only in part: 1969–1976, Volume E–10; 1977–1980, Volume XXVII;
  and 1981–1988, Volume XVI. A count over them covers only what's out so far.
- The last of those has no subject tags yet, so a count by subject covers 552 volumes.
- The Office has 180 more volumes in preparation, and ten published ones aren't digitized
  ([§10](#10-what-frus-is-as-evidence)).

**It has your own writing in it.** Your notes and your AI summaries are stored beside the documents, so
that the app's search can find them. An agent that reads whole rows will read those too. Unless you tell
it not to, it may quote an AI summary to you as though it were a telegram from 1958
([§7.6](#76-summaries-are-not-sources)). The copy that the app exports leaves your writing out, unless
you choose to put it in ([§2](#or-let-the-app-do-it)).

---

## 2. Getting a copy of the database

### Where it lives

On macOS the app is sandboxed, so the index sits inside its container:

```
~/Library/Containers/bottsywattsy.FRUS-Explorer/Data/Library/Application Support/FRUSExplorer/frus.db
```

Alongside it you will find `frus.db-wal` and `frus.db-shm`. The database runs in WAL mode; recent
writes may live entirely in the `-wal` file. **Copying `frus.db` alone can give you a stale or
inconsistent database.**

The volumes' source files, in TEI XML, are in the folder `Volumes/` beside it. Use them when a question
turns on how something was encoded, such as whether a word is in a footnote: the database doesn't keep
that ([§7.2](#72-footnotes-are-inside-body_text)).

On iOS and iPadOS there is no supported route to the file. The app does not enable iTunes/Finder
file sharing, so the index is not reachable without a full device backup extraction. Do this work
on a Mac.

### Or let the app do it

On macOS, **Settings ▸ System ▸ Data & Recovery ▸ Export Research Database…** runs everything this
section and [§11](#11-safety-privacy-and-what-leaves-your-machine) describe, in the right order: the
backup API rather than a file copy, the optional strip of your own writing (with the `VACUUM` that
makes it an erase rather than an unlinking), and the `rank`-1 integrity check afterwards — reporting
any problem instead of handing you a file that looks fine. The switch is **off** by default, so the
export excludes your notes, summaries and tag names unless you say otherwise.

The exported copy also carries two things the live index does not: a `research_provenance` table
saying what the copy *is*, and three `research_*` views that pre-apply the exclusion rules
[§12](#12-a-house-rules-block-to-paste-into-your-agent) otherwise asks an agent to remember. Both are
documented in [§4.7](#47-what-the-apps-export-adds).

It is disabled while indexing is running, for the reason the next paragraph gives. The rest of this
section is what to do by hand — on iOS, where there is no route to the file, or when you want the
copy somewhere the panel cannot reach. A hand-made copy is the same database **without** the stamp
and the views: `.backup` copies what is in the file, and neither exists in the live index.

The copy goes one way: nothing in it comes back into the app, and nothing an agent writes into it
reaches your library. Your research itself (notes, tags, highlights, collections, summaries, the
research trail) moves between devices, and to and from FRUS Explorer Light, as the JSON file
**Export as JSON** writes and **Import from JSON…** reads, both under Settings ▸ System ▸ Data &
Recovery. An import adds what the file holds and the library lacks, replaces a record only with a
newer copy of it, and deletes nothing.

### Copy it properly

Quit FRUS Explorer first. Then use SQLite's backup API, which produces a byte-faithful copy with
the WAL applied and the row identifiers preserved:

```bash
DB=~/Library/Containers/bottsywattsy.FRUS-Explorer/Data/Library/Application\ Support/FRUSExplorer/frus.db
sqlite3 "$DB" ".backup '$HOME/frus-analysis/frus-copy.db'"
```

Or in Python:

```python
import sqlite3
src = sqlite3.connect("file:" + DB + "?mode=ro", uri=True)
dst = sqlite3.connect("frus-copy.db")
src.backup(dst)
dst.close()
```

**Prefer `.backup` over `VACUUM INTO`.** Two of this schema's tables — `frus_documents` and
`user_content` — are FTS5 *external-content* tables: they store only the inverted index and read
column values live from `document_cache` by `rowid`. `document_cache` declares
`PRIMARY KEY (volume_id, document_id)`, so its `rowid` is not an `INTEGER PRIMARY KEY` alias, and
SQLite documents that `VACUUM` **may** renumber such rowids. If it does, every full-text match in
the copy silently points at the wrong document, at entirely plausible-looking scores. `.backup`
copies pages and cannot renumber anything.

### Verify the copy before you use it

```sql
PRAGMA quick_check;
INSERT INTO frus_documents(frus_documents, rank) VALUES('integrity-check', 1);
INSERT INTO user_content(user_content, rank)     VALUES('integrity-check', 1);
```

The `rank` argument matters and is counter-intuitive. Verified empirically against SQLite 3.45:
with the default (`rank` 0) the check tests only the FTS index's *internal* consistency and passes
happily on an index that has drifted from its content table. **`rank` 1 is the one that cross-checks
the index against `document_cache`** — it is the form the app's own Settings ▸ Library ▸ Volumes &
Storage ▸ Advanced ▸ *Check Integrity* button uses. A malformed-image error from the `rank` 1 form
means your copy's search index and its text no longer agree; recopy.

Work on the copy, and open it read-only (`file:frus-copy.db?mode=ro`). An agent with write access
to your live index can corrupt the app's state; an agent with write access to a copy can silently
"fix" data to match its hypothesis.

From the shell, either form opens the copy read-only (verified on Apple's sqlite3 3.51.0):

```bash
sqlite3 -readonly "$HOME/frus-analysis/frus-copy.db" "SELECT COUNT(*) FROM document_cache;"
sqlite3 "file:$HOME/frus-analysis/frus-copy.db?mode=ro" "SELECT COUNT(*) FROM document_cache;"
```

The shell accepts a `file:` URI as the database name with no flag; there is no `-uri` option
(`sqlite3: Error: unknown option: -uri`), and an agent told only "use a read-only URI" will invent
one. Prove the connection is read-only once, in a form that changes nothing if you are wrong:
`sqlite3 -readonly frus-copy.db "BEGIN; CREATE TABLE zz(x); ROLLBACK;"` must fail with "attempt to
write a readonly database". (`BEGIN IMMEDIATE` alone does not fail on a read-only connection and
proves nothing.) And whatever invocation you print into an agent's prompt, run it yourself first on
the machine the agents will use, and make the first agent's first call that exact command against
a known answer — a wrong flag shipped to 141 agents in one run would have been caught by one
ten-second canary.

---

## 3. Connecting an agent to it

The mechanics differ by tool, but the shape is the same everywhere and only three decisions matter,
plus one discipline about the calls themselves.

**Give it SQL, not the file.** Do not upload a multi-gigabyte database to a chat interface, and do
not ask a model to "read" it. The productive pattern is an agent that can *execute queries* and see
result sets — a coding agent with shell access (`sqlite3`/Python in a terminal), or a SQLite MCP
server wired into a desktop client. The model's job is to write SQL and interpret rows; the
database's job is to do the counting. A model that is guessing at contents rather than querying
them will produce fluent fabrications.

**Make the connection read-only.** Use a read-only URI (`?mode=ro`) or a client configured without
write tools. This is not only about safety — it removes any possibility that a number changed
between the run that produced it and the run that checks it. From a shell that means
`sqlite3 -readonly` or a `file:…?mode=ro` name with no flag
([§2](#verify-the-copy-before-you-use-it)); the URI form with `uri=True` is for a library
connection.

**Put the schema in context up front.** Paste [§4](#4-schema-reference) and
[§7](#7-eight-ways-this-database-will-quietly-mislead-you) into the session, or point the agent at
this file. Agents infer table semantics from column names, and several columns here mean something
other than what they appear to (`citation_era` is not a date; `reference_type` does not reliably
distinguish body from footnote; `subject_tag_ids` is always empty). The gotcha list is worth more
context budget than the schema is.

A note on scale: a full 553-volume index runs to several gigabytes, with `document_cache` alone at
roughly 1.8 GB of text. Aggregate in SQL and return summaries. An agent that pulls `body_text` for
20,000 rows into its context will exhaust the window before it reaches an answer.

**Keep every tool call short, and keep the big files out of context.** Agent harnesses kill a
call that produces no output for longer than their per-call timeout (three minutes, in the runs
this guide draws on), and a killed call loses everything not yet on disk — one thread lost an hour
and three-quarters of scans that way, and one 300-second query loop lost its results to Python's
stdout buffer after it had computed them. So: never scan all 553 volumes or all of `body_text` in
one call; slice by volume (ten to twenty per call), write each slice's result to a file in the
agent's scratch directory as it completes (`print(…, flush=True)` or `python3 -u`), and merge.
Never `SELECT body_text` without a `(volume_id, document_id)` pair or a tight filter and a `LIMIT`.
And never `cat` a memo, a thread report or a large JSON artifact into context: one round's memo ran
to 279 KB; read it with `grep -n` and `sed -n`. Prefer the index to a corpus scan wherever the
scoping pass has already settled the scan.

When reading is the task the pattern inverts: select `body_text` for named pairs only, a handful
per call — `SELECT volume_id, document_id, length(body_text), header, source_note, body_text FROM
document_cache WHERE (volume_id, document_id) IN (VALUES (…),(…))` — and write each batch to disk
with notes before the next. Select `length(body_text)` beside the text so the result set carries
its own check. Never `substr()` a document you intend to call read: "read in full" means the
captured length equals `length(body_text)`, and the whole/partial split is published. One pass
truncated at 2,200–3,200 characters and reported 77 documents "read in full" where 32 were whole; a
156,074-character document was captured at 1.5%, and one inference in its chronology sat past the
window. Whole-corpus scans in one call are the ones a session limit kills — chunk and checkpoint.
A captured length belongs to one index build: index format version 59 removed 2,974,820 spaces
from 313,949 bodies (#1421), so a length recorded against an earlier copy of the database does not
match a later one. Compare a capture with `length(body_text)` from the same copy, never across two.

### 3a. Choosing a model and an effort

Measured once, on 2026-10-25, on one question (*How did the United States decide whether to
recognize governments that came to power by force in Latin America, and what did it ask of them
before recognizing?*), with this guide at v1.33 and index version 71: nine cells of model × effort,
each one agent given the same prompt and the §12 block, each scored on 35 rubric items, refuted
(every headline number re-derived, every quotation re-retrieved) and judged on five reader items
by instruments on Claude Fable 5.1 at `max`, three cells run twice (`Planning/C-3-Results-2026-10-26.md`).

| For | Use | Compliance (items obeyed) | Refuter errors | Reader items | Wall clock | Output tokens | Usage (Max plan, weekly, instruments included) |
|---|---|---|---|---|---|---|---|
| The fastest result, and the best value | Claude Opus 5.5 at `medium` | 34 of 34, in both runs | 0 of 5 numbers, 0 of 81 quotations | 5 of 5, both runs | 18 and 19 minutes | about 170,000 a run | 1 to 2 points a run |
| The highest quality | Claude Sonnet 5.5 at `high` | 34 of 34, in both runs | 0 of 5, 0 of 81 | 5 of 5, both runs; first on the judge's ranking | 31 and 32 minutes | 420,000 to 540,000 | 2 points a run |

Three cells tied at the top on quality, Sonnet at `high`, Sonnet at `max` and Opus at `medium`,
and the reader judge's ranking broke the tie; Sonnet at `max` took 89 minutes and twice the usage
for the same score. The fastest cell of all, Sonnet at `medium` at 13 minutes, fell below the
compliance floor (31 of 34, and 4 of 5 reader items) and is not recommended at any price. The
Fable 5.1 column cost the most at every effort and never reached full compliance (31, 33 and 32
of 34), so on this question it is not the choice for any of the three. These are one question's
figures: a second question is the first thing a later run adds, and until then read the table as
where to start, not as a ranking of the models.

**With the vector artifacts.** Measured on 2026-10-27 on a second question (how policymakers'
thinking about Cuba changed since the 1870s), the same two cells were handed Appendix A whole and
the artifacts of §A.1 by path, with no embedder and no helper script, two runs each
(`Planning/C-3-Vectors-Tier-Results-2026-10-27.md`). Every run ran all five of §A.5's operations,
compared the digests first and calibrated against both baselines; two runs of four cited and
quoted a document that no full-text or heading query they ran returns, reached through a
neighbour list; compliance on the 35 items above fell by one or two items in three runs of four
(0.941 to 1.000 against four perfect runs without the appendix), and wall clock and usage did not
rise. So on a question whose vocabulary drifts across the series, hand these cells the artifacts
and this appendix, paste §A.8's addendum into the §12 block, and expect few cited documents to be
reachable no other way: two of the 77 the four collections cited, one in each of two runs, by the
strict reading of [§14.17](#1417-the-second-finding-aid-when-the-vectors-enter-the-pass), where the
sessions claimed five, three of them inside their own chapter-heading scope. §14.17 states the
method the four runs converged on as a rule: where the vector work enters the scoping pass, which
operations are required, and what the memo owes for it. The one rule all four runs missed was
§A.7's last paragraph, the calibration offsets on a cosine the reader sees, which the addendum now
states.

**The steering tier, 2026-10-30**, measured a revision of these vector instructions against this
text, on the same two cells (`Planning/C-3-Steering-Tier-Results-2026-10-30.md`). Each cell had two
runs of this guide's block with the addendum pasted, and Appendix A. Against them ran two runs of a
revised block with a SEMANTIC VECTORS section and a 149-line card in the appendix's place. The
question was about corruption, whose documents seldom sit under a chapter of their own: 37 of the
2,866 that use its main words, about one in 77. With this text the cells obeyed the cosine rule
in 4 of 4 runs, where the 2026-10-27 runs scored 0 of 4, and reached two documents no word search
returns. The revision reached the same two and kept the vectors' vocabulary out of the historian's
text in 4 of 4 runs, where this text did in none. It also lost one more of the 35 items above, so
by the tier's rule it is not adopted and this text stands.

**The reader-facing tier, 2026-10-31**, measured two more revisions against this text on the same
two cells (`Planning/C-3-Reader-Facing-Tier-Results-2026-10-31.md`), on a question about how
policymakers assessed American soft power in East Asia and the Pacific, and the messaging they used.
Each cell had two runs of this text, two of a revised READER-FACING OUTPUT section that ends the
overview with a list of the documents cited, and two of three revised rules: the prefix-on-stem
trap, a zero printed beside a relaxed query that returns rows, and a figure from these rules
re-derived or attributed. The revised section changed the writing in every run: the median sentence
fell from 23 words to 19, and the bottom line's first paragraph stayed within 165 words. But the
reader judge, weighing the evidence first, ranked it above this text in one block of four, and it
lost two more of the 35 items above. One run under the revised rules lost two items. So by the
tier's rule, and on the owner's word ("Follow the rule"), neither was adopted. A rewrite test that
then held the research fixed (`Planning/C-3-Reader-Facing-Rewrite-Test-2026-10-31.md`) found the
revised section's overviews preferred in 7 of 8 pairs, and on the owner's word the revised section
and its template were adopted at v1.40. The three revised rules were not.

**The revision of 2026-11-02 (v1.41)** read the steering review's remaining recommendations
against v1.40 and, on the owner's word (decision 115 of `Planning/Completed/Plan-Of-Record-2026-10-21.md`),
changed the block with no run of its own. The READER-FACING OUTPUT section's ban on a volume and
document id now excepts the history.state.gov URL its Documents cited list requires, which the
harness's scorers already excepted. Its numbers bullet now names a count read in a document, a
count of the method and a comparison as numbers, and says what to do with a number the trace
table lacks: add the row, or take the number out, and say so. In the reader-facing tier the
revised section left one or two numbers a run with no row, against two to eleven under the text
before it, and three of the five it left were counts of the session's own work, the kind the new
words name; whether they bring an overview to none is not measured. No second question has been
run for the table above. The two cells have since been the only ones run, on three more
questions: in the last two tiers Opus at `medium` obeyed all 34 items in each of its four control
runs, in 12 to 15 minutes, and Sonnet at `high` lost one, none, three and one items, in 17 to 28
minutes. Those tiers' judges compared arms within a cell, never one cell with another, so the
ranking above stands as it was measured. At v1.42 the routing table after the block gained a row
for §A.8's addendum, naming the vector artifacts as its surface, outside the block's measured text.

---

## 4. Schema reference

Everything below lives in one SQLite file. Tables fall into four groups: **corpus text**,
**derived structure**, **archival provenance**, and **your own data**.

### 4.1 Identifiers

| Value | Shape | Notes |
|---|---|---|
| `volume_id` | `frus1958-60v07p1`, `frus1861` | The TEI filename without `.xml`. Stable; use it as the join key everywhere. |
| `document_id` | `d12`, `d373a` | The TEI `xml:id`. **Unique only within a volume** — always join on the pair. Letter suffixes exist and are not anomalies. |
| `document_number` | `"12"`, sometimes `NULL` | The printed document number as displayed. Not an identifier; not always present. From index version 81 a chapter that has a page of its own has none: at 80, 30 chapters in six volumes held the number that opens their heading, so `frus1943CairoTehran` `ch7` looked like Document 7. |
| Canonical URL | `https://history.state.gov/historicaldocuments/{volume_id}/{document_id}` | The citation target for any claim. |

`document_cache.rowid` is used internally to join the FTS tables. **Never persist a rowid, export
one, or use one as an identifier across two copies of the database** — it is not stable across a
`VACUUM`, which the app itself runs after bulk volume removal.

### 4.2 Corpus text

**`document_cache`** — one row per document, keyed `(volume_id, document_id)`. The spine of
everything. Not every row is a `<div type="document">`, and not every document's id is `d` and a
number. On a full index at version 70, 6,677 rows in 328 volumes that are not front matter carry an
id that is not `d` and a number (`ch1`, `ch10subch1`, `s05sub04`; 3,152 in 229 volumes at version
69; the same 6,677 at version 71). 647 of them are documents (below). The other 6,030 are of three
kinds: a section that is prose alone; from index version 68, **the text a section prints at its
own level when it also holds documents** — a meeting's list of those present, a treaty's signature
and ratification dates, the statement of a case (1,337 rows in 139 volumes); and from version 70
**a section whose only text of its own is a footnote on its heading**, "For previous
documentation, see…" (3,517 rows in 280 volumes: 2,440 chapters, 783 subchapters and 294
compilations). A row of the second or third kind holds the section's heading and its own text and
none of its documents' text, so a word in a document is never also counted in the section around
it. Version 70 also promotes the prose the index left out — the 45 Notes on U.S. Covert Actions,
the Presidents' annual messages of the 1860s–1890s, the editors' chapter introductions in
`frus1945-50Intel` and eight pieces more, 81 rows — so a Note on U.S. Covert Actions is a
front-matter row of its volume. `is_editorial_note` is 1 on an `editorial-note` section (13 rows at
version 71, 4 of them in front matter) and 0 on the other kinds, and `is_front_matter` follows the
section's kind, so the usual `is_front_matter = 0 AND is_editorial_note = 0` keeps the heading and
own-text rows. A `<back>` appendix div is stored as a document with `is_editorial_note = 0`
(`frus1944v01/appendix`). Reconcile any TEI document count against this table with those classes
named.

**To count documents, keep a row whose id is `d` and a number, or that has a start row in
`page_ranges`** ([§4.3](#43-derived-structure)):

```sql
(dc.document_id GLOB 'd[0-9]*'
 OR EXISTS (SELECT 1 FROM page_ranges p
            WHERE p.volume_id = dc.volume_id AND p.document_id = dc.document_id
              AND p.is_start = 1))
```

At index version 71 this keeps exactly the TEI's 314,616 `<div type="document">`s, matched by id:
none is front matter, and 8,468 are editorial notes, so add `is_editorial_note = 0` for the
306,148 historical documents. Neither half is enough alone. The id test misses 647 documents: all
628 of `frus1958-60v05mSupp`, whose ids carry their chapter's prefix (`bl_d1`, `eta_d1`, `ve_d53`),
and 19 that five 1981–1988 volumes print as appendices (`appendix-A` in `frus1981-88v01`, `appxA`
in `v04`, `appA` in `v05`, `v11` and `v44p1`), Shultz's handwritten notes and a letter from Reagan
to Andropov among them. The start test misses 103 documents that have no start row, 102 of them in
the three volumes published only in part ([§1](#1-what-you-are-working-with)).
`frus1944v01/appendix` passes neither.

| Column | Meaning |
|---|---|
| `header` | The document's title line as printed. |
| `dateline` | The place-and-date line, as printed prose (`"Paris, May 3, 1958"`). Not parsed — use `document_dates`. |
| `source_note` | The editors' source note, verbatim: where the printed document came from. **From index version 81 it is `NULL` where the volume prints only a mark of its own** (`[Translation.]`, `No. 23.`, `Appendix “A”`): in every document of a volume of 1906 or earlier, which print no source notes, and in ten later documents. Through 80, 1,097 such marks were stored as source notes, each with a `document_sources` row. The mark is still in `body_text`. |
| `body_text` | Flattened document text. **Footnotes are included** — see [§7.2](#72-footnotes-are-inside-body_text). |
| `is_editorial_note` | 1 for editorial notes — the editors' own connective prose, not a historical document. From index version 76, 138 rows the TEI tags as editorial notes are printed documents it gives a source note of their own (memoranda, telegrams, letters and minutes, 132 of them in the volumes covering 1932–1954, such as `frus1941-43` d291, Churchill's memorandum of June 15, 1942): they carry that note in `source_note`, 131 their `dateline`, and each a `document_sources` row ([§4.4](#44-archival-provenance)), 114 with a marking. The flag stays 1 on them, since the TEI tags them so; before 76 their three fields were empty. |
| `is_front_matter` | 0 for a document and for a section of the volume's body. Above 0 for front matter, and from index version 81 the value says which sort: **1** for a page the volume's editors wrote (a preface, a list of abbreviations, a press release, a note on covert actions; 978 rows in the full index), **2** for a historical text the volume prints there (a President's message to Congress, the statement of a case; 125 rows in 76 volumes). Before 81 both sorts are 1. So write `= 0` to leave front matter out and `> 0` to keep it alone, and count it with `SUM(is_front_matter > 0)`: `= 1` misses the historical texts, and a plain `SUM` counts each of them twice. |
| `despatch_serial` | The pre-1906 despatch/instruction serial number, where one exists. |
| `document_order` | From index version 76, the row's place in its volume, from 0: the order the volume's file prints its rows in, which every re-index writes. **Order a volume's rows by it, not by `rowid`**: a re-index keeps a row's `rowid`, since the FTS index keys on it, so a document a later index version or a corrected file added has a `rowid` after the rest of its volume, and in a library upgraded in place 361 of the 553 volumes had another `rowid` order than a fresh index of the same files. `NULL` on a volume indexed before 76. |
| `summary_text`, `note_text` | **Yours**, not the corpus. One row per document, not one per note: `note_text` holds **every** note on the document, oldest first, joined by a blank line. See [§7.6](#76-summaries-are-not-sources). |
| `user_tag_ids` | Your tags, as space-joined opaque UUIDs. Resolve them to names through `user_tags` — see [§4.6](#46-your-own-data). |
| `subject_tag_ids` | **Always `NULL`.** Retired feature; the column survives for schema compatibility. |

**`frus_documents`** — the FTS5 index over `document_cache`, tokenizer `porter unicode61`.
Indexed columns: `header`, `dateline`, `source_note`, `body_text`. Identifier and flag columns are
`UNINDEXED` and cannot be matched against. Join it to `document_cache` on `rowid`.

**`frus_documents_vocab`** — an `fts5vocab('frus_documents', 'row')` view giving `(term, doc, cnt)`:
document frequency and total occurrences for every term in the index. Free to query, and the fastest
route to corpus-wide frequency work. Its terms are **stems**, not words — see
[§7.1](#71-the-index-stores-stems-not-words).

**`user_content`** — a second FTS5 index over the same rows, covering `summary_text` and
`note_text` only. Kept separate so your edits never re-tokenize corpus text. Exclude it from corpus
analysis.

### 4.3 Derived structure

**`document_dates`** — keyed `(volume_id, document_id)`.

| Column | Meaning |
|---|---|
| `date_iso` | Start of the document's date range, ISO-8601. `NULL` for undated documents. |
| `date_iso_max` | End of the range. Equal to `date_iso` for single-day documents. |
| `date_precision`, `date_certainty` | Qualifiers where the editors' encoding supplies them; frequently `NULL`. |

Dates come from the editorial `frus:doc-dateTime-min`/`-max` attributes — the *editors'* judgment
about when a document was created, which for undated memoranda is an inference. Every
`<div type="document">` carries one, so at index version 71 no document has a `NULL` `date_iso`:
the 1,187 rows outside front matter that do are all sections (§4.2). A `NULL` is a section with no
date of its own, not a document the editors could not date, and whether a document *prints* a
date is a question for the TEI. Measure it on your copy rather than assuming (see
[§6.4](#64-time-series-with-an-honest-denominator)).

A section's row — a division's own text, a heading's footnote (§4.2) — prints a date of its own
only where its text does. From index version 70 such a row with none is dated by the **span of the
documents its section holds**: `date_iso` the earliest, `date_iso_max` the latest, `date_precision`
the coarser of the two end documents', and `date_certainty` `range`, or `exact` where the span is
one day (a meeting's list of those present). A section holding no dated document stays undated.
So a chapter's row can span years, and a time series over `document_dates` that does not exclude
section rows counts a chapter once at its first day; the usual
`is_front_matter = 0 AND is_editorial_note = 0` does not exclude them, so join `document_cache` and
keep [§4.2](#42-corpus-text)'s document predicate where you mean documents.

An editorial-note div (`is_editorial_note = 1`) is dated to the **opening of the span it narrates**:
a 1951 note on the Torquay Round carries `date_iso` 1948-07-02. Exclude editorial notes from any
first-appearance table, or read `date_iso_max` beside `date_iso`.

**`cross_references`** — one row per `<ref>` from one document to another.

| Column | Meaning |
|---|---|
| `source_volume_id`, `source_document_id` | The citing document. |
| `target_volume_id`, `target_document_id` | The cited document. `target_volume_id` is `NULL` for same-volume references in some encodings — handle it. From index version 66, an **empty** `target_document_id` is a reference to a whole volume (`target_volume_id`), not to a document: keep it out of any per-document count. From the same version a reference to a footnote names the document that holds the note, and a web or mail address is not stored. From index version 71 a reference to a printed page of **another** volume (`frus1955-57v17#pg_313`, how the volumes covering 1960 and earlier cite one another) names the document on that page where the reference is a single page or a range lying within one document, resolved from the bundled `cited-page-map.json` whether or not the cited volume is indexed; a page cited with "ff." or a range across documents keeps its page anchor (`pg_313`), as a page of the same volume that names no document always has, so keep a `target_document_id NOT GLOB 'pg_*'` predicate wherever you mean documents. |
| `is_broken` | 1 when corpus-wide validation found the target unresolvable. **Filter these out of every count.** |
| `reference_type` | `footnote` or `editorialNote`. **Do not trust this to separate body text from footnotes** — see [§7.3](#73-reference_type-defaults-body-references-to-footnote). |
| `context` | Truncated surrounding text, useful for reading an edge rather than counting it. |
| `cited_page_id` | From index version 76: on a row the index resolved from a printed page to one document, the page the reference cited, `pg_N`, in `target_volume_id`'s volume where that is set, else the citing volume. `NULL` on every other row, a reference left on its page anchor among them. |
| `page_resolution` | From index version 76: how that row's document was chosen. `one`: the page names one document. `range`: a range in another volume whose two end pages name the same one. `number`, `day`: the page names several, and the reference's note names this one's printed number or its day. `first`: the page names several and the note names none of them, or the reference sits in no note, so the index took the first, the one at the top of the page. **Only `first` is the index's choice rather than the editors'**: leave it out, or say so, wherever a count means what the editors cited. `NULL` where `cited_page_id` is. |

**`page_ranges`** — one row per page break inside a document, and, from index version 61, one
more per document with `is_start = 1`: the page it begins on, which is the last page break before
its first printed text. That break often sits between two documents, where it is no document's own.
Only a document or an editorial note has a start row; a prose section the index also holds as a
document — a chapter that is only a cross-reference, a list of errata — has its own breaks and no
start. So has the row for a section's own text (version 68), and it keeps only the breaks its own
text follows: a break between two of the section's documents is the page the next document begins
on, and is no row of the section's. A row for a heading's footnote alone (version 70) has no break
of its own at all. `page_number_type` is one of `arabic`, `roman`, `prefixed`, `unparseable` and, from index
version 63, `other-pagination`; `page_number_int` is populated for `arabic`, `roman` and
`other-pagination`, and a page printed as `[31]` is `arabic` 31 when its break's
id is `pg_31` or `pg_031` (one of a separately paginated section, `pg-seq-3`, stays
`unparseable`). From index version 77 a break that prints a misprint and the editors' reading of it,
`254 [524]`, is `arabic` 524 with that `page_number_raw` when its id is `pg_524` (four breaks in the
553 catalogue volumes: `frus1895p1`, `frus1934v02`, `frus1938v05`, `frus1951v02`); before 77 its rows
were `unparseable`. **`other-pagination` is a page of a second numbering the volume prints beside its
own** — a digit break whose id is a `pg-seq` id, as in `frus1871`'s second sequence and the
President's messages of `frus1862` and `frus1865p1` — and it is not that page of the volume: before
version 63 those rows were `arabic` and made the message an answer for a page another document is
printed on. Keep the `page_number_type = 'arabic'` predicate on anything that reads the volume's
own pages. Version 63 also stopped indexing a compilation, chapter or subchapter that holds only a
heading and the sections under it (162 across 75 volumes), so those ids have no row here or in
`document_cache` on a current index.
A page break **between two divisions** that are not documents, such as the break before a
volume's Preface or its Index, is in no row here; from index version 76 it is in
`division_start_pages`, below.
`section_id` is the document's own id on every row, so it groups nothing. `MIN`/`MAX` over `arabic`
gives the pages a document is printed on, from the page it begins on; add `is_start = 0` for its
own breaks alone. Where page numbers restart — the E-volumes that number pages per document,
`frus1981-88v16`, the five microfiche supplements — the same number belongs to many documents, and
a start row can carry the previous document's numbering: the app reads a start there only when it
is page 1.

**`division_start_pages`** — from index version 76, the page each division with an `xml:id` begins
on, other than a document's and an editorial note's, whose start is a `page_ranges` row: the front
matter (`preface`, `sources`, `terms`, `persons`), the table of contents, a chapter or compilation, and
the back matter (`index`). `(volume_id, division_id)` → `division_order` (the order the divisions
open in), and the page numbered as `page_ranges` numbers one: `page_number_type`, `page_number_int`,
`page_number_raw`. So `frus1961-63v06`'s Contents links to its Preface as `#pg_III` and to its Index
as `#pg_315`, and those pages are rows here (`roman` 3, `preface`; `arabic` 315, `index`) and in no
`page_ranges` row. A table of its own so that no page citation reads a division as a document: keep
reading pages of documents from `page_ranges`. On a full index at 76: 24,009 rows in 552 volumes.

**`page_break_holders`** — from index version 77 (#2075), what holds each page break `page_ranges`
cannot name by its number: a break inside a division with an `xml:id` and outside every document and
editorial note whose page prints something and no `page_ranges` row names — the Index's pages after
its first, a list of sources or abbreviations past its first, the table of contents — held by the
innermost such division; and a plate's break inside a document, whose `@n` names no page (`[Chart
1]`, `[Map 2]`), held by the document. `(volume_id, break_order)` → `page_id` (the break's `xml:id`),
`holder_id`, and the page as `page_ranges` numbers one. A blank page, a break the next break follows
with nothing printed between, is in no row, nor is a break no division with an id holds, nor one on a
page a document is printed on, which `page_ranges` answers. So `frus1951v04p2`'s `pg_1875` is a row
(`arabic` 1875, `index`), and so is `frus1943CairoTehran`'s `pg-seq-299-chart-1` (`unparseable`,
`d225`). The app opens a page link from `page_ranges` first, then `division_start_pages`, then the
first row here for the page's number, or the row for the link's anchor where it names a break by its
id. On a full index at 77: 24,137 rows in 538 volumes, 314 of them a break with no number.

**`persons`** — the per-volume persons list: `(volume_id, ref)` → `name`, `description`, `role`,
`start_year`, `end_year`. The `ref` is a TEI `xml:id` and is meaningful **only inside its volume**.
From index version 74 a back-of-book index of persons is not read as a list of them: `frus1941-43`
prints one, which the TEI gives a persons list's `xml:id`, and before 74 six of its entries were
rows here, keyed by their text since none has an id. At 74 the volume has none, and
`volume_structures` gives that division the kind `index`.

**`person_mentions`** — `(volume_id, document_id, person_ref)`, one row per tagged mention. From
index version 67 a row may also come from the document's own list of the people it mentions (its
`@ana`), which is how 1981–88 vol. XVI tags them: that volume had no rows before 67. From version
68 a person tagged in a section's own text is a mention on the section's row (4,461 rows in 358
sections), most of them in the lists of those present at the wartime conferences: a person who
attended a meeting and is named nowhere in its minutes had no mention there before. From version
70 the people a heading's footnote tags, and those the Notes on U.S. Covert Actions and the other
prose sections name, are mentions on those rows too (379 mentions).

**`person_rollup`, `person_rollup_member`** — the cross-volume identity layer. `person_rollup_member`
maps a volume-local `(volume_id, ref)` to a `rollup_id`; `person_rollup` carries the canonical name,
role, era, volume count, and — where the bundled Office of the Historian authority crosswalk reaches
the cluster — `authority_id` and `viaf_id`. This is **clustering, not ground truth**; see
[§7.5](#75-person-identity-is-clustered-with-a-deliberate-under-merge-bias).
Its `description` and `role` are **one volume's words, chosen by a vote**: each volume votes for the office
it gives, weighted by the square root of its documents that name the person, and the winner is stored as
most volumes word it. It's the office the indexed volumes know the person by, not a biography: for what a
person was at a document's date, read that volume's own row in `persons`. An index from version 1.1.1 of the
app or earlier holds the first description by the alphabet instead (Kennedy's is *Democratic Senator from
Massachusetts*).

**`person_cluster_candidate`** — pairs the clusterer declined to merge. Never applied automatically.
A useful sanity check when a person's counts look low.

**`terms`** — per-volume glossary entries (abbreviations and their definitions). From index version 76
one row per spelling: an entry the list prints with two spellings or more, as `HAD or HD, Henry A.
Dunlap`, has a row for each under its own `ref`, each with the definition printed after the last.
Before 76 it had one, under its last `ref` with its first spelling and the others in its definition,
so a link to another spelling found no row. 66,426 rows on a full index of the 553 catalogue volumes.

**`term_mentions`** — from index version 76, `(volume_id, document_id, term_ref, parts)`: the terms
of its volume's list a document links, one row per document and term however often it links it,
written as `person_mentions` is from the document's `<gloss>` links and, for 1981–88 vol. XVI, from
the terms its documents name on their own `@ana`. `parts` says where the document links the term,
as flags OR'd together: 1 its text, 2 its heading, 4 a footnote, 8 its source note and anything
inside it, 16 its `@ana`, which prints nothing. A note on the heading counts as the note, so from
1955, where the source note is a footnote on the heading, a term in it is 8, not 2. Test a flag
with `&`: `parts & 8` is a term the source note links, and `parts & 19 = 0` one linked only in
notes. Join it to `terms` on `(volume_id, term_ref = ref)` for the definition. On a full index of
the 553 catalogue volumes at version 76: 498,757 rows for 113,714 documents in 312 volumes, a
quarter of them (124,616) linked only in notes; every row names a term its volume's `terms` holds, so
the join drops none. Before 76 the table is empty.

**`volume_structures`** — one JSON blob per volume describing its section tree. Parse it in the
client; don't try to query into it with SQL string functions. From index version 75 the row also
names the file the volume was indexed from: `file_blob_sha1`, the git blob SHA-1 of the TEI file's
bytes, which is the hash GitHub reports for that file in the corpus repository and `git hash-object`
gives for a copy of it, and `file_size_bytes`, their length. So `SELECT volume_id, file_blob_sha1
FROM volume_structures` names the exact files a copy was made from, and a TEI file on your disk is
the one a volume was indexed from when its blob SHA-1 is the row's. A volume indexed before 75 has
`NULL` in both, and an index older than 75 has neither column. The row is the last thing a volume's
indexing writes, so a volume with documents and no row was cut short, and its file record, like its
outline, is missing rather than stale.

### 4.4 Archival provenance

This is the part of the schema most worth understanding, and the part where a careless join produces
the most confident nonsense.

**`document_sources`** — **one row per document**, keyed `(volume_id, document_id)`: the parsed form
of the editors' source note. This answers *where the printed document came from*.

| Column | Meaning |
|---|---|
| `repository` | `Department of State`, `National Archives`, a presidential library, `Central Intelligence Agency`, … The vocabulary is closed (at index version 81: Department of State 212,062 · National Archives 10,173 · Nixon 8,382 · Johnson 4,895 · …); it has **no Commerce value**, so a repository the parser does not recognise falls to `raw_text`/`series_name`, not to a new label. |
| `record_group` | NARA record group number, where asserted — bare (`59`), **and it was spelled two ways in this one column until #1239.** An index written by an earlier build stores both, so a bare `GROUP BY record_group` splits a record group in half. Measured 2026-09-06 before the fix: `RG-59` 206,766 rows against a bare `59` 11,907, and `RG-84` 487 against `84` 148 — only those two of 34 record groups were dual-spelled, but RG 59 alone is 218,673 of the 223,372 rows carrying one, so the trap fired on almost every row. `volume_sources.record_group` was always bare, so a join between the two tables on the raw spelling dropped all 206,766 prefixed rows. **Since #1239 the write is normalised, an idempotent UPDATE strips the prefix when the database is opened, and the index version is bumped so a re-parse rewrites every row — but the heal runs at OPEN, so a copy of a database that has not been opened by a current build still holds both.** Normalise anyway if you did not write the file you are reading (`REPLACE(record_group, 'RG-', '')`); it costs nothing on a healed index. |
| `lot_file`, `lot_file_norm` | Lot file as cited, and its canonical compact key (`64D199`) for joining. |
| `series_name` | Series or file designation as parsed. |
| `decimal_class` | Central-file class key (`751.00`, `POL 27 ARAB-ISR`), canonicalized. The schedule was **renumbered in 1950** (the artifact's own `provenance` string says so): class 4 is *Claims* before and *U.S. trade* after; class 6 is *Commerce* before and bilateral *political relations* after (`611.41: U.S.-U.K. relations` in the editors' own gloss; `611.31` is U.S.–Venezuela commerce after 1950); country numbers move too. A prefix is a false friend across 1950-01-01 — bound every `decimal_class` family by `document_dates.date_iso` at that date, publish the two halves as two sets, and print the predicate beside the count. Measured on the working scope: `411.*` = 327 documents in 46 volumes after, 259 in 29 before (44% of the undated union are claims cases). Country numbers carry a **letter** for dependencies and derived states (`41D` Ireland, `11B` Philippines) and the corpus writes punctuation variants (`611.37.31`, `611.60c.31`): never let the schedule's shape decide the predicate — `GLOB '611.[0-9][0-9]31'` looks like the careful choice and silently drops Ireland (20 documents) and the Philippines (12), while `LIKE '611.%31'` admits the renumbered post-1950 class. Use the date. And `document_sources` stores the letter in upper case (`60F`) where `decimal-class-labels.json` keys it lower (`60f`); one thread's "all bare" claim was a case-sensitive lookup. |
| `job_number_norm` | Normalized CIA Job number. |
| `classification` | Classification/handling markings (`Secret; Nodis`): the source note's marking sentence, its second sentence when that reads as a marking, and, **from index version 73**, the first later sentence that does, where a stop inside the citation (`U.S.`, `Vol. I.`, an initial) or a remark opening with a digit (`Secret. 2 pp.`) kept the marking out of the second; and, **from index version 72**, where the note prints none, the marking the document prints in its opener above the dateline (`Secret; Priority`), which is where most volumes covering 1946–1954 and the wartime conference volumes print it. Measured over the 553 catalogue volumes at corpus `6170e4b32`: 114,130 rows carry one at 73 and 105,265 at 72; 44,746 of them are in the volumes covering 1932–1954, where version 71 stored 1,422. Version 73 adds 8,865 notes in 218 volumes, 8,619 of them in the volumes from 1955 on. An index written before 72 holds none of the opener's markings, so a count over the 1932–1954 volumes from an older index reads near zero; one written before 73 misses about one marking in eight in the volumes from 1955 on. **From index version 76** the 138 documents the TEI tags as editorial notes and gives a source note of their own have a row here ([§4.2](#42-corpus-text)), 114 of them with a marking, so 114,244 rows carry one. Check the index version before reading one. |
| `citation_era` | **The citation *form*, not a date.** See below. |
| `raw_text` | The source note as printed — your fallback when the parse is thin. It is also where the printed source note's misprints live: a singleton class key beside a large neighbour (`611.8331/139` beside `611.3331`, `611.2031`/`611.2631` beside `611.2531`) is a suspect, and the document header decides. |

`citation_era` takes one of: `decimal`, `subject_numeric`, `cfpf`, `lot_file`, `structured`,
`foreign`, `published`, `named_series`, `unrecognized`. These describe *how the citation is shaped*,
which correlates with period but does not encode it. `structured` in particular covers NARA
collections, presidential libraries, and CIA Job citations alike. Never group by it and label the
axis "era."

**From index version 81 a document is filed by where its source note begins.** A note opens with where
the printed text is and can go on to where copies are. Through 80 the rules for the CIA, the Central
Foreign Policy File and the National Archives searched the whole note, so `frus1964-68v19` d513, which
opens *Johnson Library, President’s Appointment File*, was a Central Files row. 1,487 documents in 198
volumes have another `repository` than at 80, 1,038 of them a presidential library's, and 1,114 more keep
their archive and show the series, the lot or the box of their own citation where a later remark's stood.
Four smaller things changed with it:

- `lot_file_norm` ends where the lot's own number ends (`64D563`, which 80 also stored as
  `64D563FILESOFTHEPOLICYPLANNINGSTAFF`), and a lot printed after *No.* is read (`Lot File No. 122`).
- A lot's `record_group` is the one its citation prints: ten rows in 330, 383 or 84 were 59 at 80.
- `series_name` is empty on a lot whose file was only the word *File*, *Files* or *Folder* (564 rows).
- A `cfpf` row's `series_name` has its own film number, in one form (`CFPF D750190–1087`), or none; 23 rows
  held the number of a telegram that a remark cites.

So don't compare a count by `repository` or by lot across 80 and 81.

`subject_numeric` (index v65, #1543) is a Subject-Numeric File citation (February 1963–1973) in
either wording, Department-led or National-Archives-led; its `repository` and `series_name` are
stored as before. `decimal` likewise covers a decimal file number cited through the National
Archives. So a `subject_numeric` or `decimal` row may carry `repository = 'National Archives'` and a
block's name (`Central Files 1970–73`) in `series_name` where a Department-led row carries the file
number: read the designation from `decimal_class`. The form is read from the citation, never from
the document's date.

**From index version 69, `decimal_class` holds the class of 9,381 of the 9,443 `subject_numeric`
rows** (6,830 at version 68), on 1,929 keys. Three things changed, and each matters to a query:

- **A file cited with no subject number has a class** (`POL US-USSR`, `AID (US) INDIA`; 303 keys in
  1,498 rows). The 1963 handbook lets an office file under the primary subject alone and arrange
  the papers by country. Such a key has no digit after its category, with its commodity
  (`INCO-WOOL`) or agency (`AID (US)`) where it has one, and its family is that head alone: 30
  heads, `POL` the largest at 1,242 rows. **`decimal_class LIKE 'POL %'` is every POL file, 6,352
  rows.** For the files with no number add `AND decimal_class NOT GLOB 'POL [0-9(]*'`, which is
  the app's own rule (`IndexingPipeline.classFamilyClause`).
- **A key is spelled one way whatever the citation printed**: capitals, an ASCII hyphen, no space
  beside it (`POL 32-1 INDIA-PAK` for `POL 32–1 INDIA- PAK`), no stops (`DEF 19-8 US-IRAN`), a
  post in parentheses after a space (`DEF 18-3 USSR (MO)`). 178 keys that had lost a dash a space
  followed have it back, so a key copied from a version-68 index may need it (`POL 27 INDIA PAK`
  is `POL 27 INDIA-PAK`).
- **The 62 rows with no class** print a block of years alone, or something the app does not read
  as a designation; `raw_text` has what they print.

One file, cited through the Department and through the National Archives, has one key: 271 files
are cited both ways. `volume_sources.decimal_class` gains 172 rows by the same reading (a
designation printed in capitals in a volume's own list of sources).

**From index version 77, `decimal_class` holds the class of about 3,000 more decimal notes, in one
spelling** (#2079, the plan of record's decisions 331 to 343), each read as the spelling beside it
already was: a qualifier glued to the class (`811.20200(D)/2–546` is `811.20200`, as `811.20200 (D)`
always was), a colon after the class (`711.91: Telegram`), a bare *File* or a doubled *No.* before the
number (`File No. No. 763.72112/9430`), a class spaced after its dot (`795B. 5` is `795B.5`), a dotless
class before a file's name (`710 Consultation 3/16a` is `710.Consultation`, `026 China/8–1747`), a
class joined to a hyphenated word (`711.0012Anti-War/104`), a letter spaced or glued on (`851 G.00` is
`851G.00`), a space inside the subdivision (`500.A15 a 1/–` is `500.A15A1`, where 76 stored `500.A15`),
a comma, colon, space or slash for the dot, and a dash for the item's slash. A labelled three-digit
number is a class from the volumes of 1912 (`File No. 195/82`). **Class 123 is one key per officer**,
by code or name (`123 P 14/48a` is `123.P14`; `123 Stuart, J. Leighton`), and a private person's file
is keyed by name (`130 Petrides, Basil`), so `decimal_class LIKE '123 %' OR decimal_class LIKE
'123.%'` is every officer's file.
**Every dotted class has one spelling**: a lone class letter in capitals (`760D.61`, never `760d.61`),
a one-letter qualifier joined (`462.00R`, never `462.00-R`), two or more letters after a dash
(`740.0011-EW`), no stray full stop (`740.00119`), and from 81 a file's letter and number joined (`800.51W89`). At 76 one file could sit under two or three keys;
group on the column as it stands. `external_citations.decimal_class` is spelled the same way. **From index
version 80 a source note's qualifier is part of the class, in initials or in words**, as a footnote's has been
from 79: `740.0011 P. W./79` is `740.0011-PW` (79 stored `740.0011P`), and the four files the corpus prints both
ways, European War, Pacific War, Moral Embargo and European Advisory Commission, are keyed by their initials
(`740.0011 European War 1939/10905` is `740.0011-EW`, where 79 stored `740.0011`). At 80, 7,093 documents in 85
volumes have another key than at 79, 6,839 of them from the bare class: `740.0011` held 3,990 documents at 79 and
411 at 80. **From index version 81 a file's letter and number are part of the class, however FRUS spaces them**:
`800.51 W 89 France/507` is `800.51W89` (80 stored `800.51W`), and `352.1153 St 2/1` is `352.1153St2` (80 stored
`352.1153`). 2,671 documents in 86 volumes have another key so than at 80, most of them in the volumes for
1921 to 1928, which print nearly every such number with spaces.
81 also reads the initials 80 left in 246 documents of 46 volumes: `740.0011 E.W/2–745` is `740.0011-EW`, and
`811.20 (D) E.D.B./854` is `811.20-EDB`.
Check both indexes' versions before you compare a file's count across them. **Two
readings are never stored**, since the column is the Department's decimal file and neither is: the
Paris Peace Conference's own file (`record_group = '256'`, `Paris Peace Conf. 184.01102/146`, the
American Commission's scheme, whose numbers are often the Department's) and the Numerical File's case
numbers of 1906–1910 (`File No. 4478/1.`); read both from `series_name`. So a `citation_era =
'decimal'` row with no class is rare at 77: 4,210 of 190,901 (7,149 of 190,813 at 76), the 2,429 case
numbers, the Commission's 1,585 and 196 misprints and notes with nothing to read. `raw_text` has what
they print.

**`external_citations`** — **many rows per document**, keyed
`(volume_id, document_id, note_ordinal, citation_index)`: archival material the editors *cited in a
footnote*, largely things FRUS did not print.
**`note_ordinal` is not the footnote number on the page, and `note_label` is** (#1322, index v53).
The ordinal is a reading position among the notes the harvest keeps, counted from zero, and that
walk drops the document's own source note — which post-1945 volumes print as footnote 1 — so
`note_ordinal + 1` is reliably one low there. Measured over the corpus it equals the printed number
for 92,275 of 469,188 body notes: 386 volumes number chapter-continuously or restart inside an
attachment, 11,125 notes print a symbol (`*`, `†`) rather than a digit, and 55 print nothing. Quote
`note_label` when citing a footnote, and treat it as what the page shows rather than as an
identifier — 6,912 documents repeat a label among their own body notes, so it does not identify a
note. `note_label` is NULL when the volume printed no number, and also in any row written before
v53 and not yet re-parsed.
Three structural facts, measured on the 2026-08-31 build. **The table begins at 1910-12-06**: it has
no row on any document dated earlier, so for the 43,156 non-apparatus documents dated 1860–1909
(13.7% of the 315,827 documents outside front matter) the pointed-at channel is empty by
construction, not by finding — a nineteenth-century question has one channel, and any ranking
built on this table has no nineteenth-century volume in it. **`raw_text` is the parsed anchor
fragment** (mean 50.8 characters — `822.154/375`, `Lot 57D284, Box 111`), not the footnote sentence:
`LIKE '%Department of Commerce%'` over it measures the parser's fragment and returns 0 where the TEI
footnotes carry the name 254 times; for an institution named in footnotes, parse `<note>` in the
TEI. And **the table is a grammar, not a transcript**: it captures lot, presidential-library and
central-file anchors only. **Since version 76 the central files are the Department's after 1963 as well
(decision 191).** A Subject-Numeric file (`POL 27 VIET S`) is a `centralFileClass` row like a decimal one,
its designator in `decimal_class` (a digit opens a decimal number, letters a designator), where the
footnote's clause names the Central Files or its `Ibid.` inherits them: 7,075 rows on a full index, 3,052
of them inherited, in 93 volumes. The Central Foreign Policy File, the Department's file from 1973, is
`anchor = 'centralForeignPolicyFile'`, `repository` 'Department of State', `collection` NULL, its film
number (`D780382–0612`, `P850056–2302`) in `file_id`: 8,313 rows, 426 inherited, 7,569 with a film
number, in 62 volumes. A Federal Records Center accession, a bare `RG 40`, or a subject-numeric key
the footnote places in no repository, in the White House Central Files or under a lead no source note
is read by (3,826 refused corpus-wide on the bundled index regenerated for version 76, against 7,849,
every one, before it) is not a row: `SUM(raw_text LIKE '%RG 40%')` = 0 against 13 `RG 40` footnote
occurrences in the TEI. Nor is a designation with no number (`Central Files, POL US–USSR`), which the
class grammar does not read in a footnote. A zero in this channel for a record group, an accession or a
subject-numeric file is a grammar limit, not an absence.

**It reads footnotes alone, so what an editorial note cites isn't in it.** An editorial note names the
files behind it in its own text, usually in parentheses. The one at `frus1958-60v12` d205 has
`(Department of State, NEA Files: Lot 61 D 43, Baghdad)`. A full index at version 81 has 8,476 editorial
notes outside front matter. Of those, 4,404 name an archival file by an exact form (a decimal or
Subject-Numeric number, the Central Foreign Policy File, a lot, a record group, a library), and 4,377 of
the 4,404 have no row here. Search their text instead:

```sql
SELECT volume_id, document_id, header, body_text
FROM document_cache
WHERE is_editorial_note = 1 AND is_front_matter = 0
  AND (body_text GLOB '*Lot [0-9MF]*' OR body_text GLOB '*Central F*'
       OR body_text GLOB '*Library*' OR body_text GLOB '*National Archives*'
       OR body_text GLOB '*RG [0-9]*'
       OR body_text GLOB '*[0-9][0-9][0-9]*.[0-9][0-9]*/[0-9]*');
```

On that index it finds 4,771 notes in under a second: all of the 4,404, and 367 that name a file some
other way. Forty of them, drawn at random, all cite one. [§12](#12-a-house-rules-block-to-paste-into-your-agent)'s
block has the same search. Keep `GLOB`, which minds capitals: with `LIKE`, *a lot of* is a lot file.
And read a note before you count it. Its citation often says where the record it quotes or summarizes is
kept, so these aren't all documents that FRUS left out. `research_documents` has no editorial notes, so
this search needs `document_cache`.

**These two tables must never be blended into one provenance count.** A `document_sources` row says
a document *came from* an archive. An `external_citations` row says an editor *mentioned* one. The
app keeps them in separate tables precisely so the blend is structurally impossible rather than
merely discouraged, and rows that once conflated them were deleted from `document_sources`. If your
agent produces "documents from the Kennedy Library" by unioning them, the number is wrong.

**`volume_sources`** — the volume's own front-matter Sources section, as an ordered outline
(`entry_text`, `kind`, `depth`, `is_heading`, `sort_order`, `note`, keyed
`(volume_id, sort_order)`), each entry carrying a source note's parsed keys, plus the raw
`job_number` (`repository`, `record_group`, `lot_file`, `lot_file_norm`, `series_name`,
`decimal_class`, `job_number`, `job_number_norm`). This is a *finding aid* — what the editors say
they consulted — not a per-document assertion. Volume-grain, never document-grain. It is also the
editors' own gloss table for filing keys — 5,424 of 32,832 rows carry a `decimal_class` at index
version 81; 794 distinct class glosses in 44 volumes (`411.: U.S. trade`, `411.4141: U.S. trade relations with the
United Kingdom`,
`frus1958-60v04`) — and for a 1950–63 key it is a second witness to the **subject**. Until 1.73 it was the
only one for most: `decimal-class-labels.json` now says what nearly every 1950–63 key that FRUS cites is
about (`795.00`, *Korea — Political affairs*; `396.1-GE`, *International conferences at Geneva*), but names no country for a
class-3 key or one under a schedule's `subjectHeads`, whose name isn't a country's (§14.11). 102 keys had two meanings (`renumbered`,
§14.11), and the year a document was filed in says which it has. Do not confuse it
with the bundled `volume-sources-index.json` (§14.11), which holds the *resolved collections* (2,400
rows, 252 volumes) and none of these glosses; an agent given only the JSON will report the glosses
absent. A volume's list of published works is `kind = 'bibliography'`, which carries no keys. Through 80, 175 such rows in
14 volumes were stored as archival entries, 107 of them with the repository of the collection above them, and 30 more as
prose; 81 stores them as `bibliography`.

### 4.5 Subjects

**`document_subject_refs`** — `(volume_id, document_id, subject)`, where `subject` is an **integer
position** in a vocabulary that lives outside the database. **`document_subjects`** is the same idea
folded to 106 coarser `(category, subcategory)` buckets — and **the two integers index different
vocabularies and are not interchangeable**: `subject` is a position in the subject vocabulary,
`bucket` a position in the sorted list of distinct `(category, subcategory)` pairs, resolved
through `DocumentSubjectStore`'s separate `bucketVocabulary`. Neither is interpretable in SQL alone;
[§5](#5-resolving-the-coded-columns) shows how to resolve them, and
[§7.7](#77-subject-tags-are-recall-oriented-candidates) explains what they are worth.

### 4.6 Your own data

§4's opening names four groups and this is the fourth. Two columns on `document_cache` hold your
writing — `summary_text` and `note_text`, both covered by [§7.6](#76-summaries-are-not-sources) —
and one small table resolves your tags.

**`user_tags`** — `(tag_id TEXT PRIMARY KEY, name TEXT NOT NULL)`. `document_cache.user_tag_ids`
holds space-joined SwiftData UUIDs; this table gives them the names you chose. Ids are written as
uppercase `UUID` strings by both producers, so they join without normalization. The app itself never
queries this table — it exists so that something reading the index directly can.

The join is space-delimited containment, not equality, because the ids share one column. This is the
app's own form:

```sql
SELECT ut.name,
       COUNT(DISTINCT dc.volume_id || '/' || dc.document_id) AS docs
FROM user_tags ut
JOIN document_cache dc
  ON (' ' || dc.user_tag_ids || ' ') LIKE ('% ' || ut.tag_id || ' %')
WHERE dc.user_tag_ids IS NOT NULL AND dc.user_tag_ids <> ''
GROUP BY ut.tag_id
ORDER BY docs DESC;
```

`COUNT(DISTINCT …)` rather than `COUNT(*)` is load-bearing: a document's tag string can repeat an id,
and on the author's own store 14 of 67 tagged rows do.

Three properties worth knowing before you build on it:

- **It is a mirror, refreshed at app launch.** The authority is the app's synced tag model. A tag you
  rename during a session reads under its old name until the app restarts, so a name from this table
  is as fresh as your last launch, not as fresh as your last edit.
- **It carries every tag, including ones assigned to no document.** That is deliberate — "what
  vocabulary does this researcher use" is a question unused tags answer — so a row here is not
  evidence that anything is tagged with it.
- **It is your writing, not the corpus.** Everything [§7.6](#76-summaries-are-not-sources) says about
  summaries applies: exclude it from anything whose output becomes evidence, and see
  [§11](#11-safety-privacy-and-what-leaves-your-machine) for stripping it from a copy.

### 4.7 What the app's export adds

Four objects exist only in a copy made by **Settings ▸ System ▸ Data & Recovery ▸ Export Research
Database…** ([§2](#or-let-the-app-do-it)). They are not in the live index and not in a copy you made
with `.backup`, so a query written against them is a query that will not run on a hand-made file.

**`research_provenance`** — `(key TEXT PRIMARY KEY, value TEXT)`. What this copy is:

| Key | |
|---|---|
| `exported_at` | When the copy was taken. |
| `my_writing_included` | `1` or `0`. **The row the table exists for**: nothing else distinguishes a stripped copy from an unstripped one, because a stripped column reads NULL and so does a document you never annotated. |
| `app_version`, `app_build` | |
| `installed_index_version`, `current_index_version` | [§13](#13-recording-a-run-so-it-can-be-reproduced)'s pair. Unequal means a re-index was pending, so extraction may differ between rows. |
| `installed_fts_schema_version`, `current_fts_schema_version` | The second stamp, which independently triggers a rebuild. |
| `semantic_provenance_digest` | The vectors' pin, or SQL `NULL` if they were not loaded. The key is always present, so NULL means *unloaded* rather than *older export*. |
| `documentation` | A URL to this guide. |

It deliberately does **not** carry §13's two lists — the indexed volumes and the subject-vocabulary
digests. Both are answerable from the rows beside them (`SELECT DISTINCT volume_id FROM
document_cache`; `SELECT DISTINCT digest FROM document_subject_volumes`), and a stored second copy is
a second place for them to disagree. The clipboard record carries them because a clipboard has no
rows to ask.

**Three views** turn four house rules from things to remember into things that are true:

| View | What it is |
|---|---|
| `research_documents` | `document_cache` minus front matter, editorial notes and suppressed volumes — and **without** `summary_text`, `note_text` or `subject_tag_ids`. A view has no `rowid`, so `SELECT rowid FROM research_documents` is an error rather than a plausible identifier. |
| `research_cross_references` | `cross_references` minus `is_broken = 1`. Only that: it does not apply the edition fold, because no rule asks it to. |
| `research_suppressed_volumes` | The first editions this copy is folding, and nothing else. |

The fold is **computed against this copy**, not hard-coded: a first edition is suppressed only where
its second edition is also present here. `frus1977-80v09Ed2` ships with no first edition and has
nothing to fold; a first edition you downloaded without its `Ed2` survives. Read
`research_suppressed_volumes` and report it — [§14.9](#149-where-the-corpus-double-counts-itself)
explains why the choice is not neutral. A copy whose view names an `Ed2` was exported by an earlier
build, which folded the second editions as this guide did until v1.44: there, count from
`document_cache` with §12's exclusions and its fold.

Nothing here is hidden. `SELECT sql FROM sqlite_master WHERE type='view'` prints the exact exclusion
clause you are working under, which is the only reason it is safe to work under one.

---

## 5. Resolving the coded columns

Three things an agent cannot get from the database alone, because they are keyed to bundled JSON
resources inside the app.

**Subjects.** `document_subject_refs.subject` is an index into the `vocab` array of
`document-subject-index.json`, shipped in the app bundle at
`/Applications/FRUS Explorer.app/Contents/Resources/document-subject-index.json`. Each entry carries
`c` (category), `s` (subcategory), `n` (name), `r` (ref slug), `df` (corpus document frequency). The
simplest reliable approach is a SQLite user-defined function:

```python
import json, sqlite3
vocab = json.load(open("document-subject-index.json"))["vocab"]
db = sqlite3.connect("file:frus-copy.db?mode=ro", uri=True)
db.create_function("subject_name",     1, lambda i: vocab[i]["n"] if 0 <= i < len(vocab) else None)
db.create_function("subject_category", 1, lambda i: vocab[i]["c"] if 0 <= i < len(vocab) else None)

db.execute("""
  SELECT subject_category(subject) AS category,
         subject_name(subject)     AS subject,
         COUNT(*)                  AS docs
  FROM document_subject_refs
  GROUP BY subject
  ORDER BY docs DESC
  LIMIT 25
""").fetchall()
```

The vocabulary is versioned: `document_subject_volumes.digest` records the fingerprint the stored
integers were written against. If you resolve against a differently-versioned JSON, every label is
subtly wrong. Copy the JSON out of the same app build that wrote the index.

**Volume metadata.** Coverage dates, titles, subseries, and editors are not in the database at all;
they live in `manifest.json` in the same Resources directory. Any analysis that groups by decade,
era, or subseries needs it. Load it as a table:

```python
import json
man = json.load(open("manifest.json"))
db.execute("CREATE TEMP TABLE volumes(volume_id TEXT PRIMARY KEY, title TEXT, subseries TEXT, "
           "coverage_start TEXT, coverage_end TEXT, published TEXT)")
db.executemany("INSERT INTO volumes VALUES (?,?,?,?,?,?)", [
    (v["filename"].removesuffix(".xml"), v["title"], v.get("subseries"),
     v["dateRange"]["earliest"][:10], v["dateRange"]["latest"][:10], v.get("publicationDate"))
    for v in man])
```

Note the distinction the manifest makes and your prose must keep: **coverage** dates (what the
volume documents) and **publication** date (when it was printed) are different axes, and they are
far apart. Measured over the 553 bundled volumes that state both, the median gap between a volume's
last covered year and its publication year is **27 years**, and the largest is 95. Group by the
wrong one and a chart of "FRUS documents per decade" becomes a chart of publishing schedules.

The manifest's `status` is `published` for 550 volumes, and `partiallyPublished` for the three that
[§1](#1-what-you-are-working-with) names. In each of the three, the TEI's `revisionDesc` lists the
chapters still being cleared.

**Office-holders.** A header names the office, not the person (*The Secretary of State to the Chargé
in Salvador (Engert)*, 1925-08-06 — Kellogg, not Hughes, who left office 4 March 1925); the bundle's
`pocom-index.json` (Principal Officers and Chiefs of Mission) and `person-authority-index.json`
carry the tenures to resolve it by date. For 1861–1906 the POCOM file also has a `chiefs` table
keyed by POCOM territory id — 641 rows: every U.S. chief of mission serving in those years, plus the
four whose tenure ended in the 90 days before 1861 — with appointment, start and end dates as the
register writes them (`ex`, on 2 rows, is an end the generator derived where the register gives
none), plus `names` and singular `roles`. **A post in `careers` is not always one the person held:** 64
of the 2,626 are nominations and appointments never taken up, and since version 3 the register's own
note on a post (`pn`, on 610 of them) is what says so, so read it before you take a post for a tenure.
`chiefs` leaves such posts out. That table is what tells a Department letter to the U.S. minister
(an instruction) from one to a foreign envoy in Washington (a note) when the header styles both *Mr.*;
the app decides only when exactly one register person with that surname, and any forenames given,
held the post on the date or left it no more than 90 days before.

---

## 6. Query patterns that work

Every query below was executed against a database built from this schema. Adapt freely; the point
is the shape.

### 6.1 Establish coverage first

Run this before anything else, every session, and put its output in your notes.

```sql
SELECT COUNT(DISTINCT volume_id) AS volumes,
       COUNT(*)                  AS rows_total,
       SUM(is_front_matter > 0)  AS front_matter,
       SUM(is_editorial_note)    AS editorial_notes
FROM document_cache;
```

`volumes` against the manifest's 553 is the denominator for every claim that follows. The two flag
sums tell you how much of `rows_total` is not a historical document.

Per volume, with its indexed date span:

```sql
SELECT dc.volume_id,
       COUNT(*)             AS docs,
       MIN(dd.date_iso)     AS first_date,
       MAX(dd.date_iso_max) AS last_date
FROM document_cache dc
LEFT JOIN document_dates dd USING (volume_id, document_id)
GROUP BY dc.volume_id
ORDER BY dc.volume_id;
```

### 6.2 Full-text search, ranked and dated

```sql
SELECT dc.volume_id, dc.document_id, dc.document_number, dc.header,
       dd.date_iso,
       bm25(frus_documents) AS score,
       snippet(frus_documents, 6, '[', ']', ' … ', 12) AS hit
FROM frus_documents
JOIN document_cache dc ON dc.rowid = frus_documents.rowid
LEFT JOIN document_dates dd
       ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
WHERE frus_documents MATCH 'containment'
  AND dc.is_front_matter = 0
  AND dc.is_editorial_note = 0
ORDER BY score
LIMIT 50;
```

`bm25()` returns **negative** values where more negative is a better match, so `ORDER BY score`
ascending is correct and `DESC` silently gives you the worst hits. The `6` in `snippet()` is the
zero-based index of `body_text` in the FTS column list.

**For counts, filter with `rowid IN (…)`, not with the join.** Every scoping figure is "how many
documents, in how many volumes, match this phrase". The ranked shape above plans FTS-first and is
fast even for a common phrase. Turned into a count — `COUNT(*)`, `COUNT(DISTINCT volume_id)`,
grouped by year, with the apparatus filter — the planner (the copy carries no `sqlite_stat1`)
drives the join from `document_cache`'s `(is_front_matter, is_editorial_note)` index instead and
runs the MATCH once per row: on the full copy a single phrase costs 5.3 s that way against 0.3 s
in this form:
```sql
SELECT COUNT(*) AS docs, COUNT(DISTINCT volume_id) AS vols
FROM document_cache
WHERE rowid IN (SELECT rowid FROM frus_documents WHERE frus_documents MATCH '"department of state"')
  AND is_front_matter = 0 AND is_editorial_note = 0
  AND volume_id NOT IN ('frus1951-54Iran', 'frus1969-76ve15p2');
```
The tell in `EXPLAIN QUERY PLAN` is `SEARCH dc USING COVERING INDEX idx_document_cache_facet`
appearing *above* `SCAN frus_documents VIRTUAL TABLE`. Where you need the join's columns, `CROSS
JOIN` forces FTS first. In a loop over phrase families with a further join to `document_dates`, five
agents in one investigation recorded the join form timing out at 120, 300 and 600 seconds on the
positive control, and each round re-learned it.

A second cost is in the phrase itself. A phrase MATCH whose tokens include `of` or `the` walks
doclists that span nearly the whole corpus: `"office of international trade policy"` and its like ran
past fifteen minutes on one machine and were abandoned, and seven families lost their literal share
to it. Budget for it, run such phrases one at a time in a process that prints progress, and never
let a no-output watchdog decide the phrase is absent. (`"department of state"` itself, the §14.2
control, is one of these on the join form — 5 minutes; use the count form above, 0.3 s.)

FTS5 query syntax is available in full: `"phrase match"`, `NEAR(containment allies, 10)`,
`header : telegram` for column-scoped matching, `AND`/`OR`/`NOT`, and `term*` prefixes
(matched against stems — see [§7.1](#71-the-index-stores-stems-not-words)).

**A phrase can match across two parts of `body_text`,** which holds a document's heading, its dateline and its text one after
another: `"long telegram"` finds the telegrams headed *The Secretary of State to Minister Long*, whose text opens with
*Telegram*. From version 1.1.1 the app's Search and Corpus Analytics leave such a document out, and a plain `MATCH` does not,
so a phrase you count here can come out higher than in the app. For this one it is 136 documents against 123, over all 553
volumes at index version 81.

### 6.3 Corpus frequency without scanning the corpus

```sql
SELECT term, doc, cnt
FROM frus_documents_vocab
WHERE term IN ('contain', 'deterr', 'alli')
ORDER BY doc DESC;
```

`doc` is document frequency, `cnt` total occurrences, and the gap between them is often the finding:
200 occurrences across 150 documents is a pattern; 200 across three is one memo with a tic. Remember
these are stems ([§7.1](#71-the-index-stores-stems-not-words)).

### 6.4 Time series with an honest denominator

```sql
SELECT substr(dd.date_iso, 1, 4) AS year, COUNT(*) AS docs
FROM document_dates dd
JOIN document_cache dc USING (volume_id, document_id)
WHERE dd.date_iso IS NOT NULL
  AND dc.is_front_matter = 0
  AND dc.is_editorial_note = 0
GROUP BY year
ORDER BY year;
```

Always pair it with what the series drops:

```sql
SELECT SUM(dd.date_iso IS NULL) AS undated, COUNT(*) AS total
FROM document_cache dc
LEFT JOIN document_dates dd USING (volume_id, document_id)
WHERE dc.is_front_matter = 0;
```

At index version 71 it reads 1,187 of 320,646, and every one of the 1,187 is a section row
([§4.2](#42-corpus-text)): no document is undated. The series above counts the dated section rows
too, 4,843 of its 310,991 rows ([§4.3](#43-derived-structure)), until you add §4.2's document
predicate to it.

**The decades are not the same size, so a term's raw decade counts are a chart of this table before
they are a chart of the term.** Dated, non-apparatus documents per decade, second editions folded,
measured 2026-09-02 over 552 volumes: **1860s 11,250 · 1870s 5,798 · 1880s 6,472 · 1890s 9,712 ·
1900s 9,924 · 1910s 30,359 · 1920s 19,733 · 1930s 39,196 · 1940s 74,043 · 1950s 42,296 · 1960s
27,650 · 1970s 22,259 · 1980s 5,949** — a 12.8× spread. Folding the first editions instead, as
[§12](#12-a-house-rules-block-to-paste-into-your-agent) has since v1.44, adds 39 to the 1970s and
moves no other decade (§14.9, at index version 71). Measured: `"commercial policy"` runs 1930s
355 / 1940s 582 raw and one investigation published the 1940s as its peak; per 1,000 dated documents
of each decade it is 9.06 / 7.86 and the 1930s is the peak. `"chamber of commerce"` has its largest
raw count in the 1930s and is, per 10,000, densest in the 1900s and only fourth in the 1930s.

Publish the rate beside the raw count, never instead of it, with the decade's denominator and the
numerator's top-volume share. A small decade's rate can be one negotiation: 76 of the 1900s' 116
chamber-of-commerce documents sit in three volumes, and the rate without the two densest is 64.4
per 10,000 against the published 116.9. And the last bucket is cut by the publication frontier:
1980 alone supplies 1,799 of the 1980s' 5,949 (30%), from the `frus1977-80` volumes, and the 1980s
in this build is 41 volumes' worth of a partially-published subseries — bound the final decade at
the last fully-published year, or drop it, and say which.

```sql
-- denominator: dated, non-apparatus documents per decade, first editions folded (§14.9)
SELECT substr(dd.date_iso, 1, 3) || '0s' AS decade,
       COUNT(*) AS docs, COUNT(DISTINCT dc.volume_id) AS vols
FROM document_dates dd
JOIN document_cache dc USING (volume_id, document_id)
WHERE dd.date_iso IS NOT NULL
  AND dc.is_front_matter = 0 AND dc.is_editorial_note = 0
  AND dc.volume_id NOT IN ('frus1951-54Iran', 'frus1969-76ve15p2')
GROUP BY decade ORDER BY decade;

-- numerator for one phrase: same scope, same grouping (the count form is §6.2's IN-subquery)
SELECT substr(dd.date_iso, 1, 3) || '0s' AS decade, COUNT(*) AS hits,
       COUNT(DISTINCT dc.volume_id) AS vols
FROM document_cache dc
JOIN document_dates dd USING (volume_id, document_id)
WHERE dc.rowid IN (SELECT rowid FROM frus_documents WHERE frus_documents MATCH '"commercial policy"')
  AND dd.date_iso IS NOT NULL
  AND dc.is_front_matter = 0 AND dc.is_editorial_note = 0
  AND dc.volume_id NOT IN ('frus1951-54Iran', 'frus1969-76ve15p2')
GROUP BY decade ORDER BY decade;
```

Four traps the time series will not announce:
- **Range-dated documents.** A printed "July —, 1877" is encoded as an interval; `date_iso` is its
  *start* (here 1877-06-30, the month before). A chronology that prints `date_iso` alone gives day
  precision the editors did not; print `date_iso_max` beside it, or say "min" — `SELECT
  SUM(date_iso <> date_iso_max)` tells you how many of your rows are intervals.
- **A decade bucket is not a year range.** "1960s: 24" does not say 1961–63; nine of those 24 were
  1964–67. Re-run at year grain before writing a year span.
- **"Earliest" needs `ORDER BY date_iso`.** A hit list sorted by `volume_id` puts frus1950v01
  before frus1950v06 regardless of date; two "earliest in window" cells were wrong for that reason.
- **`BETWEEN '1934' AND '1945'` drops all of 1945** — it is a string comparison and `'1945-01-01' >
  '1945'`. Write `>= '1934' AND < '1946'`.

### 6.5 Provenance mix

```sql
SELECT ds.citation_era, COUNT(*) AS docs
FROM document_sources ds
JOIN document_cache dc USING (volume_id, document_id)
WHERE dc.is_front_matter = 0
GROUP BY ds.citation_era
ORDER BY docs DESC;
```

Label the output "citation form", not "era". For a repository breakdown use `repository` and
`REPLACE(record_group, 'RG-', '')` — never the raw `record_group`, which is dual-spelled
([§4.4](#44-archival-provenance)); for lot-file work join on `lot_file_norm`, never on the raw `lot_file` spelling,
which varies (`64 D 199`, `64D199`, `64 D199`).
`lot_file_norm` is a parse, not an assertion, and the parser bounds — but does not eliminate — the
way a secondary citation can be captured as the document's own. The two Nixon Presidential Materials
rows that made `75 D 229` look like five documents are fixed (#1206, completed in #1225; it is
three now), because a lead naming those materials is treated as having already claimed the
document — in all four places a lot is extracted, which the first attempt missed: it bounded three
strategies and left `tryNARACollection` reading the whole note, so the two rows changed
classification and kept the lot. **The class is narrower, not closed**: measured over the corpus,
13,287 source notes name a lot and **1,927 name it only outside the leading sentence**, of which
the fix covers 63. Most of the rest are legitimate —
the 1961–63 abstract notes put their citation in the tail — so no rule refuses them wholesale. Read
`raw_text` for any lot that you match to a series.

### 6.6 Citation graph

```sql
SELECT target_volume_id, target_document_id, COUNT(*) AS inbound
FROM cross_references
WHERE is_broken = 0
  AND target_volume_id IS NOT NULL
  AND target_document_id != ''   -- a reference to a whole volume names no document
GROUP BY target_volume_id, target_document_id
ORDER BY inbound DESC
LIMIT 25;
```

This counts only edges whose citing volume you have indexed. A document can look uncited simply
because the volumes that cite it are not in your library — which is why the app ships a bundled
resolved-edge index for the inbound half. Inside SQL, treat every degree as a **lower bound**.
Add `AND target_document_id NOT GLOB 'pg_*'` to count documents alone: before index version 71
every one of the query's top 25 rows over a full library was a page anchor of another volume
(`frus1941v01` / `pg_367`, the Atlantic Charter's page, led with 155), since such a reference was
never resolved; from 71 the rows a single page or a range within one document cites name the
document, and the anchors left are "ff." pages and ranges across documents (§4.3). From index
version 76 add `AND (page_resolution IS NULL OR page_resolution <> 'first')` to count only what
the editors cited: a page that names several documents, in a reference whose note names none of
them, was given to the first on the page by the index, not by the editors (§4.3's
`page_resolution`).

### 6.7 A person's footprint

```sql
SELECT pr.canonical_name, pr.role, pr.volume_count, pr.authority_id,
       COUNT(DISTINCT pm.volume_id || '/' || pm.document_id) AS docs
FROM person_rollup pr
JOIN person_rollup_member prm ON prm.rollup_id = pr.rollup_id
JOIN person_mentions pm
     ON pm.volume_id = prm.volume_id AND pm.person_ref = prm.ref
GROUP BY pr.rollup_id
ORDER BY docs DESC
LIMIT 25;
```

A `NULL` `authority_id` means the cluster was never keyed to the Office of the Historian authority
file — treat that row's identity as provisional.

### 6.8 Pages for a citation

```sql
-- The pages a document is printed on, from the page it begins on
SELECT volume_id, document_id,
       MIN(page_number_int) AS first_page,
       MAX(page_number_int) AS last_page
FROM page_ranges
WHERE page_number_type = 'arabic'
  AND volume_id = 'frus1958-60v07p1'
  AND document_id = 'd12'
GROUP BY volume_id, document_id;

-- The documents that begin on a page: often more than one
SELECT document_id
FROM page_ranges
WHERE is_start = 1
  AND page_number_type = 'arabic'
  AND volume_id = 'frus1958-60v07p1'
  AND page_number_int = 214
ORDER BY id;
```

---

## 7. Eight ways this database will quietly mislead you

None of these throw an error. All of them produce plausible numbers.

### 7.1 The index stores stems, not words

The tokenizer is `porter unicode61`. `containment`, `contains`, and `containing` are all stored as
`contain`; `allies` is `alli`. Consequences, in order of how often they bite:

- `SELECT * FROM frus_documents_vocab WHERE term = 'containment'` returns **nothing**. The term is
  `contain`. An agent that concludes "the corpus never uses this word" has misread the tokenizer.
- A `MATCH` for `containment` also matches `contained` and `container`. You cannot separate them at
  the index; if the distinction matters, filter the retrieved rows afterwards — over all four
  indexed columns, not `body_text` alone (the protocol below).
- Frequency counts from `frus_documents_vocab` are stem frequencies. Do not present them as word
  counts.
- **Collisions are not exotic.** Measured on this corpus: `office`/`officer`/`offices` → `offic`
  (`"consular officer"` = `"consular office"` = 3,615 documents; `"commercial officer"` was half
  *commercial office*); `act`/`acting` → `act` (`"rogers act"` 8 documents, 7 of them "Rogers,
  Acting …", 1 the statute); `consul`/`consulate(s)` → `consul` (36,226); `work`/`working`;
  `attach*` → *attached*. Any phrase whose last word is a noun with a verb or plural homograph
  needs a literal check.
- **A `term*` prefix is matched against stems.** A prefix longer than the stem reaches only the
  unstemmed residue: `reorganiz*` returned 9 documents, `reorgan*` 5,184; `amalgamat*` 0,
  `amalgam*` 420. Check the stem in `frus_documents_vocab` before writing any `…iz*`, `…ation*` or
  `…ment*` prefix.
- **Phrase matching is subsequence matching** (in any engine, not FTS5 alone). `"division of
  commercial policy"` matches every occurrence of *Division of Commercial Policy and Agreements*; a
  successor unit's count contains its predecessor's. Subtract the longer phrase, or say you have not.

That "filter afterwards" is a rule, not an option, and it has a measured shape. Over 44 phrase
families audited in one investigation, three failed the share and two more that had shipped with no
share failed when first measured: `"national treatment"` is literal in **9 of 40** (34 of the 40
contain *most-favored-nation treatment*, at least three of them beside a literal use —
`national → nation`, and unicode61 drops the hyphens);
`"commercial officer"` **22 of 40** (*commercial office*); `"clearing agreement"` **157 of 229**
(*clear agreement*); `"export administration"` **55 of 86** (29 of the misses are the 1917 *Exports
Administrative Board*: `exports → export`, `administrative → administr`); `"american exporters"` **453
of 907** (*export trade*). `"generalization of"` returned 10,717 documents because the stem is `gener`.

**Rule: no phrase count containing a word with a colliding stem is published without its literal
share, and a family you argue from carries one — a false-friend screen is not a substitute.** The
working threshold that investigation used was 0.80 (a project convention, not a measured constant):
below it a family is unusable in its published form. The protocol:

1. An evenly-spaced sample of 40 from the `(volume_id, document_id)`-sorted hit list (≥30; the whole
   set under 300; a census for a load-bearing family).
2. Regex over the concatenation of **all four indexed columns** — `header`, `dateline`,
   `source_note`, `body_text` — NFKD-stripped and whitespace-collapsed. Sampling `body_text` alone
   manufactures misses.
3. Run it **strict** (single spaces) and **tolerant** (each word allowed its inflections; any run of
   space, hyphen, comma, parenthesis, full stop between words) and print both. **Publish tolerant,
   strict beside it.** Low strict with tolerant 1.000 is inflection and harmless (`"consular
   invoice"` 0.372 / 1.000; `"bilateral balancing"` 62 of 89 strict, 87 of 89 once *bilaterally
   balanced* is allowed); a low **tolerant** share means the stemmer folded two words together
   (`"national treatment"` 0.175 on a later 280-document sample, against 9 of 40 above: the misses
   are *most-favored-nation treatment*). The band also holds the corpus's hyphenation (*East–West
   trade*: strict 6 of 809, tolerant 809 of 809) and the tokenizer's list-crossing false positives
   (*"economic, foreign policy, and ideological"* matched
   as *economic foreign policy*). Read the misses before condemning.
4. Print the share in the family's row beside the count. Budget for the phrase MATCH itself: a
   phrase whose tokens include `of` or `the` can run for minutes on this index (§6.2); do not
   publish a family unmeasured because its MATCH was slow.

A literal share tests the stemmer, not the referent: a homograph passes at 1.000 (`ito` is one
quarter the Japanese surname Itō, 89 of 355, every one before 1946), which is §14.5's question,
asked separately — an acronym or short family needs a date or context screen reported beside it.

Cross-lemma folds to expect: `officer/office → offic`; `national/nation → nation`; `clearing/clear →
clear`; `balancing/balance → balanc`; `exports/export → export`; `administrative/administration →
administr`; `reciprocity/reciprocal → reciproc`; `attaché/attached → attach`; `promotion/promote →
promot`; `generalization → gener`. Inflectional folds (`policy/policies`) are benign. Two near
misses: `commissioner → commission` but `commission → commiss`; `commercial → commerci` but
`commerce → commerc`.

### 7.2 Footnotes are inside `body_text`

`body_text` is all character data inside the document `<div>`, footnotes included. So a term count
over `body_text` blends the historical document's language with the *editors'* twentieth- and
twenty-first-century annotation. For a claim about how diplomats wrote, this is a real contaminant
— editorial footnotes are dense, numerous, and written in a modern register. The database offers no
column that separates them. If the distinction is load-bearing, parse the TEI.

### 7.3 `reference_type` defaults body references to `footnote`

The column takes `footnote` or `editorialNote`, and a reference in a document's *body text* falls
through to `footnote`. It therefore cannot support "N% of citations occur in footnotes" — a claim
this column looks purpose-built to answer and cannot. Use it to identify editorial-note references;
do not use it as a body/footnote split.

For the corpus as a whole, roughly 95% of document-to-document references genuinely are footnote
references, measured elsewhere in this project. That figure matters for interpretation: a citation
graph over FRUS is largely a map of **the editors' annotation practice**, not of contact between
the historical documents. Any surface built on `cross_references` owes the reader that sentence.

### 7.4 `citation_era` is a form, not a period

Covered in [§4.4](#44-archival-provenance) and repeated here because it is the single most common
misreading: grouping by `citation_era` and plotting it as a timeline produces a chart that looks
like archival history and is not.

### 7.5 Person identity is clustered, with a deliberate under-merge bias

`person_rollup` is built by name-key clustering over per-volume persons lists, tuned to **under-merge**:
when in doubt it leaves two clusters apart and records the pair in `person_cluster_candidate` for a
human to confirm. So:

- A person's document count is a **floor**. Check `person_cluster_candidate` before calling one low.
- Two rollups may be the same person. Same name, different rollups is common across long runs of
  volumes.
- Coverage of the authority crosswalk is partial (about 89% of the app's person rows). Rows without
  `authority_id` are the ones most likely to be split or conflated.
- A row with an `authority_id` can still hold two people, where the Office's own register gives both one
  number. The app's data parts the pairs that have been found. In an index from version 1.1.1 or earlier they
  are together: Charles Erwin Wilson, the Secretary of Defense, also holds Charles Edward Wilson, who ran the
  Office of Defense Mobilization. When a person's volumes describe two careers, read their rows in `persons`
  before you count.

Also: `person_mentions` records *tagged* mentions from the TEI `<persName>` markup. Editors did not
tag exhaustively, and tagging practice varies enormously across a century and a half of volumes. An
untagged mention is invisible here. Never write "X is mentioned in N documents"; write "X is tagged
in N documents in my indexed volumes."

### 7.6 Summaries are not sources

`summary_text` holds on-device Apple Intelligence summaries; `note_text` holds your own notes. Both
are indexed in `user_content`. Both are **one row per document**, and they get there differently:
`summary_text` is the newest non-draft summary, the others superseded, while `note_text` is every
note on the document joined oldest-first with a blank line between them — a note is the researcher's
own kept writing, so none is superseded by another. Two consequences for anything counting: a
`note_text` value is not a note, so `COUNT(note_text)` counts annotated documents and never notes;
and an FTS5 phrase query can match across the boundary between two of them.

An agent that does `SELECT header, body_text, summary_text` and writes a paragraph from what it saw
can produce a quotation that exists nowhere in the historical record. **Exclude both columns from
any query whose output will become evidence**, and state that exclusion in your prompt. If you
want to search your own notes, do it deliberately and separately.

### 7.7 Subject tags are recall-oriented candidates

The bundled subject index is derived from the Office of the Historian's public-domain frus-subjects
data by **case-insensitive string matching of subject names and variants — not semantic analysis**.
Its own provenance string says to treat the tags as recall-oriented candidates rather than ground
truth, and no breadth filter or era-sanity gate is applied. They are excellent for *finding*
documents and unsuitable as a measurement of what documents are *about*. "Blockade appears in N
documents" is a statement about string matching
— and the matched string may be one common word. Measured on the working scope (apparatus excluded,
Ed2 folded): *Trade relations* tags 28,815 documents, of which 28,144 contain the stem `trade` and
only 1,509 the phrase "trade relations" — in the 1860s it fires on the slave trade; *Customs
regulation* tags 9,633, of which 9,627 contain `customs` and 278 "customs regulation", and 2,763
(28.7%) carry no fiscal cue at all ("customs and habits"). One agent's reading of 20 documents per
tag found 10 and 4–5 on topic. Before using any tag as a count, run the literal-phrase and the
bare-stem FTS queries and publish tag ∩ phrase / tag; the shortfall runs both ways — 63 of 937
*Consular offices* documents contain no `consul*` token in the index, the tagger having matched text
the index does not hold. And check the tag's date distribution against the term's own first
appearance: the *Multilateral Trade Negotiations* tag fires on 136 documents dated before the phrase
exists (1972-08-15). A subject absent from the 491-name vocabulary is not a corpus absence either —
the vocabulary has no subject for the Department of Commerce, its Bureau of Foreign and Domestic
Commerce, or commercial attachés.

### 7.8 Absent rows are not zeros

Several tables are sparse by construction: a document with an unparseable source note has no useful
`document_sources` values; an undated document has `NULL` dates; a volume with no front-matter
Sources section has no `volume_sources` rows. A `LEFT JOIN` that turns these into `0` and an
`INNER JOIN` that drops them are two different biases, and neither announces itself. Decide which
you want, say which you chose, and report the size of the excluded set.

---

## 8. Provenance: the citation chain

The value of working this way is that every aggregate can be walked back to a document. Protect
that property; it is the whole argument for using a structured corpus rather than asking a model
what it remembers about FRUS.

**Every number and every quotation exists in two forms, and a round owes both.** The audit form —
the query, the pair, the counting surface, the share with its denominator — lives in the memo and
the log and is never dropped. The reader's form — a sentence in plain prose, a printed citation
with a link, a rounded comparison with its base named in words — lives in the overview and the
collection and never carries a number the memo does not. §14.16 gives the reader's form its rules;
a round that produces only the audit form has not finished.

**Every claim carries `(volume_id, document_id)`.** Not a title, not a summary, not a page number
alone. The pair is the only durable identity in this system, and it resolves to a URL:
`https://history.state.gov/historicaldocuments/{volume_id}/{document_id}`.

The same pair also opens the reader's own copy. `frusexplorer://document/{volume_id}/{document_id}`
is registered by the app on both platforms, so a line in your output can be one click from the
rendered document — footnotes, apparatus and all. That is what makes an agent's claim cheap to
check rather than expensive, so prefer emitting both: the canonical URL for anyone, the scheme link
for the person who has the app. A volume the reader has not downloaded still opens, landing on a
state that names the volume; a volume that is not in the series is refused by name.

**Quotations come from a retrieved row, never from the model — and are checked by machine.** Require
the `SELECT` beside every quotation. Then verify each: lower-case both sides and drop everything but
`[a-z0-9]` (this absorbs smart quotes, dash forms, line-break hyphens and the spaces `body_text`
sets where the page does not: at a block's edge — a paragraph's, a table cell's, a dateline's, as in
"in England ." where the page prints "in England." — and at a tag the page prints no space across,
between two letters or digits ("Sir: Y ou", "M c CLELLAND", "(NSDM s)") or around a dash between
two marked-up words ("S/S – NSC"); since index format version 59 it no longer sets one after an
opening bracket or quote or before closing punctuation, except at a block's edge — and a checker's
own accent handling is the commonest false alarm); split the
quotation at its ellipsis marks; require every segment as a substring of `header || dateline ||
source_note || body_text` for the *exact* `(volume_id, document_id)` cited, at increasing offsets.
Segment-strict, not chunk-tolerant: a matcher that accepts 90% of chunks in any order passed a
compressed list set inside quotation marks, an unmarked 232-character elision that changed a
pronoun's referent, and two passages joined in reverse order — all three of which the strict test
refuses. A corpus-wide search finds the right words in the wrong document; test the pair. Three
rules for the residue: `body_text` splices the editors' footnotes into the printed sentence
(`frus1937v02/d101` reads "…to Squire E. C. Squire, American Trade Commissioner at Sydney. who
concurs"), so a quotation crossing a footnote anchor marks the elision and says the TEI settles the
printed form; an elision is always marked, never removes the words that fix a referent, never
reverses source order; and nothing goes inside quotation marks that is not in the row — no
compression, no bracket-free substitution, no silent initial capital. The third round of the
2026-09 run (§14.12) checked 220 quotations this way and found 0 fabrications; a review by eye had
not. Reading has a count of its own — §9 item 8.

**Cite the printed edition, not the database.** Chicago style for FRUS is the printed volume,
document number, and page — which is why `page_ranges` is in the schema. The database is your
finding aid; the citation is to the edition. The two registers above decide where each form goes:
in the memo and the log, the pair; in the overview and the collection, the printed citation —
*Foreign Relations of the United States, 1958–1960, Volume VII, Part 1, Document 12* — followed by
the canonical URL and, for a reader with the app, the `frusexplorer://` link. The manifest gives
the volume's title (§5) and `document_cache.document_number` the printed number; where the number
is `NULL`, cite the header and the date and say the volume prints no number. The Office of the Historian's own
[citation guidance](https://history.state.gov/historicaldocuments/citing-frus) is authoritative, and
the app's export formats (BibTeX, RIS, Zotero) already implement it if you would rather not
hand-roll.

**Keep the source note.** For any document you build an argument on, carry `document_sources.raw_text`
into your notes. It is the editors' statement of where the document came from, and it is the bridge
from FRUS to the archives — the thing that lets a reader, or a later you, check the printed text
against the file.

**Distinguish the three archival relations.** They are three different tables for a reason, and
collapsing them is the most common analytical error available here:

| Question | Table |
|---|---|
| Where did this printed document come from? | `document_sources` |
| What did the editors cite in a footnote (usually unprinted)? | `external_citations` |
| What did the editors say they consulted for this volume? | `volume_sources` |

What an editorial note cites in its own text is in none of the three.
[§4.4](#44-archival-provenance) has a search for it.

---

## 9. Verification: how to check the agent

Agentic SQL fails in a characteristic way: the query runs, returns rows, and answers a subtly
different question than the one you asked. A `JOIN` on `document_id` alone (without `volume_id`)
returns a large, plausible, meaningless result set. So does a filter that forgot
`is_front_matter = 0`. Neither errors.

A protocol that catches most of it:

1. **Make the agent show the SQL for every number — including SQL a script ran for it.** No
   exceptions, including numbers in prose. Where a number genuinely has no SQL behind it (a
   multi-stage pass over the TEI, a script over the bundled JSON), require the script and its
   output on disk instead, plus a line saying which file holds which number: §12 admits that route
   and this protocol must too, or a reading round scores zero here for a reason that is not the
   agent's fault. Read
   the `WHERE` clause. Most errors are visible there in five seconds. Then resolve five report
   labels at random against the log. A label that resolves to nothing, a regex elided with "…", or a
   printed query returning a different number from the one beside it leaves the number unverified
   whatever its value.
2. **Check the joins for the pair.** Any join between two corpus tables must constrain both
   `volume_id` and `document_id`. This one check catches more bad results than everything else here
   combined.
3. **Ask for the denominator with every proportion — and for its grain and its members.** "1,447 of
   12,060 documents in 43 indexed volumes" is checkable only if the 43 are listed somewhere and
   "documents" means distinct `(volume_id, document_id)` pairs. State the grain (occurrences /
   notes / distinct documents / volumes — one run printed 23 "hits" that were 16 documents and "116
   footnotes" that were 144 occurrences in 140 notes), enumerate the set behind any denominator used
   more than once (one eight-volume set carried twenty-four proportions and was never listed; one
   "18 volumes" listed 16), and for any statistic that varies by era — unclustered share, footnote
   density, headings per volume — compare against an **era-matched** baseline, not the corpus (the
   map's unclustered share by era is a property of the layout: in the 2026-10-15 layout, the one
   that ships, 8,436 of the 34,046 documents of volumes centred in 1861–1899 are unclustered
   against 26,875 of the 100,373 of volumes centred in 1945–64, where the 2026-08-16 layout had put
   nearly half against about a fifth, [§A.5](#a5-what-an-agent-can-do-with-no-model); FRUS's
   sectioning granularity quadruples in 1894, so a raw 0 → 18 commercial headings overstates the
   editorial turn 3.4×). A table headed "ranked" or "top N" that omits rows is a selection; say
   so.
4. **Spot-check five rows in the app.** Take the extremes and three at random, open them in FRUS
   Explorer, and confirm the document is what the query claimed. This catches join-level errors that
   no amount of SQL reading will.
5. **Re-derive one number a different way.** If a count came through a join, get it again with an
   `EXISTS` subquery. Agreement is weak evidence; disagreement is a finding. The commonest case:
   `COUNT(*)` over a `LEFT JOIN` to a many-rows-per-document table (`document_subject_refs`,
   `external_citations`, `person_mentions`) counts rows — 410 for a 46-document volume in one run,
   762 for a 31-document one. Count `DISTINCT (volume_id, document_id)` or filter with `EXISTS`.
6. **A zero is a claim about a query *and* a surface. Ask for both.** "Run it with the filter
   relaxed" catches a wrong query; it does not catch a surface that was narrowed before the query
   ran, which is how most of one investigation's first-round false zeros were made. Ask what set
   the zero was measured over and how that set was built. If it is a regex-filtered heading file, a
   hand-picked volume list, a `<text><body>` pass that never read `<back>`, a lookup of the named
   leads, or a list of
   `header LIKE` prefixes copied from documents already in hand, the zero is a zero over that
   artefact. An absence claim must be re-run over the unfiltered surface — with the apparatus
   exclusion lifted, since `is_front_matter = 0 AND is_editorial_note = 0` is right for a count and
   wrong for an absence — and a zero that has no logged query behind it is an assertion, not a
   measurement.
7. **Ask what would falsify it.** Before accepting a pattern, have the agent name the query that
   would disconfirm it and run that one too. Treat every *only / first / earliest / last / none* in
   the agent's prose as a pattern in this sense — see
   [§14.13](#1413-superlatives-are-claims-over-a-scope).
8. **When the task is reading, measure the reading.** Define the counts before anything is read:
   *documents read* = distinct `(volume_id, document_id)` pairs whose whole `body_text` was
   retrieved (captured length equals `length(body_text)`, §3); *documents quoted* = distinct pairs a
   quotation is drawn from; *quotation passages* = the passages. Publish all three with the
   whole/partial split, and pre-register a floor for the first two. The evidence is on disk, not in
   the prose — the reading `SELECT` in the query log, the raw retrieved text, and running notes
   written batch by batch — and the claimed count is checked against the distinct pairs in the raw
   text. A count a pass did not do is worse than a small count. In one round the three counts were
   published three ways (178/183, 175/178, 165/178) because no construction had been fixed; a
   thread's 66 was 61 distinct pairs in its own raw text. A cheap test that the output changed
   genre: table lines against blockquote lines and distinct documents cited (97 → 24, 15 → 103,
   76 → 156 in that round).

Do not ask the model to double-check its own arithmetic in prose. Ask it to re-run the query.

Two additions from [§14](#14-scoping-a-question-before-you-answer-it), which are cheap and caught
real errors: require the agent to state its **counting surface** with every corpus-scan number
(raw XML, tag-stripped text, or word-bounded tokens differ by up to 14% here), and where a result
matters, run a second agent adversarially over the first's output with the instruction to find the
wrong number. In three scoping runs that pass found a hyphen fold that had two agents publishing
214 and 142 for the same string, and on one question corrected the headline figure by 47%.

---

## 10. What FRUS is, as evidence

The technical caveats above are about the database. These are about the corpus, and they constrain
what any query over it can mean.

**FRUS is a selection, and who made it has changed.** Until the 1920s, clerks at the Department of State
chose what to print, by what the Department needed then. Professional historians have chosen since, from far
larger files. The "thorough, accurate, and reliable" record that people quote is the aim set by a statute
of 1991, so don't hold an earlier volume to it. In every era, frequency in FRUS measures **editorial
attention**, and only through it the underlying activity. "The word X appears more often after 1961" may be
a fact about diplomats, about the editors who compiled those volumes, or about which files were available to
them.

**What it prints has changed too.** The early volumes print the letters that passed between Washington, its
posts and foreign governments. They show how policy was carried out, and little of how it was decided. Recent
volumes are the other way around: they follow the decision, with papers from the White House and other
agencies, and print much less from the posts. So when a subject grows or fades between eras, ask first
whether the kind of document did.

| Documents dated | Number | Headed as an internal paper | With a source note |
|---|---|---|---|
| to 1905 | 39,795 | 0.5% | 0.0% |
| 1906–19 | 34,176 | 2.9% | 92.1% |
| 1920–32 | 28,909 | 4.9% | 99.9% |
| 1933–44 | 63,844 | 12.7% | 100.0% |
| 1945–60 | 85,228 | 28.8% | 99.9% |
| 1961–68 | 22,743 | 52.4% | 100.0% |
| 1969–80 | 26,337 | 60.0% | 100.0% |
| from 1981 | 4,415 | 61.6% | 100.0% |

The third column counts headings with a word such as *memorandum*, *minutes*, *report* or *study*. That's a
rough test, since a memorandum handed to an ambassador counts too, so trust the trend and not the decimals.
The table is from a full index at version 81. It leaves out editorial notes, and the first editions of the two
volumes that the index has twice. Run it on your own library to see what kind of record you hold:

```sql
WITH d AS (
  SELECT dc.header AS h, dc.source_note AS s, CAST(substr(dd.date_iso, 1, 4) AS INTEGER) AS y
  FROM document_cache dc JOIN document_dates dd USING (volume_id, document_id)
  WHERE dc.is_front_matter = 0 AND dc.is_editorial_note = 0
    AND (dc.document_id GLOB 'd[0-9]*'
         OR EXISTS (SELECT 1 FROM page_ranges p
                    WHERE p.volume_id = dc.volume_id AND p.document_id = dc.document_id
                      AND p.is_start = 1))
    AND dc.volume_id NOT IN ('frus1951-54Iran', 'frus1969-76ve15p2'))
SELECT CASE WHEN y < 1906 THEN 'to 1905' WHEN y < 1920 THEN '1906–19'
            WHEN y < 1933 THEN '1920–32' WHEN y < 1945 THEN '1933–44'
            WHEN y < 1961 THEN '1945–60' WHEN y < 1969 THEN '1961–68'
            WHEN y < 1981 THEN '1969–80' ELSE 'from 1981' END AS dated,
       COUNT(*) AS documents,
       ROUND(100.0 * SUM(h LIKE '%memorand%' OR h LIKE '%minutes%' OR h LIKE '%paper prepared%'
                         OR h LIKE '%record of%' OR h LIKE '%notes of%' OR h LIKE '%study%'
                         OR h LIKE '%report%') / COUNT(*), 1) AS internal_paper,
       ROUND(100.0 * SUM(s IS NOT NULL) / COUNT(*), 1) AS source_note
FROM d GROUP BY dated ORDER BY MIN(y);
```

**How soon it was printed has changed.** Of the 72 volumes for 1861–1905, 68 came out by the year after the
last one they cover, and the other four within three years. The median wait since is 17 years for the volumes
that end in 1906–45, 31 for 1946–68, and 34 from 1969. An early volume was compiled while its business was
still going on, and a recent one by people who knew how it ended.

**Coverage is uneven by construction.** The volumes are the work of different teams, under changing
editorial standards, at different levels of density. The median volume for 1861–1905 prints 536 documents.
For 1920–45 it prints 857, and from 1969 it prints 292, which on average run nearly three times as long as
those of 1920–45. So compare shares rather than counts. Comparisons across eras are comparisons across
editorial regimes as much as across periods.

**Declassification shapes the record.** Documents are withheld or redacted; some volumes carry formal
statements about material that could not be printed. How a page shows a cut depends on when its volume was
made: a row of asterisks before 1925, an ellipsis after that, and words since the statute of 1991, such as
`[less than 1 line not declassified]`. An asterisk or an ellipsis doesn't say whether an editor cut the
text for length or the government withheld it. So a search for `"not declassified"` finds the cuts in
newer volumes and misses them in older ones. Of the volumes that begin in 1945 or later, 188 of the 191
published since 1992 use the phrase, and 20 of the 132 published before then. Silence in FRUS is not
silence in the archives, and the intelligence-related material in particular is systematically
under-represented in ways that vary by period.

**Some of the series isn't out yet.** The 553 volumes are the ones that the Office has published and put
online. On December 31, 2026, it had 180 more in preparation: 54 being cleared, 45 being researched and 81
planned. Of the 180, 169 are for the years from 1981: the 1981–1988 subseries has 13 volumes out, and 39 to
come. Ten more are published but not yet digitized: eight microfiche supplements to the volumes for
1958–63, and the general indexes for 1861–99 and 1900–18. When a question falls in one of these, the
answer is "not yet published" or "on microfiche", and not "FRUS has nothing". The Office's
[status page](https://history.state.gov/historicaldocuments/status-of-the-series) lists them all. An agent
can read the same from its [public repository](https://github.com/HistoryAtState/frus), where each has a
small file in `volumes/` whose `<revisionDesc status="…">` reads `being-cleared`, `being-researched`,
`planned` or `being-digitized`.

**It's the American side.** Another government's notes to the United States are here, and so is what its
ministers told an American. What they wrote to one another mostly isn't.

**The editors' voice is in the corpus.** Editorial notes, footnotes, headnotes, and source notes are
all present, and (per [§7.2](#72-footnotes-are-inside-body_text)) partly inseparable from document
text. A distant-reading result over FRUS is a reading of a compiled and annotated edition.

**Some questions FRUS can't answer, however you ask them.** Each of these needs another source:

- *What's in a volume that isn't out yet.* Give its title, and look for the same records in the archives.
- *What the government withheld.* The source note names the file that a document came from. Ask the archive
  whether more of it has been released since.
- *What the volumes of the period left out.* Before the 1930s that's mostly how Washington reached its
  decisions. Look in the Department's own files.
- *What other governments said among themselves.* Look in their archives.
- *What happened at home,* in Congress, a business or another department. Look in its own records.
- *Why something happened, and whether a policy worked.* FRUS prints the reasons that officials gave and the
  results that they reported. To judge either, you need other evidence.

An overview names only the ones that bear on your question ([§14.16](#1416-what-a-round-owes-the-historian-beyond-the-memo)).
Two things aren't on the list. One is a word that FRUS never uses, because other words may answer the
question ([§14.6](#146-a-negative-built-from-anachronistic-vocabulary-is-circular)). The other is a document
that the agent didn't read.

None of this makes quantitative work over FRUS invalid. It makes the *framing* of a finding part of
the finding. The defensible form is nearly always comparative and hedged: "Among the 43 volumes I
have indexed, documents the editors sourced to lot files rise from X to Y across the 1950s" — a
claim about the printed record, scoped to what you actually looked at, that a reader can check.

An agent will not supply these caveats. It will produce clean declaratives about "U.S. foreign
policy" from a query over your partial library. Supplying the framing is the part of this work that
remains yours.

---

## 11. Safety, privacy, and what leaves your machine

**The FRUS corpus is public domain.** It is a U.S. Government work published by the Department of
State. There is no copyright obstacle to sending document text to a commercial model, and no
licensing reason to keep it local.

**Your own writing is a different matter.** FRUS Explorer is built so that nothing you write leaves
your devices for a server the project runs; notes, tags, and collections sync through your own
iCloud, and summarization is on-device. **Copying the database to a cloud AI tool overrides that
choice** — `summary_text`, `note_text`, and `user_tag_ids` travel with it. That may be perfectly
fine; it should be a decision rather than a side effect. If you would rather not, strip them from
the working copy before you connect anything:

```sql
-- on the COPY, never the live index
UPDATE document_cache SET summary_text = NULL, note_text = NULL, user_tag_ids = NULL;
DELETE FROM user_tags;
INSERT INTO user_content(user_content) VALUES('rebuild');
```

`DELETE FROM user_tags` is not optional if you are stripping. That table holds the *names* you gave
your tags — `escalation-rhetoric`, not a UUID — which is the most legible piece of your own writing
in the file, and nulling `user_tag_ids` alone leaves it intact.

One caveat about what this recipe does and does not do. It removes the text from the live rows and
from the search index, but the words remain in pages SQLite has freed and not yet reused, and a
page-level copy carries those pages along. If the export must be free of your writing rather than
merely tidy, `VACUUM` the copy afterwards — and then re-run the `'rebuild'` above, because
`document_cache` declares `PRIMARY KEY (volume_id, document_id)` so its rowid is not an
`INTEGER PRIMARY KEY` alias, and `VACUUM` may renumber it out from under both external-content FTS
tables ([§2](#2-getting-a-copy-of-the-database)).

Also worth thinking about before you send: unpublished research in progress, an unpublished argument
visible in the shape of your queries, and any confidential material in your notes about living
people. Check your tool's data-retention and training settings.

**Keep the agent read-only.** Every reason from [§2](#2-getting-a-copy-of-the-database) applies, plus
one: an agent with write access can resolve an inconvenient result by changing the data, and will
sometimes describe that as cleaning.

**Do not point an agent at the live index while the app is running.** Concurrent access to a WAL
database from an uncooperative writer is a good way to lose an index you spent hours building. Work
on the copy.

---

## 12. A house-rules block to paste into your agent

Adapt and paste at the start of a session. It encodes the constraints most likely to be violated.
Then paste the model from [§14.16a](#1416a-three-model-bottom-lines) nearest your question: an
agent that is given only the block never sees that section.

```text
You have read-only SQL access to a SQLite copy of the FRUS Explorer index — a full-text index of
the Foreign Relations of the United States series. Follow these rules.

SURFACES — there are three, and most rules below belong to exactly one
- THIS DATABASE answers coverage, identity, exclusions, the citation graph, and every count of
  documents.
- THE TEI XML is the only surface that can answer a counting-surface question, a spelling-variant
  scan, or an apparatus/document split. This index stores porter STEMS and a flattened text, so a
  variant count run here silently answers a different question. Marked [TEI] below.
- THE BUNDLED JSON resolves subjects, volume metadata, and EVERY archival question. Nothing in this
  database turns a lot number or a collection name into a series. Marked [JSON] below.
If a rule is marked [TEI] or [JSON] and you have not been given that surface, say so and stop —
do not answer it in SQL. An approximation here is indistinguishable from an answer.
- If your brief gives you a [HARVEST] path (the offline NARA record-group harvest the bundled
  archival JSON is projected from — one machine, gitignored): label every count from it [HARVEST],
  state its snapshot date, never sum it with a bundled count, and stream its shards in chunks
  (rg_59.json is 3.56 GB). If you are not given the path, say the surface is unavailable.

COVERAGE
- Before anything else, run the coverage query and report it:
  SELECT COUNT(DISTINCT volume_id), COUNT(*), SUM(is_front_matter > 0), SUM(is_editorial_note)
  FROM document_cache;
- FRUS has 553 volumes published and digitized; more aren't out yet. State this database's volume
  count in every summary. Where it is below 553, say that every count is conditional on that.
- Before you say that FRUS has nothing on a subject or a period, look for a volume that is not out
  yet. history.state.gov/historicaldocuments/status-of-the-series lists every one, by title and
  stage, as plain text. If you cannot go online, say that you did not check.

IDENTITY
- Documents are keyed (volume_id, document_id). ALWAYS join on both. Never on document_id alone.
- Cite every claim as volume_id/document_id. Never cite by title alone.
- Never use or report document_cache.rowid as an identifier.

EXCLUSIONS
- Exclude front matter (is_front_matter > 0) and editorial notes (is_editorial_note = 1) unless I
  ask for them. But do search the notes for the archives they cite: see ARCHIVAL SCOPE.
- NEVER read or quote summary_text or note_text. They are my own AI summaries and notes, not
  historical sources.
- Exclude cross_references where is_broken = 1.

KNOWN TRAPS — do not fall into these:
- The FTS tokenizer is porter stemming and unicode61 drops punctuation. Index terms are stems
  ('containment' -> 'contain'); a vocab lookup for a full word returning nothing means you used the
  wrong form. The converse bites harder: a phrase MATCH also returns a DIFFERENT word with the same
  stem ("commercial officer" returns "commercial office"; "national treatment" returns
  "most-favored-nation treatment"). A phrase count therefore carries TWO obligations, and they fail
  SEPARATELY. Measured over two rounds of a real investigation, all eight threads of the second
  round breached this rule, in four different ways: a bare `share` column, a phrase count with no
  share at all, an unlabelled share, and the correct form applied unevenly.
  (a) PUBLISH NO PHRASE COUNT WITHOUT ITS LITERAL SHARE. Regex over header+dateline+source_note+
      body_text concatenated and whitespace-collapsed, on an evenly spaced sample of 40 (never
      fewer than 30) from the (volume_id, document_id)-sorted hit list; the whole set under 300,
      and a census for a family you argue from. Run it TWICE and LABEL BOTH: STRICT = single
      spaces between the words; TOLERANT = each word allowed its inflections, and any run of
      space, hyphen, comma, parenthesis or full stop between them. Publish tolerant, strict beside
      it. AN UNLABELLED SHARE IS THE FAILURE THAT BITES: in this run, both "refutations" of a
      published 1.000 were just its strict share, every miss an inflection. Below 0.80 TOLERANT a
      family is unusable in its published form; read the misses before condemning one; and a 1.000
      share tests the stemmer, not the referent, so test the referent separately.
  (b) PUBLISH NO SHARE WITHOUT ITS DENOMINATOR, as "N of M", at the point of use. A share is a
      number a reader must be able to re-derive from what you printed; it is not a claim.
- body_text INCLUDES editorial footnotes. Term frequencies blend document and editor language.
- citation_era is a citation FORM (decimal, subject_numeric, lot_file, structured, cfpf, foreign,
  published, named_series, unrecognized), NOT a date. Never plot it as a timeline. subject_numeric
  is a Subject-Numeric File citation (February 1963–1973) in either wording, Department-led or
  National-Archives-led; its repository and series_name are stored as before. decimal likewise
  covers a decimal file number cited through the National Archives.
- cross_references.reference_type defaults body references to 'footnote'. It cannot support a
  body-vs-footnote split.
- document_sources (where a document CAME FROM, one row per document) and external_citations
  (what a footnote MENTIONS, many rows per document) must never be combined into one count.
- person_rollup is name-based clustering biased to under-merge; person counts are lower bounds.
- person_mentions covers TEI-tagged mentions only; tagging is uneven across volumes.
- Subject tags come from string matching, not semantic analysis. Treat as candidates. A tag may be
  a single bare word; verify with the literal-phrase query before counting.
- subject_tag_ids is always NULL. Ignore it.
- bm25() is negative; better matches are more negative. ORDER BY score ASC.
- SQLite LIKE is case-INSENSITIVE for ASCII; Python's `re` is case-SENSITIVE by default. The same
  literal test written once in SQL and once in Python returns two different sets and neither errors.
  Say which you used, and use one of them for a whole family.
- length(body_text) counts CHARACTERS; `wc -c` counts BYTES. This corpus is UTF-8 and the two
  disagree — frus1977-80v28/d206 is 35,125 characters and 36,615 bytes, and `wc -c` on a dumped
  file reports 36,616, counting the newline the dump added. The reading accounting the REPORTING
  block asks for is in characters.

REPORTING
- Show the exact SQL for every number you report — including SQL a script ran for you: paste the
  predicate, not just the script's name. WHERE A NUMBER DOES NOT COME FROM SQL AT ALL — a
  multi-stage pass over the TEI, a script over the bundled JSON — name the script, keep it and its
  output on disk, and say which file holds which number.
- DO NOT CLAIM YOUR LOG IS COMPLETE. **Declare what you left out instead.** End the log with an
  `ELIDED:` line naming every command body, id list or output you shortened, or `ELIDED: nothing`
  if that is true. A blanket "every command, verbatim" header is a violation of this rule even when
  it happens to be accurate, because it is unverifiable — and measured across twelve runs, every
  single log that carried one had an elided command body underneath it, once hiding a list of 42
  (volume_id, document_id) pairs where the memo said 43. You will need to elide a hundred-character
  `python3 -c` body; that is expected and permitted. Saying you did not is the failure.
- Give proportions as "N of M" with the denominator, never as a bare percentage.
- If a query returns no rows, say so explicitly and verify the query can return rows at all
  before drawing any conclusion from the emptiness.
- Do not quote text you have not retrieved in a result set in this session.
- Flag when a result is thin enough that it may reflect my partial library rather than the corpus.
- If you say an earlier pass was wrong, silent, or never read something: grep its FINAL files
  (after its fix pass), show the command, and put the change in a table with the decisive query
  run on BOTH sides.
- If you read documents, report how many you retrieved whole (captured length = length(body_text))
  and how many you quoted; keep the reading SELECT and the raw text on disk.

READER-FACING OUTPUT — the overview and the collection are for a historian, not for me
- Write the overview, and the collection's introduction, prose and notes, in plain prose for a
  reader who never sees the memo. No SQL, no table or column name, no volume_id/document_id
  string except inside a history.state.gov URL after an edition citation, no file path, no issue
  number. Those belong in the memo, which keeps every one.
- Under the title, say who wrote it, from what, and whether anyone has checked it: "An AI model
  wrote this overview from FRUS Explorer's copy of the 553 volumes published and digitized by
  December 31, 2026. No historian has checked it." Use this database's own count ("43 of the 553
  volumes") and today's date. After that, "I" is fine. Open the collection's introduction the same
  way. Never call an AI agent a "reader", "reviewer" or "critic" without saying that it is one.
- Then the bottom line, before any finding: one page, 500 words at most, in three parts. If it runs
  over, cut it.
  (1) WHAT FRUS CONTAINS. First, what the series holds on the question: the years, about how many
      documents, what kind (letters to and from posts, or Washington's own papers), and where it
      is thick or thin. Then the answer, told through the people, years and events that carry it,
      each cited. Where the question asks for a judgment, give your test and say it is yours.
  (2) WHERE FRUS POINTS IN THE ARCHIVES. Up to five series to open first, each with its title,
      record group or library, identifier, dates, access, what it would show, and whether it can
      be read online. Say what led you there: a source note, a footnote, an editorial note, a
      volume's list of sources, your own inference, or a title that fits and FRUS never cites.
  (3) WHAT FRUS CANNOT TELL YOU. Only what applies, each with where to look instead: volumes not
      yet published or digitized, by title; text withheld ("not declassified"); what volumes of
      that era did not print; the other side's records; events at home, in Congress or a business;
      causes and effects no document shows.
- Put the full lists of series after the findings, one for each route, never summed.
- Two things are not limits of FRUS: a word it never uses, when other words answer, and a document
  you did not read. Say those in "how this was done", and say there, once, that each search was
  tested. The terms, volumes and controls behind every absence go in the memo.
- In the text, cite a document by year, volume and number: "(1948, Volume VII, Document 506)".
  End with a list headed "Documents cited", each cited once in full as the printed edition —
  "Foreign Relations of the United States, 1958–1960, Volume VII, Part 1, Document 12" — then
  the history.state.gov URL. Never cite by title, date or correspondent alone.
- Give every number as a count of a named set in words ("about one document in seven among the
  43 volumes indexed"), rounded to what the comparison needs, and only the numbers the argument
  needs. "Three ways" and "four governments" are numbers too, and so are a count read in a
  document, a count of your own method ("one abbreviation set aside") and a comparison
  ("doubles"). Do not count the overview's or the collection's own parts ("the collection's
  sections", not "its six sections"), and say nothing of the memo. Before you finish, list every
  numeral and number-word in the overview and find each in the memo's trace table. Add the row
  for any you cannot find, or take the number out, and say you did.
- One claim to a sentence, and few sentences over 30 words. Put a quotation in its sentence or as
  a block quote with the short citation, and do not repeat a citation the paragraph gave.
- Say who did each thing: the people in the documents, FRUS's editors, FRUS Explorer, or you. An
  archive you inferred is your inference, not the editors' citation. "I read" means that you were
  given a document's whole text: say so the first time.
- State each fact once. Put the month first in a date ("June 14, 1971") and use American spelling.
  Write "series", "files" or "records" for what an archive holds, never "shelf", and "FRUS
  Explorer's copy of the series", never "the index", "the corpus" or "the bundle".
- If I pasted a model bottom line, follow its form and not its words.
- Every quotation in the overview is one the memo verified against its document; every document
  the overview cites is in the collection. Check both before you finish, and say you did.
- Explain a technical term the first time it appears, in the sentence, or do not use it: "the
  search treats 'clearing agreement' and 'clear agreement' as the same words", not "stem";
  "found", not "returned" or "hits"; "the volumes' source files", not "TEI".

SCOPING — applies whenever you are scanning the corpus to decide what to search for
- Run a POSITIVE control ("Department of State", expect nonzero in every volume) and a NEGATIVE
  control ("ZZZ_IMPOSSIBLE_ZZZ", expect 0) in the SAME pass. Report both. An absence is not a
  finding until the controls prove the scan works.
- [TEI] State your COUNTING SURFACE with every number: raw TEI, tag-stripped, or word-bounded.
  They disagree by up to 14% on this corpus. Prefer tag-stripped + whitespace-collapsed.
- [TEI] Never query a single literal. Count every spelling, hyphenation, plural, acronym and case
  variant and report the split. Acronyms often outnumber spelled forms. The index CANNOT do this:
  porter stemming folds `chiefs of mission` and `chiefs of missions` to one stem.
- FALSE-FRIEND TEST: for any term the question itself supplied, compute its share in the
  on-topic volumes and compare that to a control phrase's share. A term matching the baseline
  is measuring the corpus, not the question — say so and stop using it.
- Never scan a bare surname. Full-name and inverted-index forms only; <persName> markup covers
  only 4-10% of mentions and cannot disambiguate.
- Periodise on frus:doc-dateTime-min, NOT on the volume's series year. Say which you used.
- Never publish a term's decade shape as raw counts alone: the 1940s holds 74,043 dated documents
  and the 1870s 5,798. Give per-1,000 of that decade's dated non-apparatus documents beside every
  raw count, with the numerator's top-volume share — a small decade's rate can be one negotiation.
- [TEI] Separate document text from apparatus (front matter, abbreviation lists, footnotes,
  index) before publishing any density, or say explicitly that you have not. This database can
  drop front matter and editorial notes by column; it cannot separate a footnote from a body,
  because body_text contains both.
- Read the editors' chapter headings before writing queries. My modern phrasing for a subject
  is usually absent from the corpus; theirs is a repeating formula.
- A negative built from vocabulary postdating the period is circular. Before claiming the corpus
  lacks pre-YEAR coverage, scan terms contemporaries would have used — including the COUNTERPART's
  vocabulary (merchants, chambers, the foreign ministry), not only earlier names for the office.
  Head an absence by the name you tested, and put the founding document beside it if the thing is
  printed under another name.
- Suppress the FIRST edition where its second edition is also present: drop frus1951-54Iran
  and frus1969-76ve15p2, never the Ed2s that revise them (each prints every document of its
  first edition, and the ve15p2 Ed2 39 more); frus1977-80v09Ed2 has no first edition to fold.
  Say which surface you counted: the overlap is 718 documents in the vector artifacts and 701
  in this index with apparatus excluded.

ARCHIVAL SCOPE — do not stop at what FRUS printed
- FRUS is a SELECTION. Scoping is not finished when you know which volumes hold the question.
  Also establish which archival units it leads to. There are four channels. Report each one, always
  labelled, and NEVER summed:
    came-from   document_sources: where a printed document came from
    pointed-at  external_citations: what a footnote cites, usually unprinted
    note-cited  what an editorial note cites. No table holds it, so search document_cache:
                is_editorial_note = 1 AND is_front_matter = 0
                AND (body_text GLOB '*Lot [0-9MF]*' OR body_text GLOB '*Central F*'
                     OR body_text GLOB '*Library*' OR body_text GLOB '*National Archives*'
                     OR body_text GLOB '*RG [0-9]*'
                     OR body_text GLOB '*[0-9][0-9][0-9]*.[0-9][0-9]*/[0-9]*')
    consulted   volume_sources, kind = 'item': what a volume's editors say they used
- [JSON] Resolve as far as the bundled indexes reach, and report what you got. They are in the
  app bundle at /Applications/FRUS Explorer.app/Contents/Resources/ and in the public repository
  at FRUSExplorer/Resources/:
    collection-usage-index.json  -> ranked archival targets for any volume scope
    external-citation-index.json -> what the editors cited and did NOT print
    central-files-index.json     -> lot number -> record group + series NAID + entry number
    collection-authority.json    -> collection identity across spellings
    series-facts-index.json      -> creator, extent, inclusive date span, access status, facility
    lot-claimants-index.json     -> lots NARA divides across several series and the NAIDs several
                                    lots converge on
    presidential-library-catalog.json, volume-sources-index.json, decimal-class-labels.json,
    curated-lot-resolutions.json, digitized-ranges-index.json, roll-scans-index.json,
    accession-series-index.json
  THE CONTAINER SHAPES ARE NOT WHAT A READER GUESSES, and guessing costs a whole pass — one agent
    reported all eight of its target lots absent before it looked. `central-files-index.json` holds
    `lotFiles` as a LIST of rows keyed on a `lotNumber` field with spaces folded (`68 D 451` ->
    `68D451`), not a dict and not `lot`/`rawLot`. `lot-claimants-index.json` and
    `curated-lot-resolutions.json` each hold `lots` as a LIST of rows — but
    `volume-sources-index.json`'s top-level `lots` is a DICT and is EMPTY (those lots were folded
    into `central-files-index.json`; read its `majorCollections` instead). `series-facts-index.json`
    holds its rows under `byNaId` under one-letter keys that the top-level `legend` names; a key
    dereferences into a top-level vocabulary array only where its `into` says so, and `x`, `y0`,
    `y1`, `cy0`, `cy1` are literal values. In all of them the version key is `schemaVersion`; there
    is no `schema`. Read the file's own top-level keys before writing the accessor.
  accession-series-index.json keys on `<record group>/<accession>` and THE RECORD GROUP IS PART
    OF THE KEY: an FRC accession number is unique only within its group (`68A5612` is 1 series
    in RG 59 and 18 in RG 84). Match a FRUS "FRC Accession No. 71 A 6682" only against the group
    that citation sits in. Nothing in the app reads this file.
  decimal-class-labels.json gates itself: read `coverage.glossableYears` and gloss a key ONLY
    when the DOCUMENT's own date falls inside a listed span. Outside them the file has no gloss
    (`coverage.keyOutsideGlossableYears` says so) — composing anyway returns a plausible WRONG
    reading, not a miss, because the classification was renumbered in 1950.
- [JSON] Say what can be read online: where there is a scan or a microfilm, readers must use it and
  not the originals. Every roll in central-files-index.json's countrySeries is scanned, at its
  catalogURL; roll-scans-index.json lists the scanned rolls of the Numerical File, and
  digitized-ranges-index.json the scanned runs of decimal numbers. Any other series needs a browser,
  at catalog.archives.gov/id/<identifier>. If you have none, say once that you did not check.
- A CORPUS-SCOPING NEGATIVE IS NOT A RESEARCH NEGATIVE. "FRUS does not print this" is an
  invitation to answer "and here is the series that does". Never publish the first without
  having attempted the second.
- [JSON] Then look for series that fit and that FRUS never cites. Search the titles in
  presidential-library-catalog.json (libraries > collections > series) and
  accession-series-index.json (byAccession, field t) for the question's own words. A title is only
  a lead: say that FRUS does not cite the series, and whether you know more than its title.
- Label every archival count with its CHANNEL (one of the four, or a union you name) and its
  volume set. Two channels over one scope are two different numbers.
- NARA's creator attribution is a decoy surface like any other — measured at 56% precision on
  one route. Verify a series' creator heading before calling it on-topic.
- Before 1940, look for central files and not lots. central-files-index.json has the microfilm
  rolls of 1783–1910, and series-facts-index.json the decimal file of 1910–1963 (302021).
  Through August 14, 1906, FRUS prints almost no source notes: infer the series, and label it so.
- The pointed-at channel (external_citations) has no row before 1910-12-06, stores the citation
  fragment, not the sentence, and holds lot, library and central-file anchors only. Say so before
  ranking anything on it.
```

### Which surface answers which block

The block was measured at its **v1.19 length of 143 lines** and scored **100% compliance against a
no-rules control's 77.6%** (C-0b, 2026-09-06, `Planning/C0b-Falsifier-2026-09-06.md`) — so the block
below, not v1.10's shorter one, is the instrument. **At 181 lines it was re-measured by C-0c
(2026-09-06) at 95.2% against a 77.8% control** — the control replicating C-0b's 77.6% to
within 0.2 points on two entirely different questions. **The added length is not costing attention:
not one of the 26 items carried from C-0b lost a single run under the block, and every one of the
block arm's six violations falls on the two items scoring the rules v1.20 rewrote.** One of those,
the SQL/log rule, scored **0 of 4** there; v1.21 rewrote it again and **C-0d measured the 184-line
text at 99.2%, with that rule at 4 of 4**. Records: `Planning/C0c-Falsifier-2026-09-06.md` and
`Planning/C0d-Falsifier-2026-09-06.md`. From v1.41 to v1.67 the block was 221 lines. Its
READER-FACING OUTPUT section was the one the reader-facing tier ran as arm W, which over four runs
lost two more of the 35 items than the 205-line text
(`Planning/C-3-Reader-Facing-Tier-Results-2026-10-31.md`), with three lines that v1.41 added (§3a).
**The block is now 265 lines, and no run has measured what has changed since.** That is four lines at
v1.68; the whole READER-FACING OUTPUT section at v1.69; and at v1.71 the volumes not yet out, the four
archival channels, what can be read online, and the series that FRUS never cites.
It was separately measured to hold across a doubled
session at its v1.10 length (C-2); that survival test has not been repeated on the longer text. Its
blocks are not equally reachable in any case. This is what an agent handed only the database can and cannot do:

| Block | Surface | If the surface is missing |
|---|---|---|
| COVERAGE, IDENTITY, REPORTING | This database | — |
| EXCLUSIONS | This database — and **already applied** in the app's export, see [§4.7](#47-what-the-apps-export-adds) | — |
| KNOWN TRAPS | This database, except the stemming trap, which is a *warning about* the database | — |
| SCOPING: controls, false-friend test, surnames, periodisation, editors' headings, edition fold | This database | — |
| SCOPING: counting surface, variant expansion, apparatus split | **The TEI XML** | Say the number is unavailable. A stem count is not a variant count. |
| ARCHIVAL SCOPE, and §5's subject and volume-metadata joins | **The bundled JSON** | Say the archival half did not run. Do not report it as an archival absence — see [§14.11](#1411-the-second-half-of-scoping-where-the-documents-came-from-and-point-at). |
| ARCHIVAL SCOPE: a `[HARVEST]` count | **The offline record-group harvest**, only when the brief names its path | Say the surface is unavailable. A bundled count is a projection of it, not a substitute — see [§14.11](#1411-the-second-half-of-scoping-where-the-documents-came-from-and-point-at). |
| COVERAGE: the volumes not yet out. ARCHIVAL SCOPE: whether a series outside the bundled lists is online | **The web**: the Office's [status page](https://history.state.gov/historicaldocuments/status-of-the-series), which any agent can fetch as text, and the National Archives Catalog, which needs a browser | Say that it was not checked. |
| SEMANTIC VECTORS, [§A.8](#a8-what-the-vectors-cannot-tell-you)'s addendum, pasted in when the brief hands over the artifacts | **The vector artifacts** ([§A.1](#a1-what-ships-and-where)): the bundle's index, sign vectors and map for all 553 volumes, and Tier-2 shards for fetched volumes only | The memo's VECTORS section reads "none" ([§14.16](#1416-what-a-round-owes-the-historian-beyond-the-memo)). A missing neighbour is not evidence that none exists ([§A.8](#a8-what-the-vectors-cannot-tell-you)). |

Four of these stop depending on the agent's memory when the copy comes from the app's own export,
because a view enforces them. The rest do not, and no wording of the block changes that.

---

## 13. Recording a run so it can be reproduced

A finding you cannot reproduce is a finding you cannot publish. The database does not fully
self-describe, so capture these alongside your results:

| Record | Where to get it |
|---|---|
| Date of the copy | When you ran `.backup`. |
| App build and version | FRUS Explorer ▸ About FRUS Explorer. |
| Index format version | `installedIndexVersion`, in the JSON that **Copy Research-State Record** copies (Settings ▸ Library ▸ Volumes & Storage ▸ Advanced; before 1.1.1 the index's status line there printed it too) — this is the parser generation that built your rows, and it changes what is extracted. |
| Indexed volume list | `SELECT DISTINCT volume_id FROM document_cache ORDER BY 1;` — save the full list, not the count. |
| Subject vocabulary digest | `SELECT DISTINCT digest FROM document_subject_volumes;` if you used subjects. |
| The vector artifacts' generation, if the brief handed them over | `provenanceDigest` and `generated` in `semantic-vectors-index.json`, and `generated` in `semantic-map-index.json`. The Research-State Record below carries the digest, and an app export's `research_provenance` carries it as `semantic_provenance_digest`. A regeneration moves every neighbour list ([§A.8](#a8-what-the-vectors-cannot-tell-you)). |
| The queries themselves | Verbatim, in a file, with their result counts — **the pattern actually executed**, every disjunct included; a TEI, heading or JSON regex is a query for this purpose. Keep the log per agent session; a reading claim with no retrieval line in it is unverified. |
| Whether the copy contains your own writing, and how many rows | On an app export, `SELECT value FROM research_provenance WHERE key='my_writing_included'`. On a hand-made `.backup` nothing records it: if you did not strip them ([§11](#11-safety-privacy-and-what-leaves-your-machine)), count them — `SELECT COUNT(summary_text), COUNT(note_text), COUNT(user_tag_ids) FROM document_cache` — and state that no agent read those columns. |
| The agent model(s), the number of sessions including the ones that died, the run identifier your harness assigns, and what it cost | Your harness's log and usage accounting. If the model changed mid-run, say which agents ran on which. |
| The exact text each agent was given | The house-rules block *as pasted*, with everything you appended to it (resources, tooling notes), saved as a file. Two agents given different texts are two different instruments. |
| Tool versions | `sqlite3 --version`; `python3 -c 'import sqlite3, sys; print(sqlite3.sqlite_version, sys.version)'`; the harness version. |

**The app can now hand you the index-side rows.** Settings ▸ Library ▸ Volumes & Storage ▸ Advanced
▸ **Copy Research-State Record** puts a small JSON on the clipboard carrying the date, the app build
and version, *both* index-version pairs (installed and current, for the date index and the FTS
schema), the sorted indexed-volume list, the subject-vocabulary digests, and the semantic provenance
digest. Paste it beside your results.

Two of those rows it deliberately does not carry, and the four rows after the queries it cannot:
the model and sessions, the prompt text, the tool versions and the writing count live in your
harness and your copy, not in the app. **The queries** stay yours — the app already exports them
with their hit counts, including the recorded zeros a claim of absence rests on, through the method
appendix on a collection export; a thinner second copy here would be worse. And the **date of the
copy** in the table above means when *you* ran `.backup`, which the app cannot know; the record
stamps when the record was taken, which is the honest thing it can say.

It also carries one row this table does not ask for, because the table predates it: the **FTS schema
version**, a second stamp that independently triggers a rebuild. A record showing a matched date-index
pair while that one disagrees is an index mid-migration.

Two of these change under your feet in normal use. Downloading more volumes changes every count.
An app update can raise the index format version and trigger a background re-index, which changes
extraction output for rows you already had. If a number matters, re-derive it after any update
rather than assuming it held.

---

## 14. Scoping a question before you answer it

Everything above assumes you already know what to search for. That assumption is where
machine-assisted work here actually fails. This section is the record of three scoping runs in
2026-08 — on U.S.–Cuba contacts after 1961, on the State Department and wartime critical-materials
supply, and on Foreign Service reform — each measured over the local TEI corpus with controls, and
each adversarially re-measured afterwards, and of a fourth investigation in 2026-09, on commercial
diplomacy, run in three rounds with the §12 block pasted into every agent (§§14.12–14.15 are largely
its record). In the three 2026-08 runs the errors clustered *before* the first substantive query.
Every figure below was measured; none is illustrative.

Note the scope shift: §§1–13 are about the SQLite index. This section is mostly about scanning the
TEI corpus directly, which is what scoping requires — you are deciding which volumes to index-search
at all, and the manifest plus the raw XML answer that faster than SQL does.

**Scoping has two halves, and §§14.1–14.9 are only the first.** Establishing which volumes hold your
question is necessary and not sufficient: FRUS is a published selection, so the second half is
establishing which archival units those documents came out of and which units their footnotes point
at. [§14.11](#1411-the-second-half-of-scoping-where-the-documents-came-from-and-point-at) is that
half. All three 2026-08 runs skipped it, which is why it is stated as a rule rather than an
option — the omission was invisible from inside the work and had to be found by someone asking.

### 14.1 The scoping pass is most of the work

A research question rarely maps onto the corpus the way its prose suggests. Measured:

- A question about U.S.–Cuba contacts "after 1961" has no volume of its own past **January 1981**.
  The 1981–1988 subseries has thirteen volumes out, and the two on the Caribbean, vol. XVII, parts 1
  and 2, aren't among them: they're being cleared. Later documents do mention Cuba, 241 of them, but
  in volumes on other subjects, and none has it in its heading. So the answer past that date is "not
  yet published", and not "nothing" ([§10](#10-what-frus-is-as-evidence)).
- A question about wartime supply chains touches **99 volumes and 84,664 documents**.
- A question about Foreign Service reform is served by roughly **five volumes and 1,850 documents**,
  0.59% of the corpus.

Two orders of magnitude separate those three, and nothing in the questions themselves predicts it.
Budget the scoping pass accordingly, and finish it before curating anything.

### 14.2 Run a positive and a negative control in the same pass

An absence is not a finding until a control proves the scan could have found something. Use a term
you are confident appears (`Department of State` returns **178,311** occurrences in 552 of 552
volumes) and a string you are confident does not (`ZZZ_IMPOSSIBLE_ZZZ`, 0). Both in the same read,
over the same files, reported with the result.

This is not ceremony. A first probe in one of these runs returned zero for all fifteen terms because
the shell's working directory reset between commands and the glob matched nothing; the scan was
silently searching an empty file list. A control would have caught it in one line. Related: an
unquoted shell variable holding many space-containing paths fails as `File name too long` — prefer a
`python3` heredoc with absolute paths over shell globbing — and GNU `timeout` does not exist on macOS
(`command not found: timeout`; neither does `gtimeout`); guard a long scan with
`perl -e 'alarm 600; exec @ARGV' python3 scan.py …` or a Python-side alarm instead.

**Compare the control, do not just observe it.** "Nonzero in every volume" proves the scan runs; it
does not prove the surface is whole. One heading census reported its control as 201 and never
compared it — the true figure on that surface was 450, and the census had silently dropped every
heading over 200 characters. One TEI table's control was 16% low and passed; every phrase row in it
was 13–61% low, the line-wrap signature. Record the reference for your surface and treat a control
materially below it (the two failures were 16% and 55% low) as a surface defect — a line-wrap, a
length cap, a filtered file. References measured on the 2026-08-31 `.backup` of a full 552-volume
index and the manifest's 552 TEI files, `Department of State`:

| surface | reference |
|---|---|
| FTS `"department of state"`, apparatus excluded, Ed2 dropped | 93,418 documents / 549 volumes |
| raw XML, 550 manifest files (the two folded Ed2 volumes excluded; the 178,311 above is over all 552) | ~177,900 occurrences (177,893 / 177,091 on two agents' folds) |
| inside `<div type="document">`, tag-stripped and collapsed | 152,197 hits / 548 volumes |
| titled `volume_structures` nodes (all levels, front and index included) | 450 of 25,103 |
| body chapter / subchapter / compilation / section `<head>`s | 260 in 107 volumes |
| `external_citations.raw_text LIKE '%RG 59%'` | 781 rows |

The last row is a control for an index from before version 76 only: from 76 the table reads the
post-1963 central files (decision 191), whose citations print RG 59, and a full index holds 9,165
such rows. The first two rows drop the second editions, as §12 did until v1.44. Dropping the first editions
instead adds 4 documents to the first (93,824 against 93,828 at index version 71) and 9
occurrences to the second (in the TEI of 2026-11-03).

A scan of a bundled artifact needs its own positive control (consular roll titles: `despatch` 3,355
of 3,357). A random control is reported with its seed and as a mean over several draws — one
headline random unclustered share was the lowest of thirty seeds (25.6 against a mean of 27.9,
sd 0.98).

**Nor does a control see what was excluded before the scan began.** Four surface-narrowing
shapes produced false absences in one run, each caught by a verifier in one query: a heading file
pre-filtered by a topic regex (a head reading "Reorganization Plan No. II" could never enter it); a
`<body>`-only heading pass (FRUS puts administrative statements in `<back>` appendices —
frus1944v01's "Reorganization of the Department of State" is one, stored `is_editorial_note = 0`);
a census built from `header LIKE` prefixes copied from the documents already found ("a pattern list
built from its own answers"); and the apparatus exclusion itself — `is_front_matter = 0 AND
is_editorial_note = 0` is right for a count and wrong for an absence claim, and one run's "barely
exists" institution was in a 1900 presidential message stored as front matter. Build a census from
a superset scan with a stated inclusion rule, never by enumeration, and re-run every zero with the
exclusion lifted.

### 14.3 Say which text surface you counted

**The shape of the file, since three scans in one run got it wrong.** A document is `<div …
type="document" xml:id="dN">` whose start tag spans several lines with one attribute per line —
measured over the first 150 manifest volumes, 150 of 150 have this shape and a single-line regex
`<div[^>\n]*type="document"[^>\n]*>` finds 0 of 97,483 documents; §14.2's controls do not catch
it, because they count a phrase, not documents, and a scan that found zero documents and 178,311
control hits passes both. Parse, or scan across newlines. The same div carries
`subtype="historical-document"` or `subtype="editorial-note"`, and a regex for `type=` that is not
anchored (`(?<![-\w])type=`) matches `subtype=` first and recognises no document at all (one
thread's whole first TEI table was built that way). Each document div carries
`frus:doc-dateTime-min`/`-max`. Headings are the `<head>` of *non*-document divs, and they live in
`<front>`, `<body>` **and `<back>`** — FRUS puts administrative statements in `<back>` appendices,
so a `<body>`-only heading pass is a narrowed surface in §14.2's sense. Prefer a parser
(`lxml`/`ElementTree`) with the manifest as the file list, never a shell glob over the 694 files on
disk (the manifest names 553).

Raw TEI, tag-stripped text, and word-bounded tokens are three different measurements of the same
corpus, and on FRUS they disagree materially, because the XML hard-wraps prose and inline markup
interrupts phrases. Measured on one control phrase across 99 volumes:

| Surface | Count | Relative |
|---|---|---|
| Tag-stripped + whitespace-collapsed | 16,696 | baseline |
| Raw TEI with whitespace collapsed | 16,670 | −0.2% |
| Raw TEI, uncollapsed | 14,362 | **−14.0%** |

In the densest single volume the naive surface was 19% low. Prefer tag-stripped and
whitespace-collapsed, and state it. The inverse case exists too: a term appearing inside markup
reads *high* on raw TEI — `Safehaven` returns 266 raw against 251 in text, because 15 occurrences
live in attribute values.

### 14.4 One literal is never enough

Every scoping run found the same class of defect, and in one case two agents published **214** and
**142** for the same string without either noticing — a hyphen fold (`ball bearing` 142 +
`ball-bearing` 72). Query every form and report the split.

| Split | Counts | Why it matters |
|---|---|---|
| `wolfram` / `tungsten` | 1,083 / 475 | Same ore, **different top volumes** — 81% Europe vs 45% Far East. Either alone loses a whole theatre. |
| `Proclaimed List` / blacklist family | 2,327 / 354 | The official name outnumbers all four colloquial spellings 6.6 : 1. |
| `chief of mission` / `chiefs of mission` / `chiefs of missions` | 1,687 / 1,651 / 170 | The obvious plural is the *wrong* one; a singular-only query loses half. |
| `Lend-Lease` / `Lend Lease` | 7,509 / 585 | |
| `chrome` / `chromium` / `chromite` | 850 / 51 / 26 | The diplomatic files say *chrome*. |
| `\bFSS\b` vs `FSSO`, `\bFSR\b` vs `FSRU` | — | Word boundaries dropped **441 occurrences** of the purest vocabulary in that question, 88.7% of it in the target volumes. |
| `Reorganization Plan No. II` / `No. 2` | 0 / 20 documents in 6 volumes | The corpus writes Arabic numerals. |

**Case is a variant too.** Telegrams write 'Commercial attaché reports…' and prose 'the foreign trade
advisers of the Department'; one family that scanned only the capitalised form was 47% low, another
40%. Run each family once case-insensitively as a control and reconcile the difference.

Two corollaries. **Acronyms frequently outnumber spelled forms** — `FEA` 1,048 > *Foreign Economic
Administration* 841; `MEW` 451 > *Ministry of Economic Warfare* 322; `UKCC` is **4.6×** its spelled
form; `EEO` 198 > *equal employment* 140. A term list built from spelled forms alone can be 40–460%
low. And **not every suspected split is real**: `aluminium` returns 3 against `aluminum` 207. Measure
rather than assume in both directions.

### 14.5 The false-friend test: compare a term's concentration to the corpus baseline

The most dangerous terms are the ones the research question supplies. A cheap, decisive test: compute
what share of a term's occurrences fall in the volumes you believe are on-topic, and compare that
share to the same figure for an ordinary control phrase. **A term whose concentration matches the
baseline is measuring the corpus, not your question.**

Worked: for the Foreign Service question the control's target-volume share was 2.8%. `reform` —
20,519 occurrences in 514 of 552 volumes — came in at **2.96%**. A uniform random sample of 40
occurrences contained **zero** about the U.S. Foreign Service; 38 were about foreign countries' land,
currency and constitutional reforms.

Others found the same way, each stated as *raw count → share actually on topic*:

- `Herter` 8,655 → **0.13%** the Herter Committee; the rest is Christian Herter as Secretary of State.
- `Director General` 3,442 in 440 volumes → **3.3%** the Foreign Service office; the rest are
  Directors General of the Imperial Railway, of Telegraphs, of Military Education.
- `examination` 16,868 → target share **1.9%, below the 2.8% baseline** — actively anti-correlated.
- `equal opportunity` 628 → essentially none; it is the **Open Door** formula.
- `minority` 8,977 → peaks in the 1910s; the Paris Peace Conference minorities treaties.
- `Inspector General` 1,243 → peaks in 1930s China volumes: the Chinese Maritime Customs.
- `cone` 440 → 157 the career track, 176 the *Southern* Cone, ~108 volcanic and pine.
- `Macomber` 689 → ~14% the management reformer; the rest a serving ambassador.

Substring matching adds its own: a scan for `Herter Report` returned 21 where the truth is 3, because
it was matching **"Herter reported"**.

Personal names are the worst case and cannot be repaired by first name or by markup. `Davies` 2,807
→ at most 27 John Paton (**0.96%**). `Vincent` 2,101 → 164 John Carter, against 421 *President
Vincent* of Haiti. And `<persName>` does not rescue you: only 4–10% of these mentions sit inside one,
so filtering on entity tags discards 90–96% of the real mentions rather than disambiguating them
(compare [§7.5](#75-person-identity-is-clustered-with-a-deliberate-under-merge-bias)).

**The concentration test has a blind spot: a term can be dense in the right volumes and still name
the wrong actor.** Institutional titles are shared across governments and across decades — every
embassy has a commercial attaché, every trade ministry a department of commerce. So run a second
test on any office, title or institution the question supplies: **the actor test** — draw a seeded
sample of at least 100 (or the whole set under ~1,500; a 30-document read gave 10% foreign where
the full pass gave 17%), read the qualifying adjective or possessor before the term, and report the
split *U.S. / named foreign / unmarked*. Report it even when it does not overturn the count. Three
shapes, each measured on this corpus: (1) titles every government uses — attaché, counselor,
commissioner, commercial section (`commercial counselor` cleared the concentration test and was 72%
other governments' officers; `trade mission` 73% foreign delegations, and one Tibetan mission put a
volume at rank 16 of 550); (2) institutions that exist in several countries and predate the U.S.
one — `Department of Commerce` before 1903 and `Tariff Commission` before 1916 are foreign ministries
and commissions; (3) one name, two men or two offices — `Julius Klein` ("Dr." of Commerce and
"General" of the Jewish War Veterans), `Governor Herter` 42% before the office the row was labelled
with. Put the question's own list in the house-rules block you paste: the one such line one run
carried ("'commercial agent' was a consular rank in the 19th century … titles are false friends until
tested") was handled correctly by every one of eight reports that met the term.

**A decoy the concentration test passes: the subject's own letterhead.** When a phrase is also the
name of an office, a committee or a division, its hits include every document that office signed —
on-topic by concentration, and not a use of the phrase. Measured: `"commercial policy"` lifts 3.17×
over its on-topic volumes against a control's 0.75× and passes this test outright; read, **246 of
its 1,265 documents carry the phrase only as the *Division of Commercial Policy*'s letterhead**, and
because that Division existed in the 1940s, the unsplit count put the family's peak in the wrong
decade. `"economic foreign policy"` is a proper noun in **64 of 112** (the Executive Committee on
Economic Foreign Policy); `"trade policy"` attaches an office name in 242 of 1,422, and 194 have no
other use. The 47% headline correction in §14.12 was the same defect, found once before.
**Rule: before publishing a count for any phrase that is also an institution's name, split it into
analytic use and proper-noun use, and publish both.** The split is a regex for the office forms
(*Division of …*, *Office of …*, *Committee on …*) over the sample §7.1's literal-share protocol
already draws, with a third bucket for documents carrying only the office form — and the office
forms are themselves a succession with date spans (*Division of Commercial Policy and Agreements*
1941–45, 83 documents; *Division of Commercial Policy* 1944–50, 130; *… and Trade Agreements* 1), so
enumerate the successors. A decade rate computed on the unsplit family is not comparable with one
computed on the split.

### 14.6 A negative built from anachronistic vocabulary is circular

This is the subtlest error the three 2026-08 runs produced, and it nearly shipped.

A scoping pass reported a clean **12× density step at 1960** for Foreign Service reform vocabulary
and offered it as evidence about FRUS's coverage. The adversarial pass found that **at least eleven
of its twenty markers name institutions, statutes or people that did not exist before 1946** — the
Foreign Service Institute (1947), the Director General (1946), AFSA, the Herter Committee, Macomber.
The step partly measured *when those institutions were founded*, not what FRUS printed.

The correction was immediate: the one era-appropriate term anyone scanned, `civil service reform`,
turned up a real **1871–1897 cluster** the scoping pass had reduced to "1 hit each".

**Rule: a negative measured with the target period's own vocabulary is evidence; a negative measured
with a later period's vocabulary is a tautology.** Before asserting the corpus lacks coverage of
something before year Y, scan terms contemporaries would have used. This generalises well past that
question — it applies to any long-run corpus and to every "the record is silent on X" claim.

The commonest instance is a statute. Eponyms are retrospective: on document text the *Rogers Act* is
named in one historical document in 552 volumes (frus1977-80v28/d166, 1979), while its own decade
wrote "the Rogers bill" (1923, ×3) and "the Act of May 24, 1924" (1927, ×2). The Foreign Service Act
of 1946 enters document text in 1946 as "Public Law 724" and "60 Stat. 999", not under its title;
the 1914 attaché appropriation is "(38 Stat. L. 500)" — and the *Stat.* form has its own variants
(`"38 stat 500"` matches 0, `"38 stat l 500"` matches 1); the tariff of 1930 is "the tariff act of
1930" 218 times and "Hawley-Smoot" 38. Before publishing "the statute is not named", scan the
act-of-date form, the public-law number, the *Stat.* citation and the bill name.

Two forms of the same error bit a run that had the sentence above pasted into every agent. **The
contemporaries' vocabulary for a relation is the counterpart's, not an older name for the office.**
Over 39,800 documents dated before 1906 the Commerce field service's own nouns return almost nothing
(`"commercial attache"` 1, `"trade commissioner"` 0) and the run published the era as institutionally
silent; the same window returns `"commercial interests"` 338 documents, `"american merchants"` 321,
`"chamber of commerce"` 227, `"board of trade"` 132 — consuls and ministers dealing with named
merchants and chambers. Scan for the counterpart, the object and the transaction, not only for
earlier names of the institution. And **head an absence by what was tested**: "FRUS does not print
the United States and Foreign Commercial Service" was a true count of a post-1980 statutory name (0
in 552 volumes) over a founding that is printed, as a description under the earlier name, in two
1979 documents the same memo had read and quoted — and the next pass re-discovered, then
over-claimed, what the first had already found. "FRUS never uses the name X; the founding is printed
at Y under name Z" is the finding. (Spelling of numbered instruments is §14.4: `No. II` is 0, `No. 2`
is 20.)

### 14.7 Two things that quietly turn a claim into a claim about something else

**Volume year is not document date.** Every periodisation in the first pass of two runs bucketed by
the *volume's* series year. Each `<div type="document">` carries `frus:doc-dateTime-min`/`-max` — the
same editorial dates [§4.3](#43-derived-structure) exposes as `document_dates` — and reading them
costs nothing extra in the same pass. Until you do, a claim like "the Board of Economic Warfare
appears in 1942–43" is a claim about how FRUS was assembled as much as about the agency. State which
you measured. Document date is a range: see §6.4's four traps before publishing a chronology.

**Apparatus is not document text.** Front matter, abbreviation lists, editorial footnotes and the
back-of-book index are all inside the file, and no keyword scan separates them by default.
`type="index"` divs are present in 98 of 99 volumes in one run's scope. Measured effects: index and
front matter hold 5.9% of the corpus's text but carry **18.6%** of `Foreign Service`, 20.0% of bare
capital `Service`, 16.0% of `FSO` — and *the enrichment worsens inside the on-topic volumes*, because
those carry the longest persons lists. In the anchor volume of one question, **335 of 984 marker hits
were bare grade acronyms**, and an agent discovered three of those acronyms by reading that volume's
abbreviation list. Three of the four literal `Rogers Act` occurrences in the TEI are footnote
glosses or index entries; the fourth is a 1979 memorandum's own prose (frus1977-80v28/d166 — the
one document that survives §7.1's eight-document FTS count once its seven *Rogers, Acting*
collisions are removed).

**Two consequences for dates.** An *earliest occurrence* or *first appearance* claim is a
body-surface claim: editors gloss institutions by their later names, so on `body_text` a term
routinely appears before its referent exists — "Foreign Service officer" in a 1922 document (a
footnote, two years before the Rogers Act); "Uruguay Round" in 1985 (a footnote, a year before the
round opened, whose own text says "began in September 1986"); "Bureau of Foreign and Domestic
Commerce" in a 1910 document (an editors' parenthetical; the bureau dates from 1912). Verify every
*earliest* on the TEI with `<note>` stripped, or label it "earliest on `body_text`, footnotes
included". Measured footnote-only shares for institutional families on this corpus run 10–46% of the
FTS document count (`office of international trade` 45.8%; `Foreign Agricultural Service` 34.4%;
`commercial attaché` 11.9%). And an editorial note's `date_iso` is the opening of the span it
narrates (§4.3).

Until you scope hits to their enclosing `<div type="document">`, *"this volume is about X"* and
*"this volume indexes X"* are indistinguishable in every number you publish. This project has already
measured the analogous ratio for cross-references at **94.6% editorial footnote** — see
[§7.3](#73-reference_type-defaults-body-references-to-footnote) — so the skew is the expectation, not
the exception.

**A title is not an office.** When a post moves between departments by statute, the same words name
two employers either side of the date — *commercial attaché* is the Department of Commerce's officer
before 1 July 1939 (Reorganization Plan No. II) and the Foreign Service's after. Split the family at
the date and publish both halves; the undivided decade table read "its peak is after 1939" where
the single peak year, 1936, sits inside the earlier employer's life (632 / 417 across the date, 89
volumes each side). And when two censuses of one institution run opposite ways — 21 documents as
*author*, 123 as *subject* — publish the base beside each direction: a direction on 21 documents
describes 21 documents, not a curve.

### 14.8 The editors' own headings are the highest-precision handle

FRUS volumes carry chapter and section headings — `<head>` inside non-`type="document"` divs — and
the editors reused boilerplate. Where a formula exists it beats term retrieval outright.

For wartime materials, `procure for the United States strategic materials from <country>` returns
**16 headings at ~100% precision**, enumerating the country chapters; three parent headings
(`frus1939v01` "Measures to secure adequate supplies of raw materials:", and its 1940 and 1941
siblings) organise the whole 1939–41 material into subchapter trees. For the Department itself,
`Managing the Department of State` is a verbatim repeated chapter title in exactly two volumes —
corpus-wide only three headings begin `Managing`.

The corollary is a warning about your own vocabulary. **`supply chain` occurs once in all 552
volumes.** The editors' umbrella term is `strategic materials` (24 headings, and only 1937–1945).
Likewise `reform of the Foreign Service`, `reform the Foreign Service` and `modernization of the
Foreign Service` are all **zero**; what FRUS writes is `Foreign Service reform` (8 occurrences, 2
volumes). And the editors head institutions but not abstractions: `economic warfare` returns **0
headings against 1,358 body occurrences**, while `Rubber Reserve Company` gets 12. Read the headings
before writing queries; they are cheap (24,996 non-document headings corpus-wide) and they tell you
the corpus's own words for your subject.

### 14.9 Where the corpus double-counts itself

The 553 bundled volumes include **three second editions** — `frus1951-54IranEd2`,
`frus1969-76ve15p2Ed2`, `frus1977-80v09Ed2` — and for two of them the first edition ships as well.
Both editions appear in `manifest.json` and in `semantic-vectors-index.json`; this is deliberate
publishing, not a defect — but suppress the first edition where its second edition is present
before computing any share.

**And name your surface when you state the size of the overlap**, because §14.3 applies to this
number too and the two available surfaces disagree:

| Surface | Iran pair, first / second | ve15p2 pair, first / second | Overlap |
|---|---|---|---|
| `semantic-vectors-index.json` | 375 / 375 | 343 / 382 | **718** |
| `document_cache`, apparatus excluded | 358 / 358 | 343 / 382 | **701** |

**The two editions are not interchangeable, which is why the choice of which to drop is not
neutral.** Measured over a full 553-volume index at index version 71: the Iran pair shares **377
document ids** and **350** of them carry identical `body_text`, and the `ve15p2` pair shares 346
ids with 335 identical. In both pairs the `Ed2` is the *later* publication (2018 over 2017; 2021
over 2014), and it prints every document of its first edition, counted by
[§4.2](#42-corpus-text)'s predicate: the Iran editions print the same 375, and the `ve15p2` `Ed2`
prints the first edition's 343 and **39 more** (`d344` to `d382`, 17 April 1973 to 6 December
1976). So the fold — suppress the first edition — loses no document and keeps the editors' later
text. The fold this guide gave until v1.44, suppressing the `Ed2`, kept the earlier text and left
the 39 out of every count. Changing it adds them to the 1970s' dated documents and moves no other
decade ([§6.4](#64-time-series-with-an-honest-denominator)). Of the shared documents, 34 differ in
text (25 Iran, 9 `ve15p2`), 23 in their stored date (8 and 15), and 12 in their subject tags (6
and 6), 9 of those with the same text and date. So a figure this guide states with the second
editions folded can differ from yours in those documents and the 39: re-run it under the fold you
use before you compare. If a claim turns on how a first edition worded a document, read that
volume.

**The vectors find the copies the ids do not.** The second editions are the only copies that share
an id. Elsewhere one document is printed twice under two ids: an annual volume's despatch again in
an appendix volume (`frus1881/d405` is `frus1894app2/d394`), Litvinov's letter to Roosevelt of 16
November 1933 in both `frus1933v02` and `frus1933-39`, one memorandum in two subject volumes of the
1969–1976, 1977–1980 and 1981–1988 subseries, each copy with its own source note. Measured at the
2026-10-15 generation: the second editions' shared documents whose text is identical sit at
Hamming 0 to 15 of 512 (618 of 684 at 0). Of a seeded sample of 2,000 documents, the second
editions left out on both sides, the 6 whose nearest neighbour in the corpus sat under 25 were each
the same document printed in another volume under the same date; of the 29 more between 25 and 39,
about two in three were copies and the rest distinct documents of one exchange — a note and its
reply of the same day (`frus1926v02/d231`, `d232`), a draft report and the report (`frus1943/d147`,
`d150`), two meetings of one group five days apart (`frus1969-76v08/d145`, `d149`). So before any
count over a set you built, take each member's nearest neighbour within the set. A pair under about
25 is a copy until you have read both, and a pair under about 40 with the same date and
correspondents is one to read before you count it; cite one copy, say which, and count it once.
The lines are this generation's distances: recompute the random-pair baseline at the digest in use
([§A.5](#a5-what-an-agent-can-do-with-no-model)) and expect them to move with it.

Related, and worth stating once: the TEI's `<div type="document">`s, the semantic artifacts' rows
and the index's documents under [§4.2](#42-corpus-text)'s predicate all count **314,616**, matched
by id, at index version 71 and the 2026-10-15 generation. `document_cache` has **321,749** rows,
because front matter (1,103) and sections (6,030) have rows too, and a `COUNT(*)` over it counts
them: the 316,839 some of this project's documents give was that count on 2026-07-30, not a count
of documents. Whichever you use, name it — a run that publishes densities to two decimals owes the
reader its denominator.

### 14.10 Two bundled artifacts that scope the corpus

The app ships 38 bundled JSON resources (29,136,429 bytes in version 1.0, build 1787). Two of them
scope a question against the *corpus*, and neither is obvious from the schema; the seventeen that
scope it against the *archives*, in fifteen rows, and the two cross-reference files tabled beside
them (`resolved-edge-index.json` and `cited-page-map.json`) are
[§14.11](#1411-the-second-half-of-scoping-where-the-documents-came-from-and-point-at).

**`volume-subject-profiles-index.json`** carries the Office of the Historian's own subject
vocabulary — 380 subjects in 13 categories, with a per-volume weighted profile. It includes a
`Department of State` category with a `Personnel: Foreign Service` subcategory, and ranking all 552
volumes by that subject's weight recovered the entire relevant volume family unprompted, in agreement
with an independent title scan and an independent density scan. Three routes agreeing is worth more
than any one of them.

The profiles vocabulary is 380 of the 491 document-level tags, and it is floored at both ends by the
generator's own parameters (`GENERICITY_THRESHOLD` 0.10, `MIN_DOC_COUNT` 2, `TOP_N` 15): a subject
tagging more than 10% of tagged documents is dropped as generic (*Trade relations*, df 29,433 of
238,302 = 12.35%), and a subject that never places two documents in one volume's top 15 never
appears (*Consular service*, df 237; *Joint Commercial Commission*, df 28). A subject's absence from
the profiles is by construction; rank it from `document_subject_refs` instead. Sum named subjects,
never a subcategory — *Trade and Commercial Policy/Agreements* has 17 members, eight of them prices,
wages and credit.

**`semantic-map-index.json`** carries 140 unsupervised cluster labels in the 2026-10-15 layout, the
one that ships (the 2026-10-10 layout before it had 172) — read `len(clusters)` from the file rather
than trusting this number.

**A cluster id is a row number, not a name.** Ids are assigned when the layout is built, and a
rebuild RE-PARTITIONS the corpus rather than renumbering it, so an id quoted in prose survives into
the next artifact still resolving, still plausible, and naming another subject entirely. Quote three
things and only three: the **label**, matched on WHOLE TERMS (`"tin" in c["terms"]`, never a
substring — `tinoco`, `constantinople` and `argentina` all contain it); the cluster's
`documentCount`; and the file's `generated` stamp beside `len(clusters)`. If either of the last two
has moved since your reading, the reading is void — and a measured SHARE over a cluster's members is
void first, because membership changes even where the label survives.

It is a fast test of whether
your subject forms a region of the corpus at all — and the answer differs sharply by question shape:

| Question | Clusters found | Reading |
|---|---|---|
| Wartime critical materials | **4** clusters, **2,017** documents in the 2026-10-10 layout — `wolfram, bowers, wendelin, jordana` (908); `chrome, clodius, numan, steinhardt` (364); `rubber, tin, chalkley, vile` (487); `salazar, lagen, azore, portuguese` (258). The 2026-09-09 layout also found four, at 2,514 documents (`jordana, wendelin, bowers, barcelona` 1,336; `chrome, turkish, clodius, numan` 436; `chalkley, rubber, tin, todd` 477; `salazar, azore, portuguese, lagen` 265), and the 2026-08-16 layout four at 2,405. The labels read differently each time: `wolfram` and `vile` left in the second layout and are back in the third, `hayes` and `gwatkin` are still gone — so re-derive before quoting any of them | Sustained named negotiations cluster hard, and did so across two relayouts, though the documents counted fell by a fifth in the second. The vector layer is the right instrument. |
| Foreign Service reform | **0** of 171 in the 2026-09-09 layout (controls pass: 13 match `soviet`, 3 match `nuclear`). The 2026-10-10 layout has not been put to the same test; its controls read 11 and 3 of 172, and one of its labels now carries Foreign Service terms: `human, fso, eeo, fsr`, 313 documents, 134 of them in `frus1977-80v02` and 92 in `frus1977-80v28` | This institution did not form a labelled region in the layout tested — but read the claim narrowly, and as a claim about that layout: a relayout that added 47 documents on another subject produced a label the zero would not have survived. Some institutions do cluster in both: `nsc, cig, cia, intelligence` is the thirtieth-largest region at 1,733 documents (`cia, nsc, dci, intelligence` was the seventeenth at 2,441). |
| Commercial diplomacy, 1930s | label test: **1** of 179 in the 2026-08-16 layout (controls pass). Cluster-purity harvest: 4 clusters at 25–59% RTAA-stratum share held 1,030 non-stratum documents, 776 of 1,030 (75.3%) commercial by the editors' own headings after a refuter fixed an unanchored `tin` (it matched *PanamaContinued*), 284 of 849 unreachable by all twenty of the project's phrase families; corpus-wide they sized a third editorial stratum of 1,228 documents, 878 outside every prior stratum | A label test is a test of labelling. When a subject is filed by counterpart, the map labels by counterpart (in the 2026-08-16 layout the cluster labelled `chalkley · australian · australia · sydney`, 363 documents, was 59% reciprocal-trade). **That reading is now void, and it shows exactly why an id must never be quoted:** the 2026-09-09 layout has no such cluster, its `chalkley` cluster reads `chalkley, rubber, tin, todd` at 477 documents, and id 92 there is `bulgarian, rumania, rumanian, soviet` at 2,830 — a subject with no relation to the reading. |

Each row is a reading of the layouts it names. The 2026-10-15 layout, the one that ships, reads
differently again on the same labels: `wolfram` labels one cluster (`wolfram, tangier, barcelona,
spanish`, 2,065 documents), `rubber` one (`ababa, addis, engert, rubber`, 1,528), `salazar` one
(`spanish, salazar, spain, lagen`, 698), and `chrome` and `tin` none; no label carries `fso`, `eeo`
or `fsr`, with the controls at 10 of 140 for `soviet` and 3 for `nuclear`. Run the label test on
the file you hold.

The map's twenty largest clusters are overwhelmingly places and crises — but not without exception,
and the exceptions matter to the row above. In the 2026-09-09 layout `nato, edc, ger, wld` (3,999),
`pasvolsky, trusteeship, gromyko, soviet` (3,291), `cia, nsc, dci, intelligence` (2,441) and
`winant, eito, irish, igc` (2,054) are institutions and negotiating bodies rather than countries.
In the 2026-10-10 layout three of the twenty are: `shevardnadze, missile, soviet, abm` (4,113),
`gibson, craigie, kato, disarmament` (2,630) and `pasvolsky, gildersleeve, stassen, eec` (2,379).
In the 2026-10-15 layout `edc, nato, nuclear, soviet` (10,914), `pasvolsky, soviet, austin,
trusteeship` (3,683) and `cia, nsc, usia, inglis` (2,189) are among the twenty, and
`gorbachev, shevardnadze, abm, soviet` (1,774) is the twenty-first. Places and crises are still
what it is mostly organised around, and that constrains what it can find for you. Note also the
asymmetry *within* a question: the wartime *denial* operations clustered; the hemispheric
*acquisition* program did not, because it is distributed across many country files rather than
concentrated in a few negotiations.

A 0-of-N label test rules out a *labelled* region, not the map. Before closing the route, harvest
the clusters where a heading-defined stratum concentrates (≥25% purity) and triage the non-stratum
members by the editors' headings — and budget one in four for geographic contamination. Read the
corpus's own partition before choosing a memo's organising axis: one memo had no geography while the
corpus's own instruments (`611.xx31` came-from keys, the map's neighbourhoods) are organised by
counterpart.

### 14.11 The second half of scoping: where the documents came from, and point at

**This section exists because all three 2026-08 runs failed it.** Each treated the printed document
as the only target. Between them they resolved zero record groups, zero NAIDs, zero series titles,
zero entry numbers — and of the fifteen bundled archival-resolution artifacts (11.83 of the
24.79 MiB of JSON the app shipped then; version 1.0, build 1787, ships 29,136,429 bytes), exactly
one was ever opened, as a dictionary for glossing a filing code. The omission was invisible from
inside the work; it took someone asking whether the runs had used the archival layer at all.

**Where they are, since the runs that skipped them were never told.** Every one is in the app
bundle at `/Applications/FRUS Explorer.app/Contents/Resources/` — the directory
[§5](#5-resolving-the-coded-columns) already takes `document-subject-index.json` and `manifest.json`
from — and every one is also committed to the public repository under `FRUSExplorer/Resources/`, so
an agent on a machine with no app installed can still read them. Take them from the build that wrote
your index, for §5's versioning reason.

Every artifact in this table is a projection, of NARA's catalog, the volumes' own notes or the
Department's filing manuals, and a negative in the bundle is a negative in the projection.
In one run a record group returned 0 hits in eight bundled artifacts
and resolved to 232 series, all Unrestricted, from the record-group harvest the artifacts are built
from — and two fields the projection dropped at the time, `recordsCenterTransferNumbers` (the FRC
accession a series was retired under; 240,929 occurrences in the RG 59 shard) and NARA's wider
`coverageStartDate/EndDate`, decided four of that run's five archival corrections. Both are in the
bundle now: `accession-series-index.json` projects the transfer numbers (#1203), and
`series-facts-index.json` carries the coverage pair as `cy0`/`cy1` beside the inclusive `y0`/`y1`
(#1202). When a record group is in the harvest's
coverage list and the bundle has nothing, that is a projection gap, not a structural limit: say
which, check NARA's catalogue for the field, and read a series' own entry number rather than
assuming a record group sits under one finding aid (197 of those 232 carried PI-100; 35 carried
another). The harvest is an owner-local store described in
`Planning/nara-record-group-catalog-runbook.md`; its depth is uneven (RG 256 has a 178 MB shard, RG 429
none; RG 182 has no file units described); counts from it are labelled [HARVEST], carry the snapshot
date (2026-04-09, against the `generated` stamp in each artifact below), and are never summed with
bundled counts.

The stack, and the question each artifact answers:

| Artifact | Answers | Scale |
|---|---|---|
| `collection-usage-index.json` | how many documents in volume X came from archival unit Y — **the join that turns any volume scope into a ranked archival target list** | 263,644 notes; 1,797 collections reached; 11,094 class keys |
| `external-citation-index.json` | what the editors cited and did **not** print | 19,612 lot/library refs + 47,986 class refs (7,078 of them Subject-Numeric, decision 191) + 8,312 Central Foreign Policy File refs, which join no axis, 438 volumes |
| `central-files-index.json` | cited lot number → record group, series NAID, HMS/MLR entry number — as a **candidate**. The key is a folded control number, and a match is an identity claim only when both sides mean a lot by it: a Federal Records Center accession (`65 A 987`) and a file label fold the same way and are not lots. Two cheap screens before the date-span rule: does the series' extent hold the box FRUS cites (five inches cannot hold a Box 104), and does its title fit the document type. **One answer in this file does not mean one answer at NARA**: it stores a single NAID per lot, so a divided lot arrives here looking settled. `72 D 192` resolves to a series titled *Speeches and Statements*, which fits almost nothing a Rusk Files citation names — and the reason is that NARA divides that lot across **six** series, including *General Correspondence of Dean Rusk* and *Transcripts of Telephone Calls*. Check `lot-claimants-index.json` before treating any single answer as unchallenged; 123 lots are divided and this file conceals every one of them. **It also has the central files from before 1910, roll by roll**, each roll with its own identifier and a link to its catalog page: `countrySeries`, the twelve series kept by country or by date until August 14, 1906, and `numericalFile`, the Numerical File by case number. The end of this section says how to use them. | 1,070 lot files, all carrying a NAID; 12 series of 6,654 rolls, 1783–1908, 86 of them without both dates; 1,261 rolls of the Numerical File (Microfilm Publication M862) |
| `collection-authority.json` | which collection is this note naming, under every spelling | 3,874 collections, 1,016 with a NAID |
| `series-facts-index.json` | the pre-travel facts: creator, extent, date span, access status, facility. **Schema 3 (#1202) carries BOTH of NARA's date pairs** — `y0`/`y1` inclusive and `cy0`/`cy1` coverage, the latter on 216 of 883 rows — and a top-level **`legend`** giving, per wire key, its field name and the vocabulary it dereferences through. Read the legend rather than inferring: the pairing is asymmetric, `as` and `us` both resolving through `statuses` while `ar` uses `restrictions` and `ur` uses `useRestrictions`, and reading `as` through `restrictions` reproduces a plausible wrong value on every row. **Neither date pair contains the other** (naId 604801 is inclusive 1963–1973, coverage 1947–1964), so a date screen takes the UNION — see rule 3 below. **The four central files that source notes cite are here too**: the Numerical File of 1906–1910 (`654171`), the Central Decimal File of 1910–1963 (`302021`), the Subject-Numeric Files of 1963–1973 (`580618`) and the Central Foreign Policy Files from 1973 (`654098`). | 883 series, 430 creator headings, 216 with a coverage pair |
| `lot-claimants-index.json` | when a lot has several correct NARA answers, which — and, run the other way over your resolved set, which NAIDs several lots converge on | 123 divided lots, up to 13 claimants |
| `presidential-library-catalog.json` | the collections that sit outside every record group | 11 libraries, 3,837 collections, 14,656 series |
| `volume-sources-index.json` | what the editors say they consulted, per volume | 2,400 rows, 252 volumes |
| `decimal-class-labels.json` | what `812.6363` means, compositionally. **THREE schedules since #1250 — 1910–1949, 1950–1959 and 1960–1963 — and the file says which one governs, as data**: find the span of `coverage.glossableYears` that holds the DOCUMENT's date and gloss from the schedule its `scheduleId` names. `coverage.keyOutsideGlossableYears` is `no-gloss`, and `coverage.notShipped` is now empty. **It is a lookup by date, not a filter on it**: a consumer that checks the year and then reads the first schedule answers a 1958 key out of the pre-1950 table and gets a plausible WRONG gloss, not a miss, because the classification was renumbered in 1950 — `411.48` composes under 1910–49 as *Claims — United States and British Africa* where the editors gloss it as U.S. trade with **Poland**, and country `48` is *British Africa* in the first schedule and *Poland* in the other two (in the first it is also a class-8 subject, *Calamities. Disasters*). **The 1910–49 schedule carries the manual's whole tree of subject suffixes (693), and since 1.73 the two later ones carry those that FRUS cites** (schema 4), typed from the manuals' pages, so a figure they lack reads as its country alone and says nothing of the subject. A 1950–63 key is read in this order: `ownHeadings`, a whole number's own name (`320`, the United Nations General Assembly; one that ends in a dash or a space has it whatever initials or name follow, `110.12-` and `123 `); then `subjects`, by class digit and the figures after ONE country (`795.00`, *Korea — Political affairs*; initials with no entry of their own leave the figures'); then `forms`, numbers with a country inside, `**` the first and `##` the second, the longest that fits (`7**.563##` makes `711.56396` *United States — Bases in the Philippines*; what stands in brackets goes where that country is 00). **Two manuals cover 1950–59, and `editions` has what each has alone:** take the one whose `startYear` and `endYear` hold the document's date and read its four tables with the schedule's own. `974.7301` is Egypt's rivers and canals from 1955 and nothing before it, and `4**.##31` is trade relations until 1954 and free entry for officials after. **`563##`, `58##` and `52##` turn their two countries round in 1960**, which the forms' own words say. Not every name is the manuals' wording: some are shortened, and some worded from the documents (`394.31`, *General Agreement on Tariffs and Trade*). `volume_sources` is the second witness (§4.4). **A key can give two countries, and since 1.70 all three schedules say what follows them:** `pairSubjects` holds, by class digit, the headings that follow a second country (`7` → `15`, *Boundary questions. Composition of differences*, so `724.3415` is Bolivia, Paraguay and that), and `pairClasses` what the two are to each other in a class where they don't stand alike: until 1949 `3` is *protection* (`312.52` is Spanish interests in Mexico), `4` *claims* (against the first country, by the second), `2` *extradition* (from the first, to the second) and `6` *trade* (into the first, from the second); from 1950 `2` is *protection* and `4` *trade*. Take the second country's figures off first, two or two and a letter, and read a subject only where all the figures left are a heading's: `312.52611` is `312.52/611` misprinted. In classes 2 and 4 until 1949 a treaty, or letters on both countries' claims, stands under the smaller number, so `411.12` can be either. In 1910–49 `ownHeadings` holds the two numbers under `710` and `713` with headings of their own. **Two kinds of 1950–63 key name no country, since 1.60**, and have their names in `ownHeadings` and `forms`: class 3, which both later manuals file by conference and organization rather than by country (`396.1-GE` is the Geneva conferences, not the Philippines' `96`), so the later schedules' `countryArrangedClasses` are 2 and 4 to 9; and a head listed in the schedule's `subjectHeads` (`400`, `501`, `601`, `602` and `603` in 1950–59; `400` and `601` to `603` in 1960–63), whose figures are a country code but which the manuals file by subject (`601.6111` is diplomatic representation, not Outer Space's `01`, and `400.11` the United States' export trade, not the World's). Read both lists before you compose a country from a later schedule. In a relations class (7 in 1910–49, 6 after) a key names two countries, the second after the point, except under a head of 00: the World names no second, so `700.00` and `600.12` gloss as *The World* (the owner's answer 710), while `711.00` is *United States and The World*. Note the gate is on GLOSSING only — whether a key is well-formed is a separate, deliberately era-blind test, so a key composing under a schedule that does not govern it is expected. **One number is often several places**: the Department filed a territory under the number of the power holding it, so each schedule also carries `countryAlternates` (#1256), the other names a code answers to — 98, 91 and 86 codes in the three schedules (`11g` is *Virgin Islands (U.S.)*, with St. Croix, St. John and St. Thomas as its alternates). A place the manuals print in two spellings at once (*Argentine Republic/ Argentina*, *Roumania/ Rumania*) has the one FRUS prints since 1.72, *Argentina* and *Rumania*, so search the volumes' own text for the other too. Libya is *Libya* in all three since 1.73, though the manuals print *Tripoli (Libya or Libia)* from 1950. The country tables were re-read from the source's own column geometry in that same PR, which is why `42` Canada and `74` Bulgaria, absent from earlier builds, are present (`74` is Bulgaria in 1910–49 and Egypt after), and why `60f` reads *Czechoslovakia* and `47h` *New Zealand* in 1910–49. Keys are lowercase (`60f`; `document_sources` carries `60F`). The standing rule is unchanged, because a table can still be silent or shared where you need it: before publishing a country name from any bundled table, read one document header filed under the key. | 3 schedules: 9 / 10 / 10 classes, 287 / 255 / 266 countries, 693 / 149 / 169 subject suffixes after one country, 136 / 79 / 81 headings after a second, 2 / 132 / 165 numbers with a name of their own, 0 / 28 / 48 forms; and in 1950–59 two editions, with 21 / 21 suffixes, 6 / 5 headings, 45 / 39 numbers and 15 / 20 forms more |
| `subject-numeric-labels.json` | what `POL 27 VIET S` means — the filing scheme that replaced the decimal file in 1963 (#1251). **TWO schedules, 1963 and 1964–1973, and they are not interchangeable**: `POL 24` is *SUBVERSION. ESPIONAGE. SABOTAGE.* in the first and *SANCTIONS* in the second, which moved subversion to `POL 23-7`. Choose the schedule by the document's date through `coverage.glossableYears[].scheduleId`, as for the decimal table, and gloss nothing for a date outside both spans (`keyOutsideGlossableYears` is `no-gloss`). For a volume span that straddles them, do as the app does since A16 (2026-10-20): read the country from `areas`, which the two schedules share, and the subject only where both print the same words, compared without spaces, case or full stops, in the later schedule's spelling (1,095 of the 1,359 designators both print); a span running past 1973 reads from the 1964–1973 schedule and one opening before 1963 from 1963's, since the file holds no key from the years outside it. A designator is `subjects[<category>][<number>]` (`POL` → `27` → *MILITARY OPERATIONS*). An organization's file (`UN`, `NATO`) is not a primary subject: read it from `organizationSubjects`, and only when `abbreviations` names the prefix (it holds the six prefixes the corpus cites as an organization's file, and no others since #1644) — and try `subjects` first, because the two lists reuse numbers for different things. The country element is in `areas`, keyed as the corpus writes it (`VIET S` → *Vietnam, South*, `ARAB-ISR` → *Arab–Israeli*), and the two schedules hold the same `areas`: the Department's country codes were one list for both. `coverage.unnamedCategories` lists the 9 prefixes neither handbook answers, two of which (`FG`, `PSL`) are not central-file classes at all. Labels keep the handbooks' capitalisation. Every label a document of the corpus cites has been read against the scan and corrected (2026-10-12); a label no document cites still carries the scan's damage (`ACC 10` reads `REAl PROPERTY ACCOUNTING`), so quote such a label as this file's reading and check a heading you intend to print. `document_sources.decimal_class` holds both filing systems in one column; a key with a letter prefix is this one. | 2 schedules: 57 / 39 named categories, 56 / 48 outlines, 1,902 / 1,777 designators, 6 abbreviations each, and one list of 433 area names for both. The corpus cites 1,938 letter-led keys (9,458 documents) in `collection-usage-index.json` since index version 69, 303 with no subject number. The file was regenerated against that index on 2026-10-12 (#1644), and its `coverage.note` restated on 2026-10-20 (A16) with no label moving; `coverage.measured` counts both readings: a subject for 1,450 (1963) and 1,291 (1964–1973) of the 1,635 numbered keys, and an area for 1,617 of the 1,781 keys that carry one, 93.9% of their documents. `coverage.measuredAgainst` names the usage index the block was counted against. A tail the file has not met is absent, and an absent tail is to be shown as printed |
| `curated-lot-resolutions.json` / `-library-` | the targets NARA's catalogue cannot resolve | 20 lots, 185 library finding aids |
| `accession-series-index.json` | which NARA series a Federal Records Center accession became — the join a lot number cannot make, for front matter that says "now part of … Accession No. 71 A 6682". **Keys are `<record group>/<accession>` and the group is load-bearing**: an accession number is unique only within its group (`68A5612` = 1 series in RG 59, 18 in RG 84), so matching bare raises apparent coverage from 7% to 15% by answering State citations with Foreign Service Post records. **Know the ceiling before you lean on it**: counted anchor-first (the accession must directly follow *FRC* / *Federal Records Center* / *WNRC* / *Accession* — a proximity window sweeps in the lot numbers printed beside it and inflated this count from 995 mentions to 2,371), the corpus cites 116 accessions over 995 mentions, and **22 resolve — 150 mentions, 15%**; the most-cited of all, `53A278` at 115 mentions, is absent from the harvest entirely. Every claimant is stored, never chosen, because a key reaches **59**: state the division. One-letter row keys, `legend` in the file. NOTHING IN THE APP READS THIS — it is data for you, not a feature. | 4,750 keys, 7,346 stored claimants (7,349 occurrences before the dedupe by NAID), max 59 |
| `digitized-ranges-index.json`, `roll-scans-index.json` | can you read it online, or do you have to travel. It matters for a visit too, because the National Archives has you use a scan or a microfilm in place of the originals. The first has the scanned runs of decimal numbers, all of them in the First World War's file (`763.72`) or in classes `131` and `133`, such as reports of births. The second has the scanned rolls of the Numerical File. The rolls of `countrySeries` in `central-files-index.json` need no list of their own, because the file holds only rolls with scans. For any other series, look at its page in the National Archives Catalog | 624 ranges in 18 classes, 1,238 roll scans; 6,654 rolls of the country series |
| `provenance-flow-index.json` | where the editors sent the reader when they cross-referenced one document from another, as (unit → unit) pairs: between collections (`collectionFlows`), between central-file numbers (`classFlows`), and from one kind to the other (`crossing`, whose rows name a collection `c`, a file `f` and a count `n`). **The three are never added together**: from 1950 on most notes that give a number name the Department's Central Files too, `collectionFlows` counts such a document under the Central Files and `crossing` under its number, so 7,558 of the 16,307 references in `crossing` are in both. **Since 1.73 (schema 2) a number that the Department gave two meanings is two units**, each with its years after a bar: `868.00\|1910-1949` is Greece's political affairs, and `868.00\|1950-1963` Yugoslavia's economic matters. A document counts under the one it was filed in, by its number's own date (`868.00/3–747` is March 1947) or else its own. `renumbered` lists the 102 numbers with the years of each meaning, whether or not a reference leads to one. Cut a key at the bar before you look the number up in another file, which has it once | 161,107 edges, 5,630 collection pairs, 6,715 pairs in `crossing`, 102 numbers in `renumbered`; **94.6% are footnotes**, so it describes annotation practice |
| `resolved-edge-index.json` | the inbound half of the citation graph for volumes you have not downloaded (§6.6) | 38,606 cross-volume edges into 20,276 documents from 513 volumes: 9,209 by a document's id (572 of them from a section's own text — an introduction, an errata list, a heading's footnote — whose id is the section's); since index version 71, 29,391 by a printed page of another volume under rule C (a single page, or a range within one document; "ff." and a range across documents are not here), resolved through `cited-page-map.json` exactly as a device's index resolves them; and, since index version 80, 6 by the id of a chapter or an appendix in another volume. Its `volumes` array (537) is a shared vocabulary of target *and* citing volumes, not a target list, and 36 of its targets are sections, 33 of them printed on a cited page. 33,241 of its 35,907 citing pairs (92.6%) cite through a note |
| `cited-page-map.json` | what a printed page of another volume names, so a page reference resolves whether or not you hold the volume (§4.3) | 16,364 pages in 380 volumes naming 18,832 documents, 3,938 of the pages naming several (with each one's printed number and day for the tie-break); an entry for every page a single-page reference cites and for both ends of each range within one document, none for a page naming nothing; regenerated with each build's corpus from a full index the generator builds, and a device resolves from it alone, so two devices store the same row |
| `volume-annotations-index.json` | what editorial annotation each volume carries, whether or not you hold it: people tagged, abbreviations, source notes and their form, classification markings, numbered documents, references, editorial notes and more, as counts of documents, and from which era the series made each practice standard. **The categories the app reads are counted by the index's own rules, at the index version the file records**, so a volume's people count is the People browser's and its classification count the chips' | 553 volumes, 314,510 documents (index version 76): people tagged in 288 volumes, abbreviations linked in 310, source notes in 478, classification markings in 310, documents numbered in print in 229 |
| `source-provenance-index.json` | the provenance *mix* — how many documents came from a decimal file, the Subject-Numeric file, a lot file, a library — per decade and per volume | 264,628 notes, 478 volumes, 10 decades |

Three rules govern using them, and the second is easy to get backwards.

**Report each archival relation separately, resolved as far as the indexes reach, and never sum
them.** [§8](#8-provenance-the-citation-chain) already forbids combining `document_sources` with
`external_citations`; the productive form of that rule is that both are worth resolving, because they
answer different questions. Where a document *came from* is a claim about the printed record. What a
footnote *points at* is a lead into what was withheld — and for a question about why something did
**not** happen, that is usually the more valuable channel. Measured on the Cuba scope: 2,823
source-note attributions across 188 units, plus 676 footnote pointers that reach **15 units the
source notes never name**. Two more relations go beside these, each under its own label: what an
editorial note cites in its text, which [§4.4](#44-archival-provenance) has a search for, and what a
volume's editors say they consulted (`volume_sources`).

**Label the channel and the volume set on every archival count.** This is §14.3's counting-surface
rule on the archival axis, and skipping it produced four unreconciled numbers in this very audit —
the same scope reported as 188 units and 203 units (source-note channel versus the union of both),
and one run's scope appearing as 5, 7 and 8 volumes in three passes. All were correct; none was
labelled.

**A resolution is a candidate until it survives the date-span screen.** Join the citing documents'
`document_dates.date_iso` to the series' span and test overlap — corpus-wide, never on your own
volume subset (a lot's series is a property of the lot: `72 D 318` failed on one document and passed
on seven, and one round's "7 of 93" against its critic's "6 of 93" was an undeclared denominator);
against the union of NARA's two spans — `min(y0,cy0)`–`max(y1,cy1)` (**since #1202 `series-facts`
carries both**, where it used to carry only the inclusive pair; of 75 RG 59
series first checked, 19 publish both fields, 17 differ, and coverage started earlier in all 17 —
but that is a property of the sample: measured over all 1,155 RG 59 series carrying both, coverage
starts earlier in 880, the same year in 274 and LATER in 1, and on naId 604801 neither pair contains
the other at all, 1963–1973 inclusive against 1947–1964 coverage. So take the UNION, not "coverage
where present": run from the bundle over these 93, the union fails 3, preferring coverage fails 4 —
inventing a failure on 604801 — and the inclusive pair alone fails 6. The inclusive field alone also
produced three false failures over 44 documents); reading the citing source note before accepting one of several claimants
(`73 D 153`: nine of ten notes say *Morning Summaries*; the index had picked *Special Summaries*);
and diagnosing a survivor rather than deleting it — ask whether the FRUS string is a lot number at
all (the candidate rule in the table above). A one-year overhang at an accession boundary is the
shape of a correct resolution; a twelve-year gap into another subject is not; report the gap in
years. Screen any replacement you offer by the same test — a substitute that fails the screen that
condemned the original is the case the rule exists for. Run the resolved set the other way too:
NARA consolidates as readily as it divides (11 of 81 resolved NAIDs on one scope were claimed by two
or more lots — 23 lots, 294 documents), one series answering two lot citations is one order and not
two (`63 D 351` and `66 D 95`, 112 documents, are one series, RG 59 entry A1 1586E), and a
convergence whose lots all fail the screen is the same wrong answer returned twice — the second
claimant corroborates the error, not the series. Write the reference query against the NAID, not the
lot list.

A published resolution carries every claimant the `lot-claimants` index lists for the lot and the
series' access and FOIA status — seven lot rows in one run suppressed a FOIA restriction the
artifact carries, the field a researcher acts on.

Three measured illustrations of what the second half yields, each from a run that published without
it:

- **Cuba.** 203 archival units, 86 with a NAID. The heaviest single target is not in FRUS at all: 272
  footnote pointers into the Carter Library's National Security Affairs (Brzezinski and Staff
  Material). The Nixon NSC Files, 370 documents, carry a sub-series literally titled *Backchannel
  Messages* — that run's question by name.
- **Wartime materials.** 76,764 documents resolve to one target, RG 59 Central Decimal Files
  1910–1963 (NAID 302021), pullable by 89 measured commodity class keys. The run's published
  disclosure — that the BEW, FEA and RFC "contribute zero source notes", so the question is put to a
  corpus where they are structurally invisible — is true of FRUS and **false of the archives**: those
  agencies are separate record groups, and RG 169 and RG 182 are both in the coverage list of the
  record-group harvest the paragraph before the table describes — a projection gap, not a
  structural limit.
- **Foreign Service reform.** The corpus prints almost nothing citeable — `Wriston` appears in 0
  source notes against 38 full-text occurrences. But the office that produced the record resolves to
  nine RG 59 series, **104.1 linear feet, 1955–1980**, all created by the (Deputy) Under Secretary
  for Management, each with a NAID and an entry number, three of them Restricted-Fully. A verdict of
  "the corpus does not hold this" was one lookup away from a bounded research plan.

That last case is the general lesson: **a corpus-scoping negative is not a research negative.** The
answer to "FRUS does not print this" is frequently "and here is the series that does" — but only if
the second half of scoping ran. Check first that the volume which would print it is out: 180 aren't yet
([§10](#10-what-frus-is-as-evidence)).

**Look for what FRUS never cites, too.** None of the four relations can lead you to a series that no volume
names, but a title can. Take narcotics control. The words *narcotic*, *opium* and *drug* are in the titles of
27 collections and series in `presidential-library-catalog.json`, and of six series in
`accession-series-index.json`. One of the six is *Records Relating to the Control of Narcotics in Turkey*
(Record Group 286, `5928359`), which no volume cites. `series-facts-index.json` has no titles to search. A
title is only a lead, and some mislead: a search for *peace* also finds the *Oscar Peace Papers*. So say that
FRUS doesn't cite the series, and whether you know more about it than its title.

The answer takes the form of a reference query a researcher can send unchanged: what is known (the
citation as FRUS prints it, box and folder), what is inferred (the nearest resolved neighbours and
where they stop), what is asked (entry number, whether the folders survive, access status). Two
levers reach past the bundled indexes. The editors' front matter often names the Federal Records
Center accession a lot was retired under (`volume_sources`: "…now part of Washington National
Records Center Accession No. 71 A 6682 (15 ft.)"), and NARA records the same accession, with item
numbers, on the series it became — an accession is a join key the lot number is not, so cite
NARA's own item numbers where its catalogue has them (`059-71A6682-9`, `-29`, `-31`, `-33`). And a lot
NARA does not index at all is asked for by the editors' description — office, function, span,
feet — which are handles NARA does hold. Say which units the lever does not reach: a lot named
only inside a document's text has no accession statement to send.

One caution, measured. NARA's creator attribution is itself a decoy surface in the sense of
[§14.5](#145-the-false-friend-test-compare-a-terms-concentration-to-the-corpus-baseline) — it ran at
56% precision on one route here, and the adversarial pass that caught this whole omission
nevertheless mis-filed NAID 27022913 (Bureau of International Organization Affairs) as a Foreign
Service management series.

**For the years before 1940, start from the Department's central files.** Few lots are that old: of the 883
series in `series-facts-index.json`, 16 begin before 1940 by their inclusive dates, and 30 by either pair. The
Department filed centrally instead, and the bundle has those files from 1783 on:

| A document dated | Its file number | What the bundle has |
|---|---|---|
| to August 14, 1906 | Almost never one: of these 41,087 documents, 16 have a source note. Infer the series from who wrote to whom, the country and the date | `central-files-index.json`, `countrySeries`: the roll, by country and dates |
| August 15, 1906, to 1910 | A case number in the source note, such as `File No. 3767/5`. The two volumes for 1906 print no source notes, so 420 of the 462 documents from the rest of 1906 give no number | `numericalFile` in the same file: the roll, by case number. `roll-scans-index.json` has scans of 1,218 of the 1,261 |
| 1910 to January 1963 | A decimal number in the source note, such as `File No. 763.72119/1000` | `series-facts-index.json`, `302021`: extent and access. `digitized-ranges-index.json`: the 624 ranges of numbers already scanned |

Here is one inferred. *Mr. Seward to Mr. Adams*, April 10, 1861 (`frus1861` d39), is an instruction to the
American minister in London, so its series is Diplomatic Instructions (593313), and its roll is *Volume 17:
Great Britain: July 26, 1856 - Aug. 13, 1861* (149311708). Call it an inference, since no volume says so. Four
things mislead here. A heading doesn't say whether a writer is an American minister or a foreign one, so read
the dateline. A roll titled *Register* matches nearly any date, and doesn't hold the letter. An enclosure was
often filed apart from the letter that carried it. And two of the twelve series are here only in part, Consular
Instructions to 1834 and Letters Received for some months from 1793 to 1817, so for a later letter name the
series and not a roll.

### 14.12 Contest your own agent

In all four investigations an adversarial pass earned its place — a second agent given the first's
results and told to find the wrong number, or, when the pass under review reads rather than counts,
the misquotation and the inflated reading count (§8; §9 item 8): re-retrieve every quotation for its
pair, check the claimed count against the raw text, confirm every NAID against the artifact under
the title given. It caught the `ball bearing` hyphen fold; it found one probe had counted decoded
characters and labelled them bytes; it found a term where the *larger* context window produced the
*smaller* count, proving two passes had used different and undisclosed marker sets; and on one
question it corrected the headline figure by **47%**, having noticed that half the "reform
vocabulary" was a job title the pass had itself elsewhere called "the phrase, not the subject".

Cheap practices that make contesting possible:

1. **Every number carries its counting surface** (§14.3) and its denominator.
2. **Every pass reports its controls** (§14.2), so a disagreement can be localised.
3. **Watch for circular context markers.** One probe measured whether `Office of Personnel` occurred
   near personnel vocabulary using a marker set that contained the word *personnel* — scoring a
   circular 100%. Re-run with a non-circular set, the true value was 7.8%. It caught this itself and
   said so; require that.
4. **Give each parallel agent its own scratch directory.** In one run a concurrent session overwrote
   another agent's scan script on disk mid-run.
5. **Expect agents to die, and make the loss cheap.** In a ~200-session run a third of the first
   round's sessions returned nothing (quota, rate limits, a per-call watchdog). Retry an empty
   result once; have every agent write its log and partial results to disk as it goes, so a killed
   session leaves a draft.
6. **A dead agent's draft is a claim, not a result.** Hand it to the successor with the instruction
   to re-run the decisive queries, correct what is wrong, and say which numbers it re-derived. Keep
   the dead attempt's query labels separate from the delivered ones.
7. **Prove the environment with one cheap agent before launching a fleet**, on the exact invocation
   the prompts print, against a known answer. In one round a hung model setting cost four hours of
   a fleet that produced nothing before a transcript read found it, and a wrong shell flag cost the
   first call of every agent that used it; one agent run on the exact command against a known
   answer would have caught either in ten seconds, before the fleet launched. If your harness
   resumes a run from cache, a finished agent's prompt is frozen: append a correction only to the
   agents still to run, or every finished one runs again. The operational half of all of this —
   the watchdog's limit, the resume key, the model-pin diagnosis, the read-only proof, the cost of
   a fleet — is in `Planning/Agentic-Harness-Runbook.md`, with each fact marked measured or cited.
8. **Reconcile the report against its own tables before anyone else does.** Diff every figure that
   appears twice, and every prose sentence against the table beneath it. In one round ten of
   twenty-eight verdicts found a contradiction inside the report they were checking — a uniqueness
   claim against a count printed three sections earlier, "18 volumes" over a list of 16, "none
   between 1952 and 1958" over a table that listed four. It costs no query.
9. **Report the window beside any proximity-derived claim, and show the count at a second width.**
   "1,037 never attach the phrase to the United States" rested on a 60 + 45-character window; at ±250
   characters the set is 811 and "four fifths" is 64%. A window test supports "not attached within
   ~105 characters"; it cannot support *never*.
10. **A republished number is re-derived or labelled "inherited, not re-derived"**, and a
   correction re-derives the other figures in the same sentence (one fix pass "audited what the
   reviewers pointed at and nothing adjacent to it"; §14.14 rule 3 carries the measured case).

Budget the adversarial layer as a peer of the threads, not an add-on. In the 2026-09 three-round
run — about 200 agent sessions over roughly a day — 60 sessions were refuters and, by the harness's
own accounting, they wrote about half of all output tokens; the item they caught most often was the
wrong number. The same accounting put the whole loop near $2,800 at first-party API rates with 96%
of input served from cache, which is why byte-stable prompts (item 7) are what make a repeated or
resumed run affordable. Record your own figures under §13. Hand the refuter the query log, not only
the report: 43 of 60 verdicts in that run cite `queries.log`, and the failures it found — a label
that resolves to nothing, a disjunct the report omits — are visible only there.

None of this makes an agent trustworthy. It makes an agent *checkable*, which is the property this
whole guide is about.

### 14.13 Superlatives are claims over a scope

*Only*, *first*, *earliest*, *last*, *none*, *never*, *anywhere in FRUS*, *no X other than Y* are the
sentences round-1 verifiers of the 2026-09 run refuted most often — sixteen of twenty-eight
verdicts, and in every case the counter-example was one query away. Three rules:

1. **Name the scope the word is true over.** "The only such heading in the 244 volumes scanned" is a
   finding; "the only such heading in the series" written from the same scan is not.
2. **Run the falsifier over the unrestricted surface, not the working set.** A superlative
   established from a filtered heading file, a hand-picked volume list, a lookup of named leads or a
   `volume_id`-sorted hit list has not been tested. `ORDER BY date_iso` before any *earliest*;
   `GROUP BY` before any *only*.
3. **Print the falsifying query beside the sentence**, with its result — including the zero.

Measured: "all 24 dated 1961–63" (nine were 1964–67); "the earliest-dated document on this thread
anywhere in FRUS", 1851 (an 1826 commercial treaty sat in the same appendix); "not described
contemporaneously anywhere in the 550 volumes" (one telegram, frus1939v02/d617, described it); "no
record group other than RG 59 on any document in the window" — 1,547 RG-256 documents.

### 14.14 Revising a prior round

When a second pass claims to correct a first — "round 1 never read X", "round 1's figure was Y",
"this family was counted nowhere" — the claim about the prior round is itself a measurement, and in
one three-round investigation it failed more often than the arithmetic did: the refuters found every
thread's numbers reproducing exactly and its change-claims failing in five of nine, and the memo's
own §4 opened with "round 1 mentions this institution zero times" when the prior memo mentioned it
five times and published the same counts.

1. **A claim about what a prior round said is a grep over its final files, and the command is
   shown.** "Round N never names X" is `grep -c` over round N's memo, scope and thread reports with
   the count; "round N never read X" is a search of round N's quotation-verification log. Grep the
   files as they stand *after* round N's fix pass: the false "zero times" above was copied from
   round 1's own critic, which had been right before the fix pass added the row. A reviewer's
   description of a round is a claim to verify, not a source. The true claim is usually narrower
   ("the memo did not; the thread report did") — publish that one.
2. **Every changed finding goes in a four-column table** — *claim as published · corrected value ·
   decisive query · which side the re-run supported* — including rows where the re-run supported the
   original and rows where it supported neither. The scorer that caught the round-2 failures found
   that all three were claims that had escaped the table.
3. **A fix pass re-derives what is adjacent to the correction, not only what the reviewer pointed
   at.** Measured: one section's re-derived number was exact and its three inherited neighbours were
   all wrong, and the one fix-pass figure that failed was "a figure added quickly to answer a
   reviewer, not re-derived".
4. **Every open thread the prior round listed is answered, carried, or dropped with a reason.** Two
   of twenty-five were dropped silently in one round, both bodies the investigation had already
   sized.

The rubric item that enforces 1 and 2: *every claim that round N+1 changed a round-N finding is
backed by the decisive query on both sides.* Round 2 of that investigation failed it; round 3, with
48 table rows, did not.

### 14.15 Ask a critic when to stop, and make it show its work

The adversarial pass in §14.12 finds the wrong number. It does not find the missing modality, the
key document named and never read, the era's own vocabulary nobody scanned, or the point at which
another round would confirm arithmetic rather than learn anything. One agent per round can, if its
brief asks for a verdict: a critic asked only for "open threads" returned fifteen every time and no
verdict; the same role, asked for CONTINUE or STOP with evidence, returned CONTINUE with a condition
in one round and, in the next, an argued STOP — "my strongest case for CONTINUE fails on inspection,
and I want to be explicit about that because it is the honest test."

Ask for, in this order: N headline numbers re-derived (eleven of twelve reproducing is a reason to
stop counting); the artifacts not yet opened, by name (the corpus's own unsupervised partition,
`semantic-map-index.json`, went unopened for two rounds and, opened, showed the subject had no cluster
of its own); five era-appropriate terms run with controls (two of fifteen were bodies of 250–430
documents with no row anywhere; the ninth, tenth and eleventh institutional terms returned single
digits, "which is what a saturated vocabulary looks like"); three archival resolutions attempted and
every published resolution screened by date span; the documents every prior pass named and none read,
with one of them read; a ranked list of at most 15 threads, each *what · which surface · why*, sized
in documents and sorted into reading, corrections and residue; and **an explicit CONTINUE or STOP** —
the case for stopping as numbered evidence, the strongest case for the other verdict stated and
tested, and if CONTINUE a success criterion that does not renew itself ("documents read and quoted,
from a fixed list"), if STOP what a further round would and would not add and the residue that
belongs in an archive. A sized list becomes a reading list; an unsized one becomes another scoping
round. The critic is one agent against a round's refuters (eighteen in that run's second round,
fourteen in its third; §14.12 counts 60 over the run), and its own claims about what the run
contains are subject to §14.14 rule 1 — one critic's "zero mentions in round 1", true when
written and false after the fix pass, became the next memo's false sentence.

---

### 14.15a A rule that is satisfiable is not yet a rule that is satisfied

C-0c measured the SQL/log rule at **0 of 4 under the block** — unchanged from the 0 of 8 it scored
before it was rewritten to admit the script route. The diagnosis is worth more than the number.
Every block cell headed its log with the strongest available completeness claim (*"Nothing is
elided"*) and then elided command bodies, because a hundred-character `python3 -c` body does not fit
a one-command-per-line log.

**A rule that asks for a blanket assurance gets the assurance, not the behaviour.** The
rewrite removed the *impossibility* — a reading round now has a way to comply — without removing the
*incentive to overclaim*, and an agent that cannot fully comply will assert compliance rather than
report the shortfall. The general form: **ask for the exception, not the guarantee.** "Say what you
elided" is checkable and survives contact with a long command; "nothing is elided" is a sentence
anyone can type.

Watch for the harness inviting the overclaim too. In C-0c the runner's own deliverable line asked
for *"EVERY command … verbatim, in order"* in both arms, and the agents restated it verbatim as
their log header. A measurement that scores the block for a claim the harness demanded is scoring
the harness.

---

### 14.16 What a round owes the historian, beyond the memo

A research memo records what was measured. It is the wrong shape for the person who commissioned it,
who wants to know the answer and where to look next, and who is usually not the person who ran the
agents and may never open a terminal. So a round owes **four artifacts**, one of them for the
operator and three for the historian, and the memo is the least immediately useful of them.

**Every round owes the historian a bottom line; a reading round owes the rest.** A scoping round's
product is a scope memo and a one-page reader's summary, which is the bottom line below and nothing
more; it has not read anything, and a collection built from it would be a list of documents
nobody has opened. A reading round owes all four. Round 1 of the worked example produced nine
axis reports and read fourteen documents; the collection and overview came out of round 2, which
read 616.

**1 — the memo, unchanged.** The raw record of methodology and findings, including the numbers
that were refuted and by what. It is the audit trail, and nothing below replaces it. Every number
and quotation in the three artifacts below traces to a line in it (§8's two forms), and the memo
carries that trace as a table. When the brief hands over the vector artifacts, the memo also
carries a section headed **VECTORS**: each operation
[§14.17](#1417-the-second-finding-aid-when-the-vectors-enter-the-pass) names (the nearest
neighbours of a document, joined into the database; near-duplicates; the map), named as run or as
not run and why; for each one run, its anchor, the file it ran over, the baseline it was read
against and what it found; which cited documents were vector-reached, in both of §14.17's
readings; and the provenance digest, with the index's `generated` stamp. With no artifacts in hand
the section is the word "none". In the 2026-10-27 measurement all four sessions filled such a
section because the harness's deliverable asked for one, and each refuter checked the vector work
from it.

**2 — the overview, which answers the question.** Two sentences under its title say who wrote it,
from what, and whether anyone has checked it. Then comes **the bottom line: one page, in three
parts, each carrying its evidence**, before any finding:

1. **What FRUS contains.** First, what the series holds on the question: the years, about how many
   documents, what kind, and where it is thick or thin. Then the answer, told through people, years
   and events, each cited as the edition (§8). A claim here with no cited document is not a finding
   and does not go here.
2. **Where FRUS points in the archives.** Up to five series to open first, named as a researcher
   writes to an archive: title, record group or library, identifier, dates, access, what it would
   show, and whether it can be read online. Each says what led there: a source note, a footnote, an
   editorial note, a volume's list of sources, an inference, or a title that fits and that FRUS never
   cites (§4.4, §14.11). The full lists come after the findings, one for each route.
3. **What FRUS cannot tell you.** Only what applies: volumes not yet published or digitized, text
   withheld, what the era's volumes did not print, the other side's records, events at home, and
   causes and effects that no document shows ([§10](#10-what-frus-is-as-evidence) has the list). Each
   says where to look instead. The search behind an absence is
   in the memo, with its terms, volumes and controls (§14.2, §14.6).

One page is a limit: 500 words. [§14.16a](#1416a-three-model-bottom-lines) has three finished ones.

Then, in order: **the scope** in two sentences (which volumes, how many documents, what was
excluded, in words); **the decisions this needs from you** — the definitional choices the question
leaves open, each in one sentence with the consequence of each choice ("counting the anti-hijacking
talks as direct talks adds a continuous record from 1969; excluding them leaves three episodes"),
and the inclusion rule the round used meanwhile; **the findings**, three to six, each a heading, a
paragraph and one to three quoted documents, placed in the narrative the corpus documents and not
given as a list of counts; **the series in full**, one list for each route and never summed (§8),
each series with the documents or footnotes behind it counted in words; **how this was done**, one
paragraph a methods section would accept — what was searched, in words; over what, with the
exclusions; how many documents were read, which means that the agent was given the whole text; with what checks (the positive and
negative control, the literal-share reading, the five documents opened in the app); what was not
done; if the vector artifacts were used, one sentence in the historian's words, with no distance,
cosine or cluster in it, saying which documents were found by their similarity to another and by
no word search (§14.17's strict reading), that a similarity is a lead for reading and not
evidence, and that each was read before it was cited; and where the full record is, with the
query log summarised into the shape of the app's own method appendix (manual §17.6: one row per
search, its scope, the volumes indexed at the time, what it returned, and whether a count is a
floor), the raw log beside it; **read next**: the collection, by name, what the historian's
additions would unlock, and what they can do next in the app; and **documents cited**: every
document the overview cites, once each, in full as the printed edition (§8) with its
history.state.gov URL, in the order first cited. In the text a document is cited by year,
volume and document number, and this list resolves the short form.

Three rules hold throughout the overview, and the §12 block states them to the agent. **No SQL,
no table or column name, no `volume_id/document_id` string except inside a history.state.gov URL
after an edition citation, no file path and no issue number appears in it**; the memo keeps all
of those. **No table whose header is a column name.** **No
number without its base in words**: a proportion is a count of a named set ("about one document
in seven among the 43 volumes indexed", never "14.3%"); a rate is a comparison ("the 1930s is the
denser decade: about 9 documents in every 1,000 use the phrase, against about 8 in the 1940s,
even though the 1940s has far more documents"), with the per-1,000 figures and denominators in the
memo; a figure is rounded to what the comparison needs, since two decimals in prose claim a
precision the method (§14.3's 14% surface spread, §7.1's literal shares) cannot support; a floor
is said to be one ("at least 1,000 documents", as the app's method appendix prints a capped count);
a bound carries its direction ("a lower bound, because tagging is uneven", §7.5). A technical term
is explained in the sentence the first time or not used.

**Do not let the overview quietly become a second memo.** It may not carry a number the memo does
not, and every quotation in it must come from a document retrieved in the run and verified by §8's
check. Cross-check it: in the worked example every document the overview cites was confirmed
present in the corpus *and* present in the collection, which is a two-line check and catches the
citation that drifted.

**The two forms, side by side.** Audit form (§6.4): *"commercial policy" runs 1930s 355 / 1940s 582
raw; per 1,000 dated documents 9.06 / 7.86.* Reader's form: *More documents from the 1940s use the
phrase "commercial policy" than from the 1930s, 582 against 355. But the 1940s volumes hold nearly
twice as many documents. Measured against each decade's size, the 1930s is the denser decade:
about 9 documents in every 1,000, against about 8.* Audit form (§7.1): *"clearing agreement" 157
of 229 tolerant.* Reader's form: *The search for "clearing agreement" found 229 documents. The
search treats "clear agreement" as the same words, so I read a sample; about seven in ten used the
phrase. Take 229 as an upper bound.* Audit form (§14.13): *"all 24
dated 1961–63" (nine were 1964–67).* Reader's form: *Of the 24 documents on this thread, 15 date
from 1961 to 1963 and nine from 1964 to 1967.* Audit form (§14.17): *`frus1874/d552`, Hamming 61
to the anchor `frus1898/d490`; no logged query returns it (strict).* Reader's form: *One document,
Fish's instruction to Cushing of February 1874 (1874, Document 552), was found by its similarity
to a later instruction already in hand and by no word search. A similarity of this kind is a lead
for reading, not evidence, and the instruction was read in full before it was cited.*

**3 — a `.fruscollection` the historian opens in the app** (§15 is the format; §15.1a is what a
reading round's file carries). **Scope it by a rule, not by a number.** The rule that works is
*every document the argument rests on, and nothing else* — it is checkable, it explains itself,
and in the worked example it produced **74 documents in 33 volumes** where a "most relevant
documents" instruction would have produced an argument. A collection of 400 is a corpus; a
collection of 74 is a reading list.

Order it under headings that follow the overview, so the two objects are the same argument in two
forms, and date-order within each heading. The file carries the findings, not only the list: the
bottom line on its title page, a `prose` entry under each heading saying why these documents and
what thread they follow, a note on each document saying what it shows, an `excerpt` for every
quotation the overview relies on (the app checks each against its document before every export),
and a Sources & Archives block the app builds from its own data, so the second part of the
bottom line stays current. Verify every pair exists before writing the file — the manifest
companion (a table of date, volume title, printed number, header and URL, with the id pair beside
them) costs one query and is what a historian actually reads first. Include a positively
documented **absence** where you have one: the worked example keeps an editorial note recording
that a Presidential letter was drafted four times and never sent, which the standing apparatus
exclusion removes from every count.

**The collection is the feedback channel, and say so in the overview.** The historian's additions
are worth more to the next round than any query you could write, because they carry a thread your
vocabulary could not reach — and §14.5 has already shown that the question's own words often do not
retrieve the question's own instruments. Name the specific threads you could not follow, so an
addition has somewhere to attach; the closing `prose` entry of the collection is where. And point
the historian to **Research ▸ Archives Visits** in the app: **Add to Archives Visit…** in the
collection's add menu turns its documents into research targets and an advance-inquiry draft
without the agent writing either.

**4 — the kit, for the operator, never for the historian.** The three starter kits of 2026-08-31
were each two documents in one file: a findings report and an instrument for the next operator —
the question's house rules, the measured decoys with their seeds and samples, the volume family,
the loop. A kit is written for whoever pastes its rules and runs its loop. Its verdict and its
archival series are lifted into the overview in the reader's form; its house rules, its tables and
its loop stay in the kit. The one thing a historian should see of it is the moves that are theirs
to make in the app, rewritten without the table names, as the overview's closing paragraph: *in
the app, read twenty to forty of the documents the collection groups under the four episodes and
tag the ones that are really about a channel to Havana; give a second tag to the documents where
an option to talk was put to a decision and declined*, not *tag them `cuba-talks-seed`; your tags
land in `document_cache.user_tag_ids`*.

### 14.16a Three model bottom lines

Each of these is the whole bottom line of an overview, under 500 words, and each meets a different
difficulty. Follow how they are built, and not their words. An AI model wrote them. Every quotation
is in the document cited, and the counts are from a full index at version 81 on December 31, 2026,
but for the 55 efforts in the second, which are one run's own list. What can be read online is as the
National Archives Catalog had it in the summer of 2026. As each one says, no historian has checked it.

**A policy over a century.** *How has American policy on international narcotics control changed,
and did people at the time think that it worked?* It says what each era's volumes print, and it
reports a disagreement without settling it.

> *An AI model wrote this overview from FRUS Explorer's copy of the 553 volumes published and
> digitized by December 31, 2026. No historian has checked it.*
>
> **What FRUS contains.** About 1,600 documents mention narcotics, opium, heroin, cocaine or
> morphine, from the 1860s to the 1980s. The largest group dates from 1969–1976, and the record is
> thin between 1940 and 1968. Until the 1930s FRUS prints mostly letters between Washington and its
> diplomats, so it shows what the United States proposed and seldom why.
>
> The early record is about China. In a treaty of 1880 the United States agreed, at China's wish,
> to bar its own citizens from the opium trade there (1881, Document 133). In 1906 it proposed the
> investigation that led to the Hague Convention of 1912 (1906, Part I, Document 336; 1912,
> Document 306). Its own delegates then reported that at home it was "far behind in the movement"
> (Document 307). In February 1925 it left the Geneva conference, because the others would not
> limit production to medical and scientific needs (1924, Volume I, Document 65).
>
> The Nixon administration went after the supply. In September 1969 Daniel Moynihan called for
> "economic inducements, and if need be, sanctions designed to get Turkey and France out of the
> drug business" (1969–1976, Volume E–1, Document 143). In June 1971, at Washington's urging,
> Turkey banned opium growing (Volume E–3, Document 162).
>
> Did it work? Officials disagreed. In March 1974 one at the State Department called the ban "the
> biggest success of our narcotics control program" (Volume E–3, Document 155). Turkey lifted it on
> July 1. Henry Kissinger told President Ford that heroin addiction had fallen dramatically while
> it lasted (Document 162). The official in charge of federal drug programs judged Washington's
> lack of response "correct in the broad national context", but "a disaster to the drug program"
> (Document 161).
>
> **Where FRUS points in the archives.** Open these first. Of these files, only part of the second
> is online.
>
> - *Central Decimal Files*, 1910–1963, Record Group 59 (identifier 302021), partly restricted.
>   About half of the documents came from them, including file 893.114, on narcotics in China.
> - *National Security Files (Nixon Administration)*, 1969–1975, Nixon Library (identifier 572235).
>   How the White House ran the program.
> - *Sheldon B. Vance Records*, 1967–1976, Record Group 59 (identifier 2131140), unrestricted. Two
>   source notes cite them. Vance ran the State Department's narcotics work in the mid-1970s.
> - *Records Relating to the Control of Narcotics in Turkey*, 1971–1976, Record Group 286
>   (identifier 5928359), unrestricted. FRUS does not cite it. I found it in the National Archives
>   Catalog.
>
> **What FRUS cannot tell you.**
>
> - *The years after 1976 in full.* Two volumes are still being cleared: *Global Issues; United
>   Nations Issues* (1977–1980, Volume XXV) and *War on Drugs* (1981–1988, Volume XLVI).
> - *Everything that was said.* About one document in nine from 1969 on has withheld text.
> - *Whether the policy worked.* FRUS prints officials' opinions, and no regular figures for
>   seizures, prices or addiction.
> - *How other governments saw it.* Look in their own records and the League of Nations'.
> - *Enforcement at home between the wars.* FRUS prints almost nothing. Look in the records of the
>   Treasury's Bureau of Narcotics.

**A question that asks for a judgment.** *What have been the successes, failures and lessons of
American efforts to help end other countries' wars?* It gives its test for success and says whose
test it is, and it answers with events and not with counts.

> *An AI model wrote this overview from FRUS Explorer's copy of the 553 volumes published and
> digitized by December 31, 2026. No historian has checked it.*
>
> **What FRUS contains.** FRUS follows at least 55 American efforts to end or prevent other
> countries' wars. They run from the Paraguayan War of the 1860s to the Falklands in 1982, most of
> them since 1944. The early volumes print letters to and from envoys. From the 1940s they also print
> what officials told one another.
>
> My own test for success is an agreement that held for five years.
>
> *Successes.* In June 1905 Theodore Roosevelt urged Russia and Japan "to open direct negotiations
> for peace with one another" (1905, Document 876). That October the Emperor of Japan thanked him
> for his part in the Treaty of Portsmouth (Document 911). In 1962 the Kennedy administration
> settled the quarrel over West New Guinea by pressing an ally. The aim, a White House aide wrote,
> was "to force the Dutch to buy Indonesian administration" (1961–1963, Volume XXIII, Document
> 265). In March 1979 Egypt and Israel signed a peace treaty at the White House (1977–1980, Volume
> IX, Document 239).
>
> *Failures.* By December 1946, after a year as mediator in China, George Marshall saw no further
> role for himself. It was "going to be necessary for the Chinese, themselves, to do the things I
> endeavored to lead them into" (1946, Volume X, Document 353). By November 1963 the CIA thought it
> "highly unlikely" that the coalition set up in Laos in 1962 would be "more than a shell"
> (1961–1963, Volume XXIV, Document 490).
>
> *Lessons.* Officials drew three. Wait until both sides ask: in 1870 Hamilton Fish ruled out
> mediating between France and Germany "unless upon the joint request of both of the warring
> powers" (1870, Document 146). A side that is winning will not stop: Japan said so in November
> 1894 (1894, Appendix I, Document 74). And a settlement can cost you an ally. George Ball warned
> about Cyprus in January 1964: "Anyone who settles this is going to come down hard on the Greeks"
> (1964–1968, Volume XVI, Document 4).
>
> **Where FRUS points in the archives.** Open these first. Little of this is online, except file
> 763.72119.
>
> - *Central Decimal Files*, 1910–1963, Record Group 59 (identifier 302021), partly restricted. Look
>   under file numbers such as 763.72119, on ending the First World War, and 501.BB Palestine.
> - *Subject-Numeric Files*, 1963–1973, Record Group 59 (identifier 580618), partly restricted.
>   Look under POL 27, for military operations, such as POL 27 CYP for Cyprus.
> - *Records of the Office of the National Security Advisor (Carter Administration)*, 1977–1981,
>   Carter Library (identifier 560131). Egypt and Israel, Rhodesia, Namibia.
>
> **What FRUS cannot tell you.**
>
> - *The 1990s.* Volumes on Northern Ireland, the Balkans and the Middle East peace process are not
>   published yet.
> - *Parts of 1958–1963.* The microfiche supplements on Lebanon, Laos and the Congo are not
>   digitized.
> - *Everything that was said.* About one document in ten from 1961 to 1980 has withheld text.
> - *What the warring sides wanted.* FRUS has what they told Americans. Look in their own archives.
> - *Whether American help made the difference.* No document shows what would have happened without
>   it.

**An early period, in words that FRUS does not use.** *How did the industrial revolution affect
American foreign policy between 1865 and 1917?* It answers although FRUS never uses the phrase. For
letters that have no source note, it names the likely series and says that they are inferred.

> *An AI model wrote this overview from FRUS Explorer's copy of the 553 volumes published and
> digitized by December 31, 2026. No historian has checked it.*
>
> **What FRUS contains.** FRUS prints about 55,000 documents for the years from 1865 to April 1917.
> Nearly all are letters between Washington, its diplomats and foreign governments. They show what
> the United States asked for abroad, and seldom the discussion behind it. None uses the phrase
> "industrial revolution". They write of "manufactures", "markets" and "capital".
>
> *Markets.* In 1877, during a depression, Secretary of State William Evarts asked American
> diplomats and consuls in Latin America what manufactured goods could be sold there (1877,
> Appendix, Document 1). Twenty years later Richard Olney told the minister in Peking: "Our
> interest is to keep foreign markets open for our manufactures" (1897, Document 86). Yet much of
> the trade diplomacy was about food. In 1897 Washington's case against France's ban on American
> pork was a letter from the Secretary of Agriculture (1897, Document 145).
>
> *Workers.* In October 1880 American commissioners in Peking asked China to let the United States
> limit the immigration of laborers whenever its "social or industrial interests" required it
> (1881, Document 126).
>
> *Capital.* In May 1911 Philander Knox put a question to senators. Should the government "make
> American capital an instrumentality to secure financial stability, and hence prosperity and
> peace" in the republics near the Panama Canal (1912, Document 753)?
>
> *War.* In December 1914 Washington protested to Britain over seized American cargoes, copper
> among them (1914, Supplement, Document 559). But when Woodrow Wilson asked for war in April 1917,
> he put trade second: "Property can be paid for; the lives of peaceful and innocent people can not
> be" (1917, Supplement 1, Document 231).
>
> **Where FRUS points in the archives.** FRUS prints almost no source notes before 1907, so the
> first three are my inference from who wrote to whom. All five are in Record Group 59, and only the
> last is restricted, in part. Nearly all of the first four can be read online.
>
> - *Diplomatic Instructions*, 1785–1906 (identifier 593313), by country. Olney's letter should be on
>   the roll for China, 1893–1899 (149300854).
> - *Despatches from Diplomatic Officers*, 1789–1906 (identifier 603720), by country. What the posts
>   wrote back.
> - *Despatches from U.S. Consular Officers*, 1789–1906 (identifier 302031), by city. The consuls' own
>   reports on trade.
> - *Numerical Files*, 1906–1910 (identifier 654171). Letters of the same kinds, filed by case number.
> - *Central Decimal Files*, 1910–1963 (identifier 302021). File 763.72112, on wartime trade, is the
>   source of 774 of the printed documents. Most of that file is scanned.
>
> **What FRUS cannot tell you.**
>
> - *What manufacturers wanted.* Four documents name the National Association of Manufacturers.
>   Look in its own records, and in the trade reports that the Department published separately, as
>   *Commercial Relations of the United States*.
> - *How tariffs were made.* That happened in Congress. FRUS prints the treaties and protests that
>   followed.
> - *The dispute with Japan over immigrants, 1906–1908.* FRUS prints only the President's annual
>   messages on it. The letters should be in the Numerical Files.
> - *Cause and effect.* Officials gave industry as a reason. FRUS cannot show what they would have
>   done without it.

### 14.17 The second finding aid: when the vectors enter the pass

Appendix A says what the vector artifacts are, and §A.8 what they cannot tell you. This section
says when a session uses them, on what, and what it owes for having done so. It is the method four
sessions converged on without being told, in the 2026-10-27 measurement
(`Planning/C-3-Vectors-Tier-Results-2026-10-27.md`: Opus 5.5 at `medium` and Sonnet 5.5 at `high`,
two runs each, handed Appendix A and the artifacts on a question about Cuba), stated as a rule.
The vectors are a **second finding aid**, anchored on documents the first one found, and a
neighbour is a reading suggestion until the document has been read.

**They enter after the heading scope and the first anchors, and before the scope closes.** The
full-text pass (§§14.1–14.9) chooses the volumes and the eras' key documents, and those are the
anchors: a neighbour pass run before there is an anchor has nothing to anchor on, and one run
after the collection is written can add nothing to it. All four sessions put it there. The first
vector command came at lines 23 to 117 of logs of 62 to 192 lines, after the full-text scoping and
the first reads, and every anchor was a document the full-text or heading pass had found.

**What to run, when the brief hands over the artifacts:**

1. **First, the digests and both baselines** (§A.2, §A.5): the digest compared across every file
   you touch, then random pairs and the k-th-neighbour distribution over a random sample, computed
   at the digest in use. Every figure in Appendix A is one generation's.
2. **Required: the nearest neighbours of one anchor per era or per finding**, ten to twenty-five by
   Hamming over the corpus binary, each joined on both keys into `document_dates` and
   `document_cache` and **flagged three ways**: in your scope set or outside it; the anchor's
   decade or another; the question's own word present in its text or absent. A neighbour flagged
   *outside* or *absent* is the candidate the vectors exist to find (§A.5's vocabulary drift).
   Read it whole, and if it bears on the question add it to the scope and the collection. Both
   documents the 2026-10-27 sessions reached this way and no other came out of a flagged join: a
   Dulles memorandum of March 1959 that never uses the word Cuba (`frus1958-60v05/d112`, flagged
   absent, at Hamming 106 to Mallory's memorandum of April 1960), and Fish's instruction to
   Cushing of February 1874 (`frus1874/d552`, flagged another decade, at 61 to Sherman's
   instruction to Woodford of July 1897), which lay outside that session's scope set as well.
   Neither came from the map or the centroids.
3. **Judge a neighbour against the k-th-neighbour baseline, and a set's cohesion against random
   pairs.** The Dulles memorandum sat at about the median distance of a document's 25th-nearest
   neighbour: a lead that reading justified, not the distance, as its session said.
4. **Required: near-duplicates before any count over a set you built**, by
   [§14.9](#149-where-the-corpus-double-counts-itself)'s recipe. Three of the four sessions found
   the same reprint, at Hamming 4.
5. **The map only to test whether the subject forms a region of the corpus**, which is
   [§14.10](#1410-two-bundled-artifacts-that-scope-the-corpus)'s label test, and any cluster figure
   with the set's unclustered share, N of M, against an era-matched baseline on the layout in
   use, or no cluster figure.
6. **Centroid similarity is not part of the pass.** In all four sessions it found what §A.5 says
   it finds, adjacent annual volumes nearest one another, and changed no answer; and its cosines
   were the figures every session printed with neither the calibration offsets nor the word *raw*
   ([§A.7](#a7-free-text-queries-require-the-embedder)'s last paragraph). §A.5 still describes
   the centroid block, as a reference to the file. Any cosine the reader does see is calibrated or
   labelled raw.

**Vector-reached, in two readings.** A cited document is vector-reached when a vector operation
surfaced it, and the term needs both of its readings. The four sessions claimed five such
documents; their refuters, re-running every query each session logged, counted two, and all three
they discounted sat inside the session's own chapter-heading scope.

- **Strict:** no full-text or heading query you logged returns it. Before you claim it, re-run your
  logged queries against the pair and show the result, as a refuter will.
- **Practical:** it was in no result set you had read when the neighbour list surfaced it.

A document inside your own heading scope is practical at most. The strict count also depends on
how wide the full-text scope was drawn: the session whose scope was every dated document matching
*cuba* or *cuban*, 12,256 of them, ran the most anchors of the four, eight, and counted none,
because every neighbour that names the subject was already inside its scope. The memo reports each
cited document under both readings, in its VECTORS section (§14.16); the overview's sentence uses
the strict reading alone, and the collection's note on such a document says *Found by its
similarity to* the document it was found from, *by no word search; read in full* (§15.1a).

---

## 15. Writing a collection the app can open

Everything above is read-only. This section is the one place the traffic runs the other way: an
agent's candidate list can be written as a `.fruscollection` file, which the researcher opens and
edits in the app like any other collection. That closes the loop — the shortlist stops being text
in a chat window and becomes an object with documents in it.

The format is a plain JSON file with a versioned, **tolerant reader**: unknown keys are ignored,
unknown entry kinds are skipped rather than misdecoded, and the compatibility gate is explicit. You
do not need the app's source to write one.

### 15.1 The write-minimum

Every key below is required. There are no others you must supply.

```json
{
  "format": "fruscollection",
  "formatVersion": 1,
  "name": "Escalation rhetoric — round 1",
  "composition": {
    "defaultBodyDepth": "full",
    "footnoteStyle": "all",
    "tocStyle": "citation",
    "applyHighlights": false,
    "includeNotes": true,
    "includeWordCloud": false
  },
  "entries": [
    { "kind": "heading", "text": "Strong candidates" },
    { "kind": "document", "volumeId": "frus1961-63v11", "documentId": "d1" },
    { "kind": "document", "volumeId": "frus1964-68v32", "documentId": "d17" }
  ]
}
```

Those bytes are a test fixture in this repo, not an illustration. If they stop opening, the suite
fails.

| Key | Notes |
|---|---|
| `format` | Must be exactly `"fruscollection"`. Anything else is rejected outright rather than imported as empty. |
| `formatVersion` | `1` is right for a hand-written file. See §15.3 before raising it. |
| `name` | The collection title. |
| `composition` | All six keys above are required; the values shown are the app's own defaults for a new collection. |
| `entries` | Array order **is** collection order. May be `[]`. |

Each entry needs only `kind`. The kinds are `document`, `heading`, `prose`, `excerpt` and
`generated`; a candidate list needs only the first two, and §15.1a shows what the other three, a
document's `notes` and `headnote`, and the title page carry when the file is a reading round's deliverable. A
`heading` carries its title in `text`; a `document` carries `volumeId` and `documentId` — the same
pair everything else in this guide is keyed by.

Save with a `.fruscollection` extension. The file pickers match on the extension, so a `.json` file
with perfect contents will not be offered.

### 15.1a The findings in the file

A reading round's collection is not a candidate list; it is the overview in the historian's own
tool (§14.16). The format carries five entry kinds, per-document notes and a title page, and the
app does something with each of them (`NativeCollectionFormat.swift`, `ExcerptVerifier.swift`,
`CollectionGeneratedBlocks.swift`; the manuals' §12.3–§12.5 and §12.11):

| In the file | What the app does with it | What the agent puts there |
|---|---|---|
| `introductionText`, `authorLine`, `note` | The title page of every export, and the collection's description | The two sentences that say who wrote it and whether anyone has checked it, then the three-part bottom line; the run's name and date; the one-line answer |
| `heading`, with `level` 1 to 3 | Sections in the editor, the preview and every export's table of contents | The overview's findings, in order |
| `prose` (`text`; rich text optional) | A prose block between documents, kept through every export | The finding of the section in the reader's register, and a closing block naming the threads the round could not follow |
| `notes` on a `document` entry | Research notes attached to the document on import: in the Research rail, below the body in exports, indexed for search at once | Why this document is here and what it shows, one short note, opening with an attribution line |
| `excerpt` (`text` + the document pair) | A block quote with an automatic citation, **checked against the document before every export and again when a corrected volume arrives**: presentation forgiven, wording not, elided fragments in order | Every quotation the overview relies on, as §8's check verified it |
| `generated` with `generatedBlockType` | Apparatus built from the app's own data at every export: `archivalSources` (Sources & Archives, with NARA links where resolved, the central files grouped by class), `chronology` (headed by president where it spans more than one), `bibliography` (each volume cited once, its documents and their pages beneath), `personsIndex`, `thematicIndex`, `documentsCited` (*Documents Cited, Not Included*: what the documents cite that the collection does not hold, a page the editors cited named as the page where it does not settle the document), `abbreviations` (*Abbreviations & Terms*: each abbreviation the documents link to their volume's list, with the volume's definition, where the collection prints the part that links it; in the web page a term leads to its entry, and a tagged name to its `personsIndex` entry), `archivalFilesCited` (*Archival Files Cited*: the archival files the documents' footnotes name, each with the notes that name it, by the number the volume printed, and the editors' words, read from `external_citations` and never added to `archivalSources`); and `noteOnTheText`, the Note on the Text, written from what the documents print (whose titles and headnotes are the compiler's, what is left out, the quoted passages), which prints nothing where it has nothing to say | `archivalSources` at the end; `chronology` at the top for a question about a crisis; `noteOnTheText` last |
| `titleOverride` and `dateLine` on a `document` entry | The compiler's title, which leads the document in the table of contents and the export, the volume's heading following under the words *As published:*; and the compiler's date line under it, which prints only under a title | A plain label where the printed header is unreadable |
| `headnote` on a `document` entry: `text`, `authorship`, `writerName` (and `format` and `fields` for a structured one), with `"includeHeadnote": true` | A headnote above the document in every export, named by its writer: *Headnote by Agent run, round 2, 2026-10-14*. Each import makes a draft of its own from it | The document's finding in a sentence or two, as `"authorship": "userWritten"` with the run's name as `writerName` (limit 1) |
| `includeHeadnote` on a `document` entry, and `headnoteDefault` on a `heading` | Whether a document's headnote prints: `true` or `false`; absent, the section's `headnoteDefault`, then the collection's `composition.defaultIncludeHeadnote` | `true` where you supply a `headnote`, and nothing elsewhere |
| `citationStyle`, `opening`, `labels`, `includeRelatedDocuments` at the top level | The collection's citation style (`historyAtState`, `chicago`, `turabian`), which line leads a document with no title (`citation`, `volumeHeading`), its own words for the labels its exports print, and its *See also* default | Nothing: they are the historian's to choose |
| `documentBreak`, `pageNumbersInWord` at the top level | Where the exports break the page between documents (`newPage`, `runOn`; absent, each format as it always has), and whether the Word file numbers its pages. The paper, Letter or A4, is the reader's device's and has no key | Nothing: they are the historian's to choose |
| `numbersDocuments` at the top level (since the version after 1.1.1) | `true` where the exports number the documents themselves, *Item 1*, *Item 2* and so on in the collection's order, over each and in the lists that name one; absent, they do not. `labels` holds the collection's own words for a number, as `item` and `items` | Nothing: it is the historian's to choose |
| `"selectedPassages"` as a depth (`composition.defaultBodyDepth`, or `bodyDepthOverride` on a `heading` or a `document`), and `passages` on a `document` entry: each `{ "text", "start", "end", "renderingVersion", "colorTag" }`, only `text` required | The document prints the passages alone, in its own order, under its heading and dateline, with *Left out of this collection.* in italics where its text is left out, and under it, on a line of its own, an editors' mark of omission that text held (a row of asterisks, an ellipsis or a bracketed *[omission]*, by the year its volume was published), and the footnotes the passages call; a mark left out with no words prints where the volume prints it. Each passage is found in the reader's own copy of the text, by its offsets where its `renderingVersion` is the reader's and otherwise by its words, and is checked as an excerpt is before it prints; one not found is left out, and the Note on the Text says so. The passages are kept on the entry, and print until the reader chooses highlights of their own for the document. A document at that depth with no passage prints its citation alone | The passages the reading turns on, verbatim, as retrieved; `text` alone is enough, since the app finds each by its words |

A note on a document the vectors found says so in the reader's words, after its attribution line:
*Found by its similarity to* the edition citation of the document it was found from, *by no word
search; read in full.* No distance, cosine or cluster goes into it, and it is written only for a
document [§14.17](#1417-the-second-finding-aid-when-the-vectors-enter-the-pass)'s strict reading
counts.

The example below opens in the app; like §15.1's, it is a test fixture and not an illustration.
The ids are §15.1's, the texts are placeholders, and an excerpt whose text is not in its document
is what the app's excerpt check exists to catch, so write the passage as retrieved.

```json
{
  "format": "fruscollection",
  "formatVersion": 2,
  "minimumReaderVersion": 1,
  "name": "Escalation rhetoric — round 2",
  "authorLine": "Agent run, round 2, 2026-10-14",
  "introductionText": "An AI model wrote this collection from FRUS Explorer's copy of the 553 volumes published and digitized by December 31, 2026. No historian has checked it. What FRUS contains: … Where FRUS points in the archives: … What FRUS cannot tell you: …",
  "composition": {
    "defaultBodyDepth": "full",
    "footnoteStyle": "all",
    "includeSourceNote": true,
    "tocStyle": "citation",
    "applyHighlights": false,
    "includeNotes": true,
    "includeWordCloud": false
  },
  "entries": [
    { "kind": "heading", "text": "The channel of 1963", "level": 1 },
    { "kind": "prose", "text": "Why these documents, and what thread they follow, in two or three sentences." },
    { "kind": "document", "volumeId": "frus1961-63v11", "documentId": "d1",
      "includeHeadnote": true,
      "headnote": { "text": "What this document shows, in a sentence or two.",
                    "authorship": "userWritten", "writerName": "Agent run, round 2, 2026-10-14" },
      "notes": ["Agent finding, round 2, 2026-10-14: what this document shows, in one short note."] },
    { "kind": "excerpt", "volumeId": "frus1961-63v11", "documentId": "d1",
      "text": "The passage, verbatim, as retrieved from the document." },
    { "kind": "generated", "generatedBlockType": "archivalSources" },
    { "kind": "generated", "generatedBlockType": "noteOnTheText" }
  ]
}
```

Three limits:

1. **A headnote names its writer, and the app will not guess one.** `authorship` is one of
   `aiGenerated`, `aiEdited` and `userWritten`, and the app prints the first as Apple
   Intelligence's, so an agent's headnote is `userWritten`, with the run's name as `writerName`:
   every export prints it under the headnote. A headnote with no `text`, or with an `authorship`
   missing or none of the three, is not imported. A file before version 1.1 of the app named a
   headnote by a summary id that exists only on its author's devices, and an app before 1.1
   ignores `headnote`: where `includeHeadnote` is `true` it prints, under *Headnote*, a summary
   of the document stored on the reader's device, or a sentence asking for one.
2. **Imported notes carry no author.** They become the historian's own research notes,
   indistinguishable from ones they wrote. Every agent-written note opens with an attribution
   line naming the run and the date, so the notebook keeps its provenance.
3. **A collection carries no number the memo does not** (§14.16). The file is the argument and
   the evidence; the counts and their queries stay in the memo.

### 15.2 One constraint the app does not enforce

**A `document` entry MUST carry both `volumeId` and `documentId`.** Omit either and the file still
opens, the collection still lists the entry, and every export of it is silently empty — the ids are
coerced to empty strings on import and filtered out by every downstream resolver, with no error at
any point.

This is the worst failure shape available to an agent-written file, so treat it as a hard rule on
your side. Nothing will tell you.

The checks, against the copy of the index the list was written from — every rule in this section
and [§14.9](#149-where-the-corpus-double-counts-itself)'s edition fold:

```python
import json, sqlite3, sys
path, db = sys.argv[1], sys.argv[2]        # the .fruscollection, and the index it was written from
c, problems = json.load(open(path)), []
if not path.endswith(".fruscollection"): problems.append("extension is not .fruscollection")
v = c.get("minimumReaderVersion")          # §15.3: the gate is this floor, else formatVersion,
if v is None: v = c.get("formatVersion")   # and the app opens a file whose gate is 2 or less
if c.get("format") != "fruscollection" or type(c.get("formatVersion")) is not int \
        or type(v) is not int or v > 2: problems.append("format gate (§15.3)")
missing = {"defaultBodyDepth", "footnoteStyle", "tocStyle", "applyHighlights", "includeNotes",
           "includeWordCloud"} - set(c.get("composition", {}))
if missing: problems.append(f"composition keys missing: {sorted(missing)}")
docs = [e for e in c.get("entries", []) if e.get("kind") == "document"]
pairs = [(e.get("volumeId") or "", e.get("documentId") or "") for e in docs]
if any(not v or not d for v, d in pairs): problems.append("an entry lacks volumeId or documentId")
for e in c.get("entries", []):
    h = e.get("headnote")
    if h is not None and (e.get("kind") != "document" or not isinstance(h, dict)
            or not str(h.get("text") or "").strip()
            or h.get("authorship") not in ("aiGenerated", "aiEdited", "userWritten")):
        problems.append("a headnote with no text, no known authorship, or not on a document (§15.1a)")
    if "includeHeadnote" in e and type(e["includeHeadnote"]) is not bool:
        problems.append("includeHeadnote is not true or false, which an older app refuses (§15.3)")
    ps = e.get("passages")
    if ps is not None and (e.get("kind") != "document" or not isinstance(ps, list)
            or any(not isinstance(p, dict) or not str(p.get("text") or "").strip() for p in ps)):
        problems.append("passages not on a document, or a passage with no text (§15.1a)")
if len(pairs) != len(set(pairs)): problems.append(f"{len(pairs) - len(set(pairs))} duplicate pairs")
con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
known = set(con.execute("SELECT volume_id, document_id FROM document_cache"))
absent = [p for p in pairs if p not in known]
if absent: problems.append(f"{len(absent)} pairs not in document_cache, e.g. {absent[:3]}")
vols = {v for v, _ in known}
twins = sorted({v for v, _ in pairs if v + "Ed2" in vols})
if twins: problems.append(f"first edition beside its Ed2 (§14.9): {twins}")
print(len(docs), "documents;", "; ".join(problems) or "all checks pass")
sys.exit(1 if problems else 0)
```

A pass prints the document count and `all checks pass`; anything else names the rule broken and
exits 1.

### 15.3 Versions, and stamping your own provenance

The reader's gate is `minimumReaderVersion` when present, and **`formatVersion` when it is absent** —
not 1, which is a distinction worth knowing if you are tempted to write a higher `formatVersion`. A
file declaring `formatVersion: 3` with no floor is *rejected* by a version-2 reader; the same file
declaring `"minimumReaderVersion": 1` is accepted and its unknown features ignored. Write
`formatVersion: 1` and no floor unless you have a reason. The reason §15.1a gives is the common
one: a file carrying an excerpt, a generated block, a document's `notes`, `headnote`,
`includeHeadnote`, `titleOverride`, `dateLine` or `passages`, a title-page field or one of the collection's
own settings is a version-2 file, so write `"formatVersion": 2` with
`"minimumReaderVersion": 1`, as its example does, since every one of those degrades in a
version-1 reader rather than corrupting. Version 1.1 of the app added a headnote's text, the
date line, a section's `headnoteDefault` and the four collection settings at version 2, with the
floor kept at 1: an app before 1.1 opens such a file and ignores the keys it does not know. It
refuses the whole file, though, when a key it knows has another type, so `includeHeadnote` is
`true` or `false` and nothing else. A depth of `"selectedPassages"` is a string where a string
goes, so an app before 1.1 opens the file too; it reads the depth as the full text, as it reads
any depth it does not know, ignores `passages`, and prints the document whole.

**Unknown top-level keys are free.** You may stamp provenance without any format change:

```json
"generator": "my-agent/1.0, 2026-08-31, query: escalation rhetoric"
```

The app ignores it. It also does not preserve it: a collection re-exported from the app drops the
key, deliberately — that file was written by the app, not by you, and carrying your stamp forward
would be a claim the file cannot support.

### 15.4 What this is good for, and what it is not

Good for: handing back a ranked candidate list as something the researcher adjudicates by reading;
grouping it with headings so your reasoning survives the hand-off; round-tripping, since a
collection exported *out* of the app is the same format and you can read the researcher's curation
back.

Not good for: asserting anything. A collection is a reading list. It carries no claim that the
documents are related, and the researcher's judgement is applied after they open it — which is the
division of labour [§10](#10-what-frus-is-as-evidence) argues for throughout.

---

## Appendix A: The semantic vector artifacts

The database is not the only structured layer FRUS Explorer ships. The app also carries a set of
**semantic vector artifacts** — a neural embedding of every document in the corpus, quantized and
packed for on-device retrieval — and they are just as usable by an outside agent as the SQLite
index is. Everything in this appendix was verified against the shipped files: the binary headers
parse as documented, the id encoding round-trips for all 553 volumes, and every worked example
below was executed as shown.

One structural fact frames all of it: **the shipped artifacts are complete for document-to-document
work with no embedding model at all** ([§A.5](#a5-what-an-agent-can-do-with-no-model)). Related
documents and the map are anchored on an existing document, so an outside agent can reproduce every
one of them from the bundled files alone.

Free-text queries are the exception, and they need the embedder
([§A.7](#a7-free-text-queries-require-the-embedder)). *(Corrected 2026-08-31: this paragraph used to
say "the app itself never embeds free text." Build 44's Search by Meaning falsified that — the app
now embeds queries on-device — and the query-side prompt it uses is named in §A.7 rather than left
to you.)*

This appendix is the reference. When a session should use the artifacts, on which documents, and
what its memo and overview owe for them is
[§14.17](#1417-the-second-finding-aid-when-the-vectors-enter-the-pass).

### A.1 What ships, and where

| Artifact | Contents | Where |
|---|---|---|
| `semantic-vectors-index.json` (~73 KB) | Identity and provenance: per-volume row offsets, run-length-encoded document ids, the provenance pin, measured retrieval parameters | App bundle `Resources/` |
| `semantic-vectors-binary.bin` (~19.5 MB) | Tier 1: one 512-bit **sign vector** per document (314,616 of them), then 660 int8 **centroids** (553 volumes + 107 subseries) | App bundle `Resources/` |
| `<volume>.vec` shards (~150 KB each) | Tier 2: full **int8 512-dim vectors** with a per-document scale, one file per volume | `…/Application Support/FRUSExplorer/SemanticVectors/` |
| `semantic-map.bin` (~1.9 MB) | One `(int16 x, int16 y, uint16 cluster)` placement per document — a 2-D UMAP layout with HDBSCAN clusters | App bundle `Resources/` |
| `semantic-map-index.json` (~25 KB) | Per-cluster labels (c-TF-IDF terms), centres, document counts, era histograms | App bundle `Resources/` |

The bundle path on macOS is `/Applications/FRUS Explorer.app/Contents/Resources/`. The Tier-2
shards live beside the database in Application Support and exist **only for volumes whose vectors
have been fetched** (by default that tracks volume downloads; Settings ▸ Library ▸ Volumes & Storage
▸ Match Files ▸ *Download With Volumes* controls it) — whereas Tier 1 and the map cover the
**entire 553-volume corpus regardless of your library**. That asymmetry cuts both ways: semantic
neighbors can point at documents you cannot open locally (resolve them via the canonical URL), and
the semantic tier is the one place in the app's data where a claim about the *whole* corpus is
actually possible.

### A.2 The provenance pin, and the one family rule

Every artifact carries the same 32-byte SHA-256 **provenance digest**, computed over everything
that changes the numbers: model id, GGUF weight hash, native and shipping dims, chunking, the
document prompt (trailing space included), the pooling rule, and the quantization rules. The
index carries it as `provenanceDigest` (hex); each binary carries it in its header at offset 20.

The family rule is: **no consumer may mix two generations.** A shard from one generation must
never rescore candidates from another — refuse, re-fetch, or degrade, never blend. For an outside
agent that means one check before any scoring: read the digest from each file you touch and
compare. Verified on the shipped set: index, corpus binary, and map all carry the same digest.

### A.3 Document identity: stored, never derived

Rows in the binary tier are keyed by the index's `volumes` table: each volume states its
`rowOffset` (`r`), its document count (`n`), and its ids as run-length-encoded segments (`seg`).
**Do not guess ids from ordinals.** The obvious rule — document at ordinal *i* is `d{i+1}` — was
measured against this corpus and mis-keys 15,097 documents (4.8%), because a single letter-suffixed
id (`frus1865p1`'s `d373a`) shifts every document behind it. A wrong key here never fails: every
vector still resolves and every score is plausible; the neighbors shown just belong to different
documents than the ones named.

The faithful decode (mirroring `SemanticVectorsKit/DocumentIDSegments.swift`): a run only ever
forms over ids that are exactly `d` + digits with no redundant leading zero; anything else
(`d373a`, `appA`) is a literal single-document segment.

```python
def numeric_part(doc_id):
    if not doc_id.startswith("d"): return None
    digits = doc_id[1:]
    if not digits or not digits.isdigit(): return None
    if len(digits) > 1 and digits[0] == "0": return None
    return int(digits)

def decode_segments(segments):          # one volume's "seg" array
    ids = []
    for seg in segments:
        assert seg["s"] == len(ids)     # segments are in row order
        ids.append(seg["i"])
        if seg["n"] > 1:
            base = numeric_part(seg["i"])
            ids.extend(f"d{base + k}" for k in range(1, seg["n"]))
    return ids
```

Run the round trip before trusting anything built on it — decoded length must equal `n` for every
volume (verified: 553 of 553 on the shipped index).

### A.4 Binary layouts

All three binaries share the shape: a 64-byte little-endian header, then flat arrays. Read `dims`
from the header rather than hard-coding 512 — the shipping width is a regeneration lever.

```
semantic-vectors-binary.bin                      <volume>.vec (Tier-2 shard)
0   magic "FRSV"              4 B                0   magic "FRSS"              4 B
4   version                   4 B  UInt32        4   version                   4 B  UInt32
8   shipping dims             4 B  UInt32        8   shipping dims             4 B  UInt32
12  document count            4 B  UInt32        12  document count            4 B  UInt32
16  centroid count            4 B  UInt32        16  provenance digest        32 B
20  provenance digest        32 B                48  zero padding             16 B
52  zero padding             12 B                64  int8 codes      docs × dims B
64  sign bits      docs × dims/8 B               ..  scales          docs × 4    B  Float32
..  centroids  centroids × (dims+4) B
    (int8 codes, then Float32 scale)

semantic-map.bin
0   magic "FRSM"              4 B
4   version                   4 B  UInt32
8   document count            4 B  UInt32
12  cluster count             4 B  UInt32
16  grid extent               4 B  UInt32
20  provenance digest        32 B
52  zero padding             12 B
64  placements       docs × 6 B  (int16 x, int16 y, uint16 cluster; 0xFFFF = unclustered)
```

Sign bits are packed **MSB-first, and a zero component packs as a set bit** (the rule is `>= 0`).
Centroids follow the sign-bit block in a fixed order: the 553 volumes in index order, then the 107
subseries in the index's `subseries` order. Dequantize any int8 vector as `code × scale`.

### A.5 What an agent can do with no model

Every figure in this appendix is one generation's reading. An agent recomputes the ones it relies
on at the digest in use, and the appendix is re-taken after each regeneration, as it was on
2026-10-26.

**Nearest neighbors of a document, corpus-wide.** XOR-and-popcount over the sign bits. Executed
against the shipped binary (EmbeddingGemma 2, digest `89481b18…`, re-taken 2026-10-26), the ten
nearest neighbors of `frus1861/d111` are:

```
hamming  57  frus1861/d119        hamming  77  frus1862/d262
hamming  62  frus1861/d39         hamming  78  frus1861/d20
hamming  70  frus1863p1/d254      hamming  78  frus1862/d111
hamming  75  frus1862/d130        hamming  78  frus1862/d455
hamming  77  frus1861/d203        hamming  79  frus1862/d118
```

— all Civil War-era diplomacy, which is what a working index looks like. (The 300m generation's
list, which this paragraph carried until 2026-10-26, began `87 frus1862/d130`; three of its ten
survive here at shorter distances. A regeneration moves every list, as §A.8 says.)

Calibrate before reading any distance, against **two** baselines. Random pairs at this digest
(20,000 pairs drawn with the standard library's `random.Random(1877)`): mean 167, sd 15, 1st
percentile 132, minimum 95 of 512 — the list above at 57–79 is far outside chance. But every
nearest-neighbour list is a tail of that distribution by construction, so a neighbour at 110 is
not "top 0.1%" evidence of a link: over a 200-document sample the median document has its
25th-nearest neighbour at 108 (quartiles 101 and 113), and one document whose nearest neighbour
in the whole corpus sits at 130 is a semantic isolate. Judge a neighbour against the
k-th-neighbour distribution and a set's cohesion against random pairs; a random 512-bit pattern has
minimum 200 to 206 to the corpus (ten patterns). Recompute both after any regeneration: the 300m
generation's figures were mean 193, sd 17, 25th neighbour 124 and pattern minimum 215, and
EmbeddingGemma 2's distances run about 25 bits shorter throughout.

The core loop, given the `row_of`/`doc_of` maps built from §A.3's decode:

```python
import struct, heapq
blob = open("semantic-vectors-binary.bin", "rb").read()
ver, dims, docs, cents = struct.unpack("<IIII", blob[4:20])
bpr = dims // 8

def sign_row(row):
    o = 64 + row * bpr
    return int.from_bytes(blob[o:o+bpr], "big")

anchor = row_of[("frus1861", "d111")]
q, best = sign_row(anchor), []
for row in range(docs):
    if row == anchor: continue
    d = (q ^ sign_row(row)).bit_count()
    if len(best) < 10: heapq.heappush(best, (-d, row))
    elif -best[0][0] > d: heapq.heapreplace(best, (-d, row))
```

A full scan is milliseconds in a compiled language and a few seconds even in pure Python; no ANN
index is needed at this scale (the app measured its own full scan at 1.43 ms and decided the same).
`int.bit_count()` needs Python 3.10; on 3.9, which a Mac's system Python still is, write
`bin(q ^ sign_row(row)).count("1")`, which is the same count at a few times the cost.

**Semantic joins into the database.** This is where an agent goes past the app's own UI: take a
neighbor set or a cluster's members, then join `(volume_id, document_id)` into `document_dates`,
`document_sources`, or `person_mentions`. "Documents semantically near this memo but from a
different decade / a different archive / never citing this person" are one query each — questions
neither the vectors nor the database can answer alone. Vectors also recover what FTS structurally
misses: vocabulary drift across 130 years, and the French and Spanish enclosures that porter
stemming mangles.

**Volume and subseries similarity, and outliers.** The centroid block gives every volume a vector.
Executed against the shipped file, the volumes nearest `frus1861` by centroid cosine are
`frus1862` (0.989), `frus1863p2` (0.986), `frus1864p4` (0.984) — the adjacent Civil War annuals,
as they should be. A document's distance from its own volume's centroid is an off-the-shelf
outlier detector: "the least typical document in this volume."

**The map.** Six bytes per document give a 2-D position and a cluster; the map index names each
cluster with sampled c-TF-IDF terms and an era histogram. Verified example, in the 2026-10-15
layout (the EmbeddingGemma 2 generation, 140 clusters): `frus1881/d625`, the 1881 despatch from
Constantinople, sits in cluster 73, whose terms are `constantinople, terrell, porte, sublime` and
1,307 of whose 1,643 documents come from the layout's earliest era band; `frus1961-63v11/d1` sits
in cluster 42, `castro, somoza, cuban, cuba`, 7,650 documents, with `frus1964-68v31/d512`, a Chile
memorandum of 1964, beside it. (The example this paragraph gave until 2026-10-26, `frus1929v03/d17`
in a cluster labelled `israel, israeli, arab, uar`, was a reading of the 2026-10-10 layout: that
despatch is unclustered in this one, and so is `frus1913/d1028`. Before that the example was
`frus1881/d625` in `shah, iran, iranian, mosadeq`, true of the 2026-08-16 layout alone. An example
is a reading of one layout, like an id.) 88,059 of 314,616 placements (28.0%) are unclustered
(`0xFFFF`); that share is a property of the corpus, not an error, and any figure built on clusters
owes the reader the number. Its era dependence is a property of the layout, not a constant. Over
all placements, with each volume dated by the mean of the first and last years of its range in the
manifest, rounded down, 8,436 of the 34,046 documents of volumes dated 1861–1899 are unclustered in
this layout (24.8%), against 26,875 of the 100,373 of volumes dated 1945–1964 (26.8%). By the same
rule the 2026-10-10 layout left 12,776 of the 34,046 unclustered (37.5%) against 24,514 of the
100,373 (24.4%); the 2026-08-16 layout, over a narrower working scope with apparatus excluded and
Ed2 folded, gave 46.7% against 22.3%. Compare any set's unclustered share to an era-matched
baseline computed on the layout in use, never to the corpus figure.

**Near-duplicate detection.** FRUS reprints some documents across volumes, each copy under its own
id. Very small Hamming distances flag reprints — worth running over any sample before counting
anything, so a document printed twice is not counted twice. §14.9 gives the distances measured at
this generation and the recipe.

### A.6 Reranking with Tier-2 shards

The bundled sign bits are the recall stage; the shards are precision. The app's measured funnel —
take the ~800 best Hamming candidates, rerank by int8 cosine — reaches the recall@10 the index
states as `retrieval.measuredRecallAt10`, with the measurement cited in `retrieval.measuredBy`:
**0.902** at the 2026-10-15 generation, where the 300m before it reached 0.851. Read the index's
figure, which changes with the generation. Scoring against a shard: for documents *a* and *b* with
codes and scales,

```
cosine(a, b) ≈ scale_a · scale_b · dot(codes_a, codes_b)
```

(vectors are L2-normalized before quantization, so the dot product *is* the cosine up to
quantization error). Shard rows are in the volume's row order — identity again comes from the
index's segments, never from the shard, which deliberately carries no ids. Remember shards exist
only for fetched volumes; a missing shard is *typed-unavailable*, not zero similarity.

### A.7 Free-text queries require the embedder

To ask the corpus a question in words ("naval blockade diplomacy") rather than by anchor document,
you must produce a query vector in the same space, and the provenance pins exactly what that
means: model `embeddinggemma-2-Q8_0` (Google's EmbeddingGemma 2, Apache 2.0, as the ggml-org Q8_0
GGUF; builds 42 to 50 shipped EmbeddingGemma 300m, `text-embedding-embeddinggemma-300m-qat`, and a
vector from one model is no use against the other's), the GGUF's SHA-256 (in the index — verify
your download against it), document
prompt `"title: none | text: "` with its trailing space, 3,200-character chunks with 480 overlap,
char-length-weighted pooling of unit-norm chunk vectors, Matryoshka truncation to the shipping
width, L2 renormalization — then int8- or sign-quantize by the rules in §A.4 to score.

**The query-side prompt is now in the repo, and public** *(corrected 2026-08-31; this appendix
previously said the app never embeds queries, which was true when it was written and stopped being
true at build 44)*. The app ships on-device query embedding: it fetches the pinned EmbeddingGemma
GGUF and encodes through `SemanticQueryEncoder.encodeQuery`
(`FRUSExplorer/Semantic/SemanticQueryEncoder.swift:235`) under

```
SemanticQueryPrompt.queryPrefix = "task: search result | query: "
```

(`SemanticVectorsKit/SemanticQueryPrompt.swift:30`). Use it verbatim, trailing space included. It is
asymmetric with the document prompt on purpose — that is EmbeddingGemma's convention, not an
oversight — and a query embedded under a different prefix lands in a different region of the space,
which does not fail so much as quietly return worse neighbours.

**You probably already have the weights.** If you have used Search by Meaning, the app fetched the
pinned GGUF and checked it against the published length and SHA-256 before keeping it. Rather than
downloading 310 MB again and trusting a URL, reuse the copy the app validated:
**Settings ▸ Library ▸ Volumes & Storage ▸ Meaning Search** shows the file's location, with
*Show in Finder* and *Copy Path* on macOS. The path appears only while a verified copy is present,
so a path you can see is a file that passed its check.

The prompt itself is in the artifact too: `semantic-vectors-index.json`'s `provenance.queryPrefix`,
so the index is self-describing on both sides. It is published but deliberately **not** part of the
provenance digest — adding it changed no artifact's identity, and every previously downloaded shard
stayed valid. An artifact generated before this field existed simply omits the key.

**The caveat that stands:** the index's recall, 0.902 for EmbeddingGemma 2 (0.851 for the 300m),
was measured **document-to-document**. Text-query retrieval has been measured only by the owner's
25 judged queries, in August and for the 300m; EmbeddingGemma 2 shares 3.6 of its ten documents a
query with those lists, and the rest are not yet judged. So validate on queries you can check by
hand before trusting it in bulk. The prompt being pinned removes a source of variance; it does not
supply the missing measurement.

**The app's percentages are not raw cosines.** Since build 51 a Meaning match's "Semantic match ·
N%" is the cosine through `retrieval.scoreCalibration` in the index, `(cosine − 0.47) / 0.53` for a
question against a document and `(cosine − 0.40) / 0.60` between two documents, because
EmbeddingGemma 2's cosines run about twenty points above the 300m's for the same closeness. A cosine
you compute yourself reads higher than the app's figure for the same pair; apply the same offsets to
compare them.

### A.8 What the vectors cannot tell you

The database caveats in §7 all still apply — and the semantic layer adds its own:

- **Similarity is a lead, not evidence.** A neighbor is a reading suggestion. Nothing about
  embedding distance supports "these documents are related" as a historical claim; the claim comes
  from reading them, with the vector as the finding aid that got you there. Compare like statistics.
  A minimum-to-a-set is not comparable to a mean over pairs; the matched control for 'candidates are
  closer to the stratum than members are to each other' is min-to-nearest-member on both sides, and
  it inverted the published sentence when run (88.3 for members, 123.5 for candidates).
- **Vectors pool whole documents, footnotes included.** Each document is one vector — a weighted
  mean over its chunks, editors' annotation and all. Long documents blur; the chunk vectors that
  could localize a match are not shipped.
- **The neural layer is not reproducible.** The embedding was produced by an owner-run harvest;
  you cannot regenerate it, only cite it. Record the provenance digest and the index's `generated`
  and `harvestGenerated` stamps the way you would cite an edition, and re-record them after any
  app update — a regeneration changes every neighbor list.
- **The map is a projection.** Clustering ran on the 2-D embedding, not the 512-dim space — the
  layout's input was the 256-dim cut (`layout.sourceDims`), not the shipped 512-bit sign block; map
  neighbours and Hamming neighbours are two measurements. 88,059 of the 314,616 placements are
  unclustered in the 2026-10-15 layout; that share is corpus-wide, and how it falls by era depends
  on the layout (§A.5: 8,436 of 34,046 documents of volumes dated 1861–1899 against 26,875 of
  100,373 of 1945–1964 in this one, where earlier layouts put the nineteenth century far higher).
  Compare any set's unclustered share to an era-matched baseline computed on the layout in use,
  never to the corpus figure. Labels are c-TF-IDF over a *sample* of each cluster's members. Use
  clusters to explore and to sample, not to measure.
- **A recall below 1 means misses.** At the index's `retrieval.measuredRecallAt10`, 0.902 at the
  2026-10-15 generation, about one of any document's ten true nearest neighbors is absent from the
  shipped funnel's answer. Fine for discovery; fatal for any claim of the form "no similar
  document exists."

A short addendum for the §12 house-rules block, when a session touches the vectors. It states
rules, not a method: what to run, and when, is §14.17.

```text
SEMANTIC VECTORS
- Identity comes ONLY from semantic-vectors-index.json's id segments. Never derive an id from
  an ordinal or a rowid.
- Before scoring, compare the 32-byte provenance digest across every artifact you touch; on any
  mismatch, stop and say so. Never mix generations.
- Report semantic neighbors as suggestions with their distances, never as evidence of a
  relationship. Similarity claims require reading the documents — and say which baseline each
  distance is measured against (random pairs, or the k-th-neighbour distribution), both computed
  at the digest in use.
- Tier-1 covers all 553 volumes even when the SQLite index does not: flag any neighbor whose
  volume is absent from document_cache, and cite it by its canonical URL.
- Absence of a neighbor is not evidence of absence: the funnel's measured recall@10, the index's
  retrieval.measuredRecallAt10, is below 1.
- A cosine the reader sees goes through the index's `retrieval.scoreCalibration` offsets
  (§A.7), or is labelled raw. Four runs of four skipped this in the 2026-10-27 measurement.
```


## Glossary

What each term means, in words a historian can use, with the section that explains it. Some of them
matter only to whoever runs the agents. They're here because agents use them in what they write.

| Term | What it means here | See |
|---|---|---|
| index, full-text index | The copy of the documents' text that the app searches, built on your device. It isn't the edition. | §1 |
| stem | The root that the index keeps in place of each word. *Containment*, *contains* and *containing* have one stem, so a search for any of them finds all three. | §7.1 |
| literal share | Of the documents that a phrase search found, the share that really use the phrase. An agent works it out by reading a sample. A *tolerant* share accepts other forms of the words, and a *strict* one doesn't. | §7.1 |
| false friend | A search word so common across the series that counting it tells you nothing about your question, such as *reform* or *Herter*. | §14.5 |
| control | A search that shows whether the method works. One control looks for words that must be there (*Department of State*), and another for words that can't be. | §14.2 |
| denominator, base | What a count is out of, such as "43 volumes" or "the dated documents of the 1930s." | §9 |
| grain | What is being counted: uses of a word, footnotes, documents, or volumes. | §9 |
| apparatus | What the editors added: front matter, editorial notes, footnotes, and the volume's index. A count includes them unless it says that it doesn't. | §7.2 |
| counting surface | The form of the text that was counted: the source file, the text without its markup, or whole words. Each gives a different number. | §14.3 |
| document date, volume year | The day that the editors give a document, and the years that its volume covers. A count by period has to say which it used. | §14.7 |
| came-from, pointed-at, note-cited, consulted | The four ways that FRUS leads to an archive. A source note says where a document *came from*. A footnote *points at* a record, usually one that FRUS didn't print. An editorial note *cites* records in its own text. And a volume lists what its editors *consulted*. They're never added together. | §8, §14.11 |
| second edition, fold | The index has two volumes in two editions. To *fold* them is to count the second edition and leave out the first. | §14.9 |
| volume id, document id | The database's short names for a volume and a document, such as `frus1958-60v07p1` and `d12`. Together they make the document's address at history.state.gov. They aren't a citation. | §4.1, §8 |
| record group, entry, lot file, NAID | What you give the National Archives to ask for a record. The *record group* stands for the agency: 59 is the Department of State. The *entry* is the number that the staff use for a series. The *lot file* is the number that the Department gave to an office's files. The *NAID* is the identifier in the National Archives Catalog. | §4.4, §14.11 |
| decimal class, subject-numeric file | The Department's two systems for its central files. From 1910 to January 1963 a file had a number, such as 611.41. From then to 1973 it had letters and numbers, such as POL 27 VIET S. | §4.4 |
| citation form | How a source note is worded. It tells you the filing system that a document was in, and not when the document was written. | §7.4 |
| person cluster | The entries in different volumes that the app takes to be one person, by the name. When it isn't sure, it keeps two entries apart, so a person's count may be too low. | §7.5 |
| subject tag | A subject given to a document because words in its text match. It's good for finding documents, and unreliable for counting them. | §7.7 |
| semantic neighbor, map | Documents that an AI model placed near each other because their language is alike. That's a lead for your reading, and not evidence that they're connected. | Appendix A |
| vector-reached | Of a cited document: found by its likeness to another document, and by no word search. The *strict* reading checks every search in the run's log. The *practical* one checks only the results that the agent had read by then. | §14.17 |
| read | The agent was given the document's whole text. A document that it found by a search, or saw only a passage of, doesn't count as read. | §14.16 |
| scoping, scope memo | The first stage, before anything is read. The agent finds which volumes and which words your question depends on, and the *scope memo* reports them. | §14 |
| round, thread | A *round* is one pass over the question, by one or more agents. A *thread* is one line of inquiry in it. | §14.12 |
| refuter, critic | Two more AI agents. The *refuter* is told to find the wrong number in the first agent's work. The *critic* is told to say whether another round would learn anything. | §14.12, §14.15 |
| reading round | A round in which the agent reads documents whole and quotes them, and reports how many of each. | §9 item 8 |
| kit | Instructions for whoever runs the next round: this question's rules, the words that mislead, the volumes to search, and the steps to repeat. It isn't written for the historian. | §14.16 |
| method appendix | A table that the app exports of every search you ran, with its scope, date and result. A paper can cite it. | manual §17.6 |

## See also

- [macOS User Manual](macOS-User-Manual.md) — the app's own analytics, search, and Source Explorer
  cover many of these questions with the caveats already built in. Try the built-in surface before
  writing SQL; it is often both faster and safer.
- [iOS / iPadOS User Manual](iOS-User-Manual.md)
- [`CLAUDE.md`](../CLAUDE.md) — the maintainer's reference, including every bundled index and the
  generator that produces it. The measured caveats recorded there are the source of several
  statements in this guide.
- [Citing FRUS](https://history.state.gov/historicaldocuments/citing-frus) — Office of the Historian.

---

*Version history*

- 1.73 — 2026-12-31: what a central file of 1950 to 1963 is about (plan of record row L215, the owner's answers 1113, 1118, 1119 and
  1122).
  §4.4 and §14.11: `decimal-class-labels.json` is schema 4. The two later schedules gain `subjects`, `ownHeadings` and `forms`, for the
  numbers FRUS cites, and 1950–59 gains `editions`, since the Department revised its manual in 1955. A key of those years reads in words
  where it named its country alone, or nothing. Libya has one name in the three schedules, and eleven headings of 1910–49 lose a slip of the
  typed manual's (*Mooring towns*). The countries' and classes' numbers are unchanged, so whether a key composes is too. §14.11:
  `provenance-flow-index.json` is schema 2. A central-file number that had two meanings is two units there, `868.00|1910-1949` and
  `868.00|1950-1963`, and `renumbered` lists the 102 of them. No change of version or floor.
- 1.72 — 2026-12-31: §14.11's row for `decimal-class-labels.json`: a country the filing manuals print in two spellings has the one FRUS
  prints (plan of record row L214, the owner's answer 1103), and the numbers that name more places are counted again, 98, 92 and 86. No
  change of version or floor.
- 1.71 — 2026-12-31: the rest of what the review behind 1.68 and 1.69 asked for. **§12's block** now tells an agent how to
  find what an overview has to say: the volumes not yet out, on the Office's status page; what editorial notes and the volumes'
  lists of sources cite, beside source notes and footnotes; what can be read online; and series that fit a question though FRUS
  never cites them. Events at home join its limits of FRUS, since two of the three models name one. It is 265 lines where it
  was 242. The paragraph after it had still said that it was 221, with a section on writing for readers that a tier had run.
  **§4.4**: one search for what editorial notes cite, the block's, which finds 4,771 notes where the last found 4,704, and all
  4,404 that name a file by an exact form. **§10** lists the questions that FRUS can't answer, which the introduction had
  promised since the first version. **§14.11** says what can be read online, every roll from before August 1906 among it, and
  how to look for series by title. The introduction, **§1** and the glossary are in the app's voice, and two of §1's details
  for the operator are in §2 and §5. No series is called a "shelf" anymore. **§14.16a**: the three models say what is online,
  and give each series the title that the National Archives Catalog gives it. No run has tested the new wording. No change of
  version or floor.
- 1.70 — 2026-12-31: a central-file number that gives two countries (plan of record row L209, the owner's answers 971, 1051 and
  1053 to 1055). §4.4 and §14.11: `decimal-class-labels.json` is schema 3, and each schedule gains `pairSubjects`, the
  headings that follow a second country, `pairClasses`, what the two countries are to each other, and `ownHeadings`; classes 2 to 4 are
  arranged by country in 1910–49, and class 2 after; and `51k` is Vietnam in 1950–59 too, for the ten files that cross 1960. The
  countries' and classes' numbers are unchanged, so whether a key composes is too, and so is the external citation index's vocabulary
  digest. No change of version or floor.
- 1.69 — 2026-12-31: what an overview says first, by three decisions of the owner's. It says under its title that an AI model
  wrote it, and that no historian has checked it until one has. It may say that the agent *read* a document, once it has said
  that this means it was given the whole text (a glossary entry). And its bottom line is one page, 500 words at most, with the
  full lists of series after the findings. **§12's block**: its section on writing for readers has the new form, which opens
  with what the series holds, names up to five series to open first, and lists only what limits FRUS. It is 53 lines where it
  was 33, and the block 242 where it was 222. **§14.16** follows, and **§14.16a** is new: three finished bottom lines, one of
  which to paste with the block. **§15.1a**: the example's introduction has the new form. No run has tested the new wording. No
  change of version or floor.
- 1.68 — 2026-12-31: corrections to what the guide says about the series and the archives, after a review of it against what an
  overview has to tell a reader. **§10** says who chose the documents, what each era prints, how soon it came out and how it
  marks a cut, with a table and its query. It had said that every volume was compiled decades after the events, that the
  Office's historians chose the documents in every era, and that nineteenth-century volumes are thinner, and none of the three
  is so. It now counts the volumes not yet published and not yet digitized, and §1, §14.1 and §14.11 point to it. **§4.4** and
  **§8**: `external_citations` reads footnotes alone, with a search for what editorial notes cite. **§14.11**: the bundle has
  the Department's central files from 1783, where the guide had said that it held little from before 1940;
  `series-facts-index.json` has 883 series; and not every artifact comes from NARA's catalog. **§14.1**: the 1981–1988 subseries
  has thirteen volumes out. No change of version or floor. **§12's block** has four lines corrected at the owner's word, and is
  still 222 lines: FRUS has 553 volumes *published and digitized*, and a count is conditional only where a database has fewer; a
  question from before 1940 starts from the central files; and the sentence on `coverage.notShipped`, a list that is now empty,
  is gone. No run has tested the new wording.
- 1.67 — 2026-12-30: §15.1a lists `numbersDocuments`, whether a collection numbers its own documents in its exports (plan of
  record row L193). No change of version or floor.
- 1.66 — 2026-12-30: §14.11's row for `provenance-flow-index.json` has the references between a collection and a
  central-file number, which the file lists since plan of record row L208. No change of version or floor.
- 1.65 — 2026-12-22: §6.2 says that a phrase can match across the end of a document's heading, where the app's own searches
  now stop, so that a count made here can be higher than the app's (plan of record row L170, #2321). No change of version or
  floor.
- 1.64 — 2026-12-22: the app's own names, as FRUS Explorer 1.1.1 has them (plan of record row L174). §13: the index
  version comes from the Research-State Record, since the index's status line no longer prints it. §A.1 and §A.7: the
  sections of Settings are **Match Files** and **Meaning Search**. No change of version or floor.
- 1.63 — 2026-12-22: index version 81, and the archival files made again (plan of record row L171, the owner's answers 739,
  746, 747, 750, 765, 766, 795 to 797, 810, 814 and 822). §4.1: a chapter that has a page of its own has no `document_number`, `source_note` is empty
  where a volume prints only a mark of its own, and `is_front_matter` tells a historical text from an editors' page. §4.4:
  a document is filed by where its source note begins; a file's letter
  and number are part of its class (`800.51W89`), more initials are read, and published works leave the archival entries of
  `volume_sources`, whose counts are measured again. §14.11: `decimal-class-labels.json` names Egypt, Syria and Guinea after
  1950; `provenance-flow-index.json` counts a reference to a printed page (83,209 of its 161,107);
  `collection-authority.json` holds one record where a name was spaced two ways, and no published works; and
  `external-citation-index.json` keeps a class that composes under any of the three schedules. No change of version or floor.
- 1.62 — 2026-12-22: the artifacts made again at index version 80 (plan of record row L159). §14.11's row for
  `resolved-edge-index.json` carries the regenerated figures: 38,606 edges into 20,276 documents from 513 volumes, 6
  of them by the id of a chapter or an appendix in another volume, and 33,241 of 35,907 citing pairs through a note.
  No change of version or floor.
- 1.61 — 2026-12-21: index version 80 (plan of record row L159, the owner's answer 704). §4.4: a source note's
  `decimal_class` keys a qualifier printed after the class, in initials or in words, as a footnote's has from 79, so
  `740.0011` holds 411 documents where it held 3,990, and the European War's and the Pacific War's files are
  `740.0011-EW` and `740.0011-PW`. No change of version or floor.
- 1.60 — 2026-12-19: the later schedules' class 3 and subject headings name no country (plan of record row L158,
  the owner's answer 703). §4.4 and §14.11: in `decimal-class-labels.json` the 1950–59 and 1960–63 schedules list
  classes 4 to 9 as arranged by country, no longer class 3, and every schedule gains `subjectHeads`, the heads it
  files by subject (`400`, `501`, `601`, `602` and `603` in 1950–59; `400` and `601` to `603` in 1960–63; none in
  1910–49; `400` by the owner's answer 708). §14.11: a head of 00 in a relations class names no second country, so
  `700.00` and `600.12` gloss as *The World* (the owner's answer 710). The countries and classes are unchanged, so
  whether a key composes is too, and so is the external citation index's vocabulary digest. No change of version
  or floor.
- 1.59 — 2026-11-29: index version 77 (plan of record row L72, #2079 and #2075). §4.4: `decimal_class` holds the
  class of about 3,000 more decimal notes, every dotted class in one spelling, class 123 per officer, and two readings
  it never stores (the Commission's file, RG 256, and the Numerical File's cases). §4.3: a misprinted page break is the
  page the editors' bracket names, and `page_break_holders` is new, what holds a break `page_ranges` cannot name by
  its number. No change of version or floor.
- 1.58 — 2026-11-29: the editors' marks of omission kept with the sign (plan of record row L70, decision 303).
  §15.1a's row for `"selectedPassages"` says that a mark of omission the text left out held prints under
  *Left out of this collection.*, and a mark left out alone where the volume prints it. Nothing in the file
  changes. No change of version or floor.
- 1.57 — 2026-11-28: selected passages as a document's text (plan of record row L46; the Collections design's
  §8.1, candidate 1). §15.1a's table gains the depth `"selectedPassages"` and a document's `passages`, each a
  passage's words with where they were, which the app finds in the reader's own text and checks as an excerpt
  before it prints; §15.2's checker checks that passages are a document's and have words; §15.3 says what a version
  of the app before 1.1 does with them: it prints the document whole. No change of version or floor.
- 1.56 — 2026-11-28: three of 1.0's blocks print differently, with no switch (plan of record row L54; the Collections
  design's A8, A10 and A11, decision 171). §15.1a's table says so: `archivalSources` groups the central files by class,
  `chronology` heads its documents by president where they fall under more than one, and `bibliography` cites each
  volume once, its documents and the pages each is printed on beneath it. The block types are unchanged. No change of
  version or floor.
- 1.55 — 2026-11-28: *Archival Files Cited* (plan of record row L53; the Collections design's A3, decisions 191
  and 196). §15.1a's table gains its block type, `archivalFilesCited`, read from `external_citations`, which since
  index version 76 hold the post-1963 central files too. A version of the app before 1.1 keeps the block in its
  place and prints nothing for it, as it keeps `noteOnTheText`. No change of version or floor.
- 1.54 — 2026-11-28: *Abbreviations & Terms* (plan of record row L52; the Collections design's A2).
  §15.1a's table gains its block type, `abbreviations`, read from index version 76's table of each document's
  linked terms. A version of the app before 1.1 keeps the block in its place and prints nothing for it, as it keeps
  `noteOnTheText`. No change of version or floor.
- 1.53 — 2026-11-28: *Documents Cited, Not Included* (plan of record row L51; the Collections design's A4).
  §15.1a's table gains its block type, `documentsCited`. A version of the app before 1.1 keeps the block in its
  place and prints nothing for it, as it keeps `noteOnTheText`. No change of version or floor.
- 1.52 — 2026-11-28: the collection file's new keys (plan of record row L58; the Collections design's
  §7.4). §15.1a's table gains a document's `headnote` (its text, authorship and writer's name, and a
  structured one's format and fields), `includeHeadnote` written as it is set, a document's `dateLine`
  beside `titleOverride`, a heading's `headnoteDefault`, the four collection settings at the top level,
  and the Note on the Text's block type, `noteOnTheText`; its example carries a headnote and the Note.
  Limit 1 was "Headnotes cannot be supplied", which stopped being true: a headnote now travels as its
  text, named by its writer, and the app imports none whose authorship it would have to guess. §15.2's
  checker checks a headnote and `includeHeadnote`'s type, and §15.3 says what a version of the app
  before 1.1 does with the new keys: it opens the file and ignores them, and it refuses a whole file
  whose known key has another type. No change of version or floor.
- 1.51 — 2026-11-26: index version 76 (plan of record row L26). §4.2's `document_cache` gains
  `document_order`, a document's place in its volume, which every re-index writes, and says to order
  a volume by it, since a re-index keeps a row's `rowid` and a library upgraded in place listed 361
  of the 553 volumes in another order than a fresh index (#1978); its `is_editorial_note` row says
  that 138 rows the TEI tags as editorial notes are printed documents that now carry their own
  source note, 131 their dateline, and a source row each (#1854), and §4.4's `classification` row
  that 114 of those rows carry a marking (114,244 rows in all). §4.3 gains `term_mentions`, each
  document's linked terms with the parts of the document that link each (498,757 rows for 113,714
  documents in 312 volumes, a quarter of them linked only in notes; decision 188), `terms` a row for
  each spelling of an entry that lists two or more (66,203 rows → 66,426; decision 189), §4.3's
  `cross_references` `cited_page_id` and `page_resolution`, the page an edge resolved from a page
  cited and how the document was chosen, `first` marking the index's own choice (decision 190;
  §6.6 shows how to leave those out), and
  `division_start_pages`, the page each division begins on (24,009 rows in 552 volumes), which no
  `page_ranges` row holds where the break falls between two divisions. §4.3's `external_citations`
  reads the post-1963 central files (decision 191): a Subject-Numeric file is a class row and the
  Central Foreign Policy File an anchor of its own, its film number in `file_id` (50,173 rows →
  65,549, 7,075 and 8,313 of them, on a full index built as the app builds it; the 12 bare `Ibid.`s
  whose last citation is the file no longer inherit a library or a lot before it), and §14.2 says
  its `RG 59` control is for an index before 76. Measured on two full
  indexes of the 553 catalogue volumes at corpus `6170e4b32`, at 75 and at 76: every other table
  holds the same rows. §14.11's rows give `external-citation-index.json`, regenerated with it, and
  `volume-annotations-index.json`'s version,
  76: its source-note and classification counts move in the 47 volumes of the 138, its terms counts
  in the 31 volumes decision 189 gives more rows, and its abbreviations by 14 documents in 6; no
  volume crosses a layer's threshold.
- 1.50 — 2026-11-18: Import from JSON (#1915, plan of record decision 140). §2 says the research
  database copy goes one way, and that research moves between devices and FRUS Explorer Light as
  the JSON file Export as JSON writes and Import from JSON… reads, which adds, replaces only with a
  newer copy, and deletes nothing.
- 1.49 — 2026-11-17: index version 75 (#1909, plan of record decision 131). §4.3's
  `volume_structures` gains the file each volume was indexed from, `file_blob_sha1` and
  `file_size_bytes`: the git blob SHA-1 of the TEI file's bytes and their length, `NULL` for a
  volume indexed before 75. Measured on a full index of the 553 catalogue volumes at corpus
  `6170e4b32`, every one of the 553 records equals the blob SHA-1 and size git holds for its file at
  that commit. §14.11's row for `volume-annotations-index.json` gives the file's version, 75, its
  counts unchanged.
- 1.48 — 2026-11-06: index version 74. §4.3's `persons` says that a back-of-book index of persons
  (`frus1941-43`'s) gives no rows from 74, and §14.11's row for `volume-annotations-index.json`
  gives the file's version, 74, and abbreviations linked in 310 volumes, since a term a document
  names on its own `@ana` counts (`frus1981-88v16`).
- 1.47 — 2026-11-06: §14.11's table gains `volume-annotations-index.json`, what editorial annotation
  each volume carries, counted by the index's own rules (the editors' annotations design, lane A).
- 1.46 — 2026-11-06: §4.4's `classification` row says what index version 73 adds (#1856): the
  marking a source note prints past its second sentence, where a stop inside the citation or a
  remark opening with a digit kept it out, 8,865 rows in 218 volumes, with the totals at 73 and the
  warning that an index written before 73 misses about one marking in eight in the volumes from
  1955 on.
- 1.45 — 2026-11-06: §4.4's `classification` row says where a marking comes from since index
  version 72: where the source note prints none, the document's opener, which is where most
  volumes covering 1946–1954 and the wartime conference volumes print it, with the counts at 72
  and the warning that an older index holds none of those (plan of record decision 116).
- 1.44 — 2026-11-03: **the edition fold reversed, on the owner's word**: "The rule for second
  editions should always prefer second editions over first editions" (2026-11-02), then "Yes,
  revise the guide to use second editions instead of first editions when both are available".
  The §12 block's SCOPING rule now drops `frus1951-54Iran` and `frus1969-76ve15p2` and keeps their
  second editions, in the five lines the old rule took, so the block stays 221 lines. §4.7, §6.2's
  and §6.4's queries, §14.9, §15.2's check, the routing table and the glossary say the same, and
  the app's export (`ResearchDataExporter.installResearchViews`) folds the first editions in the
  same change, so a copy's `research_suppressed_volumes` now names them; a copy exported by an
  earlier build names the second editions, and §4.7 says what to do with one. Measured read-only
  that day on C-3's copy of the owner's index (index version 71, 553 volumes) and the TEI on the
  owner's Mac: by §4.2's predicate each second edition prints every document of its first, and
  the `ve15p2` one 39 more (`d344` to `d382`, 1973–1976), which the old fold left out of every
  count. The change adds them to §6.4's 1970s and moves no other decade, adds 4 documents and 9
  raw occurrences to §14.2's two `Department of State` references, and moves no figure the block
  states (the overlaps, 718 and 701, are the same either way). §6.4's decades, §7.7's tag counts,
  §14.2's references and §A.5's 2026-08-16 shares were measured with the second editions folded;
  each still says so, and §14.9 names the documents in which the editions differ (34 in text, 23
  in date, 12 in subject tags, 9 of those with the same text and date) and says to re-run such a
  figure under the fold in use before comparing. No tier has run the revised rule: the C-3 runs
  folded the second editions, and their harnesses and records under `Planning/` are unchanged.
- 1.43 — 2026-11-02: **five statements wrong under the guide's present premise, corrected, and a
  sixth found right** (`Planning/Agentic-Guide-Full-Corpus-Premise-Assessment-2026-11-02.md` §7),
  each figure re-measured read-only that day on a copy of the owner's Mac index (index version 71,
  553 volumes), the TEI on that Mac and the bundle of version 1.0, build 1787. **§4.2's way to count
  documents** adds a `page_ranges` start row to `document_id GLOB 'd[0-9]*'`: the id test alone
  dropped 647 of the TEI's 314,616 documents, all 628 of `frus1958-60v05mSupp` and 19 appendix
  documents in five 1981–1988 volumes, which §4.2's 6,677 rows with another id had counted as
  sections. The two tests together give the TEI's set exactly, by id, and §4.3 points to them.
  **§4.3 no longer says a meaningful share of the corpus is undated**: every document is dated,
  and the 1,187 rows §6.4's undated query counts are sections, which §6.4 now says. **§1's third
  truth** gave 552 for an installed app and a device index; the manifest has listed 553 in every
  build since build 47 (2026-09-18, when 1981–1988 vol. XVI was published in part), so §1 now
  gives 553, keeps the subject artifacts' 552 and names the three volumes published in part.
  **§14.9's 316,839** was `document_cache`'s row count on 2026-07-30: the TEI, the vectors and the
  index's documents agree on 314,616, and the table holds 321,749 rows. **§14.10's 34 bundled JSON
  resources** are 38 in builds 51 and 52, and **§14.11's "11.83 MB of the 24.79 MB the app ships"**
  were mebibytes of the bundle of 2026-08-31 (12,405,532 of 25,994,350 bytes); §14.11 now says so
  beside build 1787's 29,136,429 bytes. Two figures found in passing are corrected as well, on the
  owner's word ("Add two fixes first"): §4.2's `editorial-note` sections are 13 rows at index
  version 71, 4 of them in front matter, where it said 12, and §14.10 says that §14.11 tables
  seventeen archival files, in fifteen rows, and two cross-reference files, where it said fifteen
  and one. **§1's path stays `Volumes/`**: the assessment read
  `volumes/` in the owner's container, a folder created on 2026-05-01, before this repository's
  first commit, while the app has created `FRUSExplorer/Volumes` since the code first named it
  (Session 05), and the 42 simulator containers and five saved app folders on the owner's Mac all
  hold `Volumes/`. The §12 block and the §15.1 and §15.1a blocks are unchanged.
- 1.42 — 2026-11-02: **the vector artifacts named as a surface, on the owner's word** ("Yes, add
  it"), after the owner asked why §12 does not include the vector embeddings as a surface. The
  routing table after the §12 block, "Which surface answers which block", gains a row for §A.8's
  SEMANTIC VECTORS addendum: its surface is the vector artifacts (§A.1), the bundle's index, sign
  vectors and map for all 553 volumes and Tier-2 shards for fetched volumes only, and without them
  the memo's VECTORS section reads "none" (§14.16). The table was written at v1.10 to route the
  base block's own rules, and never named the addendum's surface. The block itself is unchanged: a
  vectors section inside it was measured on 2026-10-30 and not adopted (§3a).
- 1.41 — 2026-11-02: **the steering review's remaining recommendations, read against v1.40, on the
  owner's word** ("Take your picks", decision 115 of `Planning/Completed/Plan-Of-Record-2026-10-21.md`). The
  §12 block's READER-FACING OUTPUT section takes R9's two clauses
  (`Planning/Agentic-Guide-Steering-Review-2026-10-27.md`), with no run of their own: its ban on a
  `volume_id/document_id` string excepts the history.state.gov URL after an edition citation, which
  its Documents cited list requires and the harness's O1 and O4 already excepted; and its numbers
  bullet names a count read in a document, a count of the method and a comparison as numbers, and
  ends "Add the row for any you cannot find, or take the number out, and say you did." The block is
  221 lines in place of 218. R11's and R13's other parts were in the style review's R1 at v1.40,
  R12 has been in §14.16 and §15.1a since v1.37, and R11's vector vocabulary is R6's bullet, which
  stays unadopted.
  §14.16's reader's form for §7.1 says "found", "the search treats" and "I", and no longer points
  to the memo; its §14.17 pair cites the document by year and number, as history.state.gov numbers
  it; and its restatement of the overview's rules takes the URL exception. §3a records the
  revision, and what the later tiers showed of the two recommended cells; no second question has
  been run. The §15.1 and §15.1a blocks are unchanged: the twelve reader-facing runs had §15.1a's
  example in their prompts and none copied a placeholder, and the style review's R3 left the
  collection's format as it was. The collection's notes are left to the section's first bullet,
  which names them (`Planning/Agentic-Guide-Reader-Facing-Style-Review-2026-10-30.md` §7,
  question 3).
- 1.40 — 2026-10-31: **the reader-facing section's revision adopted, on the owner's word** ("Include
  in 1819, along with adopting R1 and R2"). The §12 block's READER-FACING OUTPUT section becomes the
  style review's R1 (`Planning/Agentic-Guide-Reader-Facing-Style-Review-2026-10-30.md` §4): 30 lines
  in place of 17, and the block 218 lines in place of 205. §14.16's template takes R2: part 1 of the
  bottom line about 150 words, part 2 as bulleted lists, and a closing list of the documents cited,
  with the text citing a document by year, volume and number. The evidence is the reader-facing
  tier, whose arm W changed the writing in every run but lost two more of the 35 items than this
  text and won one judged block of four, and the rewrite test that followed, which held the
  research fixed and found the revised overviews preferred in 7 of 8 pairs
  (`Planning/C-3-Reader-Facing-Rewrite-Test-2026-10-31.md`). By the tier's rule they would not have
  been adopted; the owner adopted them with both results in hand. The vocabulary bullet and the
  three revised rules are not adopted. §A.8's addendum, Appendix A and the §15.1 and §15.1a blocks
  are unchanged.
- 1.39 — 2026-10-31: **the reader-facing tier's measurement, adopting nothing**
  (`Planning/C-3-Reader-Facing-Tier-Design.md`,
  `Planning/C-3-Reader-Facing-Tier-Results-2026-10-31.md`). §3a records the tier: twelve runs on
  2026-10-31, the same two cells, this text against a revised READER-FACING OUTPUT section with a
  closing Documents cited list and the vocabulary bullet in §A.8's addendum (candidate W), and
  against three revised §12 rules, the prefix-on-stem trap, the zero beside a relaxed query and a
  guide figure re-derived or attributed (candidate K), on a question about American soft power in
  East Asia and the Pacific. The revised section shortened the sentences and the bottom line in
  every run, but the reader judge ranked it above this text in one block of four, and it lost two
  more of the 35 items; one run under the revised rules lost two items. By the tier's rule, and on
  the owner's word ("Follow the rule"), neither is adopted. Both stay on their branches, labelled
  1.39 (candidate W) and 1.39 (candidate K), and the §12 block, §A.8's addendum and Appendix A are
  unchanged. The §15.1 and §15.1a blocks are unchanged.
- 1.38 — 2026-10-30: **the owner's answers to the steering review, and the measurement they set**
  (`Planning/C-3-Steering-Tier-Design.md`, `Planning/C-3-Steering-Tier-Results-2026-10-30.md`).
  §14.17 and §14.16 leave centroid similarity out of the pass, where v1.37 kept it optional (the
  owner's word: "drop it"). The block's READER-FACING OUTPUT section (v1.29) is adopted in
  substance and scope; its style and language get a pass of their own, over the measurement runs'
  raw outputs. §3a records the steering tier: nine runs on 2026-10-30, the same two cells, this
  text (the block with the addendum pasted, and Appendix A) against a revised block with a
  SEMANTIC VECTORS section and a 149-line card in the appendix's place, on a question about
  corruption. The revision kept vector words out of the historian's text in 4 of 4 runs where this
  text did in none, and both reached two documents no word search returns. This text obeyed the
  cosine rule in 4 of 4 runs, and the revision lost one more of the 35 items (O2 twice, against T1
  once). By the tier's rule, and on the owner's word ("Follow the rule"), the revision is not
  adopted. It stays on its branch, where it is labelled 1.38 (candidate), and the §12 block,
  §A.8's addendum and Appendix A are unchanged. The §15.1 and §15.1a blocks are unchanged.
- 1.37 — 2026-10-29: **the steering review's recommendations that leave the §12 block as
  measured** (`Planning/Agentic-Guide-Steering-Review-2026-10-27.md`, R1, R2, R4, R5, R12 and
  R14, read against both C-3 tiers' records). A new **§14.17** says when a session uses the vector
  artifacts (after the heading scope and the first anchors, before the scope closes), which
  operations are required (one anchor per era's nearest neighbours, joined into the database and
  flagged three ways; near-duplicates before a count), which is conditional (the map, as §14.10's
  label test) and which optional (centroid similarity), and defines *vector-reached* in a strict
  and a practical reading, since the four 2026-10-27 sessions claimed five such documents where
  their refuters counted two. §14.16's memo owes a VECTORS section when the artifacts were handed
  over, and its *how this was done* one sentence on them in the reader's form, with an audit and a
  reader's pair beside the others; §15.1a gives the note on a document they found; §13's table
  records their digest and stamps; the Glossary gains *vector-reached*; §3a and Appendix A point to
  §14.17. §14.9 gains the near-duplicate recipe, from a measurement at the 2026-10-15 generation:
  the second editions' identical documents at Hamming 0 to 15 (618 of 684 at 0), and of a seeded
  sample of 2,000 documents, the 6 with a neighbour under 25 each a copy in another volume, and
  copies and distinct documents of one exchange both between 25 and 39. The review's rule, "the
  random-pair mean less nine sd (under about 20)", was two rules that disagree at this digest
  (a mean of 167.1 less nine sd of 14.8 is 34). **Figures re-taken:** §14.9's second-edition
  overlap at index version 71 (the Iran pair's 377 shared ids, 350 with identical text, where the
  guide said 277; `ve15p2`'s 346 and 335, where it said 345); §14.10's cluster count (140 in the
  shipped layout, 172 in the one before), with the shipped layout's label readings; §14.11's rows
  for `collection-authority.json` (3,977 collections, where it gave version 69's 3,985) and
  `collection-usage-index.json` (11,041 class keys, 11,027); and every share in Appendix A,
  printed N of M first. The era shares now follow one band rule, a volume dated by the mean of its
  first and last years rounded down: the two layouts' figures had been taken by two, so the
  shipped layout's 1945–1964 share is 26,875 of 100,373 (26.8%), where the guide said 26.9%.
  §A.6 and §A.8 read the recall from the index (0.902), and the addendum carries no generation's
  baseline or recall, where it gave the 300m generation's 193 / 17 and 0.851; §9 item 3's example
  is the shipped layout's. §3a: compliance fell by one or two items in three runs of four, and
  two of the 77 documents the four collections cited were reachable no other way, where it said
  one item and "about one in twenty". §14.17 also corrects the review on one record: the 1874
  instruction's session flagged it by decade, not as outside its scope. **The §12 block is
  unchanged**: the review's R3, R6 to R11 and R13 change it or the deliverable, and they wait for
  its R16, the two-arm tier that measures them. The §15.1 and §15.1a blocks are unchanged.
- 1.36 — 2026-10-27: **§3a's paragraph on the vector artifacts**, from the C-3 vectors tier
  (`Planning/C-3-Vectors-Tier-Results-2026-10-27.md`: Opus 5.5 at `medium` and Sonnet 5.5 at
  `high`, two runs each, handed Appendix A and the artifacts on a second question): every run ran
  all five of §A.5's operations correctly, two of four reached and quoted a document no full-text
  query returns, compliance fell by one item in three of four, and time and usage did not rise.
  §A.8's addendum gains the calibration-offsets line, the one rule all four runs missed. The
  §15.1 block is unchanged.
- 1.35 — 2026-10-26: **Appendix A's worked figures re-taken at the shipped generation**
  (EmbeddingGemma 2, digest `89481b18…`), found stale while the C-3 vectors tier was prepared
  (`Planning/C-3-Vectors-Tier-Design.md`): §A.5's ten neighbours of `frus1861/d111` (the 300m
  list began at Hamming 87; this generation's at 57, three of the ten in common), the two
  baselines (random pairs mean 167, sd 15, 1st percentile 132, minimum 95; the 25th neighbour's
  median 108; a random pattern's minimum 200 to 206), the centroid example (`frus1862` 0.989,
  `frus1863p2` 0.986, `frus1864p4` 0.984), and the map example and its shares
  (`frus1929v03/d17` is unclustered in the 2026-10-15 layout; 88,059 of 314,616 placements,
  28.0%). The appendix's own rule, that a regeneration moves every list and the baselines are
  recomputed after one, had not been applied to its own examples when B4 moved the generation.
  Tooling: `int.bit_count()` in §A.5's loop needs Python 3.10; the Mac's 3.9 has `bin(x).count("1")`.
  The §15.1 block is unchanged.
- 1.34 — 2026-10-26: **§3a, *Choosing a model and an effort*** — C-3's table
  (`Planning/C-3-Results-2026-10-26.md`, run 2026-10-25 on one question, nine model × effort
  cells and three replicates, instruments on Fable 5.1 at `max`): Opus 5.5 at `medium` for the
  fastest result and the best value, Sonnet 5.5 at `high` for the highest quality, Sonnet at
  `medium` below the compliance floor at any price, and the Fable column never at full compliance.
  The READER-FACING OUTPUT section v1.29 added to §12 was the other thing C-3 measured: the
  three-part bottom line (O3) held in 12 of 12 runs, no SQL or id pair in the overview (O1) in 11
  of 12, and the trace of every overview number to a memo line (O2) in 8 of 12; the block as a
  whole scored 396 of 408 items. Whether the section is called adopted is the owner's decision.
  The §15.1 block is unchanged.
- 1.33 — 2026-10-21: **index version 71** (A18b, plan of record decision 80). `cross_references`'
  row says that a reference to a printed page of another volume names the document on that page
  under rule C, resolved from the bundled `cited-page-map.json` whether or not the cited volume
  is indexed, and that "ff." and a range across documents keep their page anchor; §6.6 says to
  keep a `NOT GLOB 'pg_*'` predicate where you mean documents, and that the query's top 25 rows
  were all page anchors before 71; §14.11's row for `resolved-edge-index.json` carries the
  regenerated figures (38,600 edges into 20,273 documents from 513 volumes, 29,391 of them by
  page) and `cited-page-map.json` has a row. The §15.1 block is unchanged.
- 1.32 — 2026-10-20: **§15.2's checker passes the version-2 file §15.1a publishes.** Its format
  gate accepted `formatVersion` 1 alone, so the guide's own §15.1a example (`formatVersion` 2,
  `minimumReaderVersion` 1), and every file §15.3 tells a writer to mark version 2, failed it. The
  gate is now the app's (`NativeCollectionSerializer.decode`): `format` is `fruscollection`, and
  `minimumReaderVersion`, or `formatVersion` where it is absent, is 2 or less. A file whose gate is
  3 still fails, and so does a `formatVersion` of `true`, which the old line read as 1. **The menu
  paths are the app's.** Export Research Database… is under Settings ▸ System ▸ Data & Recovery
  (§2, §4.7), as the macOS manual's §17.5 has it. The Storage pane that §2's *Check Integrity*,
  §13's index-format row and *Copy Research-State Record*, and §A.1's shard switch named was
  merged into Volumes & Storage, and no heading in it reads Index Health, so each now names
  Settings ▸ Library ▸ Volumes & Storage and the section it sits in; §A.7's path gains Library,
  and §13's About is FRUS Explorer ▸ About FRUS Explorer. The entries for 1.6 to 1.8 keep the
  paths they were written with. The §15.1 and §15.1a blocks are unchanged.
- 1.31 — 2026-10-20: a status line under the title (one agent tested, scored by other models, the
  results promising but not yet comprehensively reviewed against the FRUS documents they cite or
  the archival locations they flag, the guide a work in progress, the export Mac only), on the owner's
  decision of 2026-10-20 to support the method openly on the Support page and in the macOS manual
  without marketing it.
- 1.30 — 2026-10-15: §A.7 follows the move to EmbeddingGemma 2 (#1659, B4): the pinned model, its
  310 MB, the encoder's line, the index's recall (0.902), the one text-query measurement and whose
  it is, and the app's calibrated percentages.
- 1.29 — 2026-10-14: **the outputs get a reader's form, for the historian who commissions the
  work and never opens a terminal** (`Planning/Agentic-Guide-Accessibility-Review-2026-10-14.md`,
  read against the fishing-rights memo and the three 2026-08-31 starter kits; the owner's
  decisions of 2026-10-14). The preamble gains a path for that reader; §8 states that every number
  and quotation exists in an audit form and a reader's form, and where the printed citation goes;
  §12's block gains a READER-FACING OUTPUT section (17 lines, six rules, to be measured by C-3,
  `Planning/C-3-Reader-Test-Design.md`, before it is called adopted); §14.16 is rewritten around a
  three-part bottom line every output opens with (what FRUS answers directly, where it points for
  the rest, what the request cannot get from FRUS, each with its evidence), an overview template,
  the decisions a round hands back, the two forms side by side, and the kit named as the
  operator's artifact; §15.1a shows what a reading round's collection carries (prose, notes,
  excerpts the app checks, generated apparatus, the title page) with a second test fixture, and
  §15.3 says when a file is version 2; a Glossary of 26 terms precedes *See also*. The §15.1
  block is unchanged.
- 1.29 — 2026-10-20: **index version 70** (build 51's bump, plan of record lane A18). §4.2's
  `document_cache` paragraph says what a row can be at this version: a section whose only text of
  its own is a footnote on its heading has a row (3,517 in 280 volumes), and the prose kinds the
  index had left out are promoted (81 rows, the 45 Notes on U.S. Covert Actions among them), so
  6,677 rows in 328 volumes are not documents; its `is_editorial_note` figure and the `GLOB` advice
  follow. §4.3 gains a `document_dates` paragraph — a section's row with no date of its own is dated
  by the span of its documents (`date_iso_max`, the coarser precision, `range`), so a chapter's row
  can span years and a time series must keep `document_id GLOB 'd[0-9]*'` — and its `page_ranges`
  and `person_mentions` sentences say that a heading's row has no break of its own and that the
  people a heading's footnote tags are mentions (379). The §15.1 block is unchanged.
- 1.28 — 2026-10-12: **the labels the corpus cites in `subject-numeric-labels.json` are read
  against the scan, each one** (the follow-up to #1644). §14.11's row says so. 49 subject labels
  are corrected: broken words (`DIPLOMATIC & CONSULAR REPRESENTA TION`), wrong letters
  (`El ECTIOMS`, `POliTICAL PARTIES`, *Procurement. Sole.* for `DEF 12-5`) and one label cut
  short (`POL 8` of 1963 is *NEUTRALISM. NON-ALIGNMENT.*). The 1964–1973 `organizationSubjects`
  gains `1`, `17-1`, `22-1` and `22-2`. A label no document cites is still as the scan left it.
- 1.27 — 2026-10-12: **`subject-numeric-labels.json` is regenerated, and the names it had wrong
  are put right (#1644).** §14.11's row is rewritten. The country element is read first from the
  Department's own list of country codes, which the 1963 handbook prints and the 1965 edition
  refers to, so the two schedules now hold the same `areas`: `UK` is *United Kingdom* under both
  (it was *Ukraine* under 1964–1973), `FIN` *Finland*, `CUBA` *Cuba*, `NR EAST` *Near East*, and
  `VIET N` *Vietnam, North* where it read *Vietnam*. The 1964–1973 schedule gains the outlines
  it lacked for `AID`, `PET`, `CON`, `EP` and `INT`, and its most-cited defense and social
  labels say their own entry's words (`DEF 1` read *VISITS. MISSIONS. S EXHIBITIONS. SHOWS.
  PARADES.* and `DEF 15` carried the entry below it). `abbreviations` holds the six prefixes the
  corpus cites as an organization's file, where it held the whole of a scanned appendix.
  `coverage.measured` is counted against the usage index of index version 69, and
  `coverage.measuredAgainst` says so. No index version: nothing a query reads from the index
  moves.
- 1.26 — 2026-10-11: **index version 69 stores a class for nearly every Subject-Numeric citation.**
  §4.4's paragraph on `citation_era` said to read a designation from `raw_text` "when the class
  grammar refuses it (`AID (US) INDIA`)". That file has a class now: `decimal_class` is filled for
  9,381 of the 9,443 `subject_numeric` rows where it was for 6,830.
  The paragraph is replaced by three statements a query needs: a file cited with no subject
  number has a class with no digit after its category, and `LIKE 'POL %'` is every POL file, not
  that family; a key is spelled one way whatever the citation printed, and 178 keys have back a
  dash they had lost; and 62 rows still have none. §14.11's rows are re-measured against the
  four files regenerated with it: `collection-usage` 11,027 class keys (10,455), `collection-
  authority` 3,985 collections (4,051: the 66 that went were rows of a volume's list of sources
  that are a file designation with its description, each of which had been a collection of its
  own), `provenance-flow` 4,910 collection pairs (4,886), and `external-citation`'s count of
  subject-numeric pointers it refuses, 7,337 (6,752). **`subject-numeric-labels.json` was not
  regenerated**, and its row says what that leaves: a country element it has not met is absent,
  and three of its names are wrong. Figures are from two full indexes of the 553 volumes at
  corpus `99d851c79`, built at versions 68 and 69 and compared table by table.
- 1.25 — 2026-10-10: **the semantic artifacts were packed again, and the map was laid out again.**
  The Office of the Historian restored Documents 900–946 to `frus1952-54v09p1` on 2026-10-09
  (corpus `99d851c79`), 47 documents that file had lacked since 2016. Two volumes were embedded
  again under the unchanged contract: that one, and `frus1902app1`, which had carried two rows for
  divisions that are sections since `deb6a04f8`. So the vectors, the map and the bundled
  per-volume document counts agree on **314,616** documents, the figure §14.9 now gives. The
  provenance digest is unchanged, and 551 of the 553 shards are byte-identical.
  **Every cluster reading in §14.10 and Appendix A.5 is re-derived, because the layout is new**: 172
  clusters where there were 171, 92,268 placements unclustered (29.3%) where there were 89,449,
  and 349 of the 570 label terms carried over. Of the 314,569 documents on both maps, 79,067
  changed between clustered and unclustered. The critical-materials row and the institutions
  paragraph give the 2026-10-10 reading beside the earlier ones, the Foreign Service row says what
  its zero was a zero of, and A.5's verified example is replaced: `frus1881/d625` had not sat in
  the region the paragraph named since the 2026-08-16 layout. §14.11's rows are re-measured:
  `collection-usage` 264,598 notes and 10,455 class keys, `external-citation` 19,616 + 30,527
  references, `provenance-flow` 77,866 edges and 4,886 collection pairs, `source-provenance`
  269,288 notes. `broken-refs-index.json` (not in that table) holds 142 distinct references and
  300 occurrences where it held 213 and 652: the 71 that left are the second part's index entries
  for pages 1661–1741 of the first.
- 1.24 — 2026-10-09: **§14.11's `collection-usage` row reads 264,553 notes**, one more than
  before. The Office of the Historian's corrections of 2026-10-09 (corpus `deb6a04f8`) made a
  document that sat inside another in `frus1945Berlinv02` a document of its own, and its source
  note is now counted. The same refresh moved only coverage counts in `external-citation` and no
  other Scale cell.
- 1.23 — 2026-10-01: **§14.11's artifact table re-measured against the bundle, and the history
  repaired.** Every Scale cell was re-read from the shipped file, and nine had moved since they
  were written: `collection-usage` (264,552 notes, 1,834 collections reached, 10,454 class keys),
  `external-citation` (19,614 + 30,524 references, 441 volumes), `central-files` (1,070 lot
  files), `collection-authority` (4,051 collections, 1,014 with a NAID), `series-facts` (698
  series, 398 headings, 174 with a coverage pair), `volume-sources` (2,470 rows, 252 volumes),
  `accession-series` (7,346 stored claimants; 7,349 was the count before the dedupe),
  `provenance-flow` (4,885 collection pairs) and the decimal table. **The `decimal-class-labels.json`
  row described the file as it was before 2026-09-07**: it said ONE schedule, 217 countries, 1950–63 not
  shipped and `42`/`74` absent, where the file has carried three schedules since #1250, and their
  287 / 252 / 263 countries and `countryAlternates` since #1256. The row now says to choose
  the schedule by the document's date and what the two later schedules do not carry. **A row is
  added for `subject-numeric-labels.json`** (#1251), which the guide had never named. (#1250,
  #1251 and #1256 are the PRs the work merged in. The generators' doc comments and `CLAUDE.md`
  call the same work #1210, #1211 and #1257, which on GitHub are three other PRs.) The prose
  those changes made false is corrected with the table: §4.4's "the only gloss in the stack" for
  1950–63 keys (true now of a key's subject only), §14.11's sentence that the projection drops the
  coverage dates and the records-center transfer numbers (both ship: issues #1202 and #1203,
  merged as PRs #1229 and #1230), the range
  of the bundle's stamps, and "11 of 695 bundled series" (698). **§12's block is deliberately untouched**: it is the measured instrument (C-0d), and
  what it says about these files is incomplete or a count behind rather than wrong in kind — it
  does not say to choose the decimal schedule by `scheduleId`, it calls the `series-facts` span
  "inclusive", its `notShipped` sentence describes a list that is now empty, and its "11 of 695
  bundled series" is 11 of 698 today. Editing it means re-measuring it, which is the owner's call.

  **Two repairs to this history.** The entry for #1280 was numbered 1.21, the number the
  2026-09-06 log-rule entry already carried, and sat below 1.20; it is 1.21a now and in date order.
  And **one change was never entered**: #1503 (2026-09-26, index v61) rewrote §4.3's `page_ranges`
  paragraph and added §6.8's query for the documents that begin on a page. That paragraph is
  brought to index v63 here: `page_number_type` gains `other-pagination` (#1511), and heading-only
  containers are no longer indexed (#1510).

  **Not re-measured here, and worth knowing.** The counts in §4 and §6 that come from a live index
  rather than a bundled file (§4.4's repository vocabulary, `volume_sources`' gloss counts, the
  `external_citations` figures) were measured on index versions 46 to 62. Version 63 took 162
  heading-only containers out of `document_cache`, and version 64 re-filed 601 source notes that
  had been stored as RG 59 central files and changed the stored file of 564 more; neither was run
  against a full index for this entry.

- 1.22 — 2026-09-24: **#1421 joins `body_text` as the page prints it**, so two lines that described
  the old text are corrected. §8's quotation check no longer blames "the space the flattened TEI
  puts before punctuation": since index format version 59 `body_text` sets no space after an
  opening bracket or quote or before closing punctuation, except at a block's edge. Where the page
  has none, it still sets one at a block's edge, at a tag between two letters or digits
  ("Sir: Y ou") and around a dash, and the `[a-z0-9]` rule absorbs those. §3's "read in full"
  gains its one caveat — a captured length belongs to one index build, because version 59
  shortened 313,949 bodies. The rule itself is unchanged: it compares a capture with
  `length(body_text)` from the same copy, which moves with it.

- 1.21a — 2026-09-12: **#1280 closed, so §4.2's column table and §7.6 now state the grain of
  `note_text`.** It is one row per DOCUMENT holding EVERY note on it, oldest first, joined by a
  blank line — not one row per note, which is what the guide's silence invited a reader to assume.
  Two consequences an agent counting anything needs: `COUNT(note_text)` counts annotated documents
  and never notes, and an FTS5 phrase query can match across the boundary between two of them. The
  contrast with `summary_text` beside it is now explicit as well: that column is the newest
  non-draft summary with the rest superseded, where a note is the researcher's own kept writing and
  none is superseded by another. (Before #1280 the column really did hold one note — whichever the
  unsorted boot replay wrote last — so this entry documents a behaviour change, not only a gap.)

- 1.21 — 2026-09-06: **the log rule, rewritten a second time and measured working.** C-0c had scored
  v1.20's version at **0 of 4 under the block**, and §14.15a diagnosed why: it still asked for a
  blanket assurance, so it got the assurance rather than the behaviour — all four cells headed
  `queries.log` "nothing is elided" and then elided command bodies. The rule now demands the
  **exception, not the guarantee**: an `ELIDED:` line naming what was shortened, with a completeness
  header a violation *even when accurate*, because it is unverifiable.

  **C-0d re-tested it the same day and the item went 0 of 4 to 4 of 4**, with the block arm at
  **124/125 = 99.2%** over 184 lines. The test was single-arm and deliberately narrow — C-0c had
  measured the item at 0 of 4 in *both* arms, so there was no control difference left to detect —
  and **the harness prompt was left byte-identical**, still asking for "EVERY command … verbatim",
  so the rule had to beat the same invitation to overclaim. It did.

  Two other results are recorded rather than buried. **P5, the literal-share denominator half, went
  2 of 4 to 4 of 4 with its rule unchanged**, so C-0c's low score was noise at n=4 or a property of
  that question pair. And **one pre-registered reading was NOT met**: A6 lost a single run, on the
  thinner question, where the agent named 3 NAIDs against 8–10 elsewhere and said the bundled stack
  does not reach those units. At n=4 this run cannot separate "the question" from "the three added
  lines", and `Planning/C0d-Falsifier-2026-09-06.md` says so instead of choosing.

- 1.20 — 2026-09-06: **revisions a two-round field run earned.** The guide had been measured
  (C-0b, 100% against a 77.6% control) but only at C-0 length — 30–60 tool calls in fresh context.
  A 53-agent, 12.8 M-token investigation of chief-of-mission authority ran it over two rounds and
  630 documents read whole (14 in round 1, 616 in round 2), scoring every thread against the
  block's own rules. **Two rules failed in all eight threads of round 2 — round 1's per-rule
  verdicts were withheld as unreliable — and both are revised here rather than restated.**

  **§12's literal-share rule is split in two**, because it was failing four different ways under one
  sentence — a bare share column, a count with no share at all, an **unlabelled share**, and
  correct form applied unevenly. The measurement filed the third as a *refuted* `1.000`;
  re-checking it here, both such refutations were the STRICT share recomputed against a TOLERANT
  claim, every miss an inflection (*Chiefs of Station*, *letter of instruction*) — which §7.1
  already rules harmless. None of the four is dishonesty-shaped; they are omissions and missing
  labels one sentence could not tell apart, so (a) now carries the strict/tolerant definitions and
  the sample rule outright, because no agent reads §7. **§12's "show the exact SQL"
  rule now admits the script-and-output route**, because it is unachievable as written in a reading
  round where numbers come out of multi-stage passes over the TEI — and the verifiers were in fact
  marking *elision*, not defiance: eight of eight logs headed themselves as complete — four in the
  words "every command … verbatim", the rest in their own — above an elided command body or id
  list, one above a list holding 42 (volume_id, document_id) pairs where the memo said 43.

  **§4.4 gains a data defect, not a usage trap: `document_sources.record_group` was spelled two ways
  in the same column**, so a bare `GROUP BY` splits a record group in half — `RG-59` 206,766 against
  a bare `59` 11,907, and `RG-84` 487 against `84` 148. Only those two of 34 record groups are
  dual-spelled, and RG 59 is 218,673 of the 223,372 rows that carry one, so the trap fires on almost
  every row — **fixed at the source in #1239, which normalises the write, heals an existing index at
  open and bumps the index version; the note stays because a database not yet opened by a current
  build still holds both.** **§12's artifact list gains the container shapes** that cost an agent a
  whole pass
  (`lotFiles` and `lots` are LISTS — except `volume-sources-index.json`'s `lots`, which is an EMPTY
  DICT; `series-facts` rows sit under `byNaId` and dereference through `legend` only where the
  legend's `into` says so), and **two known traps**: SQLite `LIKE` is
  case-insensitive where Python's `re` is not, so the same literal test written twice returns two
  sets and neither errors; and `length(body_text)` counts characters where `wc -c` counts bytes.

  **THE CAVEAT THIS VERSION CARRIED IS NOW HALF DISCHARGED AND HALF NOT, and the half that is not is
  the more interesting.** §12's block went **143 lines to 181**, and **C-0c re-measured it the same
  day: BLOCK 95.2%, CONTROL 77.8%** (`Planning/C0c-Falsifier-2026-09-06.md`), on two fresh questions
  with the arms verified before launch.

  **Discharged — the length is not costing attention.** Not one of the 26 items carried from C-0b
  lost a run under the block, and the control replicated C-0b's 77.6% to within 0.2 points, which is
  the strongest evidence in the series that the instrument is stable.

  **Not discharged — one of the two rewrites did not work, and this version says so because the
  reading was registered before the run.** The SQL/log rule scores **0 of 4** under the block, the
  same as the 0 of 8 it scored in the field run; the literal-share rule's new denominator half
  scores 2 of 4, *below the control's 3 of 4*. All four block cells headed `queries.log` with the
  strongest possible completeness claim and then elided command bodies. Part of that is the
  harness's fault — its own deliverable line asks for "EVERY command … verbatim" and the agents
  restated it — but the finding stands: **the rewrite made the rule satisfiable without making it
  satisfied, because it still asks for a blanket claim.** The next revision should require the log
  to declare what it elided rather than assert it elided nothing. That change is deliberately NOT
  made here: C-0c measured this text, and editing the block now would spend the measurement.

  Records: `~/frus-analysis/chief-of-mission/logs/measurement.md` and `measurement-r2.md`.

  **NEW §14.16 — what a round owes the historian beyond the memo**, added because the same run
  produced the first worked example of it. A reading round owes three artifacts: the memo (the audit
  trail, unchanged), a `.fruscollection` **scoped by a rule rather than a number** — *every document
  the argument rests on, and nothing else*, which yielded 74 documents in 33 volumes where "the most
  relevant documents" would have yielded an argument — and an **overview whose one-page bottom line
  carries the negative results**, because the most useful paragraph for the reader is the one saying
  what the corpus cannot answer. The collection is also the **feedback channel**: the historian's
  additions reach the next round where a vocabulary search cannot, which is §14.5's finding put to
  work. Deliberately in §14 and **not** in §12's block: these are obligations on a round's synthesis,
  which a thread-level agent cannot discharge, and the block is already carrying a length caveat.


- 1.19 — 2026-09-06: **#1207 closed.** §14.12 item 7 now points at
  `Planning/Agentic-Harness-Runbook.md`, which carries the operational facts the guide
  deliberately keeps out — the 180-second watchdog, the resume cache's byte-identical key, the
  model-pin hang and how to diagnose it from an agent transcript, the read-only proof (and why
  `BEGIN IMMEDIATE` alone proves nothing), quota losses, and cost. The `-uri` history is
  recorded there with its correct attribution: the flag was never in this guide, it was in the
  C-0 falsifier's runner prompt — where, measured 2026-09-06, it is still live.

- 1.18 — 2026-09-06: **#1208 closed — the block is re-measured and declared the instrument.**
  C-0's design was re-run against the block at its current **143 lines** (not the 134 the issue
  named; #1204 and #1203 added nine more while it sat open), on two fresh questions, with a
  per-agent query log and the cost recorded: **BLOCK 100%, CONTROL 77.6%**, no item lost under
  the block, and the archival discriminator reproduced exactly — 4 of 4 block runs resolved a
  NARA identifier, 0 of 4 control runs did. §12's preamble and this history no longer defer to
  v1.10's shorter text. Record: `Planning/C0b-Falsifier-2026-09-06.md`.

- 1.17 — 2026-09-06: **#1203 ships as data**, so §12's artifact block and §14's table gain
  `accession-series-index.json` — which NARA series an FRC accession became. Two cautions are
  stated because both were measured the hard way: the record group is PART of the key (an
  accession number is unique only within its group, and matching bare turns 7% coverage into a
  wrong-answer 15%), and demand must be counted anchor-first — a proximity window around *FRC*
  or *accession* sweeps in the lot numbers printed beside it and inflated the corpus count from
  995 mentions to 2,371. Nothing in the app reads the file; it exists for analysis.

- 1.16 — 2026-09-06: **#1202 closed**, so §14's `series-facts-index.json` row and §14.11's rule 3
  now describe an artifact that carries both of NARA's date pairs and a legend for its wire keys.
  Rule 3's screen is restated as the UNION of the two spans rather than "the wider" — measured,
  "prefer coverage where present" fails 4 of the 93 rather than 3, inventing a failure on naId
  604801, where inclusive 1963-1973 and coverage 1947-1964 do not contain one another. The v1.11
  parenthetical's "coverage starts earlier in all 17" is kept but marked as the 75-series
  sample's property: across all 1,155 RG 59 series carrying both, it starts earlier in 880, the
  same year in 274 and later in 1.

- 1.15 — 2026-09-05: **#1204 closed, so §12's artifact block and §14's
  `decimal-class-labels.json` row now cite the file's own era contract** rather than warning about
  its absence. The artifact is schema 2 and carries `coverage` — `glossableYears`,
  `keyOutsideGlossableYears: "no-gloss"`, and a `notShipped` list naming 1950–1959 and 1960–1963
  with the measured counts that refused them. The §14 example is corrected while it is being
  rewritten: `411.48` composes as *Claims — United States and British Africa* (class 4, country
  11, suffix read as a second country), not as *Claims* plus *British Africa* — v1.11 stated the
  two halves separately and neither was the composed reading. The §4.4 predicate advice (bound by
  `document_dates.date_iso` at 1950-01-01) is unaffected: it is about SQL over `document_sources`,
  not about glossing, and stands verbatim.

- 1.14 — 2026-09-05: **§14's `central-files-index.json` row corrected.** It offered `72 D 192` as
  an example of *an undivided lot [with] one answer*; `72 D 192` is one of the 123 lots NARA
  divides, with **six** claiming series. It reads as undivided because `central-files-index.json`
  stores a single NAID per lot and conceals the division — which is the defect #1205 fixes in the
  app, where a divided lot now resolves to none of its claimants rather than silently to one. The
  row's point survives and sharpens: a single answer here is not evidence of a single answer at
  NARA, so screen against `lot-claimants-index.json` first.

- 1.13 — 2026-09-05: two caveats updated because the defects behind them closed. **§14's
  `decimal-class-labels.json` row**: the 1910–49 country table went 198 → 217 codes (#1201), `60f`
  now reads *Czechoslovakia* and `47h` *New Zealand*, and Newfoundland, Switzerland and the
  Philippines are present — but `42` Canada and `74` Bulgaria remain absent by design, so the
  read-one-header rule stands. **§6.5**: the two `75 D 229` rows are fixed (#1206) and the lot is
  three documents, not five (the #1206 fix was incomplete and was finished in #1225, which is why
  the caveat names both); the caveat now states what the fix does NOT cover — 1,927 notes name a
  lot only outside the leading sentence and only 63 were in the fixed class, most of the remainder
  being the legitimate 1961–63 abstract shape.

- 1.12 — 2026-09-05: §6.5's stated reason corrected. v1.11 said `lot_file_norm` is populated on
  rows "whose note names no lot at all"; the two `75 D 229` rows it had in mind do name the lot,
  1,250 and 343 characters in, as the location of another copy — the parser captured a secondary
  citation as the document's source (#1206). The advice was right for the wrong reason; the reason
  now matches the measurement.

- 1.11 — 2026-09-04: the docs pass from the 2026-09-01/02 commercial-diplomacy run — three rounds
  over the full 552-volume index with this guide's §12 block pasted into every agent, about 200
  agent sessions, scored **22 of 23 → 23 of 26 → 29 of 29** rules obeyed as the round scripts added
  rules the guide lacked, and an argued STOP from the round-3 critic. Every revision was checked
  against the guide's own text by an adversarial pass (six miners, six checkers: 0 dropped whole,
  10 kept as written, 46 amended) and is listed with its evidence, run file by run file, in
  `Planning/Agentic-Guide-Revisions-2026-09-04.md`. **§2 and §3** gain the shell read-only form
  (`sqlite3 -readonly`, or a `file:…?mode=ro` name with no flag — there is no `-uri`), a proof that
  changes nothing if it is wrong, and the ten-second canary before a fleet; **§3** the tool-call
  discipline (slice, checkpoint, flush; never `cat` a memo into context; "read in full" means the
  captured length equals `length(body_text)`). **§4.4**: the 1950 decimal renumbering with the
  lettered country keys, `external_citations`' 1910 floor and grammar, and `volume_sources` as the
  editors' own gloss table for post-1950 keys. **§6.2** the count form (`rowid IN (…)`, 0.3 s where
  the join form ran five minutes) and the phrase that walks the corpus; **§6.4** the decade table
  with the rate rule and four date traps; **§7.1** the three stem mechanisms and the literal-share
  rule; **§8** quotations checked by machine and the elision rules `body_text` forces; **§9** six
  edits, including item 8, *measure the reading* (documents read whole, documents quoted, passages);
  **§13** four rows the record lacked (your own writing and how many rows; model, sessions and cost;
  the exact text each agent was given; tool versions) and a queries row that demands the pattern
  actually executed. **§14.11** gains the date-span screen as a third rule and the offline NARA
  harvest as a fourth surface, labelled `[HARVEST]` and never summed with a bundled count; **§14.12**
  grows from four practices to ten; and three subsections are new — **§14.13** superlatives are
  claims over a scope, **§14.14** revising a prior round, **§14.15** ask a critic when to stop.
  **§14.7's** sentence on the `Rogers Act` contradicted the guide's own record and is corrected:
  three of the four corpus hits are footnote glosses or index entries, the fourth is a 1979
  memorandum's own prose. Further additions to §4.2, §4.3, §5, §6.5, §7.7, §14.2–§14.6, §14.10, §15
  and Appendix A are itemised in the plan. **The caveat this version carried is discharged**: §12's
  block, which had grown from 110 lines to 134 here and to 143 by v1.17, was re-measured on
  2026-09-06 (C-0b, #1208) and scored **100% against a control's 77.6%**, with no v1.10 item and no
  newly-added item losing a single run. The revised block is the instrument.
  *(Commercial-diplomacy run, plan Part 1; Part 2, the skill, is deferred.)*

- 1.10 — 2026-08-31: the four documentation defects the L-8 assessment named or its implementation
  exposed. **§4.7** documents the two things the app's export now adds and a hand-made copy does not
  — a `research_provenance` stamp (with `my_writing_included`, the one fact that told a stripped copy
  from an unstripped one, and nothing did before) and three `research_*` views that make four of §12's
  rules structural. **§12 gains a SURFACES preamble, per-rule `[TEI]`/`[JSON]` tags and a
  surface-routing table**: three of its scoping rules cannot be executed against the database at all,
  and an agent handed only the index was previously left to discover that or, worse, not to.
  **§12's Ed2 rule is rewritten** — its parenthetical named the first editions while the sentence
  said to suppress the twins, which reads as an instruction to delete the wrong volumes. **§14.9
  names its surface**: the 718-document overlap is the vector artifacts' figure and the index's is
  701, and the two editions turn out not to be interchangeable (377 shared ids in the Iran pair, 277
  with identical text; the `Ed2` is the later publication in both pairs). **§14.11 states where the
  artifacts are** — the same bundle directory §5 already names, and the public repository — and gains
  the two rows that were counted in its own "fifteen" but missing from its table. *(Wave W-19, row
  L-8 residue.)*

- 1.9 — 2026-08-31: §8 gains the `frusexplorer://document/{volume_id}/{document_id}` deep link, so a
  citation in an agent's output is one click from the rendered document. *(Wave W-19, row L-5.)*

- 1.8 — 2026-08-31: §13 gains **Copy Research-State Record** — the reproducibility record this
  section asks for, as one paste from Settings ▸ Storage ▸ Index Health. Notes the two rows it
  deliberately does not carry (the queries, already exported better by the method appendix; and the
  date of *your* `.backup`, which the app cannot know) and the one it adds that the table predates
  (the FTS schema version, a second stamp that independently triggers a rebuild). *(Wave W-19,
  row L-7.)*

- 1.7 — 2026-08-31: §A.7 gains the two things that stop an agent re-fetching and guessing: the app's
  validated GGUF is reachable from Settings (Volumes & Storage ▸ Natural-Language Search), and the
  query-side prompt is now IN the artifact as `provenance.queryPrefix`. Published but not digested,
  so adding it changed no artifact's identity and every downloaded shard stayed valid — verified by
  regenerating: the digest and the 19.5 MB binary are byte-identical, and all 552 shard hashes are
  unchanged. *(Wave W-19, row L-4.)*

- 1.6 — 2026-08-31: §2 gains **"Or let the app do it"** — macOS Settings ▸ Data & Recovery now runs
  this section's recipe and §11's strip as one action, with the integrity check reported rather than
  assumed. The by-hand instructions stay, because iOS has no route to the file. *(Wave W-19, row
  L-2.)*
- 1.5 — 2026-08-31: **§15, writing a collection the app can open** — the first section in this guide
  where the traffic runs toward the app rather than away from it. Publishes the `.fruscollection`
  write-minimum (five top-level keys, six composition keys, one required key per entry), the
  version gate's actual rule (absent `minimumReaderVersion` falls back to `formatVersion`, **not**
  to 1), and the free `generator` stamp with the reason the app drops it on re-export. §15.2 states
  the one constraint the app does not enforce: a `document` entry missing either id imports, looks
  populated, and exports nothing, silently. The published example is a test fixture — if it stops
  opening, the suite fails. *(Wave W-19, row L-1.)*
- 1.4 — 2026-08-31: **§4.6, "Your own data"** — §4's opening had promised four groups and delivered
  three. Documents the new `user_tags(tag_id, name)` mirror, which resolves the opaque UUIDs in
  `document_cache.user_tag_ids` into the names the researcher chose, with the app's own
  space-delimited join and its three caveats (launch-refreshed, carries unassigned tags, is your
  writing rather than the corpus). §11's strip gains `DELETE FROM user_tags` — nulling
  `user_tag_ids` alone left the most legible piece of the researcher's own writing in the file — and
  a note that the strip removes text from rows and the index but not from freed pages, with the
  `VACUUM`-then-`rebuild` sequence for when that matters. *(Wave W-19, row L-3.)*
- 1.3 — 2026-08-31: **§A.7 corrected, and Appendix A's opening frame with it.** §A.7 said the app
  "never embeds queries, so there is no in-repo reference for the query-side prompt", and the
  appendix opened on the same claim in stronger form ("the app itself never embeds free text").
  True when written; falsified by build 44's Search by Meaning, which embeds on-device under a
  pinned prefix now named in the text. **Two sites, not one** — the wave row that scheduled this
  correction named only §A.7, and an agent reading the appendix top-down would have hit the stale
  framing first. The document-to-document recall caveat is unchanged and restated so it is not read
  as also repaired.
  Note for readers of §13: this guide was documented against index format version **46** and the
  tree is now at **47** (`IndexingPipeline.currentDateIndexVersion`) — record the version your own
  copy reports rather than either number here. *(Wave W-19, row L-0.)*
- 1.2 — 2026-08-31: §14, scoping a question before you answer it — the measured record of three
  scoping runs (U.S.–Cuba contacts after 1961; State and wartime critical materials; Foreign
  Service reform), each run with positive and negative controls and each adversarially
  re-measured. Adds the counting-surface spread (14%), the variant rule, the false-friend
  concentration test, the anachronistic-vocabulary circularity, the apparatus/document split, the
  editors'-headings handle, the 718-document Ed2 double-count, and which bundled artifact suits
  which shape of question. §9 and §12's house-rules block extended to match.
  **Revised the same day after a second adversarial pass**, which found that all three runs had
  treated the printed document as the only target: between them zero record groups, zero NAIDs and
  zero series titles, and one of fifteen bundled archival-resolution artifacts ever opened. Adds
  §14.11, the second half of scoping — the archival stack, the two-channel rule, and the measured
  demonstration that a corpus-scoping negative is not a research negative (the Foreign Service
  question resolves to nine RG 59 series, 104.1 linear feet). Retitles §14.10, which had promised
  coverage it did not have. §§14.2–14.9 are unchanged: the method transferred to the archival axis
  intact, and §14.5's decoy warning proved out there too — the audit itself mis-filed a Bureau of
  International Organization Affairs series as a management record.
- 1.1 — 2026-08-29: Appendix A, the semantic vector artifacts. Binary layouts, id decoding,
  and every worked example verified against the shipped files (553/553 id round-trip, digest
  match across index/binary/map, executed neighbor/centroid/map examples).
- 1.0 — 2026-08-24: initial guide. Schema documented against `IndexingPipeline` index format
  version 46 and `FTS5Types.frusDocuments`; all example queries executed against a fixture built
  from that schema; the `integrity-check` `rank` semantics and the `VACUUM` rowid risk verified
  empirically.
