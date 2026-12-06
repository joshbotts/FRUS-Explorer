#!/usr/bin/env python3
"""Measure the voice trial's items, check that every choice and rule is tried, and write the blind pick.

Row Copy-2a of the plan of record from 2026-12-05. Reads `Review.md` in this folder: each item is a `### N.M` section
holding a **Kind** line, a **Before** and an **After** block (quoted with `> `), a **What changed, and why** list whose
entries end with their tags in parentheses — D2.1 to D2.6 for decision 502's six choices, in its order, and A1 to A20
for Appendix A's rules — and a line giving the facts stated twice, read by hand. It then:

- writes each item's figures, before and after, between `<!-- figures N.M -->` and `<!-- /figures -->`: words against
  the copy strategy's budget for the item's kind (§3.3), sentences over 30 words, internal names and numbers of 1,000
  or more without a comma, measured with `proof_metrics.py`'s functions so they compare with Copy-1's baseline, and
  the facts stated twice as the item gives them;
- writes the summary of every item's figures between `<!-- summary -->` and `<!-- /summary -->`;
- writes the coverage matrix between `<!-- coverage -->` and `<!-- /coverage -->`: for each choice and rule, the
  items where it changed something. It fails if one changed nothing;
- writes `Blind-Pick.md`, each item's two texts as A and B with no tags or figures, in an order and with sides drawn
  from a seeded generator, and `Answer-Key.md`, which says which side is which. The seed is written in both.

A plate is measured as the baseline measures it, without its title (its first paragraph) and its credit (the
attribution to the Office of the Historian).

Usage:
    python3 Planning/app-copy-strategy/voice-trial/voice_trial.py [--seed N] [--check]

`--check` writes nothing and fails if a generated part is not what the items give.

Version history:
  1.0 — 2026-12-05 (row Copy-2a): initial implementation
"""
import os
import random
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import proof_metrics as pm  # noqa: E402  (the baseline's rules, one folder up)

SEED = 20261205
REVIEW = os.path.join(HERE, "Review.md")
BLIND = os.path.join(HERE, "Blind-Pick.md")
KEY = os.path.join(HERE, "Answer-Key.md")

# §3.3's budgets, in words. A kind with no budget is measured, not judged.
BUDGETS = {"plate": 100, "caption": 40, "info popover": 80, "settings footer": 40, "alert": 35, "empty state": 25}
CHOICES = [f"D2.{n}" for n in range(1, 7)]
RULES = [f"A{n}" for n in range(1, 21)]
CHOICE_NAMES = {
    "D2.1": "the reader: a researcher who knows FRUS, not the app's insides",
    "D2.2": "write to “you”",
    "D2.3": "contractions on screens, none in exports",
    "D2.4": "American spelling",
    "D2.5": "digits with commas for counts, words for numbers that structure a sentence",
    "D2.6": "“the app” on screen, “FRUS Explorer” in what leaves it, never “we”",
}
RULE_NAMES = {
    "A1": "write to “you”, and say what you can do", "A2": "say who did it",
    "A3": "the editors' work apart from the app's", "A4": "name the thing; don't point at it",
    "A5": "plain, literal verbs", "A6": "the profession's terms",
    "A7": "a method by what the reader sees", "A8": "the condition and the reason",
    "A9": "the specific: people, years, events", "A10": "headings say what the section does",
    "A11": "full sentences of ordinary length", "A12": "fewer em dashes; semicolons and the serial comma",
    "A13": "contractions where the text is conversational", "A14": "no machine detail",
    "A15": "one claim to a sentence", "A16": "every number a count of a named set",
    "A17": "a technical term explained, or not used", "A18": "each fact once",
    "A19": "commas in every count", "A20": "each string stands alone",
}
CREDIT = "Foreign Relations of the United States, published by the Office of the Historian"


class Item:
    """One item of the trial: its number, title, kind, two texts, tags and facts stated twice."""

    def __init__(self, number, title, body):
        self.number, self.title = number, title
        kind = re.search(r"^- \*\*Kind:\*\* ([a-z ]+?)[.,;]", body, re.M)
        self.kind = kind.group(1) if kind else "unknown"
        where = re.search(r"^- \*\*Where a reader meets it:\*\* (.+)$", body, re.M)
        self.where = where.group(1) if where else ""
        self.before = quoted(section(body, "**Before**", "**After**"))
        self.after = quoted(section(body, "**After**", "**What changed, and why**"))
        changes = section(body, "**What changed, and why**", "- **Facts stated twice**")
        self.tags = set(re.findall(r"\b(D2\.[1-6]|A(?:1[0-9]|20|[1-9]))\b", changes))
        twice = re.search(r"^- \*\*Facts stated twice\*\* \(read by hand\): before (\d+), after (\d+)\.", body, re.M)
        self.twice = (int(twice.group(1)), int(twice.group(2))) if twice else None

    def measured(self, paragraphs):
        """The paragraphs the figures count: a plate's without its title and its credit."""
        if self.kind != "plate":
            return paragraphs
        return [p for i, p in enumerate(paragraphs) if i > 0 and not p.startswith(CREDIT)]

    def figures(self, paragraphs, side):
        """This item's figures for one of its texts."""
        counted = self.measured(paragraphs)
        text = "\n".join(counted)
        return {
            "words": sum(len(pm.words(p)) for p in counted),
            "long": len(pm.long_sentences(counted)),
            "internal": len(pm.internal_names(text)),
            "ungrouped": len(pm.ungrouped_numbers(text)),
            "twice": self.twice[side] if self.twice else None,
        }


def section(body, start, end):
    """The text of `body` between the line opening with `start` and the next opening with `end`."""
    match = re.search(re.escape(start) + r"[^\n]*\n(.*?)(?=^" + re.escape(end) + r")", body, re.S | re.M)
    return match.group(1) if match else ""


def quoted(text):
    """The paragraphs of a `> ` block."""
    paragraphs, current = [], []
    for line in text.splitlines():
        if not line.startswith(">"):
            continue
        content = line[1:].strip()
        if content:
            current.append(content)
        elif current:
            paragraphs.append(" ".join(current))
            current = []
    if current:
        paragraphs.append(" ".join(current))
    return paragraphs


def read_items(review):
    """The items of the review file, in order."""
    heads = list(re.finditer(r"^### (\d+\.\d+) (.+)$", review, re.M))
    items = []
    for i, head in enumerate(heads):
        end = heads[i + 1].start() if i + 1 < len(heads) else len(review)
        items.append(Item(head.group(1), head.group(2), review[head.end():end]))
    return items


def figures_table(item):
    """The figures block of one item."""
    before, after = item.figures(item.before, 0), item.figures(item.after, 1)
    budget = BUDGETS.get(item.kind)
    words = "Words" + (f" (budget {budget})" if budget else " (no budget)")
    if item.kind == "plate":
        words += ", without the title and the credit"
    rows = [f"| | {words} | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |",
            "|---|---|---|---|---|---|"]
    for name, f in (("Before", before), ("After", after)):
        twice = "—" if f["twice"] is None else str(f["twice"])
        rows.append(f"| {name} | {f['words']:,} | {f['long']} | {f['internal']} | {f['ungrouped']} | {twice} |")
    return "\n".join(rows)


def summary_table(items):
    """Every item's figures, before → after, with the totals."""
    rows = ["| Item | Kind | Words | Over budget | Sentences over 30 words | Internal names | Counts without commas"
            " | Facts stated twice |",
            "|---|---|---|---|---|---|---|---|"]
    totals = [0] * 10
    for item in items:
        b, a = item.figures(item.before, 0), item.figures(item.after, 1)
        budget = BUDGETS.get(item.kind)
        over = ("—" if budget is None else
                f"{'yes' if b['words'] > budget else 'no'} → {'yes' if a['words'] > budget else 'no'}")
        twice = "—" if item.twice is None else f"{b['twice']} → {a['twice']}"
        rows.append(f"| {item.number} | {item.kind} | {b['words']:,} → {a['words']:,} | {over} | {b['long']} → {a['long']}"
                    f" | {b['internal']} → {a['internal']} | {b['ungrouped']} → {a['ungrouped']} | {twice} |")
        for i, key in enumerate(("words", "long", "internal", "ungrouped", "twice")):
            totals[2 * i] += b[key] or 0
            totals[2 * i + 1] += a[key] or 0
    rows.append(f"| **All {len(items)}** | | **{totals[0]:,} → {totals[1]:,}** | | **{totals[2]} → {totals[3]}**"
                f" | **{totals[4]} → {totals[5]}** | **{totals[6]} → {totals[7]}** | **{totals[8]} → {totals[9]}** |")
    return "\n".join(rows)


def coverage_table(items):
    """For each choice and rule, the items where it changed something; and those where none did."""
    rows = ["| | What it asks | Items where it changed something | Items |", "|---|---|---|---|"]
    missing = []
    for tag in CHOICES + RULES:
        found = [item.number for item in items if tag in item.tags]
        if not found:
            missing.append(tag)
        name = CHOICE_NAMES.get(tag) or RULE_NAMES[tag]
        rows.append(f"| {tag} | {name} | {', '.join(found) or '**none**'} | {len(found)} |")
    return "\n".join(rows), missing


def replace_between(text, start, end, new):
    """`text` with what lies between the markers `start` and `end` replaced by `new`."""
    pattern = re.compile(re.escape(start) + r".*?" + re.escape(end), re.S)
    if not pattern.search(text):
        raise SystemExit(f"Review.md has no {start} … {end}")
    return pattern.sub(lambda _: f"{start}\n{new}\n{end}", text, count=1)


def blind_files(items, seed):
    """The blind pick and its answer key, both from one seeded generator."""
    rng = random.Random(seed)
    order = items[:]
    rng.shuffle(order)
    sides = [rng.random() < 0.5 for _ in order]  # True: the new text is A
    head = (f"Seed {seed}, Python's `random.Random`: the order is a shuffle of the items, and each item's sides are"
            " drawn after it, one draw per item in that order.")
    pick = ["# The voice trial: the blind pick (row Copy-2a)", "",
            "For each pair, which would you rather a reader met? Mark A, B or neither, and a word on why if one comes."
            " The pairs are the review file's items in a shuffled order, with no tags or figures, and either text may be"
            " the app's. The answers are in `Answer-Key.md`: read it after you pick.", "", head, ""]
    key = ["# The voice trial: the answer key (row Copy-2a)", "",
           "Which side of each pair in `Blind-Pick.md` is the app's text now, and which is the text in the voice.",
           "", head, "", "| Pair | Item | A | B |", "|---|---|---|---|"]
    for n, (item, new_is_a) in enumerate(zip(order, sides), start=1):
        a, b = (item.after, item.before) if new_is_a else (item.before, item.after)
        where = item.where[:1].upper() + item.where[1:]
        pick += [f"## Pair {n}", "", f"*{where}*", "", "**A**", ""] + block(a) + ["", "**B**", ""] + block(b)
        pick += ["", "Your pick: A / B / neither", ""]
        key.append(f"| {n} | {item.number} {item.title} | {'new' if new_is_a else 'now'} | {'now' if new_is_a else 'new'} |")
    return "\n".join(pick).rstrip() + "\n", "\n".join(key) + "\n"


def block(paragraphs):
    """Paragraphs as a `> ` block."""
    lines = []
    for i, p in enumerate(paragraphs):
        if i:
            lines.append(">")
        lines.append(f"> {p}")
    return lines


def main(argv):
    seed = int(argv[argv.index("--seed") + 1]) if "--seed" in argv else SEED
    check = "--check" in argv
    with open(REVIEW, encoding="utf-8") as f:
        review = f.read()
    items = read_items(review)
    problems = [f"{i.number}: no **Kind** line" for i in items if i.kind == "unknown"]
    problems += [f"{i.number}: an empty Before or After" for i in items if not i.before or not i.after]
    problems += [f"{i.number}: no facts-stated-twice line" for i in items if i.twice is None]
    problems += [f"{i.number}: no tag" for i in items if not i.tags]
    new = review
    for item in items:
        new = replace_between(new, f"<!-- figures {item.number} -->", "<!-- /figures -->", figures_table(item))
    new = replace_between(new, "<!-- summary -->", "<!-- /summary -->", summary_table(items))
    coverage, missing = coverage_table(items)
    new = replace_between(new, "<!-- coverage -->", "<!-- /coverage -->", coverage)
    problems += [f"{tag} changed nothing in any item" for tag in missing]
    blind, key = blind_files(items, seed)
    if check:
        stale = [name for name, path, text in (("Review.md", REVIEW, new), ("Blind-Pick.md", BLIND, blind),
                                               ("Answer-Key.md", KEY, key))
                 if not os.path.exists(path) or open(path, encoding="utf-8").read() != text]
        problems += [f"{name} is not what the items give: run without --check" for name in stale]
    else:
        for path, text in ((REVIEW, new), (BLIND, blind), (KEY, key)):
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)
    print(f"{len(items)} items; seed {seed}; " + ("checked" if check else "written"))
    for problem in problems:
        print("problem:", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
