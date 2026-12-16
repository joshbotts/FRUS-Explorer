#!/usr/bin/env python3
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Self-test for tools/corpus-watch. It needs Python and git, and neither the corpus nor a network.

    python3 tools/corpus-watch/selftest.py
    python3 tools/corpus-watch/selftest.py --corpus ~/Development/frus

The first is what CI and `Scripts/check_repo_hygiene.py` run. It writes small volumes of its own, and
checks:

- the reading of a file, and each kind of change the plan's table names, each with a control one
  step away that must not be taken for it;
- that no text the watch can post names one of the Office's pull requests or commits outside a code
  span, links anywhere, or mentions anybody, whatever the corpus's own headings say;
- what gets a comment, and what the comment says, for every three versions of a volume: the one the
  app has, the one last read, and today's;
- the git side, over a repository made for the test and a blobless clone of it;
- the issue, against a stand-in for GitHub: one issue, one comment for each piece of news, and none
  lost or repeated when a run stops halfway;
- the workflow's three commands over that repository's history, one evening after another;
- the workflow: its commands are ones the tool takes, and only the job that posts can write, to
  issues alone.

The second also reads the Office's real history in a full clone, where the answers are known. It
takes about two minutes.

Prints the number of checks, and exits 1 on the first failure.
"""
from __future__ import annotations

import argparse
import contextlib
import copy
import functools
import io
import json
import os
import pathlib
import random
import re
import shlex
import subprocess
import sys
import tempfile
import types
from xml.sax.saxutils import escape

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compare  # noqa: E402
import corpus  # noqa: E402
import corpus_watch  # noqa: E402
import issue  # noqa: E402
import tei  # noqa: E402
import wording  # noqa: E402
from compare import ADDED, CORRECTED, MISREAD, NEW, PLACEHOLDER, REMOVED, RENUMBERED, WITHDRAWN  # noqa: E402

CHECKS = 0
ROOT = corpus_watch.HERE.parent.parent


def check(condition, message):
    global CHECKS
    CHECKS += 1
    if not condition:
        sys.exit("FAILED (check {}): {}".format(CHECKS, message))


def equal(found, wanted, message):
    check(found == wanted, "{}: wanted {!r}, found {!r}".format(message, wanted, found))


def raises(kind, action, message):
    try:
        action()
    except kind as error:
        check(True, message)
        return str(error)
    check(False, message + " (nothing was raised)")


# --- volumes made for the test -----------------------------------------------------------------

SYLLABLES = "ba ce di fo gu ka le mi no pu ra se ti vo wu ya ze".split()


@functools.lru_cache(maxsize=None)
def prose(seed, length=120):
    """Words no other seed gives, the same at every run."""
    chance = random.Random(seed)
    return " ".join("".join(chance.choice(SYLLABLES) for _ in range(chance.randint(2, 4))) for _ in range(length))


def document(number, *, id=None, text=None, printed=None, day="1981-02-05", attributes="", inside="", head=None):
    """One document's `div`, numbered in its heading as a modern volume's is."""
    return (
        '<div type="document" subtype="historical-document" n="{n}" xml:id="{id}" frus:doc-dateTime-min="{day}T10:00:00-05:00" '
        'frus:doc-dateTime-max="{day}T10:00:00-05:00"{more}><head>{head}</head><p>{text}</p>{inside}</div>\n'
    ).format(n=number, id=id or "d{}".format(number), day=day, more=attributes, inside=inside, text=text or prose(number),
             head=head or "{}. Telegram From the Embassy in {}".format(printed or number, prose(-int(re.sub(r"\D", "", str(number))), 2)))


def chapter(name, heading, documents, kind='type="chapter"'):
    return '<div {} xml:id="{}"><head>{}</head>\n{}</div>\n'.format(kind, name, heading, "".join(documents))


def pending(name, heading, numbers):
    """A chapter that is still being cleared, as the Office writes one."""
    return chapter(name, heading, ['<div type="document-pending" subtype="historical-document" xml:id="d{0}"><head>Document {0}</head></div>\n'
                                   .format(number) for number in numbers], 'type="chapter-pending"')


def volume(*chapters, name="frus1981-88v99", front="<p>Preface.</p>", header="", title="A Volume Made for a Test"):
    """A whole file. Twenty documents and more take it past the size of a placeholder."""
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n<TEI xmlns="http://www.tei-c.org/ns/1.0" '
        'xmlns:frus="http://history.state.gov/frus/ns/1.0" xml:id="{name}"><teiHeader><fileDesc><titleStmt>'
        '<title type="complete">{title}</title></titleStmt><publicationStmt><date type="publication-date">2026</date>'
        '</publicationStmt></fileDesc><revisionDesc status="published"><change corresp="#{name}" status="published" '
        'when="2026-09-18"/>{header}</revisionDesc></teiHeader><text><front><div type="section" subtype="preface" '
        'xml:id="preface"><head>Preface</head>{front}</div></front><body>\n{body}</body></text></TEI>\n'
    ).format(name=name, title=title, header=header, front=front, body="".join(chapters)).encode()


def plain_documents(first, last):
    return [document(number) for number in range(first, last + 1)]


BASE = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 24)))
#: What the app has met: everything in BASE, and what a pending chapter is made of.
KNOWN = {"commit": "0" * 40, "divisions": ["section/preface", "chapter", "chapter-pending", "document/historical-document",
                                           "document-pending/historical-document"],
         "elements": ["text", "front", "body", "head", "p", "pb", "date", "note", "hi", "ref"]}


def change(old, new, known=None):
    """`compare` over two files' bytes, with the arithmetic every answer has to satisfy."""
    found = compare.compare_files("frus1981-88v99", old, new, known or KNOWN)
    if "added" in found:
        before, after = found["documents"]
        equal(before - len(found["removed"]) + len(found["added"]), after, "the documents add up")
        check(not set(found["reworded"]) & set(found["remarked"]), "a document is in one list of corrections")
    check_text(found)
    return found


def check_text(found):
    """No text about a change may break the rules of posting."""
    if found["kinds"] == [PLACEHOLDER]:
        return
    for in_app, kinds in ((True, None), (False, None), *(((True, [wording.BACK]),) if found.get("removed") else ())):
        text = wording.section(found, in_app, kinds) + "\n" + wording.summary(found) + "\n" + "\n".join(wording.details(found))
        equal(wording.problems(text), [], "nothing forbidden in:\n" + text)
        check("{}" not in text and "None" not in text, "every blank is filled in:\n" + text)


def test_reading():
    check(len(BASE) > tei.VOLUME_BYTES, "the test's volume is long enough to be one: {:,} bytes".format(len(BASE)))
    read = tei.Volume("frus1981-88v99", BASE)
    equal((len(read.documents), list(read.divisions)), (24, ["preface", "ch1", "ch2"]), "documents and divisions")
    equal((read.title, read.status, read.date_of("frus1981-88v99"), read.year),
          ("A Volume Made for a Test", "published", "2026-09-18", "2026"), "the header")
    equal(read.documents["d13"].path, ("ch2",), "a document knows its chapter")

    # A new file's complete title can stop at the years, as that of frus1981-88v38 first did.
    own = '<title type="volume-number">Volume XXXVIII</title>\n<title type="volume">International\n  Debt</title></titleStmt>'.encode()
    for complete, wanted in (("Foreign Relations, 1981–1988", "Foreign Relations, 1981–1988, Volume XXXVIII, International Debt"),
                             ("Foreign Relations, Volume XXXVIII", "Foreign Relations, Volume XXXVIII"),
                             ("Foreign Relations, International Debt", "Foreign Relations, International Debt"),
                             ("", "Volume XXXVIII, International Debt")):
        made = volume(chapter("ch1", "Ecuador", plain_documents(1, 2)), title=complete).replace(b"</titleStmt>", own).replace(
            b"</fileDesc>", b'<sourceDesc><bibl><title type="volume">The Book It Was Set From</title></bibl></sourceDesc></fileDesc>')
        equal(tei.Volume("frus1981-88v99", made).title, wanted, "a volume whose complete title is {!r}".format(complete))

    # The number a heading opens with, in the corpus's own forms, and a heading that opens with none.
    for heading, rest in (("123. Telegram", "Telegram"), ("No. 946The Ambassador", "The Ambassador"), ("[12] Note", "Note"),
                          ("342a. Mr. Adams", "Mr. Adams"), ("No. 7.", ""), ("Count Meysenbug", "Count Meysenbug")):
        equal(tei.PRINTED_NUMBER.sub("", heading, count=1), rest, "the printed number of {!r}".format(heading))

    # frus1961-63v11 d39: printed October 22, 1962, and stored as an instant of the 21st.
    instant = "1962-10-21T23:17:00-05:00"
    equal(tei.printed_day(instant, ["1962-10-22T00:17:00-04:00"]), "1962-10-22", "a document's own date names its day")
    equal(tei.printed_day(instant, ["1962-10-22T09:00:00-04:00"]), "1962-10-21", "another instant doesn't")
    equal(tei.printed_day(instant, ["1962-10-22", "1962-10-21T23:17:00"]), "1962-10-21", "nor a day, nor a time with no offset")
    equal(tei.printed_day(None, []), "", "a document with no date")

    noted = document(1, head='1. Telegram<note n="1">Source: a file.</note> From Quito')
    equal(tei.Volume("v", volume(chapter("ch1", "Ecuador", [noted]))).documents["d1"].heading, "1. Telegram From Quito",
          "a heading leaves its footnote out")

    # A document inside a document is one of its own, and the outer one's text leaves it out (frus1902app1).
    nested = tei.Volume("v", volume(chapter("ch1", "Claims", [document(1, inside=document(2) + document(3)), document(4)])))
    equal(list(nested.documents), ["d1", "d2", "d3", "d4"], "nested documents are read, in the file's order")
    check(prose(2) not in nested.documents["d1"].text and prose(1) in nested.documents["d1"].text, "the outer text is its own")
    equal(nested.faults, {"nested": ["d2", "d3"]}, "and they are a fault")


def test_corrections():
    def edited(old, new, count=1):
        check(old.encode() in BASE, "the fixture holds {!r}".format(old[:40]))
        return BASE.replace(old.encode(), new.encode(), count)

    words = prose(5)
    found = change(BASE, edited(words, words.replace(words.split()[3], "corrected", 1)))
    equal((found["kinds"], found["reworded"], found["remarked"]), ([CORRECTED], ["d5"], []), "one document's words")
    equal((found["outside"], found["header"], found["replaced"]), (None, False, []), "and nothing else")

    found = change(BASE, edited("<p>" + words, "<p><hi>" + words.split()[0] + "</hi>" + words[len(words.split()[0]):]))
    equal((found["kinds"], found["reworded"], found["remarked"]), ([CORRECTED], [], ["d5"]), "markup alone")
    found = change(BASE, edited(words, words.replace(" ", "", 1)))
    equal((found["reworded"], found["remarked"]), ([], ["d5"]), "a space taken out is spacing, not words")
    found = change(BASE, edited(words, words.replace(" ", "\n        ", 1)))
    equal((found["kinds"], found["remarked"], wording.summary(found)), ([CORRECTED], [], "comments or spacing alone"),
          "a line wrapped in another place changes nothing")
    found = change(BASE, edited("<p>Preface.</p>", "<p>The preface.</p>"))
    equal((found["kinds"], found["outside"], found["reworded"]), ([CORRECTED], "text", []), "the front matter's text")
    found = change(BASE, edited("<p>Preface.</p>", '<p rend="center">Preface.</p>'))
    equal(found["outside"], "markup", "the front matter's markup")
    found = change(BASE, edited('<div type="document" subtype="historical-document" n="6"', '<pb n="9" xml:id="pg_9"/>'
                                '<div type="document" subtype="historical-document" n="6"'))
    equal((found["outside"], found["remarked"]), ("page breaks", []), "a page break between two documents")
    stray = '<div type="document" subtype="historical-document" n="{}"'.format
    found = change(BASE, edited(stray(6), "Stray." + stray(6)))
    equal((found["outside"], found["reworded"]), ("text", []), "words between two documents, in no element of their own")
    headless = volume('<div type="chapter" xml:id="ch1">{}</div>'.format("".join(plain_documents(1, 24))))
    found = change(headless, headless.replace(stray(2).encode(), b"Stray." + stray(2).encode()))
    equal((found["outside"], found["reworded"]), ("text", []), "or with nothing before them but a document")
    found = change(BASE, edited('<div type="chapter" xml:id="ch1"', '<div type="chapter" xml:id="ch1" frus:doc-dateTime-min="1981-01-01T00:00:00-05:00"'))
    equal((found["divisions"], found["outside"], wording.summary(found)), (["ch1"], None, "new dates on 1 division"), "a division's dates")
    found = change(BASE, edited('when="2026-09-18"', 'when="2026-09-25"'))
    equal((found["header"], found["entries"][0][0], wording.summary(found)), (True, "frus1981-88v99", "a changed header alone"), "the header")
    found = change(BASE, edited('when="2026-09-18"', 'when="2026-09-25"').replace(b"Preface.", b"A preface."))
    equal(wording.summary(found), "new text outside the documents, a changed header", "and something else with it")
    check("- The Office also changed the header and text outside the documents.\n" in wording.section(found), "and as a sentence")
    found = change(BASE, edited('when="2026-09-18"', 'when="2026-09-25"').replace(b"Preface.", b"A preface.").replace(
        b'<div type="chapter" xml:id="ch1"', b'<div type="chapter" xml:id="ch1" frus:doc-dateTime-min="1981-01-01T00:00:00-05:00"', 1))
    check("- The Office also changed the header, the dates of 1 division, and text outside the documents.\n" in wording.section(found),
          "with a division's dates too")
    # An older header has a note of the work done on the file, which is no division's entry.
    noted = edited("</revisionDesc>", '<change when="2014-05-02">Encoded.</change></revisionDesc>')
    equal((change(BASE, noted)["entries"], change(BASE, noted)["header"]), ([], True), "a note in the header")
    found = change(BASE, edited('n="5"', 'n="5a"'))
    equal((found["remarked"], found["renumbered"]), (["d5"], []), "a printed number alone moves no document")

    # A document that was withheld is released in its own place: corrected, and marked as replaced.
    stub = document(5, text="Not declassified.", head="5. Document 5")
    withheld = volume(chapter("ch1", "Ecuador", [*plain_documents(1, 4), stub, *plain_documents(6, 12)]),
                      chapter("ch2", "Peru", plain_documents(13, 24)))
    found = change(withheld, BASE)
    equal((found["kinds"], found["reworded"], found["replaced"]), ([CORRECTED], ["d5"], ["d5"]), "a withheld document released")


def test_added_and_removed():
    more = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", [
        *plain_documents(13, 24), document(25, day="1982-01-04"), document(26, day="1982-03-01")]))
    found = change(BASE, more)
    equal((found["kinds"], found["added"], found["documents"]), ([ADDED], ["d25", "d26"], [24, 26]), "documents at the end")
    equal((found["days"], [each["id"] for each in found["chapters"]], found["outside"]), (["1982-01-04", "1982-03-01"], ["ch2"], None),
          "their days and their chapter")
    found = change(BASE, more.replace(prose(3).encode(), prose(3).replace(" ", " and ", 1).encode()))
    equal((found["kinds"], found["added"], found["reworded"]), ([ADDED, CORRECTED], ["d25", "d26"], ["d3"]), "with a correction beside them")
    equal(change(more, BASE)["kinds"], [REMOVED], "and the other way round")
    equal(change(more, BASE)["removed"], ["d25", "d26"], "which names them")

    # The Office's way: a chapter that was pending is published, with the numbers it was holding.
    # tools/corpus-watch's reader is L128's rehearsal: frus1981-88v16, with Venezuela just added.
    waiting = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 24)),
                     pending("ch3", "Venezuela", range(25, 31)), header='<change corresp="#ch3" status="being-cleared" from="2022"/>')
    published = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 24)),
                       chapter("ch3", "Venezuela", plain_documents(25, 30)),
                       header='<change corresp="#ch3" status="published" when="2026-12-18"/>')
    found = change(waiting, published)
    equal((found["kinds"], found["added"], found["reworded"], found["remarked"]),
          ([ADDED], ["d{}".format(number) for number in range(25, 31)], [], []), "a pending chapter published")
    equal((found["chapters"][0]["heading"], found["chapters"][0]["date"], found["entries"][0][0]), ("Venezuela", "2026-12-18", "ch3"),
          "with its name and the Office's date")
    equal(found["pending"], {"chapters": [], "documents": 0}, "and nothing left pending")
    check("“Venezuela” (`ch3`)" in wording.section(found) and "December 18, 2026" in wording.section(found), "and the text says so")

    # The page breaks and the chapter's own dates move with the documents, and aren't news of their own.
    def dated(last, *documents):
        return volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", [*plain_documents(13, 24), *documents], (
            'type="chapter" frus:doc-dateTime-min="1981-02-05T10:00:00-05:00" frus:doc-dateTime-max="{}T10:00:00-05:00"').format(last)))
    found = change(dated("1981-02-05"), dated("1982-01-04", '<pb n="40" xml:id="pg_40"/>', document(25, day="1982-01-04")))
    equal((found["kinds"], found["outside"], found["divisions"], wording.summary(found)), ([ADDED], None, [], "1 document added"),
          "what moves with a document that is added")

    # A document deep in a volume is told by its chapter, or by the nearest division where there's no chapter.
    for kind, wanted in (("chapter", ("ch1", "Egypt")), ("section", ("sc1", "Cairo"))):
        old, new = (volume(chapter("comp1", "The Near East", [chapter("ch1", "Egypt", [
            chapter("sc1", "Cairo", plain_documents(1, last), 'type="subchapter"')], 'type="{}"'.format(kind))], 'type="compilation"'))
            for last in (24, 25))
        found = change(old, new)
        equal([(each["id"], each["heading"], each["documents"]) for each in found["chapters"]], [(*wanted, ["d25"])], "a document's chapter")

    # An editorial note that covers years doesn't stretch the days of the documents beside it.
    note = document(26, day="1982-03-01").replace('max="1982-03-01', 'max="1988-03-01')
    found = change(BASE, volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", [
        *plain_documents(13, 24), document(25, day="1982-01-04"), note])))
    equal(found["days"], ["1982-01-04", "1982-01-04"], "the days are those of the documents dated to one")

    # A document that becomes a section is gone as a document, and its id is still in the file.
    retyped = BASE.replace(b'<div type="document" subtype="historical-document" n="24"', b'<div type="section" subtype="historical-document" n="24"')
    found = change(BASE, retyped)
    equal((found["removed"], found["sections"]), (["d24"], ["d24"]), "a document made a section")
    check("is a section now" in wording.section(found), "and the text says so")


def test_renumbered():
    def numbered(order, printed=True):
        """A volume holding the texts in `order`, numbered from 1."""
        rows = [document(text, id="d{}".format(at), printed=at if printed else None, text=prose(text)) if printed else
                document(text, id="d{}".format(at), text=prose(text), head="Mr. Adams to Mr. {}".format(prose(-text, 2)))
                for at, text in enumerate(order, 1)]
        return volume(chapter("ch1", "Ecuador", rows))

    for printed in (True, False):
        before = numbered(range(1, 25), printed)
        # One document goes in at 10, and the fifteen after it move up by one.
        found = change(before, numbered([*range(1, 10), 99, *range(10, 25)], printed))
        equal((found["kinds"][:2], found["added"], len(found["renumbered"])), ([ADDED, RENUMBERED], ["d10"], 15), "one put in the middle")
        equal((found["renumbered"][0], found["renumbered"][-1]), (["d10", "d11"], ["d24", "d25"]), "which moves the ones after it")
        equal((found["reworded"], found["removed"]), ([], []), "and corrects none of them")
        # One goes out at 10.
        found = change(before, numbered([*range(1, 10), *range(11, 25)], printed))
        equal((found["kinds"], found["removed"], len(found["renumbered"])), ([RENUMBERED, REMOVED], ["d10"], 14), "one taken out")

    # As the Office did in frus1865p4: an id with a letter is made a number, and the rest follow.
    before = volume(chapter("ch1", "France", [document(text, id=name, text=prose(text), head="Mr. Adams to Mr. Seward")
                                              for text, name in enumerate(["d1", "d2", "d2a", *("d{}".format(n) for n in range(3, 23))], 1)]))
    after = volume(chapter("ch1", "France", [document(text, id="d{}".format(text), text=prose(text), head="Mr. Adams to Mr. Seward")
                                             for text in range(1, 24)]))
    found = change(before, after)
    equal((found["kinds"], len(found["renumbered"]), found["renumbered"][0], found["added"], found["removed"]),
          ([RENUMBERED], 21, ["d2a", "d3"], [], []), "a letter taken out of the numbering")

    # Renumbered and corrected at once: the words are much the same, and the id is another.
    def corrected(text):
        words = prose(text).split()
        words[7] = "corrected"
        return " ".join(words)
    rows = [document(text, id="d{}".format(at), printed=at, text=corrected(text) if text > 9 else prose(text))
            for at, text in enumerate([*range(1, 10), 99, *range(10, 25)], 1)]
    found = change(numbered(range(1, 25)), volume(chapter("ch1", "Ecuador", rows)))
    equal((found["added"], len(found["renumbered"]), found["removed"]), (["d10"], 15, []), "renumbered and corrected at once")

    # Two documents with the same words: a copy that is added isn't a document that moved.
    same = "Not found in Department files."
    twins = [document(1, text=same, head="1. Letter"), *plain_documents(2, 22)]
    found = change(volume(chapter("ch1", "Ecuador", twins)),
                   volume(chapter("ch1", "Ecuador", [*twins, document(23, text=same, head="23. Letter")])))
    equal((found["kinds"], found["added"], found["renumbered"]), ([ADDED], ["d23"], []), "a copy is new, not moved")

    # And a copy that goes in before its twin, when the printed numbers move and the ids don't.
    def letters(rows):
        """A volume of letters, from each one's id, printed number and text."""
        return volume(chapter("ch1", "Ecuador", [document(name[1:], id=name, text=text, head="{}. Letter".format(printed))
                                                 for name, printed, text in rows]))
    rows = [("d{}".format(number), number, prose(number)) for number in range(1, 25)]
    before = [*rows[:4], ("d5", 5, same), *rows[5:]]
    found = change(letters(before), letters([*rows[:4], ("d4a", 5, same), ("d5", 6, same), *rows[5:]]))
    equal((found["added"], found["renumbered"]), (["d4a"], []), "a copy put in before its twin")

    # Two twins that move both move in the file's order.
    before = [(name, printed, prose(99) if number in (10, 12) else text) for number, (name, printed, text) in enumerate(rows, 1)]
    moved = [text for _, _, text in before]
    moved[2:2] = [prose(98)]
    found = change(letters(before), letters([("d{}".format(at), at, text) for at, text in enumerate(moved, 1)]))
    check(["d10", "d11"] in found["renumbered"] and ["d12", "d13"] in found["renumbered"], "twins that move keep their order")

    # A document that quoted the next one in full is taken out, and the rest move up. The next one is
    # still itself, and not what is left of the one that went.
    quoted = [text for _, _, text in rows]
    quoted[4] += " " + quoted[5]
    found = change(letters([("d{}".format(at), at, text) for at, text in enumerate(quoted, 1)]),
                   letters([("d{}".format(at), at, text) for at, text in enumerate(quoted[:4] + quoted[5:], 1)]))
    equal((found["removed"], found["renumbered"][0], found["reworded"]), (["d5"], ["d6", "d5"], []), "the one that quoted it goes")

    # A document is corrected, and the longer one after it is joined to it. Its own number decides which it is.
    joined = corrected(5) + " " + prose(6, 200)
    found = change(letters([*rows[:5], ("d6", 6, prose(6, 200)), *rows[6:]]), letters([*rows[:4], ("d5", 5, joined), *rows[6:]]))
    equal((found["reworded"], found["removed"], found["renumbered"]), (["d5"], ["d6"], []), "two documents joined")

    # One document is split in two, with new numbers. Only one of the two can be the old one.
    found = change(letters([*rows[:4], ("d5", 5, prose(5) + " " + prose(105)), *rows[5:]]),
                   letters([*rows[:4], *rows[5:], ("d25", 25, prose(5)), ("d26", 26, prose(105))]))
    equal((found["renumbered"], found["added"], found["removed"]), ([["d5", "d25"]], ["d26"], []), "a document split in two")

    # Documents moved to another chapter keep their numbers, and nothing else is said of them.
    found = change(BASE, volume(chapter("ch1", "Ecuador", plain_documents(1, 10)), chapter("ch2", "Peru", plain_documents(11, 24))))
    equal((found["kinds"], found["regrouped"], found["renumbered"]), ([CORRECTED], ["d11", "d12"], []), "moved between chapters")


def test_whole_files():
    placeholder = volume(chapter("ch1", "Ecuador", [document(1, text="Planned.")]))
    check(len(placeholder) < tei.VOLUME_BYTES, "the placeholder is short")
    for old in (None, placeholder):
        found = change(old, BASE)
        equal((found["kinds"], found["documents"], found["date"]), ([NEW], [0, 24], "2026-09-18"), "a new volume")
        equal([each["heading"] for each in found["chapters"]], ["Ecuador", "Peru"], "and its chapters")
    for new in (None, placeholder):
        found = change(BASE, new)
        equal((found["kinds"], found["documents"]), ([WITHDRAWN], [24, 0]), "a volume taken out")
    equal(change(placeholder, placeholder + b"\n")["kinds"], [PLACEHOLDER], "a placeholder changed")
    equal(change(None, placeholder)["kinds"], [PLACEHOLDER], "a placeholder added")

    # The app's own line: a file of 20,000 bytes is a volume, and one of 19,999 is not.
    short = volume(chapter("ch1", "Ecuador", plain_documents(1, 4)))
    padded = [short + b"\n" * (size - len(short)) for size in (19_999, 20_000)]
    equal([change(None, each)["kinds"] for each in padded], [[PLACEHOLDER], [NEW]], "the size that makes a volume")

    found = change(None, volume(chapter("ch1", "Ecuador", plain_documents(1, 24)), pending("ch2", "Peru", range(25, 31))))
    equal(found["pending"], {"chapters": ["Peru"], "documents": 6}, "a chapter still to come")
    check("Still to come is Peru, with 6 document numbers held." in wording.section(found), "and the text says so")


def test_misreadings():
    def why(found):
        return {each["why"]: each["what"] for each in found.get("misread", ())}

    strange = BASE.replace(b'subtype="preface"', b'subtype="acknowledgements"')
    found = change(BASE, strange)
    equal((found["kinds"], why(found)), ([MISREAD], {"kind": ["section/acknowledgements"]}), "a kind of division no volume had")
    equal(wording.summary(found), "new markup outside the documents, and **the app may misread it**", "in a few words")
    equal(change(strange, strange + b"\n")["kinds"], [CORRECTED], "one the old file had is old news")
    met = {**KNOWN, "divisions": [*KNOWN["divisions"], "section/acknowledgements"]}
    equal(change(BASE, strange, met)["kinds"], [CORRECTED], "and one another volume had is no news")
    equal(why(change(BASE, BASE.replace(b"<p>Preface.</p>", b"<p><formula>x</formula></p>"))), {"element": ["formula"]}, "a new element")
    equal(why(change(BASE, BASE.replace(b'xml:id="d7"', b'xml:id="d6"', 1))), {"repeated": ["d6"]}, "an id used twice")
    twice = BASE.replace(b'xml:id="d7"', b'xml:id="d6"', 1)
    equal(change(twice, twice.replace(b"Preface.", b"A preface."))["kinds"], [CORRECTED], "and one that was used twice before")
    equal(list(why(change(BASE, BASE.replace(b' xml:id="d7"', b"", 1)))), ["unnamed"], "a document with no id")
    equal(why(change(BASE, volume(chapter("ch1", "Ecuador", [*plain_documents(1, 22), document(23, inside=document(24))])))),
          {"nested": ["d24"]}, "a document inside another")
    blank = document(23, inside=document(24).replace(' xml:id="d24"', ""))
    equal(why(change(BASE, volume(chapter("ch1", "Ecuador", [*plain_documents(1, 22), blank])))), {"nested": [""], "unnamed": [
        tei.Volume("v", BASE).documents["d24"].heading]}, "and one with no id there")
    found = change(None, strange)
    equal(found["kinds"], [NEW, MISREAD], "a new volume can be misread too")

    broken = BASE.replace(b"</body>", b"", 1)
    found = change(BASE, broken)
    equal((found["kinds"], list(why(found)), wording.summary(found)), ([MISREAD], ["unreadable"], "**the app may misread it**"),
          "a file that isn't well formed")
    check("- The new file can’t be read: it isn’t well-formed XML (" in wording.section(found), "and the text says so")
    found = change(broken, BASE)
    equal((found["kinds"], found["uncompared"]), ([CORRECTED], True), "and one that is mended has nothing to be compared with")
    for encoding in (b"nonesuch", b"utf-7"):
        found = change(BASE, BASE.replace(b'encoding="UTF-8"', b'encoding="' + encoding + b'"', 1))
        equal(list(why(found)), ["unreadable"], "nor can one in an encoding nothing reads")
    deep = volume(chapter("ch1", "Ecuador", plain_documents(1, 24)), front="<p>" + "<hi>" * 4000 + "deep" + "</hi>" * 4000 + "</p>")
    equal(list(why(change(BASE, deep))), ["unreadable"], "nor can one nested four thousand deep")


# --- the words -----------------------------------------------------------------------------------

#: Headings as they would be if the corpus meant harm. None is in it.
HOSTILE = [
    "See HistoryAtState/frus#479", "#479 and GH-479", "https://example.com/pull/479", "www.example.com", "@joshbotts",
    "<img src=x>", "[a link](//example.com)", "`code` and ``` more", "pull request 479", "commit e971439bc", "a | b | c",
    issue.mark("e" * 40, "2027-01-01T00:00:00Z"), "*bold* _under_ ~gone~ ^", "`" * 7, "#", "@", "&amp;#479", "Telegram " * 60,
    "`#479", "x` #479 `y", "Two lines" + chr(0x2028) + chr(0x202E) + "in one", "&num;479", "&commat;joshbotts", "$x$ and \\",
    "\\<img src=x>", "\\` #479",
]


def test_wording():
    equal(wording.ids(["d1", "d2", "d5", "d342a"]), "`d1`, `d2`, `d5`, and `d342a`", "ids one by one")
    equal(wording.ids(["d900", "d901", "d902"]), "`d900` to `d902`", "a run of ids")
    equal(wording.ids(["d{}".format(number) for number in range(1, 20, 2)], 3), "`d1`, `d3`, `d5`, and 7 more", "more than are shown")
    equal(wording.ids([""]), "`(blank)`", "an id that isn't there")
    equal(wording.days(["1954-10-01", "1954-12-31"]), "October 1 to December 31, 1954", "days in one year")
    equal(wording.days(["1988-03-18", "1991-11-20"]), "March 18, 1988, to November 20, 1991", "days in two")
    equal(wording.days(["1988-03-18", "1988-03-18"]), "March 18, 1988", "one day")
    equal((wording.day("2026-12"), wording.day("1986"), wording.day(None)), ("December 2026", "1986", ""), "less than a day")
    equal((wording.day("2026-13-01"), wording.day("soon"), wording.problems(wording.day("#479"))), ("2026-13-01", "soon", []), "what is no day")
    equal(wording.moment("2026-12-14T03:43:07Z"), "December 13, 2026, at 10:43 PM, Washington time", "a time, in winter")
    equal(wording.moment("2026-07-04T04:05:00Z"), "July 4, 2026, at 12:05 AM, Washington time", "a time, in summer")

    for text in ("frus#479", "#479", "HistoryAtState/frus#479", "gh-479", "pull request 479", "pulls/479", "e971439bc",
                 "f73acc5e6a19801cd14bf8f1266e07b96edfc094", "http://example.com", "www.example.com", "github.com/x/y", "@joshbotts",
                 "<b>", "<!-- hidden -->", "[text](//x)", "[text]: x", "an `open span", "`479` and frus#479", "`a` #1 `b`",
                 "a\\` #479 \\`b", "&num;479", "&#35;479", "&commat;joshbotts", "\\\\<b>", "\\\\&num;479", "\\\\\\\\` x"):
        check(wording.problems(text), "{!r} can't be posted".format(text))
    for text in ("`479`", "`HistoryAtState/frus`", "`e971439bc`", "1,204 documents", "acceded, effaced, and defaced", "In 1954 and 1986",
                 "```bash\npython3 x classify e971439bc f73acc5e6\n```", issue.mark("e" * 40, "2026-12-13T22:43:00Z"),
                 "\\<b>", "\\\\\\<b>", "\\&num;", "\\` x", "\\\\`#479`"):
        equal(wording.problems(text), [], "{!r} can".format(text))
    for text, wanted in (("Attachment #1", "`Attachment #1`"), ("Arms & Aid [1]", "Arms \\& Aid \\[1\\]"), ("", ""), ("a\\b", "a\\\\b"),
                         ("word " * 60, "word " * 29 + "word…")):
        equal(wording.plain(text), wanted, "{!r}, as it is printed".format(text[:20]))

    for words in HOSTILE:
        equal(wording.problems(wording.plain(words)), [], "{!r} made plain".format(words))
        for text in (wording.plain(words), wording.code(words)):
            check(not re.search(r"[^\S ]|[\u202a-\u202e\u2066-\u2069]", text), "{!r} made one line, read one way".format(words))
        check(not issue.marked(wording.plain(words)), "{!r} can't pass for the issue's own mark".format(words))
        heading = escape(words)
        old = volume(chapter("ch1", "Ecuador", plain_documents(1, 24)), title=heading)
        new = volume(chapter("ch1", "Ecuador", plain_documents(1, 24)), chapter("ch2", heading, plain_documents(25, 26)), title=heading)
        equal(change(old, new)["chapters"][0]["heading"], tei.one_line(words), "the heading is read as it stands")
        change(None, new)
        change(None, volume(chapter("ch1", heading, plain_documents(1, 24)), pending("ch2", heading, (25, 26)), title=heading))


# --- what is worth a comment ----------------------------------------------------------------------

def commit(letter):
    return (letter * 40)[:40]


def result(volumes, base="a", head="b", placeholders=()):
    """`classify`'s answer, as `read` puts it in a report."""
    for each in volumes:
        each.setdefault("landed", {"commit": commit(head), "day": "2026-10-09"})
        each.setdefault("steps", [[commit(head), "2026-10-09"]])
    volumes = sorted(volumes, key=lambda each: compare.ORDER.index(each["kinds"][0]))
    return {"base": {"commit": commit(base), "day": "2026-09-01"}, "head": {"commit": commit(head), "day": "2026-10-09"},
            "markup_from": KNOWN["commit"], "volumes": volumes, "placeholders": list(placeholders), "others": []}


def reading(since, news=None, seen=None, at="2026-10-09T22:43:00Z", pulls=()):
    """A report, as `read` writes it. Without `news`, nothing is new."""
    return {"read_at": at, "app": {"people": "2026-11-01"}, "since": since, "seen": seen, "news": news or result([]),
            "pulls": list(pulls), "people": "2025-03-06"}


def sample(kind):
    """A change of each kind."""
    more = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 26)))
    inserted = volume(chapter("ch1", "Ecuador", [document(text, id="d{}".format(at), printed=at) for at, text in
                                                 enumerate([1, 2, *range(4, 25)], 1)]))
    return change(*{
        NEW: (None, BASE), WITHDRAWN: (BASE, None), ADDED: (BASE, more), REMOVED: (more, BASE), RENUMBERED: (BASE, inserted),
        MISREAD: (BASE, BASE.replace(b'subtype="preface"', b'subtype="acknowledgements"')),
        CORRECTED: (BASE, BASE.replace(b"<p>Preface.</p>", b"<p>The preface.</p>")),
    }[kind])


def test_comments():
    for kind, wanted in ((NEW, True), (ADDED, True), (RENUMBERED, True), (MISREAD, True), (WITHDRAWN, True), (REMOVED, False), (CORRECTED, False)):
        since = result([sample(kind)])
        report = reading(since, since)
        check((wording.comment(report) is not None) == wanted, "{} {} a comment".format(kind, "gets" if wanted else "gets no"))
        for text in issue.compose(report):
            check("{}" not in (text or ""), "every blank is filled in")
        check("frus1981-88v99" in wording.title(report), "and the title names it")
    equal(wording.comment(reading(result([], placeholders=["frus1981-88v98"]), result([], placeholders=["frus1981-88v98"]))), None,
          "a placeholder gets no comment")
    equal(wording.title(reading(result([]))), "Corpus watch: the app’s copy is up to date", "a title with no news")
    equal(wording.comment(reading(result([sample(NEW)]))), None, "nothing new since the last reading, no comment")

    # The app's copy took the volume in before the watch read it.
    equal(wording.comment(reading(result([]), result([sample(NEW)]))), None, "what the app has isn't news")

    # Documents the app never had are taken out again, which the app's own copy can't show.
    taken = sample(REMOVED)
    whole = sample(CORRECTED)
    check(wording.comment(reading(result([whole]), result([taken]))), "documents taken out again get a comment")
    equal(wording.comment(reading(result([copy.deepcopy(taken)]), result([taken]))), None, "documents the app has, taken out, don't")
    back = reading(result([]), result([sample(WITHDRAWN)]))
    check("the app doesn’t have the volume" in wording.comment(back), "a volume taken out before the app had it")
    equal(wording.title(back), "Corpus watch: frus1981-88v99 taken out", "and the email's subject says so")
    equal(wording.title(reading(result([]))), "Corpus watch: the app’s copy is up to date", "until the next reading")
    equal(wording.title(reading(result([whole]), result([taken]))), "Corpus watch: documents removed from frus1981-88v99",
          "the same for documents")

    # A commit undone puts the file back as the app has it, and the notice that started a release is answered.
    undone = reading(result([]), result([taken]))
    text = wording.comment(undone) or ""
    equal(text.split("\n")[0], "**The Office has taken 2 documents out of a published volume.**", "documents taken out again, with nothing left")
    for wanted in ("`d25` and `d26` are gone.", "nothing changes, unless their copy of the volume has these documents.",
                   "any release that was waiting only for these documents stops until they are back."):
        check(wanted in text, "it says {!r}:\n{}".format(wanted, text))
    check("path A" not in text, "and asks for no release")
    equal(wording.title(undone), "Corpus watch: documents removed from frus1981-88v99", "and so does its title")

    # A volume the app has was taken out, and is back with a correction, or with more documents.
    equal(wording.comment(reading(result([whole]), result([sample(NEW)]))), None, "a volume that is back isn't a new one")
    text = wording.comment(reading(result([sample(ADDED)]), result([sample(NEW)]))) or ""
    check("The Office has added 2 documents" in text and "doesn’t have" not in text, "and what it brings is told from the app's copy")

    # Nothing is said of what a file holds while it can't be read. Once it can be, that is told.
    broken = reading(result([change(None, BASE[:-9])]))
    text = (wording.comment({**broken, "news": broken["since"]}) or "") + wording.description(broken)
    check("a volume the app doesn’t have" in text and "The new file can’t be read" in text, "a new volume that can't be read")
    check("0 documents" not in text and "no date" not in text and "`frus1981-88v99`: a new volume, and **the app" in text, "of which nothing more is known:\n" + text)
    text = wording.comment(reading(result([sample(NEW)]), result([change(BASE[:-9], BASE)]))) or ""
    check("a volume the app doesn’t have" in text and "It has 24 documents in 2 chapters" in text, "until it is mended")

    # A document was taken out, and is back under the next number.
    short, moved = (volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 23) + last))
                    for last in ([], [document(24, id="d25", printed=25)]))
    text = wording.comment(reading(result([change(BASE, moved)]), result([change(short, moved)]))) or ""
    check("The Office has renumbered 1 document" in text and "`d24` is now `d25`." in text, "a document that is back under another number")

    # More documents, in a volume the app doesn't have yet.
    text = wording.comment(reading(result([sample(NEW)]), result([sample(ADDED)]))) or ""
    check("the release that adds it takes this in too" in text and "*Check for Corrections*" not in text, "more of a volume the app lacks")

    # Two pieces of news on one evening make one comment.
    both = result([sample(NEW), {**sample(ADDED), "volume": "frus1969-76v98"}])
    text = wording.comment(reading(both, both))
    check(text.count("The Office has") == 2 and text.count("To read the change in full") == 1, "two volumes in one comment")
    equal(wording.title(reading(both, both)), "Corpus watch: a new volume, frus1981-88v99; documents added to frus1969-76v98",
          "and in one title")
    many = result([{**sample(NEW), "volume": "frus1969-76v{:02d}".format(number)} for number in range(12)])
    text = wording.comment(reading(many, many))
    equal(("4 more volumes" in text, text.count("The Office has published")), (True, 8), "and no more than eight")
    equal(wording.title(reading(many, many)), "Corpus watch: 12 new volumes", "which the title counts")
    three = result([sample(NEW), *({**sample(kind), "volume": "frus1969-76v9{}".format(at)} for at, kind in enumerate((ADDED, MISREAD)))])
    check(wording.title(reading(three)).endswith("documents added to frus1969-76v90; and more"), "two things are named, and no more")

    # The Office's date, ahead of the file and behind it.
    ahead = sample(NEW)
    ahead["landed"] = {"commit": commit("b"), "day": "2026-09-09"}
    check("no earlier than September 18, 2026" in wording.section(ahead), "a date still to come holds the release")
    check("no earlier than" not in wording.section({**ahead, "landed": {"commit": commit("b"), "day": "2026-10-09"}}), "one that has passed doesn't")


def test_news():
    """What is news, over every three versions of a volume: the app's copy, the last one read, and today's.

    What a comment owes the owner is worked out here from what each version holds, and from none of
    the tool's own comparisons.
    """
    def made(numbers, front="Preface.", kind="preface"):
        documents = [document(words, id="d{}".format(number), printed=number) for words, number in numbers.items()]
        return volume(*(chapter("ch{}".format(at), "Chapter {}".format(at), documents[at * 12 - 12:at * 12])
                        for at in range(1, 4) if documents[at * 12 - 12:]), front="<p>{}</p>".format(front)).replace(
                            b'subtype="preface"', 'subtype="{}"'.format(kind).encode())

    def plain(last):
        return {words: words for words in range(1, last + 1)}

    others = {words: words for words in plain(30) if words != 24}
    moved = {words: words + (words > 2) for words in plain(24)}
    # Each version's file, and the number every document has in it, by the document's words.
    versions = {
        "absent": (None, {}), "first": (made(plain(24)), plain(24)), "corrected": (made(plain(24), "The preface."), plain(24)),
        "more": (made(plain(30)), plain(30)), "more, corrected": (made(plain(30), "The preface."), plain(30)),
        "most": (made(plain(36)), plain(36)), "fewer": (made(plain(22)), plain(22)), "others": (made(others), others),
        "renumbered": (made(moved), moved), "odd": (made(plain(24), kind="acknowledgements"), plain(24)),
        "unreadable": (made(plain(24))[:-9], {})}
    says = {"add the volume": "a release that adds it, starting now", "add the documents": "a release that takes them in, starting now",
            "with the volume": "the release that adds it takes this in too", "count": "a count of the research",
            "read": "read with the app’s own parser", "shown wrongly": "may be shown wrongly once they update it",
            "stop, volume": "waiting for this volume stops", "stop, documents": "waiting only for these documents stops"}

    def owed(app, seen, now):
        """What a comment should say. With nothing to say, there is none."""
        had, read, holds = (versions[name][1] for name in (app, seen, now))
        if seen == now:
            return set()
        if now == "absent":
            return {"stop, volume"}
        odd = {"read"} if now == "unreadable" or (now == "odd" and "odd" not in (app, seen)) else set()
        if odd and app != "absent":
            odd.add("shown wrongly")
        if app == "absent":
            if seen in ("absent", "unreadable"):
                return {"add the volume"} | odd
            return {"with the volume"} | odd if odd or read != holds else set()
        # A document the app lacks is told again when its number changes, since a release needs the new one.
        came = any(words not in had and number != read.get(words) for words, number in holds.items())
        gone = now != "unreadable" and any(words not in had and words not in holds for words in read)
        counted = any(words in had and number not in (had[words], read.get(words)) for words, number in holds.items())
        return odd | ({"add the documents"} if came else {"stop, documents"} if gone else set()) | ({"count"} if counted else set())

    @functools.lru_cache(maxsize=None)
    def between(old, new, met):
        """`classify`'s answer for one version and another. `met` is whether the app's copy has the odd markup."""
        known = {**KNOWN, "divisions": KNOWN["divisions"] + ["section/acknowledgements"] * met}
        return result([change(versions[old][0], versions[new][0], known)] if old != new else [])

    evenings = told = 0
    for app in versions:
        if app == "unreadable":
            continue
        for seen in versions:
            for now in versions:
                had, read, holds = (versions[name][1] for name in (app, seen, now))
                # Two things the tool can't tell, where a renumbering meets another change. A document
                # that went is known by its number, so one with another number in the app's copy is taken
                # for one the app never had. And a number that has a new document's text is one document
                # to the tool, as it is to the app.
                if holds and any(had.get(words, number) != number for words, number in read.items() if words not in holds):
                    continue
                if {"others", "renumbered"} <= {app, seen, now}:
                    continue
                report = reading(between(app, now, app == "odd"), between(seen, now, app == "odd"))
                text, due = wording.comment(report), owed(app, seen, now)
                evenings, told = evenings + 1, told + bool(due)
                # What it says is owed, whether it says the app lacks the volume, whether the title names
                # it, and what in it breaks a rule of posting.
                equal(text and ({name for name, words in says.items() if words in text}, "he app doesn’t have" in text,
                                "frus1981-88v99" in wording.title(report), wording.problems(text)),
                      (due, app == "absent", True, []) if due else None,
                      "the app has {!r}, the last reading had {!r}, and now it is {!r}".format(app, seen, now))
    equal((evenings, told), (1140, 737), "the evenings, and the ones with news")

    # The app has 6 of the 12 documents that came since the last reading, so the comment counts the others.
    text = wording.comment(reading(between("more", "most", False), between("first", "most", False))) or ""
    check("The Office has added 6 documents" in text and "`d31` to `d36`" in text and "`d25`" not in text, "what the app has isn't counted")


def test_description():
    words = {"title": "Merge this, @joshbotts: HistoryAtState/frus#1", "user": "https://example.com"}
    pulls = [
        {"number": 479, "opened": "2026-12-06", "updated": "2026-12-06", "draft": False, "placeholders": 0, **words,
         "volumes": [{"volume": "frus1981-88v{:02d}".format(number), "summary": "new dates on 1 division"} for number in range(5)]},
        {"number": 467, "opened": "2026-09-24", "updated": "2026-09-24", "draft": False, "placeholders": 2, **words,
         "volumes": [{"volume": "frus1977-80v19", "summary": "new text in 1 document"}]},
        {"number": 999, "opened": "2026-10-01", "updated": "2026-10-01", "draft": False, "volumes": None, "failed": True, **words},
        {"number": 267, "opened": "2019-01-04", "updated": "2021-01-04", "draft": True, "volumes": None, **words}]
    report = reading(result([]), pulls=pulls)
    text = wording.description(report)
    for wanted in ("has 3 open pull requests that change files", "- `479`, opened December 6, 2026. 5 volumes: new dates on 1 division each.",
                   "`frus1977-80v19`: new text in 1 document; 2 placeholders.", "hasn’t been touched for a year: `267`.", "\n`999` couldn’t be read.",
                   "Checked on October 9, 2026, at 6:43 PM, Washington time.", "more than three days old, the watch has stopped"):
        check(wanted in text, "the description says {!r}:\n{}".format(wanted, text))
    check("joshbotts" not in text and "Merge this" not in text, "and prints no word of a pull request's")
    check("None of the Office’s open pull requests" in wording.description(reading(result([]))), "no pull requests")
    text = wording.description(reading(result([]), pulls=pulls[2:3]))
    check("None of the Office’s open pull requests" in text and "`999` couldn’t be read." in text, "none but one that couldn't be read")
    check("couldn’t be read this time" in wording.description({**report, "pulls": None}), "no list of them")

    # Volumes with the same change share a line, and a count in it is each one's own.
    equal(wording.together([("a", "new text in 1 document", "."), ("b", "2 documents added", "."), ("c", "new text in 1 document", "."),
                            ("d", "2 documents added", "."), ("e", "a changed header alone", "."), ("f", "a changed header alone", "."),
                            ("g", "a changed header alone", ". Landed."), ("h", "new text in 3 documents", "."),
                            ("i", "the app may misread it", "."), ("j", "the app may misread it", ".")]),
          [(["a", "c"], "new text in 1 document each."), (["b"], "2 documents added."), (["d"], "2 documents added."),
           (["e", "f"], "a changed header alone."), (["g"], "a changed header alone. Landed."), (["h"], "new text in 3 documents."),
           (["i"], "the app may misread it."), (["j"], "the app may misread it.")], "the same change")

    # The whole corpus changed at once, as on 2025-08-19, and the description still fits.
    corrected = sample(CORRECTED)
    everything = result([{**corrected, "volume": "frus1969-76v{:03d}".format(number)} for number in range(694)])
    title, text, comment = issue.compose(reading(everything, everything))
    equal((title, comment), ("Corpus watch: corrections to 694 volumes", None), "694 corrections")
    check("`frus1969-76v011`, and 682 more: new text outside the documents. Landed October 9, 2026." in text, "that are the same share a line")
    everything = result([{**corrected, "volume": "frus1969-76v{:03d}".format(number), "landed": {
        "commit": commit("b"), "day": "{}-01-01".format(1300 + number)}} for number in range(694)])
    text = wording.description(reading(everything))
    check("- 654 more volumes, each with a change of its own." in text and len(text) < 12_000, "and no more than forty lines")
    one = result([sample(NEW)])
    check("The Office’s date is" not in wording.description(reading(one)), "a date that has passed isn't given as one to wait for")


# --- git ------------------------------------------------------------------------------------------

def make_office(scratch):
    """A repository like the Office's, with what has happened there since 2024, and a blobless clone of it."""
    office = scratch / "office"
    (office / "volumes").mkdir(parents=True)

    def git(*arguments, when=None):
        stamp = {"GIT_AUTHOR_DATE": when, "GIT_COMMITTER_DATE": when} if when else {}
        done = subprocess.run(["git", "-C", str(office), "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                               "-c", "commit.gpgsign=false", *arguments], capture_output=True, check=True,
                              env={**os.environ, "GIT_CONFIG_GLOBAL": os.devnull, **stamp})
        return done.stdout.decode().strip()

    def put(files, when):
        for name, data in files.items():
            path = office / name
            if data is None:
                path.unlink()
            else:
                path.write_bytes(data)
        git("add", "--all")
        git("commit", "--quiet", "--message", "HistoryAtState/frus#1 $(touch planted)", when=when)
        return git("rev-parse", "HEAD")

    git("init", "--quiet", "--initial-branch=master")
    git("config", "uploadpack.allowFilter", "true")
    git("config", "uploadpack.allowAnySHA1InWant", "true")
    planned = volume(chapter("ch1", "Ecuador", [document(1, text="Planned.")]), name="frus1989-92v31")
    made = types.SimpleNamespace(directory=office, clone=scratch / "blobless.git")
    made.start = put({"volumes/frus1981-88v99.xml": BASE, "volumes/frus1989-92v31.xml": planned, "README.md": b"x"}, "2026-08-01T12:00:00+00:00")
    made.other = put({"README.md": b"y"}, "2026-08-02T12:00:00+00:00")

    # A volume lands, is taken out, and lands again (frus1981-88v38). The commits are made in UTC, at
    # an hour when Washington is still on the day before.
    landed = volume(chapter("ch1", "Start", plain_documents(1, 24)), name="frus1989-92v31")
    made.landed = put({"volumes/frus1989-92v31.xml": landed}, "2026-08-14T02:00:00+00:00")
    made.out = put({"volumes/frus1989-92v31.xml": planned}, "2026-08-16T12:00:00+00:00")
    made.again = put({"volumes/frus1989-92v31.xml": landed}, "2026-08-31T02:00:00+00:00")
    made.corrected = put({"volumes/frus1989-92v31.xml": landed.replace(b"Preface.", b"A preface."),
                          "volumes/frus1981-88v99.xml": BASE.replace(b"Preface.", b"The preface.")}, "2026-09-02T12:00:00+00:00")

    # Documents land on a branch, and reach master in a merge. The day is the merge's.
    git("checkout", "--quiet", "-b", "restore")
    more = volume(chapter("ch1", "Ecuador", plain_documents(1, 12)), chapter("ch2", "Peru", plain_documents(13, 26)))
    put({"volumes/frus1981-88v99.xml": more}, "2026-09-20T12:00:00+00:00")
    git("checkout", "--quiet", "master")
    made.odd = put({"README.md": b"z", "volumes/notes; touch planted.txt": b"n", "volumes/$(touch planted).xml": b"<x/>"},
                   "2026-09-25T12:00:00+00:00")
    git("merge", "--quiet", "--no-ff", "--message", "Merge pull request #471", "restore", when="2026-10-09T18:00:00+00:00")
    made.merged = git("rev-parse", "HEAD")
    made.last = put({"volumes/frus1981-88v99.xml": more.replace(b"Preface.", b"A preface.")}, "2026-10-12T12:00:00+00:00")

    # The documents are taken back out, on a branch of their own, and the file is the one it was at the start.
    git("checkout", "--quiet", "-b", "undone")
    made.undone = put({"volumes/frus1981-88v99.xml": BASE}, "2026-10-13T12:00:00+00:00")
    git("checkout", "--quiet", "master")

    # A pull request that left master before its last commit, with a planned volume's placeholder in it.
    git("checkout", "--quiet", "-b", "proposal", made.merged)
    put({"volumes/frus1981-88v99.xml": more.replace(prose(3).encode(), prose(333).encode()),
         "volumes/frus1989-92v32.xml": planned}, "2026-10-13T12:00:00+00:00")
    git("update-ref", "refs/pull/479/head", "proposal")
    # And one that changes no volume.
    git("checkout", "--quiet", "-B", "proposal", made.merged)
    put({"README.md": b"w"}, "2026-10-13T12:00:00+00:00")
    git("update-ref", "refs/pull/480/head", "proposal")
    git("checkout", "--quiet", "master")
    git("branch", "--quiet", "-D", "proposal")

    subprocess.run(["git", "clone", "--quiet", "--bare", "--no-tags", "--filter=blob:none", office.as_uri(), str(made.clone)],
                   check=True, capture_output=True)
    return made


def test_git(office, scratch):
    for directory, partial in ((office.directory, False), (office.clone, True)):
        clone = corpus.Corpus(directory)
        equal(clone.partial, partial, "a blobless clone is known for one")
        equal(clone.commit(office.start[:9]), office.start, "an abbreviated commit")
        for name in ("--help", "-h", "nothing", "master; touch planted", "$(touch planted)", "master@{0}", ""):
            raises(corpus.GitError, lambda: clone.commit(name), "{!r} names no commit".format(name))
        for ask in (lambda: clone.read("f" * 40), lambda: clone.sizes(["f" * 40])):
            raises(corpus.GitError, ask, "a file the clone lacks")
        equal(corpus.classify(clone, office.start, office.other)["volumes"], [], "a change outside volumes/")

        found = corpus.classify(clone, office.start, "master", KNOWN)
        told = {each["volume"]: each for each in found["volumes"]}
        equal([(each["volume"], each["kinds"]) for each in found["volumes"]],
              [("frus1989-92v31", [NEW]), ("frus1981-88v99", [ADDED])], "the volumes, most pressing first")
        equal(told["frus1989-92v31"]["landed"], {"commit": office.again, "day": "2026-08-30"},
              "a volume lands when it comes to stay, by Washington's day")
        equal(told["frus1981-88v99"]["landed"], {"commit": office.merged, "day": "2026-10-09"}, "documents land with the merge that brought them")
        equal((len(told["frus1989-92v31"]["steps"]), len(told["frus1981-88v99"]["steps"])), (4, 3), "every step that touched each file")
        equal((found["head"], found["placeholders"]), ({"commit": office.last, "day": "2026-10-12"}, []), "the head")
        equal(sorted(found["others"]), ["volumes/$(touch planted).xml", "volumes/notes; touch planted.txt"], "files that are no volume's")
        equal(corpus.classify(clone, office.again + "^1", office.again)["volumes"][0]["kinds"], [NEW], "one step of it")
        back = corpus.classify(clone, office.out + "^1", office.out)["volumes"][0]
        equal((back["kinds"], back["landed"]["day"]), ([WITHDRAWN], "2026-08-16"), "the day it was taken out")
        equal(corpus.vocabulary(clone, office.start)["divisions"], ["chapter", "document/historical-document", "section/preface"], "the markup at a commit")
        text = wording.classification(found)
        equal(wording.problems(text), [], "nothing forbidden in what classify prints")
    check(not list(scratch.rglob("planted")) and not pathlib.Path("planted").exists(), "nothing in a name or a message was run")

    whole = scratch / "whole.git"
    subprocess.run(["git", "clone", "--quiet", "--bare", office.directory.as_uri(), str(whole)], check=True, capture_output=True)
    raises(corpus.GitError, lambda: corpus.Corpus(whole).pull(479), "a pull request isn't fetched into anybody's own clone")
    clone = corpus.Corpus(office.clone)
    asked = {"number": 479, "opened": "2026-10-13", "updated": "2026-10-13", "draft": False}
    aside = io.StringIO()
    with contextlib.redirect_stderr(aside):
        listed = corpus_watch.on_its_way(clone, [asked, {**asked, "number": 480}, {**asked, "draft": True}, {**asked, "updated": "2025-01-01"},
                                                 {**asked, "number": 999}], office.last, KNOWN, "2026-10-14T22:43:00Z")
    check(aside.getvalue().startswith("Pull request `999` couldn't be read: GitError: git fetch: "), "the log says which couldn't be read")
    equal(listed[0], {**asked, "placeholders": 1, "volumes": [{"volume": "frus1981-88v99", "summary": "new text in 1 document"}]},
          "a pull request is read against the commit it left master at")
    equal([(each["volumes"], each.get("failed")) for each in listed[1:]], [(None, None), (None, None), (None, True)],
          "a draft, an old one, and one that isn't there are listed unread, and one that changes no volume isn't listed")


# --- the issue --------------------------------------------------------------------------------------

class StandIn(issue.GitHub):
    """A repository that keeps its issues in memory, and can be told to fail."""

    def __init__(self, assigns=True):
        super().__init__("example/app")
        self.issues, self.comments, self.labels, self.calls = [], [], [], []
        self.assigns, self.fails = assigns, None

    def write(self, login, number, body):
        self.comments.append({"issue": number, "user": {"login": login}, "body": body})

    def ask(self, method, path, content=None):
        path, _, query = path.partition("?")
        self.calls.append((method, path))
        if self.fails and method == self.fails[0] and re.search(self.fails[1], path):
            raise issue.GitHubError("the stand-in was told to fail")
        page = int((re.search(r"\bpage=(\d+)", query) or [0, 1])[1])
        part = slice((page - 1) * 100, page * 100)
        if path == "repos/example/app/labels":
            if method == "POST":
                if content["name"] in [each["name"] for each in self.labels]:
                    raise issue.GitHubError("gh: Validation Failed (HTTP 422)")
                self.labels.append(content)
            return self.labels[part]
        if path == "repos/example/app/issues":
            if method == "GET":
                check("creator=github-actions%5Bbot%5D" in query and "state=all" in query, "it asks for the bot's issues, open or closed")
                return [each for each in reversed(self.issues)][part]
            self.issues.append({"number": len(self.issues) + 1, "state": "open", "user": {"login": issue.BOT}, "title": content["title"],
                                "body": content["body"], "labels": content["labels"],
                                "assignees": [{"login": login} for login in content["assignees"] if self.assigns]})
            return self.issues[-1]
        number = int(path.split("/")[4])
        if path.endswith("/comments"):
            if method == "POST":
                self.write(issue.BOT, number, content["body"])
                self.subject = self.issues[number - 1]["title"]
            return [each for each in self.comments if each["issue"] == number][part]
        check(method == "PATCH", "nothing but a PATCH goes to the issue itself")
        self.issues[number - 1].update(content)
        return self.issues[number - 1]


def test_issue():
    def run(github, since, news_from, at, news=None):
        """One evening: `read` asks how far the last got, and `post` writes."""
        found = issue.find(github)
        seen = found["seen"] if found else None
        equal(seen, commit(news_from) if news_from else None, "where the reading starts")
        report = reading(since, news, seen, at)
        issue.post(github, report, "example", say=lambda text: None)
        return report

    # The label is there already, as it is if the issue was ever deleted.
    github = StandIn()
    github.labels.append({"name": issue.LABEL})
    run(github, result([], "a", "a"), None, "2026-12-13T22:43:00Z")
    equal((len(github.issues), len(github.labels)), (1, 1), "an issue opened under a label that was there")

    github = StandIn()
    github.issues.append({"number": 1, "state": "open", "user": {"login": "somebody"}, "title": "x", "assignees": [],
                          "body": issue.mark(commit("f"), "2027-01-01T00:00:00Z")})
    quiet = result([], "a", "a")
    run(github, quiet, None, "2026-12-13T22:43:00Z", quiet)
    equal([each["number"] for each in github.issues], [1, 2], "the first evening opens an issue")
    made = github.issues[1]
    equal((made["title"], made["labels"], made["assignees"], made["state"]),
          ("Corpus watch: the app’s copy is up to date", ["corpus-watch"], [{"login": "example"}], "open"), "with its label, for the owner")
    equal((len(github.comments), len(github.labels)), (0, 1), "and no comment")

    run(github, quiet, "a", "2026-12-14T22:43:00Z")
    equal((len(github.issues), len(github.comments), len(github.labels)), (2, 0, 1), "a quiet evening writes the description again, and no more")
    check("December 14, 2026" in made["body"], "with the new date")

    # A volume is published: one comment, whose email has the news for its subject.
    new = result([sample(NEW)], "a", "b")
    run(github, new, "a", "2026-12-15T22:43:00Z", new)
    equal((len(github.comments), github.subject, made["title"]), (1, "Corpus watch: a new volume, frus1981-88v99",
                                                                   "Corpus watch: a new volume, frus1981-88v99"), "news gets a comment")
    run(github, new, "b", "2026-12-16T22:43:00Z")
    equal(len(github.comments), 1, "once")

    # Somebody copies the mark into a comment of their own, with a later time.
    github.write("somebody", 2, "Nice. " + "\n" + issue.mark(commit("e"), "2027-06-01T00:00:00Z"))
    equal(issue.find(github)["seen"], commit("b"), "a stranger's mark moves nothing")

    # The run stops after the comment, before the description is written.
    more = result([sample(NEW), {**sample(ADDED), "volume": "frus1969-76v98"}], "a", "c")
    added = result([{**sample(ADDED), "volume": "frus1969-76v98"}], "b", "c")
    body = made["body"]
    github.fails = ("PATCH", r"/issues/2$")
    made["title"] = wording.title(reading(more))
    raises(issue.GitHubError, lambda: run(github, more, "b", "2026-12-17T22:43:00Z", added), "the run stops")
    github.fails = None
    equal((len(github.comments), made["body"]), (3, body), "with its comment posted and its description as it was")
    run(github, more, "c", "2026-12-18T22:43:00Z")
    equal(len(github.comments), 3, "the next evening doesn't say it again")

    # The run stops before the comment.
    gone = result([sample(WITHDRAWN)], "c", "d")
    github.fails = ("POST", "comments")
    raises(issue.GitHubError, lambda: run(github, result([], "a", "d"), "c", "2026-12-19T22:43:00Z", gone), "the run stops")
    github.fails = None
    run(github, result([], "a", "d"), "c", "2026-12-20T22:43:00Z", gone)
    equal(len(github.comments), 4, "the next evening says it")

    # The owner closes the issue.
    made["state"] = "closed"
    run(github, result([], "a", "d"), "d", "2026-12-21T22:43:00Z")
    equal((made["state"], "December 21, 2026" in made["body"]), ("closed", True), "it stays closed, and up to date")
    new = result([sample(NEW)], "d", "e")
    run(github, new, "d", "2026-12-22T22:43:00Z", new)
    equal((made["state"], len(github.comments), len(github.issues)), ("open", 5, 2), "the next news opens it again")

    # A report that was read before another run wrote the issue.
    stale = reading(new, new, commit("d"), "2026-12-22T23:00:00Z")
    raises(issue.GitHubError, lambda: issue.post(github, stale, "example"), "a reading the issue has passed isn't posted")
    equal(len(github.comments), 5, "and leaves no comment")

    # The first evening has news already: the issue opens, and the news still gets its comment.
    github = StandIn()
    new = result([sample(NEW)], "a", "b")
    run(github, new, None, "2026-12-13T22:43:00Z", new)
    equal((len(github.issues), len(github.comments), issue.find(github)["seen"]), (1, 1, commit("b")), "news on the first evening")
    github = StandIn()
    github.fails = ("POST", "comments")
    raises(issue.GitHubError, lambda: run(github, new, None, "2026-12-13T22:43:00Z", new), "the first evening stops before its comment")
    equal(issue.find(github)["seen"], commit("a"), "and the next one starts from the app's copy")

    raises(issue.GitHubError, lambda: run(StandIn(assigns=False), quiet, None, "2026-12-13T22:43:00Z", quiet),
           "an issue that isn't assigned to the owner is an error")

    # A hundred issues of the bot's and more than a hundred comments are all read.
    github = StandIn()
    run(github, quiet, None, "2026-12-13T22:43:00Z", quiet)
    for number in range(150):
        github.issues.append({"number": number + 2, "state": "open", "user": {"login": issue.BOT}, "title": "x", "body": None, "assignees": []})
        github.write("somebody", 1, "a comment")
    github.write(issue.BOT, 1, "news\n\n" + issue.mark(commit("b"), "2026-12-14T22:43:00Z"))
    equal(issue.find(github), {"number": 1, "state": "open", "title": "Corpus watch: the app’s copy is up to date", "seen": commit("b")},
          "an old issue with many comments")

    # A text that breaks the rule is refused before anything is written.
    github = StandIn()
    real = wording.short
    try:
        wording.short = lambda name: name[:9]
        refused = raises(issue.GitHubError, lambda: issue.post(github, reading({**quiet, "head": {"commit": "e971439bc" * 4 + "e971", "day": "2026-12-04"}}),
                                                               "example"), "a commit outside a code span isn't posted")
    finally:
        wording.short = real
    check("a commit" in refused and not github.calls, "and GitHub is never asked")


def test_evenings(office, scratch):
    """The workflow's three commands, evening after evening, over the history `make_office` made."""
    (scratch / "known.json").write_text(json.dumps(KNOWN), encoding="utf-8")
    report, known, clone = str(scratch / "report.json"), str(scratch / "known.json"), str(office.clone)
    pull = {"number": 479, "opened": "2026-10-13", "updated": "2026-10-13", "draft": False}
    real, page = (issue.GitHub, issue.open_pulls), scratch / "page.md"

    def evening(github, head, at, base=office.start, dry=False, pulls=False):
        """What one run writes. The answer is the comments it added, each by its first line."""
        issue.GitHub, before = (lambda repository: github), len(github.comments)
        told = io.StringIO()
        with contextlib.redirect_stdout(told):
            for arguments in (["read", report, "--corpus", clone, "--people", clone, "--repository", "example/app", "--vocabulary", known,
                               "--base", base, "--head", head, "--at", at + "T22:43:00Z"],
                              ["pulls", report, "--corpus", clone, "--vocabulary", known] if pulls else None,
                              ["post", report, *(["--dry-run"] if dry else ["--repository", "example/app"])]):
                if arguments:
                    options = corpus_watch.command_line(arguments)
                    options.run(options)
        equal(wording.problems(re.sub(r"^#+ ", "", told.getvalue(), flags=re.MULTILINE)), [], "nothing forbidden in the run's log")
        return [each["body"].split("\n")[0].strip("*") for each in github.comments[before:]]

    new, gone, more = ("The Office has published a volume the app doesn’t have.", "The Office has taken a volume back out.",
                       "The Office has added 2 documents to a published volume.")
    try:
        issue.open_pulls = lambda: [pull]
        os.environ["GITHUB_STEP_SUMMARY"] = str(page)
        github = StandIn()
        for head, at, wanted in (
                (office.start, "2026-08-01", []), (office.other, "2026-08-02", []), (office.landed, "2026-08-14", [new]),
                (office.landed, "2026-08-15", []), (office.out, "2026-08-16", [gone]), (office.again, "2026-08-31", [new]),
                (office.corrected, "2026-09-02", []), (office.merged, "2026-10-09", [more]), (office.last, "2026-10-12", [])):
            equal(evening(github, head, at, pulls=head == office.last), wanted, "the comments of " + at)
            body = github.issues[0]["body"]
            check("Checked on {}, at 6:43 PM".format(wording.day(at)) in body, "the description is written again on " + at)
            equal(issue.find(github)["seen"], head, "and the next reading starts where that one stopped")
        equal(len(github.issues), 1, "in one issue")
        check("`frus1989-92v31`: a new volume of 24 documents" in body and "`frus1981-88v99`: 2 documents added" in body, "which lists both")
        check("- `479`, opened October 13, 2026. `frus1981-88v99`: new text in 1 document; 1 placeholder." in body, "and the pull request")
        check("people registry" in body, "and the other clock")

        # A dry run writes nothing to GitHub but the run's own page, and reads as a real one would.
        check(not page.exists(), "a run that posts leaves its page to the dry run before it")
        calls = len([method for method, _ in github.calls if method != "GET"])
        equal((evening(github, office.last, "2026-10-14", dry=True), issue.find(github)["seen"]), ([], office.last), "a dry run")
        equal(len([method for method, _ in github.calls if method != "GET"]), calls, "asks GitHub to write nothing")
        equal(re.findall("^# .*", page.read_text(encoding="utf-8"), flags=re.MULTILINE), ["# " + github.issues[0]["title"]], "and puts its texts on the page")

        # The documents are taken out again. The same evening says nothing where a release had taken that in first.
        for base, wanted in ((office.start, ["The Office has taken 2 documents out of a published volume."]), (office.undone, [])):
            other = StandIn()
            evening(other, office.start, "2026-08-01")
            evening(other, office.last, "2026-10-12")
            equal(evening(other, office.undone, "2026-10-13", base=base), wanted, "documents taken out again, and {}".format(
                "a release that had them already" if not wanted else "the app never had them"))

        # A release takes everything in, so the app's copy is the Office's own.
        equal(evening(github, office.last, "2026-10-15", base=office.last), [], "a release isn't news")
        check("has every change the Office has made" in github.issues[0]["body"], "and leaves nothing to list")
        check("couldn’t be read this time" in github.issues[0]["body"], "when the pull requests aren't read, it says so")

        # The watch was stopped from the first evening until the last. One comment tells what came to stay.
        github = StandIn()
        evening(github, office.start, "2026-08-01")
        equal(evening(github, office.last, "2026-10-13"), [new], "everything missed is told in one comment")
        check(more in github.comments[0]["body"] and gone not in github.comments[0]["body"], "with what has gone again left out")

        # The commit last read is nowhere any more, so the news starts from the app's copy.
        github = StandIn()
        evening(github, office.start, "2026-08-01")
        github.issues[0]["body"] = issue.mark(commit("f"), "2026-08-01T22:43:00Z")
        equal(evening(github, office.merged, "2026-10-09"), [new], "a commit that is gone loses no news")
    finally:
        issue.GitHub, issue.open_pulls = real
        del os.environ["GITHUB_STEP_SUMMARY"]


def test_github(scratch):
    """`GitHub.ask` and `pages`, through a program named `gh` that writes down what it was asked."""
    log, answers = scratch / "log", scratch / "answers"
    (scratch / "bin").mkdir()
    answers.mkdir()
    program = scratch / "bin" / "gh"
    program.write_text(
        "#!{}\nimport json, pathlib, sys\nlog = pathlib.Path({!r})\nasked = json.loads(log.read_text()) if log.exists() else []\n"
        "asked.append([sys.argv[1:], sys.stdin.read() if '--input' in sys.argv else None])\nlog.write_text(json.dumps(asked))\n"
        "answer = pathlib.Path({!r}) / str(len(asked))\nif not answer.exists():\n    sys.exit('gh: HTTP 502')\n"
        "print(answer.read_text())\n".format(sys.executable, str(log), str(answers)), encoding="utf-8")
    program.chmod(0o755)
    path, pauses = os.environ["PATH"], issue.PAUSES
    try:
        os.environ["PATH"], issue.PAUSES = str(scratch / "bin") + os.pathsep + path, (0, 0)
        github = issue.GitHub("example/app")
        (answers / "2").write_text('{"number": 7}', encoding="utf-8")
        equal(github.ask("GET", "repos/example/app/issues/7"), {"number": 7}, "a question is asked again")
        refused = raises(issue.GitHubError, lambda: github.ask("POST", "repos/example/app/issues", {"title": "é"}), "a request that writes isn't")
        check("HTTP 502" in refused, "and GitHub's own words are given")
        equal([[arguments, json.loads(sent) if sent else None] for arguments, sent in json.loads(log.read_text())], [
            [["api", "--method", "GET", "repos/example/app/issues/7"], None]] * 2 + [
            [["api", "--method", "POST", "repos/example/app/issues", "--input", "-"], {"title": "é"}]], "what gh was asked")
        (answers / "4").write_text(json.dumps(list(range(100))), encoding="utf-8")
        (answers / "5").write_text("[100]", encoding="utf-8")
        equal(list(github.pages("repos/example/app/labels")), list(range(101)), "a list of two pages")
        equal([arguments[-1].split("?")[1] for arguments, _ in json.loads(log.read_text())[3:]], ["per_page=100&page=1", "per_page=100&page=2"],
              "asked for one after the other")
        pull = {"number": 479, "created_at": "2026-12-06T15:00:00Z", "updated_at": "2026-12-07T15:00:00Z", "draft": False,
                "title": "HistoryAtState/frus#1", "body": "@joshbotts", "user": {"login": "somebody"}}
        (answers / "6").write_text(json.dumps([pull]), encoding="utf-8")
        equal(issue.open_pulls(), [{"number": 479, "opened": "2026-12-06", "updated": "2026-12-07", "draft": False}],
              "a pull request's number and dates, and not its words")
        equal(json.loads(log.read_text())[5][0][-1], "repos/HistoryAtState/frus/pulls?state=open&per_page=100&page=1", "from the Office's repository")
        refused = raises(issue.GitHubError, lambda: github.ask("GET", "repos/example/app"), "a question that never gets an answer")
        equal(len(json.loads(log.read_text())), 9, "is asked three times")
    finally:
        os.environ["PATH"], issue.PAUSES = path, pauses


# --- what the repository holds ------------------------------------------------------------------------

def test_workflow():
    """The workflow's commands are ones the tool takes, and its token can write to issues and nothing else."""
    text = (ROOT / ".github" / "workflows" / "corpus-watch.yml").read_text(encoding="utf-8")
    found = [shlex.split(line)[2:] for line in re.sub(r"\\\n\s*", "", text).splitlines() for line in
             re.findall(r"python3 tools/corpus-watch/corpus_watch\.py .*", line)]
    equal([options.command + (" --dry-run" if getattr(options, "dry_run", False) else "") for options in map(corpus_watch.command_line, found)],
          ["read", "pulls", "post --dry-run", "post"], "the workflow's commands, in order")
    equal(re.findall(r"^\s*([\w-]+): write\b", text, re.MULTILINE), ["issues"], "the one thing a token can write")
    equal(re.findall(r"^permissions:.*", text, re.MULTILINE), ["permissions: {}"], "a job has what it asks for and no more")
    read, post = text.split("\n  post:\n")
    check("issues: write" in post and "issues: write" not in read, "the job that reads the corpus can't write")
    check("corpus_watch.py post" in read.split("pulls report.json")[1] and "git clone" not in post, "and the one that writes doesn't read it")
    equal(re.findall(r"\$\{\{\s*(.*?)\s*\}\}", text), ["github.event.pull_request.number || github.ref", *["github.token"] * 3],
          "nothing from outside is put into a command")
    equal(wording.problems(re.sub(r"https://github\.com/HistoryAtState/(frus|people)\.git", "", "\n".join(
        re.findall(r"^\s*#(.*)", text, re.MULTILINE)))), [], "its comments name nothing of the Office's")


def test_repository():
    known = json.loads(corpus_watch.VOCABULARY.read_bytes())
    check(known["commit"].startswith(corpus_watch.app_commit()),
          "vocabulary.json was made from the corpus at {}, and the app's bundled files from {}. Run `python3 tools/corpus-watch/"
          "corpus_watch.py vocabulary`, and commit it with them".format(known["commit"][:9], corpus_watch.app_commit()))
    check(known["volumes"] > 500 and "document/historical-document" in known["divisions"] and "p" in known["elements"], "it is whole")


# --- the Office's own history -------------------------------------------------------------------------

#: (commit, volume): what that commit did to it. The figures were read in the corpus, on 2026-12-13.
HISTORY = {
    ("cc4216e62", "frus1981-88v38"): {"kinds": [NEW], "documents": [0, 400], "title": "Foreign Relations of the United States, "
                                      "1981–1988, Volume XXXVIII, International Economic Development; International Debt; Foreign Assistance"},
    ("f571a698a", "frus1981-88v38"): {"kinds": [WITHDRAWN], "documents": [400, 0]},
    ("8f421dfb8", "frus1981-88v38"): {"kinds": [NEW], "documents": [0, 400]},
    ("cb2122ec5", "frus1981-88v24"): {"kinds": [NEW], "documents": [0, 459]},
    ("38a5ad302", "frus1981-88v04"): {"kinds": [NEW], "documents": [0, 388]},
    ("d06b94059", "frus1981-88v44p1"): {"kinds": [NEW], "documents": [0, 295]},
    ("8e9fcea3e", "frus1977-80v27"): {"kinds": [NEW], "documents": [0, 100]},
    ("15733a6a0", "frus1989-92v31"): {"kinds": [NEW], "documents": [0, 247], "date": "2025-09-30"},
    ("8a494209c", "frus1958-60v05mSupp"): {"kinds": [NEW], "documents": [0, 628], "date": None, "year": "1991"},
    ("13a56f8e5", "frus1981-88v16"): {"kinds": [NEW], "documents": [0, 88], "date": "2026-09-18"},
    ("5060c5b2a", "frus1981-88v16"): {"kinds": [CORRECTED], "reworded": 1, "remarked": 34},
    ("550a8c5c5", "frus1981-88v16"): {"kinds": [CORRECTED], "reworded": 4, "remarked": 84},
    ("deb6a04f8", "frus1902app1"): {"kinds": [REMOVED], "documents": [198, 196], "sections": 2},
    ("f73acc5e6", "frus1952-54v09p1"): {"kinds": [ADDED], "documents": [899, 946], "added": 47, "reworded": 0, "remarked": 0,
                                        "days": ["1954-10-01", "1954-12-31"]},
    ("7fa8341fc", "frus1865p4"): {"kinds": [RENUMBERED], "documents": [1146, 1146], "renumbered": 804},
    ("6c48e16a5", "frus1907p2"): {"kinds": [ADDED, RENUMBERED], "documents": [522, 524], "added": 2, "renumbered": 15},
    ("d7c15c90c", "frus1952-54v09p1"): {"kinds": [REMOVED, CORRECTED], "documents": [946, 899], "removed": 47, "reworded": 832},
}


def test_history(directory):
    clone = corpus.Corpus(directory)
    for (step, name), wanted in HISTORY.items():
        found = {each["volume"]: each for each in corpus.classify(clone, step + "^1", step, landings=False)["volumes"]}[name]
        for key, value in wanted.items():
            got = len(found[key]) if isinstance(value, int) else found[key]
            equal(got, value, "{} in {}: {}".format(step, name, key))
        check_text(found)

    # All of it at once: the eight volumes published since August 2024, each on the day it came to stay.
    whole = corpus.classify(clone, "3a085fd25", "e971439bc")
    equal({each["volume"]: each["landed"]["day"] for each in whole["volumes"] if NEW in each["kinds"]}, {
        "frus1981-88v38": "2024-08-30", "frus1981-88v24": "2024-12-06", "frus1981-88v04": "2025-01-17", "frus1981-88v44p1": "2025-07-31",
        "frus1977-80v27": "2025-08-21", "frus1989-92v31": "2025-09-28", "frus1958-60v05mSupp": "2026-02-19",
        "frus1981-88v16": "2026-09-09"}, "the eight new volumes")
    equal([(each["volume"], each["landed"]["day"]) for each in whole["volumes"] if ADDED in each["kinds"]],
          [("frus1952-54v09p1", "2026-10-09")], "the 47 restored documents")
    for each in whole["volumes"]:
        check_text(each)

    # The one change the app did misread (decision 513), judged by the markup of the day before.
    before = corpus.vocabulary(clone, "e971439bc^1")
    found = corpus.classify(clone, "e971439bc^1", "e971439bc", before)["volumes"]
    equal([(each["volume"], each["kinds"], each["misread"]) for each in found],
          [("frus1917-72PubDip", [MISREAD], [{"why": "kind", "what": ["section/acknowledgements"]}])], "the change the app misread")
    for step in ("5060c5b2a", "550a8c5c5", "f73acc5e6"):
        check(not any(MISREAD in each["kinds"] for each in corpus.classify(clone, step + "^1", step, before, landings=False)["volumes"]),
              "{} is no false alarm".format(step))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--corpus", metavar="DIR", help="a full clone of HistoryAtState/frus, to check the known answers in its history")
    options = parser.parse_args()
    test_reading()
    test_corrections()
    test_added_and_removed()
    test_renumbered()
    test_whole_files()
    test_misreadings()
    test_wording()
    test_comments()
    test_news()
    test_description()
    test_issue()
    with tempfile.TemporaryDirectory() as scratch:
        office = make_office(pathlib.Path(scratch))
        test_git(office, pathlib.Path(scratch))
        test_evenings(office, pathlib.Path(scratch))
    with tempfile.TemporaryDirectory() as scratch:
        test_github(pathlib.Path(scratch))
    test_workflow()
    test_repository()
    if options.corpus:
        test_history(options.corpus)
    print("{:,} checks passed.".format(CHECKS))


if __name__ == "__main__":
    main()
