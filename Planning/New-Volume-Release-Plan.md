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

**What this document is for.** When OH publishes a volume, the work is not "add a row to the
manifest". It is a **release**: 45 bundled data resources, 56.7 MB of them (56,657,409 bytes,
counted 2026-12-01; 36 when this was written — `accession-series-index.json`,
`subject-numeric-labels.json`, `keyness-baseline-printed.json`, `cited-page-map.json`,
`volume-annotations-index.json` and the series maps' four have joined), of which 25 are derived
from the corpus and rebuilt every release; one owner-run neural harvest on a second machine;
two Python layout stages (the semantic map's, and since #2119 the series maps', whose run the
app's bundle now carries); a shard published to a *different repository*; a set of artifact-pinned
tests that will fail by design; and — when this was written — ten strings of user-visible copy
that hard-coded `552` (§7.1: all nine that would have gone false now derive their numbers). This plan enumerates all of it, in the order it has to happen, with the
traps found by reading the code rather than by assuming.

---

## 1. The fact that shapes everything: this needs an app release

**A newly published volume is invisible in the app until a new build ships.** Not degraded —
invisible.

`ManifestStore.fetchLiveManifest()` does fetch the live GitHub listing at launch and does diff it
against the bundled manifest, producing three buckets: `known`, `newlyAvailable`,
`noLongerPublished` (`FRUSExplorer/Models/Manifest/ManifestStore.swift:377`). The doc comment on
`newlyAvailable` says it is "Displayed with a 'newly available' badge in the Browser and download
views" (`ManifestStore.swift:24`) and the store's own header repeats it (`:79`).

**That claim is false in this tree.** `newlyAvailable` has exactly one consumer outside the file
that defines it — `ManifestStoreTests.swift:131`, which checks that its `id` equals its filename.
No view reads it. Every screen that lists volumes reads `diffResult?.known ?? bundledEntries`,
which is *bundled ∩ live* — the Browser (`BrowserViewModel`), both storage hubs
(`VolumesStorageHubView`, `MacVolumesStorageHub`), onboarding, custom scopes, background
summarisation, `DocumentView`. A volume that is live but not bundled is in none of those sets.

So on release day, before we ship anything:

| Route | Works? | Notes |
|---|---|---|
| In-app download of the new volume | **No** | Not in `known`; no surface reads `newlyAvailable`. |
| Side-load the XML by hand | **Yes** | `.fileImporter` in both hubs (`VolumesStorageHubView.swift:175`, `MacVolumesStorageHub.swift:184`); `LocalVolumeCatalog.entry(volumeId:url:sizeBytes:)` mints a full `.sideloaded` manifest entry from the volume's own `<teiHeader>` — title, dates, editors, tags, document count — and files it in the right subseries. It indexes, renders and searches. |
| Everything derived | **No** | Semantic vectors, word clouds, subject profiles, archival analytics, cross-reference edges: all keyed to bundled artifacts that do not know the volume exists. |

**Decision D-1 (owner, cheap, ~S):** whether to make `newlyAvailable` visible — a row in the
storage hubs that says "published since this app version; use Add Volumes to side-load, or update
the app" — so that the gap between OH's publication and our release is *explained* rather than
silently empty. This is one small view change and it is the only thing in this plan that helps a
reader on the day of publication rather than the day of our release. It is not free of risk: a
"newly available" row that offers no button is a support question, and one that offers a download
button would hand the reader a volume with no derived data at all, which is precisely the
degradation the rest of this plan exists to avoid.

---

## 2. The trigger, and the four upstream clocks

The corpus itself is one input. Three others move on their own schedules, and two of them
**routinely lag OH's volume publication**. Nothing in this plan can pull them forward.

| Input | Source | Consumed by | Lag risk |
|---|---|---|---|
| Volume TEI XML | `HistoryAtState/frus`, `volumes/` | everything | none — it *is* the trigger |
| Tag taxonomy | `https://history.state.gov/tags/all` (HTML, scraped by `TaxonomyFetcher`) | `volume-tag-taxonomy.json` | low; new tags usually land with the volume |
| Subject mappings | `frus-subject-taxonomy/exports/document_subjects.json` (OH public-domain hand-off; shipped drop is dated **2026-08-20**, md5 `7f2e7b1b…`) | `document-subject-index.json`, `volume-subject-profiles-index.json` | **high** — a separate export cycle |
| Person registry | `HistoryAtState/people` + `frus-name-authority` (`persons-complete.xml`, `merge_audit_report.csv`) | `person-authority-index.json` → `pocom-index.json` | **high** — separate repos, separately re-minted |

The NARA record-group harvest (4.5 GB at `HARVEST_DIR`, gitignored, one machine) is **not** on this
list: it describes the archives, not the corpus. It matters only in the narrow case in §6.

**Consequence.** The release can ship with a new volume that has full text, full search, full
semantic coverage and full archival analytics but **no subject tags and no person-authority
crosswalk**, because those two depend on drops we do not control. That is an acceptable, honest
partial state — both features degrade per-volume rather than globally — but it must be a decision,
not a discovery. See D-4.

---

## 3. The artifact inventory

45 bundled data resources (40 `.json`, 5 `.bin`) since #2119 (row L76, 2026-12-01) added the
series maps' four; 41 (39 `.json`, 2 `.bin`) when counted in `FRUSExplorer/Resources` on
2026-11-26, where the count of 2026-10-01 was 38: `keyness-baseline-printed.json`,
`cited-page-map.json` and `volume-annotations-index.json` joined after it. Classified by what a
new volume does to them: 25 in Tier 1, 5 in Tier 2, 11 in Tier 3 and 4 in Tier 4.

### Tier 1 — corpus-derived, must be regenerated (25 artifacts, 14 generator runs)

| Artifact | Generator | Notes / cost |
|---|---|---|
| `manifest.json` | `ManifestGenerator` (`GITHUB_TOKEN` optional: step 2) | The gate. Defines the shippable set for every generator below. Sorted by `volumeId` — see §5. **A run with a volume it could not read writes nothing and exits 1, naming it** (#2022, L61; until then it wrote the file without the volume and exited 0): read its `Errors:` line all the same (step 2). |
| `volume-sources-index.json` | `VolumeSourcesIndexGenerator` | Corpus front-matter Sources + offline lot resolution against `central-files-index.json`. Needs `CATALOG_API_KEY` only if the new volume names lots the bundle cannot answer. |
| `collection-authority.json` (+ report) | `CollectionAuthorityGenerator -c release` | Re-clusters the whole cross-volume authority. **Ids can move** — #696's `president's `→`presidential ` fold once killed 28 collection ids covering 2,040 documents. Everything downstream must be rebuilt from the *new* authority, never from a stale export. |
| `collection-usage-index.json` | `CollectionUsageIndexGenerator -c release` | Reads the authority. 645,052 bytes today (630 KiB, the figure `CLAUDE.md` gives as "630KB"). |
| `external-citation-index.json` | `ExternalCitationIndexGenerator -c release` | Reads the authority **and** `decimal-class-labels.json`. |
| `provenance-flow-index.json` | `ProvenanceFlowIndexGenerator -c release` | Reads the authority. |
| `resolved-edge-index.json`, `cited-page-map.json` | `ResolvedEdgeIndexGenerator -c release` (`PAGE_MAP_OUTPUT` names the map's path) | **One run writes both**, from the one full index it builds (`INDEX_DIR` keeps it), and they are committed together: a device resolves a printed page of another volume from the map alone, so the two must come from one map. **Changes for existing volumes too**: cross-volume citations *into* the new volume become resolvable, and the new volume's own outbound citations add inbound edges to documents in volumes already shipped. The map records the index version (`PageSpanResolverTests.theShippedMap` holds it to `currentDateIndexVersion`), so every index bump regenerates it too. |
| `volume-annotations-index.json` | `VolumeAnnotationsIndexGenerator -c release` (`CORPUS_COMMIT` required) | What each volume's editors annotated (`Planning/Editors-Annotations-Design-2026-11-06.md`). The new volume needs its row. The categories the app reads are counted from a full index of the catalogue: run it after `ResolvedEdgeIndexGenerator` with `INDEX_DB` set to the index that run kept with `INDEX_DIR`, so the corpus is indexed once. **Every index bump regenerates it too**, since the version it records must be the current one. |
| `broken-refs-index.json` | `CrossRefValidationGenerator -c release`, then `cp Planning/cross-ref-validation/broken-refs-index.json FRUSExplorer/Resources/` | Same two-way effect: refs that were `unknownVolume` may now resolve. Do **not** point `OUTPUT_DIR` at `Resources` — that dumps the CSV and report into the bundle. |
| `source-provenance-index.json` | `SourceProvenanceIndexGenerator -c release` | Schema 2; per-volume table must gain a row or `supportsVolumeScope` degrades. |
| `administration-profiles-index.json` | `AdministrationProfilesIndexGenerator -c release` | `administrations.json` already runs through Trump-2, so no table edit is needed for any volume OH could plausibly publish. |
| `cloud-vectors-core.json`, `cloud-vectors-volumes.json`, `keyness-baseline.json`, `keyness-baseline-printed.json` | `CloudVectorsGenerator -c release` | **One run, four files — regenerating one alone is a mistake the artifact tests catch.** The fourth, since #1608, is the keyness reference counted as printed. ~50–60 min measured in August 2026; about 21 min on the M5 MacBook on 2026-10-12, and about 52 of processor time with `VERIFY_PRINTED_WALK=1`. |
| `semantic-vectors-index.json`, `semantic-vectors-binary.bin`, `semantic-shards-manifest.json`, `semantic-map.bin`, `semantic-map-index.json` | `SemanticVectorsGenerator -c release` | §4 and §5. The long pole. |
| `series-dates.bin`, `series-links.bin`, `series-layout.bin`, `series-maps-index.json` | `tools/series-maps/build_series_maps.py`, then `SeriesMapsGenerator -c release` (step 12a) | The series' chronology and cross-reference graph beside the semantic map (#2119). **In the map's row order and pinned to its `layoutIdentity`**, so every relayout of the map makes them again, and the app treats a set made for another map as absent. One run writes the website's images, `figures.json` and the data the packer reads, and the four files are committed with the images. 4,949,176 bytes of binaries at corpus `216cdb76`, beside an index of about 3 KB. |

### Tier 2 — gated on an upstream drop we do not control (5)

`document-subject-index.json`, `volume-subject-profiles-index.json` (both from the OH subjects
export); `person-authority-index.json`, `pocom-index.json` (both from the people registry, and in
that order — `POCOMIndexGenerator` reads the authority index to decide what is worth bundling);
`volume-tag-taxonomy.json` (`TaxonomyGenerator`, scraping `history.state.gov/tags/all`).

The taxonomy is the mild case: it is cheap, it usually lands with the volume, and a missing tag
degrades to a tag the Browser cannot name rather than to a broken surface. The other four are the
ones that can hold up a feature for the new volume alone.

Regenerating the person authority **changes rollup outcomes for ~90 of 62,818 records**, so
`IndexingPipeline.currentPersonRollupVersion` (currently 10, `IndexingPipeline.swift:1351`) must be
bumped in the same commit. That forces a one-time re-consolidation on every device.

### Tier 3 — NARA-derived; touch only if the new volume cites something new (11)

`central-files-index.json`, `lot-claimants-index.json`, `series-facts-index.json`,
`presidential-library-catalog.json`, `digitized-ranges-index.json`, `roll-scans-index.json`,
`curated-lot-resolutions.json`, `curated-library-resolutions.json`, `decimal-class-labels.json`,
and the two this list did not carry until 2026-10-01: `accession-series-index.json` (#1203; read
from the record-group harvest, and nothing in the app reads it) and `subject-numeric-labels.json`
(#1251; parsed from the Department's 1963 and 1965 handbooks, with its reach floors measured
against `collection-usage-index.json`). See §6.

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

`harvest_embeddings.py` skips every volume whose `head.json` exists. Harvesting one new volume is
therefore **on the order of a minute**, not the measured 6.1 h a full corpus run took (derived:
366 min ÷ 552 volumes ≈ 40 s for an average volume; a large modern volume is above average).

The packer refuses to paper over a gap: `SemanticVectorsRunner` throws
`RunError.volumeMissingFromStore` for any manifest volume with no store entry
(`SemanticVectorsRunner.swift:166`). So the manifest and the store must move together — you cannot
ship a 553-volume manifest against a 552-volume store.

### 4.2 THE HAZARD: an incremental harvest silently rewrites the store's contract

`harvest_embeddings.py:317–333` assembles `run-manifest.json` from **this invocation's
environment** and writes it unconditionally at the end of the run. There is no comparison against
the manifest already in the store.

The packer builds the family provenance digest from that file — model, GGUF SHA-256, dims,
`chunk_chars`, `overlap_chars`, `prefix`, pooling, quantization
(`SemanticVectorsRunner.swift:129–144`). Per volume it validates **only `model` and `dim`**
against each `head.json` (`SemanticRawStore.swift:230`). `prefix`, `chunk_chars` and
`overlap_chars` are never cross-checked per volume.

So a resumed harvest that forgets `PREFIX="title: none | text: "` (trailing space included):

1. embeds the new volume under a different contract — no error, no warning;
2. rewrites `run-manifest.json` with `prefix: ""`;
3. packs cleanly, with a **different provenance digest for the entire corpus**;
4. and every installed device hits `.provenanceMismatch` on its downloaded shards and re-fetches
   **all of them** — 162.3 MB — to get vectors that are now a mixture of two prompts.

Mitigation, and it is not optional:

- **Before the run:** `cp ~/frus-semantic-raw/run-manifest.json /tmp/run-manifest.before.json`
- **Run the exact Phase-3 command line** from `tools/semantic-harvest/README.md`, unchanged, with
  `MODEL`, `MODEL_FILE` and `PREFIX` all set. The GGUF file must still be on disk at the same path
  with the same SHA — the packer refuses a `model_file_sha256` that is not 64 hex, but it cannot
  tell you that you hashed a *different* file.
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

`SemanticShardFetcher.defaultBaseURL` is
`https://raw.githubusercontent.com/joshbotts/frus-semantic-vectors/main/generations/89481b18/shards`
since B4 (`SemanticShardFetcher.swift:60`); through build 50 it was `…/main/shards`, which those
builds still read. The new volume's `.vec` must be **pushed to that repo before
the app build reaches users**, or every device that downloads the volume gets an HTTP 404 on its
shard fetch. That repository is outside this one and outside this session's scope; it is an owner
step.

The 552 existing shards are unaffected: a repack is byte-identical (verified 2026-08-12 across all
three artifact kinds and all 552 shards), so their SHA-256s in `semantic-shards-manifest.json` do
not move and no device re-downloads anything.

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

`BundledSemanticMap.prepare()` passes `expectedDocumentCount: vectorIndex.documentCount` into the
map reader (`BundledSemanticMap.swift:94`), and `SemanticMapReader.init` throws
`malformedArtifact("map places N documents, the vectors have M")` on a mismatch
(`SemanticMapReader.swift:72`). Adding a volume changes the vector artifact's document count.
Therefore a stale `semantic-map.bin` is **refused cleanly** — no misplaced documents, no wrong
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
neither. The committed `layout-meta.json` of 2026-10-15 names neither, so the pack refuses it until
step 11 writes a new one. **And a gitignored `layout.bin` can outlive its `layout-meta.json`**: until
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

What that costs, from the measured 2026-08-12 run: PCA + UMAP 6.6 min + HDBSCAN 8.2 min ≈ **15 min
of compute**, and then the part that is not compute — **179 clusters get re-derived and re-labelled**.
`random_state` is pinned, so a rebuild over *identical* input reproduces itself; a rebuild over
input with one more volume does not. Cluster count, cluster membership, cluster ids and the c-TF-IDF
labels can all move. Every document on the map moves.

Three consequences worth deciding in advance:

- The label pass has a **known failure mode that passed review by eye**: the first artifact's
  labels were pronounced historically coherent and 168 of 179 were wrong, caught by a unit fixture
  rather than by reading them. Budget a real check of the new labels, not a glance.
- Anything a user has saved that names a cluster id is invalidated. (Verify before release
  whether any persisted state does — `ClustersBrowseView` and the map sheet are the surfaces to
  check.)
- **Ordering trap:** `pool_docs.py` orders volumes by `sorted(os.listdir(store/vectors))`
  (`pool_docs.py:58`) while the packer orders by manifest order (`ManifestWriter` sorts by
  `volumeId`). They agree only while the store and the manifest hold the same set. Harvest the new
  volume *and* refresh the manifest **before** pooling. If they disagree the packer catches it —
  `SemanticMapPacker` checks both the byte length and the document count
  (`SemanticMapPacker.swift:95,137`) — but it catches it at the end of a 15-minute Python stage.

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

---

## 5. The row-order hazard

`manifest.json` is sorted by `volumeId` (`ManifestWriter.swift:37`, "sorted for deterministic diffs
between releases"). A new volume therefore inserts **in the middle**, not at the end — `frus1977-80v28`
lands between `v27` and `frus1981-88v01`.

`SemanticVectorsRunner` accumulates `rowOffset` in manifest order (`:162`, `:197`), so every volume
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
  bundled index (`SemanticVectorReaders.swift:146-152` — *"row k is the kth document of that volume
  in the bundled index's order"*). Change that volume's document set, count or order and row *k* is
  a different document. See §13.

---

## 6. When the NARA chain has to move

Only if the new volume's source notes name archival units the bundle cannot resolve. Check first,
run second: after `VolumeSourcesIndexGenerator`, read its log for lots it could not answer, and
check the Source Explorer export summary for a rise in `notInBundle`.

If it does, the run order is non-negotiable and is documented at length in `CLAUDE.md`:

```
CATALOG_API_KEY=… swift run VolumeSourcesIndexGenerator        # resolve the new lots live
FOLD_VOLUME_SOURCES=1 swift run CentralFilesIndexGenerator     # absorb them into central-files
PRUNE_FLAGGED_LOTS=1 swift run CentralFilesIndexGenerator      # re-apply the #321 refusal
swift run -c release VolumeSourcesIndexGenerator               # re-derive; lotsToWrite should empty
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

Nine of them become false. Each is a `String(localized:)` default value:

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

`CollectionRelations.coverageEras` is a hardcoded 19-bucket table whose last span is
**(1989, 1992)** (`CollectionRelations.swift:196–200`). `eraIndex(forMidpointYear:)` **clamps** to
the last bucket rather than returning `nil` (`:223`), and `ArchivalEraBand.band(forMidpointYear:)`
inherits that clamp (`ArchivalAnalyticsAxes.swift:385`).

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
semantic packer accumulates subseries centroids the same way (659 centroids = 552 volumes + 107
subseries; both counts move).

The only thing to verify by eye is the subseries **label and sort position** in the Browser for an
id shape the corpus has not carried before.

---

## 8. Tests: what will fail, and the rule

Regenerating the artifacts will fail a family of tests that pin corpus-scale numbers. This is the
suite working as designed — those assertions exist so that an artifact cannot change without a
human looking. Known examples:

**Corrected 2026-09-10, after this list was used for the first real ingest** — three of its rows
pointed at fixture literals no regeneration can reach, and the strongest real guard was missing.
What actually failed, in the order it surfaced:

| Test | Assertion | Moved |
|---|---|---|
| `BundledKeynessBaselineTests.generatedOverTheWholeCorpus` | `provenance.volumeCount == manifest.count` | **The one this list omitted, and the first to fail.** It compares the artifact against the manifest rather than against a literal, so it fires the moment the manifest grows and clears itself when `CloudVectorsGenerator` runs |
| `SemanticVectorsArtifactTests` "Volumes are in manifest order and cover the manifest exactly" | the store and the manifest must hold the same set | Fails from the manifest bump until Phase D packs. **This is the gate that says Phase D is unfinished** |
| `SemanticVectorsArtifactTests.corpusFactsAreThePinnedOnes` | `volumes.count == 552`, `documentCount == 314_483` | → 553 / 314,571 |
| `SemanticSubstrateTests` (bundled tiers) | same two figures, app-side | → 553 / 314,571 |
| `VolumeCatalogueGroupingTests` | `volumeTotals.count == 552`, `sum == 314_483` | → 553 / 314,571 |
| `AdministrationProfilesDataTests` | `index.volumesCovered == 552` | → 553 |
| `ArchivalAnalyticsTests` | band distribution `[261,120,64,66,41]`, `coverage.count == 552` | → `[…,42]` / 553 — the band that gains is the one whose span holds the new volume's midpoint |
| `SourceProvenanceDataTests` | `totalSourceNotes == 268757`, `volumesCovered == 522` | → 269,248 / 523 |
| `SeriesFactsIndexTests` | `byNaId.count == 695` | → 698, but only if a keyed NARA run resolves new lots |

**Three rows this list carried are unreachable and were removed**: `BrokenRefsIndexTests.swift:24`
(inside `fixtureJSON`, a hand-written fixture no regeneration touches), `ArchivalFlowsTests.swift`
(asserts against literals declared in its own fixture), and `BundledKeynessBaselineTests.swift:46`
(inside `makeFile`, likewise). Chasing them wastes the first hour of a release.

Find the rest mechanically, after regeneration, by running both suites:

```
swift test                                        # 39 test targets (swift package describe, 2026-11-06)
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17"
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5)" \
  -only-testing FRUSExplorerUITests/UIObstructionTests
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
| `document-subject-index.json` `generated` or vocabulary digest changes | `applyDocumentSubjectsIfNeeded` wipes and repopulates `document_subjects` + `document_subject_refs` for every indexed volume (`IndexingPipeline.swift:8786`). Measured ~0.8 s for the bucket table alone; no reindex. |
| `broken-refs-index.json` `generated` changes | `applyBrokenRefsIndexIfNeeded` resets every `is_broken` flag and re-marks in one transaction (`:8934`). |
| `currentPersonRollupVersion` bumped | Full person-rollup re-consolidation; any surface holding a rollup id must re-resolve (`AppState.swift:1138`). |
| Semantic provenance digest **unchanged** | Downloaded shards survive. **This is the outcome to protect** — see §4.2. |
| CloudKit | **Nothing.** No `@Model` and no stored property changes, so the #488 Production-deploy gate is not engaged. Confirm by running `CloudKitSchemaInventoryTests` — it fails the moment the mirrored set changes. |

Users who already have volumes downloaded get the new volume offered as a normal download; the
eager shard fetch rides along with it (`AppState.fetchSemanticShardIfNeeded`), ~294 KB against
~6 MB of XML.

---

## 10. The release runbook, in order

Steps marked **[owner]** cannot be done from this repository.

**Phase A — corpus and manifest**
1. `git pull` the corpus clone (`~/Development/frus`). Note both **new** volumes and **changed**
   ones (OH corrects published volumes; `VolumeUpdateChecker` exists for exactly that, and a
   corrected volume changes every artifact a new one does). Read them against the corpus the
   bundle was built from, which `volume-annotations-index.json` names as `corpusCommit`:
   `git diff --name-status <corpusCommit> HEAD -- volumes/`. *Rehearsed 2026-11-26 (L28):* a
   `git fetch` found `origin/master` at `216cdb764`, the clone's head, and no file under
   `volumes/` differing from `6170e4b32`, the bundle's (the last commit to touch `volumes/` is
   `3a375bddf`, 2026-10-09). Other sessions read the clone, so a rehearsal fetches and leaves
   its working tree where it is.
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
   process`).
3. `swift run TaxonomyGenerator` — cheap; run it unless the new volume's tags are all already in
   `volume-tag-taxonomy.json`. With `OUTPUT_PATH` elsewhere, start that file as a copy of the
   bundled one, so the gate (#1600) measures the source against the file it would replace.
   *Rehearsed 2026-11-26:* HistoryAtState/tags' `taxonomy.xml` with the committed overlay wrote the
   bundled file byte for byte (509 tags: 121 people, 274 places, 114 topics, `lgbtq-rights` from
   the overlay), in under a second; the test fixture's copy of that file owes nothing.

**Phase B — archival chain** (§6; skip past step 4 if the volume introduces no new lots)
4. `swift run VolumeSourcesIndexGenerator`, read the log for unresolved lots. A keyless run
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

**Phase C — corpus analytics** (independent of each other; any order)
7. `ExternalCitationIndexGenerator` and `ProvenanceFlowIndexGenerator`, both on the authority step 6
   wrote (`COLLECTION_AUTHORITY`); `ResolvedEdgeIndexGenerator`, which writes `cited-page-map.json`
   beside the edge index (`PAGE_MAP_OUTPUT`); `SourceProvenanceIndexGenerator`;
   `AdministrationProfilesIndexGenerator`. Give the edge run `INDEX_DIR=<dir>`, then run
   `VolumeAnnotationsIndexGenerator` with `INDEX_DB=<dir>/frus.db` and `CORPUS_COMMIT=<sha>`, so the
   two share one full index (2.9 GB at version 76, built in 228 s on the M5 on 2026-11-26).
   `CORPUS_COMMIT` is written into the file as given: name the clone's head, and a run that is to
   reproduce the bundled file names the commit that file names.
8. `CrossRefValidationGenerator`, then copy **only** `broken-refs-index.json` into `Resources/`.
9. `CloudVectorsGenerator` (about 21 min on the M5 MacBook, ~50–60 on the Mac of August 2026; writes four files since #1608).
   Set `VERIFY_PRINTED_WALK=1` after a change to the tokenizers or an OS update, as its entry
   says; on 2026-11-26 the run with it took 37.6 min on the M5 (2,258 s), and wrote the four files
   byte for byte.

**Phase D — semantic** (§4; the long pole)
10. **[owner]** The Air: `llama-server` at `a0e6dc73` with the pinned EmbeddingGemma 2 GGUF (§4's
    note; LM Studio and the 300m through build 50); snapshot `run-manifest.json`; run the
    harvester as B2 ran it, into `~/frus-semantic-raw-embeddinggemma-2`; diff the manifest;
    `shasum -c SHA256SUMS`.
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
    whose heads misstate its documents; `CLAUDE.md`'s `SemanticVectorsGenerator` entry has it.
12a. **The series maps** (added 2026-11-29): `CORPUS_COMMIT=<sha> .cache/series-maps-venv/bin/python
    tools/series-maps/build_series_maps.py`, once step 11 has packed the map and step 7's
    `ResolvedEdgeIndexGenerator` has run: it refuses to draw until both describe the corpus it reads.
    Read each `REVIEW:` line it prints. A decade's new densest month may want a subject in its
    `SUBJECTS`, and a newly most-cited document a name in its `HUBS` (`tools/series-maps/README.md`).
    Then pack what the same run wrote for the app (row L76, #2119): `SERIES_MAPS_DATA=.cache/series-maps/data
    swift run -c release SeriesMapsGenerator`, which writes `series-dates.bin`, `series-links.bin`,
    `series-layout.bin` and `series-maps-index.json` into `FRUSExplorer/Resources/`, and refuses data
    in another row order than the map's, made for another map, or whose counts are not the tool's.
    Commit the six images, `figures.json` in `Planning/series-maps/` and the four packed files
    together: they are one run's, and `SeriesMapsCommittedTests` fails when they name two. A copy on
    the website or in a deck is replaced when it is next pasted.
13. **[owner]** Push the new `.vec` shard(s) to `joshbotts/frus-semantic-vectors`, `main`,
    `generations/89481b18/shards/` (since B4; `shards/` is the 300m's). **Before** the app build
    ships.
13a. **With that push, the repository's own record** (added 2026-10-10; §4.4's last paragraph):
    - Copy `FRUSExplorer/Resources/semantic-shards-manifest.json`, as it is or will be on `v2`,
      over `generations/89481b18/shards-manifest.json`, and check every file in that folder's
      `shards/` against it (553 of 553 on 2026-10-15). The root `shards-manifest.json` and
      `shards/` are the 300m's and stay as they are.
    - In its `README.md`: the count and sizes under "What is here", a row in "Changes since
      publication", and the corpus, harvest and pack lines of the Provenance table. The README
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
    - Read the manifest and the README back from the pushed commit.

**Phase D for a CORRECTED volume** (added 2026-10-01; §13's release rule, which steps 10–13 did
not cover because they name only new shards). The harvester skips any volume whose `head.json`
exists and has no force option, so a correction is invisible to it until its store entry is gone:
- **D-c0.** Find which volumes need it before touching the store (added 2026-10-10). Import
  `extract_documents` from `tools/semantic-harvest/harvest_embeddings.py` and compare its output
  over each corpus file with the store's `text/<volume>.jsonl.gz` rows (`d` is the id, `t` the
  text): 553 volumes in 35 seconds, read-only. A volume whose list of ids differs must be harvested
  again; one whose text alone differs is the case the last bullet below waives. On 2026-10-10 that
  was two and five.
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
  of the plan of record from 2026-12-05). Four things keep such a comparison true. Read
  `volume_structures`' `structure_json` with its keys sorted: the encoder's key order changes from
  one process to the next, at the same length. Leave out its `file_blob_sha1` and `file_size_bytes`,
  which name the file read and move with any correction. With several volumes in one run, leave out
  the `id` columns of `cross_references`, `page_ranges` and `person_mentions`, and the FTS5 shadow
  tables: they renumber because the volumes index side by side. And read every table keyed by the
  volume, `persons` and `terms` included, since an index or a list of persons has no row of its
  own. `CorrectedVolumeReindexTests.frontAndBackMatterDatedByTheirVolume` holds the rule.
- **D-c1.** Delete the corrected volume's entry from the raw store (its vectors, text and
  `head.json`) on the harvest machine, then run step 10. Snapshot `run-manifest.json` first, as
  for a new volume (§4.2). *Move the four files to a dated folder beside the store, and keep
  them: they are what the new vectors are checked against.* For every chunk both hold, the cosine
  of the old vector and the new should be 1 to five or six places (0.999999 at worst on
  2026-10-10, over 2,264 chunks), which is the one check that the model, the prefix and the
  context length were what they were. A different machine or runtime makes none bit-identical,
  so a few sign bits move in the unchanged documents' rows (71 of 460,288 that day). The store,
  The store, `llama-server` at `a0e6dc73` and EmbeddingGemma 2's GGUF are on the M5 MacBook Air
  since B2 (2026-10-15). Through build 50 it was LM Studio and the 300m:
  `lms load text-embedding-embeddinggemma-300m-qat --context-length 2048`.
- **D-c2.** Step 11 as written. The volume's shard changes its SHA-256 in
  `semantic-shards-manifest.json`, and its length only if its document count moved.
- **D-c3.** **[owner]** Push the re-packed shard over the old one, before the build ships.
  *What that does to builds already out (read from `SemanticShardFetcher.fetchShard`,
  2026-10-10, not seen on a device):* the address has no version in it, and a build verifies a
  download against its own bundled length and SHA-256. So from the push on, every earlier build
  refuses a fresh download of that volume's shard and scores the volume from the bundled tier
  alone; a copy it already holds stays. The web edition's pinned manifest disagrees the same way
  until its pin moves. A new volume's shard has no such cost, since no earlier build names it.
  Push close to the build, and say so in the pull request's line for the web edition.
  Step 13a applies to a replacement as to an addition, and its README row says which builds the
  replacement leaves behind and where their file is in that repository's history.
- **D-c4.** Confirm a device holding the old shard re-fetches it: R-1c's per-shard purge compares
  each on-disk shard with the manifest's SHA-256 at launch
  (`SemanticShardStore.purgeShardsFailingBundledDigest`, called from `FRUSExplorerApp.swift:1707`).
  Check it on one device rather than assuming it.
- **When it is not worth doing:** measure first. vol. XVI's 2026-09-14 correction moved 14 of
  3,145,710 top-10 slots and was waived with those numbers (`Completed/Release-frus1981-88v16.md`,
  "Semantic tier"); it is to be re-harvested at its next document-count change.

**Phase E — gated extras** (ship without them if the drops have not landed; see D-4)
14. `DocumentSubjectIndexGenerator` + `VolumeSubjectProfilesGenerator`, if the OH export includes
    the new volume.
15. `PersonAuthorityIndexGenerator` → `POCOMIndexGenerator`, if the registry does; bump
    `currentPersonRollupVersion` in the same commit.

**Phase F — code, tests, release**
16. §7's copy fixes; §7.2 only if a 1993+ volume is in the release.
17. `swift test` and the `xcodebuild test` runs in §8; re-measure every failing pin.
18. Bump `CURRENT_PROJECT_VERSION` (1861 at 1.0; it was 44 → 45 when this was written), and
    `MARKETING_VERSION` when the release is a new version, as 1.1 is, **by editing `project.yml`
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
    day, 2026-11-21. **R10's files move one with no new volume at all**: L26's note extractor takes
    the source notes paired with a document from 264,598 to 264,736 (the tour's figures row, in
    `Tour-draft.md`, `paste/tour-block-1.txt` and `Docs/Website/tour/tour.html`); the other seven figures the
    site reads from the bundle stay where they are (§12 has the rehearsal's recount).
20c. **The documents that state a bundle figure as a literal**, which no code re-derives as §7.1's
    strings now do: the two manuals' authority (`Docs/iOS-User-Manual.md`,
    `Docs/macOS-User-Manual.md`: "the 3,977 archival collections"), the Agentic Analysis Guide's
    table of artifacts (`Docs/Agentic-Analysis-Guide.md`: 3,977 collections, 264,598 notes), and
    the launch kit's figures (`Planning/Launch-Marketing-Kit-2026-10-13.md`). R10's authority
    holds 3,978 records, L26's `lot:56D676` added, and its usage index 264,736 notes.
21. Update `Planning/DEVELOPMENT-PLAN.md` with what actually happened, including anything this
    plan got wrong.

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

## 11. Decisions the owner has made *(2026-09-02)*

All five decided in one sitting, and they simplify the plan:

| # | Decision | Consequence |
|---|---|---|
| **D-1** | **Leave the gap silent.** The runbook will be prioritised so the publication-to-release gap is minimal. | R-4 is struck: `newlyAvailable` stays unconsumed. Its doc comment stopped claiming a badge on 2026-09-04 (#1191; `ManifestDiffResult.newlyAvailable`, in `FRUSCoreKit/Models/Manifest/ManifestLiveDiff.swift` since 2026-11-08). **For 1.1, decision 148** of the plan of record from 2026-11-25 sets the second half aside: the first half stands, and the gap stays silent; but the volume waits for the Collections overhaul, so the gap is not kept short. From the day the Office publishes until 1.1 ships, the volume is not in the app, and a reader of 1.0 can side-load its file with nothing derived (§1). |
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

Rough, and honest about which parts are guesses. Compute times are measured where `CLAUDE.md`
measured them; the human times are estimates.

| Phase | Compute | Human |
|---|---|---|
| A — manifest, taxonomy | ~1 min: 54 s for the manifest, 39 s for a run with no failed fetch; the taxonomy under a second (measured 2026-11-26) | ~30 min (diff review) |
| B — archival chain | 6 min keyless: volume sources 25 s, authority 112 s, usage 215 s (2026-11-26); hours if §6's full chain runs | 1–3 h |
| C — corpus analytics | ~45 min on the M5, one run of each, and ~60 with `VERIFY_PRINTED_WALK=1` (2026-11-26): flow 223 s, external citations 465 s, the edge index with its full index 298 s, annotations 127 s, source provenance 87 s, administrations 118 s, validation 56 s; `CloudVectorsGenerator` 21 min, 38 with the walk | ~1 h (artifact diff review) |
| D — semantic | ~1 min harvest + ~4 min layout + ~3 min pack (2026-11-26: pool 11 s, layout 244 s at 5.9 GB, pack with the map 187 s at 5.6 GB) | 2–3 h **[owner-gated]** — machine setup, transfer, digest verification, cluster-label review |
| E — gated extras | minutes | ~1 h |
| F — code, tests, release | ~1 h of test runs | 3–5 h (test re-measurement is the bulk) |

**Call it a full working day of attention for a single-volume release, most of it review rather
than compute, plus an owner session on a second machine.** D-5 is where the leverage is.

**Measured by the rehearsal of 2026-11-26 (§10a).** The fourteen generators of Phases A to D built
from empty in 135 s. One pass of Phases A to D, one run of each and no harvest, is about 75 minutes
of the M5 with CloudVectorsGenerator's walk and about 60 without it, the build included. The
rehearsal held the lock for 93 minutes in all, with its controls (each of the authority's readers on
both authorities, the manifest twice), over three hours and a quarter of an evening that two other
rows' jobs shared, against the brief's estimate of about an hour and a half. **The website's figures from R10's files** (step 20b), recounted
as `build_site.py` reads them: 553 volumes, 3.34 GB, 264,736 source notes paired with a document
(264,598 in 1.0), 502 volumes with notes, 8,637 cross-references between volumes, 314,616 documents
on the map in 140 regions, and 288 volumes whose editors tagged people. Only the notes move, and
only by L26's extractor.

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
  manager's completion callback (`FRUSExplorerApp.swift:2396-2398` — drop the AST cache, then
  `indexVolume`). `indexVolume` has exactly one guard, file existence: no already-indexed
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

  - **count changes** → shard refused, degrades to Tier 1, self-heals. Correct.
  - **count unchanged, text edited or documents renumbered** → **accepted silently**, and scores come
    from the previous edition's vectors. This is the one to fix; see the new row R-1c.

  **And there is a window nobody had named.** The index, binary and map are *bundle* resources; the
  volume text is *live*. A correction reaches a device with no app update, so between the correction
  and the next release the local TEI describes edition N while every bundled semantic artifact
  describes N−1, and nothing compares them. An added document has no row and reads as unvectorised;
  a removed one still occupies a row and is cut at `limit` **before** the `document_cache` fence, so
  each phantom silently *shortens* a neighbour list rather than yielding to the next real candidate.
  **This window cannot be fixed, only disclosed** — the vectors for the corrected text do not exist
  until someone re-runs the harvest. *(The disclosure is still unwritten: neither manual says it.
  A sentence for each is proposed in `Manual-Revisions-Pending.md` under "PLAN", 2026-10-01.)*

  ***The release rule this produces:*** a corrected volume's shard must be re-published **and devices
  must be made to re-fetch it**. ~~Today nothing does.~~ Since R-1c the per-shard purge does
  (`SemanticShardStore.purgeShardsFailingBundledDigest`), and §10's "Phase D for a CORRECTED
  volume" is the runbook for the publishing half.
- **A volume that will not parse.** `LocalVolumeCatalog.entry` returns `nil` rather than inventing
  a title, and the volume goes unlisted. Fine for side-load; unexamined for the catalogue path.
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
