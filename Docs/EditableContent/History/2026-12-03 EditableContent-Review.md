# EditableContent: what changed since your review of 2026-11-20

*Prepared 2026-12-03 for row L95, before 1.1’s build 1864 is cut. It compares `Docs/EditableContent/` at `115ff410` (2026-11-20, #1959: your review of 2026-11-20 written back for 1.0 (1861)) with `0f69619d` (2026-12-03, the head of PR #2152, row L93’s Series Maps, the last of today’s rows; its `Docs/EditableContent/` is what lands on `v2`).*

**How to use it.** Every block is copied whole from its area file, between its `SOURCE` and `END SOURCE` comments, and write-back goes by key, as it does in the area files. Each block’s first line names its key and where it sits at `0f69619d` (file and line). As there, italic lines, `>` quotations and `<!-- … -->` comments are notes to you and are never written back.

**How to mark it.**

- **To change wording,** edit the block’s text in place. Keep every `\(…)` interpolation and every `%@`, `%lld` and `%1$@` token as written.
- **To leave a note** that is not app text (a question, a reason, “check this on the Mac”), add a line under the block that begins with ✎.
- **To flag a wording issue** you want settled rather than edited here (two strings that should agree, a term to change everywhere), add a line that begins with ⚑.
- Leave a block alone to keep its text.

- **Part 1, text you reviewed that has changed: 34 strings, in 36 blocks.** 14 changed under the same key, 19 under a new key (5 where only the key’s version changed, 14 where the area files or the Amendment-Log name the string each replaced), and 1 sentence became 3, one for each form of its counts. Under each is the text as it stood at your pass, whole or, for a long block, just the sentences that changed.
- **Part 2, new since your pass: 491 blocks.** 482 carry strings the app did not have on 2026-11-20; 9 carry strings that were in the app then but not yet in these files, and say so above their key. Where a whole section is new, its introduction comes first, since it says where the strings appear.
- **Part 3, gone from the app: 12 blocks**, for the record: the template chips the iPhone drew before L44.

About 7,165 words of app text to read: 1,290 in Part 1, besides the 1,418 of the README mirror, whose build line is its only change, and 5,875 in Part 2.

**Two keys sit in two blocks each** (`graph.info.interact.body.v2` and `wordcloud.info.shows.detail.v2`, both in `05-Analytics.md`), with one text. Each is shown once, with the other block’s place named, so one edit reaches both: on 2026-11-20 one such string was edited two ways in its two blocks.

Left out: the 577 blocks whose only change is their `lines:` range, the 84 whose `SOURCE` comment changed in another field with the text unchanged (80 strings moved into FRUSCoreKit, the rest a member renamed or a `ships at:` line moved), one block whose only change is an editor’s note (`collection.editor.smart.link`), and 2 blocks added and retired since your pass (`graph.save.visit.classes.many %@ %@` and `graph.save.visit.classes.one %@ %@`, which L63 replaced with a footnote). No ✎ or ⚑ box was added or closed since your pass.

**Counted twice.** A second extraction, written apart from the first, read the same: 1,797 blocks at `115ff410` and 2,281 at `0f69619d`, 1,766 under a key both have (16 of them with changed text), 31 only then and 515 only now. It also found every block in this file to be its area file’s at `0f69619d`, byte for byte, and none shown twice.

*One heading here differs from its area file. In `08-Reading-Research-Collections.md`, #1576 put its tag-picker section in the middle of §18.12, so every §18.12 block after it sits under the tag picker’s heading. Here those blocks are under §18.12; the area file is put right in the write-back.*

| Area file | Part 1, changed | Part 2, new | Part 3, gone |
|---|---:|---:|---:|
| 01 About & Onboarding | — | — | — |
| 02 FRUS Research Guide | — | — | — |
| 03 Repository README | [1](#03-repository-readme--changed) | — | — |
| 04 Series Analytics | — | — | — |
| 05 Analytics | [7](#05-analytics--changed) | [145](#05-analytics--new) | — |
| 06 Archives | [3](#06-archives--changed) | [1](#06-archives--new) | — |
| 07 Search & Browse | [3](#07-search--browse--changed) | [56](#07-search--browse--new) | — |
| 08 Reading, Research & Collections | [16](#08-reading-research--collections--changed) | [275](#08-reading-research--collections--new) | [12](#08-reading-research--collections--gone) |
| 09 Settings & app-wide messages | [4](#09-settings--app-wide-messages--changed) | [14](#09-settings--app-wide-messages--new) | — |
| **All nine** | **34** | **491** | **12** |

---

## Part 1 — Text you reviewed that has changed (34)

### 03 Repository README — changed

#### 8. Repository README

*Only its build line changed, which every build bump writes (R8c will make it 1864). The rest is as you reviewed it.*

*`repo.readme` · 03-Repository-README.md:25*

<!-- SOURCE: README.md | key: repo.readme | whole-file -->

# FRUS Explorer

A macOS, iPadOS, and iOS application providing tools to help researchers use the
[Foreign Relations of the United States (FRUS)](https://history.state.gov/historicaldocuments)
series more effectively.

FRUS is the official documentary record of U.S. foreign policy, published since 1861 and edited
today by the historians of the Office of the Historian, who publish it as open TEI data. The app's
bundled manifest covers 553 volumes, from the Lincoln through the George H.W. Bush administrations;
a full local index holds roughly 317,000 documents. FRUS Explorer downloads those TEI editions,
indexes them on your device, and adds reading, searching, sourcing and analysis tools built on the
Office's editorial work — all of it working offline once volumes are downloaded.

It is an independent, private-capacity project, developed with [Claude Code](https://claude.ai/code),
and is **not** an official product of the Office of the Historian or the U.S. Department of State.
Its commentary is about research method and makes no interpretive claims about the history of U.S.
foreign policy. Current build: **1863** (version 1.1).

## Screenshots

| Search (macOS) | Source Explorer (iPad) | Semantic map (iPad) |
|---|---|---|
| ![Search results with facets and filters](Docs/screenshots/macos/search.png) | ![A source note resolved to its National Archives catalog record](Docs/screenshots/ipad/source-explorer.png) | ![Semantic map](Docs/screenshots/ipad/semantic-map.png) |

More in [`Docs/screenshots/`](Docs/screenshots).

## What it does

- **Read** — TEI documents rendered with footnotes, page breaks, and live cross-references, plus
  highlights, notes, and a per-document Research rail.
- **Search** — full-text keyword FTS5/BM25 search with stemming, phrases, `NEAR(...)` proximity, `=exact` word matching, saved scopes, and working corpora captured from a result set. Semantic search relies on an optional query encoder download to execute natural language queries against vector embeddings.
- **Read a result set four ways** — ranked list, timeline, concordance (every hit lined up on the
  search term), and collocates (the words that keep company with it).
- **Inspect the query** — the Query Inspector shows the FTS5 expression your search actually became,
  each term's index form, and its corpus-wide versus in-scope counts.
- **Facet** — break a result set down by year, volume, person, document type, archival
  provenance, and subject; sort, page, and filter each breakdown; tap a row to narrow.
- **Analyze** — corpus, series, person, and cross-reference dashboards; a chronology view; and a
  word cloud with keyness and collocation.
- **Trace sources** — Source Explorer resolves FRUS source notes to NARA record groups, lot files,
  and collections, with archival neighbors and cross-volume provenance, from bundled indexes.
  Where the records are **not** at the National Archives it names the institution that holds them
  — including two that have been renamed since FRUS printed them — rather than returning
  catalog rows that cannot be right.
- **Organize** — projects, collections, exports (PDF, HTML, Word, BibTeX, RIS), Zotero, a research
  trail, and iCloud sync of your own work.
- **Summarize** — on-device Apple Intelligence summaries, one document at a time or as unattended
  bulk runs, with authorship recorded on every summary.

For anything beyond this list, read the user manuals — they are the feature documentation.

## Requirements

**To run**

- iPhone or iPad on iOS/iPadOS 26, or a Mac on macOS 26.
- An iCloud account is optional; with one, your notes, tags, collections, and projects sync via
  CloudKit and the iCloud key-value store.
- On-device summarization requires an Apple Intelligence–capable device.
- A NARA Catalog API key is optional. The bundled archival indexes resolve with no network and no
  key; a key adds live catalog lookups.

**To build**

- Xcode 26 or later, Swift 6.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) — `project.yml` is the source of truth for the Xcode project.
- An Apple Developer account for signing, with iCloud/CloudKit, Keychain Sharing, and Background
  Modes capabilities.

## Getting the app

Test builds are distributed through TestFlight:

- [TestFlight instructions — iPhone and iPad](Docs/TestFlight-Instructions-ios.md)
- [TestFlight instructions — Mac](Docs/TestFlight-Instructions-mac.md)

## Documentation

- [iOS / iPadOS Quick Start](Docs/iOS-Quick-Start.md) and [macOS Quick Start](Docs/macOS-Quick-Start.md) — a first session on each platform, from the download to a cited document, with screenshots.
- [iOS / iPadOS User Manual](Docs/iOS-User-Manual.md) — the full feature documentation.
- [macOS User Manual](Docs/macOS-User-Manual.md) — the same, for the Mac app.
- [Agentic Analysis with the FRUS Explorer Database](Docs/Agentic-Analysis-Guide.md) — for researchers pointing an AI agent at the local SQLite index: schema reference, working query patterns, the ways the data will quietly mislead you, and how to keep provenance intact.
- [`Planning/FRUS-Explorer-Specification.md`](Planning/FRUS-Explorer-Specification.md) — the original design specification.
- [`CLAUDE.md`](CLAUDE.md) — build, test, and data-generator commands; coding standards; release gates. This is the maintainer's reference and the canonical copy of every command.

## How it works

Volumes are TEI XML files published by the Office of the Historian. The app downloads them per
volume, parses each into an abstract syntax tree, and serializes that to HTML rendered in a web
view — so footnotes, page breaks, and internal references keep their editorial structure rather
than being flattened into plain text.

Search is SQLite FTS5 with BM25 ranking and English stemming, built on device as volumes finish
downloading. Semantic features rely on vector embeddings generated ahead of time with Google's
EmbeddingGemma 2 model; searching by meaning runs the same model on your device. Everything you
write — notes, tags, highlights, collections, projects, prompts — lives
in SwiftData and syncs through CloudKit; nothing you write leaves your devices for a server we run.
Summarization uses Apple's on-device `FoundationModels` framework, so document text is never sent
off the device.

The archival layer is bundled and offline. Indexes built ahead of time from the NARA Catalog and
from the volumes' own front-matter source sections — central files, lot files, collection authority,
per-volume provenance — ship inside the app and resolve without a network call or an API key. The
tools that generate them live in `Package.swift` as SPM targets; their invocations and environment
variables are documented in `CLAUDE.md`.

## Building

`project.yml` is the source of truth for the Xcode project; regenerate with XcodeGen after changing
it. **`xcodegen generate` deletes `FRUSExplorer.xcodeproj/xcshareddata/xcschemes/` and regenerates
the schemes with incorrect values — always restore them afterwards with
`git checkout -- FRUSExplorer.xcodeproj/xcshareddata/xcschemes/`.** Build and version bumps must not go through XcodeGen at all; see `CLAUDE.md` for that procedure.

Two shared schemes: `FRUSExplorer` (iOS/iPadOS) and `FRUSExplorerMac`. Test, generator, and release
commands all live in [`CLAUDE.md`](CLAUDE.md) — they are not repeated here so there is only one copy
to keep correct.

Every archive needs the query encoder's debug symbols cached locally first: run [`Scripts/fetch-llama-dsyms.sh`](Scripts/fetch-llama-dsyms.sh) once after cloning (and after any rebuild of `Vendor/llama.xcframework`). The dSYMs are too large for the repository, so an archive-only build phase copies them from that cache and refuses to archive without them; the `CLAUDE.md` entry explains why.

## Data and credits

- The **FRUS series** is published by the [Office of the Historian](https://history.state.gov), U.S. Department of State, and is in the public domain. TEI editions come from the [HistoryAtState](https://github.com/HistoryAtState) repositories.
- The bundled person-authority crosswalk derives from the Office of the Historian's public-domain
  (CC0) `HistoryAtState/people` registry; volume subject profiles derive from its public-domain
  `frus-subjects` document–subject mappings.
- Archival records come from the [National Archives Catalog](https://www.archives.gov/research/catalog/help/api). FRUS Explorer is not affiliated with, endorsed by, or sponsored by NARA, and catalog data is subject to NARA's terms of use.
- TEI rendering approaches were informed by the [TEI Publisher](https://teipublisher.com) project (Apache 2.0).

Commentary, advice, and guidance about the FRUS series contained in the application reflect personal
views and not necessarily those of the Department of State or the U.S. Government.

## License

Apache 2.0. See [LICENSE](LICENSE) for the full license text.

All source files carry the Apache 2.0 license header.

The optional natural-language search feature downloads Google's [EmbeddingGemma 2](https://huggingface.co/google/embeddinggemma-2) model at the user's request and runs it on-device. The model weights are never part of this repository; Google licenses the model under the Apache License, Version 2.0. The app downloads it unmodified (the ggml-org Q8_0 GGUF build, SHA-256-pinned in the semantic artifacts) and embeds [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT) to run it. See [NOTICE](NOTICE). Builds 42 to 50 used EmbeddingGemma 300m, under the Gemma Terms of Use, and asked the reader to accept those terms before the download.

## Contributing

Read [`CLAUDE.md`](CLAUDE.md) for the architecture, build commands, and coding standards, and [`Planning/DEVELOPMENT-PLAN.md`](Planning/DEVELOPMENT-PLAN.md) for the session sequence. Both app targets must build and the full test suite must pass before a change lands. Update `FRUS-API.openapi.yaml` when you touch a stored or queryable data surface. The test suite checks that file's structure (OpenAPI 3.1.0, its required paths and schemas, no `nullable: true`), not that it describes your change, so keeping it current is yours to do.

<!-- END SOURCE: repo.readme -->

> **At your pass**, the sentences that changed:
>
> **Was:** Current build: **1861** (version 1.0).
>
> **Now:** Current build: **1863** (version 1.1).

---

### 05 Analytics — changed

#### 5. Analytics — Explanatory Captions & Info Popovers

##### About the Graph popover › Navigating the graph

*The same key, with the same text, is also at 05-Analytics.md:3166 (Cross-Reference Graph — unprinted archival material (#837, #834) › Navigating the graph, and what a teal node is). Write-back goes by key and changes both, so it is shown once.*

*`graph.info.interact.body.v2` · 05-Analytics.md:81*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.interactHelp | lines: 1678–1679 | key: graph.info.interact.body.v2 | shared: macOS (the iPhone and iPad text is the next block, #1481) -->

<!-- Repointed from graph.info.interact.body after the 2026-08-23 docs pass bumped the key to
     .v2 (the teal-node and three-citation-kinds paragraphs) but left this in-place block on the
     dead key. The §14 copy carries the change rationale; this is the section’s editing surface,
     the same in-place + §14 pairing the archival.info.weights.* keys use. -->

Click a node to see its details. Right-click to recenter the graph on that document or open it in the main window. Use drag to pan.

Teal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).

This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.

<!-- END SOURCE: graph.info.interact.body.v2 -->

> **At your pass**, the sentences that changed:
>
> **Was:** This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s.
>
> **Now:** This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S.
>
> **Was:** A central-file node is labeled by the number alone, with no subject beside it.
>
> **Now:** A central-file node is labeled by the number or code alone, with no subject beside it.

---

##### About the Graph popover › Navigating the graph — iPhone and iPad

*`graph.info.interact.body.ios` · 05-Analytics.md:105*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.interactHelp | lines: 1681–1682 | key: graph.info.interact.body.ios | shared: iOS -->

Tap a node to see its details. Long-press to recenter the graph on that document or open it. Use pinch-to-zoom and drag to pan.

Teal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).

This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.

<!-- END SOURCE: graph.info.interact.body.ios -->

> **At your pass**, the sentences that changed:
>
> **Was:** This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s.
>
> **Now:** This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S.
>
> **Was:** A central-file node is labeled by the number alone, with no subject beside it.
>
> **Now:** A central-file node is labeled by the number or code alone, with no subject beside it.

---

##### Word Cloud — Info Popover ("About the Word Cloud") › Word Cloud info — What you're seeing

*The same key, with the same text, is also at 05-Analytics.md:3113 (Word cloud › The meaningful terms in the chosen scope — a document, vo…). Write-back goes by key and changes both, so it is shown once.*

*`wordcloud.info.shows.detail.v2` · 05-Analytics.md:500*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | lines: 1762–1763 | key: wordcloud.info.shows.detail.v2 -->

The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, working corpus, or the whole corpus. “Size words by” chooses what the sizes mean.

<!-- END SOURCE: wordcloud.info.shows.detail.v2 -->

> **At your pass:**
>
> The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, or the whole corpus. “Size words by” chooses what the sizes mean.

---

#### 12. Word Cloud — Keyness and its Reference

##### 12.4 Empty states › The macOS window with no scope

*`wordcloud.window.empty.detail` · 05-Analytics.md:1885*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 2435–2436 | key: wordcloud.window.empty.detail -->

Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, working corpus, or the corpus.

<!-- END SOURCE: wordcloud.window.empty.detail -->

> **At your pass:**
>
> Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, or the corpus.

---

#### 13. Series Maps — the semantic map, its regions, its slices and its vectors, and the series' chronology and cross-references

##### 13.1 What the window and each map say about themselves › Language: its heading

*Changed in row L93 (2026-12-03), the owner's answers 145 and 146: the window is **Series Maps**, where it was *Semantic Analytics*, and each of its three maps has a header of its own, its title and a line saying what it is drawn from. Until L93 one header, *How the corpus’s language sits*, said of all three that documents were "placed by an AI model’s scoring of the meaning of its language, not by citations or archival provenance", above the cross-reference graph too. The words are the preview the owner chose; where the row changed them, its decisions say so (§4). The model's warning, and the header's fold to it, are Language's alone.*

**Language.** *The semantic map, as the window opens.*

*L93 gave each of the window’s three maps a header of its own (§13.1’s note above says how). The Language map’s three strings, here and in the next two blocks, took the place of the window’s one header.*

*`seriesMaps.header.language.title` · 05-Analytics.md:1918*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.language | lines: 240–241 | key: seriesMaps.header.language.title | shared: iOS+macOS (single edit point) -->

A model's reading of the series

<!-- END SOURCE: seriesMaps.header.language.title -->

> **At your pass, under `semanticAnalytics.about.title`:**
>
> How the corpus’s language sits

---

##### 13.1 What the window and each map say about themselves › Language: what the map is

*`seriesMaps.header.language.source` · 05-Analytics.md:1927*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.language | lines: 260–265 | key: seriesMaps.header.language.source | shared: iOS+macOS (single edit point) -->

Every document placed by an AI model’s measurement of its meaning. Regions are named by the vocabulary that distinguishes them. Select a document to open it, draw a lasso to keep a set, or pick two poles to see the series along an axis you set.

<!-- END SOURCE: seriesMaps.header.language.source -->

> **At your pass, under `semanticAnalytics.about.body.v2`:**
>
> Every document in the corpus placed by an AI model’s scoring of the meaning of its language, not by citations or archival provenance. Regions are named by the vocabulary that distinguishes them. Select a document to open it, draw a lasso to keep a set, or pick two poles to visualize the corpus along an axis you set.

---

##### 13.1 What the window and each map say about themselves › Language: experimental standing

*`seriesMaps.header.language.experimental` · 05-Analytics.md:1936*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.language | lines: 271–272 | key: seriesMaps.header.language.experimental | shared: iOS+macOS (single edit point) -->

Experimental: a model’s reading, not an editorial fact; editorial annotations sufficient to corroborate similarity measurements absent before 1900.

<!-- END SOURCE: seriesMaps.header.language.experimental -->

**Chronology.** *Its count is the bundled index's, read when the map is first shown; until then the line is its first sentence alone.*

> **At your pass, under `semanticAnalytics.about.experimental`:**
>
> Experimental. This is an AI model’s reading of the language, not an editorial fact, and its quality before 1900 has not been measured.

---

### 06 Archives — changed

#### 9. Archival Analytics — Dashboard Prose

##### 9.4 Flows — where an editor's cross-reference led › Unprinted material — what Flows reads, and what it does not

*`archival.info.flows.scope.detail` · 06-Archives.md:671*

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.flows.scope.detail -->

This layer reads three kinds of citation: central-file indexing classifications (such as 763.72/10417 or, from February 1963, POL 27 VIET S), State Department lot files, and collections in the presidential libraries. The latter two filing methods emerged after 1945.

Most central-file citations point at the citing document’s immediate archival neighbors that share its own source file rather than somewhere else — about three in five, and closer to three in four before 1946. FRUS Explorer counts these self-references to the same file when ranking archival locations but not when tracing archival flows annotated by FRUS editors.

<!-- END SOURCE: archival.info.flows.scope.detail -->

> **At your pass:**
>
> This layer reads three kinds of citation: State Department lot files, collections in the presidential libraries, and central-file numbers such as 763.72/10417. The first two are ways of filing that came in after 1945; the third is how the earlier volumes cite.
>
> Most central-file citations point at the citing document’s own file rather than somewhere else — about three in five, and closer to three in four before 1946. Those are counted where a class is ranked, because the class was still cited, but they are not drawn as movement between separate archival locations. A count of central-file citations is therefore roughly three times the number of pointers that actually lead somewhere different.

---

#### 15. Archives Visits — the research-trip planner

##### 15.3 The info popover ("About research targets") › The corpus sparsity disclosure

*`archiveVisit.info.sparsity` · 06-Archives.md:2082*

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 670–671 | key: archiveVisit.info.sparsity -->

Footnote references to unprinted material exist on only about 11% of documents corpus-wide (measured over the full index: 35,749 of 321,749), so a thin pointed-at list is expected — sparse data, not a failed scan.

<!-- END SOURCE: archiveVisit.info.sparsity -->

> **At your pass:**
>
> Footnote references to unprinted material exist on only about 4% of documents corpus-wide (measured over the full index: 13,750 of 316,839), so a thin pointed-at list is expected — sparse data, not a failed scan.

---

##### 15.5 The Documents tab › Footer — the two switches

*`archiveVisit.documents.footer` · 06-Archives.md:2175*

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1309–1310 | key: archiveVisit.documents.footer -->

Each document contributes through two kinds of annotation: its own source note (drawn from) and its footnotes’ citations to unprinted material (pointed at). References beyond FRUS exist on only about 11% of documents, and the control discloses when only one annotation type can provide Archives Visits research targets.

<!-- END SOURCE: archiveVisit.documents.footer -->

> **At your pass:**
>
> Each document contributes through two switches: its own source note (drawn from) and its footnotes’ citations to unprinted material (pointed at). References beyond FRUS exist on only about 4% of documents — where a half is absent, the control acts as a caption instead of a dead switch.

---

### 07 Search & Browse — changed

#### 7. Search & Result-Set Copy

##### 7.7 Working corpora

*`corpora.footer` · 07-Search-and-Browse.md:717*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorporaView.swift | key: corpora.footer -->

A working corpus is a fixed set of documents, captured once. The whole set syncs to your other devices. A count taken inside it therefore means the same thing on every device, even where fewer of its volumes are indexed. Combining corpora, or taking one from another, makes a new corpus and leaves each of its seeds as it was.

<!-- END SOURCE: corpora.footer -->

> **At your pass:**
>
> A working corpus is a fixed set of documents, captured once. The whole set syncs to your other devices. A count taken inside it therefore means the same thing on every device, even where fewer of its volumes are indexed.

---

*`search.corpus.footer` · 07-Search-and-Browse.md:959*

<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | lines: 810–811 | key: search.corpus.footer -->

A working corpus is a fixed set of documents. Applying one searches only inside it. Manage them in Settings or in Browse, where corpora can be combined into new ones.

<!-- END SOURCE: search.corpus.footer -->

> **At your pass:**
>
> A working corpus is a fixed set of documents. Applying one searches only inside it. Manage them in Settings.

---

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.7 Browse — axes, All Volumes, scopes, corpora, clusters and subjects › Footer — A corpus is captured from a result set — in Search results…

*`browser.corpora.footer` · 07-Search-and-Browse.md:3379*

<!-- SOURCE: FRUSExplorer/Browser/CorpusBrowseView.swift | CorporaIndexView.body | lines: 279–280 | key: browser.corpora.footer -->

A corpus is captured from a result set — in Search results, a cross-reference graph, a date range in Chronology, or with the semantic map’s lasso — and syncs via iCloud. Select corpora to build a new one from your existing captures; each seed corpus stays as it was.

<!-- END SOURCE: browser.corpora.footer -->

> **At your pass:**
>
> A corpus is captured from a result set — in Search results or with the semantic map’s lasso — and syncs via iCloud. There is nothing to create here.

---

### 08 Reading, Research & Collections — changed

#### 6. Settings, Tips & Collections (continued)

##### Collections Export › Native-format export explanation

*`export.native.hint` · 08-Reading-Research-Collections.md:897*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | CollectionExportSheet.nativeShareOptions | lines: 868–869 | key: export.native.hint | shared: iOS+macOS (single edit point) -->

Shares an editable copy of this collection: its documents, settings, sections, prose and headnotes, each headnote named by who wrote it. Recipients open it in FRUS Explorer and download any volumes they don’t have. Your research notes stay private unless you include them above.

<!-- END SOURCE: export.native.hint -->

> **At your pass:**
>
> Shares an editable copy of this collection: its documents, composition, sections, and prose. Recipients open it in FRUS Explorer and download any volumes they don’t have. Your research notes stay private unless you include them above.

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Full text · footnotes · source notes

*Step 1, **Documents**, of Collection settings (12.7 of the iOS manual, 12.6 of the Mac's). On iPad and the Mac each template is a card in a grid of two, which goes to one column at the accessibility text sizes; on iPhone it is a row. A card's name is over a line saying what each document prints, and two lines say what a template needs. A template's name is also what VoiceOver says for its card, and the Documents row's words while it is in force. Since L44 a template sets step 1's seven settings and nothing else, and the apparatus decision 139's templates added is only suggested for each, in step 2. Decision 167 renamed three of the six, for what step 1 now does. All these strings are in FRUSCoreKit, one edit point for iOS, macOS and FRUS Explorer Light, which compiles the kit too.*

*L44 gave each of the six cards a new line, here and below: what each document prints, since a template now sets only step 1’s seven settings. The line it replaced, in the same place on the card, named what the template added around the documents.*

*`collection.preset.fullTextAsPrinted.documents` · 08-Reading-Research-Collections.md:2106*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 122–123 | key: collection.preset.fullTextAsPrinted.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 1 of 6: what each document prints.*

Full text · footnotes · source notes

<!-- END SOURCE: collection.preset.fullTextAsPrinted.documents -->

> **At your pass, under `collection.preset.fullTextAsPrinted.subtitle`:**
>
> Footnotes · source notes · bibliography · archives

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Full text · source notes · notes · highlights · headnotes

*`collection.preset.fullTextWithAnnotations.documents` · 08-Reading-Research-Collections.md:2124*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 125–126 | key: collection.preset.fullTextWithAnnotations.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 2 of 6: what each document prints.*

Full text · source notes · notes · highlights · headnotes

<!-- END SOURCE: collection.preset.fullTextWithAnnotations.documents -->

> **At your pass, under `collection.preset.fullTextWithAnnotations.subtitle`:**
>
> Notes · highlights · headnotes · chronology · persons

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Summaries

*L44 (decision 167) renamed three of the six templates, here and below, for what step 1 now does; each block’s note names the template’s old name.*

*`collection.preset.summaries` · 08-Reading-Research-Collections.md:2142*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 103–104 | key: collection.preset.summaries | shared: iOS+macOS (single edit point) -->

*The card's name, template 3 of 6. Decision 167's name; decision 139's was *Summaries with overview*.*

Summaries

<!-- END SOURCE: collection.preset.summaries -->

> **At your pass, under `collection.preset.summariesWithOverview`:**
>
> Summaries with overview

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › A summary of each · notes

*`collection.preset.summaries.documents` · 08-Reading-Research-Collections.md:2151*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 128–129 | key: collection.preset.summaries.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 3 of 6: what each document prints.*

A summary of each · notes

<!-- END SOURCE: collection.preset.summaries.documents -->

> **At your pass, under `collection.preset.summariesWithOverview.subtitle`:**
>
> AI summaries · notes · word cloud · chronology · themes

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › The citation alone · notes

*`collection.preset.citationsWithNotes.documents` · 08-Reading-Research-Collections.md:2178*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 131–132 | key: collection.preset.citationsWithNotes.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 4 of 6: what each document prints.*

The citation alone · notes

<!-- END SOURCE: collection.preset.citationsWithNotes.documents -->

> **At your pass, under `collection.preset.citationsWithNotes.subtitle`:**
>
> Citation list · notes · bibliography · themes

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Citations with source notes

*`collection.preset.citationsWithSourceNotes` · 08-Reading-Research-Collections.md:2187*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 109–110 | key: collection.preset.citationsWithSourceNotes | shared: iOS+macOS (single edit point) -->

*The card's name, template 5 of 6. Decision 167's name; decision 139's was *Citations with archival sources*.*

Citations with source notes

<!-- END SOURCE: collection.preset.citationsWithSourceNotes -->

> **At your pass, under `collection.preset.citationsWithArchivalSources`:**
>
> Citations with archival sources

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › The citation alone · source notes

*`collection.preset.citationsWithSourceNotes.documents` · 08-Reading-Research-Collections.md:2196*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 134–135 | key: collection.preset.citationsWithSourceNotes.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 5 of 6: what each document prints.*

The citation alone · source notes

<!-- END SOURCE: collection.preset.citationsWithSourceNotes.documents -->

> **At your pass, under `collection.preset.citationsWithArchivalSources.subtitle`:**
>
> Citation list · source notes · archives · persons

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Full text with everything

*`collection.preset.fullTextWithEverything` · 08-Reading-Research-Collections.md:2205*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 112–113 | key: collection.preset.fullTextWithEverything | shared: iOS+macOS (single edit point) -->

*The card's name, template 6 of 6. Decision 167's name; decision 139's was *Everything included*.*

Full text with everything

<!-- END SOURCE: collection.preset.fullTextWithEverything -->

> **At your pass, under `collection.preset.everythingIncluded`:**
>
> Everything included

---

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Full text · every option

*`collection.preset.fullTextWithEverything.documents` · 08-Reading-Research-Collections.md:2214*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 137–138 | key: collection.preset.fullTextWithEverything.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 6 of 6: what each document prints.*

Full text · every option

<!-- END SOURCE: collection.preset.fullTextWithEverything.documents -->

> **At your pass, under `collection.preset.everythingIncluded.subtitle`:**
>
> Full text · all options · all five sections

---

#### 10. Export Method Statements

##### 10.1 Archival Analytics › Flows, unprinted material — scope

*`archival.export.caveat.flows.unprinted.scope %lld %lld` · 08-Reading-Research-Collections.md:3307*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 301–302 | key: archival.export.caveat.flows.unprinted.scope %lld %lld -->

Scope: State Department central-file numbers (decimal and, from February 1963, Subject-Numeric), lot files, and presidential-library collections. The latter two emerged after 1945. Most central-file citations name the citing document’s own file rather than another — about three in five — so they are counted but are not movement between archives. %1$lld of the %2$lld volumes in the series contribute a row.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.scope %lld %lld -->

> **At your pass:**
>
> Scope: State Department lot files, presidential-library collections, and central-file numbers. The first two are post-1945 ways of filing; the third is how the earlier volumes cite, which is why they were nearly absent from this measure until it was added. Most central-file citations name the citing document’s own file rather than another — about three in five — so they are counted but are not movement between archives. %1$lld of the %2$lld volumes in the series contribute a row.

---

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations › 1 document in a volume you have not downloaded also cites this one… (L94)

*L94 (A5 of the Mac sitting of 2026-12-03) replaced one sentence for every count with these three, which say the counts in the singular where it read “1 documents in 1 volumes”. The old block stays in the area file under a RETIRED banner (08-Reading-Research-Collections.md:4528).*

*`graph.banner.undownloaded.oneVolume.one %@` · 08-Reading-Research-Collections.md:4536*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1785–1786 | key: graph.banner.undownloaded.oneVolume.one %@ -->

%@ document in a volume you have not downloaded also cites this one. It is shown without its title until you download the volume. *(%@ is 1.)*

<!-- END SOURCE: graph.banner.undownloaded.oneVolume.one %@ -->

*`graph.banner.undownloaded.oneVolume.many %@` · 08-Reading-Research-Collections.md:4544*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1787–1788 | key: graph.banner.undownloaded.oneVolume.many %@ -->

%@ documents in a volume you have not downloaded also cite this one. They are shown without titles until you download the volume.

<!-- END SOURCE: graph.banner.undownloaded.oneVolume.many %@ -->

*`graph.banner.undownloaded.volumes %@ %@` · 08-Reading-Research-Collections.md:4552*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1792–1793 | key: graph.banner.undownloaded.volumes %@ %@ -->

%1$@ documents in %2$@ volumes you have not downloaded also cite this one. They are shown without titles until you download them.

<!-- END SOURCE: graph.banner.undownloaded.volumes %@ %@ -->

> **At your pass, one sentence for every count, under `graph.banner.undownloaded.v2 %lld %lld`:**
>
> %1$lld documents in %2$lld volumes you have not downloaded also cite this one. They are shown without titles until you download them.

---

##### 18.12 Collections, Zotero and the trip packet › Choose a summary prompt in the collection’s settings, under…

*`export.summaryNoPrompt` · 08-Reading-Research-Collections.md:4962*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionResolveError.errorDescription | lines: 44–45 | key: export.summaryNoPrompt -->

Choose a summary prompt in the collection’s settings, under Documents, to export summaries.

<!-- END SOURCE: export.summaryNoPrompt -->

> **At your pass:**
>
> Choose a summarization prompt in the collection’s Composition section to export summaries.

---

##### 18.12 Collections, Zotero and the trip packet › Adds a “See also” line listing cross-referenced documents…

*`collection.inspector.override.related.caption.v2` · 08-Reading-Research-Collections.md:5259*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.overrideControls | lines: 850–851 | key: collection.inspector.override.related.caption.v2 -->

Adds a “See also” line listing cross-referenced documents that are also in this collection.

<!-- END SOURCE: collection.inspector.override.related.caption.v2 -->

> **At your pass, under `collection.inspector.override.related.caption`:**
>
> Adds a “See also” line listing cross-referenced documents that are also in this collection. Off unless turned on here or on the section.

---

##### 18.12 Collections, Zotero and the trip packet › A setting that follows takes its section’s value where the…

*`collection.inspector.overrides.caption.v2` · 08-Reading-Research-Collections.md:5267*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.overridesSection | lines: 893–894 | key: collection.inspector.overrides.caption.v2 -->

A setting that follows takes its section’s value where the section sets one, else the collection’s. On and Off are this document’s own. [[This is too confusing. Let's develop a plain language alternative together.]]

<!-- END SOURCE: collection.inspector.overrides.caption.v2 -->

> **At your pass, under `collection.inspector.overrides.caption`:**
>
> Default follows the section’s setting when its heading sets one, else the collection’s composition.

---

##### 18.12 Collections, Zotero and the trip packet › Documents in this section follow these settings unless they…

*`collection.inspector.sectionDefaults.caption.v2` · 08-Reading-Research-Collections.md:5275*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.sectionDefaultsSection | lines: 917–918 | key: collection.inspector.sectionDefaults.caption.v2 -->

Documents in this section adopt these settings as their defaults. You can override them for each document.

<!-- END SOURCE: collection.inspector.sectionDefaults.caption.v2 -->

> **At your pass, under `collection.inspector.sectionDefaults.caption`:**
>
> Documents in this section use these settings unless they set their own. Default falls through to the collection’s composition.

---

### 09 Settings & app-wide messages — changed

#### 6. Settings, Tips & Collections

##### Data & Recovery (System) › Research-data export — JSON footer

*L47 re-keyed it (format version 8): the file now carries the collection templates you saved too.*

*`settings.export.json.footer.templates` · 09-Settings-and-App.md:559*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections JSON section footer | key: settings.export.json.footer.templates | shared: iOS+macOS (single edit point — hosted by Data & Recovery on both) -->

One JSON file with your notes, tags, highlights, collections, collection templates, custom prompts, projects, archive visit plans, saved searches, working corpora, volume scopes, corrections, reviewed changes, Suggested Next leads, and synced settings. It also holds your research trail: every document you opened, every search you ran and how many results it returned, and every collection you exported.

<!-- END SOURCE: settings.export.json.footer.templates -->

> **At your pass, under `settings.export.json.footer.searches`:**
>
> One JSON file with your notes, tags, highlights, collections, custom prompts, projects, archive visit plans, saved searches, working corpora, volume scopes, corrections, reviewed changes, Suggested Next leads, and synced settings. It also holds your research trail: every document you opened, every search you ran and how many results it returned, and every collection you exported.

---

##### Data & Recovery (System) › Erase All Data — what exactly goes

*L47 re-keyed it: the reset now deletes the collection templates you saved too.*

*`settings.erase.warning.inventory.templates` · 09-Settings-and-App.md:1283*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | key: settings.erase.warning.inventory.templates -->

This deletes every downloaded volume and the search index. It deletes all of your research notes, projects, tags, collections, highlights, and AI-generated summaries. It also deletes your saved searches, working corpora, custom volume scopes, archive visit plans, project leads, collection templates, and any person-identity or document-classification corrections you have made. It deletes your whole research trail as well: every document you opened, every search you ran, and every collection you exported. Erasing your data here will erase it from your other devices too. Your app preferences are kept. This cannot be undone.

<!-- END SOURCE: settings.erase.warning.inventory.templates -->

> **At your pass, under `settings.erase.warning.inventory.corrections`:**
>
> This deletes every downloaded volume and the search index. It deletes all of your research notes, projects, tags, collections, highlights, and AI-generated summaries. It also deletes your saved searches, working corpora, custom volume scopes, archive visit plans, project leads, and any person-identity or document-classification corrections you have made. It deletes your whole research trail as well: every document you opened, every search you ran, and every collection you exported. Because your research data syncs, it goes from your other devices too. Your app preferences are kept. This cannot be undone.

---

#### 14. Short strings bumped since the build-42 pass — the parts about this area

##### Menus, tooltips, and short labels › Chronology, Corpus Analytics, Person Analytics, Cross-Ref…

*`browse.analysisTools.help.v4` · 09-Settings-and-App.md:1736*

<!-- SOURCE: FRUSExplorer/Browser/BrowserView.swift | lines: 519–520 | key: browse.analysisTools.help.v4 -->

Chronology, Corpus Analytics, Person Analytics, Cross-Reference Analytics, Archival Analytics, Series Maps, and the corpus Word Cloud

<!-- END SOURCE: browse.analysisTools.help.v4 -->

> **At your pass, under `browse.analysisTools.help.v3`:**
>
> Chronology, Corpus Analytics, Person Analytics, Cross-Reference Analytics, Archival Analytics, Semantic Analytics, and the corpus Word Cloud

---

##### Menus, tooltips, and short labels › Corpus, Person, Cross-Reference, and Archival analytics, …

*`mainwindow.tools.analytics.menu.help.v4` · 09-Settings-and-App.md:1744*

<!-- SOURCE: FRUSExplorer/App/MainWindowView.swift | lines: 423–424 | key: mainwindow.tools.analytics.menu.help.v4 -->

Corpus, Person, Cross-Reference, and Archival analytics, Series Maps, Chronology, and Word Cloud

<!-- END SOURCE: mainwindow.tools.analytics.menu.help.v4 -->

> **At your pass, under `mainwindow.tools.analytics.menu.help.v3`:**
>
> Corpus, Person, Cross-Reference, Archival, and Semantic analytics, Chronology, and Word Cloud

---

## Part 2 — New since your pass (491)

### 05 Analytics — new

#### 5. Analytics — Explanatory Captions & Info Popovers

##### Cross-Reference Graph — Save As (#1990) › `graph.save.menu`

*The graph’s two saves, added by row L42 of the plan of record from 2026-11-25 (2026-11-27): a **Save As** menu in the graph’s toolbar and in a bar under its reference list, whose **Working Corpus…** asks before it saves every document the graph holds as drawn as a working corpus, and whose **Archives Visit…** opens the Add to Archives Visit picker over the same documents with a line of its own. The question’s message is the corpus’s description, the coverage line every corpus shows (“142 of 267 documents indexed on this device”), and the lines below; the picker’s line follows its own “Adding 143 documents: archival sources + unprinted references — ”. A corpus’s name and description are stored with it, so a change here reaches the next save, not one already made.*

*`graph.save.menu` · 05-Analytics.md:161*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.saveAsName | lines: 1647–1647 | key: graph.save.menu -->

Save As

<!-- END SOURCE: graph.save.menu -->

*The menu’s name, in the graph’s toolbar and in the bar under the reference list; VoiceOver reads it, and an iPad’s toolbar overflow shows it.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.menu.help`

*`graph.save.menu.help` · 05-Analytics.md:171*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.saveMenu | lines: 412–413 | key: graph.save.menu.help -->

Save the graph’s documents as a working corpus, or add them to an Archives Visit

<!-- END SOURCE: graph.save.menu.help -->

*The Save As menu’s tooltip on the Mac, and its VoiceOver hint.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.corpus`

*`graph.save.corpus` · 05-Analytics.md:181*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | GraphSaveMenuItems | lines: 2373–2373 | key: graph.save.corpus -->

Working Corpus…

<!-- END SOURCE: graph.save.corpus -->

*The menu’s first item.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit`

*`graph.save.visit` · 05-Analytics.md:191*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | GraphSaveMenuItems | lines: 2377–2377 | key: graph.save.visit -->

Archives Visit…

<!-- END SOURCE: graph.save.visit -->

*The menu’s second item, which opens the Add to Archives Visit picker.*

##### Cross-Reference Graph — Save As (#1990) › `workingCorpus.capture.confirm.title`

*`workingCorpus.capture.confirm.title` · 05-Analytics.md:201*

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | WorkingCorpusSaveModifier | lines: 292–292 | key: workingCorpus.capture.confirm.title -->

Save as Working Corpus?

<!-- END SOURCE: workingCorpus.capture.confirm.title -->

*The question before a working corpus is saved from the graph (and, after L56, from Chronology). Its message is the source description, the coverage line, the line below when the save keeps fewer than it holds, and the cited-pages line.*

##### Cross-Reference Graph — Save As (#1990) › `workingCorpus.capture.truncated %@ %@`

*`workingCorpus.capture.truncated %@ %@` · 05-Analytics.md:211*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.truncationLine(locale:) | lines: 461–462 | key: workingCorpus.capture.truncated %@ %@ -->

Saving the first %1$@ of %2$@.

<!-- END SOURCE: workingCorpus.capture.truncated %@ %@ -->

*In the question, when a capture holds more than a working corpus keeps (7,500 documents). No graph the records name comes near it.*

##### Cross-Reference Graph — Save As (#1990) › `workingCorpus.capture.saved %@`

*`workingCorpus.capture.saved %@` · 05-Analytics.md:221*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.outcome(savedName:) | lines: 497–498 | key: workingCorpus.capture.saved %@ -->

Saved as the working corpus “%@”

<!-- END SOURCE: workingCorpus.capture.saved %@ -->

*The toast after the save; VoiceOver hears it. `%@` is the corpus’s name.*

##### Cross-Reference Graph — Save As (#1990) › `workingCorpus.capture.failed`

*`workingCorpus.capture.failed` · 05-Analytics.md:231*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.outcome(savedName:) | lines: 494–495 | key: workingCorpus.capture.failed -->

The working corpus could not be saved.

<!-- END SOURCE: workingCorpus.capture.failed -->

*The toast when the save fails.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.subject %@`

*`graph.save.subject %@` · 05-Analytics.md:241*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.subject(documentLabel:) | lines: 1462–1462 | key: graph.save.subject %@ -->

Cross-references of %@

<!-- END SOURCE: graph.save.subject %@ -->

*What a corpus’s name begins with, before ` — ` and the moment of the save, and the name the picker’s New row gives a visit. `%@` is the graph’s document, its volume and number: *frus1952-54v02p1, Doc. 16*.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.source %@ %@`

*`graph.save.source %@ %@` · 05-Analytics.md:251*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.sourceDescription(documentLabel:) | lines: 1472–1473 | key: graph.save.source %@ %@ -->

Cross-reference graph of %1$@, at %2$@

<!-- END SOURCE: graph.save.source %@ %@ -->

*The corpus’s description, which the corpora lists and the exports show, and the question’s first line. `%1$@` is the graph’s document, `%2$@` its depth, one of the three below.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.source.dated %@ %@`

*`graph.save.source.dated %@ %@` · 05-Analytics.md:261*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.dated(_:) | lines: 1480–1481 | key: graph.save.source.dated %@ %@ -->

%1$@, dated %2$@

<!-- END SOURCE: graph.save.source.dated %@ %@ -->

*The description, or the picker’s line, when a date range is brushed on the timeline: `%1$@` the words above, `%2$@` the range’s two days.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.depth.one`

*`graph.save.depth.one` · 05-Analytics.md:271*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1436–1436 | key: graph.save.depth.one -->

one hop

<!-- END SOURCE: graph.save.depth.one -->

*The depth, in the description and the picker’s line.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.depth.two`

*`graph.save.depth.two` · 05-Analytics.md:281*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1437–1437 | key: graph.save.depth.two -->

two hops

<!-- END SOURCE: graph.save.depth.two -->

*As above.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.depth.three`

*`graph.save.depth.three` · 05-Analytics.md:291*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1438–1438 | key: graph.save.depth.three -->

three hops

<!-- END SOURCE: graph.save.depth.three -->

*As above.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.depth.n.one`

*`graph.save.depth.n.one` · 05-Analytics.md:301*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1439–1439 | key: graph.save.depth.n.one -->

%@ hop

<!-- END SOURCE: graph.save.depth.n.one -->

*A depth the graph does not offer today, written as a count.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.depth.n.many`

*`graph.save.depth.n.many` · 05-Analytics.md:311*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1440–1440 | key: graph.save.depth.n.many -->

%@ hops

<!-- END SOURCE: graph.save.depth.n.many -->

*As above.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.empty`

*`graph.save.empty` · 05-Analytics.md:321*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.nothingToSave | lines: 1503–1504 | key: graph.save.empty -->

The graph holds no document within the brushed dates, so there is nothing to save.

<!-- END SOURCE: graph.save.empty -->

*The toast when a brushed range takes in no document, dated or undated, so neither save has anything to take.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.pages.one %@`

*`graph.save.pages.one %@` · 05-Analytics.md:331*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.pagesNote(locale:) | lines: 1516–1517 | key: graph.save.pages.one %@ -->

The graph’s %@ cited page could not be resolved to a document and is left out.

<!-- END SOURCE: graph.save.pages.one %@ -->

*The question’s last line when the graph holds a cited page node, which opens nothing and is no document.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.pages.many %@`

*`graph.save.pages.many %@` · 05-Analytics.md:341*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.pagesNote(locale:) | lines: 1518–1519 | key: graph.save.pages.many %@ -->

The graph’s %@ cited pages could not be resolved to documents and are left out.

<!-- END SOURCE: graph.save.pages.many %@ -->

*As above, for more than one.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.source %@ %@`

*`graph.save.visit.source %@ %@` · 05-Analytics.md:351*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1550–1551 | key: graph.save.visit.source %@ %@ -->

from the cross-reference graph of %1$@, at %2$@

<!-- END SOURCE: graph.save.visit.source %@ %@ -->

*The picker’s line begins with it, after the picker’s own “Adding 143 documents: archival sources + unprinted references — ”, so it starts in lower case.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.whole %@`

*`graph.save.visit.whole %@` · 05-Analytics.md:361*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1566–1567 | key: graph.save.visit.whole %@ -->

On this device a visit of these documents lists %@

<!-- END SOURCE: graph.save.visit.whole %@ -->

*The line’s second sentence when every document is in a volume this device has indexed. `%@` is the count of targets below.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.partial %@ %@`

*`graph.save.visit.partial %@ %@` · 05-Analytics.md:371*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1561–1562 | key: graph.save.visit.partial %@ %@ -->

On this device a visit of these documents lists %1$@, from the %2$@ indexed here

<!-- END SOURCE: graph.save.visit.partial %@ %@ -->

*The second sentence otherwise: `%1$@` the targets, `%2$@` the documents in volumes indexed here, the only ones a visit reads.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.targets.one %@`

*`graph.save.visit.targets.one %@` · 05-Analytics.md:381*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1556–1556 | key: graph.save.visit.targets.one %@ -->

%@ target

<!-- END SOURCE: graph.save.visit.targets.one %@ -->

*The count in the second sentence.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.targets.many %@`

*`graph.save.visit.targets.many %@` · 05-Analytics.md:391*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1557–1557 | key: graph.save.visit.targets.many %@ -->

%@ targets

<!-- END SOURCE: graph.save.visit.targets.many %@ -->

*As above.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.classes.listed.one %@`

*`graph.save.visit.classes.listed.one %@` · 05-Analytics.md:401*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1572–1573 | key: graph.save.visit.classes.listed.one %@ -->

The graph’s %@ central-file class is among them

<!-- END SOURCE: graph.save.visit.classes.listed.one %@ -->

*The line’s last sentence, where the graph draws a central-file class: a visit lists every class a document’s footnotes cite, as the graph draws one for each (L63, decision 235). “Them” is the targets of the sentence before. `%@` is the graph’s classes.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.classes.listed.many %@`

*`graph.save.visit.classes.listed.many %@` · 05-Analytics.md:411*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1574–1575 | key: graph.save.visit.classes.listed.many %@ -->

The graph’s %@ central-file classes are among them

<!-- END SOURCE: graph.save.visit.classes.listed.many %@ -->

*As above, for more than one class.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.classes.partial.one %@ %@`

*`graph.save.visit.classes.partial.one %@ %@` · 05-Analytics.md:421*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1582–1583 | key: graph.save.visit.classes.partial.one %@ %@ -->

Of the graph’s %1$@ central-file class, it lists %2$@

<!-- END SOURCE: graph.save.visit.classes.partial.one %@ %@ -->

*The last sentence instead, where a visit lists fewer of the graph’s classes than it draws, which only a volume indexed again between the graph’s read and the line’s can leave. “It” is the visit of the sentence before. `%1$@` is the graph’s classes, `%2$@` how many of them a visit lists; the count follows the verb, so nothing has to agree with it.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.classes.partial.many %@ %@`

*`graph.save.visit.classes.partial.many %@ %@` · 05-Analytics.md:431*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1584–1585 | key: graph.save.visit.classes.partial.many %@ %@ -->

Of the graph’s %1$@ central-file classes, it lists %2$@

<!-- END SOURCE: graph.save.visit.classes.partial.many %@ %@ -->

*As above, for more than one class.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.added.one %@ %@`

*`graph.save.visit.added.one %@ %@` · 05-Analytics.md:469*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitOutcome(documentCount:planName:locale:) | lines: 1613–1614 | key: graph.save.visit.added.one %@ %@ -->

Added %1$@ document to “%2$@”

<!-- END SOURCE: graph.save.visit.added.one %@ %@ -->

*The toast after the add; VoiceOver hears it. `%2$@` is the visit’s name.*

##### Cross-Reference Graph — Save As (#1990) › `graph.save.visit.added.many %@ %@`

*`graph.save.visit.added.many %@ %@` · 05-Analytics.md:479*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitOutcome(documentCount:planName:locale:) | lines: 1615–1616 | key: graph.save.visit.added.many %@ %@ -->

Added %1$@ documents to “%2$@”

<!-- END SOURCE: graph.save.visit.added.many %@ %@ -->

*As above, for more than one document.*

##### Chronology — Save as Working Corpus (L56) › `chronology.rangeMenu`

*Chronology’s save of a range, added by row L56 of the plan of record from 2026-11-25 (2026-11-27, decisions 184 and 185): **Save as Working Corpus…**, in the **This Range** menu of Chronology’s toolbar, asks before it saves every document whose dates overlap the range the screen shows, and a toast says what it did. The question’s title and the toast are the cross-reference graph’s (`workingCorpus.capture.confirm.title` and `workingCorpus.capture.saved %@`, under *Cross-Reference Graph — Save As (#1990)* above). Its message is the corpus’s description, the coverage line every corpus shows (“1,195 of 1,195 documents indexed on this device”), and the lines below. A corpus’s name and description are stored with it, so a change here reaches the next save, not one already made.*

*`chronology.rangeMenu` · 05-Analytics.md:688*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1208–1208 | key: chronology.rangeMenu -->

This Range

<!-- END SOURCE: chronology.rangeMenu -->

*The toolbar’s menu of the range’s three actions: Search in this range, Word Cloud for this range and Save as Working Corpus…, the first two in their words of before (`chronology.searchRange`, `chronology.wordcloud`). It takes the place Word Cloud for this range had as an item of its own: a sixth item moved Done and About Chronology into an iPhone’s overflow menu at the default text size. A named `Label`, so VoiceOver reads it and a bar too narrow for it lists it by name in its overflow.*

##### Chronology — Save as Working Corpus (L56) › `chronology.rangeMenu.help`

*`chronology.rangeMenu.help` · 05-Analytics.md:698*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1211–1212 | key: chronology.rangeMenu.help -->

Search in the displayed date range, build a word cloud from it, or save it as a working corpus

<!-- END SOURCE: chronology.rangeMenu.help -->

*The menu’s tooltip on the Mac.*

##### Chronology — Save as Working Corpus (L56) › `chronology.saveCorpus`

*`chronology.saveCorpus` · 05-Analytics.md:708*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1201–1201 | key: chronology.saveCorpus -->

Save as Working Corpus…

<!-- END SOURCE: chronology.saveCorpus -->

*The last item of the toolbar’s This Range menu, after the two hand-offs. Offered whenever the range the screen shows holds a document of any kind; the hand-offs need one dated inside it.*

##### Chronology — Save as Working Corpus (L56) › `chronology.saveCorpus.help`

*`chronology.saveCorpus.help` · 05-Analytics.md:718*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1205–1206 | key: chronology.saveCorpus.help -->

Save every document of the displayed date range as a working corpus

<!-- END SOURCE: chronology.saveCorpus.help -->

*The item’s tooltip in the Mac’s menu.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.subject %@`

*`chronology.save.subject %@` · 05-Analytics.md:728*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.subject(locale:) | lines: 189–189 | key: chronology.save.subject %@ -->

Chronology, %@

<!-- END SOURCE: chronology.save.subject %@ -->

*The corpus’s name, before ` — ` and the capture’s stamp: “Chronology, Oct 1 – 31, 1962 — Nov 27, 2026 at 5:22 PM”. The %@ is the range’s two days in the reader’s own date format; over 7,500 documents it is the shorter range the save names.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.source %@`

*`chronology.save.source %@` · 05-Analytics.md:738*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.sourceDescription(locale:) | lines: 199–200 | key: chronology.save.source %@ -->

Chronology, %@: every document whose dates overlap the range

<!-- END SOURCE: chronology.save.source %@ -->

*The corpus’s description, which the corpus lists and the exports print, and the question’s first line, with a full stop after it. It is enough to make the set again: the same two days in Chronology, all three kinds of document.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.inside.one %@`

*`chronology.save.kind.inside.one %@` · 05-Analytics.md:748*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 245–245 | key: chronology.save.kind.inside.one %@ -->

%@ is dated inside the range

<!-- END SOURCE: chronology.save.kind.inside.one %@ -->

*The first of the sentence of kinds, singular. The sentence lists the kinds the save holds, joined “, ” and “, and ”, with a full stop: “500 are dated inside the range, 25 extend beyond the range, and 670 span more than a year.” A kind it holds none of is left out.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.inside.many %@`

*`chronology.save.kind.inside.many %@` · 05-Analytics.md:758*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 246–246 | key: chronology.save.kind.inside.many %@ -->

%@ are dated inside the range

<!-- END SOURCE: chronology.save.kind.inside.many %@ -->

*The same, plural: the documents the date sections list.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.beyond.one %@`

*`chronology.save.kind.beyond.one %@` · 05-Analytics.md:768*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 252–252 | key: chronology.save.kind.beyond.one %@ -->

%@ extends beyond the range

<!-- END SOURCE: chronology.save.kind.beyond.one %@ -->

*Singular: a document whose dates begin before the range or end after it, which the screen lists under its “extend beyond this range” chip.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.beyond.many %@`

*`chronology.save.kind.beyond.many %@` · 05-Analytics.md:778*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 253–253 | key: chronology.save.kind.beyond.many %@ -->

%@ extend beyond the range

<!-- END SOURCE: chronology.save.kind.beyond.many %@ -->

*The same, plural.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.spanning.one %@`

*`chronology.save.kind.spanning.one %@` · 05-Analytics.md:788*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 259–259 | key: chronology.save.kind.spanning.one %@ -->

%@ spans more than a year

<!-- END SOURCE: chronology.save.kind.spanning.one %@ -->

*Singular: a document whose dates span more than a year, mostly an editorial note, which the screen lists under its “span more than a year” chip.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.kind.spanning.many %@`

*`chronology.save.kind.spanning.many %@` · 05-Analytics.md:798*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 260–260 | key: chronology.save.kind.spanning.many %@ -->

%@ span more than a year

<!-- END SOURCE: chronology.save.kind.spanning.many %@ -->

*The same, plural.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.cut %@ %@ %@ %@ %@`

*`chronology.save.cut %@ %@ %@ %@ %@` · 05-Analytics.md:808*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.cutSentence(locale:) | lines: 274–275 | key: chronology.save.cut %@ %@ %@ %@ %@ -->

%1$@ holds %2$@ documents, more than the %3$@ a working corpus keeps, so the save ends on %4$@, the last whole day that fits. To save the rest, save again from %5$@.

<!-- END SOURCE: chronology.save.cut %@ %@ %@ %@ %@ -->

*Said before a save of a range that holds more than a corpus keeps, after the coverage line: the range the screen shows, its count, the budget, the day the save ends on and the day after it. “Jan 1 – Dec 31, 1945 holds 12,030 documents, more than the 7,500 a working corpus keeps, so the save ends on Aug 14, 1945, …” on a device with the whole series.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.legendFilter`

*`chronology.save.legendFilter` · 05-Analytics.md:818*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.legendFilterSentence | lines: 286–287 | key: chronology.save.legendFilter -->

The legend’s filter narrows the list and not the save, which holds every volume’s documents. [[I don't understand context for this. Let's go over in the session.]]

<!-- END SOURCE: chronology.save.legendFilter -->

*The question’s last line while a tap on the chart’s legend narrows the list to one volume, or to the volumes folded into Other (decision 185).*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.empty`

*`chronology.save.empty` · 05-Analytics.md:828*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.nothingToSave | lines: 293–294 | key: chronology.save.empty -->

The range holds no document, so there is nothing to save.

<!-- END SOURCE: chronology.save.empty -->

*The toast in place of the question when the range’s documents have gone since the screen loaded, as a volume removed would leave it: the item is offered only over a range that holds one.*

##### Chronology — Save as Working Corpus (L56) › `chronology.save.firstDayOver %@ %@ %@`

*`chronology.save.firstDayOver %@ %@ %@` · 05-Analytics.md:838*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.firstDayOverLimitSentence(day:count:limit:locale:) | lines: 309–310 | key: chronology.save.firstDayOver %@ %@ %@ -->

The range cannot be saved: its first day with documents, %1$@, holds %2$@ of them, more than the %3$@ a working corpus keeps.

<!-- END SOURCE: chronology.save.firstDayOver %@ %@ %@ -->

*The toast in place of the question when no whole day of the range fits, since the documents of its first day with any are already more than a corpus keeps. No range of the series comes near it: no day is overlapped by more than 1,507 documents with the whole series indexed.*

##### Analytics Export — Word Cloud caveats › Coverage, for a working corpus (L65)

*A working corpus's cloud counts the corpus's documents indexed on the device that made it. The caveat follows Population, and the corpus's own sentence fills its `%@`: “142 of 267 documents indexed on this device”. A corpus wholly indexed takes the first form; one with documents in volumes the device has not indexed, the second.*

*`wordcloud.export.caveat.coverage %@` · 05-Analytics.md:1329*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.coverageCaveat | lines: 370–371 | key: wordcloud.export.caveat.coverage %@ | shared: iOS+macOS (single edit point) -->

Coverage: %@.

<!-- END SOURCE: wordcloud.export.caveat.coverage -->

*`wordcloud.export.caveat.coverage.partial %@` · 05-Analytics.md:1335*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.coverageCaveat | lines: 373–374 | key: wordcloud.export.caveat.coverage.partial %@ | shared: iOS+macOS (single edit point) -->

Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed.

<!-- END SOURCE: wordcloud.export.caveat.coverage.partial -->

#### 13. Series Maps — the semantic map, its regions, its slices and its vectors, and the series' chronology and cross-references

##### 13.1 What the window and each map say about themselves › Chronology: its heading

*Changed in row L93 (2026-12-03), the owner's answers 145 and 146: the window is **Series Maps**, where it was *Semantic Analytics*, and each of its three maps has a header of its own, its title and a line saying what it is drawn from. Until L93 one header, *How the corpus’s language sits*, said of all three that documents were "placed by an AI model’s scoring of the meaning of its language, not by citations or archival provenance", above the cross-reference graph too. The words are the preview the owner chose; where the row changed them, its decisions say so (§4). The model's warning, and the header's fold to it, are Language's alone.*

**Language.** *The semantic map, as the window opens.*

*`seriesMaps.header.chronology.title` · 05-Analytics.md:1945*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.body | lines: 194–195 | key: seriesMaps.header.chronology.title | shared: iOS+macOS (single edit point) -->

A timeline of the entire series

<!-- END SOURCE: seriesMaps.header.chronology.title -->

##### 13.1 What the window and each map say about themselves › Chronology: what it draws

*`seriesMaps.header.chronology.source` · 05-Analytics.md:1952*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySource(index:locale:) | lines: 435–436 | key: seriesMaps.header.chronology.source | shared: iOS+macOS (single edit point) -->

Every document on the day the editors dated it.

<!-- END SOURCE: seriesMaps.header.chronology.source -->

##### 13.1 What the window and each map say about themselves › Chronology: what it counts and does not draw

*`seriesMaps.header.chronology.span %@` · 05-Analytics.md:1959*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySource(index:locale:) | lines: 439–440 | key: seriesMaps.header.chronology.span %@ | shared: iOS+macOS (single edit point) -->

%@ dated only to a span are counted, not drawn.

<!-- END SOURCE: seriesMaps.header.chronology.span %@ -->

*(Interpolated with the index's count of documents dated only to a span, 11,166, after the sentence above.)*

**Cross-References.**

##### 13.1 What the window and each map say about themselves › Cross-References: its heading

*`seriesMaps.header.graph.title` · 05-Analytics.md:1970*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.body | lines: 200–201 | key: seriesMaps.header.graph.title | shared: iOS+macOS (single edit point) -->

The entire series's cross references

<!-- END SOURCE: seriesMaps.header.graph.title -->

##### 13.1 What the window and each map say about themselves › Cross-References: what it draws, before the index is read

*`seriesMaps.header.graph.source` · 05-Analytics.md:1977*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSource(index:locale:) | lines: 455–456 | key: seriesMaps.header.graph.source | shared: iOS+macOS (single edit point) -->

Every citation the editors printed from one document to another.

<!-- END SOURCE: seriesMaps.header.graph.source -->

##### 13.1 What the window and each map say about themselves › Cross-References: what it draws, counted

*`seriesMaps.header.graph.source.counted %@ %@` · 05-Analytics.md:1984*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSource(index:locale:) | lines: 459–460 | key: seriesMaps.header.graph.source.counted %@ %@ | shared: iOS+macOS (single edit point) -->

Every citation the editors printed from one document to another; %1$@ of %2$@ are in footnotes.

<!-- END SOURCE: seriesMaps.header.graph.source.counted %@ %@ -->

*(Interpolated with the index's links in footnotes, 139,285, and its links, 146,699.)*

##### 13.7 Your Research — the map scoped to your own documents (L77) › The menu beside Administration

*New in row L77 of the plan of record from 2026-11-25 (#2120). The map takes one of the reader's own sets of documents as its scope — a tag, a collection, a working corpus or a saved search — from a menu of its own beside **Administration**, and only the set's own documents keep their color. The menu's name and its lists are the owner's (decision 354): *Your Research*, holding *Tag*, *Collection*, *Working Corpus* and *Saved Search*, as the Word Cloud names them. The line's sentences are the row's proposal, the owner's to keep or change (§4), and they say why a word cloud of the same set can count fewer (decision 355). The line names the set's documents and never says "whole volumes", which the volume scopes' line must (§13.1's caveat stands beside it).*

*The owner's name (decision 354). Its lists are titled by the four kinds' names, below.*

*`semanticMap.scope.research` · 05-Analytics.md:2383*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapReaderSetsMenu.body | lines: 3934–3934 | key: semanticMap.scope.research | shared: iOS+macOS (single edit point) -->

Your Research

<!-- END SOURCE: semanticMap.scope.research -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › A saved search with no name, in its list

*As the Word Cloud's scope menu names one.*

*`semanticMap.scope.research.untitled` · 05-Analytics.md:2392*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift | SemanticMapScopeReader.name(of:) | lines: 416–416 | key: semanticMap.scope.research.untitled | shared: iOS+macOS (single edit point) -->

Untitled

<!-- END SOURCE: semanticMap.scope.research.untitled -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › The line under the controls, by kind of set

*The first sentence of the line when the set has documents on the map. `%1$@` is its documents and `%2$@` the volumes they fall in, each a count with its noun: “12 documents”, “1 volume”.*

*4 keys, `semanticMap.scope.set.tag %@ %@` to `semanticMap.scope.set.savedSearch %@ %@` · 05-Analytics.md:2401*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.inScopeFormat | lines: 508–518 | keys: semanticMap.scope.set.tag %@ %@, semanticMap.scope.set.collection %@ %@, semanticMap.scope.set.workingCorpus %@ %@, semanticMap.scope.set.savedSearch %@ %@ | shared: iOS+macOS (single edit point) -->

**A tag:** In scope: the tag’s %1$@ on the map, in %2$@.

**A collection:** In scope: the collection’s %1$@ on the map, in %2$@.

**A working corpus:** In scope: the working corpus’s %1$@ on the map, in %2$@.

**A saved search:** In scope: the saved search’s %1$@ on the map, in %2$@.

<!-- END SOURCE: semanticMap.scope.set.tag/.collection/.workingCorpus/.savedSearch -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › Its documents a word cloud does not count

*After the first sentence: the set's documents on the map that are in volumes this device has not indexed. The map draws them; a word cloud of the same set counts the text of what is indexed here, so where its count is smaller this says why (decision 355). `%@` is the count.*

*`semanticMap.scope.set.notIndexed.one`, `semanticMap.scope.set.notIndexed.many %@` · 05-Analytics.md:2416*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:indexedVolumeIDs:locale:) | lines: 464–468 | keys: semanticMap.scope.set.notIndexed.one, semanticMap.scope.set.notIndexed.many %@ | shared: iOS+macOS (single edit point) -->

**One:** One of them is in a volume not indexed on this device, so a word cloud does not count it.

**More:** %@ of them are in volumes not indexed on this device, so a word cloud does not count them.

<!-- END SOURCE: semanticMap.scope.set.notIndexed.one/.many -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › Its documents with no point on the map

*After the first sentence, or after* No mapped documents in this scope. *when none has a point. A chapter's opening, front matter and an appendix carry no point, nor does a volume newer than the map. `%@` is the count.*

*`semanticMap.scope.set.unplaced.one`, `semanticMap.scope.set.unplaced.many %@` · 05-Analytics.md:2427*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 476–480 | keys: semanticMap.scope.set.unplaced.one, semanticMap.scope.set.unplaced.many %@ | shared: iOS+macOS (single edit point) -->

**One:** One of its documents has no point on the map.

**More:** %@ of its documents have no point on the map.

<!-- END SOURCE: semanticMap.scope.set.unplaced.one/.many -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › What a search reached

*For a saved search, and a collection linked to one, which run on the device over the volumes indexed there. `%@` in the second is a count of volumes with its noun, and in the third a number of results, 1,000, Search's own limit.*

*`semanticMap.scope.set.searchedNone`, `semanticMap.scope.set.searched %@`, `semanticMap.scope.set.keptFirst %@` · 05-Analytics.md:2438*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 485–494 | keys: semanticMap.scope.set.searchedNone, semanticMap.scope.set.searched %@, semanticMap.scope.set.keptFirst %@ | shared: iOS+macOS (single edit point) -->

**No volume indexed:** No volume is indexed on this device, so the search found nothing.

**The volumes it ran over:** The search ran over the %@ indexed on this device.

**At Search's limit:** Only its first %@ results are in scope.

<!-- END SOURCE: semanticMap.scope.set.searchedNone/.searched/.keptFirst -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › While a search runs

*`semanticMap.scope.set.searching` · 05-Analytics.md:2449*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.readerSetCaption | lines: 3229–3230 | key: semanticMap.scope.set.searching | shared: iOS+macOS (single edit point) -->

Running the saved search…

<!-- END SOURCE: semanticMap.scope.set.searching -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › A set that has gone

*The whole line, with no count: a set deleted here or on another device scopes the map to nothing, never to the whole series.*

*4 keys, `semanticMap.scope.set.gone.tag` to `semanticMap.scope.set.gone.savedSearch` · 05-Analytics.md:2458*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.goneSentence | lines: 529–539 | keys: semanticMap.scope.set.gone.tag, semanticMap.scope.set.gone.collection, semanticMap.scope.set.gone.workingCorpus, semanticMap.scope.set.gone.savedSearch | shared: iOS+macOS (single edit point) -->

**A tag:** This tag has been deleted, here or on another device, so nothing is in scope.

**A collection:** This collection has been deleted, here or on another device, so nothing is in scope.

**A working corpus:** This working corpus has been deleted, here or on another device, so nothing is in scope.

**A saved search:** This saved search has been deleted, here or on another device, so nothing is in scope.

<!-- END SOURCE: semanticMap.scope.set.gone.* -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › A search that cannot give documents

*The whole line, with no count. The first is a collection linked to a saved search that has gone; the second a search the device could not run.*

*`semanticMap.scope.set.linkedSearchGone`, `semanticMap.scope.set.searchFailed` · 05-Analytics.md:2473*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 445–449 | keys: semanticMap.scope.set.linkedSearchGone, semanticMap.scope.set.searchFailed | shared: iOS+macOS (single edit point) -->

**Its saved search gone:** The saved search this collection follows has been deleted, so nothing is in scope.

**The search could not run:** The saved search could not run on this device, so nothing is in scope.

<!-- END SOURCE: semanticMap.scope.set.linkedSearchGone/.searchFailed -->

##### 13.7 Your Research — the map scoped to your own documents (L77) › The four kinds: the menu's lists, and a set's name when its record has gone

*The titles of the four lists under *Your Research*, as the Word Cloud's scope menu names them (decision 354), each shown when the reader has a set of its kind; and the scope chip's name for a map continued from another device whose set this device no longer holds, when the other device sent no name.*

*4 keys, `semanticMap.scope.set.kind.tag` to `semanticMap.scope.set.kind.savedSearch` · 05-Analytics.md:2484*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift | SemanticMapScopeReader.kindName | lines: 427–431 | keys: semanticMap.scope.set.kind.tag, semanticMap.scope.set.kind.collection, semanticMap.scope.set.kind.workingCorpus, semanticMap.scope.set.kind.savedSearch | shared: iOS+macOS (single edit point) -->

**A tag:** Tag

**A collection:** Collection

**A working corpus:** Working Corpus

**A saved search:** Saved Search

<!-- END SOURCE: semanticMap.scope.set.kind.* -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Choosing the view: the picker's name, which VoiceOver reads

*New in row L76 of the plan of record from 2026-11-25 (#2119). On an iPad and the Mac the map's window puts two pictures of the whole series in the map's place, drawn under the map's own scope and lens (decision 367), from four bundled files the series maps tool computes. Every name in them is counted, none chosen (decision 370). The words are the row's proposal, the owner's to keep or change (§4).*

**Choosing the view.** *On an iPad and the Mac only; an iPhone's window shows the map alone (decision 368).*

*`seriesMaps.kind.picker` · 05-Analytics.md:2503*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.toolbar | lines: 1470–1470 | key: seriesMaps.kind.picker | shared: iOS+macOS (single edit point) -->

Show

<!-- END SOURCE: seriesMaps.kind.picker -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Choosing the view: the map

*`seriesMaps.kind.language` · 05-Analytics.md:2511*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 69–69 | key: seriesMaps.kind.language | shared: iOS+macOS (single edit point) -->

Meaning

<!-- END SOURCE: seriesMaps.kind.language -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Choosing the view: the chronology

*`seriesMaps.kind.chronology` · 05-Analytics.md:2518*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 71–71 | key: seriesMaps.kind.chronology | shared: iOS+macOS (single edit point) -->

Timeline

<!-- END SOURCE: seriesMaps.kind.chronology -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Choosing the view: the graph

*`seriesMaps.kind.crossReferences` · 05-Analytics.md:2525*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 73–73 | key: seriesMaps.kind.crossReferences | shared: iOS+macOS (single edit point) -->

Cross-References

<!-- END SOURCE: seriesMaps.kind.crossReferences -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › While the series maps load, or when they cannot: loading

*`seriesMaps.pending` · 05-Analytics.md:2532*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.describe(_:) | lines: 447–447 | key: seriesMaps.pending | shared: iOS+macOS (single edit point) -->

Loading the series maps…

<!-- END SOURCE: seriesMaps.pending -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › While the series maps load, or when they cannot: the headline when they cannot be drawn

*`seriesMaps.unavailable` · 05-Analytics.md:2539*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyView.body | lines: 72–72 | key: seriesMaps.unavailable | shared: iOS+macOS (single edit point) -->

Series maps unavailable

<!-- END SOURCE: seriesMaps.unavailable -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › While the series maps load, or when they cannot: a build without the files

*`seriesMaps.noArtifact` · 05-Analytics.md:2546*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.describe(_:) | lines: 449–450 | key: seriesMaps.noArtifact | shared: iOS+macOS (single edit point) -->

This build does not carry the series maps.

<!-- END SOURCE: seriesMaps.noArtifact -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › While the series maps load, or when they cannot: files made for another map

*`seriesMaps.mismatch` · 05-Analytics.md:2553*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.describe(_:) | lines: 452–453 | key: seriesMaps.mismatch | shared: iOS+macOS (single edit point) -->

The series maps were made for another semantic map, so they are not being drawn.

<!-- END SOURCE: seriesMaps.mismatch -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › While the series maps load, or when they cannot: files that cannot be read

*`seriesMaps.malformed` · 05-Analytics.md:2560*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.describe(_:) | lines: 455–456 | key: seriesMaps.malformed | shared: iOS+macOS (single edit point) -->

The series maps could not be read.

<!-- END SOURCE: seriesMaps.malformed -->

**The chronology's rows.** *Computed, never chosen (decision 370): a row's densest month and its busiest day are counted from the documents, under the scope.*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's rows: a row's decade

*`seriesMaps.chronology.decade %@` · 05-Analytics.md:2569*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.decadeName(_:) | lines: 127–127 | key: seriesMaps.chronology.decade %@ | shared: iOS+macOS (single edit point) -->

%@s

<!-- END SOURCE: seriesMaps.chronology.decade %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's rows: a row's densest month

*`seriesMaps.chronology.densestMonth %@ %@` · 05-Analytics.md:2576*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.densestMonthLabel(_:locale:) | lines: 95–96 | key: seriesMaps.chronology.densestMonth %@ %@ | shared: iOS+macOS (single edit point) -->

Densest month: %1$@, %2$@

<!-- END SOURCE: seriesMaps.chronology.densestMonth %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's rows: a row's busiest day

*`seriesMaps.chronology.busiestDay %@ %@` · 05-Analytics.md:2583*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.busiestDayLabel(days:documents:locale:) | lines: 112–113 | key: seriesMaps.chronology.busiestDay %@ %@ | shared: iOS+macOS (single edit point) -->

Busiest day: %1$@, %2$@

<!-- END SOURCE: seriesMaps.chronology.busiestDay %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's rows: a row's busiest days, when several tie

*`seriesMaps.chronology.busiestDays %@ %@` · 05-Analytics.md:2590*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.busiestDayLabel(days:documents:locale:) | lines: 118–119 | key: seriesMaps.chronology.busiestDays %@ %@ | shared: iOS+macOS (single edit point) -->

Busiest days: %1$@, each with %2$@

<!-- END SOURCE: seriesMaps.chronology.busiestDays %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's rows: a row with no document placed

*`seriesMaps.chronology.emptyDecade` · 05-Analytics.md:2597*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyRows.labels(_:) | lines: 225–226 | key: seriesMaps.chronology.emptyDecade | shared: iOS+macOS (single edit point) -->

No document placed in this decade

<!-- END SOURCE: seriesMaps.chronology.emptyDecade -->

**The line under the chronology.** *Says what it places, and what it counts and does not draw; the pieces are joined as a list.*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: the whole series

*`seriesMaps.chronology.summary.whole %@` · 05-Analytics.md:2606*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 149–150 | key: seriesMaps.chronology.summary.whole %@ | shared: iOS+macOS (single edit point) -->

%@ placed on the day each is dated.

<!-- END SOURCE: seriesMaps.chronology.summary.whole %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: under a scope

*`seriesMaps.chronology.summary.scoped %@` · 05-Analytics.md:2613*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 146–147 | key: seriesMaps.chronology.summary.scoped %@ | shared: iOS+macOS (single edit point) -->

In scope: %@ placed on the day each is dated.

<!-- END SOURCE: seriesMaps.chronology.summary.scoped %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: what it does not draw

*`seriesMaps.chronology.unplaced %@` · 05-Analytics.md:2620*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 170–171 | key: seriesMaps.chronology.unplaced %@ | shared: iOS+macOS (single edit point) -->

Not drawn: %@.

<!-- END SOURCE: seriesMaps.chronology.unplaced %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: documents dated to a span

*`seriesMaps.chronology.unplaced.span %@` · 05-Analytics.md:2627*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 154–155 | key: seriesMaps.chronology.unplaced.span %@ | shared: iOS+macOS (single edit point) -->

%@ dated to a span of days, months or years

<!-- END SOURCE: seriesMaps.chronology.unplaced.span %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: documents dated before 1860

*`seriesMaps.chronology.unplaced.early %@ %@` · 05-Analytics.md:2634*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 159–160 | key: seriesMaps.chronology.unplaced.early %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ dated before %2$@

<!-- END SOURCE: seriesMaps.chronology.unplaced.early %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The line under the chronology: documents with no date

*`seriesMaps.chronology.unplaced.undated %@` · 05-Analytics.md:2641*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 165–166 | key: seriesMaps.chronology.unplaced.undated %@ | shared: iOS+macOS (single edit point) -->

%@ with no date

<!-- END SOURCE: seriesMaps.chronology.unplaced.undated %@ -->

**The graph's key, labels and line.** *A label names a document as the map's selection card does, by its volume's title and its id (decision 370).*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: the key: a footnote's line

*`seriesMaps.graph.key.footnote` · 05-Analytics.md:2650*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphKey.body | lines: 219–219 | key: seriesMaps.graph.key.footnote | shared: iOS+macOS (single edit point) -->

In a footnote

<!-- END SOURCE: seriesMaps.graph.key.footnote -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: the key: a line of an editorial note or the text

*`seriesMaps.graph.key.text` · 05-Analytics.md:2657*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphKey.body | lines: 223–224 | key: seriesMaps.graph.key.text | shared: iOS+macOS (single edit point) -->

In an editorial note or other text

<!-- END SOURCE: seriesMaps.graph.key.text -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: under a label

*`seriesMaps.graph.citedBy %@` · 05-Analytics.md:2664*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphLabels.named(model:volumeTitle:) | lines: 453–454 | key: seriesMaps.graph.citedBy %@ | shared: iOS+macOS (single edit point) -->

Cited by %@

<!-- END SOURCE: seriesMaps.graph.citedBy %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: one link

*`seriesMaps.count.links.one` · 05-Analytics.md:2671*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.links(_:locale:) | lines: 184–184 | key: seriesMaps.count.links.one | shared: iOS+macOS (single edit point) -->

%@ link

<!-- END SOURCE: seriesMaps.count.links.one -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: links

*`seriesMaps.count.links.many` · 05-Analytics.md:2678*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.links(_:locale:) | lines: 185–185 | key: seriesMaps.count.links.many | shared: iOS+macOS (single edit point) -->

%@ links

<!-- END SOURCE: seriesMaps.count.links.many -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: the line, the whole series

*`seriesMaps.graph.summary.whole %@ %@ %@` · 05-Analytics.md:2685*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSummary(links:linkedDocuments:mask:locale:) | lines: 204–205 | key: seriesMaps.graph.summary.whole %@ %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ between %2$@; %3$@ of the links stand in footnotes.

<!-- END SOURCE: seriesMaps.graph.summary.whole %@ %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: the line under a scope

*`seriesMaps.graph.summary.scoped %@ %@` · 05-Analytics.md:2692*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSummary(links:linkedDocuments:mask:locale:) | lines: 210–211 | key: seriesMaps.graph.summary.scoped %@ %@ | shared: iOS+macOS (single edit point) -->

In scope: %1$@ between its documents, %2$@ in footnotes.

<!-- END SOURCE: seriesMaps.graph.summary.scoped %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's key, labels and line: the links that leave or enter the scope

*`seriesMaps.graph.summary.crossing %@ %@` · 05-Analytics.md:2699*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.crossingFormat(leaving:entering:) | lines: 242–243 | key: seriesMaps.graph.summary.crossing %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ leave the scope and %2$@ enter it, drawn dimmer.

<!-- END SOURCE: seriesMaps.graph.summary.crossing %@ %@ -->

**The chronology's export.** *The methods statement a figure prints and a table carries above its rows.*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: its title

*`seriesMaps.chronology.export.title` · 05-Analytics.md:2708*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 289–290 | key: seriesMaps.chronology.export.title | shared: iOS+macOS (single edit point) -->

The series’ chronology

<!-- END SOURCE: seriesMaps.chronology.export.title -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: its grouping

*`seriesMaps.chronology.export.axis` · 05-Analytics.md:2715*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 291–292 | key: seriesMaps.chronology.export.axis | shared: iOS+macOS (single edit point) -->

By day, a row a decade

<!-- END SOURCE: seriesMaps.chronology.export.axis -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: what it counts

*`seriesMaps.export.unit` · 05-Analytics.md:2722*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 297–297 | key: seriesMaps.export.unit | shared: iOS+macOS (single edit point) -->

Documents

<!-- END SOURCE: seriesMaps.export.unit -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: its dating rule

*`seriesMaps.chronology.export.dating %@` · 05-Analytics.md:2729*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 299–300 | key: seriesMaps.chronology.export.dating %@ | shared: iOS+macOS (single edit point) -->

Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January %@. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

<!-- END SOURCE: seriesMaps.chronology.export.dating %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: how to read it

*`seriesMaps.chronology.export.reading` · 05-Analytics.md:2736*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 306–307 | key: seriesMaps.chronology.export.reading | shared: iOS+macOS (single edit point) -->

How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.

<!-- END SOURCE: seriesMaps.chronology.export.reading -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: the table's title

*`seriesMaps.chronology.table.title` · 05-Analytics.md:2743*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 535–536 | key: seriesMaps.chronology.table.title | shared: iOS+macOS (single edit point) -->

The series’ chronology, by decade

<!-- END SOURCE: seriesMaps.chronology.table.title -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: the decade

*`seriesMaps.chronology.column.decade` · 05-Analytics.md:2750*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 516–516 | key: seriesMaps.chronology.column.decade | shared: iOS+macOS (single edit point) -->

Decade

<!-- END SOURCE: seriesMaps.chronology.column.decade -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: its documents

*`seriesMaps.chronology.column.documents` · 05-Analytics.md:2757*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 517–517 | key: seriesMaps.chronology.column.documents | shared: iOS+macOS (single edit point) -->

Documents

<!-- END SOURCE: seriesMaps.chronology.column.documents -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: its densest month

*`seriesMaps.chronology.column.month` · 05-Analytics.md:2764*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 518–518 | key: seriesMaps.chronology.column.month | shared: iOS+macOS (single edit point) -->

Densest month

<!-- END SOURCE: seriesMaps.chronology.column.month -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: the month's documents

*`seriesMaps.chronology.column.monthDocuments` · 05-Analytics.md:2771*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 519–519 | key: seriesMaps.chronology.column.monthDocuments | shared: iOS+macOS (single edit point) -->

Its documents

<!-- END SOURCE: seriesMaps.chronology.column.monthDocuments -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: its busiest day

*`seriesMaps.chronology.column.days` · 05-Analytics.md:2778*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 520–520 | key: seriesMaps.chronology.column.days | shared: iOS+macOS (single edit point) -->

Busiest day

<!-- END SOURCE: seriesMaps.chronology.column.days -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The chronology's export: column: the day's documents

*`seriesMaps.chronology.column.dayDocuments` · 05-Analytics.md:2785*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 521–521 | key: seriesMaps.chronology.column.dayDocuments | shared: iOS+macOS (single edit point) -->

Its documents

<!-- END SOURCE: seriesMaps.chronology.column.dayDocuments -->

**The graph's export.** *The footnotes' sentence is the website's image's: they chart the editors' annotation practice, not a relation between the documents.*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: its title

*`seriesMaps.graph.export.title` · 05-Analytics.md:2794*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 375–376 | key: seriesMaps.graph.export.title | shared: iOS+macOS (single edit point) -->

The series’ cross-references

<!-- END SOURCE: seriesMaps.graph.export.title -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: its grouping

*`seriesMaps.graph.export.axis` · 05-Analytics.md:2801*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 377–378 | key: seriesMaps.graph.export.axis | shared: iOS+macOS (single edit point) -->

Documents and the editorial cross-references between them

<!-- END SOURCE: seriesMaps.graph.export.axis -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: what it counts

*`seriesMaps.graph.export.unit` · 05-Analytics.md:2808*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 382–382 | key: seriesMaps.graph.export.unit | shared: iOS+macOS (single edit point) -->

Links

<!-- END SOURCE: seriesMaps.graph.export.unit -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: the footnotes

*`seriesMaps.graph.export.footnotes %@ %@` · 05-Analytics.md:2815*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 349–350 | key: seriesMaps.graph.export.footnotes %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ of the %2$@ stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.

<!-- END SOURCE: seriesMaps.graph.export.footnotes %@ %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: how to read position

*`seriesMaps.graph.export.layout.v2 %@` · 05-Analytics.md:2823*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 358–359 | key: seriesMaps.graph.export.layout.v2 %@ | shared: iOS+macOS (single edit point) -->

How to read position: the largest connected group of documents, the central web, is laid out by igraph’s DrL algorithm and turned so that its eras run clockwise; the smaller groups are set around it as discs, each laid out by the Fruchterman–Reingold algorithm at the circular mean of its documents’ dates, the smallest nearest the rim; and the documents with no link stand on the rim, clockwise by date from 1860. The layout’s random seed is %@, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out. [[The references to algorithms need to include links to explanations or the algorithms themsevles need to be explained in plain language.]]

<!-- END SOURCE: seriesMaps.graph.export.layout.v2 %@ -->

*(Interpolated with the index's seed, 18610810.)*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: the lines

*`seriesMaps.graph.export.links` · 05-Analytics.md:2832*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 361–362 | key: seriesMaps.graph.export.links | shared: iOS+macOS (single edit point) -->

Every line is a citation from one printed document to another: blue-grey in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.

<!-- END SOURCE: seriesMaps.graph.export.links -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: the labels, on a figure

*`seriesMaps.graph.export.labels %@` · 05-Analytics.md:2840*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:locale:) | lines: 407–408 | key: seriesMaps.graph.export.labels %@ | shared: iOS+macOS (single edit point) -->

Labels name the %@ documents in the scope most cited from anywhere in the series using their short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: one label, on the most cited

*`seriesMaps.graph.export.labels.one` · 05-Analytics.md:2847*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:locale:) | lines: 403–404 | key: seriesMaps.graph.export.labels.one | shared: iOS+macOS (single edit point) -->

A label names the document most cited in the scope from anywhere in the series using their short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.one -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: one label, on another rank

*`seriesMaps.graph.export.labels.rank %@` · 05-Analytics.md:2854*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:locale:) | lines: 412–413 | key: seriesMaps.graph.export.labels.rank %@ | shared: iOS+macOS (single edit point) -->

A label names one of the documents most cited in the scope, the one ranked %@ from anywhere in the series; the others are left out where a label would cover another or a document lies outside the frame. It names its document using their short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.rank %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: labels that skip a rank

*`seriesMaps.graph.export.labels.ranks %@ %@` · 05-Analytics.md:2861*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:locale:) | lines: 418–419 | key: seriesMaps.graph.export.labels.ranks %@ %@ | shared: iOS+macOS (single edit point) -->

Labels name %1$@ of the documents most cited in the scope, those ranked %2$@ from anywhere in the series; the others are left out where a label would cover another or a document lies outside the frame. They name each document using their short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.ranks %@ %@ -->

*(Interpolated with how many labels the figure draws, and their ranks, such as "1, 2, and 5".)*

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: where a label sits

*`seriesMaps.graph.export.labels.placed` · 05-Analytics.md:2870*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 369–370 | key: seriesMaps.graph.export.labels.placed | shared: iOS+macOS (single edit point) -->

A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

<!-- END SOURCE: seriesMaps.graph.export.labels.placed -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: the table's title

*`seriesMaps.graph.table.title` · 05-Analytics.md:2877*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 567–568 | key: seriesMaps.graph.table.title | shared: iOS+macOS (single edit point) -->

The series’ most-cited documents

<!-- END SOURCE: seriesMaps.graph.table.title -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: column: the rank

*`seriesMaps.graph.column.rank` · 05-Analytics.md:2884*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 552–552 | key: seriesMaps.graph.column.rank | shared: iOS+macOS (single edit point) -->

Rank

<!-- END SOURCE: seriesMaps.graph.column.rank -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: column: the volume

*`seriesMaps.graph.column.volume` · 05-Analytics.md:2891*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 553–553 | key: seriesMaps.graph.column.volume | shared: iOS+macOS (single edit point) -->

Volume

<!-- END SOURCE: seriesMaps.graph.column.volume -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: column: the document

*`seriesMaps.graph.column.document` · 05-Analytics.md:2898*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 554–554 | key: seriesMaps.graph.column.document | shared: iOS+macOS (single edit point) -->

Document

<!-- END SOURCE: seriesMaps.graph.column.document -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: column: its name

*`seriesMaps.graph.column.name` · 05-Analytics.md:2905*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 555–555 | key: seriesMaps.graph.column.name | shared: iOS+macOS (single edit point) -->

Name

<!-- END SOURCE: seriesMaps.graph.column.name -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › The graph's export: column: the documents citing it

*`seriesMaps.graph.column.citedBy` · 05-Analytics.md:2912*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 556–556 | key: seriesMaps.graph.column.citedBy | shared: iOS+macOS (single edit point) -->

Cited by

<!-- END SOURCE: seriesMaps.graph.column.citedBy -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Both exports: the corpus

*`seriesMaps.export.corpus %@` · 05-Analytics.md:2919*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.corpusStatement | lines: 469–470 | key: seriesMaps.export.corpus %@ | shared: iOS+macOS (single edit point) -->

Corpus: the series maps are bundled files covering the %@ of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded.

<!-- END SOURCE: seriesMaps.export.corpus %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Both exports: the scope

*`seriesMaps.export.scoped %@` · 05-Analytics.md:2926*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.corpusStatement | lines: 474–475 | key: seriesMaps.export.scoped %@ | shared: iOS+macOS (single edit point) -->

The current scope covers %@ of them; every count in this export is taken inside that scope.

<!-- END SOURCE: seriesMaps.export.scoped %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Both exports: the color lens

*`seriesMaps.export.lens %@` · 05-Analytics.md:2933*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.lensSentence(_:) | lines: 483–484 | key: seriesMaps.export.lens %@ | shared: iOS+macOS (single edit point) -->

Color lens in effect when this export was taken: %@, the semantic map’s. The lens changes only how the documents are colored.

<!-- END SOURCE: seriesMaps.export.lens %@ -->

##### 13.9 The series' chronology and cross-references beside the map (L76) › Both exports: the files

*`seriesMaps.export.artifact %@ %@ %@` · 05-Analytics.md:2940*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.artifactSentence(_:) | lines: 491–492 | key: seriesMaps.export.artifact %@ %@ %@ | shared: iOS+macOS (single edit point) -->

Files: generated %1$@ from corpus %2$@, in the row order of the semantic map %3$@.

<!-- END SOURCE: seriesMaps.export.artifact %@ %@ %@ -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: stepping to the previous day, which VoiceOver reads

*New in row L79 of the plan of record from 2026-11-25, the owner's request of 2026-12-01 (decision 371). A tap on the series' chronology picks a day and on its cross-reference graph a document, as a tap on the map picks one, and each opens a card; the map's own card gains a way to the document's cluster in Browse. The words are the row's proposal, the owner's to keep or change (§4).*

**The chronology's day card.** *A tap on a strip picks a day, not a document (the owner's answer of 2026-12-01): the nearest day within a fingertip's reach that carries a document. Its card lists the day's documents, the scope's first.*

*`seriesMaps.card.day.previous` · 05-Analytics.md:2953*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 134–135 | key: seriesMaps.card.day.previous | shared: iOS+macOS (single edit point) -->

Previous day with documents

<!-- END SOURCE: seriesMaps.card.day.previous -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: stepping to the next day

*`seriesMaps.card.day.next` · 05-Analytics.md:2960*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 138–139 | key: seriesMaps.card.day.next | shared: iOS+macOS (single edit point) -->

Next day with documents

<!-- END SOURCE: seriesMaps.card.day.next -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: how many documents the day holds

*`seriesMaps.card.day.count %@` · 05-Analytics.md:2967*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.countLine(_:) | lines: 185–186 | key: seriesMaps.card.day.count %@ | shared: iOS+macOS (single edit point) -->

%@ dated to this day

<!-- END SOURCE: seriesMaps.card.day.count %@ -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: how many of them the scope holds

*`seriesMaps.card.day.inScope %@` · 05-Analytics.md:2974*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.countLine(_:) | lines: 189–190 | key: seriesMaps.card.day.inScope %@ | shared: iOS+macOS (single edit point) -->

%@ in scope

<!-- END SOURCE: seriesMaps.card.day.inScope %@ -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: the heading over the documents outside the scope

*`seriesMaps.card.day.outside` · 05-Analytics.md:2981*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 153–153 | key: seriesMaps.card.day.outside | shared: iOS+macOS (single edit point) -->

Outside the scope

<!-- END SOURCE: seriesMaps.card.day.outside -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: the door to Analytics' Chronology

*`seriesMaps.card.day.openChronology` · 05-Analytics.md:2988*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 162–162 | key: seriesMaps.card.day.openChronology | shared: iOS+macOS (single edit point) -->

Open in Chronology

<!-- END SOURCE: seriesMaps.card.day.openChronology -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: what Chronology shows

*`seriesMaps.card.day.chronologyNote` · 05-Analytics.md:2995*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 168–169 | key: seriesMaps.card.day.chronologyNote | shared: iOS+macOS (single edit point) -->

Chronology lists the documents in the volumes on this device, by day, around this one.

<!-- END SOURCE: seriesMaps.card.day.chronologyNote -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The chronology's day card: voiceOver's action on a decade's row

*`seriesMaps.chronology.a11y.busiestDay` · 05-Analytics.md:3002*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyRows.row(_:image:) | lines: 197–198 | key: seriesMaps.chronology.a11y.busiestDay | shared: iOS+macOS (single edit point) -->

Show the busiest day

<!-- END SOURCE: seriesMaps.chronology.a11y.busiestDay -->

**The graph's document card.** *Its lists are the series', from the bundled links, which name every document; the cross-reference graph it opens reads the device's index, so for a volume not on the device it shows fewer links, and the card says so.*

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The graph's document card: the door to the document's cross-reference graph

*`seriesMaps.card.graph.open` · 05-Analytics.md:3011*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 255–255 | key: seriesMaps.card.graph.open | shared: iOS+macOS (single edit point) -->

Cross-Reference Graph

<!-- END SOURCE: seriesMaps.card.graph.open -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The graph's document card: when the volume is not on this device

*`seriesMaps.card.graph.notOnDevice` · 05-Analytics.md:3018*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 263–264 | key: seriesMaps.card.graph.notOnDevice | shared: iOS+macOS (single edit point) -->

This volume is not on this device, so its cross-reference graph shows only the documents in other volumes that cite it.

<!-- END SOURCE: seriesMaps.card.graph.notOnDevice -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The graph's document card: the documents it cites

*`seriesMaps.card.graph.cites %@` · 05-Analytics.md:3025*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 271–272 | key: seriesMaps.card.graph.cites %@ | shared: iOS+macOS (single edit point) -->

Cites %@

<!-- END SOURCE: seriesMaps.card.graph.cites %@ -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The graph's document card: the documents that cite it

*`seriesMaps.card.graph.citedBy %@` · 05-Analytics.md:3032*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 275–276 | key: seriesMaps.card.graph.citedBy %@ | shared: iOS+macOS (single edit point) -->

Cited by %@

<!-- END SOURCE: seriesMaps.card.graph.citedBy %@ -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › A document in a card's list: its Open

*`seriesMaps.card.row.open` · 05-Analytics.md:3039*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesCardDocumentRow.body | lines: 339–339 | key: seriesMaps.card.row.open | shared: iOS+macOS (single edit point) -->

Open

<!-- END SOURCE: seriesMaps.card.row.open -->

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › A document in a card's list: when its volume is not on this device

*`seriesMaps.card.row.notOnDevice` · 05-Analytics.md:3046*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesCardDocumentRow.body | lines: 343–343 | key: seriesMaps.card.row.notOnDevice | shared: iOS+macOS (single edit point) -->

Not on this device

<!-- END SOURCE: seriesMaps.card.row.notOnDevice -->

**The map's card.** *A document's region is a cluster on Browse's Semantic Clusters axis, which lists its documents; a document between regions has none.*

##### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79) › The map's card: the door to the document's cluster in Browse

*`semanticMap.selection.showInBrowse` · 05-Analytics.md:3055*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.selectionCard | lines: 2818–2819 | key: semanticMap.selection.showInBrowse | shared: iOS+macOS (single edit point) -->

Show Cluster in Browse

<!-- END SOURCE: semanticMap.selection.showInBrowse -->

##### 13.11 A small scope drawn as markers, and the links crossing a scope (L81) › A figure's sentence when it marks one document

*New in row L81 of the plan of record from 2026-11-25, the owner's answer of 2026-12-01 (decision 383). A scope of a hundred documents on the map or fewer draws each of them as a ringed marker, on the map and on the series graph, so that each can be seen, and a figure that draws markers says so among its caveats. And the line under the series graph, with its export's, takes one of four sentences, so that its verbs agree with its counts: L76's one sentence said that 1 link *leave* the scope. The words are the row's proposal, the owner's to keep or change (§4).*

**A figure with markers.** *Among the caveats of a figure of the map or of the series graph, when it draws a small scope's documents as markers.*

*`semanticMap.export.caveat.markers.one` · 05-Analytics.md:3068*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:locale:) | lines: 81–82 | key: semanticMap.export.caveat.markers.one | shared: iOS+macOS (single edit point) -->

The scope’s one document on the map is drawn as a ringed marker, larger than other documents' points, so that it can be seen; the marker’s size says nothing about the document.

<!-- END SOURCE: semanticMap.export.caveat.markers.one -->

##### 13.11 A small scope drawn as markers, and the links crossing a scope (L81) › A figure's sentence when it marks several documents

*`semanticMap.export.caveat.markers.many %@` · 05-Analytics.md:3075*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:locale:) | lines: 84–85 | key: semanticMap.export.caveat.markers.many %@ | shared: iOS+macOS (single edit point) -->

The scope’s %@ documents on the map are each drawn as a ringed marker, larger than other documents' points, so that each can be seen; a marker’s size says nothing about its document.

<!-- END SOURCE: semanticMap.export.caveat.markers.many %@ -->

**The links crossing a scope, by their counts.** *The line under the series graph, and its export's, after its sentence on the links inside the scope. The first count is a phrase of links (*1 link*, *310 links*), the second a number. When neither count is one, the sentence is L76's, in §13.9.*

##### 13.11 A small scope drawn as markers, and the links crossing a scope (L81) › One link leaves the scope, and one enters it

*`seriesMaps.graph.summary.crossing.one %@ %@` · 05-Analytics.md:3084*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.crossingFormat(leaving:entering:) | lines: 233–234 | key: seriesMaps.graph.summary.crossing.one %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ leaves the scope and %2$@ enters it, drawn dimmer.

<!-- END SOURCE: seriesMaps.graph.summary.crossing.one %@ %@ -->

##### 13.11 A small scope drawn as markers, and the links crossing a scope (L81) › One link leaves the scope, and another number enter it

*`seriesMaps.graph.summary.crossing.oneLeaves %@ %@` · 05-Analytics.md:3091*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.crossingFormat(leaving:entering:) | lines: 236–237 | key: seriesMaps.graph.summary.crossing.oneLeaves %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ leaves the scope and %2$@ enter it, drawn dimmer.

<!-- END SOURCE: seriesMaps.graph.summary.crossing.oneLeaves %@ %@ -->

##### 13.11 A small scope drawn as markers, and the links crossing a scope (L81) › Another number of links leave the scope, and one enters it

*`seriesMaps.graph.summary.crossing.oneEnters %@ %@` · 05-Analytics.md:3098*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.crossingFormat(leaving:entering:) | lines: 239–240 | key: seriesMaps.graph.summary.crossing.oneEnters %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ leave the scope and %2$@ enters it, drawn dimmer.

<!-- END SOURCE: seriesMaps.graph.summary.crossing.oneEnters %@ %@ -->

### 06 Archives — new

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.9 Source Explorer and the NARA Catalog › This document’s dateline prints no date, so its rolls below…

*`centralFiles.rolls.indexedNote` · 06-Archives.md:2416*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CountrySeriesRollDates.indexedNote | lines: 1351–1352 | key: centralFiles.rolls.indexedNote -->

This document’s dateline prints no date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.

<!-- END SOURCE: centralFiles.rolls.indexedNote -->

### 07 Search & Browse — new

#### 7. Search & Result-Set Copy

##### 7.7a Working corpora combined and divided (L66) › The lists' actions

*Row L66 of the plan of record from 2026-11-25 (decisions 263 and 265): corpora chosen in a list made into a new corpus, every document any of them holds (*Combine…*), the documents all of them hold (*Documents in Common…*), or one's without another's (*Subtract…*); and a part of a corpus chosen on its own screen, or the rest of it, saved as a new one. Every action makes a new corpus and leaves its sources as they were: the owner retracted L67, which would have edited a corpus in place ("They should remain fixed and reproducible"). **These words are the row's proposal, and the owner's to choose** (decision 265: "labels that sustain their reproducibility"): a new corpus's name and description say how it was made, and name each source by what stays true of it — its name then, its count, its capture's day, its own description and its query — so the set can be made again after a source is renamed or deleted. The samples below are written with two corpora, “Berlin” (3 documents, captured Oct 3, 2026, from a search for berlin wall) and “Cuba” (2 documents, captured Oct 5, 2026, from Chronology), sharing one document.*

*Source: `FRUSCoreKit/Models/WorkingCorpusDerivation.swift` (the rule and its words, which FRUS Explorer Light can use too), `FRUSExplorer/Settings/WorkingCorpusActions.swift` (the lists' actions and questions), `FRUSExplorer/Search/SaveWorkingCorpusSheet.swift` (the save's name field)*

*In the bar *Select* pins over Settings ▸ Working Corpora, Browse ▸ Working Corpora and, on the Mac, the corpora list's context menu for the corpora selected. Each item's second line is drawn under its name, and a menu cuts it after three lines on an iPhone, so *Subtract…*'s leads with what it needs.*

*`corpora.action.combine` · 07-Search-and-Browse.md:985*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.combine | lines: 75–75 | key: corpora.action.combine | shared: iOS+macOS (single edit point) -->

Combine…

<!-- END SOURCE: corpora.action.combine -->

*`corpora.action.combine.help` · 07-Search-and-Browse.md:991*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.combineHelp | lines: 95–96 | key: corpora.action.combine.help | shared: iOS+macOS (single edit point) -->

A new corpus of every document the chosen corpora hold, each once

<!-- END SOURCE: corpora.action.combine.help -->

*`corpora.action.inCommon` · 07-Search-and-Browse.md:997*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.inCommon | lines: 80–80 | key: corpora.action.inCommon | shared: iOS+macOS (single edit point) -->

Documents in Common…

<!-- END SOURCE: corpora.action.inCommon -->

*`corpora.action.inCommon.help` · 07-Search-and-Browse.md:1003*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.inCommonHelp | lines: 101–102 | key: corpora.action.inCommon.help | shared: iOS+macOS (single edit point) -->

A new corpus of the documents every chosen corpus holds

<!-- END SOURCE: corpora.action.inCommon.help -->

*`corpora.action.subtract` · 07-Search-and-Browse.md:1009*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtract | lines: 85–85 | key: corpora.action.subtract | shared: iOS+macOS (single edit point) -->

Subtract…

<!-- END SOURCE: corpora.action.subtract -->

*`corpora.action.subtract.help` · 07-Search-and-Browse.md:1015*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractHelp | lines: 107–108 | key: corpora.action.subtract.help | shared: iOS+macOS (single edit point) -->

Choose two: a new corpus of one’s documents that the other does not hold.

<!-- END SOURCE: corpora.action.subtract.help -->

*`corpora.action.deleteChosen` · 07-Search-and-Browse.md:1021*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.deleteChosen | lines: 90–90 | key: corpora.action.deleteChosen | shared: iOS+macOS (single edit point) -->

Delete…

<!-- END SOURCE: corpora.action.deleteChosen -->

##### 7.7a Working corpora combined and divided (L66) › Deleting the corpora chosen

*The selection's *Delete…* asks first, whatever the count; a row's own *Delete* deletes at once, as Settings' row always has. Interpolated with the count, grouped.*

*`corpora.delete.title.one %@` · 07-Search-and-Browse.md:1031*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.deleteTitle(_:) | lines: 117–118 | key: corpora.delete.title.one %@ | shared: iOS+macOS (single edit point) -->

Delete %@ Working Corpus?

<!-- END SOURCE: corpora.delete.title.one %@ -->

*`corpora.delete.title.many %@` · 07-Search-and-Browse.md:1037*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.deleteTitle(_:) | lines: 119–120 | key: corpora.delete.title.many %@ | shared: iOS+macOS (single edit point) -->

Delete %@ Working Corpora?

<!-- END SOURCE: corpora.delete.title.many %@ -->

*`corpora.delete.message` · 07-Search-and-Browse.md:1043*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.deleteMessage | lines: 125–126 | key: corpora.delete.message | shared: iOS+macOS (single edit point) -->

A delete syncs, and removes what it deletes from every device. If you used this corpus as a seed for other corpora, they will not be affected.

<!-- END SOURCE: corpora.delete.message -->

##### 7.7a Working corpora combined and divided (L66) › Subtract… — which corpus keeps its documents

*Asked when two corpora are chosen. Each answer is interpolated with the two corpora's names, the kept one first: “Berlin” without “Cuba”, then “Cuba” without “Berlin”.*

*`corpora.subtract.title` · 07-Search-and-Browse.md:1053*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractTitle | lines: 131–131 | key: corpora.subtract.title | shared: iOS+macOS (single edit point) -->

Subtract Which?

<!-- END SOURCE: corpora.subtract.title -->

*`corpora.subtract.message` · 07-Search-and-Browse.md:1059*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractMessage | lines: 136–137 | key: corpora.subtract.message | shared: iOS+macOS (single edit point) -->

The new corpus holds the documents of the first that the second does not hold. Both seeds stay as they are.

<!-- END SOURCE: corpora.subtract.message -->

*`corpora.subtract.choice %@ %@` · 07-Search-and-Browse.md:1065*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractChoice(keeping:removing:) | lines: 147–147 | key: corpora.subtract.choice %@ %@ | shared: iOS+macOS (single edit point) -->

“%1$@” without “%2$@”

<!-- END SOURCE: corpora.subtract.choice %@ %@ -->

##### 7.7a Working corpora combined and divided (L66) › A corpus's screen — a part saved as a new corpus

*On a corpus's own screen *Select* pins the same bar; its Actions save the documents chosen, or the rest. While documents are chosen, each volume's header offers its whole run at once.*

*`corpora.part.saveChosen` · 07-Search-and-Browse.md:1075*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.saveChosen | lines: 153–153 | key: corpora.part.saveChosen | shared: iOS+macOS (single edit point) -->

Save the Chosen as a Corpus…

<!-- END SOURCE: corpora.part.saveChosen -->

*`corpora.part.saveRest` · 07-Search-and-Browse.md:1081*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.saveRest | lines: 158–158 | key: corpora.part.saveRest | shared: iOS+macOS (single edit point) -->

Save the Rest as a Corpus…

<!-- END SOURCE: corpora.part.saveRest -->

*`corpora.part.chooseVolume` · 07-Search-and-Browse.md:1087*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.chooseVolume | lines: 163–163 | key: corpora.part.chooseVolume | shared: iOS+macOS (single edit point) -->

Choose All

<!-- END SOURCE: corpora.part.chooseVolume -->

*`corpora.part.unchooseVolume` · 07-Search-and-Browse.md:1093*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.unchooseVolume | lines: 168–168 | key: corpora.part.unchooseVolume | shared: iOS+macOS (single edit point) -->

Choose None

<!-- END SOURCE: corpora.part.unchooseVolume -->

##### 7.7a Working corpora combined and divided (L66) › The save's question — the name

*The question every save of a corpus asks (*Save as Working Corpus?*, in `05-Analytics.md`), with a field for the name when the corpus is made from others, filled in with the name by rule below. A field left empty saves under that name.*

*`workingCorpus.capture.confirm.name` · 07-Search-and-Browse.md:1103*

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | WorkingCorpusSaveModifier | lines: 297–297 | key: workingCorpus.capture.confirm.name | shared: iOS+macOS (single edit point) -->

Name

<!-- END SOURCE: workingCorpus.capture.confirm.name -->

##### 7.7a Working corpora combined and divided (L66) › The new corpus's name, by rule

*Each name is followed by “ — ” and the save's stamp, as every capture's name is: “Berlin and Cuba, combined — Nov 29, 2026 at 10:15 AM”. Sources are named oldest capture first, so one set of corpora is named alike from either list. Search's filter finds an applied corpus by its name, and names are not unique, so the stamp tells two saves apart.*

*`workingCorpus.derive.combine.name %@` · 07-Search-and-Browse.md:1113*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.combine | lines: 196–197 | key: workingCorpus.derive.combine.name %@ | shared: iOS+macOS (single edit point) -->

*The sources' names joined as a list: “Berlin and Cuba, combined”.*

%@, combined

<!-- END SOURCE: workingCorpus.derive.combine.name %@ -->

*`workingCorpus.derive.inCommon.name %@` · 07-Search-and-Browse.md:1121*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.inCommon | lines: 225–226 | key: workingCorpus.derive.inCommon.name %@ | shared: iOS+macOS (single edit point) -->

*“Berlin and Cuba, in common”.*

%@, in common

<!-- END SOURCE: workingCorpus.derive.inCommon.name %@ -->

*`workingCorpus.derive.subtract.name %@ %@` · 07-Search-and-Browse.md:1129*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.subtract | lines: 251–252 | key: workingCorpus.derive.subtract.name %@ %@ | shared: iOS+macOS (single edit point) -->

*The kept corpus, then the other: “Berlin without Cuba”.*

%1$@ without %2$@

<!-- END SOURCE: workingCorpus.derive.subtract.name %@ %@ -->

*`workingCorpus.derive.part.chosen.name.one %@ %@` · 07-Search-and-Browse.md:1137*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 294–295 | key: workingCorpus.derive.part.chosen.name.one %@ %@ | shared: iOS+macOS (single edit point) -->

*The documents chosen, their count first: “1 document of Berlin”.*

%1$@ document of %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.name.one %@ %@ -->

*`workingCorpus.derive.part.chosen.name.many %@ %@` · 07-Search-and-Browse.md:1145*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 299–300 | key: workingCorpus.derive.part.chosen.name.many %@ %@ | shared: iOS+macOS (single edit point) -->

*“2 documents of Berlin”.*

%1$@ documents of %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.name.many %@ %@ -->

*`workingCorpus.derive.part.rest.name.one %@ %@` · 07-Search-and-Browse.md:1153*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 296–297 | key: workingCorpus.derive.part.rest.name.one %@ %@ | shared: iOS+macOS (single edit point) -->

*The rest of a choice: “Berlin without its 1 chosen document”.*

%2$@ without its %1$@ chosen document

<!-- END SOURCE: workingCorpus.derive.part.rest.name.one %@ %@ -->

*`workingCorpus.derive.part.rest.name.many %@ %@` · 07-Search-and-Browse.md:1161*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 301–302 | key: workingCorpus.derive.part.rest.name.many %@ %@ | shared: iOS+macOS (single edit point) -->

*“Berlin without its 2 chosen documents”.*

%2$@ without its %1$@ chosen documents

<!-- END SOURCE: workingCorpus.derive.part.rest.name.many %@ %@ -->

##### 7.7a Working corpora combined and divided (L66) › The new corpus's description — how it was made

*Recorded with the corpus, and shown wherever a corpus's description is: under its row in both lists and in Search's filter, and in the method appendix. Each source is named by the phrase under **Each source**, below.*

*Samples:*
- *Combine… — Combined from 2 working corpora, each document once: “Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”) and “Cuba” (2 documents, captured Oct 5, 2026; Chronology, Oct 1 – 31, 1962: every document whose dates overlap the range)*
- *Documents in Common… — In common to 2 working corpora, the documents that each of them holds: “Berlin” (…) and “Cuba” (…)*
- *Subtract… — Subtracted: the documents of “Berlin” (…) that “Cuba” (…) does not hold*
- *The chosen part — Chosen by hand from “Berlin” (…): 2 documents (every one it holds in FRUS, 1961–1963, vol. XIV)* (since L94 a volume is named as it is cited, where it was named by its id, frus1961-63v14)
- *The rest — Chosen by hand from “Berlin” (…): all but 1 document*

*`workingCorpus.derive.combine.source %@ %@` · 07-Search-and-Browse.md:1180*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.combine | lines: 446–447 | key: workingCorpus.derive.combine.source %@ %@ | shared: iOS+macOS (single edit point) -->

*Interpolated with how many corpora, grouped, then their phrases joined as a list.*

Combined from %1$@ working corpora, each document once: %2$@

<!-- END SOURCE: workingCorpus.derive.combine.source %@ %@ -->

*`workingCorpus.derive.inCommon.source %@ %@` · 07-Search-and-Browse.md:1188*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.inCommon | lines: 451–452 | key: workingCorpus.derive.inCommon.source %@ %@ | shared: iOS+macOS (single edit point) -->

In common to %1$@ working corpora, the documents that each of them holds: %2$@

<!-- END SOURCE: workingCorpus.derive.inCommon.source %@ %@ -->

*`workingCorpus.derive.subtract.source %@ %@` · 07-Search-and-Browse.md:1194*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.subtract | lines: 456–457 | key: workingCorpus.derive.subtract.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The kept corpus's phrase, then the other's.*

Subtracted: the documents of %1$@ that %2$@ does not hold

<!-- END SOURCE: workingCorpus.derive.subtract.source %@ %@ -->

*`workingCorpus.derive.part.chosen.source %@ %@` · 07-Search-and-Browse.md:1202*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.chosen | lines: 461–462 | key: workingCorpus.derive.part.chosen.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The corpus's phrase, then what was chosen: “2 documents”, with the volumes chosen whole after it (below).*

Chosen by hand from %1$@: %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.source %@ %@ -->

*`workingCorpus.derive.part.rest.source %@ %@` · 07-Search-and-Browse.md:1210*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.rest | lines: 466–467 | key: workingCorpus.derive.part.rest.source %@ %@ | shared: iOS+macOS (single edit point) -->

Chosen by hand from %1$@: all but %2$@

<!-- END SOURCE: workingCorpus.derive.part.rest.source %@ %@ -->

*`workingCorpus.derive.part.volumes %@ %@` · 07-Search-and-Browse.md:1216*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.choicePhrase(chosen:in:volumeNames:locale:) | lines: 505–506 | key: workingCorpus.derive.part.volumes %@ %@ | shared: iOS+macOS (single edit point) -->

*Where the choice took every document the corpus holds in a volume: the count, then the volumes as they are cited (“FRUS, 1961–1963, vol. VI”; by id until L94, “frus1961-63v06”, and still for a volume the catalogue does not hold), joined as a list.*

%1$@ (every one it holds in %2$@)

<!-- END SOURCE: workingCorpus.derive.part.volumes %@ %@ -->

*`workingCorpus.derive.part.volumesAndMore %@ %@ %@` · 07-Search-and-Browse.md:1224*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.choicePhrase(chosen:in:volumeNames:locale:) | lines: 508–509 | key: workingCorpus.derive.part.volumesAndMore %@ %@ %@ | shared: iOS+macOS (single edit point) -->

*The same, with documents chosen besides: “43 documents (every one it holds in FRUS, 1961–1963, vol. XIV, and 3 more)”.*

%1$@ (every one it holds in %2$@, and %3$@ more)

<!-- END SOURCE: workingCorpus.derive.part.volumesAndMore %@ %@ %@ -->

##### 7.7a Working corpora combined and divided (L66) › Each source

*A source as a description names it: its name in quotation marks, then in parentheses its count and its capture's day, its own description, its query and, where it was not whole, what it records of that, the parts after the first separated by semicolons. A Meaning search's closest matches are recorded as cut short, and their own description says what they are, so nothing is added for one.*

*`workingCorpus.derive.source %@ %@` · 07-Search-and-Browse.md:1236*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 352–352 | key: workingCorpus.derive.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The quoted name, then the parts: “Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”).*

%1$@ (%2$@)

<!-- END SOURCE: workingCorpus.derive.source %@ %@ -->

*`workingCorpus.derive.quoted %@` · 07-Search-and-Browse.md:1244*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.quoted(_:) | lines: 536–536 | key: workingCorpus.derive.quoted %@ | shared: iOS+macOS (single edit point) -->

*A corpus's name, quoted, wherever these sentences name one.*

“%@”

<!-- END SOURCE: workingCorpus.derive.quoted %@ -->

*`workingCorpus.derive.source.captured %@ %@` · 07-Search-and-Browse.md:1252*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 326–327 | key: workingCorpus.derive.source.captured %@ %@ | shared: iOS+macOS (single edit point) -->

*The count (“3 documents”), then the capture's day, abbreviated.*

%1$@, captured %2$@

<!-- END SOURCE: workingCorpus.derive.source.captured %@ %@ -->

*`workingCorpus.derive.source.query %@` · 07-Search-and-Browse.md:1260*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 337–338 | key: workingCorpus.derive.source.query %@ | shared: iOS+macOS (single edit point) -->

*The query it was captured from; a query that is one phrase is quoted once, without its own marks.*

from “%@”

<!-- END SOURCE: workingCorpus.derive.source.query %@ -->

*`workingCorpus.derive.source.cutShort` · 07-Search-and-Browse.md:1268*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 344–345 | key: workingCorpus.derive.source.cutShort | shared: iOS+macOS (single edit point) -->

*A source whose capture stopped short of what it matched.*

cut short at its capture

<!-- END SOURCE: workingCorpus.derive.source.cutShort -->

*`workingCorpus.derive.source.unrecorded` · 07-Search-and-Browse.md:1276*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 347–348 | key: workingCorpus.derive.source.unrecorded | shared: iOS+macOS (single edit point) -->

*A source captured before the app recorded it.*

whether its capture was whole is not recorded

<!-- END SOURCE: workingCorpus.derive.source.unrecorded -->

##### 7.7a Working corpora combined and divided (L66) › Said before the save, and why nothing is saved

*The note follows the description and the coverage in the save's question. A refusal is the toast, as Chronology's refusal of a range is.*

*`workingCorpus.derive.note.same %@` · 07-Search-and-Browse.md:1288*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sameDocumentsNote(as:) | lines: 405–406 | key: workingCorpus.derive.note.same %@ | shared: iOS+macOS (single edit point) -->

*When the new corpus holds just one source's documents: a combination with a corpus inside another, or a subtraction that takes nothing away.*

It holds the same documents as %@.

<!-- END SOURCE: workingCorpus.derive.note.same %@ -->

*`workingCorpus.derive.refused.overBudget %@ %@` · 07-Search-and-Browse.md:1296*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 148–149 | key: workingCorpus.derive.refused.overBudget %@ %@ | shared: iOS+macOS (single edit point) -->

*The owner's answer of 2026-11-29: “Refuse, say both numbers”. Interpolated with the count and the record's budget, 7,500, both grouped.*

The new corpus would hold %1$@ documents, more than the %2$@ a working corpus keeps. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.overBudget %@ %@ -->

*`workingCorpus.derive.refused.nothingInCommon %@` · 07-Search-and-Browse.md:1304*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 152–153 | key: workingCorpus.derive.refused.nothingInCommon %@ | shared: iOS+macOS (single edit point) -->

*The corpora's names, quoted, joined as a list.*

%@ have no document in common. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingInCommon %@ -->

*`workingCorpus.derive.refused.nothingLeft %@ %@` · 07-Search-and-Browse.md:1312*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 156–157 | key: workingCorpus.derive.refused.nothingLeft %@ %@ | shared: iOS+macOS (single edit point) -->

Every document of %1$@ is in %2$@, so nothing would be left. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingLeft %@ %@ -->

*`workingCorpus.derive.refused.nothingChosen` · 07-Search-and-Browse.md:1318*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 160–161 | key: workingCorpus.derive.refused.nothingChosen | shared: iOS+macOS (single edit point) -->

No document is chosen. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingChosen -->

*`workingCorpus.derive.refused.allChosen %@` · 07-Search-and-Browse.md:1324*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 163–164 | key: workingCorpus.derive.refused.allChosen %@ | shared: iOS+macOS (single edit point) -->

Every document of %@ is chosen, so nothing would be left. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.allChosen %@ -->

*`workingCorpus.derive.refused.tooFew` · 07-Search-and-Browse.md:1330*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 167–168 | key: workingCorpus.derive.refused.tooFew | shared: iOS+macOS (single edit point) -->

*Not reached from the lists, which dim each action until enough are chosen; a host that calls the rule with too few gets it.*

Choose the working corpora to make the new one from. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.tooFew -->

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.7 Browse — axes, All Volumes, scopes, corpora, clusters and subjects › Corpus row — Made from a capture that stopped short of every match (L94)

*`browser.corpora.derived.truncated` · 07-Search-and-Browse.md:3407*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | lines: 274–275 | key: browser.corpora.derived.truncated -->

Made from a truncated capture of a set of results that was too large to hold

<!-- END SOURCE: browser.corpora.derived.truncated -->

##### 18.7 Browse — axes, All Volumes, scopes, corpora, clusters and subjects › Corpus row — Made from a capture whose completeness is not recorded (L94)

*`browser.corpora.derived.unrecorded` · 07-Search-and-Browse.md:3415*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | lines: 285–286 | key: browser.corpora.derived.unrecorded -->

Made from a capture whose completeness is not recorded

<!-- END SOURCE: browser.corpora.derived.unrecorded -->

#### 19. Browse — a volume page's Editors’ Annotations (the editors' annotations design, 2026-11-06)

##### 19.5 What a folded section's header says it holds (L78)

*A volume's page folds the three sections that describe the volume, Editors’ Annotations, Tags and Top subjects, each under a header that says how much it holds (#2121): on iPhone and iPad all three, after the section's name; in the Mac's Corpus Browser, Top subjects and Editors’ Annotations, after the disclosure's title. The first three blocks are the names (Editors’ Annotations' is §19.1's), the rest the counts. A count's `%@` is the number, written by `CountCopy` (“1 layer”, “13 layers”): keep it.*

*Already in the app at your pass; this file did not carry it then.*

*`browser.volume.tags.header` · 07-Search-and-Browse.md:4021*

<!-- SOURCE: FRUSExplorer/Browser/VolumeView.swift | VolumeView.body | key: browser.volume.tags.header | shared: iOS (the Mac's column has no Tags block) -->

Tags

<!-- END SOURCE: browser.volume.tags.header -->

*Already in the app at your pass; this file did not carry it then.*

*`browser.volume.subjects.header` · 07-Search-and-Browse.md:4027*

<!-- SOURCE: FRUSExplorer/Browser/VolumeView.swift | VolumeView.body | key: browser.volume.subjects.header | shared: iOS (the Mac's is corpus.volume.subjects.header, the next block) -->

Top subjects

<!-- END SOURCE: browser.volume.subjects.header -->

*Already in the app at your pass; this file did not carry it then.*

*`corpus.volume.subjects.header` · 07-Search-and-Browse.md:4033*

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | BoundedSubjectsBlock.body | key: corpus.volume.subjects.header | shared: macOS -->

Top subjects

<!-- END SOURCE: corpus.volume.subjects.header -->

*`browser.volume.fold.layers.one` · 07-Search-and-Browse.md:4039*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.layers | key: browser.volume.fold.layers.one -->

%@ layer

<!-- END SOURCE: browser.volume.fold.layers.one -->

*`browser.volume.fold.layers.many` · 07-Search-and-Browse.md:4045*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.layers | key: browser.volume.fold.layers.many -->

%@ layers

<!-- END SOURCE: browser.volume.fold.layers.many -->

*`browser.volume.fold.tags.one` · 07-Search-and-Browse.md:4051*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.tags | key: browser.volume.fold.tags.one | shared: iOS (the Mac's column has no Tags block) -->

%@ tag

<!-- END SOURCE: browser.volume.fold.tags.one -->

*`browser.volume.fold.tags.many` · 07-Search-and-Browse.md:4057*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.tags | key: browser.volume.fold.tags.many | shared: iOS (the Mac's column has no Tags block) -->

%@ tags

<!-- END SOURCE: browser.volume.fold.tags.many -->

*`browser.volume.fold.subjects.one` · 07-Search-and-Browse.md:4063*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.subjects | key: browser.volume.fold.subjects.one -->

%@ subject

<!-- END SOURCE: browser.volume.fold.subjects.one -->

*`browser.volume.fold.subjects.many` · 07-Search-and-Browse.md:4069*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.subjects | key: browser.volume.fold.subjects.many -->

%@ subjects

<!-- END SOURCE: browser.volume.fold.subjects.many -->

### 08 Reading, Research & Collections — new

#### 6. Settings, Tips & Collections (continued)

##### Collections Export › What the export will print — the export sheet's sentence (L35)

*One of its 25 keys, `collection.export.summary.wordCloud`, was already in the app at your pass; this file did not carry it then.*

*25 keys, `export.sentence.noDocuments` to `export.sentence.headnotes %1$@ %2$@` · 08-Reading-Research-Collections.md:907*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | CollectionExportSentence | lines: 1341–1465 | keys: export.sentence.noDocuments, export.sentence.native.one %@, export.sentence.native.many %@, export.sentence.highlights, collection.export.summary.wordCloud, export.sentence.notes, export.sentence.with %1$@ %2$@, export.sentence.citations.one %@, export.sentence.citations.many %@, export.sentence.passages.one %@, export.sentence.passages.many %@, export.sentence.full.one %@, export.sentence.full.many %@, export.sentence.summaries.one %@, export.sentence.summaries.many %@, export.sentence.mixed.full %@, export.sentence.mixed.passages %@, export.sentence.mixed.summaries.one %@, export.sentence.mixed.summaries.many %@, export.sentence.mixed.citations.one %@, export.sentence.mixed.citations.many %@, export.sentence.mixed %1$@ %2$@, export.sentence.headnote.one, export.sentence.headnote.none, export.sentence.headnotes %1$@ %2$@ | shared: iOS+macOS (single edit point) | same text also in: FRUSExplorer/Models/Collection.swift (collection.export.summary.wordCloud) -->

**No documents:** This collection has no documents.

**A collection file (one document / several):** An editable copy of this collection and its %@ document. / An editable copy of this collection and its %@ documents.

**BibTeX and RIS (one / several):** A citation for %@ document / A citation for each of %@ documents

**Every document in selected passages (one / several; L46):** Passages chosen from %@ document / Passages chosen from each of %@ documents

**Every document in full (one / several):** The full text of %@ document / The full text of %@ documents

**Every document as a summary (one / several):** A summary of %@ document / A summary of each of %@ documents

**Documents printed differently:** %1$@ documents: %2$@

*(Interpolated with the count, then a list of these parts:)* %@ in full / %@ in selected passages / %@ as a summary / %@ as summaries / %@ as a citation / %@ as citations

*(A document at Selected passages with no passage to print is counted with the citations, which it prints as.)*

**What prints with them:** %1$@, with %2$@.

*(Interpolated with the lead above, then a list of these parts:)* headnotes for %1$@ of %2$@ / its headnote / no stored headnote / your notes / your highlights / a word-cloud overview

*(A collection of one document says "its headnote", or "no stored headnote" where its headnote has no summary stored; a larger one counts the documents that print a headnote against all of them, "headnotes for 4 of 6".)*

<!-- END SOURCE: export.sentence -->

##### Collections Export › What this device lacks for an export of summaries (#2018, L35)

*`export.summaries.missing.one %@`, `export.summaries.missing.many %@`, `export.summaries.notEligible` · 08-Reading-Research-Collections.md:937*

<!-- SOURCE: FRUSExplorer/Collections/CollectionContentResolver.swift | CollectionSummaryExportError.errorDescription | lines: 1019–1030 | keys: export.summaries.missing.one %@, export.summaries.missing.many %@, export.summaries.notEligible | shared: iOS+macOS (single edit point) -->

**One document / several:** %@ document has no stored summary. / %@ documents have no stored summary.

**On a device that cannot run Apple Intelligence:** Apple Intelligence, which writes summaries, is not available on this device.

<!-- END SOURCE: export.summaries -->

##### Collections Export › Format — the export sheet's menu at the accessibility text sizes (L35)

*`export.format.menu` · 08-Reading-Research-Collections.md:947*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.formatMenu, ExportSheetView.iOSExportBar | lines: 251–251, 606–606 | key: export.format.menu | shared: iOS only -->

Format

<!-- END SOURCE: export.format.menu -->

##### Collections Export › Paper size — under the PDF and Word cards (L48)

*5 keys, `export.paper.label` to `export.paper.caption.chosen` · 08-Reading-Research-Collections.md:955*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | CollectionPaperSizeMemory | lines: 1553–1575 | keys: export.paper.label, export.paper.notChosen, export.paper.caption.notChosen.word, export.paper.caption.notChosen.pdf, export.paper.caption.chosen | shared: iOS+macOS (single edit point) -->

**The control:** Paper size

**Its first choice, until one is made:** Not chosen

**Under it, with the Word card and no paper chosen:** Until you choose, the Word file names no paper size, so Word or Pages uses its own. Your choice is kept on this device, for every collection.

**With the PDF card and no paper chosen:** Until you choose, the PDF prints on Letter. Your choice is kept on this device, for every collection.

**With a paper chosen:** Kept on this device, for every collection’s PDF and Word file.

<!-- END SOURCE: export.paper -->

##### Collections Export › Paper size — the two sizes (L48)

*4 keys, `export.paper.letter` to `export.paper.a4.dimensions` · 08-Reading-Research-Collections.md:970*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPaperSize.displayName, CollectionPaperSize.dimensions | lines: 910–919 | keys: export.paper.letter, export.paper.a4, export.paper.letter.dimensions, export.paper.a4.dimensions | shared: iOS+macOS (single edit point) -->

**Their names:** Letter / A4

**Under each name in the menu:** 8.5 × 11 in / 210 × 297 mm

<!-- END SOURCE: export.paper.sizes -->

##### Collections Export › The words before the volume's heading under a title of the author's (L34)

*`collection.document.asPublished` · 08-Reading-Research-Collections.md:991*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.asPublishedLabel | lines: 254–254 | key: collection.document.asPublished | shared: iOS+macOS (single edit point) -->

As published:

<!-- END SOURCE: collection.document.asPublished -->

##### Collections Export › The label over a document's headnote in an export

*Already in the app at your pass; this file did not carry it then.*

*`collection.headnote.label` · 08-Reading-Research-Collections.md:998*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.headnoteLabel | lines: 539–539 | key: collection.headnote.label | same text also in: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

Headnote

<!-- END SOURCE: collection.headnote.label -->

##### Collections Export › The label over a summary printed in a document's place

*`collection.summary.label` · 08-Reading-Research-Collections.md:1007*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.summaryLabel | lines: 544–544 | key: collection.summary.label | shared: iOS+macOS (single edit point) -->

Summary

<!-- END SOURCE: collection.summary.label -->

##### Collections Export › The label before a document's source note in an export

*`collection.source.label` · 08-Reading-Research-Collections.md:1015*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.sourceLabel | lines: 549–549 | key: collection.source.label | shared: iOS+macOS (single edit point) -->

Source:

<!-- END SOURCE: collection.source.label -->

##### Collections Export › The label before the documents a document names in the collection

*Already in the app at your pass; this file did not carry it then.*

*`collection.related.label` · 08-Reading-Research-Collections.md:1022*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.seeAlsoLabel | lines: 554–554 | key: collection.related.label | shared: iOS+macOS (single edit point) -->

See also:

<!-- END SOURCE: collection.related.label -->

##### Collections Export › The label over a research note in an export

*`collection.researchNote.label` · 08-Reading-Research-Collections.md:1030*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.researchNoteLabel | lines: 559–559 | key: collection.researchNote.label | shared: iOS+macOS (single edit point) -->

Research Note

<!-- END SOURCE: collection.researchNote.label -->

##### Collections Export › Under a headnote in an export — Apple Intelligence wrote it (L58)

*`export.headnote.by.appleIntelligence` · 08-Reading-Research-Collections.md:1038*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2001–2002 | key: export.headnote.by.appleIntelligence | shared: iOS+macOS (single edit point) -->

\(label) by Apple Intelligence (on-device)

<!-- END SOURCE: export.headnote.by.appleIntelligence -->

##### Collections Export › Under a headnote in an export — a person wrote it, by name (L58)

*`export.headnote.by.person` · 08-Reading-Research-Collections.md:1045*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2004–2005 | key: export.headnote.by.person | shared: iOS+macOS (single edit point) -->

\(label) by \(name)

<!-- END SOURCE: export.headnote.by.person -->

##### Collections Export › Under a headnote in an export — a person edited Apple Intelligence's draft (L58)

*`export.headnote.by.personFromDraft` · 08-Reading-Research-Collections.md:1052*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2009–2010 | key: export.headnote.by.personFromDraft | shared: iOS+macOS (single edit point) -->

\(label) by \(name), from a draft by Apple Intelligence

<!-- END SOURCE: export.headnote.by.personFromDraft -->

##### Collections Export › Under a headnote in an export — an edit of Apple Intelligence's draft that names no one (L58)

*`export.headnote.by.unnamedFromDraft` · 08-Reading-Research-Collections.md:1059*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2012–2013 | key: export.headnote.by.unnamedFromDraft | shared: iOS+macOS (single edit point) -->

\(label) drafted by Apple Intelligence and edited

<!-- END SOURCE: export.headnote.by.unnamedFromDraft -->

##### The headnote card's chip, in a document's settings (L69) › The chip — Apple Intelligence's draft, unedited

*L69 (2026-11-29; decision 297): the chip at the top of a document's headnote card says whose headnote it is, as every export names the writer under the headnote (the four blocks above). VoiceOver reads the export's own line for it, in the collection's word for a headnote, and where an export prints none, the chip's words. Until L69 the chip read the headnote's authorship alone, so a colleague's headnote that came in a collection file read *Yours*, and so did your own. **Three of the six are new, the row's proposal, and the words are yours to choose** (the plan of record's L69): the name alone, *AI · edited by* a name, and *Writer not named*.*

*Already in the app at your pass; this file did not carry it then.*

*`collection.inspector.headnote.chip.ai` · 08-Reading-Research-Collections.md:1071*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2031–2031 | key: collection.inspector.headnote.chip.ai | shared: iOS+macOS (single edit point) -->

AI draft

<!-- END SOURCE: collection.inspector.headnote.chip.ai -->

##### The headnote card's chip, in a document's settings (L69) › The chip — a person's headnote, by name (L69)

*`collection.inspector.headnote.chip.person` · 08-Reading-Research-Collections.md:1079*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2033–2033 | key: collection.inspector.headnote.chip.person | shared: iOS+macOS (single edit point) -->

\(name)

<!-- END SOURCE: collection.inspector.headnote.chip.person -->

##### The headnote card's chip, in a document's settings (L69) › The chip — Apple Intelligence's draft, edited by a person, by name (L69)

*`collection.inspector.headnote.chip.aiEditedBy` · 08-Reading-Research-Collections.md:1087*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2035–2036 | key: collection.inspector.headnote.chip.aiEditedBy | shared: iOS+macOS (single edit point) -->

AI · edited by \(name)

<!-- END SOURCE: collection.inspector.headnote.chip.aiEditedBy -->

##### The headnote card's chip, in a document's settings (L69) › The chip — Apple Intelligence's draft, edited, where no one is named

*Already in the app at your pass; this file did not carry it then.*

*`collection.inspector.headnote.chip.aiEdited` · 08-Reading-Research-Collections.md:1095*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2038–2038 | key: collection.inspector.headnote.chip.aiEdited | shared: iOS+macOS (single edit point) -->

AI · edited

<!-- END SOURCE: collection.inspector.headnote.chip.aiEdited -->

##### The headnote card's chip, in a document's settings (L69) › The chip — your headnote, where it names no one (L69)

*Already in the app at your pass; this file did not carry it then.*

*`collection.inspector.headnote.chip.user` · 08-Reading-Research-Collections.md:1103*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2040–2040 | key: collection.inspector.headnote.chip.user | shared: iOS+macOS (single edit point) -->

Yours

<!-- END SOURCE: collection.inspector.headnote.chip.user -->

##### The headnote card's chip, in a document's settings (L69) › The chip — a headnote whose collection file named no one (L69)

*`collection.inspector.headnote.chip.unnamed` · 08-Reading-Research-Collections.md:1111*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2042–2042 | key: collection.inspector.headnote.chip.unnamed | shared: iOS+macOS (single edit point) -->

Writer not named

<!-- END SOURCE: collection.inspector.headnote.chip.unnamed -->

##### The headnote card's blank start, in a document's settings (L83) › The card's action that opens the editor blank (L83)

*L83 (2026-12-02; #2130): the card opens on a document's stored summary, and **Edit** keeps Apple Intelligence's part in the caption however much of its text you replace. **Write Your Own**, beside Edit wherever the card shows Apple Intelligence's draft or an edit of it, opens the editor blank, and what you save there is captioned as yours alone (*Headnote by* the author line). **Both are new, the row's proposal, and the words are yours to choose** (the plan of record's L83).*

*`collection.inspector.headnote.writeYourOwn` · 08-Reading-Research-Collections.md:1123*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteActions(summary:) | lines: 1316–1316 | key: collection.inspector.headnote.writeYourOwn | shared: iOS+macOS (single edit point) -->

Write Your Own

<!-- END SOURCE: collection.inspector.headnote.writeYourOwn -->

##### The headnote card's blank start, in a document's settings (L83) › Under Edit's editor, over Apple Intelligence's text (L83)

*`collection.inspector.headnote.editsDraft` · 08-Reading-Research-Collections.md:1131*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteCard | lines: 1168–1169 | key: collection.inspector.headnote.editsDraft | shared: iOS+macOS (single edit point) -->

Saved as an edit of Apple Intelligence’s draft. To write your own instead, cancel and choose Write Your Own.

<!-- END SOURCE: collection.inspector.headnote.editsDraft -->

##### The headnote card's blank start, in a document's settings (L83) › Regenerate's question, over a headnote you wrote or edited (L94)

*`collection.inspector.headnote.replace.question` · 08-Reading-Research-Collections.md:1139*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.replaceHeadnoteQuestion | lines: 1218–1219 | key: collection.inspector.headnote.replace.question | shared: iOS+macOS (single edit point) -->

Replace your headnote with a new draft?

<!-- END SOURCE: collection.inspector.headnote.replace.question -->

##### The headnote card's blank start, in a document's settings (L83) › Its button that replaces the headnote (L94)

*`collection.inspector.headnote.replace` · 08-Reading-Research-Collections.md:1147*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteCard | lines: 1207–1207 | key: collection.inspector.headnote.replace | shared: iOS+macOS (single edit point) -->

Replace

<!-- END SOURCE: collection.inspector.headnote.replace -->

##### The Note on the Text (L58) › The Note's row in the outline — the line under its name

*L58 (2026-11-28; the Collections design's §3.6): the Note on the Text, a block of the collection's that says what its documents print beside the volumes' text. Each paragraph prints only where it has something to say, and the Note prints nothing at all where none has. **These are the row's proposal, and the words are yours to choose** (the plan of record's L58): edit any of them here. A document is named by its number in the contents list, `\(Self.documentsPhrase(…))` giving "document 3", "documents 2 and 5" or "documents 1–4 and 7", and a sentence is said for the whole collection where it holds for every document. `_…_` prints in italics.*

*`collection.entry.generated.noteOnTheText.caption` · 08-Reading-Research-Collections.md:1159*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionGeneratedEntryRow.caption | lines: 887–888 | key: collection.entry.generated.noteOnTheText.caption | shared: iOS+macOS (single edit point) -->

Written from your overrides on what the collection’s documents print: your titles, dates and headnotes, and what is left out. Prints nothing where there is nothing to say.

<!-- END SOURCE: collection.entry.generated.noteOnTheText.caption -->

##### The Note on the Text (L58) › Titles — every document titled

*`collection.note.titles.all` · 08-Reading-Research-Collections.md:1166*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2169–2170 | key: collection.note.titles.all | shared: iOS+macOS (single edit point) -->

Every document’s title was set by this collection's author; under each, the words _As published:_ shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.all -->

##### The Note on the Text (L58) › Titles — one document titled

*`collection.note.titles.one` · 08-Reading-Research-Collections.md:1173*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2172–2173 | key: collection.note.titles.one | shared: iOS+macOS (single edit point) -->

The title of \(Self.documentsPhrase(titled)) was set by this collection's author; under that title, the _As published:_ line shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.one -->

##### The Note on the Text (L58) › Titles — some documents titled

*`collection.note.titles.some` · 08-Reading-Research-Collections.md:1180*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2175–2176 | key: collection.note.titles.some | shared: iOS+macOS (single edit point) -->

The titles of \(Self.documentsPhrase(titled)) were set by this collection's author; under each, the _As published:_ line shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.some -->

##### The Note on the Text (L58) › Date lines — the one titled document has one

*`collection.note.dateLines.underIt` · 08-Reading-Research-Collections.md:1187*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2182–2183 | key: collection.note.dateLines.underIt | shared: iOS+macOS (single edit point) -->

So is the date line under it.

<!-- END SOURCE: collection.note.dateLines.underIt -->

##### The Note on the Text (L58) › Date lines — every titled document has one

*`collection.note.dateLines.underEach` · 08-Reading-Research-Collections.md:1194*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2184–2185 | key: collection.note.dateLines.underEach | shared: iOS+macOS (single edit point) -->

So is the date line under each title.

<!-- END SOURCE: collection.note.dateLines.underEach -->

##### The Note on the Text (L58) › Date lines — one of the titled documents has one

*`collection.note.dateLines.one` · 08-Reading-Research-Collections.md:1201*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2187–2188 | key: collection.note.dateLines.one | shared: iOS+macOS (single edit point) -->

So is the date line under the title of \(Self.documentsPhrase(dated)).

<!-- END SOURCE: collection.note.dateLines.one -->

##### The Note on the Text (L58) › Date lines — some of the titled documents have one

*`collection.note.dateLines.some` · 08-Reading-Research-Collections.md:1208*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2190–2191 | key: collection.note.dateLines.some | shared: iOS+macOS (single edit point) -->

So are the date lines under the titles of \(Self.documentsPhrase(dated)).

<!-- END SOURCE: collection.note.dateLines.some -->

##### The Note on the Text (L58) › Left out — every document a summary

*`collection.note.summaries.all` · 08-Reading-Research-Collections.md:1215*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2205–2206 | key: collection.note.summaries.all | shared: iOS+macOS (single edit point) -->

Every document is summarized by Apple Intelligence, in place of its txt.

<!-- END SOURCE: collection.note.summaries.all -->

##### The Note on the Text (L58) › Left out — one document a summary

*`collection.note.summaries.one` · 08-Reading-Research-Collections.md:1222*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2208–2209 | key: collection.note.summaries.one | shared: iOS+macOS (single edit point) -->

\(Self.capitalized(Self.documentsPhrase(summaries))) is summarized by Apple Intelligence, in place of its text.

<!-- END SOURCE: collection.note.summaries.one -->

##### The Note on the Text (L58) › Left out — some documents summaries

*`collection.note.summaries.some` · 08-Reading-Research-Collections.md:1229*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2211–2212 | key: collection.note.summaries.some | shared: iOS+macOS (single edit point) -->

\(Self.capitalized(Self.documentsPhrase(summaries))) are summarized by Apple Intelligence, in place of their text.

<!-- END SOURCE: collection.note.summaries.some -->

##### The Note on the Text (L58) › Left out — every document by its citation

*`collection.note.citations.all` · 08-Reading-Research-Collections.md:1236*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2221–2222 | key: collection.note.citations.all | shared: iOS+macOS (single edit point) -->

Every document is listed by its citation alone.

<!-- END SOURCE: collection.note.citations.all -->

##### The Note on the Text (L58) › Left out — one document by its citation

*`collection.note.citations.one` · 08-Reading-Research-Collections.md:1243*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2224–2225 | key: collection.note.citations.one | shared: iOS+macOS (single edit point) -->

\(Self.capitalized(Self.documentsPhrase(citations))) is listed by its citation alone.

<!-- END SOURCE: collection.note.citations.one -->

##### The Note on the Text (L58) › Left out — some documents by their citations

*`collection.note.citations.some` · 08-Reading-Research-Collections.md:1250*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2227–2228 | key: collection.note.citations.some | shared: iOS+macOS (single edit point) -->

\(Self.capitalized(Self.documentsPhrase(citations))) are listed by their citations alone.

<!-- END SOURCE: collection.note.citations.some -->

##### The Note on the Text (L58) › Left out — every document's footnotes

*`collection.note.footnotes.all` · 08-Reading-Research-Collections.md:1257*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2234–2235 | key: collection.note.footnotes.all | shared: iOS+macOS (single edit point) -->

Footnotes' text are left out; their numbers remain in the text.

<!-- END SOURCE: collection.note.footnotes.all -->

##### The Note on the Text (L58) › Left out — some documents' footnotes

*`collection.note.footnotes.some` · 08-Reading-Research-Collections.md:1264*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2236–2237 | key: collection.note.footnotes.some | shared: iOS+macOS (single edit point) -->

Footnotes' text are left out of \(Self.documentsPhrase(footnotes)); their numbers remain in the text.

<!-- END SOURCE: collection.note.footnotes.some -->

##### The Note on the Text (L58) › Left out — every archival source note

*`collection.note.sourceNotes.all` · 08-Reading-Research-Collections.md:1271*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2242–2243 | key: collection.note.sourceNotes.all | shared: iOS+macOS (single edit point) -->

The archival source notes are left out.

<!-- END SOURCE: collection.note.sourceNotes.all -->

##### The Note on the Text (L58) › Left out — one archival source note

*`collection.note.sourceNotes.one` · 08-Reading-Research-Collections.md:1278*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2245–2246 | key: collection.note.sourceNotes.one | shared: iOS+macOS (single edit point) -->

The archival source note of \(Self.documentsPhrase(sourceNotes)) is left out.

<!-- END SOURCE: collection.note.sourceNotes.one -->

##### The Note on the Text (L58) › Left out — some archival source notes

*`collection.note.sourceNotes.some` · 08-Reading-Research-Collections.md:1285*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2248–2249 | key: collection.note.sourceNotes.some | shared: iOS+macOS (single edit point) -->

The archival source notes of \(Self.documentsPhrase(sourceNotes)) are left out.

<!-- END SOURCE: collection.note.sourceNotes.some -->

##### The Note on the Text (L58) › Headnotes — one writer wrote them all

*`collection.note.headnotes.all` · 08-Reading-Research-Collections.md:1292*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesParagraph | lines: 2314–2315 | key: collection.note.headnotes.all | shared: iOS+macOS (single edit point) -->

The headnotes were \(wrote).

<!-- END SOURCE: collection.note.headnotes.all -->

##### The Note on the Text (L58) › Headnotes — one document's

*`collection.note.headnotes.one` · 08-Reading-Research-Collections.md:1299*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesParagraph | lines: 2318–2319 | key: collection.note.headnotes.one | shared: iOS+macOS (single edit point) -->

The headnote to \(Self.documentsPhrase(group.numbers)) was \(wrote).

<!-- END SOURCE: collection.note.headnotes.one -->

##### The Note on the Text (L58) › Headnotes — some documents'

*`collection.note.headnotes.some` · 08-Reading-Research-Collections.md:1306*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesParagraph | lines: 2320–2321 | key: collection.note.headnotes.some | shared: iOS+macOS (single edit point) -->

The headnotes to \(Self.documentsPhrase(group.numbers)) were \(wrote).

<!-- END SOURCE: collection.note.headnotes.some -->

##### The Note on the Text (L58) › Headnotes — who wrote them: Apple Intelligence

*`collection.note.headnotes.byAppleIntelligence` · 08-Reading-Research-Collections.md:1313*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.wrote(_:) | lines: 2329–2330 | key: collection.note.headnotes.byAppleIntelligence | shared: iOS+macOS (single edit point) -->

written by Apple Intelligence

<!-- END SOURCE: collection.note.headnotes.byAppleIntelligence -->

##### The Note on the Text (L58) › Headnotes — who wrote them: a person, by name

*`collection.note.headnotes.byPerson` · 08-Reading-Research-Collections.md:1320*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.wrote(_:) | lines: 2332–2333 | key: collection.note.headnotes.byPerson | shared: iOS+macOS (single edit point) -->

written by \(name)

<!-- END SOURCE: collection.note.headnotes.byPerson -->

##### The Note on the Text (L58) › Headnotes — who wrote them: a person who names no one

*`collection.note.headnotes.byHand` · 08-Reading-Research-Collections.md:1327*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.wrote(_:) | lines: 2335–2336 | key: collection.note.headnotes.byHand | shared: iOS+macOS (single edit point) -->

written by hand, not by Apple Intelligence

<!-- END SOURCE: collection.note.headnotes.byHand -->

##### The Note on the Text (L58) › Headnotes — who wrote them: a person editing Apple Intelligence's draft

*`collection.note.headnotes.fromDraftByPerson` · 08-Reading-Research-Collections.md:1334*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.wrote(_:) | lines: 2338–2339 | key: collection.note.headnotes.fromDraftByPerson | shared: iOS+macOS (single edit point) -->

drafted by Apple Intelligence and edited by \(name)

<!-- END SOURCE: collection.note.headnotes.fromDraftByPerson -->

##### The Note on the Text (L58) › Headnotes — who wrote them: an edit of Apple Intelligence's draft that names no one

*`collection.note.headnotes.fromDraftByHand` · 08-Reading-Research-Collections.md:1341*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.wrote(_:) | lines: 2341–2342 | key: collection.note.headnotes.fromDraftByHand | shared: iOS+macOS (single edit point) -->

drafted by Apple Intelligence and edited by hand

<!-- END SOURCE: collection.note.headnotes.fromDraftByHand -->

##### The Note on the Text (L58) › Quoted passages — one

*`collection.note.excerpts.one` · 08-Reading-Research-Collections.md:1348*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.quotedPassagesParagraph | lines: 2352–2353 | key: collection.note.excerpts.one | shared: iOS+macOS (single edit point) -->

The passage quoted in this collection is an excerpt from its cited document, with any omission marked. FRUS Explorer looks for it in that document’s text, allowing for differences of spacing, quotation marks, dashes and capitals, and for the omissions marked, but not for any difference of wording.

<!-- END SOURCE: collection.note.excerpts.one -->

##### The Note on the Text (L58) › Quoted passages — more than one

*`collection.note.excerpts.many` · 08-Reading-Research-Collections.md:1355*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.quotedPassagesParagraph | lines: 2354–2355 | key: collection.note.excerpts.many | shared: iOS+macOS (single edit point) -->

The %@ passages quoted in this collection are excerpts from their cited documents, with any omission marked. FRUS Explorer looks for each in its document’s text, allowing for differences of spacing, quotation marks, dashes and capitals, and for the omissions marked, but not for any difference of wording.

<!-- END SOURCE: collection.note.excerpts.many -->

##### The Note on the Text (L58) › Reworded labels — one word and the app's it stands for

*`collection.note.labels.pair` · 08-Reading-Research-Collections.md:1362*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2362–2363 | key: collection.note.labels.pair | shared: iOS+macOS (single edit point) -->

_\(word)_ for \(label.appWord)

<!-- END SOURCE: collection.note.labels.pair -->

##### The Note on the Text (L58) › Reworded labels — one

*`collection.note.labels.one` · 08-Reading-Research-Collections.md:1369*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2368–2369 | key: collection.note.labels.one | shared: iOS+macOS (single edit point) -->

This label uses the collection author's own word in place of the app's default: \(list).

<!-- END SOURCE: collection.note.labels.one -->

##### The Note on the Text (L58) › Reworded labels — more than one

*`collection.note.labels.some` · 08-Reading-Research-Collections.md:1376*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2370–2371 | key: collection.note.labels.some | shared: iOS+macOS (single edit point) -->

These labels use the collection author's own words in place of the app’s defaults: \(list).

<!-- END SOURCE: collection.note.labels.some -->

##### The Note on the Text (L58) › Naming documents — one

*`collection.note.document` · 08-Reading-Research-Collections.md:1383*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.documentsPhrase(_:) | lines: 2394–2394 | key: collection.note.document | shared: iOS+macOS (single edit point) -->

document \(list)

<!-- END SOURCE: collection.note.document -->

##### The Note on the Text (L58) › Naming documents — more than one

*`collection.note.documents` · 08-Reading-Research-Collections.md:1390*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.documentsPhrase(_:) | lines: 2395–2395 | key: collection.note.documents | shared: iOS+macOS (single edit point) -->

documents \(list)

<!-- END SOURCE: collection.note.documents -->

##### The Note on the Text (L58) › Naming documents — the word before the last of a list

*`collection.note.and` · 08-Reading-Research-Collections.md:1397*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.joined(_:) | lines: 2403–2403 | key: collection.note.and | shared: iOS+macOS (single edit point) -->

and

<!-- END SOURCE: collection.note.and -->

##### The line of coverage (L50) › Persons Index — the people the editors tagged: some of the volumes, one of them giving it

*L50 (2026-11-28; the Collections design's §8.2, A1): a line under a block's title, under its tick in step 2 of Collection settings and on its row in the outline, saying what the collection's volumes give the block where some or all of them give it nothing — the Persons Index fills from the people the volumes' editors tagged, and Sources & Archives from the source notes they wrote, and 265 of the 553 volumes tag no one, 53 write no source note. Where no volume gives the block anything, the line takes the place of *Nothing to list*. It is read from the bundled count of each volume's annotations (`volume-annotations-index.json`), so it names volumes and never documents. **Your choice for the two sentences over several volumes** was "The browser's line, adapted" (Wave 6 prep, decision 6), after the People browser's caption, *People are tagged in 288 of 553 volumes, and only those volumes' people appear here.* The one-volume sentence ("in this collection's one volume") and the other three lists' sentences in the same shape are the row's proposal, yours to edit here: Sources & Archives' now, *Documents Cited, Not Included*'s since L51 and *Abbreviations & Terms*' since L52 (the sections below). `%1$@` is how many of the collection's volumes give the block something and `%2$@` how many volumes the collection's documents are from; the first sentence of each set is said when one volume does, the second when several do. The *See also* line has no tick, row or title of its own, so it has no line.*

*`collection.coverage.people.some.one` · 08-Reading-Research-Collections.md:1408*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2543–2544 | key: collection.coverage.people.some.one | shared: iOS+macOS (single edit point) -->

The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only that volume’s people are listed.

<!-- END SOURCE: collection.coverage.people.some.one -->

##### The line of coverage (L50) › Persons Index — the people the editors tagged: some of the volumes, several giving it

*`collection.coverage.people.some.many` · 08-Reading-Research-Collections.md:1415*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2545–2546 | key: collection.coverage.people.some.many | shared: iOS+macOS (single edit point) -->

The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only those volumes’ people are listed.

<!-- END SOURCE: collection.coverage.people.some.many -->

##### The line of coverage (L50) › Persons Index — the people the editors tagged: none of several volumes

*`collection.coverage.people.none` · 08-Reading-Research-Collections.md:1422*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2547–2548 | key: collection.coverage.people.none | shared: iOS+macOS (single edit point) -->

The editors tagged people in none of this collection’s volumes, so no one is listed.

<!-- END SOURCE: collection.coverage.people.none -->

##### The line of coverage (L50) › Persons Index — the people the editors tagged: the collection's one volume gives it nothing

*`collection.coverage.people.none.oneVolume` · 08-Reading-Research-Collections.md:1429*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2549–2550 | key: collection.coverage.people.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not tag people in this collection’s one volume, so no one is listed.

<!-- END SOURCE: collection.coverage.people.none.oneVolume -->

##### The line of coverage (L50) › Sources & Archives — the source notes the editors wrote: some of the volumes, one of them giving it

*`collection.coverage.sourceNotes.some.one` · 08-Reading-Research-Collections.md:1436*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2553–2554 | key: collection.coverage.sourceNotes.some.one | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only that volume’s sources are listed.

<!-- END SOURCE: collection.coverage.sourceNotes.some.one -->

##### The line of coverage (L50) › Sources & Archives — the source notes the editors wrote: some of the volumes, several giving it

*`collection.coverage.sourceNotes.some.many` · 08-Reading-Research-Collections.md:1443*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2555–2556 | key: collection.coverage.sourceNotes.some.many | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only those volumes’ sources are listed.

<!-- END SOURCE: collection.coverage.sourceNotes.some.many -->

##### The line of coverage (L50) › Sources & Archives — the source notes the editors wrote: none of several volumes

*`collection.coverage.sourceNotes.none` · 08-Reading-Research-Collections.md:1450*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2557–2558 | key: collection.coverage.sourceNotes.none | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in none of this collection’s volumes, so no source is listed.

<!-- END SOURCE: collection.coverage.sourceNotes.none -->

##### The line of coverage (L50) › Sources & Archives — the source notes the editors wrote: the collection's one volume gives it nothing

*`collection.coverage.sourceNotes.none.oneVolume` · 08-Reading-Research-Collections.md:1457*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2559–2560 | key: collection.coverage.sourceNotes.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not write source notes in this collection’s one volume, so no source is listed.

<!-- END SOURCE: collection.coverage.sourceNotes.none.oneVolume -->

##### The line of coverage (L50) › Documents Cited, Not Included (L51) — the editors' references to other documents: some of the volumes, one of them giving it

*`collection.coverage.documentReferences.some.one` · 08-Reading-Research-Collections.md:1464*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2563–2564 | key: collection.coverage.documentReferences.some.one | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only that volume’s references are listed.

<!-- END SOURCE: collection.coverage.documentReferences.some.one -->

##### The line of coverage (L50) › Documents Cited, Not Included (L51) — the editors' references to other documents: some of the volumes, several giving it

*`collection.coverage.documentReferences.some.many` · 08-Reading-Research-Collections.md:1471*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2565–2566 | key: collection.coverage.documentReferences.some.many | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only those volumes’ references are listed.

<!-- END SOURCE: collection.coverage.documentReferences.some.many -->

##### The line of coverage (L50) › Documents Cited, Not Included (L51) — the editors' references to other documents: none of several volumes

*`collection.coverage.documentReferences.none` · 08-Reading-Research-Collections.md:1478*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2567–2568 | key: collection.coverage.documentReferences.none | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in none of this collection’s volumes, so no document is listed.

<!-- END SOURCE: collection.coverage.documentReferences.none -->

##### The line of coverage (L50) › Documents Cited, Not Included (L51) — the editors' references to other documents: the collection's one volume gives it nothing

*`collection.coverage.documentReferences.none.oneVolume` · 08-Reading-Research-Collections.md:1485*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2569–2570 | key: collection.coverage.documentReferences.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not refer to other documents in this collection’s one volume, so no document is listed.

<!-- END SOURCE: collection.coverage.documentReferences.none.oneVolume -->

##### The line of coverage (L50) › Abbreviations & Terms (L52) — the abbreviations the editors linked: some of the volumes, one of them giving it

*`collection.coverage.abbreviations.some.one` · 08-Reading-Research-Collections.md:1492*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2573–2574 | key: collection.coverage.abbreviations.some.one | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only that volume’s terms are listed.

<!-- END SOURCE: collection.coverage.abbreviations.some.one -->

##### The line of coverage (L50) › Abbreviations & Terms (L52) — the abbreviations the editors linked: some of the volumes, several giving it

*`collection.coverage.abbreviations.some.many` · 08-Reading-Research-Collections.md:1499*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2575–2576 | key: collection.coverage.abbreviations.some.many | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only those volumes’ terms are listed.

<!-- END SOURCE: collection.coverage.abbreviations.some.many -->

##### The line of coverage (L50) › Abbreviations & Terms (L52) — the abbreviations the editors linked: none of several volumes

*`collection.coverage.abbreviations.none` · 08-Reading-Research-Collections.md:1506*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2577–2578 | key: collection.coverage.abbreviations.none | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in none of this collection’s volumes, so no term is listed.

<!-- END SOURCE: collection.coverage.abbreviations.none -->

##### The line of coverage (L50) › Abbreviations & Terms (L52) — the abbreviations the editors linked: the collection's one volume gives it nothing

*`collection.coverage.abbreviations.none.oneVolume` · 08-Reading-Research-Collections.md:1513*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2579–2580 | key: collection.coverage.abbreviations.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not link abbreviations in this collection’s one volume, so no term is listed.

<!-- END SOURCE: collection.coverage.abbreviations.none.oneVolume -->

##### Documents Cited, Not Included, and See also by page (L51) › Documents Cited, Not Included — the block's title

*L51 (2026-11-28; the Collections design's A4 and candidate 10): a block of the documents the collection's documents cite that the collection does not hold, the most cited first, each with the documents citing it beneath by their short form, and a cited document in full. Where the editors cited a page and the index cannot say which document they meant — several documents begin on it and the note names none of them, or the reference runs on ("ff.") or spans documents — the block names the page as they cited it, never a document chosen for them (decision 190): a volume's pages that the same documents cite are one entry, and a page several documents begin on says which. The *See also* line names each of the collection's documents on such a page, with the page after it. **The block's title is yours** (Wave 6 prep, decision 243: "Documents Cited, Not Included (Recommended)"), and an author can still reword it under Wording. The other strings are the row's proposal, yours to edit here. In the page's two forms the first `%@` is the volume's short form (*FRUS*, 1943, vol. III) and the second the page or pages (531; 531, 532 and 543); in the sentences under a page, `%@` is the documents' numbers in their volume (659 and 660); in the See also form, `%@` is the document's short form without its final period and the second the page. The block's line of coverage is L50's, under the section above (the references to documents).*

*`collection.generated.documentsCited` · 08-Reading-Research-Collections.md:1524*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 115–116 | key: collection.generated.documentsCited | shared: iOS+macOS (single edit point) -->

Documents Cited, Not Included

<!-- END SOURCE: collection.generated.documentsCited -->

##### Documents Cited, Not Included, and See also by page (L51) › A page, as the editors cited it — one page

*`collection.generated.documentsCited.page` · 08-Reading-Research-Collections.md:1531*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageCitation(volume:pages:) | lines: 1476–1477 | key: collection.generated.documentsCited.page | shared: iOS+macOS (single edit point) -->

%@, p. %@.

<!-- END SOURCE: collection.generated.documentsCited.page -->

##### Documents Cited, Not Included, and See also by page (L51) › A page, as the editors cited it — a volume's pages that the same documents cite

*`collection.generated.documentsCited.pages` · 08-Reading-Research-Collections.md:1538*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageCitation(volume:pages:) | lines: 1479–1480 | key: collection.generated.documentsCited.pages | shared: iOS+macOS (single edit point) -->

%@, pp. %@.

<!-- END SOURCE: collection.generated.documentsCited.pages -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page: one document begins on it

*`collection.generated.documentsCited.begins.one` · 08-Reading-Research-Collections.md:1545*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1495–1496 | key: collection.generated.documentsCited.begins.one | shared: iOS+macOS (single edit point) -->

Document %@ begins on this page.

<!-- END SOURCE: collection.generated.documentsCited.begins.one -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page: several documents begin on it, and the note names none of them

*`collection.generated.documentsCited.begins.many` · 08-Reading-Research-Collections.md:1552*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1497–1498 | key: collection.generated.documentsCited.begins.many | shared: iOS+macOS (single edit point) -->

Documents %@ begin on this page; the note does not specify which the FRUS editor meant to reference.

<!-- END SOURCE: collection.generated.documentsCited.begins.many -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page: one document is printed on it, none beginning there

*`collection.generated.documentsCited.printed.one` · 08-Reading-Research-Collections.md:1559*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1501–1502 | key: collection.generated.documentsCited.printed.one | shared: iOS+macOS (single edit point) -->

Document %@ is printed on this page.

<!-- END SOURCE: collection.generated.documentsCited.printed.one -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page: several documents are printed on it, none beginning there

*`collection.generated.documentsCited.printed.many` · 08-Reading-Research-Collections.md:1566*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1503–1504 | key: collection.generated.documentsCited.printed.many | shared: iOS+macOS (single edit point) -->

Documents %@ are printed on this page; the note does not specify which the FRUS editor meant to reference.

<!-- END SOURCE: collection.generated.documentsCited.printed.many -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page of a volume that numbers its pages afresh in each document: one document

*`collection.generated.documentsCited.numbered.one` · 08-Reading-Research-Collections.md:1573*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1507–1508 | key: collection.generated.documentsCited.numbered.one | shared: iOS+macOS (single edit point) -->

Document %@ prints a page of this number.

<!-- END SOURCE: collection.generated.documentsCited.numbered.one -->

##### Documents Cited, Not Included, and See also by page (L51) › Under a page of a volume that numbers its pages afresh in each document: several

*`collection.generated.documentsCited.numbered.many` · 08-Reading-Research-Collections.md:1580*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1509–1510 | key: collection.generated.documentsCited.numbered.many | shared: iOS+macOS (single edit point) -->

Documents %@ each print a page of this number; the note does not specify which the FRUS editor meant to reference.

<!-- END SOURCE: collection.generated.documentsCited.numbered.many -->

##### Documents Cited, Not Included, and See also by page (L51) › The See also line: a document of the collection on a page the note cites

*`collection.seeAlso.byPage` · 08-Reading-Research-Collections.md:1587*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionContentAssembly.citedByPage(_:page:) | lines: 1745–1746 | key: collection.seeAlso.byPage | shared: iOS+macOS (single edit point) -->

%@ (p. %@).

<!-- END SOURCE: collection.seeAlso.byPage -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › Abbreviations & Terms — the block's title

*L52 (2026-11-28; the Collections design's A2): a block of the abbreviations and terms the editors linked to their volume's list in the collection's documents, each as the volume prints it, with the volume's own definition and the documents that use it, read from index version 76's table of each document's linked terms (decision 172). A term is listed for a document only where the collection prints the part of it that links the term (decision 188), and the block's line says how many terms were left out and where; a term the editors name only in the list below a document, as 1981–1988 vol. XVI names them, is left out with a sentence of its own, since no export prints that list (J40). An abbreviation that means two things is an entry for each meaning, and an entry the volume prints with two spellings is an entry for each (decision 189); across volumes each definition names its volume. In the web page a term in a document's text links to its entry where the collection has the block, and a name the editors tagged to the person's entry where it has a Persons Index (decisions 174 and 202); elsewhere each is plain text, as a name the editors did not tag always is. **The block's title is yours** (Wave 6 prep, decision 245: "Abbreviations & Terms (Recommended)"), and an author can still reword it under Wording. The other strings are the row's proposal, yours to edit here. In the two sentences for terms linked where the collection does not print, `%1$@` is how many and `%2$@` the parts, from the four below, joined as the Note joins a list (*the text and the footnotes*); in the two for terms named only in a document's list, `%@` is how many. In the definition's form across volumes, the first `%@` is the volume's definition and the second the volume's short form (*FRUS*, 1946, vol. XI). The block's line of coverage is L50's, under the section above (the abbreviations), and these sentences follow it in one paragraph.*

*`collection.generated.abbreviations` · 08-Reading-Research-Collections.md:1598*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 118–119 | key: collection.generated.abbreviations | shared: iOS+macOS (single edit point) -->

Abbreviations & Terms

<!-- END SOURCE: collection.generated.abbreviations -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › A definition, in a collection that spans volumes: the definition, then its volume

*`collection.generated.abbreviations.inVolume` · 08-Reading-Research-Collections.md:1605*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.abbreviationsRows(documents:numbers:dataSource:) | lines: 1581–1582 | key: collection.generated.abbreviations.inVolume | shared: iOS+macOS (single edit point) -->

%@ (%@)

<!-- END SOURCE: collection.generated.abbreviations.inVolume -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › Left out — one term linked only where the collection does not print

*`collection.generated.abbreviations.leftOut.one` · 08-Reading-Research-Collections.md:1612*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1652–1653 | key: collection.generated.abbreviations.leftOut.one | shared: iOS+macOS (single edit point) -->

%1$@ term is not listed: the documents link it only in %2$@, which this collection does not print.

<!-- END SOURCE: collection.generated.abbreviations.leftOut.one -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › Left out — several terms linked only where the collection does not print

*`collection.generated.abbreviations.leftOut.many` · 08-Reading-Research-Collections.md:1619*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1654–1655 | key: collection.generated.abbreviations.leftOut.many | shared: iOS+macOS (single edit point) -->

%1$@ terms are not listed: the documents link them only in %2$@, which this collection does not print.

<!-- END SOURCE: collection.generated.abbreviations.leftOut.many -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › Left out — one term the editors name only in the list below its document

*`collection.generated.abbreviations.namedOnly.one` · 08-Reading-Research-Collections.md:1626*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1661–1662 | key: collection.generated.abbreviations.namedOnly.one | shared: iOS+macOS (single edit point) -->

%@ term is not listed: the editors name it only in the list below its document, which no export prints.

<!-- END SOURCE: collection.generated.abbreviations.namedOnly.one -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › Left out — several terms the editors name only in the list below each document

*`collection.generated.abbreviations.namedOnly.many` · 08-Reading-Research-Collections.md:1633*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1663–1664 | key: collection.generated.abbreviations.namedOnly.many | shared: iOS+macOS (single edit point) -->

%@ terms are not listed: the editors name them only in the list below each document, which no export prints.

<!-- END SOURCE: collection.generated.abbreviations.namedOnly.many -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › The parts a left-out term is linked in — the headings

*`collection.generated.abbreviations.part.heading` · 08-Reading-Research-Collections.md:1640*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1675–1676 | key: collection.generated.abbreviations.part.heading | shared: iOS+macOS (single edit point) -->

the headings

<!-- END SOURCE: collection.generated.abbreviations.part.heading -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › The parts a left-out term is linked in — the text

*`collection.generated.abbreviations.part.text` · 08-Reading-Research-Collections.md:1647*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1679–1679 | key: collection.generated.abbreviations.part.text | shared: iOS+macOS (single edit point) -->

the text

<!-- END SOURCE: collection.generated.abbreviations.part.text -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › The parts a left-out term is linked in — the footnotes

*`collection.generated.abbreviations.part.footnote` · 08-Reading-Research-Collections.md:1654*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1682–1683 | key: collection.generated.abbreviations.part.footnote | shared: iOS+macOS (single edit point) -->

the footnotes

<!-- END SOURCE: collection.generated.abbreviations.part.footnote -->

##### Abbreviations & Terms, and a term's and a name's links in the web page (L52) › The parts a left-out term is linked in — the source notes

*`collection.generated.abbreviations.part.sourceNote` · 08-Reading-Research-Collections.md:1661*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1686–1687 | key: collection.generated.abbreviations.part.sourceNote | shared: iOS+macOS (single edit point) -->

the source notes

<!-- END SOURCE: collection.generated.abbreviations.part.sourceNote -->

##### Archival Files Cited (L53) › Archival Files Cited — the block's title

*L53 (2026-11-28; the Collections design's A3, *Unprinted material cited*): a block of the archival files the collection's documents' footnotes name, the unprinted material the editors point to, read from the pointers the index stores for each note (`external_citations`), as Source Explorer's *Unprinted Material* shows them for one document. It lists what the footnote grammar reads, which since index version 76 is the post-1963 central files too (decision 191): lot files, presidential library collections, the Department's central files by decimal number and by subject, and the Central Foreign Policy File. Each file is a row, a central file by its class and the Central Foreign Policy File as one file; under it, each note that names it, the document by its short form and the note by the number its volume printed (none where it printed none), then the editors' words, the clause the pointer was read from. It is never part of Sources & Archives, which lists where each document was printed from. **The block's title and the first two sentences of its line are yours** (Wave 6 prep, decision 253: "Archival Files Cited + line (Recommended)", the line as drafted), and an author can still reword the title under Wording. The line's third sentence, after Source Explorer's footer, and the forms of a file's and a note's rows are the row's proposal, yours to edit here. In *Lot %@* the `%@` is the lot's number as the note prints it; in *Central Files, %@* the class (*861.00*, *POL 27 VIET S*); in *%@, note %@.* the first `%@` is the document's short form without its closing period and the second the note's printed number. The block has no line of coverage: the line below is printed under its title on every page that prints the block, with rows or without.*

*`collection.generated.archivalFilesCited` · 08-Reading-Research-Collections.md:1672*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 121–122 | key: collection.generated.archivalFilesCited | shared: iOS+macOS (single edit point) -->

Archival Files Cited

<!-- END SOURCE: collection.generated.archivalFilesCited -->

##### Archival Files Cited (L53) › The line — the kinds of file listed, for which years

*`collection.generated.archivalFilesCited.line.kinds` · 08-Reading-Research-Collections.md:1679*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 1879–1880 | key: collection.generated.archivalFilesCited.line.kinds | shared: iOS+macOS (single edit point) -->

Lists the archival files the documents’ footnotes name: lot files and presidential library collections; the Department’s central files by decimal number (to 1963) and by subject (1963–1973); and the Central Foreign Policy File (from 1973).

<!-- END SOURCE: collection.generated.archivalFilesCited.line.kinds -->

##### Archival Files Cited (L53) › The line — what the grammar does not read

*`collection.generated.archivalFilesCited.line.unread` · 08-Reading-Research-Collections.md:1686*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 1881–1882 | key: collection.generated.archivalFilesCited.line.unread | shared: iOS+macOS (single edit point) -->

A subject file named without a number, such as POL US–USSR, is not listed.

<!-- END SOURCE: collection.generated.archivalFilesCited.line.unread -->

##### Archival Files Cited (L53) › The line — a document's own file

*`collection.generated.archivalFilesCited.line.ownFile` · 08-Reading-Research-Collections.md:1693*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 1883–1884 | key: collection.generated.archivalFilesCited.line.ownFile | shared: iOS+macOS (single edit point) -->

An archival location is listed wherever a note names it, even the file a document was itself printed from.

<!-- END SOURCE: collection.generated.archivalFilesCited.line.ownFile -->

##### Archival Files Cited (L53) › A lot file's row

*`collection.generated.archivalFilesCited.lot` · 08-Reading-Research-Collections.md:1700*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CitedFile.init(_:) | lines: 1807–1807 | key: collection.generated.archivalFilesCited.lot | shared: iOS+macOS (single edit point) -->

Lot %@

<!-- END SOURCE: collection.generated.archivalFilesCited.lot -->

##### Archival Files Cited (L53) › A central file's row, by its class

*`collection.generated.archivalFilesCited.centralFiles` · 08-Reading-Research-Collections.md:1707*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CitedFile.init(_:) | lines: 1816–1817 | key: collection.generated.archivalFilesCited.centralFiles | shared: iOS+macOS (single edit point) -->

Central Files, %@

<!-- END SOURCE: collection.generated.archivalFilesCited.centralFiles -->

##### Archival Files Cited (L53) › A note under its file: the document and the note's printed number

*`collection.generated.archivalFilesCited.note` · 08-Reading-Research-Collections.md:1714*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.noteCitation(_:label:) | lines: 1858–1859 | key: collection.generated.archivalFilesCited.note | shared: iOS+macOS (single edit point) -->

%@, note %@.

<!-- END SOURCE: collection.generated.archivalFilesCited.note -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — a central file's entry

*L54 (2026-11-28; the Collections design's A8, A10 and A11, which decision 171 took with no switch): three of 1.0's blocks print differently, for every collection that has them. **Sources & Archives** groups the Department's central files by class, each document's row naming its own file number, the class in words where the filing manuals let the app say it and, for a decimal class, the classification it was filed under, since the Department renumbered its classes on 1 January 1950; the Central Foreign Policy File is one entry; a central file whose class the index did not read stands by its number; and where NARA scanned what a document was printed from, its row links to the scan with the caveat of its route, the range's in Source Explorer's own words (`source.explorer.scans.caveat`, under Archives) and the roll's below. **The Bibliography** cites each volume once, in the collection's style, and its documents under it by number and the pages each is printed on. **The Chronology** heads each president's documents where they fall under more than one, with a heading of its own for a day the presidency changed, and a line saying how they fall. None of these strings is the owner's yet (Wave 6 prep named no decision for L54): all are the row's proposal, yours to edit here. In *Central Files, %@* the `%@` is the class (*861.00*, *POL 27 VIET S*) or the number of a file whose class was not read; in *%@ (%@)* the class in words and then the classification; in the Bibliography's forms the document's number, then a page or two; in the Chronology's, a president and the term's years (*Harry S. Truman*, *1945–1953*), and for a day of change the day and the two presidents.*

*`collection.generated.sources.centralFiles` · 08-Reading-Research-Collections.md:1725*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1095–1096 | key: collection.generated.sources.centralFiles | shared: iOS+macOS (single edit point) -->

*Before the record group: "Central Files, 861.00, RG 59".*

Central Files, %@

<!-- END SOURCE: collection.generated.sources.centralFiles -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — an entry of the Paris Peace Conference's own file (L72)

*`collection.generated.sources.parisPeaceConference` · 08-Reading-Research-Collections.md:1734*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1100–1101 | key: collection.generated.sources.parisPeaceConference | shared: iOS+macOS (single edit point) -->

*L72 (2026-11-29; the owner's answer "By class"): the American Commission to Negotiate Peace kept a decimal file of its own, Record Group 256, and its documents are grouped by the class of the Commission's scheme, keyed with the record group, since many of its numbers are the Department's too. The `%@` is the class (*184.01102*); the record group follows: "Paris Peace Conference Records, 184.01102, RG 256". The row's proposal, not yet the owner's wording.*

Paris Peace Conference Records, %@

<!-- END SOURCE: collection.generated.sources.parisPeaceConference -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — a case of the Numerical File (L72)

*`collection.generated.sources.numericalFileCase` · 08-Reading-Research-Collections.md:1743*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1103–1104 | key: collection.generated.sources.numericalFileCase | shared: iOS+macOS (single edit point) -->

*L72 (2026-11-29; the owner's answer "Take L72's picks"): from 1906 to 1910 the Department filed by case, and the volumes of 1907 to 1911 cite a document by its case and item (`File No. 4478/1.`). Its documents are grouped by case. The `%@` is the case (*4478*); the record group follows: "Numerical File, case 4478, RG 59". The row's proposal, not yet the owner's wording.*

Numerical File, case %@

<!-- END SOURCE: collection.generated.sources.numericalFileCase -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — the class in words, with its classification

*`collection.generated.sources.classReading` · 08-Reading-Research-Collections.md:1752*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.description(coveringYears:indexes:) | lines: 1116–1117 | key: collection.generated.sources.classReading | shared: iOS+macOS (single edit point) -->

%@ (%@)

<!-- END SOURCE: collection.generated.sources.classReading -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — the decimal classification before 1950

*`collection.generated.sources.classification1910` · 08-Reading-Research-Collections.md:1759*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.Classification.phrase | lines: 1013–1014 | key: collection.generated.sources.classification1910 | shared: iOS+macOS (single edit point) -->

*Capitalized where it stands alone, with no class in words.*

classification of 1910–1949

<!-- END SOURCE: collection.generated.sources.classification1910 -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — the decimal classification from 1950

*`collection.generated.sources.classification1950` · 08-Reading-Research-Collections.md:1768*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.Classification.phrase | lines: 1016–1017 | key: collection.generated.sources.classification1950 | shared: iOS+macOS (single edit point) -->

classification of 1950–1963

<!-- END SOURCE: collection.generated.sources.classification1950 -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — a scanned range that is one of several

*`collection.generated.sources.scan.narrowest` · 08-Reading-Research-Collections.md:1775*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1174–1175 | key: collection.generated.sources.scan.narrowest | shared: iOS+macOS (single edit point) -->

*After Source Explorer's sentence for a range.*

The link is the narrowest of the %lld scanned ranges that contain it.

<!-- END SOURCE: collection.generated.sources.scan.narrowest -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — a roll of the Numerical File

*`collection.generated.sources.scan.roll` · 08-Reading-Research-Collections.md:1784*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1177–1178 | key: collection.generated.sources.scan.roll | shared: iOS+macOS (single edit point) -->

This is the scan of the entire microfilm roll that holds the case, not a link to this specific document. The roll's documents are filed in numeric order by case.

<!-- END SOURCE: collection.generated.sources.scan.roll -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Sources & Archives — a roll that is one of several

*`collection.generated.sources.scan.firstRoll` · 08-Reading-Research-Collections.md:1791*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1180–1181 | key: collection.generated.sources.scan.firstRoll | shared: iOS+macOS (single edit point) -->

The link is the first of the %lld rolls that hold it.

<!-- END SOURCE: collection.generated.sources.scan.firstRoll -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Bibliography — a document under its volume, in Chicago and Turabian

*`collection.generated.bibliography.doc` · 08-Reading-Research-Collections.md:1798*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 665–665 | key: collection.generated.bibliography.doc | shared: iOS+macOS (single edit point) -->

*History at State reads "Document %@", the blocks' own form.*

doc. %@

<!-- END SOURCE: collection.generated.bibliography.doc -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Bibliography — the page a document is printed on

*`collection.generated.bibliography.page` · 08-Reading-Research-Collections.md:1807*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 670–670 | key: collection.generated.bibliography.page | shared: iOS+macOS (single edit point) -->

p. %@

<!-- END SOURCE: collection.generated.bibliography.page -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Bibliography — the pages a document is printed on

*`collection.generated.bibliography.pages` · 08-Reading-Research-Collections.md:1814*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 671–672 | key: collection.generated.bibliography.pages | shared: iOS+macOS (single edit point) -->

pp. %@–%@

<!-- END SOURCE: collection.generated.bibliography.pages -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Chronology — a president's heading

*`collection.generated.chronology.administration` · 08-Reading-Research-Collections.md:1821*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.AdministrationHeading.text(terms:locale:) | lines: 801–802 | key: collection.generated.chronology.administration | shared: iOS+macOS (single edit point) -->

%@, %@

<!-- END SOURCE: collection.generated.chronology.administration -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Chronology — the heading of a day the presidency changed

*`collection.generated.chronology.change` · 08-Reading-Research-Collections.md:1828*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.AdministrationHeading.text(terms:locale:) | lines: 805–806 | key: collection.generated.chronology.change | shared: iOS+macOS (single edit point) -->

*"April 12, 1945: from Franklin D. Roosevelt to Harry S. Truman".*

%@: from %@ to %@

<!-- END SOURCE: collection.generated.chronology.change -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Chronology — the heading of the days before the first president the app holds

*`collection.generated.chronology.before` · 08-Reading-Research-Collections.md:1837*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.AdministrationHeading.text(terms:locale:) | lines: 793–794 | key: collection.generated.chronology.before | shared: iOS+macOS (single edit point) -->

*"Before March 4, 1861", Lincoln's inauguration.*

Before %@

<!-- END SOURCE: collection.generated.chronology.before -->

##### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54) › Chronology — the line, where it heads its documents

*`collection.generated.chronology.line` · 08-Reading-Research-Collections.md:1846*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.chronologyByAdministrationLine | lines: 814–815 | key: collection.generated.chronology.line | shared: iOS+macOS (single edit point) -->

A heading opens each presidential administration's documents. A document is listed by the first day of its date: under the president in office that day, or, where the presidency changed that day, under a heading of the day between the two.

<!-- END SOURCE: collection.generated.chronology.line -->

##### The word cloud's terms as tables (L55) › The image — its description, the web page's and Word's alternative text

*L55 (2026-11-28; the Collections design's A12, the third review's J22): the word cloud a PDF, web page or Word export prepends prints its terms under the image, as two tables: the terms the image places, at most 140, with how often each occurs; and the same count's distinctive terms, ranked by the keyness the Word Cloud's *Distinctive* uses, with the caveats it carries on screen. The web page and Word print them as tables with a header for each column, numbers to the right; a PDF prints the same rows as lines, a row's cells between bars, as it prints a volume's tables. Lines under each table say what was counted (every document's full text with its notes, whatever the export prints, under the Word Cloud settings of the device that made it) and what the ranking could see; where there is no ranking, the distinctive table is its caption and one sentence that says why. The image's description in the web page and Word, which was one sentence for every collection, names the terms it is led by. No switch (decision 171): every collection whose word cloud is on prints the tables. The wording is the row's proposal, yours to edit here. All the strings are in FRUSCoreKit, one edit point for iOS, macOS and FRUS Explorer Light. A `%@` is a number written for the export's locale unless its note says otherwise; keep each `%@`, `%1$@` and `%2$@`.*

*`collection.wordCloud.image.description %@` · 08-Reading-Research-Collections.md:1857*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.imageDescription(locale:) | lines: 2964–2965 | key: collection.wordCloud.image.description %@ | shared: iOS+macOS (single edit point) -->

*`%@` is the cloud's first three terms, the largest, listed as the export's locale lists them: "quarantine, blockade, and missile" in American English. A cloud with no terms, which a host that passes none hands the export, keeps the sentence every collection had: "Word cloud of the most frequent terms in this collection".*

Word cloud of this collection’s most frequent terms, led by %@. The table after it lists every term it shows, with its count.

<!-- END SOURCE: collection.wordCloud.image.description %@ -->

##### The word cloud's terms as tables (L55) › The terms — the table's caption

*`collection.wordCloud.table.caption` · 08-Reading-Research-Collections.md:1866*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3010–3010 | key: collection.wordCloud.table.caption | shared: iOS+macOS (single edit point) -->

Terms in the word cloud

<!-- END SOURCE: collection.wordCloud.table.caption -->

##### The word cloud's terms as tables (L55) › The terms — the first column's header (both tables)

*`collection.wordCloud.table.term` · 08-Reading-Research-Collections.md:1873*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termColumn | lines: 3020–3020 | key: collection.wordCloud.table.term | shared: iOS+macOS (single edit point) -->

Term

<!-- END SOURCE: collection.wordCloud.table.term -->

##### The word cloud's terms as tables (L55) › The terms — the second column's header

*`collection.wordCloud.table.occurrences` · 08-Reading-Research-Collections.md:1880*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3012–3012 | key: collection.wordCloud.table.occurrences | shared: iOS+macOS (single edit point) -->

Occurrences

<!-- END SOURCE: collection.wordCloud.table.occurrences -->

##### The word cloud's terms as tables (L55) › What was counted — in dictionary forms

*`collection.wordCloud.table.counted %@` · 08-Reading-Research-Collections.md:1887*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 2997–2998 | key: collection.wordCloud.table.counted %@ | shared: iOS+macOS (single edit point) -->

*Under the table. `%@` is one of the two forms below.*

Counted in the full text of %@, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the device that made the export.

<!-- END SOURCE: collection.wordCloud.table.counted %@ -->

##### The word cloud's terms as tables (L55) › What was counted — as printed

*`collection.wordCloud.table.countedAsPrinted %@` · 08-Reading-Research-Collections.md:1896*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 2999–3000 | key: collection.wordCloud.table.countedAsPrinted %@ | shared: iOS+macOS (single edit point) -->

*In its place, where the device that made the export was not reducing words to their dictionary forms (#1608).*

Counted in the full text of %@, notes included, whatever this export prints: each word as printed, which another device may count differently, leaving out common words and those hidden by the user on the device that made the export.

<!-- END SOURCE: collection.wordCloud.table.countedAsPrinted %@ -->

##### The word cloud's terms as tables (L55) › What was counted — one document

*`collection.wordCloud.table.documents.one` · 08-Reading-Research-Collections.md:1905*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 2991–2992 | key: collection.wordCloud.table.documents.one | shared: iOS+macOS (single edit point) -->

this collection’s one document

<!-- END SOURCE: collection.wordCloud.table.documents.one -->

##### The word cloud's terms as tables (L55) › What was counted — several documents

*`collection.wordCloud.table.documents.many %@` · 08-Reading-Research-Collections.md:1912*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 2993–2994 | key: collection.wordCloud.table.documents.many %@ | shared: iOS+macOS (single edit point) -->

this collection’s %@ documents

<!-- END SOURCE: collection.wordCloud.table.documents.many %@ -->

##### The word cloud's terms as tables (L55) › What the cloud shows — of more terms

*`collection.wordCloud.table.shown %@ %@` · 08-Reading-Research-Collections.md:1919*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3005–3006 | key: collection.wordCloud.table.shown %@ %@ | shared: iOS+macOS (single edit point) -->

*`%1$@` is how many terms the image places: of the 140 most frequent, those that fit it, so a term can be left out where a rarer one after it fits (86 for the eight telegrams of Wave 6 prep); `%2$@` how many the count kept.*

The cloud shows %1$@ of the %2$@ terms counted, the most frequent that fit it.

<!-- END SOURCE: collection.wordCloud.table.shown %@ %@ -->

##### The word cloud's terms as tables (L55) › What the cloud shows — every term

*`collection.wordCloud.table.shownAll` · 08-Reading-Research-Collections.md:1928*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3003–3004 | key: collection.wordCloud.table.shownAll | shared: iOS+macOS (single edit point) -->

The cloud shows every term counted.

<!-- END SOURCE: collection.wordCloud.table.shownAll -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the table's caption

*`collection.wordCloud.distinctive.caption` · 08-Reading-Research-Collections.md:1935*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3027–3027 | key: collection.wordCloud.distinctive.caption | shared: iOS+macOS (single edit point) -->

Distinctive terms

<!-- END SOURCE: collection.wordCloud.distinctive.caption -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the keyness column's header

*`collection.wordCloud.distinctive.keyness` · 08-Reading-Research-Collections.md:1942*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3049–3049 | key: collection.wordCloud.distinctive.keyness | shared: iOS+macOS (single edit point) -->

Keyness (G²)

<!-- END SOURCE: collection.wordCloud.distinctive.keyness -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the fold difference's header

*`collection.wordCloud.distinctive.moreOften` · 08-Reading-Research-Collections.md:1949*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3050–3050 | key: collection.wordCloud.distinctive.moreOften | shared: iOS+macOS (single edit point) -->

*Over cells such as "38×", as the Word Cloud's list reads "38× more often here".*

More often here

<!-- END SOURCE: collection.wordCloud.distinctive.moreOften -->

##### The word cloud's terms as tables (L55) › Distinctive terms — a fold difference

*`collection.wordCloud.distinctive.fold %@` · 08-Reading-Research-Collections.md:1958*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.fold(_:locale:) | lines: 3142–3142 | key: collection.wordCloud.distinctive.fold %@ | shared: iOS+macOS (single edit point) -->

%@×

<!-- END SOURCE: collection.wordCloud.distinctive.fold %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the collection's count's header

*`collection.wordCloud.distinctive.here` · 08-Reading-Research-Collections.md:1965*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3051–3051 | key: collection.wordCloud.distinctive.here | shared: iOS+macOS (single edit point) -->

In this collection

<!-- END SOURCE: collection.wordCloud.distinctive.here -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the corpus's count's header

*`collection.wordCloud.distinctive.corpus` · 08-Reading-Research-Collections.md:1972*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3052–3052 | key: collection.wordCloud.distinctive.corpus | shared: iOS+macOS (single edit point) -->

In the corpus

<!-- END SOURCE: collection.wordCloud.distinctive.corpus -->

##### The word cloud's terms as tables (L55) › Distinctive terms — a word the reference does not price

*`collection.wordCloud.distinctive.unpriced %@` · 08-Reading-Research-Collections.md:1979*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:locale:) | lines: 3042–3043 | key: collection.wordCloud.distinctive.unpriced %@ | shared: iOS+macOS (single edit point) -->

*In the corpus column, in place of a count. `%@` is the reference's cutoff.*

fewer than %@ (unpriced)

<!-- END SOURCE: collection.wordCloud.distinctive.unpriced %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — what was ranked

*`collection.wordCloud.distinctive.ranked %@` · 08-Reading-Research-Collections.md:1988*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3077–3078 | key: collection.wordCloud.distinctive.ranked %@ | shared: iOS+macOS (single edit point) -->

*Under the table. `%@` is "once" or "3 times", the two forms below: the fewest times a word had to occur, 3, or the reader's minimum count in the Word Cloud's settings where that is higher.*

Ranked by keyness (log-likelihood) against corpus reference data bundled with FRUS Explorer, over every word that occurs at least %@ in this collection; a word is listed only where this collection uses it more often than the corpus does.

<!-- END SOURCE: collection.wordCloud.distinctive.ranked %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — what was ranked, among the most frequent words alone

*`collection.wordCloud.distinctive.rankedAmongFrequent %@` · 08-Reading-Research-Collections.md:1997*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3072–3073 | key: collection.wordCloud.distinctive.rankedAmongFrequent %@ | shared: iOS+macOS (single edit point) -->

*In its place, for a host that ranked only its count's most frequent words, as the Word Cloud on screen can; the app's export ranks every word it kept. `%@` is one of the two forms below.*

Ranked by keyness (log-likelihood) against corpus reference data bundled with FRUS Explorer, over this collection’s %@; a word is listed only where this collection uses it more often than the corpus does.

<!-- END SOURCE: collection.wordCloud.distinctive.rankedAmongFrequent %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the most frequent word

*`collection.wordCloud.distinctive.frequentWords.one` · 08-Reading-Research-Collections.md:2006*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3066–3067 | key: collection.wordCloud.distinctive.frequentWords.one | shared: iOS+macOS (single edit point) -->

most frequent word

<!-- END SOURCE: collection.wordCloud.distinctive.frequentWords.one -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the most frequent words

*`collection.wordCloud.distinctive.frequentWords.many %@` · 08-Reading-Research-Collections.md:2013*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3068–3069 | key: collection.wordCloud.distinctive.frequentWords.many %@ | shared: iOS+macOS (single edit point) -->

%@ most frequent words

<!-- END SOURCE: collection.wordCloud.distinctive.frequentWords.many %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — once

*`collection.wordCloud.distinctive.times.one` · 08-Reading-Research-Collections.md:2020*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.times(_:locale:) | lines: 3130–3130 | key: collection.wordCloud.distinctive.times.one | shared: iOS+macOS (single edit point) -->

once

<!-- END SOURCE: collection.wordCloud.distinctive.times.one -->

##### The word cloud's terms as tables (L55) › Distinctive terms — times

*`collection.wordCloud.distinctive.times.many %@` · 08-Reading-Research-Collections.md:2027*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.times(_:locale:) | lines: 3131–3131 | key: collection.wordCloud.distinctive.times.many %@ | shared: iOS+macOS (single edit point) -->

%@ times

<!-- END SOURCE: collection.wordCloud.distinctive.times.many %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the unpriced words

*`collection.wordCloud.distinctive.unpricedNote %@` · 08-Reading-Research-Collections.md:2034*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3083–3084 | key: collection.wordCloud.distinctive.unpricedNote %@ | shared: iOS+macOS (single edit point) -->

*Where the reference prices only words occurring at least `%@` times across the corpus, as the bundled one does.*

A word that occurs fewer than %@ times across the corpus is unpriced: the reference does not count it, so it scores as if it were new.

<!-- END SOURCE: collection.wordCloud.distinctive.unpricedNote %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — compared as printed

*`collection.wordCloud.distinctive.comparedAsPrinted` · 08-Reading-Research-Collections.md:2043*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3088–3089 | key: collection.wordCloud.distinctive.comparedAsPrinted | shared: iOS+macOS (single edit point) -->

*Where the count and the reference were both counted as printed (#1608), in the words of the device caveat you chose for an exported cloud (decision 38 of the plan of 2026-10-14).*

Counted and compared as printed on this device; another device may count and compare differently.

<!-- END SOURCE: collection.wordCloud.distinctive.comparedAsPrinted -->

##### The word cloud's terms as tables (L55) › Distinctive terms — the rows left out

*`collection.wordCloud.distinctive.listed %@ %@` · 08-Reading-Research-Collections.md:2052*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3093–3094 | key: collection.wordCloud.distinctive.listed %@ %@ | shared: iOS+macOS (single edit point) -->

*Where more words are distinctive than the table's 140 rows: `%1$@` is the rows, `%2$@` all of them.*

The table lists the %1$@ most distinctive of the %2$@ words this collection uses more often than the corpus does.

<!-- END SOURCE: collection.wordCloud.distinctive.listed %@ %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — none: too few occurrences

*`collection.wordCloud.distinctive.unavailable.floor %@` · 08-Reading-Research-Collections.md:2061*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:locale:) | lines: 3105–3106 | key: collection.wordCloud.distinctive.unavailable.floor %@ | shared: iOS+macOS (single edit point) -->

*In place of the table, under its caption. `%@` is "once" or "3 times".*

None is listed: no word occurs at least %@ in this collection, too few to rank.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.floor %@ -->

##### The word cloud's terms as tables (L55) › Distinctive terms — none: nothing used more often

*`collection.wordCloud.distinctive.unavailable.nothing` · 08-Reading-Research-Collections.md:2070*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:locale:) | lines: 3109–3110 | key: collection.wordCloud.distinctive.unavailable.nothing | shared: iOS+macOS (single edit point) -->

None is listed: this collection uses no word more often than the FRUS corpus does.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.nothing -->

##### The word cloud's terms as tables (L55) › Distinctive terms — none: the settings differ

*`collection.wordCloud.distinctive.unavailable.settings` · 08-Reading-Research-Collections.md:2077*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:locale:) | lines: 3112–3113 | key: collection.wordCloud.distinctive.unavailable.settings | shared: iOS+macOS (single edit point) -->

None is listed: the Word Cloud’s settings on the device that made this export count words differently from the FRUS corpus reference, so the two cannot be compared.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.settings -->

##### The word cloud's terms as tables (L55) › Distinctive terms — none: no reference

*`collection.wordCloud.distinctive.unavailable.reference` · 08-Reading-Research-Collections.md:2084*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:locale:) | lines: 3115–3116 | key: collection.wordCloud.distinctive.unavailable.reference | shared: iOS+macOS (single edit point) -->

*Where the bundled reference could not be read, or does not count these words.*

None is listed: the device that made this export could not compare its count with the FRUS corpus reference.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.reference -->

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › A headnote prints only where the document has one.

*Step 1, **Documents**, of Collection settings (12.7 of the iOS manual, 12.6 of the Mac's). On iPad and the Mac each template is a card in a grid of two, which goes to one column at the accessibility text sizes; on iPhone it is a row. A card's name is over a line saying what each document prints, and two lines say what a template needs. A template's name is also what VoiceOver says for its card, and the Documents row's words while it is in force. Since L44 a template sets step 1's seven settings and nothing else, and the apparatus decision 139's templates added is only suggested for each, in step 2. Decision 167 renamed three of the six, for what step 1 now does. All these strings are in FRUSCoreKit, one edit point for iOS, macOS and FRUS Explorer Light, which compiles the kit too.*

*`collection.preset.headnotes.needs` · 08-Reading-Research-Collections.md:2133*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.needs | lines: 152–153 | key: collection.preset.headnotes.needs | shared: iOS+macOS (single edit point) -->

*A third line on the cards of templates 2 and 6, which turn headnotes on.*

A headnote prints only where the document has one.

<!-- END SOURCE: collection.preset.headnotes.needs -->

##### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167) › Needs a summary prompt, and Apple Intelligence for…

*`collection.preset.summaries.needs` · 08-Reading-Research-Collections.md:2160*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.needs | lines: 149–150 | key: collection.preset.summaries.needs | shared: iOS+macOS (single edit point) -->

*A third line on the card of template 3, what it needs (decision 192: the cards may say a template's needs).*

Needs a summary prompt, and Apple Intelligence for a document with no summary yet.

<!-- END SOURCE: collection.preset.summaries.needs -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Choose how each document is presented, then what is added…

*Collection settings open on ten controls: the name, a row for each step, the note and the title page, *Citation style*, *Wording* and the linked saved search. *1 · Documents* opens the six templates and the seven settings a template sets; *2 · Apparatus* the three shortcuts, the contents list and the word cloud, a tick for each block, and the colophon, the project stamp and the query log. On iPhone and iPad each step is a screen of its own; on the Mac it opens in place under its row. A choice writes a line where it was made, what changed, with **Undo** beside it. The lines are built from the forms below, each part a block of its own: a name is a setting's or a block's, a value *On*, *Off* or a body depth's.*

*`collection.settings.steps.footer` · 08-Reading-Research-Collections.md:2227*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionSettingsSteps.body | lines: 312–313 | key: collection.settings.steps.footer -->

*Under the two step rows, *1 · Documents* and *2 · Apparatus*.*

Choose how each document is presented, then what is added around the documents. Each step can be opened by itself.

<!-- END SOURCE: collection.settings.steps.footer -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Like %2$@ · %1$@ differs

*`collection.documents.like.one` · 08-Reading-Research-Collections.md:2236*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.summary | lines: 479–479 | key: collection.documents.like.one | shared: iOS+macOS (single edit point) -->

*The Documents row's words for a collection whose seven settings are no template's, where one setting differs from the nearest: *Like Full text as printed · 1 differs*. A collection made before 1.1 that equals a template but for its opening reads so (decision 158).*

Like %2$@ · %1$@ differs

<!-- END SOURCE: collection.documents.like.one -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Like %2$@ · %1$@ differ

*`collection.documents.like.many` · 08-Reading-Research-Collections.md:2245*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.summary | lines: 480–480 | key: collection.documents.like.many | shared: iOS+macOS (single edit point) -->

*The same, where more than one differs: a new collection reads *Like Full text as printed · 2 differ* (decision 159; the third review's J26).*

Like %2$@ · %1$@ differ

<!-- END SOURCE: collection.documents.like.many -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Like \(template), except \(list).

*`collection.documents.differences` · 08-Reading-Research-Collections.md:2254*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.differencesSentence(_:) | lines: 498–499 | key: collection.documents.differences | shared: iOS+macOS (single edit point) -->

*Under step 1's templates for such a collection: *Like Full text as printed, except Archival source note, Off and Research notes, On.* Each item is the next block.*

Like \(template), except \(list).

<!-- END SOURCE: collection.documents.differences -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › \(name), \(value)

*`collection.documents.difference.item` · 08-Reading-Research-Collections.md:2263*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.differencesSentence(_:) | lines: 494–494 | key: collection.documents.difference.item | shared: iOS+macOS (single edit point) -->

*One setting that differs, and its value in this collection.*

\(name), \(value)

<!-- END SOURCE: collection.documents.difference.item -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › A template sets the seven settings below and nothing else…

*`collection.documents.templates.footer` · 08-Reading-Research-Collections.md:2272*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.body | lines: 588–589 | key: collection.documents.templates.footer -->

*Under step 1's templates.*

A template sets the seven settings below and nothing else: not the apparatus, nor what a section or a document sets for itself.

<!-- END SOURCE: collection.documents.templates.footer -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Changed \(list).

*`collection.template.change.sentence` · 08-Reading-Research-Collections.md:2281*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 437–437 | key: collection.template.change.sentence | shared: iOS+macOS (single edit point) -->

*The line under a card just chosen, with **Undo**: *Changed Archival source note from Off to On and Research notes from On to Off.* Each item is the next block; VoiceOver says the line when it appears.*

Changed \(list).

<!-- END SOURCE: collection.template.change.sentence -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › \(name) from \(old) to \(now)

*`collection.template.change.item` · 08-Reading-Research-Collections.md:2290*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 429–430 | key: collection.template.change.item | shared: iOS+macOS (single edit point) -->

*One setting a choice changed, old to new.*

\(name) from \(old) to \(now)

<!-- END SOURCE: collection.template.change.item -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Nothing changed: this collection’s documents already had…

*`collection.template.change.none` · 08-Reading-Research-Collections.md:2299*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 433–434 | key: collection.template.change.none | shared: iOS+macOS (single edit point) -->

*The line under a card chosen again.*

Nothing changed: this collection’s documents already had these settings.

<!-- END SOURCE: collection.template.change.none -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Sets the seven settings below. Undo stays offered while…

*`collection.template.hint` · 08-Reading-Research-Collections.md:2308*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionTemplateCard.body | lines: 1080–1081 | key: collection.template.hint -->

*What VoiceOver says after a card's name and line.*

Sets the seven settings below. Undo stays offered while this screen is open.

<!-- END SOURCE: collection.template.hint -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › A shortcut sets the contents list, the word cloud and the…

*`collection.apparatus.shortcuts.footer` · 08-Reading-Research-Collections.md:2317*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionApparatusStep.body | lines: 1215–1216 | key: collection.apparatus.shortcuts.footer -->

*Under step 2's three shortcuts, *Suggested for…*, *All* and *None* (decisions 168 and 170).*

A shortcut sets the contents list, the word cloud and the blocks below, adding and removing. It leaves the three switches at the end as they are.

<!-- END SOURCE: collection.apparatus.shortcuts.footer -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › A ticked block has its row in the outline, a Chronology…

*`collection.apparatus.blocks.footer` · 08-Reading-Research-Collections.md:2326*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionApparatusStep.body | lines: 1270–1271 | key: collection.apparatus.blocks.footer -->

*Under step 2's ticks, one for each block.*

A ticked block has its row in the outline, a Chronology first and the others at the end. Unticking removes the row; the outline’s Apparatus menu still adds one.

<!-- END SOURCE: collection.apparatus.blocks.footer -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Added \(list).

*`collection.apparatus.change.added` · 08-Reading-Research-Collections.md:2335*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 653–653 | key: collection.apparatus.change.added | shared: iOS+macOS (single edit point) -->

*The first sentence of the line a shortcut writes, with **Undo**: *Added Bibliography, Sources & Archives and Note on the Text.**

Added \(list).

<!-- END SOURCE: collection.apparatus.change.added -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Removed \(list).

*`collection.apparatus.change.removed` · 08-Reading-Research-Collections.md:2344*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 657–657 | key: collection.apparatus.change.removed | shared: iOS+macOS (single edit point) -->

*Its second sentence, for what the shortcut took away: *Removed Chronology.**

Removed \(list).

<!-- END SOURCE: collection.apparatus.change.removed -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Contents list from \(old) to \(new).

*`collection.apparatus.change.contents` · 08-Reading-Research-Collections.md:2353*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 661–662 | key: collection.apparatus.change.contents | shared: iOS+macOS (single edit point) -->

*Where a shortcut changed the contents list's style.*

Contents list from \(old) to \(new).

<!-- END SOURCE: collection.apparatus.change.contents -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Word-cloud overview on.

*`collection.apparatus.change.wordCloudOn` · 08-Reading-Research-Collections.md:2362*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 666–666 | key: collection.apparatus.change.wordCloudOn | shared: iOS+macOS (single edit point) -->

*Where a shortcut turned the word cloud on.*

Word-cloud overview on.

<!-- END SOURCE: collection.apparatus.change.wordCloudOn -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Word-cloud overview off.

*`collection.apparatus.change.wordCloudOff` · 08-Reading-Research-Collections.md:2371*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 667–667 | key: collection.apparatus.change.wordCloudOff | shared: iOS+macOS (single edit point) -->

*Where it turned it off.*

Word-cloud overview off.

<!-- END SOURCE: collection.apparatus.change.wordCloudOff -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Nothing changed: this collection already had this apparatus.

*`collection.apparatus.change.none` · 08-Reading-Research-Collections.md:2380*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 647–648 | key: collection.apparatus.change.none | shared: iOS+macOS (single edit point) -->

*Where a shortcut changed nothing.*

Nothing changed: this collection already had this apparatus.

<!-- END SOURCE: collection.apparatus.change.none -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Add \(list)

*`collection.apparatus.offer.add` · 08-Reading-Research-Collections.md:2389*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.addLabel | lines: 680–680 | key: collection.apparatus.offer.add | shared: iOS+macOS (single edit point) -->

*The button under step 2's row once the documents are a template's and the collection lacks some of its suggested set: *Add Bibliography, Sources & Archives and Note on the Text*. It only adds, and names everything it adds (the third review's J14); its line and **Undo** then stand where it stood.*

Add \(list)

<!-- END SOURCE: collection.apparatus.offer.add -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Suggested for %@. Adds and removes nothing else.

*`collection.settings.offer.hint %@` · 08-Reading-Research-Collections.md:2398*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionSettingsSteps.body | lines: 303–304 | key: collection.settings.offer.hint %@ -->

*What VoiceOver says after that button's label.*

Suggested for %@. Adds and removes nothing else.

<!-- END SOURCE: collection.settings.offer.hint %@ -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Follow the section: \(value)

*`collection.setting.followSection` · 08-Reading-Research-Collections.md:2407*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionSetting.follows(_:fromSection:) | lines: 324–324 | key: collection.setting.followSection | shared: iOS+macOS (single edit point) -->

*The first choice of a section's or a document's picker, where a section above sets the value: *Follow the section: On* (the design's §4.2). It read *Default*, over a caption *Default → On*.*

Follow the section: \(value)

<!-- END SOURCE: collection.setting.followSection -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Follow the collection: \(value)

*`collection.setting.followCollection` · 08-Reading-Research-Collections.md:2416*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionSetting.follows(_:fromSection:) | lines: 325–325 | key: collection.setting.followCollection | shared: iOS+macOS (single edit point) -->

*The same, where no section above sets it: *Follow the collection: Off*, *Follow the collection: Full document*.*

Follow the collection: \(value)

<!-- END SOURCE: collection.setting.followCollection -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › %@ sets its own

*`collection.setting.ownCount.one` · 08-Reading-Research-Collections.md:2425*

<!-- SOURCE: FRUSExplorer/Collections/CollectionOutline+App.swift | CollectionOwnSettings.countPhrase(_:) | lines: 589–589 | key: collection.setting.ownCount.one -->

*Under a setting of step 1 that one section or document sets for itself: a button that opens the list of them, with **Clear**.*

%@ sets its own

<!-- END SOURCE: collection.setting.ownCount.one -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › %@ set their own

*`collection.setting.ownCount.many` · 08-Reading-Research-Collections.md:2434*

<!-- SOURCE: FRUSExplorer/Collections/CollectionOutline+App.swift | CollectionOwnSettings.countPhrase(_:) | lines: 590–590 | key: collection.setting.ownCount.many -->

*The same, for more than one.*

%@ set their own

<!-- END SOURCE: collection.setting.ownCount.many -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › Lists the sections and documents that set %@ for themselves.

*`collection.setting.ownCount.hint %@` · 08-Reading-Research-Collections.md:2443*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.ownCount(_:) | lines: 992–993 | key: collection.setting.ownCount.hint %@ -->

*What VoiceOver says after that button's label.*

Lists the sections and documents that set %@ for themselves.

<!-- END SOURCE: collection.setting.ownCount.hint %@ -->

##### Collections — the two steps (L44, decisions 153, 157, 168 to 170) › The chosen sections and documents follow the collection again.

*`collection.setting.own.clear.hint` · 08-Reading-Research-Collections.md:2452*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionOwnSettingsList.body | lines: 1143–1144 | key: collection.setting.own.clear.hint -->

*What VoiceOver says after **Clear**, in that list.*

The chosen sections and documents follow the collection again.

<!-- END SOURCE: collection.setting.own.clear.hint -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Show Parts

*In the Mac's Collections window, **Show Parts** — a switch at the foot of the live preview, and an item in the View menu — outlines each part of every document on the page and writes the part's name on the outline's corner. A click of the pointer on a part selects that document's row in the outline, opens the inspector column on it (or turns the open column to it) and brings the part's control into view there; keyboard focus stays on the page, and VoiceOver is told what was selected. With the parts shown a click points and does nothing else: a link, a term's or a person's link, or a footnote call it lands on is not followed, so the page does not move (the third review's J34). From the keyboard, or with VoiceOver, a link still does what it always did. The iPhone is unchanged; the iPad points too since L59, in the next section.*

*`collection.preview.showParts` · 08-Reading-Research-Collections.md:2465*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.showPartsTitle | lines: 849–849 | key: collection.preview.showParts -->

*The switch at the foot of the Mac's live preview, beside its caption, and the View menu's item, which is dimmed while the preview is hidden. Off until you turn it on; kept on this Mac.*

Show Parts

<!-- END SOURCE: collection.preview.showParts -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Outlines and names each part of the collection and of its documents…

*`collection.preview.showParts.help` · 08-Reading-Research-Collections.md:2474*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.showPartsHelp | lines: 855–856 | key: collection.preview.showParts.help -->

*The switch's help tag, and what VoiceOver says after its name. It says "select", not "click": the text is compiled for iPhone and iPad too (#1481), where L59 shows the same switch. Since L84 (its section, below) it names the collection's own parts with its documents', and no longer says that selecting a part selects its document, which a tap on the iPad never did and a part of the collection's own has none to select. Until then it read: *Outlines and names each part of a document. Selecting a part selects its document and shows the setting that changes it.**

Outlines and names each part of the collection and of its documents. Selecting a part shows the setting that changes it.

<!-- END SOURCE: collection.preview.showParts.help -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Selected %1$@: %2$@. %3$@ is in the inspector.

*`collection.preview.pointed %@ %@ %@` · 08-Reading-Research-Collections.md:2483*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.announcement(row:part:) | lines: 864–865 | key: collection.preview.pointed %@ %@ %@ -->

*What VoiceOver says when a click on a part selects its document's row: the row as its first line reads (your title, or the document's number), the part's name from the blocks below, and the name of the control that sets it, as its own label reads: *Selected Document 475: Source note. Archival source note is in the inspector.* The citation is set by *Title override*, since a title of yours leads in its place; the address by the document it is the address of, at the column's head; the text, and the volume's heading and dateline where they stand alone, by *Body depth*; a summary by its *Summary prompt*.*

Selected %1$@: %2$@. %3$@ is in the inspector.

<!-- END SOURCE: collection.preview.pointed %@ %@ %@ -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › %@: this document comes from the saved search…

*`collection.preview.pointed.noRow %@` · 08-Reading-Research-Collections.md:2492*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.noRowAnnouncement(part:) | lines: 883–884 | key: collection.preview.pointed.noRow %@ -->

*What VoiceOver says, with the Mac's alert sound, when the part clicked is in a smart collection's document, which no row holds.*

%@: this document comes from the saved search, so it has no row. Its settings are the collection’s, in Collection Settings.

<!-- END SOURCE: collection.preview.pointed.noRow %@ -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Title

*`collection.part.title` · 08-Reading-Research-Collections.md:2505*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1651–1651 | key: collection.part.title | shared: iOS+macOS (single edit point) -->

*The author’s title, where the document has one.*

Title

<!-- END SOURCE: collection.part.title -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Date line

*`collection.part.titleDateLine` · 08-Reading-Research-Collections.md:2514*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1653–1653 | key: collection.part.titleDateLine | shared: iOS+macOS (single edit point) -->

*The author’s date line under that title (L43).*

Date line

<!-- END SOURCE: collection.part.titleDateLine -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Citation

*`collection.part.citation` · 08-Reading-Research-Collections.md:2523*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1655–1655 | key: collection.part.citation | shared: iOS+macOS (single edit point) -->

*The document’s citation: its heading where it leads, a small line under a title or over the volume’s heading.*

Citation

<!-- END SOURCE: collection.part.citation -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Address

*`collection.part.address` · 08-Reading-Research-Collections.md:2532*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1657–1657 | key: collection.part.address | shared: iOS+macOS (single edit point) -->

*The document’s address on history.state.gov.*

Address

<!-- END SOURCE: collection.part.address -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Headnote

*`collection.part.headnote` · 08-Reading-Research-Collections.md:2541*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1659–1659 | key: collection.part.headnote | shared: iOS+macOS (single edit point) -->

*The headnote, or, in the preview, the note that one is turned on and not yet written.*

Headnote

<!-- END SOURCE: collection.part.headnote -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Volume’s heading

*`collection.part.volumeHeading` · 08-Reading-Research-Collections.md:2550*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1661–1661 | key: collection.part.volumeHeading | shared: iOS+macOS (single edit point) -->

*The volume’s heading as a line of its own, where the text does not print: under a title, after *As published:*, or leading where the collection’s opening says so.*

Volume’s heading

<!-- END SOURCE: collection.part.volumeHeading -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Volume’s dateline

*`collection.part.dateline` · 08-Reading-Research-Collections.md:2559*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1663–1663 | key: collection.part.dateline | shared: iOS+macOS (single edit point) -->

*The volume’s dateline under that heading.*

Volume’s dateline

<!-- END SOURCE: collection.part.dateline -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Text

*`collection.part.text` · 08-Reading-Research-Collections.md:2568*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1665–1665 | key: collection.part.text | shared: iOS+macOS (single edit point) -->

*The volume’s text: its heading, dateline, body and notes, as one part.*

Text

<!-- END SOURCE: collection.part.text -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Summary

*`collection.part.summary` · 08-Reading-Research-Collections.md:2577*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1667–1667 | key: collection.part.summary | shared: iOS+macOS (single edit point) -->

*A summary in the text’s place, or, in the preview, the card that one will be made at export.*

Summary

<!-- END SOURCE: collection.part.summary -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Source note

*`collection.part.sourceNote` · 08-Reading-Research-Collections.md:2586*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1669–1669 | key: collection.part.sourceNote | shared: iOS+macOS (single edit point) -->

*The *Source:* line after the text.*

Source note

<!-- END SOURCE: collection.part.sourceNote -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › See also

*`collection.part.seeAlso` · 08-Reading-Research-Collections.md:2595*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1671–1671 | key: collection.part.seeAlso | shared: iOS+macOS (single edit point) -->

*The *See also:* line.*

See also

<!-- END SOURCE: collection.part.seeAlso -->

##### Collections — Show Parts on the Mac (L45; the design's §5.3) › Research note

*`collection.part.researchNote` · 08-Reading-Research-Collections.md:2604*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1673–1673 | key: collection.part.researchNote | shared: iOS+macOS (single edit point) -->

*One research note, under whatever word the collection prints over it.*

Research note

<!-- END SOURCE: collection.part.researchNote -->

##### Collections — the iPad's settings column, pointing there, and the opening drawn (L59; the design's §8.1, item 13) › Opened the settings of %1$@: %2$@. %3$@ is in view.

*On an iPad wide enough for the outline, the preview and a third column together — a 13-inch or an 11-inch iPad held sideways, with the tab bar along the top and the text at one of its standard sizes — a document's settings open in a column beside the preview. Its head reads *Document Details* and **Done**, words the app already has (`collection.inspector.title`, `common.done`); elsewhere, and at every accessibility text size, the settings are the sheet they were. **Show Parts** is on the iPad's preview too, with the Mac's name and help (above): a tap on a part opens that document's settings at the control that sets it, beside the page where the column fits. And every document's settings, on iPhone, iPad and the Mac, draw the document's opening as it prints, under **Title override** and **Date line**.*

*`collection.preview.pointed.opened %@ %@ %@` · 08-Reading-Research-Collections.md:2617*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.openedAnnouncement(row:part:) | lines: 875–876 | key: collection.preview.pointed.opened %@ %@ %@ -->

*What VoiceOver says when a tap on a part in the iPad's preview opens its document's settings: the document as its row shows it (your title, else the volume's heading), the part's name from the blocks above, and the name of the control that sets it, as its own label reads: *Opened the settings of The Long Telegram: Source note. Archival source note is in view.* The iPad selects no row, so the sentence names what opened, where the Mac's names the row it selected.*

Opened the settings of %1$@: %2$@. %3$@ is in view.

<!-- END SOURCE: collection.preview.pointed.opened %@ %@ %@ -->

##### Collections — the iPad's settings column, pointing there, and the opening drawn (L59; the design's §8.1, item 13) › Opening, as it prints

*`collection.inspector.opening.caption` · 08-Reading-Research-Collections.md:2626*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.caption | lines: 1848–1848 | key: collection.inspector.opening.caption -->

*The small line over a document's opening, drawn in its settings under Title override and Date line: its first lines as every export prints them, changing as you type. At an accessibility text size it is the name the opening is closed under until opened. VoiceOver starts its reading of the opening with these words.*

Opening, as it prints

<!-- END SOURCE: collection.inspector.opening.caption -->

##### Collections — the iPad's settings column, pointing there, and the opening drawn (L59; the design's §8.1, item 13) › %1$@, the heading: %2$@

*`collection.inspector.opening.heading %@ %@` · 08-Reading-Research-Collections.md:2635*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.spoken(_:) | lines: 1932–1933 | key: collection.inspector.opening.heading %@ %@ -->

*How VoiceOver reads the opening's line that leads: the part's name, from the blocks above (*Title*, *Citation* or *Volume’s heading*), then the line's words: *Title, the heading: The Long Telegram.**

%1$@, the heading: %2$@

<!-- END SOURCE: collection.inspector.opening.heading %@ %@ -->

##### Collections — the iPad's settings column, pointing there, and the opening drawn (L59; the design's §8.1, item 13) › %1$@: %2$@

*`collection.inspector.opening.line %@ %@` · 08-Reading-Research-Collections.md:2644*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.spoken(_:) | lines: 1934–1935 | key: collection.inspector.opening.line %@ %@ -->

*How VoiceOver reads each other line of the opening, the part's name then its words: *Volume’s heading: As published: The Chargé in the Soviet Union (Kennan) to the Secretary of State.**

%1$@: %2$@

<!-- END SOURCE: collection.inspector.opening.line %@ %@ -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Opened the collection’s settings: %1$@. %2$@ is in view.

*With **Show Parts** on, on the Mac and on the iPad, the preview outlines and names the collection's own parts beside its documents': its title, its subtitle, its author line and its note on the title page, and its introduction. A click on one on the Mac opens the **⚙ Collection** popover, and a tap on one on the iPad the **Collection settings** sheet, with the part's field in view, and VoiceOver is told what opened; on the Mac the popover takes keyboard focus, as it does from its button. A section's heading, a note block and an apparatus block stay unmarked, being rows of the outline, selected there, and so do the lines **Stamp active project on export** prints and the colophon, which are switches of step 2 rather than fields. The exports mark nothing. Show Parts' help, above, names the collection's parts too. The five names and the sentence are the row's proposal, for you to keep or reword.*

*`collection.preview.pointed.settings %@ %@` · 08-Reading-Research-Collections.md:2657*

<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.openedSettingsAnnouncement(part:section:) | lines: 893–894 | key: collection.preview.pointed.settings %@ %@ -->

*What VoiceOver says when a click or a tap on one of the collection's own parts opens its settings: the part's name, from the blocks below, and the header of the section that holds its field, as the settings show it. The two places hold two of the fields apart, so the sentence differs between them: on the Mac, whose popover puts the subtitle and the author line under the name, *Opened the collection’s settings: Subtitle. Name is in view.*; on the iPad, whose sheet puts them with the introduction, *Opened the collection’s settings: Subtitle. Title Page & Introduction is in view.* The headers (*Name*, *Note*, *Title Page & Introduction*) are the settings' own, drawn now from one place for both.*

Opened the collection’s settings: %1$@. %2$@ is in view.

<!-- END SOURCE: collection.preview.pointed.settings %@ %@ -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Collection name

*`collection.part.frontMatter.name` · 08-Reading-Research-Collections.md:2670*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1708–1708 | key: collection.part.frontMatter.name | shared: iOS+macOS (single edit point) -->

*The collection's title, at the head of the title page: its name, which **Name** sets.*

Collection name

<!-- END SOURCE: collection.part.frontMatter.name -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Subtitle

*`collection.part.frontMatter.subtitle` · 08-Reading-Research-Collections.md:2679*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1710–1710 | key: collection.part.frontMatter.subtitle | shared: iOS+macOS (single edit point) -->

*The title page's subtitle, under the title.*

Subtitle

<!-- END SOURCE: collection.part.frontMatter.subtitle -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Author line

*`collection.part.frontMatter.authorLine` · 08-Reading-Research-Collections.md:2688*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1712–1712 | key: collection.part.frontMatter.authorLine | shared: iOS+macOS (single edit point) -->

*The title page's author line, under the subtitle.*

Author line

<!-- END SOURCE: collection.part.frontMatter.authorLine -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Collection note

*`collection.part.frontMatter.note` · 08-Reading-Research-Collections.md:2697*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1714–1714 | key: collection.part.frontMatter.note | shared: iOS+macOS (single edit point) -->

*The note under the title, which **Note** sets.*

Collection note

<!-- END SOURCE: collection.part.frontMatter.note -->

##### Collections — Show Parts and the collection's own parts (L84; #2131) › Introduction

*`collection.part.frontMatter.introduction` · 08-Reading-Research-Collections.md:2706*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1716–1716 | key: collection.part.frontMatter.introduction | shared: iOS+macOS (single edit point) -->

*The introduction, which opens the body after the table of contents and before the first document.*

Introduction

<!-- END SOURCE: collection.part.frontMatter.introduction -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out of this collection.

*A fourth choice of **Body depth**, at the collection, a section and a document: a document prints the passages you highlighted in it (the ones checked in its settings, else all of them), in its own order, under its heading and its dateline, which always print, with the sign below wherever its text is left out (and under it any editors' mark of omission that text held, since L70), and the footnotes the passages call; its source note prints as at Full depth, wherever the volume calls it (since L74). A document with no passage prints its citation alone, as at *Index / outline*. A highlight made before a correction to its volume prints where its words are found in the corrected text, and is otherwise left out. Passages that came with a collection file print until you check passages of your own. The sign is your choice of 2026-11-27 (Wave 6 prep); the depth's name, its chip and the sentences below are the row's proposal, for you to keep or reword.*

*`collection.passages.omission` · 08-Reading-Research-Collections.md:2719*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionSelectedPassages.swift | CollectionSelectedPassages.omissionSign | lines: 58–58 | key: collection.passages.omission | shared: iOS+macOS (single edit point) -->

*The sign that stands, in italics on a line of its own, wherever a document's text is left out: before its first passage, between two, and after its last. Your choice (Wave 6 prep, its §2), over *Omitted by the compiler.* and a sign: words a screen reader reads as words, found in no volume, where a row of asterisks, an ellipsis and *[omission]* are each the editors' mark of an era. Since L70 (2026-11-29; your answer "A short row in 1.1"), where the text left out held one of those marks, the mark prints on the line under the sign, as the volume prints it, and a screen reader reads it as the volume's text: a row of asterisks in a volume published before 1992; an ellipsis, or a row of periods across the page, in one published from 1925 to 1991, but not one the volume's own note says is the source's; a bracket such as *[omission]* or *[apparent omission]* in any year. Where the text held more than one of a kind, the first prints. Where the text left out is nothing but such a mark, the mark prints in its place, as the volume prints it, and the sign does not. The marks' line, which marks count in which years, and the mark in its place are the row's proposal, for you to keep or change.*

Left out of this collection.

<!-- END SOURCE: collection.passages.omission -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Selected passages

*`export.bodyDepth.selectedPassages` · 08-Reading-Research-Collections.md:2728*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionBodyDepth.displayName | lines: 742–743 | key: export.bodyDepth.selectedPassages | shared: iOS+macOS (single edit point) -->

*The depth's name in every Body depth menu — the collection's, a section's and a document's — after *Full document*, *Summary only* and *Index / outline*, and in the settings' count of what sets its own.*

Selected passages

<!-- END SOURCE: export.bodyDepth.selectedPassages -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Passages

*`collection.entry.chip.bodyDepth.selectedPassages` · 08-Reading-Research-Collections.md:2737*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionBodyDepth.chipLabel | lines: 757–758 | key: collection.entry.chip.bodyDepth.selectedPassages | shared: iOS+macOS (single edit point) -->

*The chip on a document's row when the document sets this depth for itself, beside *Full*, *Summary* and *Index*.*

Passages

<!-- END SOURCE: collection.entry.chip.bodyDepth.selectedPassages -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passage / %@ passages

*`collection.entry.chip.passages.one` · 08-Reading-Research-Collections.md:2746*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 117–117 | key: collection.entry.chip.passages.one | shared: iOS+macOS (single edit point) -->

*The chip on the row of a document at this depth, its own or followed: how many passages it prints. One form for one, the next block's for more.*

%@ passage

<!-- END SOURCE: collection.entry.chip.passages.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passages

*`collection.entry.chip.passages.many` · 08-Reading-Research-Collections.md:2755*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 118–118 | key: collection.entry.chip.passages.many | shared: iOS+macOS (single edit point) -->

*The same chip, for more than one.*

%@ passages

<!-- END SOURCE: collection.entry.chip.passages.many -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › No passages

*`collection.entry.chip.passages.none` · 08-Reading-Research-Collections.md:2764*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 104–104 | key: collection.entry.chip.passages.none | shared: iOS+macOS (single edit point) -->

*The chip of a document with no passage chosen, which prints its citation alone.*

No passages

<!-- END SOURCE: collection.entry.chip.passages.none -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › No passage found

*`collection.entry.chip.passages.noneFound` · 08-Reading-Research-Collections.md:2773*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 107–107 | key: collection.entry.chip.passages.noneFound | shared: iOS+macOS (single edit point) -->

*The chip of a document whose every passage is left out, its words not in the text as it now reads, so it prints its citation alone.*

No passage found

<!-- END SOURCE: collection.entry.chip.passages.noneFound -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passage left out

*`collection.entry.chip.passages.leftOut.one` · 08-Reading-Research-Collections.md:2782*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 111–112 | key: collection.entry.chip.passages.leftOut.one | shared: iOS+macOS (single edit point) -->

*The chip of a document one of whose passages is left out, its words not in the text as it now reads.*

%@ passage left out

<!-- END SOURCE: collection.entry.chip.passages.leftOut.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passages left out

*`collection.entry.chip.passages.leftOut.many` · 08-Reading-Research-Collections.md:2791*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 113–114 | key: collection.entry.chip.passages.leftOut.many | shared: iOS+macOS (single edit point) -->

*The same chip, for more than one.*

%@ passages left out

<!-- END SOURCE: collection.entry.chip.passages.leftOut.many -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › No passage of this document is chosen…

*`collection.passages.sentence.none` · 08-Reading-Research-Collections.md:2800*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 126–127 | key: collection.passages.sentence.none | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the *No passages* chip, and the line under a document's passages in its settings.*

No passage of this document is chosen, so it prints its heading only.

<!-- END SOURCE: collection.passages.sentence.none -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › None of this document’s passages is found…

*`collection.passages.sentence.noneFound` · 08-Reading-Research-Collections.md:2809*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 130–131 | key: collection.passages.sentence.noneFound | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the *No passage found* chip, and the line in the document's settings.*

None of this document’s passages is found in its text as it now reads, so it prints its heading only.

<!-- END SOURCE: collection.passages.sentence.noneFound -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passage is left out…

*`collection.passages.sentence.leftOut.one` · 08-Reading-Research-Collections.md:2818*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 135–136 | key: collection.passages.sentence.leftOut.one | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for a *left out* chip of one, and the line in the document's settings, in orange.*

%@ passage is left out: its words are not found in the document’s text as it now reads.

<!-- END SOURCE: collection.passages.sentence.leftOut.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passages are left out…

*`collection.passages.sentence.leftOut.many` · 08-Reading-Research-Collections.md:2827*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 137–138 | key: collection.passages.sentence.leftOut.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

%@ passages are left out: their words are not found in the document’s text as it now reads.

<!-- END SOURCE: collection.passages.sentence.leftOut.many -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passage prints…

*`collection.passages.sentence.one` · 08-Reading-Research-Collections.md:2836*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 141–142 | key: collection.passages.sentence.one | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the chip of a document that prints its one passage, and the line in its settings.*

%@ passage prints, under the document’s heading and dateline.

<!-- END SOURCE: collection.passages.sentence.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › %@ passages print…

*`collection.passages.sentence.many` · 08-Reading-Research-Collections.md:2845*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 143–144 | key: collection.passages.sentence.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

%@ passages print, under the document’s heading and dateline.

<!-- END SOURCE: collection.passages.sentence.many -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › At Selected passages, the checked passages are this document’s text…

*`collection.inspector.highlight.passagesCaption` · 08-Reading-Research-Collections.md:2854*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.annotationsSection | lines: 711–712 | key: collection.inspector.highlight.passagesCaption | shared: iOS+macOS (single edit point) -->

*Under a document's highlights in its settings, where the document prints in selected passages, in place of the caption that says the checked passages are annotated when highlights apply.*

At Selected passages, the selected passages are this document’s text, and the rest of it is left out. Unselecting every one prints the document's heading only. Highlights in body says whether the passages print in their colours.

<!-- END SOURCE: collection.inspector.highlight.passagesCaption -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › From the collection file

*`collection.inspector.passages.fromFile` · 08-Reading-Research-Collections.md:2863*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 756–757 | key: collection.inspector.passages.fromFile | shared: iOS+macOS (single edit point) -->

*The label over the passages a collection file brought for a document, listed in its settings by their words.*

From the collection file

<!-- END SOURCE: collection.inspector.passages.fromFile -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › These passages came with the collection file, and print…

*`collection.inspector.passages.fromFile.prints` · 08-Reading-Research-Collections.md:2872*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 773–775 | key: collection.inspector.passages.fromFile.prints | shared: iOS+macOS (single edit point) -->

*Under those passages while no passage of yours is checked.*

These passages came with the collection file, and print until you select passages of your own above.

<!-- END SOURCE: collection.inspector.passages.fromFile.prints -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › These passages came with the collection file. They are kept…

*`collection.inspector.passages.fromFile.kept` · 08-Reading-Research-Collections.md:2881*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 775–777 | key: collection.inspector.passages.fromFile.kept | shared: iOS+macOS (single edit point) -->

*Under them once a passage of yours is checked.*

These passages came with the collection file. They are kept, and print again if no passage of yours is selected.

<!-- END SOURCE: collection.inspector.passages.fromFile.kept -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Every document is given in selected passages…

*`collection.note.passages.all` · 08-Reading-Research-Collections.md:2890*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2266–2267 | key: collection.note.passages.all | shared: iOS+macOS (single edit point) -->

*The Note on the Text, where every document of the collection prints in selected passages. It follows the sentences on summaries and before those on citations alone (above).*

Every document is given in selected passages; the words _Left out of this collection._ stand where its text is left out.

<!-- END SOURCE: collection.note.passages.all -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — one document in selected passages

*`collection.note.passages.one` · 08-Reading-Research-Collections.md:2899*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2269–2270 | key: collection.note.passages.one | shared: iOS+macOS (single edit point) -->

*The same, for one document, named by its number in the contents list.*

\(Self.capitalized(Self.documentsPhrase(inPassages))) is given in selected passages; the words _Left out of this collection._ stand where its text is left out.

<!-- END SOURCE: collection.note.passages.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — some documents in selected passages

*`collection.note.passages.some` · 08-Reading-Research-Collections.md:2908*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2272–2273 | key: collection.note.passages.some | shared: iOS+macOS (single edit point) -->

*The same, for some of the collection's documents.*

\(Self.capitalized(Self.documentsPhrase(inPassages))) are given in selected passages; the words _Left out of this collection._ stand where their text is left out.

<!-- END SOURCE: collection.note.passages.some -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — a document with no passage to print

*`collection.note.passages.none.one` · 08-Reading-Research-Collections.md:2917*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2278–2279 | key: collection.note.passages.none.one | shared: iOS+macOS (single edit point) -->

*A document at this depth that prints no passage — none is chosen, or none is found — and so prints its citation alone.*

\(Self.capitalized(Self.documentsPhrase(headingOnly))) has no passage to print, and is included with its citation alone.

<!-- END SOURCE: collection.note.passages.none.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — documents with no passage to print

*`collection.note.passages.none.some` · 08-Reading-Research-Collections.md:2926*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2280–2281 | key: collection.note.passages.none.some | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

\(Self.capitalized(Self.documentsPhrase(headingOnly))) have no passage to print, and are included with their citations alone.

<!-- END SOURCE: collection.note.passages.none.some -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — one passage not found

*`collection.note.passages.notFound.one` · 08-Reading-Research-Collections.md:2935*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2288–2289 | key: collection.note.passages.notFound.one | shared: iOS+macOS (single edit point) -->

*A passage left out because its words are not in its document's text as it now reads: a highlight made before a correction to the volume, or a passage a collection file brought.*

One passage chosen in \(phrase) is left out: its words are not found in the volume’s text as it now reads.

<!-- END SOURCE: collection.note.passages.notFound.one -->

##### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1) › Left out — passages not found

*`collection.note.passages.notFound.many` · 08-Reading-Research-Collections.md:2944*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2291–2292 | key: collection.note.passages.notFound.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one; the count first, then the documents.*

%1$@ passages chosen in %2$@ are left out: their words are not found in the volume’s text as it now reads.

<!-- END SOURCE: collection.note.passages.notFound.many -->

*End of editable content. Source locations span the About screen (§1), Onboarding (§2),
the 11-page Research Guide (§3), the four Series-analytics dashboards (§4), the analytics
captions & info popovers (§5), and the Settings / tips / Collections prose (§6). Annotations
were re-pinned to current source lines in the 2026-07 source→doc refresh; §1 gained the
FRUS Explorer license notice (§1.3) and §6 the word-cloud precompute footer — strings added
to the app after the previous revision. Blocks marked `shared: iOS+macOS` are a single edit
point (one localization key, or the shared FRUSTheme static) — there is no separate platform
duplicate to hunt for.*

*Reconciliation to do during revision: the Corpus Analytics popover's Multiple words and Phrases
rows (§5) overlap the Search Tips rows (§7.13), which both Search surfaces render from one model
— when either is revised, align the other (#1299 aligned them). The Research Guide's search page
no longer carries syntax wording to align with. Still open: add the Guide's "finding aid, not
evidence" caveat to the Word Cloud popover (§5) so the two surfaces don't drift.*

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Your Templates, and the footer under it

*Two of the owner's picks from the design's §8.1 (decision 164). **Save as Template…** keeps a collection's seven step-1 settings under a name (C2-4, decision 195): step 1 lists the templates saved under the six, as **Your Templates**, on every platform, each chosen as one of the six is, and renamed and deleted from its card's menu. **Same Settings for Others…**, on a document's row, gives that document's eight settings to other documents of the collection; a title, a date line, which notes and highlights print and a headnote's text are never given (the third review's J1). Each change writes a line where it was made, with **Undo**, as L44's choices do. The words are the row's proposal.*

*`collection.savedTemplate.header`, `collection.savedTemplate.footer` · 08-Reading-Research-Collections.md:2975*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.savedTemplatesSection | lines: 797–799 | keys: collection.savedTemplate.header, collection.savedTemplate.footer | same text also in: FRUSExplorer/Collections/CollectionCompositionRows.swift (CollectionDocumentsMenu, the header) -->

*Step 1's section under the six templates, and its footer. On the Mac's New Collection form, the header also heads the Documents menu's saved templates.*

**Header:** Your Templates

**Footer:** Save the seven settings below as a named template so you can reuse them for other collections. Templates you save are listed here for every collection, on each of your devices. Renaming or deleting templates doesn't affect collections that use them.

<!-- END SOURCE: collection.savedTemplate.header -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Save as Template…, Rename… and Delete Template

*`collection.savedTemplate.saveAction`, `collection.savedTemplate.rename`, `collection.savedTemplate.delete` · 08-Reading-Research-Collections.md:2986*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.saveTitle, renameTitle, deleteTitle | lines: 934–944 | keys: collection.savedTemplate.saveAction, collection.savedTemplate.rename, collection.savedTemplate.delete -->

*The button at the foot of Your Templates, and a saved card's two menu items, which VoiceOver offers as the card's actions.*

**The button:** Save as Template…

**A saved card's menu:** Rename… / Delete Template

<!-- END SOURCE: collection.savedTemplate.saveAction -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Keeps the seven settings below under a name you type.

*`collection.savedTemplate.saveAction.hint` · 08-Reading-Research-Collections.md:2997*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.saveButton(refusal:) | lines: 813–813 | key: collection.savedTemplate.saveAction.hint -->

*What VoiceOver says after Save as Template…'s name, where it is offered. Where it is not, it says the next block's line instead.*

Keeps the seven settings below as a template you name.

<!-- END SOURCE: collection.savedTemplate.saveAction.hint -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › \(name) already has these settings…

*`collection.savedTemplate.refusal` · 08-Reading-Research-Collections.md:3006*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.saveRefusal(for:saved:) | lines: 120–120 | key: collection.savedTemplate.refusal | shared: iOS+macOS (single edit point) -->

*Under Save as Template…, not offered while a template already has the collection's seven: one of the six (*Full text as printed already has these settings…*) or one saved. Two templates of the same seven would both be drawn chosen.*

\(name) already has these settings. Change one to save a template of your own.

<!-- END SOURCE: collection.savedTemplate.refusal -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › The name field

*5 keys, `collection.savedTemplate.name.new` to `collection.savedTemplate.name.prompt` · 08-Reading-Research-Collections.md:3015*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.nameField(_:) | lines: 833–846 | keys: collection.savedTemplate.name.new, collection.savedTemplate.name.saveButton, collection.savedTemplate.name.rename %@, collection.savedTemplate.name.renameButton, collection.savedTemplate.name.prompt -->

*Opened in place under the saved cards by Save as Template… or by a card's Rename…, with Cancel. The label over the field is also what VoiceOver calls the field; the button that writes the name waits for one.*

**Saving (the label / the button):** Name for the new template / Save Template

**Renaming (the label / the button):** New name for %@ / Rename

**In the empty field:** Template name

<!-- END SOURCE: collection.savedTemplate.name.new -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › A saved card's line

*11 keys, `collection.savedTemplate.line.full` to `collection.savedTemplate.line.citationLeads` · 08-Reading-Research-Collections.md:3028*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.documentsLine(_:) | lines: 140–165 | keys: collection.savedTemplate.line.full, collection.savedTemplate.line.summary, collection.savedTemplate.line.index, collection.savedTemplate.line.passages, collection.savedTemplate.line.footnotes, collection.savedTemplate.line.sourceNotes, collection.savedTemplate.line.notes, collection.savedTemplate.line.highlights, collection.savedTemplate.line.headnotes, collection.savedTemplate.line.headingLeads, collection.savedTemplate.line.citationLeads | shared: iOS+macOS (single edit point) -->

*Under a saved template's name, in the six's words (*Full text · footnotes · source notes · notes · the volume’s heading leads*), written from its seven: one of the four depths, then each switch that is on, then which line leads. Highlights are named where the text prints, at full text or in selected passages (L46), the two depths that draw them.*

**The depth:** Full text / A summary of each / The citation alone / Selected passages

**What prints with it:** footnotes / source notes / notes / highlights / headnotes

**What leads:** the volume’s heading leads / the citation leads

<!-- END SOURCE: collection.savedTemplate.line.full -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Saved \(name)… and Deleted \(name)…

*`collection.savedTemplate.saved`, `collection.savedTemplate.deleted` · 08-Reading-Research-Collections.md:3041*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.savedSentence(name:), deletedSentence(name:) | lines: 172–179 | keys: collection.savedTemplate.saved, collection.savedTemplate.deleted | shared: iOS+macOS (single edit point) -->

*The line a save or a delete writes at the foot of Your Templates, with **Undo**; VoiceOver says it when it appears.*

**Saved:** Saved \(name). It is listed here for every collection, on each of your devices.

**Deleted:** Deleted \(name). Every collection keeps the settings it has.

<!-- END SOURCE: collection.savedTemplate.saved -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Same Settings for Others…, the action and the sheet's title

*`collection.sameSettings.title`, `collection.sameSettings.action` · 08-Reading-Research-Collections.md:3052*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.title, actionTitle | lines: 179–184 | keys: collection.sameSettings.title, collection.sameSettings.action | shared: iOS+macOS (single edit point) -->

*On a document's row in the outline, in its menu (a long-press on iPhone and iPad, a right-click on the Mac) and as a VoiceOver action, on every platform, where the collection holds another document and is not a smart collection. The sheet's title is the action's name without its ellipsis.*

**The sheet's title:** Same Settings for Others

**The action:** Same Settings for Others…

<!-- END SOURCE: collection.sameSettings.title -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › The settings of %@, and what is never given

*`collection.sameSettings.source.header %@`, `collection.sameSettings.source.footer` · 08-Reading-Research-Collections.md:3063*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 199–202 | keys: collection.sameSettings.source.header %@, collection.sameSettings.source.footer | shared: iOS+macOS (single edit point) -->

*The sheet's first section lists the eight settings the document gives, each as its settings show it (*Follow the collection: Full document*, *On*, a prompt's name), under the document's name.*

**Header:** The settings of %@

**Footer:** These eight are given as this document has them. One that follows is given as following, so a document that takes it follows its own section, or the collection. Never given: a title, a date line, which notes and highlights print, or a headnote’s text. Each document keeps its own. [[This is very confusing. Let's sort it out in the session.]]

<!-- END SOURCE: collection.sameSettings.source.header %@ -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Give them to

*`collection.sameSettings.none`, `collection.sameSettings.targets.header` · 08-Reading-Research-Collections.md:3074*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 208–224 | keys: collection.sameSettings.none, collection.sameSettings.targets.header | shared: iOS+macOS (single edit point) -->

*The second section: the collection's other documents, each chosen with a tap, and Choose All. A collection with no other document says so in its place.*

**Header:** Give them to

**With no other document:** This collection has no other document to give these settings to.

<!-- END SOURCE: collection.sameSettings.none -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › Give These Settings

*`collection.sameSettings.give.none`, `collection.sameSettings.give.one`, `collection.sameSettings.give.many` · 08-Reading-Research-Collections.md:3085*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 232–237 | keys: collection.sameSettings.give.none, collection.sameSettings.give.one, collection.sameSettings.give.many | shared: iOS+macOS (single edit point) -->

*The button, which counts the documents chosen; with none chosen it is not offered. `%@` is the count.*

**None chosen:** Give These Settings

**One / several:** Give %@ Document These Settings / Give %@ Documents These Settings

<!-- END SOURCE: collection.sameSettings.give.none -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › What the copy did

*4 keys, `collection.sameSettings.done.unchanged.one` to `collection.sameSettings.done.many` · 08-Reading-Research-Collections.md:3096*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionSameSettings.swift | CollectionSameSettings.doneSentence(count:changed:source:) | lines: 153–163 | keys: collection.sameSettings.done.unchanged.one, collection.sameSettings.done.unchanged.many, collection.sameSettings.done.one, collection.sameSettings.done.many | shared: iOS+macOS (single edit point) -->

*The line under the button, with **Undo** while the sheet is open; VoiceOver says it when it appears. `%1$@` is the count, `%2$@` the document's name as its row shows it.*

**Where every document chosen already had them (one / several):** The %1$@ document chosen already had the same settings as %2$@. / The %1$@ documents chosen already had the same settings as %2$@.

**Otherwise (one / several):** %1$@ document now has the same settings as %2$@. / %1$@ documents now have the same settings as %2$@.

<!-- END SOURCE: collection.sameSettings.done.unchanged.one -->

##### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9) › This document is no longer in the collection.

*`collection.sameSettings.gone` · 08-Reading-Research-Collections.md:3107*

<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 253–253 | key: collection.sameSettings.gone | shared: iOS+macOS (single edit point) -->

*In the sheet's place where the document was deleted, on another device or in another window, while the sheet was open.*

This document is no longer in the collection.

<!-- END SOURCE: collection.sameSettings.gone -->

#### 14. Short strings bumped since the build-42 pass — the parts about this area

##### Collections and Zotero › A Zotero send waiting to try again — one second

*`zotero.status.retry.one` · 08-Reading-Research-Collections.md:3530*

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.retryStatus(seconds:locale:) | lines: 664–665 | key: zotero.status.retry.one -->

Zotero is busy: trying again in %@ second…

<!-- END SOURCE: zotero.status.retry.one -->

##### Collections and Zotero › A Zotero send waiting to try again — two or more seconds

*`zotero.status.retry.many` · 08-Reading-Research-Collections.md:3538*

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.retryStatus(seconds:locale:) | lines: 666–667 | key: zotero.status.retry.many -->

Zotero is busy: trying again in %@ seconds…

<!-- END SOURCE: zotero.status.retry.many -->

##### Collections and Zotero › A Zotero send waiting out Zotero's pause — one second

*`zotero.status.backoff.one` · 08-Reading-Research-Collections.md:3549*

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.backoffStatus(seconds:locale:) | lines: 675–676 | key: zotero.status.backoff.one -->

Zotero asked for a pause: continuing in %@ second…

<!-- END SOURCE: zotero.status.backoff.one -->

##### Collections and Zotero › A Zotero send waiting out Zotero's pause — two or more seconds

*`zotero.status.backoff.many` · 08-Reading-Research-Collections.md:3557*

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.backoffStatus(seconds:locale:) | lines: 677–678 | key: zotero.status.backoff.many -->

Zotero asked for a pause: continuing in %@ seconds…

<!-- END SOURCE: zotero.status.backoff.many -->

##### Finishing a Zotero send that stopped part-way (#1923) › What a finish says while it checks what a lost answer wrote

L64 of the plan of record from 2026-11-25, new 2026-11-28 (decision 236). A send to Zotero that stops
part-way, because Zotero refuses it, the connection drops or the app ends first, is kept on the device for
12 hours, and can be finished: the rest is sent, and nothing twice. These are what the collection's export
sheet and a document's Share tile say of it. `%@` and `%1$@` are a count, grouped for the reader's locale;
`%2$@` is the day and time the send stopped.

*`zotero.status.check` · 08-Reading-Research-Collections.md:3574*

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.checkingStatus | lines: 708–708 | key: zotero.status.check -->

Checking what reached Zotero…

<!-- END SOURCE: zotero.status.check -->

##### Finishing a Zotero send that stopped part-way (#1923) › The collection's send row — a send to finish

*`export.zotero.finish` · 08-Reading-Research-Collections.md:3582*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroSendRow | lines: 276–277 | key: export.zotero.finish | shared: iOS+macOS (single edit point) -->

Finish Sending to Zotero Library

<!-- END SOURCE: export.zotero.finish -->

##### Finishing a Zotero send that stopped part-way (#1923) › The row's caption — when Zotero confirmed none of the documents

*`export.zotero.stopped.none %@` · 08-Reading-Research-Collections.md:3591*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1098–1099 | key: export.zotero.stopped.none %@ | shared: iOS+macOS (single edit point) -->

A send on %@ stopped before Zotero confirmed any of its documents.

*(Interpolated with the day and time the send stopped.)*

<!-- END SOURCE: export.zotero.stopped.none %@ -->

##### Finishing a Zotero send that stopped part-way (#1923) › The row's caption — one document reached Zotero

*`export.zotero.stopped.one` · 08-Reading-Research-Collections.md:3601*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1103–1104 | key: export.zotero.stopped.one | shared: iOS+macOS (single edit point) -->

%1$@ document reached Zotero on %2$@, before the send stopped.

<!-- END SOURCE: export.zotero.stopped.one -->

##### Finishing a Zotero send that stopped part-way (#1923) › The row's caption — two or more documents reached Zotero

*`export.zotero.stopped.many` · 08-Reading-Research-Collections.md:3608*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1105–1106 | key: export.zotero.stopped.many | shared: iOS+macOS (single edit point) -->

%1$@ documents reached Zotero on %2$@, before the send stopped.

<!-- END SOURCE: export.zotero.stopped.many -->

##### Finishing a Zotero send that stopped part-way (#1923) › The row's caption — what Finish Sending does

*`export.zotero.finish.caption` · 08-Reading-Research-Collections.md:3616*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1110–1111 | key: export.zotero.finish.caption | shared: iOS+macOS (single edit point) -->

Finish Sending sends the rest into the same Zotero collection, and nothing twice.

<!-- END SOURCE: export.zotero.finish.caption -->

##### Finishing a Zotero send that stopped part-way (#1923) › The result of a finish — one document removed from the collection since

*`export.zotero.result.leftInLibrary.one` · 08-Reading-Research-Collections.md:3625*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroResultMessage | lines: 1139–1140 | key: export.zotero.result.leftInLibrary.one | shared: iOS+macOS (single edit point) -->

%@ document removed from this collection since the send stopped stays in your Zotero library.

<!-- END SOURCE: export.zotero.result.leftInLibrary.one -->

##### Finishing a Zotero send that stopped part-way (#1923) › The result of a finish — two or more documents removed since

*`export.zotero.result.leftInLibrary.many` · 08-Reading-Research-Collections.md:3632*

<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroResultMessage | lines: 1141–1142 | key: export.zotero.result.leftInLibrary.many | shared: iOS+macOS (single edit point) -->

%@ documents removed from this collection since the send stopped stay in your Zotero library.

<!-- END SOURCE: export.zotero.result.leftInLibrary.many -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's Share menu — a send to finish (iPhone and iPad)

*`document.share.finishZoteroLibrary` · 08-Reading-Research-Collections.md:3640*

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu.body | lines: 2433–2434 | key: document.share.finishZoteroLibrary | shared: iOS only -->

Finish Sending to Zotero Library…

<!-- END SOURCE: document.share.finishZoteroLibrary -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's Share popover — a send to finish (Mac)

*`document.share.finishZoteroLibrary.mac` · 08-Reading-Research-Collections.md:3648*

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | DocumentSharePopover.body | lines: 1552–1553 | key: document.share.finishZoteroLibrary.mac | shared: macOS only -->

Finish Sending to Zotero Library

<!-- END SOURCE: document.share.finishZoteroLibrary.mac -->

##### Finishing a Zotero send that stopped part-way (#1923) › The stop's alert — its button

*`document.share.zotero.finishButton` · 08-Reading-Research-Collections.md:3656*

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu.body | lines: 2501–2501 | key: document.share.zotero.finishButton | shared: iOS+macOS (the same key in DocumentView.swift for iPhone and iPad and SupportingViews.swift for the Mac — edit both) -->

Finish Sending

<!-- END SOURCE: document.share.zotero.finishButton -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's stopped send — its notes did not all arrive

*`document.share.zotero.stopped.notes` · 08-Reading-Research-Collections.md:3665*

<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.documentStopSentence | lines: 33–34 | key: document.share.zotero.stopped.notes | shared: iOS+macOS (single edit point) -->

The document is in your Zotero library, but not all of its notes are. Finish Sending adds the rest, and nothing twice.

<!-- END SOURCE: document.share.zotero.stopped.notes -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's stopped send — the document itself may not have arrived

*`document.share.zotero.stopped.item` · 08-Reading-Research-Collections.md:3673*

<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.documentStopSentence | lines: 36–37 | key: document.share.zotero.stopped.item | shared: iOS+macOS (single edit point) -->

The document may not have reached your Zotero library. Finish Sending checks, and adds what did not arrive, nothing twice.

<!-- END SOURCE: document.share.zotero.stopped.item -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's finish that added notes alone — one note

*`document.share.zotero.result.notes.one` · 08-Reading-Research-Collections.md:3682*

<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.notesOnlyMessage(_:) | lines: 46–47 | key: document.share.zotero.result.notes.one | shared: iOS+macOS (single edit point) -->

Added %@ note to Zotero.

<!-- END SOURCE: document.share.zotero.result.notes.one -->

##### Finishing a Zotero send that stopped part-way (#1923) › A document's finish that added notes alone — two or more notes

*`document.share.zotero.result.notes.many` · 08-Reading-Research-Collections.md:3689*

<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.notesOnlyMessage(_:) | lines: 48–49 | key: document.share.zotero.result.notes.many | shared: iOS+macOS (single edit point) -->

Added %@ notes to Zotero.

<!-- END SOURCE: document.share.zotero.result.notes.many -->

##### Where an export says what it drew on › provenance.collection.compilersLines — a collection's own sentence for its compiler's lines (L58)

*`provenance.collection.compilersLines` · 08-Reading-Research-Collections.md:3859*

<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.compilersLinesSentence | lines: 95–96 | key: provenance.collection.compilersLines | shared: iOS+macOS (single edit point) -->

Titles, date lines and headnotes set by the collection's author are distinguished from the volumes’ text: a title and the date line under it stand above the words “As published:”, and a headnote names its writer.

<!-- END SOURCE: provenance.collection.compilersLines -->

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations › Best guess — this volume prints no document \(…)

*`citation.match.numberNotPrinted` · 08-Reading-Research-Collections.md:4422*

<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.numberNotPrinted | lines: 1436–1437 | key: citation.match.numberNotPrinted -->

this volume prints no document \(number)

<!-- END SOURCE: citation.match.numberNotPrinted -->

##### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations › This volume prints no document with the citation’s number and letter…

*`citation.match.numberNotPrintedNote` · 08-Reading-Research-Collections.md:4431*

<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.numberNotPrintedNote | lines: 1442–1443 | key: citation.match.numberNotPrintedNote -->

This volume prints no document with the citation’s number and letter, so this is the document with that number alone, which may not be the one cited. Check the citation before relying on it.

<!-- END SOURCE: citation.match.numberNotPrintedNote -->

##### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations › Browse — You followed a link to page %@ of this volume. No document or section that the app can open…

*`browser.volume.followedPage.unopened %@` · 08-Reading-Research-Collections.md:4598*

<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 449–450 | key: browser.volume.followedPage.unopened %@ | shared: iOS and macOS (one text, above the contents of a downloaded volume's page in Browse on iPhone and iPad and in the Corpus Browser on the Mac) -->

You followed a link to page %@ of this volume. No document or section that the app can open is printed on that page, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unopened %@ -->

*Shown when a link to a printed page of a volume that is on the device opened the volume's page, because nothing in the volume that the app can open is printed on that page (#2075, index version 77): a page the volume does not print, or a blank page between its parts. Until version 1.1's second index such a link did nothing. A page that a document or a section is printed on opens it instead. `%@` is the page as the link names it, in Roman numerals for a page of the front matter (`XIV`). The line must not say the volume is not downloaded: it is.*

##### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations › Browse — You followed a link to a page of this volume. No document or section that the app can open…

*`browser.volume.followedPage.unopened.noPage` · 08-Reading-Research-Collections.md:4607*

<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 453–454 | key: browser.volume.followedPage.unopened.noPage | shared: iOS and macOS (one text, where the one above shows) -->

You followed a link to a page of this volume. No document or section that the app can open is printed on that page, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unopened.noPage -->

*The same line for a link that names its page by the page's own identifier rather than by a number, which only a plate does (a chart, a map, a photograph): shown when the volume prints no such page (#2075).*

##### 18.12 Collections, Zotero and the trip packet › See also — Under each document, the documents it cites that are also…

*`composition.seeAlso.subtitle` · 08-Reading-Research-Collections.md:4909*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.body | lines: 641–642 | key: composition.seeAlso.subtitle -->

Under each document, the documents it cites that are also part of this collection.

<!-- END SOURCE: composition.seeAlso.subtitle -->

##### 18.12 Collections, Zotero and the trip packet › Wording — Your own words for the labels an export prints…

*`composition.wording.subtitle` · 08-Reading-Research-Collections.md:4916*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.body | lines: 1426–1427 | key: composition.wording.subtitle -->

Your own words for the labels an export prints. A word left empty prints the app’s default.

<!-- END SOURCE: composition.wording.subtitle -->

##### 18.12 Collections, Zotero and the trip packet › The page — its section in Collection settings (L48)

*4 keys, `composition.page.numbersInWord` to `composition.group.page.footer` · 08-Reading-Research-Collections.md:4924*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionPageRows.body | lines: 1490–1503 | keys: composition.page.numbersInWord, composition.page.numbersInWord.subtitle, composition.group.page, composition.group.page.footer | shared: iOS+macOS (single edit point) -->

**The switch:** Page numbers in Word

**Under it:** At the foot of each page of the Word file. A PDF numbers its pages whatever this says.

**The section's header:** Page

**The section's footer:** Paper size, Letter or A4, is chosen when you export a PDF or a Word file, and kept on this device for every collection.

<!-- END SOURCE: composition.page -->

##### 18.12 Collections, Zotero and the trip packet › The page — Between documents, its choices and the line under it (L48)

*7 keys, `collection.page.break.newPage` to `collection.page.break.runOn.sentence` · 08-Reading-Research-Collections.md:4938*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentBreak | lines: 953–982 | keys: collection.page.break.newPage, collection.page.break.runOn, collection.page.break.formatDefault, collection.page.break.label, collection.page.break.formatDefault.sentence, collection.page.break.newPage.sentence, collection.page.break.runOn.sentence | shared: iOS+macOS (single edit point) -->

**The control:** Between documents

**Its choices:** Each format’s own / A new page for each / Run on

**The line under it, with *Each format’s own*:** A PDF starts each document on a new page, a printed web page starts a new page after each document’s text, and a Word file runs on.

**With *A new page for each*:** Each document starts on a new page, in a PDF, a printed web page and a Word file.

**With *Run on*:** Each document follows the one before it on the page, in a PDF, a printed web page and a Word file.

<!-- END SOURCE: collection.page.break -->

##### 18.12 Collections, Zotero and the trip packet › Analysis & apparatus — the Note on the Text would say something (L58)

*`composition.noteOnTheText.line` · 08-Reading-Research-Collections.md:4954*

<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.noteOnTheTextLine(onAdd:) | lines: 1247–1248 | key: composition.noteOnTheText.line | shared: iOS+macOS (single edit point) -->

This collection’s export adds your own changes to what FRUS volumes printed: it adds your titles or headnotes, or leaves something out. A Note on the Text would say so.

<!-- END SOURCE: composition.noteOnTheText.line -->

##### 18.12 Collections, Zotero and the trip packet › Field caption — Prints under your title, above the words As published…

*`collection.inspector.dateLine.caption` · 08-Reading-Research-Collections.md:5230*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.dateLineField | lines: 461–462 | key: collection.inspector.dateLine.caption -->

Prints under your title, above the words As published: and the volume’s own heading and dateline.

<!-- END SOURCE: collection.inspector.dateLine.caption -->

##### 18.12 Collections, Zotero and the trip packet › Field caption — Not printed: a date line prints only under a title of yours…

*`collection.inspector.dateLine.withoutTitle` · 08-Reading-Research-Collections.md:5237*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.dateLineField | lines: 463–464 | key: collection.inspector.dateLine.withoutTitle -->

Not printed: a date line that you set prints only under a title of yours. Give the document a title to print it.

<!-- END SOURCE: collection.inspector.dateLine.withoutTitle -->

##### 18.12 Collections, Zotero and the trip packet › VoiceOver label — Open in Reader

*`collection.entry.openInApp.accessibility` · 08-Reading-Research-Collections.md:5511*

<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | MacEntryRow.body | lines: 2250–2251 | key: collection.entry.openInApp.accessibility | shared: macOS only -->

*The name of a document row's book, which opens the document in the reader (L92; the owner's "Distinct icons", answer 149).*

Open in Reader

<!-- END SOURCE: collection.entry.openInApp.accessibility -->

##### 18.12 Collections, Zotero and the trip packet › VoiceOver label — Open on history.state.gov

*`collection.entry.openExternal.accessibility` · 08-Reading-Research-Collections.md:5520*

<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | MacEntryRow.body | lines: 2267–2268 | key: collection.entry.openExternal.accessibility | shared: macOS only -->

*The name of a document row's globe, which opens the document on history.state.gov in the browser (L92; answer 149).*

Open on history.state.gov

<!-- END SOURCE: collection.entry.openExternal.accessibility -->

### 09 Settings & app-wide messages — new

#### 6. Settings, Tips & Collections

##### iCloud Sync, Settings Sync & Privacy › The Privacy Policy's iCloud paragraph — what turning iCloud off for the app does (a document's, not app copy)

*`privacy-policy.icloud.turned-off (a document's sentences, not a localization key)` · 09-Settings-and-App.md:45*

<!-- SOURCE: Docs/Privacy-Policy.md | ## iCloud, its first paragraph | lines: 36 | key: privacy-policy.icloud.turned-off (a document's sentences, not a localization key) -->

If you turn off iCloud for FRUS Explorer in your device's iCloud settings, your research is removed from that device. What has reached iCloud stays there and on your other devices, and returns when you turn iCloud on for the app on that device again. What you add while iCloud is off stays on the device, and syncs when you turn it on.

<!-- END SOURCE: privacy-policy.icloud.turned-off -->

*Answered 2026-11-29: "Say what it does", the session's draft word for word, "Now, before 1.1" (the owner's answers 60 and 61 of the day). These sentences replaced "To keep your research on one device, turn off iCloud for FRUS Explorer in your device's iCloud settings.", which the iCloud-off check found said the opposite of what the switch does: turning it off removed the research from the device (`Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md` §7). Not tried: a change made offline that had not reached iCloud when the switch went off, which by the log would be lost. The live page changes when the owner publishes it.*

##### Data & Recovery (System) › Import from JSON — a collection’s citation style

*`settings.import.field.collectionCitationStyle` · 09-Settings-and-App.md:708*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 514–515 | key: settings.import.field.collectionCitationStyle | shared: iOS+macOS (single edit point) -->

a collection’s citation style

<!-- END SOURCE: settings.import.field.collectionCitationStyle -->

##### Data & Recovery (System) › Import from JSON — which line leads a collection’s documents

*`settings.import.field.collectionOpening` · 09-Settings-and-App.md:715*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 517–518 | key: settings.import.field.collectionOpening | shared: iOS+macOS (single edit point) -->

which line leads a collection’s documents

<!-- END SOURCE: settings.import.field.collectionOpening -->

##### Data & Recovery (System) › Import from JSON — a collection’s own words for its labels

*`settings.import.field.collectionWording` · 09-Settings-and-App.md:722*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 520–521 | key: settings.import.field.collectionWording | shared: iOS+macOS (single edit point) -->

a collection’s own words for its labels

<!-- END SOURCE: settings.import.field.collectionWording -->

##### Data & Recovery (System) › Import from JSON — a collection’s See also setting

*`settings.import.field.collectionSeeAlso` · 09-Settings-and-App.md:729*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 523–524 | key: settings.import.field.collectionSeeAlso | shared: iOS+macOS (single edit point) -->

a collection’s See also setting

<!-- END SOURCE: settings.import.field.collectionSeeAlso -->

##### Data & Recovery (System) › Import from JSON — a document’s date line in a collection

*`settings.import.field.entryDateLine` · 09-Settings-and-App.md:736*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 526–527 | key: settings.import.field.entryDateLine | shared: iOS+macOS (single edit point) -->

a document’s date line in a collection

<!-- END SOURCE: settings.import.field.entryDateLine -->

##### Data & Recovery (System) › Import from JSON — a section’s headnote setting

*`settings.import.field.sectionHeadnoteDefault` · 09-Settings-and-App.md:743*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 529–530 | key: settings.import.field.sectionHeadnoteDefault | shared: iOS+macOS (single edit point) -->

a section’s headnote setting

<!-- END SOURCE: settings.import.field.sectionHeadnoteDefault -->

##### Data & Recovery (System) › Import from JSON — who wrote a headnote

*`settings.import.field.headnoteWriter` · 09-Settings-and-App.md:750*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 532–533 | key: settings.import.field.headnoteWriter | shared: iOS+macOS (single edit point) -->

who wrote a headnote

<!-- END SOURCE: settings.import.field.headnoteWriter -->

##### Data & Recovery (System) › Import from JSON — where a collection’s exports break the page between documents (L48)

*`settings.import.field.collectionDocumentBreak` · 09-Settings-and-App.md:757*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 536–536 | key: settings.import.field.collectionDocumentBreak | shared: iOS+macOS (single edit point) -->

where a collection’s exports break the page between documents

<!-- END SOURCE: settings.import.field.collectionDocumentBreak -->

##### Data & Recovery (System) › Import from JSON — whether a collection’s Word file numbers its pages (L48)

*`settings.import.field.collectionWordPageNumbers` · 09-Settings-and-App.md:764*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 539–539 | key: settings.import.field.collectionWordPageNumbers | shared: iOS+macOS (single edit point) -->

whether a collection’s Word file numbers its pages

<!-- END SOURCE: settings.import.field.collectionWordPageNumbers -->

##### Data & Recovery (System) › Import from JSON — Collection Templates

*`settings.import.type.collectionTemplate` · 09-Settings-and-App.md:1059*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 696–696 | key: settings.import.type.collectionTemplate | shared: iOS+macOS (single edit point) -->

Collection Templates

<!-- END SOURCE: settings.import.type.collectionTemplate -->

#### 18. Prose this file had never carried (build-48 sweep) — the parts about this area

##### 18.13 Settings › None of this corpus’s documents are in a downloaded volume.…

*`bg.summarizer.blocked.workingCorpusNotDownloaded` · 09-Settings-and-App.md:2358*

<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | BatchRunBlocker.reason | lines: 126–127 | key: bg.summarizer.blocked.workingCorpusNotDownloaded -->

None of this corpus’s documents are in a downloaded volume. Summarization requires the volume text, so download at least one of its volumes to proceed.

<!-- END SOURCE: bg.summarizer.blocked.workingCorpusNotDownloaded -->

##### 18.13 Settings › The run's form, a working corpus — none saved yet (L65)

*`bg.summarizer.scope.workingCorpus.empty` · 09-Settings-and-App.md:2365*

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | corpusPicker | lines: 336–337 | key: bg.summarizer.scope.workingCorpus.empty -->

No working corpora yet. Save one from Search’s results with “Save as Working Corpus” first.

<!-- END SOURCE: bg.summarizer.scope.workingCorpus.empty -->

##### 18.13 Settings › The run's form, a working corpus with no document in a downloaded volume (L65)

*`bg.summarizer.scope.workingCorpus.noneDownloaded` · 09-Settings-and-App.md:2372*

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | corpusPicker | lines: 363–364 | key: bg.summarizer.scope.workingCorpus.noneDownloaded -->

None of this corpus’s documents are in a downloaded volume. Summarization requires the volume text, so download at least one of its volumes to proceed.

<!-- END SOURCE: bg.summarizer.scope.workingCorpus.noneDownloaded -->

---

## Part 3 — Gone from the app (12)

*For the record only: none of these strings is in the app, so editing them here has no effect.*

*All twelve are the template chips the iPhone drew, a short name over a tag for each template (L25, decision 139). L44 removed them: the iPhone now draws step 1’s templates as rows, as the Amendment-Log’s L44 entry says. The cards’ names and lines are in Part 1, under 08.*

### 08 Reading, Research & Collections — gone

#### 6. Settings, Tips & Collections (continued)

##### Collections — the six templates (L25, decision 139) › Printed

*`collection.preset.fullTextAsPrinted.short` · removed from 08-Reading-Research-Collections.md*

> Printed

##### Collections — the six templates (L25, decision 139) › full text

*`collection.preset.fullTextAsPrinted.tag` · removed from 08-Reading-Research-Collections.md*

> full text

##### Collections — the six templates (L25, decision 139) › Annotated

*`collection.preset.fullTextWithAnnotations.short` · removed from 08-Reading-Research-Collections.md*

> Annotated

##### Collections — the six templates (L25, decision 139) › full text

*`collection.preset.fullTextWithAnnotations.tag` · removed from 08-Reading-Research-Collections.md*

> full text

##### Collections — the six templates (L25, decision 139) › Summaries

*`collection.preset.summariesWithOverview.short` · removed from 08-Reading-Research-Collections.md*

> Summaries

##### Collections — the six templates (L25, decision 139) › AI

*`collection.preset.summariesWithOverview.tag` · removed from 08-Reading-Research-Collections.md*

> AI

##### Collections — the six templates (L25, decision 139) › Noted

*`collection.preset.citationsWithNotes.short` · removed from 08-Reading-Research-Collections.md*

> Noted

##### Collections — the six templates (L25, decision 139) › citations

*`collection.preset.citationsWithNotes.tag` · removed from 08-Reading-Research-Collections.md*

> citations

##### Collections — the six templates (L25, decision 139) › Archival

*`collection.preset.citationsWithArchivalSources.short` · removed from 08-Reading-Research-Collections.md*

> Archival

##### Collections — the six templates (L25, decision 139) › citations

*`collection.preset.citationsWithArchivalSources.tag` · removed from 08-Reading-Research-Collections.md*

> citations

##### Collections — the six templates (L25, decision 139) › Everything

*`collection.preset.everythingIncluded.short` · removed from 08-Reading-Research-Collections.md*

> Everything

##### Collections — the six templates (L25, decision 139) › all on

*`collection.preset.everythingIncluded.tag` · removed from 08-Reading-Research-Collections.md*

> all on
