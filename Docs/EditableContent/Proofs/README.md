# Export proofs (`Docs/EditableContent/Proofs/`)

A proof is an export's finished text, as a reader gets it: the plate printed under a figure (the Word Cloud's image
prints a one-line caption instead) and the preamble at the head of its CSV, with real values, for the analytics exports
built on `AnalyticsProvenance`. Each paragraph is followed by its number, what it is on the plate, and the keys of the
strings it was built from, so a sentence can be traced to the block that holds it in this folder's parent. The owner
reviews this text rather than the templates (`Planning/App-Copy-Strategy-2026-12-04.md`, §3.2; row Copy-1 of the plan
of record).

**Do not edit a proof by hand.** `ExportProofTests` (`FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift`) writes
them. To change what a proof says, change the app's text, then run, from the repository:

```bash
swift test --filter ExportProofTests
```

That run rewrites every proof whose text has moved and fails once, naming each; read `git diff
Docs/EditableContent/Proofs/`, and commit the proofs with the change that moved them. The next run passes. Xcode's
run of the unit target compares the same text and never writes, so a change that moves a proof fails the unit target
until its proofs are rewritten.

**A change to an export's text, or to a bundled file a proof reads, owes its proofs.** Each proof's head names the
bundled files it reads, and what it takes as given: the counts the device's own index answers, the ranks the
graph's figure names, and the reader's choices on screen.

## The proofs

| File | What it holds |
|---|---|
| [semantic-map.md](semantic-map.md) | The semantic map's figure and regions CSV: the whole series, a working corpus of three volumes, a president's term, figures of part of the map, a scope of volumes (row L126), and one kind of source shown alone (row L217) |
| [series-chronology.md](series-chronology.md) | The series' chronology, figure and table, in the same three situations, and with one kind of source shown alone (row L217) |
| [series-cross-references.md](series-cross-references.md) | The series' cross-reference graph, figure and most-cited table, in the same three situations, with figures of part of the graph, a scope of volumes (row L126), and one kind of source shown alone (row L217) |
| [about-the-series.md](about-the-series.md) | About the Series' four dashboards: the whole series, a subseries and its years, a subject |
| [archival-analytics.md](archival-analytics.md) | Archival Analytics: the ranking's figure, and the library's, the network's, the flows' and a timeline's CSVs |
| [corpus-analytics.md](corpus-analytics.md) | Corpus Analytics: a term by year, two terms by decade, a working corpus by volume |
| [cross-reference-analytics.md](cross-reference-analytics.md) | Cross-Reference Analytics' four charts, as the screen opens and over a working corpus |
| [person-analytics.md](person-analytics.md) | Person Analytics' three charts, by year and by decade as a share of documents, and with a share left out (row L206) |
| [word-cloud.md](word-cloud.md) | The Word Cloud's image caption and CSV: the whole corpus, and a working corpus by frequency and by keyness |
| [trip-packet.md](trip-packet.md) | An Archives Visit plan's packet: the whole plan with every deliverable, one repository's slice (row Copy-5), and records listed with their boxes, the National Archives' by series, two libraries', a lot's, an agency's and the CIA's (row L182) |
| [collection-blocks.md](collection-blocks.md) | A collection's generated blocks, each where it prints its sentences: the eight telegrams of 1946, vol. VI, and the Note on the Text (row Copy-5) |
| [method-appendix.md](method-appendix.md) | The method appendix: the research export's query log as Markdown and CSV, and a collection's appendix, over one project's trail (row Copy-5) |

**Every figure prints a short plate, but for a word cloud's** (the maps' since row Copy-3, the owner's answers 284, 287
and 288, decisions 591, 604 and 605, and the others' since row Copy-5, all in 1.1): the title, the facts line, the owner's
paragraphs on what the figure covers and how to read it, under a scope a paragraph on what the figure colors, labels, counts or
draws of it, a source line naming the volumes and their publisher, and a pointer to the method, which is in the CSV below it.
After a map's plate, its proof says what the figure's PNG and PDF metadata hold. The two manuals tell a reader of the plate
under *Before you publish a figure alone* (row L214, the owner's answer 1105).

Every proof is written under one fixed host: FRUS Explorer 1.1, in English (United States), the Gregorian calendar
and UTC, exported on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces, so a proof reads
the same from macOS and from the iOS simulator. The proofs are Apple's rendering, so the suite is compiled only where
Darwin is.

## Screen proofs (`Screens/`)

`Screens/` holds the text a reader reads on the app's main paths, Search, the reader, Collections and the first run,
as the kit builds it from a screen's values (row Copy-6m; the owner's decision on #2196, answer 352, moved those
screens' sentences built from counts, states or conditions into the kit). `ScreenProofTests`
(`FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift`) writes them as `ExportProofTests` writes the exports', and
the same rules hold: do not edit one by hand, and rewrite them from the repository with:

```bash
swift test --filter ScreenProofTests
```

Each section is a state a reader can be in, and each quotation is what a screen shows in it, followed by its number
in the section, what it is on the screen, and its keys, found as an export's are. A text that differs by platform is
quoted once for iPhone and iPad and once for the Mac. What a view draws itself, its titles, buttons and menus, is not
proofed, and neither is a sentence still built in an app file; a
proof notes one where its screen shows it, and the census of visible text, once a release, records the rest
([../Census/](../Census/README.md)).
`ScreenProofTests.everyKeyIsProofed` fails when a key of the files these sentences are built from is named in no
proof, so a sentence added to one of those files owes its proof a quotation.

| File | What it holds |
|---|---|
| [Screens/search.md](Screens/search.md) | Search: the results' count, the empty library, a search that finds nothing, the Query Inspector, Facets, Checklist Mode, saving results as a working corpus, searching within results, selecting results, and what VoiceOver says when a search finishes |
| [Screens/reader.md](Screens/reader.md) | The reader: a missing volume, a cross-reference into a volume not downloaded, a person's mentions, tagging several documents at once, and the cross-reference graph when it can't read the index |
| [Screens/collections.md](Screens/collections.md) | Collections: the list, a collection's preview, Add Documents, adding from Search or the reader, and what an export will hold |
| [Screens/first-run.md](Screens/first-run.md) | The first run's three steps, and its offline banner |

## How the app's own text gets in

The kit's builders are called as the app calls them. Every export's statement is built in the kit: Corpus,
Cross-Reference and Person Analytics' and the Word Cloud's moved there from their views in row Copy-1b (decision 524
of the plan of record). The app's strings a proof prints, the titles and axis labels a view or a dashboard passes the
kit, are copied with their keys in `ExportProofAppStrings.swift`, because the package's run reads no app source.
Xcode's run holds the copy to the app (`ExportProofAppStringsTests`): each value to the app's literal for its key, each
copied call to the keys it passes, each default and argument a proof relies on to the source, and each function that
turns a screen's state into a builder's arguments to the SHA-256 of its source. A failure there prints the lines to
paste, after the proof's copy is brought to the app.

## How a paragraph's keys are found

The keys under a paragraph are read from its text, not traced through the code. The suite takes the strings of the
files an export is built from, reads each default value as a pattern, a placeholder standing for any text or number,
and matches it against the paragraph. A key is listed where its value is one of the paragraph's parts whole (a facts line's parts between
` · `, a CSV field's name and value), or is found inside the paragraph with at least three words of its own. Keys
whose strings print the same words are listed together, joined with ` = `, since the text cannot tell them apart.

A value whose words lie wholly inside the words of another value found in the same paragraph is part of that value,
and is not listed: "Department of State" inside the credit, "Scope" inside a caveat that opens "Scope:". Neither is a
value that only fits a sentence a longer one wrote, because its placeholder took the longer one's extra words: "%@
documents" in "Mentioned in 37 indexed documents", or "This figure only colors the %@." in a sentence that goes on to
say how many of them it shows. Each place a value fits is judged by itself, so a value that fits two sentences is
listed for the one it wrote (row L126). The suite's `ExportProofKeyMatcher` has the other two rules, for a value that
opens on a placeholder and for glue such as "%1$@ and %2$@".

## Not proofed

- **The semantic-map film's `provenance.txt`** (`SemanticMapFrameSequence.provenanceText`): nothing in the app calls
  it, so no reader gets it.

`EditableContentKeyTests` reads only the files directly inside `Docs/EditableContent/`, so it does not read this
folder, as it does not read `History/`.
