# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Says what happened to a volume between two versions of its file.

`compare` gives one dictionary for a volume, ready for JSON. Its `kinds` are the rows of the table
in the plan of record for 1.1.1 (section 2, *What a change means*), most pressing first, and
`withdrawn`, which happened once and which the table leaves out.
"""
from __future__ import annotations

from tei import Volume

NEW = "new volume"
WITHDRAWN = "withdrawn"
ADDED = "documents added"
RENUMBERED = "documents renumbered"
REMOVED = "documents removed"
MISREAD = "may be misread"
CORRECTED = "corrected"
PLACEHOLDER = "placeholder"
ORDER = [NEW, ADDED, WITHDRAWN, MISREAD, RENUMBERED, REMOVED, CORRECTED, PLACEHOLDER]

#: Two texts are one document's when they share this much of the shorter one's five-word runs.
ALIKE = 0.5
RUN = 5
#: A run of words in more documents than this is a formula, and says nothing about which is which.
FORMULA = 20


def runs(text):
    """The text's five-word runs, as a set."""
    words = text.split()
    if len(words) <= RUN:
        return {" ".join(words)}
    return {" ".join(words[at:at + RUN]) for at in range(len(words) - RUN + 1)}


def alike(one, other):
    """Whether two texts, given as their runs, are one document's."""
    return len(one & other) >= ALIKE * min(len(one), len(other))


def pair(old, new):
    """Which document of the old file each document of the new one is, as {new id: old id}.

    The two arguments are `Volume.documents`. A new id that is missing from the answer is a document
    the old file didn't have, and an old id that is nobody's answer is one the new file lost.

    The app knows a document by its `xml:id` alone, so a renumbering would look like one document
    added, one removed and everything between them rewritten. The texts tell it apart. They are
    asked in this order, and each document is settled once:

    1. the same id and the same words;
    2. the same id and the same words, but for the number printed in the heading;
    3. another id and the same words, but for that number, in the order of the file;
    4. the same id and much the same words: a correction;
    5. another id and much the same words: renumbered, and corrected too;
    6. the same id and other words, where the old words are nowhere in the new file: the text was
       replaced, as when a document that was withheld is released.
    """
    pairs = {}
    for name, document in new.items():
        if name in old and old[name].words == document.words:
            pairs[name] = name
    for name, document in new.items():
        if name not in pairs and name in old and old[name].body == document.body:
            pairs[name] = name

    def unsettled():
        settled = set(pairs.values())
        return [name for name in old if name not in settled], [name for name in new if name not in pairs]

    left, came = unsettled()
    waiting = {}
    for name in left:
        waiting.setdefault(old[name].body, []).append(name)
    for name in came:
        if waiting.get(new[name].body):
            pairs[name] = waiting[new[name].body].pop(0)

    left, came = unsettled()
    before = {name: runs(old[name].text) for name in left}
    after = {name: runs(new[name].text) for name in came}

    for name in came:
        if name in before and alike(before[name], after[name]):
            pairs[name] = name

    left, came = unsettled()
    holders = {}
    for name in left:
        for run in before[name]:
            holders.setdefault(run, []).append(name)
    taken = set()
    for name in came:
        shared = {}
        for run in after[name]:
            found = holders.get(run, ())
            for other in found if len(found) <= FORMULA else ():
                if other not in taken:
                    shared[other] = shared.get(other, 0) + 1
        best = max(shared, key=shared.get, default=None)
        if best is not None and alike(before[best], after[name]):
            pairs[name] = best
            taken.add(best)

    left, came = unsettled()
    for name in came:
        if name in left:
            pairs[name] = name
    return pairs


def chapter_of(volume, document):
    """The id of the chapter a document sits in, or of its nearest division where there's no chapter."""
    for name in document.path:
        if volume.divisions[name].kind.startswith("chapter"):
            return name
    return document.path[-1] if document.path else None


def by_chapter(volume, names):
    """The chapters that hold these documents, in the file's order, with what each one holds."""
    groups = {}
    for name in names:
        document = volume.documents[name]
        groups.setdefault(chapter_of(volume, document), []).append(document)
    chapters = []
    for name, documents in groups.items():
        chapters.append({
            "id": name,
            "heading": volume.divisions[name].heading if name else "",
            "documents": [document.id for document in documents],
            "days": days_of(documents),
            "date": volume.date_of(name),
        })
    return chapters


def days_of(documents):
    """The first and the last day these documents carry, or None where none has a date.

    The documents dated to one day speak for the rest: an editorial note can cover years. Where
    every document covers a span, the spans do.
    """
    dated = [document for document in documents if document.first_day and document.last_day]
    dated = [document for document in dated if document.first_day == document.last_day] or dated
    if not dated:
        return None
    return [min(document.first_day for document in dated), max(document.last_day for document in dated)]


def pending(volume):
    """What a partly published volume still holds back: its chapters, and the ids held for documents."""
    divisions = [division for division in volume.divisions.values()
                 if division.kind.startswith(("compilation-pending", "chapter-pending", "subchapter-pending"))]
    return {"chapters": [division.heading for division in divisions],
            "documents": sum(len(division.reserved) for division in volume.divisions.values())}


def misreadings(old, new, known):
    """What in the new file the app may read wrongly, and why, as [{"why": ..., "what": [...]}].

    The watch can't run the app's parser. It finds what that parser has never met: a division or an
    element that no volume had when the app's copy was made (`known`, from vocabulary.json), or
    documents the app can't tell apart. A fault the old version had is old news.
    """
    if new.error:
        return [{"why": "unreadable", "what": [new.error]}]
    found = []
    for why, what in sorted(new.faults.items()):
        fresh = [name for name in what if old is None or name not in old.faults.get(why, ())]
        if fresh:
            found.append({"why": why, "what": fresh})
    if known:
        for why, mine, met in (("kind", "kinds", "divisions"), ("element", "elements", "elements")):
            fresh = getattr(new, mine) - set(known[met]) - (getattr(old, mine) if old else set())
            if fresh:
                found.append({"why": why, "what": sorted(fresh)})
    return found


def compare(old, new, known=None):
    """What happened to a volume, from its old version and its new one. Either can be None."""
    was = old is not None and old.is_volume
    now = new is not None and new.is_volume
    told = new if now or old is None else old
    answer = {
        "volume": told.name,
        "title": told.title,
        "kinds": [],
        "size": [old.size if old else None, new.size if new else None],
        "status": [old.status if old else None, new.status if new else None],
        "date": told.date_of(told.name),
        "year": told.year,
    }
    if not was and not now:
        answer["kinds"] = [PLACEHOLDER]
        return answer
    if was and not now:
        answer["kinds"] = [WITHDRAWN]
        answer["documents"] = [len(old.documents), 0]
        answer["chapters"] = by_chapter(old, old.documents)
        return answer

    answer["misread"] = misreadings(old if was else None, new, known)
    if answer["misread"]:
        answer["kinds"].append(MISREAD)
    if not was:
        answer["kinds"].append(NEW)
        answer["kinds"].sort(key=ORDER.index)
        answer["documents"] = [0, len(new.documents)]
        answer["chapters"] = by_chapter(new, new.documents)
        answer["days"] = days_of(new.documents.values())
        answer["pending"] = pending(new)
        return answer
    if new.error or old.error:
        # There is nothing to compare: the file can't be read, or the one before it couldn't.
        answer["kinds"] = answer["kinds"] or [CORRECTED]
        answer["uncompared"] = True
        return answer
    _compare_documents(old, new, answer)
    return answer


def _compare_documents(old, new, answer):
    """Adds to `answer` what happened to a published volume's documents, and around them."""
    before, after = old.documents, new.documents
    pairs = pair(before, after)
    kept = set(pairs.values())
    same = [name for name in after if pairs.get(name) == name]
    added = [name for name in after if name not in pairs]
    removed = [name for name in before if name not in kept]
    reworded = [name for name in same if before[name].words != after[name].words]
    answer.update({
        "documents": [len(before), len(after)],
        "added": added,
        "removed": removed,
        "renumbered": [[pairs[name], name] for name in after if name in pairs and pairs[name] != name],
        # The same documents, in the same places: whose words changed, and whose markup or spacing alone.
        "reworded": reworded,
        "remarked": [name for name in same if before[name].words == after[name].words
                     and before[name].markup != after[name].markup],
        # A document whose text shares little with what stood under its number before.
        "replaced": [name for name in reworded
                     if not alike(runs(before[name].text), runs(after[name].text))],
        "redated": [name for name in same if (before[name].first_day, before[name].last_day)
                    != (after[name].first_day, after[name].last_day)],
        "regrouped": [name for name in same if before[name].path != after[name].path],
        # A document that went, whose id the new file gives to a section.
        "sections": [name for name in removed if name in new.divisions],
        # Divisions that have new dates of their own, where no document came or went to move them.
        "divisions": [name for name in new.divisions if not added and not removed and name in old.divisions
                      and old.divisions[name].dates != new.divisions[name].dates],
        "outside": "text" if old.outside_words != new.outside_words else
                   "markup" if old.outside_markup != new.outside_markup else
                   "page breaks" if old.outside_pages != new.outside_pages and not added and not removed else None,
        "header": old.header != new.header,
        "entries": [[name, old.entries.get(name), new.entries.get(name)]
                    for name in dict.fromkeys([*old.entries, *new.entries])
                    if old.entries.get(name) != new.entries.get(name)],
    })
    if added:
        answer["chapters"] = by_chapter(new, added)
        answer["days"] = days_of([after[name] for name in added])
        answer["pending"] = pending(new)
    for kind, documents in ((ADDED, added), (RENUMBERED, answer["renumbered"]), (REMOVED, removed)):
        if documents:
            answer["kinds"].append(kind)
    if not answer["kinds"] or reworded or answer["remarked"]:
        answer["kinds"].append(CORRECTED)
    answer["kinds"].sort(key=ORDER.index)


def compare_files(name, old, new, known=None):
    """`compare` over two files' bytes, where None is no file."""
    return compare(*(Volume(name, data) if data is not None else None for data in (old, new)), known=known)
