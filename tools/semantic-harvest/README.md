# Semantic harvest runbook — LM Studio, owner-run

You run the model passes; Claude runs everything deterministic downstream. This file is the
complete recipe. The plan and cost model behind it: `Planning/M2-Semantic-Pipeline-Ride-Along.md`
(§6 documents this execution route).

The whole harvest is **two files** carried to the Studio — this script and `manifest.json` —
plus a copy of the volumes folder. Python needs no packages: the script is stdlib-only and runs
on the macOS-bundled `python3`.

---

## Phase 0 — one-time setup on the Mac Studio (~15 min)

1. **Install LM Studio** (lmstudio.ai), open it once, and in Settings enable the **Developer**
   options so the local server tab appears. Optionally enable the `lms` CLI when prompted.
2. **Download the spike models** — paste each Hugging Face repo name below into LM Studio's
   in-app search (it searches HF directly; confirm each shows the *Embedding* tag). Download
   the **F16 or Q8_0** file where offered; do not use Q4 for embeddings. The one exception is
   a **QAT** release: quantization-aware trained, so its quantized file *is* the intended
   artifact.
   - `lmstudio-community/embeddinggemma-300m-qat-GGUF` *(primary candidate; QAT release —
     its Q4_0 is the intended file. Header verified 2026-08-10: `add_eos_token=true`; the
     SEP warning it logs on every embed request is SPURIOUS — see Field notes)*
   - `nomic-ai/nomic-embed-text-v1.5-GGUF` — **trap, measured 2026-08-10:** LM Studio ships
     its own bundled Q4_K_M nomic under `~/.lmstudio/.internal/bundled-models/`, and the
     in-app search will surface it instead of downloading, which is how the first Studio
     spike silently ran on the forbidden quant. Verify a file actually appears under
     `~/.lmstudio/models/nomic-ai/`; with both copies present the server disambiguates the
     ids as `...@q8_0` / `...@q4_k_m` — harvest with `@q8_0`.
   - `CompendiumLabs/bge-small-en-v1.5-gguf` *(control)*
   - `fisher046/snowflake-arctic-embed-l-v2.0-Q8_0-GGUF` — note this is arctic-embed
     **l-v2.0** (~568 M params, still Apache-2.0), not the 109 M `m-v1.5` the plan's cost
     tables price. Measured on the M1 Max Studio: ~6.8 k tokens/s -> a **~15–16 h full run**
     if it wins the gates. Header verified clean (`add_eos_token=true` with eos == sep, so
     the SEP warning structurally cannot fire on it).
3. **Copy the inputs over** (AirDrop or an SSD):
   - `Development/frus/volumes/` → `~/frus-volumes` on the Studio (3.34 GB)
   - this folder's `harvest_embeddings.py` + a copy of
     `FRUSExplorer/Resources/manifest.json` → anywhere, e.g. `~/semantic-harvest/`
4. **Check python3**: run `python3 --version` in Terminal. If macOS offers to install the
   Command Line Tools, accept and wait — that is the only install.

## Phase 1 — the V-0 spike (Studio only, ~15–60 min per model)

Run once per model, on the Studio. (Owner decision 2026-08-10: the spike does NOT run on the
Air — Phase 1 completed Studio-only, so the plan's Air-side question, whether the M5's
accelerators engage for encoder inference, deliberately stays unmeasured until some later
pass actually needs the Air. The printed tokens/s replaces the plan's Studio-side hardware
guesses.)

1. In LM Studio, load ONE model at a time (server tab → load; set **context length 2048**;
   confirm the *embedding* tag). Start the server (default port 1234). Pass `MODEL=`
   explicitly on every run: with several embedding models downloaded every id contains
   "embed", so the harvester's auto-pick always refuses. Copy ids exactly from
   `curl -s localhost:1234/v1/models` — the harvester exits on an id the server does not
   list, because LM Studio routes an unknown id to whatever model is loaded, which "works"
   while writing a fictional model into every head.json (measured: a literal placeholder
   string embedded a full spike). bge caveat, also measured: its architectural max is
   **512 tokens** and the ~800-token chunks are REFUSED, so run the control with
   `CHUNK_CHARS=1800 OVERLAP_CHARS=270` (~433 tokens, same 15% overlap) — the re-chunk is
   pinned in that store's run-manifest and is a caveat on the comparison, not a bug.
2. In Terminal:

   ```
   cd ~/semantic-harvest
   SPIKE=1 MODEL="<id from /v1/models>" MODEL_FILE="/path/to/the/loaded.gguf" \
     OUT_DIR=~/frus-semantic-raw-spike-<model> python3 harvest_embeddings.py
   ```

   `MODEL_FILE` pins the GGUF's SHA-256 into provenance (My Models → reveal in Finder →
   drag the file into Terminal). The harvester validates the path at startup precisely
   because it is consumed at the END of the run — a typo there once cost a finished spike
   its manifest and checksums.

   Two of the four carry a documented **document-side prompt**. The prefix is part of the
   vector contract and is recorded in provenance (`run-manifest.json`'s `prefix`), so whichever
   choice embeds the spike must also embed the full run:
   - **nomic** (required): `PREFIX="search_document: "`
   - **embeddinggemma** (per its model card's retrieval-document prompt; trailing space
     included): `PREFIX="title: none | text: "` — verify the string against the model card at
     spike time before relying on it.
   bge-small and arctic embed documents bare (their prefixes are query-side only).
3. Note the closing line (`~N tokens/s`). Eject the model, load the next, repeat with a fresh
   `OUT_DIR`.

Spike output per model is ~40 MB. Keying nothing, deciding nothing — this measures.

## Phase 2 — send Claude the spike

Bring the Studio's `frus-semantic-raw-spike-*` folders (five of them — see Field notes) to
the Air and tell Claude the paths. Claude then: validates the stores, runs the weak-positive gate (cross-reference
neighbors, MRR@10 per model per era) against the live index, stages the blind-panel CSV for you,
and computes the quantization ladder — the V-0 verdict comes back as numbers, and the full-run
model is chosen from them, not from leaderboards.

**Executed 2026-08-10** by `spike_gates.py` (the Air-side analysis half — needs numpy,
unlike the Studio scripts). Verdict and all numbers:
`Planning/semantic-spike/V0-Spike-Verdict.md`; machine copy `spike-gates.json` beside it.
Headlines: gemma leads the weak-positive gate on every statistic in both measurable eras
(frus1861 has **zero** cross-ref edges — the blind panel is the only pre-1900 gate);
int8 + Hamming-rerank are measured-free while the 768→256 Matryoshka cut costs 23% of
gemma's exact top-10 (512 halves that at double the Tier-2 budget); the accidental
Q4_K_M nomic agrees with its Q8_0 twin on only 82% of rank-1 neighbors — the no-Q4 rule,
measured. **Owner's move before Phase 3:** grade all 100 rows of
`Planning/semantic-spike/blind-panel.csv` (good / moderate / garbage — *would a historian
want this?*) **before** opening `blind-panel-key.csv`, which would unblind you; and read
the Gemma licence (binds V-5 weight-bundling only, not the harvest).

## Phase 3 — the full harvest (overnight)

**The family the app ships is EmbeddingGemma 2's** (`embeddinggemma-2-Q8_0`), since B4 (2026-10-15,
#1659), and these are its settings. The script's defaults are still the 300m's, the family before
it, so every path and setting is named. Serve the model with `llama-server` at llama.cpp `a0e6dc73`
(`a0e6dc7384edb8f5d927155e1d26c10b4a310e6d`), the build B2 used (Field notes, 2026-10-14):

```
~/Development/llama.cpp-eg2/build/bin/llama-server \
  -m ~/Development/models/embeddinggemma-2/embeddinggemma-2-Q8_0.gguf --alias embeddinggemma-2-Q8_0 \
  --embeddings --port 8089 -ngl 99 -np 4 -c 16384 -b 4096 -ub 4096
```

Then, once `curl -sf http://127.0.0.1:8089/health` answers, the full command from the repository's
root — every env var matters:

```
LMSTUDIO_URL=http://127.0.0.1:8089 MODEL=embeddinggemma-2-Q8_0 \
  MODEL_FILE=~/Development/models/embeddinggemma-2/embeddinggemma-2-Q8_0.gguf \
  PREFIX="title: none | text: " OUT_DIR=~/frus-semantic-raw-embeddinggemma-2 \
  VOLUMES_DIR=<the corpus>/volumes MANIFEST=<its manifest.json> PYTHONUNBUFFERED=1 \
  caffeinate -i python3 tools/semantic-harvest/harvest_embeddings.py 2>&1 | tee harvest.log
```

The GGUF must be the file whose SHA-256 is
`2188ac1deca4b77dffefd603c2776a9d76d9d74ec01841392982ebb840b09135`: the harvester hashes it and
refuses a different one where the store already holds a volume. A run that adds volumes to the
shipped store has more around it, the manifest diffed before and after:
`Planning/New-Volume-Release-Plan.md` §4.2.

- **`PREFIX` is not optional.** The spike embedded every chunk under
  `title: none | text: ` (trailing space included) and the Phase 2 gates validated THAT
  configuration; a run without it produces vectors from a different contract and no error.
  The same goes for a resume: re-run the exact same command line (`tee -a` to keep the
  earlier log). **Since R-2 the harvester enforces this**: on a resume it compares `MODEL`,
  the GGUF's SHA-256, `PREFIX`, `CHUNK_CHARS` and `OVERLAP_CHARS` against the store's
  `run-manifest.json` and exits non-zero on any difference, naming the field — because a
  resumed volume would otherwise embed under this invocation's env, the manifest would be
  rewritten for the WHOLE store, and the pack would carry a new provenance digest costing every
  device a 162 MB shard re-fetch. `ALLOW_CONTRACT_CHANGE=1` overrides, loudly, for a genuinely
  new family in an old directory. Every `head.json` written since R-2 also records the
  contract, so the packer checks it per volume; the 552 heads from the first harvest predate
  this and are trusted as before. **A run is a resume whenever the store holds a complete
  volume**, whichever volumes `VOLUMES` names: until L142 (#2266) the check counted only the
  volumes asked for, so a run that named just a new volume skipped it, embedded under the
  forgotten prompt and rewrote the store's manifest. `python3 selftest_harvest_contract.py` pins
  all of it.
- **`MODEL_FILE` is not optional this time**: the spike captured a GGUF SHA only for
  nomic-q8; the full run's provenance must not repeat that gap.
- Copy the model id exactly from `curl -s http://127.0.0.1:8089/v1/models` — the harvester
  refuses unlisted ids by design. `--alias` sets it.
- **Budget 13 hours on the M5 Air:** EmbeddingGemma 2's full run took 12.64 hours of embedding
  there (Field notes, 2026-10-14 to 15), and the ETA on each progress line runs short in the
  first hours. There is no SEP warning under `llama-server`.

- `caffeinate -i` keeps the Mac awake; closing the Terminal window kills the run, so leave it
  open (or prefix with `nohup` and background it: `PYTHONUNBUFFERED=1` is what keeps such a log
  current).
- **Interruptions are fine.** Re-running the same command skips every completed volume and redoes
  only the one that was in flight.
- If a batch fails repeatedly the script stops with the error — usually the server unloaded the
  model or the Mac slept. Fix, re-run, it resumes.

**The 300m, before B4.** The owner's decision of 2026-08-10 made the first full run gemma
(`text-embedding-embeddinggemma-300m-qat`), on the Phase 2 numbers, served by LM Studio on the
Studio (context 2048, server running) and run from `~/semantic-harvest`:

```
cd ~/semantic-harvest
MODEL="text-embedding-embeddinggemma-300m-qat" \
MODEL_FILE="/path/to/the/loaded/embeddinggemma...q4_0.gguf" \
PREFIX="title: none | text: " \
caffeinate -i python3 harvest_embeddings.py 2>&1 | tee harvest.log
```

It was extrapolated at ~6.1 h on the Studio, wrote ~2 GB to `~/frus-semantic-raw`, and LM
Studio's log showed the SEP warning on every batch, known-spurious on the QAT gemma (see Field
notes).

## Phase 4 — transfer Studio → Air

> **When you pack** (Phase 5 / `SemanticVectorsGenerator`), pass
> `EXPECT_DIGEST=89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101` — the
> shipped family's provenance digest, from `semantic-vectors-index.json`: EmbeddingGemma 2's,
> since B4 (the 300m's, before it, was `a726ca606bdf4d1984ba7cfda4d5605c2e9dc1a8320654a1b5742e06aa6e3a64`).
> The packer refuses to write anything under a different digest. It is the independent check, at
> the pack, of the same contract the harvester guards, and it also catches a store transferred
> from the wrong run, which the harvester cannot see. Unset it only when a new family is intended.

A store harvested on the Air, as EmbeddingGemma 2's was, needs no transfer.


Either:

- **SSD / AirDrop**: copy `~/frus-semantic-raw` (≈2 GB) to the Air at
  `~/Development/frus-semantic-raw`, **or**
- **rsync over the network**: on the Air enable System Settings → Sharing → **Remote Login**,
  then on the Studio:

  ```
  rsync -av --progress ~/frus-semantic-raw/ jbotts@<air-name>.local:Development/frus-semantic-raw/
  ```

Then verify on the Air — this is the step that makes the transfer trustworthy:

```
cd ~/Development/frus-semantic-raw && shasum -a 256 -c SHA256SUMS
```

Every line must say `OK`. Also bring `harvest.log`.

## Phase 5 — hand off

Tell Claude: *"the raw store is at ~/Development/frus-semantic-raw, checksums verified"*. From
there Claude owns: store validation, deterministic pooling to document vectors, L2/Matryoshka
truncation, quantization, the `SemanticVectorsGenerator` packer with artifact tests, and the
scoring gates. A pooling-rule change never costs you a re-run — the store keeps chunk vectors
precisely so the deterministic side can be redone freely.

**Executed 2026-08-12** (store at `~/frus-semantic-raw` on the Studio): validation clean at
every grain, and the V-0 gates re-ran at corpus scale — Gate A over 70,469 queries against
all 314k candidates, the quantization ladder + a RERANK_POOL sweep, and the neighbor-structure
questions the spike deferred. Verdict and every number:
`Planning/semantic-spike/Phase3-Store-Assessment.md` + `corpus-gates.json`; the analysis
scripts live in `corpus-gates/` beside this file.

**The packer landed the same day** — `swift run -c release SemanticVectorsGenerator` (CLAUDE.md
carries the full entry) reads this store and writes the bundled index + binary and the 552
downloadable `.vec` shards, deterministically and with the harvest's provenance carried through.
Two things it needs from a future harvest, both learned here: set `MODEL_FILE` (the packer refuses
a store whose `model_file_sha256` is not 64 hex — a shipped artifact must name its weights), and
keep the run in ONE invocation where practical, since `totals_this_run` describes the invocation
rather than the store. ~~What remains owner-side is unchanged: the licence read before V-5.~~ The
licence gate was resolved on 2026-08-28 and V-5 shipped in build 44, so nothing owner-side remains
here. The blind
panel is no longer a gate (owner decision 2026-08-12) and stays staged un-keyed as the fallback.

## What this store contains (the contract)

```
frus-semantic-raw/
  text/<vol>.jsonl.gz       # the R-0 layer: {"d": docId, "o": ordinal, "t": text} per document
  vectors/<vol>.bin         # float32-LE chunk vectors, meta order
  vectors/<vol>.meta.jsonl  # {"d","o","ci","c0","c1"} per chunk — pooling is derived from this
  vectors/<vol>.head.json   # done-marker: model, dim, counts, seconds (written last)
  runs.jsonl                # per-volume timing log (append-only across resumes)
  run-manifest.json         # provenance: model id + listing, GGUF SHA (if MODEL_FILE set),
                            # chunk/prefix/batch params, machine, script SHA, totals
  SHA256SUMS                # transfer integrity
```

To record the model file's SHA in provenance (worth doing for the full run): in LM Studio's
My Models list, reveal the GGUF in Finder, then run the harvest with
`MODEL_FILE="/path/to/model.gguf"`.

## Field notes — Studio spike, 2026-08-10

- **The gemma SEP warning is noise.** Every embed request against the QAT gemma logs "at
  least one last token … is not SEP / 'tokenizer.ggml.add_eos_token' should be set to
  'true'". The header already says true, the flag IS consumed (same-weights A/B via
  `gguf_eos_flag.py` set-false on a copy + `check_eos_effect.py` Mode 2: cosine ~0.98
  between flag states), and the warning fires identically under BOTH states — a BERT-era
  SEP check that a SEP-less Gemma vocabulary can never satisfy. Learned the hard way in
  the same session: llama.cpp reads the header at LOAD time, so a flipped file probed
  without ejecting and reloading returns cosine 1.000000 against the stale in-memory
  flag and looks exactly like "flag ignored".
- **Terminal-token sensitivity is real:** with-vs-without-EOS moves embeddinggemma's
  vectors to ~0.98 cosine — a larger effect than appending literal junk text (~0.994).
  A wrong header here would have been a genuine defect; it just was not wrong.
- **Header census** (`gguf_eos_flag.py show` over all four GGUFs): gemma true; arctic
  true with eos == sep, so the warning cannot fire on it; bge and nomic ABSENT — the
  BERT-family default framing applies, confirmed by the absence of warnings on their
  runs.
- **Throughputs, M1 Max Studio** (closing lines; per-volume detail in each store's
  `runs.jsonl`): bge ~24.1 k tok/s (re-chunked control), nomic Q4_K_M ~17.4 k, nomic
  Q8_0 ~19.2 k (the correct quant is also the faster one — K-quant dequantisation costs
  more than Q8_0), arctic ~6.8 k; gemma's is in its `run-manifest.json`. The small
  models are overhead-bound, not compute-bound — 33 M bge is nowhere near 4× faster
  than 137 M nomic.
- The Studio pass closed with **five stores**, not four: the accidental bundled-Q4_K_M
  nomic store was kept beside the Q8_0 re-run — same chunks, same prefix, one quant tier
  apart — as a free rung of the Phase 2 quantization ladder.

## Field notes — the Air, 2026-10-14 (EmbeddingGemma 2, stage 1)

The figures are in `Planning/semantic-vectors/EmbeddingGemma-2-Stage-1-2026-10-14.md`; these are
the parts a later run needs.

- **`llama-server` stands in for LM Studio with no change to the harvester.**
  `llama-server -m <gguf> --alias <id> --embeddings --port 8089 -ngl 99 -np 4 -c 16384 -b 4096 -ub 4096`
  serves `/v1/models` and `/v1/embeddings`. Run the harvester with
  `LMSTUDIO_URL=http://127.0.0.1:8089 MODEL=<id>`. `--alias` sets the id the harvester checks,
  and a port other than 1234 keeps it clear of a running LM Studio. Its vectors arrive unit-norm,
  as LM Studio's do. Slot counts of 1, 4 and 8 landed within 7.2% of each other, about the
  spread of one setting run twice (5%).
- **The Metal tensor path is read, then tested.** At llama.cpp `a0e6dc73` neither `llama-server`
  nor `llama-embedding` prints `has tensor` at any verbosity: ggml initialises the backends while
  the arguments are parsed, before the log sink is set up.
  `Planning/semantic-vectors/eg2-stage1-2026-10-14/metal_props.py` prints the device lines
  through a callback on `libggml-base`, and `GGML_METAL_TENSOR_DISABLE=1` on the server is the
  A/B. On the M5 Air the path halves the time for both EmbeddingGemma models.
- **LM Studio's engine 2.57.0 ran the 300m at 0.85–0.88× `llama-server`'s rate** on the same
  640 chunks, and 1.65–1.70× the rate with the tensor path disabled. Either route serves the
  harvester; `llama-server` is the faster, and the one that names its runtime commit.
- **No SEP warning** under the upstream runtime, for either EmbeddingGemma model.
- **A detached run needs `PYTHONUNBUFFERED=1`.** Under `nohup … > harvest.log` the progress
  lines and their ETA are block-buffered and the log stays empty for hours. `runs.jsonl` is
  written per volume either way.
- **`spike_compare.py`** sits beside `spike_gates.py` and reads stores through its loaders: the
  paired Gate A difference between two models with a bootstrap interval, Gate A at the 512
  shipping width, and the parity of one model's weights through two runtimes. Two models an MRR
  point apart over a few hundred spike queries are not told apart without it.
- **numpy's `RuntimeWarning`s in `matmul` are spurious here** (numpy 2.0.2 on Accelerate): every
  vector was finite and unit-length, and the float32 similarities matched a float64 recomputation
  to 1.9×10⁻⁶. Check that before trusting a figure; do not silence it unread.

## Field notes — the Air, 2026-10-14 to 15 (EmbeddingGemma 2, stage 2)

The figures are in `Planning/semantic-vectors/EmbeddingGemma-2-Stage-2-2026-10-15.md`.

- **A full run on the Air took 12.64 hours of embedding**, where 25 minutes of sustained probe had
  predicted 8.6 to 9.1. The pace against the Studio's August seconds rose steadily from 1.70 in the
  first hour to 2.69 in the last, with no thermal warning in `pmset -g log`, and the battery drained
  on AC through the first two hours. Budget 13 hours, use an adapter that covers the load, and
  watch the hourly pace rather than the first hour's ETA.
- **Compare text layers, not character counts.** Five volumes' text differed from the shipped
  store's, two of them by the same number of characters, all from corpus edits made after the
  shipped store embedded them.
- **Two models over one corpus:** `corpus-gates/compare_corpus.py` pairs them at corpus scale, with
  a bootstrap over queries and one over citing volumes, by era and by citation split.

## Later phases

**The NER pass (R-1) now has its own runbook and harness in this folder:
`NER-RUNBOOK.md`, driven by `harvest_ner.py`** (stdlib-only like this one, verified by
`SELFTEST=1 python3 harvest_ner.py`). It imports this script's extractor rather than copying it,
and asserts per volume that it sees exactly the R-0 documents and text this one writes. **Point its
`TEXT_DIR` at this store's `text/`**: now Phase 3 has run, that check compares each volume against
the layer the vectors were actually computed from, which is what makes a mention offset and a chunk
span the same coordinate for R-2. With Phase 3 done there is no window conflict left.

The M2a ground-truth sample is **staged but un-keyed** (72 documents at `~/frus-m2a`), so nothing R-1 produces
may enter an artifact — the runbook's §0 and §6 carry that rule. The adversarial-review tier gets its harness after
detection counts and M2a precision exist. Note for planning: GLiNER and spaCy do not run in LM Studio — the
LM-Studio-native detection route is structured-output chat NER, which is priced sample-first. NER-RUNBOOK.md
§4.7–4.8.2 replaced §4.2's estimates with measurements: the shortlisted Qwen3 14 B prices a full sweep at ~18.4
days of Studio time (Qwen3 1.7 B is out on verbatim-copy discipline), against the `NLTagger` control's measured
~8 min. The control **is built** (`swift run -c release EarlyEraNERControl`), runs inside the repo, and needs
nothing from either runbook. The adversarial-review tier gets its harness after
detection counts and M2a precision exist. Note for planning: GLiNER and spaCy do not run in LM
Studio — the LM-Studio-native detection route is structured-output chat NER, which is priced
sample-first. NER-RUNBOOK.md §4.2 puts a full sweep at ~5–8 days for an 8B-class model on the
Studio but only 8–42 h for the 0.5–2 B band — schedulable, at the cost of the quality that was the
reason to prefer an LLM over NLTagger's ~1–2 h in the first place. The NLTagger control runs on the
Air inside the repo, needs nothing from either runbook, and is **not built** — which the small-model
option makes more of a gap, not less.
