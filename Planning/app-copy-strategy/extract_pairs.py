#!/usr/bin/env python3
"""Extract before→after pairs of user-facing prose from the owner's write-back commits.

For each commit, every changed Swift file is read at the commit's first parent and at the
commit; the prose-like string literals of each version (single-line or triple-quoted, six
words or more) are aligned in order with difflib, and each replaced literal is paired with
its most similar replacement. Writes one JSON object per pair to stdout.
"""
import difflib, json, re, subprocess, sys

REPO = sys.argv[1]
COMMITS = sys.argv[2:]

LIT = re.compile(r'"""\s*\n(.*?)\n\s*"""|"((?:[^"\\\n]|\\.)*)"', re.S)
KEYISH = re.compile(r'^[a-z][A-Za-z0-9]*(\.[A-Za-z0-9_]+)+( ?%[@a-z$0-9]+)*$')


def git(*args):
    return subprocess.run(['git', '-C', REPO, *args], capture_output=True, text=True).stdout


def prose(text):
    out = []
    for m in LIT.finditer(text):
        s = m.group(1) if m.group(1) is not None else m.group(2)
        if s is None:
            continue
        s = re.sub(r'\\\n\s*', '', s)            # a line continuation inside a """ literal
        s = re.sub(r'\n\s*', ' ', s).strip()
        if KEYISH.match(s):
            continue
        if len(re.findall(r"[A-Za-z’']+", s)) >= 6:
            out.append(s)
    return out


for commit in COMMITS:
    parent = git('rev-parse', commit + '^1').strip()
    files = [f for f in git('diff', '--name-only', parent, commit, '--', '*.swift').split() if f]
    for f in files:
        if '/FRUSExplorerTests/' in '/' + f or '/FRUSExplorerUITests/' in '/' + f or f.endswith('Tests.swift'):
            continue
        old = prose(git('show', f'{parent}:{f}'))
        new = prose(git('show', f'{commit}:{f}'))
        sm = difflib.SequenceMatcher(a=old, b=new, autojunk=False)
        for tag, i1, i2, j1, j2 in sm.get_opcodes():
            if tag != 'replace':
                continue
            olds, news = old[i1:i2], new[j1:j2]
            used = set()
            for o in olds:
                best, score = None, 0.0
                for k, n in enumerate(news):
                    if k in used:
                        continue
                    r = difflib.SequenceMatcher(a=o, b=n, autojunk=False).ratio()
                    if r > score:
                        best, score = k, r
                if best is not None and 0.30 <= score < 0.999:
                    used.add(best)
                    print(json.dumps({'commit': commit, 'file': f, 'old': o, 'new': news[best],
                                      'similarity': round(score, 3)}, ensure_ascii=False))
