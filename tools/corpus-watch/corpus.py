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

import functools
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


#: How git is asked for a list of changed files: unabbreviated, renames as two files, NUL between fields.
RAW = ("--raw", "-z", "--no-renames", "--abbrev=40")


class GitError(Exception):
    """A git command failed. The message is git's own."""


def washington_day(seconds):
    """The day a moment fell on in Washington, from its seconds since 1970."""
    return datetime.fromtimestamp(int(seconds), WASHINGTON).date().isoformat()


def _size(line):
    """The size in a line of `cat-file`'s answer: the file's id, its type and its length."""
    if not re.fullmatch(rb"[0-9a-f]{40} blob \d+", line):
        raise GitError("the corpus's clone lacks a file: {}".format(line.decode("utf-8", "replace")))
    return int(line.split()[2])


def _change(about, path):
    """One line of git's raw list, as (path, old blob, new blob)."""
    _, _, old, new, _ = about.split(" ")
    return (path, *(None if blob == NOTHING else blob for blob in (old, new)))


class Corpus:
    """A clone of `HistoryAtState/frus`."""

    def __init__(self, directory):
        self.directory = os.path.abspath(os.path.expanduser(str(directory)))

    @functools.cached_property
    def partial(self):
        """Whether the clone was made without the corpus's files, and fetches each one it needs."""
        return self._git("config", "--get", "remote.origin.promisor", check=False).strip() == b"true"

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
            raise GitError("the corpus's clone has no commit `{}`. If the Office made it after the clone was last "
                           "fetched, run `git fetch` there".format(name)) from None

    def holds(self, name):
        """Whether the clone, or the repository it was made from, has a commit."""
        try:
            return bool(self.commit(name))
        except GitError:
            return False

    def day(self, commit):
        """The day a commit was made, in Washington, as yyyy-MM-dd."""
        return washington_day(self._git("show", "-s", "--format=%ct", commit))

    def changes(self, base, head):
        """The files under `volumes/` that differ, as (path, old blob, new blob). An absent file is None."""
        fields = self._git("diff", *RAW, base, head, "--", "volumes/").decode("utf-8", "replace").split("\0")
        return [_change(*each) for each in zip(fields[0::2], fields[1::2])]

    def history(self, base, head):
        """Each step of the branch from `base` to `head` that touched `volumes/`, oldest first, as
        (commit, day, changes). A merge is one step, with everything it brought."""
        steps = []
        fields = iter(self._git("log", "--first-parent", "-m", "--reverse", "--format=%x01%H %ct", *RAW, base + ".." + head,
                                "--", "volumes/").decode("utf-8", "replace").split("\0"))
        for field in fields:
            if field.startswith("\x01"):
                commit, seconds = field[1:].split()
                steps.append((commit, washington_day(seconds), []))
            elif field.strip():
                steps[-1][2].append(_change(field.strip(), next(fields)))
        return steps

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
        lines = self._git("cat-file", "--batch-check", stdin="\n".join(blobs).encode()).splitlines()
        return {blob: _size(line) for blob, line in zip(blobs, lines)}

    def read(self, *blobs):
        """Files' bytes, in the order asked for, with None for no file."""
        answer = self._git("cat-file", "--batch", stdin="\n".join(filter(None, blobs)).encode()) if any(blobs) else b""
        files, at = [], 0
        for blob in blobs:
            if not blob:
                files.append(None)
                continue
            start = answer.index(b"\n", at) + 1
            at = start + _size(answer[at:start - 1])
            files.append(answer[start:at])
            at += 1
        return files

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
    return compare.compare_files(name, *Corpus(directory).read(old, new), known)


def _vocabulary(job):
    directory, blob = job
    return tei.vocabulary(*Corpus(directory).read(blob))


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

    landed = steps[-1]
    if len(steps) > 1 and {compare.NEW, compare.WITHDRAWN, compare.ADDED} & set(volume["kinds"]):
        blobs = [blob for _, _, old, new in steps for blob in (old, new) if blob]
        corpus.fetch(blobs)
        sizes = {None: 0, **corpus.sizes(blobs)}
        if compare.ADDED in volume["kinds"]:
            for step in reversed(steps):
                landed = step
                before = tei.Volume(volume["volume"], corpus.read(step[2])[0] or b"").documents
                if not all(name in before for name in volume["added"]):
                    break
        else:
            comes = compare.NEW in volume["kinds"]
            landed = [step for step in steps if (sizes[step[2]] >= tei.VOLUME_BYTES) != comes
                      and (sizes[step[3]] >= tei.VOLUME_BYTES) == comes][-1]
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
