#!/usr/bin/env python3
"""Count, before → after, the markers each candidate voice rule predicts, per group of pairs.

Usage: evidence.py LABEL=a.jsonl,b.jsonl ...   (pairs from extract_pairs.py or web_pairs.py)
Read-only. Each marker is a regular expression counted in every pair's old and new text.
"""
import collections, difflib, json, re, sys

WORD = re.compile(r"[A-Za-z][A-Za-z’'-]*")


def words(s):
    return WORD.findall(re.sub(r'%\d?\$?[@a-z]+|\\\([^)]*\)', ' ', s))


def sentences(s):
    parts = [p for p in re.split(r'(?<=[.!?])\s+(?=[A-Z“"(])', s.strip()) if words(p)]
    return parts or [s]


MARKERS = collections.OrderedDict([
    ('you / your', r'\byou(?:r|rs|rself)?\b'),
    ('the app / FRUS Explorer', r'\bthe app\b|FRUS Explorer'),
    ('editors / historians', r'\b(?:editors?|historians?|editorial)\b'),
    ('AI / model', r'\bAI\b|\bmodel\b'),
    ('because', r'\bbecause\b'),
    ('it / its / this / these', r'\b(?:it|its|this|these|those)\b'),
    ('never', r'\bnever\b'),
    ('given', r'\bgiven\b'),
    ("says / say", r'\b(?:says|say)\b'),
    ("app’s, editors’ …", r"\b(?:app|editors|record|series|volume|document)[’']s?\b(?=\s)"),
    ('em dash', r'—| – '),
    ('colon', r':\s'),
    ('semicolon', r';'),
    ('parenthesis', r'\('),
    ("contraction (n’t ’re ’ll ’ve ’d ’m)", r"\b\w+(?:n[’']t|[’'](?:re|ll|ve|d|m))\b"),
])


def comma_before_conjunction(old, new):
    """Commas put in, and taken out, directly before 'and' or 'or' after the same word."""
    added = removed = 0
    a, b = old.split(), new.split()
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(a=a, b=b, autojunk=False).get_opcodes():
        if tag != 'replace' or i2 - i1 != j2 - j1:
            continue
        for k in range(i2 - i1):
            x, y = a[i1 + k], b[j1 + k]
            if y == x + ',' and j1 + k + 1 < len(b) and b[j1 + k + 1] in ('and', 'or'):
                added += 1
            if x == y + ',' and i1 + k + 1 < len(a) and a[i1 + k + 1] in ('and', 'or'):
                removed += 1
    return added, removed


groups = collections.OrderedDict()
for arg in sys.argv[1:]:
    label, _, paths = arg.partition('=')
    groups[label] = [json.loads(l) for p in paths.split(',') for l in open(p, encoding='utf-8')]

print('marker'.ljust(38) + ''.join(label[:16].rjust(18) for label in groups))
for name, rx in MARKERS.items():
    row = name.ljust(38)
    for rows in groups.values():
        o = sum(len(re.findall(rx, r['old'])) for r in rows)
        n = sum(len(re.findall(rx, r['new'])) for r in rows)
        row += f'{o:>9} → {n:<6}'
    print(row)
row = 'comma put in / taken out before and, or'.ljust(38)
for rows in groups.values():
    pairs = [comma_before_conjunction(r['old'], r['new']) for r in rows]
    row += f'{"+" + str(sum(p[0] for p in pairs)):>9} / {"-" + str(sum(p[1] for p in pairs)):<6}'
print(row)
for side in ('old', 'new'):
    row = f'sentences over 30 / 40 words ({side})'.ljust(38)
    for rows in groups.values():
        lens = [len(words(s)) for r in rows for s in sentences(r[side])]
        row += f'{100 * sum(x > 30 for x in lens) / len(lens):>8.0f}% / {100 * sum(x > 40 for x in lens) / len(lens):.0f}%  '
    print(row)
