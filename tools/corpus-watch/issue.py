# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Keeps the watch's one issue up to date, through `gh`.

The issue remembers how far the watch has read. Its description ends with a line GitHub doesn't
show, holding the corpus's commit and the time, and so does every comment. The later of them all is
where the next reading starts. A comment is posted before the description is written, so a run that
stops between the two neither loses the news nor tells it twice.

Only what `github-actions[bot]` wrote is read back. Anybody can comment on a public issue, and a
line copied into a comment of their own moves nothing.
"""
from __future__ import annotations

import json
import re
import subprocess
import time

import wording

LABEL = "corpus-watch"
BOT = "github-actions[bot]"
OFFICE = "HistoryAtState/frus"
#: GitHub refuses a longer description or comment.
LONGEST = 65_536
#: How long to wait before asking again, in seconds, when GitHub doesn't answer a question.
PAUSES = (5, 30)
MARK = re.compile(r"^<!-- corpus-watch `(\{[^`\n]*\})` -->$", re.MULTILINE)


class GitHubError(Exception):
    """GitHub refused a request, or gave an answer this can't go on from."""


class GitHub:
    """One repository on GitHub, as `gh` reaches it. In a workflow GH_TOKEN signs it in."""

    def __init__(self, repository):
        self.repository = repository

    def ask(self, method, path, content=None):
        """One request to GitHub's API, and its answer.

        A question is asked again when it fails. A request that writes is not, since it may have
        been done and only its answer lost.
        """
        for pause in (*PAUSES, None) if method == "GET" else (None,):
            done = subprocess.run(["gh", "api", "--method", method, path, *(["--input", "-"] if content is not None else [])],
                                  input=json.dumps(content).encode() if content is not None else None, capture_output=True)
            if done.returncode == 0:
                return json.loads(done.stdout) if done.stdout.strip() else None
            if pause is not None:
                time.sleep(pause)
        raise GitHubError("{} {}: {}".format(method, path, done.stderr.decode("utf-8", "replace").strip()))

    def pages(self, path):
        """Every item of a list that GitHub gives a hundred at a time."""
        page = 1
        while True:
            items = self.ask("GET", "{}{}per_page=100&page={}".format(path, "&" if "?" in path else "?", page))
            yield from items
            if len(items) < 100:
                return
            page += 1


def mark(seen, at):
    """The line that says how far the watch has read: hidden, and its commit in a code span even so."""
    return "<!-- corpus-watch `{}` -->".format(json.dumps({"seen": seen, "at": at}))


def marked(text):
    """What a text's last such line says, or None."""
    for found in reversed(MARK.findall(text or "")):
        try:
            said = json.loads(found)
        except ValueError:
            continue
        if re.fullmatch(r"[0-9a-f]{40}", str(said.get("seen"))) and re.fullmatch(r"[0-9TZ:-]{20}", str(said.get("at"))):
            return said
    return None


def find(github):
    """The watch's issue, open or closed, with how far it says the watch has read, or None."""
    for found in github.pages("repos/{}/issues?creator=github-actions%5Bbot%5D&state=all".format(github.repository)):
        said = marked(found["body"]) if found["user"]["login"] == BOT and "pull_request" not in found else None
        if not said:
            continue
        for comment in github.pages("repos/{}/issues/{}/comments".format(github.repository, found["number"])):
            told = marked(comment["body"]) if comment["user"]["login"] == BOT else None
            if told and told["at"] >= said["at"]:
                said = told
        return {"number": found["number"], "state": found["state"], "title": found["title"], "seen": said["seen"]}
    return None


def compose(report):
    """The title, the description and the comment a reading calls for, without their marks.

    It refuses a text that names one of the Office's pull requests or commits outside a code span,
    links to anything, or mentions anybody, and one that is too long for GitHub.
    """
    texts = wording.title(report), wording.description(report), wording.comment(report)
    for text in texts:
        found = wording.problems(text or "")
        if found:
            raise GitHubError("this text can't be posted ({}):\n{}".format("; ".join(found), text))
        if len(text or "") > LONGEST - 200:
            raise GitHubError("this text is too long to post: {:,} characters".format(len(text)))
    return texts


def post(github, report, owner, say=print):
    """Opens the issue, or brings it up to date, and comments when there is news."""
    title, description, comment = compose(report)
    head, at = report["since"]["head"]["commit"], report["read_at"]
    found = find(github)
    if (found["seen"] if found else None) != report["seen"]:
        raise GitHubError("the issue was brought up to date after this reading started; run the watch again")
    issues = "repos/{}/issues".format(github.repository)
    if found is None:
        labels = [label["name"] for label in github.pages("repos/{}/labels".format(github.repository))]
        if LABEL not in labels:
            github.ask("POST", "repos/{}/labels".format(github.repository), {
                "name": LABEL, "color": "FBCA04", "description": "The daily watch on the Office's corpus"})
        # It says the watch has read no further than the app's copy, until any comment is posted.
        found = github.ask("POST", issues, {
            "title": title, "labels": [LABEL], "assignees": [owner],
            "body": description + "\n\n" + mark(report["since"]["base"]["commit"], at)})
        say("Opened issue {}.".format(found["number"]))
        if owner not in [person["login"] for person in found["assignees"]]:
            raise GitHubError("GitHub didn't assign issue {} to {}, so its comments may not reach them".format(
                found["number"], owner))
    here = "{}/{}".format(issues, found["number"])
    if comment:
        # The title is the subject of the email, so it says the news before the comment goes out.
        if found["title"] != title or found["state"] != "open":
            github.ask("PATCH", here, {"title": title, "state": "open"})
        github.ask("POST", here + "/comments", {"body": comment + "\n\n" + mark(head, at)})
        say("Commented on issue {}.".format(found["number"]))
    github.ask("PATCH", here, {"title": title, "body": description + "\n\n" + mark(head, at)})
    say("Wrote issue {}'s description.".format(found["number"]))


def open_pulls(github=GitHub(OFFICE)):
    """The Office's open pull requests: each one's number and dates, and whether it is a draft.

    Nothing else of them is read here. Anybody can open one, so its words stay out of the issue.
    """
    return [{"number": int(pull["number"]), "opened": wording.DAY.match(pull["created_at"]).group(0),
             "updated": wording.DAY.match(pull["updated_at"]).group(0), "draft": bool(pull["draft"])}
            for pull in github.pages("repos/{}/pulls?state=open".format(github.repository))]
