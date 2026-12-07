#!/usr/bin/env python3
"""Measure the voice guide's `paths:` globs against the files that hold user-facing strings.

Usage: guide_paths.py [REV]   (from the repository's root; default: the work tree, else a commit)

Read-only. Reads the globs from `.claude/rules/copy.md`'s frontmatter, and the files from `git ls-files`
(or `git ls-tree` at REV). For each glob it prints the files it matches and, for Swift, how many of them
hold a user-facing string. A Swift file holds one when, after its comments are taken out, it has
`String(localized:`, `LocalizedStringResource(`, `LocalizedStringKey(` or `defaultValue:`, or a SwiftUI
initialiser or modifier given a string literal that is not pure interpolation (`Text("…")`,
`.help("…")` and the like). Then:

- the Swift files outside the globs that hold one, by top-level folder;
- any match that is a test, a generator, a tool, a script, a Planning file or one of EditableContent's
  dated snapshots, which the globs must not reach;
- two narrower sets for comparison: the copy strategy's §3.1 proposal, and 36 name patterns.

A glob follows Claude Code's rules files: `**/` is zero or more folders, `**` any path, and `*` any
run of characters but `/`. Written for Copy-2 (the plan of record's decision 588), 2026-12-07.
"""
import collections, re, subprocess, sys

REV = sys.argv[1] if len(sys.argv) > 1 else None
GUIDE = ".claude/rules/copy.md"


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def read(path):
    if REV:
        return git("show", f"{REV}:{path}")
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def glob_rx(glob):
    out, i = "", 0
    while i < len(glob):
        if glob.startswith("**/", i):
            out, i = out + "(?:[^/]+/)*", i + 3
        elif glob.startswith("**", i):
            out, i = out + ".*", i + 2
        elif glob[i] == "*":
            out, i = out + "[^/]*", i + 1
        else:
            out, i = out + re.escape(glob[i]), i + 1
    return re.compile(out + r"\Z")


LOCALIZED = re.compile(r"String\(localized:|LocalizedStringResource\(|LocalizedStringKey\(|defaultValue:")
LITERAL = re.compile(
    r'\b(Text|Label|Button|Toggle|Picker|Section|TextField|SecureField|Menu|Link|LabeledContent|'
    r'ContentUnavailableView|Stepper|DatePicker|GroupBox|DisclosureGroup|Tab)\(\s*"(?!\\\()'
    r'|\.(navigationTitle|help|alert|confirmationDialog|accessibilityLabel|accessibilityHint|'
    r'accessibilityValue|badge|searchable|navigationSubtitle)\(\s*"(?!\\\()')


def without_comments(text):
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    lines = []
    for line in text.split("\n"):
        code = line.split("//")[0]
        # Keep a line whose `//` may sit inside a string literal; drop a comment line or a trailing comment.
        lines.append(line if '"' in code and not line.strip().startswith("//") else code)
    return "\n".join(lines)


def holds_a_string(path):
    code = without_comments(read(path))
    return bool(LOCALIZED.search(code) or LITERAL.search(code))


front = read(GUIDE).split("---")[1]
globs = re.findall(r'^\s*-\s*"([^"]+)"', front, flags=re.M)
files = [f for f in (git("ls-tree", "-r", "--name-only", REV) if REV else git("ls-files")).split("\n") if f]
swift = [f for f in files if f.endswith(".swift")]
holding = {f for f in swift if holds_a_string(f)}

print(f"{GUIDE}: {len(globs)} globs, at {REV or 'the work tree'}")
matched = set()
for glob in globs:
    rx = glob_rx(glob)
    hits = [f for f in files if rx.match(f)]
    matched |= set(hits)
    s = [f for f in hits if f.endswith(".swift")]
    h = sum(f in holding for f in s)
    tail = f"; {h} {'holds' if h == 1 else 'hold'} a user-facing string and {len(s) - h} {'holds' if len(s) - h == 1 else 'hold'} none" if s else ""
    print(f"  {glob}: {len(hits)} file{'' if len(hits) == 1 else 's'}{tail}")
inside = [f for f in matched if f.endswith(".swift")]
print(f"  in all: {len(matched)} files; {len(inside)} Swift, {sum(f in holding for f in inside)} of them holding one")

outside = sorted(f for f in holding if f not in matched)
print(f"Swift files outside the globs that hold one: {len(outside)}: "
      f"{dict(collections.Counter(f.split('/')[0] for f in outside))}")
astray = sorted(f for f in matched if re.match(r"(FRUSExplorerTests|FRUSExplorerUITests|Planning|tools|Scripts)/", f)
                or "Generator" in f.split("/")[0] or f.startswith("Docs/EditableContent/History/"))
print(f"Matches that are tests, generators, tools, scripts, Planning or snapshots: {astray or 'none'}")

area = [f for f in inside]
folders = collections.defaultdict(lambda: [0, 0])
for f in area:
    key = "/".join(f.split("/")[:2]) if f.count("/") >= 2 else f.split("/")[0]
    folders[key][0] += 1
    folders[key][1] += f in holding
both = sum(1 for n, h in folders.values() if 0 < h < n)
print(f"Folders of the matched Swift: {len(folders)}; {both} hold both kinds, "
      f"{sum(1 for n, h in folders.values() if h == n)} hold a string in every file, "
      f"{sum(1 for n, h in folders.values() if h == 0)} in none")

NAMES_APP = ("View", "Sheet", "Pane", "Panel", "Popover", "Commands", "Window", "Row", "Section", "Bar", "Card",
             "Menu", "Inspector", "Tips", "Onboarding", "Settings", "Alert", "Copy", "Export", "Picker", "Editor",
             "List")
NAMES_KIT = ("Copy", "Export", "Provenance", "Statement", "Caption", "Display", "Axes", "Axis", "Lens", "Signature",
             "Layering", "Classifier", "Blocks", "Appendix")
narrower = {
    "the copy strategy's §3.1 (view files by name; the kit's copy, export and provenance files)": [
        "FRUSExplorer/**/*View*.swift", "FRUSCoreKit/**/*Copy*.swift", "FRUSCoreKit/**/*Export*.swift",
        "FRUSCoreKit/Provenance/**"],
    "36 name patterns": [f"FRUSExplorer/**/*{n}*.swift" for n in NAMES_APP]
                        + [f"FRUSCoreKit/**/*{n}*.swift" for n in NAMES_KIT],
}
want = {f for f in area if f in holding}
for name, gl in narrower.items():
    rxs = [glob_rx(g) for g in gl]
    hit = {f for f in area if any(r.match(f) for r in rxs)}
    print(f"For comparison, {name}: {len(gl)} globs match {len(hit)} of these Swift files, "
          f"{len(hit & want)} holding a string; they miss {len(want - hit)} of the {len(want)}")
