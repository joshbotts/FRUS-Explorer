#!/usr/bin/env python3
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Are the search-by-meaning files the app asks for the ones it was built with? (Row L128.)

WHY. The app fetches one file, a shard, for each volume, from a public repository, and keeps it only when its length
and SHA-256 are the ones its bundled manifest lists. `SemanticShardFetcher.defaultBaseURL` names the commit of that
repository it asks at. So a build whose manifest moved while its address didn't refuses every volume that changed, and
its readers can't find them by meaning. Nothing on this Mac can see that: the files are on GitHub.

WHAT IT DOES. It reads the address out of the Swift source and the list out of the bundled manifest, asks for every
file at that address, and compares each with the list. IT FAILS when
  - a file is missing, is another file, or can't be reached;
  - the address names a branch, a tag or part of a commit, any of which can come to mean other files;
  - no tag of that repository points at the commit. GitHub can delete a commit that nothing points at, and then every
    build that names it finds nothing.

WHEN IT PASSES it prints the two lines `SemanticShardFetcherTests` holds. The unit target fails until they are the
build's own, so a release that changes a file can't go by without this having passed.

USAGE
    Scripts/check_semantic_shards.py                 what the app will be sent. Reads every file, 162 MB when this was
                                                     written, and saves none of it
    Scripts/check_semantic_shards.py --folder DIR    the same comparison over a folder of files on this Mac, before
                                                     they are pushed
    Scripts/check_semantic_shards.py --self-test     its own rules, against a small server on this Mac

When to run it: `Planning/New-Volume-Release-Plan.md`, step 13.
Exit status: 0 when every file is right, 1 when one isn't, 2 when the address or the list can't be read.
"""

import argparse
import concurrent.futures
import hashlib
import json
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "FRUSExplorer/Semantic/SemanticShardFetcher.swift"
MANIFEST = ROOT / "FRUSExplorer/Resources/semantic-shards-manifest.json"
IN_SOURCE = re.compile(r'static let defaultBaseURL = URL\(\s*string: "([^"]+)"\)')
ADDRESS = re.compile(r"https://raw\.githubusercontent\.com/(?P<repository>[^/]+/[^/]+)/(?P<commit>[0-9a-f]{40})"
                     r"/generations/(?P<generation>[0-9a-f]{8})/shards")
TRIES = 4


class Unreadable(Exception):
    """An input this can't work from: the address, the manifest or the list of tags."""


def address_parts(address):
    """The repository, commit and generation an address names, or None when it names no whole commit."""
    found = ADDRESS.fullmatch(address)
    return found.groupdict() if found else None


def fingerprint(shards):
    """One digest of every file's name, length and SHA-256. `SemanticShardFetcherTests` computes the same."""
    lines = (f'{s["volumeID"]} {s["bytes"]} {s["sha256"]}\n' for s in sorted(shards, key=lambda s: s["volumeID"]))
    return hashlib.sha256("".join(lines).encode()).hexdigest()


def fetch(url, pause=2.0):
    """A file's bytes. A busy or unreachable server is asked again; a file that isn't there is not."""
    for attempt in range(1, TRIES + 1):
        try:
            with urllib.request.urlopen(url, timeout=60) as answer:
                return answer.read()
        except urllib.error.HTTPError as error:
            if attempt == TRIES or not (error.code == 429 or error.code >= 500):
                raise
            asked = error.headers.get("Retry-After", "")
            wait = float(asked) if asked.isdigit() else pause * attempt
        except (urllib.error.URLError, ConnectionError, TimeoutError):
            if attempt == TRIES:
                raise
            wait = pause * attempt
        time.sleep(wait)


def problem(shard, read):
    """What is wrong with one file, in a line, or None. `read` gives a volume's bytes."""
    volume = shard["volumeID"]
    try:
        found = read(volume)
    except (urllib.error.HTTPError, FileNotFoundError) as error:
        missing = isinstance(error, FileNotFoundError) or error.code == 404
        return f"{volume}: " + ("the file isn't there" if missing else f"the server answered {error.code}")
    except OSError as error:
        return f"{volume}: not reached ({error})"
    if len(found) != shard["bytes"]:
        return f'{volume}: another file, {len(found):,} bytes where the app expects {shard["bytes"]:,}'
    if hashlib.sha256(found).hexdigest() != shard["sha256"]:
        return f"{volume}: another file, of the same length"
    return None


def problems(shards, read, workers=8):
    """Every file's problem, in the list's order, with a line of progress for each hundred read."""
    found = []
    with concurrent.futures.ThreadPoolExecutor(workers) as pool:
        for count, one in enumerate(pool.map(lambda shard: problem(shard, read), shards), 1):
            if one:
                found.append(one)
            if count % 100 == 0:
                print(f"  {count} of {len(shards)} read", file=sys.stderr, flush=True)
    return found


def tags_at(commit, listing):
    """The tags `git ls-remote --tags` lists at a commit. An annotated tag's commit is on its `^{}` line."""
    pairs = (line.split("\t") for line in listing.splitlines() if "\t" in line)
    return sorted({name[len("refs/tags/"):].replace("^{}", "") for sha, name in pairs if sha == commit})


def read_address():
    """The address the app asks at, out of its own source."""
    found = IN_SOURCE.search(SOURCE.read_text(encoding="utf-8"))
    if not found:
        raise Unreadable(f"no defaultBaseURL in {SOURCE.relative_to(ROOT)}")
    return found.group(1)


def read_shards():
    """The files the app accepts, out of its bundled manifest."""
    shards = json.loads(MANIFEST.read_bytes()).get("shards", [])
    if not shards:
        raise Unreadable(f"{MANIFEST.relative_to(ROOT)} lists no file")
    return shards


def check_folder(folder):
    """The comparison over a folder on this Mac. A file the list doesn't name is a problem here too."""
    shards = read_shards()
    found = problems(shards, lambda volume: (folder / f"{volume}.vec").read_bytes())
    listed = {f'{shard["volumeID"]}.vec' for shard in shards}
    found += [f"{path.name}: not on the app's list" for path in sorted(folder.glob("*.vec")) if path.name not in listed]
    return report(found, len(shards), f"in {folder}")


def check_address():
    """The comparison at the address the app names."""
    address, shards = read_address(), read_shards()
    parts = address_parts(address)
    if not parts:
        print(f"FAIL: the address names no whole commit, so what it means can change:\n  {address}")
        return 1
    repository, commit = parts["repository"], parts["commit"]
    listed = subprocess.run(["git", "ls-remote", "--tags", f"https://github.com/{repository}"],
                            capture_output=True, text=True, check=False)
    if listed.returncode != 0:
        raise Unreadable(f"the tags of {repository} can't be read: {listed.stderr.strip()}")
    tags = tags_at(commit, listed.stdout)
    size = sum(shard["bytes"] for shard in shards) / 1e6
    print(f"Reading {len(shards)} files, {size:,.0f} MB, from {repository} at {commit[:12]}. Nothing is saved.", flush=True)
    found = problems(shards, lambda volume: fetch(f"{address}/{volume}.vec"))
    if not tags:
        found.append(f"no tag of {repository} points at {commit}, and GitHub can delete a commit nothing points at")
    status = report(found, len(shards), f"at {commit[:12]}, which " + (f"the tag {tags[0]} keeps" if tags else "no tag keeps"))
    if status == 0:
        print(f"""
For SemanticShardFetcherTests:
    static let checkedCommit = "{commit}"
    static let checkedFiles = "{fingerprint(shards)}\"""")
    return status


def report(found, count, where):
    """Prints the outcome, and gives the exit status."""
    for line in found[:40]:
        print(f"  {line}")
    if len(found) > 40:
        print(f"  and {len(found) - 40} more")
    if found:
        print(f"FAIL: {len(found)} problem(s) over {count} files {where}")
        return 1
    print(f"PASS: all {count} files are the ones the app lists, {where}")
    return 0


def self_test():
    """Each rule against a case that breaks it, over a server on this Mac that holds three small files."""
    import http.server
    import tempfile
    import threading

    files = {"frus1861": b"a" * 700, "frus1862": b"b" * 900, "frus1863": b"c" * 900}
    shards = [{"volumeID": v, "bytes": len(b), "sha256": hashlib.sha256(b).hexdigest()} for v, b in files.items()]
    served, busy, failures = dict(files), {}, []

    class Handler(http.server.BaseHTTPRequestHandler):
        """Answers from `served`, after as many refusals as `busy` gives a volume."""

        def do_GET(self):  # noqa: N802, the base class's name
            volume = self.path.rsplit("/", 1)[-1].replace(".vec", "")
            refusals, code = busy.get(volume, (0, 503))
            body = served.get(volume)
            if refusals:
                busy[volume] = (refusals - 1, code)
            status = code if refusals else 200 if body is not None else 404
            self.send_response(status)
            self.send_header("Content-Length", str(len(body)) if status == 200 else "0")
            self.end_headers()
            if status == 200:
                self.wfile.write(body)

        def log_message(self, *_):
            """Nothing is logged."""

    def expect(name, found, wanted):
        if found != wanted:
            failures.append(f"{name}: {found!r}, expected {wanted!r}")

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()

    def run():
        return problems(shards, lambda volume: fetch(f"http://127.0.0.1:{server.server_port}/{volume}.vec", pause=0.01))

    expect("the right files", run(), [])
    del served["frus1862"]
    expect("a missing file", run(), ["frus1862: the file isn't there"])
    served["frus1862"] = b"B" + files["frus1862"][1:]
    expect("a changed file of the same length", run(), ["frus1862: another file, of the same length"])
    served["frus1862"] = files["frus1862"] + b"b"
    expect("a longer file", run(), ["frus1862: another file, 901 bytes where the app expects 900"])
    served["frus1862"] = files["frus1862"]
    busy["frus1861"], busy["frus1863"] = (2, 503), (1, 429)
    expect("a server that is busy at first", run(), [])
    busy["frus1861"] = (TRIES, 503)
    expect("a server that stays busy", run(), ["frus1861: the server answered 503"])
    busy.clear()
    server.shutdown()
    server.server_close()
    unreached = run()
    expect("a server that is gone", (len(unreached), all("not reached" in line for line in unreached)), (3, True))

    with tempfile.TemporaryDirectory() as folder:
        place = pathlib.Path(folder)
        for volume, body in files.items():
            (place / f"{volume}.vec").write_bytes(body)
        read = lambda volume: (place / f"{volume}.vec").read_bytes()  # noqa: E731
        expect("a folder of the right files", problems(shards, read), [])
        (place / "frus1863.vec").unlink()
        expect("a folder with one missing", problems(shards, read), ["frus1863: the file isn't there"])

    commit = "9be645e9c0d6c5beb6aef998416fd3304de52761"
    start, end = "https://raw.githubusercontent.com/joshbotts/frus-semantic-vectors/", "/generations/89481b18/shards"
    expect("a whole commit", address_parts(start + commit + end),
           {"repository": "joshbotts/frus-semantic-vectors", "commit": commit, "generation": "89481b18"})
    for name in ("main", "encoder-2", "refs/heads/main", "refs/tags/encoder-2", "HEAD", commit[:7], commit[:39], commit + "0", commit.upper()):
        expect(f"an address at {name}", address_parts(start + name + end), None)
    expect("the older files' folder", address_parts(start + commit + "/shards"), None)

    branch, tag = f"{commit}\trefs/heads/main\n", f"{commit}\trefs/tags/encoder-2\n"
    other = "fb33b4f11e3f8669d152ccc4e8c39f806bbe31b4\trefs/tags/encoder-1\n"
    expect("a tag at the commit", tags_at(commit, other + tag), ["encoder-2"])
    expect("tags at other commits alone", tags_at(commit, other), [])
    expect("an annotated tag", tags_at(commit, other + f"{'0' * 40}\trefs/tags/v2\n{commit}\trefs/tags/v2^{{}}\n"), ["v2"])
    assert "refs/heads" not in "".join(tags_at(commit, branch + tag))

    expect("the fingerprint's order", fingerprint(shards), fingerprint(list(reversed(shards))))
    moved = [dict(shards[0], sha256="0" * 64)] + shards[1:]
    expect("the fingerprint of a changed list", fingerprint(moved) == fingerprint(shards), False)
    expect("the address in the app's source", address_parts(read_address()) is not None, True)

    for line in failures:
        print(f"  {line}")
    print(f"SELF-TEST {'FAILED' if failures else 'PASSED'}")
    return 1 if failures else 0


def main():
    """Reads the command line and runs one of the three."""
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    what = parser.add_mutually_exclusive_group()
    what.add_argument("--folder", type=pathlib.Path, metavar="DIR", help="compare the files in a folder on this Mac")
    what.add_argument("--self-test", action="store_true", help="check this script's own rules, without the network")
    options = parser.parse_args()
    try:
        if options.self_test:
            return self_test()
        return check_folder(options.folder.expanduser()) if options.folder else check_address()
    except (Unreadable, OSError, ValueError) as error:
        print(f"STOPPED: {error}")
        return 2


if __name__ == "__main__":
    sys.exit(main())
