# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Puts what the classifier found into words, as Markdown: the issue's title, its description, the
comment, and what `classify` prints.

Two rules hold for every text made here, and `problems` checks both before anything is posted:

- The Office's pull requests and commits are named in code spans alone, and nothing links to them
  (decision 706). GitHub would turn a bare one into a link, and the link into a notice on the
  Office's own page.
- A heading or a title from the corpus is text, whatever it holds. `plain` takes out what GitHub
  would act on: a mention, a number sign, a link, a tag.

Words from a pull request are never printed at all, since anybody can open one. It is described by
its number, its dates, its volumes' ids and what the classifier counted.
"""
from __future__ import annotations

import re
import unicodedata
from datetime import datetime, timezone

import compare
from compare import ADDED, CORRECTED, MISREAD, NEW, REMOVED, RENUMBERED, WITHDRAWN
from corpus import WASHINGTON

MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
          "October", "November", "December"]
RUNBOOK = "`Planning/New-Volume-Release-Plan.md`"
TOOL = "python3 tools/corpus-watch/corpus_watch.py"
#: How many lines a list of volumes or of pull requests takes before it counts the rest.
LISTED = 40
DAY = re.compile(r"\d{4}-\d\d-\d\d")
#: A kind that only a comment uses: documents added since the app's copy was made, and taken out
#: again. It takes the last reading, as well as the app's copy, to know that they were there.
BACK = "documents taken back out"


# --- pieces ----------------------------------------------------------------------------------

def count(number, noun):
    """`1 document`, `1,204 documents`."""
    return "{:,} {}{}".format(number, noun, "" if number == 1 else "s")


def series(items):
    """`a`, `a and b`, `a, b, and c`."""
    items = list(items)
    if len(items) < 3:
        return " and ".join(items)
    return ", ".join(items[:-1]) + ", and " + items[-1]


def day(value):
    """`2026-12-04` as December 4, 2026, and `2026-12` as December 2026. Anything else is given as it stands."""
    read = re.fullmatch(r"(\d{4})-(0[1-9]|1[0-2])(?:-(\d\d))?", value or "", re.ASCII)
    if not read:
        return plain(value or "")
    year, month, date = read.groups()
    return "{} {}{}".format(MONTHS[int(month) - 1], "{}, ".format(int(date)) if date else "", year)


def days(span):
    """A first and a last day: `October 1 to December 31, 1954`."""
    first, last = span
    if first == last:
        return day(first)
    if first[:4] == last[:4]:
        return "{} to {}".format(day(first).rsplit(",", 1)[0], day(last))
    return "{}, to {}".format(day(first), day(last))


def visible(text):
    """Text on one line, without the characters that can't be seen."""
    return " ".join("".join(" " if unicodedata.category(letter)[0] == "C" else letter for letter in str(text)).split())


def code(text):
    """A code span. GitHub shows two backticks with nothing between them as they stand, so it is never empty."""
    return "`{}`".format(visible(text).replace("`", "'") or "(blank)")


def plain(text, limit=150):
    """Words from the corpus, as they can be posted: in a code span, where GitHub would link any of them."""
    text = visible(text)
    if len(text) > limit:
        text = text[:limit].rsplit(" ", 1)[0].rstrip(" ,;:") + "…"
    escaped = re.sub(r"([\\`*_\[\]<>|~&$])", r"\\\1", text)
    return code(text) if problems(escaped) else escaped


def ids(names, shown=6):
    """Ids in code spans, with three or more in a row as the first and the last: `d1`, `d4` to `d9`."""
    runs, follows = [], None
    for name in names:
        at = re.fullmatch(r"(.*?)(\d+)", name)
        here = (at.group(1), int(at.group(2))) if at else None
        if here and here == follows:
            runs[-1].append(name)
        else:
            runs.append([name])
        follows = (here[0], here[1] + 1) if here else None
    runs = [part for run in runs for part in ([run] if len(run) > 2 else [[name] for name in run])]
    spans = [code(run[0]) if len(run) == 1 else "{} to {}".format(code(run[0]), code(run[-1])) for run in runs[:shown]]
    rest = sum(len(run) for run in runs[shown:])
    return series(spans + (["{:,} more".format(rest)] if rest else []))


def short(commit):
    """A commit, as nine characters in a code span."""
    return code(commit[:9])


def moment(stamp):
    """`2026-12-13T22:51:07Z` as December 13, 2026, at 5:51 PM, Washington time."""
    here = datetime.strptime(stamp, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc).astimezone(WASHINGTON)
    return "{}, at {}:{:02d} {}, Washington time".format(
        day(here.date().isoformat()), here.hour % 12 or 12, here.minute, "AM" if here.hour < 12 else "PM")


# --- the check -------------------------------------------------------------------------------

#: What comes before a character with no backslash of its own. Two backslashes are one, escaped.
LIVE = r"(?<!\\)(?:\\\\)*"
#: What a text may not hold outside a code span, and what each is.
FORBIDDEN = [
    (re.compile(r"\w*#\w+"), "a number sign, which GitHub can link"),
    (re.compile(r"\bGH-\d+", re.IGNORECASE), "an issue's number"),
    (re.compile(r"\bpull(?:\s+request)?s?\W{0,3}\d+", re.IGNORECASE), "a pull request's number"),
    (re.compile(r"://|\bwww\.|\bgithub\.com|\]\(|\]\s*:", re.IGNORECASE), "a link"),
    (re.compile(r"@\w"), "a mention"),
    (re.compile(r"\b(?=[a-f]*\d)[0-9a-f]{7,40}\b"), "a commit"),
    (re.compile(LIVE + "<"), "a tag"),
    (re.compile(LIVE + r"&#?\w+;"), "an entity, which GitHub reads as the character it names"),
    (re.compile(LIVE + "`"), "a code span that isn't closed"),
]


def problems(text):
    """What in a text breaks the rules at the head of this file, as a list. An empty list is a pass."""
    text = re.sub(r"^```.*?^```$", "", text, flags=re.DOTALL | re.MULTILINE)
    text = re.sub(LIVE + r"`[^`\n]+`", "", text)
    text = re.sub(r"^<!-- corpus-watch  -->$", "", text, flags=re.MULTILINE)
    return ["{}: {!r}".format(why, found.group(0)) for rule, why in FORBIDDEN for found in rule.finditer(text)]


# --- one volume ------------------------------------------------------------------------------

def name_of(volume):
    """A volume's title and id."""
    title = plain(volume["title"], 220)
    return "{} ({})".format("*{}*".format(title) if title and not title.startswith("`") else title,
                            code(volume["volume"])) if title else code(volume["volume"])


def unreadable(volume):
    """Whether the new file can't be read at all, so that nothing it holds is known."""
    return any(each["why"] == "unreadable" for each in volume.get("misread", ()))


def landed(volume, what="file"):
    """When a change landed, and in which commit."""
    if not volume.get("landed"):
        return ""
    return "The {} landed on {}, in commit {}.".format(
        what, day(volume["landed"]["day"]), short(volume["landed"]["commit"]))


def dated(volume, chapters):
    """The Office's own date, from the header, as a sentence."""
    if NEW in volume["kinds"]:
        if volume["date"]:
            return "The Office’s date for it is {}.".format(day(volume["date"]))
        return "Its header gives no date" + (" but the year {}.".format(plain(volume["year"])) if volume["year"] else ".")
    given = sorted({chapter["date"] for chapter in chapters if chapter["date"]})
    if not given:
        return "Its header gives no date for the new documents."
    return "The Office’s date for them is {}.".format(series(day(value) for value in given))


def release_day(volume):
    """The Office's date, when it is still ahead of the day the file landed, or None."""
    given = [volume["date"]] if NEW in volume["kinds"] else [each["date"] for each in volume.get("chapters", ())]
    ahead = [value for value in given if value and volume.get("landed") and value > volume["landed"]["day"]]
    return max(ahead, default=None)


def others(volume):
    """What happened to the documents that were there before and still are, as a sentence."""
    rest = volume["documents"][0] - len(volume["removed"]) - len(volume["renumbered"])
    if not rest:
        return ""
    words, markup = len(volume["reworded"]), len(volume["remarked"])
    which = "other " if volume["added"] or volume["removed"] or volume["renumbered"] else ""
    if not words and not markup:
        return "The {}{} as {}.".format(which, count(rest, "document") + (" is" if rest == 1 else " are"),
                                        "it was" if rest == 1 else "they were")
    changed = ["{:,} {} {}".format(number, "has" if number == 1 else "have", what) for number, what in (
        (words, "new text"), (markup, "new markup or spacing alone")) if number]
    return "Of the {}{}, {}.".format(which, count(rest, "document"), ", and ".join(changed))


def around(volume):
    """What changed outside the documents, as a sentence."""
    parts = []
    if volume.get("outside"):
        parts.append("{} outside the documents".format(volume["outside"]))
    if volume.get("divisions"):
        parts.append("the dates of {}".format(count(len(volume["divisions"]), "division")))
    if volume.get("header"):
        parts.append("the header")
    return "The Office also changed {}.".format(", and ".join(parts)) if parts else ""


def reasons(volume):
    """Why the app may misread a volume, one sentence for each reason."""
    said = {
        "unreadable": lambda what: "The new file can’t be read: {}.".format(plain(what[0])),
        "unnamed": lambda what: "It has {} with no id.".format(count(len(what), "document")),
        "repeated": lambda what: "More than one division has the id {}.".format(ids(what)),
        "nested": lambda what: "It has {} inside another document: {}.".format(count(len(what), "document"), ids(what)),
        "kind": lambda what: "It has {} that no volume had when the app’s copy was made: {}.".format(
            "a kind of division" if len(what) == 1 else "kinds of division", series(code(each) for each in what[:6])),
        "element": lambda what: "Its text has {} that no volume had when the app’s copy was made: {}.".format(
            "an element" if len(what) == 1 else "elements", series(code(each) for each in what[:6])),
    }
    return [said[each["why"]](each["what"]) for each in volume.get("misread", ())]


def facts(volume):
    """What changed in a volume, as the lines of a list."""
    kinds = volume["kinds"]
    chapters = volume.get("chapters", [])
    lines = []
    if WITHDRAWN in kinds:
        lines.append("It had {}.".format(count(volume["documents"][0], "document")))
        if volume.get("landed"):
            lines.append("The file was taken out on {}, in commit {}.".format(
                day(volume["landed"]["day"]), short(volume["landed"]["commit"])))
        return lines
    if NEW in kinds and not unreadable(volume):
        held = "It has {}".format(count(volume["documents"][1], "document"))
        if len(chapters) > 1:
            held += " in {}".format(count(len(chapters), "chapter"))
        if volume.get("days"):
            held += ", dated {}".format(days(volume["days"]))
        if 1 < len(chapters) <= 8:
            held += ": " + series("{} ({})".format(plain(each["heading"], 80) or code(each["id"]), ids(each["documents"], 2))
                                  for each in chapters)
        lines.append(held + ".")
        waiting = volume["pending"]
        if waiting["chapters"]:
            named = [plain(heading, 80) for heading in waiting["chapters"]]
            lines.append("Still to come {} {}, with {} held.".format(
                "is" if len(named) == 1 else "are",
                series(named[:12] + ([count(len(named) - 12, "more chapter")] if len(named) > 12 else [])),
                count(waiting["documents"], "document number")))
    lines.extend(reasons(volume))
    if volume.get("uncompared"):
        lines.append("Its documents couldn’t be compared with the ones before.")
    elif NEW not in kinds:
        if volume["added"]:
            many = len(volume["added"]) > 1
            line = "The new {} {}".format("documents are" if many else "document is", ids(volume["added"]))
            if volume["days"]:
                line += ", dated {}".format(days(volume["days"]))
            places = ["“{}” ({})".format(plain(each["heading"], 100), code(each["id"])) for each in chapters if each["id"]]
            if places:
                line += ". {} in {}".format("They are" if many else "It is", series(
                    places[:6] + ([count(len(places) - 6, "more chapter")] if len(places) > 6 else [])))
            lines.append(line + ".")
        if volume["renumbered"]:
            moves = ["{} is now {}".format(code(old), code(new)) for old, new in volume["renumbered"]]
            lines.append((series(moves) if len(moves) < 4 else "{}, {}, and so on, to {}, which {}".format(
                moves[0], moves[1], *moves[-1].split(" ", 1))) + ".")
        gone = [name for name in volume["removed"] if name not in volume["sections"]]
        if gone:
            lines.append("{} {} gone.".format(ids(gone), "is" if len(gone) == 1 else "are"))
        if volume["sections"]:
            lines.append("{} now, and no longer {}.".format(ids(volume["sections"]) + (
                " is a section" if len(volume["sections"]) == 1 else " are sections"),
                "a document" if len(volume["sections"]) == 1 else "documents"))
        before, after = volume["documents"]
        if before != after:
            lines.append("The volume has {} now, and had {:,}.".format(count(after, "document"), before))
        lines.append(others(volume))
        if volume["replaced"]:
            lines.append("Little of the old text is left in {}.".format(ids(volume["replaced"])))
        lines.append(around(volume))
    lines.append(" ".join(part for part in (
        landed(volume), dated(volume, chapters) if (NEW in kinds or ADDED in kinds) and not unreadable(volume) else "") if part))
    return [line for line in lines if line]


def lead(volume, kinds):
    """The news of a volume, as the sentence a comment opens with."""
    if NEW in kinds:
        return "The Office has published a volume the app doesn’t have."
    if WITHDRAWN in kinds:
        return "The Office has taken a volume back out."
    if ADDED in kinds:
        return "The Office has added {} to a published volume.".format(count(len(volume["added"]), "document"))
    if RENUMBERED in kinds:
        return "The Office has renumbered {} in a published volume.".format(count(len(volume["renumbered"]), "document"))
    if MISREAD in kinds:
        return "The app may misread a volume the Office has changed."
    if REMOVED in kinds or BACK in kinds:
        return "The Office has taken {} out of a published volume.".format(count(len(volume["removed"]), "document"))
    return "The Office has corrected a published volume."


def meaning(volume, in_app, kinds):
    """What a change means for a reader of the app, and what the app owes, as paragraphs.

    They are the plan of record's table for 1.1.1 (section 2, *What a change means*). `in_app` is
    whether the app's own copy has the volume, and `kinds` is what of the change is news.
    """
    said = []
    if WITHDRAWN in kinds:
        said.append("**For a reader of the app:** " + (
            "a copy they have downloaded stays as it is. The app stops offering the volume for download."
            if in_app else "nothing changes, since the app doesn’t have the volume."))
        said.append("**What the app owes:** any release that was waiting for this volume stops until the file is back.")
        return said
    ahead = release_day(volume)
    until = " It goes out no earlier than {}, the Office’s date.".format(day(ahead)) if ahead else ""
    if NEW in kinds:
        said.append("**For a reader of the app:** nothing yet. The app’s list of volumes is built in, so a new volume "
                    "waits for the app’s next version.")
        said.append("**What the app owes:** a release that adds it, starting now, by path B of {}.{}".format(RUNBOOK, until))
    elif not in_app:
        said.append("**For a reader of the app:** nothing yet. The app doesn’t have this volume, and the release that "
                    "adds it takes this in too.{}".format(until))
    elif ADDED in kinds:
        said.append("**For a reader of the app:** *Check for Corrections* offers the new file. Once they update the "
                    "volume, they can read the new documents, search them by word, cite them, and collect them. Until "
                    "the app’s next version, those documents have no place on the maps, no match by meaning, and no "
                    "subjects.")
        said.append("**What the app owes:** a release that takes them in, starting now, by path A of {}.{}".format(
            RUNBOOK, until))
    if RENUMBERED in kinds and in_app:
        said.append("**For a reader of the app:** research can end up on the wrong document. The app keeps notes, "
                    "highlights, and tags by a document’s number. After an update they stay with the number, which now "
                    "belongs to another document.")
        said.append("**What the app owes, at once:** a count of the research this could catch, for you to decide on. "
                    "The next release then takes the change in, by path A of {}.".format(RUNBOOK))
    if MISREAD in kinds:
        if in_app:
            said.append("**For a reader of the app:** the volume may be shown wrongly once they update it.")
        said.append("**What the app owes, at once:** the new file read with the app’s own parser, and a fix if the "
                    "parser gets it wrong.")
    if REMOVED in kinds and in_app and ADDED not in kinds:
        said.append("**For a reader of the app:** *Check for Corrections* offers the new file. After an update the "
                    "app keeps what they wrote on a document that went, and *After an Update* counts those documents.")
        said.append("**What the app owes:** a reading within a day, and path A of {} at the next release.".format(RUNBOOK))
    if BACK in kinds and ADDED not in kinds:
        said.append("**For a reader of the app:** only one who updated the volume while it had these documents will "
                    "notice. *Check for Corrections* offers them the new file. After an update the app keeps what they "
                    "wrote on a document that went, and *After an Update* counts those documents.")
        said.append("**What the app owes:** any release that was waiting only for these documents stops until they are back.")
    if not said:
        said.append("**For a reader of the app:** *Check for Corrections* offers the new file, and an update keeps their "
                    "notes, highlights, and tags.")
        said.append("**What the app owes:** a reading within a day. The next release takes the change in.")
    return said


def section(volume, in_app=True, kinds=None):
    """A volume's whole story: the news, the facts, and what they mean. `kinds` is what of it is
    news, when that isn't everything that changed."""
    kinds = kinds or volume["kinds"]
    return "\n\n".join(["**{}**".format(lead(volume, kinds)), name_of(volume),
                        "\n".join("- " + line for line in facts(volume)), *meaning(volume, in_app, kinds)])


def summary(volume):
    """What changed in a volume, in a few words."""
    kinds, parts = volume["kinds"], []
    if NEW in kinds:
        parts.append("a new volume" + ("" if unreadable(volume) else " of {}".format(count(volume["documents"][1], "document"))))
    if WITHDRAWN in kinds:
        parts.append("taken out")
    for key, done in (("added", "added"), ("renumbered", "renumbered"), ("removed", "removed")):
        if volume.get(key):
            parts.append("{} {}".format(count(len(volume[key]), "document"), done))
    if volume.get("reworded"):
        parts.append("new text in {}".format(count(len(volume["reworded"]), "document")))
    if volume.get("remarked"):
        parts.append("new markup or spacing alone in {}".format(count(len(volume["remarked"]), "document")))
    if volume.get("outside"):
        parts.append("new {} outside the documents".format(volume["outside"]))
    if volume.get("divisions"):
        parts.append("new dates on {}".format(count(len(volume["divisions"]), "division")))
    if volume.get("header"):
        parts.append("a changed header" if parts else "a changed header alone")
    if MISREAD in kinds:
        parts.append("and **the app may misread it**" if parts else "**the app may misread it**")
    return ", ".join(parts) or "comments or spacing alone"


# --- the issue -------------------------------------------------------------------------------

def arrived(volume):
    """What a change brought that the app has to answer, as {(kind, number or name)}: the new
    documents, the ones with a new number, and what the app may misread."""
    return {*((ADDED, name) for name in volume.get("added", ())),
            *((RENUMBERED, name) for _, name in volume.get("renumbered", ())),
            *((MISREAD, name) for each in volume.get("misread", ()) for name in each["what"])}


def noteworthy(report):
    """The volumes to comment on, as [(volume, whether the app's copy has it, the kinds of its news)].

    A comment is for what the Office publishes, and for what the app owes at once. It is also for
    what is taken out again, since the notice of it may have started a release. Everything else is
    in the description.

    It takes three versions of a file to say what is news: the app's copy, the last one read, and
    today's. News came since the last reading, and the app's copy lacks it. So a volume the app has,
    which was taken out and is back, isn't a new one.
    """
    lacking = {volume["volume"]: volume for volume in report["since"]["volumes"]}
    chosen = []
    for volume in report["news"]["volumes"]:
        kinds, whole = volume["kinds"], lacking.get(volume["volume"], {"kinds": []})
        in_app = NEW not in whole["kinds"]
        if WITHDRAWN in kinds:
            chosen.append((volume, WITHDRAWN in whole["kinds"], kinds))
        elif (NEW in kinds and in_app) or (volume.get("uncompared") and not unreadable(volume)):
            # The last reading had nothing to set beside this file: no file, or one that couldn't be
            # read. So the news is what the app's copy lacks.
            if arrived(whole) or not in_app:
                chosen.append((whole, in_app, whole["kinds"]))
        elif not in_app:
            if kinds != [CORRECTED]:
                chosen.append((volume, False, kinds))
        else:
            # Both give today's numbers, so what is in both is what came and the app's copy lacks.
            brought, lacked = arrived(volume), arrived(whole)
            names = {name for _, name in lacked}
            fresh = {(kind, name) for kind, name in brought if name in names}
            news = {kind for kind, _ in fresh}
            if not fresh <= lacked or fresh != {(kind, name) for kind, name in brought if kind in news}:
                # The app's copy has some of it already, or has it under another number, so the story
                # is told from that copy.
                chosen.append((whole, True, whole["kinds"]))
                continue
            if set(volume.get("removed", ())) - set(whole.get("removed", ())):
                news.add(BACK)
            if news:
                chosen.append((volume, True, news))
    return chosen


def comment(report):
    """The comment this reading calls for, or None."""
    chosen = noteworthy(report)
    if not chosen:
        return None
    parts = [section(*each) for each in chosen[:8]]
    if len(chosen) > 8:
        parts.append("The description lists {} too.".format(count(len(chosen) - 8, "more volume")))
    parts.append("To read the change in full:\n\n```bash\n{} classify {} {}\n```".format(
        TOOL, report["news"]["base"]["commit"][:9], report["news"]["head"]["commit"][:9]))
    return "\n\n".join(parts)


def title(report):
    """The issue's title, which is also the subject of the email a comment sends.

    So it names what today's comment is about, as well as what the app's copy lacks. A volume the
    Office published and took out again leaves the app's copy lacking nothing.
    """
    changes = [(volume["volume"], volume["kinds"]) for volume in report["since"]["volumes"]]
    changes += [(volume["volume"], kinds) for volume, _, kinds in noteworthy(report)]
    said = []

    def having(*wanted):
        return sorted({name for name, kinds in changes if set(wanted) & set(kinds)})

    def named(found, one, many):
        if len(found) == 1:
            said.append(one.format(found[0]))
        elif found:
            said.append(many.format(len(found)))

    named(having(NEW), "a new volume, {}", "{} new volumes")
    named(having(ADDED), "documents added to {}", "documents added to {} volumes")
    named(having(WITHDRAWN), "{} taken out", "{} volumes taken out")
    named(having(RENUMBERED), "documents renumbered in {}", "documents renumbered in {} volumes")
    named(having(MISREAD), "{} may be misread", "{} volumes may be misread")
    named(having(REMOVED, BACK), "documents removed from {}", "documents removed from {} volumes")
    if not said:
        named(having(CORRECTED), "a correction to {}", "corrections to {} volumes")
    return "Corpus watch: " + ("; ".join(said[:2]) + ("; and more" if len(said) > 2 else "") or
                               "the app’s copy is up to date")


def some(names, shown=12):
    """Ids in code spans, the first few by name and the rest by their number."""
    return series([code(name) for name in names[:shown]] + (
        ["{:,} more".format(len(names) - shown)] if len(names) > shown else []))


def together(changes):
    """Volumes with the same change, as [(ids, what changed)], from each one's id, change and dates.

    A count that ends the words is each volume's own: `new text in 1 document each`. With a count
    anywhere else, as in `47 documents added`, a volume stays on a line of its own. So does one the
    app may misread.
    """
    groups = {}
    for name, told, when in changes:
        counted = re.search(r"\d \w+$", told)
        alone = "misread" in told or (re.search(r"\d", told) and not counted)
        groups.setdefault((told, " each" if counted else "", when, name if alone else None), []).append(name)
    return [(names, told + (each if len(names) > 1 else "") + when) for (told, each, when, _), names in groups.items()]


def _volumes(report):
    """The description's list of what the app's copy lacks."""
    changes = []
    for volume in report["since"]["volumes"]:
        when = ". Landed {}.".format(day(volume["landed"]["day"])) if volume.get("landed") else "."
        ahead = release_day(volume)
        if ahead:
            when += " The Office’s date is {}.".format(day(ahead))
        changes.append((volume["volume"], summary(volume), when))
    groups = together(changes)
    left = sum(len(names) for names, _ in groups[LISTED:])
    return ["- {}: {}".format(some(names), told) for names, told in groups[:LISTED]] + (
        ["- {}, each with a change of its own.".format(count(left, "more volume"))] if left else [])


def _pulls(pulls):
    """The description's list of the Office's open pull requests that change volumes."""
    if pulls is None:
        return ["The Office’s open pull requests couldn’t be read this time."]
    failed = [pull for pull in pulls if pull.get("failed")]
    pulls = [pull for pull in pulls if not pull.get("failed")]
    if pulls:
        lines = ["The Office has {} that {} files under `volumes/`.".format(
            count(len(pulls), "open pull request"), "changes" if len(pulls) == 1 else "change"), ""]
    else:
        lines = ["None of the Office’s open pull requests changes a file under `volumes/`."]
    for pull in [pull for pull in pulls if pull["volumes"] is not None][:LISTED]:
        told = ["{}: {}".format(some(names, 3) if len(names) < 4 else count(len(names), "volume"), what)
                for names, what in together((volume["volume"], volume["summary"], "") for volume in pull["volumes"])]
        if pull["placeholders"]:
            told.append(count(pull["placeholders"], "placeholder"))
        lines.append("- {}, opened {}. {}.".format(code(pull["number"]), day(pull["opened"]), "; ".join(told)))
    left = series(code(pull["number"]) for pull in pulls if pull["volumes"] is None)
    if left:
        lines.append("- Not read, because each is a draft or hasn’t been touched for a year: {}.".format(left))
    if failed:
        lines += ["", "{} couldn’t be read.".format(series(code(pull["number"]) for pull in failed))]
    return lines


def description(report):
    """The issue's description. It is written again at every reading."""
    since, app = report["since"], report["app"]
    volumes = since["volumes"]
    if volumes:
        opening = "**The Office has changed {} since the app’s copy was made.**".format(count(len(volumes), "volume"))
    else:
        opening = "**The app’s copy of the corpus has every change the Office has made to a volume.**"
    head, base = ("{}, of {}".format(short(each["commit"]), day(each["day"])) for each in (since["head"], since["base"]))
    lines = [opening, "", "Checked on {}. {}".format(moment(report["read_at"]), (
        "The app’s copy was made at {}, and the Office’s `master` is still there." if head == base else
        "The app’s copy was made at {}, and the Office’s `master` is now at {}.").format(base, head))]
    if volumes:
        lines += ["", "### What the app’s copy lacks", "", *_volumes(report), "", "To read them in full:", "",
                  "```bash", "{} classify {} {}".format(TOOL, since["base"]["commit"][:9], since["head"]["commit"][:9]), "```"]
    if since["placeholders"]:
        lines += ["", "The placeholders of {} changed too, which the app doesn’t read.".format(
            count(len(since["placeholders"]), "planned volume"))]
    lines += ["", "### On its way", "", *_pulls(report["pulls"])]
    if report["people"]:
        newer = report["people"] > app["people"]
        lines += ["", "The Office’s people registry {} on {}, and the app’s copy of it was made on {}.".format(
            "has changed since the app’s copy. It last changed" if newer else "last changed", day(report["people"]),
            day(app["people"]))]
    lines += [
        "",
        "### How this works",
        "",
        "A workflow in this repository, `corpus-watch.yml`, reads the Office’s files once a day and writes this "
        "description again. It adds a comment only when the Office publishes a volume or documents, takes them out "
        "again, or changes something the app has to answer at once. Corrections are listed here without a comment. "
        "**If the date above is more than three days old, the watch has stopped.**",
        "",
        "It doesn’t follow the Office’s subject export.",
    ]
    return "\n".join(lines)


# --- the terminal ----------------------------------------------------------------------------

def classification(result):
    """What `classify` prints: every volume that changed, with the whole story of each."""
    base, head = result["base"], result["head"]
    volumes = result["volumes"]
    changed = [count(len(found), noun) for found, noun in ((volumes, "volume"), (result["placeholders"], "placeholder")) if found]
    lines = ["The Office’s corpus from {} ({}) to {} ({}): {} changed.".format(
        short(base["commit"]), day(base["day"]), short(head["commit"]), day(head["day"]),
        series(changed) or "nothing under `volumes/`")]
    if result["markup_from"] is None:
        lines.append("New markup wasn’t looked for, since no list of known markup was given.")
    elif result["markup_from"] != base["commit"]:
        lines.append("New markup is judged against the volumes at {}, which isn’t the first of these commits.".format(
            short(result["markup_from"])))
    corrected = [volume for volume in volumes if volume["kinds"] == [CORRECTED]]
    for volume in volumes:
        if volume not in corrected:
            lines += ["", "## {}: {}".format(volume["volume"], ", ".join(volume["kinds"])), "", section(volume), "",
                      *details(volume)]
    if corrected:
        lines += ["", "## Corrected: {}".format(count(len(corrected), "volume")), "", "\n\n".join(meaning(corrected[0], True, [CORRECTED]))]
        for volume in corrected:
            lines += ["", name_of(volume), "", *("- " + line for line in facts(volume)), *details(volume)]
    if result["others"]:
        lines += ["", "Other files under `volumes/`: {}.".format(series(code(path) for path in result["others"][:12]))]
    return "\n".join(lines)


def details(volume):
    """The numbers a release works from: sizes, ids, header entries, and the commits that touched it."""
    before, after = volume["size"]
    lines = ["Size: {} bytes before, {} now.".format(*("{:,}".format(size) if size is not None else "none" for size in (before, after)))]
    for key, label in (("reworded", "New text"), ("remarked", "New markup or spacing alone"), ("redated", "New dates"),
                       ("regrouped", "In another division now"), ("divisions", "Divisions with new dates")):
        if volume.get(key):
            lines.append("{}: {}.".format(label, ids(volume[key], 12)))
    for name, old, new in volume.get("entries", ()):
        lines.append("Header entry {}: {} before, {} now.".format(code(name), *(
            code(" ".join("{}={}".format(*pair) for pair in entry.items())) if entry else "none" for entry in (old, new))))
    if volume.get("steps"):
        lines.append("Commits: {}.".format(series("{} ({})".format(short(commit), day(when)) for commit, when in volume["steps"])))
    return ["- " + line for line in lines]
