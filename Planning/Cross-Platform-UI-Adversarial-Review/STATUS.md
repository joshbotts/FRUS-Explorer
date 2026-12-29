# Cross-Platform UI Adversarial Review — state of play

**Status: COMPLETE, 2026-10-21.** On the owner's word of that day (decision 93 of `../Completed/Plan-Of-Record-2026-10-21.md`), every line of §0 that no plan or issue carried is declined: the eleven findings under *On no list at all* and the owner checks in the paragraph after them. The lines under *Already carried* are in that plan's §5, and the build-51 sweep (S0 to S5, #1749 to #1755) retook the captures and replaced the placeholders that §0's last paragraph names. The folder stays at the Planning root, where a finished program would otherwise move to `Completed/`, because `FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift` and `FRUSExplorer/CrossReference/CrossReferenceStore.swift` cite it by path.

Companion to the review package in this directory. **The review is the input, not the record.**
Several of its findings have not survived contact with the current build, and this file is where
that is written down — otherwise the next session re-scopes from the review text and redoes work
that was already done, or "fixes" something that was never broken.

Last updated 2026-10-01 (the build-49 wave's planning lane); before that, after PR #924, with the
W-2 notes of 2026-08-27 added in place. Shipped: Wave 1 (CW-1…CW-5), Wave 2 (CW-6…CW-8a), Wave 3
(CW-9 through #917, CW-10, CW-11's prep and the #1081 capture sweep, CW-12's three programs), plus
#901's by-catch.

---

## 0. State at 2026-10-01 — the program is done, and this is what it left

**Nothing in the review is scheduled any longer.** Every item §3 called "next" has shipped or was
closed by a recorded decision, and the passages of §3 that still said otherwise are struck in
place below. What follows is the residue: findings that were deferred, never built, and are on no
issue. It is listed here so that it has one home, and so that the package can be archived to
`Planning/Completed/` once the owner has said yes or no to each. Every line was re-checked against
the tree at `v2` `dc17d945`.

**Already carried by the plan of record** (`Planning/Completed/Plan-Of-Record-2026-11-25.md` §5, *Parked* and P2's accessibility sweep. Of these the live plan, `Planning/Plan-Of-Record-2026-12-26.md`, takes the sweep and F-22 as its row L201 (#2428). `Planning/Completed/Plan-Of-Record-2026-12-12.md` left them all after 1.1.1 (its §6), as `Planning/Completed/Plan-Of-Record-2026-12-05.md` left them after 1.1 (its §4); before them `Planning/Completed/Plan-Of-Record-2026-11-15.md` §5, `Planning/Completed/Plan-Of-Record-2026-10-21.md` §5, `Planning/Completed/Plan-Of-Record-2026-10-14.md` §6f and `Planning/Completed/Plan-Of-Record-2026-10-11.md` §5c, "Designed
and not built, parked"; the list was first written as §4 of the plan it replaced, now
`Planning/Completed/Plan-Of-Record-2026-09-28.md`), so nothing more is owed here:
- **F-22** — a reader that follows the system text size (`HTMLTemplate.swift:170` still pins
  `-webkit-text-size-adjust: none`).
- **P-6** — an iPhone rail peek strip. **P-10** — an immersive Read mode.
- **O-1, O-2** — links between the map and Search and Related. **O-3** — a region-share chart.
  **O-6** — a subseries pole picker.
- **M-4's two follow-ons** — a Search command menu with shortcuts, and standalone token editors.
- **crossref-integration §3a** — a heat-matrix cell drill-down.
- **CW-12's recorded debt** — the fixed-size text sites (§3, first program).

**On no list at all — each needs an owner yes or no** (file an issue, or decline it here):
- **F-4** — Corpus Analytics' charts sit in fixed 280 and 220 pt bands (`AnalyticsView.swift`,
  eight `.frame(height:)` sites) instead of growing with their window.
- **F-8** — drag and drop. The app has no `.draggable`, `.dropDestination`, `.onDrop`, `.onDrag`
  or `Transferable` site; the pass was deferred at CW-6 and not picked up again.
- **F-16** — the reader shows a document's title twice, in the navigation bar and as the
  `h2.doc-heading` at the top of the text (`FRUSRenderNodeHTMLSerializer.swift:648`). It conflicts
  with #888's deliberate wrapped title, so it is a decision before it is a fix.
- **PR-6** — the phone-identity work: "works best on iPad or Mac" copy on the surfaces that do not
  fit a phone, and Handoff from the analytics and graph surfaces (`.userActivity` exists only on
  the two document views and the map).
- **M-13** — the Research sidebar truncates long tag and collection names into identical strings
  (`ResearchView.swift` sets no truncation mode and no `.help`).
- **M-15** — a second menu door for the Mac Research Guide, beside Help.
- **M-20** — a CSV for a map lasso or slice. The figure half shipped (#1100).
- **M-22** — whether the Mac semantic map stays a singleton window
  (`Window("Semantic Analytics", id: "frus.semanticAnalytics")`) or becomes value-based like the
  iPad's. One line of decision.
- **R-15's rider** — a zoom control on the iPad and iPhone map other than pinch. The Zoom In, Zoom
  Out and Fit buttons are macOS-only.
- **O-5** — the Metal point renderer as a shared substrate for other large figures. Research, not
  a fix.
- **crossref-integration §3b** — links between Cross-Reference Analytics and the Cross-Reference
  Graph, and §4's sentence that the two read different corpora, owed only if §3a or §3b is built.

**Owner checks the program asked for and nothing records** (§6): the menu bar and ⌘ shortcuts on
an iPad with a hardware keyboard, including whether ⌘F is offered twice (#892); on the Mac, the
Read-mode chevrons at rest and *Include front matter* changing a result set (#916); and the two
departures from the M-4 design that the brief left reversible — a fixed token order, and a Type
token on a fresh window when the Settings default is narrower than All.

**The captures (§1a) are behind the app.** #1081's sweep filled both manuals' slots (PR #1355,
2026-09-23), and the build-48 fixes and the build-49 wave have reshaped chrome since. No capture
has been retaken. `Docs/screenshots/README.md` lists what that left: its "Stale after build 48
(Mac)" section, and, since 2026-10-01, a "Not re-checked after the build-49 wave" section, which
is a list of candidates drawn from what each lane changed, with one capture measured. One of its
capture notes still explains a choice by a defect build 48 fixed: `crossref-analytics` shows only
the heat matrix "because both rankings carried fallback labels" (#1372, fixed in PR #1396). Three
`[SCREENSHOT` placeholders also remain in the manuals. All of it is the owner's capture lane and is
listed in the plan of record's §4.

---

## 1. Findings corrected by measurement

Read this section before scoping anything. Every entry was checked against the code or the running
app, not against the review's prose.

| Finding | Review says | What is actually true |
|---|---|---|
| **F-7** (HIGH) | "`isFindInteractionEnabled` appears once… the iOS `FRUSDocumentWebView` never enables `UIFindInteraction`" | **False, and was false when the review shipped.** The live assignment is in `_FRUSDocumentWebViewiOS.makeUIView` (`FRUSDocumentWebView.swift:603` as of #893), added by #363 #5 on 2026-07-22 — three weeks before the review was written. The line the finding cites is a doc comment saying the *opposite* ("unlike iOS, where `isFindInteractionEnabled` provides one"). Only the missing *opener* was real; shipped in #892. |
| **F-6** (CRITICAL) | Reproduces, but "the `FocusedValue` routing is platform-neutral machinery; the gate is the only thing in the way" | Gate claim is right, remedy is **not**. Un-gating does not compile on iOS: `openSettings` is `@available(iOS, unavailable)`; `openWindow.fronting(id:)` is inside `MainWindowView`'s own `#if os(macOS)`; `HistoryMenuContent` is macOS-only. Also every publisher of `\.documentCommands` was macOS-only, so a lifted menu would have been permanently disabled. Shipped as a second iOS block in #892. |
| **P-1** (iPhone) | Corpus Analytics clips its controls at compact width | **Does not reproduce.** Evidence is a **Build 26** screenshot; the chrome was rebuilt (steppers → chips, legend added, landscape hint). Real residue was only the chip row's missing overflow cue — fixed in #891. |
| **P-9** (iPhone) | Year range needs tap-to-type | **Already fixed before the review shipped** (`yearEntryField`). No work; recorded so it is not scoped again. |
| **F-9** (MEDIUM) | "`.help` … which iPadOS does not render"; "six cryptic glyph tiles"; "every Research-rail tile" | **Partly wrong on three counts.** `.help` *does* set the accessibility hint on iOS (SDK doc), so VoiceOver already speaks these strings — the gap is sighted users only. The tiles **do** render captions (`tileLabel` draws `Text(label)`). Share is **not** a `railTile` on iOS and already uses `controlHelp`. The real finding is **non-adoption**: 30 `controlHelp` sites against ~79 iOS-compiled raw `.help` sites (of 169 in total — the rest are macOS-gated and therefore fine). |
| **F-10** (MEDIUM) | "macOS has chevrons"; the zones sit where a trackpad user selects text | macOS chevrons are `opacity(0)` until hover, so they are **not** a visible affordance either. The text-overlap clause is now false on iPad after Wave 1's 70ch measure. The zones already carry full VoiceOver labels/hints. Keyboard half shipped in #892. |
| **P-2** (iPhone) | "tooltips are `.help(...)` — which iOS never renders — so … the matrix is opacity-only" | **Half wrong, and the correction sharpens it.** `.help` sets the accessibility hint on iOS, and the cell separately carries its own `.accessibilityLabel` naming both volumes and the count. A VoiceOver reader has had these numbers all along; a **sighted touch** reader had none. Fixed in #898 by routing the existing `crossRefMatrixTable` to the existing `ChartDataInspectorView`. |
| **P-4** (iPhone) | a legend of six identical "Foreign Relations of the…" entries; the chart is "untappable" | **Both false.** `distilledVolumeLabel` fixed the legend on 2026-06-18 — all 552 labels distinct over the shipped manifest. The chart resolves taps by *nearest bucket*, so bar width is irrelevant. Only the "1 volumes" inflection survived; fixed in #898. |
| **P-7** (iPhone) | "the 1-hop `ReferenceListPanel` list … the canvas should be the secondary door" | **Key claim false for the cross-reference graph** — the list panel is already a peer of the canvas, not buried inside it. |
| **P-8** (iPhone) | Cross-Reference Analytics is "the worst-crowding view" | **Its own evidence is stale.** That code comment was falsified by #209 thirty minutes after it was committed; the surface is now the *least* crowded in the family, one glyph in an empty bar. The surface that genuinely truncates (`Col… Net… Flo… You…`) is Archival Analytics' mode picker, which P-8 does not name — fixed in #908. **The comment itself stayed in the source until #918**, which is how a stale comment became a review finding. |
| **F-2** (HIGH, iPad) | "Every tab root is a phone list stretched to full width… no tab offers a second pane at regular width" | **Cap claim true, second-pane claim now false.** All five roots are genuinely uncapped and **there is no width-cap helper anywhere in the app** — zero hits for `readableContentGuide`, `maxContentWidth`, or any equivalent; Wave 1's "70ch measure" is a CSS rule in `HTMLTemplate.documentCSS` scoped to `.frus-document` and cannot reach a SwiftUI `List`. But Search shipped a regular-width facet inspector in #891 — this review's own F-12. **The naive remedy is wrong**: no `List` in the app is capped with `.frame(maxWidth:)`, and framing a NavigationStack-root list turns `.insetGrouped` into a floating card and costs `.plain` its edge-to-edge separators and swipe extents. Needs a design decision, not a wiring change. |
| **F-3** (HIGH, iPad) | "five rows above ~900 pt of empty column" | **Holds structurally, two details wrong.** `TabSection` has never existed in the app target on any branch (`git log --all -S` → zero commits) and `.sidebarAdaptable` is live and ungated. But Collections is already the fourth sidebar row, and the void is ~510 pt — "~900 pt" exceeds the entire column in the figure the finding cites. Implementation gate: `TabSection` lives in a `@TabContentBuilder`, so the extraction must conform to **`TabContent`, not `View`** — no such type exists in the repo yet. |
| **F-5** (LOW, iPad) | dock stretches edge to edge; welcome copy, scope picker and buttons all affected | **Premise exact — unusually, both line citations are still accurate — but only one of the three symptoms was real.** Measured on the iPad simulator: the scope picker filled **1294 of 1294 pt**, while the welcome body was already capped at 340 pt and the primary button is 128 pt and centred. Fixed in #902. |
| **F-17** (HIGH, iPad) | "conveys exactly one level"; iPad gets less context than iPhone across five levels | **Suppression real and unfixed; damage overstated.** iPhone has no breadcrumb at the document level either (Session 121) and none at the corpus root, so the delta is three levels, not five — and of those, the volume screen's own title already names its series and period. The level that genuinely loses its ancestor is the **compilation**. Fixed there in #902. |
| **M-2** (HIGH, macOS) | per-document tools are singletons that "cross-wire" between document windows | **Singletons confirmed; the cross-wiring is largely FIXED.** Both doc comments the finding quotes as evidence are records of *shipped repairs* — one literally says "used to". Source Explorer renders a `noteSnapshot`, so a background `loadDocument` cannot reach an open explorer; the graph binds its global live, but every writer is a deliberate user open. So the live defect is **scene COUNT** (you cannot compare A's graph against B's), not silent cross-wiring, and the second reader adds that the **cold Window-menu path** is still exposed. Two corrections to scope: the **word cloud does not belong** in this finding (it is an app-level analysis window with its own scope picker, not a per-document tool), and the finding *under*-states its case — `SourceExplorerRequest` and `GraphWindowRequest` already exist and already ship value-based **on iPad** (#317). Cost: `openWindow.fronting(id:)` is id-only with ~20 call sites and a build-failing test, and a `WindowGroup(for:)` loses its automatic macOS Window-menu entry. |
| **M-3** (MEDIUM, macOS) | one Search window; result sets cannot be compared | **Singleton confirmed and unfixed, but "S" effort is refuted** — six shared-state couplings sit between here and a second window, plus an unpriced Window-menu regression and two test gates. And it needs an **owner decision first**: value-based windows reuse by request *equality*, but a Search window opens empty and is typed into, so what keys it is the actual design question. |
| **F-11 / F-13** (iPad) | five analytics sheets; the Search→Analytics hand-off teleports across tabs | **Mechanism exactly right, inventory wrong twice.** There are **six** analytics sheets plus the word cloud, not five, and **Archival Analytics is not presented by `BrowserView` at all** (#833 routes it through a hand-off). F-13 reproduces line for line, and the second reader found it is **three routes, not one**. |
| **F-25** (HIGH, iPad) | the semantic map is a sheet; the reader is buried inside it | **HOLDS, and is worse than the review or the first reader said — measured on a booted iPad Pro 13-inch.** The sheet reports **compact** width, so the 13-inch iPad ran the map's *phone* layout, and with the header at its default expanded state the Metal canvas was **~582×201pt — about 8% of the screen, for 314,483 documents**. The pushed document's Research rail then opened as a **third stacked sheet** over the map, because SwiftUI auto-presents `.inspector` as a sheet at compact width. Two review clauses are wrong: only **one** of the six sheets declares `.presentationSizing(.page)`, and the pushed document **does** offer Open in New Window. Fixed in #904. |
| **X-8** | Committed screenshots are stale | **Confirmed and load-bearing** — it is what made P-1 look real. Treat any screenshot-based finding as unverified until re-driven. |

**Standing rule from this program:** verify a finding against the current build before implementing
it. **Fourteen of the items above** would have produced wrong or wasted work if taken at face value — and
F-2 is the sharpest case yet, because there the finding is *true* and the obvious remedy is what
breaks.

### 1a. The screenshot ledger rule (X-8, CW-11)

X-8 asks for a rule: *chrome retired ⇒ shot stale*. This program has now supplied the evidence for
it three times over, each independently measured:

| finding | what the evidence showed | what was actually true |
|---|---|---|
| **P-1** | a Build-26 screenshot of Corpus Analytics clipping its controls | the chrome had been rebuilt — steppers became chips, a legend and a landscape hint were added — and nothing in the finding was on screen to clip |
| **P-4** | a figure showing a legend of six identical "Foreign Relations of the…" entries | `distilledVolumeLabel` fixed it on 2026-06-18, two months before the review shipped; over the shipped manifest all 552 labels are distinct |
| **F-24 / iPad shots** | four iPad captures predating #238 | the tab bar and navigation chrome they show no longer exist |

**The rule, stated so it can be followed:**

1. A screenshot is evidence about a **build**, not about the app. Every committed capture carries
   the build number it was taken from, in `Docs/screenshots/README.md`.
2. When a change **retires or reshapes chrome**, the shots showing that chrome are stale from that
   commit — not from whenever someone next notices. The commit that changes the chrome adds the row.
3. A finding whose only evidence is a screenshot is **unverified** until re-driven on the current
   build. This costs minutes; three of this program's findings would have cost a session each.

The re-captures themselves stay with the owner, by the standing convention that the owner takes
screenshots. What is automatable is the *ledger* — knowing which shots a change invalidated — and
that is a discipline in the commit, not a script.

---

## 2. Shipped

| Wave | PR | Contents |
|---|---|---|
| Wave 1 | [#889](https://github.com/joshbotts/FRUS-Explorer/pull/889) | Reader measure (70ch), header dedup, slice scale, map zoom |
| Wave 1 | [#890](https://github.com/joshbotts/FRUS-Explorer/pull/890) | Compact map cards, summary dedup, Print restored to ⌘P, Sync Error button |
| Wave 1 | [#891](https://github.com/joshbotts/FRUS-Explorer/pull/891) | P-1 disproved; chip-row overflow fade; F-12 facet inspector on iPad |
| CW-6a | [#892](https://github.com/joshbotts/FRUS-Explorer/pull/892) | iOS `.commands` (Document + Find), `DocumentFindPresenter` + toolbar Find, ⌥⌘↑/↓ page turn |
| (found in passing) | [#893](https://github.com/joshbotts/FRUS-Explorer/pull/893) | Onboarding Skip dead end; `AppRootRouter` extracted and tested |
| CW-6b | [#894](https://github.com/joshbotts/FRUS-Explorer/pull/894) | Rail `controlHelp` + tools info popover, iPad page-turn chevrons, semantic-map stranding fix |
| CW-7a | [#895](https://github.com/joshbotts/FRUS-Explorer/pull/895) | Map regions CSV + provenance; VoiceOver region list; figure refused in writing |
| CW-7b | [#896](https://github.com/joshbotts/FRUS-Explorer/pull/896) | Region tap + region card; `eraCounts` gets its first reader |
| CW-7c | [#897](https://github.com/joshbotts/FRUS-Explorer/pull/897) | Map Handoff (scope + lens), both platforms; activity-type registration test |
| CW-8a | [#898](https://github.com/joshbotts/FRUS-Explorer/pull/898) | Heat-matrix table route; chronology inflection |
| CW-11a | [#899](https://github.com/joshbotts/FRUS-Explorer/pull/899) | Research Guide door; Mac Settings search; the X-8 ledger rule |
| by-catch | [#901](https://github.com/joshbotts/FRUS-Explorer/pull/901) | Three missing sheet exits; Chronology range bar at accessibility sizes |
| CW-10a | [#902](https://github.com/joshbotts/FRUS-Explorer/pull/902) | Onboarding dock cap (F-5); compilation parent line (F-17) |
| CW-10b | [#903](https://github.com/joshbotts/FRUS-Explorer/pull/903) | Dead search-scope chip removed (M-10); Mac toolbar centre names its location (M-8) |
| CW-9a | [#904](https://github.com/joshbotts/FRUS-Explorer/pull/904) | The semantic map gets an iPad window (F-25) — the first analytics window scene on iOS |
| CW-9b | [#905](https://github.com/joshbotts/FRUS-Explorer/pull/905) | Corpus Analytics + Chronology windows; F-13's tab teleport removed |
| CW-9c | [#906](https://github.com/joshbotts/FRUS-Explorer/pull/906) | Archival Analytics window — the last surface whose request type already existed |
| CW-9d | [#907](https://github.com/joshbotts/FRUS-Explorer/pull/907) | Person Analytics window, keyed by Trends/Network (owner decision: #906 option 2) |
| P-8 | [#908](https://github.com/joshbotts/FRUS-Explorer/pull/908) | Archival Analytics' mode control folds to a menu on iPhone |
| F-3 | [#909](https://github.com/joshbotts/FRUS-Explorer/pull/909) | Saved searches + projects fill the iPad sidebar's empty column |
| F-2 (design) | [#910](https://github.com/joshbotts/FRUS-Explorer/pull/910) | The two-pane design, mapped and adversarially attacked — **not built**, see `F-2-two-pane-design.md` §5 |
| F-2 (probe) | [#911](https://github.com/joshbotts/FRUS-Explorer/pull/911) | Safe-area probe RUN: the nested-stack shape is viable; §6 has the numbers |
| F-2 (redesign) | [#912](https://github.com/joshbotts/FRUS-Explorer/pull/912) | §2's shape REFUTED on push; §7 is the replacement, and §7.6 names a cheaper thing to try first |
| F-2 (split probe) | [#913](https://github.com/joshbotts/FRUS-Explorer/pull/913) | §7.6 answered NO — the nested split empties itself in the sidebar representation; §7.1 is the design to build |
| F-2 | [#914](https://github.com/joshbotts/FRUS-Explorer/pull/914) | **§7.1 SHIPS** — Browse is two panes at wide iPad width; two oracles reworked pane-aware |
| F-2 (Research) | [#915](https://github.com/joshbotts/FRUS-Explorer/pull/915) | Research gets the same two-pane; **F-2 is now complete** |
| M-9 · M-3 · M-4 | [#916](https://github.com/joshbotts/FRUS-Explorer/pull/916) | Read-mode chevrons visible; M-3 closed by recorded decision; M-4 design brief; a live inert toggle found and fixed |
| CW-9e | [#917](https://github.com/joshbotts/FRUS-Explorer/pull/917) | Cross-Reference Analytics window — **F-11 complete, all six surfaces**; integration logged separately |
| stale comments | [#918](https://github.com/joshbotts/FRUS-Explorer/pull/918) | P-8's falsified comment retired; four stale "Used by" claims corrected; the class closed by a test |
| P-3 | [#919](https://github.com/joshbotts/FRUS-Explorer/pull/919) | The concordance keeps its columns and the phone scrolls to them — **the last compact-width finding** |
| M-2 (graph) | [#920](https://github.com/joshbotts/FRUS-Explorer/pull/920) | The Mac graph window is value-based — two documents' graphs at once; Source Explorer deferred with a reason |
| F-2 (document) | [#921](https://github.com/joshbotts/FRUS-Explorer/pull/921) | The level #914's probe stopped short of: a document in the detail pane made Browse **three** columns and left the reader 451.5pt. Design §8 |
| M-4 (3a) | [#922](https://github.com/joshbotts/FRUS-Explorer/pull/922) | The filter token row. Verifying the commissioned design found **three live defects**, incl. a front-matter toggle inert on macOS, and refuted "each token reopens its existing editor" for six of seven fields |
| M-4 (1b) | [#923](https://github.com/joshbotts/FRUS-Explorer/pull/923) | The titlebar toolbar; the readings become one Picker. Two design premises already false; a wiring audit found **reading its own doc comment** instead of the code |

---

## 3. Next: Wave 3

Wave 2 is complete. What remains, in the review's own order:

**CW-9 — the window model** (X-7). Verified in full (§1); **F-25 shipped in #904**, which is the
"analytics `WindowGroup`s on iPad, Semantic first" half of the item and proves the pattern on the
sharpest surface. What remains:

- ~~**F-11 is four surfaces of six done.**~~ **F-11 is complete, six of six** (§2: Person Analytics
  in #907, Cross-Reference Analytics in #917). The map (#904), Corpus Analytics and Chronology (#905),
  and Archival Analytics (#906) all had request types already, so each window cost a synthesised
  `Codable & Hashable` and a gate. **Person Analytics and Cross-Reference Analytics are what
  remain, and they are a decision rather than a port**: measured, they are the only two analytics
  surfaces that take *no parameters at all* — no init arguments, no deep-link hand-off, nothing a
  caller can pre-set. So a window value for either carries no information, and the choice is:

  1. **An empty marker request** — every value equal, so `openWindow(value:)` always focuses one
     window. Correct semantics for a parameterless surface, and the smallest change.
  2. **A mode-carrying request** — `PersonAnalyticsMode` is `.trends` / `.network`, so a reader
     could put the rankings dashboard and the co-mention graph side by side. That is a real
     comparative use on an iPad, but it is a **new feature**, it changes the views' initialisers
     and their state seeding, and nobody asked for it.

  **Owner decision 2026-08-15: option 2, for Person Analytics.** Shipped in #907 —
  `PersonAnalyticsRequest` carries the mode, so Trends and Network open as two windows, and the
  Browse menu becomes a submenu of the two halves where windows are available (without it the
  mode-carrying request would be theoretical: the menu could only ever have opened Trends).
  ~~**Cross-Reference Analytics was not covered by that decision and remains a sheet**~~ — it has no
  mode enum of its own, so option 2 has nothing to key on there and only option 1 applies. **Option 1
  shipped in #917 (CW-9e)**: `CrossReferenceAnalyticsRequest` is the empty marker, and the surface
  is a window on iPad (`FRUSExplorerApp.swift:1637`).
- ~~**M-2, rescoped by measurement.**~~ COMPLETE (graph #920, Source Explorer W-2b). The word
  cloud stayed out (app-level, not per-document). W-2b's conversion follows the graph's shape —
  `WindowGroup(id:for:)`, nil request = the #363 tri-mode cold default, the rail opens by value —
  with one addition the graph needed too: a request-backed window is DEAF to `sourceNoteFocusID`
  and `pendingNARALookup` (reacting to the global signals is the cross-wiring M-2 names), and the
  NARA route keeps its id-based fronting because its payload rides `pendingNARALookup`, not a
  document request. **W-2b also paid #920's unhonoured promise**: "the explicit command below"
  never existed, so the graph's cold Window-menu door was silently gone — both conversions now
  share a `CommandGroup(before: .windowArrangement)` cold-door pair, pinned by `coldDoorsExist`.
- ~~**M-3 needs an owner decision before code**~~ **Decided 2026-08-15 and recorded in #916: the
  Mac Search window stays a singleton.** The question was: what keys a Search window that opens empty and is
  typed into? Value-based windows reuse by request equality, and an empty request is the same
  empty request.
- **A consequence of #904, now measured twice.** The map window is a real scene, so iPadOS restores
  it and the app can relaunch showing the map with no tab bar. Scenario 10 handles both entry
  states rather than assuming a cold start — and in #907 the same behaviour showed its second face:
  the scenario **leaked its window into the next test**, which launched inside the restored map,
  found no Browse tab, and failed. It passed in isolation, which is the signature of leaked state
  rather than a defect in either test. Scenario 10 now closes the window before it returns. **Any
  future test that opens a window owes the same courtesy** — sheets never needed it, scenes do.

**CW-10 — chrome and width.** Verified in full (§1); **F-5 and F-17 shipped in #902**. What remains,
with the constraint that makes each one bigger than it looks:

- ~~**F-2 (the width cap) needs an owner decision, not an implementation.**~~ **Decided and shipped —
  two-pane at regular width (§3a; #914, #915, #921).** The finding is true — no
  root is capped and no helper exists — but the obvious fix is measurably wrong: framing a
  NavigationStack-root `List` turns `.insetGrouped` into a floating card and costs `.plain` its
  edge-to-edge separators and swipe-action extents, and no `List` in this app is capped that way
  today. The real options are (a) cap the *row content* rather than the list, (b) adopt a
  two-pane shape at regular width per `CollectionEditorView.iPadCollectionLayout`, or (c) decide
  full-width lists are correct on iPad, as Apple's own Settings and Mail are. That is a design
  call.
- ~~**F-3 (`TabSection`s) needs a tab-identity model first.**~~ **Shipped in #909 as a sidebar
  footer instead (§3a).** `TabSection` sits in a
  `@TabContentBuilder`, so the extraction must conform to **`TabContent`**, and no such type
  exists in the repo — this is new ground rather than an adoption.
- **Mac W-8/W-9.** M-10 and M-8 shipped in #903 (§5). ~~**M-4** (the Search window's ten
  hover-explained icon toggles and its five-buttons-that-want-to-be-a-picker) and **M-9**
  (Read-mode paging is hover-only edge chevrons) are what remain, and both genuinely want a Mac in
  front of someone.~~ **Both shipped**: M-9 in #916, M-4 in #922 (the token row) and #923 (the
  titlebar toolbar). The owner's by-eye check of each is in §0.

**CW-12, first program: macOS text scaling (Mac W-11 / M-5) — CONVERTED at W-2c, and the
premise re-baselined.** M-5's "262 deferred sites" was exact when written and stale when
scheduled: 150 had evaporated in the Settings/History consolidations (`FRUSSettingsView` — the
file M-5 leads with — was at ZERO), while `SearchSheet` had GROWN by 13 because the convention
existed and nothing enforced it. The real remaining debt was **112 sites in two files**
(SearchSheet 58, SupportingViews 54) plus 11 in MacDocumentView/MainWindowView. All converted —
by a **macOS column added to `FRUSTheme`'s table**, because the iOS column (body = 17) resolves
1–3 pt smaller on macOS and would have shrunk the chrome; the macOS mapping (11 → `.subheadline`,
12 → `.callout`, 13 → `.body`, ≤10 → `.caption2`, 14–15 → `.title3`) preserves today's sizes at
the default setting and gains scaling. Two carve-outs stay fixed with their reasons at the site
(the width-budgeted monospaced identity pill; the chevron in a fixed 34×34 hit circle), and
`MacTextScalingAuditTests` pins zero-literal on the converted files AND the carve-outs' presence,
so the list cannot silently regrow. **Recorded debt, not converted here**: ~37 sites accrued
since the worklist in 7 untracked files (ResearchRailView 7, MacCorpusBrowserWindow 7,
CollectionCompositionRows 7 — incl. two fractional `11.5`s — ArchivalNetworkView 5, CorpusView 4,
PersonCoMentionGraphView 4, CrossReferenceAnalyticsView 3); the graph-canvas ones are likely
LEAVE-FIXED per the worklist's canvas rule, the rest are ordinary chrome debt.

**CW-12, third program: the iPad probes (iPad W-11 / F-18, F-19, F-20, #657) — RUN at W-2d.**

- **F-18 PROBED, and the feared failure does not exist on iPadOS 26.5.** Driven on the iPad Pro
  13-inch simulator in Full Screen Apps mode: `supportsMultipleWindows` reports true — **and it
  is truthful**. The rail-header window button opened a real second fullscreen window (the
  standalone document scene, reached via the app switcher); the mode changes how windows are
  ARRANGED, not whether scenes can open. No fallback needed; the scene-table comment now records
  the probe instead of "unprobed".
- **F-19 FIXED.** The permanent spinner's two hidden causes are now recorded (`LoadGate`) and
  stated: a nil `downloadManager` shows the #753 `BootPlaceholderView` and RETRIES when the
  manager arrives (the old `bootstrapViewModel` could not — it guards on `vm == nil` and the vm
  exists from the first attempt); a missing volume says "Volume Not Downloaded" with the volume
  named and the Browse route. Fixed inside `DocumentView`, so every presentation — tab, push,
  restored Stage-Manager window — shares it.
- **F-20 FIXED.** `pendingSecondProjectNudge` is a `Handoff<UUID>` addressed to the window the
  project was created in; the modifier presents only when addressed (macOS's single Settings
  instance passes through), so a Stage-Manager setup shows the alert once. Dismissal still
  clears the shared slot — the nudge stays one-shot.
- ~~**#657 stays owner-lane**: the device backtrace (plan item B-1) cannot be captured from these
  sessions; the badge mitigation remains "a suspect removed, not a proven fix".~~ **#657 closed on
  2026-08-18**, confirmed fixed on build 43.

**CW-11 — the rest of the documentation sweep.** The ledger rule is written (§1a), the guide
doors shipped, and **the W-2 prep is done (W-2e)**: `Docs/screenshots/SHOT-LIST-2026-08.md` stages
#1081's whole sweep as four capture sessions (iPad full-corpus, fresh-install offline, macOS,
README heroes) with per-shot routes and content contracts — and `Docs/screenshots/README.md` was
REPAIRED first: six of the owner's editorial directives had been committed as body text instead of
applied (one had eaten the macOS "Captured" sentence's opening line, another spliced a bullet
mid-sentence), recovered from the pre-#1085 git history and applied as edits. ~~What remains is the
**captures themselves** — the owner's by standing convention — plus the caption corrections that
depend on them.~~ **The captures were made and #1081 closed on 2026-09-23** (PR #1355). What has
gone stale since is in §0.

**CW-12, second program: the window-fronting audit (Mac W-12 / M-1) — RE-RUN 2026-08-27 (W-2e),
verdict CLEAN.** 74 fronting sites + 27 value sites paired both ways against the scene table with
empty set-difference; zero bare `openWindow(id:)`. Two blind spots named, one now guarded
(`projectHomeMappedIdsAreDeclared` pins the runtime-id mapping; `openAuxWindow`'s generic call
stays a recorded re-check). Record + per-release procedure:
`Window-Fronting-Audit-2026-08-27.md`. **With this, W-2's four owed items are all discharged**
(slice poles W-2a #1106, M-2's Source Explorer half W-2b #1107, CW-12's three programs W-2c/d/e,
CW-11 prep here).

> **Owner decision 2026-08-16: the re-captures were deliberately held.** *(Superseded 2026-08-23 —
> see the note below.)* Wave 2 changed the shape of

…and immediately after that block:

> **Lifted 2026-08-23/24.** The hold ended with issue **#1081**, whose owner decision treats *every*
> committed capture as stale and lists all 13 live `[SCREENSHOT` placeholders (11 iOS, 2 macOS) plus
> every referenced embed. `Plan-Of-Record-2026-08-23.md` §4 records the capture lane as **unblocked
> 2026-08-24**. What remains here under W-2 is the *prep* — the shot list — not the hold.
> five surfaces (Browse and Research two-pane, the concordance viewport, the Search window's token
> row and its new titlebar), and #900 will change a sixth. Capturing now would produce a second
> stale set — which is X-8, the finding that made P-1 look real, repeated on purpose. **Screenshots
> resume once the UI settles**, and until then any screenshot-based claim stays unverified by rule.

**Carried over, each with its reason:**

- ~~**P-3**~~ — shipped in #919, and the design turned out to be a **viewport** rather than a
  compact form. The lines already carry a 60-character radius; a phone was showing about a quarter
  of it. The view's own header forbids a phone-specific arrangement ("a concordance whose columns
  differ between platforms is a concordance that cannot be compared across them"), so the geometry
  is identical everywhere and only the narrow screen scrolls to it.
- **P-8's actual defect** — Archival Analytics' mode picker truncates to `Col… Net… Flo… You…` and
  is the only analytics dashboard with no size-class awareness at all. Folding four visible
  segments into a menu costs a tap and the at-a-glance sense that four views exist: **the owner's
  call**, not one to infer.
- ~~**Semantic map slice poles in Handoff**~~ — SHIPPED (W-2a): the `requestedPoles` deferral
  exists (a completed pair arriving before `prepare()` is remembered and re-applied by the view's
  `.task`, beside the deferred-reveal retry; the index-independent same-volume refusal still fires
  pre-load), and `SemanticMapRequest` carries `axisNegativeVolumeID`/`axisPositiveVolumeID` — both
  poles or neither — through Handoff `userInfo`, window identity, and the continuation dedupe key.
  One discovery en route: the model's missing-centroid branch had started ROLLING BACK the early
  pole and posting `semanticMap.axis.noSummary` — a confident diagnosis of the wrong cause during
  a load — so the pre-deferral failure was a wrong message, not merely the half-drawn card the
  `AppActivityTypes` comment described. That comment is corrected with the fix.
- ~~Two by-catch items found while driving~~ — **shipped in #901**, and the count was wrong: it was
  *three* missing Done buttons, not two. See §5.

## 3a. Owner decisions taken 2026-08-15

Recorded here because each one closes a question a later session would otherwise re-open, and two
of them overrule the recommendation I gave.

| Question | Decision | What it means |
|---|---|---|
| **F-2** — iPad width discipline, given that capping a root `List` breaks its native style | **Two-pane at regular width** — SHIPPED — Browse in #914, Research in #915, as §7.1 after two shapes were refuted by measurement (#912 nested stack, #913 nested split), and **corrected at the document level in #921**: the Research rail is a third column, so the reader was left 451.5pt on a 13-inch iPad (design §8). **Complete.** | Browse and Research gain a list + detail layout following `CollectionEditorView.iPadCollectionLayout` (`:734`, reached via `if sizeClass == .regular` at `:518`). Must honour the #238 rule: a plain `HStack` of two panes, **never** a nested `NavigationSplitView`. This is the largest of the four options and was chosen over my recommendation of capping row content — so the row-content cap is NOT a fallback to drift into; if the two-pane shape proves wrong, that is a new decision. |
| **F-3** — what populates the iPad tab sidebar | **Saved searches + projects** | Shipped in #909, **as a sidebar footer rather than the `TabSection`s the review names**. `TabSection`'s children must be `Tab`s carrying the selection binding's type, and that binding is `@SceneStorage("frus.selectedTab") var selectedTab: AppTab` — persisted across launches and threaded through `openTab` / `consumePendingTab` / `seedActiveTab` and ~20 hand-off sites. So `TabSection` costs a change to how the app remembers where you were, in exchange for a shortcut list. There is also a semantic objection that decided it: a saved search is not a peer of Browse and Search, it is a shortcut that *runs* in the Search tab. If true `TabSection`s are ever wanted, the identity widening is the prerequisite. |
| **M-4** (HIGH, macOS) | ten hover-explained icon toggles; "opens at minWidth 640" | **Holds on five of six points.** The window opens at **820** (640 is the resize floor); the sort bar has **11** controls not 8; only **four** are icon-only; and "meaning delivered exclusively via `.help`" is **true for sighted users, false for VoiceOver** — every icon-only button carries a state-dependent `accessibilityLabel`. Two things the finding misses entirely: one SF Symbol convention (`X` vs `X.fill`) carries **two contradictory meanings** in the same window, and the segmented picker it calls an iOS pattern **already ships inside this window's own Advanced popover**. Brief: `M-4-mac-search-chrome-brief.md`. |
| **P-8's real defect** — Archival Analytics' mode picker truncating to `Col… Net… Flo… You…` | **Menu at compact width** | Shipped in #908. Half the stated cost was recovered for free: a `.menu`-style `Picker` still shows its current selection as its label, so the reader keeps the sense of *which* view they are in — only the sense that four exist is traded for the extra tap. |
| **What comes next** | **CW-9, the window model** | Ahead of implementing F-2, the Mac chrome items (M-4/M-9), and F-3. |

## 4. By-catch: what driving the app found that the review did not (#901)

> **Naming correction.** PR #901 called itself "CW-12". The review's own master worklist already
> uses CW-12 for *"Programs and gates: macOS text scaling, window-fronting audit, iPad probes"*,
> which is unrelated and unstarted. Nothing in #901 belongs to that item. By-catch is filed by PR
> number here rather than given a CW number it would have to share.

Neither of these is in the review package. Both were found by using the app, which is the argument
for driving it rather than reading it.

**Three analytics sheets had no exit, not two.** `PersonAnalyticsView`, `CrossReferenceAnalyticsView`
*and* `SemanticAnalyticsView` shipped with no Done button, against four siblings that have had one
since they shipped. The semantic map was the sharpest case and for a reason particular to it: the
interactive swipe-down needs a drag the sheet can claim, and the map puts a
`DragGesture(minimumDistance: 1)` on its canvas for panning — so a drag begun anywhere on the
canvas, which is most of the sheet, pans the map instead of dismissing it.

The regression test reads `BrowserView`'s own `.sheet` presentations rather than naming the views,
so the seventh sheet added without an exit fails on the commit that adds it. All three fixes were
mutation-tested.

**The Chronology range bar overflowed at accessibility text sizes, and now there is a test for it.**
`UIObstructionTests` scenario 8 is the suite's first Dynamic Type check. Two things about it are
worth carrying forward:

1. **It is iPhone-only, and that is measured.** Running the pre-fix layout on an iPad Pro 13-inch
   *passes* — the row fits at accessibility-large on a 1032pt canvas, so the assertions hold whether
   or not the bug is present. A green iPad run would have looked like verification and meant
   nothing. The skip says so.
2. **The defect, quantified by the mutation run**: on an iPhone 17 at accessibility-large the Show
   button lands at **x = 409.7 in a 402pt window** — past the trailing edge entirely, squeezed to
   32pt wide and 174pt tall. The From field ran off the leading edge at the same time, which is why
   the test checks both ends.

**A tooling note that cost most of this session** — sharpened after #901, because the first version
of this paragraph understated it. Three simulators share the name "iPhone 17" and three share
"iPad Pro 13-inch (M5)", and they are **one per installed runtime** (iOS 26.3 / 26.4 / 26.5) rather
than stray clones. So a name-based `-destination` is nondeterministic in **both identity and iOS
version**: successive runs land on different UDIDs, and a run that lands on a wedged one fails with
`Busy ("Application failed preflight checks")`, which reads exactly like a test failure. One
mutation result was misread that way before the destination was pinned.

**Pin `-destination "id=<UDID>"` for any A/B or any result you will report**, and list the UDIDs with
their runtimes beside them:

```bash
xcrun simctl list devices available | awk '/^-- iOS/{rt=$0} /iPhone 17 \(/{print rt" | "$0}'
```

Cure a wedged device with `simctl erase <UDID>` — a shutdown/boot pair does **not** clear it, which
was verified here by running a pre-existing scenario as a control and watching it fail identically.

## 5. Two Mac findings that needed no Mac — shipped in #903

Both were checked against the current build during CW-10 and neither needed the macOS UI to fix or
to test, contrary to this file's earlier framing that CW-10's Mac half was uniformly the owner's.
Only **M-4** (Search-window chrome) and **M-9** (Read-mode paging) genuinely need a Mac in front of
someone.

**M-10 — the search-scope chip wired to nothing. CONFIRMED, and more cleanly than stated.**
`MacSearchViewModel.scopeCollections` (:124) is a bare stored property carrying the comment
`// deferred to future session`, and it has **exactly one reader in the whole codebase: the chip's
own binding** at `SearchSheet.swift:727`. Every sibling scope has a `didSet` projecting into
`parameters` and `filterVM`. Toggling Collections therefore changes nothing, and the only
disclosure is `.help` hover text — on the one platform where a user need never hover. The repo's
no-silent-no-ops standard gives three outcomes: it works, it is disabled with a visible reason, or
it does not ship. Removing the chip and the dead property is the smallest honest one, and it also
relieves the row density M-4 complains about.

**M-8 — the raw ID in the title bar. WRONG AS WRITTEN, and the correction improves the fix.** The
finding says the document's title "is relegated to `.help` hover". It is not:
`MacDocumentView.swift:1237` already sets `.navigationTitle` to the header, under a comment that
says so. The real defect is narrower — the toolbar's centre repeats identity the window title
already gives in human form, and its tooltip repeats it a third time. So the remedy is not "show
the title", it is **make the centre say what the title does not**: which volume, and where in it.
`ChronologyViewModel.distilledVolumeLabel` is the existing short form, already rendered by
Chronology and Cross-Reference Analytics — and now by the compilation parent line (#902).

## 6. Verification constraints

Carry these into any session that claims something is verified.

- **No hardware keyboard on the simulator.** Menu-bar presence and every ⌘-shortcut from #892 are
  **unverified by me** and owed to the owner on a Magic Keyboard iPad — including whether iPadOS
  shows a duplicate Find entry now that both the app menu and `UIFindInteraction` bind ⌘F.
- **macOS UI is not drivable in these sessions** (computer-use access for the app was declined).
  Every PR lists its macOS checks explicitly; they remain the owner's.
- **`-showBuildSettings` returns the macOS product dir** when the scheme builds both modules.
  Install to a simulator from `Debug-iphonesimulator/`, and check the binary's architecture —
  installing the Mac build onto a simulator succeeds silently and then fails to launch.
- **Clean builds only** for warning claims; an incremental build does not recompile the files that
  would warn, and the `FRUSExplorer` scheme builds both platform modules.
