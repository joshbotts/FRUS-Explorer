#!/usr/bin/env python3
"""Pair the website's prose blocks before and after a revision, the shape extract_pairs.py writes.

Usage: web_pairs.py OLD.html NEW.html LABEL [PROPOSALS.md]  → JSONL on stdout.

A block is the text of a <p>, <li>, heading, caption, cell or quotation, six words or more. With
PROPOSALS.md, a pair whose new text shares a run of eight words with that file is left out (it was
proposed by a session and applied on the owner's word, not typed by the owner); the count left out
goes to stderr. Read-only.
"""
import difflib, json, re, sys
from html.parser import HTMLParser

BLOCK = {'p', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'figcaption', 'dt', 'dd', 'blockquote', 'td', 'th', 'summary'}


class Blocks(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out, self.buf, self.skip = [], [], 0

    def flush(self):
        s = re.sub(r'\s+', ' ', ''.join(self.buf)).strip()
        self.buf = []
        if len(re.findall(r"[A-Za-z’']+", s)) >= 6:
            self.out.append(s)

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style'):
            self.skip += 1
        if tag in BLOCK:
            self.flush()

    def handle_endtag(self, tag):
        if tag in ('script', 'style'):
            self.skip -= 1
        if tag in BLOCK:
            self.flush()

    def handle_data(self, d):
        if not self.skip:
            self.buf.append(d)


def blocks(path):
    p = Blocks()
    p.feed(open(path, encoding='utf-8').read())
    p.flush()
    return p.out


def norm(s):
    return re.sub(r'[^a-z0-9]+', ' ', s.lower())


old, new, label = blocks(sys.argv[1]), blocks(sys.argv[2]), sys.argv[3]
proposals = norm(open(sys.argv[4], encoding='utf-8').read()) if len(sys.argv) > 4 else None
left_out = 0
sm = difflib.SequenceMatcher(a=old, b=new, autojunk=False)
for tag, i1, i2, j1, j2 in sm.get_opcodes():
    if tag != 'replace':
        continue
    used = set()
    for o in old[i1:i2]:
        best, score = None, 0.0
        for k, n in enumerate(new[j1:j2]):
            if k in used:
                continue
            r = difflib.SequenceMatcher(a=o, b=n, autojunk=False).ratio()
            if r > score:
                best, score = k, r
        if best is None or not 0.30 <= score < 0.999:
            continue
        used.add(best)
        n = new[j1:j2][best]
        if proposals is not None:
            w = norm(n).split()
            if any(' '.join(w[i:i + 8]) in proposals for i in range(max(1, len(w) - 7))):
                left_out += 1
                continue
        print(json.dumps({'commit': label, 'file': label, 'old': o, 'new': n,
                          'similarity': round(score, 3)}, ensure_ascii=False))
if proposals is not None:
    print(f'{label}: {left_out} pairs left out as applied proposals', file=sys.stderr)
