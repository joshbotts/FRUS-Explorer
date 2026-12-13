#!/usr/bin/env python3
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The watch on the Office's corpus, `HistoryAtState/frus`. README.md says what it is for.

    corpus_watch.py classify BASE HEAD [--json FILE]      what changed between two commits, and how
    corpus_watch.py files OLD.xml NEW.xml                 the same for two files of one volume
    corpus_watch.py vocabulary [COMMIT]                   writes vocabulary.json again

The workflow, `.github/workflows/corpus-watch.yml`, runs the last three, in this order:

    corpus_watch.py read REPORT --corpus DIR              reads the corpus against the app's copy
    corpus_watch.py pulls REPORT --corpus DIR             adds the Office's open pull requests
    corpus_watch.py post REPORT [--dry-run]               brings the issue up to date
"""
from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import sys
from datetime import datetime, timedelta, timezone

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compare  # noqa: E402
import corpus  # noqa: E402
import issue  # noqa: E402
import wording  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
RESOURCES = HERE.parent.parent / "FRUSExplorer" / "Resources"
VOCABULARY = HERE / "vocabulary.json"


def app_commit():
    """The commit of the corpus that the app's bundled files were made from."""
    found = json.loads((RESOURCES / "volume-annotations-index.json").read_bytes()).get("corpusCommit", "")
    if not re.fullmatch(r"[0-9a-f]{7,40}", found):
        sys.exit("volume-annotations-index.json names no commit of the corpus: {!r}".format(found))
    return found


def known_markup(path):
    """vocabulary.json's contents, or None when there is no such file."""
    return json.loads(path.read_bytes()) if path.exists() else None


def classify(options):
    """What changed between two commits, and how."""
    result = corpus.classify(corpus.Corpus(options.corpus), options.base, options.head, known_markup(options.vocabulary))
    if options.json:
        pathlib.Path(options.json).write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(wording.classification(result))


def files(options):
    """What changed between two files of one volume."""
    old, new = (pathlib.Path(path).read_bytes() for path in (options.old, options.new))
    volume = compare.compare_files(pathlib.Path(options.new).stem, old, new, known_markup(options.vocabulary))
    if options.json:
        pathlib.Path(options.json).write_text(json.dumps(volume, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("\n".join(["## {}: {}".format(volume["volume"], ", ".join(volume["kinds"])), "",
                     *([wording.section(volume), "", *wording.details(volume)] if volume["kinds"] != [compare.PLACEHOLDER] else [])]))


def vocabulary(options):
    """Writes vocabulary.json again, from the corpus the app's copy was made from."""
    found = corpus.vocabulary(corpus.Corpus(options.corpus), options.commit or app_commit())
    options.vocabulary.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")
    print("{}: {} kinds of division and {} elements, from the {} volumes at {}".format(
        options.vocabulary, len(found["divisions"]), len(found["elements"]), found["volumes"], wording.short(found["commit"])))


def saved(path, report):
    """Writes a report, for the next step to read."""
    pathlib.Path(path).write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def read(options):
    """What the corpus holds that the app's copy lacks, and what is new since the last reading."""
    clone = corpus.Corpus(options.corpus)
    known = known_markup(options.vocabulary)
    found = issue.find(issue.GitHub(options.repository)) if options.repository else None
    seen = options.seen or (found["seen"] if found else None)
    since = corpus.classify(clone, options.base or app_commit(), options.head, known)
    if seen is None or not clone.holds(seen) or clone.meeting(since["base"]["commit"], seen) == clone.commit(seen):
        # The news starts at the app's copy when that is later than the last reading, and when there
        # is no last reading to start from. The Office could rewrite its branch one day, and the
        # commit last read would go with the old one.
        news = since
    else:
        news = corpus.classify(clone, seen, options.head, known)
    saved(options.report, {
        "read_at": options.at or datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "app": {"people": json.loads((RESOURCES / "person-authority-index.json").read_bytes())["generated"]},
        "since": since,
        "seen": seen,
        "news": news,
        "pulls": None,
        "people": corpus.Corpus(options.people).day("HEAD") if options.people else None,
    })
    print("Read {} against the app's copy, {}. Volumes that differ: {:,}. Changed since the last reading: {:,}.".format(
        wording.short(since["head"]["commit"]), wording.short(since["base"]["commit"]), len(since["volumes"]),
        len(news["volumes"])))


def pulls(options):
    """The Office's open pull requests that change a volume's file, added to a report `read` wrote.

    This is a step of its own. Anybody can open a pull request, so one that can't be read, or that
    takes too long, must not keep the Office's own news from being posted.
    """
    report = json.loads(pathlib.Path(options.report).read_bytes())
    report["pulls"] = on_its_way(corpus.Corpus(options.corpus), issue.open_pulls(), report["since"]["head"]["commit"],
                                 known_markup(options.vocabulary), report["read_at"])
    saved(options.report, report)
    print("Open pull requests that change a volume's file, or couldn't be read: {:,}.".format(len(report["pulls"])))


def on_its_way(clone, found, head, known, at):
    """Of the pull requests in `found`, the ones that change a volume's file, with what each would change.

    A draft, or one nobody has touched for a year, is listed and not read. Nor is one that can't be
    read, and whatever is wrong with it, the rest still are.
    """
    old = (datetime.strptime(at, "%Y-%m-%dT%H:%M:%SZ") - timedelta(days=365)).date().isoformat()
    listed = []
    for pull in found:
        try:
            commit = clone.pull(pull["number"])
            base = clone.meeting(head, commit)
            if not any(corpus.VOLUME_PATH.fullmatch(path) for path, _, _ in clone.changes(base, commit)):
                continue
            if pull["draft"] or pull["updated"] < old:
                listed.append({**pull, "volumes": None})
                continue
            changed = corpus.classify(clone, base, commit, known, landings=False)
            listed.append({**pull, "placeholders": len(changed["placeholders"]), "volumes": [
                {"volume": volume["volume"], "summary": wording.summary(volume)} for volume in changed["volumes"]]})
        except Exception as error:  # Anybody can open one, so anything can be in it.
            print("Pull request {} couldn't be read: {}: {}".format(
                wording.code(pull["number"]), type(error).__name__, error), file=sys.stderr)
            listed.append({**pull, "volumes": None, "failed": True})
    return listed


def post(options):
    """The issue brought up to date from a report `read` wrote, with a comment when there is news."""
    report = json.loads(pathlib.Path(options.report).read_bytes())
    title, description, comment = issue.compose(report)
    told = "# {}\n\n{}\n\n{}\n".format(title, description, "## The comment\n\n" + comment if comment else "No comment.")
    print(told)
    if options.dry_run:
        # The page GitHub shows for a run. The workflow makes a dry run before it posts, so the page
        # has the texts once.
        if os.environ.get("GITHUB_STEP_SUMMARY"):
            with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as page:
                page.write(told)
        print("This was a dry run, so nothing was posted.")
        return
    issue.post(issue.GitHub(options.repository), report, options.repository.split("/")[0])


def command_line(arguments=None):
    """The command and its options, from a list of arguments or from the terminal."""
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)

    def command(run, *, clone=True):
        made = commands.add_parser(run.__name__, help=(run.__doc__ or "").split("\n")[0])
        made.set_defaults(run=run)
        if clone:
            made.add_argument("--corpus", default="~/Development/frus", metavar="DIR",
                              help="a clone of HistoryAtState/frus, read and never changed (%(default)s)")
        made.add_argument("--vocabulary", type=pathlib.Path, default=VOCABULARY, metavar="FILE",
                          help="the markup the app has met (%(default)s)")
        return made

    made = command(classify)
    made.add_argument("base", help="the earlier commit")
    made.add_argument("head", help="the later commit")
    made.add_argument("--json", metavar="FILE", help="also write everything found to a file")
    made = command(files, clone=False)
    made.add_argument("old", help="the earlier file")
    made.add_argument("new", help="the later file, named for its volume")
    made.add_argument("--json", metavar="FILE", help="also write everything found to a file")
    made = command(vocabulary)
    made.add_argument("commit", nargs="?", help="the commit to read, by default the one the app's bundled files name")
    made = command(read)
    made.add_argument("report", help="the file to write")
    made.add_argument("--head", default="master", help="the commit to read up to (%(default)s)")
    made.add_argument("--base", help="the app's copy, by default the commit its bundled files name")
    made.add_argument("--repository", metavar="OWNER/NAME", help="where the issue is. Without it, the reading starts from the app's copy")
    made.add_argument("--people", metavar="DIR", help="a clone of HistoryAtState/people")
    made.add_argument("--seen", metavar="COMMIT", help="how far the last reading went, in place of the issue's own mark")
    made.add_argument("--at", metavar="TIME", help="the time of the reading, as 2026-12-13T22:43:00Z")
    made = command(pulls)
    made.add_argument("report", help="the file that read wrote")
    made = commands.add_parser("post", help=post.__doc__)
    made.set_defaults(run=post)
    made.add_argument("report", help="the file that read wrote")
    made.add_argument("--repository", metavar="OWNER/NAME", help="where the issue is, or is to be opened")
    made.add_argument("--dry-run", action="store_true", help="print the texts, and write nothing to GitHub")

    options = parser.parse_args(arguments)
    if options.command == "post" and not (options.dry_run or options.repository):
        parser.error("post needs --repository, or --dry-run")
    return options


def main():
    options = command_line()
    try:
        options.run(options)
    except (corpus.GitError, issue.GitHubError) as error:
        sys.exit("corpus_watch.py: {}".format(error))


if __name__ == "__main__":
    main()
