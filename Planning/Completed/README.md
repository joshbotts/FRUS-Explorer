# Completed plans

Plans, scopes, audits, and handoffs whose work is **shipped, closed, or superseded** — moved
here 2026-08-05 so `Planning/` holds only live documents. Nothing was edited in the move; some
files carry status lines that predate their own completion (e.g. `Collections-Authoring-Scope`
says "no implementation started" — the shipped code says otherwise). (The 2026-10-01 move was the
first exception, and the moves of 2026-10-15 and 2026-10-21 follow it: each of their files whose
header would mislead carries a dated note at its head saying what shipped and where its residue
went.) Where a completed document
left residual work, that work is tracked in GitHub issues or in
the live plan of record — the one `../Plan-Of-Record-*.md` not marked SUPERSEDED — not here.

**What lives here, by cluster:**

- **The 2026-08-17 consolidation (16 files)** — every plan, review and assessment archived when
  `Plan-Of-Record-2026-08-17.md` (now archived here too) became the single live plan after the build-42 TestFlight
  release. Its §8 records where each document's live residue went. The set: the consolidated and
  resolve-open-issues plans, the eight-issue plan, the feature-priorities review, the three Q&CA
  documents, the restoration-depth design (#754; its deferred §B/§C are pointed at from the live
  plan), the lexical-similarity assessment (withdrawn-as-artifact), the #645 pool-depth
  measurement, the analytics big-picture blueprint, the 2026-05 pre-index feasibility, the
  cross-platform porting assessment, the Dynamic Type worklist, and the two Archival Analytics
  feature documents (feasibility + design handoff) — the feature shipped; its open remainders were
  tracked on `Archival-Analytics-Adversarial-Review.md` (archived here since, with every issue
  closed) and issues #825/#830–#838.

- **`Plan-Of-Record-2026-08-17.md` (moved 2026-08-23)** — the discharged plan itself: every
  session row S-1…S-8 shipped (its struck tables carry the per-row PR evidence), superseded by
  `Plan-Of-Record-2026-08-23.md` (archived here since), written from the owner's next-wave decision.

- **The 2026-08-23 post-wave retirement (16 artifacts)** — moved when the issue-and-planning
  audit found every Plan-of-Record session row discharged. The archival-analytics wave closed
  (`Archival-Analytics-Adversarial-Review.md` — every tracked issue #825–#838 closed —
  and its `Archival-Analytics-Revision-Design-Handoff/` artboards); the research trip packet
  shipped and #830 closed (`Research-Trip-Packet-Scope.md` v1.4 + `Research-Trip-Packet-
  T0-Prereqs.md` with the D1–D21 decisions ledger — chapter 6's transcription deposits stay
  live in `../reference/`); Wave R finished (`Wave-R-Research-Trail-2026-08.md` — R-2b shipped
  in PR #981 with NO Production deploy, since a removal is not a deploy); the subjects program
  completed (`308-Subject-Integration-Design.md` — #308/#261 closed — and
  `Subjects-Followup-Plan-2026-08.md` — #1019–#1030 all closed); #751's evidence and design
  records closed with it (`Navigation-State-Audit-2026-08.md`, `iOS-Reading-Journey-Design.md`
  — O-3's settlement stays recorded in the latter's §3b); the executed-in-June pre-1910 plan
  (`BigPicture-Pre1910-CentralFiles.md` + `Pre1910-CentralFiles-Reference-Data.md` — the
  harvest ran, schema-3 index committed, classifier live; the un-harvested Phase-3 tail series
  remain registered as `SURVEY_SERIES` targets in CLAUDE.md); the discharged lot runbook
  (`352-lot-resolution-runbook.md` — its recurring operations live in CLAUDE.md's generator
  entries); and #834's frozen measurement record (`Decimal-Channel-Measurement-2026-08-20.md`
  + its two JSONs — the live instrument is the in-code `MEASURE_DECIMAL=1` harness, which
  mints fresh copies at the Planning root) plus the superseded `external-citations/` sample
  (the current baseline is `../external-citation-sample.json`). #1014's frozen record joined
  it at the issue's close, 2026-08-27 (`Ibid-Gap-Measurement-2026-08-27.md` + its two JSONs —
  the W-1 verdict that retired the ~2,600 extrapolation at 1,169 and the numbers W-1b shipped
  against; the live instrument is `MEASURE_IBID_GAP=1`, same fresh-copies convention).

- **The browse-axes program (#1051, 3 files — moved 2026-08-23)** — the program completed
  B-1…B-7 (PRs #1060, #1064–#1069) plus the #1070 regression fix (#1071):
  `Browse-Axes-Development-Plan.md` (the executed plan; its §2 decision register and B-5's
  deferred-with-obligations list remain the record), `Browse-Axes-Design-Requirements.md` (the
  feasibility study, R-1…R-4/A-1…A-9), and `browse-axes-design/` (the Claude Design handoff
  mirror). The B-7 clusters gate was resolved by owner direction — the axis shipped as the
  instrument for the build-42 leads-or-noise verdict; see the live plan's §1 addendum.

- **The W-4/W-5 design records (2 files — written 2026-08-26, shipped the same day)** —
  `W4-Classification-Override-Design.md` (#279: the reversible classification override; the
  owner's restyle-the-body decision; the replay-not-clobber architecture) and
  `W5-Saved-Search-Freshness-Design.md` (#266: the synced count-watermark definition of "new";
  capsule + exact count; `SavedSearch.lastModified`). Written directly here rather than living
  at the Planning root first: each is the O-4/O-5 one-pager the plan of record owed, recorded
  as shipped. The batched CloudKit promotion they board (41 identifiers, with Archive Visits
  Phase 2) remains owed on the live plan's owner ledger.

- **Numbered session plans (01…406)** — the session-by-session build of the app, all delivered.
  Includes the architecture/design records for shipped subsystems
  (`102-DocumentHighlight-Architecture`, `140-147-WebKit-Rendering-Migration`,
  `258-Custom-Volume-Scopes-Design`), completed audits/handoffs (`335`, `369`, `406`), and the
  superseded early backlog (`75-Development-Backlog` — surviving items became issues).
- **Completed workstream plans** — `Onboarding-Glass-Flow-Plan` (O, PRs #525–#540),
  `Analytics-Session-Plan` (Waves A–D), `Research-Rail-Implementation-Plan`,
  `Projects-Enhancement` (#377, Phases 1–5; Phase 6 dropped),
  `Docs-Pass-Plan` (#646), the Collections trilogy
  (`Collections-Rework-Scope` → `Collections-Authoring-Scope` → `Collections-Manager-UX-Scope`),
  `Corpus-Browser-Rework-Plan`, `Source-Explorer-Provenance-Scope` (all five phases),
  `Window-Routing-Provenance` (implemented; still cited by `AppState.swift` as the design
  record), and `Design-Requirements-Query-Analysis-UI` (the design brief — its hand-back's
  binding is `QCA-Design-Handoff-Assessment.md`, archived here since).
- **Closed issue-wave plans** — `Issues-207-219-Remediation-Plan`, `Issues-233-243-Plan`
  (⚠️ `Issues-233-243-Plan` is archived but still holds the **live, unstarted** #234 M1/M2/M3
  early-era people program's reference rules. The program itself moved to
  `Planning/People-Early-Era-Program.md` on 2026-08-07 — being filed here had made it
  invisible for two months.)
  (spawned issues #259–#270), `188-189-Tester-Feedback-Build28-Plan`.
- **Point-in-time audits/evals** — `UI-Audit-2026-07-03`, `People-Browser-Eval-2026-07-03`
  (successor: issue #234), `Source-Explorer-Audit-2026-07-03` (§2.1 still defines the
  `SourceNoteEval` era buckets — the code doc comment points here),
  `Settings-Parity-Audit-2026-07-25` (superseded by Workstream S).
- **Delivered BigPicture programs** — `BigPicture-WordCloud`, `BigPicture-VolumeFrontMatter`,
  `BigPicture-iPadMacParity` (#238 correction tracked via #312), `BigPicture-ZoteroExport`
  (remaining iOS fallback = issue #358).
- **Shipped one-offs** — `future-unnumbered-PDF-DOCX-highlight-annotation` (its unticked manual
  verification checklist is recorded as P5.4 verification debt in the priorities review).

- **The 2026-10-01 housekeeping (12 documents, 1 folder, 1 new record)** — moved by the build-49
  wave's planning lane (owner decision P3 of the 2026-09-28 plan of record). **Residue is carried
  by that plan** — its §4a lists, per document, what each left open — or by an issue named here.
  - **Superseded plans of record**: `Plan-Of-Record-2026-08-28.md` (superseded 2026-09-06; kept
    for its tier structure and §7–§9's reasoning) and `Plan-Of-Record-2026-09-06.md` (superseded
    2026-09-28). The audit behind the live plan swept both; its §4 summarises what they left.
  - **Discharged issue plans**: `Open-Issues-Resolution-Plan-2026-09-19.md` (ten of twelve issues
    closed; #1309 and #234 remain open) and `Open-Issues-Resolution-Plan-2026-09-23.md` (shipped
    as build 48; cited by `ToolbarAccessibilityAuditTests.swift` for the Mac toolbar's by-eye
    width).
  - **The vol. XVI ingest**: `Release-frus1981-88v16.md` (the run record; shipped in build 47,
    corrections absorbed 2026-09-19) and `Phase-D-on-the-Air.md` (the executed semantic runbook).
    The runbook they executed, `../New-Volume-Release-Plan.md`, stays live.
  - **Shipped designs**: `Volume-Update-Annotation-Integrity-Design.md` (R-5, P1–P3b, #1179–#1189;
    source and tests cite it by title), `Archive-Visit-Plan-Design.md` and its
    `Archive-Visit-Design-Handoff/` (Phases 0–4; cited by title from `TripPacket/` and
    `Models/`), and `Provenance-Tiers-Development-Plan.md` (wave PV, #1210–#1219;
    `ProvenanceSource.swift` cites this path).
  - **Closed assessments**: `Tier-E-Assessment-2026-08-27.md` (every row resolved),
    `MCP-Server-Assessment-2026-08-31.md` (no-build; its residue shipped) and
    `W12-Parallel-Series-Concordance-Assessment-2026-09-07.md` (scored; the feature is deferred
    indefinitely by owner decision — a record of research, kept so a revisit starts from measured
    ground).
  - **A record written directly here**: `Mac-Check-2026-09-25.md` — the by-eye results for twelve
    build-48 PRs, which had lived only in a session folder. Its header lists the five checks that
    are still the owner's to make by hand.
  - **Pointers to these files.** Every live document at the `Planning/` root that named one as a
    sibling now names it under `Completed/` (the marketing plan, the agentic-loop plan, the
    guide-revisions record, the vector design, the OS-27 sketch and the W-15 assessment), and so
    does `Plan-Of-Record-2026-08-23.md`'s status line here. The live plan of record names them
    bare in its Status line, its P5 decision and its §4a: the Status line and §4a say they are
    archived, and P5 says only that the 2026-09-06 plan is SUPERSEDED. Dated records were
    left as written, with the path they had on their day: the #234 feasibility assessment (two
    sites) and its generator script, which name `Planning/Plan-Of-Record-2026-09-06.md` and
    `-08-28.md`; `DEVELOPMENT-PLAN.md`'s earlier entries; and five sites inside four archived
    documents that give a `Planning/` root path (`Plan-Of-Record-2026-08-23.md` twice,
    `Plan-Of-Record-2026-09-06.md`, and the Archive Visit hand-off's `README.md` and
    `PROVENANCE.md`).
- **The 2026-10-11 move (2 documents)** — moved with the plan of record that replaced the
  2026-09-28 one, on the owner's word. **Residue is carried by the live plan**, in its §3 and §5.
  - **The superseded plan of record**: `Plan-Of-Record-2026-09-28.md` (superseded 2026-10-11).
    It is the record of the build-49 wave (its fifty issues, in fifteen lanes, with lanes PLAN,
    OH and CFPF after them), the week's queue of 2026-10-09, #1576, the first three lanes of
    #1577 and the index bump to version 69. The live
    plan points into its §0a, §4 and §4a for the full text of what it carries from that wave.
  - **A built feature's assessment**: `Issue-1576-Bulk-Actions-Assessment.md` (#1576, closed
    2026-10-11; six lanes, #1627 to #1632). Its head says where the lanes departed from it.
  - **Not moved, and why.** `Index-Bump-Brief-2026-10-11.md` is complete and stays at the
    `Planning/` root, because `FRUSCoreKit/Search/IndexingPipeline.swift` cites it by that path
    in four places; its head says so. `Issue-1577-Search-Within-Results-Assessment.md` stays
    because #1577's lanes 4 to 7 are not built.
  - **Pointers to these files.** The cross-platform review package's `STATUS.md` named the
    2026-09-28 plan for the parked list and now names the live plan, with the archived path
    beside it. Dated records were left as written: `DEVELOPMENT-PLAN.md`'s entries (thirteen
    name the plan and three the assessment at the `Planning/` root), and the two archived
    documents that name the 2026-09-28 plan as the live one (`Plan-Of-Record-2026-09-06.md`'s
    status line and `Open-Issues-Resolution-Plan-2026-09-23.md`).

- **The 2026-10-14 move (1 document)** — moved with the plan of record that replaced the
  2026-10-11 one, when the owner made build 51 the first public release candidate and set the
  work on two tracks. **Residue is carried by the live plan**, in its §4 and §6.
  - **The superseded plan of record**: `Plan-Of-Record-2026-10-11.md` (superseded 2026-10-14,
    three days old). It is the record of the owner's seven answers of 2026-10-11, the queue to
    build 50 (all five items done; the build tagged 2026-10-13 at `c6f7b2cb`), decisions 8 to 10
    (the printed-form fallback, the rule on tests that pin language, the EmbeddingGemma 2 spike),
    and build 50's checklist with every result. Its items 6 to 10 are the live plan's Track A
    (A1, A2, A5) and Track B, and its §5 lists are the live plan's §6d to §6f, carried whole.
  - **Pointers to this file.** The live plan's own status line; `STATUS.md` of the cross-platform
    review package, which names the live plan's §6f with this file's §5c beside it;
    `Index-Bump-Brief-2026-10-11.md` and `Issue-1576-Bulk-Actions-Assessment.md`, whose pointers
    into this file's §5a and §5b now give its archived path; and
    `Launch-Marketing-Kit-2026-10-13.md` decision 5, marked answered. Dated records were left as
    written: `DEVELOPMENT-PLAN.md`'s entries that name the plan at the `Planning/` root.

- **The 2026-10-15 move (2 documents)** — moved by B4's second pull request (#1659), when build 51
  took EmbeddingGemma 2 under Apache 2.0 (the live plan's decisions 15 to 17). **Residue is carried
  by the live plan's §2 and §3** and by `../semantic-vectors/EmbeddingGemma-2-B4-Move-2026-10-15.md`.
  - **`Gemma-Compliance-Runbook.md`**, the Gemma Terms' obligations and the surfaces that met
    them: the consent sheet, the bundled Terms and the per-release policy re-read retired with the
    300m. What builds 42 to 50 distribute (the 300m on `frus-semantic-vectors`' `encoder-1`) is
    still under its §3 text, which that repository's README and NOTICE keep.
  - **`App-Store-Custom-EULA.md`**, never entered: it was owed before the first App Store
    submission only while the app downloaded the 300m.
  - **Pointers to these files.** Source: `SemanticModelFetcher.swift`'s header. Live plans:
    `Store-Listing-Draft.md` (clause 9's wording), `Visual-Marketing-Plan.md` (the trademark row),
    `New-Volume-Release-Plan.md` (the artifact repository's Model weights section), and the spike
    design's §0 and §1. Dated records were left as written: `DEVELOPMENT-PLAN.md`, the archived
    plans of record and the stage memos.

- **The 2026-10-21 move (7 documents, and the session log's first part)** — moved with the plan of
  record that replaced the 2026-10-14 one, after build 51's capture sittings, from the planning
  review of that day (`Planning-Review-2026-10-21.md` §1) on the owner's word (the live plan's
  decisions 97 and 98). **Residue is carried by the live plan**, in its §1 to §5.
  - **The superseded plan of record**: `Plan-Of-Record-2026-10-14.md` (superseded 2026-10-21, a
    week old). It is the record of decisions 1 to 83, Track A's lanes A1 to A19 and their follow-on
    lanes (all but A7, which its decision 57 deferred), Track B's move to EmbeddingGemma 2,
    build 51's checklist as A8 and A19 ran it, and the screenshot sweep S0 to S5. Its open items
    (§4 to §6h) are the live plan's §1 to §5, given a tier each by the review.
  - **Finished documents that no code, test or tool cites**: `C0-Falsifier-2026-08-31.md` and
    `C2-Long-Session-2026-08-31.md` (the agentic loop's C-0 and C-2, run and judged; their run
    folders stay at the Planning root, where `CodingStandardsAuditTests.brokenSqliteInvocationsAreMarked`
    reads them), `Issue-1577-Search-Within-Results-Assessment.md` (#1577's lanes 4 to 7, built in
    A5), `Map-Figure-Export-And-Visual-Outputs.md` (§1–§6 shipped; the marketing plan carries §7's
    residue), `OS27-Semantic-Retrieval-Design.md` (every workstream landed or settled) and
    `W15-Geographic-Analytics-Assessment-2026-09-01.md` (dateline places stay parked). Each has a
    dated note under its title.
  - **`DEVELOPMENT-PLAN-to-2026-09.md`**, the session log's entries from 2026-06-09 to 2026-09-30,
    split from `../DEVELOPMENT-PLAN.md` (decision 97), which keeps its plan header, a pointer here
    and every entry from 2026-10-01. A code comment that cites an entry by its date finds it in the
    file that holds that date.
  - **Kept at the Planning root and marked COMPLETE in their heads**, since code, tests, tools or
    the Agentic Analysis Guide cite them: `Cross-Volume-Page-Citations-Assessment-2026-10-20`,
    `Issue-1648-Stopping-A-Replaced-Search-2026-10-15`, `Vector-Embeddings-Semantic-Design`,
    `Lexical-Axis-Addressable-Market-2026-08-27`, `Agentic-Guide-Revisions-2026-09-04`, the C-0b,
    C-0c and C-0d records, `OH-Report-2026-10-01`, `semantic-spike/`'s three memos and the
    cross-platform review package's `STATUS.md`.
  - **Pointers to these files.** The live plan's status line and §6. For the superseded plan:
    `Docs/screenshots/README.md`'s S0 section, `App-Intents-Siri-Assessment-2026-10-18.md`,
    `Launch-Marketing-Kit-2026-10-13.md`, `Store-Listing-Draft.md`, and the cross-platform
    package's `STATUS.md`, which names the live plan's §5 with the superseded plan's §6f beside it.
    For C-0 and C-2: `Agentic-Loop-Development-Plan.md` and `Agentic-Guide-Revisions-2026-09-04.md`,
    whose three line citations moved with the notes' lines. For the map-figure design:
    `Visual-Marketing-Plan.md`. For the OS 27 design: `App-Intents-Siri-Assessment-2026-10-18.md`
    and `Vector-Embeddings-Semantic-Design.md`. Dated records were left as written:
    `DEVELOPMENT-PLAN.md`'s entries, the archived plans, and the cross-platform package's Mac and
    iPad reviews (Markdown and HTML), which name the OS 27 design at the Planning root.

- **The 2026-11-01 move (2 documents)**: the person authority's deferred work, moved when #1767
  closed (the live plan's decision 109). Its lanes merged as #1815, #1816 and #1826 (rollup v13 to
  v15). **Residue is carried by the live plan's §4**: the owner's device check of a library rebuilt
  at v15, and the filing of the reports for `HistoryAtState/people`.
  - **`Person-Authority-Overlay-Review-2026-10-17.md`**: A4c's review of the overlay's wrong merges
    (#1709), with every correction and every candidate read.
  - **`Person-Authority-Lane-Design-2026-10-28.md`**: the cloud session's planning for #1767 and the
    lanes its §7 gave the Mac, with what each build corrected in its header.
  - **Kept at the Planning root**:
    - `Person-Authority-Identifier-Assessment-2026-10-17.md`, marked COMPLETE in its head. The
      identifier rule's source, its tests, the snapshot tool and the committed snapshot cite it by
      path.
    - `Person-Authority-Upstream-Reports-2026-11-01.md`, until its reports are filed.
  - **Pointers to these files.** The live plan's decision 102 and §6, the identifier assessment, the
    report drafts and `Generators-Runbook.md`'s `PersonAuthorityIndexGenerator` entry. Dated records
    were left as written: `DEVELOPMENT-PLAN.md`'s entries, the archived plans and
    `Planning-Review-2026-10-21.md`.

- **The 2026-11-15 move (2 documents)** — moved with the plan of record that replaced the
  2026-10-21 one, when the owner set this week's sessions to the submission of 1.0 (1861) (the live
  plan's decision 126). **Residue is carried by the live plan**, in its §1 to §5.
  - **The superseded plan of record**: `Plan-Of-Record-2026-10-21.md` (superseded 2026-11-15, three
    and a half weeks old). It is the record of decisions 84 to 125; Track A's rows L1 to L14, the
    retake sittings R1, R4 and T1, G1 and the index versions V72 to V74; and the three TestFlight
    uploads, 1.0 (1776), (1787) and (1812), with R2's and R2b's checklists. Its last row, R3, the
    submission, is the live plan's aim; its §2 to §5 are the live plan's §2 to §5.
  - **The review it was written from**: `Planning-Review-2026-10-21.md`, decided the same day
    (decisions 84 to 98), cited by no code, test or tool. Its dated note says where its residue went.
  - **Pointers to these files.** The live plan's status line, §0 and §6. For the superseded plan:
    `../Visual-Marketing-Plan.md` (the privacy label's step now names the live plan's §2; R1's two
    mentions name this directory), `../website-drafts/README.md` (decision 101),
    `../Cross-Platform-UI-Adversarial-Review/STATUS.md` (decision 93, and the carried list, which
    names the live plan's §5 with this plan's beside it) and `../../Docs/Agentic-Analysis-Guide.md`'s
    two citations of decision 115. In this directory, the seven heads the 2026-10-21 move wrote
    (the session log's first part among them), this file's entry for that move and the 2026-10-14
    plan's status line, which named the plan or its review at `../`, now name them here. Dated
    records were left as written: `DEVELOPMENT-PLAN.md`'s entries, the archived plans' bodies, and
    the dated memos and results at the Planning root (the C-3 designs and results, the agentic
    guide's reviews and assessments, and the 2026-10 and 2026-11 assessments).

- **The 2026-11-25 move (1 document)** — moved with the plan of record that replaced the
  2026-11-15 one, four days after 1.0 (1861) was released, when the owner asked for a plan to an
  update that takes in the Office's next volume and builds the Collections overhaul (the live
  plan's decision 145). **Residue is carried by the live plan**, in its §1 to §5.
  - **The superseded plan of record**: `Plan-Of-Record-2026-11-15.md` (superseded 2026-11-25, ten
    days old). It is the record of decisions 126 to 144; Track A's rows L15 to L25, N1 and C1; R5,
    R6, R6a, R6b, R7 and R3; the sittings T2, W1 and W2; index version 75; and two uploads, 1.0
    (1823) to TestFlight and 1.0 (1861), submitted on 2026-11-20 and released on 2026-11-21. Its
    §3, the release after 1.0, is the live plan's Track B; what was still open of its §4 and §5 is
    the live plan's §4 and §5.
  - **Its head is one paragraph**, where the two plans archived before it have two, so that every
    line below it keeps its number: the Collections design's first review and its reviewers'
    reports cite this plan by line.
  - **Pointers to this file.** The live plan's status line, §0 and §6. `../Visual-Marketing-Plan.md`
    (the privacy label's two mentions name this directory), `../website-drafts/README.md`
    (decision 101), `../Cross-Platform-UI-Adversarial-Review/STATUS.md` (the carried list, which
    names the live plan's §5 with this plan's beside it), `../UI-UX-Adversarial-Review-2026-11-15.md`
    (its status line: this plan's rows took its 1.0 findings, and the live plan's §5 carries the
    rest), `../R6-Device-Pass-2026-11-18.md` and `../iPhone-Duo-Assessment-2026-11-19.md` (the row
    each was written for) and `../Collections-Design-Adversarial-Review-2026-11-25.md` (the four
    lines it cites). In this directory, the 2026-10-21 plan's status line and its review's dated
    note, which named this plan at `../`, now name it here. Dated records were left as written:
    `DEVELOPMENT-PLAN.md`'s entries, the archived plans' bodies, and the reviewers' and skeptics'
    reports under `../collections-design-review/` and `../collections-design-review-2/`.
- **The 2026-12-05 move (1 document)** — moved with the plan of record that replaced the
  2026-11-25 one, when every one of its 77 rows had merged and the owner asked for a new plan that
  holds only the rest of 1.1 (the live plan's decision 500). **Residue is carried by the live plan**
  where it takes it; the rest of this plan's §5 backlog stays here, and the live plan cites it.
  - **The superseded plan of record**: `Plan-Of-Record-2026-11-25.md` (superseded 2026-12-05, ten
    days old). It is the record of decisions 145 to 498; rows L26 to L103 (L67 retracted), CR and
    C2; R8, R9, R8b, R9b, R8c and R9c; index versions 76 and 77; and three uploads to TestFlight,
    1.1 (1862), (1863) and (1864). L100's Merged line was written at its record before the move.
  - **Its head is one paragraph**, so that every line below it keeps its number.
  - **Pointers to this file.** The live plan's head, §0 and §3;
    `../../.claude/skills/orchestrate-sprint/SKILL.md`; `../App-Copy-Strategy-2026-12-04.md`;
    `../Cross-Platform-UI-Adversarial-Review/STATUS.md`; `../UI-UX-Adversarial-Review-2026-11-15.md`
    and `../Collections-Customization-Design-2026-11-25.md` (their status lines). Dated records were
    left as written: `../DEVELOPMENT-PLAN.md`'s entries, the reviewers' reports under
    `../collections-design-review-3/`, and `../Collections-Customization-Design-2026-11-25.md`'s
    dated note of 2026-11-26.
- **The 2026-12-12 move (1 document)** — moved with the plan of record that replaced the
  2026-12-05 one, once the owner had submitted 1.1 (1865), had its findings filed as issues #2210
  to #2261, and asked for a new plan for the next version (the live plan's decision 845).
  **Residue is carried by the live plan**: its §5 places every open issue, and its §6 what waits
  past 1.1.1.
  - **The superseded plan of record**: `Plan-Of-Record-2026-12-05.md` (superseded 2026-12-12, seven
    days old). It is the record of decisions 499 to 844; rows L104 to L123 (L111 left 1.1 unbuilt),
    R10c and R10d; the copy strategy's rows, Copy-1 to Copy-6m and 1.1's copy pass; R11, T3 and R12;
    index version 78; and one upload, 1.1 (1865). R13, the submission, was still open at the move,
    and the live plan's §9 carries the rest of it.
  - **Its head is one paragraph.** R12's close, R13's decisions and record, and the issue each
    finding became were written before the move, so the lines after decision 831 have moved down.
  - **Pointers to this file.** The live plan's head, §0 and §9; `../App-Copy-Strategy-2026-12-04.md`;
    `../Cross-Platform-UI-Adversarial-Review/STATUS.md`; and, in this directory, the status line of
    `Plan-Of-Record-2026-11-25.md`. `../UI-UX-Adversarial-Review-2026-11-15.md`'s status line names
    the live plan of 2026-12-12 in its place. Dated records were left as written:
    `../DEVELOPMENT-PLAN.md`'s entries.
- **The 2026-12-26 move (1 document)** — moved with the plan of record that replaced the
  2026-12-12 one, once the owner had submitted 1.1.1 (1867), had its findings filed as issues #2347
  to #2428, and asked for the next version's plan (the live plan's decision 1549). **Residue is
  carried by the live plan**: its §5 places every open issue, its §3 has the Office's next documents,
  and its §6 what waits.
  - **The superseded plan of record**: `Plan-Of-Record-2026-12-12.md` (superseded 2026-12-26, two
    weeks old). It is the record of decisions 845 to 1548; rows L124 to L180; the daily watch on the
    Office's corpus; index versions 79 to 81; R14, T4 and R17; and two uploads, 1.1.1 (1866) and
    1.1.1 (1867).
  - **Its head is one paragraph,** so every line below it keeps its number.
  - **Pointers to this file.** The live plan's head and §0; `../App-Copy-Strategy-2026-12-04.md`;
    `../Cross-Platform-UI-Adversarial-Review/STATUS.md`; `../UI-UX-Adversarial-Review-2026-11-15.md`'s
    status line; and, in this directory, the status line of `Plan-Of-Record-2026-12-05.md`. Dated
    records were left as written: `../DEVELOPMENT-PLAN.md`'s entries.
- **The 2026-11-26 move (the session log's October, and the plan's header)** — moved on the owner's
  word, in the change that took `CLAUDE.md`'s area-specific sections into `.claude/rules/` and its
  `FRUSCoreKit` entry into `../FRUSCoreKit-Runbook.md`, so that a session carries less with every
  request. Nothing was edited in the move: the script asserted that the header, October and what
  stayed reassemble the old file byte for byte.
  - **`DEVELOPMENT-PLAN-2026-10.md`**, the session log's 175 entries of October 2026, split from
    `../DEVELOPMENT-PLAN.md` as `DEVELOPMENT-PLAN-to-2026-09.md` was. That file keeps every entry
    from 2026-11-01. A code comment that cites an entry by its date finds it in the file that holds
    that date.
  - **`DEVELOPMENT-PLAN-Plan-Header-2026-06.md`**, the plan `../DEVELOPMENT-PLAN.md` opened with:
    version 1.7 of 2026-06-15, with the session sequence 01 to 152, the dependency graph, the task
    file index, the notes for all sessions and the cross-session dependency additions. Its sessions
    are delivered. A dated note at its head names the three notes that would mislead a session:
    the instruction to read the specification before every session, the `lastModified` remedy that
    `ModelModificationStamper` replaced, and the dependency additions to confirm.
  - **Pointers.** `../DEVELOPMENT-PLAN.md`'s new head names all three archived files, and
    `CLAUDE.md`'s *Planning & Specification* says where a month's entries are. Dated records were
    left as written: the entry above for 2026-10-21, which says that file keeps its plan header and
    every entry from 2026-10-01, was true until this move; and code comments and documents that
    cite `DEVELOPMENT-PLAN.md` for an entry of October 2026 find it here, by its date.
- **The second 2026-11-26 move (1 document)** — `Context-Streamlining-Mac-Handoff-2026-11-26.md`,
  the steps the cloud session behind #2014 left for a session on the Mac, marked COMPLETE and moved
  the same day, once each was made or answered. Its *Results on the Mac* gives each outcome: the two
  suites passed; a rules file loads when a file its `paths` name is read, in the main session and in
  a subagent; the workflow prompts parse; `MEMORY.md` was read against the four questions; and the
  owner took the size gate (`CodingStandardsAuditTests.guideStaysUnderItsBudget`) and left the
  separation of each rule from its record.
  - **Pointers to this file.** The gate's doc comment names it here. `../DEVELOPMENT-PLAN.md`'s two
    entries of 2026-11-26 name it at `Planning/` and were left as written; no other code, test or
    tool names it.

**Deliberately NOT here** (live at `Planning/` root — verified 2026-11-25, by listing the
directory):
- **the plan of record** — the one `Plan-Of-Record-*.md` there (`Plan-Of-Record-2026-12-26`; every
  superseded one is in this directory, `Plan-Of-Record-2026-12-12` since 2026-12-26), the review
  the 2026-11-15 plan was written from (`UI-UX-Adversarial-Review-2026-11-15`, until its backlog is
  filed or declined), the log (`DEVELOPMENT-PLAN`, its entries from 2026-11-01 since the move of
  2026-11-26; the earlier ones are `DEVELOPMENT-PLAN-2026-10` and `DEVELOPMENT-PLAN-to-2026-09`
  here, with the plan header it opened with, `DEVELOPMENT-PLAN-Plan-Header-2026-06`) and the spec;
- **the Collections design, and the first update's findings** —
  `Collections-Customization-Design-2026-11-25` and its two reviews
  (`Collections-Design-Adversarial-Review-2026-11-25`, `Collections-Design-Second-Review-2026-11-25`),
  with their reviewers' folders (`collections-design-review/`, `collections-design-review-2/`),
  until its lanes are built (the live plan's §1c); `R6-Device-Pass-2026-11-18` and
  `iPhone-Duo-Assessment-2026-11-19`, with their captures, until F1, F2, F7, F11 and D1 have
  landed (the live plan's §1b);
- **the manuals' review** — `Manual-Update-Build-49-Owner-Review` (the worklist for the owner's
  review, which waits past build 52, the live plan's decision 94) and `Manual-Revisions-Pending`
  (the lanes' 137 proposals of the build-49 wave, which the manual update of 2026-10-07 read and
  the worklist cites; lanes have edited the manuals themselves since that day);
- **live plans and runbooks** — `Visual-Marketing-Plan`, `Store-Listing-Draft`,
  `Launch-Marketing-Kit-2026-10-13` and `marketing-drafts/` (until submission), `Capture-Runbook`,
  `New-Volume-Release-Plan`, `nara-record-group-catalog-runbook`, `Agentic-Harness-Runbook`,
  `Generators-Runbook`, `UI-Test-Destinations-Runbook` and `FRUSCoreKit-Runbook` (what left
  `CLAUDE.md` on 2026-10-09 and 2026-11-26; the first two's indexes are `.claude/rules/generators.md`
  and `ui-tests.md`);
- **the designs of work not yet run** — `App-Intents-Siri-Assessment-2026-10-18` (A7, #1723),
  `Keyword-Snippet-Assessment-2026-10-20` (until #1760 lands; source cites it),
  `C-3-Reader-Test-Design` (C-3, after submission) and `iCloud-Sync-Switch-Assessment-2026-11-28`
  (a switch that turns iCloud sync off on a device, which the live plan's decision 264 plans
  after 1.1; here since 2026-11-28). The two person-authority memos of 2026-10-17
  were listed here until #1767 closed on 2026-11-01; one is in this directory now, and the other
  is a finished record that source cites, below;
- **the report filed with the Office of the Historian** — `OH-Report-2026-10-01` and its folder
  of CSVs (HistoryAtState/frus#469, still open; `tools/oh-report/` re-checks it at a commit);
- **the reports drafted for HistoryAtState/people** — `Person-Authority-Upstream-Reports-2026-11-01`,
  until the owner files them;
- **finished records that source cites by path**, each marked COMPLETE in its head —
  `Vector-Embeddings-Semantic-Design` (every phase shipped; four source files cite it),
  `Lexical-Axis-Addressable-Market` (cited by `SimilarityModel.swift`), `Index-Bump-Brief-2026-10-11`
  (`IndexingPipeline.swift` cites it in four places), `Issue-1648-Stopping-A-Replaced-Search-2026-10-15`
  (`IndexingPipeline.swift`), `Person-Authority-Identifier-Assessment-2026-10-17` (since
  2026-11-01; the identifier rule's source, its tests and the snapshot tool),
  `Cross-Volume-Page-Citations-Assessment-2026-10-20`
  (`PageSpanResolver.swift` and `IndexingPipeline.swift`) and
  `Editors-Annotations-Followups-2026-11-08` (since 2026-11-09; fifteen Swift files, four of them
  in FRUSCoreKit);
- **the W-19 agentic-loop program** — `Agentic-Loop-Development-Plan` (C-1 stays gated),
  `Agentic-Guide-Revisions` and the C-0b, C-0c and C-0d records (the guide cites them; each is
  marked COMPLETE), `Agentic-Guide-Accessibility-Review-2026-10-14` (the guide cites it), and the
  run folders of all five falsifier runs (`CodingStandardsAuditTests` reads C-0's and C-2's, whose
  memos are here);
- **deferred programs** — #234's `People-Early-Era-Program`, `M2-Semantic-Pipeline-Ride-Along` and
  the two 2026-09 assessments (deferred indefinitely, the live plan's decision 92);
- **the cross-platform review package** (`Cross-Platform-UI-Adversarial-Review/`) — complete since
  2026-10-21, when the owner declined the residue its `STATUS.md` §0 listed (decision 93), and kept
  at the root because two app files cite it;
- **the artifact directories** that generator defaults and live plans point at
  (`cross-ref-validation/`, `corpus-structure-sweep/`, `nara-record-group-catalog/`,
  `source-explorer-export/`, `semantic-vectors/`, `semantic-map/`, `semantic-spike/` (its three
  memos marked COMPLETE), `early-era-people/`, `reference/`, `external-citation-sample.json`).

Everything else this paragraph used to name is now **in this directory**:
`Consolidated-Development-Plan-2026-08`, the lexical-similarity, cross-platform-porting and
PreIndex assessments, `308-Subject-Integration-Design`, `BigPicture-Analytics-CorpusVsSeries`,
`BigPicture-Pre1910-CentralFiles` + its reference data, `352-lot-resolution-runbook`, both QCA
assessments, `Wave-R-Research-Trail-2026-08`, `Eight-Issue-Plan-2026-08`, `Dynamic-Type-Worklist`,
`Archival-Analytics-Adversarial-Review` and the trip-packet scope; and, since 2026-10-21,
`Issue-1577-Search-Within-Results-Assessment`, `Map-Figure-Export-And-Visual-Outputs`,
`OS27-Semantic-Retrieval-Design`, `W15-Geographic-Analytics-Assessment` and the C-0 and C-2 memos;
and, since 2026-11-01, `Person-Authority-Overlay-Review-2026-10-17` and
`Person-Authority-Lane-Design-2026-10-28`.
