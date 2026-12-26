# Updating the app's data between releases: an assessment, 2026-12-26

**What this is.** The owner's question of 2026-12-26: can the app check GitHub for newer bundled data and vectors, and take them in between its own releases? The main aim is that the Office of the Historian's new volumes and documents reach readers without waiting for App Review. The other two are corrections to bundled data, and new findings from NARA's catalog. Based on `v2` at `1f224be9` (1.1.1, build 1867, index version 81).

**How.** The code and the release plan (`New-Volume-Release-Plan.md`) were read, and every figure here was measured or is cited (§8). **No app was built or run.** The session's container has no Xcode and no Swift toolchain, so nothing here has been tried on a device.

## 1. In brief

- **It can be done, and Apple's rules allow it.** The rule is about code, and these files are data. The app already downloads volumes, match files and a search model from GitHub, and Apple has approved two versions that do.
- **App Review is the smaller part of the wait.** Apple approved 1.0 and 1.1 in about a day each. The release plan gives the work before that two and a half days, and a day and a half of it is making and reading the data, which every route needs.
- **The main aim needs less than a data update.** A chapter added to a volume the app offers already reaches readers on the day, once they update the volume from *Check for Corrections*. Only a wholly new volume doesn't, because the app lists only the volumes it was built with. It could list a new one from the volume's own header, with nothing published by us (§3).
- **Data packs would bring the rest sooner** (§4): search by meaning, the maps, subjects and counts, about two days ahead of an app release. They are a larger build, with a cost at every release.
- **For corrections and NARA, packs would have helped little so far.** Of the 62 changes to bundled data since September 5, 10 needed no change to the app's code. There have been 16 since 1.0 was submitted, and every one changed the code too (§5).
- **Recommended:** build §3 in the version after 1.1.1. Decide on packs once an Office release has gone out that way. If they are built, start with the files that stand alone, and leave the vectors and maps for last.
- **Both change decisions already made:** D-1, and decision 849 (§7).

## 2. Where the time goes

| Step | Time today | With a data pack |
|---|---|---|
| The Office's files taken in: 25 files made again, read and tested (R15) | about 1½ days | the same |
| The final build and its checks (R16) | about 1 day | the pack signed and published, and one device check |
| App Review | about 1 day, both times. Apple's own figure is 90% within 48 hours | none |
| Readers get it | when they update the app | at their next launch |

The three volumes published since the Office began to date them inside the file (August 2025) show what that means. The app wasn't public then, so these are the release plan's times laid over the real dates. A pack's 2 days are an estimate: the day and a half above, then the publishing and the check.

| Volume | File landed | The Office's day | App release, 3 to 5 days after the file | Data pack, about 2 days after | Listed from its header (§3) |
|---|---|---|---|---|---|
| `frus1977-80v27` | Aug 21, 2025 | Aug 22 | 2 to 4 days late | 1 day late | on the day |
| `frus1989-92v31` | Sep 28, 2025 | Sep 30 | 1 to 3 days late | on the day | on the day |
| `frus1981-88v16` | Sep 9, 2026 | Sep 18 | on the day | on the day | on the day |

## 3. First: a new volume on the Office's own day

**Today.** The app reads GitHub's list of volumes at each launch, and finds a new one there (`ManifestDiffResult.newlyAvailable`). No screen shows it, since every screen that lists volumes starts from the ones the app was built with.

**The change.** For each new volume, the app reads the top of its file, where the header gives the title, the editors, the dates, the tags and the day of publication. From that day on, the volume is listed and downloaded like any other. Most of the parts exist:
- `TEIHeaderKit` reads the header, and `LocalVolumeCatalog.entry` already makes a catalogue entry from one, for a side-loaded file.
- `TEIHeaderFetcher` reads a file only as far as its header's end. It belongs to the manifest generator, and would move into the shared code.

**The date holds.** Files land before the Office's day, by nine days for vol. XVI, so the app must wait for the day. All three volumes above named theirs from the first commit, within the first 7,300 bytes of the file. None would have shown early. A file that gives no day isn't shown.

**What a reader gets that day:** everything the app works out on the device, which is reading, search by word, citations, notes, collections, exports and Source Explorer. **What waits for the app's update:** search by meaning, the maps, subjects, links to the people register, and the volume's part in the series' counts. A side-loaded volume is in that state now, so the app's screens already allow for it.

It also answers the question the plan of record keeps open (§3, *A reader who holds the whole series*). That reader can take the new volume, and their exports can claim the whole series again.

**What it must get right:**
- **Keep what it learned on the device, and load it first.** At launch, files on disk are matched against the catalogue before GitHub's list is read (`ManifestStore.refreshLocalEntries`). Without a saved entry, the second launch would take the volume for a side-loaded one, and its citations would lose their link.
- **Citation Lookup reads the bundled list alone** (`citableEntries`), so it needs the added volumes too.
- **Index the volume once more when the app's own data first covers it.** Its references to printed pages of other volumes are settled from the bundled page map while it is indexed, and nothing goes back to them.
- **Say on the volume's page what isn't there yet.**
- **A file the app misreads would reach readers before anyone here had read it.** Corrections do already. Of the last five changes taken from the Office, one needed a fix to the parser (R10c), and vol. XVI a change to how its header is read.

**Size, as an estimate:** one or two pull requests, in `ManifestStore`, the shared diff, one volume page and its words. No index version and no iCloud change.

**Readers on 1.0, 1.1 and 1.1.1 get neither this nor packs.** They can side-load the new volume's file on the day, and the website's Support page could say how.

## 4. Then, if wanted: data packs

**One rule makes it safe: a pack is the whole set of data files, as one commit made them, and a device downloads only the ones that differ.** Files that must agree then always do. The archival files share record numbers, for example, and the map refuses vectors that don't match it.

**How it would work:**
1. **A small signed list on GitHub** gives the pack's number, the build it is for, and each file's address, size and SHA-256.
2. **The app reads it at most once a day,** and from *Keeping Current*. It downloads the files that differ into a folder of their own, and checks each one.
3. **The pack takes effect at the next launch,** before anything reads the data. Nothing changes under a reader's hands.
4. **The app goes back to its bundled files** if it fails to start twice on a pack, if a newer pack says so, or once an app update brings data as new.

**Why the app suits it.** Only 47 lines, in 39 app files, look a data file up in the bundle, and each could ask one function instead. The shared kit is handed its files and never reads the bundle, so it hardly changes. Which set of files to use would be settled once, as the app starts, so nothing has to reload while it runs.

**What each group needs:**

| Files | Compressed | In a pack |
|---|---|---|
| Catalogue, tags, *What's New* (3) | 0.1 MB | Yes |
| Archival chain, from NARA and the volumes' source notes (8) | 1.1 MB | Yes |
| NARA alone: library catalog, scans, hand-made matches (6) | 0.5 MB | Yes |
| Cross-references and annotations (4) | 0.4 MB | Yes. The page map reaches only volumes indexed after it, as in an app release |
| Word clouds (4) | 1.4 MB | Yes, while the word lists stand |
| Series dashboards (3) | under 0.1 MB | Yes |
| The Office's subjects and people (4) | 2.4 MB | Yes. Subjects apply themselves when the file's date moves. People don't: `consolidatePersonRollupIfNeeded` checks a number in the code, so it needs the file's date as well |
| Search by meaning and the maps (9), with each volume's match file | 22.8 MB | Possible, and the most work. The match files' address is compiled in (`SemanticShardFetcher.defaultBaseURL`), so the pack must name it. Every pack that moves the vectors redraws the map and renames its regions |
| Labels, word lists, settings (6) | under 0.1 MB | Label text only. The decimal codes are read while a volume is indexed |

**What still needs an app release:** a new index version, a change to a rule the app and the tools share, a new file format, new word lists, and a new search model.

**Download size.** An Office release that remakes all 25 files comes to 25.5 MB, and 19.3 MB of that is one vector table that barely changes. When 47 documents were restored in October, 159 of its rows were new, 10 KB in all. Sending only the new rows brings the pack to about 6 MB, and a pack without the vectors and maps is 2.6 MB.

**What makes it trustworthy:**
- **A signature, from a key that isn't on GitHub.** Today the data is trusted because it ships inside a signed app, and the match files because their hashes do. A pack would move that trust to whoever can write to the repository.
- **TestFlight builds read each pack first,** since a bad one would otherwise reach every reader in a day, with no review.
- **Exports and About name the data's edition.** The app's version would no longer say which data a figure came from. Exports already give the day each file was counted.

**What it costs from then on:**
- **The data is made twice.** The pack comes from the released version's code, and the next version's own files from `v2`'s. Each run is about an hour of the Mac's time, and what differs has to be read.
- **One released version is served at a time.** Older ones keep the data they shipped with.
- **There is a key to keep,** and readers on one version can hold different data.

**Size, as an estimate:** four or five pull requests without the vectors and maps, and about two more with them, then a rehearsal on a device.

## 5. Corrections and NARA, by the record

Counted from `v2`'s history since September 5. "Code" means any changed line of the app or its kits that isn't a comment.

| Changes to bundled data | All | With no code |
|---|---|---|
| Since September 5 | 62 | 10 |
| Since 1.0 was submitted (November 20) | 16 | 0 |
| That took in changes from the Office | 5 | 3 |
| That touched a NARA file | 8 | 0 |

- **24 of the 62 moved an index or people version,** so their data and code had to ship together. Some of the others might have been split, and the count can't say which.
- **The ten include real corrections.** One withdrew a set of 3,769 Wikidata links after about 1,600 proved to name someone else, and one mended 49 damaged labels.
- **A fresh NARA harvest under unchanged rules would suit a pack well.** Every file that comes from NARA alone or through the archival chain is 1.6 MB compressed. There hasn't been one since September: every change to a NARA file came with code.

So this need is real but hasn't been common. It may grow as the code settles.

## 6. Apple's rules, and where the files would live

- **Guideline 2.5.2** bars downloading "code which introduces or changes features or functionality of the app". JSON and tables of numbers are not code.
- **Guideline 2.4.5(iv), for the Mac App Store,** also names "resources to add functionality", or that significantly change the app from what was reviewed. A pack that only refreshes what the app shows does neither, and should be kept to that. The review notes already list what the app downloads, and would gain a line.
- **Apple's own hosted asset packs don't help.** They must pass App Review before readers get them, and they serve only TestFlight and the App Store.
- **GitHub can carry it.** Its raw host compressed a 66 KB file to 27 KB on the way. It gives no figure for its limit on readers who aren't signed in, and tightened that limit in May 2025, so the app should ask once a day for one small file. It shouldn't use GitHub's API, whose 60 requests an hour the list of volumes already draws on. The vector table belongs in a release, where GitHub sets no limit on bandwidth.

Read on 2026-12-26: [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), [review times](https://developer.apple.com/distribute/app-review), [Apple-hosted asset packs](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-apple-hosted-asset-packs), [GitHub's limits](https://github.blog/changelog/2025-05-08-updated-rate-limits-for-unauthenticated-requests/), [GitHub releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases).

## 7. For the owner to decide

1. **May the app list a new volume before its own update?** D-1 (2026-09-02) left that gap silent, because a volume with nothing derived from it would be handed to readers. Decision 849 kept the app's notices to its updates, which also meant that it asked GitHub for nothing new and the Privacy Policy stood. *Recommended: yes, from the Office's day.* The policy's line on volumes would gain a clause, since the app would read the top of a file before the reader asks for it.
2. **Does the app announce it, or only list it?** *Recommended: announce it,* in the row L133 built beside *Continue reading*, which already has words for a new volume.
3. **Packs: now, later or never?** *Recommended: later,* once a release with §3 has met an Office publication. If readers then miss search by meaning and the maps for those days, packs are worth their cost.

**When it matters.** By the Office's own files, the next publication is a chapter of vol. XVI, which readers will get on the day without any of this. The next new volumes are `frus1977-80v14` and `frus1981-88v28`, both marked 2027. §3 should be out before them. The Office's pace says any week, so sooner is safer.

## 8. What was checked

- **The code,** at `1f224be9`: the catalogue and its live diff, side-loading, the 47 bundle lookups (all listed, and about a dozen of the loaders read whole), the match files' fetcher and store, the vectors' and maps' loaders and refusals, the indexer's uses of bundled files, and the launch order.
- **The bundle:** 47 files, 57.3 MB, 28.8 MB compressed (zlib, level 6).
- **Vector rows:** the table before and after `f23092ec` (47 documents restored) and `47147b47` (vol. XVI), compared 64 bytes at a time. The second had 959 new rows, 61 KB.
- **The headers:** the three volumes' files at each commit from landing on, in the Office's repository (`e008aee`, `2c1e1e1`, `6523911` and those after). Three is a small sample. Before August 2025 the Office kept these dates in other files.
- **The Office's `master`** stood at `e971439`, the commit the app's data was made from, so nothing is waiting to be taken in.
- **Not checked:** how the app behaves with a new volume listed, how long a launch takes with a pack in place, how fast readers take app updates, and what App Review would say. The times in §2 are the release plan's, from its rehearsal of 2026-12-13, but for App Review's.
