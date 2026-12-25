# The census of visible text

What a reader sees on the main paths' screens: the first run, Search, the reader and Collections. Each file is one
path on one device, a stop at a time, and at each stop every element on the screen that has text of its own, in the
order the accessibility tree gives it, which is the order VoiceOver reads.

It is the other half of the screens' proofs. A sentence the app builds from counts and states is a function in
FRUSCoreKit, and [`Proofs/Screens/`](../Proofs/Screens/) shows it under a fixed host, with its keys. Everything else
a screen shows, its titles, buttons and menus and the sentences a view still builds, is read here off the screen. The
copy strategy (`Planning/App-Copy-Strategy-2026-12-04.md`, §3.2) set out the two; row Copy-6m of the plan of record
from 2026-12-05 made both.

## Once a release

A UI run is a heavy job, so the census is taken once a release, after the release's copy rows, and not for each pull
request. Each release's census is a folder of its own, named for the release, so that two releases compare file by
file:

```bash
git diff --no-index Docs/EditableContent/Census/1.1 Docs/EditableContent/Census/1.2
```

| Folder | Taken | At | Devices |
| --- | --- | --- | --- |
| [1.1/](1.1/) | 2026-12 (row Copy-6m; Search's two records retaken by row L122; all eight retaken by 1.1's copy pass after the owner's wordings, in its landing run, 04:49 to 05:03 UTC on 2026-12-10, which the Mac's clock put on December 9 and 10: each file's header gives its own day) | each file's header | iPhone 17, iOS 27.0; iPad Pro 13-inch (M5), iOS 27.2 |
| [1.1.1/](1.1.1/) | 2026-12-24 (row R14, the last of 1866's checks, on the code that 1867 is built from) | each file's header | iPhone 17, iOS 27.0; iPad Pro 13-inch (M5), iOS 27.2 |

## What it is, and what it is not

- **A record, not a gate.** The suite fails only when a path reaches no stop at all. A stop it cannot reach is
  written as *Not reached*, with the reason, and the rest of the path goes on.
- **No keys.** A screen's text comes from many places, the system's among them (a search field's *Cancel*, a
  sheet's *Done*), so the census quotes text and names no key. Find a string's key by searching the source for its
  text, or in the area's file one folder up.
- **Not a proof.** The copy scans count a string as placed when a proof names its key; nothing here counts.
- **What the app drew, under the fixture the suite seeds.** Search and the reader read the bulk fixture volume, the
  search is for *quillwort*, and Collections opens the seeded project's collections. Counts are the fixture's, but for
  a count of what the device has indexed, which is whatever the simulator holds: at 1.1's run, 1 volume on the
  iPhone 17 and 29 on the iPad, and at 1.1.1's, 2 on each.
- **What fits in the window.** A list gives only the rows on the screen or near it. 1.1's iPad records were taken with
  the app's window 899 points wide, where the *Concordance* is a table with low rows, and all 25 lines of the page fit.
  1.1.1's were taken with the window filling the screen, 1,032 points, where it's a list, and 17 lines fit. 1.1's own
  build gives the same 17 there.

## How to take it

`ScreenTextCensusTests` (in `FRUSExplorerUITests/`) walks the paths. Its entry in
`Planning/UI-Test-Destinations-Runbook.md` gives the devices and the commands; read it before a run. Let the app's
window fill the iPad's screen, and don't start on a simulator erased a moment ago: for its first minutes Apple's word
analyzer doesn't answer, and *Collocates* holds only *Reading the words around your matches…*. The simulator cannot
write to the repository, so each test attaches its record to the result bundle, kept whether it passes or not, and the
run exports the attachments here:

```bash
xcrun xcresulttool export attachments --path <the run's .xcresult> --output-path <a scratch folder>
```

The export names each file by an identifier and lists its name in `manifest.json`, as *suggestedHumanReadableName*,
with `_0_` and an identifier added before `.md`. Copy each record under that name, without the addition, into the
release's folder: `Search on iPhone 17.md`, and so on, four paths a device.
