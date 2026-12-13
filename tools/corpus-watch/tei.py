# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Reads one version of a volume's file, `volumes/<id>.xml`, as the corpus watch needs it.

What the app keeps of a volume hangs on each document's `xml:id`: its index rows, and a reader's
notes, highlights and tags. So a volume is read by document, and each document keeps three
fingerprints:

- `words`: its text with the white space taken out. Two versions with the same words say the same.
- `body`: the same, without the number printed at the start of its heading ("123. Telegram From").
  Renumbering a document changes that number and nothing else.
- `markup`: its tags, attributes and text, with each run of white space read as one space.

The header gives the volume's status, and the Office's date for the volume and for each chapter
(`revisionDesc`). The Office has written that since 2025-08-19. An older file gives only the year
it was published.
"""
from __future__ import annotations

import hashlib
import re
import xml.etree.ElementTree as ET
from datetime import datetime

TEI = "{http://www.tei-c.org/ns/1.0}"
FRUS = "{http://history.state.gov/frus/ns/1.0}"
XML_ID = "{http://www.w3.org/XML/1998/namespace}id"
DIV = TEI + "div"

#: A file this long is a volume, and a shorter one is a planned volume's placeholder. It is the
#: app's own rule (`GitHubClient` in ManifestGeneratorCore, and `ManifestLiveDiff` in FRUSCoreKit).
VOLUME_BYTES = 20_000

#: The number a heading opens with: "123.", "342a.", "[12]", "No. 7". A line break in the file can
#: leave the next word against it ("No. 946The Ambassador").
PRINTED_NUMBER = re.compile(r"^\W*(?:No\.?\s*)?\d+(?:[a-z](?![a-z]))?[\].]*\s*", re.IGNORECASE)


def squeeze(text):
    """`text` with its white space taken out."""
    return "".join(text.split())


def one_line(text):
    """`text` with each run of white space as one space."""
    return " ".join(text.split())


def fingerprint(text):
    """A short digest of `text`, equal only for equal texts."""
    return hashlib.blake2b(text.encode("utf-8", "surrogatepass"), digest_size=12).hexdigest()


def moment(value):
    """The instant an `xs:dateTime` names, or None when it names a day, or no offset, or nothing."""
    if not value or "T" not in value:
        return None
    try:
        read = datetime.fromisoformat(re.sub(r"Z$", "+00:00", value))
    except ValueError:
        return None
    return read if read.tzinfo else None


def printed_day(instant, dates):
    """The day a document's `frus:doc-dateTime-*` attribute stands for, as the app reads it.

    The corpus writes the attribute at -05:00 all year round, so its first ten characters can be
    the day before the one the volume prints. Where one of the document's own `<date>` values
    names the same instant, that value's day is the printed one
    (`IndexingPipeline.sameInstantDay`, #1326).
    """
    when = moment(instant)
    if when is not None:
        for value in dates:
            if moment(value) == when:
                return value[:10]
    return (instant or "")[:10]


def text_without_notes(element):
    """An element's text, without its footnotes': some headings carry one."""
    parts = [element.text or ""]
    for child in element:
        if isinstance(child.tag, str) and child.tag != TEI + "note":
            parts.append(text_without_notes(child))
        parts.append(child.tail or "")
    return "".join(parts)


def kind_of(div):
    """A division's kind, as `type` or `type/subtype`: "chapter", "section/acknowledgements"."""
    return "/".join(part for part in (div.get("type") or "untyped", div.get("subtype")) if part)


def element_name(tag):
    """An element's name, with `frus:` before the Office's own."""
    return tag.replace(TEI, "").replace(FRUS, "frus:")


def words_of(text):
    """The kinds of division and the names of elements under a volume's `text` element, as two sets."""
    kinds, elements = set(), set()
    for element in text.iter():
        if element.tag == DIV:
            kinds.add(kind_of(element))
        elif isinstance(element.tag, str):
            elements.add(element_name(element.tag))
    return kinds, elements


def vocabulary(data):
    """`words_of` over a file's bytes, without reading its documents."""
    return words_of(ET.fromstring(data).find(TEI + "text"))


class Document:
    """One document of a volume."""

    __slots__ = ("id", "path", "heading", "first_day", "last_day", "text", "words", "body", "markup")

    def __init__(self, div, path):
        self.id = div.get(XML_ID)
        #: The ids of the divisions it sits in, from the outermost.
        self.path = path
        head = div.find(TEI + "head")
        self.heading = one_line(text_without_notes(head)) if head is not None else ""
        dates = [date.get(name) for date in div.iter(TEI + "date")
                 for name in ("when", "from", "to", "notBefore", "notAfter") if date.get(name)]
        self.first_day = printed_day(div.get(FRUS + "doc-dateTime-min"), dates)
        self.last_day = printed_day(div.get(FRUS + "doc-dateTime-max"), dates)
        self.text = one_line("".join(div.itertext()))
        self.words = fingerprint(squeeze(self.text))
        self.body = fingerprint(squeeze(self._without_number(div, head)))
        self.markup = fingerprint(one_line(ET.tostring(div, "unicode")))

    @staticmethod
    def _without_number(div, head):
        if head is None:
            return "".join(div.itertext())
        parts = [PRINTED_NUMBER.sub("", "".join(head.itertext()), count=1), div.text or ""]
        for child in div:
            if child is not head:
                parts.append("".join(child.itertext()))
            parts.append(child.tail or "")
        return "".join(parts)


class Division:
    """A compilation, a chapter, a section: any division that isn't a document."""

    __slots__ = ("id", "kind", "heading", "path", "reserved", "dates")

    def __init__(self, name, div, path):
        self.id = name
        self.kind = kind_of(div)
        self.path = path
        head = div.find(TEI + "head")
        self.heading = one_line(text_without_notes(head)) if head is not None else ""
        #: The ids held for documents that aren't published yet (`document-pending`).
        self.reserved = []
        #: Its first and last instant. The Office's build computes them from its documents'.
        self.dates = (div.get(FRUS + "doc-dateTime-min"), div.get(FRUS + "doc-dateTime-max"))


class Volume:
    """One version of a volume's file. `error` says why when the file can't be read at all."""

    def __init__(self, name, data):
        self.name = name
        self.size = len(data)
        self.error = None
        self.title = ""
        self.year = ""
        self.status = None
        #: The header's entries, by the id of what each is about: {"ch7": {"status": ..., "when": ...}}.
        self.entries = {}
        self.documents = {}
        self.divisions = {}
        #: The kinds of division and the names of elements in the text.
        self.kinds = set()
        self.elements = set()
        #: Documents the app can't tell apart: "unnamed" ones have no `xml:id`, "repeated" ones share
        #: one, and "nested" ones sit inside another document. {"repeated": [ids], ...}
        self.faults = {}
        #: Fingerprints of the header, and of what stands outside the documents: its words, its
        #: markup, and its page breaks. Those between documents come and go with the documents.
        self.header = self.outside_words = self.outside_markup = self.outside_pages = ""
        try:
            root = ET.fromstring(data)
        except (ET.ParseError, LookupError, ValueError) as error:
            # The last two are an encoding that isn't known, or isn't supported.
            self.error = "it is not well-formed XML ({})".format(error)
            return
        try:
            self._read(root)
        except RecursionError:
            self.error = "its elements are nested too deeply to read"

    @property
    def is_volume(self):
        return self.size >= VOLUME_BYTES

    def date_of(self, name):
        """The Office's date for the volume or a division, as its header writes it, or None."""
        return self.entries.get(name, {}).get("when")

    def _fault(self, why, what):
        self.faults.setdefault(why, []).append(what)

    def _read(self, root):
        header = root.find(TEI + "teiHeader")
        if header is not None:
            self._read_header(header)
        text = root.find(TEI + "text")
        if text is None:
            return
        self.kinds, self.elements = words_of(text)
        self._walk(text, ())
        pages = []
        self._cut_documents(text, pages)
        for div in text.iter(DIV):
            # A division's dates move whenever its documents do. `Division.dates` keeps them apart.
            for name in ("doc-dateTime-min", "doc-dateTime-max"):
                div.attrib.pop(FRUS + name, None)
        self.outside_words = fingerprint(squeeze("".join(text.itertext())))
        self.outside_markup = fingerprint(squeeze(ET.tostring(text, "unicode")))
        self.outside_pages = fingerprint("".join(repr(sorted(page.attrib.items())) for page in pages))

    def _read_header(self, header):
        self.header = fingerprint(squeeze(ET.tostring(header, "unicode")))
        titles = {}
        for title in header.iter(TEI + "title"):
            titles.setdefault(title.get("type"), one_line("".join(title.itertext())))
        self.title = titles.get("complete", "")
        # A new file's complete title can stop at the years, as that of `frus1981-88v38` first did.
        own = [titles[kind] for kind in ("volume-number", "volume") if titles.get(kind)]
        if not any(part in self.title for part in own):
            self.title = ", ".join(part for part in [self.title, *own] if part)
        for date in header.iter(TEI + "date"):
            if date.get("type") == "publication-date":
                self.year = one_line("".join(date.itertext()))
                break
        revision = header.find(TEI + "revisionDesc")
        if revision is None:
            return
        self.status = revision.get("status")
        for change in revision.findall(TEI + "change"):
            about = (change.get("corresp") or "").lstrip("#")
            said = {name: change.get(name) for name in ("status", "when", "from", "to") if change.get(name)}
            # An older header's `change` says nothing of any division. It is a note of work on the file.
            if about and said:
                self.entries[about] = said

    def _walk(self, element, path):
        for child in element:
            if child.tag != DIV:
                self._walk(child, path)
            elif child.get("type") == "document":
                self._add(child, path)
            elif child.get("type") == "document-pending":
                if path:
                    self.divisions[path[-1]].reserved.append(child.get(XML_ID) or "")
            else:
                name = child.get(XML_ID)
                if name in self.divisions or name in self.documents:
                    self._fault("repeated", name)
                    name = None
                name = name or "unnamed {}".format(len(self.divisions) + 1)
                self.divisions[name] = Division(name, child, path)
                self._walk(child, path + (name,))

    def _add(self, div, path):
        name = div.get(XML_ID)
        if not name:
            self._fault("unnamed", Document(div, path).heading)
            return
        if name in self.documents or name in self.divisions:
            self._fault("repeated", name)
            return
        self.documents[name] = None
        inner = [each.get(XML_ID) or "" for each in div.iter(DIV)
                 if each is not div and each.get("type") == "document"]
        if inner:
            # A document inside another is still a document of its own, and the outer one's text
            # leaves it out.
            for each in inner:
                self._fault("nested", each)
            self._walk(div, path)
            self._cut_documents(div, None)
        self.documents[name] = Document(div, path)

    def _cut_documents(self, element, pages):
        """Takes the documents out of the tree, published and pending, and keeps the text between.

        With a list in `pages`, the page breaks are taken out too, and put there.
        """
        kept = []
        for child in element:
            cut = child.tag == DIV and child.get("type") in ("document", "document-pending")
            if pages is not None and child.tag == TEI + "pb":
                pages.append(child)
                cut = True
            if not cut:
                self._cut_documents(child, pages)
                kept.append(child)
            elif kept:
                kept[-1].tail = (kept[-1].tail or "") + (child.tail or "")
            else:
                element.text = (element.text or "") + (child.tail or "")
        element[:] = kept
