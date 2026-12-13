# tools/corpus-watch: the watch on the Office's corpus

The app's data is made from the Office of the Historian's corpus, `HistoryAtState/frus`, as it
stood on one day. These scripts say what the Office has changed since, volume by volume, and what
each change means for the app. A daily workflow runs them and keeps one issue in this repository up
to date (decision 853). Nothing is ever written to the Office's repository.

They are Python's standard library and git, with no package to install. Python 3.9 or later.

## Read a change

```bash
python3 tools/corpus-watch/corpus_watch.py classify f73acc5e6^1 f73acc5e6
```

That is the day the Office restored 47 documents to a published volume. Any two commits will do, and
the corpus is read from `~/Development/frus` unless `--corpus` names another clone. A full clone is only
read: its checkout isn't moved, and nothing is fetched into it. A clone made without the files
(`--filter=blob:none`, as below) fetches each one it needs. `--json FILE` writes everything found, with
every document's id.

To compare two files of one volume, name the later one for its volume:

```bash
python3 tools/corpus-watch/corpus_watch.py files old/frus1981-88v16.xml new/frus1981-88v16.xml
```

## What each answer means

The kinds are the rows of the table in the plan of record for 1.1.1 (§2, *What a change means*), and
one more.

| Kind | What it is | A comment? |
|---|---|---|
| new volume | Its file passes 20,000 bytes, the app's own line between a volume and a planned one | Yes |
| documents added | Documents the old file didn't have | Yes |
| documents renumbered | The same text under another `xml:id`, which is what the app keeps a reader's research by | Yes |
| may be misread | A kind of division or an element that no volume had when the app's copy was made, or documents the app can't tell apart, or a file that isn't well formed | Yes |
| withdrawn | A volume that was there and isn't any more. The table leaves it out, and it has happened (`frus1981-88v38`, August 2024) | Yes |
| documents removed | Documents the new file doesn't have | Only when the app never had them |
| corrected | The same documents, with new text or new markup in them or around them | No |
| placeholder | A planned volume's file | No |

Two things it can't tell:

- **Whether the app really misreads a file.** It can't run the app's parser, so it looks for what that
  parser has never met. The one change the app is known to have misread was of this kind: a section
  typed `acknowledgements` (`e971439bc`, 2026-12-04).
- **How many readers' notes a change reaches.** That needs the documents themselves.

**How it tells a moved document from a new one.** It compares the texts, in the order that `pair` in
`compare.py` sets out: the same words first, and then at least half of the shorter text's five-word
runs. So a volume renumbered from its 343rd document on is read as 804 documents that moved, and not
as 804 that were rewritten (`frus1865p4`, `7fa8341fc`).

**Two days are given for each change.** One is the day the file landed on the Office's `master`, in
Washington's time. The other is the Office's own date for it, from the file's header, which has run up to
nine days later. A release goes out no earlier than the second.

## The issue

`.github/workflows/corpus-watch.yml` runs `read`, `pulls` and then `post` once a day.

- **The description** is written again each time. It says when the corpus was last read, every volume
  the app's copy is behind on, and the Office's open pull requests that change a volume.
- **A comment** is added only for the kinds marked above, and each piece of news gets one. News is what
  came since the last reading and isn't in the app's copy. So a volume the app has, taken out and put
  back, isn't called new. Documents that came and went again before the app took them in get a second
  comment, since the first may have started a release.
- **What the Office puts right gets no comment:** a renumbering undone, or markup the app may misread
  taken out. The description stops listing it.
- **Where the last reading stopped** is kept in the issue itself, in a line GitHub doesn't show. Only
  what `github-actions[bot]` wrote is believed, since anybody can comment on a public repository.
- **Closing the issue** stops nothing. The description goes on being written, and the next news opens the
  issue again. To stop the watch, turn the workflow off.
- **The Office's pull requests and commits are named in code spans alone**, and nothing links to them
  (decision 706). Otherwise GitHub would put a notice on the Office's own page each time. `problems` in
  `wording.py` checks every text before it is posted, and a text that breaks the rule stops the run.
- **No word of a pull request is printed**, since anybody can open one. It is described by its number, its
  dates, its volumes and what changed in them.
- **The owner read its sentences** before the watch was turned on, since it posts them in public. A new
  sentence, or a change to one, goes to them first.

See what it would post today, and post nothing:

```bash
git clone --bare --filter=blob:none https://github.com/HistoryAtState/frus.git /tmp/frus-watch.git
```

```bash
python3 tools/corpus-watch/corpus_watch.py read /tmp/report.json --corpus /tmp/frus-watch.git --repository joshbotts/FRUS-Explorer
```

```bash
python3 tools/corpus-watch/corpus_watch.py pulls /tmp/report.json --corpus /tmp/frus-watch.git
```

```bash
python3 tools/corpus-watch/corpus_watch.py post /tmp/report.json --dry-run
```

### When the watch has stopped

- **A run that fails** sends GitHub's own email to whoever last changed the workflow's schedule.
- **A run that never starts** sends nothing. GitHub turns a schedule off after 60 days without activity in
  the repository, and can drop a run when it is busy. The description says when it was last written, and
  that the watch has stopped if that is more than three days ago.

## When the app's copy moves

The app's copy is the commit that `FRUSExplorer/Resources/volume-annotations-index.json` names
(`corpusCommit`). A release that takes in a newer corpus makes that file again. It owes one more step, so
that markup the app has now met stops being news:

```bash
python3 tools/corpus-watch/corpus_watch.py vocabulary
```

It writes `vocabulary.json` from the corpus at the commit the app's file names. Commit the two together:
the selftest fails while they name different commits.

## Check it

```bash
python3 tools/corpus-watch/selftest.py
```

It takes about ten seconds, and needs neither the corpus nor a network. `Scripts/check_repo_hygiene.py`
runs it too, so CI does. With a full clone it also checks the known answers in the Office's own history,
in two or three minutes:

```bash
python3 tools/corpus-watch/selftest.py --corpus ~/Development/frus
```

## The files

| File | What it does |
|---|---|
| `tei.py` | Reads one version of a volume's file: its documents, its divisions, its header |
| `compare.py` | Says what happened between two versions |
| `corpus.py` | Reads the corpus with git, and finds the commit that brought each change |
| `wording.py` | Puts it into words, and checks them |
| `issue.py` | Keeps the issue, through `gh` |
| `corpus_watch.py` | The commands |
| `vocabulary.json` | The kinds of division and the elements in the corpus the app's copy was made from |
| `selftest.py` | The checks |
