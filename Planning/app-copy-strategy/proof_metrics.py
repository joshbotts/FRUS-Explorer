#!/usr/bin/env python3
"""Measure the export proofs against the word budgets of the copy strategy (§3.3): the readability report (§3.4).

Reads the proofs `ExportProofTests` writes to `Docs/EditableContent/Proofs/` and, for each export in each situation,
rebuilds the text a reader gets (a variant is rebuilt from the export it differs from) and measures it:

- words on the plate without its title and its credit, against the plate's budget of 100, or, for an image that
  prints a caption in place of a plate (the Word Cloud's), words in the caption, against the caption's budget of 40;
- words in the CSV's method block, which the plate points to and which has no budget;
- sentences over 30 words, on each;
- internal names, flagged for reading by hand: paths and file names, `frus:` attributes, hexadecimal digests,
  code identifiers and issue numbers;
- numbers of 1,000 or more written without a comma, years aside, flagged for reading by hand.

Words and sentences follow `stats.py`: a word is a run of letters, and a sentence ends at a full stop, question or
exclamation mark followed by a capital, a quotation mark or a parenthesis. A flag is a candidate, not a verdict:
the baseline report says which are confirmed.

Since 1.1 the report counts as decision 608 reads the budget, and a reader counts words:

- **What is counted:** a plate's paragraphs only, not its title, its facts line, its source line or its pointer to the
  method (608). The budget is 100 words, or 125 when the plate has a scope's sentence (a paragraph keyed
  `….plate.scope…`, which over a scope may stand in the place of the opening).
- **What a word is:** a run of letters, or a number written as one (314,616 or 1961–1963's two years), since a reader
  reads a number as a word. Until 1.1 numbers were left out, which put the chronology's opening over Kennedy's term
  at 27 words where a reader counts 33 (decision 625).
- **Where a sentence ends:** at a full stop, question or exclamation mark, also when a closing quotation mark follows
  it (`.”`), which every quoted scope name puts there; until 1.1 two such sentences were read as one (625).

`words()` and `sentences()` keep the first measure for the scripts that import them (Copy-2a's `voice_trial.py`), so
their figures still compare with the baseline's; the report uses `reader_words()` and `reader_sentences()`.

Usage:
    python3 Planning/app-copy-strategy/proof_metrics.py [proofs folder] [--json]

Copy-2a's `voice_trial.py` and Copy-3 measure with these functions, so their figures compare with the baseline's.

Version history:
  1.0 — 2026-12-05 (row Copy-1): initial implementation, with an image's caption measured against the caption's
        budget where the image prints one in place of a plate
  1.1 — 2026-12-08 (row Copy-4): the readability report — the plate's paragraphs alone against 100 words, or 125 with
        a scope's sentence (decision 608); numbers counted as words; a sentence ends at `.”` (decision 625); words
        per sentence and the longest sentence on each plate
  1.2 — 2026-12-13 (row L126): a plate ends at the proof's next heading, so the lines only a figure's method holds
        are not counted as its plate
"""
import json
import os
import re
import sys

WORD = re.compile(r"[A-Za-z][A-Za-z’'-]*")
BUDGET_PLATE = 100
BUDGET_PLATE_SCOPED = 125
READER_WORD = re.compile(r"[A-Za-z][A-Za-z’'-]*|\d[\d,.]*\d|\d")
BUDGET_CAPTION = 40
LONG_SENTENCE = 30


def words(text):
    """The words of `text`, as `stats.py` counts them: runs of letters, format specifiers removed."""
    return WORD.findall(re.sub(r"%\d?\$?[@a-z]+|\\\([^)]*\)", " ", text))


def sentences(text):
    """The sentences of `text`, as `stats.py` splits them."""
    parts = [p for p in re.split(r"(?<=[.!?])\s+(?=[A-Z“\"(])", text.strip()) if words(p)]
    return parts or ([text] if words(text) else [])


def reader_words(text):
    """The words of `text` as a reader counts them: runs of letters, and numbers, format specifiers removed."""
    return READER_WORD.findall(re.sub(r"%\d?\$?[@a-z]+|\\\([^)]*\)", " ", text))


def reader_sentences(text):
    """The sentences of `text`, ended also at a mark inside a closing quotation mark (`.”`)."""
    parts = [p for p in re.split(r"(?:(?<=[.!?])|(?<=[.!?][”’\"]))\s+(?=[A-Z“\"(])", text.strip()) if reader_words(p)]
    return parts or ([text] if reader_words(text) else [])


INTERNAL = [
    ("path or file name", re.compile(r"\b[\w.-]+\.(?:json|swift|py|bin|txt|csv|md)\b|\b[\w-]+(?:/[\w.-]+)+/?")),
    ("frus: attribute", re.compile(r"\bfrus:[\w-]+")),
    ("hex digest", re.compile(r"\b(?=[0-9a-f]*[a-f])(?=[0-9a-f]*[0-9])[0-9a-f]{7,64}\b")),
    ("identifier", re.compile(r"\b[a-z]+(?:[A-Z][a-z0-9]*)+\b|\b[a-z0-9]+(?:_[a-z0-9]+)+\b")),
    ("issue number", re.compile(r"(?<![\w&])#\d{2,5}\b")),
]
UNGROUPED = re.compile(r"(?<![\d.,/:\w-])(\d{4,})(?![\d,]*\d)(?![\w])")


def internal_names(text):
    """Candidate internal names in `text`, each as (kind, token), in order of kind."""
    found = []
    for kind, pattern in INTERNAL:
        for match in pattern.finditer(text):
            token = match.group(0)
            if kind == "path or file name" and "/" in token and not re.search(r"[A-Za-z]", token.replace("/", "")):
                continue  # a date or a ratio, such as 1961/63
            found.append((kind, token))
    return found


def ungrouped_numbers(text):
    """Numbers of 1,000 or more written without a comma, a four-digit year from 1800 to 2099 aside."""
    found = []
    for match in UNGROUPED.finditer(text):
        token = match.group(1)
        if len(token) == 4 and 1800 <= int(token) <= 2099:
            continue
        found.append(token)
    return found


def long_sentences(paragraphs):
    """The sentences of `paragraphs` over 30 words, each with its count."""
    out = []
    for paragraph in paragraphs:
        for sentence in sentences(paragraph):
            count = len(words(sentence))
            if count > LONG_SENTENCE:
                out.append((count, sentence))
    return out


# MARK: - Reading a proof

PARAGRAPH_REF = re.compile(r"¶(\d+)(?:–¶(\d+))?")


def paragraph_numbers(reference):
    """The numbers in "¶3–¶11", "¶3–¶5 and ¶9" or "¶3, ¶5 and ¶9"."""
    numbers = []
    for first, last in PARAGRAPH_REF.findall(reference):
        numbers += list(range(int(first), int(last or first) + 1))
    return numbers


class Export:
    """One export in one situation: its plate's paragraphs with their roles, and its CSV preamble's lines."""

    def __init__(self, proof, situation, title):
        self.proof, self.situation, self.title = proof, situation, title
        self.plate = []  # [(role, text)]
        self.keys = []  # each plate paragraph's keys, in order
        self.scoped = False  # whether a paragraph is a scope's sentence
        self.caption = None  # the one line an image prints in place of a plate
        self.csv = []  # the preamble's lines, "#"-prefixed, with a plate reference expanded
        self.has_figure = False

    def plate_body(self):
        """The plate without its title and its credit."""
        return [text for role, text in self.plate if role not in ("title", "credit")]

    def plate_paragraphs(self):
        """The plate's paragraphs as decision 608 counts them: not the title, the facts line, the source line or the
        pointer to the method."""
        return [text for role, text in self.plate if role not in ("title", "facts", "credit", "data pointer")]

    def method_block(self):
        """The CSV's method lines: after "Method and caveats", up to the blank line before the credit."""
        body = [line[2:] if line.startswith("# ") else "" for line in self.csv]
        try:
            start = body.index("Method and caveats") + 1
        except ValueError:
            return []
        end = len(body) - 2 if len(body) >= 2 else len(body)
        return [line for line in body[start:end] if line]


def read_proof(path):
    """The exports of one proof, in order."""
    name = os.path.basename(path)
    lines = open(path, encoding="utf-8").read().split("\n")
    exports, situation, current, base = [], None, None, None
    mode = None  # "plate", "csv", "variant"
    i = 0
    pending_quote = None
    while i < len(lines):
        line = lines[i]
        if line.startswith("## "):
            situation = line[3:]
            current = None
            mode = None
        elif line.startswith("### "):
            current = Export(name, situation, line[4:])
            exports.append(current)
            mode = None
        elif line == "#### The figure's plate":
            mode = "plate"
            current.has_figure = True
        elif line == "#### The CSV's preamble":
            mode = "csv"
        elif line == "#### The image's caption":
            mode = "caption"
        elif line.startswith("#### "):
            mode = None  # another part of the export, such as the lines only a figure's method holds
        elif mode == "caption" and line.startswith("> "):
            current.caption = line[2:]
            mode = None
        elif line == "Everything else is as above. What differs:":
            mode = "variant"
            base = next(e for e in reversed(exports[:-1]) if e.situation == current.situation and e.csv)
            current.has_figure = base.has_figure
            current.variant_of = base
            current.plate_added, current.plate_removed = [], []
            current.caption_replaced = None
            current.csv_added, current.csv_removed = [], []
        elif mode == "plate" and line.startswith("> "):
            role_line = lines[i + 2] if i + 2 < len(lines) else ""
            role = role_line.split(" · ")[1] if role_line.startswith("¶") and " · " in role_line else "caveat"
            current.plate.append((role, line[2:]))
            keys = re.findall(r"`([^`]+)`", role_line) if role_line.startswith("¶") else []
            current.keys.append(keys)
            current.scoped = current.scoped or any(".plate.scope" in key for key in keys)
        elif mode == "csv" and line == "```text":
            i += 1
            while lines[i] != "```":
                block_line = lines[i]
                reference = re.match(r"# \[the figure's (.+), word for word\]$", block_line)
                if reference:
                    for number in paragraph_numbers(reference.group(1)):
                        current.csv.append("# " + current.plate[number - 1][1])
                else:
                    current.csv.append(block_line)
                i += 1
            mode = None
        elif mode == "variant":
            if line.startswith("> "):
                pending_quote = line[2:]
            elif pending_quote is not None and line.startswith("¶"):
                current.plate_added.append((int(re.match(r"¶(\d+)", line).group(1)), pending_quote))
                pending_quote = None
            elif pending_quote is not None and line.startswith("Its image's caption"):
                current.caption_replaced = pending_quote
                pending_quote = None
            elif line.startswith("Its plate does not print: “"):
                current.plate_removed.append(line[len("Its plate does not print: “"):-1])
            elif line == "```text":
                text = lines[i + 1]
                number_line = lines[i + 4] if i + 4 < len(lines) else ""
                number = re.match(r"Line (\d+) of its CSV", number_line)
                current.csv_added.append((int(number.group(1)) if number else 0, text))
                i += 2
            elif line.startswith("Its CSV does not print: `"):
                current.csv_removed.append(line[len("Its CSV does not print: `"):-1])
        i += 1
    for export in exports:
        if hasattr(export, "variant_of"):
            rebuild(export)
    return exports


def rebuild(export):
    """A variant's plate and CSV, from the export it differs from."""
    base = export.variant_of
    export.caption = export.caption_replaced or base.caption
    export.scoped = base.scoped
    if export.has_figure:
        plate = [(role, text) for role, text in base.plate if text not in export.plate_removed]
        for number, text in sorted(export.plate_added):
            role = "facts" if " · " in text and number == 2 else ("title" if number == 1 else "caveat")
            plate.insert(min(number - 1, len(plate)), (role, text))
        export.plate = plate
    csv = [line for line in base.csv if line not in export.csv_removed]
    for number, text in sorted(export.csv_added):
        csv.insert(min(number - 1, len(csv)), text)
    export.csv = csv


# MARK: - Measuring

def measure(export):
    """An export's figures."""
    plate = export.plate_body() if export.has_figure else []
    caption = [export.caption] if export.caption else []
    method = export.method_block()
    every = plate + caption + method + [line[2:] for line in export.csv if line.startswith("# ")]
    names = []
    for kind, token in (pair for text in dict.fromkeys(every) for pair in internal_names(text)):
        if (kind, token) not in names:
            names.append((kind, token))
    numbers = []
    for token in (n for text in dict.fromkeys(every) for n in ungrouped_numbers(text)):
        if token not in numbers:
            numbers.append(token)
    plate_words = sum(len(words(p)) for p in plate) if export.has_figure else None
    paragraphs = export.plate_paragraphs() if export.has_figure else []
    budget = BUDGET_PLATE_SCOPED if export.scoped else BUDGET_PLATE
    counted = sum(len(reader_words(p)) for p in paragraphs) if export.has_figure else None
    plate_sentences = [len(reader_words(t)) for p in paragraphs for t in reader_sentences(p)]
    caption_words = len(words(export.caption)) if export.caption else None
    return {
        "proof": export.proof,
        "situation": export.situation,
        "export": export.title,
        "figure": export.has_figure,
        "plate_words": plate_words,
        "over_budget": None if plate_words is None else plate_words - BUDGET_PLATE,
        "caption_words": caption_words,
        "caption_over_budget": None if caption_words is None else caption_words - BUDGET_CAPTION,
        "plate_long_sentences": len(long_sentences(plate)),
        "words_608": counted,
        "budget_608": budget if export.has_figure else None,
        "over_608": None if counted is None else counted - budget,
        "sentences_608": len(plate_sentences),
        "words_per_sentence_608": round(sum(plate_sentences) / len(plate_sentences), 1) if plate_sentences else None,
        "over_30_608": sum(1 for n in plate_sentences if n > LONG_SENTENCE),
        "longest_608": max(plate_sentences or [0]),
        "method_words": sum(len(words(m)) for m in method),
        "method_long_sentences": len(long_sentences(method)),
        "longest_sentence": max([c for c, _ in long_sentences(plate + method)] or [0]),
        "internal_names": [f"{kind}: {token}" for kind, token in names],
        "ungrouped_numbers": numbers,
    }


def main(argv):
    as_json = "--json" in argv
    args = [a for a in argv[1:] if a != "--json"]
    folder = args[0] if args else os.path.join(os.path.dirname(__file__), "..", "..", "Docs", "EditableContent", "Proofs")
    rows = []
    for name in sorted(os.listdir(folder)):
        if name.endswith(".md") and name != "README.md":
            rows += [measure(e) for e in read_proof(os.path.join(folder, name))]
    if as_json:
        print(json.dumps(rows, indent=1, ensure_ascii=False))
        return
    if "--first-measure" not in argv:
        print_readability(rows)
        return
    current = None
    for row in rows:
        if row["proof"] != current:
            current = row["proof"]
            print(f"\n## {current}\n")
            print("| Situation | Export | Plate words | Over budget | Long sentences (plate / CSV) | CSV method words | Internal names | Counts without commas |")
            print("|---|---|---:|---:|---|---:|---|---|")
        plate = "—" if row["plate_words"] is None else str(row["plate_words"])
        over = "—" if row["over_budget"] is None else f"{row['over_budget']:+d}"
        if row["plate_words"] is None and row["caption_words"] is not None:
            plate = f"{row['caption_words']} (caption)"
            over = f"{row['caption_over_budget']:+d} (of 40)"
        names = "; ".join(row["internal_names"]) or "none"
        numbers = ", ".join(row["ungrouped_numbers"]) or "none"
        print(f"| {row['situation']} | {row['export']} | {plate} | {over} | {row['plate_long_sentences']} / "
              f"{row['method_long_sentences']} | {row['method_words']} | {names} | {numbers} |")


def print_readability(rows):
    """The readability report: each plate by decision 608's measure, with its sentences."""
    current = None
    for row in rows:
        if row["words_608"] is None:
            continue
        if row["proof"] != current:
            current = row["proof"]
            print(f"\n## {current}\n")
            print("| Situation | Export | Words | Budget | Over | Sentences | Words per sentence | Over 30 | Longest | Internal names | Counts without commas |")
            print("|---|---|---:|---:|---:|---:|---:|---:|---:|---|---|")
        over = f"{row['over_608']:+d}"
        names = "; ".join(row["internal_names"]) or "none"
        numbers = ", ".join(row["ungrouped_numbers"]) or "none"
        print(f"| {row['situation']} | {row['export']} | {row['words_608']} | {row['budget_608']} | {over} | "
              f"{row['sentences_608']} | {row['words_per_sentence_608']} | {row['over_30_608']} | {row['longest_608']} | "
              f"{names} | {numbers} |")


if __name__ == "__main__":
    main(sys.argv)
