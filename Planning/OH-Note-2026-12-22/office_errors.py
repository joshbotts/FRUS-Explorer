#!/usr/bin/env python3
"""Every figure and every list in Planning/OH-Note-2026-12-22.md, the draft note to the Office of the
Historian about errors in its Foreign Relations files. Read-only; Python 3.9 or later, nothing to install.

  python3 -I Planning/OH-Note-2026-12-22/office_errors.py <clone of HistoryAtState/frus>
      Reads the files as they stood at BASE (the commit below), checks every verdict against them,
      and writes the lists (one CSV for each kind of error) and summary.txt beside this script.
      It stops, and writes nothing, when a rule finds a date or a link that no verdict covers, or
      when a verdict names something that is not there.

  python3 -I Planning/OH-Note-2026-12-22/office_errors.py <clone> --at <commit> [--out <folder>]
      Says what still stands at a later commit. Each row is looked for by the words round it, not by its
      line, so it is found after lines or document numbers have moved. Prints the counts, and writes the
      same lists to <folder> (standing-at-<commit> in the current folder unless given), each row with its
      state (stands, corrected, changed, not found) and its line at that commit. New dates and links that
      a rule finds in the files that changed are listed as unread.

It reads the commits from git, so the clone's working copy does not matter and is not touched. Either run
takes one to two minutes with four processes. Three lists of earlier reports are read too, to leave out
what they already hold:
OH-Report-2026-10-01/dates.csv and cross-references.csv (the Office's issue of October 2026), and
OH-Note-2026-11-06/papers-filed-inside.csv, whose verdicts on papers filed inside others are used here.

How the verdicts are held: at the end of this file, one block of text for each kind. A line is the line of
the date's or the link's own attribute at BASE. The marks are C (confirmed: something else in the files
settles it, or the scanned page bears the printed date out), Q (a question: only the Office can say),
S (the printed date looks like the slip), M (the file's words are wrong: the page has the date that is
stored) and N (read, and not an error). The scanned pages were looked at on the Office's own site.
"""
import argparse, bisect, collections, csv, datetime, os, re, subprocess, sys, time
import xml.etree.ElementTree as ET
import xml.parsers.expat
from concurrent.futures import ProcessPoolExecutor

BASE = "e971439bc93cff20e2e72f7ed8a70118b336b954"      # HistoryAtState/frus, 2026-12-04
HERE = os.path.dirname(os.path.abspath(__file__))
PLANNING = os.path.dirname(HERE)
PROCESSES = 4
MARKS = {"C": "confirmed", "Q": "question", "S": "printed date looks like the slip", "M": "the file’s words are wrong"}

# ---------------------------------------------------------------------------------------- reading git

def git(clone, *args, data=None):
    return subprocess.run(["git", "-C", clone] + list(args), input=data, stdout=subprocess.PIPE, check=True).stdout

def tree(clone, commit):
    """{volume: blob} for volumes/*.xml at a commit"""
    out = {}
    for line in git(clone, "ls-tree", commit, "volumes/").decode().splitlines():
        meta, path = line.split("\t"); name = os.path.basename(path)
        if name.endswith(".xml"): out[name[:-4]] = meta.split()[2]
    return out

# ------------------------------------------------------------------------------------ reading one file

TEI = "{http://www.tei-c.org/ns/1.0}"
XID = "{http://www.w3.org/XML/1998/namespace}id"
FRUS = "{http://history.state.gov/frus/ns/1.0}"
ATT = FRUS + "attachment"
SERIAL = re.compile(r"\*?No\.? ?\d+[a-zA-Z]?\.?\]?")      # a printed number standing alone: "No. 3.", "No 314.]"

def load(raw):
    """the tree, and where each element starts in the bytes"""
    nl = [m.start() for m in re.finditer(b"\n", raw)]
    build, at = ET.TreeBuilder(), {}
    p = xml.parsers.expat.ParserCreate(namespace_separator="}"); p.buffer_text = True
    name = lambda n: "{" + n if "}" in n else n
    def start(tag, attrs):
        e = build.start(name(tag), {name(k): v for k, v in attrs.items()}); at[e] = p.CurrentByteIndex
    p.StartElementHandler = start; p.EndElementHandler = lambda tag: build.end(name(tag)); p.CharacterDataHandler = build.data
    p.Parse(raw, True)
    return nl, at, build.close()

def raw_text(e, notes=False):
    """an element's words; footnotes and margin notes are left out unless asked for"""
    parts = [e.text or ""]
    for c in e:
        if notes or not (c.tag == TEI + "note" or (c.tag == TEI + "seg" and c.get("type") == "margin")):
            if c.tag == TEI + "lb": parts.append(" ")
            parts.append(raw_text(c, notes))
        parts.append(c.tail or "")
    return "".join(parts)

def words(e, notes=False):
    return " ".join(raw_text(e, notes).split()) if e is not None else ""

OLD_MARK = re.compile(r"(?i)old[- ]style\b|\bO\. ?S\.|Russian calendar|\bnew style\W+(?:the )?(?:[A-Z][a-z]+\.? \d|\d)")
def marked_old(x, holder):
    """the words or a note of a date, or the words just after it, say that it is in the old style"""
    t = words(x, True); after = ""
    if holder is not None: s = words(holder, True); i = s.find(t); after = s[i + len(t):i + len(t) + 40] if i >= 0 and t else ""
    return bool(OLD_MARK.search(t + " " + after))

def flat(s):
    """letters and digits only, for finding the same place in another copy of the file"""
    return re.sub(r"[\W_]+", "", s).lower()

def read(vid, raw, context=False):
    """the dates, the page links and the papers of one volume"""
    nl, at, root = load(raw)
    parent = {c: e for e in root.iter() for c in e}
    def line(e, attr=None):
        o = at[e]
        if attr:
            m = re.compile(re.escape(attr.encode()) + rb'\s*=\s*"').search(raw, o); o = m.start() if m else o
        return bisect.bisect_left(nl, o) + 1
    page, pages = None, {}
    for e in root.iter():
        if e.tag == TEI + "pb": page = e.get(XID) or ("n=" + (e.get("n") or ""))
        pages[e] = page
    docs = [d for d in root.iter(TEI + "div") if d.get("type") == "document"]
    docset = set(docs)
    def climb(e):
        chain, p = [], parent.get(e)
        while p is not None and p not in docset: chain.append(p); p = parent.get(p)
        return chain, p
    out = {"docs": {}, "dates": [], "links": [], "papers": [], "numbers": [], "lists": {}}
    for d in docs:
        out["docs"][d.get(XID)] = {"n": d.get("n"), "line": line(d), "head": words(d.find(TEI + "head"))[:300], "page": pages[d],
                                   "min": d.get(FRUS + "doc-dateTime-min"), "subtype": d.get("subtype") or ""}
    seen = set()
    for x in root.iter(TEI + "date"):
        chain, d = climb(x)
        if d is None: continue
        tags = [c.tag for c in chain]; a = {k: v for k, v in x.attrib.items() if not k.startswith("{")}
        inside = ATT in tags; first = next((k for k in ("when", "from", "notBefore") if k in a), None); i = d.get(XID)
        # the Office's own rule for a document's date: the first date in a dateline, outside an attachment, with one of the three
        own = bool(TEI + "dateline" in tags and not inside and i not in seen and first)
        if own: seen.add(i)
        holder = next((c for c in chain if c.tag == TEI + "dateline"), None)
        if holder is None: holder = next((c for c in chain if c.tag in (TEI + "opener", TEI + "closer")), None)
        dl = words(holder) if holder is not None else ""; t = words(x)
        before = dl[:dl.find(t)] if t and t in dl else ""
        place = ("the document" if own else "a receipt" if re.search(r"rec(?:eived|’d|'d|d\b|eipt)", before[-40:], re.I) else "an enclosure" if inside
                 else "a closing" if TEI + "closer" in tags else "another date")
        out["dates"].append({"doc": i, "own": own, "place": place, "a": a, "t": t, "line": line(x, first) if first else line(x), "dl": dl[:300], "page": pages[x], "ruled": TEI + "dateline" in tags and not inside, "old": marked_old(x, holder), "e": x})
    for r in root.iter(TEI + "ref"):
        target = r.get("target") or ""
        if "#pg" not in target and "pg_" not in target: continue
        chain, d = climb(r)
        if d is None: continue
        box = next((c for c in chain if c.tag in (TEI + "note", TEI + "p", TEI + "item", TEI + "cell", TEI + "head")), None); b = f = ""
        if box is not None:
            buf, hit = [], []
            def walk(e):
                if e is r: hit.append(sum(map(len, buf)))
                buf.append(e.text or "")
                for c in e:
                    if not (c.tag == TEI + "note" and c is not box): walk(c)
                    buf.append(c.tail or "")
            walk(box); s = "".join(buf)
            if hit: b = " ".join(s[max(0, hit[0] - 700):hit[0]].split())[-420:]; f = " ".join(s[hit[0]:hit[0] + 260].split())[:200]
        out["links"].append({"doc": d.get(XID), "target": target, "t": words(r, True), "b": b, "f": f, "line": line(r, "target"),
                             "note": any(c.tag == TEI + "note" for c in chain), "page": pages[r], "e": r})
    # what a paper filed inside another looks like: the attachments and the documents, by the line of their head
    for e in root.iter():
        if e.tag != ATT and e not in docset: continue
        h = e.find(TEI + "head"); chain, d = climb(e)
        out["papers"].append({"line": line(h if h is not None else e), "eline": line(e), "document": e in docset, "doc": e.get(XID) if e in docset else (d.get(XID) if d is not None else None),
                              "print": flat(words(e))[:160]})
    for d in docs:
        for n in d.findall(TEI + "note"):
            if n.get("type") == "source" and SERIAL.fullmatch(words(n)):
                opener = any(SERIAL.fullmatch(words(s)) for o in d.findall(TEI + "opener") for s in o.iter(TEI + "seg"))
                out["numbers"].append({"doc": d.get(XID), "line": line(n), "t": words(n), "opener": opener, "page": pages[n]})
    if vid in LIST_VOLUMES:
        ids = {k: [e.get(XID) for v in root.iter(TEI + "div") if v.get(XID) == k for e in v.iter(TEI + t) if e.get(XID)] for k, t in (("persons", "persName"), ("terms", "term"))}
        out["lists"] = {"line": min((line(v) for v in root.iter(TEI + "div") if v.get(XID) == "persons"), default=0), "persons": len(ids["persons"]), "terms": len(ids["terms"]), "documents": len(docs),
                        "links": sum(1 for d in docs for e in d.iter() if (e.tag == TEI + "persName" and e.get("corresp")) or (e.tag == TEI + "gloss" and e.get("target"))),
                        "pointers": sum(len((d.get("ana") or "").split()) for d in docs)}
    if context:
        out["flat"] = {}
        # the words round each date and link, so that the same place can be found in another copy
        for d in docs:
            buf, n, pos, stack = [], 0, {}, [(d, 0)]
            def put(s):
                nonlocal n
                if s: s = flat(s); buf.append(s); n += len(s)
            def go(e):
                pos[e] = n; put(e.text)
                for c in e: go(c); put(c.tail)
                pos[e] = (pos[e], n)
            sys.setrecursionlimit(20000); go(d); s = "".join(buf); out["flat"][d.get(XID)] = s
            for k in ("dates", "links"):
                for x in out[k]:
                    if x["doc"] == d.get(XID) and x["e"] in pos:
                        p, q = pos[x["e"]]; x["ctx"] = s[max(0, p - 70):p] + "|" + s[p:q] + "|" + s[q:q + 40]
    for k in ("dates", "links"):
        for x in out[k]: del x["e"]
    return out

# ------------------------------------------------------------------------------------- reading a date

MONTHS = "january february march april may june july august september october november december".split()
M3 = {m[:3]: i + 1 for i, m in enumerate(MONTHS)}
MON = r"(Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sept?(?:ember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)"
YR = r"(1[789]\d\d|20\d\d)"
MD = re.compile(r"\b" + MON + r"\.?,?\s*(\d{1,2})(?:st|nd|rd|th|d)?\b(?!\s*[:.]\s*\d\d)(?!\d)(?:,?\s*" + YR + r"\b)?", re.I)
DM = re.compile(r"\b(\d{1,2})(?:st|nd|rd|th|d)?\.?,?\s+(?:day\s+)?(?:of\s+)?" + MON + r"\b\.?(?:,?\s*(?:in the year of our Lord\s+)?(?:A\. ?D\. ?)?" + YR + r"\b)?", re.I)
ORDINALS = {w: i + 1 for i, w in enumerate("first second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth thirteenth fourteenth fifteenth sixteenth seventeenth eighteenth nineteenth twentieth twenty-first twenty-second twenty-third twenty-fourth twenty-fifth twenty-sixth twenty-seventh twenty-eighth twenty-ninth thirtieth thirty-first".split())}
WD = re.compile(r"\b(" + "|".join(sorted((w.replace("-", "[- ]") for w in ORDINALS), key=len, reverse=True)) + r")\s+(?:day\s+)?(?:of\s+)?" + MON + r"\b(?:,?\s*" + YR + r"\b)?", re.I)

def month(s): return M3[s.lower()[:3]]

def readings(t):
    """every (year or None, month, day) written out in t, with where it stands"""
    out = [(m.start(), (int(m.group(3)) if m.group(3) else None, month(m.group(1)), int(m.group(2))), m.end()) for m in MD.finditer(t)]
    out += [(m.start(), (int(m.group(3)) if m.group(3) else None, month(m.group(2)), int(m.group(1))), m.end()) for m in DM.finditer(t)]
    out += [(m.start(), (int(m.group(3)) if m.group(3) else None, month(m.group(2)), ORDINALS[re.sub(r"\s", "-", m.group(1).lower())]), m.end()) for m in WD.finditer(t)]
    return sorted(o for o in out if 1 <= o[1][2] <= 31)

def stored(a, k):
    m = re.match(r"(\d{4})-(\d\d)-(\d\d)", a.get(k) or ""); return tuple(map(int, m.groups())) if m else None

def value(a):
    """the stored date as the list prints it"""
    return a["when"] if a.get("when") else "%s/%s" % (a.get("from") or a.get("notBefore") or "", a.get("to") or a.get("notAfter") or "")

def day_differs(x):
    """the printed day is not the stored one: (printed readings, stored) or None"""
    t = x["t"] if x["own"] else re.sub(r"[\[\]]", "", x["t"]); r = readings(t); a = x["a"]
    if not r: return None
    w = stored(a, "when")
    if w:
        full = [((q[1][0] or w[0]), q[1][1], q[1][2]) for q in r]; return None if w in full else (full, w)
    lo, hi = stored(a, "from") or stored(a, "notBefore"), stored(a, "to") or stored(a, "notAfter")
    if lo and hi:
        full = [((q[1][0] or lo[0]), q[1][1], q[1][2]) for q in r]; return None if any(lo <= f <= hi for f in full) else (full, (lo, hi))
    return None

# dates printed in two styles: "May 20–June 1, 1864", "March 4 (16), 1881"
FRENCH = dict(zip("janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split(), range(1, 13))); FRENCH.update(fevrier=2, aout=8, decembre=12)
def any_month(s):
    s = s.lower().strip(".")
    if s in FRENCH: return FRENCH[s]
    for i, m in enumerate(MONTHS):
        if len(s) >= 3 and m.startswith(s[:3]) and (m.startswith(s) or s == "sept"): return i + 1
_M = r"([A-Za-zéûôà]{3,10}\.?)"; _N = r"(\d{1,2})(?:st|nd|rd|th|d)?"; _S = r"\s*(?:[/–—,(\[-]|or|\s)+\s*(?:the\s+)?"
STYLES = [(re.compile(r"\b" + _M + r"\s+" + _N + _S + _M + r"\s+" + _N + r"\b"), (1, 2, 3, 4)), (re.compile(r"\b" + _N + r"\s+" + _M + _S + _N + r"\s+" + _M), (2, 1, 4, 3)),
          (re.compile(r"\b" + _M + r"\s+" + _N + _S + _N + r"\b(?!\s*[.:]\d)"), (1, 2, 1, 3)), (re.compile(r"\b" + _N + _S + _N + r"\s+(?:of\s+)?" + _M), (3, 1, 3, 2)),
          (re.compile(r"\b" + _M + r"\s+" + _N + _S + _N + r"\s+" + _M), (1, 2, 4, 3)), (re.compile(r"\b" + _N + r"\s+" + _M + _S + _M + r"\s+" + _N), (2, 1, 3, 4))]
def two_styles(x):
    """(old-style day, new-style day) when the print gives both, else None"""
    t, a = x["t"], x["a"]; val = a.get("when") or a.get("from") or a.get("notBefore")
    if not val or not re.search(r"\d", t): return None
    y = re.search(r"\b(1[5-9]\d\d)\b", t); yr = int(y.group(1)) if y else int(val[:4]) if val[:4].isdigit() else None
    if not yr or yr > 1950: return None
    for p, (m1, d1, m2, d2) in STYLES:
        best = None
        for m in p.finditer(t):
            a1, b1, a2, b2 = any_month(m.group(m1)), int(m.group(d1)), any_month(m.group(m2)), int(m.group(d2))
            if not a1 or not a2: continue
            for y1 in (yr, yr - 1, yr + 1):
                for y2 in (yr, yr - 1, yr + 1):
                    try: A, B = datetime.date(y1, a1, b1), datetime.date(y2, a2, b2)
                    except ValueError: continue
                    want = 11 if yr < 1800 else 12 if yr < 1900 or (yr == 1900 and A < datetime.date(1900, 3, 1)) else 13; gap = abs((B - A).days)
                    if gap in (11, 12, 13):
                        c = (abs(gap - want), abs(y1 - yr) + abs(y2 - yr), min(A, B), max(A, B))
                        if best is None or c < best: best = c
        if best: return best[2], best[3]
    return None

# the editors' corrections in brackets: "July 12 [13?]", "June [July] 17", "1924 [1925]", "10 a.m. [p.m.]"
DAY1 = re.compile(MON + r"\.?\s*(\d{1,2})(?:st|nd|rd|th)?,?\s*\[(\d{1,2})(?:st|nd|rd|th)?\s*(\??),?\s*(\??)\]", re.I)
DAY2 = re.compile(r"\b(\d{1,2})(?:st|nd|rd|th)?\s*\[(\d{1,2})\s*(\??)\]\s*(?:of\s+)?" + MON, re.I)
MON1 = re.compile(MON + r"\s*\[\s*" + MON + r"\s*(\??)\s*\]\s*(\d{1,2})", re.I)
FULL = re.compile(MON + r"\s*(\d{1,2}),?(?:\s*\d{4})?\s*\[\s*" + MON + r"\s+(\d{1,2})\s*,?\s*(?:noon\.?)?(\??)\s*,?\s*\]", re.I)
FULD = re.compile(r"\b(\d{1,2})\s+" + MON + r"\s*\[\s*(\d{1,2})\s+" + MON + r"\s*(\??)\s*\]", re.I)
YR1 = re.compile(r"\b(1[789]\d\d)\s*\[\s*(1[789]\d\d)\s*\.?(\??)\s*\]?")
YR2 = re.compile(r"\b(1[789]\d)(\d)\s*\[(\d)\.?\s*(\??)\]")
HOUR = re.compile(r"(?<!\d)(\d{1,2})(:\d\d)?\s*\[(\d{1,2})\s*(\??)\]\s*([ap])\.?\s*m", re.I)
MER = re.compile(r"(?<!\d)(\d{1,2})(:\d\d)?\s*(?:([ap])\.?\s*m\.?|(noon|midnight))\s*\[\s*(?:([ap])\.?\s*m?\.?\s*(\??)\s*|(noon|midnight)\s*\.?\s*(\??)\s*|(\d{1,2})\s*(?:([ap])\.?\s*m\.?)?\s*(\??)\s*)\]?", re.I)
NMC = re.compile(r"\b(noon|midnight)\s*\[\s*(?:(noon|midnight)\s*\.?\s*(\??)|(\d{1,2})\s*([ap])\.?\s*m\.?\s*(\??))\s*\]?", re.I)
APM = re.compile(r"(?<!\d)(\d{1,2})\s*([ap])\.\s*\[([ap])\.\]\s*m", re.I)
def corrections(t):
    """[(what is corrected, as printed, as corrected, doubted)]"""
    out = []
    for m in FULL.finditer(t):
        a, b = (month(m.group(1)), int(m.group(2))), (month(m.group(3)), int(m.group(4)))
        if a != b: out.append(("month and day", a, b, bool(m.group(5))))
    for m in FULD.finditer(t): out.append(("month and day", (month(m.group(2)), int(m.group(1))), (month(m.group(4)), int(m.group(3))), bool(m.group(5))))
    for m in DAY1.finditer(t): out.append(("day", int(m.group(2)), int(m.group(3)), bool(m.group(4) or m.group(5))))
    for m in DAY2.finditer(t): out.append(("day", int(m.group(1)), int(m.group(2)), bool(m.group(3))))
    for m in MON1.finditer(t): out.append(("month", month(m.group(1)), month(m.group(2)), bool(m.group(3))))
    for m in YR1.finditer(t):
        if m.group(1) != m.group(2): out.append(("year", int(m.group(1)), int(m.group(2)), bool(m.group(3))))
    for m in YR2.finditer(t): out.append(("year", int(m.group(1) + m.group(2)), int(m.group(1) + m.group(3)), bool(m.group(4))))
    def mins(h, mi, p): return (int(h) % 12 + (12 if p.lower() == "p" else 0)) * 60 + int((mi or ":0")[1:])
    for m in HOUR.finditer(t): out.append(("time", mins(m.group(1), m.group(2), m.group(5)), mins(m.group(3), None, m.group(5)), bool(m.group(4))))
    for m in APM.finditer(t): out.append(("time", mins(m.group(1), None, m.group(2)), mins(m.group(1), None, m.group(3)), False))
    for m in MER.finditer(t):
        h, mi, p, nm, p2, q2, nm2, q3, h3, p3, q4 = m.groups(); a = (720 if nm.lower() == "noon" else 0) if nm else mins(h, mi, p)
        if p2: b, q = mins(h, mi, p2), q2
        elif nm2: b, q = (720 if nm2.lower() == "noon" else 0), q3
        else: b, q = mins(h3, None, p3 or p or "p"), q4
        if a != b: out.append(("time", a, b, bool(q)))
    for m in NMC.finditer(t):
        a = 720 if m.group(1).lower() == "noon" else 0
        b = (720 if m.group(2).lower() == "noon" else 0) if m.group(2) else mins(m.group(4), None, m.group(5))
        if a != b: out.append(("time", a, b, bool(m.group(3) or m.group(6))))
    seen = []; [seen.append(o) for o in out if o not in seen]; return seen
STORED = re.compile(r"(\d{4})-(\d\d)-(\d\d)(?:T(\d\d):(\d\d))?")
def follows(part, a, b, x):
    m = STORED.match(x["a"].get("when") or x["a"].get("from") or x["a"].get("notBefore") or "")
    if not m: return "no value"
    y, mo, d = int(m.group(1)), int(m.group(2)), int(m.group(3)); tm = int(m.group(4)) * 60 + int(m.group(5)) if m.group(4) else None
    got = {"day": d, "month": mo, "year": y, "month and day": (mo, d), "time": tm}[part]
    return "follows" if got == b else "uncorrected" if got == a else "neither"

# times printed in Zulu: "1624Z"
ZULU = re.compile(r"(?<![\d])(\d{3,5})\s*(?:\[sic\]\s*)?Z\b", re.I)
STAMP = re.compile(r"(\d{4}-\d\d-\d\d)(?:T(\d\d):(\d\d)(?::(\d\d))?(?:\.\d+)?(Z|[+-]\d\d:\d\d)?)?")
def zulu(x):
    """what is wrong with a time printed in Zulu: 'zone', 'time', 'impossible', or None"""
    m = ZULU.search(x["t"])
    if not m: return None
    w = STAMP.match(x["a"].get("when") or x["a"].get("from") or x["a"].get("notBefore") or "")
    if not w or not w.group(2): return None
    p = m.group(1).zfill(4); bad = len(m.group(1)) > 4 or int(p[:2]) > 23 or int(p[2:4]) > 59
    if bad: return "impossible"
    if p != w.group(2) + w.group(3): return "time"
    return None if (w.group(5) or "none") in ("Z", "+00:00") else "zone"

# clock times: "5:00–7:10 p.m.", "11:30 a.m.–1 p.m."
_MER = r"(a\.?\s?m\b\.?|p\.?\s?m\b\.?|noon|midnight|(?:o'clock )?in the (?:morning|afternoon|evening))"
CLOCK = re.compile(r"(?<![\d:.,])(\d{1,2})(?:\s*[:.]\s*(\d\d))?(?!\d)(?:\s*" + _MER + r")?|\b(noon|midnight)\b", re.I)
BETWEEN = re.compile(r"^\s*(?:[-–—]|to|and|until|till|,|;|or)\s*$", re.I)
def half(s):
    s = re.sub(r"[\s.]", "", (s or "").lower())
    return {"am": "a", "inthemorning": "a", "pm": "p", "intheafternoon": "p", "intheevening": "p", "noon": "n", "midnight": "m"}.get(s, "")
def minutes(h, mi, m):
    if m == "n": return 720 if h in (12, None) else (h % 12 + 12) * 60 + mi
    if m == "m": return 0
    return h * 60 + mi if h > 12 or m == "" else (h % 12 + (12 if m == "p" else 0)) * 60 + mi
def clock_times(t):
    """the clock times a date prints, in minutes after midnight, with every day and year blanked first"""
    s = list(t)
    for pos, r, end in readings(t): s[pos:end] = "§" * (end - pos)
    s = "".join(s); s = re.sub(r"§\s*\[\s*\d{1,2}(?:st|nd|rd|th)?\s*\??\s*\]", lambda m: "§" * len(m.group(0)), s)
    s = re.sub(r"§\s*(?:[-–—/]|and|to|&)\s*\d{1,2}(?=,|\s*§|\s*,?\s*(?:1[789]|20)\d\d)(?!:)", lambda m: "§" * len(m.group(0)), s)
    s = re.sub(r"\b(1[789]\d\d|20\d\d)\b", "§§§§", s); k = []
    for m in CLOCK.finditer(s):
        if m.group(4): k.append([m.start(), m.end(), None, 0, half(m.group(4)), None])
        elif int(m.group(1)) <= 24 and int(m.group(2) or 0) <= 59: k.append([m.start(), m.end(), int(m.group(1)), int(m.group(2) or 0), half(m.group(3)), m.group(2)])
    for i in range(len(k) - 2, -1, -1):       # "1–3:15 p.m.": the first hour takes the second's half of the day, unless that puts it later
        a, b = k[i], k[i + 1]
        if a[4] == "" and BETWEEN.match(s[a[1]:b[0]]) and b[4]:
            nx = minutes(b[2], b[3], b[4]) if b[2] is not None else (720 if b[4] == "n" else 1440)
            for c in {"p": "pa", "a": "ap", "n": "a", "m": "p"}[b[4]]:
                if minutes(a[2], a[3], c) <= nx: a[4] = c; break
            else: a[4] = "p" if b[4] == "a" else "a"
    return [minutes(h, mi, me) if h is not None else (720 if me == "n" else 0) for st, en, h, mi, me, colon in k if me or h is None or (h > 12 and colon)]
AT = re.compile(r"T(\d\d):(\d\d)(?::(\d\d))?(?:\.\d+)?(Z|[+-]\d\d:\d\d)?$")
def stored_time(a, *keys):
    for k in keys:
        m = AT.search(a.get(k) or "")
        if m: return int(m.group(1)) * 60 + int(m.group(2))
    return None
def clock_differs(x):
    """the printed clock time is not the stored one: (printed minutes, stored start, stored end) or None"""
    t, a = x["t"], x["a"]
    if re.search(r"\d{3,5}\s*(\[sic\]\s*)?Z\b", t): return None
    p = clock_times(t); e, e2 = stored_time(a, "when", "from", "notBefore"), stored_time(a, "to", "notAfter")
    if not p or e is None or any(c[0] == "time" for c in corrections(t)): return None
    if p[0] % 1440 == e and (e2 is None or any(q % 1440 == e2 for q in p)): return None
    # a time that the Office took from other research or from an editor's note, and says so, is left alone
    return None if re.search("imprecise-inferred-from|apparent-typo|undated-inferred-from-(?:outside-research|sibling-dates|editorial-annotation)", a.get("ana") or "") else (p, e, e2)
def hhmm(n): return "%d:%02d" % (n // 60 % 24, n % 60)
def slip(p, e, e2):
    """what seems to have happened to a clock time: the printed times, the stored start and end"""
    a, b = p[0] % 1440, (p[-1] % 1440 if len(p) > 1 else None); half = lambda m, n: n is not None and abs(m - n) == 720
    if half(a, e) and (e2 is None or e2 == b or (b is not None and half(b, e2))): return "a.m. and p.m. exchanged"
    if e == a and half(e2 if e2 is not None else -1, b): return "a.m. and p.m. exchanged at the end"
    if b is not None and e == b and e2 is None: return "only the end is stored"
    if b is not None and e != a and e // 60 % 12 == a // 60 % 12 and e % 60 and e % 60 in (b % 60, b // 60 % 12 or 12): return "the end of the range read into the start"
    return "another hour or minute"

# --------------------------------------------------------------------------------------- reading a link

def norm(s): return re.sub(r"\s+", " ", s)
def own_target(vid, target): return re.match(r"(?:%s)?#pg" % re.escape(vid), target) is not None
PAGE_NO = re.compile(r"(?:\bpp?\.?|\bpages?|\bpgs?\.?|\bPp?\.)\s*(\d[\d,]*\d|\d)")
def printed_page(L, i):
    """(the page number a link's words print, the page it opens), or None when either is not a plain number"""
    m = re.search(r"#pg_([A-Za-z]*-?)?(\d+)$", L[i]["target"]); t = norm(L[i]["t"]).strip()
    if not m or re.search(r"#pg_[IVXLCDM]+$", L[i]["target"]): return None
    k = PAGE_NO.findall(t) or re.findall(r"^\s*(\d{1,4})[.,;)]?\s*$", t)
    return (int(k[-1].replace(",", "")), int(m.group(2))) if k else None
def number_differs(L, i):
    """a link that opens another page than the one it prints; "305–6" is read as 306"""
    k = printed_page(L, i)
    if not k or k[0] == k[1]: return None
    prev = printed_page(L, i - 1) if i and L[i - 1]["doc"] == L[i]["doc"] else None; n, tn = k; s = str(n)
    if prev:
        p = str(prev[1] if prev[0] != prev[1] else prev[0])
        if p[:len(p) - len(s)] + s == str(tn): return None
        if len(s) < len(str(tn)) and str(tn).endswith(re.sub(r"\D", "", norm(L[i]["t"]))) and abs(tn - prev[1]) < 100: return None
    return k
ROMAN = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100}
def roman(s):
    s = s.lower()
    if s.isdigit(): return int(s)
    n = 0
    for a, b in zip(s, s[1:] + " "):
        if a not in ROMAN: return None
        n += -ROMAN[a] if ROMAN.get(b, 0) > ROMAN[a] else ROMAN[a]
    return n
def volume_of(v):
    m = re.match(r"frus(\d{4})(?:-(\d{2,4}))?(.*)$", v)
    if not m: return None
    y, y2, r = m.groups(); k = re.match(r"v(?:e)?(\d+)", r); return int(y), y2, (int(k.group(1)) if k else None)
NAMED_YEAR = re.compile(r"(?:Foreign Relations(?:,? of the United States)?|For(?:eign|\.)? Rel(?:ations|s)?\.?|\bibid\.?|\band|;|\bin|,)\W{0,6}(?P<y>1[89]\d\d)(?:\s?[–-]\s?(?P<y2>\d{2,4}))?(?![\d–-])", re.I)
NAMED_VOL = re.compile(r"\b(?:vol(?:ume|s?)?|Vol)\W{0,4}(?P<v>[ivxlcIVXLC]+|\d+)\b", re.I)
NAMES_FR = re.compile(r"Foreign Relations|For\. ?Rel|\bibid", re.I)
def volume_differs(vid, r):
    """a link whose words name one year and volume of Foreign Relations and that opens another"""
    m = re.match(r"^(?:#|(frus[\w.-]+)#?)(pg[\w-]*)?", r["target"])
    if not m: return False
    s = norm(r["b"])[-260:] + " " + norm(r["t"]).strip(); fw = list(NAMES_FR.finditer(s))
    if not fw: return False
    s2 = s[fw[-1].start():]; ys = list(NAMED_YEAR.finditer(s2))
    if not ys: return False
    k = ys[-1]; tail = s2[k.end():]
    if re.search(r"(?:January|February|March|April|May|June|July|August|September|October|November|December)[\s,\d]*$", s2[:k.start("y")]): return False
    if len(tail) > 90 or re.search(r"\b(?:ante|post|infra|supra)\b", tail): return False
    T = volume_of(m.group(1) or vid)
    if not T: return False
    vs = list(NAMED_VOL.finditer(tail)); n = roman(vs[-1].group("v")) if vs else None; y = int(k.group("y"))
    return (y != T[0] and not (T[1] and T[0] <= y <= int(str(T[0])[:2] + T[1][-2:]))) or (n is not None and T[2] is not None and n != T[2])
BARE = re.compile(r"\s*[\dxvilc]+[.,;]?\s*$", re.I)
def goes_on(vid, L, i, same=None):
    """the links that carry on from link i in the same citation: the second page of a range, the rest of a list"""
    out, j = [], i + 1
    while j < len(L) and L[j]["doc"] == L[i]["doc"] and BARE.match(L[j]["t"]) and own_target(vid, L[j]["target"]):
        gap = norm(L[j - 1]["f"])[len(norm(L[j - 1]["t"])):]
        if not re.match(r"\s*(?:[–—-]|,|and|to|&|or|\s)+\s*%s" % re.escape(norm(L[j]["t"]).strip().strip(".,;")), gap): break
        out.append(j); j += 1
    return out

# ---------------------------------------------------------------- the Office's own rule, for comparison only
# schema/frus-dates.sch warns ("date-matches-attributes") when a date in a dateline, outside an attachment, does not
# carry the value that schema/frus-dates.xsl works out from its words. This is a transcription of that rule, not a run of it.

_mo = "(January|February|March|April|May|June|July|August|September|October|November|December)"; _dy = "(3[01]|[12][0-9]|[1-9])"; _yr = r"(\d{4})"
_ti = r"(?:(1[0-2]|[1-9]):([0-5][0-9]) (a\.m\.|p\.m\.)|(1[0-2]|[1-9]):([0-5][0-9])|(1[0-2]|[1-9]) (a\.m\.|p\.m\.)|(1[0-2]|[1-9])|(noon)|(midnight))"
OFFICE = [("M-D1-D2-Y-T1-T2", "%s %s–%s, %s, %s–%s" % (_mo, _dy, _dy, _yr, _ti, _ti)), ("M-D1-D2-Y", "%s %s–%s, %s" % (_mo, _dy, _dy, _yr)), ("M-D-Y-Z", "%s %s, %s, (\\d{4}Z)" % (_mo, _dy, _yr)),
          ("M-D-Y-T1-T2", "%s %s, %s, %s–%s" % (_mo, _dy, _yr, _ti, _ti)), ("M-D-Y-T", "%s %s, %s, %s" % (_mo, _dy, _yr, _ti)), ("M-D-Y", "%s %s, %s" % (_mo, _dy, _yr)), ("M-Y", "%s %s" % (_mo, _yr)), ("U", "(undated|Undated)")]
OFFICE = [(n, re.compile("^" + p + "$"), re.compile(p)) for n, p in OFFICE]
def office_expects(t):
    """{attribute: value} that the Office's rule works out from the words of a date; None when it knows no pattern for them"""
    t = " ".join(t.split()); m = n = None
    for k in (1, 2):
        for o in OFFICE:
            if ("D1" in o[0] or "T1" in o[0]) and "–" not in t or o[0] == "M-D-Y-Z" and "Z" not in t: continue      # no need to try
            m = o[k].search(t)
            if m: n = o[0]; break
        if m: break
    if not m: return None
    if n == "U": return {}
    g = list(m.groups()); mo = MONTHS.index(g[0].lower()) + 1
    if n == "M-Y": return {"when": "%s-%02d" % (g[1], mo)}
    days = [int(g[1]), int(g[2])] if "D1" in n else [int(g[1])]; k = 1 + len(days); y = g[k]; rest = g[k + 1:]
    day = lambda d: "%s-%02d-%02d" % (y, mo, d)
    def at(z, lend=None):
        h1, m1, ap1, h2, m2, h3, ap3, h4, noon, mid = z
        h, mi, ap = (int(h1), int(m1), ap1) if h1 else (int(h2), int(m2), None) if h2 else (int(h3), 0, ap3) if h3 else (int(h4), 0, None) if h4 else (12, 0, "") if noon else (0, 0, "")
        off = {"a.m.": -12 if h == 12 else 0, "p.m.": 0 if h == 12 else 12}.get(ap)
        if off is None and lend is not None and h != 12: off = lend
        return h + (off or 0), mi, off
    if n == "M-D1-D2-Y": return {"from": day(days[0]), "to": day(days[1])}
    if n == "M-D-Y": return {"when": day(days[0])}
    if n == "M-D-Y-Z": return {"when": "%sT%s:%s:00+00:00" % (day(days[0]), rest[0][:2], rest[0][2:4])}
    clock = lambda h, mi: "T%02d:%02d:00" % (h, mi)
    if n == "M-D-Y-T": h, mi, _ = at(rest); return {"when": day(days[0]) + clock(h, mi)}
    h2, m2, o2 = at(rest[10:20]); h1, m1, o1 = at(rest[:10], o2); return {"from": day(days[0]) + clock(h1, m1), "to": day(days[-1]) + clock(h2, m2)}
def office_warns(x):
    """'value' when the rule warns that the stored value is not the printed one, 'pattern' when it cannot read the words, or None"""
    want = office_expects(x["t"])
    if want is None: return "pattern"
    return None if all((x["a"].get(k) or "").startswith(v) for k, v in want.items()) else "value"

# ------------------------------------------------------------------------------------------ the verdicts

def lines_of(block): return [l for l in block.strip().splitlines() if l.strip() and not l.startswith("#")]

def dated(block, fields):
    """{key: (mark, right value, evidence)} from lines "volume document [line] mark [>right] evidence" """
    out = {}
    for l in lines_of(block):
        p = l.split(" ", fields + 1); key = tuple(["frus" + p[0], p[1]] + ([int(p[2])] if fields == 3 else [])); mark = p[fields]; rest = p[fields + 1] if len(p) > fields + 1 else ""
        right = ""
        if rest.startswith(">"): right, _, rest = rest[1:].partition(" ")
        if key in out: raise SystemExit("two verdicts for %s" % (key,))
        if mark not in "CQSMN": raise SystemExit("no such mark: %s" % l)
        out[key] = (mark, right, rest)
    return out

def places(block):
    """{(volume, document, line)} from lines "volume: document line,line; document line" """
    out = {}
    for l in lines_of(block):
        head, rest = l.split(": ", 1); *kind, v = head.split()
        for part in rest.split(";"):
            d, *ls = part.split()
            for n in (ls[0].split(",") if ls else ["0"]): out["frus" + v, d, int(n)] = kind[0] if kind else ""
    return out

def earlier():
    """what the October report and the November note already hold"""
    R = {"october": set(), "october lines": set(), "links": collections.defaultdict(list), "filed": []}
    with open(os.path.join(PLANNING, "OH-Report-2026-10-01", "dates.csv"), encoding="utf-8") as f:
        for r in csv.DictReader(f): R["october"].add((r["volume"], r["element"])); R["october lines"].add((r["volume"], int(r["line"] or 0)))
    with open(os.path.join(PLANNING, "OH-Report-2026-10-01", "cross-references.csv"), encoding="utf-8") as f:
        for r in csv.DictReader(f): R["links"][r["source_volume"], r["target"]].append(int(r["line"] or 0))
    with open(os.path.join(PLANNING, "OH-Note-2026-11-06", "papers-filed-inside.csv"), encoding="utf-8") as f:
        R["filed"] = [r for r in csv.DictReader(f) if r["mark"] in ("confirmed", "question")]
    return R

CITES = {"B": "another work", "T": "a page of the paper itself, or of the paper it cites", "F": "another Foreign Relations volume", "V": "another Foreign Relations volume",
         "N": "a number that is not a page", "I": "an archive or another work, by “ibid.”", "P": "the page number it prints, which is not the page it opens"}

# two documents whose links stand in lists, with no words before them
IN_TABLES = {("frus1872p2v3", "d29"): "a list of papers in the Counter Case of the United States and its supplement, by those books’ own pages",
             ("frus1872p2v3", "d25"): "a list of passages in the Cases, Counter Cases and Arguments, by those books’ own pages"}

FILES = collections.OrderedDict([      # kind: (file, what it lists)
    ("days", ("dates-of-documents.csv", "documents' own dates that are not the date in their words")),
    ("links", ("page-links.csv", "page links that open the wrong page")),
    ("filed", ("papers-filed-inside.csv", "papers filed inside an earlier paper")),
    ("styles", ("dates-in-old-style.csv", "dates printed in the old style, alone or beside the new, and stored as if they were new")),
    ("corrected", ("dates-corrected-in-print.csv", "dates the volume's own editors corrected in brackets, stored uncorrected")),
    ("times", ("times-of-documents.csv", "clock times that are not the time in the document's words")),
    ("zulu", ("times-in-zulu.csv", "times printed in Zulu and stored in another zone")),
    ("others", ("dates-inside-documents.csv", "dates of enclosures, receipts and closings that are not the date in their words")),
    ("numbers", ("numbers-as-source-notes.csv", "printed numbers stored as source notes")),
    ("notes", ("single-items.csv", "single items")),
    ("scans", ("page-scans.csv", "page breaks that open another page's scan")),
    ("order", ("documents-out-of-order.csv", "documents that stand before one the book prints first"))])
DATE_FIELDS = ["mark", "volume", "document", "line", "page", "date of", "printed", "stored", "should be", "evidence"]
FIELDS = {k: DATE_FIELDS for k in ("days", "styles", "corrected", "times", "zulu", "others")}
FIELDS["links"] = ["mark", "volume", "document", "line", "page", "words before", "link words", "words after", "opens", "it cites", "should open"]
FIELDS["times"] = DATE_FIELDS[:-1] + ["looks like", "evidence"]
FIELDS["filed"] = ["mark", "volume", "filed inside", "line", "head", "date", "list of papers line", "list of papers date", "list of papers page", "documents after", "evidence"]
FIELDS["numbers"] = ["mark", "volume", "document", "line", "page", "number", "also a number in the opener"]
FIELDS["notes"] = ["mark", "volume", "document", "line", "what the file has", "what it should be", "evidence"]
FIELDS["order"] = ["mark", "volume", "document", "line", "turns to page", "stands before", "which turns to page", "evidence"]
FIELDS["scans"] = ["mark", "volume", "line", "first page", "last page", "page breaks", "scan of the first page now", "scan it should be", "evidence"]

YEAR_TOO = " The printed year is a slip too. "
def verdicts():
    V = {"days": dated(OWN_DAYS, 2), "others": dated(OTHER_DATES, 3), "zulu": places(ZULU_ZONE), "zulu other": dated(ZULU_TIMES, 2), "times": dated(CLOCK_TIMES, 2),
         "styles": places(TWO_STYLES), "styles right": {}, "old alone": {}, "not two": places(NOT_TWO_STYLES), "corrected": places(CORRECTED), "corrected apart": places(CORRECTED_APART),
         "links": places(LINKS_TO_OWN_PAGES), "away": [], "right volume": {}, "numbers": {}, "links read": places(LINKS_READ)}
    for l in lines_of(TWO_STYLES_RIGHT): v, d, n, r, why = l.split(" ", 4); V["styles right"]["frus" + v, d, int(n)] = (r, YEAR_TOO + why)
    for l in lines_of(OLD_STYLE_ALONE): v, d, n, r, why = l.split(" ", 4); V["old alone"]["frus" + v, d, int(n)] = (r, why)
    for l in lines_of(LINKS_AWAY):
        p = l.split(); V["away"].append((p[0], "frus" + p[1], p[2], [int(n) for n in p[3].split(",")], p[4][1:] if len(p) > 4 else "", p[5][2:].split(",") if len(p) > 5 else []))
    for l in lines_of(RIGHT_VOLUME): v, d, r, *pg = l.split(); V["right volume"]["frus" + v, d] = (r, pg[0] if pg else "")
    for l in lines_of(LINK_NUMBERS):
        p = l.split(); V["numbers"]["frus" + p[0], p[1], int(p[2])] = "%s#pg_%s" % ("" if p[3] == ">own" else "frus" + p[3][1:], p[4][2:])
    return V

def date_row(kind, mark, vid, x, should, evidence):
    if mark in "SM" and kind in ("days", "others") and (not should or value(x["a"]).startswith(should)): should = "as stored"
    return {"kind": kind, "mark": MARKS[mark], "volume": vid, "document": x["doc"], "line": x["line"], "page": (x["page"] or "").replace("pg_", "p. "), "date of": x["place"],
            "printed": x["t"][:140], "stored": value(x["a"]), "should be": should, "evidence": evidence, "x": x}

def judge(vid, D, V, R):
    """the rows of one volume, and what no verdict covers"""
    rows, open_, used, count = [], [], collections.defaultdict(set), collections.Counter()
    for x in D["dates"]:
        a, key, own, line = x["a"], (vid, x["doc"]), x["own"], x["line"]; k3 = key + (line,)
        if not any(a.get(k) for k in ("when", "from", "notBefore")): continue
        ana = re.search("apparent-typo|editorial-correction|conversion-issue", a.get("ana") or "")
        # printed in two styles
        pair = two_styles(x)
        if pair and value(a).startswith(pair[1].isoformat()): count["two styles, the new one stored"] += 1
        if pair and not value(a).startswith(pair[1].isoformat()):
            if k3 in V["not two"]: used["not two"].add(k3)
            elif k3 in V["styles"]:
                used["styles"].add(k3); right, year = V["styles right"].get(k3, (pair[1].isoformat(), ""))
                rows.append(date_row("styles", "C", vid, x, right, ("The print gives one day in two styles; the file has them as a span of days." if "/" in value(a) else "The print gives both days; the file has the old-style one." if value(a).startswith(pair[0].isoformat()) else "The print gives both days; the file has neither.") + year))
                continue
            else: open_.append(("two styles", k3, x["t"], value(a)))
        # printed in the old style alone, and marked so
        if x["old"] and k3 not in V["styles"] and readings(x["t"]) and not day_differs(x) and not (pair and value(a).startswith(pair[1].isoformat())):
            if k3 not in V["old alone"]: open_.append(("the old style", k3, x["t"], value(a)))
            else: right, why = V["old alone"][k3]; used["old alone"].add(k3); rows.append(date_row("styles", "C", vid, x, right, why))
        # corrected in brackets
        for c in (corrections(x["t"]) if "[" in x["t"] else []):
            if follows(c[0], c[1], c[2], x) == "follows": count["corrected in print and in the file: " + c[0]] += 1
        cs = [c for c in corrections(x["t"]) if follows(c[0], c[1], c[2], x) == "uncorrected"] if "[" in x["t"] else []; settled = bool(pair) or ("[" in x["t"] and any(follows(c[0], c[1], c[2], x) == "follows" for c in corrections(x["t"])))
        if k3 in V["corrected apart"]: used["corrected apart"].add(k3); cs = []; settled = True
        if cs:
            if k3 not in V["corrected"]: open_.append(("corrected in print", k3, x["t"], value(a)))
            else:
                used["corrected"].add(k3)
                for part, p, q, doubt in cs:
                    show = {"day": str, "month": lambda n: MONTHS[n - 1].capitalize(), "year": str, "month and day": lambda n: "%s %d" % (MONTHS[n[0] - 1].capitalize(), n[1]), "time": hhmm}[part]
                    rows.append(date_row("corrected", "Q" if doubt or part == "time" else "C", vid, x, "%s %s" % (part, show(q)), "The editors doubt their own correction." if doubt else "The editors’ own correction, in brackets."))
        # the day
        if own and key in V["days"]:
            m, right, why = V["days"][key]; used["days"].add(key)
            if m != "N": rows.append(date_row("days", m, vid, x, right or ("" if m in "SM" else default_right(x)), why))
        elif not own and k3 in V["others"]:
            m, right, why = V["others"][k3]; used["others"].add(k3)
            if m != "N": rows.append(date_row("others", m, vid, x, right or ("" if m in "SM" else default_right(x)), why))
        elif day_differs(x) and not cs and not ana and not settled:
            known = key in R["october"] if own else (vid, line) in R["october lines"]
            if not known: open_.append(("the day", k3, x["t"], value(a)))
        if own and vid == EVERY_FIRST[0] and readings(x["t"]) and stored(a, "when" if a.get("when") else "from"):
            d = readings(x["t"])[0][1][2]; e = stored(a, "when" if a.get("when") else "from")[2]
            count["%s, printed %s: %s" % (vid, "4th to 9th" if 4 <= d <= 9 else "another day", "right" if d == e else "stored as the 1st" if e == 1 else "stored as another day")] += 1
        # the time
        z = zulu(x)
        if ZULU.search(x["t"]) and z is None and STAMP.match(a.get("when") or a.get("from") or a.get("notBefore") or "") and "T" in value(a): count["Zulu and stored right: " + vid] += 1
        if z == "zone":
            if k3 not in V["zulu"]: open_.append(("Zulu, another zone", k3, x["t"], value(a)))
            else: used["zulu"].add(k3); rows.append(date_row("zulu", "C", vid, x, re.sub(r"[+-]\d\d:\d\d", "+00:00", value(a)), "Z is Greenwich time."))
        elif z and own:
            if key not in V["zulu other"]: open_.append(("Zulu, another time", k3, x["t"], value(a)))
            else:
                m, right, why = V["zulu other"][key]; used["zulu other"].add(key)
                if m != "N": rows.append(dict(date_row("times", m, vid, x, right or ("as stored" if m == "M" else "" if z == "impossible" else "%s:%s" % (ZULU.search(x["t"]).group(1).zfill(4)[:2], ZULU.search(x["t"]).group(1).zfill(4)[2:])), why or "Nothing else in the file settles it."), **{"looks like": "a time that cannot be" if z == "impossible" else "another hour or minute"}))
        c = clock_differs(x)
        if c and own:
            if key not in V["times"]: open_.append(("the time", k3, x["t"], value(a)))
            else:
                m, right, why = V["times"][key]; used["times"].add(key)
                if m != "N": rows.append(dict(date_row("times", m, vid, x, right or ("as stored" if m in "SM" else "–".join(hhmm(q) for q in ([c[0][0]] + ([c[0][-1]] if len(c[0]) > 1 else [])))), why or "Nothing else in the file settles it."), **{"looks like": slip(*c)}))
        elif c and k3 not in V["others"]: open_.append(("the time, inside a document", k3, x["t"], value(a)))
    # the Office's own rule, over the dates it covers
    held = {(r["document"], r["line"]) for r in rows if r["kind"] in ("days", "times", "zulu", "styles", "corrected")}
    for r in rows:
        if "undated-inferred" in (r["x"]["a"].get("ana") or ""): count["in a dateline that the file supplies: " + FILES[r["kind"]][0]] += 1
        if r["x"].get("ruled"): count["the Office's rule on %s: %s" % (FILES[r["kind"]][0], {"value": "warns", "pattern": "cannot read the words", None: "says nothing"}[office_warns(r["x"])])] += 1
    for x in D["dates"]:
        if not x["ruled"]: continue
        count["dates the Office's rule covers"] += 1; w = office_warns(x)
        if w == "pattern": count["the Office's rule: words it cannot read"] += 1
        if w != "value": continue
        count["the Office's rule: warnings"] += 1; plain = dict(x, t=re.sub(r"\b([ap])\. ?m\b\.?", r"\1.m.", x["t"]))
        count["the Office's rule: warnings, " + ("in these lists" if (x["doc"], x["line"]) in held else "in the October report" if (vid, x["doc"]) in R["october"] else
           "only for “p. m.” or “p.m” in place of “p.m.”" if office_warns(plain) is None else "only for a time that the file leaves out" if "T" not in value(x["a"]) and not day_differs(x) else "other")] += 1
    # links
    L = D["links"]; hit = {}
    def put(i, kind, should):
        if i not in hit: hit[i] = (kind, should)
    at = collections.defaultdict(list)
    for i, r in enumerate(L): at[r["doc"], r["line"]].append(i)
    for (v, d, n), kind in V["links"].items():
        if v != vid: continue
        ix = [i for i in at[d, n] if own_target(vid, L[i]["target"])]
        if ix: used["links"].add((v, d, n))
        for i in ix:
            for j in [i] + goes_on(vid, L, i):
                rv, pg = V["right volume"].get((vid, d), ("", "")) if kind == "F" else ("", ""); k = printed_page(L, j)
                put(j, kind, "frus%s#pg_%s" % (rv, pg or (k[0] if k else re.sub(r".*pg_", "", L[j]["target"]))) if rv else "")
    for kind, v, d, ls, rv, pg in V["away"]:
        if v != vid: continue
        for q, n in enumerate(ls):
            ix = [i for i in at[d, n] if not own_target(vid, L[i]["target"]) and i not in hit]
            if pg: ix = ([i for i in ix if pg[q] in norm(L[i]["t"])] or ix)[:1]
            if not ix: open_.append(("a verdict names no link", (v, d, n), "", "")); continue
            used["away"].add((v, d, n))
            for i in ix: put(i, kind, ("%s#pg_%s" % ("" if rv == "own" else "frus" + rv, pg[q])) if rv else "")
    for i, r in enumerate(L):
        k3 = (vid, r["doc"], r["line"]); k = number_differs(L, i); reported = any(abs(n - r["line"]) <= 2 for n in R["links"].get((vid, r["target"]), []))
        if k and i not in hit:
            if k3 in V["numbers"]: used["numbers"].add(k3); put(i, "P", V["numbers"][k3])
            elif k3 in V["links read"]: used["links read"].add(k3)
            elif not reported: open_.append(("a link's number", k3, r["t"], r["target"]))
        elif i not in hit and volume_differs(vid, r):
            if k3 in V["links read"]: used["links read"].add(k3)
            elif not reported: open_.append(("a link's volume", k3, norm(r["b"])[-90:] + r["t"], r["target"]))
        if i in hit:
            if reported: continue
            kind, should = hit[i]
            rows.append({"kind": "links", "mark": MARKS["C"], "volume": vid, "document": r["doc"], "line": r["line"], "page": (r["page"] or "").replace("pg_", "p. "), "words before": norm(r["b"])[-150:], "link words": norm(r["t"]).strip(), "words after": norm(r["f"])[len(norm(r["t"])):].strip()[:60],
                         "opens": r["target"], "it cites": CITES[kind] + (" (%s)" % IN_TABLES[vid, r["doc"]] if (vid, r["doc"]) in IN_TABLES else ""), "should open": should, "x": r})
    for r in R["filed"]:
        if r["volume"] != vid: continue
        p = next((q for q in D["papers"] if q["line"] == int(r["head_line"]) and not q["document"]), None)
        if p is None: open_.append(("a filed paper is not at its line", (vid, r["filed_inside"], int(r["head_line"])), r["head"], "")); continue
        rows.append({"kind": "filed", "mark": r["mark"], "volume": vid, "filed inside": r["filed_inside"], "document": r["filed_inside"], "line": int(r["head_line"]), "head": r["head"], "date": r["date"], "list of papers line": r["row_line"], "list of papers date": r["row_date"],
                     "list of papers page": r["row_page"], "documents after": r["documents_after"], "evidence": r["note"], "x": p})
    for q in D["numbers"]:
        rows.append({"kind": "numbers", "mark": MARKS["Q"], "volume": vid, "document": q["doc"], "line": q["line"], "page": (q["page"] or "").replace("pg_", "p. "), "number": q["t"], "also a number in the opener": "yes" if q["opener"] else "no", "x": q})
    return rows, open_, used, count

def default_right(x):
    r = readings(x["t"] if x["own"] else re.sub(r"[\[\]]", "", x["t"]))
    if not r: return ""
    y, m, d = r[0][1]; return "%04d-%02d-%02d" % (y or int(value(x["a"])[:4] or 0), m, d)

# ------------------------------------------------------------------------------------------ the two runs

NUMBERED = re.compile(rb'<pb\b[^>]*?\bfacs="\d{4}"')
def chunk(job):
    """one process: the volumes given, read from git and judged"""
    clone, blobs, mode = job; V, R = verdicts(), earlier(); out = []
    p = subprocess.Popen(["git", "-C", clone, "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    def blob(sha):
        p.stdin.write((sha + "\n").encode()); p.stdin.flush(); size = int(p.stdout.readline().split()[2]); raw = p.stdout.read(size); p.stdout.read(1); return raw
    for vid, base, new in blobs:
        raw = blob(base); D = read(vid, raw, context=bool(new)); rows, open_, used, n = judge(vid, D, V, R)
        n.update({"files": 1, "files with documents": bool(D["docs"]), "documents": len(D["docs"]), "documents with a date of their own": sum(x["own"] for x in D["dates"]), "dates inside documents": len(D["dates"]), "page links inside documents": len(D["links"])})
        for r in notes(vid, D, raw):
            if r["found"] != r["line"]: open_.append(("a single item is not at its line", (vid, r["document"], r["line"]), r["what the file has"], str(r["found"])))
            rows.append(r)
        rows += scans(vid, raw, open_) + order(vid, D, raw, open_)
        n.update({"volumes with numbered scans": bool(NUMBERED.search(raw)), "page breaks with a numbered scan": len(NUMBERED.findall(raw))})
        if new: later = blob(new); out.append((vid, compare(vid, rows, D, read(vid, later, context=True), V, R, later), [], {}, n))
        else: out.append((vid, [strip(r) for r in rows], open_, {k: sorted(s) for k, s in used.items()}, n))
    p.stdin.close(); p.wait(); return out

def strip(r): return {k: v for k, v in r.items() if k not in ("x", "look", "found")}

def find(raw, look, doc):
    """the line where some words stand in a document of a file, or, when they stand only once, in the file. A space matches any space, and … anything inside an attribute"""
    text = raw.decode("utf-8"); p = re.compile(r"\s+".join(re.escape(w).replace("…", '[^"<>]*') for w in look.split())); m = None
    i = text.find('xml:id="%s"' % doc) if doc else -1
    if i >= 0: j = text.find('type="document"', i + 20); m = p.search(text, max(0, text.rfind("<div", 0, i)), j if j > 0 else len(text))
    if m is None: every = list(p.finditer(text)); m = every[0] if len(every) == 1 else None
    return text.count("\n", 0, m.start()) + 1 if m else None

EVERY_FIRST = ("frus1977-80v03",)                                                       # the volume where every 4th to 9th is stored as the 1st
RUNS = [("frus1865p3", 371, 403), ("frus1950v07", 800, 822)]                            # stretches of documents that are wrong the same way

LISTS = {"frus1977-80v27": ("C", "Its lists of {persons} persons and {terms} abbreviations and terms are linked by none of its {documents} documents", "Links, as in every other volume with such lists but one",
                            "No document carries persName/@corresp, gloss/@target or a pointer in its own @ana.", (153, 143, 100, 0, 0)),
         "frus1981-88v16": ("Q", "Its {documents} documents name people and terms only in each document’s own @ana ({pointers:,} pointers)", "Links in the text, if that is what is meant",
                            "No other volume does this.", (120, 108, 88, 0, 1041))}
def notes(vid, D, raw, exact=True, now=lambda d: d):
    """the single items: each is looked for by the words it quotes; the two volumes' lists are counted"""
    out = []
    for v, d, line, mark, has, should, why, look in SINGLE:
        if v == vid: out.append({"kind": "notes", "mark": MARKS[mark], "volume": v, "document": d, "line": line, "what the file has": has, "what it should be": should, "evidence": why, "found": find(raw, look, now(d)), "look": look, "x": {"doc": d}})
    if vid in LISTS:
        mark, has, should, why, want = LISTS[vid]; L = D["lists"]; is_ = tuple(L[k] for k in ("persons", "terms", "documents", "links", "pointers"))
        out.append({"kind": "notes", "mark": MARKS[mark], "volume": vid, "document": "", "line": L["line"], "what the file has": has.format(**L), "what it should be": should, "evidence": why, "found": L["line"] if (is_ == want if exact else L["links"] == 0 and L["documents"]) else None, "look": "", "x": {"doc": ""}})
    return out

PB = re.compile(r"<pb\b[^>]*>")
def page_breaks(raw):
    """(roman or not, page, scan, line) of each page break that has a page number and a numbered scan"""
    text = raw.decode("utf-8"); nl = [m.start() for m in re.finditer("\n", text)]; out = []
    for m in PB.finditer(text):
        n = re.search(r'\bn="\[?([0-9]+|[ivxlcIVXLC]+)\]?"', m.group(0)); f = re.search(r'\bfacs="(\d{4})"', m.group(0))
        if n and f: p = n.group(1); out.append((not p.isdigit(), int(p) if p.isdigit() else roman(p), int(f.group(1)), bisect.bisect_left(nl, m.start() + f.start()) + 1))
    return out

DOCUMENT = re.compile(r'<div\b[^>]*\btype="document"[^>]*>')
def falls(raw):
    """where a page number does not rise from one page break to the next: the two pages, and the document that holds each. (Page 1 begins a new count.)"""
    text = raw.decode("utf-8"); docs = [(m.start(), re.search(r'xml:id="([^"]*)"', m.group(0)).group(1)) for m in DOCUMENT.finditer(text)]; starts = [d[0] for d in docs]; out = []; before = None
    for m in PB.finditer(text):
        n = re.search(r'\bn="\[?([0-9]+)\]?"', m.group(0))
        if not n or not re.search(r'\bfacs="\d{4}"', m.group(0)): continue
        i = bisect.bisect_right(starts, m.start()) - 1; now = (int(n.group(1)), docs[i][1] if i >= 0 else "")
        if before and now[0] <= before[0] and now[0] != 1: out.append((before, now))
        before = now
    return out

def order(vid, D, raw, open_):
    """two documents where the second holds an earlier page's start than the first: the book has them the other way round"""
    out = []; want = {}
    for l in lines_of(ORDER):
        p = l.split()
        if "frus" + p[0] == vid: want[p[1], p[2]] = len(p) > 3
    for (n, a), (m, b) in falls(raw):
        if a == b and (vid, a) in FALLS_READ: continue
        if (a, b) not in want: open_.append(("a page number that goes back", (vid, a, 0), "page %d, then page %d in %s" % (n, m, b), "")); continue
        out.append({"kind": "order", "mark": MARKS["C"], "volume": vid, "document": a, "line": D["docs"][a]["line"], "turns to page": n, "stands before": b, "which turns to page": m, "x": {"doc": a, "other": b},
                    "evidence": "%s begins before page %d does, and %s after it. So the book has %s first.%s" % (b, m, a, b, " The scanned pages show it." if want.pop((a, b)) else "")})
    for a, b in want: open_.append(("a pair of documents is not as it was read", (vid, a, 0), b, ""))
    return out

def stretches(vid):
    """the stretches of page breaks that open another page's scan: first and last page, the first one's scan as it is and as it should be, why"""
    for l in lines_of(SCANS):
        v, a, b, now, right, why = l.split(" ", 5)
        if "frus" + v == vid: r = not a.isdigit(); yield r, a, b, roman(a) if r else int(a), roman(b) if r else int(b), int(now), None if right == "–" else int(right), why

def scans(vid, raw, open_):
    out = []; P = None
    for r, a, b, i, j, now, right, why in stretches(vid):
        P = P or page_breaks(raw); mine = [p for p in P if p[0] == r and i <= p[1] <= j]
        if not mine or mine[0][1] != i or [p for p in mine if p[2] - p[1] != now - i]: open_.append(("a stretch of scans is not as it was read", (vid, a, 0), "", ""))
        out.append({"kind": "scans", "mark": MARKS["C"], "volume": vid, "document": "", "line": mine[0][3] if mine else "", "first page": a, "last page": b, "page breaks": len(mine), "scan of the first page now": "%04d" % now,
                    "scan it should be": "%04d" % right if right else "none of this volume’s", "evidence": why, "x": {"doc": "", "stretch": (r, i, j, now, right)}})
    return out

def compare(vid, rows, D, N, V, R, raw):
    """each row looked for in a later copy of the volume, by the words round it"""
    index = {"dates": collections.defaultdict(list), "links": collections.defaultdict(list)}; loose = {"dates": collections.defaultdict(list), "links": collections.defaultdict(list)}
    for k in index:
        for x in N[k]:
            c = x.get("ctx", ""); index[k][c].append(x); b, t, f = (c.split("|") + ["", ""])[:3]; loose[k][b[-25:] + "|" + t].append(x)
    papers = {}; documents_then = collections.Counter(p["print"] for p in D["papers"] if p["document"])
    for p in N["papers"]: papers.setdefault(p["print"], []).append(p)
    # a document keeps its opening words when its number changes. Two can open with the same words, so its own number is tried first
    byopening = {}
    for d, t in N["flat"].items(): byopening.setdefault(t[:90], d)
    opening = lambda F, d: F["flat"].get(d, "")[:90]
    out, later = [], notes(vid, N, raw, exact=False, now=lambda d: d if opening(N, d) == opening(D, d) else byopening.get(opening(D, d), d))
    for r in rows:
        x, k, q = r["x"], r["kind"], strip(r); q["line then"] = r["line"]
        if k == "scans":
            roman_, i, j, now, right = x["stretch"]; mine = [p for p in page_breaks(raw) if p[0] == roman_ and i <= p[1] <= j]; off = {p[2] - p[1] for p in mine}
            q["state"] = "not found" if not mine else "stands" if off == {now - i} else "corrected" if right and off == {right - i} else "changed"; q["line"] = mine[0][3] if mine else ""; out.append(q); continue
        if k == "filed":
            m = papers.get(x["print"], []); asdoc = [p for p in m if p["document"]]; asdoc = asdoc if len(asdoc) > documents_then[x["print"]] else []; m = [p for p in m if not p["document"]]
            q["state"] = "corrected" if asdoc else "stands" if m else "not found"; q["line"] = (asdoc or m or [{"line": ""}])[0]["line"]; out.append(q); continue
        if k == "numbers":
            start = D["flat"].get(x["doc"], "")[:90]; m = [n for n in N["numbers"] if n["t"] == x["t"] and N["flat"].get(n["doc"], "")[:90] == start]; q["state"] = "stands" if m else "corrected"; q["line"] = m[0]["line"] if m else ""; q["document"] = m[0]["doc"] if m else q["document"]; out.append(q); continue
        if k == "notes":
            z = later[len([w for w in rows[:rows.index(r)] if w["kind"] == "notes"])]; at = z["found"]
            if at: q["what the file has"] = z["what the file has"]
            q["state"] = "stands" if at else "corrected" if N["docs"] else "not found"; q["line"] = at or ""; out.append(q); continue
        if k == "order":
            ids = list(N["flat"]); at = [next((i for i, d in enumerate(ids) if opening(N, d) == opening(D, e)), None) for e in (x["doc"], x["other"])]
            q["state"] = "not found" if None in at else "stands" if at[0] < at[1] else "corrected"; q["line"] = "" if at[0] is None else N["docs"][ids[at[0]]]["line"]; q["document"], q["stands before"] = [old if i is None else ids[i] for i, old in zip(at, (x["doc"], x["other"]))]; out.append(q); continue
        kind = "links" if k == "links" else "dates"; c = x.get("ctx", ""); b, t, f = (c.split("|") + ["", ""])[:3]
        m = index[kind].get(c) or loose[kind].get(b[-25:] + "|" + t) or []
        m = [y for y in m if y["doc"] == x["doc"]] or m; mended = False
        # a row whose own words have been changed is found by the words before and after it
        if not m and k in ("days", "others", "times"): m = [y for y in N["dates"] if b and y.get("ctx", "||").split("|")[0][-25:] == b[-25:] and y["ctx"].split("|")[2][:15] == f[:15]]; mended = bool(m)
        if not m: q["state"] = "corrected" if kind == "links" and any((b[-25:] + t) in s for s in N["flat"].values()) else "not found"; q["line"] = ""; out.append(q); continue
        y = m[0]; q["line"] = y["line"]; q["document"] = y["doc"]
        if kind == "links":
            same = y["target"] == x["target"]; q["opens now"] = y["target"]
            right = r["should open"] and re.sub(r"^%s(?=#)" % re.escape(vid), "", y["target"]) == r["should open"]
        else:
            same = value(y["a"]) == value(x["a"]) and (y["a"].get("ana") or "") == (x["a"].get("ana") or ""); q["stored now"] = value(y["a"]); now = value(y["a"])
            if k == "corrected": right = not [z for z in corrections(y["t"]) if follows(z[0], z[1], z[2], y) == "uncorrected"]
            elif k == "zulu": right = zulu(y) is None
            elif k == "times": right = clock_differs(y) is None and zulu(y) is None
            else: right = bool(r["should be"]) and now.startswith(r["should be"][:10]) or bool(re.search("apparent-typo", y["a"].get("ana") or "")) and r["mark"] == MARKS["S"]
            if mended: off = bool((clock_differs(y) or zulu(y)) if k == "times" else day_differs(y)); same = same and off; right = not off and (right or r["mark"] == MARKS["M"])
            elif r["mark"] == MARKS["M"]: right = False
        q["state"] = "stands" if same else "corrected" if right else "changed"; out.append(q)
    # what the rules find in the later copy that no verdict covers: matched to the earlier copy by the words round it
    held = lambda x: (x.get("ctx"), value(x["a"]) if "a" in x else x["target"])
    was = {held(x) for k in ("dates", "links") for x in D[k]}
    _, fresh, _, _ = judge(vid, N, dict(V, **{"links": {}, "away": [], "numbers": {}}), dict(R, filed=[], links=collections.defaultdict(list)))
    byline = {(x["doc"], x["line"]): x for k in ("dates", "links") for x in N[k]}
    for what, (v, d, n), t, val in fresh:
        x = byline.get((d, n))
        if x is not None and held(x) not in was: out.append({"kind": "unread", "state": "unread", "volume": v, "document": d, "line": n, "rule": what, "printed": t, "stored": val})
    return out

def rows_in():
    """the volumes that hold a row"""
    V = verdicts(); out = {r["volume"] for r in earlier()["filed"]} | {s[0] for s in SINGLE} | {"frus" + l.split()[0] for l in lines_of(SCANS) + lines_of(ORDER)} | set(LISTS) | {a[1] for a in V["away"]} | NUMBER_VOLUMES
    for k in ("days", "others", "styles", "old alone", "corrected", "zulu", "zulu other", "times", "links", "numbers"): out |= {key[0] for key in V[k]}
    return out

def spread(clone, blobs, mode):
    size = lambda b: b[3]; todo = sorted(blobs, key=size, reverse=True); piles = [[] for _ in range(PROCESSES * 6)]; load_ = [0] * len(piles)
    for b in todo: i = load_.index(min(load_)); piles[i].append(b[:3]); load_[i] += b[3]
    with ProcessPoolExecutor(PROCESSES) as ex: return sorted(r for part in ex.map(chunk, [(clone, p, mode) for p in piles if p]) for r in part)

def sizes(clone, blobs):
    out = git(clone, "cat-file", "--batch-check", data="\n".join(blobs).encode() + b"\n").decode().split("\n"); return {l.split()[0]: int(l.split()[2]) for l in out if l}

def write(folder, rows, extra=()):
    os.makedirs(folder, exist_ok=True)
    for k, (name, _) in FILES.items():
        mine = [r for r in rows if r["kind"] == k]
        if not mine: continue
        fields = list(extra) + FIELDS[k] + ([f for f in ("line then", "stored now", "opens now") if any(f in r for r in mine)] if extra else [])
        with open(os.path.join(folder, name), "w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fields, extrasaction="ignore", lineterminator="\n"); w.writeheader(); w.writerows(mine)

def natural(r): return (r["volume"], int(r["line"] or 0) if str(r["line"]).isdigit() else 0, r.get("document") or "")

def main():
    a = argparse.ArgumentParser(description="The errors in the Office's Foreign Relations files: check them, list them, or see what still stands."); a.add_argument("clone"); a.add_argument("--at", metavar="commit"); a.add_argument("--out", metavar="folder"); a = a.parse_args(); t0 = time.time()
    base = tree(a.clone, BASE); out = []
    def say(s=""): out.append(s); print(s)
    if not a.at:
        size = sizes(a.clone, list(base.values())); got = spread(a.clone, [(v, s, None, size[s]) for v, s in base.items()], "base")
        rows = sorted((r for g in got for r in g[1]), key=natural); open_ = [o for g in got for o in g[2]]; V = verdicts(); used = collections.defaultdict(set)
        for g in got:
            for k, s in g[3].items(): used[k] |= set(map(tuple, s))
        unused = [(k, x) for k in ("days", "others", "zulu", "zulu other", "times", "styles", "old alone", "not two", "corrected", "corrected apart", "links", "numbers", "links read") for x in sorted(set(V[k]) - used[k])]
        for o in open_: print("no verdict:", *o)
        for u in unused: print("a verdict with nothing to judge:", *u)
        if open_ or unused: raise SystemExit("stopped: %d without a verdict, %d verdicts without a place. Nothing is written." % (len(open_), len(unused)))
        folder = a.out or HERE; write(folder, rows)
        say("HistoryAtState/frus at %s" % BASE); n = collections.Counter()
        for g in got: n.update(g[4])
        say("; ".join("%s %s" % ("{:,}".format(n[k]), k) for k in ("files", "files with documents", "documents", "documents with a date of their own", "dates inside documents", "page links inside documents")))
        say(); report(rows, say); more(rows, n, say)
        with open(os.path.join(folder, "summary.txt"), "w", encoding="utf-8") as h: h.write("\n".join(out) + "\n")
    else:
        commit = git(a.clone, "rev-parse", a.at + "^{commit}").decode().strip(); new = tree(a.clone, commit); changed = {v for v in base if new.get(v) != base[v]}; size = sizes(a.clone, list(base.values()))
        got = spread(a.clone, [(v, s, new.get(v) if v in changed else None, size[s] * (3 if v in changed else 1)) for v, s in base.items() if v in changed or v in rows_in()], "at"); rows = []
        for v, rs, open_, used, n in got:
            for r in rs:
                if v not in new: r["state"] = "the volume is gone"
                elif v not in changed: r["state"] = "stands"; r["line then"] = r["line"]
                rows.append(r)
        rows.sort(key=natural); folder = a.out or "standing-at-" + commit[:9]; write(folder, [r for r in rows if r["kind"] != "unread"], extra=("state",)); fresh = [r for r in rows if r["kind"] == "unread"]
        say("HistoryAtState/frus at %s, against %s" % (commit, BASE)); say("%d of the %d files changed; %d are new" % (len(changed), len(base), len(set(new) - set(base)))); say()
        say("%-34s %7s %10s %8s %10s" % ("", "stands", "corrected", "changed", "not found"))
        for k, (name, _) in FILES.items():
            c = collections.Counter(r["state"] for r in rows if r["kind"] == k)
            if c: say("%-34s %7d %10d %8d %10d" % (name, c["stands"], c["corrected"], c["changed"], c["not found"]))
        gone = sorted({r["volume"] for r in rows if r["state"] == "the volume is gone"})
        if gone: say(); say("volumes that are gone, with their %d rows: %s" % (sum(r["state"] == "the volume is gone" for r in rows), ", ".join(gone)))
        if fresh:
            say(); say("found by a rule in the files that changed, and not read:")
            for r in fresh: say("  %s %s line %s, %s: “%s” stored %s" % (r["volume"], r["document"], r["line"], r["rule"], r["printed"][:70], r["stored"]))
        if set(new) - set(base): say(); say("new files, not read: " + ", ".join(sorted(set(new) - set(base))))
        with open(os.path.join(folder, "summary.txt"), "w", encoding="utf-8") as h: h.write("\n".join(out) + "\n")
        say(); print("the lists, with today's lines, are in " + folder)
    print("%.0f seconds" % (time.time() - t0))

def table(rows, say, *keys, most=99):
    c = collections.Counter(tuple(r.get(k, "") for k in keys) for r in rows)
    for k, n in sorted(c.items(), key=lambda q: (-q[1], q[0]))[:most]: say("    %6s  %s" % ("{:,}".format(n), ", ".join(map(str, k))))

def report(rows, say):
    for k, (name, what) in FILES.items():
        mine = [r for r in rows if r["kind"] == k]; m = collections.Counter(r["mark"] for r in mine)
        if k == "scans": say("%s: %s" % (name, what)); say("    %s page breaks in %d volumes, in %d stretches" % ("{:,}".format(sum(r["page breaks"] for r in mine)), len({r["volume"] for r in mine}), len(mine))); continue
        say("%s: %s" % (name, what)); say("    %s rows, %s documents, %d volumes: %s" % ("{:,}".format(len(mine)), "{:,}".format(len({(r["volume"], r["document"]) for r in mine})), len({r["volume"] for r in mine}), ", ".join("%s %s" % ("{:,}".format(n), q) for q, n in m.most_common())))
    q = [r for r in rows if r["kind"] == "filed" and r["mark"] == "confirmed"]; say("papers-filed-inside.csv, the confirmed alone: %d papers in %d volumes, inside %d documents" % (len(q), len({r["volume"] for r in q}), len({(r["volume"], r["document"]) for r in q})))

def part_wrong(r):
    """which part of a document's own date is wrong"""
    if r["should be"] == "as stored": return "nothing: the stored date looks right"
    a, b = re.findall(r"\d+", r["stored"])[:3], re.findall(r"\d+", r["should be"])[:3]
    if len(a) < 3 or len(b) < 3: return "the month" if a[:1] == b[:1] else "more than one part"
    d = [n for n, p, q in zip(("the year", "the month", "the day"), a, b) if p != q]; return d[0] if len(d) == 1 else "more than one part"

SCANNED = re.compile("The scanned (?:page|original)")
def more(rows, n, say):
    """the other figures the note quotes"""
    by = lambda k: [r for r in rows if r["kind"] == k]; num = lambda k: "{:,}".format(n[k])
    say(); say("dates-of-documents.csv, what is wrong"); table([dict(r, part=part_wrong(r)) for r in by("days")], say, "part")
    say("dates-of-documents.csv, the volumes with most"); table(by("days"), say, "volume", most=9)
    say("dates-of-documents.csv, settled by"); table([dict(r, by="the file number" if r["evidence"].startswith("File number") else "the List of Papers" if "List of Papers gives" in r["evidence"] else "the scanned page" if SCANNED.match(r["evidence"]) else "something else") for r in by("days") if r["mark"] == "confirmed"], say, "by")
    say("%s, documents dated in the first dateline" % EVERY_FIRST[0]); [say("    %6s  %s" % (num(k), k.split(", ", 1)[1])) for k in sorted(n) if k.startswith(EVERY_FIRST[0] + ", printed")]
    say("dates-of-documents.csv, that take the month of their receipt: %d" % sum("month it was received in" in r["evidence"] for r in by("days")))
    say("frus1865p4, letters of June 1865 stored as July: %d" % sum(r["volume"] == "frus1865p4" and r["should be"][:7] == "1865-06" and r["stored"][:7] == "1865-07" for r in by("days")))
    for v, a, b in RUNS:
        hits = [r for r in by("days") if r["volume"] == v and a <= int(re.sub(r"\D", "", r["document"])) <= b]; say("%s, d%d to d%d: %d in dates-of-documents.csv" % (v, a, b, len(hits)))
    say("page-links.csv, what the words cite"); table([dict(r, c=r["it cites"].split(" (")[0]) for r in by("links")], say, "c")
    say("page-links.csv, what they open"); table([dict(r, own="a page of their own volume" if re.match(r"(?:%s)?#" % re.escape(r["volume"]), r["opens"]) else "a page of another volume") for r in by("links")], say, "own")
    say("page-links.csv, the volumes with most"); table(by("links"), say, "volume", most=12)
    say("dates-in-old-style.csv, by date"); table(by("styles"), say, "date of"); table([dict(r, evidence=r["evidence"].split(YEAR_TOO)[0]) for r in by("styles")], say, "evidence")
    say("    %6d  of them with a slip in the printed year as well" % sum(YEAR_TOO in r["evidence"] for r in by("styles"))); say("    %6s  others print both and store the new one" % num("two styles, the new one stored"))
    say("times-in-zulu.csv, by volume"); table(by("zulu"), say, "volume"); say("    %6s  of frus1977-80v12’s Zulu times are right" % num("Zulu and stored right: frus1977-80v12"))
    say("times-of-documents.csv, what seems to have happened"); table(by("times"), say, "looks like")
    say("dates-inside-documents.csv, by date"); table(by("others"), say, "date of"); say("    %6d  of them a lunar month taken for a Western one" % sum("month is a lunar one" in r["evidence"] for r in by("others")))
    say("dates-corrected-in-print.csv, what was corrected"); table([dict(r, part=r["should be"].split(" ")[0] if not r["should be"].startswith("month and") else "month and day") for r in by("corrected")], say, "part", "mark")
    [say("    %6s  already follow the editors: %s" % (num(k), k.rsplit(": ", 1)[1])) for k in sorted(n) if k.startswith("corrected in print and in the file")]
    say("numbers-as-source-notes.csv, by volume"); table(by("numbers"), say, "volume")
    say("settled by the scanned page"); table([dict(r, f=FILES[r["kind"]][0]) for r in rows if r["kind"] in ("days", "others", "times", "notes") and r["mark"] in (MARKS["C"], MARKS["M"]) and SCANNED.search(r["evidence"])], say, "f", "mark")
    say("in a dateline that the file supplies and the book does not print"); [say("    %6s  %s" % (num(k), k.rsplit(": ", 1)[1])) for k in sorted(n) if k.startswith("in a dateline that the file supplies")]
    say("page-scans.csv, by volume"); c = collections.Counter()
    for r in by("scans"): c[r["volume"]] += r["page breaks"]
    [say("    %6s  %s" % ("{:,}".format(q), v)) for v, q in sorted(c.items(), key=lambda q: (-q[1], q[0]))]; say("    %s page breaks in %s volumes have a numbered scan" % (num("page breaks with a numbered scan"), num("volumes with numbered scans")))
    say("documents-out-of-order.csv, by volume"); table(by("order"), say, "volume")
    say("the Office’s own rule, schema/frus-dates.sch “date-matches-attributes”, transcribed (not run)"); [say("    %6s  %s" % (num(k), k.replace("the Office's rule: ", "").replace("the Office's rule on ", ""))) for k in sorted(n) if "the Office's rule" in k]

# -------------------------------------------------------------------------- the readings
# Every row below was read in the file before it was marked.

LIST_VOLUMES = {"frus1977-80v27", "frus1981-88v16"}
NUMBER_VOLUMES = set("frus1865p3 frus1866p1 frus1867p1 frus1870 frus1872p2v5 frus1888p1 frus1915 frus1915Supp frus1917Supp01v01".split())

# the single items: volume, document, line, mark, what the file has, what it should be, why, the words to look for
SINGLE = [
    ('frus1865p4', 'd899', 58032, 'Q', 'An undated address, given limits of April 9 and April 15, 1865', 'April 15, 1865, or a few days later', 'The address answers news that reached Switzerland “by telegraph last Saturday,” which was April 15 (frus1865p3 d225, of April 18). So April 15 is its earliest day, not its latest.', 'notAfter="1865-04-15T23:59:59+00:29" notBefore="1865-04-09'),
    ('frus1870', 'd131', 19065, 'C', 'Its first source note reads “No. 92.]”', '“No. 131.”', 'The List of Papers numbers it 131 (Mr. De Long to Mr. Fish, Oct. 10). No. 92 is the despatch’s own number.', 'No. 92.]</hi></note>'),
    ('frus1870', 'd230', 34903, 'C', 'Its first source note reads “No. 23.”', '“No. 231.”', 'The List of Papers numbers it 231 (Sept. 26).', 'type="source">No. 23.</note>'),
    ('frus1870', 'd282', 40555, 'C', 'The head of the paper filed inside it reads “Mr. Be Long”', '“Mr. De Long”', 'The writer is the minister to Japan, Mr. De Long: the List of Papers has the despatch as No. 284, of “Jan. 22,” with “do” under his name.', '>Mr. Be Long</persName>'),
    ('frus1871', 'd168', 43186, 'C', 'The five inclosures of paper No. 153 (d167) are documents of their own, d168 to d172', 'Attachments of d167', 'The List of Papers has no row for any of the five. It gives No. 153 as “inclosing correspondence between the diplomatic corps and Count Bismarck, and also other correspondence.”', 'subtype="historical-document" type="document" xml:id="…"> <head><persName type="from">Count de Bismarck'),
    ('frus1884', 'd11', 11543, 'C', 'The page break for page 13 is numbered 12', '13', 'The scanned page is page 13, and the break’s xml:id is pg_13.', '<pb facs="0113" n="12" xml:id="pg_13"/>'),
    ('frus1888p1', 'd3', 18475, 'C', 'frus:doc-dateTime-min is November 19, 1887', 'November 29, 1887', 'The document’s date is printed and stored as November 29, 1887, and frus:doc-dateTime-max follows it.', 'frus:doc-dateTime-min="1887-11-19T23:16:00-05:00" n="…"'),
    ('frus1940v02', 'd855', 57794, 'C', 'Its heading reads “Memorandum of Conversation, hy the Assistant Secretary of State”', '“by the Assistant Secretary of State”', 'The scanned page has “by” (p. 733).', 'Memorandum of Conversation, hy the Assistant Secretary of State'),
    ('frus1945Berlinv01', 'd250', 49520, 'C', 'Its source note reads “Traman Papers”', '“Truman Papers”', 'The scanned page has “Truman Papers” (p. 309).', 'type="source">Traman Papers</note>'),
    ('frus1945Berlinv02', 'd710a-151', 70446, 'C', 'Its source note reads “Traman Papers”', '“Truman Papers”', 'The scanned page has “Truman Papers” (p. 528).', 'type="source">Traman Papers</note>'),
    ('frus1945Berlinv02', 'd755', 79314, 'C', 'Its source note reads “Traman Papers”', '“Truman Papers”', 'The scanned page has “Truman Papers” (p. 654).', 'type="source">Traman Papers</note>'),
    ('frus1952-54v13p1', 'd202', 38281, 'C', 'Its source note reads “Elsenhower Library”', '“Eisenhower Library”', 'The scanned page has “Eisenhower Library” (p. 419).', 'type="source">Elsenhower Library,'),
    ('frus1952-54v13p1', 'd202', 38284, 'C', 'Its heading reads “Memorandum of Conversation, iy the Secretary of State”', '“by the Secretary of State”', 'The scanned page has “by” (p. 419).', 'Memorandum of Conversation, iy the Secretary of State'),
    ('frus1952-54v13p1', 'd636', 81988, 'C', 'Its source note reads “Elsenhower Library”', '“Eisenhower Library”', 'The scanned page has “Eisenhower Library” (p. 1150).', 'type="source">Elsenhower Library,'),
    ('frus1952-54v13p1', 'd785', 95793, 'C', 'Its source note reads “Elsenhower Library”', '“Eisenhower Library”', 'The scanned page has “Eisenhower Library” (p. 1381).', 'type="source">Elsenhower Library,'),
    ('frus1961-63v10-12mSupp', 'd687', 150068, 'C', 'The page break for page 1704 stands inside page 1761', 'In d665, before “the US, will be careful not to engage in”', 'The scanned page 1704 begins with these words. They are on page 1761 too, and the break was put there.', 'n="1704" type="typeset"'),
    ('frus1961-63v24', 'd35', 15592, 'C', 'Its source note reads “Kennedy Libary”', '“Kennedy Library”', 'The scanned page has “Kennedy Library” (p. 94).', 'Source: Kennedy Libary,'),
    ('frus1964-68v12', 'd340', 52320, 'C', 'The page breaks for pages 719 and 718 stand in the wrong places, and in the wrong order', '718 before “The Prime Minister interjected that he was not suggesting,” and 719 before “The President responded that he would consider”', 'The scanned pages begin with these words. The break for 719 stands in the middle of page 718, and the one for 718 at the start of page 719.', 'n="719" xml:id="pg_719"'),
    ('frus1969-76v17', '', 14526, 'Q', 'In the list of persons, Li Kwoh-ting is Minister of Economic Affairs “from until 1969”', 'The first date, or “until 1969”', 'The first date is missing in print too (p. XLII). The only list that gives one is frus1964-68v30’s, “from February 1956.”', 'Republic of China, from until 1969'),
    ('frus1969-76v22', 'd51', 11854, 'C', 'Note 2: “President Nixon resigned on August 8.”', 'August 9', 'He announced it on August 8, 1974, and resigned on August 9 (frus1969-76v38p1 d37, among others).', 'resigned on August 8.'),
    ('frus1969-76v33', 'd73', 25435, 'C', '“After Richard Nixon resigned on August 8, 1974”', 'August 9', 'He announced it on August 8, 1974, and resigned on August 9 (frus1969-76v38p1 d37, among others).', 'resigned on August 8, 1974'),
    ('frus1969-76v38p1', 'd84', 29947, 'C', 'Note 2 cites the New York Times of January 20, 1976', 'January 20, 1977', 'The document’s source note dates the same day’s paper, with the interview, January 20, 1977.', 'ibid., January 20, 1976, pp. 1, 16)'),
    ('frus1969-76ve11p1', 'd21', 17794, 'C', 'The source note: “President Nixon resigned on August 8.”', 'August 9', 'He announced it on August 8, 1974, and resigned on August 9 (frus1969-76v38p1 d37, among others).', 'President Nixon resigned on August 8.'),
    ('frus1969-76ve12', '', 18332, 'C', 'In the list of persons, William H. Gleysteen, Jr., is Deputy Chief of Mission, Taipei, “from until 1974”', '“from June 1971 until 1974”', 'frus1969-76v19p2’s list has him there “from June 1971.”', 'Taipei, from until 1974'),
    ('frus1969-76ve12', '', 18885, 'C', 'In the list of persons, Colgate S. Prentice is Deputy Assistant Secretary of State for Congressional Relations “from until June 1973”', '“from October 1969 until June 1973”', 'Three other lists have him there “from October 1969” (frus1969-76v17, frus1969-76v19p2 and frus1969-76ve13).', 'Congressional Relations from until June 1973'),
    ('frus1969-76ve13', '', 16274, 'Q', 'In the list of persons, Li Kwoh-ting is Minister of Economic Affairs “from until 1969”', 'The first date, or “until 1969”', 'The same entry as in frus1969-76v17.', 'Republic of China, from until 1969'),
    ('frus1977-80v17p1', '', 4354, 'C', 'In the list of persons, William C. Harrop is Deputy Assistant Secretary of State for African Affairs “from until 1980”', '“from July 1977 until May 1980”', 'The lists of frus1977-80v17p2 and frus1977-80v30 give both dates. The first is missing in print too (p. XXII).', 'African Affairs from until 1980'),
    ('frus1977-80v17p1', 'd52', 11211, 'C', 'Note 8 reads “For a summary of the finding, see .” The reference is inside a comment', '“see Foreign Relations, 1977–1980, Southern Africa, Document 18”: frus1977-80v16#d18', 'The scanned page has it (p. 115).', 'see <!--<hi rend="italic">Foreign Relations</hi>, 1977–1980, Southern Africa, Document 18-->'),
    ('frus1977-80v17p1', 'd85', 18328, 'C', 'The source note reads “Document 115, and , SALT II, 1972–1980, Document 204.” The volume’s number is inside a comment', '“and vol. XXXIII, SALT II, 1972–1980, Document 204”: frus1969-76v33#d204', 'The scanned page has it (p. 234). The comment’s own target, frus1977-80v33, is no volume. frus1969-76v33 d204 is of the same meeting, May 27, 1978.', 'and <!--<ref target="frus1977-80v33#d204">vol. XXXIII</ref>-->'),
    ('frus1977-80v21', 'd116', 30466, 'C', 'Its last paragraph, “There is a limit to what we can do at once in Congress,” is out of its place', 'Before “The Prime Minister summed up his situation”', 'The scanned pages have it there (pp. 363–364). The break for page 364 is inside it, and so stands after those for 365 and 366.', '“There is a limit to what we can do at once in Congress,”'),
    ('frus1977-80v22', 'd169', 41778, 'C', 'Note 2 reads “see the chapter on intelligence policy and reform in .” The reference is inside a comment', '“in Foreign Relations, 1977–1980, vol. XXVIII, Organization and Management of Foreign Policy”: frus1977-80v28', 'The scanned page has it (p. 593), with XXXVIII, a slip for XXVIII. The comment’s own target, frus1977-80v38, is no volume.', 'reform in <!--<ref target="frus1977-80v38">'),
    ('frus1977-80v22', 'd268', 57339, 'C', 'Note 7 reads “See .” The reference is inside a comment', '“See Foreign Relations, 1977–1980, vol. I, Foundations of Foreign Policy, Document 29”: frus1977-80v01#d29', 'The scanned page has it (p. 888). The comment’s own target has the volume as frus1977-1980v01.', 'See <!--<ref target="frus1977-1980v01#d29">'),
    ('frus1977-80v23', 'd29', 16079, 'C', 'Note 2 reads “The memorandum is printed in .” The reference is inside a comment', '“in Foreign Relations, 1977–1980, vol. XVII, The Horn of Africa, Document 77”: frus1977-80v17p1#d77', 'The scanned page has it (p. 70). The comment’s target is right.', 'printed in <!--<ref target="frus1977-80v17p1#d77">'),
    ('frus1977-80v24', '', 12138, 'C', 'In the list of persons, William Perry Stedman is U.S. Ambassador to Bolivia “from until June 1977”', '“from October 1973 until June 1977”', 'frus1969-76ve11p2’s list has him there “from October 3, 1973.” The first date is missing in print too (p. XLI).', 'Bolivia from until June 1977'),
]

# page breaks that open another page's scan (pb/@facs): volume, first and last page of the stretch, the first page's scan as it is and as it should be, why.
# Read on the Office's image server on December 30, 2026: one page near the end of each volume with numbered scans, the pages on each side of every place
# where the numbers shift against the pages (51 volumes), and then the edges of each stretch
SCANS = r"""
1866p2 630 630 0434 0704 0434 is page 360’s scan.
1906p2 1181 1181 1339 – Page 1181 has no scan. 1338 is page 1180, and 1339 is page 1182.
1906p2 1182 1666 1340 1339 Page 1181 has no scan, and the numbers go on as if it had.
1935v04 409 420 0502 – Pages 409 to 420 have no scans. 0501 is page 408, and 0502 is page 421.
1935v04 421 988 0514 0502 Pages 409 to 420 have no scans, and the numbers go on as if they had.
1945v02 1377 1577 1389 – From 1389 on, the scans are pages of Volume III: 1389 is its page 1379. 1388 is this volume’s page 1376.
1961-63v10-12mSupp 1704 1704 1936 1879 1936 is page 1761’s scan. The break stands inside that page (single-items.csv).
1961-63v10-12mSupp 1705 1761 1879 1880 1879 is page 1704’s scan, and 1935 is page 1760’s.
1961-63v13 520 521 0541 – Pages 520 and 521 have no scans. 0540 is page 519, and 0541 is page 522.
1961-63v13 522 1269 0543 0541 Pages 520 and 521 have no scans, and the numbers go on as if they had.
1961-63v23 138 1037 0165 0169 0165 is page 134’s scan. Pages 136 and 137 have none.
1964-68v12 718 718 0755 0754 The break stands at the start of page 719 (single-items.csv).
1964-68v12 719 719 0754 0755 The break stands in the middle of page 718 (single-items.csv).
1969-76ve15p2Ed2 II XLII 0002 0003 0004 is page III’s scan, and 0006 is page V’s.
1969-76ve15p2Ed2 1 1162 0043 0044 0043 is page XLII’s scan.
1977-80v21 364 364 0399 0397 The break stands after those for pages 365 and 366, with its paragraph (single-items.csv).
1977-80v21 365 366 0397 0398 0397 is page 364’s scan.
1977-80v24 II XLI 0002 0003 0004 is page III’s scan, and 0005 is page IV’s.
1977-80v24 1 1085 0042 0043 0042 is page XLI’s scan, and 0044 is page 2’s.
1981-88v10 XXXI XXXI 0031 0032 0031 is page XXX’s scan.
1981-88v10 1 1420 0032 0042 0032 is page XXXI’s scan. The file has no page breaks for the pages between them.
1981-88v11 348 419 0376 0377 0376 is page 347’s scan. The file has no page break for page 347.
1981-88v11 421 1582 0448 0450 0448 is page 419’s scan. The file has no page break for page 420 either.
"""

# documents that stand before one the book prints first: volume, the first in the file, the second, and "page" where the scanned pages were looked at
ORDER = r"""
1948v04 d192 d193 page
1949v03 d253 d254
1949v04 d411 d412
1949v05 d11 d12
1949v05 d142 d143
1949v05 d161 d162 page
1949v06 d159 d160
1949v06 d196 d198
1949v06 d235 d236
1949v06 d844 d845 page
1949v06 d1063 d1065
1950v02 d464 d465
1950v04 d283 d284
1950v04 d577 d578
1950v05 d650 d651
1950v05 d847 d848
1950v07 d640 d641 page
1951v03p1 d281 d282
1951v05 d24 d25 page
1951v05 d66 d67
"""
# page numbers that go back inside one document: each is a single item
FALLS_READ = {("frus1884", "d11"), ("frus1961-63v10-12mSupp", "d687"), ("frus1964-68v12", "d340"), ("frus1977-80v21", "d116")}

# documents' own dates: volume, document, mark, [>the right day], why
OWN_DAYS = r"""
1862 d24 C The List of Papers gives “Feb. 27.”
1862 d162 C The List of Papers gives “Oct. 13.”
1862 d296 C The List of Papers gives “July 17.”
1862 d591 C The List of Papers gives “June 24.”
1863p1 d327 C The List of Papers gives “Nov. 24.”
1863p2 d433 C The List of Papers gives “Dec. 25.”
1863p2 d483 N April has 30 days.
1865p2 d210 C >1865-04-18 Printed “April I8,” with a letter for the 1. It stands between two letters of April 18 to the same man.
1865p2 d212 C The List of Papers gives “Apr. 18.”
1865p3 d371 C The List of Papers gives “June 13.”
1865p3 d373 C The List of Papers gives “June. 21.”
1865p3 d375 C The List of Papers gives “June 29.”
1865p3 d376 C The List of Papers gives “June 30.”
1865p3 d378 C The List of Papers gives “July 6.”
1865p3 d379 C The List of Papers gives “July 6.”
1865p3 d380 C The List of Papers gives “July 10.”
1865p3 d381 C The List of Papers gives “July 11.”
1865p3 d382 C The List of Papers gives “July 14.”
1865p3 d383 C The List of Papers gives “July 17.”
1865p3 d384 C The List of Papers gives “July 17.”
1865p3 d386 C The List of Papers gives “July 24.”
1865p3 d388 C The List of Papers gives “July 28.”
1865p3 d389 C The List of Papers gives “July 28.”
1865p3 d390 C The List of Papers gives “July 31.”
1865p3 d391 C The List of Papers gives “July 31.”
1865p3 d392 C The List of Papers gives “Aug. 5.”
1865p3 d395 C The List of Papers gives “Sept. 6.”
1865p3 d398 C The List of Papers gives “Sept. 21.”
1865p3 d402 C The List of Papers gives “Oct. 6.”
1865p3 d403 C The List of Papers gives “Oct. 6.”
1865p3 d545 C The List of Papers gives “Jan. 28.”
1865p3 d546 C The List of Papers gives “Jan. 31.”
1865p3 d547 C The List of Papers gives “July 9.”
1865p3 d555 C The List of Papers gives “Mar. 15.”
1865p3 d563 C The List of Papers gives “July 21.”
1865p3 d567 C The List of Papers gives “Aug. 12.”
1865p3 d569 C The List of Papers gives “Oct. 10.”
1865p4 d92 C >1865-05-24 The letter speaks of a session on “the 10th of May instant,” so the lodge’s third month was May.
1865p4 d93 Q >1865-05-16 Another French lodge’s letter (d92) shows that its third month was May. This one may count the same way. The scanned page has the same words (p. 62).
1865p4 d235 C The letter reports a meeting held “on the 30th and 31st ultimo”: the month before it had 31 days, so it is of June.
1865p4 d275 C The scanned page has June 16, 1865 (p. 176).
1865p4 d291 C The scanned page has June 3, 1865 (p. 184).
1865p4 d322 C The scanned page has June 13, 1865 (p. 196).
1865p4 d395 C The news of the murder reached Europe on April 26 (d665, d879), so the letter cannot be of April 25.
1865p4 d486 C The text: “held on the seventeenth day of April.”
1865p4 d532 C The text: “on Tuesday, the 2d day of May, 1865.”
1865p4 d580 C The text: “this 9th day of May, 1865.”
1865p4 d768 C d767, the letter that sent it: “in its session of the 30th of April last.”
1865p4 d776 S >1865-06-19 The scanned page has June 9 too (p. 471). frus1865p3 d250, the reply of June 20, acknowledges “your letter of yesterday.” The letter is of June 19: the print’s June 9 and the file’s July 9 are both wrong.
1865p4 d795 C The scanned page has June 19, 1865 (p. 487).
1865p4 d830 C The scanned page has June 23, 1865 (p. 512).
1865p4 d833 C The scanned page has September 25, 1865 (p. 515).
1865p4 d834 C The scanned page has June 3, 1865 (p. 515).
1865p4 d837 C It is No. 311; No. 306 (d836) is of May 26.
1865p4 d863 C frus1865p2 d673, to the same minister, answers this note and dates it “On the 9th of June last.”
1865p4 d893 C Mr. Fogg’s despatch of June 20 (d896) sent these addresses to Washington.
1865p4 d896 C frus1865p3 d231 prints the same despatch, No. 93, with June 20.
1866p1 d152 C The List of Papers gives “Aug. 23.”
1867p1 d179 C The List of Papers gives “Nov. 19.”
1867p2 d460 C The List of Papers gives “Feb. 14.”
1868p1 d244 N Old and new style are both printed; the new-style day is encoded.
1868p1 d247 N Old and new style are both printed; the new-style day is encoded.
1868p1 d249 N Old and new style are both printed; the new-style day is encoded.
1868p1 d250 N Old and new style are both printed; the new-style day is encoded.
1870 d44 C The List of Papers gives “July 18.” The file has the month it was received in.
1870 d50 C The List of Papers gives “July 26.” The file has the month it was received in.
1870 d53 C The List of Papers gives “July 29.” The file has the month it was received in.
1870 d54 C The List of Papers gives “July 29.” The file has the month it was received in.
1870 d66 C The List of Papers gives “Aug. 26.” The file has the month it was received in.
1870 d67 C The List of Papers gives “Aug. 26.” The file has the month it was received in.
1870 d68 C The List of Papers gives “Aug. 29.” The file has the month it was received in.
1870 d86 C The List of Papers gives “Sept. 21.” The file has the month it was received in.
1870 d87 C The List of Papers gives “Sept. 26.” The file has the month it was received in.
1870 d93 C The List of Papers gives “Oct. 24.” The file has the month it was received in.
1870 d94 C The List of Papers gives “Oct. 24.” The file has the month it was received in.
1870 d114 C The List of Papers gives “Aug. 24.” The file has the month it was received in.
1870 d150 C The List of Papers gives “July 16.” The file has the month it was received in.
1870 d162 C The List of Papers gives “Sept. 21.” The file has the month it was received in.
1870 d166 C The List of Papers gives “Sept. 29.” The file has the month it was received in.
1870 d300 C The List of Papers gives “July 17.” The file has the month it was received in.
1871 d28 C The List of Papers gives “June 10.” The file has the month it was received in.
1871 d308 C The List of Papers gives “April 29.” The file has the month it was received in.
1871 d350 C The List of Papers gives “Nov. 19.” The file has the month it was received in.
1872p2v2 d22 C 19 is the house number printed before the date: “19 Rue de Marignan, June 17, 1864.”
1872p2v2 d228 C The List of Papers gives “June 7, 18.”
1872p2v2 d229 C The List of Papers gives “June 7, 18.”
1872p2v4 d2 C The List of Papers gives “December 15.”
1872p2v5 d7 C >1663-03-24 It is the charter of Charles II for Carolina, printed as of March 24, 1663. The file has 1863.
1872p2v5 d87 C The volume’s own list of these papers gives October 23, 1858.
1872p2v5 d112 N An undated paper.
1875v02 d211 C d212, No. 138 of May 18, sends the text of this telegram.
1875v02 d319 C Received September 29; it follows despatches of August 11 and 14.
1875v02 d322 C Written in Washington and received May 20.
1875v02 d362 C Received June 11.
1875v02 d384 C It sends a decree of March 16.
1876 d13 C The List of Papers gives “July 22.”
1876 d250 N Old and new style are both printed; the new-style day is encoded.
1876 d267 M The scanned page has no dateline (p. 487). Its heading and the List of Papers give November 29, 1873, as stored. The dateline’s November 11 is the file’s own.
1888p2 d421 C The List of Papers gives “Apr. 16.”
1894app2 d495 C The List of Papers gives “May 9, 18.”
1898 d176 C >1897-03-02 President Cleveland signed it, and he left office on March 4, 1897; the next document is of March 3, 1897.
1898 d594 N 2 a.m. of the next day, marked.
1898 d600 N Midnight.
1898 d849 N Midnight, marked.
1902 d74 C >1902-06-14 It ratifies a convention of October 26, 1901, and stands between papers of June 11 and August 25, 1902.
1902app1 d14 N Old and new style are both printed; the new-style day is encoded.
1902app1 d64 N Old and new style are both printed; the new-style day is encoded.
1902app1 d66 N Old and new style are both printed; the new-style day is encoded.
1902app1 d86 C The certificate is No. 6616; No. 6615 (d87) is of December 6.
1902app1 d119 C The certificate’s number, 5122, is lower than No. 5883 of October 4 (d56).
1902app1 d127 N Old and new style are both printed; the new-style day is encoded.
1902app1 d137 C The text: “On the 29th of August (September 10), 1892.”
1902app1 d148 N Old and new style are both printed; the new-style day is encoded.
1902app1 d149 N Old and new style are both printed; the new-style day is encoded.
1902app1 d151 N Old and new style are both printed; the new-style day is encoded.
1902app1 d163 N Old and new style are both printed; the new-style day is encoded.
1902app1 d164 N Old and new style are both printed; the new-style day is encoded.
1902app1 d166 N Old style, marked.
1902app1 d167 N Old and new style are both printed; the new-style day is encoded.
1902app1 d168 N Old and new style are both printed; the new-style day is encoded.
1902app1 d169 N Old and new style are both printed; the new-style day is encoded.
1902app1 d170 N Old and new style are both printed; the new-style day is encoded.
1902app1 d171 N Old and new style are both printed; the new-style day is encoded.
1902app2 d41 C >1883-07-17 MDCCCLXXXIII, “in the sixth year” of Leo XIII, who became Pope in 1878. The translation prints MDCCCLXXIII, a slip the file follows.
1903 d374 C The List of Papers gives “Dec. 10.”
1905 d796 N Old and new style are both printed; the new-style day is encoded.
1906p2 d431 C The List of Papers gives “Aug. 27.”
1914-20v01 d201 C The scanned page has November 20, 1915 (p. 218).
1914Supp d292 C The List of Papers gives “Aug. 10.”
1914Supp d359 C List of Papers: “Aug. 19 To the Ambassadors in Great Britain, France, Russia, Germany, and the Minister in Belgium.”
1914Supp d588 C The List of Papers gives “Oct. 26.”
1914Supp d678 C It is No. 1326 and answers a telegram of December 22; No. 1351 is of December 28 (List of Papers).
1914Supp d723 C List of Papers: “Nov. 5 From the Ambassador in Russia (telegram).”
1914Supp d1121 C The List of Papers gives “Dec. 21.”
1915Supp d398 C The List of Papers gives “Mar. 16.”
1915Supp d1330 C The List of Papers gives “Sept. 28.”
1915Supp d1372 C The List of Papers gives “May 4.”
1916 d563 C List of Papers: “Feb. 17 The President’s message to the Senate.”
1916Supp d39 C d42 cites “Your 3062, June 6, 2 p. m.”
1916Supp d43 C It answers telegram 3972 of June 8.
1916Supp d46 C Its file number, 763.72/2766, lies between those of papers of June 15 (/2757, d45) and June 23 (/2774, d1311).
1916Supp d137 C A telegram, received December 19.
1916Supp d501 C d507 cites “Your 3426, June 15.”
1916Supp d506 C It encloses a judgment printed on June 10, 1916.
1916Supp d1052 C d1057 cites “your 4044, November 14, 4 p. m.”
1916Supp d1276 C It is No. 3486; No. 3426 is of June 15 (d501) and No. 3543 of July 20 (d629).
1917 d920 N Old and new style are both printed; the new-style day is encoded.
1917Supp01v01 d151 N Old and new style are both printed; the new-style day is encoded.
1917Supp02v01 d67 N Old and new style are both printed; the new-style day is encoded.
1917Supp02v01 d142 N Old and new style are both printed; the new-style day is encoded.
1918 d454 C >1918-05-16 Its own note: “proclaimed, May 16, 1918.”
1918Russiav01 d14 N Old and new style are both printed; the new-style day is encoded.
1918Russiav01 d24 N Old and new style are both printed; the new-style day is encoded.
1918Russiav03 d275 N Old and new style are both printed; the new-style day is encoded.
1919Parisv04 d16 C The List of Papers gives “March 10, 3.”
1919Parisv08 d1 C >1919-08-29 The scanned page has no dateline (p. 1). Its heading reads “Friday, August 29, 1919, at 11 a.m.,” and d2 is of August 30. The dateline’s August 19 is the file’s own, and is wrong too.
1919Parisv10 d20 M The scanned page has no dateline (p. 324). Its heading, the text and the List of Papers give June 2, as stored. The dateline’s June 6 is the file’s own.
1919v01 d264 M The scanned page has July 23, 1918 (p. 213), as stored and as in the List of Papers.
1919v02 d609 C The List of Papers gives “Mar. 8.”
1920v02 d196 C The List of Papers gives “June 27.”
1921v02 d334 C The List of Papers gives “October 28.”
1921v02 d899 C The List of Papers gives “Mar. 21.”
1923v01 d329 C The List of Papers gives “July 12, 19.”
1924v01 d614 C The List of Papers gives “December 27, 19.”
1925v02 d594 C The List of Papers gives “July 16.”
1927v03 d89 C >1927-09-09 It was received on September 9, 1927, and the file’s own limits for it are that afternoon and evening.
1928v01 d307 C The List of Papers gives “September 25, 19.”
1928v01 d414 C The List of Papers gives “July 24.”
1929v03 d555 C The List of Papers gives “Sept. 2.”
1929v03 d853 C The List of Papers gives “Mar. 21.”
1929v03 d934 N January 21: read whole.
1929v03 d935 N January 21: read whole.
1931-41v02 d161 C >1941-01-10 The heading: “January 10, 1941.”
1931v02 d638 C >1931-09-23 The heading: “September 23, 1931.”
1931v02 d1091 C >1931-02-16 The heading: “February 16, 1931.”
1932v05 d509 C The List of Papers gives “July 5.”
1933v01 d571 C >1933-07-22/1933-07-26 The List of Papers gives “July 22, 24, and 26, 1933.”
1936v02 d726 C The List of Papers gives “Sept. 14.” d735 cites “Your 106, September 14, noon.”
1943 d46 C The List of Papers gives “May 19.”
1943 d57 C List of Papers: “May 21 Meeting of the Combined Chiefs of Staff, 10:30 a.m.”
1943 d373 C The List of Papers gives “Aug. 14.”
1943 d521 C The List of Papers gives “Aug. 19.”
1943CairoTehran d20 C The List of Papers gives “July 21.”
1943v03 d344 C The text cites a telegram “dated August 28, 1943.”
1944v01 d880 C The heading: “30 September, 1944.”
1945Berlinv02 d710a-48 C File number 740.00119 Potsdam/7–2145. The List of Papers gives “July 21.”
1945Berlinv02 d710a-49 C The List of Papers gives “July 21.”
1945Berlinv02 d710a-50 C File number 740.00119 (Potsdam)/7–2145. The List of Papers gives “July 21.”
1945Malta d124 C >1944-10-28 The print has “September [October] 28, 1944,” in two date elements, and both are stored as September 28.
1945Malta d323 C The List of Papers gives “Feb. 4.”
1945Malta d408 C >1945-02-09 Its own note: Mr. Stettinius used it “on February 9, 1945.” February stands before the date element, and 9 was read as the month.
1945v01 d2 N The first day of a range.
1945v01 d131 N The first day of a range.
1945v01 d154 N The first day of a range.
1945v02 d30 C File number 811.2423/11–2945.
1945v03 d212 C d90 prints another part of the same conversation, of May 4.
1945v03 d855 C File number 800.414/4–645.
1945v03 d894 C File number 740.00119 EAC/3–2445.
1945v05 d936 C File number 860h.01/1–1745.
1945v07 d33 C File number 500.CC/3–245.
1945v09 d1026 S >1945-06-05 The scanned page has “June 55, 1945” too (p. 1269). Its file number, 819.5034/6–545, gives June 5; the file has June 2.
1947v04 d313 C File number 871.00/1–447.
1947v04 d392 C File number 711.61/6–1047. d426 cites “mytels 2094, June 10.”
1948v01p1 d124 C File number 501.AA/3–2548. d127 cites “ReDeptel 826, March 25, 2 p. m.”
1949v06 d178 C File number 501.BB Balkan/6–849. d181 cites “Embtel 1121, June 8.”
1949v06 d188 C File number 868.00/7–849.
1949v06 d689 C File number 501.BB Palestine/5–2449.
1949v06 d805 C File number 501.BB Palestine/7–149.
1949v06 d903 C Its own note: “Mr. McGhee handed this note to Dr. Chiati on August 12.”
1949v06 d1055 C File number 867N.01/12–549.
1949v07p2 d214 C File number 895.00/4–949.
1949v07p2 d253 C File number 740.00119 Control (Korea)/5–2049.
1949v08 d1375 M The scanned page has August 19, 1949 (p. 1102), as stored.
1949v08 d1433 C File number 393.1115/8–1849. d1435 cites “Reurtel 271 Aug 18.”
1949v08 d1436 C File number 125.455/8–2649.
1949v08 d1441 C d1443 cites “Reurtel 481, Sept. 7.”
1949v08 d1442 C File number 893.6363/9–849.
1949v08 d1567 C d1582 cites “ReDeptel 1419, July 15.”
1949v08 d1623 C File number 125.857/8–1149.
1949v08 d1671 C File number 125.991H/8–1049. d1675 cites “urtel 123, Aug. 10.”
1949v08 d1689 C File number 702.4193/10–1949.
1950v01 d89 C d87, a note: Mr. Lay’s memorandum “of its first meeting, May 2.”
1950v02 d346 C File number 713.00/4–1750.
1950v03 d61 C File number 740.5/5–550.
1950v03 d112 C File number 740.5/8–250.
1950v03 d648 C File number 751.001/12–2750.
1950v03 d656 C File number 765.5 MAP/1–450. d657 cites “Urtel 36 Jan 4.”
1950v07 d569 C File number 795A.5/9–2950. d589 cites “Moscow’s 792, September 29.”
1950v07 d800 C File number 795.00/11–1050.
1950v07 d801 C File number 793.54/11–1050.
1950v07 d804 C File number 795A.00/11–1050.
1950v07 d806 C File number 795.00/11–1150. d810 cites “Re Embtel 365, November 11.”
1950v07 d807 C File number 795.00/11–1150.
1950v07 d808 C File number 895B.00R/11–1150.
1950v07 d809 C File number 830/11–1150. d828 cites “USUN Telegrams Nos. 808 and 809, November 11.”
1950v07 d810 C File number 795.00/11–1250.
1950v07 d811 C Its first note points to the delegation’s meeting of November 9; part of the run d800–d822.
1950v07 d812 C File number 895B.00R/11–1350.
1950v07 d815 C File number 693.95/11–1350.
1950v07 d816 C File number 795.00/11–1350. d827 cites “TS Deptel No. 498, November 13.”
1950v07 d817 C File number 795.00/11–1350. d823 cites “telegram 2487, November 13, 7 p. m.”
1950v07 d818 C File number 357.AD/11–1350.
1950v07 d819 C File number 795.00/11–1450.
1950v07 d820 C File number 793.00/11–1450.
1950v07 d821 C File number 795.00/11–1550; part of the run d800–d822.
1950v07 d822 C Its own note: prepared under an action of the meeting “on November 9”; part of the run d800–d822.
1951v01 d275 C File number 832.2546/12–1151.
1951v01 d380 C File number 740.5/6–451.
1951v02 d99 C File number 771.00/10–2451.
1951v02 d607 C File number 363/12–1650.
1951v03p1 d628 C File number 396.1–PA/6–1951; it follows papers of June 8 and 11.
1951v03p1 d645 C >1951-09-11 September stands before the date element, and 11 was read as the month.
1951v03p2 d133 C File number 740.5/11–1551. d135 cites “telegram 392, November 15, p. 1579.”
1951v05 d412 C File number 683.84A/7–1451. d428 cites “Re Embtel 36, July 14.”
1951v05 d490 C File number 357.AC/9–2051.
1951v06p1 d570 C Its own note: “identical to copies of the May 3 draft.”
1951v06p2 d269 C It stands between papers of November 16 (d268) and November 27 (d270).
1951v06p2 d383 C File number 846E.2395/7–251. d384 cites “Deptel 1 July 2.”
1951v06p2 d402 C File number 493.46E9/9–1551.
1952-54v05p1 d276 C File number 740.5/11–254.
1952-54v06p1 d382 C The heading: “March 6, 1953, at Noon.”
1952-54v08 d643 C The heading: “June 18, 1952”; the file is “June 1952.”
1952-54v09p1 d109 C It stands between papers of November 20 (d108) and December 4 (d111).
1955-57v02 d307 N Old and new style are both printed; the new-style day is encoded.
1955-57v13 d381 N Old and new style are both printed; the new-style day is encoded.
1955-57v14 d121 N Old and new style are both printed; the new-style day is encoded.
1955-57v16 d401 N Old and new style are both printed; the new-style day is encoded.
1955-57v16 d488 N Old and new style are both printed; the new-style day is encoded.
1955-57v16 d658 N Old and new style are both printed; the new-style day is encoded.
1955-57v17 d270 N Old and new style are both printed; the new-style day is encoded.
1955-57v17 d311 N Old and new style are both printed; the new-style day is encoded.
1955-57v20 d256 N Old and new style are both printed; the new-style day is encoded.
1955-57v20 d267 N Old and new style are both printed; the new-style day is encoded.
1958-60v03mSupp d22 C Its source note: “Drafted on March 4.”
1958-60v03mSupp d30 C A paper for the 359th NSC meeting, held “Thursday, March 20, 1958” (d31).
1958-60v03mSupp d32 C Its source note: “Drafted on March 21.”
1958-60v03mSupp d85 C The text: “Thursday, August 7, 1958.”
1958-60v03mSupp d91 C frus1958-60v03 d34, a note: “In the form of a letter to the President dated August 29.”
1958-60v03mSupp d169 C It speaks of the meeting with the President “tomorrow,” which was on July 2 (d171).
1958-60v03mSupp d334 C File number 700.5611/6–658.
1958-60v03mSupp d387 C frus1958-60v03 d185, a note: “The first meeting was on October 16.”
1958-60v03mSupp d388 C File number 320.11/10–2758.
1958-60v03mSupp d466 C The scanned page has May 5, 1959 (p. 1659).
1958-60v03mSupp d566 C It stands between papers of June 6 (d565) and June 10 (d567).
1958-60v03mSupp d604 C It speaks of “a new administration,” and comes from the Presidential Transition Series: after the election of November 8.
1961-63v02 d27 M The scanned page has January 18, 1962 (p. 50), as stored. The file’s words are “January 1862, 1962.”
1961-63v07-09mSupp d57 C File number 700.5611/10–761.
1961-63v07-09mSupp d172 C The heading: “February 27.” December 20 is the date of the report it adds to.
1961-63v10-12mSupp d689 C The heading: “June 25.” June 24 is the date of its attachment.
1961-63v12 d237 C It reports a conversation of “3/11/63.”
1964-68v07 d51 C Its source note: “October 6, 1968, 10:49 p.m.”
1964-68v17 d138 C It is telegram 5366 from Warsaw; telegram 5293 is of November 30 (frus1964-68v30).
1964-68v19 d41 C It answers telegrams of May 22 (d35, d38).
1964-68v19 d192 C >1967-06-07 June stands before the date element, and 7 was read as the month; the text cites a telegram “070626Z Jun 67.”
1964-68v23 d451 C It stands between papers of November 23 (d450) and November 25 (d452).
1964-68v23 d468 C It stands between papers of March 28 (d467) and May 17 (d469).
1964-68v23 d501 C The scanned page has June 21, 1967, 4:45 p.m. (p. 730).
1964-68v28 d227 C It stands between papers of March 23 (d226) and April 4 (d228).
1964-68v31 d435 M The scanned page has April 13, 1967 (p. 925), as stored.
1964-68v32 d32 C It stands between papers of April 28 (d31) and April 28 (d33).
1964-68v32 d222 C It sends on a memorandum of December 13.
1964-68v32 d286 C d285: “the Spanish Ambassador (Document 286) and the Canadian Ambassador on September 9.”
1964-68v34 d283 C The scanned page has February 21, 1967 (p. 500).
1969-76v05 d183 C It reports a visit “Aug 2.”
1969-76v05 d184 C It is telegram 2940; telegram 2722 is of August 3 (d183).
1969-76v05 d198 C It reports a call “15 Nov.”
1969-76v05 d228 C It is telegram 201677; telegrams 201473 and 201847 are both of November 4 (frus1969-76v02, frus1969-76v20).
1969-76v11 d104 C Its source note: “Drafted by Saunders on July 24.”
1969-76v11 d225 C It stands between papers of December 4 (d224) and December 5 (d226).
1969-76v11 d248 C It stands between papers of December 8 (d247) and December 8 (d249).
1969-76v15 d189 C It stands between papers of June 29 (d188) and June 30 (d190).
1969-76v15 d195 C Its source note: “Moscow Summit, June 27–July 3, 1974.”
1969-76v15 d200 C Its source note: “July 10, 1974.”
1969-76v17 d159 C It speaks of a meeting of October 11 and a talk of October 14 as past (its own notes).
1969-76v18 d28 C It stands between papers of April 16 (d27) and April 24 (d29).
1969-76v18 d123 M The scanned page has October 21, 1975 (p. 778), as stored.
1969-76v22 d137 N Old and new style are both printed; the new-style day is encoded.
1969-76v24 d290 N Old and new style are both printed; the new-style day is encoded.
1969-76v26 d5 C It stands between papers of January 13 (d4) and January 15 (d6).
1969-76v28 d127 C Its subject line: “13 September 1975.”
1969-76v28 d229 C It stands between papers of December 6 (d228) and December 9 (d230).
1969-76v29 d440 C It reports a kidnapping of March 4, “as of 5:00 p.m. Saturday”: March 6. The file has the day and the month exchanged.
1969-76v31 d3 C It stands between papers of February 1 (d2) and February 8 (d5).
1969-76v31 d22 C Its source note: “sent from London on March 4.”
1969-76v39 d206 N Old and new style are both printed; the new-style day is encoded.
1969-76v42 d8 C Its source note: “HAK II 1971.” The year is one too low.
1969-76v42 d9 C Its source note: “HAK II 1971.” The year is one too low.
1969-76v42 d10 C Its own note counts it with the meetings of May 31 and June 26 (d8, d9), of 1971. The year is one too low.
1969-76v42 d46 C Its source note: “January 8–13, 1973.” The year is one too low.
1969-76ve01 d79 C It stands between papers of October 9 (d78) and October 31 (d80).
1969-76ve05p1 d73 C The text: “FMG late June 7 issued statement.”
1969-76ve05p1 d209 C The scanned original is stamped “JUN 22 4 11 PM ’71.”
1969-76ve05p2 d116 C Its source note: “Attempted Coup d’état, 10 July 1971.”
1969-76ve09p2 d34 C It stands between papers of April 5 (d33) and July 30 (d35).
1969-76ve09p2 d79 C It stands between papers of January 25 (d78) and March 13 (d80).
1969-76ve10 d45 C Its source note: “SRG Minutes (Originals), 1971.”
1969-76ve10 d48 C Its source note: “SRG Minutes (Originals), 1971.”
1969-76ve10 d50 C It is conversation 581–4; conversation 581–2 is of September 30, 1971 (frus1969-76v05, frus1969-76v13).
1969-76ve10 d138 C d140: the Ambassador’s “June 7 meeting with President Emélio Médici (See Document 138).”
1969-76ve10 d315 C The scanned original reads “R 151310Z JUL 72.”
1969-76ve10 d330 C It is telegram 729; telegram 746 is of March 7 (its own note).
1969-76ve10 d608 N Marked: the President’s diary gives August 19.
1969-76ve11p2 d5 C The scanned page has June 21, 1973 (p. 10).
1969-76ve12 d66 C The heading, and the telegram’s own line: “081150Z MAY 75.”
1969-76ve12 d135 C The heading, and the telegram’s own line: “201913Z SEP 75.”
1969-76ve12 d156 C The heading: “May 17, 1976.”
1969-76ve13 d57 C The heading: the note is of October 30, and a second paper of October 31.
1969-76ve14p1 d90 C The heading and the text: “July 8, 1976.”
1977-80v03 d5 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d7 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d18 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d19 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d26 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d27 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d28 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d38 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d40 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d41 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d42 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d49 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d50 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d65 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d72 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d73 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d81 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d95 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d101 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d102 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d103 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d104 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d114 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d125 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d134 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d135 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d141 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d142 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d154 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d159 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d168 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d177 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d184 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d191 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d194 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d196 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d197 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d198 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d199 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d204 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d207 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d216 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d217 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d218 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d223 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d225 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d228 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d231 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d232 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d234 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d247 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d259 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d260 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d261 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d281 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d282 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d284 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d292 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d293 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d301 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d316 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d320 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d321 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d326 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d329 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d335 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d339 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d348 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d349 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v03 d355 C In this volume every document dated the 4th through the 9th of a month is stored as the 1st: 70 of 70.
1977-80v04 d68 C Weekly report 68; reports 66 and 69 are of Friday, July 7, and Friday, August 4 (frus1977-80v01), and July 28 was a Friday.
1977-80v04 d220 C It speaks of the committee’s meeting “yesterday,” which was on December 16 (its own note).
1977-80v11p1 d81 C It stands between papers of December 3 (d80) and December 4 (d82).
1977-80v11p1 d175 C The scanned page has February 3, 1980, 1842Z (p. 459).
1977-80v11p1 d275 C d271, a note: “The meeting took place on May 2. See Document 275.”
1977-80v20 d284 C d276, a note: “the final paper, dated March 3.” March 6 is the date of the memorandum that sent it on.
1977-80v20 d290 C The scanned page has May 8, 1980, 0855Z (p. 948).
1977-80v22 d264 C It speaks of a proposal by Mr. Callaghan as Prime Minister, which he was only “until May 1979” (frus1977-80v27, List of Persons).
1977-80v26 d375 N Two dates are printed; the second is encoded.
1977-80v30 d28 C It stands between papers of March 24 (d26) and March 25 (d29).
1977-80v30 d97 C The scanned page has October 13, 1977 (p. 280).
1981-88v01 d242 C Its source note: “S/P Chrons 5/1–31/85.”
1981-88v06 d61 C d62: “the July 28 NSPG meeting,” with a link to this paper.
1981-88v10 d123 C The scanned page has December 29, 1983 (p. 342).
1981-88v10 d362 C It stands between papers of July 27 (d361) and August 25 (d363).
1981-88v13 d237 C It stands between papers of May 6 (d236) and May 6 (d238).
1981-88v24 d74 C >1986-09 Its source note: “Information available as of September 11 was used.”
1981-88v24 d344 C >1986-08 Its source note: “based on information received as of August 22.”
"""

# enclosures, receipts, closings and other dates: volume, document, line, mark, [>the right value], why
OTHER_DATES = r"""
1861 d292 29966 C The covering despatch, of July 30, 1861, says the minister presented this draft “yesterday.”
1863p1 d209 35977 C The scanned page has the same words (p. 310).
1863p2 d257 27928 C >1862-08-18 The consul writes that he addressed the Taoutai “yesterday”; that letter, inclosure E, is dated August 17, 1862.
1863p2 d393 41213 C >1863-05-08 The month is a lunar one: 21st day of the 3d month, third year of Bunkyū.
1863p2 d393 41239 C >1863-05-06 The month is a lunar one: 19th day of the 3d month, third year of Bunkyū. The same document stores “the 19th day of the 3d moon” as May 1.
1863p2 d393 41295 C >1863-05-06 The month is a lunar one: 19th day of the 3d month, third year of Bunkyū. The same document stores “the 19th day of the 3d moon” as May 1.
1863p2 d398 41987 C >1863-06-06 The month is a lunar one. The order itself equates “the 10th day of the 5th month” with June 25.
1864p1 d379 75113 S >1863-07-03 It goes with a memorial of July 3, 1863, so the printed 1862 is probably wrong too. The scanned page has 1862 (p. 816), and the file has 1816.
1864p1 d390 77888 C The same document cites “those of Lord Lyons of the 12th November, 1861.”
1864p1 d390 78139 C It is printed October 10, 1863, and it goes with other papers of 1863; the file has the year 1816.
1864p2 d182 41276 C September 18, 1863, was a Friday, as printed; September 16 was a Wednesday.
1864p2 d344 58232 C The despatch that carried it was sent on April 18.
1864p2 d582 74780 C The clerk’s certificate that follows is given “on the 20th day of October.”
1865p1 d70 19662 C The letter with it speaks of a deposition made “on the 13th of December.”
1865p1 d326 54708 C It stands between letters of February 13 and February 14, 1865, and these inclosures run by date.
1865p1 d326 55316 C >1865-02-17 It stands between two letters of February 18, 1865, and these inclosures run by date. The print’s year, 1855, is a slip for 1865.
1865p1 d326 55391 C It stands between letters of February 20 and February 21, 1865, and these inclosures run by date.
1865p1 d326 55411 C >1865-02-20 It stands between letters of February 20 and February 21, 1865, and these inclosures run by date.
1865p3 d371 46956 C It answers a speech of “the 9th instant,” and the reply to it (d373) cites “the 12th of this month.”
1865p3 d373 47172 C It answers a letter written “on the 12th of this month.”
1865p3 d385 48105 C The scanned page has June 4, 1865 (p. 406).
1865p3 d385 48164 C It answers a note “of this date,” and that note is dated May 31.
1865p3 d392 48432 C The reply cites “the 26th ultimo.”
1865p3 d392 48506 C The scanned page has August 1, 1865 (p. 410).
1865p3 d396 48914 C It answers “your esteemed note dated 21st instant.”
1865p3 d538 63478 C It is a letter in the New York Herald of October 27, 1865: Mr. Romero sends “an extract from the New York Herald, of said date.”
1865p3 d540 63575 C It is the letter that d538 prints from the New York Herald of October 27, 1865.
1865p3 d544 63850 C President Juárez signed it at Chihuahua, and he left that city on December 9 (frus1866p3 d29).
1865p3 d544 63871 C The covering note describes it as “dated El Paso, December 22, 1865.”
1865p3 d547 64199 C The scanned page has January 24, 1864 (p. 577).
1865p3 d556 65340 C The note’s own list of its inclosures: “Mexico, December 27, 1864.—Letter of Maximilian.”
1865p3 d558 66381 C The document that carries it is dated April 7, 1865.
1865p3 d562 66877 C The scanned page has May 19, 1864 (p. 606).
1865p3 d563 67270 C It is taken from “Le Moniteur Universel, No. 160, June 9, 1865.”
1865p3 d599 77088 C It speaks of “General McDowell’s order of the 11th of October last.”
1865p4 d478 36271 C It answers a “note of this day,” printed before it with April 27, and calls a meeting for “Monday next, May 1.”
1866p1 d91 20997 C The document it certifies is of “the 14th day of July,” 1864, and of “the Commonwealth the 89th.”
1866p1 d310 43435 C The despatch sends extracts from “the Temps of the 18th, 22d, and 23d of August.”
1866p1 d375 55474 C The 6th day of the 8th moon was September 25, 1865, as printed.
1866p2 d139 22959 C Watson escaped “on the 8th instant”; the next report is dated November 9, 1866.
1866p2 d195 28826 C >1866-07-23 The month is a lunar one. The Mikado’s order that led to this notice was of July 18, 1866.
1866p2 d195 28850 C >1866-07-31 The month is a lunar one. The American answer, printed after it, is of August 4, 1866.
1866p2 d195 28878 C >1866-08-03 The month is a lunar one. The American answer, printed after it, is of August 4, 1866.
1866p2 d195 28961 C The 2d day of the 7th month was August 11, 1866. The file has the date of the notice before it.
1866p2 d233 32328 C It was written in Crete and sent on from Constantinople with a despatch of November 22, 1866, which is the date the file has.
1866p2 d470 61514 C The file has the year 1886.
1866p3 d117 34939 C >1866-09-17 Mr. Romero’s note says all these letters are “dated in Brussels the 17th of September.” The French 7bre, September, was read as the seventh month.
1867p1 d77 18047 C The document that carries it is dated May 13, 1867.
1867p1 d234 29732 C The file has the date of the newspaper it comes from, December 30, 1866.
1867p2 d19 13820 C The despatch says the convention was concluded “on the 12th day of January last.”
1867p2 d37 15751 C The 12th day of the 4th month was May 15, 1867, as printed.
1868p1 d278 56697 C It recalls the reply of March 10, 1868, which is printed before it. The file has the date of that reply.
1868p1 d297 63466 C >1867-12-26/1868-01-24 The month is a lunar one: the 12th month of the third year of Keiō.
1868p1 d299 63910 C The 18th day of the 12th month was January 12, 1868, as printed. The file takes 18, the lunar day.
1868p2 d163 30600 C The letter that follows it begins “Under date the 13th May.”
1868p2 d303 53096 C The other papers in this document, all from the same week’s Diario Oficial, are of March 4 to 20, 1868.
1870 d47 9857 C >1870-07 It prints “July —, 1870,” and the file’s own limits for it are July 17 and July 21; its value is April.
1870 d131 19088 C >1870-10-01 The month is a lunar one. Mr. De Long says he received it “on the 4th instant,” which was October.
1870 d215 29448 C The 4th day of the 11th moon was December 17, 1868, as printed.
1870 d226 33558 M The scanned page has August 12, 1870 (p. 375), as stored. The file’s words have 1670.
1870 d228 34062 S >1870-07-25 The 27th day of the 6th moon was July 25, 1870. The scanned page has July 29 too (p. 381), and the file has July 9: both are wrong.
1870 d228 34198 C The 14th day of the 7th moon was August 10, 1870, as printed.
1870 d282 40118 C The 30th day of the 11th month was January 1, 1870, as printed. The file takes 30, the lunar day.
1870 d282 40169 C The 6th day of the 12th month was January 7, 1870, as printed. The file takes 6, the lunar day.
1870 d282 40518 C The 15th day of the 12th month was January 16, 1870, as printed. The file takes 15, the lunar day.
1871 d223 49600 C The heading: “(Received March 1.)”
1871 d288 61622 C >1871-08-29 The month is a lunar one. The despatch that carries it is of September 4, 1871.
1871 d288 61679 C >1871-08-31 The month is a lunar one. The despatch that carries it is of September 4, 1871.
1871 d321 67061 N 1871 had no February 29.
1872p2v2 d2 9476 C It stands between papers of December 31, 1863, and February 19, 1864, and these run by date.
1872p2v5 d123 19332 C The file has the year 1946.
1873p1v1 d246 53849 C >1872-09-02 The month is a lunar one. It answers “your letter of August 31, 1872.”
1873p1v1 d246 54073 C >1872-09-21 The month is a lunar one. It answers “your excellency’s letter of September 3, 1872.”
1873p1v1 d246 54137 C >1872-09-27 The month is a lunar one. It answers “your excellency’s letter of September 3, 1872.”
1873p1v1 d247 56118 C >1872-11-05 The month is a lunar one. It answers “your excellency’s note of October 20, 1872.”
1873p1v1 d248 56299 C >1872-10-22 The month is a lunar one: the 20th day of the 9th month, fifth year of Meiji.
1873p1v1 d248 57103 C >1872-11-21 The month is a lunar one. It answers “your excellency’s note of November 20, 1872.”
1873p1v1 d251 57261 C >1872-12-19 The month is a lunar one. Mr. De Long says on December 21 that he received it “on yesterday.” It announces that the 3d day of the next month will be January 1, 1873.
1873p1v1 d252 57391 C >1872-12-20 The month is a lunar one. Mr. De Long received it “on the 20th instant,” which was December.
1873p1v1 d262 60041 C >1867-12-17 The month is a lunar one: the 22d day of the 11th month, third year of Keiō.
1873p1v1 d263 60677 C >1871-09-13 The month is a lunar one. The treaty between Japan and China was signed on September 13, 1871.
1873p1v1 d263 60683 C >1871-09-13 The month is a lunar one. The treaty between Japan and China was signed on September 13, 1871.
1874 d161 40855 N 20/6 is June 20; the hour agrees
1874 d715 91883 C The document that carries it is dated December 10, 1873.
1875v01 d147 33929 C The text: “On the 27th of January the signatories.”
1875v01 d155 36354 C The 29th day of the 12th moon was February 5, 1875, as printed.
1875v01 d223 48663 C >1875-02-26T21:30 The scanned page has 9.30 p.m. (p. 463), and the file has 9:30 a.m.
1875v02 d128 20822 C The reply cites “a letter of the 8th instant.”
1875v02 d222 36195 C >1875-01-09T15:50 The scanned page has 3.50 p.m. (p. 1093), and the file has 3:30 p.m.
1875v02 d390 59358 C The decree is of “year twelve of the law,” and one of March 16, 1875 (d384), is still of “year 11 of the law.”
1876 d90 23935 C The scanned page has 15th July, 1873 (p. 172).
1876 d124 27870 C >1876-03-28 It comes from the “Daily News, March 29,” and March 28, 1876, was a Tuesday, as printed.
1876 d224 41875 C The document that carries it is dated May 4, 1876.
1877 d322 54291 C The declaration speaks of “the protocol this day signed,” and the protocol is of March 31, 1877.
1878 d83 18782 C The scanned page has November 17, 1877 (p. 98).
1878 d155 28957 S The volume is for 1878. The scanned page has 1778 too (p. 220).
1878 d343 53344 C The scanned page has January 15, 1878 (p. 543).
1879 d141 32733 C The next despatch says the arrangement was approved “under date of March 23 last.”
1879 d172 38004 C The scanned page has the same words (p. 319).
1879 d380 78529 C The document that carries it is dated April 14, 1879.
1879 d390 80061 C A second table, certified by the same clerk, is dated July 26, 1879, and so is the letter that sent both.
1880 d210 40805 C It approves a convention signed on “this third day of September.”
1880 d430 69345 C >1879-12-15 The despatch that carries it, of January 21, 1880, says “on the 15th ultimo.” The 12th year of Meiji was 1879.
1880 d545 83205 C The heading: “Decree of April 23, 1880.”
1880 d612 91326 C The meeting it reports was held on March 25, 1880: the despatch of March 26 says “yesterday afternoon.”
1880 d640 93498 C It was published in the “Phare d’ Alexandrie” of April 6, 1880.
1881 d74 24965 C The scanned page has the same words (p. 101).
1882 d90 20230 C The text speaks of “A decree dated the 6th instant.”
1883 d464 66818 C The document that carries it is dated January 8, 1883.
1886 d105 34408 N The date is right.
1886 d290 65137 C The document that carries it is dated June 23, 1886.
1886 d311 70677 C The document that carries it is dated May 25, 1886.
1886 d314 75962 M The scanned page has April 21, 1886 (p. 665), as stored. The file also has “Herrnosillo” there for “Hermosillo.”
1886 d314 76165 C It stands between orders of March 24 and March 27, 1886, in one record of proceedings.
1886 d382 84390 C The document that carries it is dated February 4, 1886.
1887 d160 29972 C >1887-02-07 The month is a lunar one. The Shanghai Courier printed it on March 11, 1887; the file has March 19 to 21. China kept the lunar calendar until 1912.
1887 d252 38034 C It is a letter from New York introducing Baron Seillière, who sailed for France on May 7, 1887.
1887 d468 72614 C It sends on a statement dated April 25, 1887.
1887 d612 91968 C The list in the same document has “Royal decree of June 4, 1868.”
1887 d615 92460 C The document that carries it is dated March 18, 1887.
1888p1 d87 26580 C The text speaks of a convention “signed on March 12 last past.”
1888p1 d117 30168 C The covering despatch says it was “issued on the 6th instant.”
1888p1 d531 74248 C The scanned page has June 5, 1888 (p. 740).
1888p2 d368 55420 N The date is right.
1889 d188 51325 C The print adds “eighty-fifth year of the independence,” which is 1888.
1890 d88 19553 C The despatch speaks of “an interview with Señor Anguiano held on the 20th ultimo,” which was August.
1890 d105 20779 C The telegram reports events “on 31st” and that the consul would “leave for Washington on 5th.” The assault was on July 30, 1890.
1890 d105 20889 C It was sworn to on “this 5th day of August, 1890.”
1890 d293 49626 N The file has the new style.
1890 d293 49801 N The file has the new style.
1890 d295 50705 N both styles printed, the new one stored
1890 d347 56722 C >1889-07 It is the 7th month of the 22d year of Meiji, July 1889. The file takes the year’s number, 22, as the day.
1890 d464 68337 N November 30, 1305, in the Turkish calendar was December 12, 1889.
1891 d285 35596 C The despatch that carries it is of January 19, 1892.
1891 d285 35615 C The despatch that carries it is of January 19, 1892.
1891 d425 47971 C The heading of the despatch that carries it: “(Received January 13, 1891.)”
1891 d442 49889 C The despatch that carries it is of September 8, 1890, and cites the “brother’s letter (George Haberacker) of August 19, 1890.”
1891 d442 50027 C The despatch that carries it is of September 8, 1890.
1891 d536 57706 C The signature beside it prints the same date and is stored as December 18, 1891.
1891 d605 61365 C The document that carries it is dated November 18, 1890.
1891 d612 61668 C The document that carries it is dated December 20, 1890.
1891 d647 63774 C The document that carries it is dated April 28, 1891.
1891 d647 63815 C The document that carries it is dated April 28, 1891.
1891 d647 64062 C The document that carries it is dated April 28, 1891.
1891 d649 64286 C The document that carries it is dated April 17, 1891.
1891 d681 68334 M The scanned page has August 13, 1891 (p. 754), as stored. The file’s words have 1801.
1892 d83 18807 C The act that amends it calls it “approved May sixth, eighteen hundred and eighty-two.”
1892 d368 45985 C The scanned page has October 24th, 1890 (p. 470).
1892 d442 54074 C >1892-03-12 d447 prints “May 3, 1308 (15, 1892),” so February 29, 1307, old style, was March 12, 1892.
1892 d447 54321 N The date is right.
1893 d147 23264 N The day is blank in print.
1893 d537 54448 C It says the French minister called “yesterday evening” with two notes, and both notes are dated July 10.
1893 d697 68363 C The scanned page has the same words (p. 739).
1893 d697 68433 C The covering despatch: “On August 16 I gave.”
1894 d197 22685 C The document that carries it is dated January 22, 1894.
1894 d487 42484 C The file has 22, the day of the month of Rajab; the print gives January 30, 1894.
1894 d811 64332 C The document that carries it is dated September 5, 1894.
1894Nicaragua d83 11808 C The file has the year 1804.
1894app1 d138 15865 C >1893-12 The print gives December 1893 with the day left blank. The file has January 2, 1893.
1894app1 d312 28449 C Mr. Madriz’s answer of July 28 acknowledges it as “of yesterday.”
1894app2 d481 127566 C The document that carries it is dated January 6, 1894.
1896 d258 42515 C The text: “on the 16th instant.”
1897 d152 16404 C The document that carries it is dated May 4, 1897.
1898 d757 94801 C The document that carries it is dated April 29, 1898.
1898 d808 97945 C >1898-10-23T01:30 It prints “Sunday, 1.30 a.m.,” and October 22, 1898, the day stored, was a Saturday. Both of its dates are stored as 1:30 p.m.
1902 d190 35820 C The document that carries it is dated July 18, 1902.
1902 d574 61866 C >1902-08-14 The 11th day of the 7th moon was August 14, 1902. The file takes 11, the lunar day.
1902 d640 68329 C Mr. Powell’s telegram of August 5, 1902 (d624), reports the “new government” that this proclamation announces.
1902app1 d142 35606 C d59 prints the same protest: “Copy of protest given to the commander of the man-of-war Aleut, 12th of August, 1891.”
1902app2 d74 35281 C The affidavit it certifies is dated “this thirtieth day of September” and is stored so.
1904 d100 26302 N a Russian date, stored in the new style
1904 d397 47059 C >1904-02-10 It is the 10th day of the 2d month, and the despatch that carries it is of February 1904.
1905 d703 74289 S The scanned page has “twelfth/fifteenth October” too (p. 690), and the two styles were 13 days apart: 12 and 25.
1906p1 d27 19250 C The document that carries it is dated August 27, 1906.
1906p1 d96 23818 C The document that carries it is dated September 12, 1906.
1912 d1737 139786 N The date is right.
1912 d1749 140812 C >1911-06-11 The despatch that carried it is of July 21, 1911. The file follows a slip in the note, “June 11, 1913, new style.”
1914 d83 37499 C The document that carries it is dated January 2, 1914.
1914 d83 37748 C The document that carries it is dated January 2, 1914.
1914 d612 65366 C The American embassy’s letter that carries it is of November 4, 1913.
1914 d639 68514 C The document that carries it is dated March 26, 1914.
1914-20v01 d547 51696 C It goes with a letter of December 8, 1916, which calls it “a letter dated today.”
1914Supp d209 53464 C The heading says the text was “sent to Paris, August 4, 1914.”
1915Supp d232 62244 C The decree based on this report, printed after it, is of October 23, 1915.
1916 d26 24181 N 10.30 to noon
1917-72PubDipv06 d112 21083 C The scanned page has February 5, 1963, 8:04 p.m. (p. 290).
1919Parisv02 d110 28262 C The heading: “Signed at Belgrade, November 13, 1918.”
1919Parisv05 d36 28634 C The scanned page has 27 April, 1919 (p. 401).
1919Parisv07 d28 36693 C >1919-08-03T15:40 The file has 11:45 p.m., the hour of the telegram after it.
1919Parisv07 d33 44114 N 19 is the year
1919Parisv08 d4 11732 N The first day of a range.
1919Parisv09 d3 11148 M The scanned page has October 14, 1919 (p. 44), as stored. (The letter speaks of a meeting “on October 15th.”)
1919Parisv09 d16 27655 N 11/23/19 is a date, and the hour agrees
1919Parisv10 d26 43143 C frus1919Parisv07 d16 prints the same memorandum, stored there as July 16, 1919.
1922v02 d110 24407 C The Department’s reply (d111) speaks of “a note of June 29.”
1925v01 d311 42483 C It answers a note “of the 20th [sic] instant.”
1927v03 d708 56700 C >1927-06-13 The scanned page has June 13, 1927 (p. 753), the day of its document. The file’s words have June 31, and it stores December 31.
1943 d288 66111 M The scanned page has August 9, 1943 (p. 577), as stored. The file’s words have 1948.
1943CairoTehran d507 76668 C The editors’ note to this document: “dated respectively October 26, November 11, and November 12, 1943.”
1945Malta d124 30243 N the second half of the document's own date, which is listed
1946v09 d125 28345 N The file follows the bracket.
1949v06 d243 43564 N the second half of a date; it agrees
1949v07p1 d43 9675 N the second half of a date; it agrees
1951v02 d562 72097 N the second half of a date; it agrees
1952-54v13p2 d1259 55759 C >1954-10-20T21:57 The scanned page has 9:57 p.m. (p. 2147), and the file has 9:57 a.m. The telegram speaks of “dinner tonight,” so it is the 3 p.m. of its dateline that looks like a slip, for 3 a.m.
1958-60v03mSupp d195 103613 C The document that carries it is dated September 10, 1959.
1958-60v03mSupp d264 118783 S frus1958-60v03 d120 cites the memorandum of July 14, 1960. The scanned page has 1959 too (p. 1103).
1961-63v07-09mSupp d482 155811 C The covering memorandum speaks of “a November 14 letter.”
1964-68v04 d216 45783 N The file follows the print, which has 1996.
1969-76v38p2 d221 52675 C The document that carries it is dated November 24, 1976.
1969-76v38p2 d221 52849 C The document that carries it is dated November 24, 1976.
1969-76ve08 d65 24898 C The document that carries it is dated January 17, 1974.
1977-80v04 d213 59565 C The scanned page has August 19, 1980 (p. 890).
1977-80v18 d14 12951 C It was forwarded with a memorandum of January 23, 1979, and speaks of events of December 1978.
1981-88v10 d60 25252 C It comments on Document 59, a memorandum of June 23, 1988.
1981-88v10 d354 77230 C It is telegram 6657 from Budapest: “Telegram 6554 from Budapest, June 24” (d181) and “telegram 6672 from Budapest, June 28” (d180) stand on either side of it.
"""

# dates printed in two styles and stored in the old one
TWO_STYLES = r"""
1863p2: d180 23213
1864p3: d333 33783; d335 33882; d337 33959; d339 34049
1865p2: d477 43916; d482 44136,44180,44316,44355,44380,44473; d484 44600,44721; d488 44925,44969,45050; d491 45137; d502 45557
1866p1: d360 49731
1867p1: d340 47277
1868p1: d252 50896
1868p2: d123 23792; d132 24599; d133 24674
1872p1: d205 33693; d373 53565; d375 53854; d383 54373; d459 71158; d467 71826; d483 72979; d489 73352
1873p1v2: d29 17363; d312 73229
1874: d524 77527,77569,77608
1875v02: d196 32693; d214 35003; d215 35068
1877: d265 45671; d281 46723; d325 55313
1878: d247 40250; d436 69974; d440 70388; d442 70559,70601; d443 70727; d449 71000; d452 71133; d507 77441; d516 79667
1879: d452 87538; d463 88133
1880: d551 83443; d554 83599,83620; d556 83711; d560 83892; d563 84075; d568 84273; d569 84389; d571 84633
1881: d152 34912; d602 88130; d607 88771; d609 88893; d612 89416,89496,89523; d618 89931,89956; d620 90054; d637 91817
1882: d327 42601,42644; d334 43192; d335 43251
1883: d326 53602,53624; d470 67508,67560
1884: d183 29645
1885: d498 64630
1887: d576 88873; d578 89040; d579 89111; d592 89948,89986,90105; d593 90391; d604 90966
1888p2: d234 41895; d244 42671; d246 42804,42833; d641 85749
1890: d291 47821; d301 51152
1893: d510 52872; d611 61594
1894: d519 46155; d535 46899
1894app1: d198 18738; d204 19053; d244 21999
1895p2: d275 38176; d280 38729,38813; d282 38997; d291 39769,39802; d293 39951,39981; d296 40306,40365,40403,40475,40545,40605; d300 40977,41046; d303 41391,41424,41681; d305 41831,41884; d308 42181,42374; d309 42462,42490; d321 43232
1896: d394 54437; d395 54501,54530; d396 54614; d398 54715,54739,54760,54785,54808,54829; d400 54941; d401 55013,55039; d408 55486; d413 56123; d415 56245; d417 56408,56428; d418 56512
1897: d430 41978; d431 42057; d432 42137; d434 42412; d435 42513
1898: d474 67112; d738 92741; d763 95260; d1094 110928,110952
1899: d104 24283; d588 57527; d589 57669
1900: d505 47090; d506 47202; d787 69381; d789 69507; d990 84959,85005; d997 85460,85539; d999 85740,85811; d1017 86613
1901: d394 43926,43952,44014,44034
1901China: d13 4196
1902: d851 89880; d852 89937; d856 90151; d859 90317; d866 90634; d868 90720
1902app1: d13 7758; d15 7899; d24 8755; d25 8805; d155 38828,38898
1903: d35 18200; d668 72361; d675 72580
1904: d698 68638; d755 72420; d773 73043; d790 73458; d792 73586; d817 74767
1905: d20 21267; d785 80020; d873 83326; d883 83719; d890 83941; d892 84016
1906p2: d410 47366; d607 71916
1907p2: d356 39144,39179; d360 39344,39375; d361 39435; d467 49126; d474 49424; d492 50118
1909: d61 15449; d490 47538,47558,47579
1910: d174 33469; d176 33572; d270 39463; d657 63610; d922 78169
"""

# two of them whose printed year is a slip as well: volume, document, line, the right day, what gives the year
TWO_STYLES_RIGHT = r"""
1885 d498 64630 1885-03-17 It answers a note of December 22, 1884 (January 3, 1885).
1896 d398 54739 1896-04-14 It answers the letter of March 28/April 9, 1896, printed before it.
"""

# dates that the print marks as old style: volume, document, line, the new-style day, why
OLD_STYLE_ALONE = r"""
1863p2 d186 23571 1863-06-03 The print marks it “O. S.”
1868p2 d132 24627 1868-11-06 The print marks it “O. S.”
1872p1 d468 72051 1871-12-03 The print marks it “O. S.”
1876 d315 54291 1876-05-07 The print marks it “O. S.”
1881 d636 91800 1881-03-16 Its own note: “Old style; 16th day of March new style.”
1892 d407 50809 1892-01-09 The print marks it “O. S.”
1898 d466 66855 1898-08-24 The print adds “New style August 24.”
1898 d764 95353 1898-05-12 The print marks it “old style.”
1899 d589 57643 1899-02-10 The print marks it “o. s.”
"""

# read, and not of that kind
NOT_TWO_STYLES = r"""
1902app1: d139 34958
1919Parisv07: d33 44114
1941-43: d335 51774
1946v01: d654 93007
"""

# dates the editors corrected in brackets, stored uncorrected
CORRECTED = r"""
1862: d198 31041
1895p1: d544 56744; d545 56807
1898: d325 55408
1905: d1047 93222
1907p2: d191 24626
1914-20v01: d587 54949
1915: d837 88734
1916: d964 82843
1917Supp01v01: d191 43569
1918Russiav01: d92 24191; d396 46291; d446 52154; d537 58135; d557 59364
1918Russiav02: d238 30974; d473 45242
1918Supp01v01: d576 69460
1918Supp01v02: d190 32082; d338 45342; d517 64183; d559 67177; d855 88170
1919Parisv02: d336 42553; d419 47598
1919Parisv07: d27 35458
1919Parisv09: d33 46203
1919Parisv11: d362 44195
1919Parisv12: d327 49219
1919Russia: d47 21032; d353 36488; d473 44052; d485 44686; d884 63490
1919v01: d207 24986; d636 52974; d744 58259
1919v02: d179 28036; d327 36140; d544 47613
1920v01: d339 34378; d340 34419
1920v02: d478 46977; d644 56683
1920v03: d72 20242; d258 26684; d859 54898
1921v01: d734 64634
1921v02: d778 60685
1922v01: d252 50052; d380 57162
1922v02: d725 63309; d794 66257; d879 71410
1923v01: d271 37779
1924v01: d360 36651; d459 41420
1924v02: d213 28345
1925v01: d552 55210; d600 57452
1925v02: d17 13990; d121 19668; d238 28302; d468 45881
1926v01: d10 18807; d723 69750
1926v02: d207 36683; d666 69898
1927v02: d260 30097; d516 41262; d548 42808; d636 48666
1927v03: d81 18821
1928v01: d92 23975; d96 24448; d442 55684; d766 69663
1928v02: d512 47143
1928v03: d575 53481; d626 56224; d784 68001
1929v01: d600 60044
1929v02: d753 63294; d968 74663
1929v03: d378 36125; d725 53412
1930v02: d397 34207; d664 49331; d737 52489
1930v03: d625 52992; d663 55122
1931-41v01: d494 50306
1931v01: d3 16415; d333 40666; d521 51891; d631 58230
1931v02: d191 28245; d492 46338
1931v03: d19 18684; d167 26321; d267 33085; d461 44888; d490 47407; d496 47794; d497 47858; d508 48490; d546 50647; d614 55824; d654 57719; d780 66293; d840 70004
1932v01: d19 21889
1932v03: d85 19474; d384 36635; d402 37618; d625 50063; d719 55718
1932v04: d546 45408; d593 47941; d607 48760
1932v05: d573 57686; d576 57850; d577 57911
1933-39: d660 76523; d742 82627
1933v02: d417 55003; d442 57028
1933v03: d410 35298; d574 45307; d706 51391
1933v04: d8 14157; d233 31504; d536 43628
1933v05: d649 53095; d663 54406
1934v03: d748 61486
1934v04: d444 32233
1934v05: d531 41317
1935v03: d346 40019
1935v04: d176 25636
1936v01: d387 44973
1936v02: d417 41775; d844 59613; d881 61973
1936v03: d490 33584
1936v05: d437 44512
1937v03: d330 25936; d416 30173; d433 30952; d463 32318; d467 32478; d821 52164
1937v04: d33 8406; d151 14929; d462 29337; d698 39138
1937v05: d90 10975; d163 14983; d200 16938; d702 46451
1938v04: d174 13675; d565 30141
1938v05: d537 37509; d847 58807
1939v01: d18 9367; d331 28926; d1085 72030
1939v02: d761 52655
1939v03: d96 12781; d150 16313; d207 20855; d534 41762
1939v04: d763 48849
1939v05: d686 53398
1940v01: d686 48294
1940v03: d93 15027; d178 20137; d619 51557
1940v04: d35 8856; d77 10801; d163 15238; d169 15509; d456 31933; d1038 62261; d1042 62425
1940v05: d162 17326
1941-43: d245 42956; d309 49252
1941v01: d258 24937; d958 72098
1941v02: d3 8058; d532 44660
1941v03: d396 33445; d413 34352; d632 46237; d765 53652; d842 57834
1941v04: d511 49857
1941v05: d180 18104; d203 19419; d406 30996
1941v06: d574 39303
1942v01: d463 39657
1942v03: d358 32453; d418 37050; d687 56887
1942v04: d646 42550
1943China: d491 42223; d628 49613
1943v01: d242 25836; d625 52709
1943v02: d605 50546
1944v03: d329 37286; d1202 98869
1944v06: d758 68655
1945Berlinv01: d61 32642; d203 44553
1945Berlinv02: d912 93518
1945v03: d244 31386
1945v04: d174 22290
1945v05: d862 79077
1945v06: d535 62908
1945v07: d54 15941; d162 23994; d222 28548; d351 39179; d363 39874; d483 48585; d653 64414; d654 64558; d657 64725; d658 64793; d666 65956; d969 87852; d1051 93411
1945v08: d409 38646; d1269 96058
1946v01: d25 14403; d654 93007
1946v05: d440 49092
1946v07: d469 47022
1946v08: d100 13297
1946v09: d38 17796; d71 20529; d141 29619; d145 29783; d152 30087; d569 67889; d709 84316
1946v10: d263 38283
1946v11: d508 43738
1947v01: d88 18917
1947v03: d165 28552
1947v06: d50 12348; d562 57944; d565 58128; d602 60853; d624 62845; d768 73209
1947v07: d47 13855; d386 39836; d573 53127; d814 71282; d1051 90696
1948v05p2: d231 36548; d765 82808
1948v06: d115 21293; d117 21509; d118 21632; d258 35062; d437 51719; d890 99943
1948v08: d743 56093; d842 60359
1949v03: d500 84919
1949v07p1: d99 14684; d124 17514
1949v07p2: d84 16880
1949v08: d396 32352; d524 40202; d611 45269; d631 46477; d651 47549; d724 51381; d840 57244; d890 59419; d980 64225; d1157 73180; d1158 73219; d1524 91423; d1536 92087; d1571 93988; d1619 96300; d1621 96425
1949v09: d380 32224; d475 39079; d613 50522; d723 58860; d1121 83017
1950v04: d634 87539
1950v05: d234 50671; d235 50923
1951v01: d478 95400; d619 106885
1952-54v03: d142 40356
1952-54v05p1: d102 29901
1952-54v06p2: d500 13194
1952-54v13p1: d742 92155
1952-54v14p1: d127 24564
1952-54v16: d82 24054; d87 24726; d413 58431; d621 77163; d640 78868; d674 83086; d977 111067
1955-57v03: d21 9115
1969-76ve15p2Ed2: d251 55376
"""

# read, and not of that kind
CORRECTED_APART = r"""
1925v01: d5 16733
1945Berlinv02: d925 94471
1946v10: d107 21813
1955-57v01: d260 44693
"""

# times printed in Zulu and stored in another zone
ZULU_ZONE = r"""
1969-76ve05p1: d121 34901,34968; d135 37205; d200 45008; d206 46153; d216 47304; d217 47590; d283 55329; d319 59430
1969-76ve05p2: d16 13285
1969-76ve06: d52 26815
1969-76ve08: d220 62576
1977-80v12: d1 10382; d2 10498; d3 10632; d14 11911; d17 12288; d18 12361; d19 12580; d21 12718; d22 12870; d26 13343; d27 13645; d28 13766; d30 13994; d31 14131; d33 14360; d36 15081; d42 16330; d46 17058; d49 17855; d52 18283; d57 19061; d60 19370; d63 19679; d65 19881; d68 20228; d69 20469; d72 20682; d74 20844; d75 20991; d79 21927; d82 22209; d90 23308; d93 23741; d94 23827; d96 24021; d98 24217; d100 24546; d101 24608; d104 25564; d108 26244; d110 26487; d116 27325; d118 27542; d123 28022; d138 30896; d141 31103; d142 31423; d145 31858; d146 32078; d161 34153; d169 35205; d177 36164; d178 36295; d181 36771; d182 36875; d190 37790; d196 38826; d203 39699; d205 39913; d207 40022; d210 40300; d230 42281; d237 43028; d253 45436; d263 46607; d264 46683; d274 47889; d275 48041; d277 48269; d278 48388; d285 49305; d299 51061; d306 52296; d325 54738; d333 55630; d337 55907; d338 56024; d339 56198; d345 56643; d346 56905
1977-80v15: d61 24332
1981-88v11: d169 55245,55323,55485
"""

# times printed in Zulu whose hour is not the stored one, or cannot be: volume, document, mark, why
ZULU_TIMES = r"""
1951-54Iran d312 C The scanned page has 0815Z (p. 744).
1964-68v05 d360 S “2634Z [sic]” is stored as 23:46. The telegram was received at 1:49 p.m. (17:49Z) the same day, so the stored time is wrong too. The scanned page has the same words (p. 909).
1964-68v08 d16 S “1980Z” is stored as 19:59. The scanned page has it too (p. 31).
1964-68v12 d74 C The scanned page has 1042Z (p. 143).
1964-68v17 d138 S “1579Z” is stored as 15:59. The scanned page has it too (p. 378).
1964-68v20 d323 S “1295Z” is stored as 12:55. The scanned page has it too (p. 641).
1964-68v21 d301 S “1392Z” is stored as 13:29. The scanned page has it too (p. 579).
1964-68v27 d217 C The text speaks of a conference “this evening”: 0154Z is 8:54 p.m. on December 5 in Washington; 0554Z would be after midnight.
1964-68v28 d226 S “09095Z” is stored as 09:09:05. Its note says the time is an error, and it was received at 5:17 a.m. The scanned page has it too (p. 449).
1969-76v05 d184 M The scanned page has 1625Z (p. 340), as stored. The file’s words have “16250Z.”
1969-76v05 d65 C The scanned page has 1745Z (p. 102).
1969-76v21 d262 S “21550Z” is stored as 21:55. The scanned page has it too (p. 695).
1969-76v23 d130 N marked in the file as a typo
1969-76v25 d405 C It stands between a telegram of 2215Z on December 17 (d404) and one of 0905Z on December 18 (d406).
1969-76v27 d130 C The scanned page has 1205Z (p. 394).
1969-76v27 d20 N marked in the file as a typo
1969-76v28 d184 N marked in the file as a typo
1969-76v41 d41 C The scanned page has 1730Z (p. 157).
1969-76ve02 d226 C State 72644; State 72645 went at 1648Z the same day (d227).
1969-76ve04 d140 S “8401Z” is stored as 14:01. The scanned original reads “R 118401Z AUG 71,” and the Department’s copy is headed 110910Z, so the stored time is wrong too.
1969-76ve04 d174 N marked in the file as a typo
1969-76ve08 d204 N marked in the file as a typo
1969-76ve08 d206 N marked in the file as a typo
1969-76ve08 d245 N marked in the file as a typo
1969-76ve08 d85 N marked in the file as a typo
1969-76ve09p2 d52 C The scanned page has 1330Z (p. 226).
1969-76ve10 d273 C The scanned original reads “R 061745Z DEC 69.”
1969-76ve10 d82 C The scanned original reads “O R 231605Z OCT 69.”
1969-76ve11p1 d269 C The scanned page has 2110Z (p. 720).
1969-76ve15p2Ed2 d106 C The scanned page has 1703Z (p. 387).
1977-80v06 d254 C The scanned page has 0305Z (p. 732).
1977-80v08 d203 S “00006Z” is stored as 00:00:06. The scanned page has it too (p. 965).
1977-80v08 d273 C The scanned page has 1740Z (p. 1234).
1977-80v16 d332 C The scanned page has 0645Z (p. 1005).
1977-80v20 d179 C The scanned page has 2321Z (p. 536).
1977-80v21 d115 S “1280Z” is stored as 12:00. The scanned page has it too (p. 359).
1977-80v22 d46 C The scanned page has 0548Z (p. 171).
1977-80v26 d189 C The scanned page has 0910Z (p. 454).
1977-80v26 d251 N marked in the file as a typo
1981-88v13 d237 N class A
1981-88v24 d274 C The scanned page has 1210Z (p. 570).
1981-88v24 d55 C The scanned page has 1546Z (p. 120).
"""

# clock times that are not the stored ones: volume, document, mark, why
CLOCK_TIMES = r"""
1914 d1084 C The scanned page has 11 p.m. (p. 679).
1914-20v01 d497 C The scanned page has 4:22 p.m. (p. 530).
1914Supp d1265 N agrees
1914Supp d244 C The scanned page has 10 p.m. (p. 129).
1914Supp d394 C d397 cites it as “Your October 15, 11 p.m.”
1914Supp d60 Q The scanned page has 2 a.m. (p. 29), and the file has 2 p.m. It was received at 11:01 p.m. on the same day, and speaks of orders “issued to-night,” so the day may be a slip for August 2.
1916Supp d1055 Q The scanned page has “12 p. m.” (p. 804). It may mean noon, or the midnight that closes the day. The file has the midnight that opens it.
1919Parisv05 d24 C The document’s own heading, and the volume’s list: “April 26, 12:15 p.m. (IC–176H).”
1919Parisv08 d13 M The scanned page has no dateline (p. 218). Its heading reads “Monday Afternoon, September 15, 1919, at 4 p.m.,” as stored. The dateline’s 11 a.m. is the file’s own.
1919Parisv09 d2 C The document’s own heading, and the volume’s list: “November 7, 10:30 a.m. (HD–86).”
1919Parisv09 d49 C The document’s own heading; the meeting adjourned at 1:15 p.m.
1919Russia d293 C d322’s note cites it as “July 31, 11 p.m., pp. 396 and 269.”
1919v02 d101 C The scanned page has 8 a.m. (p. 177).
1919v02 d245 C The scanned page has 9 a.m. (p. 286).
1919v02 d248 C Received at 9:45 p.m. the same day.
1919v02 d249 C Received at 8:34 p.m. the same day.
1937v01 d946 C Telegram 275; telegram 272 went at 6 p.m. the same day (d945).
1939v01 d471 C The scanned page has 7 p.m. (p. 458).
1940v04 d273 C d276 cites it as “My telegram number 55, November 29, 7 p.m.”
1943 d399 C The heading above it: “Meeting of the Combined Chiefs of Staff, 2:30 p.m.”
1943 d73 C The heading above it: “Meeting of the Combined Chiefs of Staff, 11:30 a.m.”
1943v05 d742 C The scanned page has noon (p. 789).
1945Berlinv02 d1232 C The scanned page has 5:56 p.m. (p. 1260).
1945v03 d1002 C d1014’s note cites it as “Dated September 30, 10 p.m., p. 1320.”
1945v03 d820 C d821 and d825 cite it as “my 2770, May 18, 10 p.m.”
1945v03 d992 C Telegram 8387; 8369 went at 4 p.m. (d419) and 8390 at 7 p.m. (d994).
1945v04 d198 M The scanned page has 11 a.m. (p. 219), as stored. It was received at 9:18 a.m. the same day.
1945v04 d528 C Telegram 3456; 3454 went at 7 p.m. on October 4 and 3459 at 10 a.m. on October 5.
1946v05 d498 C Received at 12:04 p.m. the same day.
1946v05 d675 C The scanned page has 10 a.m. (p. 989).
1946v05 d738 C Received at 5 a.m. the same day.
1947v01 d480 C The scanned page has 2 p.m. (p. 954).
1947v07 d492 C The scanned page has 10 p.m. (p. 580).
1947v08 d381 C The scanned page has 11 p.m. (p. 429).
1948v03 d221 C >midnight The scanned page has midnight (p. 373), and the file has 10 a.m.
1948v09 d48 C The scanned page has 12:10 p.m. (p. 73).
1949v02 d115 C The scanned page has 11 p.m. (p. 196).
1949v02 d190 C The scanned page has 12:22 a.m. (p. 275).
1949v07p2 d374 C The scanned page has noon (p. 1190).
1951v01 d276 C The scanned page has 7 p.m. (p. 793).
1951v01 d630 C The scanned page has 10:14 p.m. (p. 1456), and the text asks for delivery “before 9 AM Oct 25.”
1951v01 d687 C Telegram 580 went at 6 p.m. the same day (d482).
1951v02 d142 C The scanned page has 6 p.m. (p. 212).
1951v02 d221 C The scanned page has 3 p.m. (p. 294).
1951v02 d47 C The scanned page has 8:09 p.m. (p. 91).
1951v02 d528 C The text prints “December 20, 10:56 p.m.”
1951v02 d530 C The scanned page has 4:57 p.m. (p. 815).
1951v02 d544 C The scanned page has 5:21 p.m. (p. 838).
1951v02 d552 C Delga 567 went at 3 p.m. (d66) and Delga 571 at 6 p.m. (d127) the same day.
1951v02 d557 C Gadel 442 went at 7:05 p.m. the same day (d556).
1951v02 d558 C The text prints “12:10 a. m.”
1951v02 d564 C The scanned page has 7:01 p.m. (p. 860).
1951v02 d612 C The scanned page has 9:35 a.m. (p. 937).
1951v02 d750 C The scanned page has 12:15 p.m. (p. 1305).
1951v03p1 d169 M The scanned page has 11 p.m. (p. 307), as stored.
1951v03p1 d430 C The scanned page has 5 p.m. (p. 782).
1951v03p1 d438 C The scanned page has 11 a.m. (p. 805).
1951v03p1 d461 C The scanned page has 2 p.m. (p. 859).
1951v03p1 d482 C The scanned page has 2 p.m. (p. 897).
1951v03p1 d490 C The scanned page has 2 p.m. (p. 908).
1951v03p1 d511 C The scanned page has 11:28 a.m. (p. 947).
1951v03p1 d515 C The scanned page has 5 p.m. (p. 949).
1951v03p2 d302 C The scanned page has 11 a.m. (p. 1903).
1951v04p1 d252 C The scanned page has 9 p.m. (p. 571).
1951v04p2 d326 C d328 and d334 cite it as “July 23, 1 a.m.”
1951v05 d503 C The scanned page has 10 p.m. (p. 885).
1951v06p1 d473 C The scanned page has 10:00–10:30 p.m. (p. 797).
1951v06p2 d363 S The scanned page has 5 a.m. too (p. 1997), but the text reports a conversation “this morning”: the stored 5 p.m. fits.
1951v06p2 d474 C The scanned page has 11 p.m. (p. 2162).
1952-54v03 d728 C The document’s own heading: “October 1, 1954, 9:45 a.m.” The last two figures are exchanged.
1952-54v05p2 d9 C The scanned page has 12:13 a.m. (p. 1128).
1952-54v06p1 d21 C Repto 1372; Repto 1369 went at 8 p.m. the same day (d20).
1952-54v07p1 d43 C The scanned page has no dateline (p. 89). Its heading has 2:30 p.m., and the text ends “The meeting adjourned at 4:15 p.m.”
1952-54v09p1 d195 S The scanned page has 9 a.m. too (p. 486), but the text speaks of “this afternoon at 3 p.m.”: the stored 9 p.m. fits.
1952-54v09p1 d439 C The scanned page has 2:46 p.m. (p. 936).
1952-54v09p1 d489 Q The scanned page has “12 a.m.” (p. 1001). It may mean midnight, or noon, as the file has it.
1952-54v13p2 d1223 C The scanned page has 12:41 a.m. (p. 2098).
1952-54v13p2 d1224 C The scanned page has 12:43 a.m. (p. 2100).
1952-54v13p2 d1225 C The scanned page has 12:43 a.m. (p. 2101).
1952-54v13p2 d1275 C The scanned page has 10:42 p.m. (p. 2171).
1955-57v02 d13 N agrees: the heading has 5–6 p.m.
1955-57v12 d182 N agrees: the heading has 2–5:50 p.m.
1955-57v16 d339 S >10:30–12:30 “10:30–12:30 a.m.” should be 10:30 a.m. to 12:30 p.m., and the file has half past midnight the next day. The scanned page has the same words in its heading (p. 714), and no dateline.
1958-60v01 d217 C It stands between d216, received at 9:25 p.m. on November 10, and d218, sent at 3 p.m. on November 11.
1958-60v03mSupp d361 C It says Macmillan has sent no word; two messages from him had come by 1:25 p.m. that day (d365).
1958-60v05mSupp ve_d29 Q The scan of the original is cut off after the date, so the time cannot be read there.
1958-60v08 d236 C >15:00–16:40 The scanned page has 3–4:40 p.m. (p. 518), as the text and frus1958-60v07p2 d360 do. The file’s words have 6:30–7:30 p.m., and it stores 3 to 7:30 p.m.
1961-63v01 d276 C The scanned page has 8:22 p.m. (p. 664).
1961-63v02 d226 C The scanned page has 7 p.m. (p. 468).
1961-63v04 d267 C The text speaks of the coup of that afternoon.
1961-63v12 d196 C The end of the meeting is printed 11 a.m.: its minutes stand on the start.
1961-63v12 d404 C The scanned page has 12:55–1:03 p.m. (p. 828).
1961-63v20 d167 C The scanned page has 10 p.m. (p. 323).
1961-63v20 d170 C The scanned page has 12:54 p.m. (p. 327).
1961-63v20 d175 C It reports the accord reached at 2:30 a.m. that day (d174).
1961-63v20 d192 C The scanned page has 10:20 p.m. (p. 365).
1961-63v20 d223 C The scanned page has 12:35 p.m. (p. 427).
1961-63v20 d333 C The scanned page has 8:21 p.m. (p. 669).
1961-63v20 d412 C The scanned page has 12:15 p.m. (p. 832).
1961-63v20 d86 C The text speaks of “10:30 this morning.”
1961-63v22 d181 N agrees
1961-63v23 d406 C The scanned page has 12:07 a.m. (p. 853).
1961-63v24 d148 C The same meeting is stored rightly in frus1961-63v22 d44.
1964-68v01 d114 C Its first note: “At 3:30 p.m. on April 12, Quat.”
1964-68v04 d35 C Only the end of the printed range is stored.
1964-68v04 d79 C The text prints “convened at 10:00 A.M.”: the end’s minutes stand on the start.
1964-68v11 d239 C The same meeting is stored rightly in frus1964-68v20 d176: the end’s minutes stand on the start.
1964-68v14 d178 C The same meeting is given as 5 p.m. in frus1964-68v11 d157: the end’s minutes stand on the start.
1964-68v14 d44 C The subject line prints “10:00 to 11:30 a.m.”: the end’s minutes stand on the start.
1964-68v14 d45 C The same meeting is stored rightly in frus1964-68v30 d54: the end’s minutes stand on the start.
1964-68v16 d80 C The scanned page has 9:17 p.m. (p. 170).
1964-68v22 d22 C The scanned page has 6:48 p.m. (p. 40).
1964-68v23 d206 C The scanned page has 12:45 a.m. (p. 296).
1964-68v23 d278 C The scanned page has 3:52 p.m. (p. 404).
1964-68v23 d327 C Telegram 1268; telegram 1275 went at 6:05 p.m. the same day (d329).
1964-68v25 d250 C The scanned page has 7:59 p.m. (p. 472).
1964-68v25 d46 C The scanned page has 8:30–9:30 a.m. (p. 106).
1964-68v29p1 d228 C The meeting would have lasted almost 12 hours: 12:02 p.m. is stored as 11:02 p.m.
1964-68v29p1 d307 C The same meeting is stored rightly in frus1964-68v20 d176: the end’s minutes stand on the start.
1964-68v32 d127 C The text prints “10:00 PM tonight.”
1964-68v32 d35 M The scanned page has 7:27–8:10 p.m. (p. 81), as stored.
1964-68v32 d77 C The text speaks of “tonight.”
1964-68v32 d91 C Telegram 1208; a draft was read over the telephone at 2:02 p.m. (note), and 1209 went at 5:39 p.m. (d92).
1969-76v11 d104 M The scanned page has 12:50–1:18 p.m. (p. 267), as stored.
1969-76v11 d229 M The scanned page has 11 a.m. (p. 640), as stored and as in frus1969-76v14 d18.
1969-76v11 d327 C The scanned page has 1:36–2:06 p.m. (p. 856). The paper itself gives 1:30 and 2:00.
1969-76v12 d168 C The same evening is in frus1969-76v32 d81 and v39 d27: 1 a.m. is stored as 1 p.m.
1969-76v14 d134 C Only the end of the printed range is stored.
1969-76v14 d299 C The note gives “10:15 a.m. to 12:16 p.m.”: 12:20 p.m. is stored as 10:20 p.m.
1969-76v15 d109 C The same evening is stored rightly in frus1969-76v25 d53.
1969-76v15 d197 C The meeting before it ended at 6:10 p.m. (d196).
1969-76v17 d270 C “6–7 p.m.” is stored as 6:07 p.m.: the hour of the end stands as minutes.
1969-76v21 d53 C frus1969-76v23 d153 has the same group from 4:10 to 5 p.m.
1969-76v22 d119 C The meeting would have lasted almost 13 hours: 4:30 p.m. is stored as 4:30 a.m.
1969-76v25 d167 C A note has a “9:35 a.m. telephone conversation later that morning.”
1969-76v25 d184 C It comes before the 10:08 a.m. meeting (d186).
1969-76v25 d185 C It comes before the 10:08 a.m. meeting (d186).
1969-76v25 d229 C The same meeting is stored rightly in frus1969-76v33 d41.
1969-76v25 d230 C The scanned page has 1:35–2:15 p.m. (p. 654).
1969-76v26 d6 C The scanned page has 2–3:50 p.m. (p. 38).
1969-76v31 d266 S The scanned page has 12:15 p.m. too (p. 942), but the note gives 12:30 to 1:30, as stored.
1969-76v33 d131 C The meeting before it ended at 10:10 a.m. (frus1969-76v16 d262).
1969-76v33 d14 C The scanned page has 10:10–11:30 a.m. (p. 45).
1969-76v33 d2 C “4:05” is stored as 16:00:05: the minutes stand as seconds.
1969-76v33 d44 C The same meeting is in frus1969-76v15 d155, v25 d416 and v39 d181.
1969-76v33 d45 Q The scanned page has 10:06–11:41 p.m. (p. 140), late for such a meeting. The file has a.m.
1969-76v39 d206 C The meeting began at midnight: 12:30 a.m. is stored as 12:30 p.m.
1969-76v39 d248 C The same meeting is stored rightly in frus1969-76v16 d38: the end’s minutes stand on the start.
1969-76v39 d335 C The same meeting is in frus1969-76ve15p1 d36: the end’s minutes stand on the start.
1969-76v40 d115 C The text ends the meeting at 12:30, before a visit at 12:45: 12:30 p.m. is stored as 11:30 p.m.
1969-76v41 d289 C The scanned page has 2:50–3:55 p.m. (p. 894).
1969-76v41 d61 C The scanned page has 3:40–4:25 p.m. (p. 258).
1969-76v42 d33 C The text speaks of “this afternoon”: 3:50 p.m. is stored as 3:50 a.m.
1969-76v42 d36 C frus1969-76v09 d151 gives the hours: 3:05 p.m. is stored as 3:05 a.m.
1969-76ve02 d148 C “10–11 p.m.” is stored as 10:11 p.m.; the same meeting is stored rightly in d26.
1969-76ve02 d206 C The subject line prints “at 8:00 a.m.”: the end’s minutes stand on the start.
1969-76ve03 d160 C The text prints “from 10:30 A.M. to 12:00 noon.”
1969-76ve03 d36 C The paper’s own heading prints “1:15–3:30 p.m.”
1969-76ve05p1 d128 C “1–4 p.m.” is stored as 1:04 p.m.: the hour of the end stands as minutes.
1969-76ve07 d29 C “3–4:45 p.m.” is stored as starting at 3:45: the end’s minutes stand on the start.
1969-76ve09p1 d110 C The scanned page has 8:05–9:25 a.m. (p. 297).
1969-76ve11p2 d167 N agrees
1969-76ve12 d208 C The document’s own heading: “August 5, 1975, 7 p.m.”
1969-76ve12 d314 C The document’s own heading: “January 5, 1973, 3:30 p.m.”
1969-76ve15p2Ed2 d130 C The meeting would have lasted ten hours: 11:20 p.m. is stored as 1:20 p.m.
1969-76ve15p2Ed2 d213 C The scanned page has 11:05–11:58 a.m. (p. 697).
1969-76ve15p2Ed2 d368 C The scanned page has 2:05–3 p.m. (p. 1123).
1969-76ve15p2Ed2 d72 C The scanned page has 8:10–9:30 a.m. (p. 280).
1977-80v01 d149 C The same meeting is in frus1977-80v13 d311.
1977-80v03 d303 C The same meeting is in frus1969-76v37 d146 and frus1977-80v24 d346.
1977-80v06 d268 C The same meeting is stored rightly in frus1977-80v12 d235: the end takes the start’s hour.
1977-80v15 d308 C The text has the President step out at 9:20 a.m.: 10:10 a.m. is stored as 10:10 p.m.
1977-80v16 d11 C The subject line prints the hours: the end takes the start’s hour.
1977-80v17p2 d101 C The scanned page has 12:25 a.m. (p. 284).
1977-80v17p2 d60 C The text ends the meeting at 2:50 p.m.: both ends are stored as a.m.
1977-80v18 d188 C The scanned page has 3:30–5:30 p.m. (p. 614).
1977-80v20 d54 C The scanned page has 7:05–9:15 p.m. (p. 181).
1977-80v26 d104 C The scanned page has 3:30–5:00 p.m. (p. 227).
1977-80v26 d206 C The text ends the meeting at 3:30 p.m.: both ends are stored as a.m.
1981-88v03 d101 S The scanned page has 2:25 p.m. too (p. 348), but the document’s own subject line prints 2:45 pm, as stored.
1981-88v03 d89 C The scanned page has 4:50–6:15 p.m. (p. 273).
1981-88v05 d153 C The meeting before it ended at 3:40 p.m. (d152).
1981-88v05 d155 C A dinner the note calls “the full evenings entertainment”: the end takes the start’s hour.
1981-88v05 d289 C The meeting would have lasted 13 hours: 7:30 p.m. is stored as 7:30 a.m.
1981-88v05 d303 C It has the hours of the meeting before it (d302).
1981-88v06 d46 C The scanned page has 4:05–4:20 p.m. (p. 244).
1981-88v13 d332 C Only the end of the printed range is stored.
"""

# links that open a page of their own volume and should not. B: another work. T: a page of the paper itself, or of the paper it cites. F: another
# Foreign Relations volume. N: a number that is not a page. I: “ibid.” standing for an archive. The rest of a range or a list goes with its first link.
LINKS_TO_OWN_PAGES = r"""
B 1872p2v2: d117 24043,24106,24822; d118 26573; d120 29410; d121 29597,29604; d122 30101,31052; d123 31636; d125 32884,33012,33031
B 1872p2v3: d29 45123,45128,45133,45138,45143,45148,45153,45158,45163,45168,45173,45178,45183,45188,45193,45198,45203,45208,45213,45218,45223,45228,45233,45238,45243,45248,45253,45258,45263,45268,45273,45278,45283,45288,45293,45294,45299,45304,45305,45310,45315,45320,45325,45329,45334,45343,45344,45349,45350,45360,45361,45366,45372,45378,45383,45388,45393,45399,46261,46268,46274,46280,46286,46292,46299,46305,46311,46317,46323,46329,46335,46342,46348,46354,46361,46367,46373,46380,46387,46393,46399,46406,46413,46419,46425,46431,46437,46443,46449,46455,46461,46467,46473,46479,46485,46491,46497,46503,46509,46515,46520,46526,46527,46532,46538,46556,46562,46568,46574,46575,46582,46583,46590,46597,46604
B 1873p1v2: d192 49189; d194 50373; d197 51003
B 1879: d61 20499,20521,20541,20554,20564,20583,20610,20621; d194 43201,43313; d289 61539
B 1880: d597 88510
B 1886: d65 27250; d420 87860
B 1887: d491 77254,80229
B 1893: d89 19111; d291 34461; d297 35247,35248
B 1894: d199 22869
B 1896: d129 29115,29121,29273
B 1898: d75 31572,31573,31575,31592
B 1900: d514 48153; d782 68880
B 1908: d734 76576,76580
B 1909: d486 47275; d582 53070
B 1911: d852 57735,57746,57754,57892,57975,57989,58008,58023,58100,58148,58168,58203,58239,58247
B 1912: d1371 112615; d1392 113731
B 1913: d229 48792,48854,49173,50103,52108
B 1914: d462 57417,57482,57502,57582,57771
B 1914-20v01: d157 23797; d234 30609; d398 43047,43050,43060; d439 45492
B 1915Supp: d224 61538; d499 79364,79392,79418,79419,79425,79433,79435; d752 96735; d883 109554
B 1916Supp: d125 46193; d603 85424; d822 98021; d827 98660,98676,98713; d887 102920,102921; d916 105457; d1007 111280
B 1918: d197 35051
B 1919Parisv05: d17 16115
B 1919Parisv06: d88 50538,50569
B 1919Parisv12: d380 56974
B 1925v01: d383 45956
B 1928v02: d931 71759
B 1929v02: d924 71233,71281
B 1932v01: d627 76018
B 1932v02: d361 41815
B 1933v02: d48 23207,23253
B 1933v04: d56 16707,17433,17467; d645 48307
B 1933v05: d89 18876
B 1934v01: d544 62517; d586 66134; d589 66281,66300; d593 66476; d641 69939; d675 73019
B 1934v05: d443 35945
B 1935v03: d1003 76794
B 1935v04: d780 60544; d903 67661; d905 67839
B 1936v02: d68 20379
B 1936v03: d483 33032; d535 36640
B 1936v04: d730 56609
B 1936v05: d34 18090,18093; d35 18161,18201; d434 44360
B 1937v02: d601 51598
B 1938v01: d710 46235
B 1939v01: d174 18886; d177 19093; d180 19309; d190 19975; d196 20324; d205 20764,20809; d421 34007; d629 46068
B 1939v02: d26 8420; d113 14344; d481 37282
B 1939v05: d361 29356
B 1940v01: d28 9258; d328 27925; d367 29851
B 1940v03: d377 38094; d379 38284
B 1941-43: d44 17626; d63 20987; d160 34793
B 1941v01: d188 19874
B 1941v06: d452 32061
B 1942China: d337 32596
B 1942v01: d424 36780; d425 36867
B 1942v02: d139 15058
B 1942v04: d714 46911
B 1942v05: d749 49698
B 1943: d57 31751,31791; d73 35212; d100 43289; d116 45164,45170,45226; d117 45289; d120 45564; d122 45873; d123 46016; d124 46047; d134 46875; d150 49643; d188 52539; d189 52572; d193 52793; d220 55716; d223 57251; d227 59616,59710; d237 61213,61216; d259 63856; d293 66548; d317 69852; d387 87583; d407 91262; d417 92861; d486 102674; d528 110053; d550 112077; d631 121517,121593
B 1943CairoTehran: d122 22454; d153 24009; d238 33545,34188; d266 41128; d305 45424; d353 49994,49996,49998,50000; d452 70113; d453 70180; d457 71011; d458 71074; d462 72228,72230; d470 73370; d487 74861; d490 74947; d507 76474; d511 77119; d534 78642; d561 79899; d567 80379; d568 80428; d570 80548; d576 80828
B 1943China: d266 26952; d285 27969,28014; d287 28429; d322 31007
B 1943v01: d463 37819; d587 48372; d687 58331
B 1943v04: d298 26517; d474 38539,38542
B 1944Quebec: d94 17960; d115 20175,20221; d169 26538,26713; d170 27321; d173 27861; d174 27918; d175 28055,28178,28182; d176 28373; d181 29466; d184 30596; d186 30698; d188 30962; d191 31179,31204; d207 33320; d208 33549; d209 33816; d211 34139; d213 34440; d233 35700; d281 40048,40049,40064; d287 40900; d295 41544
B 1944v01: d136 28090; d381 51447; d404 55153
B 1945Berlinv01: d250 49599,49603; d286 53455; d320 57895; d330 60478,60481,60683; d394 69997,70009,70022; d395 70124; d546 88797; d551 89316; d562 90818; d570 91359; d683 104132; d697 105555
B 1945Berlinv02: d1222 121105; d1225 121312
B 1945Malta: d11 19145; d34 20319; d68 21941; d79 22977; d86 23679; d104 26225,26254; d200 39175; d201 39224; d204 39397; d262 45734; d271 47276; d273 48010; d276 48143; d278 48360; d290 50820,50961,50964; d295 52553; d298 53575,53583; d299 53631; d307 55460; d312 56348,56352; d319 57678,57680,57682,57686,57688,57690,57692; d321 58269,58271,58273; d325 60310; d327 60462; d336 64280; d373 71979,72132,72185,72287,72313; d376 72898; d394 77430; d417 81044; d420 81880; d448 86442; d451 87039,87248,87274,87532,87555; d452 87668; d457 88953; d460 89158; d508 93946
B 1945v01: d147 38018; d178 45430; d179 46307; d193 51913,51915
B 1945v02: d155 37015; d198 46573
B 1945v03: d12 12896; d27 14267,14302; d63 17424; d65 17830; d80 18638; d96 19683; d182 26973; d206 28810; d247 31642; d264 32637; d277 33368; d280 33625; d298 34973,35008,35238; d616 66275; d619 67004,67021; d627 67816; d708 74962; d711 75197; d767 79991,80003,80018,80032,80043; d768 80216; d1013 99990
B 1945v05: d54 13804; d61 14382; d70 14951; d97 16653; d165 22398; d252 30919; d265 31833; d273 32989; d660 63784
B 1945v06: d99 24116; d686 76230
B 1945v07: d855 77504
B 1945v08: d535 46523
B 1945v09: d977 86912
B 1946v01: d163 31280,31561; d178 34528,34537,34539,34545,34548; d381 55752,55753; d384 56067; d388 56464,56470; d444 64020; d455 65421,65422; d563 78836; d580 80387; d705 97701
B 1946v03: d319 50331
B 1946v04: d65 30410; d327 56703; d332 57619
B 1946v05: d208 27959; d226 29195; d237 30092; d249 31332; d267 32983; d382 43493; d413 46437; d435 48460; d437 48688; d438 48957; d460 51234; d462 51448; d482 53022; d483 53114,53171; d490 53765; d494 54114; d597 62409; d607 63084; d662 67767
B 1946v07: d441 44864,44881; d609 58583
B 1946v08: d173 19598,19605
B 1946v10: d11 11709; d64 16829; d133 24290; d250 37362; d278 40676; d387 49874
B 1946v11: d146 21605; d753 62108; d777 63765
B 1947v01: d390 57663
B 1947v02: d86 28585; d321 75003
B 1947v03: d204 32260; d324 46761,46770
B 1947v05: d330 37618; d549 61649; d601 66448,66454; d810 85736,85740,85747
B 1948v01p1: d157 20725
B 1948v02: d152 31339; d308 47859; d566 81426; d592 85970,86016; d602 87460,87483; d609 88709; d611 89038; d614 89609,89663; d618 90404; d624 91426; d629 92206; d648 95586
B 1948v04: d325 42351; d362 47084; d550 63583; d551 63623
B 1948v05p1: d289 31053,31058; d368 37916,37928; d400 40722; d409 41735
B 1948v05p2: d21 14723
B 1948v06: d39 14375,14382
B 1948v08: d158 19798; d423 36441; d425 36788
B 1948v09: d2 7256,7258; d6 7831,7948,8059,8117,8147,8164; d8 8551; d12 8809; d22 9683; d29 10104; d31 10220; d38 10841; d39 11040,11050; d48 12080,12084; d50 12221; d61 12989; d71 13522; d74 13681; d188 23269; d523 53622; d537 55028
B 1949v01: d158 34231; d187 39678; d200 41604; d207 42502; d210 43077; d211 43143; d216 44223; d221 44995; d225 45647
B 1949v02: d275 36100; d347 43221; d375 47197; d390 48547
B 1949v03: d537 90829; d596 99101; d606 100325; d650 104475
B 1949v04: d108 20070; d280 38734; d309 41649; d441 57212
B 1949v05: d3 8877
B 1949v06: d50 23934; d261 45208; d386 57722; d846 99805; d855 100566; d886 102967; d892 103516,103518; d901 104325,104333,104337; d902 104354; d922 106234
B 1949v07p1: d104 15299; d118 16655
B 1949v08: d424 33631; d504 39116
B 1950-55Intel: d63 16654
B 1950v01: d10 10652; d73 19528; d85 21884
B 1950v02: d3 9453; d9 9982; d10 10271,10272; d254 37872; d330 49240,49262,49296
B 1950v03: d76 23040,23046; d278 46979; d572 96000; d573 96117; d707 120633; d715 122510
B 1950v04: d16 14670,14671; d67 22054
B 1950v05: d362 65880; d367 66225; d411 70119,70126,70179; d423 71232; d430 71940; d433 72194,72201; d474 76335; d740 105213
B 1950v06: d448 57558; d763 96501; d782 99231; d795 101200; d813 104181; d815 104612,104645; d837 107357; d846 108749,108750
B 1950v07: d1 13274,13295,13311; d13 14767; d26 15950; d34 17336,17419; d43 18448; d46 18949; d47 19066; d57 20007; d65 20779; d70 21129; d78 22105; d107 24785; d165 29108; d400 48137,48138,48139; d672 73021; d684 74608; d685 74714; d770 81213; d919 93497; d1083 112738; d1089 113646; d1099 114918
B 1951v01: d76 32609; d96 35491; d97 35686; d172 51482; d215 55838; d291 65620; d747 122158; d748 122618; d749 122682
B 1951v02: d2 14336; d5 15119; d623 78924; d747 100025; d888 120855
B 1951v03p1: d331 61613; d423 74263,74265,74331,74334; d497 84960; d552 91861
B 1951v05: d319 61494,61528; d376 68232; d419 72567; d503 81262; d505 81506; d512 82776; d771 117390; d790 120411; d791 120645
B 1951v06p1: d51 23871; d72 26982; d76 27319; d164 34829; d169 35674; d183 37551,37555,37561
B 1951v07p1: d494 65093; d622 79774; d633 81372; d640 81869; d643 82202; d654 82962; d655 83003; d707 88091; d734 90494; d735 90622; d854 103923
B 1952-54v05p1: d30 16948; d70 24508; d215 48147; d354 67760
B 1952-54v08: d135 33421
B 1952-54v10: d29 13957
B 1955-57v07: d418 56881
B 1955-57v09: d151 26451; d170 29844,29952; d175 30384
B 1955-57v10: d229 41085
B 1955-57v16: d24 16091; d25 16281; d37 18070; d41 19410; d43 19842; d44 19977; d49 20482; d51 20931; d407 61883
B 1958-60v13: d106 23254; d107 23404,23438; d111 23860; d171 31481; d221 37391; d252 42587; d253 42803
B 1961-63v04: d7 9333
B 1961-63v24: d110 23950
B 1964-68v14: d39 15283
B 1964-68v33: d22 15453,15471; d62 20649
B 1969-76v04: d159 37787; d332 61789
T 1872p2v1: d151 58959
T 1879: d172 37473; d338 69445
T 1904: d736 71613; d946 80146
T 1911: d4 16678
T 1914-20v01: d124 21870; d167 24648,24802,24899,25002,25016,25046,25073,25099; d169 25227; d393 42601; d532 50838,50846,50851
T 1914-20v02: d40 12916,12970; d147 25277,26180; d234 34699; d267 36756; d268 36820
T 1915Supp: d849 106652; d920 112596; d1255 133088
T 1919Parisv07: d23 29934; d43 58110,58344,58357
T 1919Parisv10: d10 13799
T 1919v01: d291 29747,29749; d292 29923; d644 53197
T 1919v02: d828 63555
T 1921v01: d862 73368
T 1922v02: d518 49761,49763,49769
T 1928v02: d8 19106
T 1930v02: d25 16932,17279; d26 17536,17549,17550,17660,17679; d27 17967,18546
T 1932v02: d5 13892
T 1932v04: d392 37317
T 1934v01: d28 20482; d398 49817; d445 53715; d545 62549; d572 64740; d694 76605,76649,76707,76739,76796,76812,76863,76865; d695 76963,76969; d697 77483; d698 77676,77705,77706,77709; d700 78122
T 1934v05: d434 34688
T 1935v04: d80 20566; d368 35738; d472 41993; d832 64006
T 1936v04: d26 17801
T 1936v05: d554 54021; d591 56525
T 1939v01: d61 11931; d87 13794; d198 20429; d860 59660
T 1939v02: d5 7104; d32 9265; d165 17599; d426 33964; d597 44326; d612 45216; d670 47845; d751 52160; d848 57641
T 1939v03: d167 18017,18018; d497 38809,38810
T 1939v05: d217 17294; d284 23792
T 1940v02: d311 24481; d713 50372,50378; d891 59820; d979 66084
T 1940v03: d53 11762; d82 14221,14225,14229; d84 14628; d372 37678; d377 38101; d872 68774
T 1940v04: d425 30219; d1106 66547
T 1941v01: d928 70061
T 1941v02: d682 52451; d742 55472; d861 63155
T 1941v03: d273 27025; d559 41372
T 1941v04: d140 20469,20492; d261 29365; d273 30711; d537 51495; d603 54912; d604 54999
T 1941v05: d688 49010; d817 56716
T 1941v06: d316 22497
T 1941v07: d17 5941; d27 6578; d78 9127; d443 34312; d492 36991
T 1942China: d124 15151,15152,15156
T 1942v04: d7 7386; d603 39826
T 1942v06: d330 25987; d331 26268,26271
T 1943China: d430 37673
T 1944Quebec: d108 19591
T 1944v01: d151 29777; d193 35786; d204 36580; d425 58566,58598
T 1944v03: d1281 104951
T 1944v06: d598 56359; d677 62773
T 1944v07: d368 39557; d731 63634; d734 63758; d982 79181
T 1945Berlinv02: d710a-164 75033,75042,75054,75058,75213; d800 82253
T 1945Malta: d303 54993; d332 62440
T 1945v03: d452 54535
T 1945v06: d658 73420
T 1946v01: d410 58966; d422 60637; d592 84118
T 1946v02: d294 66067
T 1946v04: d214 48667
T 1946v07: d4 8192
T 1946v08: d176 19839
T 1947v01: d62 16176,16495; d350 50273; d357 51334; d358 51822; d372 53443; d389 57579; d529 75776
T 1947v02: d99 31269; d512 96734
T 1947v05: d101 19668,19680,19720
T 1947v06: d34 11357; d249 27212,27213,27219,27223,27226,27245; d905 84003
T 1948v02: d670 99519; d722 108229
T 1948v03: d75 16245; d436 54693
T 1948v06: d683 80846,80903
T 1948v09: d6 7875
T 1949v01: d271 50612; d318 58161
T 1949v02: d319 40124,40145
T 1949v05: d386 51166,51294
T 1949v06: d288 47694; d304 49150
T 1949v07p1: d14 7188
T 1950-55Intel: d251 52082,52315,52370,52460,52523,52537,53352,54013
T 1950v01: d90 25142; d91 25206,25219,25230,25239,25247,25301,25330
T 1950v04: d468 71406,71425; d835 108076
T 1950v05: d21 18802; d832 115166; d884 124911
T 1950v06: d700 87274
T 1950v07: d433 51288; d483 57040; d499 58549,58557; d968 99881
T 1951v01: d26 20007; d54 29043,29067; d65 30892,30894; d239 58855; d455 91905,91906,91913,91921,91928,91930,91936,91944,91957,91960,91966,91968,91976,91984,91991,91993,92000,92001,92009,92016,92023,92030,92031,92039,92046,92048,92055,92062,92069,92075,92083,92089,92097,92103,92111,92112,92115,92121,92123,92131,92138
T 1951v02: d889 121506
T 1951v03p1: d290 57217
T 1951v06p1: d796 110556,110566,110575,110588,110598
T 1951v07p1: d761 93375
T 1952-54v01p1: d26 12665
T 1952-54v02p1: d94 39015
T 1955-57v05: d337 48375
T 1955-57v09: d183 31599,31604,31608,31613; d200 35744,35746,35750,35762
T 1955-57v10: d31 15671,15672,15673,15675,15676,15677,15678,15680,15704,15729,15734,15753,15757,15758,15774
T 1955-57v13: d166 23022
T 1955-57v16: d35 17896
T 1958-60v06: d3 12367; d44 16062
T 1958-60v13: d268 45162; d324 50880
T 1961-63v24: d121 25000; d393 58499
T 1964-68v08: d39 16836,16856,16864
T 1964-68v09: d145 38381,38625; d161 40371,40449
T 1964-68v10: d66 20358; d128 33317; d139 34645,34649
T 1964-68v12: d331 51248
T 1964-68v14: d248 43718; d319 53525
T 1969-76v04: d4 11903; d48 18793; d106 28240; d130 31718,31773; d131 32011,32016,32190,32400,32414,32420; d157 37350,37483; d158 37533,37545,37555,37564; d160 37918,37925; d215 45506,45531,45542,45555,45563,45567; d222 46252; d252 50488; d270 52890,52912; d322 60826,60850,60896,60912,60919,60941,60951,60963,60974,60984; d324 61177; d331 61601,61629,61637,61639,61642,61668,61690,61698,61706,61727; d377 67573; d383 68198; d385 68668,68725,68729,68736,68739,68744,68749,68752,68767,68769,68771; d386 68843
T 1969-76v39: d63 24849,24850,24851,24852
F 1914-20v01: d1 13527
F 1915Supp: d947 114215
F 1916Supp: d1031 112850
F 1919v01: d394 41154,41155
F 1926v02: d1 15417
F 1929v03: d845 58946
F 1932v02: d41 16363; d123 25614
F 1933v04: d56 17278,18820
F 1934v02: d73 20311
F 1939v03: d412 33477,33478
F 1939v04: d530 34022
F 1939v05: d50 8327; d52 8398
F 1940v01: d398 31385,31386,31387,31388,31389,31390,31392,31393,31394
F 1940v03: d847 67182
F 1941v01: d668 52438,52439
F 1943CairoTehran: d365 54375
F 1944v02: d516 45746
F 1944v03: d1296 106307
F 1944v06: d879 76973
F 1945Berlinv02: d1149 113703
F 1945v02: d80 23399; d308 66129; d520 82510; d626 90528
F 1945v03: d434 53007; d617 66839,66842; d687 73193; d939 92980; d1166 113652
F 1945v04: d512 44172
F 1945v05: d110 17351
F 1946v01: d83 22245
F 1946v05: d381 43404; d399 44941; d443 49640
F 1946v10: d826 76456
F 1948v03: d22 12076; d552 66995,66996
F 1948v04: d521 61233; d550 63588
F 1948v05p1: d110 16365
F 1948v06: d641 75276
F 1949v06: d133 32831
F 1950v01: d251 52101,52102
F 1950v05: d62 24856; d730 103887
F 1951v01: d590 104600
F 1951v02: d18 17473
F 1951v03p1: d345 63085; d545 90621; d564 93668
F 1952-54v13p1: d670 85264
F 1955-57v12: d282 48527
F 1964-68v14: d193 35683
N 1872p2v3: d25 37302,37308,37318,37324,37330,37336,37342
N 1931-41v01: d453 47605
N 1945v08: d492 43754
N 1946v04: d330 57017
N 1952-54v08: d214 43138; d244 45657
N 1952-54v11p2: d755 28230
I 1955-57v16: d24 16093; d25 16283; d37 18072,18075; d41 19411,19415,19431; d43 19844; d44 19978; d49 20484,20507,20513; d51 20932
"""

# for the F rows: the volume that the words name (and the page, where the words give none)
RIGHT_VOLUME = r"""
1914-20v01 d1 1870
1915Supp d947 1914Supp
1916Supp d1031 1916
1919v01 d394 1918
1926v02 d1 1924v02
1929v03 d845 1928v03
1932v02 d41 1926v02
1932v02 d123 1930v01
1933v04 d56 1929v01
1934v02 d73 1934v04
1939v03 d412 1931-41v01
1939v04 d530 1938v04
1939v05 d50 1914Supp
1939v05 d52 1914Supp
1940v01 d398 1940v03
1940v03 d847 1940v02
1941v01 d668 1920v03
1943CairoTehran d365 1935v01
1944v02 d516 1943v01
1944v03 d1296 1941v01
1944v06 d879 1924v01
1945Berlinv02 d1149 1945Berlinv01
1945v02 d80 1945v01
1945v02 d308 1945Berlinv02
1945v02 d520 1945v03
1945v02 d626 1945v03
1945v03 d434 1945Berlinv02
1945v03 d617 1945Berlinv02
1945v03 d687 1945Malta
1945v03 d939 1945Berlinv02
1945v03 d1166 1945Malta
1945v04 d512 1945v05
1945v05 d110 1943CairoTehran
1946v01 d83 1945v01
1946v05 d381 1946v02 109
1946v05 d399 1946v06
1946v05 d443 1945v03
1946v10 d826 1945Malta
1948v03 d22 1948v04
1948v03 d552 1947v05
1948v04 d521 1942v03
1948v04 d550 1946v06
1948v05p1 d110 1946v07
1948v06 d641 1947v06
1949v06 d133 1948v04
1950v01 d251 1949v01
1950v05 d62 1950v03
1950v05 d730 1950v03
1951v01 d590 1951v02
1951v02 d18 1950v02
1951v03p1 d345 1950v03
1951v03p1 d545 1950v03
1951v03p1 d564 1950v03
1952-54v13p1 d670 1952-54v16
1955-57v12 d282 1955-57v17
1964-68v14 d193 1964-68v11
"""

# links that open another volume and should not: kind, volume, document, lines, [>the right volume p.pages]. V: another Foreign Relations volume
LINKS_AWAY = r"""
V 1901 d445 48058,48059 >1887 p.1077,1078
V 1911 d314 35355 >1909 p.275
V 1913 d1360 118218 >1911 p.653
V 1914-20v01 d84 19678 >1916Supp p.807
V 1914-20v01 d88 19943 >1917Supp01v01 p.597
V 1914-20v01 d110 21130,21132 >1915Supp p.776,780
V 1914-20v01 d419 44331 >1915Supp p.525
V 1914-20v01 d489 48088 >1916Supp p.148
V 1914-20v01 d493 48436 >1916Supp p.144
V 1914-20v01 d501 48795 >1916Supp p.172
V 1914-20v02 d92 18056 >1918Supp01v01 p.805
V 1914-20v01 d438 45454 >1914-20v02 p.471
V 1926v02 d3 15641 >1904 p.655
V 1934v04 d250 23141 >1930v01 p.344
V 1936v05 d114 24530 >1934v04 p.481
V 1940v01 d674 47751 >1940v04 p.840
V 1943v01 d785 64762 >1941v01 p.367
V 1944Quebec d202 32721 >1944v04 p.232
V 1944Quebec d277 39705 >own p.479
V 1944v01 d381 51597,51644 >1944v02 p.1,14
V 1944v03 d505 48416 >1943v03 p.310
V 1945v02 d45 17433 >1945v04 p.1
V 1945v02 d308 66127 >1945Berlinv01 p.1010
V 1945v05 d328 37787,37789 >1944v04 p.73,84
V 1945v08 d665 55436 >1944v05 p.600
V 1946v05 d125 19799,19801,19802,19803 >1945Berlinv02 p.398,399,1495,1511
V 1946v05 d374 42853 >1945Berlinv02 p.1504
V 1946v05 d202 27204 >own p.299
V 1946v06 d464 47440 >1942v03 p.627
V 1946v08 d780 67667 >own p.944
V 1946v10 d891 80001 >1946v09 p.341
V 1947v01 d319 45306 >1947v08 p.1
V 1947v01 d333 47174 >1947v02 p.676
V 1947v03 d557 68527 >1947v04 p.51
V 1947v06 d684 67187 >1947v05 p.999
V 1948v01p2 d48 13073 >own p.597
V 1948v04 d524 61495 >1946v06 p.810
V 1949v05 d177 27981 >1949v03 p.856
V 1949v05 d307 41739 >1945Berlinv02 p.1508
V 1949v06 d3 16341 >1949v04 p.1
V 1949v06 d12 18954 >1949v04 p.526
V 1949v07p2 d94 17781 >1946v08 p.370
V 1949v07p2 d209 31055 >1947v06 p.857
V 1949v07p2 d370 46437 >1949v07p1 p.596
V 1950-55Intel d209 43562 >1955-57v19 p.39
V 1950v03 d63 21106 >own p.86
V 1950v03 d113 26888 >own p.174
V 1950v03 d120 27477 >own p.162
V 1951v02 d241 36789 >own p.330
V 1951v03p1 d570 94797,94839 >1950v04 p.590,942
V 1951v03p1 d572 95014 >1950v04 p.641
V 1951v04p2 d331 53163 >1945Berlinv02 p.1488
V 1951v04p2 d352 56222 >1945Berlinv02 p.601
V 1951v05 d770 117330 >own p.1368
V 1951v05 d776 118714 >own p.1271
V 1951v05 d777 118878 >own p.1405
V 1951v06p1 d749 104748,104751 >1945v02 p.815,824
V 1952-54v05p1 d336 65260 >1951v03p1 p.1312
V 1952-54v05p2 d318 57618 >1952-54v05p1 p.571
V 1952-54v05p2 d329 58628 >1952-54v05p1 p.686
V 1952-54v09p2 d1436 51756 >1951v05 p.1049
V 1955-57v06 d21 22500 >1951v02 p.1027
V 1955-57v09 d170 29436,29437 >1939v02 p.347,558
V 1955-57v12 d78 22073 >1955-57v14 p.586
V 1955-57v13 d433 51352,51354 >1946v07 p.924,926
V 1955-57v26 d93 19834 >1955-57v17 p.134
V 1958-60v04 d139 22671 >1952-54v01p1 p.196
V 1958-60v07p2 d109 21089 >1958-60v13 p.654
V 1958-60v11 d44 12070 >1958-60v13 p.451
V 1958-60v15 d458 65852 >1955-57v21 p.263
V 1961-63v09 d305 43885 >1955-57v10 p.498
V 1961-63v13 d230 46487,46488 >1961-63v14 p.80,86
V 1961-63v14 d153 31375 >1958-60v08 p.641
V 1961-63v24 d239 40386,40387 >1961-63v01 p.670,671
B 1872p2v1 d80 51847
B 1873p1v2 d192 49237
B 1873p1v2 d194 50361,50371,50397,50418
B 1873p1v2 d204 54166,54188
B 1873p1v2 d205 56037
B 1873p1v2 d213 57562
B 1873p1v2 d219 58583
B 1873p1v2 d279 66941,66984
B 1873p1v2 d295 70245,70460,70468,70474,70478,70643
B 1879 d371 76970
B 1906p2 d272 36090
B 1906p2 d393 45648
B 1906p2 d503 54485
B 1932v02 d362 41861
B 1936v04 d605 48626
B 1937v02 d86 14445
B 1937v04 d615 35580
B 1939v01 d98 14385
B 1939v01 d1053 70374
B 1940v01 d287 25923
B 1941v01 d230 22848
B 1941v01 d244 24067
B 1941v01 d377 32904
B 1944v05 d1211 96131
B 1945Berlinv01 d221 45716
B 1945v02 d1 11597
B 1945v03 d878 88146
B 1948v05p1 d399 40646
B 1948v05p2 d21 14747
B 1948v05p2 d47 17669
B 1949v02 d475 57273
B 1949v05 d344 46916
B 1949v07p2 d115 20062
B 1949v07p2 d125 21590
B 1949v07p2 d196 29710
B 1949v07p2 d284 39373
B 1949v07p2 d289 39682,39687
B 1949v07p2 d292 40017
B 1949v07p2 d295 40341
B 1949v07p2 d316 42356
B 1950v05 d619 89727
B 1951v02 d643 82038
B 1951v03p1 d497 84959,84987
B 1951v03p1 d501 85351
B 1951v03p2 d236 44687
B 1951v03p2 d300 52866
B 1951v03p2 d312 55376
B 1951v03p2 d326 57670,57674
B 1951v03p2 d328 57826
B 1951v03p2 d329 57938
B 1951v03p2 d338 58767,58770
B 1951v03p2 d340 58911
B 1951v03p2 d341 59372,59375
B 1951v03p2 d343 59791,59854
B 1951v04p1 d220 47240,47293
B 1951v04p2 d171 29852,29856
B 1951v04p2 d350 55994
B 1951v04p2 d397 61103
B 1951v04p2 d400 61298,61301
B 1951v04p2 d416 63269
B 1951v05 d729 111271
B 1951v06p1 d520 74490,74492
B 1951v06p1 d524 75070
B 1951v06p2 d437 52000
B 1951v06p2 d439 52148,52157
B 1951v06p2 d479 55839
B 1951v06p2 d489 57645
B 1951v06p2 d493 58262
B 1951v06p2 d497 58865
B 1952-54v01p2 d135 33463
B 1952-54v05p2 d186 36541
B 1952-54v05p2 d233 42283
B 1952-54v05p2 d336 59959
B 1952-54v05p2 d354 66137
B 1952-54v05p2 d356 66436
B 1952-54v11p2 d1149 65120
B 1958-60v08 d68 18010
B 1961-63v09 d192 30957
B 1961-63v11 d23 14224
B 1969-76v34 d124 37017
T 1949v07p2 d118 20277,20290,20299,20322,20366
T 1951v03p2 d354 61364
T 1951v07p2 d37 12344
T 1952-54v01p2 d10 11555
T 1952-54v02p2 d362 61889
V 1919Parisv05 d54 35236,35238,35239,35240,35241,35242,35243,35244 >1914-20v02 p.329,331,334,336,337,339,342,359
V 1952-54v06p2 d836 50931 >own d.834
B 1919Parisv05 d46 33124
B 1919Parisv07 d43 54471
B 1919Parisv12 d102 27380
B 1937v02 d86 14446
B 1941v01 d244 24069
B 1943CairoTehran d470 73242,73244
B 1945Berlinv01 d464 78071,78073,78074
B 1945Berlinv01 d517 85330,85418,85439,85507,85516
B 1945v04 d8 10769,10771
B 1945v05 d367 40798,40800
B 1948v05p1 d399 40647
B 1949v02 d254 33684
B 1949v02 d475 57274
B 1949v06 d934 107429
B 1950v06 d448 57555,57557
B 1950v06 d807 103456
B 1951v03p2 d236 44689
B 1951v03p2 d341 59377
B 1951v03p2 d343 59855
B 1951v04p2 d350 55995
B 1951v05 d287 57686,57687,57695,57705,57711,57712,57735
B 1951v06p2 d372 45219
B 1951v06p2 d373 45585,45643
B 1952-54v05p2 d329 58621,58623
B 1952-54v13p1 d365 55501,55502
B 1952-54v13p2 d1210 51246,51248
B 1955-57v21 d88 21249
B 1958-60v08 d367 57891
B 1958-60v10p1 d53 18595,18596
B 1958-60v10p1 d261 46561,46562
B 1958-60v10p1 d271 47231,47232
I 1950-55Intel d209 43728
I 1950-55Intel d213 45336
I 1950-55Intel d223 48705
I 1950-55Intel d229 49828,49848
I 1952-54Guat d1 5098
I 1955-57v10 d1 8343
I 1955-57v10 d6 9122,9140
I 1955-57v10 d9 10266
I 1955-57v10 d13 10797
I 1955-57v10 d21 12722
I 1955-57v10 d282 47775,47778
V 1914-20v01 d279 34049,34050 >own p.569,572
V 1961-63v05 d270 39239 >1961-63v15 p.452
B 1873p1v2 d194 50362,50372,50398,50419
B 1873p1v2 d279 66942
B 1932v02 d362 41862
B 1939v05 d692 53870,53873
B 1943 d631 121595,121599
B 1944v01 d112 25181
B 1944v01 d1010 105736
B 1944v07 d383 40790,40792
B 1945v01 d11 21584
B 1945v01 d187 50505
B 1945v01 d189 51254,51256
B 1945v01 d195 52530,52534,52536
B 1950v01 d150 36457,36462,36464
B 1951v03p2 d300 52867
B 1951v03p2 d312 55377
B 1951v03p2 d326 57671,57675
B 1951v03p2 d328 57827
B 1951v03p2 d329 57939
B 1951v03p2 d338 58768,58771
B 1951v03p2 d340 58912
B 1951v03p2 d341 59373
B 1951v03p2 d343 59792
B 1951v04p2 d171 29853
B 1952-54v11p2 d1149 65123
B 1958-60v08 d367 57893
B 1961-63v09 d192 30958
B 1969-76v34 d124 37019
B 1950v02 d338 50893,50895
T 1952-54v02p2 d370 67265,67269,67275,67282,67287,67292,67298,67303,67313,67320,67329,67334,67341,67346,67360,67366,67371,67375,67381,67387,67393,67398,67409,67414,67420,67426,67431,67436,67444,67449
"""

# links that open a page other than the one they print: volume, document, line, >the right volume p.page
LINK_NUMBERS = r"""
1893 d389 42940 >1891 p.493
1914-20v01 d117 21497 >1915Supp p.162
1914-20v01 d555 52157 >own p.581
1914Supp d406 65213 >own p.263
1915Supp d873 107985 >own p.603
1916Supp d118 45782 >own p.90
1923v01 d145 29673 >own p.255
1928v01 d812 74959 >1928v03 p.412
1936v05 d613 57960 >1917 p.955
1938v02 d191 22606 >1937v02 p.271
1940v05 d1076 63481 >1935v04 p.750
1941v04 d448 44111 >1931-41v02 p.740
1943v01 d544 43748 >1919Parisv09 p.434
1943v01 d591 48820 >1942v03 p.566
1944v01 d381 51452 >own p.622
1944v01 d419 57150 >own p.706
1944v01 d531 72233 >own p.713
1945Berlinv02 d710a-23 38346 >1945Malta p.254
1945v02 d65 20445 >1944v04 p.133
1945v02 d510 81847 >1938v01 p.740
1945v06 d845 90701 >1945v02 p.815
1947v02 d64 23501 >1946v02 p.1466
1947v03 d535a 66179 >1942v02 p.453
1949v02 d107 19739 >1949v09 p.72
1949v06 d341 53607 >1948v05p2 p.1705
1949v06 d341 53609 >1948v05p2 p.1706
1949v06 d342 53726 >1948v05p2 p.1704
1949v06 d347 54118 >1948v05p2 p.1597
1949v07p2 d266 36873 >1945Berlinv02 p.1476
1950v01 d91 25249 >own p.256
1950v04 d713 96260 >1948v04 p.937
1950v04 d731 97850 >1949v05 p.725
1950v06 d112 26758 >own p.211
1951v03p1 d647 107774 >1951v06p2 p.1699
1951v03p1 d649 108676 >1951v06p1 p.332
1951v03p2 d310 55029 >own p.1920
1951v05 d204 46917 >own p.441
1951v05 d431 73604 >own p.780
1951v06p1 d12 15457 >1949v09 p.491
1951v07p1 d782 95628 >own p.1208
1952-54v02p2 d71 24072 >1944v02 p.1029
1952-54v07p2 d546 10260 >1950v04 p.867
1952-54v09p1 d60 27374 >1951v05 p.265
1952-54v09p1 d420 70600 >1951v05 p.1309
1952-54v11p2 d628 14304 >own p.1129
1955-57v16 d581 80141 >1955-57v13 p.605
1955-57v20 d20 12290 >1952-54v02p2 p.1549
1955-57v27 d65 22112 >1952-54v06p2 p.1677
1958-60v08 d463 67352 >1952-54v05p2 p.1294
1958-60v12 d156 29983 >1958-60v13 p.511
"""

# links the two rules on numbers and volumes pick out that are right: the print's number or volume is the slip, or the rule misreads it
LINKS_READ = r"""
1895p1: d500 52337
1912: d1688 137271
1914-20v01: d477 47412
1915Supp: d793 99397
1922v01: d1 17657
1923v01: d5 16994
1928v03: d282 35322
1932v04: d267 29056
1937v03: d742 48227
1940v04: d73 10659
1941v04: d90 16715
1945Berlinv01: d33 30822; d510 82963; d511 83329
1945Berlinv02: d1385 139722
1945v02: d49 17654
1945v08: d270 30067
1948v05p1: d48 10667
1949v03: d583 97340
1950v04: d844 109061
1950v06: d705 87994
1951v02: d808 109850; d859 116504
1951v03p1: d212 45984
1951v03p2: d66 19306
1951v05: d1 14354
1952-54v02p1: d7 9507
1952-54v14p1: d1 10346; d137 25434
1955-57v23p1: d1 6389
1961-63v05: d114 23678
"""

if __name__ == "__main__":
    main()
