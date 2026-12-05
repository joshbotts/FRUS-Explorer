#!/usr/bin/env python3
"""Summarise how the owner's edits change the text: length, sentences, punctuation, words."""
import collections, json, re, statistics, sys

def load(paths):
    rows = []
    for p in paths:
        for line in open(p, encoding='utf-8'):
            rows.append(json.loads(line))
    return rows

WORD = re.compile(r"[A-Za-z][A-Za-z’'-]*")
def words(s): return WORD.findall(re.sub(r'%\d?\$?[@a-z]+|\\\([^)]*\)', ' ', s))
def sentences(s):
    parts = [p for p in re.split(r'(?<=[.!?])\s+(?=[A-Z“"(])', s.strip()) if words(p)]
    return parts or [s]

CONTRACTION = re.compile(r"\b\w+(?:n[’']t|[’'](?:s|re|ll|ve|d|m))\b", re.I)
PASSIVE = re.compile(r"\b(?:is|are|was|were|be|been|being)\s+(?:\w+ly\s+)?\w+(?:ed|en)\b", re.I)

def feats(s):
    w = words(s); ss = sentences(s)
    return dict(words=len(w), sents=len(ss), maxsent=max(len(words(x)) for x in ss),
                you=len(re.findall(r'\byou(?:r|rs|rself)?\b', s, re.I)),
                contractions=len(CONTRACTION.findall(s)), semicolons=s.count(';'),
                dashes=s.count('—') + s.count(' – '), colons=len(re.findall(r':\s', s)),
                parens=s.count('('), passive=len(PASSIVE.findall(s)),
                this_app=len(re.findall(r'\bthis app\b', s, re.I)),
                the_app=len(re.findall(r'\bthe app\b', s, re.I)),
                frus_explorer=len(re.findall(r'FRUS Explorer', s)))

def report(label, rows):
    if not rows: return
    o = [feats(r['old']) for r in rows]; n = [feats(r['new']) for r in rows]
    tot = lambda xs, k: sum(x[k] for x in xs)
    shorter = sum(1 for a, b in zip(o, n) if b['words'] < a['words'])
    longer = sum(1 for a, b in zip(o, n) if b['words'] > a['words'])
    ratios = [b['words'] / a['words'] for a, b in zip(o, n) if a['words']]
    print(f"\n== {label}: {len(rows)} pairs; shorter {shorter}, longer {longer}, same {len(rows)-shorter-longer}; "
          f"median new/old words {statistics.median(ratios):.2f}")
    print(f"   words {tot(o,'words')} → {tot(n,'words')}; sentences {tot(o,'sents')} → {tot(n,'sents')}; "
          f"words/sentence {tot(o,'words')/tot(o,'sents'):.1f} → {tot(n,'words')/tot(n,'sents'):.1f}; "
          f"longest-sentence median {statistics.median(x['maxsent'] for x in o)} → {statistics.median(x['maxsent'] for x in n)}")
    for k in ('you','contractions','semicolons','dashes','colons','parens','passive','this_app','the_app','frus_explorer'):
        print(f"   {k:13s} {tot(o,k):4d} → {tot(n,k):4d}")
    removed, added = collections.Counter(), collections.Counter()
    for r in rows:
        a = collections.Counter(w.lower() for w in words(r['old']))
        b = collections.Counter(w.lower() for w in words(r['new']))
        removed.update(a - b); added.update(b - a)
    print('   removed most:', ', '.join(f'{w} {c}' for w, c in removed.most_common(45)))
    print('   added most:  ', ', '.join(f'{w} {c}' for w, c in added.most_common(45)))

if __name__ == '__main__':
    groups = collections.OrderedDict()
    for arg in sys.argv[1:]:
        label, _, paths = arg.partition('=')
        groups[label] = load(paths.split(','))
    for label, rows in groups.items():
        report(label, rows)
