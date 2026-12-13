# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Reads a clone of the Office's corpus with git, and classifies what changed between two commits.

Nothing here writes to the clone's files or moves its checkout. A clone made with
`--filter=blob:none` holds every commit and no file, about 6 MB in all, and the files a comparison
needs are fetched as it asks for them, without signing in.

What the clone holds is data. Git is run with a list of arguments and never through a shell, and
its paths are read between NUL characters, so nothing in a file's name is run or misread.
"""
from __future__ import annotations

import os
import re
import subprocess
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime
from zoneinfo import ZoneInfo

import compare
import tei

NOTHING = "0" * 40
#: A commit, a branch, or either with `~` or `^`. It can't start with a hyphen, as an option does.
REVISION = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_./~^-]*")
#: Every file the Office has put there fits this. It keeps a pull request's file name from saying more.
VOLUME_PATH = re.compile(r"volumes/(frus[A-Za-z0-9-]{1,40})\.xml")
#: The Office's own clock, so that the day a file landed and the date in its header are one calendar's.
WASHINGTON = ZoneInfo("America/New_York")
WORKERS = min(4, os.cpu_count() or 1)


class GitError(Exception):
    """A git command failed. The message is git's own."""


class Corpus:
    """A clone of `HistoryAtState/frus`."""

    def __init__(self, directory):
        self.directory = os.path.abspath(os.path.expanduser(str(directory)))
        self.partial = self._git("config", "--get", "remote.origin.promisor", check=False).strip() == b"true"

    def _git(self, *arguments, stdin=None, check=True, settings=(), **environment):
        settings = [part for setting in settings for part in ("-c", setting)]
        done = subprocess.run(["git", "-C", self.directory, *settings, *arguments], input=stdin, capture_output=True,
                              env={**os.environ, "GIT_TERMINAL_PROMPT": "0", **environment})
        if check and done.returncode != 0:
            raise GitError("git {}: {}".format(arguments[0], done.stderr.decode("utf-8", "replace").strip()))
        return done.stdout

    def _fetch(self, *arguments, settings=(), **options):
        """`git fetch` from the Office's repository, with nobody signed in and nothing else brought along."""
        self._git("fetch", "--quiet", "--no-tags", "--no-write-fetch-head", "--recurse-submodules=no",
                  "--filter=blob:none", *arguments, settings=("credential.helper=", *settings), **options)

    def commit(self, name):
        """The full id of a commit, from an abbreviation or a branch's name."""
        if not REVISION.fullmatch(name):
            raise GitError("{!r} doesn't name a commit".format(name))
        try:
            return self._git("rev-parse", "--verify", "--quiet", name + "^{commit}").decode().strip()
        except GitError:
            raise GitError("the corpus's clone has no commit {}".format(name)) from None

    def holds(self, name):
        """Whether the clone, or the repository it was made from, has a commit."""
        try:
            return bool(self.commit(name))
        except GitError:
            return False

    def day(self, commit):
        """The day a commit was made, in Washington, as yyyy-MM-dd."""
        seconds = int(self._git("show", "-s", "--format=%ct", commit))
        return datetime.fromtimestamp(seconds, WASHINGTON).date().isoformat()

    def changes(self, base, head):
        """The files under `volumes/` that differ, as (path, old blob, new blob). An absent file is None."""
        fields = self._git("diff", "--raw", "-z", "--no-renames", "--abbrev=40", base, head, "--", "volumes/") \
            .decode("utf-8", "replace").split("\0")
        found = []
        for about, path in zip(fields[0::2], fields[1::2]):
            _, _, old, new, _ = about.split(" ")
            found.append((path, *(None if blob == NOTHING else blob for blob in (old, new))))
        return found

    def history(self, base, head):
        """Each step of the branch from `base` to `head`, oldest first, as (commit, day, changes)."""
        steps = self._git("rev-list", "--first-parent", "--reverse", base + ".." + head).decode().split()
        return [(step, self.day(step), self.changes(step + "^1", step)) for step in steps]

    def fetch(self, blobs):
        """Brings the files a blobless clone lacks, in one request. Git fetches any it misses later."""
        if not self.partial:
            return
        asked = "\n".join(sorted(set(blobs))).encode()
        held = self._git("cat-file", "--batch-check", stdin=asked, check=False, GIT_NO_LAZY_FETCH="1")
        missing = [line.split()[0] for line in held.decode().splitlines() if line.endswith(" missing")]
        if missing:
            self._fetch("--stdin", "origin", stdin="\n".join(missing).encode(), check=False,
                        settings=("fetch.negotiationAlgorithm=noop",))

    def sizes(self, blobs):
        """The length in bytes of each blob."""
        lines = self._git("cat-file", "--batch-check", stdin="\n".join(blobs).encode()).decode().splitlines()
        return {blob: int(line.split()[2]) for blob, line in zip(blobs, lines)}

    def read(self, blob):
        """A file's bytes, or None for no file."""
        return self._git("cat-file", "blob", blob) if blob else None

    def pull(self, number):
        """The last commit of a pull request, fetched by its number. Only a blobless clone, one made
        for the watch, is given a name for it."""
        if not self.partial:
            raise GitError("a pull request is read into a clone of the watch's own, made with --filter=blob:none")
        name = "refs/pull/{:d}/head".format(number)
        self._fetch("origin", "+{0}:{0}".format(name))
        return self.commit(name)

    def meeting(self, one, other):
        """The commit two branches last had in common."""
        return self._git("merge-base", one, other).decode().strip()

    def volumes(self, commit):
        """The volumes at a commit, as {name: blob}. Placeholders are left out."""
        listed = {}
        for entry in self._git("ls-tree", "-r", "-z", commit, "--", "volumes/").decode("utf-8", "replace").split("\0"):
            about, _, path = entry.partition("\t")
            name = VOLUME_PATH.fullmatch(path)
            if name:
                listed[name.group(1)] = about.split()[2]
        self.fetch(listed.values())
        sizes = self.sizes(list(listed.values()))
        return {name: blob for name, blob in listed.items() if sizes[blob] >= tei.VOLUME_BYTES}


def _compare(job):
    directory, name, old, new, known = job
    corpus = Corpus(directory)
    return compare.compare_files(name, corpus.read(old), corpus.read(new), known)


def _vocabulary(job):
    directory, blob = job
    return tei.vocabulary(Corpus(directory).read(blob))


def _each(work, jobs):
    """`work` over every job, across a few processes when there are many."""
    if len(jobs) < 4:
        return [work(job) for job in jobs]
    with ProcessPoolExecutor(WORKERS) as pool:
        return list(pool.map(work, jobs))


def classify(corpus, base, head, known=None, landings=True):
    """Every volume that changed between two commits, and how, most pressing first.

    `known` is vocabulary.json's contents. `landings` also finds the commit that brought each
    change, which a pull request doesn't have yet.
    """
    base, head = corpus.commit(base), corpus.commit(head)
    files, others = [], []
    for path, old, new in corpus.changes(base, head):
        name = VOLUME_PATH.fullmatch(path)
        if name:
            files.append((name.group(1), old, new))
        else:
            others.append(path)
    blobs = [blob for _, old, new in files for blob in (old, new) if blob]
    corpus.fetch(blobs)
    sizes = corpus.sizes(blobs) if blobs else {}
    jobs, placeholders = [], []
    for name, old, new in files:
        if max(sizes.get(old, 0), sizes.get(new, 0)) >= tei.VOLUME_BYTES:
            jobs.append((corpus.directory, name, old, new, known))
        else:
            placeholders.append(name)
    volumes = _each(_compare, jobs)
    if landings and volumes:
        history = corpus.history(base, head)
        for volume in volumes:
            _land(corpus, history, volume)
    volumes.sort(key=lambda volume: (compare.ORDER.index(volume["kinds"][0]), volume["volume"]))
    return {
        "base": {"commit": base, "day": corpus.day(base)},
        "head": {"commit": head, "day": corpus.day(head)},
        "markup_from": known["commit"] if known else None,
        "volumes": volumes,
        "placeholders": placeholders,
        "others": others,
    }


def _land(corpus, history, volume):
    """Adds the steps that touched a volume, and the one that brought what its first kind names.

    A file can land, be taken out and land again (`frus1981-88v38`, August 2024). The step named is
    the last one that did it.
    """
    path = "volumes/{}.xml".format(volume["volume"])
    steps = [(commit, day, old, new) for commit, day, changes in history
             for changed, old, new in changes if changed == path]
    volume["steps"] = [[commit, day] for commit, day, _, _ in steps]
    if not steps:
        return

    def large(blob):
        return blob is not None and corpus.sizes([blob])[blob] >= tei.VOLUME_BYTES

    landed = steps[-1]
    if len(steps) > 1 and compare.NEW in volume["kinds"]:
        landed = [step for step in steps if not large(step[2]) and large(step[3])][-1]
    elif len(steps) > 1 and compare.WITHDRAWN in volume["kinds"]:
        landed = [step for step in steps if large(step[2]) and not large(step[3])][-1]
    elif len(steps) > 1 and compare.ADDED in volume["kinds"]:
        for step in reversed(steps):
            landed = step
            before = tei.Volume(volume["volume"], corpus.read(step[2]) or b"").documents
            if not all(name in before for name in volume["added"]):
                break
    volume["landed"] = {"commit": landed[0], "day": landed[1]}


def vocabulary(corpus, commit):
    """Every kind of division and every element in the text of the volumes at a commit."""
    commit = corpus.commit(commit)
    volumes = corpus.volumes(commit)
    divisions, elements = set(), set()
    for kinds, names in _each(_vocabulary, [(corpus.directory, blob) for blob in volumes.values()]):
        divisions |= kinds
        elements |= names
    return {"commit": commit, "volumes": len(volumes),
            "divisions": sorted(divisions), "elements": sorted(elements)}
