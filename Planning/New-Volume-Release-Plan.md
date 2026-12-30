# New Volume Release — the ingestion plan

**Status:** live plan, written 2026-09-01 against the tree at `6d6aeb5` (after build 44).
Written in advance of the Office of the Historian's next release, which they intend before the
end of 2026. Every claim below about the current tree was verified by reading the code named
beside it; every number carried over from a shipped artifact is cited to `CLAUDE.md` or to the
artifact's own provenance block and is marked where it is an estimate rather than a measurement.

**Refreshed 2026-10-01** against `v2` `dc17d945`, after this plan's first use (vol. XVI, build 47;
the run is recorded in `Completed/Release-frus1981-88v16.md`): the inventory counts in §3, the
version and line references in §3 and §9, the test-target count in §8, and Phase D and Phase F of
§10, which now cover a **corrected** volume and the build-bump steps the README, the TestFlight
notes and the encoder's debug symbols add. Where a passage below still says 552, it is describing
the tree this plan was written against. The line references that refresh rewrote, and step 12's
#1439 note, were read again at `v2` `1d6fc032` on 2026-10-02, after lanes HYG and READ had merged.

**Used for a corrected volume on 2026-10-10**, the first time: upstream restored Documents 900–946
to `frus1952-54v09p1` (HistoryAtState/frus pull request #471), and `frus1902app1`'s two phantom
rows went with it. That day's session entry in `DEVELOPMENT-PLAN.md` is the record of the run. It
added three things here: step D-c0 and the two notes under D-c1 and D-c3 in §10, and the measured
cost of a relayout at the end of §4.5. Step 13a and §4.4's last paragraph followed the same day,
when the shards repository's own README and manifest were brought up to date.

**Rehearsed and refreshed 2026-11-26** by row L28 of the plan of record from 2026-11-25 (decision
182), at `v2` `bbe6686c` (index version 76), before the Office's next release: Phase A, Phase B's
keyless path, Phase C and step 11 ran against the corpus as shipped, and §10a accounts for every
file they wrote. What the run found, and the row's brief, brought these up to date: §3's inventory
(41 files; `cited-page-map.json` named), §4.5's commands (every path named), Phase A's steps
(the manifest generator's silent drop; no token needed), steps 6, 7 and 11, Phase F's steps 18
to 20c (an update's version page, *What's New*, the website's figures and the documents that state
them), §8's CI, D-1's line for decision 148 in §11, and §12's costs, measured.

**Used for a corrected volume again on 2026-12-05**, by row R10c of the plan of record from
2026-12-05 (its decision 507): `HistoryAtState/frus#477` (`e971439bc`) removed seven non-document
wrappers from `frus1917-72PubDip`'s back matter and respelt its Acknowledgements' `subtype`. D-c0
found its 44 documents unchanged, text for text, so D-c1 to D-c4 did not apply. Of the files the
change reaches, `manifest.json` and `volume-annotations-index.json` moved, and the edge pair did
not. The new spelling was one the parser did not promote, which D-c0 cannot see: a parse of the
volume alone, old against new, found it, and the kit was fixed in the same row (decision 513). It
added the note under D-c0. That day's R10c entry in `DEVELOPMENT-PLAN.md` and R10c's record in the
plan of record are the record of the run.

**Used for a corrected volume a third time on 2026-12-06**, by row R10d of the plan of record from
2026-12-05: `HistoryAtState/frus#479` gave 16 front- and back-matter divisions in 15 volumes their
volume's date range. D-c0 found the 15 volumes' 5,007 documents unchanged, text for text, and a
parse of the 15, old against new, moved nothing but each volume's record of its file. The row
landed with `#479` still open (the owner's answer 362): `manifest.json`'s 15 sizes, the one bundled
change, follow from its merge commit. It added the second note under D-c0.
That day's R10d entry in `DEVELOPMENT-PLAN.md` and R10d's record in the plan of record are the
record of the run.

**Refreshed and rehearsed again 2026-12-13**, by row L128 of the plan of record from 2026-12-12, at
`v2` `914354a5` (index version 78), for 1.1.1, which the owner times for the Office's next
publication:
- **Every step names today's code.** It names the declaration and no longer the line: most of the
  line numbers written here in October had moved by this refresh.
- **§10b is new:** the path for documents added to a published volume, path A. It was spread over §4,
  §10 and §13 as a kind of correction. §10's steps are path B's, a new volume.
- **§10c rehearses path A with a known answer:** the Venezuela chapter of `frus1981-88v16` taken out
  and put back, every file compared with the one the app ships, and each step timed.
- **It also corrects** what a newly published file changes in a version already out (§1), the
  harvest's command line and the setting that skips its guard (§4.2), what an earlier version does
  with a volume whose shard was replaced (D-c3), and the tests a release moves (§8).
- **The app asks for its shards at one commit since this row** (the owner's answer 570), so a new
  file is pushed before the build, and release day has no order to keep (§4.4, step 13).

**Changed 2026-12-29 by row L205** of the plan of record from 2026-12-26 (the owner's answer 933, "List
and announce it"): from the version after 1.1.1 on, the app lists a new volume by itself on the
Office's own day, and says so in Browse. So D-1 no longer stands (§11), §1 is written again, Phase A
begins with a step 0 on the day the file lands, and A12 says who is told of a new volume twice (nobody).

**And by row L211 the same day** (the owner's answer 994, "Yes, in this version"): the app tells its
readers of a chapter added to a volume that comes out in parts, from the chapter's own day, and offers
the update. So §1 says how, path A begins with a step of its own on the day the file lands (A0), the
manifest gives those volumes' chapters (A4), and §8 names the test that says so.

**What this document is for.** When OH publishes a volume, the work is not "add a row to the
manifest". It is a **release**: 45 bundled data resources, 56.7 MB of them (56,674,649 bytes,
counted 2026-12-13; 36 when this was written — `accession-series-index.json`,
`subject-numeric-labels.json`, `keyness-baseline-printed.json`, `cited-page-map.json`,
`volume-annotations-index.json` and the series maps' four have joined), of which 25 are derived
from the corpus and rebuilt every release; one neural harvest, on the M5 MacBook Air since
2026-10-15 and on the owner's second Mac before it; two Python layout stages (the semantic map's, and since #2119 the series maps', whose run the
app's bundle now carries); a shard published to a *different repository*; a set of artifact-pinned
tests that will fail by design; and — when this was written — ten strings of user-visible copy
that hard-coded `552` (§7.1: all nine that would have gone false now derive their numbers). This plan enumerates all of it, in the order it has to happen, with the
traps found by reading the code rather than by assuming.

---

## 1. The fact that shapes everything: what a new volume brings needs an app release

**From the version after 1.1.1 on, the app lists a new volume by itself, from the Office's own day**
(row L205, the owner's answer 933). In 1.0, 1.1 and 1.1.1 it is invisible until a new build ships.
**In every version, what is derived from the volume needs that build.**

**How the app learns of one.** `ManifestStore.fetchLiveManifest()` reads GitHub's listing of the
Office's `volumes/` at launch, and `ManifestDiffResult.diff(bundled:live:)`
(`FRUSCoreKit/Models/Manifest/ManifestLiveDiff.swift`) sets it against the volumes the app knows. The
files it doesn't know are `newlyAvailable`. The store reads the beginning of each, as far as the
header's end and once for each copy of the file, and keeps what it said in `new-volumes.json` beside the
index (`NewVolumeCatalog`, `FRUSCoreKit/Models/Manifest/NewVolumeCatalog.swift`). A launch reads that
file before it matches the files on disk, so a launch with no network has the volume too.

**What decides that it's listed, and when:**
- **The day** is the `@when` of the `<change>` in `revisionDesc` that calls the volume published, read
  as a day in Washington. Until its midnight nothing in the app speaks of the volume, though its file
  may have landed days before: nine for `frus1981-88v16`.
- **A file that gives no day is not listed.** One that gives a year or a month alone counts once that
  is over. Of the 553 published files, 86 give a day, 466 a year and one nothing (`e971439bc`,
  2026-12-29). The last three to land each gave their day from the first complete file.
- **The file has to be the volume it is named for:** its `idno[@type="frus"]` is the file's name, and
  it has a title. Otherwise it is not listed, and is read again only when it changes.
- **A later copy of the file can move the day**, and take back one that hasn't come. It takes nothing away
  when it can't be read, or when it drops a day that has come.

**What a reader of that version meets on the day,** before we ship anything:

| | Works? | Notes |
|---|---|---|
| The note in Browse | **Yes** | *New in the series*, with the volume's title and its day (`NewVolumeNotice`). It goes when closed or taken, on that device. |
| The volume in the lists, its download, its index, keyword search, notes, citations and exports | **Yes** | It is in `ManifestStore.catalogueEntries` and `citableEntries` as any volume is. Corrections to it are found too. |
| Everything derived | **No** | Semantic vectors, the maps, clusters, subjects, administrations, annotations, archives, and the person crosswalk. The volume's page says so (`NewVolumeLine`). A missing match file is not asked for, since the app asks only for the ones its manifest of shards names. |

**In 1.0, 1.1 and 1.1.1** the volume is in no list, and one route works: *Sideload XML File…*, in both
hubs. `LocalVolumeCatalog.entry(volumeId:url:sizeBytes:)` gives the file an entry from its own header,
and it indexes, renders and searches, but its citations have no link. The Support page tells those
readers how. When they update to a version that lists it, the catalogue's entry takes over, and their
copy, notes and highlights stay.

**When a build's own data covers the volume,** the bundled entry stands and the kept one goes. A device
that has the volume indexes it once more, by the mark L186 made for a file that lands with the app
closed (`IndexingPipeline.markFileReplaced(_:in:)`): it was indexed with a page map that had none of
the pages it alone cites.

**Exports read the listing,** since 2026-12-06 (row L118, the owner's answer 263). An export counted
from the device's index claims the whole series only when the index holds every published volume the
listing names, meaning every file of 20,000 bytes or more but for one that waits for its day
(`ManifestStore.publishedVolumeIds`). So from the Office's day a reader who had indexed everything has
exports that stop short of that claim, until they download the new volume. In 1.1 and 1.1.1 the claim
stops on the day the file lands, and comes back with a side-load. (1.0's exports never make it.) A
chapter added to a published volume changes nothing here, since it adds no file.

**Documents added to a volume the app already offers do reach readers at once**, as a correction
does. *Check for Corrections* compares the file on the device with the listing's by git blob SHA-1
(`VolumeUpdateChecker.hasUpdate(local:live:)`), and *Update* downloads the new file and indexes it.
The new documents can then be read, searched by word, cited and collected. Until the app's update
they have no vector, no subjects and no place on the semantic map or the two series maps beside it,
and no bundled file counts them. That is path A (§10b).

**A chapter of a volume that comes out in parts is told of on its own day,** in the version after 1.1.1
and later (row L211, the owner's answer 994). Three volumes come out so: `frus1981-88v16`,
`frus1977-80v27` and `frus1969-76ve10`, with 14 chapters still to come (`e971439bc`, 2026-12-29).
- **How the app learns of one.** `manifest.json` gives the chapters of those three, each with its title
  and, where it is out, its day. When the listing's file of one isn't the size the manifest gives, the
  app reads the file's beginning, once for each copy of it, as it reads a new volume's. A chapter whose
  `<change>` in `revisionDesc` calls it published, and that the manifest doesn't, is new
  (`NewVolumeCatalog.newChapters(in:by:)`), from midnight in Washington on its `@when`.
- **A correction is no news.** It changes the file and none of those lines: of the 15 to the two volumes
  begun since August 2025, none did, and `NewChapterCatalogTests` holds every form the lines have had.
- **What a reader sees.** Browse names the chapter, with *Update* where their copy lacks it and *View
  Volume* otherwise. The volume's page says the same, with *Update Volume*, and once the copy has the
  chapter it says what waits for our update. A document of the chapter opened in an older copy says *Not
  in Your Copy* in place of the Office's notice. The rows that count the volume's documents leave the
  count out, since ours is of the chapters the app was made with.
- **Documents added any other way,** to a volume that is out whole or to a chapter that is, are still told
  of by nothing but *Check for Corrections*, until the version that takes them in.
- **No number moves.** The Office's files hold the numbers of the chapters to come: `frus1981-88v16`'s
  first document is `d368`, with 397 numbers held, and `frus1977-80v27` holds 299. The watch says so if a
  number does move, since a reader's notes go by it.

**What this asks of us.** Readers can open a new volume, or a new chapter, before anyone here has. So we
read it first, on the day its file lands (§10, step 0, and §10b, A0).

---

## 2. The trigger, and the four upstream clocks

**The watch says when it has happened** (`tools/corpus-watch/`, row L127; §2 of the plan of record
from 2026-12-12): a daily check compares the corpus's `master` with the commit the bundle names, and
reports each volume that changed and how. A new volume is path B (§10), documents added to a
published one are path A (§10b), and a change to the text alone is a correction (§10's "Phase D for a
CORRECTED volume"). The same report comes from this Mac's clone, in a second:
`python3 tools/corpus-watch/corpus_watch.py classify <corpusCommit> origin/master`.
**It reports two days,** the one the file landed and the Office's own, in the file's header. They can
be more than a week apart: nine days for `frus1981-88v16`. Work starts on the first, with §10's step 0
for a new volume and §10b's A0 for a new chapter, since the apps that readers have tell of it by
themselves on the second. The app is released no earlier than the second.

**Expect the file to change between the two, and after.** Of the eight volumes published since August
2024, five changed again within two weeks of landing (counted 2026-12-13 in the corpus's history).
`frus1981-88v16` did in twelve commits over 13 days: its date and its chapters' status came a day
after the file, its tags and cross-references over the next two, and its persons and terms on the
fifth. By then the text of 42 of its 88 documents had moved, as the vectors read it. So the runs made
on the first day show what will fail, and the files that ship are made from the corpus as it stands
when the release is built. With §10d's script that second pass is lock time and little else.

The corpus itself is one input. Three others move on their own schedules, and two of them
**routinely lag OH's volume publication**. Nothing in this plan can pull them forward.

| Input | Source | Consumed by | Lag risk |
|---|---|---|---|
| Volume TEI XML | `HistoryAtState/frus`, `volumes/` | everything | none — it *is* the trigger |
| Tag taxonomy | `taxonomy/taxonomy.xml` in `HistoryAtState/tags`, then the page `https://history.state.gov/tags/all` if the file gives nothing (`TaxonomySource`), then the overlay committed beside the tool | `volume-tag-taxonomy.json` | low; new tags usually land with the volume |
| Subject mappings | `frus-subject-taxonomy/exports/document_subjects.json` (OH public-domain hand-off; shipped drop is dated **2026-08-20**, md5 `7f2e7b1b…`) | `document-subject-index.json`, `volume-subject-profiles-index.json` | **high** — a separate export cycle |
| Person registry | `HistoryAtState/people` + `frus-name-authority` (`persons-complete.xml`, `merge_audit_report.csv`) | `person-authority-index.json` → `pocom-index.json` | **high** — separate repos, separately re-minted |

The NARA record-group harvest (4.5 GB at `HARVEST_DIR`, gitignored, one machine) is **not** on this
list: it describes the archives, not the corpus. It matters only in the narrow case in §6.

**Consequence.** The release can ship with a new volume that has full text, full search, full
semantic coverage and full archival analytics but **no subject tags and no person-authority
crosswalk**, because those two depend on drops we do not control. That is an acceptable, honest
partial state — both features degrade per-volume rather than globally — but it must be a decision,
not a discovery. See D-4, which decided it. It holds for a chapter too: the 47 documents restored to
`frus1952-54v09p1` on 2026-10-09 still have no subjects (#1696).

---

## 3. The artifact inventory

45 bundled data resources (40 `.json`, 5 `.bin`; counted again 2026-12-13) since #2119 (row L76,
2026-12-01) added the series maps' four; 41 (39 `.json`, 2 `.bin`) when counted in `FRUSExplorer/Resources` on
2026-11-26, where the count of 2026-10-01 was 38: `keyness-baseline-printed.json`,
`cited-page-map.json` and `volume-annotations-index.json` joined after it. Classified by what a
new volume does to them: 25 in Tier 1, 5 in Tier 2, 11 in Tier 3 and 4 in Tier 4.

### Tier 1 — corpus-derived, must be regenerated (25 artifacts, 14 generator runs)

| Artifact | Generator | Notes / cost |
|---|---|---|
| `manifest.json` | `ManifestGenerator` (`GITHUB_TOKEN` optional: step 2) | The gate. Defines the shippable set for every generator below. Sorted by `volumeId` — see §5. **A run with a volume it could not read writes nothing and exits 1, naming it** (#2022, L61; until then it wrote the file without the volume and exited 0): read its `Errors:` line all the same (step 2). |
| `volume-sources-index.json` | `VolumeSourcesIndexGenerator` | Corpus front-matter Sources + offline lot resolution against `central-files-index.json`. Needs `CATALOG_API_KEY` only if the new volume names lots the bundle cannot answer. |
| `collection-authority.json` (+ report) | `CollectionAuthorityGenerator -c release` | Re-clusters the whole cross-volume authority. **Ids can move** — #696's `president's `→`presidential ` fold once killed 28 collection ids covering 2,040 documents. Everything downstream must be rebuilt from the *new* authority, never from a stale export. |
| `collection-usage-index.json` | `CollectionUsageIndexGenerator -c release` | Reads the authority. 674,849 bytes. |
| `external-citation-index.json` | `ExternalCitationIndexGenerator -c release` | Reads the authority **and** `decimal-class-labels.json`. |
| `provenance-flow-index.json` | `ProvenanceFlowIndexGenerator -c release` | Reads the authority, and a full index, which says where the app places each reference to a printed page (row L171). It builds the index with the five data files in `RESOURCES_DIR`, so it runs after the edges and the broken references, on the new `cited-page-map.json` and `broken-refs-index.json`; or it reads one built so, with `INDEX_DB`. It refuses an index of another version, of other volumes, or built with no page map. |
| `resolved-edge-index.json`, `cited-page-map.json` | `ResolvedEdgeIndexGenerator -c release` (`PAGE_MAP_OUTPUT` names the map's path) | **One run writes both**, from the one full index it builds (`INDEX_DIR` keeps it), and they are committed together: a device resolves a printed page of another volume from the map alone, so the two must come from one map. **Changes for existing volumes too**: cross-volume citations *into* the new volume become resolvable, and the new volume's own outbound citations add inbound edges to documents in volumes already shipped. The map records the index version (`PageSpanResolverTests.theShippedMap` holds it to `currentDateIndexVersion`), so every index bump regenerates it too. |
| `volume-annotations-index.json` | `VolumeAnnotationsIndexGenerator -c release` (`CORPUS_COMMIT` required) | What each volume's editors annotated (`Planning/Editors-Annotations-Design-2026-11-06.md`). The new volume needs its row. The categories the app reads are counted from a full index of the catalogue: run it after `ResolvedEdgeIndexGenerator` with `INDEX_DB` set to the index that run kept with `INDEX_DIR`, so the corpus is indexed once. **Every index bump regenerates it too**, since the version it records must be the current one. |
| `broken-refs-index.json` | `CrossRefValidationGenerator -c release`, then `cp Planning/cross-ref-validation/broken-refs-index.json FRUSExplorer/Resources/` | Same two-way effect: refs that were `unknownVolume` may now resolve. Do **not** point `OUTPUT_DIR` at `Resources` — that dumps the CSV and report into the bundle. |
| `source-provenance-index.json` | `SourceProvenanceIndexGenerator -c release` | Schema 2; per-volume table must gain a row or `supportsVolumeScope` degrades. |
| `administration-profiles-index.json` | `AdministrationProfilesIndexGenerator -c release` | `administrations.json` already runs through Trump-2, so no table edit is needed for any volume OH could plausibly publish. **Read the run's last lines** (row L168): they name each document dated on a day the presidency changed that `presidential-handovers.json` lacks, and where the rule put it. Read each one, add it to that file with its president, and run again. January 20, 1989 has no document yet. |
| `cloud-vectors-core.json`, `cloud-vectors-volumes.json`, `keyness-baseline.json`, `keyness-baseline-printed.json` | `CloudVectorsGenerator -c release` | **One run, four files — regenerating one alone is a mistake the artifact tests catch.** The fourth, since #1608, is the keyness reference counted as printed. ~50–60 min measured in August 2026; about 21 min on the M5 MacBook on 2026-10-12, and about 52 of processor time with `VERIFY_PRINTED_WALK=1`. |
| `semantic-vectors-index.json`, `semantic-vectors-binary.bin`, `semantic-shards-manifest.json`, `semantic-map.bin`, `semantic-map-index.json` | `SemanticVectorsGenerator -c release` | §4 and §5. The long pole. |
| `series-dates.bin`, `series-links.bin`, `series-layout.bin`, `series-maps-index.json` | `tools/series-maps/build_series_maps.py`, then `SeriesMapsGenerator -c release` (step 12a) | The series' chronology and cross-reference graph beside the semantic map (#2119). **In the map's row order and pinned to its `layoutIdentity`**, so every relayout of the map makes them again, and the app treats a set made for another map as absent. One run writes the website's images, `figures.json` and the data the packer reads, and the four files are committed with the images. 4,949,176 bytes of binaries at corpus `e971439bc`, beside an index of 2,255 bytes. |

### Tier 2 — gated on an upstream drop we do not control (5)

`document-subject-index.json`, `volume-subject-profiles-index.json` (both from the OH subjects
export); `person-authority-index.json`, `pocom-index.json` (both from the people registry, and in
that order — `POCOMIndexGenerator` reads the authority index to decide what is worth bundling);
`volume-tag-taxonomy.json` (`TaxonomyGenerator`, from the Office's tags repository: §2).

The taxonomy is the mild case: it is cheap, it usually lands with the volume, and a missing tag
degrades to a tag the Browser cannot name rather than to a broken surface. The other four are the
ones that can hold up a feature for the new volume alone.

Regenerating the person authority **changes rollup outcomes** (about 90 of 62,818 records when
measured for this plan), so `IndexingPipeline.currentPersonRollupVersion` (15 on 2026-12-13) must be
bumped in the same commit. That forces a one-time re-consolidation on every device.

### Tier 3 — NARA-derived; touch only if the new volume cites something new (11)

`central-files-index.json`, `lot-claimants-index.json`, `series-facts-index.json`,
`presidential-library-catalog.json`, `digitized-ranges-index.json`, `roll-scans-index.json`,
`curated-lot-resolutions.json`, `curated-library-resolutions.json`, `decimal-class-labels.json`,
and the two this list did not carry until 2026-10-01: `accession-series-index.json` (#1203; read
from the record-group harvest, and nothing in the app reads it) and `subject-numeric-labels.json`
(#1251; parsed from the Department's 1963 and 1965 handbooks, with its reach floors measured
against `collection-usage-index.json`). See §6.

**Three files most releases leave alone** (settled 2026-12-13 by reading, for L128). The rehearsal in
§10c doesn't run their tools. No reader meets a fault in any of the three today.

- **`lot-claimants-index.json`** (August 19) names every series that claims a lot, where the National
  Archives split the lot between several. Its tool reads the record-group harvest, for the lots that
  `central-files-index.json` holds. **A release owes it a run only when it adds a lot there.** That is
  §6's chain, which ends with this tool. **In step with the app:** a run on October 11 gave the file as
  shipped. Its rule, its lots and the harvest haven't changed since.
- **`series-facts-index.json`** (September 10) holds what the National Archives says about each series
  the app can name. Its tool reads the same harvest, for the series that `central-files-index.json` and
  `volume-sources-index.json` name. **A release owes it a run only when one of those two names a new
  series**, which takes §6's chain again. **In step:** October 11's run gave it as shipped, and the two
  files name the same series today.
- **`person-authority-index.json`** (November 1) follows the Office's registry of people. **A release
  owes it nothing by itself.** It is made again when the registry next comes with the volume's people
  in it (step 15); until then the app has them from the volume's own list. **In step:** its tool uses no
  rule of the app's, and that tool last changed in the commit that made the file.

**Two cross-tier dependencies a regeneration must respect.** `external-citation-index.json`
(Tier 1) pins a digest of `decimal-class-labels.json`'s class and country keys, so a change to
those keys forces it to be regenerated in the same commit; and `SubjectNumericLabelGenerator`
refuses to write when a schedule's corpus reach falls under its floor, which it measures against
the *current* `collection-usage-index.json` — so run it after that index, never before.

### Tier 4 — static; never (4 data files, plus the JS/CSS/text payloads)

`administrations.json`, `tei-rendering-config.json`, `word-cloud-lexicons.json`,
`word-cloud-stopwords.json` — plus `frus-selection.js` and `frus-print.css`, which are not data
at all (`gemma-terms-of-use.txt` was one until B4 removed it on 2026-10-15, and `frus-highlights.js`
and `frus-offset-engine.js`, which nothing loaded, until 2026-10-25). **Do not edit
`word-cloud-stopwords.json` or `word-cloud-lexicons.json` during a volume release**: their
SHA-256s are pinned by `BundledKeynessBaseline`, and an edit makes every keyness read report
`.configurationMismatch` until `CloudVectorsGenerator` runs again.

---

## 4. The semantic pipeline — the long pole, and the one step that can go quietly wrong

> **Since B4 (2026-10-15, #1659) the shipped family is EmbeddingGemma 2's**, and five facts below
> are read through it: the store is `~/frus-semantic-raw-embeddinggemma-2` (the 300m's,
> `~/frus-semantic-raw`, is what builds 42 to 50 were packed from); the model is
> `embeddinggemma-2-Q8_0` (`2188ac1d…40b09135`), served by `llama-server` at llama.cpp `a0e6dc73`
> as B2 served it (`-ngl 99 -c 16384 -np 4 -b 4096 -ub 4096`, the alias set to the model id; the
> stage-2 memo's §1), not by LM Studio; the digest a pack must hold is
> `89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101`; the shards go to
> `generations/89481b18/shards/` in `joshbotts/frus-semantic-vectors`, never to `shards/`, which
> builds 42 to 50 read; and that repository's README and NOTICE describe both encoder releases,
> so a volume's push edits neither. The steps below carry these in place.

### 4.1 It is incremental, and that is the good news

`harvest_embeddings.py` skips every volume whose `head.json` and vectors are whole
(`volume_done`). Harvesting one volume is therefore **under a minute or a few** (§10c timed one),
not the 12.64 hours EmbeddingGemma 2 took over the whole corpus on the M5 MacBook Air (45,503.7 s
for 605,978 chunks, 2026-10-14 to 15), or the 6.1 hours the 300m took on the owner's second Mac.

The packer refuses to paper over a gap: `SemanticVectorsRunner` throws
`RunError.volumeMissingFromStore` for any manifest volume with no store entry. So the manifest and
the store must move together — you cannot ship a 554-volume manifest against a 553-volume store.

### 4.2 THE HAZARD: an incremental harvest silently rewrites the store's contract

`harvest_embeddings.py` assembles `run-manifest.json` from **this invocation's environment** and
writes it at the end of the run, for the whole store. The packer builds the family provenance digest
from that file — model, GGUF SHA-256, dims, `chunk_chars`, `overlap_chars`, `prefix`, pooling,
quantization.

*As this plan was written*, nothing compared the run with the manifest already in the store, and the
packer checked only `model` and `dim` per volume. So a resumed harvest that forgot
`PREFIX="title: none | text: "` (trailing space included):

1. embedded the new volume under a different contract — no error, no warning;
2. rewrote `run-manifest.json` with `prefix: ""`;
3. packed cleanly, with a **different provenance digest for the entire corpus**;
4. and every installed device would have hit `.provenanceMismatch` on its downloaded shards and
   fetched **all of them** again — 162.3 MB — to get vectors that were now a mixture of two prompts.

**Three checks have stood in its way since 2026-09-02** (W-1, below): the harvester refuses to
resume under another contract, the packer checks each volume's own record of it, and
`EXPECT_DIGEST` refuses a pack under another digest. **Until L142 the first was skipped when
`VOLUMES` named only the volume to embed** (found by L128, 2026-12-13, and shown with a stand-in
server; #2266): `refuse_if_contract_changed` returned at once when none of the volumes *asked for*
was already done. A run with `VOLUMES=frus1981-88v16` and no `PREFIX` exited 0 and rewrote the
store's manifest with an empty prefix, where the same run without `VOLUMES` refused before it
embedded anything. **Since L142 the check counts the complete volumes the store holds**, whichever
volumes the run asks for (`selftest_harvest_contract.py`, its eighth scenario), so `VOLUMES` may
name the new volume. Left unset, it still serves: the harvester then finds the volume that lacks an
entry by itself.

**The harvest, as B2 ran it** (the settings are EmbeddingGemma 2's, and the script's defaults are the
300m's, so every path is named; the tool's README gives the same since L142). In one terminal, or in
one script with the run that uses it:

```
~/Development/llama.cpp-eg2/build/bin/llama-server \
  -m ~/Development/models/embeddinggemma-2/embeddinggemma-2-Q8_0.gguf --alias embeddinggemma-2-Q8_0 \
  --embeddings --port 8089 -ngl 99 -np 4 -c 16384 -b 4096 -ub 4096
```

Then, once `curl -sf http://127.0.0.1:8089/health` answers:

```
LMSTUDIO_URL=http://127.0.0.1:8089 MODEL=embeddinggemma-2-Q8_0 \
  MODEL_FILE=~/Development/models/embeddinggemma-2/embeddinggemma-2-Q8_0.gguf \
  PREFIX="title: none | text: " OUT_DIR=~/frus-semantic-raw-embeddinggemma-2 \
  VOLUMES_DIR=<the new corpus>/volumes MANIFEST=<the new manifest.json> PYTHONUNBUFFERED=1 \
  python3 tools/semantic-harvest/harvest_embeddings.py
```

Around it, and none of this is optional:

- **Before the run:** `cp ~/frus-semantic-raw-embeddinggemma-2/run-manifest.json <scratch>/run-manifest.before.json`
- **The server's commit is part of the contract, though nothing records it:** `llama-server` at
  `a0e6dc73`, the build B2 used. The GGUF must still be the file whose SHA-256 is
  `2188ac1d…40b09135`: the harvester hashes it and refuses a different one.
- **After the run:** diff the two. Only `generated`, `machine`, `models_listing`,
  `volumes_requested`, `totals_this_run` and **`script_sha256`** may differ. Anything else —
  **stop, do not pack.** (`script_sha256` joined that list on 2026-09-10: PR #1177 changed
  `harvest_embeddings.py` itself to add the contract guard, so the value moves for every store
  harvested before it. It is not an input to the provenance digest — that is built from model,
  GGUF SHA, dims, chunking, prefix, pooling and quantization — and it reaches the index as a
  separate `harvestScriptSHA256` field. A run that stopped on it would be stopping on the guard.)
- **Then:** confirm the packed `semantic-vectors-index.json` carries `provenanceDigest`
  `89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101` (EmbeddingGemma 2's, since
  B4; `a726ca60…` before it), unchanged from the shipped artifact. A changed digest means a
  changed family and a 162 MB re-download for every user.

**Work item W-1 — SHIPPED 2026-09-02 (PR #1177), both halves and a third.** The harvester refuses
a resume whose `model` / GGUF SHA-256 / `prefix` / `chunk_chars` / `overlap_chars` differ from
the store's `run-manifest.json` (`ALLOW_CONTRACT_CHANGE=1` overrides); the packer refuses to
write under a digest other than `EXPECT_DIGEST`; and every `head.json` written from now on
records the contract, so `SemanticRawStore.pooledDocuments` checks it **per volume** — which was
structurally impossible before, since a head carried only `model` and `dim`. The before/after
manifest diff above stays as belt to the braces. Eleven mutations killed; the packer test drives
the real `run()` against a 2 KB store.

### 4.3 `DIMS=512` is the default now (it was not until 2026-10-01)

The shipped artifacts are packed at **512** since #933 / build 42, and since 2026-10-01 the
generator's own `DIMS` default is 512 too (`SemanticVectorsRunner.defaultShippingDims`, which
`SemanticVectorsArtifactTests.defaultWidthIsTheShippedWidth` holds to the committed index's width).
Until then the default was still **256**, and a regeneration that forgot `DIMS=512` silently
repacked the bundle at half its shipping width and took every consumer to `.provenanceMismatch`.
The commands in this plan still pass `DIMS=512`; it is harmless, and it says which width is meant.
`EXPECT_DIGEST` (§4.2) is still the guard that matters: the width is in the digest, so a pack at
any other width is refused when it is set.

### 4.4 The shards live in another repository

The app asks for each volume's shard **as it stood at one commit** of
`joshbotts/frus-semantic-vectors`, the one `SemanticShardFetcher.defaultBaseURL` names (row L128, the
owner's answer 570 of 2026-12-13):
`…/frus-semantic-vectors/9be645e9c0d6c5beb6aef998416fd3304de52761/generations/89481b18/shards`.
Versions 1.0 and 1.1 ask for that folder on `main`, and builds 42 to 50 for `main`'s `shards/`.

So a release that adds or replaces a shard does three things **before it is built** (step 13). The
owner pushes the file, as a commit under a tag. The app's address moves to that commit. And
`Scripts/check_semantic_shards.py` reads every file there against the bundled manifest. A build
without them gets an HTTP 404 for a new volume's shard, and refuses a replaced one.
`SemanticShardFetcherTests` fails until the check has passed for the build's commit and manifest.

Two rules keep every version's files where it looks for them:
- **`main` keeps the shards it has.** 1.0 and 1.1 refuse any others, so a new file never goes there.
- **A tag whose commit a version names is never moved or deleted.** GitHub can delete a commit that
  nothing points at. Today that tag is `encoder-2`, which is the search model's release as well.

Every other volume's shard is unaffected: a repack is byte-identical (verified 2026-08-12 across all
three artifact kinds and all 552 shards, and again over the 553 on 2026-11-26), so their SHA-256s in
`semantic-shards-manifest.json` do not move and no device re-downloads them. **On path A the volume
already has a shard, and one file is replaced.** What a version does with a file that isn't its own is
D-c3 in §10.

**That repository also describes itself, and nothing here kept the description true.** Its
`README.md` states the file count, the sizes, the corpus and the harvest and pack dates; its
`shards-manifest.json` is a copy of the app's bundled manifest; and its one-line description on
GitHub states the volume count. Vol. XVI's shard was pushed on 2026-09-09 as one file and nothing
else, so all three said 552 for a month, and from the morning of 2026-10-10 two rows of its
manifest no longer matched their files. The app reads none of the three: each build verifies a
download against the manifest it shipped with. They were brought up to date on 2026-10-10
(`joshbotts/frus-semantic-vectors@38793f0`), and step 13a keeps them so.

### 4.5 The map: relayout, or the map goes dark

There is **no third option**, and this is the finding most likely to be assumed away.

`BundledSemanticMap.prepare()` hands the vectors' index to `SemanticBundledMap`, which passes its
`documentCount` to the map's reader, and the reader throws
`malformedArtifact("map places N documents, the vectors have M")` on a mismatch (both in
`SemanticVectorsKit/SemanticMapReader.swift`). Adding a volume, or one document, changes the vector
artifact's document count. Therefore a stale `semantic-map.bin` is **refused cleanly** — no misplaced documents, no wrong
coordinates, but the whole Clusters/Map feature disables itself for everyone.

So the map must be rebuilt, with every path named. `$VENV` is the root checkout's
`.cache/semantic-map-venv` (gitignored, so a worktree has none), and the layout is written to the
release's own `Planning/semantic-map/`, whose `layout-meta.json` is committed with the map:

```
STORE=~/frus-semantic-raw-embeddinggemma-2 ASSESS_DIR=<scratch>/gates \
  $VENV/bin/python tools/semantic-harvest/corpus-gates/pool_docs.py
POOL_DIR=<scratch>/gates/pool OUT_DIR=Planning/semantic-map \
  $VENV/bin/python tools/semantic-map/build_layout.py
STORE=~/frus-semantic-raw-embeddinggemma-2 \
  EXPECT_DIGEST=89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101 \
  DIMS=512 LAYOUT_DIR=Planning/semantic-map GENERATED_DATE=<date> swift run -c release SemanticVectorsGenerator
```

**Name every path: the two scripts' defaults are the 300m's** (found by L28, 2026-11-26, reading
the scripts; B4 passed its own paths, `POOL_DIR=~/frus-b2/gates-eg2/pool`, and the commands here
were not brought to them). `pool_docs.py` reads `STORE`, default `~/frus-semantic-raw`, the
300m's store, and writes to `ASSESS_DIR/pool`, default `~/frus-semantic-gates/pool`, which holds the
300m's pool of 2026-10-10; `build_layout.py` reads `POOL_DIR`, default that same pool. Both stores
hold 314,616 documents of 768 dimensions, and until L61 nothing refused the 300m's:
`SemanticMapPacker.preflight` checked the layout's document count, its length and that a row is
clustered, not which vectors it was laid out over, so a map laid out and labelled over the 300m's
vectors would have shipped beside EmbeddingGemma 2's. **Since L61 (#2023) the pack refuses it,
before anything is written.** `pool_docs.py` records the store in the pool's `pool_source.json`;
`build_layout.py` refuses a pool without one before PCA, the default pool among them, and writes
the store (`store`) and its `layout.bin`'s SHA-256 (`layoutSHA256`) into `layout-meta.json`; and
the preflight refuses a layout whose store is not `STORE` by its model, weights, width, chunking or
prefix, a `layout.bin` that is not the file its metadata describes, and a layout that names
neither. The committed `layout-meta.json` of 2026-10-15 named neither until 2026-12-28, when L181
wrote both in, from the store's run manifest and the shipped map, so it packs as a new one does.
**And a gitignored `layout.bin` can outlive its `layout-meta.json`**: until
2026-11-26 the root checkout's `Planning/semantic-map/` held the committed `layout-meta.json` of
EmbeddingGemma 2's layout (2026-10-15) beside a `layout.bin` that was the 300m's (SHA-256
`80a9af07…`, 2026-10-10), since B4 laid its layout out elsewhere, so a pack run there with the
default `LAYOUT_DIR` and no new layout would have read the 300m's map under EmbeddingGemma 2's
metadata. On the owner's word that evening, L28 copied the shipped layout over it (`46799d5a…`,
which the rehearsal reproduced byte for byte). Since L61 the pack refuses a `layout.bin` its
metadata does not describe. Pack only from the folder the layout was just written to. **The
check:** `layout-meta.json`'s `sourceMatrixSHA256` names the pool it was laid out over; it must be
the SHA-256 of the pool just made from EmbeddingGemma 2's store, and while the store is unchanged,
`d1e05355…`, the committed one's. Its `store` must name EmbeddingGemma 2's: `embeddinggemma-2-Q8_0`,
GGUF `2188ac1d…`.

What that costs is **about four minutes of compute** on the M5 MacBook Air (§10a, §10c; 15 on the
Mac of August 2026), and then the part that is not compute — **every cluster is derived and labelled
again**, 140 of them in EmbeddingGemma 2's map. `random_state` is pinned, so a rebuild over
*identical* input reproduces itself; a rebuild over input with one more volume does not. Cluster
count, cluster membership, cluster ids and the c-TF-IDF labels can all move. Every document on the
map moves.

Three consequences worth deciding in advance:

- The label pass has a **known failure mode that passed review by eye**: the first artifact's
  labels were pronounced historically coherent and 168 of 179 were wrong, caught by a unit fixture
  rather than by reading them. Budget a real check of the new labels, not a glance. The labels are
  the generator's output, accepted as it writes them: what is checked is that the run was sound.
- Anything that names a cluster id is invalidated. One thing in the app does, a map window's
  restored request, and it is refused across a relayout (§13, R-1b).
- **Ordering trap:** `pool_docs.py` orders volumes by `sorted(os.listdir(store/vectors))` while the
  packer orders by manifest order (`ManifestWriter` sorts by `volumeId`). They agree only while the
  store and the manifest hold the same set. Harvest the new volume *and* refresh the manifest
  **before** pooling. If they disagree the packer catches it — `SemanticMapPacker.preflight` checks
  the layout's document count and its length — but it catches it at the end of the Python stage.

**What a relayout moved, measured on 2026-10-10** (47 documents added to one volume and 2 removed
from another, of 314,616; the read-only comparison keyed both maps by volume and document id):

- 172 clusters where there were 171, and 92,268 documents unclustered (29.3%) where there were
  89,449 (28.4%).
- Of the 314,569 documents on both maps, **79,067 changed between clustered and unclustered**. Over
  the 184,177 clustered on both, the adjusted Rand index of the two partitions is 0.554; the median
  old cluster keeps 98% of those members together in one new cluster, and 6 of the 171 keep under
  half.
- 349 of the 570 label terms carried over, 16 labels verbatim and 20 more with their four terms
  reordered. The largest cluster holds 15,218 documents where it held 37,865.
- The picture kept its orientation: the best rigid alignment is a turn of 1.4 degrees with no
  reflection, and a document moved a median 4.7% of the grid's width (3.2% after that alignment).
- The 47 new documents all landed in one cluster, `israel, israeli, arab, uar`, with the 40
  documents printed before them.

So D-2 buys a map that is right about the corpus and costs every reading of a region. The compute
was 3.0 minutes of UMAP and 2.6 of HDBSCAN on the M5 MacBook with other generators running.

**The same documents, embedded again, draw another map too** (the rehearsal of 2026-12-13, §10c).
`frus1981-88v16`'s 88 documents were embedded a second time with nothing changed in them. Two of their
vectors moved, by 0.00003 at most, and the rest of the corpus's 314,616 not at all. The layout was then
new from end to end:

- 131 clusters where there were 140, and 80,371 documents unclustered (25.5%) where there were 88,059
  (28.0%). 61,752 changed between clustered and unclustered.
- Over the 199,525 clustered on both, the adjusted Rand index is 0.876. The median old cluster keeps
  99% of those members together in one new cluster, and 3 of the 140 keep under half.
- Every document is drawn elsewhere, a median 1.1% of the grid's width away.
- 346 of the 560 label terms carried over, 8 labels verbatim and 15 more with their four terms in
  another order.

The step itself repeats: over the shipped store, two runs on 2026-10-15 and two on 2026-11-26 each gave
the shipped `layout.bin`. So the whole change comes from those two vectors. Two things follow:

- **Embed and lay out once.** The labels are read on the layout that ships, and nothing is embedded or
  laid out again after that.
- **A new map can't be checked against the last one** byte for byte, even where no document changed.
  Compare the two by the measures above.

---

## 5. The row-order hazard

`manifest.json` is sorted by `volumeId` (`ManifestWriter`, "sorted for deterministic diffs
between releases"). A new volume therefore inserts **in the middle**, not at the end — `frus1977-80v28`
lands between `v27` and `frus1981-88v01`. Documents added to a published volume do the same to every
volume after it.

`SemanticVectorsRunner` accumulates `rowOffset` in manifest order, so every volume
after the insertion point gets a new corpus row index. Nothing is silently wrong — the bundled index
stores each volume's `rowOffset` and its run-length-encoded document ids, and identity is read from
those segments rather than derived from position (that design exists because the implicit
`d{ordinal+1}` keying mis-keys 15,097 documents) — but it does mean:

- `semantic-vectors-binary.bin` is rewritten end to end (19.52 MB in the bundle);
- `semantic-map.bin` must be rebuilt in the same order (§4.5);
- the per-volume `.vec` shards are **not** affected *by the insertion* — they carry no row rows
  and no ids. **Verified at R-1a**, and the scope needs stating: `SemanticVectorsRunner` passes a
  shard only `codes/scales/dims/provenance`, and the header is magic / version / dims /
  documentCount / digest — no rowOffset, no ids — so every *other* volume's shard is byte-identical
  across an insertion. **But the CORRECTED volume's own shard is invalidated**, for the same reason
  the sentence gives: a shard is positional over its own volume and borrows identity from the
  bundled index (`SemanticShard`'s comment: *"row k is the kth document of that volume in the
  bundled index's order"*). Change that volume's document set, count or order and row *k* is
  a different document. See §13.

---

## 6. When the NARA chain has to move

Only if the new volume's source notes name archival units the bundle cannot resolve. Check first,
run second: after `VolumeSourcesIndexGenerator`, read its log for lots it could not answer, and
check the Source Explorer export summary for a rise in `notInBundle`.

If it does, the run order is non-negotiable, and each tool's entry in
`Planning/Generators-Runbook.md` documents it at length. Try the record-group harvest first, which
spends no quota (`SUPPLEMENT_FROM_HARVEST=1` in place of the first two lines, then the prune):

```
CATALOG_API_KEY=… swift run -c release VolumeSourcesIndexGenerator      # resolve the new lots live: the owner's word first
FOLD_VOLUME_SOURCES=1 swift run -c release CentralFilesIndexGenerator   # absorb them into central-files
PRUNE_FLAGGED_LOTS=1 swift run -c release CentralFilesIndexGenerator    # re-apply the #321 refusal
swift run -c release VolumeSourcesIndexGenerator                        # re-derive; lotsToWrite should empty
swift run -c release CollectionAuthorityGenerator
swift run -c release CollectionUsageIndexGenerator
swift run -c release LotClaimantsIndexGenerator
swift run -c release SeriesFactsIndexGenerator
```

Two traps carried over from the last time this chain ran: `ArchivalResolverTests.lotMapsAreDisjoint`
fails while the two artifacts duplicate each other, which is why the re-derive step is in the list;
and a supplement that resolves a **divided lot** (five are known — 57D284, 61D233, 71D483, 76F44,
77F53) requires `LotClaimantsIndexGenerator` to run afterwards or Source Explorer renders a
confident single card where NARA names several series.

The 4.5 GB harvest at `HARVEST_DIR` is on one machine and gitignored. If the release is prepared
anywhere else, this whole tier is unavailable and the honest move is to ship the new volume with
its unresolved lots showing as unresolved, rather than to fabricate a resolution.

---

## 7. Code that becomes wrong, independent of any artifact

### 7.1 Ten strings of user-visible copy hard-code "552"

*The record of W-2, shipped 2026-09-02, with the files and lines as they stood on 2026-09-01. A
release owes this section nothing now.* Nine of them became false. Each was a `String(localized:)`
default value:

| File | Line | What it says |
|---|---|---|
| `Onboarding/OnboardingView.swift` | 509 | "552+ volumes · ≈ 3.3 GB" — **the only one that stays true**, and the model for fixing the rest |
| `Onboarding/IndexingEducationView.swift` | 734 | "All 552 volumes are now available as structured digital texts" |
| `Browser/SubjectIndexView.swift` | 262 | "Counts describe all 552 volumes" |
| `Theme/FRUSTheme.swift` | 279 | "Only 254 of the 552 volumes carry any of these references" |
| `SeriesAnalytics/AdministrationProfilesDashboard.swift` | 562 | "more than the series' 552 volumes" |
| `SeriesAnalytics/SeriesProductionDashboard.swift` | 316, 386 | "the 552 volumes this app catalogs"; "These charts cover the 552 volumes…" |
| `SeriesAnalytics/SourceProvenanceDashboard.swift` | 621 | "Coverage spans 522 of the 552 cataloged volumes" |
| `SeriesAnalytics/SeriesGeographyDashboard.swift` | 355 | "551 of the 552 cataloged volumes carry at least one place tag" |
| `SeriesAnalytics/TopCollectionsCard.swift` | 305 | "an index covering all 552 cataloged volumes… reaches 356 of them" |

Note the shape of the last four: they are not one number but a *ratio* measured against the corpus
(254/552, 522/552, 551/552, 356). Each has to be **re-measured from the regenerated artifact**, not
arithmetically bumped.

**Work item W-2 — SHIPPED 2026-09-02 (PR #1178).** All nine strings derive their numbers: the
catalog count from `ManifestStore.bundledEntries.count` (or a dashboard's own `entries`), the four
ratios from the artifacts' coverage — `SourceProvenanceData.volumesCovered`,
`AdministrationProfilesData.volumesCovered`, `SeriesGeographyData.volumesWithAnyRegion`/`totalVolumes`,
and two new fields on `ArchivalCollectionsData` (`volumesScanned`, `authorityVolumeReach`). The
Research Guide's static prose carries a `{{volumes}}` token substituted at render. The FRUSTheme
Flows item drops its numbers entirely: they duplicated, hardcoded, the live line the chart already
prints (#838's own split).

**The finding that justified the row:** the collections card said the authority "reaches 356"
volumes and a source-scan test pinned that as *measured*. The shipped authority had named **365**
since its 2026-08-19 re-clustering. A literal pinned by a scan goes stale with nothing to notice;
the value now comes from the same records the rows are built from, and a test asserts it against
an independent count over the artifact.

**Honest limit:** seven of the nine strings live in SwiftUI bodies no unit test drives. A per-key
scan (`CorpusScaleLiteralsTests`) guards the *strings* against a literal returning; it cannot see
a literal passed as the *argument* (`Int64(552)` for `Int64(data.total)`). Measured: that mutation
survives. The two helpers that can be driven are.

### 7.2 The coverage-era table stops at 1992

`CollectionRelations.coverageEras` (`FRUSCoreKit/SourceExplorer/CollectionRelations.swift`) is a
hardcoded 19-bucket table whose last span is **(1989, 1992)**. `eraIndex(forMidpointYear:)`
**clamps** to the last bucket rather than returning `nil`, and
`ArchivalEraBand.band(forMidpointYear:)` (`FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift`)
inherits that clamp.

The clamp is deliberate and correct at the *low* end — eight volumes print retrospective annexes
reaching back to 1620 and dropping them would silently shrink counts a reader takes as complete.
At the high end it has never been exercised, because no volume covers past 1992.

**A first 1993+ volume would be silently filed under "1989–1992"** — in the collection timeline,
in the archival era bands, in every band-scoped ranking. No crash, no warning, a wrong label.

**Work item W-3 (S, conditional):** if and only if the release includes a volume whose coverage
midpoint exceeds 1992, extend `coverageEras` and the five `ArchivalEraBand.all` ranges together —
`ArchivalEraBandTests` pins that the bands tile the era axis exactly, which is the guard that makes
this safe to change. `administrations.json` needs nothing; it already runs through Trump-2.

### 7.3 New subseries

Subseries are derived from the volume id (`^\d{4}(-\d{2,4})?`) everywhere — `VolumeIDParser`,
`LocalVolumeCatalog.subseries(for:)`, `ManifestStore.frusSubseries(from:)`, which handles century
rollover (`1899-01` → 1901). A new subseries needs **no table edit**: the Browser groups
dynamically, `CloudVectorsGenerator` rolls up whatever subseries it finds (107 today), and the
semantic packer accumulates subseries centroids the same way (660 centroids = 553 volumes + 107
subseries; both counts move).

The only thing to verify by eye is the subseries **label and sort position** in the Browser for an
id shape the corpus has not carried before.

---

## 8. Tests: what will fail, and the rule

Making the files again fails a family of tests that pin corpus-sized figures. This is the suite
working as designed: those assertions exist so that an artifact can't change without a human looking.

**Measured on 2026-12-13 (§10c).** The package suites ran over the rehearsal's files with
`frus1981-88v16`'s Venezuela chapter and without it, so the third column is what one added chapter of
26 documents moves. *New volume* says what a volume of its own moves besides. Figures are today's, at
corpus `e971439bc`. With the chapter, where the corpus is the one the app ships, three of 5,966 tests
failed: two by the code's change to the archival files (the plan of record's decision 904), and the map's
proof.

| Suite | What it pins | A chapter | New volume |
|---|---|---|---|
| `VolumeChapterParserTests.theShippedManifest` (`ManifestGeneratorTests`) | the chapters `manifest.json` gives of the three volumes that come out in parts, 14 of them still to come | the chapter: from the ones to come to the ones that are out, with its day | the volume, if it comes out in parts |
| `SemanticVectorsArtifactTests.corpusFactsAreThePinnedOnes`, `SemanticSubstrateTests` | 553 volumes, 314,616 documents | the documents | both |
| `SemanticVectorsArtifactTests`, "Volumes are in manifest order and cover the manifest exactly" | the store and the manifest hold the same volumes | — | fails from the manifest's change until Phase D packs: **the gate that says Phase D is unfinished** |
| `BundledKeynessBaselineTests.generatedOverTheWholeCorpus` | the cloud's volume count is the manifest's | — | fails from the manifest's change until `CloudVectorsGenerator` runs |
| `ResolvedEdgeIndexTests` | 48,604 page references, 29,391 of them placed; 77,898 edges between documents, 69,261 inside one volume | the last two: 15 edges more, 8 of them inside the volume | all four |
| `PageSpanResolverTests` | 16,364 cited pages in 380 volumes, 18,832 documents on them | —, unless another volume cites its pages | all three |
| `SourceProvenanceDataTests` | 269,288 source notes in 523 volumes; 267,255 of them shown | —: the notes of its documents were counted while they were pending | all |
| `ArchivalAnalyticsTests` | 60,019 notes in one era's volumes; the eras' volumes, `[261, 120, 64, 66, 42]`; 553 | the first, if the volume is of that era (1948 to 1960) | all: the era that gains is the one that holds the volume's middle year |
| `SubjectNumericLabelGeneratorTests`, `theCoverageBlockIsCurrent` | the usage index's letter-led classes: 1,644 with a subject number (8,065 notes), and 1,796 with a country, an area or an organization (8,830) | — | fails if a new document cites such a class or area that no other does. Then `SubjectNumericLabelGenerator` runs after the usage index, from the handbooks on the owner's Mac, and each label that changes is read against the page |
| `SeriesMapsRulesTests` | 11,140 documents dated to a span; 139,285 references in footnotes, 146,699 in all | all three: 3 documents more with a span, and 15 links more, each from a footnote | all |
| `SemanticMapSurfaceTests` | 523 volumes with a custodian on the map | — | the volumes, if it prints source notes |
| `AdministrationProfilesDataTests`, `VolumeAnnotationsTests` | 553 volumes | — | yes |
| `PresidentialHandoversTests.theListIsWhole` | `presidential-handovers.json` has every document dated on a day two presidents share | fails if it has one: read it and add it (step 7) | the same |
| `ExportProofTests`' proof of the semantic map | how many clusters there are, the documents in them and in none, and each one's labels and count | all, in any release that embeds a volume: it draws another map (§4.5) | all |
| `CitationFormatterTests`, and the sentences in `ExportProofTests`, `AnalyticsExportTests` and `ArchivalAnalyticsExportTests` | 553 volumes, and the day each file was counted | the day | yes |
| `SeriesFactsIndexTests` | 698 series from the National Archives | — | only after a keyed run that resolves new lots |

**The unit target's own suites** (`swift test` never runs them) that read the same files:

| Suite | What it pins | A chapter | New volume |
|---|---|---|---|
| `VolumeDocumentCountAccessorTests` (in `VolumeCatalogueGroupingTests.swift`) | 314,616 documents in 553 volumes | the documents | both |
| `AnnotationsAxisTests` | volumes that carry each layer: people 288, abbreviations 310, omissions 456, of 553; and 88 documents of `frus1981-88v16` with abbreviations | the 88 alone: it was 62 without the chapter | the layers the volume carries, and 553 |
| `UITestMeaningSeederTests` | 314,616 documents; and how many volumes a stand-in search can and can't score (248 and 124) | the documents; the other two, if the new vectors move them | the same |
| `BrowseAxisIndexTests` | 854 neighboring pairs in the administrations' lists | — | one for each administration the volume joins |
| `VolumeDisplayTitleTests` | 553 titles | — | yes |
| `SemanticShardFetcherTests` | the commit the app asks for its shards at, and the list of files read there | both, once step 13's check has passed | both |

`ManifestStoreTests` and `LocalVolumeCatalogTests` ask for at least 553 and need no change.
`ArchivalFlowsTests`, `BrokenRefsIndexTests` and `BundledKeynessBaselineTests`' other figures are their
own fixtures': no run reaches them.

Find the rest mechanically, once the files are in place, by running both suites through the lock:

```
Scripts/heavy.sh swift test                       # 40 test targets (swift package describe, 2026-12-13)
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" -only-testing:FRUSExplorerTests
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5)" \
  -only-testing:FRUSExplorerUITests/UIObstructionTests
```

The `FRUSExplorer` scheme builds **both** app modules, so a `#if os(macOS)` file's warnings and
failures surface in the "iOS" run. Strict-concurrency warnings need a **clean** build to appear at
all — an incremental one does not recompile the files that would warn.

**The rule, and it is the important part of this section: re-measure, never relax.** Replace
`== 552` with `== 553`, not with `>= 552`. Replace `13611` with the number the new artifact
actually states. A weakened assertion is a test that will not catch the next regeneration mistake,
and this codebase has already been bitten twice by artifacts that looked right — the c-TF-IDF
labels that were 168-of-179 wrong and read as coherent, and the `LotClaimantsIndexGenerator` run
that produced an empty artifact because `recordGroupNumber` decodes as `Int` in shards and `String`
in API responses.

**CI runs advisory checks since #2017** (2026-11-26, `.github/workflows/ci.yml`; until then there
was none): check B runs `swift test` and `build-for-testing` on every pull request to `v2`, so a
package suite that a regenerated file fails shows there, and check C, the unit target, runs only
on pushes to `v2`, after a merge. Both run about five times slower than the Mac, so the release's
own runs on the Mac stay the check before its merge (`CLAUDE.md`, *CI*).

---

## 9. What it costs the user's device on first launch after the update

Several backfills are keyed to an artifact's `generated` stamp, so a regenerated artifact means a
one-time rebuild on every device, not just for the new volume:

| Trigger | Effect |
|---|---|
| `document-subject-index.json` `generated` or vocabulary digest changes | `IndexingPipeline.applyDocumentSubjectsIfNeeded` wipes and repopulates `document_subjects` + `document_subject_refs` for every indexed volume. Measured ~0.8 s for the bucket table alone; no reindex. |
| `broken-refs-index.json` `generated` changes | `IndexingPipeline.applyBrokenRefsIndexIfNeeded` resets every `is_broken` flag and re-marks in one transaction. |
| `currentPersonRollupVersion` bumped | Full person-rollup re-consolidation; any surface holding a rollup id re-resolves it (`AppState.personRollupGeneration`). |
| Semantic provenance digest **unchanged** | Downloaded shards survive. **This is the outcome to protect** — see §4.2. |
| The bundled `manifest.json` covers a volume that the device already holds from its own day (§1) | That volume is indexed once more, in the launch's own pass, and once only (`NewVolumeCatalog.cover(with:addedFromFiles:isHere:)`). The same goes for one the reader had added from a file, and for a volume whose copy on the device has a chapter the manifest covers now (`coverChapters(with:chaptersInCopy:)`). |
| CloudKit | **Nothing.** No `@Model` and no stored property changes, so the #488 Production-deploy gate is not engaged. Confirm by running `CloudKitSchemaInventoryTests` — it fails the moment the mirrored set changes. |

Users who already have volumes downloaded get the new volume offered as a normal download; the
eager shard fetch rides along with it (`AppState.fetchSemanticShardIfNeeded`), ~294 KB against
~6 MB of XML. On path A a device that holds the volume's old shard throws it away at the first
launch and fetches the new one (D-c4).

**No index version is owed by a new volume, or by documents added to one.** Each file is indexed as
it is taken in, and the version moves only when the parser must write something different for a file
it already reads.

---

## 10. The release runbook, in order

**These steps are path B's, a new volume. Documents added to a published volume are path A, which is
§10b: it names the steps here that it uses.** Steps marked **[owner]** cannot be done from this
repository.

**How each run is made:**
- **Through the lock, one at a time, in the background:** `Scripts/heavy.sh swift run -c release
  <Name>`, or the built tool under `.build/release/` (`CLAUDE.md`). The commands below leave the
  prefix out.
- **Beside a control.** Run each generator twice at one commit of the code: on the corpus the bundle
  was made from, and on the new one. The difference between the two is the Office's. The difference
  between the control and the bundled file is the code's, made since that file's own date, and it is
  accounted for on its own. Give the control the bundled file's `generated` day (`GENERATED_DATE`),
  so that a file nothing has changed comes out byte for byte; give the new run the release's day, and
  leave that field out of the comparison. **The controls need nothing from the Office,** so they can
  be run ahead, as soon as the release's code is settled.
- **Over one reading of the corpus.** The Office may publish again while the runs go on, as it did
  during the first release. Every tool reads a local copy (`VOLUMES_DIR`) but step 2's, which reads
  GitHub.

**Phase A — corpus and manifest**

0. **On the day the file lands, read it as readers' apps will** (row L205). From the Office's own day
   every app after 1.1.1 lists the volume by itself, whatever state our build is in, so the days in
   between are ours to look. `frus1981-88v16` gave nine, and the two before it a day and two.
   - **The day.** The watch reports the one in the file (§2). With none there, no app lists the volume
     until our update: tell the owner, whose word it is whether to ask the Office.
   - **The app that readers have.** Build its tag for debugging, and open it in a simulator with
     `FRUS_UI_TEST_NOW=<the day>T16:00:00Z` in its environment (`ManifestStore.nowKey`). Its clock then
     says that the day has come, and it reads the Office's real file. A build that knows the volume
     already meets it as a new one with `FRUS_UI_TEST_UNLISTED_VOLUMES=<volume id>` beside that.
   - **Read** the note in Browse, the volume's page, its contents and one document of each kind it has.
     Download it, index it, search it, cite it and export it.
   - **Then again when the file changes** (§2 says how often it does).
   - **What it misreads** is ours to mend, in the release at hand or sooner. A fault in the file itself
     is the owner's to tell the Office, and nothing is posted to their repository from here.
1. `git pull` the corpus clone (`~/Development/frus`), when no other session is reading it, or else
   `git fetch` it and read the new files from `origin/master` into a copy (§10b, A2). Note both
   **new** volumes and **changed** ones (OH corrects published volumes; `VolumeUpdateChecker` exists
   for exactly that, and a corrected volume changes every artifact a new one does). Read them against
   the corpus the bundle was built from, which `volume-annotations-index.json` names as
   `corpusCommit` (`e971439bc` on 2026-12-13), with the watch's command (§2) or with
   `git diff --name-status <corpusCommit> origin/master -- volumes/`.
2. `swift run -c release ManifestGenerator`. Review the diff: entry count, and that no existing
   entry changed unexpectedly. **`GITHUB_TOKEN` is optional**: the run makes one GitHub API call,
   the listing of `volumes/`, and reads each header from its `download_url` on
   raw.githubusercontent.com, which sends no token and which the API's limit of 60 calls an hour
   without one does not count (read from `GitHubClient` and the runner, and run so on 2026-11-26).
   **Read its `Errors:` line before anything else.** Until L61 a header fetch that failed dropped
   that volume from the file, and the run still wrote it, printed "✓ manifest.json written" and
   exited 0. In the rehearsal of 2026-11-26 (L28) six of the 553 fetches answered HTTP 503 at the
   default eight at a time, with no retry, and the file held 547 volumes, each equal to its bundled
   entry and in the same order (`frus1961-63v20`, `v22`, `frus1964-68v02`, `v17`, `frus1969-76v08`,
   `v13` were the six). Every generator below takes the manifest as the shippable set, so a file
   with a volume missing removes it from the catalogue. **Since L61 (#2022) such a run writes
   nothing and exits 1**, naming each volume and its reason, once a 429 or a 5xx has been tried
   four times (2, 4 and 8 seconds apart); a header that does not parse refuses it too, and the
   file at `OUTPUT_PATH` is left as it was. Run one that exits 1 again; and check one that exits 0
   all the same: `Errors: 0`, with `Processed:` equal to the listing's count (`553 volumes to
   process`). **Then check that it read the same corpus as the rest:** the new volume's `sizeBytes`
   is the size of the local file.
3. `swift run -c release TaxonomyGenerator` — cheap; run it unless the new volume's tags are all
   already in `volume-tag-taxonomy.json`. With `OUTPUT_PATH` elsewhere, start that file as a copy of the
   bundled one, so the gate (#1600) measures the source against the file it would replace.
   *Rehearsed 2026-11-26:* HistoryAtState/tags' `taxonomy.xml` with the committed overlay wrote the
   bundled file byte for byte (509 tags: 121 people, 274 places, 114 topics, `lgbtq-rights` from
   the overlay), in under a second; the test fixture's copy of that file owes nothing.

**Phase B — archival chain** (§6; skip past step 4 if the volume introduces no new lots)
4. `swift run -c release VolumeSourcesIndexGenerator`, read the log for unresolved lots. A keyless run
   carries `recordGroups` and `lots` forward from the file at `OUTPUT`, so an `OUTPUT` elsewhere
   starts as a copy of the bundled file.
5. If needed, the eight-step chain in §6, in that exact order.
6. Otherwise: `CollectionAuthorityGenerator` → `CollectionUsageIndexGenerator`. The authority reads
   `CACHE_DIR`, default `.cache/volume-sources`, a folder only the root checkout holds: gitignored,
   unversioned, and so an input of the bundled file that no commit records (630 files, none newer
   than 2026-09-10, on 2026-11-26). From a worktree, name it by its full path; it is read, not
   written.

*Phase B rehearsed 2026-11-26 (L28), keyless:* the volume sources reproduced the bundled file byte
for byte in 25 s; the authority took 112 s and the usage index on it 215 s, and both moved by
L26's measured changes alone (§10a).

**Phase C — corpus analytics** (independent of each other, but for `ProvenanceFlowIndexGenerator`, which comes after step 8)
7. `ExternalCitationIndexGenerator`, on the authority step 6
   wrote (`COLLECTION_AUTHORITY`); `ResolvedEdgeIndexGenerator`, which writes `cited-page-map.json`
   beside the edge index (`PAGE_MAP_OUTPUT`); `SourceProvenanceIndexGenerator`;
   `AdministrationProfilesIndexGenerator`. Give the edge run `INDEX_DIR=<dir>`, then run
   `VolumeAnnotationsIndexGenerator` with `INDEX_DB=<dir>/frus.db` and `CORPUS_COMMIT=<sha>`, so the
   two share one full index (2.9 GB at version 76, built in 228 s on the M5 on 2026-11-26).
   `CORPUS_COMMIT` is written into the file as given: name the corpus's head, and a run that is to
   reproduce the bundled file names the commit that file names.
   **The watch takes that commit for the app's copy** (§2), so a release that takes in any new file of
   the Office's makes this one again, even when its counts stand. Then run
   `python3 tools/corpus-watch/corpus_watch.py vocabulary` and commit
   `tools/corpus-watch/vocabulary.json` with it: the watch's selftest, which
   `Scripts/check_repo_hygiene.py` runs, fails while the two name different commits (row L127).
   `AdministrationProfilesIndexGenerator` takes no `MANIFEST`: it reads every file in `VOLUMES_DIR`.
   Its last lines name each document of a day two presidents share that `presidential-handovers.json`
   lacks (row L168). The rule places such a document at once, by the hour it prints or by most of the
   working day, so a release can go out with one there. But the rule alone gave 16 of the 134 listed
   documents to the other president, so read each, add it to the file, and run the generator again.
8. `CrossRefValidationGenerator`, then copy **only** `broken-refs-index.json` into `Resources/`. Then
   `ProvenanceFlowIndexGenerator`, on the authority step 6 wrote and with `RESOURCES_DIR` naming a folder that holds the
   new `cited-page-map.json` and `broken-refs-index.json` beside the bundled `person-authority-index.json`,
   `document-subject-index.json` and `decimal-class-labels.json`: it indexes the corpus with them, to count a reference
   to a printed page where the app places it (row L171). The index step 7 kept can't serve: it was built before the map.
9. `CloudVectorsGenerator` (about 21 min on the M5 MacBook, ~50–60 on the Mac of August 2026; writes four files since #1608).
   Set `VERIFY_PRINTED_WALK=1` after a change to the tokenizers or an OS update, as its entry
   says; on 2026-11-26 the run with it took 37.6 min on the M5 (2,258 s), and wrote the four files
   byte for byte.

**Phase D — semantic** (§4; the long pole)
10. The harvest, on the M5 MacBook Air, which holds the store, the server and the model: §4.2 has
    both commands. Snapshot `run-manifest.json`; run the harvester, with `VOLUMES` unset, into
    `~/frus-semantic-raw-embeddinggemma-2`; diff the manifest; `shasum -a 256 -c SHA256SUMS` in the
    store's folder. The store is the owner's and has no other copy here, so a rehearsal works on a
    clone (`cp -cR`, which takes a second and no space).
11. `pool_docs.py` → `build_layout.py` → `DIMS=512 … SemanticVectorsGenerator`: §4.5's three
    commands as written there, every path named, since the two scripts' defaults are the 300m's
    store and pool. Since L61 (#2023) `build_layout.py` refuses the default pool, which names no
    store, and the pack refuses a layout of another store before anything is written. Check the
    layout's `sourceMatrixSHA256` and its `store` before the pack all the same.
12. Verify the provenance digest is unchanged. Review the new cluster labels properly.
    **The language analysis is checked before step 11 writes anything** (#1439, closed by lane
    HYG, PR #1558, 2026-10-02): the map pass refuses without a lemmatiser, and that refusal, with
    every other the map pass can make, now comes from `SemanticMapPacker.preflight` before the
    vector artifacts are written. Until then it came after them, so a refusal in a run that also
    changed the digest left new `semantic-vectors-*` files beside the old map. If it refuses,
    re-run in a new process. One case can still refuse after the vectors are written, a store
    whose heads misstate its documents; the `SemanticVectorsGenerator` entry in
    `Planning/Generators-Runbook.md` has it.
12a. **The series maps** (added 2026-11-29): `VOLUMES_DIR=<the new corpus>/volumes CORPUS_COMMIT=<sha>
    GENERATED_DATE=<date> .cache/series-maps-venv/bin/python tools/series-maps/build_series_maps.py`,
    once step 11 has packed the map and step 7's `ResolvedEdgeIndexGenerator` has run: it refuses to
    draw until both describe the corpus it reads, and it reads both from `FRUSExplorer/Resources/`
    beside it, so the new files are in place first. **`CORPUS_COMMIT` is the Office's newest commit on
    the stamp's day,** since the maps' exports say the files were made "from the FRUS volumes as
    published that day" (the owner's answer 387): ask for it with
    `git ls-remote https://github.com/HistoryAtState/frus.git HEAD`, which reads and changes nothing.
    Its dates are the index's, at version 78 (#2256), so `figures.json`'s counts of documents placed
    on a day and dated to a span are what the app's own index holds.
    Read each `REVIEW:` line it prints. A decade's new densest month may want a subject in its
    `SUBJECTS`, and a newly most-cited document a name in the app's own table, `SeriesDocumentNames`
    (`tools/series-maps/README.md`), which refuses the run where a volume's new file changes a named
    document's heading.
    Then pack what the same run wrote for the app (row L76, #2119): `SERIES_MAPS_DATA=.cache/series-maps/data
    swift run -c release SeriesMapsGenerator`, which writes `series-dates.bin`, `series-links.bin`,
    `series-layout.bin` and `series-maps-index.json` into `FRUSExplorer/Resources/`, and refuses data
    in another row order than the map's, made for another map, or whose counts are not the tool's.
    Commit the six images, `figures.json` in `Planning/series-maps/` and the four packed files
    together: they are one run's, and `SeriesMapsCommittedTests` fails when they name two. A copy on
    the website or in a deck is replaced when it is next pasted.
13. **The new shard, before the build** (rewritten by row L128; §4.4 says why), whether the volume is
    new or the file replaces one:
    - **Stage it** in a clone of `joshbotts/frus-semantic-vectors`, on the commit the app names now.
      `--folder` compares a folder with the bundled manifest. Run before the copy, it names each file
      to bring over from step 11's `Planning/semantic-vectors/shards/`; after it, every file passes.

      ```
      git -C <clone> fetch origin --tags
      git -C <clone> switch --detach <the commit in SemanticShardFetcher.defaultBaseURL>
      python3 Scripts/check_semantic_shards.py --folder <clone>/generations/89481b18/shards
      cp Planning/semantic-vectors/shards/<volume>.vec <clone>/generations/89481b18/shards/
      cp FRUSExplorer/Resources/semantic-shards-manifest.json <clone>/generations/89481b18/shards-manifest.json
      python3 Scripts/check_semantic_shards.py --folder <clone>/generations/89481b18/shards
      git -C <clone> add generations
      git -C <clone> commit -m "<what changed, and the corpus commit>"
      git -C <clone> tag shards-<version>
      ```
    - **[owner]** Push the tag, and no branch: `git -C <clone> push origin shards-<version>`. Ask for it
      as soon as the files are staged: the unit target can't pass before it. A second push for the same
      version, after the Office publishes again, takes a tag of its own (`shards-<version>-2`).
    - **Name its commit in the app,** whole, in `SemanticShardFetcher.defaultBaseURL`, in the change
      that brings the new manifest: `git -C <clone> rev-parse shards-<version>^{commit}`.
    - **Read it back:** `python3 Scripts/check_semantic_shards.py`. It asks for every file at the
      address the app names, 162 MB in all, and saves none of it. It fails on a file that is missing,
      is another one or can't be reached, and when no tag keeps the commit. When every file is right
      it prints two lines for `SemanticShardFetcherTests`.
13a. **With that push, the repository's own record** (added 2026-10-10; §4.4's last paragraph), on
    `main`, where a visitor reads it. Nothing under `generations/` or `shards/` changes there:
    `git -C <clone> diff --stat encoder-2 main -- generations shards` prints nothing.
    - In its `README.md`: a row in "Changes since publication" that names the tag, and the corpus,
      harvest and pack lines of the Provenance table. The first time, also the paragraph there that
      says a file is replaced in place: from 1.1.1 a version asks by commit, a new or replaced file
      goes up under a tag, and `main` keeps what 1.0 and 1.1 ask for. The README
      counts in binary units and calls them MB and KB: 155 MB there is 162.4 million bytes.
      Its quality figures are marked as measured on the first publication; measure them again or
      leave that sentence.
    - Its one-line description, which states the volume count
      (`gh repo edit joshbotts/frus-semantic-vectors --description …`).
    - **Leave its "Model weights" section and its `NOTICE` file as they are.** Since B4 they
      describe both encoder releases: EmbeddingGemma 300m on `encoder-1`, under the Gemma Terms,
      whose text there is still that model's compliance text
      (`Planning/Completed/Gemma-Compliance-Runbook.md` §3), and EmbeddingGemma 2 on `encoder-2`,
      under Apache 2.0. A volume changes neither. Leave its "Licence" section too.
    - Read the README back from the pushed commit.

**Phase D for a CORRECTED volume** (added 2026-10-01; §13's release rule, which steps 10–13 did
not cover because they name only new shards). The harvester skips any volume whose `head.json`
exists and has no force option, so a correction is invisible to it until its store entry is gone:
- **D-c0.** Find which volumes need it before touching the store (added 2026-10-10): compare the
  harvester's own reading of each corpus file with the text the store embedded. `dc0.py`, in §10d,
  does it, read-only, in 37 seconds for the 553 volumes:
  `python3 <scratch>/dc0.py ~/frus-semantic-raw-embeddinggemma-2 <the new corpus>/volumes`.
  A volume whose list of ids differs must be harvested again; one whose text alone differs is the
  case the last bullet below waives. **On the corpus the app ships it names no volume:** none has
  lagged since B2 made the whole store again on 2026-10-15 (run 2026-12-13; on 2026-10-10 it was two
  volumes and five). In the rehearsal it named one, `frus1981-88v16`, with its 26 documents (§10c).
  *D-c0 reads documents alone* (added 2026-12-05). A correction to front or back matter changes
  nothing D-c0 compares and can still change the index: `frus1917-72PubDip`'s respelt a section's kind
  to one the parser did not promote, and the section lost its row (R10c, decision 513 of the plan
  of record from 2026-12-05). So parse the corrected volume alone through the kit's pipeline, from
  the old file and from the new, before regenerating anything: a run of
  `VolumeAnnotationsIndexGenerator` over a `VOLUMES_DIR` holding that file, with a `MANIFEST` naming
  that volume alone and `INDEX_DIR` to keep the index, takes a second. Then compare the two indexes'
  `document_cache`, `document_dates`, `document_revisions` (both hashes) and `division_start_pages`
  row by row, and `volume_structures` read as JSON.
  *A date on front or back matter* (added 2026-12-06). `HistoryAtState/frus#479` gave 16 front- and
  back-matter divisions their volume's `frus:doc-dateTime-min`/`-max`. The parser reads those on a
  document's `div` alone, so no row moved, and the same parse is what showed it (R10d, decision 704
  of the plan of record from 2026-12-05). *`compare-volume.py`, in §10d, makes this comparison, and
  §10b's A3 has the commands.* Four things keep it true, and the script does all four. Read
  `volume_structures`' `structure_json` with its keys sorted: the encoder's key order changes from
  one process to the next, at the same length. Leave out its `file_blob_sha1` and `file_size_bytes`,
  which name the file read and move with any correction. With several volumes in one run, leave out
  the `id` columns of `cross_references`, `page_ranges` and `person_mentions`, and the FTS5 shadow
  tables: they renumber because the volumes index side by side. And read every table keyed by the
  volume, `persons` and `terms` included, since an index or a list of persons has no row of its
  own. `CorrectedVolumeReindexTests.frontAndBackMatterDatedByTheirVolume` holds the rule.
- **D-c1.** Take the corrected volume's entry out of the raw store, then run step 10. Snapshot
  `run-manifest.json` first, as for a new volume (§4.2). *Move its four files to a dated folder
  beside the store, and keep them: they are what the new vectors are checked against*
  (`vectors/<volume>.bin`, `.meta.jsonl` and `.head.json`, and `text/<volume>.jsonl.gz`). For every
  chunk both hold, the cosine of the old vector and the new should be 1 to five or six places
  (0.999999 at worst on 2026-10-10, over 2,264 chunks), which is the one check that the model, the
  prefix and the context length were what they were. A different machine or runtime makes none
  bit-identical, so a few sign bits move in the unchanged documents' rows (71 of 460,288 that day).
  The store, `llama-server` at `a0e6dc73` and EmbeddingGemma 2's GGUF are on the M5 MacBook Air since
  B2 (2026-10-15). Through build 50 it was LM Studio and the 300m:
  `lms load text-embedding-embeddinggemma-300m-qat --context-length 2048`.
- **D-c2.** Step 11 as written. The volume's shard changes its SHA-256 in
  `semantic-shards-manifest.json`, and its length only if its document count moved.
- **D-c3.** The re-packed shard goes up by step 13, before the build, as a new volume's does.
  **Release day has no order to keep for it.** Each build checks a download against the length and
  SHA-256 it shipped with (`SemanticShardFetcher.fetchShard`), and each finds its own file:
  - **1.1.1 and later** ask at the commit they name.
  - **1.0 and 1.1** ask on `main`, which keeps the file they were built with. Replaced there, it would
    be refused by every device on either version that hadn't downloaded it.
  - **What a refusal costs a reader** (read from the code; until 2026-12-13 this step had it wrong):
    the volume is *dropped, not scored* (`SemanticQuerySearcher`, `SemanticSimilarityGenerator`). A
    search by meaning leaves out its documents and counts them among those it could not rank, and
    Related Documents has no similarity axis for a document in it. Nothing falls back to the bundled
    vectors alone. The failure is kept for the session, so a device that was refused asks again only
    when the app is opened afresh, or when the reader presses *Try Failed Downloads Again* or a
    *Download* button in Volumes & Storage.
  - **The web edition** reads the shards from a commit of that repository too, which moves with its
    own pin.
- **D-c4.** Confirm a device holding the old shard re-fetches it: R-1c's per-shard purge compares
  each on-disk shard with the manifest's SHA-256 at launch
  (`SemanticShardStore.purgeShardsFailingBundledDigest`, called as `FRUSExplorerApp` boots). Check it
  on one device, from the first TestFlight build on, rather than assuming it. The discarded shard
  comes back when something asks for it: the first search by meaning that reaches the volume starts
  the download and counts the volume among those it could not rank, and the next one ranks it. So
  search twice, for a new document's own subject. A debug build's launch log also names each shard
  it discarded.
- **When it is not worth doing:** measure first. vol. XVI's 2026-09-14 correction moved 14 of
  3,145,710 top-10 slots and was waived with those numbers (`Completed/Release-frus1981-88v16.md`,
  "Semantic tier"); it is to be re-harvested at its next document-count change.

**Phase E — gated extras** (ship without them if the drops have not landed; see D-4)
14. `DocumentSubjectIndexGenerator` + `VolumeSubjectProfilesGenerator`, if the OH export includes
    the new volume. If it doesn't, the volume's page has promised its subjects all the same: the list at
    the end of this section says what to do.
15. `PersonAuthorityIndexGenerator` → `POCOMIndexGenerator`, if the registry does; bump
    `currentPersonRollupVersion` in the same commit.

**Phase F — code, tests, release**
16. §7's copy fixes; §7.2 only if a 1993+ volume is in the release.
17. `swift test` and the `xcodebuild test` runs in §8; re-measure every failing pin.
17a. **The documents' count, wherever a text states it** (314,616 on 2026-12-13), and the volumes'
    count on path B (553). `git grep -l '314,616' -- Docs README.md Planning/website-drafts
    Planning/Store-Listing-Draft.md` finds the public ones: both user manuals, the Agentic Analysis
    Guide, the tour and the store listing's draft. The proofs under `Docs/EditableContent/Proofs/`
    are written again by `ExportProofTests`, which fails once as it does it: read the difference,
    commit it, and run the suite again. A figure inside a dated measurement stays.
18. Bump `CURRENT_PROJECT_VERSION` (1861 at 1.0, 1865 at 1.1), and
    `MARKETING_VERSION` when the release is a new version, **by editing `project.yml`
    and `project.pbxproj` directly — do not run `xcodegen generate`**, and move the "Current
    build:" line of `README.md` and of its mirror, `Docs/EditableContent/03-Repository-README.md`,
    with it (`CodingStandardsAuditTests.readmeStatesCurrentBuild` fails otherwise). No new bundled
    resource names, so no enrollment is needed; if that ever changes, `xcodegen generate` must be
    followed by `git checkout -- FRUSExplorer.xcodeproj/xcshareddata/xcschemes/`. `CLAUDE.md`'s
    build-bump section has the whole list: the two TestFlight notes, `Scripts/fetch-llama-dsyms.sh`,
    and `Scripts/check_cloudkit_schema.py`, whose stamp every archive needs since #1531.
19. Update `Planning/Store-Listing-Draft.md`, the copy of record for every App Store text field:
    the volume count in its subtitle alternate, promo text, description and §6 script, and every
    row of its §5 figures table, each re-measured from the regenerated artifact (done for 553
    volumes on 2026-10-01; the indexed-document count there still waits on a device census).
    Then `python3 Planning/app-store-connect/build_paste.py` writes the entry sheet's field table
    and `Planning/app-store-connect/paste/` from it, and `--check` says when they part; a file in
    `paste/` is never edited by hand.
20. **[owner]** TestFlight, then `TEAM_ID=… ./Scripts/notarize.sh` for the Mac build.
20a. **[owner] App Store Connect, the update's version page** (added 2026-11-26 by L28, from the
    plan of record from 2026-11-25, §2: 1.0 was a first version, and this runbook stopped at
    TestFlight). *What's New in This Version*, which a first version does not have, written in the
    listing draft's §3 (`paste/whats-new.txt` reads "First release." for 1.0; 4,000 characters at
    most); the description's volume count, where it states one (it says "across 553 volumes");
    a screenshot only where its screen was retaken; the privacy label and the age rating, which
    stand unless the update changes what they answer; the review notes, read against what the
    update adds (App Store Connect counts them, and the keywords, in bytes); a manual release, as
    for 1.0.
20b. **After approval, the website** (the same section). `Planning/website-drafts/build_site.py`
    recounts its figures from `FRUSExplorer/Resources` on every run, and its `site/review.html`
    sets each figure a page states beside its recount. Bring each page's figure to its recount,
    then paste Home and the tour again (`build_paste.py` there, and its `paste/`), as on release
    day, 2026-11-21. **1.1.1 moves one of them by the code alone**, whether or not the Office has
    published (decision 904): the source notes paired with a document, from 264,598 to 264,736
    (the tour's figures row, in `Tour-draft.md`, `paste/tour-block-1.txt` and
    `Docs/Website/tour/tour.html`). The Office's documents move it further. The other seven figures
    the site reads from the bundle move with the corpus alone. **[owner]** approves each figure, and
    pastes the pages.
20c. **The documents that state a bundle figure as a literal**, which no code re-derives as §7.1's
    strings now do: the two manuals' authority (`Docs/iOS-User-Manual.md`,
    `Docs/macOS-User-Manual.md`: "the 3,977 archival collections"), the Agentic Analysis Guide's
    table of artifacts (`Docs/Agentic-Analysis-Guide.md` §14.11: the rows for the authority, the
    usage index, the flow index and the external citations), the generators' runbook's entries for
    those four, and the launch kit's figures (`Planning/Launch-Marketing-Kit-2026-10-13.md`). Made
    again by today's code on the corpus as shipped (§10c), the authority holds 3,978 records; the
    usage index 264,736 notes, 1,835 collections reached and 11,122 class keys; the flow index 4,920
    pairs of collections; and the external citations 37,673 references to a class.
    - **The proof** `Docs/EditableContent/Proofs/archival-analytics.md` prints an era's notes, and the
      day the files were counted. Its suite writes it again.
    - **Pictures that print these files' counts:** the iPad's `browse-archives`,
      `browse-archives-provenance`, `browse-archives-collections` and `archival-analytics`, and the
      Mac's `archival-analytics` and `source-explorer`. The last is also in the store and on the
      website's Mac Quick Start (*Cited in 98 volumes*). Captures are the owner's.
    - **The map's own counts,** which every layout changes (§4.5). Both manuals say how many clusters
      there are and how much of the corpus is in none ("140 groups of documents", "About 28% of the
      corpus (88,059 documents)"). The Agentic Analysis Guide reads the layout's labels and shares in
      §14.10, A.5 and A.8, each with the layout's date: take the readings again, or leave them dated
      and say which layout ships. The proof `Docs/EditableContent/Proofs/semantic-map.md` is written
      again by its suite, and A11 has the pictures.
21. Update `Planning/DEVELOPMENT-PLAN.md` with what actually happened, including anything this
    plan got wrong.

### What the release that covers a volume, or a chapter, owes the readers who have it already

Added 2026-12-30 (rows L205 and L211). From the version after 1.1.1 on, readers have had the volume
or the chapter since the Office's own day. Their app told them of it, and its page said what waits "after
an app update." This release is that update, so it owes them what that page promised. The same list holds
for path A (§10b).

1. **The volume's entry in `manifest.json`** (step 2), with each chapter's day where the volume comes out
   in parts. That entry alone ends what the app was saying: the line on the volume's page goes, and each
   device that has the volume indexes it once more by itself, once (§9). A reader's copy, notes and
   highlights stay, and nothing is downloaded again.
2. **The three things the page promised.** It says: "Meaning searches, Series Maps, and Subjects will
   include it after an app update."
   - **Matches by meaning:** the volume's vectors, and its shard, which the owner pushes before the build
     (step 13).
   - **Its place on Series Maps:** the map's layout, and the series maps drawn after it (§4.5).
   - **Its subjects,** which wait for the Office's own export (step 14, D-4). **If the release goes out
     without them, the line has gone all the same,** and nothing on the page says that they're still to
     come. So tell the owner, whose word it is whether the release's note says it.
3. **What the page doesn't name, and readers will look for:** the count of the volume's documents, which
   comes from `administration-profiles-index.json`, and which the lists leave out of a new volume's row,
   and of one with a new chapter, until this release; Browse's Administrations, Archives, Annotations
   and Clusters; and the volume's own *Editors’ Annotations*. Phases B to D bring them all, so none may
   be left for later.
4. **Its note** (A12), for those who weren't told: readers of 1.1.1 and before, and anyone who didn't open
   the app in between. A reader who was told isn't told again.
5. **The counts that a text states** (§7.1, and steps 17a and 19 to 20c). A reader has seen 554 volumes in
   Browse beside 553 in Subjects. After this release the two agree.
6. **One test's list,** where a chapter came out: `VolumeChapterParserTests.theShippedManifest` (§8).
7. **A look at it on a device that has had the volume since the Office's day,** from the version before:
   the line is gone, the volume was indexed once more, a note made in between is where it was, and a search
   by meaning finds one of its documents.

---

## 10a. The rehearsal of 2026-11-26 (L28)

Row L28 of the plan of record from 2026-11-25 (decision 182) ran Phase A, Phase B's keyless path,
Phase C and step 11's pack from the last harvest, with no new harvest, before the Office's next
release: on the M5 MacBook Air under macOS 27.2.1, the generators built in a detached checkout of
`v2` at `bbe6686c` (L26's merge, index version 76), over the corpus as shipped
(`~/Development/frus` at `216cdb764`, whose `volumes/` are `6170e4b32`'s), each output in a scratch
folder, each phase one `Scripts/heavy.sh` job, and each run at its bundled file's own stamp, so that a
byte-for-byte comparison reads content alone. Nothing it wrote was committed. Each file is
accounted for below: equal to the bundled file, moved by what L26 measured, or a finding.

| Step | File | Against the bundled file | Accounted for |
|---|---|---|---|
| 2 | `manifest.json` | First run: 547 of 553 volumes, six header fetches answered HTTP 503, written anyway, exit 0. Second run: 553, byte for byte | A finding (step 2) |
| 3 | `volume-tag-taxonomy.json` | Byte for byte | — |
| 4 | `volume-sources-index.json` | Byte for byte | — |
| 6 | `collection-authority.json` | One record added, `lot:56D676` (*Lot 56 D 676*, "CA Files", RG 59, Department of State, from `frus1951v07p2`), and `frus1951v03p1` added to `lot:63D351`'s volumes: 3,977 → 3,978 records, every other the same | L26 (#1854), as measured |
| 6 | `collection-authority-report.txt` (the repository root's) | 14 lines, each one of those two: notes parsed 264,598 → 264,736, records and lot-keyed records +1, aliases 5,187 → 5,189, three eras' landings | L26 |
| 6 | `collection-usage-index.json` | On the regenerated authority, as R10 runs it: notes 264,598 → 264,736 in 47 volumes; 83 more in a collection in 29 records, and one in `lot:56D676` (76,140 → 76,224); 47 more with a class in 32 class records, two of them new keys (`601.7111`, `851T.00-TA`; 11,041 → 11,043); records reached 1,834 → 1,835. On the shipped authority, the same less `lot:56D676`'s note, which is L26's measurement exactly. No Subject-Numeric key moves | L26, and its new record |
| 7 | `provenance-flow-index.json` | Collections 49,724 → 49,743 joined, 4,913 → 4,918 pairs, 28,572 → 28,581 same-unit, 1,115 → 1,116 units (`lot:56D581`); classes 16,879 → 16,891 joined, 4,357 → 4,360 pairs, 11,487 → 11,493 same-unit. The same file byte for byte on either authority | L26 |
| 7 | `external-citation-index.json` | On the shipped authority, byte for byte: L26 regenerated it for decision 191 with #1854's notes. On the regenerated one, `coverage.authorityCollectionCount` 3,977 → 3,978 alone; no reference joins `lot:56D676` | L26's record |
| 7 | `resolved-edge-index.json`, `cited-page-map.json` | Both byte for byte, from a full index at 76 built in 228 s (2.9 GB): 38,600 edges into 20,273 documents from 513 volumes; the map's 16,364 pages in 380 volumes naming 18,832 documents | — |
| 7 | `volume-annotations-index.json` | Byte for byte (`INDEX_DB` on that index, `CORPUS_COMMIT=6170e4b32`, the commit the bundled file names) | — |
| 7 | `source-provenance-index.json` | Byte for byte: it reads every `type="source"` element itself, so #1854 does not reach it | — |
| 7 | `administration-profiles-index.json` | Byte for byte | — |
| 8 | `broken-refs-index.json`, and `Planning/cross-ref-validation/`'s report CSV and JSON | All three byte for byte, the index against the bundled copy too: 2,714,299 refs over 744 files, 300 broken in 142 keys, 1,269 more into 57 volumes outside the manifest | — |
| 9 | `cloud-vectors-core.json`, `cloud-vectors-volumes.json`, `keyness-baseline.json`, `keyness-baseline-printed.json` | All four byte for byte, from one run with `VERIFY_PRINTED_WALK=1` (its tokenizers moved into WordCloudKit with #1979, and the OS is 27.2.1 where the files were written under 27.0): in all 553 volumes, 314,616 documents, the printed forms the lemma pass counted are what a walk with no lemma scheme counts, in every lens, under both taggers. 2,258 s, single-threaded, at a 980 MB peak | — |
| 10 | EmbeddingGemma 2's store, read only | `shasum -c SHA256SUMS`: 2,212 of 2,212; `run-manifest.json` the shipped contract (`embeddinggemma-2-Q8_0`, GGUF `2188ac1d…`, 768 dimensions, 3,200 and 480 characters, the prefix with its trailing space, 314,616 documents) | — |
| 11 | the pool, the layout | `pool_docs.py` (11 s): the four matrices byte for byte B2's pool, `doc_f32_768.npy` `d1e05355…`, the committed `sourceMatrixSHA256`. `build_layout.py` (240 s, 5.9 GB peak): `layout.bin` `46799d5a…`, the shipped layout, and `layout-meta.json` the committed one but for its date and timings | — |
| 11 | `semantic-vectors-index.json`, `semantic-vectors-binary.bin`, `semantic-shards-manifest.json`, `semantic-map.bin`, `semantic-map-index.json`, the 553 shards | All five byte for byte, the map's 140 labels among them (counted through WordCloudKit's tokenizer and macOS 27.2.1's lemmatiser), and all 553 shards equal in length and SHA-256 to the bundled manifest; `EXPECT_DIGEST` held (187 s, 5.6 GB peak) | — |

So the moves since 1.0 changed nothing a generator writes: every file is the bundled one, or moves
by the changes L26 made and measured, and by nothing else.

**What it found.** L28 commits nothing but this runbook and its records, so each code defect below
was offered, not taken (decision 183); the owner had both filed that evening, each to be fixed
before R10 runs. Both fixes landed with L61.
- **The manifest generator writes a catalogue with volumes missing, and exits 0** (step 2;
  #2022). A header fetch that fails is logged and its volume left out; six of 553 answered HTTP
  503 at the default eight fetches at a time, and a second run had none. The fix: write nothing
  and exit 1 when `Errors` is not 0, and retry a 429 or a 5xx before counting it.
- **The map's commands read the 300m's store and pool by default** (§4.5; #2023), corrected here,
  and the packer's preflight takes a layout made from either. The fix: the preflight refuses a
  layout made from another store's vectors, before anything is written. The root checkout's
  stale `layout.bin` was replaced with the shipped one on the owner's word.
- **`GITHUB_TOKEN` is not needed** (step 2), though the plan of record's §2 lists it among this
  row's and R10's needs.
- **The authority reads a folder no commit records** (step 6): the root checkout's
  `.cache/volume-sources`.
- **R10's files move figures that documents state as literals** (steps 20b and 20c): the website's
  264,598 notes, and the manuals' and the guide's 3,977 collections.
- **The Subject-Numeric label table owes R10 nothing**: no Subject-Numeric key moves in the usage
  index, and `ShippedLabelTableTests` recounts only those.
- **The brief's figures held**, L26's to the record, with one correction: the bundled external
  citations already carry #1854's notes, since L26 regenerated the file for decision 191, so they
  do not differ by them; on the regenerated authority they differ by its record count alone.

**What R10 takes from it.** Expect L26's moves in the authority, the usage index and the flow index
(above) besides what the corpus brings, and nothing else from code. A control separates the two
only at R10's own base and on the corpus before the release: a row after L26 can change a
generator (L31, merged since, moved a rule into SourceNoteKit and touched two generator cores), so these outputs, made at
`bbe6686c`, are no control for R10, and they were not kept. The measured cost is in §12.

---

## 10b. Path A: documents added to a published volume

Written and rehearsed 2026-12-13 (row L128; §10c has the run). It is for a volume the app already
offers that gains documents: a chapter of a volume published in parts, or documents restored to one.
The plan of record from 2026-12-12 expects the Office's next publication to be of the first kind,
the Argentina chapter of `frus1981-88v16`, whose 78 numbers the file already reserves.

**What differs from a new volume (§10):**
- **Readers have the documents at once,** with nothing derived from them. *Check for Corrections*
  offers the volume's new file, and *Update* indexes it (§1). From the version after 1.1.1, the app tells
  them of a chapter of a volume that comes out in parts, from the Office's day (row L211), and *After an
  Update* then names the documents that came, under the chapter's heading (row L186, #2356). In 1.1.1
  and before, nothing does: the section says *No changes waiting*.
  An update that finishes downloading while the app is closed is indexed at the next launch, from the
  same version on. In 1.1.1 and before, an iPhone or an iPad never indexes it.
- **The volume's shard is replaced, not added.** It goes up the same way, before the build, and the
  versions already out keep their own (step 13, D-c3).
- **No list of volumes grows.** The manifest changes one entry, and "553 volumes" stands wherever it
  is written. The documents' count moves.
- **Most readers will have the new version of the app and the old copy of the volume,** since the app
  updates itself and a volume waits for the reader. The bundled files then name documents that the
  reader's own index has no row for, until they update the volume:
  - A search by meaning counts them: "Of the close matches, 2 aren’t listed: this device’s index
    doesn’t hold those documents."
  - The maps draw them and offer to open them, and the reader then says *Failed to Load*, "Document
    'd72' was not found in the volume." (read in the code, `DocumentLoadError.documentNotFound`, and
    offered to the owner on 2026-12-13 as a thing to mend).

`<scratch>` is a folder outside the repository, `<volume>` the volume that changed, `<corpusCommit>`
the commit `volume-annotations-index.json` names, and `<newCommit>` the Office's newest. The four
scripts are in §10d. Nothing is copied into `FRUSExplorer/Resources/` before A7.

**A0. On the day the file lands, read the chapter as readers' apps will** (row L211), as step 0 of §10 does
a volume: readers are told of it on the Office's own day, whatever state our build is in. Build the tag
readers have for debugging, put the volume's file from before the chapter in the simulator (the Office's
repository, at the commit before the one that added it), and open the app with
`FRUS_UI_TEST_NOW=<the day>T16:00:00Z` in its environment. It reads the Office's real file. Then look at
the note, *Update*, the volume's page before and after, and a document of each kind the chapter has. A
build whose manifest has the chapter already meets it as a new one with
`FRUS_UI_TEST_CHAPTERS_TO_COME=frus1981-88v16/ch2` beside that. What the app misreads is ours to mend.

**A1. Read what changed.** The watch (§2) reports the volume, the chapter, the new documents' numbers
and dates, whether any older document moved, and the Office's own date:

```
git -C ~/Development/frus fetch origin
python3 tools/corpus-watch/corpus_watch.py classify <corpusCommit> origin/master
git -C ~/Development/frus diff <corpusCommit> origin/master -- volumes/<volume>.xml | grep 'corresp='
```

Publishing a chapter turns its line in the file's `revisionDesc` from `<change corresp="#ch11"
from="2022" status="being-cleared"/>` into `<change corresp="#ch11" status="published"
when="2026-09-18"/>`. `when` is the Office's date for it, and the version that brings it isn't
released before that day. Read every other file the list names too: a correction to another volume
comes in with the same runs, by *Phase D for a CORRECTED volume* in §10.

**A2. Two copies of the corpus, so that no checkout moves** (11 seconds and 3.1 GB each):

```
mkdir -p <scratch>/old <scratch>/new
git -C ~/Development/frus archive <corpusCommit> volumes | tar -x -C <scratch>/old
git -C ~/Development/frus archive <newCommit> volumes | tar -x -C <scratch>/new
```

Every run below reads one of the two, so all of them read the same commit, whatever the Office
publishes meanwhile. Expect to take the second copy again before the release is built (§2), and to
repeat A3 to A9 from it.

**A3. The volume's old and new files, each indexed alone and compared** (a few seconds):

```
for side in old new; do
  one=<scratch>/one/$side; mkdir -p $one/volumes $one/index
  cp <scratch>/$side/volumes/<volume>.xml $one/volumes/
  python3 -c 'import json,sys; print(json.dumps([e for e in json.load(sys.stdin) if e["volumeId"] == sys.argv[1]]))' \
    <volume> < FRUSExplorer/Resources/manifest.json > $one/manifest.json
  VOLUMES_DIR=$one/volumes MANIFEST=$one/manifest.json INDEX_DIR=$one/index CORPUS_COMMIT=$side \
    OUTPUT=$one/annotations.json Scripts/heavy.sh .build/release/VolumeAnnotationsIndexGenerator
done
python3 <scratch>/compare-volume.py <scratch>/one/old/index/frus.db <scratch>/one/new/index/frus.db <volume>
```

**Give `INDEX_DIR` a folder of its own.** The two generators that build an index copy each file they
read into `<INDEX_DIR>/volumes`, and first delete one of the same name there. When that folder is
`VOLUMES_DIR` itself, they delete the file they were about to read (met in the rehearsal, on a copy).

What to read in it:
- **No document gone, and none renumbered.** A chapter of a volume published in parts fills numbers
  the file already reserves. If one is gone, stop and tell the owner: readers' notes, highlights and
  citations name documents by those ids.
- **Every new document in** `document_cache`, `document_dates` **and** `page_ranges`, and in
  `document_sources` unless it prints no source note. Open the first and the last in the new file
  and read their heading, number and date against their rows.
- **Each older row that moved, explained.** A new chapter moves front matter (the note on the digital
  edition, the lists of persons and of terms) and nothing an older document holds. An older document
  that moved is a correction as well.

Then run `CorpusStructureSweepGenerator` over `<scratch>/new/volumes`, with `CORPUS_COMMIT` and an
`OUTPUT_DIR` in `<scratch>`. A row its CSV gains is a structure the parser may not know.

**A4. The manifest, offline.** With `VOLUMES_DIR` set, the generator reads the local files and
nothing else, so it can't read a later commit than the other runs. It takes each entry's dates,
status, tags, size and, for a volume that comes out in parts, its chapters from the file, and keeps its
title and editors. **The new chapter has to come out with its day** (`"published" : "2027-03-03"`): the
readers' apps told of it until then by what the old manifest lacked, and stop by what this one says. The
run prints a chapter that the header and the text disagree on. Compare the two files'
`titleStmt` first: if a title or an editor moved, use step 2's online run and its checks.

**A5. The tags.** Every tag of the new manifest is in the taxonomy (this prints `set()`), or step 3
is owed:

```
python3 -c 'import json,sys; known = {t["slug"] for t in json.load(open("FRUSExplorer/Resources/volume-tag-taxonomy.json"))}; print({t for e in json.load(open(sys.argv[1])) for t in e["tags"]} - known)' <scratch>/out/manifest.json
```

**A6. The files that follow the corpus** (A4, then steps 4 and 6 to 9), once for the control and once
for the release:

```
<scratch>/chain.zsh <scratch>/old/volumes <scratch>/control FRUSExplorer/Resources <corpusCommit> shipped <step…>
<scratch>/chain.zsh <scratch>/new/volumes <scratch>/out <scratch>/control <newCommit> <yyyy-MM-dd> <step…>
```

The steps, in order: `manifest sources authority usage external edges annotations provenance
administrations validation flow cloud`. The flows come after `edges` and `validation`, whose page map and
broken references their index is built with (row L171; §10c's rehearsal ran them before). The date is a day on which `<newCommit>` was the Office's newest,
since the exports say so (§9). Read the authority's log for lots it couldn't place (§6). **The control
can be run ahead** (§10, *Beside a control*). Then read what moved in each file with
`json-moved.py`: from the bundled file to the control is the code's, and from the control to the new
file is the Office's, which is the volume's own entries and the totals above them.

**A7. Into place:** the new files over `FRUSExplorer/Resources/`, `validation/`'s report over
`Planning/cross-ref-validation/`, its `broken-refs-index.json` over the bundled one too, and the
authority's report over the one at the repository's root. Then the watch's list of the markup the app
has met, which goes with the annotations' commit (step 7):
`python3 tools/corpus-watch/corpus_watch.py vocabulary`.

**A8. The vectors and the map** (§10's Phase D, by its steps for a corrected volume): D-c0 names the
volume; D-c1 takes its entry out of the store; step 10 embeds the whole volume again, its older
documents with the new; D-c2 is step 11, the pool, the layout and the pack. Then the labels, which
the owner reads (D-2).

**A9. The series maps** (step 12a), once A8's map is in place.

**A10. The new shard, before the build** (step 13): staged, pushed by the owner under a tag, its
commit named in the app, and every file read back. Then that repository's own record (13a).

**A11. What the release states:**
- **The tests' figures** (step 17; §8 lists the ones a chapter moves).
- **The documents' count in the texts** (step 17a), and the figures of 20b and 20c.
- **The published pictures of the map.** A relayout moves every region, so the pictures that show
  regions by name or by place go out of date: `semantic-map` (iPhone, iPad and Mac),
  `browse-clusters`, `browse-clusters-detail` and `browse-clusters-map` (iPad), and
  `series-chronology` and `series-cross-references` (iPad and Mac), all under `Docs/screenshots/`,
  and the store's frame of the map. The manuals describe what each shows, and name its labels.
  Whether to retake them is the owner's.

**A12. The notice of what the version brings** (row L133, decisions 848 and 849). Add the version's
note at the end of `FRUSExplorer/Resources/whats-new.json`, after the ones already there, which stay:
a reader who skips a version still hears what it brought.

```json
{
  "id": "1.1.1-frus1981-88v16-argentina",
  "version": "1.1.1",
  "kind": "documentsAdded",
  "volumeId": "frus1981-88v16",
  "chapters": ["Argentina"]
}
```

- **A new volume's note** (path B) has the kind `volumeAdded`, its `volumeId`, and no chapters. A reader
  whose app told them of the volume on the Office's day, and who closed that note or took it, doesn't
  see this one (`WhatsNewRules.isDone`, row L205). Everyone else does, so it is still written. The same
  goes for a note of chapters, where the reader was told of every one it names (row L211): so `chapters`
  has to give each title as `manifest.json` does.
- **`id`** names the version and what it brings. Never give one a note had before: each device keeps
  the identifiers of the notes it is done with, and a reused one would never show.
- **`version`** is the version being released, `MARKETING_VERSION` after step 18.
- **`chapters`** are the chapters' titles as the volume prints them, each chapter's `<head>`, in the
  volume's order. A chapter's documents restored or added in part are named by their chapter too.
- **The file already holds 1.1.1's note, one of the app's own,** on the longer lists (the owner's answers
  899 and 900): `{"id": "1.1.1-longer-lists", "version": "1.1.1", "kind": "feature", "feature":
  "longerLists"}`. Leave it where it is. Within a version the notice shows the Office's notes first,
  wherever they sit in the file, and a feature's once those are dismissed or taken. A note of another
  feature needs the app to know it first: a case in `WhatsNewFeature`, its sentence in `WhatsNewCopy`
  with an EditableContent block, and its way in `WhatsNewOffer`.
- **What a reader sees,** at the top of Browse on iPhone and iPad and in the Mac's main window while
  no document is open: "The Office of the Historian has published the Argentina chapter of FRUS,
  1981–1988, vol. XVI." Then, on a device whose copy of the volume isn't the catalogue's file, "Update
  the volume to read the chapter." with *Update*; where the volume isn't on the device, "Download the
  volume to read the chapter." with *View Volume*; and where the copy already is the catalogue's file,
  "Your copy already has the chapter." with *View Volume*. After it, on a device that isn't done with
  1.1.1's note, "New in FRUS Explorer 1.1.1" and "A search now lists up to 15,000 results, and a working
  corpus can hold them all." with *Open Search*.
- **The reader's *Not in Your Copy*** comes from A8's `semantic-vectors-index.json`, the app's only list
  of what each catalogue file holds: a document opened from a copy that lacks it, or holds only the
  Office's placeholder for it, offers *Update Volume* where that index lists it. A version shipped
  without A8 would show the Office's placeholder, "This document will be published once its chapter has
  been cleared for publication.", under a link to the published document.
- **Check it:** `WhatsNewTests` (`-only-testing:FRUSExplorerTests/WhatsNewTests`) fails on an
  identifier used twice, a version the app doesn't write, a volume the new `manifest.json` doesn't
  list, a note of documents added that names no chapter, and a feature's note that names a volume or
  no feature. Then read the row on a simulator, with the
  first run finished and the volume's file from before the chapter (the Office's repository, at the
  commit before the one that added it) in the app's `Library/Application Support/FRUSExplorer/Volumes/`:
  the row with *Update*, and the reader's *Not in Your Copy* for one of the chapter's documents.

**A13. The rest** is Phases E and F. The new documents have no subjects, and no people
from the registry, until the Office's own exports include them (D-4). Look at two things readers made
from the volume on a device: an Archives Visit, which derives again when it is opened but not while
it stands open (`ArchiveVisitDerivation.inputSignature` leaves the index's content out), and a saved
search, whose count of new results takes in the added documents.

**A14. Release day** is no earlier than A1's `when`, and nothing is pushed on it. First, on one device
with the version to be released, open the app afresh and search by meaning for a new document's
subject, twice (D-c4): it is found. Then **[owner]** release.

---

## 10c. The rehearsal of 2026-12-13 (L128)

Row L128 of the plan of record from 2026-12-12 followed path A on a change whose answer is known:
`frus1981-88v16`'s Venezuela chapter, 26 documents (`d460` to `d485`), taken as though the Office had
just added it. At the end the corpus is the one the app ships, so every file had to come out the
bundled one, but for what the code has changed since that file was made.

- **The old corpus** was today's with one file made by hand, since the Office never published the
  volume without the chapter: its 26 documents turned back into pending ones, in the Office's own form
  for a chapter still to come; the chapter's line in the revision record as it stood before; its row,
  its tag and the volume's last date taken back; and the persons and terms that only the chapter names
  taken out of their lists.
- **The new corpus** was the corpus clone at `e971439bc`, the Office's newest commit that day, read in
  place.
- **The code** was `v2` at `914354a5`, index version 78, built in release in a checkout of its own.
  Each file was made with its bundled file's day, so that equal content is equal bytes.
- **Nothing went into the tree.** Every output is in a scratch folder, no National Archives quota was
  spent, and no shard was pushed.
- **The Mac** was the M5 MacBook Air, with four other rows' jobs taking turns with the lock. Times are
  each run's own, without its wait, and every run of more than a minute is within a sixth of its time
  on 2026-11-26 (§10a). The control's runs took up to two thirds longer, probably because other sessions
  were at work beside them.

| Path A's step | Run | Time | What came out |
|---|---|---|---|
| A1 | the watch, over the two files | 0.2 s | *26 documents added*, `d460` to `d485`, in "Venezuela"; 88 documents where there were 62, the others as they were; the Office's date, September 18, 2026; path A |
| A2 | one copy of the corpus | 11 s | 3.1 GB |
| A3 | the volume's two files indexed alone, and compared | under a second a side | 26 documents new and none gone. Among the rows that were there before, only the note on the digital edition and the list of terms moved |
| A4 | `manifest.json` | 33 s | the bundled file |
| A5 | the tags | — | all known |
| A6 | `volume-sources-index.json` | 25 s | the bundled file |
| A6 | `collection-authority.json` | 118 s | 3,977 → 3,978 records: `lot:56D676` added, `frus1951v03p1` among `lot:63D351`'s volumes, and one class of the central files where there were two spellings. All the code's |
| A6 | `collection-usage-index.json` | 228 s | notes 264,598 → 264,736; in a collection 76,140 → 76,341; with a class 193,192 → 196,227; classes 11,041 → 11,120. All the code's |
| A6 | `provenance-flow-index.json` | 234 s | references joined by collection 49,724 → 49,863, and by class 16,879 → 17,040. All the code's |
| A6 | `external-citation-index.json` | 531 s | references to a class 37,602 → 37,673, with a class at both ends 31,386 → 31,621; the footnotes read, and the lot and library references, are the same. All the code's |
| A6 | `resolved-edge-index.json`, `cited-page-map.json` | 249 s | the two bundled files |
| A6 | `volume-annotations-index.json` | 129 s | the bundled file |
| A6 | `source-provenance-index.json` | 95 s | 89 notes in 17 volumes joined the central files, 83 of them from *Other / Unclassified*. All the code's |
| A6 | `administration-profiles-index.json` | 118 s | the bundled file |
| A6 | `broken-refs-index.json` and its report | 57 s | the bundled file, and both files of the report |
| A6 | the four files of `CloudVectorsGenerator` | 1,237 s | the four bundled files |
| A8 | D-c0, over 553 volumes | 37 s | names `frus1981-88v16` alone, 62 documents in the store and 88 in the file |
| A8 | the whole volume embedded again | 23 s | 257 pieces of text. 253 are the shipped store's bit for bit, and the other four differ by 0.00005 at most |
| A8 | the pool | 15 s | 314,614 of 314,616 documents' vectors the shipped ones; the other two (`d368` and `d369`) differ by 0.00003 at most |
| A8 | the layout | 227 s | another map of the same documents: 131 regions and not 140, and every place moved (§4.5) |
| A8 | the pack | 182 s | 552 of the 553 shards the shipped ones byte for byte; `frus1981-88v16.vec` differs in 6 of its 45,472 bytes. In the bundled vectors no document's row moved: one bit did, in the volume's own center. The index names another harvest day, and the list of shards another checksum for that one. The map's two files are the new layout's |
| A9 | the series maps, and their pack | 75 s | the dates, the links and the places are the ones #2256 had made, byte for byte. Only the colors follow the map: the six images, and the count of regions in `figures.json` |
| A10 | the new shard, staged in a clone | a second | step 13's check named that one file before the copy and none after it, and the commit held it and the list of shards alone. Nothing was pushed |

**Five files differ from the bundled ones by the code alone.** The source provenance was made on October
10, the collection authority, the usage index and the flow index on October 20, and the external
citations on November 26. The rules they count by have moved since (L26's note extractor, L72's reading
of a note). So read such a file against the control, which ran the same code over the old corpus, and
not against the bundled one. Read that way, no class moved, and the files gained what the chapter
brings: 26 source notes, two files of the Reagan Library that became collections of their own, 15
references between documents, and in its footnotes 18 more references to lots and libraries and 25 to
the Foreign Policy File. 1.1.1 makes the five again either way (the plan of record's decisions 904 and
906), which supersedes §10a's *What R10 takes from it*.

**The usage index was then made once more,** by the tools as they now are: they read a note's class by
its volume's year, as the app's index does (decision 905). All 24,149 of its counts by class and volume then
agree with a full index at version 78, over 196,266 notes and 11,122 classes.

**A chapter can move another volume's rows.** Twelve more notes of `frus1981-88v13` join a collection.
A file that only source notes name becomes a collection once two volumes cite it, and the new chapter
is the second to cite Roger W. Fontaine's files and Robert H. Lilac's. So a difference outside the
changed volume isn't an error by itself: A7 reads it.

**The map can't be checked against the bundled one.** Two vectors that moved by 0.00003 were enough to
draw every document elsewhere, though the same step over the shipped store gives the shipped map each
time. §4.5 has the measures. So any release that embeds anything brings a new map, with new labels to
read and new pictures.

**What it says about the day.** The path holds. A1 to A10 ran as they are printed here, all but the push
and the reading of the new file back from GitHub, and every file but the map came out as expected. Of
A11, the package's suites ran over the files (§8). Its texts and pictures were not rehearsed, nor were
A12 to A14. The plan of record's "about a day and a half" stands, and the reading sets it, not the Mac
(§12).

---

## 10d. The scripts path A uses

Written for the rehearsal of 2026-12-13 and run in it in the form printed here (§10c). This writes the
four into a folder:

```
for f in chain.zsh json-moved.py compare-volume.py dc0.py; do
  awk -v name=$f '$0 == "```" { on = 0 } on { print } $0 ~ "^```[a-z]+ " name "$" { on = 1 }' \
    Planning/New-Volume-Release-Plan.md > <scratch>/$f
done
chmod +x <scratch>/chain.zsh
```

```zsh chain.zsh
#!/bin/zsh
# The files that follow the corpus, made into a folder of their own. Run from a checkout's root, after
# `Scripts/heavy.sh swift build -c release`. Each tool takes the lock by itself, so run it in the background.
# usage: chain.zsh <volumes dir> <out dir> <seed dir> <corpus commit> <yyyy-MM-dd or shipped> <step…>
#   shipped: each file gets the bundled one's own date, so that a control can match it byte for byte
#   <seed dir>: holds the manifest.json and volume-sources-index.json that the two offline runs start from
set -e
volumes=$1 out=$2 seed=$3 commit=$4 day=$5; shift 5
R=$PWD/FRUSExplorer/Resources B=$PWD/.build/release; mkdir -p $out/index
cache=${CACHE_DIR:-$PWD/.cache/volume-sources}      # only the root checkout holds it (step 6)
unset CATALOG_API_KEY GITHUB_TOKEN                  # nothing here asks the National Archives, or GitHub
export VOLUMES_DIR=$volumes MANIFEST=$out/manifest.json COLLECTION_AUTHORITY=$out/collection-authority.json
export CENTRAL_FILES_INDEX=$R/central-files-index.json ADMINISTRATIONS=$R/administrations.json
export HANDOVERS=$R/presidential-handovers.json
run() {                                             # <tool> <the file it writes> [NAME=value…]
  local tool=$1 file=$2 date=$day; shift 2
  [[ $day == shipped ]] && date=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["generated"])' $R/$file)
  env OUTPUT=$out/$file GENERATED_DATE=$date "$@" Scripts/heavy.sh $B/$tool
}
for step in "$@"; do
  start=$(date +%s)
  case $step in
    manifest)    cp $seed/manifest.json $out/; OUTPUT_PATH=$out/manifest.json Scripts/heavy.sh $B/ManifestGenerator ;;
    sources)     cp $seed/volume-sources-index.json $out/
                 run VolumeSourcesIndexGenerator volume-sources-index.json CACHE_DIR=$cache ;;
    authority)   run CollectionAuthorityGenerator collection-authority.json CACHE_DIR=$cache \
                   VOLUME_SOURCES_INDEX=$out/volume-sources-index.json REPORT=$out/collection-authority-report.txt ;;
    usage)       run CollectionUsageIndexGenerator collection-usage-index.json ;;
    flow)        mkdir -p $out/data      # after edges and validation: an index of its own, with their files (row L171)
                 cp $R/{person-authority-index,document-subject-index,decimal-class-labels}.json $out/data/
                 cp $out/cited-page-map.json $out/validation/broken-refs-index.json $out/data/
                 run ProvenanceFlowIndexGenerator provenance-flow-index.json RESOURCES_DIR=$out/data ;;
    external)    run ExternalCitationIndexGenerator external-citation-index.json \
                   DECIMAL_LABELS=$R/decimal-class-labels.json SAMPLE_OUTPUT=$out/external-sample.json ;;
    edges)       run ResolvedEdgeIndexGenerator resolved-edge-index.json \
                   PAGE_MAP_OUTPUT=$out/cited-page-map.json INDEX_DIR=$out/index ;;
    annotations) run VolumeAnnotationsIndexGenerator volume-annotations-index.json \
                   CORPUS_COMMIT=$commit INDEX_DB=$out/index/frus.db ;;
    provenance)  run SourceProvenanceIndexGenerator source-provenance-index.json ;;
    administrations) run AdministrationProfilesIndexGenerator administration-profiles-index.json ;;
    validation)  run CrossRefValidationGenerator broken-refs-index.json OUTPUT_DIR=$out/validation ;;
    cloud)       run CloudVectorsGenerator cloud-vectors-core.json OUTPUT_DIR=$out ;;
    *)           echo "no step named $step"; exit 64 ;;
  esac
  echo "$step: $(( $(date +%s) - start )) s, its wait for the lock included"
done
```

```python json-moved.py
"""What moved between two JSON files, by path. usage: json-moved.py <old> <new> [how many to print]"""
import json, sys

old, new = (json.load(open(path)) for path in sys.argv[1:3])
limit = int(sys.argv[3]) if len(sys.argv) > 3 else 20
moved = []

def name(row):              # a row's own name, so that a row added among others moves nothing but itself
    keys = ("volumeId", "volumeID", "id", "key", "slug")
    return next((str(row[k]) for k in keys if isinstance(row, dict) and k in row), None)

def named(rows):
    return rows and all(map(name, rows)) and len(set(map(name, rows))) == len(rows)

def walk(x, y, path):
    if isinstance(x, dict) and isinstance(y, dict):
        for k in sorted(set(x) | set(y)):
            if k in x and k in y: walk(x[k], y[k], f"{path}.{k}")
            else: moved.append((f"{path}.{k}", x.get(k), y.get(k)))
    elif isinstance(x, list) and isinstance(y, list) and named(x) and named(y):
        walk({name(r): r for r in x}, {name(r): r for r in y}, path)
    elif x != y:
        moved.append((path, x, y))

def short(value):
    text = json.dumps(value, ensure_ascii=False)
    return text if len(text) < 90 else text[:87] + "…"

walk(old, new, "")
print(len(moved), "moved")
for path, x, y in moved[:limit]:
    print(f"  {path}: {short(x)} -> {short(y)}")
```

```python compare-volume.py
"""One volume in two indexes, table by table. usage: compare-volume.py <old frus.db> <new frus.db> <volume>"""
import collections, json, sqlite3, sys

old, new, volume = sys.argv[1:4]
SKIP = {"id", "file_blob_sha1", "file_size_bytes", "changed_at"}       # renumbered, or the file's own

def tables(path):
    db, out = sqlite3.connect(f"file:{path}?mode=ro", uri=True), {}
    for table, sql in db.execute("select name, sql from sqlite_master where type = 'table' order by name").fetchall():
        columns = [c[1] for c in db.execute(f'pragma table_info("{table}")')]
        owner = next((c for c in ("volume_id", "source_volume_id") if c in columns), None)
        if owner is None or sql.startswith("CREATE VIRTUAL"): continue
        document = next((c for c in ("document_id", "source_document_id") if c in columns), None)
        kept, groups = [c for c in columns if c not in SKIP], collections.defaultdict(list)
        for values in db.execute(f'select {", ".join(kept)} from "{table}" where {owner} = ?', (volume,)):
            row = dict(zip(kept, values))
            if "structure_json" in row:                                # its keys come in no fixed order
                row["structure_json"] = json.dumps(json.loads(row["structure_json"]), sort_keys=True)
            groups[row.get(document)].append(json.dumps(row, sort_keys=True))
        out[table] = {k: sorted(v) for k, v in groups.items()}
    return out

a, b = tables(old), tables(new)
for table in a:
    x, y = a[table], b[table]
    print(f"{table}: {sum(map(len, x.values()))} -> {sum(map(len, y.values()))} rows", end="; ")
    if None in x or None in y:                                         # a table with no document of its own
        p, q = (collections.Counter(side.get(None, [])) for side in (x, y))
        print(f"only old {sum((p - q).values())}, only new {sum((q - p).values())}")
        continue
    moved, columns = [k for k in x if k in y and x[k] != y[k]], collections.Counter()
    for k in moved:
        if len(x[k]) != len(y[k]): columns["rows"] += 1; continue
        for r, s in zip(map(json.loads, x[k]), map(json.loads, y[k])):
            columns.update(c for c in r if r[c] != s[c])
    print(f"gone {[k for k in x if k not in y]}, new {sum(k not in x for k in y)}, "
          f"moved {moved[:12]} {dict(columns)}")
```

```python dc0.py
"""The volumes a vector store no longer describes. Run from a checkout's root. usage: dc0.py <store> <volumes dir>"""
import gzip, json, os, sys

sys.path.insert(0, "tools/semantic-harvest")
from harvest_embeddings import extract_documents

store, volumes = sys.argv[1:3]
heads = sorted(name for name in os.listdir(store + "/vectors") if name.endswith(".head.json"))
for head in heads:
    volume = head[:-len(".head.json")]
    xml = open(f"{volumes}/{volume}.xml", encoding="utf-8", errors="replace").read()
    now = {d: text for d, _, text in extract_documents(xml)}
    rows = gzip.open(f"{store}/text/{volume}.jsonl.gz", "rt", encoding="utf-8")
    was = {r["d"]: r["t"] for r in map(json.loads, rows)}
    if list(now.items()) != list(was.items()):
        print(f"{volume}: {len(was)} -> {len(now)} documents; new {[d for d in now if d not in was]}; "
              f"gone {[d for d in was if d not in now]}; "
              f"text moved {[d for d in was if d in now and was[d] != now[d]]}")
print(len(heads), "volumes read")
```

---

## 11. Decisions the owner has made *(2026-09-02)*

All five decided in one sitting, and they simplify the plan:

| # | Decision | Consequence |
|---|---|---|
| **D-1** | ~~**Leave the gap silent.** The runbook will be prioritised so the publication-to-release gap is minimal.~~ **Changed 2026-12-28 by the owner's answer 933, "List and announce it"** (row L205). | **From the version after 1.1.1 on, the app lists a new volume on the Office's own day and says so in Browse**, with nothing derived from it, and its page says what waits (§1). Our release still brings the rest, so the gap is still kept short. *Before that:* no screen showed `newlyAvailable`, whose comment stopped claiming a badge on 2026-09-04 (#1191); exports have read it since L118; from 1.1.1 a version says what it brings once the reader has it (decisions 848 and 849 of the plan of record from 2026-12-12, row L133), as it still does; and for 1.1, decision 148 of the plan of record from 2026-11-25 let the volume wait for the Collections overhaul. |
| **D-2** | **Rebuild the map** every release. | §4.5's relayout is a fixed step of Phase D, and the cluster-label review is budgeted, not optional. |
| **D-3** | **Harvest guard before** the release. | Done — PR #1177 (R-2), which shipped three guards. |
| **D-4** | **Ship without the downstream enrichment data** when the upstream drops lag. | Phase E is deferrable per release; subject tags and the person crosswalk degrade per volume. |
| **D-5** | **Ship with each release**, not batched. Publication will not be frequent enough for batching to be reasonable. | Every fixed cost in §12 is paid per volume. The plan's minimum-viable-release path (§12) is the expected shape, not the fallback. |

*The original decision table, for the record:*

### 11a. Decisions as they were posed

| # | Decision | Why it matters |
|---|---|---|
| **D-1** | Surface `newlyAvailable`, or leave the publication-to-release gap silent? | §1. The only change that helps a reader before our build ships. |
| **D-2** | Rebuild the map, or accept the map going dark for a release? | §4.5. There is no third option; "leave the map alone" is not one of them. |
| **D-3** | Do W-1 (harvest-contract guard) before or after this release? | §4.2. Before is cheap; after is cheap only if the release went well. |
| **D-4** | Ship without subject tags / person crosswalk for the new volume if the upstream drops lag? | §2. Both degrade per-volume; the alternative is holding the release for repos we do not control. |
| **D-5** | Batch several volumes into one release, or ship each as it appears? | Every fixed cost in this plan — 50–60 min of cloud vectors, 15 min of layout, the label review, the test re-measurement, a TestFlight cycle — is **per release, not per volume**. Batching is strictly cheaper; the cost is that readers wait. |

---

## 12. Effort

**Path A, as measured by the rehearsal of 2026-12-13 (§10c),** on the M5 MacBook Air, with four other
rows' jobs taking turns with the lock. The compute times are measured, all but A10's. The times of
attention are estimates.

| Steps | Compute | Attention |
|---|---|---|
| A1 to A5: what changed, and the manifest | under a minute, after two and a half to build the tools from empty | half an hour |
| A6 and A7: the files that follow the corpus, one run of each | 50 minutes, 21 of them the cloud vectors; the control is as much again, and can be run ahead | an hour or two, reading what moved |
| A8: the vectors and the map | 8 minutes: the survey 37 s, the embedding 23, the pool 15, the layout 227, the pack 182 | an hour or two, most of it the map's labels, which the owner reads |
| A9: the series maps | 1¼ minutes, for the drawing and its pack | a few minutes |
| A10: the new shard, and the app's address | about five minutes, to read every file back | a quarter of an hour, and the owner's push |
| A11 to A13: tests measured again, the texts, the pictures | 40 minutes: the package's suites, the unit target and the Mac build, about 20 a pass, once to find what moved and once at the landing | half a day |
| A14: release day | — | the owner's, with one search on one device first |

**The plan of record's "about a day and a half" for R15 holds for path A.** The Mac isn't what sets it:
one pass of every run is an hour and five minutes, and the control and the test runs bring its time to
about two hours and a half, all of which can go on while something else is read. The attention above is a working day.
The rest is the owner's: the map's region names, the push, the figures on the website, the pictures,
and the day itself.

**Path B, a new volume, is the same runs and more reading.** It wasn't rehearsed this time. §10a has the
times of 2026-11-26 for the files, and this Mac embeds a whole volume in a few minutes at most, so no
second machine is needed. What it adds is attention: A3's sweep over a file the parser has never read,
the second half of §8's tests, and "553 volumes" wherever a text says it, the store listing and the
website among them (step 17a).

**Every release pays this whole, however few documents it brings** (D-5), since every step but the
embedding reads the whole corpus.

### Minimum viable release, if the calendar collapses

Ship the manifest + the Tier-1 artifacts that are cheap and mechanical (Phases A, C, D) and
explicitly defer Phase B's NARA chain and Phase E. The new volume then reads, searches, appears in
every browse surface, has semantic vectors and a map placement, and shows **unresolved** for any
archival unit the bundle cannot answer — which is the app's existing, honest degradation, not a new
one. What must **not** be deferred: the semantic pack (or the volume is absent from search by
meaning and the map), the shard push (or its fetch 404s), and the map relayout (or the map goes
dark for everyone).

---

## 13. What this plan does not cover

- **Corrected volumes.** OH revises published volumes, and a correction changes every corpus-derived
  artifact exactly as a new volume does — but it also invalidates already-downloaded copies on
  device. `VolumeUpdateChecker` compares the live git blob SHA against the local file and surfaces
  updatable volumes in both storage hubs. What happens to a reader's notes and highlights anchored
  into a document whose text moved is **now designed** —
  `Completed/Volume-Update-Annotation-Integrity-Design.md`, written 2026-09-02 and since shipped
  whole (R-5, P1–P3b) — and its P1 (record the
  per-document change set at re-index time) is worth shipping **in the same release as the next
  volume batch**, because a revision table that starts recording before the first correction lands
  is one that can answer the question the first time it is asked.

  **THE ARTIFACT SIDE IS ANSWERED — R-1a, 2026-09-07.**

  ***Q1: should a re-download force a re-index? It already does, unconditionally — there is no work
  to invent here.*** Both hubs' `updateVolume` are byte-identical and do one thing: `enqueueDownload
  (force: true)`. `force` bypasses only the already-downloaded guard; the re-index is the download
  manager's completion callback (`onVolumeDownloaded`, wired in `FRUSExplorerApp` — drop the AST
  cache, then `indexVolume`). `indexVolume` has exactly one guard, file existence: no already-indexed
  short-circuit, no digest test, no version test. It re-parses and re-stores every time.

  What was wrong was the *scrubbing* around it, and R-1a fixed it: `document_dates`, `persons`,
  `terms` and `document_sources` are per-volume tables written with plain `INSERT OR REPLACE`, so a
  correction that REMOVED a person, term, dated document or source note stranded that row forever —
  while `auxDeleteVolume` scrubs all four, which made *delete-then-re-download* clean and *Update*
  not. The `persons` case was the worst: the rollup drift check is a **count**, so a removal leaves
  the count unchanged and the materialised rollup never rebuilds, not even at next launch.

  ***Q2: how a changed document count propagates. It is not a row-order problem.*** Row order is
  safe by construction and that was checked numerically, not assumed: the index's 552 volume rows
  are in `volumeId` order with `rowOffset` exactly cumulative over the per-volume counts, and
  identity is read from the run-length segments rather than derived from position. §5's *"nothing is
  silently wrong"* holds **for the build**.

  **The device is where it bites, and one case is silent.** Three checks exist on a shard, and only
  one moves with a correction:

  | check | covers |
  |---|---|
  | provenance digest | model / dims / chunking / pooling / quantization — **no corpus term** |
  | `expectedDocumentCount` | document count only |
  | length | the file against **its own header** |

  Measured over all 552 shipped shards, `bytes == 64 + n × (512 + 4)` holds **552/552**, and 96
  byte-lengths are already shared by more than one volume — so shard length is a bijection with
  document count and cannot distinguish two editions of the same size. The manifest's per-shard
  SHA-256 is the only byte-exact proof and is checked **at fetch only**; nothing re-verifies a file
  already on disk, and `purgeIfGenerationChanged` compares the corpus-free provenance digest — the
  one field `EXPECT_DIGEST` exists to hold constant across a re-pack. So:

  - **count changes** → shard refused, the volume left out until its own shard arrives (D-c3; this
    said "degrades to Tier 1" until 2026-12-13), self-heals. Correct.
  - **count unchanged, text edited or documents renumbered** → **accepted silently**, and scores come
    from the previous edition's vectors. This is the one to fix; see the new row R-1c.

  **And there is a window nobody had named.** The index, binary and map are *bundle* resources; the
  volume text is *live*. A correction reaches a device with no app update, so between the correction
  and the next release the local TEI describes edition N while every bundled semantic artifact
  describes N−1, and nothing compares them. An added document has no row and reads as unvectorised;
  a removed one still occupies a row and is cut at `limit` **before** the `document_cache` fence, so
  each phantom silently *shortens* a neighbour list rather than yielding to the next real candidate.
  **This window cannot be fixed, only disclosed** — the vectors for the corrected text do not exist
  until someone re-runs the harvest. *(Both user manuals disclose it, in their passages on the
  vectors: "Related Documents' semantic matches, search by meaning and the map go on describing the
  earlier text of that volume until an app update brings vectors made from the corrected text.")* A
  search by meaning inside a chosen set of documents also counts the added ones as having no vector
  (`SemanticQuerySearcher.Results.withoutVector`).

  ***The release rule this produces:*** a corrected volume's shard must be re-published **and devices
  must be made to re-fetch it**. ~~Today nothing does.~~ Since R-1c the per-shard purge does
  (`SemanticShardStore.purgeShardsFailingBundledDigest`), and §10's "Phase D for a CORRECTED
  volume" is the runbook for the publishing half.
- **A volume that will not parse.** `LocalVolumeCatalog.entry` returns `nil` rather than inventing
  a title, and the volume goes unlisted. ~~Fine for side-load; unexamined for the catalogue path.~~
  **Answered for a new volume 2026-12-29** (row L205): one whose header can't be read, has no title or
  names another volume isn't listed, and is read again only when its file changes. One whose header
  reads and whose text doesn't is listed, and its download then fails to index, as a correction's
  would. Step 0 is there to find it first.
- ~~**The `newlyAvailable` doc-comment defect** is recorded here (§1) but not filed.~~ **Fixed
  2026-09-04** (#1191): the comment says the bucket is computed and rendered nowhere, by D-1, and
  that surfacing it means growing a consumer. Struck on 2026-11-26 (L28), a refresh late.
- ~~**Whether any persisted user state names a semantic cluster id.**~~ **ANSWERED 2026-09-07 (R-1b),
  and it found a live defect rather than a clean negative.**

  **Exactly one carrier exists**, and four independent sweeps plus an adversary could not find a
  second: `SemanticMapRequest.focusClusterID`. It is not in SwiftData (all 23 `@Model` types read
  property-by-property, including the Codable blobs — `SavedSearch.parametersData` decodes to 26
  fields with no semantic filter at all), not in UserDefaults, `@AppStorage`, `SettingsKeys` or
  `SyncedPreferences`, and not in Handoff — `AppActivityTypes.Key` has no cluster entry, so the
  field is dropped outright. It reaches durability through **SwiftUI value-based window
  restoration** (`WindowGroup(for: SemanticMapRequest.self)`), iOS/iPadOS only, and only where a
  second window really exists.

  **The guard beside it was real, unbypassable, and inert against exactly this release.** It
  compared `focusClusterDigest` against the map's `provenanceDigest` — the **vector family** pin,
  whose preimage is model, model-file SHA, dims, chunking, prefix, pooling and quantization. No
  corpus, no layout, no document count. Adding a volume re-derives every cluster id and repacks
  under the *same* family — §5 requires that, and `EXPECT_DIGEST` enforces it — so the digests
  matched, the guard passed, and a restored window would focus whatever different cluster now wore
  the number. One digest was answering two questions, *"are these vectors compatible"* and *"are
  these the same clusters"*, and only the first was in its preimage.

  **Fixed** by pinning on `SemanticMapArtifacts.MapIndex.layoutIdentity`
  (`provenanceDigest:generated:documentCount`) at both ends. `generated` carries the weight;
  `documentCount` alone would not, because a **corrected** volume (below) can relayout without
  changing how many documents are placed.

  **And the test that named this scenario was a tautology.** `regionFocusDigestGuard` asserted
  *"ids re-mint per generation — a stale focus must open the map unfocused"* while comparing `"abc"`
  against `"def"` — in the scenario those words describe the two strings are IDENTICAL, so anyone
  grepping the suite for the protection found it and concluded it was covered. Replaced by
  `regionFocusRefusedAcrossRelayout`, which drives the **shipped artifact** and asserts the two
  family digests are EQUAL, so the refusal is meaningful rather than trivially true.

  One thing that is NOT this defect class, recorded so it is not re-raised: `WorkingCorpus` rows
  saved from a cluster store **materialised document keys** and take their name from the cluster's
  label terms. That is a frozen snapshot, not a pointer — a rebuild cannot re-aim it. At worst the
  name reads as a stale description of a set that is still exactly the documents captured.

---

*Document history*
*1.0 — 2026-09-01: written against `6d6aeb5`, ahead of OH's end-of-year release.*
*1.1 — 2026-11-26: rehearsed at `v2` `bbe6686c` and refreshed from the run (L28; §10a). The
refreshes of 2026-10-01 and 2026-10-10 are recorded in the head and carry no number here.*
*1.2 — 2026-12-13: refreshed at `v2` `914354a5`; path A, documents added to a published volume,
written as a path of its own (§10b) and rehearsed (§10c) (L128).*
