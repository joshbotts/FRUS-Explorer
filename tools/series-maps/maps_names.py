# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The names historians use for documents, read out of the app's own table (row L189).

One table names a document for the app's graph and for this tool's pictures (the owner's answer
760): `SeriesDocumentNames.table`, in `FRUSCoreKit/Semantic/SeriesDocumentNames.swift`. It is Swift
source and not a data file, because the app's kit reads no bundle, so its lines are read out of it
here. A line is a document, its name, the year its text is known by, and the start of the heading
the document must still carry, or `-` where the volume prints no heading:

  frus1941v01 d372 | Atlantic Charter | 1941 | Joint Statement by President Roosevelt and Prime

Until row L189 the ten documents the pictures label were a table of this tool's own (`HUBS`).
"""
import pathlib
import re

SOURCE = pathlib.Path("FRUSCoreKit") / "Semantic" / "SeriesDocumentNames.swift"
START, END = 'static let table = """\n', '\n    """'


def read(root):
    """`{(volume, document): (label, heading)}` in the table's order; a heading of `-` is `""`."""
    text = (root / SOURCE).read_text(encoding="utf-8")
    if text.count(START) != 1:
        raise SystemExit(f"series-maps: {SOURCE} has no table to read")
    names = {}
    for line in text.split(START)[1].split(END)[0].splitlines():
        fields = [field.strip() for field in line.split(" | ")]
        document = tuple(fields[0].split())
        if len(fields) != 4 or len(document) != 2 or not fields[2].isdigit():
            raise SystemExit(f"series-maps: {SOURCE} has a line that is no name: {line.strip()!r}")
        if document in names:
            raise SystemExit(f"series-maps: {SOURCE} names {' '.join(document)} twice")
        names[document] = (f"{fields[1]}, {fields[2]}", "" if fields[3] == "-" else fields[3])
    return names


def _letters(text):
    """A heading without its white space or its capitals: a line break in one is a space, or nothing."""
    return re.sub(r"\s+", "", text).lower()


def changed(names, docs):
    """A line for each named document that `docs` lacks, or whose heading no longer has its words."""
    heads = {(doc["vol"], doc["id"]): doc["head"] for doc in docs}
    lines = []
    for document, (label, heading) in names.items():
        if document not in heads:
            lines.append(f"{' '.join(document)}, named {label!r}, is no longer in the corpus")
        elif _letters(heading) not in _letters(heads[document]):
            lines.append(f"{' '.join(document)} is named {label!r} for a heading with {heading!r}, "
                         f"and its heading now reads {heads[document][:80]!r}")
    return lines
