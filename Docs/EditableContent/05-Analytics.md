# EditableContent — Analytics — Corpus, Person, Cross-Reference, Chronology, Word Cloud, semantic map

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers §5, §12, §13, §18.2, §18.6, parts of §14. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 666 blocks · no ✎ edits held or changed · no ⚑ wording issues

---

## 5. Analytics — Explanatory Captions & Info Popovers

*The "About …" info popovers and figure captions across the analytics features, plus the methods statement that travels inside an exported chart's CSV. Multi-sentence explanatory copy that teaches how to read each visualization.*

---

### About the Graph popover

#### What the graph shows

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.what.title | popover item title — the heading above is this string -->

What the graph shows

<!-- END SOURCE: graph.info.what.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.graphInfoPopoverContent | lines: 1655–1656 | key: graph.info.what.body -->

Nodes are either FRUS documents or archival locations of documents referenced in FRUS documents. Light blue nodes represent incoming cross-references from other FRUS documents. Orange nodes represent outgoing cross-references to other FRUS documents. Teal nodes with the building icon represent outgoing archival references. Gray nodes are 2nd- or 3rd-degree neighbors. Larger nodes have more connections in the volumes you’ve indexed. Each arrow points at the document being cited.

<!-- END SOURCE: graph.info.what.body -->

#### Edge context

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.edges.title | popover item title — the heading above is this string -->

Edge context

<!-- END SOURCE: graph.info.edges.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.graphInfoPopoverContent | lines: 1661–1662 | key: graph.info.edges.body -->

Wherever feasible, lines between nodes carry the original footnote or editorial-note text that contains the reference that connects them. Hover over or tap the middle of a line to read it. A thicker line means the two documents are linked by several separate references.

<!-- END SOURCE: graph.info.edges.body -->

#### Timeline and Network layouts

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.timeline.title | popover item title — the heading above is this string -->

Timeline and Network layouts

<!-- END SOURCE: graph.info.timeline.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.graphInfoPopoverContent | lines: 1667–1668 | key: graph.info.timeline.body -->

Timeline mode places each document at its date along a horizontal time axis. Outgoing references usually sit to the left, since they are earlier. Incoming references usually sit to the right, since they are later. A cited page number sits at the dates of the documents printed on it. The app places and labels a document or page in a volume you have not downloaded at the dates it can access from its existing data, often only its enclosing volume’s span. Documents with no recorded date go in the Undated column. Network mode arranges nodes by their connections alone.

<!-- END SOURCE: graph.info.timeline.body -->

#### Depth

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.degree.title | popover item title — the heading above is this string -->

Depth

<!-- END SOURCE: graph.info.degree.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.graphInfoPopoverContent | lines: 1629–1630 | key: graph.info.degree.body -->

1 hop shows only direct references to and from the central document. 2 hops adds the neighbors of those documents. 3 hops extends one hop further. Resize the window to see denser graphs more clearly.

<!-- END SOURCE: graph.info.degree.body -->

#### The same, on iPhone, which has no window to resize

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.depthHelp(resizesWindow:) | lines: 1631–1632 | key: graph.info.degree.body.phone | shared: iPhone -->

1 hop shows only direct references to and from the central document. 2 hops adds the neighbors of those documents. 3 hops extends one hop further.

<!-- END SOURCE: graph.info.degree.body.phone -->

#### The same, on every device: what the groups are

*These two sentences follow either of the two above, in the same paragraph.*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.depthHelp(resizesWindow:) | lines: 1633–1634 | key: graph.info.degree.groups | shared: iOS+macOS (single edit point) -->

Where there isn’t room for every document, the graph draws them in groups: by volume, by their volumes’ years, or, on the timeline, by date. Select a group to open it.

<!-- END SOURCE: graph.info.degree.groups -->

#### Navigating the graph

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.interact.title | popover item title — the heading above is this string -->

Navigating the graph

<!-- END SOURCE: graph.info.interact.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.interactHelp | lines: 1615–1616 | key: graph.info.interact.body.v2 | shared: macOS (the iPhone and iPad text is the next block, #1481) -->

<!-- Repointed from graph.info.interact.body after the 2026-08-23 docs pass bumped the key to
     .v2 (the teal-node and three-citation-kinds paragraphs) but left this in-place block on the
     dead key. The §14 copy carries the change rationale; this is the section’s editing surface,
     the same in-place + §14 pairing the archival.info.weights.* keys use. -->

Click a node to see its details. Right-click to recenter the graph on that document or open it in the main window. Use drag to pan.

Teal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).

This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.

<!-- END SOURCE: graph.info.interact.body.v2 -->

> Same string also in §14 (Cross-Reference Graph) — edit one copy only.

#### Navigating the graph — iPhone and iPad

<!-- #1481 (2026-09-30): the touch text, split from the Mac’s under `#if os(macOS)`. Its first
     paragraph is the one you wrote in the 2026-09-21 box under the Mac block, with two changes you
     confirmed on 2026-09-30 — “Tap” for “Click”, and “or open it” for “or open it in the main window”,
     since on iOS that menu item opens the document over the graph; its other two are the ones you
     wrote in the #1481 slot. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.interactHelp | lines: 1618–1619 | key: graph.info.interact.body.ios | shared: iOS -->

Tap a node to see its details. Long-press to recenter the graph on that document or open it. Use pinch-to-zoom and drag to pan.

Teal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).

This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.

<!-- END SOURCE: graph.info.interact.body.ios -->

#### The node menu’s open item — Mac, and iPhone and iPad

<!-- #1481, your decision D9 (lane GRAPH, 2026-10-01): the long-press menu’s item is named for what
     it does on each platform. On the Mac it opens the document in the main window; on iPhone and
     iPad it opens the document inside the graph’s own sheet or window, as the node panel’s
     “View Document” button does, so it takes that button’s words. The help above (“or open it”)
     describes both. The same two labels name the open item in a reference-list row’s long-press
     or right-click menu (the graph’s List view on iPhone, the side panel on iPad and the Mac),
     which does the same thing; until review round 1 that row read “Open in Main Window” on iPhone
     and iPad too. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.openDocumentActionName | lines: 1596–1596 | key: graph.contextMenu.openDocument | shared: macOS -->

Open in Main Window

<!-- END SOURCE: graph.contextMenu.openDocument -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.openDocumentActionName | lines: 1598–1598 | key: graph.contextMenu.openDocument.ios | shared: iOS -->

View Document

<!-- END SOURCE: graph.contextMenu.openDocument.ios -->

#### Undownloaded volumes

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.undownloaded.title | popover item title — the heading above is this string -->

Undownloaded volumes

<!-- END SOURCE: graph.info.undownloaded.title -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.graphInfoPopoverContent | lines: 1683–1684 | key: graph.info.undownloaded.body -->

A reference can point to a document in a volume you have not downloaded. The graph still shows it, because the connection was recorded when the citing volume was indexed. Those nodes have a dashed border and a struck-through cloud icon. Select one to download its volume from the info panel.

Using bundled series-wide cross-reference data, the app displays documents that cite this one even when their volumes are not on your device. They carry a dashed border and appear without titles or footnote text until you download their volumes; an orange banner at the top of the graph counts them. The 2nd- and 3rd-degree neighbors come only from volumes you have indexed, so download and index more volumes to fill in those links.

<!-- END SOURCE: graph.info.undownloaded.body -->

#### When the graph can't read the index

*What the graph shows under its title, **The Graph Didn’t Load** (**Graph Error** until row L176, the owner’s answer 838), when it can't read this device's index, in the document's graph and in its volume's: the store's error in a reader's words (row Copy-6m; L114's finding, the owner's answer 255). Until then it showed the store's own message, such as “CrossReferenceStore: query failed — database is locked”, which a debug build still prints to the console. The first sentence is for a read that failed, the second for an index that couldn't be opened.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceStore.swift | CrossReferenceError.errorDescription | lines: 1830–1831 | key: crossReference.error.read | shared: iOS+macOS -->

The app couldn’t read the cross-references from this device’s index. Try again in a moment, or index the volume again if this keeps happening.

<!-- END SOURCE: crossReference.error.read -->

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceStore.swift | CrossReferenceError.errorDescription | lines: 1827–1828 | key: crossReference.error.open | shared: iOS+macOS -->

The app couldn’t open this device’s index to read the cross-references. Try again in a moment, or index the volume again if this keeps happening.

<!-- END SOURCE: crossReference.error.open -->

#### The network of people, when the app can’t read the people

**Under the title “The Graph Didn’t Load”, as the two above are. Until row L176 (the owner’s answer 838) the graph printed the system’s own message, a code included. Since row L210 it stands wherever the app can’t read the people, each of which said that there were none: under *This List Didn’t Load* in Browse’s People and in Merge With…; in a volume’s own list of persons, on a person’s page and under the button there that merges two; under *This Chart Didn’t Load* in Person Analytics, in its search, and under *Export Failed* there, where a table of people would have been saved with its last column empty; on the sheet for a person selected in a document; and in a volume scope, under Add Volumes By….**

<!-- SOURCE: FRUSCoreKit/Models/PersonMentionStore.swift | PersonMentionError.errorDescription | lines: 1718–1719 | key: personMention.error.read | shared: iOS+macOS (single edit point) -->

The app couldn’t read the people in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: personMention.error.read -->

---

### A document’s graph, in groups

*Where a graph has no room for every document, it draws them in groups (row L190 of the plan of record from 2026-12-26, #2427, your answer 1014: “In groups”). A click or a tap opens one. The list beside the graph, what VoiceOver reads and the two saves have every document, whatever is in groups.*

#### The line over the graph

*Beside **Depth** on the Mac and an iPad, and over the graph on an iPhone. The count is the next block’s, or documents alone. Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.note(documents:pages:locale:) | lines: 111–111 | key: graph.groups.note %@ | shared: iOS+macOS (single edit point) -->

%@, in groups. Select one to open it. *(“844 documents and 98 pages, in groups. Select one to open it.”)*

<!-- END SOURCE: graph.groups.note %@ -->

#### What it counts, where the graph has cited pages too

*A group’s own name begins so too. Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.countPhrase(documents:pages:locale:) | lines: 98–98 | key: graph.groups.documentsAndPages %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ and %2$@ *(“115 documents and 4 pages”)*

<!-- END SOURCE: graph.groups.documentsAndPages %@ %@ -->

#### The pages

*Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.countPhrase(documents:pages:locale:) | lines: 94–95 | keys: graph.groups.pages.one %@, graph.groups.pages.many %@ | shared: iOS+macOS (single edit point) -->

**One:** %@ page

**More:** %@ pages

<!-- END SOURCE: graph.groups.pages.one %@/.many %@ -->

#### The button that closes every open group

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | GraphGroupsNote.closeName | lines: 2287–2287 | key: graph.groups.close | shared: iOS+macOS (single edit point) -->

Close Groups

<!-- END SOURCE: graph.groups.close -->

#### A group’s menu, and what VoiceOver says it does

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.openGroupName | lines: 1580–1580 | key: graph.contextMenu.openGroup | shared: iOS+macOS (single edit point) -->

Open Group

<!-- END SOURCE: graph.contextMenu.openGroup -->

#### A group of one volume’s documents

*On the Mac a group’s name shows in the panel beside the graph while the pointer rests on it. On the graph its label is shorter, on three lines: “1951”, “vol. I” and “119 docs”. Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.title(locale:) | lines: 124–124 | key: graph.group.volume %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ from %2$@ *(“115 documents and 4 pages from FRUS, 1951, vol. I”)*

<!-- END SOURCE: graph.group.volume %@ %@ -->

#### A group of several volumes, by their years

*Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.title(locale:) | lines: 126–126 | key: graph.group.years %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ from the volumes of %2$@ *(“306 documents and 20 pages from the volumes of 1952–1954”)*

<!-- END SOURCE: graph.group.years %@ %@ -->

#### A group on the timeline, by its documents’ dates

*Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphGroups.swift | DisplayGroup.title(locale:) | lines: 129–129 | key: graph.group.dates %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@, %2$@ *(“150 documents and 22 pages, 1949–1950”)*

<!-- END SOURCE: graph.group.dates %@ %@ -->

#### The key’s word for the gray circles

*The longer key had it, and since row L190 the shorter one has it too, on an iPhone and in the Mac’s window as it opens (your answer 1020). The reference list’s section is **Further Hops**.*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphKey.fartherItem | lines: 2416–2417 | key: graph.legend.extended | shared: iOS+macOS (single edit point) -->

Further hops

<!-- END SOURCE: graph.legend.extended -->

---

### A document’s graph, by dates (L217)

*A calendar at the end of the strip under the timeline opens **Dates**, with **From**, **To** and **Clear Dates**, which are Series Maps’ own (§13.13; your answer 1127). These are the words under the two days.*

#### Before a day is chosen

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDates.swift | CrossReferenceGraphDisplay.datesRule | lines: 93–93 | key: graph.dates.rule | shared: iOS+macOS (single edit point) -->

The timeline will show only the documents dated from the first day to the last.

<!-- END SOURCE: graph.dates.rule -->

#### After

*`%1$@` is how many of the graph’s documents are dated in the range, and `%2$@` how many it has, or in the last two `%1$@` is how many it has. The last is the range in words: “dated from October 16 to November 20, 1962”, or “dated October 22, 1962”. A document with no date stays in the Undated column, and isn’t counted. Keep every `%1$@`, `%2$@` and `%3$@` exactly as written.*

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDates.swift | CrossReferenceGraphDisplay.datesSentence(dated:of:in:locale:) | lines: 108–115 | keys: graph.dates.many %@ %@ %@, graph.dates.one %@ %@, graph.dates.none %@ %@ | shared: iOS+macOS (single edit point) -->

**More:** The timeline shows the %1$@ of its %2$@ documents %3$@.

**One:** The timeline shows the one of its %1$@ documents %2$@.

**None:** None of the timeline’s %1$@ documents is %2$@.

<!-- END SOURCE: graph.dates.many/.one/.none -->

#### What VoiceOver adds after it reads the strip’s name

*The name is “Timeline range filter”. It used to add “Drag to zoom the timeline to a date range; use the clear button to reset”.*

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | TimelineBrushView.brushTrack(fullRange:) | lines: 2621–2622 | key: graph.brush.a11y.hint | shared: iOS+macOS (single edit point) -->

Shows part of the timeline. Choose its days in Dates.

<!-- END SOURCE: graph.brush.a11y.hint -->

---

### Cross-Reference Graph — Save As (#1990)

*The graph’s two saves, added by row L42 of the plan of record from 2026-11-25 (2026-11-27): a **Save As** menu in the graph’s toolbar and in a bar under its reference list, whose **Working Corpus…** asks before it saves every document the graph holds as drawn as a working corpus, and whose **Archives Visit…** opens the Add to Archives Visit picker over the same documents with a line of its own. The question’s message is the corpus’s description, the coverage line every corpus shows (“142 of 267 documents indexed on this device”), and the lines below; the picker’s line follows its own “Adding 143 documents: archival sources + unprinted references — ”. A corpus’s name and description are stored with it, so a change here reaches the next save, not one already made.*

#### `graph.save.menu`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.saveAsName | lines: 1584–1584 | key: graph.save.menu -->

Save As

<!-- END SOURCE: graph.save.menu -->

*The menu’s name, in the graph’s toolbar and in the bar under the reference list; VoiceOver reads it, and an iPad’s toolbar overflow shows it.*

#### `graph.save.menu.help`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.saveMenu | lines: 495–496 | key: graph.save.menu.help -->

Save the graph’s documents as a working corpus, or add them to an Archives Visit

<!-- END SOURCE: graph.save.menu.help -->

*The Save As menu’s tooltip on the Mac, and its VoiceOver hint.*

#### `graph.save.corpus`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | GraphSaveMenuItems | lines: 2727–2727 | key: graph.save.corpus -->

Working Corpus…

<!-- END SOURCE: graph.save.corpus -->

*The menu’s first item.*

#### `graph.save.visit`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | GraphSaveMenuItems | lines: 2731–2731 | key: graph.save.visit -->

Archives Visit…

<!-- END SOURCE: graph.save.visit -->

*The menu’s second item, which opens the Add to Archives Visit picker.*

#### `workingCorpus.capture.confirm.title`

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | WorkingCorpusSaveModifier | lines: 293–293 | key: workingCorpus.capture.confirm.title -->

Save as Working Corpus?

<!-- END SOURCE: workingCorpus.capture.confirm.title -->

*The question before a working corpus is saved from the graph (and, after L56, from Chronology). Its message is the source description, the coverage line, the line below when the save keeps fewer than it holds, and the cited-pages line.*

#### `workingCorpus.capture.truncated %@ %@`

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.truncationLine(locale:) | lines: 515–516 | key: workingCorpus.capture.truncated %@ %@ -->

Saving the first %1$@ of %2$@.

<!-- END SOURCE: workingCorpus.capture.truncated %@ %@ -->

*In the question, when a capture holds more than a working corpus keeps (15,000 documents). No graph the records name comes near it.*

#### `workingCorpus.capture.saved %@`

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.outcome(savedName:) | lines: 575–576 | key: workingCorpus.capture.saved %@ -->

Saved as the working corpus “%@”

<!-- END SOURCE: workingCorpus.capture.saved %@ -->

*The toast after the save; VoiceOver hears it. `%@` is the corpus’s name.*

#### `workingCorpus.capture.failed`

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusCapture.outcome(savedName:) | lines: 572–573 | key: workingCorpus.capture.failed -->

The working corpus could not be saved.

<!-- END SOURCE: workingCorpus.capture.failed -->

*The toast when the save fails.*

#### `graph.save.subject %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.subject(documentLabel:) | lines: 1401–1401 | key: graph.save.subject %@ -->

Cross-references of %@

<!-- END SOURCE: graph.save.subject %@ -->

*What a corpus’s name begins with, before ` — ` and the moment of the save, and the name the picker’s New row gives a visit. `%@` is the graph’s document, its volume and number: *FRUS, 1952–1954, vol. II, pt. 1, Doc. 16*. Until row L176 the volume was its file, *frus1952-54v02p1*, and what was saved before keeps that name.*

#### `graph.save.source %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.sourceDescription(documentLabel:) | lines: 1411–1412 | key: graph.save.source %@ %@ -->

Cross-reference graph of %1$@, at %2$@

<!-- END SOURCE: graph.save.source %@ %@ -->

*The corpus’s description, which the corpora lists and the exports show, and the question’s first line. `%1$@` is the graph’s document, `%2$@` its depth, one of the three below.*

#### `graph.save.source.dated %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.dated(_:) | lines: 1419–1420 | key: graph.save.source.dated %@ %@ -->

%1$@, dated %2$@

<!-- END SOURCE: graph.save.source.dated %@ %@ -->

*The description, or the picker’s line, when a date range is brushed on the timeline: `%1$@` the words above, `%2$@` the range’s two days.*

#### `graph.save.depth.one`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1375–1375 | key: graph.save.depth.one -->

one hop

<!-- END SOURCE: graph.save.depth.one -->

*The depth, in the description and the picker’s line.*

#### `graph.save.depth.two`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1376–1376 | key: graph.save.depth.two -->

two hops

<!-- END SOURCE: graph.save.depth.two -->

*As above.*

#### `graph.save.depth.three`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1377–1377 | key: graph.save.depth.three -->

three hops

<!-- END SOURCE: graph.save.depth.three -->

*As above.*

#### `graph.save.depth.n.one`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1378–1378 | key: graph.save.depth.n.one -->

%@ hop

<!-- END SOURCE: graph.save.depth.n.one -->

*A depth the graph does not offer today, written as a count.*

#### `graph.save.depth.n.many`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.depthPhrase | lines: 1379–1379 | key: graph.save.depth.n.many -->

%@ hops

<!-- END SOURCE: graph.save.depth.n.many -->

*As above.*

#### `graph.save.empty`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.nothingToSave | lines: 1442–1443 | key: graph.save.empty -->

The graph has no document in the dates you’ve chosen on the timeline, so there is nothing to save.

<!-- END SOURCE: graph.save.empty -->

*The toast when a brushed range takes in no document, dated or undated, so neither save has anything to take.*

#### `graph.save.pages.one %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.pagesNote(locale:) | lines: 1455–1456 | key: graph.save.pages.one %@ -->

The graph’s %@ cited page could not be resolved to a document and is left out.

<!-- END SOURCE: graph.save.pages.one %@ -->

*The question’s last line when the graph holds a cited page node, which opens nothing and is no document.*

#### `graph.save.pages.many %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.pagesNote(locale:) | lines: 1457–1458 | key: graph.save.pages.many %@ -->

The graph’s %@ cited pages could not be resolved to documents and are left out.

<!-- END SOURCE: graph.save.pages.many %@ -->

*As above, for more than one.*

#### `graph.save.visit.source %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1489–1490 | key: graph.save.visit.source %@ %@ -->

from the cross-reference graph of %1$@, at %2$@

<!-- END SOURCE: graph.save.visit.source %@ %@ -->

*The picker’s line begins with it, after the picker’s own “Adding 143 documents: archival sources + unprinted references — ”, so it starts in lower case.*

#### `graph.save.visit.whole %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1505–1506 | key: graph.save.visit.whole %@ -->

On this device a visit of these documents lists %@

<!-- END SOURCE: graph.save.visit.whole %@ -->

*The line’s second sentence when every document is in a volume this device has indexed. `%@` is the count of targets below.*

#### `graph.save.visit.partial %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1500–1501 | key: graph.save.visit.partial %@ %@ -->

On this device a visit of these documents lists %1$@, from the %2$@ indexed here

<!-- END SOURCE: graph.save.visit.partial %@ %@ -->

*The second sentence otherwise: `%1$@` the targets, `%2$@` the documents in volumes indexed here, the only ones a visit reads.*

#### `graph.save.visit.targets.one %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1495–1495 | key: graph.save.visit.targets.one %@ -->

%@ target

<!-- END SOURCE: graph.save.visit.targets.one %@ -->

*The count in the second sentence.*

#### `graph.save.visit.targets.many %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1496–1496 | key: graph.save.visit.targets.many %@ -->

%@ targets

<!-- END SOURCE: graph.save.visit.targets.many %@ -->

*As above.*

#### `graph.save.visit.classes.listed.one %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1511–1512 | key: graph.save.visit.classes.listed.one %@ -->

The graph’s %@ central-file class is among them

<!-- END SOURCE: graph.save.visit.classes.listed.one %@ -->

*The line’s last sentence, where the graph draws a central-file class: a visit lists every class a document’s footnotes cite, as the graph draws one for each (L63, decision 235). “Them” is the targets of the sentence before. `%@` is the graph’s classes.*

#### `graph.save.visit.classes.listed.many %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1513–1514 | key: graph.save.visit.classes.listed.many %@ -->

The graph’s %@ central-file classes are among them

<!-- END SOURCE: graph.save.visit.classes.listed.many %@ -->

*As above, for more than one class.*

#### `graph.save.visit.classes.partial.one %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1521–1522 | key: graph.save.visit.classes.partial.one %@ %@ -->

Of the graph’s %1$@ central-file class, it lists %2$@

<!-- END SOURCE: graph.save.visit.classes.partial.one %@ %@ -->

*The last sentence instead, where a visit lists fewer of the graph’s classes than it draws, which only a volume indexed again between the graph’s read and the line’s can leave. “It” is the visit of the sentence before. `%1$@` is the graph’s classes, `%2$@` how many of them a visit lists; the count follows the verb, so nothing has to agree with it.*

#### `graph.save.visit.classes.partial.many %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | lines: 1523–1524 | key: graph.save.visit.classes.partial.many %@ %@ -->

Of the graph’s %1$@ central-file classes, it lists %2$@

<!-- END SOURCE: graph.save.visit.classes.partial.many %@ %@ -->

*As above, for more than one class.*

#### `graph.save.visit.classes.one %@ %@`

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: L63 (decision 235) made a footnote’s
> central-file class a target of a visit, so the line now says the graph’s classes are among the targets
> (`graph.save.visit.classes.listed.one %@`, above). Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | key: graph.save.visit.classes.one %@ %@ -->

A footnote’s central-file class is a target only where a document’s own source note names it: %2$@ of the graph’s %1$@ class

<!-- END SOURCE: graph.save.visit.classes.one %@ %@ -->

*L42’s last sentence, until L63: a visit’s footnote channel left the class out (#784’s scope), so a class was a target only where a document’s own source note named it. `%1$@` was the graph’s classes, `%2$@` how many of them were targets.*

#### `graph.save.visit.classes.many %@ %@`

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: L63 (decision 235) made a footnote’s
> central-file class a target of a visit, so the line now says the graph’s classes are among the targets
> (`graph.save.visit.classes.listed.many %@`, above). Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitBasis(documentLabel:preview:locale:) | key: graph.save.visit.classes.many %@ %@ -->

A footnote’s central-file class is a target only where a document’s own source note names it: %2$@ of the graph’s %1$@ classes

<!-- END SOURCE: graph.save.visit.classes.many %@ %@ -->

*As above, for more than one class.*

#### `graph.save.visit.added.one %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitOutcome(documentCount:planName:locale:) | lines: 1552–1553 | key: graph.save.visit.added.one %@ %@ -->

Added %1$@ document to “%2$@”

<!-- END SOURCE: graph.save.visit.added.one %@ %@ -->

*The toast after the add; VoiceOver hears it. `%2$@` is the visit’s name.*

#### `graph.save.visit.added.many %@ %@`

<!-- SOURCE: FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | CrossReferenceGraphCapture.visitOutcome(documentCount:planName:locale:) | lines: 1554–1555 | key: graph.save.visit.added.many %@ %@ -->

Added %1$@ documents to “%2$@”

<!-- END SOURCE: graph.save.visit.added.many %@ %@ -->

*As above, for more than one document.*

---

### Word Cloud — Info Popover ("About the Word Cloud")
<!-- Toolbar info popover; iOS+macOS use the same WordCloudView.swift toolbar (one file, shared across platforms). -->

#### Word Cloud info — What you're seeing

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.shows.title | popover item title — the heading above is this string -->

What you’re seeing

<!-- END SOURCE: wordcloud.info.shows.title -->

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which names the scope over the device’s index “all the volumes you’ve indexed”, where “the whole corpus” read as
> the whole series. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | key: wordcloud.info.shows.detail.v2 -->

The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, working corpus, or the whole corpus. “Size words by” chooses what the sizes mean.

<!-- END SOURCE: wordcloud.info.shows.detail.v2 -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | lines: 1618–1619 | key: wordcloud.info.shows.detail.v3 -->

The meaningful terms in the chosen scope: a document, volume, subseries, collection, tag, saved search, volume scope, working corpus, subject, date range, or all the volumes you’ve indexed. A cloud counts everything printed with a document, including its source note and footnotes, so some of the words are the editors’. Frequency and Distinctive choose what the sizes mean.

<!-- END SOURCE: wordcloud.info.shows.detail.v3 -->

> Same string also in §14 (Word cloud) — edit one copy only.

#### Word Cloud info — Lenses

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.lenses.title | popover item title — the heading above is this string -->

Lenses

<!-- END SOURCE: wordcloud.info.lenses.title -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | lines: 1635–1636 | key: wordcloud.info.lenses.detail -->

Each lens narrows the cloud to one kind of word. People, Places, and Organizations show names; Topics, Actions, and Descriptors show nouns, verbs, and adjectives. This device’s language analysis picks those out, and it gets some wrong. Concepts and Sentiment show only the words on the app’s own lists.

<!-- END SOURCE: wordcloud.info.lenses.detail -->

#### Word Cloud info — What's filtered out

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.filters.title | popover item title — the heading above is this string -->

What’s filtered out

<!-- END SOURCE: wordcloud.info.filters.title -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | lines: 1639–1640 | key: wordcloud.info.filters.detail -->

Common words like “the” and “which” are always removed. So are diplomatic words like “telegram,” markings like “secret,” and the names of months and weekdays, unless you turn those filters off in Settings → Word Cloud. A word’s own menu can hide it from this cloud until you next open it; Show hidden words, in the Options menu, brings it back sooner. A word’s menu can also hide it from every cloud, or from one lens. A word hidden that way stays hidden until you remove it from Hidden Words, in the same settings.

<!-- END SOURCE: wordcloud.info.filters.detail -->

#### Word Cloud info — Selecting a word

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.tap.title | popover item title — the heading above is this string -->

Selecting a word

<!-- END SOURCE: wordcloud.info.tap.title -->

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says Corpus Analytics charts the term “across all the volumes you’ve indexed”, where “across the whole
> corpus” read as the whole series. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | key: wordcloud.info.tap.detail -->

Charts how often that term appears across the whole corpus in Corpus Analytics; the word’s menu also offers a scoped chart and a direct Search.

<!-- END SOURCE: wordcloud.info.tap.detail -->

> ⚠️ **RETIRED — editing this block has no effect.** L194 (your answer 1023) replaced it with the next
> block, which says that the menu searches too, and that every form the cloud counts is looked for.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | key: wordcloud.info.tap.detail.v2 -->

Charts how often that term appears across all the volumes you’ve indexed, in Corpus Analytics; the word’s menu also offers a scoped chart and a direct Search.

<!-- END SOURCE: wordcloud.info.tap.detail.v2 -->

*(L194; your answers 1016, 1017 and 1023.)*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | toolbarContent FeatureInfoItem | lines: 1643–1644 | key: wordcloud.info.tap.detail.v3 -->

Charts how often the word appears in all the volumes you’ve indexed, in Corpus Analytics. The word’s menu can also search those volumes for it, and can chart it or search for it in this cloud’s documents alone. A cloud counts “said” under “say,” so all of these look for every form of the word that the cloud counts. Search’s field then reads: say OR said.

<!-- END SOURCE: wordcloud.info.tap.detail.v3 -->

#### A word's menu — a chart of it in the cloud's own documents

*(The last four are new with L194; your answers 751 and 1016. A cloud of every indexed volume has no such item, nor has one of a single document, or of the days of Chronology.)*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/CloudWordPlace.swift | CloudWordPlace.analyzeLabel | lines: 163–177 | keys: wordcloud.word.analyze.volume, wordcloud.word.analyze.subseries, wordcloud.word.analyze.customScope, wordcloud.word.analyze.subject, wordcloud.word.analyze.workingCorpus, wordcloud.word.analyze.tag, wordcloud.word.analyze.collection, wordcloud.word.analyze.savedSearch -->

**A volume:** Analyze within this volume

**A subseries:** Analyze within this subseries

**One of your volume scopes:** Analyze within this scope

**A subject:** Analyze within this subject

**A working corpus:** Analyze within this corpus

**A tag:** Analyze within this tag

**A collection:** Analyze within this collection

**A saved search:** Analyze within this saved search

<!-- END SOURCE: wordcloud.word.analyze.* -->

#### A word's menu — a search for it in the cloud's own documents

*(New with L194; your answers 751 and 1016.)*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/CloudWordPlace.swift | CloudWordPlace.searchLabel | lines: 187–203 | keys: wordcloud.word.search.volume, wordcloud.word.search.subseries, wordcloud.word.search.customScope, wordcloud.word.search.subject, wordcloud.word.search.workingCorpus, wordcloud.word.search.tag, wordcloud.word.search.collection, wordcloud.word.search.savedSearch, wordcloud.word.search.dates -->

**A volume:** Search within this volume

**A subseries:** Search within this subseries

**One of your volume scopes:** Search within this scope

**A subject:** Search within this subject

**A working corpus:** Search within this corpus

**A tag:** Search within this tag

**A collection:** Search within this collection

**A saved search:** Search within this saved search

**The days of Chronology:** Search within these dates

<!-- END SOURCE: wordcloud.word.search.* -->

### Word Cloud Settings — section footers

<!-- Shared surface note: WordCloudSettingsView is a single shared SwiftUI view used on both iOS and macOS (differs only by a #if os(macOS) .formStyle); each footer key below is a single edit point across both platforms. -->

#### Filtering footer — classification markings

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | filteringSection footer | lines: 165–166 | key: settings.wordcloud.markings.footer | shared: iOS+macOS (single edit point) -->

Classification markings include terms like “Top Secret” and “Confidential,” precedence words like “Priority” and “Immediate,” and month names. These words describe the handling of a document, not its content. Left in, they crowd the cloud, especially the named-entity lenses.

<!-- END SOURCE: settings.wordcloud.markings.footer -->

#### Thresholds footer

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | thresholdsSection footer | lines: 195–196 | key: settings.wordcloud.thresholds.footer | shared: iOS+macOS (single edit point) -->

Drops terms shorter than the minimum length, and terms appearing fewer than the minimum number of times. Raising either option results in a sparser cloud of stronger terms. Occurrences are counted across the whole scope before the top terms are picked, so raising the minimum count may thin a “long tail” you never see rather than the sample above.

<!-- END SOURCE: settings.wordcloud.thresholds.footer -->

#### Appearance footer

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | appearanceSection footer | lines: 221–222 | key: settings.wordcloud.appearance.footer | shared: iOS+macOS (single edit point) -->

Choose the typeface the cloud is drawn in and how tightly its words pack together. Compact fits more terms; airy spaces them out for legibility. These settings apply on this device only.

<!-- END SOURCE: settings.wordcloud.appearance.footer -->

#### Hidden-words footer — "Every cloud" scope

<!-- S-5b merged the two hidden-words sections into one editor with an "Applies to" scope picker; these two footers are now the two branches of `StopListScope.footer`, not two separate sections. -->

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | StopListScope.footer (.allLenses) | lines: 352–353 | key: settings.wordcloud.global.footer | shared: iOS+macOS (single edit point) -->

The app leaves these words out of every word cloud, as it does common words like “the” and “which.”

<!-- END SOURCE: settings.wordcloud.global.footer -->

#### Hidden-words footer — single-lens scope

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | StopListScope.footer (.lens) | lines: 355–356 | key: settings.wordcloud.lens.footer | shared: iOS+macOS (single edit point) -->

The app leaves these words out only in the lens you chose. Use it for a word the app keeps getting wrong there, such as a name it takes for a place.

<!-- END SOURCE: settings.wordcloud.lens.footer -->


#### Sample footer — where the preview's terms come from

<!-- S-5b. Two branches of `WordCloudBench.provenance`, chosen by whether a cached cloud was found. -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudBench.swift | WordCloudBench.provenance | lines: 210–211 | key: settings.wordcloud.bench.source.cached | shared: iOS+macOS (single edit point) -->

Sampled from the last word cloud the app counted for a subseries, a subject, a date range, or all your indexed volumes, with All terms chosen.

<!-- END SOURCE: settings.wordcloud.bench.source.cached -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudBench.swift | WordCloudBench.provenance | lines: 212–213 | key: settings.wordcloud.bench.source.canned | shared: iOS+macOS (single edit point) -->

These are example words. Open a word cloud of a subseries, a subject, a date range, or all your indexed volumes, with All terms chosen, and the sample comes from it instead.

<!-- END SOURCE: settings.wordcloud.bench.source.canned -->

#### Word cloud bench — the terms a sample keeps
<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudBench.swift | lines: 197–200 | keys: settings.wordcloud.bench.keeps.one, settings.wordcloud.bench.keeps.many -->

*Interpolated with the sample’s terms, which choose the form, and the number kept.*

**One:** Keeps %2$@ of %1$@ term in this sample

**More:** Keeps %2$@ of %1$@ terms in this sample

<!-- END SOURCE: settings.wordcloud.bench.keeps.one/.many -->

#### Sample empty state — the settings keep nothing

<!-- SOURCE: FRUSExplorer/Settings/WordCloudSettingsView.swift | sampleSection | lines: 125–126 | key: settings.wordcloud.sample.none | shared: iOS+macOS (single edit point) -->

These settings keep nothing from the sample. Lower a threshold or turn a filter off.

<!-- END SOURCE: settings.wordcloud.sample.none -->

---

### Chronology
<!-- Toolbar info popover; iOS+macOS use the same ChronologyView.swift toolbar (one file, shared across platforms). -->

#### What you're seeing

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | key: chronology.info.shows.title | popover item title — the heading above is this string -->

What you’re seeing

<!-- END SOURCE: chronology.info.shows.title -->

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView toolbar FeatureInfoItem | lines: 1302–1303 | key: chronology.info.shows.detail -->

Every indexed document whose date falls within your selected range, grouped into date segments that become less precise (days → months → years) as the range widens.

<!-- END SOURCE: chronology.info.shows.detail -->

#### How dates work

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | key: chronology.info.dates.title | popover item title — the heading above is this string -->

How dates work

<!-- END SOURCE: chronology.info.dates.title -->

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView toolbar FeatureInfoItem | lines: 1306–1307 | key: chronology.info.dates.detail -->

Each document sits at its TEI date, and is shown no more precisely than its source supports — with the editor’s annotated precision (day/month/year) and certainty (exact vs. approximate) preserved.

<!-- END SOURCE: chronology.info.dates.detail -->

#### The distribution chart

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | key: chronology.info.chart.title | popover item title — the heading above is this string -->

The distribution chart

<!-- END SOURCE: chronology.info.chart.title -->

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView toolbar FeatureInfoItem | lines: 1310–1311 | key: chronology.info.chart.detail -->

The stacked chart color-codes documents by source volume (the top volumes, then a gray “Other”). Use the chart-colors menu to choose how many volumes get a distinct color.

<!-- END SOURCE: chronology.info.chart.detail -->

#### Wide ranges

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | key: chronology.info.cap.title | popover item title — the heading above is this string -->

Wide ranges

<!-- END SOURCE: chronology.info.cap.title -->

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyCopy.swift | ChronologyCopy.wideRanges(locale:) | lines: 43–44 | key: chronology.info.cap.detail.v2 %@ -->

The list stops at %@ documents. The chart and the count above it cover the whole range. *(The number is 5,000. L176, your answer 839.)*

<!-- END SOURCE: chronology.info.cap.detail.v2 %@ -->

### Chronology — Save as Working Corpus (L56)

*Chronology’s save of a range, added by row L56 of the plan of record from 2026-11-25 (2026-11-27, decisions 184 and 185): **Save as Working Corpus…**, in the **This Range** menu of Chronology’s toolbar, asks before it saves every document whose dates overlap the range the screen shows, and a toast says what it did. The question’s title and the toast are the cross-reference graph’s (`workingCorpus.capture.confirm.title` and `workingCorpus.capture.saved %@`, under *Cross-Reference Graph — Save As (#1990)* above). Its message is the corpus’s description, the coverage line every corpus shows (“1,195 of 1,195 documents indexed on this device”), and the lines below. A corpus’s name and description are stored with it, so a change here reaches the next save, not one already made.*

#### `chronology.rangeMenu`

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1290–1290 | key: chronology.rangeMenu -->

This Range

<!-- END SOURCE: chronology.rangeMenu -->

*The toolbar’s menu of the range’s three actions: Search in this range, Word Cloud for this range and Save as Working Corpus…, the first two in their words of before (`chronology.searchRange`, `chronology.wordcloud`). It takes the place Word Cloud for this range had as an item of its own: a sixth item moved Done and About Chronology into an iPhone’s overflow menu at the default text size. A named `Label`, so VoiceOver reads it and a bar too narrow for it lists it by name in its overflow.*

#### `chronology.rangeMenu.help`

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1293–1294 | key: chronology.rangeMenu.help -->

Search in the displayed date range, build a word cloud from it, or save it as a working corpus

<!-- END SOURCE: chronology.rangeMenu.help -->

*The menu’s tooltip on the Mac.*

#### `chronology.saveCorpus`

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | lines: 1285–1285 | key: chronology.saveCorpus -->

Save as Working Corpus…

<!-- END SOURCE: chronology.saveCorpus -->

*The last item of the toolbar’s This Range menu, after the two hand-offs. Offered whenever the range the screen shows holds a document of any kind; the hand-offs need one dated inside it.*

#### `chronology.saveCorpus.help`

> ⚠️ **RETIRED — editing this block has no effect.** Row L196 took it out (your answer 1035): it was the item’s
> tooltip, and a Mac’s menu draws none, so nobody read it. Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.toolbarContent | key: chronology.saveCorpus.help -->

Save every document of the displayed date range as a working corpus

<!-- END SOURCE: chronology.saveCorpus.help -->

#### `chronology.save.subject %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.subject(locale:) | lines: 189–189 | key: chronology.save.subject %@ -->

Chronology, %@

<!-- END SOURCE: chronology.save.subject %@ -->

*The corpus’s name, before ` — ` and the capture’s stamp: “Chronology, Oct 1 – 31, 1962 — Nov 27, 2026 at 5:22 PM”. The %@ is the range’s two days in the reader’s own date format; over 15,000 documents it is the shorter range the save names.*

#### `chronology.save.source %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.sourceDescription(locale:) | lines: 199–200 | key: chronology.save.source %@ -->

Chronology, %@: every document whose dates overlap the range

<!-- END SOURCE: chronology.save.source %@ -->

*The corpus’s description, which the corpus lists and the exports print, and the question’s first line, with a full stop after it. It is enough to make the set again: the same two days in Chronology, all three kinds of document.*

#### `chronology.save.kind.inside.one %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 245–245 | key: chronology.save.kind.inside.one %@ -->

%@ is dated inside the range

<!-- END SOURCE: chronology.save.kind.inside.one %@ -->

*The first of the sentence of kinds, singular. The sentence lists the kinds the save holds, joined “, ” and “, and ”, with a full stop: “500 are dated inside the range, 25 extend beyond the range, and 670 span more than a year.” A kind it holds none of is left out.*

#### `chronology.save.kind.inside.many %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 246–246 | key: chronology.save.kind.inside.many %@ -->

%@ are dated inside the range

<!-- END SOURCE: chronology.save.kind.inside.many %@ -->

*The same, plural: the documents the date sections list.*

#### `chronology.save.kind.beyond.one %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 252–252 | key: chronology.save.kind.beyond.one %@ -->

%@ extends beyond the range

<!-- END SOURCE: chronology.save.kind.beyond.one %@ -->

*Singular: a document whose dates begin before the range or end after it, which the screen lists under its “extend beyond this range” chip.*

#### `chronology.save.kind.beyond.many %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 253–253 | key: chronology.save.kind.beyond.many %@ -->

%@ extend beyond the range

<!-- END SOURCE: chronology.save.kind.beyond.many %@ -->

*The same, plural.*

#### `chronology.save.kind.spanning.one %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 259–259 | key: chronology.save.kind.spanning.one %@ -->

%@ spans more than a year

<!-- END SOURCE: chronology.save.kind.spanning.one %@ -->

*Singular: a document whose dates span more than a year, mostly an editorial note, which the screen lists under its “span more than a year” chip.*

#### `chronology.save.kind.spanning.many %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.kindsSentence(locale:) | lines: 260–260 | key: chronology.save.kind.spanning.many %@ -->

%@ span more than a year

<!-- END SOURCE: chronology.save.kind.spanning.many %@ -->

*The same, plural.*

#### `chronology.save.cut %@ %@ %@ %@ %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.cutSentence(locale:) | lines: 275–276 | key: chronology.save.cut %@ %@ %@ %@ %@ -->

%1$@ holds %2$@ documents, more than the %3$@ a working corpus keeps, so the save ends on %4$@, the last whole day that fits. To save the rest, save again from %5$@.

<!-- END SOURCE: chronology.save.cut %@ %@ %@ %@ %@ -->

*Said before a save of a range that holds more than a corpus keeps, after the coverage line: the range the screen shows, its count, the budget, the day the save ends on and the day after it. “Jan 1, 1944 – Dec 31, 1945 holds 20,927 documents, more than the 15,000 a working corpus keeps, so the save ends on …” on a device with the whole series, where any one year fits.*

#### `chronology.save.legendFilter`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.legendFilterSentence | lines: 287–288 | key: chronology.save.legendFilter -->

This saves every volume’s documents in the range, not just the ones you’re showing.

<!-- END SOURCE: chronology.save.legendFilter -->

*The question’s last line while a tap on the chart’s legend narrows the list to one volume, or to the volumes folded into Other (decision 185).*

#### `chronology.save.empty`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.nothingToSave | lines: 294–295 | key: chronology.save.empty -->

The range holds no document, so there is nothing to save.

<!-- END SOURCE: chronology.save.empty -->

*The toast in place of the question when the range’s documents have gone since the screen loaded, as a volume removed would leave it: the item is offered only over a range that holds one.*

#### `chronology.save.firstDayOver %@ %@ %@`

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyRangeSave.swift | ChronologyRangeSave.firstDayOverLimitSentence(day:count:limit:locale:) | lines: 310–311 | key: chronology.save.firstDayOver %@ %@ %@ -->

The range cannot be saved: its first day with documents, %1$@, holds %2$@ of them, more than the %3$@ a working corpus keeps.

<!-- END SOURCE: chronology.save.firstDayOver %@ %@ %@ -->

*The toast in place of the question when no whole day of the range fits, since the documents of its first day with any are already more than a corpus keeps. No range of the series comes near it: no day is overlapped by more than 1,507 documents with the whole series indexed.*

### Source Explorer
<!-- Shared static FeatureInfoButton.sourceExplorer in FRUSTheme; consumed by both SourceExplorerView (iOS) and MacSourceExplorerView (macOS). Edit once in FRUSTheme.swift to change both. -->

#### What you're seeing

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: source.explorer.info.shows.title | popover item title — the heading above is this string -->

What you’re seeing

<!-- END SOURCE: source.explorer.info.shows.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.sourceExplorer FeatureInfoItem | lines: 275–276 | key: source.explorer.info.shows.detail | shared: iOS+macOS (single edit point) -->

A structured breakdown of a document’s source note — the State Department editors’ record of where the document came from (archive, file, lot, telegram or despatch number) and how it was handled.

<!-- END SOURCE: source.explorer.info.shows.detail -->

#### Why it matters

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: source.explorer.info.why.title | popover item title — the heading above is this string -->

Why it matters

<!-- END SOURCE: source.explorer.info.why.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.sourceExplorer FeatureInfoItem | lines: 279–280 | key: source.explorer.info.why.detail | shared: iOS+macOS (single edit point) -->

Source notes are your trail back to the original record. The parsed fields let you cite the document precisely and understand its provenance at a glance.

<!-- END SOURCE: source.explorer.info.why.detail -->

#### Links to the National Archives

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: source.explorer.info.catalog.title | popover item title — the heading above is this string -->

Links to the National Archives

<!-- END SOURCE: source.explorer.info.catalog.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.sourceExplorer FeatureInfoItem | lines: 283–284 | key: source.explorer.info.catalog.detail | shared: iOS+macOS (single edit point) -->

Whenever a source note or footnote resolves to a NARA series or file unit, the explorer links straight to the NARA Catalog so you can locate the original record.

<!-- END SOURCE: source.explorer.info.catalog.detail -->

---

### Corpus Analytics — Info Popover ("About these results")
<!-- Shared static FeatureInfoButton.corpusAnalytics in FRUSTheme (moved out of AnalyticsView in Wave C, Win 7); the `analytics.info.*` keys and copy are unchanged, except Multiple words, re-keyed to `analytics.info.multiword.body.v2` for #1297, reworded in place, before shipping, for #1297 round 1, and re-keyed to `.v3` for #1299; and Phrases and How dates are determined, re-keyed to `.v2` for #1299. Edit once in FRUSTheme.swift to change both platforms. -->

#### What the numbers mean

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.metric.title | popover item title — the heading above is this string -->

What the numbers mean

<!-- END SOURCE: analytics.info.metric.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 316–317 | key: analytics.info.metric.body.v2 | shared: iOS+macOS (single edit point) -->

The Measure picker decides what a bar counts. Under Documents — the default — each bar is the number of indexed FRUS documents containing your term in that period, so a document that mentions your term ten times only counts once. Under Occurrences, each bar is every mention in those same documents, so that same document contributes ten instances of the term. Occurrences is offered for a single word only, and is always a raw count rather than a relative measure.

<!-- END SOURCE: analytics.info.metric.body.v2 -->

#### Multiple words

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.multiword.title | popover item title — the heading above is this string -->

Multiple words

<!-- END SOURCE: analytics.info.multiword.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 320–321 | key: analytics.info.multiword.body.v3 | shared: iOS+macOS (single edit point) -->

Words separated by spaces are combined with AND. So national security matches documents containing both words. OR finds either term. NOT, or a leading -, excludes a term from the words it is typed with, wherever it sits, except a NEAR(…): only NOT excludes that, and a - before it does not. An OR alternative made only of exclusions has nothing to find, so it is left out, and cold OR -korea is charted as cold; only Search’s Query Inspector marks what was left out. An = applies only where every match must contain the word you marked, as when every OR alternative marks it. Where a match need not contain it, as when only one OR alternative marks it, and always on a prefix or on a word the index splits into several terms, such as U.S.S.R., the = is ignored and the query is charted without it. Where an = applies, the query cannot be charted, because these counts are by stem. If you’re confused, try entering the same query in Search. Since a Corpus Analytics query is read exactly as the Search box reads it, you can use the Query Inspector to understand what was actually applied against your index.

<!-- END SOURCE: analytics.info.multiword.body.v3 -->

#### Phrases

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.phrase.title | popover item title — the heading above is this string -->

Phrases

<!-- END SOURCE: analytics.info.phrase.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 324–325 | key: analytics.info.phrase.body.v3 | shared: iOS+macOS (single edit point) -->

Wrap words in quotation marks, straight or curly, for an ordered phrase. “missile crisis” matches only documents where those two words appear together, in that order. A phrase cannot contain quotation marks of its own. Analytics and Search read a query the same way, so a query means the same thing in both.

<!-- END SOURCE: analytics.info.phrase.body.v3 -->

#### Stemming

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.stemming.title | popover item title — the heading above is this string -->

Stemming

<!-- END SOURCE: analytics.info.stemming.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 328–329 | key: analytics.info.stemming.body | shared: iOS+macOS (single edit point) -->

English stemming is applied: searching for “negotiate” also matches “negotiating,” “negotiated,” and “negotiations.”

<!-- END SOURCE: analytics.info.stemming.body -->

#### How dates are determined

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.dating.title | popover item title — the heading above is this string -->

How dates are determined

<!-- END SOURCE: analytics.info.dating.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 332–333 | key: analytics.info.dating.body.v3 | shared: iOS+macOS (single edit point) -->

Each document sits at its editor-annotated date. Where the editors date it to a range, it sits at the range’s first day. That’s about 5% of the series’ documents and pages, and some of those ranges run for years. A page with no date, most often a chapter’s opening page or front matter, sits at the first year its volume covers on By Year and By Decade and is left out of By Month and By Day.

<!-- END SOURCE: analytics.info.dating.body.v3 -->


Note: replaces `analytics.info.dating.body.v2` (#1306), whose last two sentences — a document with no month left out of By Month, one with no day left out of By Day — #1299 had carried over unmeasured. Measured over the 553 manifest volumes at corpus `550a8c5c5`: all 314,571 `<div type="document">` carry a full `frus:doc-dateTime-min`, so every stored date is exactly ten characters and the two charts' length guards can never fire. Nothing is left out for want of a month or a day. What IS left out of those two charts, and had never been mentioned, is a document with no stored date at all — about 2,152 promoted front-matter sections — which By Year and By Decade keep through the volume-start-year fallback. The row also now gives the range rule's scale: 11,030 documents, 3.5%, sit at a range's first day, and 7,126 of those ranges run for more than a year. #1306 deliberately changed no chart: the skew its own issue predicted does not exist — 1 January holds 793 documents and ranks 324th of the 366 month-days, behind 31 December's 1,226 — because #1326 had already taken each day from the editors' own date. `.v2` itself replaced `analytics.info.dating.body` (#1299), whose "its TEI <date> attribute" was stale.

#### Charting your own research

*(New with L194; your answer 1023.)*

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.ownResearch.title | popover item title — the heading above is this string -->

Charting your own research

<!-- END SOURCE: analytics.info.ownResearch.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 336–337 | key: analytics.info.ownResearch.body | shared: iOS+macOS (single edit point) -->

Under the scope’s button you can choose one of your tags, collections, working corpora, or saved searches. The chart then counts that set’s documents alone, and % of documents is a share of those. It can count a document only if you’ve indexed its volume, so a line under the button says when some are missing. The chart keeps up with a tag or a collection as you change it. When you open the chart from a search, it counts the documents that the search looked in.

<!-- END SOURCE: analytics.info.ownResearch.body -->

#### Why Search’s count can differ

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.searchCount.title | popover item title — the heading above is this string -->

Why Search’s count can differ

<!-- END SOURCE: analytics.info.searchCount.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 341–342 | key: analytics.info.searchCount.body | shared: iOS+macOS (single edit point) -->

When you’ve narrowed the years, Search counts every document whose dates overlap them. So it includes a document that starts earlier, and it leaves out a page with no date. Search can also read your notes and summaries and use your filters. The chart counts document text only, so View documents opens Search with notes and summaries off.

<!-- END SOURCE: analytics.info.searchCount.body -->

#### Controls that are dimmed

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: analytics.info.dimmed.title | popover item title — the heading above is this string -->

Controls that are dimmed

<!-- END SOURCE: analytics.info.dimmed.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics FeatureInfoItem | lines: 345–346 | key: analytics.info.dimmed.body | shared: iOS+macOS (single edit point) -->

Measure works for one word at a time. Values works only in a chart that counts documents. While you compare terms, you can’t use the table, the curve, the chart’s colors, By Subseries, or By Volume. By Subseries and By Volume count every year, so the years are dimmed there.

<!-- END SOURCE: analytics.info.dimmed.body -->

### Corpus Analytics — Normalization Caption

#### What a share divides by (% of documents mode)

*(Reworded with L176, your answer 836. It said that a share was “of your local corpus, not the entire FRUS series,” which isn’t so with every volume indexed.)*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.shareCaption | lines: 371–381 | keys: analytics.normalize.caption, analytics.normalize.caption.scope, analytics.normalize.caption.decade, analytics.normalize.caption.decade.scope | shared: iOS+macOS (single edit point) -->

**By Year:** The chart divides each year’s matches by all of that year’s documents in the volumes you’ve indexed.

**By Year, in a scope:** The chart divides each year’s matches by all of that year’s documents in this scope’s indexed volumes.

**By Decade:** The chart divides each decade’s matches by all of that decade’s documents in the volumes you’ve indexed.

**By Decade, in a scope:** The chart divides each decade’s matches by all of that decade’s documents in this scope’s indexed volumes.

<!-- END SOURCE: analytics.normalize.caption/.scope/.decade/.scope -->

#### A chart over years — what VoiceOver calls a decade

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. Then what the chart shows there: “339 documents”. Every chart over years uses it, About the Series’ too. Where the chart has several lines, the line’s name goes first: “Berlin, 1950s”.*

<!-- SOURCE: FRUSCoreKit/Analytics/ChartPeriods.swift | ChartStop.name(of:) | lines: 148–148 | key: analytics.chart.stop.decade %@ | shared: iOS+macOS (single edit point) -->

%@s *(“1950s”.)*

<!-- END SOURCE: analytics.chart.stop.decade %@ -->

#### The same — a part of a decade, where your years cut one

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/ChartPeriods.swift | ChartStop.name(of:) | lines: 156–156 | key: analytics.chart.stop.years %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ to %2$@ *(“1953 to 1959”.)*

<!-- END SOURCE: analytics.chart.stop.years %@ %@ -->

### Corpus Analytics — Exact-word terms

*The refusal state shown when every entered term is an `=exact` term. It sits ahead of the
No-Results branch on purpose: this state HAS matches, and a bare "No Results" would read as "this
word never appears" — the opposite of the truth. The distinction it teaches (Analytics counts by
stem, Search filters to the exact word) must survive editing.*

#### Title
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | lines: 1835–1836 | key: analytics.exactUnsupported.title | shared: iOS+macOS (single edit point) -->

Exact-Word Charting Isn’t Available

<!-- END SOURCE: analytics.exactUnsupported.title -->

#### Detail
<!-- Placeholder note: the leading interpolation renders the refused terms as a list ("=containment
     and =détente"). Keep `\(unsupportedExactTerms.map { "=\($0)" }.formatted(.list(type: .and)))`
     intact exactly as written. -->
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | lines: 1839–1840 | key: analytics.exactUnsupported.detail | shared: iOS+macOS (single edit point) -->

\(unsupportedExactTerms.map { "=\($0)" }.formatted(.list(type: .and))) can’t be charted: Analytics counts by word stem in the search index, so it cannot tell “containment” from “container.” Remove the = to chart the stem, or use Search, whose exact-word filter re-reads the stored document text to keep only the exact word.

<!-- END SOURCE: analytics.exactUnsupported.detail -->

### Corpus Analytics — Before a term is entered (#1380)

*The empty state names the Search button, so it says “tap” on iPhone and iPad and “click” on the
Mac, each under its own key: one key with two default values collides. Both are shorter than §18's
prose rule, and are carried because the Mac's is new and an editor should see the pair.*

#### Detail (iPhone and iPad)

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says the chart counts “the volumes you’ve indexed”, where “the FRUS corpus” claimed the whole series. Kept
> so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.promptDetail | key: analytics.prompt.detail | shared: iOS only (the macOS wording is the next block) -->

Type a keyword and tap Search to chart its frequency across the FRUS corpus.

<!-- END SOURCE: analytics.prompt.detail -->

#### Detail (macOS)

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says the chart counts “the volumes you’ve indexed”, where “the FRUS corpus” claimed the whole series. Kept
> so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.promptDetail | key: analytics.prompt.detail.mac | shared: macOS only -->

Type a keyword and click Search to chart its frequency across the FRUS corpus.

<!-- END SOURCE: analytics.prompt.detail.mac -->

#### Detail (iPhone and iPad) (Copy-2a)
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.promptDetail | lines: 2961–2962 | key: analytics.prompt.detail.v2 | shared: iOS only (the macOS wording is the next block) -->

Type a keyword and tap Search to chart its frequency across the volumes you’ve indexed.

<!-- END SOURCE: analytics.prompt.detail.v2 -->

#### Detail (macOS) (Copy-2a)
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.promptDetail | lines: 2958–2959 | key: analytics.prompt.detail.mac.v2 | shared: macOS only -->

Type a keyword and click Search to chart its frequency across the volumes you’ve indexed.

<!-- END SOURCE: analytics.prompt.detail.mac.v2 -->

#### No results in a scope

*(New with L176. The period goes inside the term’s closing quotation mark when it’s drawn. With no scope the message says “No indexed documents match …”, as it did.)*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.noResults | lines: 60–68 | keys: analytics.empty.detail.scope, analytics.empty.detail.scope.compare -->

**One term:** No indexed document in this scope matches “\(quoted(terms))”. Choose another scope above the chart.

**Comparing:** No indexed document in this scope matches any of these terms. Choose another scope above the chart.

<!-- END SOURCE: analytics.empty.detail.scope/.compare -->

#### By Month and By Day: nothing in the years chosen

*(L176. These took the place of “No documents with month-level dates” and “… day-level dates,” which were never the reason: every date the app stores is a full day. In order, the placeholders are the first year chosen, the last, and the term.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingInYears | lines: 102–119 | keys: analytics.years.empty.title, analytics.years.empty.detail, analytics.years.empty.detail.oneYear, analytics.years.empty.detail.compare, analytics.years.empty.detail.compare.oneYear -->

**Title:** No Matches in These Years

**One term:** No document dated from %1$@ to %2$@ matches “%3$@”. Choose other years above the chart.

**One term, one year:** No document dated in %1$@ matches “%2$@”. Choose other years above the chart.

**Comparing:** No document dated from %1$@ to %2$@ matches any of these terms. Choose other years above the chart.

**Comparing, one year:** No document dated in %@ matches any of these terms. Choose other years above the chart.

<!-- END SOURCE: analytics.years.empty.title/.detail/.oneYear/.compare/.oneYear -->

#### By Month and By Day: no document that matches has a date

*(New with L176.)*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingInYears | lines: 90–95 | keys: analytics.undated.title, analytics.undated.detail, analytics.undated.detail.compare -->

**Title:** No Dates to Chart

**One term:** None of the documents that match this term has a date. By Year and By Decade count each one in the first year its volume covers.

**Comparing:** None of the documents that match these terms has a date. By Year and By Decade count each one in the first year its volume covers.

<!-- END SOURCE: analytics.undated.title/.detail/.compare -->

#### The search index didn’t answer

*(L176. It said “Error,” over the system’s own message. Since L210 its title is Person Analytics’ too, over the sentence for people who can’t be read.)*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.indexDidNotAnswer | lines: 132–140 | keys: analytics.error.title, analytics.error.detail, analytics.error.detail.compare -->

**Title:** This Chart Didn’t Load

**One term:** The app couldn’t count this term, because the search index didn’t answer. Close Corpus Analytics and open it again.

**Comparing:** The app couldn’t count these terms, because the search index didn’t answer. Close Corpus Analytics and open it again.

<!-- END SOURCE: analytics.error.title/.detail/.compare -->

#### A figure that can’t be drawn, on every analytics screen

*(Under “Export Failed.” Six other places in the app declare the same key with the same text: change them all together.)*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.exportFigure | lines: 1000–1001 | key: analytics.export.error.render -->

The app couldn’t draw the figure. Try again.

<!-- END SOURCE: analytics.export.error.render -->

#### By Decade, when the years chosen start or end partway through a decade

*(New with L176, your answer 836.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.wholeDecades | lines: 394–397 | keys: analytics.wholeDecades.chart, analytics.wholeDecades.table -->

**Under the chart:** By Decade counts whole decades, so this chart includes years outside %@.

**Over the table:** By Decade counts whole decades, so this table includes years outside %@. *(e.g. “… includes years outside 1953–1961.”)*

<!-- END SOURCE: analytics.wholeDecades.chart/.table -->

#### How many volumes the documents are in

*(Beside the link to Search. The first number is the volumes with a match, and the second the volumes indexed on the device.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.volumesLine | lines: 319–322 | keys: analytics.dispersion.volumes.one, analytics.dispersion.volumes.many -->

**One:** Found in %2$@ of %1$@ indexed volume.

**More:** Found in %2$@ of %1$@ indexed volumes. *(e.g. “Found in 99 of 553 indexed volumes.”)*

<!-- END SOURCE: analytics.dispersion.volumes.one/.many -->

#### How many volumes, in a scope

*(New with L176. A scope of one volume gets no line.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.volumesLine | lines: 315–316 | key: analytics.dispersion.volumes.scope %@ %@ -->

Found in %1$@ of the %2$@ indexed volumes in this scope. *(e.g. “Found in 20 of the 23 indexed volumes in this scope.”)*

<!-- END SOURCE: analytics.dispersion.volumes.scope %@ %@ -->

#### How much of it the top three hold

*(Added to either line above when more than three volumes hold the documents, and three of them hold a quarter or more.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.volumesLine | lines: 347–348 | key: analytics.dispersion.concentration -->

Three of them hold \(dispersion.topThreePercent)% of these documents.

<!-- END SOURCE: analytics.dispersion.concentration -->

#### Under the filters, on By Subseries and By Volume

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.categoricalYearNote | lines: 1720–1721 | key: analytics.yearRange.categoricalNote -->

By Subseries and By Volume count every year, whatever years you’ve chosen.

<!-- END SOURCE: analytics.yearRange.categoricalNote -->

#### Tooltip — the button that draws the curve

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.curveHelp | lines: 473–476 | keys: analytics.fitLine.help, analytics.fitLine.help.points -->

**Over bars:** Draw a curve that joins the bars’ tops. It isn’t a trend line.

**By Day, over points:** Draw a curve that joins the points. It isn’t a trend line.

<!-- END SOURCE: analytics.fitLine.help/.points -->

#### Tooltip — chart or table

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsChartChrome.swift | AnalyticsViewModePicker | lines: 452–453 | key: analytics.viewMode.picker.help -->

Show a chart or a table of the same numbers.

<!-- END SOURCE: analytics.viewMode.picker.help -->

#### Tooltip — save a query

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.saveQueryButton | lines: 3338–3339 | key: analytics.saved.star.help -->

Save these terms with their grouping, years, and scope, so you can chart them again.

<!-- END SOURCE: analytics.saved.star.help -->

#### Tooltip — export, in Corpus Analytics

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.toolbarContent | lines: 3275–3276 | key: analytics.export.menu.help -->

Save this chart or its numbers, with how they were counted.

<!-- END SOURCE: analytics.export.menu.help -->

#### Tooltip — export, on each chart in Person and Cross-Reference Analytics

<!-- SOURCE: FRUSExplorer/Analytics/Export/AnalyticsExportDelivery.swift | AnalyticsSectionExportControl | lines: 251–252 | key: analytics.export.section.help -->

Save this chart or its numbers, with how they were counted.

<!-- END SOURCE: analytics.export.section.help -->

#### What VoiceOver says of the iPhone’s Options menu

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.toolbarContent | lines: 3153–3154 | key: analytics.options.help -->

Choose what the chart counts and how it looks, or export it.

<!-- END SOURCE: analytics.options.help -->

#### Tooltip — Reset, in the years

*(The second is on three of the About the Series pages: Production, Geography, and Administration Profiles.)*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsChartChrome.swift | AnalyticsYearRangeBar | lines: 228–231 | keys: analytics.yearRange.reset.help, analytics.yearRange.reset.help.volumes -->

**Everywhere else:** Show every year again.

**Where it clears the scope too:** Show every year and every volume again.

<!-- END SOURCE: analytics.yearRange.reset.help/.volumes -->

#### Under the years’ two fields — You can also spread two fingers over the chart… (L218)
<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.yearsOnTheChart | lines: 32–36 | keys: analytics.yearRange.onTheChart.mac, analytics.yearRange.onTheChart -->

**On the Mac:** You can also drag across the chart to choose its years.

**On iPhone and iPad:** You can also spread two fingers over the chart to choose its years.

*In the small box that the years over a Corpus Analytics chart open, and only where the chart takes them: one term’s, by year or by decade.*

<!-- END SOURCE: analytics.yearRange.onTheChart.mac/.onTheChart -->

#### The scope menu's first item and the bar's label, on Corpus, Person and Cross-Reference Analytics (Copy-2a)
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsChartChrome.swift | AnalyticsScopeBar.wholeLabel | lines: 735–735 | key: analytics.scope.indexed -->

*New with Copy-2a (your answer 266). The scope menu on these three screens counts the volumes indexed on this device, so the scope with nothing narrowed says so, where every screen read “Whole corpus”. The bar's label and its clear button read the same. Archival Analytics and the semantic map scope over the series, from data that ships with the app, and keep “Whole corpus”, which carries no block.*

All indexed volumes

<!-- END SOURCE: analytics.scope.indexed -->

#### The scope menu's help, on every screen that has the menu but Corpus Analytics

*(L176, your answer 836: one text for Corpus, Person, Cross-Reference and Archival Analytics and the semantic map. Since L194 Corpus Analytics has the next block's, because its menu has your own sets too. There were two, and both left out subjects and your volume scopes. The first item above says what the whole counts.)*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsChartChrome.swift | AnalyticsScopeBar.menuHelp | lines: 764–765 | key: analytics.scope.menu.help -->

Count only the volumes you choose: a subseries, a volume, a subject, or one of your volume scopes.

<!-- END SOURCE: analytics.scope.menu.help -->

#### The scope menu's help, in Corpus Analytics

*(New with L194; your answer 1023. The menu's last section is “Your Research” (`semanticMap.scope.research`, in §13.7), with a list for each kind of set, as over the maps.)*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsChartChrome.swift | AnalyticsScopeBar.menuHelp | lines: 762–763 | key: analytics.scope.menu.help.sets -->

Count only what you choose: a subseries, a volume, a subject, or one of your volume scopes, tags, collections, working corpora, or saved searches.

<!-- END SOURCE: analytics.scope.menu.help.sets -->

### Corpus Analytics — one of your own sets as the scope (L194)

*(New with L194; your answers 748, 749, 1018, 1019 and 1023. The chart counts the documents of a working corpus, a tag, a collection or a saved search, or those that a search looked in. Where there's nothing to count, it says why and then what to do. A word cloud says why too, in an alert and by itself, when its “Search within this corpus” has nothing to look in.)*

#### Under the scope's button — how many documents the chart counts

*The set is the next block's, and a count comes with its noun. Interpolated at runtime — keep every `%1$@`, `%2$@` and `%3$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.countedSet | lines: 195–202 | keys: analytics.set.counts %@ %@, analytics.set.counts.partial.one %@ %@ %@, analytics.set.counts.partial %@ %@ %@ -->

**All of them indexed:** Counts %1$@ %2$@. *(“Counts the working corpus’s 282 documents.”)*

**All but one:** Counts %1$@ of %2$@ %3$@. The other one is in a volume you haven’t indexed. *(“Counts 281 of the working corpus’s 282 documents. The other one is in a volume you haven’t indexed.”)*

**Fewer:** Counts %1$@ of %2$@ %3$@. The rest are in volumes you haven’t indexed. *(“Counts 112 of the working corpus’s 282 documents. The rest are in volumes you haven’t indexed.”)*

<!-- END SOURCE: analytics.set.counts/.partial.one/.partial -->

#### What those lines, and the one on volumes, call the set

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.possessive | lines: 170–174 | keys: analytics.set.of.workingCorpus, analytics.set.of.collection, analytics.set.of.tag, analytics.set.of.savedSearch, analytics.set.of.search -->

**A working corpus:** the working corpus’s

**A collection:** the collection’s

**A tag:** the tag’s

**A saved search:** the saved search’s

**The documents a search looked in:** your search’s

<!-- END SOURCE: analytics.set.of.* -->

#### Under the scope's button — a chart opened from a search with other filters

*The button above it reads “Your search.” A search's documents are always all indexed, so there is no line for a part of them.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.countedSet | lines: 188–191 | keys: analytics.set.counts.search.one, analytics.set.counts.search.many -->

**One:** Counts the %@ document your search looked in.

**More:** Counts the %@ documents your search looked in.

<!-- END SOURCE: analytics.set.counts.search.one/.many -->

#### The scope's button, for a chart opened from such a search

*Search calls the set by it too, in the line over its results: Inside “Your search.”*

<!-- SOURCE: FRUSCoreKit/Analytics/AnalyticsSearchHandoff.swift | AnalyticsSearchHandoff.searchScopeName | lines: 159–159 | key: analytics.scope.search -->

Your search

<!-- END SOURCE: analytics.scope.search -->

#### How many volumes, for one of your sets

*Beside the link to Search, in the place of the two lines on volumes above; what the top three hold can follow it. A set in one volume gets no line. Interpolated at runtime — keep every `%1$@`, `%2$@` and `%3$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.volumesLine | lines: 338–340 | keys: analytics.dispersion.volumes.set %@ %@ %@, analytics.dispersion.volumes.set.indexed %@ %@ %@ -->

**All of them indexed:** Found in %1$@ of %2$@ %3$@ volumes. *(“Found in 22 of the working corpus’s 66 volumes.”)*

**Some not:** Found in %1$@ of %2$@ %3$@ indexed volumes. *(“Found in 9 of the working corpus’s 24 indexed volumes.”)*

<!-- END SOURCE: analytics.dispersion.volumes.set/.indexed -->

#### What a share divides by, for one of your sets

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.shareCaption | lines: 364–367 | keys: analytics.normalize.caption.set, analytics.normalize.caption.decade.set -->

**By Year:** The chart divides each year’s matches by all of that year’s documents in this scope.

**By Decade:** The chart divides each decade’s matches by all of that decade’s documents in this scope.

<!-- END SOURCE: analytics.normalize.caption.set/.decade.set -->

#### In the chart's place — the title, where the set has nothing to count

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingToCount | lines: 229–229 | key: analytics.set.nothing.title -->

Nothing to Count

<!-- END SOURCE: analytics.set.nothing.title -->

#### In the chart's place — a set that's gone

*A chart never goes back to every indexed volume by itself. Each of these, and of the next two, is followed by “Choose another scope above the chart.”*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.whyNothing | lines: 249–256 | keys: analytics.set.gone.workingCorpus, analytics.set.gone.collection, analytics.set.gone.tag, analytics.set.gone.savedSearch -->

**A working corpus:** This working corpus has been deleted, here or on another device.

**A collection:** This collection has been deleted, here or on another device.

**A tag:** This tag has been deleted, here or on another device.

**A saved search:** This saved search has been deleted, here or on another device.

<!-- END SOURCE: analytics.set.gone.* -->

#### In the chart's place — a set with no documents

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.whyNothing | lines: 261–266 | keys: analytics.set.empty.workingCorpus, analytics.set.empty.collection, analytics.set.empty.tag, analytics.set.empty.savedSearch -->

**A working corpus:** This working corpus has no documents.

**A collection:** This collection has no documents.

**A tag:** This tag isn’t on any document.

**A saved search:** This saved search finds nothing in the volumes you’ve indexed.

<!-- END SOURCE: analytics.set.empty.* -->

#### In the chart's place — a smart collection whose saved search is gone

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.whyNothing | lines: 245–246 | key: analytics.set.linkedSearchGone -->

The saved search this collection follows has been deleted.

<!-- END SOURCE: analytics.set.linkedSearchGone -->

#### What follows each of those

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingToCount | lines: 223–223 | key: analytics.set.chooseAnother -->

Choose another scope above the chart.

<!-- END SOURCE: analytics.set.chooseAnother -->

#### In the chart's place — none of its documents is in an indexed volume

*The set is the next block's, and its count comes with its noun. Interpolated at runtime — keep every `%1$@`, `%2$@` and `%3$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.noneIndexed | lines: 280–283 | keys: analytics.set.noneIndexed.one %@ %@, analytics.set.noneIndexed %@ %@ -->

**One:** %1$@ %2$@ is in a volume you haven’t indexed. *(“This tag’s 1 document is in a volume you haven’t indexed.”)*

**More:** %1$@ %2$@ are in volumes you haven’t indexed. *(“This collection’s 6 documents are in volumes you haven’t indexed.”)*

<!-- END SOURCE: analytics.set.noneIndexed.one/.many -->

#### What those two call the set

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.noneIndexed | lines: 274–277 | keys: analytics.set.this.workingCorpus, analytics.set.this.collection, analytics.set.this.tag, analytics.set.this.savedSearch -->

**A working corpus:** This working corpus’s

**A collection:** This collection’s

**A tag:** This tag’s

**A saved search:** This saved search’s

<!-- END SOURCE: analytics.set.this.* -->

#### What follows those two

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingToCount | lines: 224–227 | keys: analytics.set.indexThat, analytics.set.indexThose -->

**One:** Index that volume, or choose another scope above the chart.

**More:** Index those volumes, or choose another scope above the chart.

<!-- END SOURCE: analytics.set.indexThat/.indexThose -->

#### In the chart's place — the search index didn't answer the saved search

*Under “This Chart Didn’t Load.” While the search runs, the line under the scope's button is the maps' “Running the saved search…” (`semanticMap.scope.set.searching`, in §13.7).*

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.whyNothing | lines: 242–243 | key: analytics.set.searchFailed -->

The saved search couldn’t run, because the search index didn’t answer.

<!-- END SOURCE: analytics.set.searchFailed -->

#### What follows it

<!-- SOURCE: FRUSExplorer/Analytics/CorpusAnalyticsCopy.swift | CorpusAnalyticsCopy.nothingToCount | lines: 219–220 | key: analytics.set.searchFailed.again -->

Close Corpus Analytics and open it again.

<!-- END SOURCE: analytics.set.searchFailed.again -->

### Person Analytics — Info Popover ("About Person Analytics")
<!-- Shared static FeatureInfoButton.personAnalytics in FRUSTheme (added in Wave C, Win 7). Source doc comment notes this copy was drafted in Wave C and is pending owner review. Edit once in FRUSTheme.swift to change both platforms. -->

#### What you're seeing

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: personAnalytics.info.shows.title | popover item title — the heading above is this string -->

What you’re seeing

<!-- END SOURCE: personAnalytics.info.shows.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.personAnalytics FeatureInfoItem | lines: 359–360 | key: personAnalytics.info.shows.detail | shared: iOS+macOS (single edit point) -->

Trends ranks the people most mentioned in an era, as tagged by FRUS editors. It also charts how often one person is tagged across FRUS documents over time. Network maps who is tagged alongside whom in the same documents. The editors tagged people in nearly every volume for 1952 and later, but in only about one in seven of the earlier volumes. So people from before 1952 are missing here, or undercounted.

<!-- END SOURCE: personAnalytics.info.shows.detail -->

#### How people are counted

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: personAnalytics.info.counting.title | popover item title — the heading above is this string -->

How people are counted

<!-- END SOURCE: personAnalytics.info.counting.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.personAnalytics FeatureInfoItem | lines: 363–364 | key: personAnalytics.info.counting.detail | shared: iOS+macOS (single edit point) -->

Each count is the number of your indexed documents in which a person is tagged. A document counts once, however often it names them. The app’s list of people brings together the spellings, titles, and forms of one person’s name, so they count as one person.

<!-- END SOURCE: personAnalytics.info.counting.detail -->

#### Comparing people

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: personAnalytics.info.compare.title | popover item title — the heading above is this string -->

Comparing people

<!-- END SOURCE: personAnalytics.info.compare.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.personAnalytics FeatureInfoItem | lines: 367–368 | key: personAnalytics.info.compare.detail | shared: iOS+macOS (single edit point) -->

Select a ranking bar, or use “Add a person to compare,” to plot several people’s mention trajectories on one chart — each colored line is one person. Remove a person with the ✕ on its chip.

<!-- END SOURCE: personAnalytics.info.compare.detail -->

### Cross-Reference Analytics — Info Popover ("About Cross-Reference Analytics")
<!-- Shared static FeatureInfoButton.crossReferenceAnalytics in FRUSTheme (added in Wave C, Win 7). Source doc comment notes this copy was drafted in Wave C and is pending owner review. Edit once in FRUSTheme.swift to change both platforms. -->

#### What you're seeing

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: crossRefAnalytics.info.shows.title | popover item title — the heading above is this string -->

What you’re seeing

<!-- END SOURCE: crossRefAnalytics.info.shows.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.crossReferenceAnalytics FeatureInfoItem | lines: 462–463 | key: crossRefAnalytics.info.shows.detail | shared: iOS+macOS (single edit point) -->

How FRUS documents cite one another. The ranking lists the most-referenced documents. The heat matrix shows citation flow between whole volumes. Landmarks are the documents a reader following citations keeps returning to. Always remember that FRUS cross-referencing practice has changed over the life of the series. A subseries or a single administration therefore gives a more consistent signal than broader scopes that mix different editorial practices.

<!-- END SOURCE: crossRefAnalytics.info.shows.detail -->

#### Reading the heat matrix

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: crossRefAnalytics.info.matrix.title | popover item title — the heading above is this string -->

Reading the heat matrix

<!-- END SOURCE: crossRefAnalytics.info.matrix.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.crossReferenceAnalytics FeatureInfoItem | lines: 466–467 | key: crossRefAnalytics.info.matrix.detail | shared: iOS+macOS (single edit point) -->

Rows cite columns. A darker cell means the row’s volume cites the column’s volume more often. Column labels are a short code of the volume’s years and number, such as ’55–57 II. Hover over a label, or use VoiceOver, for the full title on either axis.

<!-- END SOURCE: crossRefAnalytics.info.matrix.detail -->

#### About the influence score

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: crossRefAnalytics.info.influence.title | popover item title — the heading above is this string -->

About the influence score

<!-- END SOURCE: crossRefAnalytics.info.influence.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.crossReferenceAnalytics FeatureInfoItem | lines: 470–471 | key: crossRefAnalytics.info.influence.detail | shared: iOS+macOS (single edit point) -->

Landmark documents are ranked by PageRank, computed on this device over the citations the app resolved. It measures how often a document is cited by other much-cited documents. It is an editorial measurement, not a claim of historical importance.

<!-- END SOURCE: crossRefAnalytics.info.influence.detail -->

### Cross-Reference Analytics — Captions

#### Scope-of-figures caveat
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.resolvedCaption | lines: 912–913 | key: crossRefAnalytics.resolvedCaption | shared: iOS+macOS (single edit point) -->

Most-Referenced Documents, References per Document, and Landmark Documents count references from one document to another, in the same volume or a different one.

<!-- END SOURCE: crossRefAnalytics.resolvedCaption -->

#### The references no chart of documents counts

*(After the sentence above, where there are any. New with L176; your answer 838.)*

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.documentsCaption | lines: 916–919 | keys: crossRefAnalytics.unmatchedCaption.one, crossRefAnalytics.unmatchedCaption.many | shared: iOS+macOS (single edit point) -->

**One:** They leave out %@ that points to a page, a chapter, or a whole volume, which the app can’t match to one document.

**More:** They leave out %@ that point to a page, a chapter, or a whole volume, which the app can’t match to one document.

<!-- END SOURCE: crossRefAnalytics.unmatchedCaption.one/.many -->

#### The heat matrix, and the years and the scope

*(The end of the same paragraph. New with L176; your answer 838.)*

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.documentsCaption | lines: 920–921 | key: crossRefAnalytics.resolvedCaption.matrix | shared: iOS+macOS (single edit point) -->

The heat matrix counts every reference from one volume to another. If you choose years or a scope, each chart counts only the references made by documents in those years and volumes.

<!-- END SOURCE: crossRefAnalytics.resolvedCaption.matrix -->

#### Excluded unresolvable references — one (shown only when the count is non-zero)

*The count is grouped and the sentence agrees with it, as the export's caveat below does (#1761, where one reference over 1961–1963 read “1 unresolvable references are excluded”).*

<!-- Placeholder note: `%@` is the count, already grouped for the reader's region. Keep it intact in both forms. -->

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.resolvedCaption | lines: 898–899 | key: crossRefAnalytics.excludedBrokenCaption.one | shared: iOS+macOS (single edit point) -->

The app also leaves out %@ reference that points to a document, page, or volume it doesn’t have.

<!-- END SOURCE: crossRefAnalytics.excludedBrokenCaption.one -->

#### Excluded unresolvable references — several

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.resolvedCaption | lines: 900–901 | key: crossRefAnalytics.excludedBrokenCaption.many | shared: iOS+macOS (single edit point) -->

The app also leaves out %@ references that point to a document, page, or volume it doesn’t have.

<!-- END SOURCE: crossRefAnalytics.excludedBrokenCaption.many -->

#### Landmark Documents (Influence) — PageRank hedge subtitle
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.landmarkSection | lines: 1354–1355 | key: crossRefAnalytics.landmarks.subtitle | shared: iOS+macOS (single edit point) -->

Ranked by a PageRank score computed on this device over the citations the app resolved. These are the documents a reader who follows citations would keep returning to. The score measures position in the citation network, not historical importance. Select one to open it.

<!-- END SOURCE: crossRefAnalytics.landmarks.subtitle -->

---

#### Heat matrix — subtitle

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | lines: 1098–1101 | keys: crossRefAnalytics.matrix.subtitle.one, crossRefAnalytics.matrix.subtitle.many -->

**One:** Citations between the %@ volume with the most references in and out. Rows cite columns. Darker cells mean more references. Select a volume label to open it.

**More:** Citations between the %@ volumes with the most references in and out. Rows cite columns. Darker cells mean more references. Select a volume label to open it.

<!-- END SOURCE: crossRefAnalytics.matrix.subtitle.one/.many -->

---

### Analytics Export — Methods Statement (D3)

*The prose that leaves the app inside an exported chart. Every CSV opens with the statement, a row for each of its lines, a `#` in the first cell and the line in the second — the figure, terms, grouping, scope, year range, values, app version and export date, then the method and caveats below, then the corpus attribution. An exported PNG or PDF carries only a two-line caption plus the pointer to the CSV, so these sentences are where a reader finds the method. Menu labels, the CSV preamble's field labels ("Figure", "Scope", "Method and caveats", …), CSV column headings, and export-failure messages are functional strings and are intentionally excluded.*

<!-- Placeholder note: `%lld` (a number) and `%@` (a word or phrase) are filled in at export time. Keep them intact and in order — removing one will break the string. -->

#### Corpus attribution — closes every export

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusAttribution | lines: 628–629 | key: analytics.export.attribution | shared: iOS+macOS (single edit point) -->

Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).

<!-- END SOURCE: analytics.export.attribution -->

#### Dating rule

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.datingCaveat | lines: 688–689 | key: analytics.export.caveat.dating.v2 | shared: iOS+macOS (single edit point) -->

Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.

<!-- END SOURCE: analytics.export.caveat.dating.v2 -->

Note: replaces `analytics.export.caveat.dating` (#1306) — the first time this string has moved, and it had drifted twice. It still named the `TEI <date>` the in-app row dropped at #1299, and it carried the same no-month/no-day exclusion that #1306 measured and refuted. It is the worse of the two surfaces to leave wrong: it is printed into every exported CSV preamble and figure caption, so it travels to a reader who cannot check it against the chart. The two surfaces state the same rule again.

#### Corpus-coverage caveat

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusCaveat | lines: 728–729 | key: analytics.export.caveat.corpus %@ | shared: iOS+macOS (single edit point) -->

Corpus: counts cover only the %@ indexed on this device, not the entire FRUS series. *(Interpolated with the indexed volumes as a count and its noun — “12 volumes”, “1 volume” (#1374 review, round 1, where it read “1 volume(s)”).)*

<!-- END SOURCE: analytics.export.caveat.corpus -->

Since row L118 (your answers 237 and 263, 2026-12-06) this sentence is the fallback: an export prints it where the device lacks a volume, either one this version of FRUS Explorer offers or, once FRUS Explorer has checked online, one published since. A device that holds them all prints one of the four sentences below instead, and the archival exports drawn from the whole series print their own (§10.1, `archival.export.caveat.corpus.counted %@ %@`). Your library's export still prints this one on a device that lacks some volumes.

#### Corpus-coverage caveat — every published volume indexed, as checked online (one)

*Printed in place of the sentence above when FRUS Explorer has read the online listing of published volumes since it was launched (it reads it at launch when online, and again when you open Volumes & Storage or check for corrections) and every volume the listing names is indexed on this device (row L118, your answer 263). The day is your own calendar day of the last read, with no time. The read is kept in memory only, so after a launch while offline an export names the volumes this version offers instead (the last two sentences below). A file in the listing under 20,000 bytes is a placeholder for a volume not yet published and is not counted. The count is grouped for the reader's locale. The listing names 553 published volumes, so the app prints the form for several; this one is the count rule's.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusCaveat | lines: 711–712 | key: analytics.export.caveat.corpus.checked.one %@ %@ | shared: iOS+macOS (single edit point) -->

Corpus: counts cover the whole FRUS series as checked online on %2$@. Its %1$@ published volume is indexed on this device. *(Interpolated with the published volumes as a count, “1”, and the day of the check, “December 6, 2026”.)*

<!-- END SOURCE: analytics.export.caveat.corpus.checked.one %@ %@ -->

#### Corpus-coverage caveat — every published volume indexed, as checked online (several)

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusCaveat | lines: 713–714 | key: analytics.export.caveat.corpus.checked.many %@ %@ | shared: iOS+macOS (single edit point) -->

Corpus: counts cover the whole FRUS series as checked online on %2$@. All %1$@ published volumes are indexed on this device. *(Interpolated with the published volumes as a count, grouped, “553”, and the day of the check, “December 6, 2026”.)*

<!-- END SOURCE: analytics.export.caveat.corpus.checked.many %@ %@ -->

Note: these two blocks replace `analytics.export.caveat.corpus.wholeSeries.one` and `.many`, which this row added for your answer 237 and which never shipped. They said the export covered the whole series because every cataloged volume was indexed, which names no day; your answer 260 asks for one (“claims to represent "the whole series" are only valid when accompanied with a date”).

#### Corpus-coverage caveat — every volume this version offers indexed, not checked online (one)

*Printed in place of the sentence above when FRUS Explorer has not read the online listing since it was launched, and every volume this version of FRUS Explorer offers is indexed on this device (row L118, your answer 263). It claims no whole series, since volumes may have been published since this version. The bundled catalog offers 553 volumes, so the app prints the form for several; this one is the count rule's.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusCaveat | lines: 720–721 | key: analytics.export.caveat.corpus.offered.one %@ | shared: iOS+macOS (single edit point) -->

Corpus: counts cover the %@ volume this version of FRUS Explorer offers, and it is indexed on this device. FRUS Explorer could not check online for volumes published since this version. *(Interpolated with the volumes offered as a count, “1”.)*

<!-- END SOURCE: analytics.export.caveat.corpus.offered.one %@ -->

#### Corpus-coverage caveat — every volume this version offers indexed, not checked online (several)

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.corpusCaveat | lines: 722–723 | key: analytics.export.caveat.corpus.offered.many %@ | shared: iOS+macOS (single edit point) -->

Corpus: counts cover all %@ volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version. *(Interpolated with the volumes offered as a count, grouped, “553”.)*

<!-- END SOURCE: analytics.export.caveat.corpus.offered.many %@ -->

On a server (#2197): the web edition keeps its volumes on its server, not on the reader's device, so its exports print the next five sentences where the app prints the five above, chosen by the same rules. The app never prints them.

#### Corpus-coverage caveat — on a server
<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.serverCorpusCaveat | lines: 756–757 | key: analytics.export.caveat.corpus.server %@ -->

Corpus: counts cover only the %@ indexed on this server, not the entire FRUS series. *(Interpolated as the fallback above, with the volumes indexed on the server.)*

<!-- END SOURCE: analytics.export.caveat.corpus.server %@ -->

#### Corpus-coverage caveat — on a server, every published volume indexed, as checked online (one)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.serverCorpusCaveat | lines: 741–742 | key: analytics.export.caveat.corpus.checked.one.server %@ %@ -->

Corpus: counts cover the whole FRUS series as checked online on %2$@. Its %1$@ published volume is indexed on this server. *(Interpolated as its form for a device above.)*

<!-- END SOURCE: analytics.export.caveat.corpus.checked.one.server %@ %@ -->

#### Corpus-coverage caveat — on a server, every published volume indexed, as checked online (several)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.serverCorpusCaveat | lines: 743–744 | key: analytics.export.caveat.corpus.checked.many.server %@ %@ -->

Corpus: counts cover the whole FRUS series as checked online on %2$@. All %1$@ published volumes are indexed on this server. *(Interpolated as its form for a device above.)*

<!-- END SOURCE: analytics.export.caveat.corpus.checked.many.server %@ %@ -->

#### Corpus-coverage caveat — on a server, every volume this version offers indexed, not checked online (one)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.serverCorpusCaveat | lines: 750–751 | key: analytics.export.caveat.corpus.offered.one.server %@ -->

Corpus: counts cover the %@ volume this version of FRUS Explorer offers, and it is indexed on this server. FRUS Explorer could not check online for volumes published since this version. *(Interpolated as its form for a device above.)*

<!-- END SOURCE: analytics.export.caveat.corpus.offered.one.server %@ -->

#### Corpus-coverage caveat — on a server, every volume this version offers indexed, not checked online (several)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.serverCorpusCaveat | lines: 752–753 | key: analytics.export.caveat.corpus.offered.many.server %@ -->

Corpus: counts cover all %@ volumes this version of FRUS Explorer offers, and every one is indexed on this server. FRUS Explorer could not check online for volumes published since this version. *(Interpolated as its form for a device above.)*

<!-- END SOURCE: analytics.export.caveat.corpus.offered.many.server %@ -->

#### Value-mode caveat

*(In Corpus Analytics’ tables. A person’s share is of other documents, and has a sentence of its own, under “Person Analytics caveats” below: L206.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.valueModeCaveat | lines: 768–769 | key: analytics.export.caveat.values %@ | shared: iOS+macOS (single edit point) -->

Values: %@. A share is the period’s matching documents divided by all of its documents in the volumes counted, so a term does not seem to rise only because there are more documents.

<!-- END SOURCE: analytics.export.caveat.values -->

#### Value-mode caveat, for a set of documents

*(New with L194. A set can hold some of a volume's documents and not others, so “in the volumes counted” would be wrong of it.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.provenance | lines: 191–192 | key: analytics.export.caveat.values.set %@ | shared: iOS+macOS (single edit point) -->

Values: %@. A share is the period’s matching documents divided by all of its documents in this scope, so a term does not seem to rise only because there are more documents.

<!-- END SOURCE: analytics.export.caveat.values.set %@ -->

#### Year range — when the chart ignores it

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.yearRangeDescription | lines: 651–652 | key: analytics.export.range.notApplied | shared: iOS+macOS (single edit point) -->

not applied, since this breakdown covers every year

<!-- END SOURCE: analytics.export.range.notApplied -->

#### Year range, for a chart by decade whose years cut one

*(New with L176, your answers 836 and 838, and 866 for the charts by decade of About the Series. It follows “Year range: ” in a saved table.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.yearRangeDescription | lines: 656–657 | key: analytics.export.range.decades %@ %@ -->

%1$@, counted in whole decades (%2$@) *(e.g. “1953–1961, counted in whole decades (1950–1969)”)*

<!-- END SOURCE: analytics.export.range.decades %@ %@ -->

#### Figure caption — pointer to the CSV

Printed on every exported figure. It used to read "Full method, caveats, and the underlying numbers
**accompany this figure** in its CSV export" — which a PNG published on its own made false: it did
not merely omit the caveats, it asserted they had travelled with the image. It now says where the
numbers can be got, which is true however the figure is published.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateDataPointer | lines: 596–597 | key: analytics.export.figure.seeData | shared: iOS+macOS (single edit point) -->

The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

<!-- END SOURCE: analytics.export.figure.seeData -->

#### Figure plate — publisher credit

The credit an exported figure carries **on the image**. Before this existed a plate printed
`FRUS Explorer <version>` and nothing else, so a figure published in an article credited a reading
application for the U.S. government's documentary edition. This is the one-line form; the full
sentence in the CSV preamble is `analytics.export.attribution`, and the two should agree.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateAttribution | lines: 585–586 | key: analytics.export.plateAttribution | shared: iOS+macOS (single edit point) -->

Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

<!-- END SOURCE: analytics.export.plateAttribution -->

#### Figure plate — where the method is (Copy-3)

Printed last on a figure’s short plate (your answer 284, D1), in place of the CSV pointer above. The method is in the CSV and in the metadata of the PNG or PDF FRUS Explorer wrote; “the original file” keeps it true of a plate that is printed, or re-saved by a site that drops an image’s metadata.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateMethodPointer | lines: 606–607 | key: analytics.export.figure.seeMethod | shared: iOS+macOS (single edit point) -->

The full method is in the CSV export and the exported image’s metadata.

<!-- END SOURCE: analytics.export.figure.seeMethod -->

### Analytics Export — a chart of one of your own sets, or of a search's documents (L194)

*(New with L194; your answer 1023. `Proofs/corpus-analytics.md` shows each of them in a figure and in a table, with real values. The names and counts inside them are the maps': “963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963””.)*

#### The method's scope line

*After “Scope:”.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.scopeStatement | lines: 112–123 | keys: analytics.export.set.scope.workingCorpus %@, analytics.export.set.scope.collection %@, analytics.export.set.scope.tag %@, analytics.export.set.scope.savedSearch %@, analytics.export.set.scope.search -->

**A working corpus:** the working corpus “%@”

**A collection:** the collection “%@”

**A tag:** the tag “%@”

**A saved search:** the saved search “%@”

**The documents a search looked in:** the documents a search looked in

<!-- END SOURCE: analytics.export.set.scope.* -->

#### A figure's facts line, for a search

*One of your sets is there by its name.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.factsName | lines: 104–105 | key: analytics.export.set.search.facts -->

The documents a search looked in

<!-- END SOURCE: analytics.export.set.search.facts -->

#### What the counts cover, in the method

*Interpolated at runtime — keep every `%1$@`, `%2$@` and `%3$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.corpusStatement | lines: 136–157 | keys: analytics.export.set.corpus.whole %@, analytics.export.set.corpus.whole.one %@, analytics.export.set.corpus.partial %@ %@, analytics.export.set.corpus.partial.one %@ %@, analytics.export.set.corpus.savedSearch %@ %@, analytics.export.set.corpus.search %@ -->

**All of its documents indexed:** Corpus: counts cover the %@ and nothing else. All of them are in volumes indexed on this device.

**Its one document indexed:** Corpus: counts cover the %@ and nothing else. It is in a volume indexed on this device.

**Some not:** Corpus: counts cover %1$@ of the %2$@. The others are in volumes this device has not indexed.

**One not:** Corpus: counts cover %1$@ of the %2$@. The other one is in a volume this device has not indexed.

**A saved search:** Corpus: counts cover the %1$@ in the %2$@ indexed on this device.

**The documents a search looked in:** Corpus: counts cover the %@.

<!-- END SOURCE: analytics.export.set.corpus.* -->

#### A figure's last sentence on its scope

*In the place of `analytics.plate.corpus.scope %@`, which is a scope of volumes'. Interpolated at runtime — keep every `%1$@`, `%2$@` and `%3$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.plateSentence | lines: 169–173 | keys: analytics.plate.corpus.set %@, analytics.plate.corpus.set.partial %@ %@ -->

**All of its documents indexed:** This figure only counts the %@.

**Some not:** This figure only counts %1$@ of the %2$@, the ones in volumes this device has indexed.

<!-- END SOURCE: analytics.plate.corpus.set/.partial -->

#### What those sentences call a search's documents

*The second lists the search's filters in the search log's words, the set it was inside first.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.searchedDocuments | lines: 181–188 | keys: analytics.export.set.search.documents %@, analytics.export.set.search.documents.narrowed %@ %@ -->

**With nothing to name:** %@ that a search looked in

**With what narrowed it:** %1$@ that a search looked in: %2$@ *(“35 documents that a search looked in: inside the working corpus “Berlin airlift,” dated June 24, 1948, to May 12, 1949”)*

<!-- END SOURCE: analytics.export.set.search.documents/.narrowed -->

#### The set such a search was inside

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift | CorpusAnalyticsExport.CountedSet.inside | lines: 73–98 | keys: analytics.export.set.search.inside.workingCorpus %@, analytics.export.set.search.inside.collection %@, analytics.export.set.search.inside.tag %@, analytics.export.set.search.inside.savedSearch %@, analytics.export.set.search.inside.documents.one, analytics.export.set.search.inside.documents.many -->

**A working corpus:** inside the working corpus “%@”

**A collection:** inside the collection “%@”

**A tag:** inside the tag “%@”

**A saved search:** inside the saved search “%@”

**A held list of one document:** inside a set of %@ document

**A held list:** inside a set of %@ documents

<!-- END SOURCE: analytics.export.set.search.inside.* -->

### Analytics Export — Person Analytics caveats

#### Dated-documents population

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.provenance | lines: 112–113 | key: personAnalytics.export.caveat.dated | shared: iOS+macOS (single edit point) -->

Population: each count is of the dated documents that name the person. Corpus Analytics counts a document with no date in the first year its volume covers, and these charts leave it out. So counts from the two cannot be compared directly.

<!-- END SOURCE: personAnalytics.export.caveat.dated -->

#### Identity grouping

> ⚠️ **RETIRED — editing this block has no effect.** L194 (your answer 1022) replaced it with the
> next two blocks: the tables' last column gives the address of the person's entry, and no number of the app's own.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.provenance | key: personAnalytics.export.caveat.identity | shared: iOS+macOS (single edit point) -->

Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The person id column gives each person one number.

<!-- END SOURCE: personAnalytics.export.caveat.identity -->

*(L194, your answer 1022. It lost its last sentence, on the person id column.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.identity(of:) | lines: 137–138 | key: personAnalytics.export.caveat.identity.v2 | shared: iOS+macOS (single edit point) -->

Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person.

<!-- END SOURCE: personAnalytics.export.caveat.identity.v2 -->

*(Follows it, in the same line, in the two tables whose last column it speaks of.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.identity(of:) | lines: 140–141 | key: personAnalytics.export.caveat.identity.entry | shared: iOS+macOS (single edit point) -->

The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by.

<!-- END SOURCE: personAnalytics.export.caveat.identity.entry -->

#### What a person’s share is of, in the trajectories’ table

*(New with L206; your answers 954 and 961. The table’s notes have it with either choice of values, so its %@ is “% of documents” or “Raw count.” Corpus Analytics keeps its own, which speaks of a term: `analytics.export.caveat.values %@`.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.provenance | lines: 126–127 | key: personAnalytics.export.caveat.values %@ | shared: iOS+macOS (single edit point) -->

Values: %@. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents.

<!-- END SOURCE: personAnalytics.export.caveat.values %@ -->

#### The years before 1952, in a figure and in a table’s notes

*(Whenever the years start before 1952: the last sentence of a figure’s plate, and a line of its own in a CSV. New with L176; your answer 838. A chart of shares has the sentences of the next block in its place: L206.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.earlyYears(in:of:) | lines: 173–174 | key: personAnalytics.export.sparseTagging | shared: iOS+macOS (single edit point) -->

FRUS editors tagged people in few volumes for the years before 1952, so people from those years are missing from these counts, or undercounted.

<!-- END SOURCE: personAnalytics.export.sparseTagging -->

#### The years before 1952, in a chart of shares

*(New with L206; your answers 954, 960 and 961. It stands where the block above does. The second sentence follows the first, in the same line, only when someone in the chart is named in a year, or a decade, with too few documents. For years from 1952 on there is no first sentence, and the second follows the one on what a share is of. `Proofs/person-analytics.md` shows them joined.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.earlyYears(in:of:) | lines: 177–180 | keys: personAnalytics.export.fewVolumes.decade, personAnalytics.export.fewVolumes.year | shared: iOS+macOS (single edit point) -->

**By year:** FRUS editors tagged people in few volumes for the years before 1952, so a year’s share can rest on one or two of them.

**By decade:** FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.

<!-- END SOURCE: personAnalytics.export.fewVolumes.year/.decade -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.leftOut(of:) | lines: 189–192 | keys: personAnalytics.export.noShare.decade, personAnalytics.export.noShare.year | shared: iOS+macOS (single edit point) -->

**By year:** A year with fewer than 15 dated documents in such volumes has no share.

**By decade:** A decade with fewer than 15 dated documents in such volumes has no share.

<!-- END SOURCE: personAnalytics.export.noShare.year/.decade -->

#### The column of counts, in both tables of people

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsChartTables.swift | AnalyticsChartTables.personRankingTable, personTrajectoryTable | lines: 248–248 | key: analytics.export.column.mentions -->

Dated documents that name the person

<!-- END SOURCE: analytics.export.column.mentions -->

#### The last column, in both tables of people

*(New with L194; your answer 1022. It was “Person id,” a number that meant nothing outside the app. A cell is an address, such as Henry Kissinger’s “https://history.state.gov/historicaldocuments/frus1969-76v25/persons#p_KHA_1”, and is empty for someone in no list of persons.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsChartTables.swift | AnalyticsChartTables.personEntryColumn | lines: 259–259 | key: analytics.export.column.personEntry | shared: iOS+macOS (single edit point) -->

Entry in a list of persons

<!-- END SOURCE: analytics.export.column.personEntry -->

#### The column a share divides by, in the trajectories’ table

*(Reworded with L206; your answers 954 and 961. It was “Dated documents in period,” and counted those of every volume. It’s in the table with either choice of values.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsChartTables.swift | AnalyticsChartTables.personTrajectoryTable | lines: 294–294 | key: analytics.export.column.datedTotal | shared: iOS+macOS (single edit point) -->

Dated documents in volumes that tag people

<!-- END SOURCE: analytics.export.column.datedTotal -->

#### Person Analytics — a figure's short plate (row Copy-5)

The ranking's and the trajectories' figures print these in place of the method block, which stays in the CSV (D1). The first paragraph joins the figure's first sentence, which ends in one of the three volume phrases shared with Corpus Analytics (“in the 3 volumes this device has indexed” and the rest), with the sentences on its bars or its lines. The second joins “FRUS Explorer counts the forms of a person’s name…” with “A document with no date…”. The relationship's export is a CSV alone and prints none of them. `Proofs/person-analytics.md` shows them joined.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 216–217 | key: personAnalytics.plate.ranking %@ -->

The figure ranks the people named most often in the dated documents %@. *(The first sentence of the ranking figure's plate; its %@ is one of the three volume phrases, “in the 3 volumes this device has indexed” and the rest.)*

<!-- END SOURCE: personAnalytics.plate.ranking %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 219–220 | key: personAnalytics.plate.ranking.bars -->

Each bar’s length is the number of those documents that name the person, as the editors marked the name.

<!-- END SOURCE: personAnalytics.plate.ranking.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 224–225 | key: personAnalytics.plate.trajectories %@ -->

For each person in the legend, the figure counts the dated documents that name them %@. *(The first sentence of the trajectories figure's plate, with a volume phrase in its %@. The names are left to the legend, since a person's name is stored surname first.)*

<!-- END SOURCE: personAnalytics.plate.trajectories %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 227–228 | key: personAnalytics.plate.trajectories.lines -->

Each person has a line, colored and marked as the legend shows.

<!-- END SOURCE: personAnalytics.plate.trajectories.lines -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 232–233 | key: personAnalytics.plate.trajectories.year -->

A line’s height at each year is the number of those documents dated in it. *(One of four sentences on a line's height, by the period and the values the screen shows.)*

<!-- END SOURCE: personAnalytics.plate.trajectories.year -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 235–236 | key: personAnalytics.plate.trajectories.decade -->

A line’s height at each decade is the number of those documents dated in it.

<!-- END SOURCE: personAnalytics.plate.trajectories.decade -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 238–239 | key: personAnalytics.plate.trajectories.year.share -->

A line’s height at each year is the share of that year’s dated documents that name the person, counting only the volumes whose editors tagged people. *(The end of it is new with L206; your answers 954 and 961.)*

<!-- END SOURCE: personAnalytics.plate.trajectories.year.share -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 241–242 | key: personAnalytics.plate.trajectories.decade.share -->

A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people.

<!-- END SOURCE: personAnalytics.plate.trajectories.decade.share -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 248–249 | key: personAnalytics.plate.identity -->

FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. *(Opens the plate's second paragraph, on both figures.)*

<!-- END SOURCE: personAnalytics.plate.identity -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 250–251 | key: personAnalytics.plate.undated -->

A document with no date is left out, so these counts differ from Corpus Analytics’.

<!-- END SOURCE: personAnalytics.plate.undated -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift | PersonAnalyticsExport.plate | lines: 256–257 | key: personAnalytics.plate.scope %@ -->

This figure only counts the documents in “%@”. *(A paragraph of its own under a scope: the scope's name as the screen shows it. The app moves the period inside the closing quotation mark, and adds none after a name that ends in one (row L169, your answer 738).)*

<!-- END SOURCE: personAnalytics.plate.scope %@ -->

### Analytics Export — Cross-Reference Analytics caveats

#### Unresolvable references — one

*The count is grouped and the sentence agrees with it (#1374 review, round 1, where one sentence said “%lld cross-reference(s) are” and printed a large count ungrouped).*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.provenance | lines: 100–101 | key: crossRefAnalytics.export.caveat.excluded.one | shared: iOS+macOS (single edit point) -->

Unresolvable references: %@ cross-reference in the printed volumes is left out, because it points to a document, page, or volume these volumes do not hold.

<!-- END SOURCE: crossRefAnalytics.export.caveat.excluded.one -->

#### Unresolvable references — several

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.provenance | lines: 102–103 | key: crossRefAnalytics.export.caveat.excluded.many | shared: iOS+macOS (single edit point) -->

Unresolvable references: %@ cross-references in the printed volumes are left out, because they point to a document, page, or volume these volumes do not hold.

<!-- END SOURCE: crossRefAnalytics.export.caveat.excluded.many -->

#### What a table of documents counts

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.provenance | lines: 137–138 | key: crossRefAnalytics.export.caveat.population.documents | shared: iOS+macOS (single edit point) -->

Population: this table counts references from one document to another, in the same volume or a different one.

<!-- END SOURCE: crossRefAnalytics.export.caveat.population.documents -->

#### What it leaves out

*(After the sentence above, where there are any. New with L176; your answer 838.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.populationCaveat(_:locale:) | lines: 142–145 | keys: crossRefAnalytics.export.caveat.unmatched.one, crossRefAnalytics.export.caveat.unmatched.many -->

**One:** It leaves out %@ that points to a page, a chapter, or a whole volume, which FRUS Explorer could not match to one document.

**More:** It leaves out %@ that point to a page, a chapter, or a whole volume, which FRUS Explorer could not match to one document.

<!-- END SOURCE: crossRefAnalytics.export.caveat.unmatched.one/.many -->

#### What the heat matrix’s table counts

*(New with L176; your answer 838.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.populationCaveat(_:locale:) | lines: 134–135 | key: crossRefAnalytics.export.caveat.population.volumes -->

Population: this table counts every reference from one volume to another, and leaves out references within a volume.

<!-- END SOURCE: crossRefAnalytics.export.caveat.population.volumes -->

#### The year line, until the years are narrowed

*(After “Year range: ”. New with L176; your answer 838.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.provenance | lines: 124–125 | key: crossRefAnalytics.export.range.every -->

every year, and documents with no date

<!-- END SOURCE: crossRefAnalytics.export.range.every -->

#### Heat matrix — which volumes it covers

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.matrixCaveats | lines: 256–259 | keys: crossRefAnalytics.export.caveat.matrixLimit.one, crossRefAnalytics.export.caveat.matrixLimit.many | shared: iOS+macOS (single edit point) -->

**One:** Selection: the matrix covers the %@ volume with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.

**More:** Selection: the matrix covers the %@ volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.

<!-- END SOURCE: crossRefAnalytics.export.caveat.matrixLimit.one/.many -->

#### Heat matrix — axes and labels

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.matrixCaveats | lines: 260–261 | key: crossRefAnalytics.export.caveat.matrixAxes | shared: iOS+macOS (single edit point) -->

Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.

<!-- END SOURCE: crossRefAnalytics.export.caveat.matrixAxes -->

#### Landmark Documents — what the score is

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.pageRankCaveat | lines: 267–268 | key: crossRefAnalytics.export.caveat.pageRank | shared: iOS+macOS (single edit point) -->

Score: PageRank over the citations FRUS Explorer could match, a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.

<!-- END SOURCE: crossRefAnalytics.export.caveat.pageRank -->

#### Cross-Reference Analytics — a figure's short plate (row Copy-5)

The ranking's, the distribution's and the matrix's figures print these in place of the method block, which stays in the CSV (D1). The first paragraph joins the figure's first sentence, which ends in one of the three volume phrases shared with Corpus and Person Analytics, with the sentences on its bars or its cells. The second joins “A reference counts when…” with the count of references left out, when there is one. The landmarks' export is a CSV alone and prints none of them. `Proofs/cross-reference-analytics.md` shows them joined.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 165–166 | key: crossRefAnalytics.plate.ranking %@ -->

The figure ranks the documents that the editors’ cross-references point to most often, counting the references %@. *(The first sentence of the ranking figure's plate; its %@ is one of the three volume phrases, “in the 3 volumes this device has indexed” and the rest.)*

<!-- END SOURCE: crossRefAnalytics.plate.ranking %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 168–169 | key: crossRefAnalytics.plate.ranking.bars -->

Each bar’s length is the number of those references that point to the document.

<!-- END SOURCE: crossRefAnalytics.plate.ranking.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 173–174 | key: crossRefAnalytics.plate.distribution %@ -->

The figure groups documents by how many of the editors’ cross-references point to them, counting the references %@.

<!-- END SOURCE: crossRefAnalytics.plate.distribution %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 176–177 | key: crossRefAnalytics.plate.distribution.bars -->

Each bar is one such group. Its height is the number of documents in the group.

<!-- END SOURCE: crossRefAnalytics.plate.distribution.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 180–181 | key: crossRefAnalytics.plate.distribution.outbound -->

A second bar in each group counts documents by the references they make, as the legend shows. *(Said only when the screen shows the outbound bars.)*

<!-- END SOURCE: crossRefAnalytics.plate.distribution.outbound -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 185–186 | key: crossRefAnalytics.plate.matrix %@ %@ -->

The figure counts the cross-references from one volume to another %1$@, for the %2$@ with the most references in and out. *(The first sentence of the matrix figure's plate: a volume phrase, then the count of volumes the matrix shows.)*

<!-- END SOURCE: crossRefAnalytics.plate.matrix %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 188–189 | key: crossRefAnalytics.plate.matrix.grid -->

Rows are the citing volumes, and columns the volumes they cite.

<!-- END SOURCE: crossRefAnalytics.plate.matrix.grid -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 190–191 | key: crossRefAnalytics.plate.matrix.cells -->

A cell’s number counts the row volume’s references to the column volume. Darker cells hold more.

<!-- END SOURCE: crossRefAnalytics.plate.matrix.cells -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 192–193 | key: crossRefAnalytics.plate.matrix.diagonal -->

Same-volume references are left out, so the diagonal is gray.

<!-- END SOURCE: crossRefAnalytics.plate.matrix.diagonal -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 200–201 | key: crossRefAnalytics.plate.dated -->

A reference counts when the document that makes it is dated within the years shown. *(Opens the second paragraph of all three plates. The year is the citing document's.)*

<!-- END SOURCE: crossRefAnalytics.plate.dated -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 205–206 | key: crossRefAnalytics.plate.excluded.one -->

The figure leaves out %@ reference that points to a document, page, or volume these volumes do not hold. *(Follows it when references were left out: the count of references FRUS Explorer could not match to a document.)*

<!-- END SOURCE: crossRefAnalytics.plate.excluded.one -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 207–208 | key: crossRefAnalytics.plate.excluded.many -->

The figure leaves out %@ references that point to a document, page, or volume these volumes do not hold.

<!-- END SOURCE: crossRefAnalytics.plate.excluded.many -->

#### A figure’s plate — the references that name no one document

*(Under a figure of documents, after the sentence above. New with L176; your answer 838.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.unmatchedSentence | lines: 231–234 | keys: crossRefAnalytics.plate.unmatched.also.one, crossRefAnalytics.plate.unmatched.also.many -->

**One:** It also leaves out %@ that points to a page, a chapter, or a whole volume, not to one document.

**More:** It also leaves out %@ that point to a page, a chapter, or a whole volume, not to one document.

<!-- END SOURCE: crossRefAnalytics.plate.unmatched.also.one/.many -->

#### The same, where no reference points outside these volumes

*(In place of “It also leaves out …”, which needs the sentence before it. New with L176.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.unmatchedSentence | lines: 237–240 | keys: crossRefAnalytics.plate.unmatched.one, crossRefAnalytics.plate.unmatched.many -->

**One:** The figure leaves out %@ reference that points to a page, a chapter, or a whole volume, not to one document.

**More:** The figure leaves out %@ references that point to a page, a chapter, or a whole volume, not to one document.

<!-- END SOURCE: crossRefAnalytics.plate.unmatched.one/.many -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift | CrossReferenceAnalyticsExport.plate | lines: 214–215 | key: crossRefAnalytics.plate.scope %@ -->

This figure only counts the references in “%@”. *(A paragraph of its own under a scope: the scope's name as the screen shows it. The app moves the period inside the closing quotation mark, and adds none after a name that ends in one (row L169, your answer 738).)*

<!-- END SOURCE: crossRefAnalytics.plate.scope %@ -->

### Analytics Export — Word Cloud caveats

<!-- A cloud never reads a document date, so its export deliberately carries no dating rule and no year-range line. The exported plate's figure title, axis line, and caption facts (wordcloud.export.figureTitle / .axis / .caption.*) are functional identifiers and are intentionally excluded here — all but one: the counted-as-printed caption segment (#1373), which states a method rather than identifying the plate, is kept below with the caveat it abbreviates. -->

#### Population

*The first line under a saved cloud. One of the next four sentences follows it.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.populationCaveat | lines: 377–380 | keys: wordcloud.export.caveat.population.one, wordcloud.export.caveat.population.many | shared: iOS+macOS (single edit point) -->

**One:** Population: these counts cover the %@ document in this scope, with its heading, source note, and footnotes.

**More:** Population: these counts cover the %@ documents in this scope, with their headings, source notes, and footnotes.

<!-- END SOURCE: wordcloud.export.caveat.population.one/.many -->

#### Population — what the share column divides by

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.populationCaveat | lines: 403–404 | key: wordcloud.export.caveat.share.all %@ | shared: iOS+macOS (single edit point) -->

The share column divides by %@, which is every word counted after the filters below. That is not the scope’s total word count. *(For a table by frequency, of all terms.)*

<!-- END SOURCE: wordcloud.export.caveat.share.all %@ -->

#### Population — the same, under a lens

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.populationCaveat | lines: 405–406 | key: wordcloud.export.caveat.share.kind %@ | shared: iOS+macOS (single edit point) -->

The share column divides by %@, which is every word of this kind counted after the filters below. That is not the scope’s total word count, and these shares cannot be compared with those of another kind.

<!-- END SOURCE: wordcloud.export.caveat.share.kind %@ -->

#### Population — the two totals of a Distinctive table

*A Distinctive table has no share column. Its scores are worked out from these two totals.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.populationCaveat | lines: 389–392 | keys: wordcloud.export.caveat.totals.all.one, wordcloud.export.caveat.totals.all.many | shared: iOS+macOS (single edit point) -->

**One:** The %1$@ document holds %2$@ words, counted after the filters below. The whole series holds %3$@, counted the same way.

**More:** The %1$@ documents hold %2$@ words, counted after the filters below. The whole series holds %3$@, counted the same way. *(“The 963 documents hold 289,810 words, counted after the filters below. The whole series holds 94,682,065, counted the same way.”)*

<!-- END SOURCE: wordcloud.export.caveat.totals.all.one/.many -->

#### Population — the same, under a lens

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.populationCaveat | lines: 396–399 | keys: wordcloud.export.caveat.totals.kind.one, wordcloud.export.caveat.totals.kind.many | shared: iOS+macOS (single edit point) -->

**One:** The %1$@ document holds %2$@ words of this kind, counted after the filters below. The whole series holds %3$@, counted the same way.

**More:** The %1$@ documents hold %2$@ words of this kind, counted after the filters below. The whole series holds %3$@, counted the same way.

<!-- END SOURCE: wordcloud.export.caveat.totals.kind.one/.many -->

#### Coverage, for a working corpus (L65)

*A working corpus's cloud counts the corpus's documents indexed on the device that made it. The caveat follows Population, and the corpus's own sentence fills its `%@`: “142 of 267 documents indexed on this device”. A corpus wholly indexed takes the first form; one with documents in volumes the device has not indexed, the second.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.coverageCaveat | lines: 508–509 | key: wordcloud.export.caveat.coverage %@ | shared: iOS+macOS (single edit point) -->

Coverage: %@.

<!-- END SOURCE: wordcloud.export.caveat.coverage -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.coverageCaveat | lines: 511–512 | key: wordcloud.export.caveat.coverage.partial %@ | shared: iOS+macOS (single edit point) -->

Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed.

<!-- END SOURCE: wordcloud.export.caveat.coverage.partial -->

#### How much of a saved search is counted (L172)

*Your answers 740 and 786. A saved search's cloud counts the search's first 1,000 results. Where it has more, the cloud says so on a second line under its title, below “100 terms from 1,000 documents”, and so does a comparison's column; its files say it in the words of the second block, in the CSV after Population and in an exported image's caption, where the sentence goes without its period. `%1$@` is how many results are counted and `%2$@` how many there are, each grouped: “Counts the first 1,000 of this search’s 6,987 results.” A search with 1,000 results or fewer has no such line.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | SavedSearchCut.sentence(locale:) | lines: 745–746 | key: wordcloud.scope.searchCut %@ %@ | shared: iOS+macOS (single edit point) -->

Counts the first %1$@ of this search’s %2$@ results.

<!-- END SOURCE: wordcloud.scope.searchCut %@ %@ -->

#### The same, under Distinctive — how many of them are documents

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | SavedSearchCut.sentence | lines: 750–753 | keys: wordcloud.scope.searchCut.documents.one, wordcloud.scope.searchCut.documents.many | shared: iOS+macOS (single edit point) -->

**One:** Counts the %1$@ document among the first %2$@ of this search’s %3$@ results.

**More:** Counts the %1$@ documents among the first %2$@ of this search’s %3$@ results.

<!-- END SOURCE: wordcloud.scope.searchCut.documents.one/.many -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | SavedSearchCut.exportSentence(locale:) | lines: 766–767 | key: wordcloud.export.caveat.searchCut %@ %@ | shared: iOS+macOS (single edit point) -->

Counts the first %1$@ of the saved search’s %2$@ results.

<!-- END SOURCE: wordcloud.export.caveat.searchCut %@ %@ -->

#### The same, under Distinctive — how many of them are documents

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | SavedSearchCut.exportSentence | lines: 771–774 | keys: wordcloud.export.caveat.searchCut.documents.one, wordcloud.export.caveat.searchCut.documents.many | shared: iOS+macOS (single edit point) -->

**One:** Counts the %1$@ document among the first %2$@ of the saved search’s %3$@ results.

**More:** Counts the %1$@ documents among the first %2$@ of the saved search’s %3$@ results.

<!-- END SOURCE: wordcloud.export.caveat.searchCut.documents.one/.many -->

#### Coverage, for a working corpus — on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.coverageCaveat(_:place:) | lines: 531–532 | key: wordcloud.export.caveat.coverage.partial.server %@ -->

*The partial form above, where the host keeps its volumes on a server, as the web edition does. `%@` is the server's coverage phrase, below. The app never prints it.*

Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this server has not indexed.

<!-- END SOURCE: wordcloud.export.caveat.coverage.partial.server %@ -->

#### The coverage phrase — on a server, one document (#2197)
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusResolution.coverageDescription(for:) | lines: 87–88 | key: workingCorpus.coverage.one.server %@ %@ -->

*The phrase a working corpus's word cloud export prints in its caption and in the coverage lines above, where the host keeps its volumes on a server, as the web edition does, in place of the app's “%2$@ of %1$@ document indexed on this device” (`workingCorpus.coverage.one %@ %@`). `%1$@` is the corpus's documents and `%2$@` how many of them the server has indexed, each grouped; this form is for a corpus of one document, “1 of 1 document indexed on this server”. The app never prints it.*

%2$@ of %1$@ document indexed on this server

<!-- END SOURCE: workingCorpus.coverage.one.server %@ %@ -->

#### The coverage phrase — on a server, several documents (#2197)
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | WorkingCorpusResolution.coverageDescription(for:) | lines: 89–90 | key: workingCorpus.coverage.many.server %@ %@ -->

*The same phrase for any other count, “142 of 267 documents indexed on this server”, in place of the app's `workingCorpus.coverage.many %@ %@`, which `Proofs/word-cloud.md` quotes. The app never prints it.*

%2$@ of %1$@ documents indexed on this server

<!-- END SOURCE: workingCorpus.coverage.many.server %@ %@ -->

#### Stopwords

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.provenance | lines: 122–123 | key: wordcloud.export.caveat.stopwords %@ %@ | shared: iOS+macOS (single edit point) -->

Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is %@; classification markings, months, and weekdays (secret, confidential, january…) are %@.

<!-- END SOURCE: wordcloud.export.caveat.stopwords -->

#### Stopwords caveat — the two fill-in phrases

*Each `%@` slot above (first the boilerplate filter, then the markings filter) is filled with one of these two fragments, depending on whether that filter is on.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.provenance | lines: 125–129 | keys: wordcloud.export.caveat.stopwords.excluded, wordcloud.export.caveat.stopwords.kept | shared: iOS+macOS (single edit point) -->

**Filter on:** also removed

**Filter off:** kept

<!-- END SOURCE: wordcloud.export.caveat.stopwords.excluded/.kept -->

#### Tuning thresholds
<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.tuningCaveat(_:locale:) | lines: 469–470 | key: wordcloud.export.caveat.tuning.folded %@ | shared: iOS+macOS (single edit point) -->

*(The owner’s wording (row 1.1’s copy pass, answer 395), at the default thresholds. A minimum of one occurrence leaves nothing out, so the occurrence threshold is named only above one, as in the two sentences below. Each %@ is a count and its noun, “3 characters”, singular at one.)*

Tuning: words shorter than %@ are left out, and plurals are counted with their singulars.

<!-- END SOURCE: wordcloud.export.caveat.tuning.folded %@ -->

#### Tuning thresholds: plurals apart
<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.tuningCaveat(_:locale:) | lines: 473–474 | key: wordcloud.export.caveat.tuning.apart %@ | shared: iOS+macOS (single edit point) -->

*(With plurals counted apart from their singulars.)*

Tuning: words shorter than %@ are left out, and plurals are counted apart from their singulars.

<!-- END SOURCE: wordcloud.export.caveat.tuning.apart %@ -->

#### Tuning thresholds: rare words too
<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.tuningCaveat(_:locale:) | lines: 485–486 | key: wordcloud.export.caveat.tuning.rare.folded %@ %@ | shared: iOS+macOS (single edit point) -->

*(With an occurrence threshold above one: “5 times”.)*

Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are left out, and plurals are counted with their singulars.

<!-- END SOURCE: wordcloud.export.caveat.tuning.rare.folded %@ %@ -->

#### Tuning thresholds: rare words too, plurals apart
<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.tuningCaveat(_:locale:) | lines: 489–490 | key: wordcloud.export.caveat.tuning.rare.apart %@ %@ | shared: iOS+macOS (single edit point) -->

Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are left out, and plurals are counted apart from their singulars.

<!-- END SOURCE: wordcloud.export.caveat.tuning.rare.apart %@ %@ -->

#### Words hidden by hand — one word

*The count is grouped and the sentence agrees with it: one word “was … is … It … it”, several “were … are … They … they” (#1374 review, round 1, where one sentence said “%lld word(s) were”).*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.provenance | lines: 143–144 | key: wordcloud.export.caveat.hidden.one | shared: iOS+macOS (single edit point) -->

Hidden words: %@ word was hidden by hand in this cloud and is absent from this export. It was counted before being hidden, so it remains in the total above.

<!-- END SOURCE: wordcloud.export.caveat.hidden.one -->

#### Words hidden by hand — several

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.provenance | lines: 145–146 | key: wordcloud.export.caveat.hidden.many | shared: iOS+macOS (single edit point) -->

Hidden words: %@ words were hidden by hand in this cloud and are absent from this export. They were counted before being hidden, so they remain in the total above.

<!-- END SOURCE: wordcloud.export.caveat.hidden.many -->

#### Personal stop lists — only your global list removed words

*#1478, your close-out answer: the sentence names only the lists that removed something, so it never prints “0 words”, and each count is grouped (“1,204 words”) and agrees with its verb. Each count is the size of the list. With both lists empty the export carries no stop-lists sentence. `%@` is the count alone (“1”, “1,204”).*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 562–563 | key: wordcloud.export.caveat.stopLists.global.one | shared: iOS+macOS (single edit point) -->

Your stop lists: %@ word from your global hidden-word list was removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.export.caveat.stopLists.global.one -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 564–565 | key: wordcloud.export.caveat.stopLists.global.many | shared: iOS+macOS (single edit point) -->

Your stop lists: %@ words from your global hidden-word list were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.export.caveat.stopLists.global.many -->

#### Personal stop lists — only this lens’s list removed words

*`%1$@` is the count alone (“1”, “3”); `%2$@` is the lens’s name (“Concepts”).*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 570–571 | key: wordcloud.export.caveat.stopLists.lens.one %@ %@ | shared: iOS+macOS (single edit point) -->

Your stop lists: %1$@ word from your list for the “%2$@” lens was removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.export.caveat.stopLists.lens.one %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 572–573 | key: wordcloud.export.caveat.stopLists.lens.many %@ %@ | shared: iOS+macOS (single edit point) -->

Your stop lists: %1$@ words from your list for the “%2$@” lens were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.export.caveat.stopLists.lens.many %@ %@ -->

#### Personal stop lists — both lists removed words

*Two phrases joined by “and” take “were” at every count. `%1$@` and `%2$@` are each a count with its noun, from the two forms below (“1 word”, “3 words”); `%3$@` is the lens’s name.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 586–587 | key: wordcloud.export.caveat.stopLists.both %@ %@ %@ | shared: iOS+macOS (single edit point) -->

Your stop lists: %1$@ from your global hidden-word list and %2$@ from your list for the “%3$@” lens were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.export.caveat.stopLists.both %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 579–580 | key: wordcloud.export.caveat.stopLists.words.one | shared: iOS+macOS (single edit point) -->

%@ word

<!-- END SOURCE: wordcloud.export.caveat.stopLists.words.one -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.stopListsCaveat | lines: 581–582 | key: wordcloud.export.caveat.stopLists.words.many | shared: iOS+macOS (single edit point) -->

%@ words

<!-- END SOURCE: wordcloud.export.caveat.stopLists.words.many -->

#### What a lens holds

*One of them, for the table’s own lens. A table of all terms has none.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.kindOfWordCaveat | lines: 423–445 | keys: wordcloud.export.caveat.kind.topics, wordcloud.export.caveat.kind.actions, wordcloud.export.caveat.kind.descriptors, wordcloud.export.caveat.kind.people, wordcloud.export.caveat.kind.places, wordcloud.export.caveat.kind.organizations, wordcloud.export.caveat.kind.concepts, wordcloud.export.caveat.kind.sentiment | shared: iOS+macOS (single edit point) -->

**Topics:** Kind of word: only nouns, as the device’s language analysis picked them out.

**Actions:** Kind of word: only verbs, as the device’s language analysis picked them out.

**Descriptors:** Kind of word: only adjectives, as the device’s language analysis picked them out.

**People:** Kind of word: only the names of people that the device’s language analysis picked out.

**Places:** Kind of word: only the names of places that the device’s language analysis picked out.

**Organizations:** Kind of word: only the names of organizations that the device’s language analysis picked out.

**Concepts:** Kind of word: only words on FRUS Explorer’s own list of concepts, such as “sovereignty” and “deterrence.”

**Sentiment:** Kind of word: only words on FRUS Explorer’s own lists of positive and negative words, such as “peace” and “war.”

<!-- END SOURCE: wordcloud.export.caveat.kind.topics/.actions/.descriptors/.people/.places/.organizations/.concepts/.sentiment -->

#### Under a saved picture — the colors of Sentiment

*A segment of the line under the picture’s title. Under every other lens but All terms the segment is the lens’s name.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.lensCaptionSegment | lines: 323–324 | key: wordcloud.export.caption.sentiment | shared: iOS+macOS (single edit point) -->

Sentiment: positive words in green, negative in red

<!-- END SOURCE: wordcloud.export.caption.sentiment -->

#### Under a saved picture — words hidden by hand

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.figureCaption | lines: 288–291 | keys: wordcloud.export.caption.hidden.one, wordcloud.export.caption.hidden.many | shared: iOS+macOS (single edit point) -->

**One:** %@ word hidden by hand

**More:** %@ words hidden by hand

<!-- END SOURCE: wordcloud.export.caption.hidden.one/.many -->

#### Under a saved picture — sized by Distinctive

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.figureCaption | lines: 298–299 | key: wordcloud.export.caption.keyness | shared: iOS+macOS (single edit point) -->

sized by how clearly each word stands out against the whole FRUS series

<!-- END SOURCE: wordcloud.export.caption.keyness -->

#### Counted as printed

*Added by #1373 review round 1. Carried only by a cloud whose words were counted without the device's lemmatiser — All terms, Concepts or Sentiment, which still draw then, and Topics, Actions or Descriptors while the device can still tell parts of speech apart. The first three blocks below say the same thing on three surfaces a reader meets after the device that made the cloud has moved on: the CSV's caveats, the exported image's caption line, and the cloud embedded in a collection export (that plate otherwise carries only its title). The on-screen line is §12.4's* Counted as printed.

*Changed by #1608 (2026-10-12). The caveat's example was “negotiation” and “negotiations”, which is false while* Merge plural and singular forms *is on (the default): a printed count still folds a regular plural by rule, and counts those two as one word. It is now a verb, which no rule folds. The last two blocks are new: since #1608 such a cloud has a Distinctive ranking, against a corpus reference counted as printed, and its CSV and its image say so.*

*Changed for decision 38 of the 2026-10-14 plan of record (2026-10-16). The image's two caption segments and the collection plate's line said only that the words were counted, or counted and compared, as printed, where the screen and the CSV also say that another device can count differently. They now carry your sentence, “Counted as printed on this device; another device may count differently.”: the plate as you wrote it, and the image's caption as a segment of its line, in the counted form under Frequency and the counted-and-compared form under Distinctive. Each replaces “not in dictionary forms” (the caption) or “the device that made this cloud was not reducing words to their dictionary forms” (the plate). A collection's cloud is sized by frequency, so its plate has no counted-and-compared form.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.countedAsPrintedCaveat | lines: 630–631 | key: wordcloud.export.caveat.countedAsPrinted | shared: iOS+macOS (single edit point) -->

Counting: these words were counted as printed. When this cloud was made, the device’s language analysis was not reducing words to their dictionary forms, so “negotiate” and “negotiated” are two words here where a device whose language analysis works counts one. These counts and shares cannot be compared with a cloud counted in dictionary forms.

<!-- END SOURCE: wordcloud.export.caveat.countedAsPrinted -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.countedAsPrintedCaptionSegment | lines: 692–693 | key: wordcloud.export.caption.countedAsPrinted | shared: iOS+macOS (single edit point) -->

counted as printed on this device; another device may count differently

<!-- END SOURCE: wordcloud.export.caption.countedAsPrinted -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.countedAsPrintedPlateLine | lines: 264–265 | key: wordcloud.export.collection.countedAsPrinted | shared: iOS+macOS (single edit point) -->

Counted as printed on this device; another device may count differently.

<!-- END SOURCE: wordcloud.export.collection.countedAsPrinted -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.comparedAsPrintedCaveat | lines: 642–643 | key: wordcloud.export.caveat.keyness.comparedAsPrinted | shared: iOS+macOS (single edit point) -->

Keyness reference: because these words were counted as printed, each was scored against a reference for the whole FRUS series that was counted as printed too. A device whose language analysis reduces words to their dictionary forms (a Mac, or another iPhone or iPad) scores dictionary forms against a reference counted in dictionary forms, so its keyness table for this scope can differ from this one.

<!-- END SOURCE: wordcloud.export.caveat.keyness.comparedAsPrinted -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.printedFormsCaptionSegment | lines: 679–680 | key: wordcloud.export.caption.comparedAsPrinted | shared: iOS+macOS (single edit point) -->

counted and compared as printed on this device; another device may count and compare differently

<!-- END SOURCE: wordcloud.export.caption.comparedAsPrinted -->

---

#### An export with no scope chosen (row Copy-5, Copy-2a's finding)

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.scopeDescription | lines: 642–642 | key: analytics.export.scope.indexed -->

All indexed volumes *(The Scope line and the plate's facts line of an export of Corpus, Person or Cross-Reference Analytics with no scope chosen, as their scope bar reads. A surface that states the series' corpus keeps “Whole corpus”, `analytics.export.scope.wholeCorpus`.)*

<!-- END SOURCE: analytics.export.scope.indexed -->

#### Corpus Analytics — a figure's short plate (row Copy-5)

A Corpus Analytics figure by year, decade, month or day prints these in place of the method block, which stays in the CSV (D1). The first paragraph joins a first sentence (a “counts” string, with one of the three volume phrases, shared with Person Analytics, in its last %@), “A term counts…”, and the sentences for the marks the chart draws: a single term's bars by year or decade, a comparison's lines, or a single term's one line by month or day. The second paragraph joins “Each document sits…” with one of the two sentences on a document with no date. A chart by subseries or by volume draws no figure, so it prints none of them. `Proofs/corpus-analytics.md` shows them joined.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 216–216 | key: analytics.plate.corpus.period.year -->

year *(The period word the plate's sentences name, %@ in them. Also “decade”, “month” and “day” below.)*

<!-- END SOURCE: analytics.plate.corpus.period.year -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 217–217 | key: analytics.plate.corpus.period.decade -->

decade

<!-- END SOURCE: analytics.plate.corpus.period.decade -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 218–218 | key: analytics.plate.corpus.period.month -->

month

<!-- END SOURCE: analytics.plate.corpus.period.month -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 219–219 | key: analytics.plate.corpus.period.day -->

day

<!-- END SOURCE: analytics.plate.corpus.period.day -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateVolumes | lines: 483–484 | key: analytics.plate.volumes.series %@ %@ -->

in the whole series, all %1$@ published when FRUS Explorer checked online on %2$@ *(Ends the first sentence of a short plate counted from the device's index (Corpus and Person Analytics) when every published volume is indexed and FRUS Explorer has checked the series online: the count of volumes, then the reader's day of the check.)*

<!-- END SOURCE: analytics.plate.volumes.series %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateVolumes | lines: 487–488 | key: analytics.plate.volumes.offered %@ -->

in all %@ this version of FRUS Explorer offers *(Ends that sentence when every volume this version offers is indexed and FRUS Explorer has not checked online.)*

<!-- END SOURCE: analytics.plate.volumes.offered %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateVolumes | lines: 495–496 | key: analytics.plate.volumes.device %@ -->

in the %@ this device has indexed *(Ends that sentence otherwise: the count of volumes indexed on the device.)*

<!-- END SOURCE: analytics.plate.volumes.device %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateVolumes | lines: 491–492 | key: analytics.plate.volumes.server %@ -->

in the %@ this server has indexed *(Ends that sentence in place of the phrase above where the host keeps its volumes on a server, as the web edition does (#2197): the count of volumes indexed on the server. The app never prints it.)*

<!-- END SOURCE: analytics.plate.volumes.server %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 228–229 | key: analytics.plate.corpus.counts.occurrences %@ %@ -->

The figure counts each time %1$@ occurs %2$@. *(The plate's first sentence: the term, then one of the three volume phrases above, or on a server the fourth.)*

<!-- END SOURCE: analytics.plate.corpus.counts.occurrences %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 232–233 | key: analytics.plate.corpus.counts.occurrences.each %@ %@ -->

For each of %1$@, the figure counts each time it occurs %2$@. *(The first sentence for a comparison: the terms in quotation marks, joined with “and,” then a volume phrase. The app moves each comma inside the quotation mark before it: For each of “Berlin,” “Cuba,” and “Laos,” the figure counts… (row L169, your answer 738).)*

<!-- END SOURCE: analytics.plate.corpus.counts.occurrences.each %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 235–236 | key: analytics.plate.corpus.counts.documents %@ %@ -->

The figure counts the documents that contain %1$@ %2$@. *(The first sentence when the chart counts documents, as it opens.)*

<!-- END SOURCE: analytics.plate.corpus.counts.documents %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 239–240 | key: analytics.plate.corpus.counts.documents.each %@ %@ -->

For each of %1$@, the figure counts the documents that contain it %2$@. *(The first sentence for a comparison that counts documents.)*

<!-- END SOURCE: analytics.plate.corpus.counts.documents.each %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 242–243 | key: analytics.plate.corpus.forms -->

A term counts in every form FRUS Explorer’s search matches, such as a plural.

<!-- END SOURCE: analytics.plate.corpus.forms -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 250–251 | key: analytics.plate.corpus.line.share %@ -->

A line’s height is the share of each %@’s documents that contain its term.

<!-- END SOURCE: analytics.plate.corpus.line.share %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 254–255 | key: analytics.plate.corpus.line.occurrences %@ -->

A line’s height is the number of times its term occurs in each %@’s documents.

<!-- END SOURCE: analytics.plate.corpus.line.occurrences %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 258–259 | key: analytics.plate.corpus.line.documents %@ -->

A line’s height is the number of each %@’s documents that contain its term.

<!-- END SOURCE: analytics.plate.corpus.line.documents %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 262–263 | key: analytics.plate.corpus.lines -->

Each term has its own line, colored as the legend shows.

<!-- END SOURCE: analytics.plate.corpus.lines -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 264–264 | key: analytics.plate.corpus.coloring.term -->

Colored by term *(In the facts line of a comparison's figure.)*

<!-- END SOURCE: analytics.plate.corpus.coloring.term -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 267–268 | key: analytics.plate.corpus.bar.share %@ -->

Each bar’s height is the share of its %@’s documents that contain the term.

<!-- END SOURCE: analytics.plate.corpus.bar.share %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 271–272 | key: analytics.plate.corpus.bar.occurrences %@ -->

Each bar’s height is the number of times the term occurs in its %@’s documents.

<!-- END SOURCE: analytics.plate.corpus.bar.occurrences %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 275–276 | key: analytics.plate.corpus.bar.documents %@ -->

Each bar’s height is the number of those documents dated in its %@.

<!-- END SOURCE: analytics.plate.corpus.bar.documents %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | AnalyticsProvenance.plateWholeDecades(_:) | lines: 673–674 | key: analytics.plate.wholeDecades %@ -->

The figure counts whole decades, so it includes years outside %@. *(After the height, by decade, when the years chosen start or end partway through one, and in Person Analytics’ figure too, and in those of About the Series’ charts by decade. New with L176.)*

<!-- END SOURCE: analytics.plate.wholeDecades %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 280–281 | key: analytics.plate.corpus.bar.colors -->

Its colors show the volumes those documents come from, as the legend names them.

<!-- END SOURCE: analytics.plate.corpus.bar.colors -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 283–284 | key: analytics.plate.corpus.bar.curve -->

A gray curve joins the bars’ tops. *(Said only when the screen's curve is on, as it opens.)*

<!-- END SOURCE: analytics.plate.corpus.bar.curve -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 286–286 | key: analytics.plate.corpus.coloring.volume -->

Colored by volume *(In the facts line of a single term's figure by year or by decade.)*

<!-- END SOURCE: analytics.plate.corpus.coloring.volume -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 289–290 | key: analytics.plate.corpus.line.one.occurrences %@ -->

The line’s height is the number of times the term occurs in each %@’s documents.

<!-- END SOURCE: analytics.plate.corpus.line.one.occurrences %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 292–293 | key: analytics.plate.corpus.line.one.documents %@ -->

The line’s height is the number of those documents dated in each %@.

<!-- END SOURCE: analytics.plate.corpus.line.one.documents %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 296–297 | key: analytics.plate.corpus.dated -->

Each document sits at the date its editors gave it, or at the first day of a range.

<!-- END SOURCE: analytics.plate.corpus.dated -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 299–300 | key: analytics.plate.corpus.undated.volume -->

A document with no date counts in the first year its volume covers.

<!-- END SOURCE: analytics.plate.corpus.undated.volume -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 301–301 | key: analytics.plate.corpus.undated.left -->

A document with no date is left out.

<!-- END SOURCE: analytics.plate.corpus.undated.left -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift | CorpusAnalyticsExport.plate | lines: 305–306 | key: analytics.plate.corpus.scope %@ -->

This figure only counts the documents in “%@”. *(A paragraph of its own under a scope: the scope's name as the screen shows it. The app moves the period inside the closing quotation mark, and adds none after a name that ends in one (row L169, your answer 738).)*

<!-- END SOURCE: analytics.plate.corpus.scope %@ -->

---

## 12. Word Cloud — Keyness and its Reference

*The keyness measure and the bundled corpus reference it is scored against, plus every state in which the app refuses to score rather than showing a number it cannot stand behind. §5 already carries the word cloud's info popover and settings footers; these are the keyness strings added since. This section is new in this regeneration.*

---

### 12.1 What the two measures are

#### Frequency and Distinctive

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.measure.title | popover item title — the heading above is this string -->

Frequency vs. Distinctive

<!-- END SOURCE: wordcloud.info.measure.title -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1623–1624 | key: wordcloud.info.measure.detail -->

Frequency sizes each word by how often it appears here. That tends to surface the vocabulary every FRUS volume shares. Distinctive compares this scope with bundled reference data for the whole series. It sizes each word by how strong the evidence is that the word is used more here than across the series, measured by log-likelihood keyness, the corpus-linguistics standard. Distinctive lists only words used more here than in the series.

<!-- END SOURCE: wordcloud.info.measure.detail -->

*Added by row L137 (#2239), in your words (answer 652). It follows the paragraph above in the same item, after a
space. In a volume the app's list of the series' documents doesn't name, such as one the Office publishes after this
version of the app, the documents are the pages the volume numbers outside its front matter (answer 655).*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1626–1627 | key: wordcloud.info.measure.seriesDocuments -->

Distinctive counts the documents alone, as the reference data does. It leaves out each volume’s front matter and the editors’ notes that open its chapters.

<!-- END SOURCE: wordcloud.info.measure.seriesDocuments -->

---

#### The two numbers on each row

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.keyness.numbers.title | popover item title — the heading above is this string -->

Reading the Distinctive list

<!-- END SOURCE: wordcloud.info.keyness.numbers.title -->

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1631–1632 | key: wordcloud.info.keyness.numbers.detail -->

Each row shows two numbers, and they answer different questions. The score on the right, log-likelihood (G²), measures how strong the evidence is that the difference is real, and the list is ranked by it. “38× more often here” is the effect size: how much more often the word is used here than across the whole series, per word of text. The score grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” is too rare across the series to be counted in the reference, so its multiple is an upper bound.

<!-- END SOURCE: wordcloud.info.keyness.numbers.detail -->

---

#### How many words were ranked, named on screen

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1061–1062 | key: wordcloud.keyness.caveat.truncated %@ -->

*The note under “Size words by” when Distinctive ranked only this scope’s most frequent words. `%@` is how many words it ranked, with its digits grouped (row L131, #2235): “Ranked among this scope’s 1,000 most frequent words.” The words are unchanged; until then the key was `wordcloud.keyness.caveat.truncated %lld`, and the count printed as “1000”.*

Ranked among this scope’s %@ most frequent words.

<!-- END SOURCE: wordcloud.keyness.caveat.truncated %@ -->

#### The floor it ranked over, named on screen
<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1067–1070 | keys: wordcloud.keyness.caveat.complete.one, wordcloud.keyness.caveat.complete.many -->

*The note under “Size words by” when Distinctive ranked every word in the scope that clears its floor, where the line above is shown when it ranked only the most frequent. `%@` is the floor, which chooses the form.*

**One:** Ranked over every word occurring at least %@ time here.

**More:** Ranked over every word occurring at least %@ times here.

<!-- END SOURCE: wordcloud.keyness.caveat.complete.one/.many -->

---

#### The reference, named on screen

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1075–1076 | key: wordcloud.keyness.caveat.reference %@ -->

*Item 50's wording for Collocates' note, given to the Word Cloud's (row 1.1's copy pass, your answer 451). `%@` is the cutoff, grouped. It read “Words occurring fewer than 110 times corpus-wide are unpriced and score as if new.” until then, and a row read “6 here · fewer than 110 corpus-wide (unpriced)”, now “series-wide”, as Collocates' rows read.*

Unpriced: a word used fewer than %@ times in the whole series has no series-wide count, so it scores as if the series never used it.

<!-- END SOURCE: wordcloud.keyness.caveat.reference %@ -->

---

### 12.2 When keyness is unavailable, and why

#### No reference shipped

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 406–407 | key: wordcloud.keyness.unavailable.noArtifact -->

The app couldn’t read its word counts for the series, so Distinctive has nothing to compare this scope with. Quit the app and open it again. If Distinctive still doesn’t work, check for an update to the app.

<!-- END SOURCE: wordcloud.keyness.unavailable.noArtifact -->

---

#### Distinctive can’t rank names

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.distinctiveUnavailableDetail | lines: 409–410 | key: wordcloud.keyness.unavailable.names -->

Distinctive can’t rank names, because the app has no count of them for the whole series. Choose Frequency, or a lens that doesn’t show names.

<!-- END SOURCE: wordcloud.keyness.unavailable.names -->

---

#### Your settings count words differently

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.distinctiveUnavailableDetail | lines: 414–417 | keys: wordcloud.keyness.unavailable.mismatch %@, wordcloud.keyness.unavailable.mismatch.several %@ -->

**One setting:** Distinctive compares this scope with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Distinctive, change that back in Settings → Word Cloud.

**More than one:** Distinctive compares this scope with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Distinctive, change those back in Settings → Word Cloud. *(%@ is each setting and how it stands: “Merge plural and singular forms” is off.)*

<!-- END SOURCE: wordcloud.keyness.unavailable.mismatch %@/.several %@ -->

---

#### Your settings count words differently — how each stands

*Distinctive and Collocates both name them so. Several are joined by semicolons.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudSettingNames.differences | lines: 531–541 | keys: wordcloud.keyness.mismatch.plurals, wordcloud.keyness.mismatch.markings, wordcloud.keyness.mismatch.boilerplate, wordcloud.keyness.mismatch.length %@ -->

**Merge plural and singular forms:** “Merge plural and singular forms” is off

**Filter classification markings:** “Filter classification markings” is off

**Hide common diplomatic words:** “Hide common diplomatic words” is off

**Minimum word length:** “Minimum word length” is below %@

<!-- END SOURCE: wordcloud.keyness.mismatch.plurals/.markings/.boilerplate/.length %@ -->

---

#### Nothing in this scope clears the floor

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 425–428 | keys: wordcloud.keyness.unavailable.floor.one, wordcloud.keyness.unavailable.floor.many -->

**One:** No word appears at least %@ time in this scope, so Distinctive ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents.

**More:** No word appears at least %@ times in this scope, so Distinctive ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents.

<!-- END SOURCE: wordcloud.keyness.unavailable.floor.one/.many -->

---

#### Nothing here is used more than corpus-wide

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says what the scope is compared with, the whole series, where “across the corpus” read as the device’s own
> index. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.keyness.unavailable.nothingDistinctive -->

Nothing here is used more than it is across the corpus. This scope’s vocabulary is typical of the series.

<!-- END SOURCE: wordcloud.keyness.unavailable.nothingDistinctive -->

---

#### Nothing here is used more than across the whole series (Copy-2a)

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 432–433 | key: wordcloud.keyness.unavailable.nothingDistinctive.v2 -->

Compared with the whole series, no word is used more often in this scope. Its vocabulary is typical of the series.

<!-- END SOURCE: wordcloud.keyness.unavailable.nothingDistinctive.v2 -->

---

#### This scope holds the whole series

*Added by row L137 (#2239), in your words (answer 652). Shown under Distinctive when a scope holds every document in
the series: All Indexed Volumes on a library of every volume, or a volume scope of all of them. A scope short of a few
of the series' documents is still ranked.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 437–438 | key: wordcloud.keyness.unavailable.wholeSeries -->

Distinctive compares a scope with the whole series. This scope holds every document in the series, so there’s nothing to compare it with. Size words by frequency to see its most common words.

<!-- END SOURCE: wordcloud.keyness.unavailable.wholeSeries -->

---

#### This scope holds none of the series' documents

*Added by row L137 (#2239), in your words (answer 654). Shown under Distinctive when a scope holds text and none of
the series' documents: a page of front matter or an editors' note that opens a chapter, opened on its own, or a tag or
a collection that holds only such pages. A scope that holds documents as well ranks them.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 442–443 | key: wordcloud.keyness.unavailable.noSeriesDocuments -->

Distinctive counts the series’ documents alone, as the reference data does. This scope holds none of those documents, only front matter or the editors’ notes that open a chapter. Size words by frequency to see its most common words.

<!-- END SOURCE: wordcloud.keyness.unavailable.noSeriesDocuments -->

---

#### This device counted the words as printed

*Added by #1373. Shown under Distinctive when the scope's words were counted without the device's lemmatiser. Reworded by #1539: the app checks again each time it becomes active, and the cloud is counted again when a check finds the lemmatiser working.*

*Since #1608 (2026-10-12) a reader should not meet it. A cloud counted as printed is now ranked against a second corpus reference that was counted as printed, and says so (§12.4,* Counted and compared as printed*). This sentence is left for a launch on which that second reference could not be loaded. Its text is unchanged.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 420–421 | key: wordcloud.keyness.unavailable.languageAnalysis -->

These words were counted as printed, because this device’s language analysis wasn’t reducing them to their dictionary forms, and the app couldn’t read its counts of printed words for the series. Choose Frequency instead. The app checks again each time you come back to it, and the cloud is counted again if the analysis recovers; if it doesn’t, quitting and reopening the app may restore it.

<!-- END SOURCE: wordcloud.keyness.unavailable.languageAnalysis -->

---

#### This lens found too few words to draw

*Under Not Enough Words. The other lenses never have too few.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.insufficientDetail | lines: 377–390 | keys: wordcloud.lens.insufficient.people, wordcloud.lens.insufficient.places, wordcloud.lens.insufficient.organizations, wordcloud.lens.insufficient.concepts, wordcloud.lens.insufficient.sentiment -->

**People:** The app recognized too few names of people in this scope to fill a cloud. Try a broader scope or a different lens.

**Places:** The app recognized too few names of places in this scope to fill a cloud. Try a broader scope or a different lens.

**Organizations:** The app recognized too few names of organizations in this scope to fill a cloud. Try a broader scope or a different lens.

**Concepts:** This scope uses too few words from the Concepts list to fill a cloud. Try a broader scope or a different lens.

**Sentiment:** This scope uses too few words from the Sentiment list to fill a cloud. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.insufficient.people/.places/.organizations/.concepts/.sentiment -->

---

#### The count failed

*Under Couldn’t Build Word Cloud.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.failedDetail | lines: 450–451 | key: wordcloud.error.detail -->

The app couldn’t count these words, because the search index didn’t answer. Close this word cloud and open it again.

<!-- END SOURCE: wordcloud.error.detail -->

---

#### A comparison by frequency — of names

*Under the line that says what the clouds show, where Distinctive was chosen and both go by frequency instead.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift | WordCloudComparison.byFrequency | lines: 85–86 | key: wordcloud.compare.frequency.names | shared: iOS+macOS (single edit point) -->

Distinctive can’t rank names, so both clouds are sized by frequency.

<!-- END SOURCE: wordcloud.compare.frequency.names -->

#### The same — one of the two holds the whole series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift | WordCloudComparison.byFrequency | lines: 88–89 | key: wordcloud.compare.frequency.wholeSeries %@ | shared: iOS+macOS (single edit point) -->

“%@” holds every document in the series, so Distinctive has nothing to compare it with. Both clouds are sized by frequency.

<!-- END SOURCE: wordcloud.compare.frequency.wholeSeries %@ -->

#### The same — your settings count words another way

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift | WordCloudComparison.byFrequency | lines: 92–93 | key: wordcloud.compare.frequency.settings | shared: iOS+macOS (single edit point) -->

Your Word Cloud settings count words differently from the series’ word counts, so Distinctive can’t rank them. Both clouds are sized by frequency.

<!-- END SOURCE: wordcloud.compare.frequency.settings -->

#### The same — the series’ counts couldn’t be read

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift | WordCloudComparison.byFrequency | lines: 95–96 | key: wordcloud.compare.frequency.noCounts | shared: iOS+macOS (single edit point) -->

The app couldn’t read its word counts for the series, so both clouds are sized by frequency.

<!-- END SOURCE: wordcloud.compare.frequency.noCounts -->

#### The same — nothing stands out in one of the two

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift | WordCloudComparison.byFrequency | lines: 98–99 | key: wordcloud.compare.frequency.nothing %@ | shared: iOS+macOS (single edit point) -->

In “%@” Distinctive found nothing to rank, so both clouds are sized by frequency.

<!-- END SOURCE: wordcloud.compare.frequency.nothing %@ -->

---

### 12.3 The keyness export

#### Axis label

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 655–656 | key: wordcloud.export.axis.keyness -->

Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series.

<!-- END SOURCE: wordcloud.export.axis.keyness -->

*Added by #1608. The axis label of a Distinctive export whose words were counted as printed and scored against the reference counted as printed.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | WordCloudAnalyticsExport.keynessAxisLabel | lines: 653–654 | key: wordcloud.export.axis.keyness.printed -->

Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series, with both counted as printed.

<!-- END SOURCE: wordcloud.export.axis.keyness.printed -->

---

#### What the reference is

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 162–163 | key: wordcloud.export.caveat.keyness %@ %@ %@ -->

*Your answer 452 (row 1.1's copy pass): “series” for “corpus”, the counts grouped, and the day the reference was made written month first, “October 12, 2026”, where it read “generated 2026-10-12”.*

Keyness: each word is scored against a built-in reference for the whole FRUS series. That reference covers %1$@ of the series’ %2$@ distinct words for this lens, and was made on %3$@. Only words used more here than in the series are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it.

<!-- END SOURCE: wordcloud.export.caveat.keyness %@ %@ %@ -->

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 167–168 | key: wordcloud.export.caveat.keyness.undated %@ %@ -->

*The same line for a reference with no day, which drops the clause (your answer 452). It read “was generated unknown”.*

Keyness: each word is scored against a built-in reference for the whole FRUS series. That reference covers %1$@ of the series’ %2$@ distinct words for this lens. Only words used more here than in the series are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it.

<!-- END SOURCE: wordcloud.export.caveat.keyness.undated %@ %@ -->

*Added by row L137 (#2239), in your words (answer 652): the line after the one above in a Distinctive export's CSV.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 172–173 | key: wordcloud.export.caveat.keyness.documents -->

Distinctive counts the scope’s documents alone, as the reference does. It leaves out each volume’s front matter and the editors’ notes that open its chapters.

<!-- END SOURCE: wordcloud.export.caveat.keyness.documents -->

---

#### When the reference covers everything

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 183–186 | keys: wordcloud.export.caveat.keyness.complete.one, wordcloud.export.caveat.keyness.complete.many -->

**One:** Keyness candidates: every word occurring at least %@ time in this scope was scored.

**More:** Keyness candidates: every word occurring at least %@ times in this scope was scored.

<!-- END SOURCE: wordcloud.export.caveat.keyness.complete.one/.many -->

---

#### When the reference is truncated

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 178–179 | key: wordcloud.export.caveat.keyness.truncated %@ -->

Keyness candidates: only this scope’s %@ most frequent words were scored, so a word that is rare here but unique to it is outside this ranking.

<!-- END SOURCE: wordcloud.export.caveat.keyness.truncated %@ -->

---

#### What "unpriced" means

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift | lines: 190–191 | key: wordcloud.export.caveat.keyness.cutoff.v2 %@ -->

*Your answers 452 (“series” for “corpus”, and the count grouped) and 837: the table leaves a rarer word’s last cell empty, where it printed 0 and this said that the word “is marked unpriced rather than absent”.*

Reference coverage: the reference counts only words occurring at least %@ times across the series. A rarer word has an empty cell in the last column. It is scored as though the series never used it. Treat a high score on a rare word with care.

<!-- END SOURCE: wordcloud.export.caveat.keyness.cutoff.v2 %@ -->

---

### 12.4 Empty states

#### Nothing to draw

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1572–1573 | key: wordcloud.empty.detail -->

This scope has no indexed documents. Either it’s empty, or its volumes aren’t downloaded and indexed on this device yet.

<!-- END SOURCE: wordcloud.empty.detail -->

---

#### Title — a lens this device cannot draw

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.lens.unavailable.title | the two blocks below are its messages -->

Lens Unavailable on This Device

<!-- END SOURCE: wordcloud.lens.unavailable.title -->

#### A name lens this device cannot draw

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

*Added by #1373; re-keyed in its review round 3. Shown for People, Places or Organizations when the device's name recognizer failed its check. Interpolated with the lens name (`%1$@`) and with the lenses that still work (`%2$@`), which the app reads from the same check and joins as a list: with only names failing, All terms, Topics (nouns), Actions (verbs), Descriptors (adjectives), Concepts, and Sentiment; with the word classes failing too, All terms, Concepts, and Sentiment. Reworded by #1539: the app checks again each time it becomes active, and the cloud reloads when a check finds names working.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 499–500 | key: wordcloud.lens.unavailable.names %@ %@ -->

This device’s language analysis isn’t recognizing names right now, so the “%1$@” lens can’t be drawn. %2$@ still work. The app checks again each time you come back to it, and the cloud updates if it recovers; if it doesn’t, quitting and reopening the app may restore it.

<!-- END SOURCE: wordcloud.lens.unavailable.names %@ %@ -->

---

#### A part-of-speech lens this device cannot draw

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

*Added by #1373; re-keyed in its review round 3. Shown for Topics, Actions or Descriptors when the device's word classes failed their check. Interpolated with the lens name (`%1$@`) and with the lenses that still work (`%2$@`), which the app reads from the same check and joins as a list: with only the word classes failing, All terms, People, Places, Organizations, Concepts, and Sentiment; with names failing too, All terms, Concepts, and Sentiment. Reworded by #1539: the app checks again each time it becomes active, and the cloud reloads when a check finds the word classes working.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 503–504 | key: wordcloud.lens.unavailable.classes %@ %@ -->

This device’s language analysis isn’t telling nouns, verbs, and adjectives apart right now, so the “%1$@” lens can’t be drawn. %2$@ still work. The app checks again each time you come back to it, and the cloud updates if it recovers; if it doesn’t, quitting and reopening the app may restore it.

<!-- END SOURCE: wordcloud.lens.unavailable.classes %@ %@ -->

---

#### Title — documents read, nothing kept

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.lens.noTerms.title | the nine blocks below are its messages -->

Nothing Found for This Lens

<!-- END SOURCE: wordcloud.lens.noTerms.title -->

#### Documents read, nothing kept — All terms

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 339–340 | key: wordcloud.lens.noTerms.allTerms -->

This scope’s documents were read, but none of their words passed the Word Cloud’s filters. You can change the filters, your hidden words, the minimum word length, and the minimum occurrences in Settings → Word Cloud.

<!-- END SOURCE: wordcloud.lens.noTerms.allTerms -->

---

#### Documents read, nothing kept — People

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 342–343 | key: wordcloud.lens.noTerms.people -->

This scope’s documents were read, but no person’s name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.people -->

---

#### Documents read, nothing kept — Places

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 345–346 | key: wordcloud.lens.noTerms.places -->

This scope’s documents were read, but no place name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.places -->

---

#### Documents read, nothing kept — Organizations

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 348–349 | key: wordcloud.lens.noTerms.organizations -->

This scope’s documents were read, but no organization’s name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.organizations -->

---

#### Documents read, nothing kept — Topics

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 351–352 | key: wordcloud.lens.noTerms.topics -->

This scope’s documents were read, but none of their nouns passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.topics -->

---

#### Documents read, nothing kept — Actions

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 354–355 | key: wordcloud.lens.noTerms.actions -->

This scope’s documents were read, but none of their verbs passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.actions -->

---

#### Documents read, nothing kept — Descriptors

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 357–358 | key: wordcloud.lens.noTerms.descriptors -->

This scope’s documents were read, but none of their adjectives passed the Word Cloud’s filters. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.descriptors -->

---

#### Documents read, nothing kept — Concepts

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 360–361 | key: wordcloud.lens.noTerms.concepts -->

This scope’s documents were read, but none of them uses a word from the Concepts list. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.concepts -->

---

#### Documents read, nothing kept — Sentiment

*Added by #1373. Shown when the scope has documents and this lens kept none of their words.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 363–364 | key: wordcloud.lens.noTerms.sentiment -->

This scope’s documents were read, but none of them uses a word from the Sentiment list. Try a broader scope or a different lens.

<!-- END SOURCE: wordcloud.lens.noTerms.sentiment -->

---

#### Counted as printed

*Added by #1373. A caption under the cloud's title when its words were counted without the device's lemmatiser — and, since review round 1, under a comparison column's count too. The exported forms of the same fact are §5's* Counted as printed *blocks.*

*Changed by #1608 (2026-10-12): the second sentence is new. The owner's condition for the printed-form fallback (2026-09-29, restated 2026-10-12) is that every surface that falls back says that it did, says why, and says that results can differ from a device whose language analysis reduces words to their dictionary forms; the decision of 2026-09-29 names the clouds' counts among those surfaces, and this line said only the first two. It is no longer held to two lines: it is shown whole, and scrolls in a short strip where the screen has no room for it.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 182–183 | key: wordcloud.countedAsPrinted -->

Counted as printed: this device isn’t reducing words to their dictionary forms right now. Counts can differ on a device that does: a Mac, or another iPhone or iPad.

<!-- END SOURCE: wordcloud.countedAsPrinted -->

#### Counted and compared as printed

*Added by #1608 (2026-10-12). The same caption's place under the cloud's title, when the cloud is sized by Distinctive and its words were counted without the device's lemmatiser: they are then compared with a corpus reference counted as printed, where Distinctive used to be withheld. It says the three things the owner's condition asks: that the cloud fell back, why, and that the ranking can differ on another device. The example is a verb because a printed count still folds a regular plural by rule while* Merge plural and singular forms *is on.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | WordCloudDisplayState.comparedAsPrintedNote | lines: 211–212 | key: wordcloud.keyness.comparedAsPrinted -->

Counted and compared as printed: this device isn’t reducing words to their dictionary forms right now, so “negotiate” and “negotiated” are two words, here and in the series’ word counts. A device that does reduce them (a Mac, or another iPhone or iPad) can rank these words differently.

<!-- END SOURCE: wordcloud.keyness.comparedAsPrinted -->

---

#### The macOS window with no scope

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which names the scope over the device’s index “all the volumes you’ve indexed”, where “the corpus” read as the
> whole series. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.window.empty.detail -->

Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, working corpus, or the corpus.

<!-- END SOURCE: wordcloud.window.empty.detail -->

---

#### The macOS window with no scope (Copy-2a)

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 2294–2295 | key: wordcloud.window.empty.detail.v2 -->

Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, working corpus, or all the volumes you’ve indexed.

<!-- END SOURCE: wordcloud.window.empty.detail.v2 -->

---

---

## 13. Series Maps — the semantic map, its regions, its slices and its vectors, and the series' chronology and cross-references

*The map surface and everything that explains it, plus the Settings section that governs the files
it needs. Gathered here rather than split across §5 and §6 because an editor working on this feature
is working on one idea, and the prose has to hold together: a **region** is a grouping the corpus
produced on its own, a **slice** is a contrast the reader proposed, and the difference between those
two sentences is the feature. Nearly all of it is new in build 42.*

**The standing rule for this section: plainer must not become more confident.** The semantic axis
is on at half weight since 2026-09-10, its quality before 1900 is still a declared unknown, and
the neighbor list is drawn only from volumes on the device even though the map draws all 553. Every
one of those limits is stated somewhere below. If an edit reads as having removed one rather than
unpacked it, that is a defect — say so and it goes back.

---

### 13.1 What the window and each map say about themselves

*Changed in row L93 (2026-12-03), the owner's answers 145 and 146: the window is **Series Maps**, where it was *Semantic Analytics*, and each of its three maps has a header of its own, its title and a line saying what it is drawn from. Until L93 one header, *How the corpus’s language sits*, said of all three that documents were "placed by an AI model’s scoring of the meaning of its language, not by citations or archival provenance", above the cross-reference graph too. The words are the preview the owner chose; where the row changed them, its decisions say so (§4). The model's warning, and the header's fold to it, are Language's alone.*

**Language.** *The semantic map, as the window opens.*

#### Language: its heading
<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.title | lines: 261–262 | key: seriesMaps.header.language.title | shared: iOS+macOS (single edit point) -->

A model’s reading of the series

<!-- END SOURCE: seriesMaps.header.language.title -->

#### Language: what the map is
<!-- The four verbs a reader can act on — select, lasso, two poles, and (build 42) arriving from a document. “Select”, not “tap”, since #1380: the Mac shows this banner too. L93 kept the second and third sentences, which say what Language's own controls do, after the preview's first. -->

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.languageSource | lines: 349–354 | key: seriesMaps.header.language.source | shared: iOS+macOS (single edit point) -->

Every document placed by an AI model’s measurement of its meaning. Regions are named by the vocabulary that distinguishes them. Select a document to open it, draw a lasso to keep a set, or pick two poles to see the series along an axis you set.

<!-- END SOURCE: seriesMaps.header.language.source -->

#### Language: experimental standing
<!-- Not hedging. The blind panel that would have graded early-era quality was retired as a gate, so pre-1900 IS unmeasured, and this is the sentence that says so. The header folds to its own line, “Experimental — a model’s reading of the language”, which brings the rest back. At the largest text sizes, and on an iPhone or iPad where the header would leave the map less than a third of the page, it is that line alone, and a touch opens the rest in a sheet (R14, L189). -->

<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.languageWarning | lines: 364–365 | key: seriesMaps.header.language.experimental | shared: iOS+macOS (single edit point) -->

Experimental: a model’s reading, not an editorial fact; editorial annotations sufficient to corroborate similarity measurements absent before 1900.

<!-- END SOURCE: seriesMaps.header.language.experimental -->

**Chronology.** *Its count is the bundled index's, read when the map is first shown; until then the line is its first sentence alone.*

#### Chronology: its heading
<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.title | lines: 263–264 | key: seriesMaps.header.chronology.title | shared: iOS+macOS (single edit point) -->

A timeline of the entire series

<!-- END SOURCE: seriesMaps.header.chronology.title -->

#### Chronology: what it draws
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySource | lines: 972–973 | key: seriesMaps.header.chronology.source %@ | shared: iOS+macOS (single edit point) -->

Each document is on the day the editors dated it, if that’s a single day from %@ on. *(The year is 1860. The counts are in the line under the timeline. L176, your answer 831.)*

<!-- END SOURCE: seriesMaps.header.chronology.source %@ -->

**Cross-References.**

#### Cross-References: its heading
<!-- SOURCE: FRUSExplorer/Semantic/SemanticAnalyticsView.swift | SeriesMapsHeader.title | lines: 265–266 | key: seriesMaps.header.graph.title | shared: iOS+macOS (single edit point) -->

The entire series’ cross-references

<!-- END SOURCE: seriesMaps.header.graph.title -->

#### Cross-References: what it draws
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSource | lines: 984–985 | key: seriesMaps.header.graph.source | shared: iOS+macOS (single edit point) -->

Each line joins a document to another that it cites, where the citation is a link in the published volume. A citation printed without a link isn’t drawn. *(The counts are in the line under the graph. L176, your answer 831.)*

<!-- END SOURCE: seriesMaps.header.graph.source -->

**The line under a map, where the map has no room for more.** *New with L189 (#2380, your answer 967), on an iPhone and an iPad. Where the header and the controls would leave the map less than a third of the page, the header is one line, and then so is everything under the map: “Whole corpus · Color by Regions”, which a touch opens as a sheet. Its words are the scope's own name, and “Color by” with the choice after it. A volume goes by its short name there, “FRUS, 1961–1963, vol. XI”, as a slice's ends do.*

#### The line under a map: what VoiceOver says a touch does
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.controlsLine | lines: 5006–5007 | key: seriesMaps.controls.hint | shared: iOS -->

Opens the scope, the colors, and their key

<!-- END SOURCE: seriesMaps.controls.hint -->

#### Under the key, with Color by set to Regions

*(L176, your answer 831. A figure of Meaning’s map with names on it takes the first.)*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.caption(namesRegions:) | lines: 125–128 | keys: semanticMap.lens.cluster.caption, semanticMap.lens.cluster.caption.noNames | shared: iOS+macOS (single edit point) -->

**On Meaning’s map:** Each color marks several regions, so go by the names on the map.

**On the Timeline, Cross-References, and a slice, and in a saved table:** Each color marks several of the semantic map’s regions, so a color alone does not say which.

<!-- END SOURCE: semanticMap.lens.cluster.caption/.noNames -->

### 13.2 Regions — a grouping the corpus produced


#### What a region is
<!-- New in build 42. The second sentence is load-bearing: the names are the most distinctive words in a SAMPLE (c-TF-IDF over up to 300 documents), not subject headings, and a reader who takes them for topic labels over-reads every region. -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3297–3298 | key: semanticMap.region.whatItIs | shared: iOS+macOS (single edit point) -->

A region is a group the corpus fell into on its own — documents whose meaning an AI model detected to be alike, found by mathematical clustering rather than chosen by a human editor. Its name reflects the most distinctive words in a sample of those documents. It is NOT a subject heading, so read it as a hint at what the group is about rather than a claim about every document in it. Browse lists the same groups under Clusters.

<!-- END SOURCE: semanticMap.region.whatItIs -->

#### A region’s card — under its counts by era

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | regionCard | lines: 3312–3313 | key: semanticMap.region.eraCaveat | shared: iOS+macOS (single edit point) -->

A document counts in the era its volume covers, not by its own date.

<!-- END SOURCE: semanticMap.region.eraCaveat -->

#### Save the region as a working corpus
<!-- New in build 42. The lasso could carry a set off the map and a region could not. -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3328–3329 | key: semanticMap.region.save | shared: iOS+macOS (single edit point) -->

Save as Working Corpus

<!-- END SOURCE: semanticMap.region.save -->

#### Confirmation after saving
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3321–3322 | key: semanticMap.region.saved %@ | shared: iOS+macOS (single edit point) -->

Saved as “%@”. Find it under Working Corpora, where it can scope a search. *(The app moves the first period inside the closing quotation mark, so the reader sees “Berlin crisis.” (row L169, your answer 728).)*

<!-- END SOURCE: semanticMap.region.saved %@ -->


### 13.3 Slices — a contrast the reader proposed


#### What a slice adds, on the selection card
<!-- New in build 42, and the complement of §13.2. The last sentence is the one that keeps it honest: ANY two differing volumes produce a spread, so a tidy picture is not evidence. Removing it would leave the text selling the feature. -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3598–3599 | key: semanticMap.axis.whatItAdds | shared: iOS+macOS (single edit point) -->

On the map no direction has a meaning. A slice gives one that does: left to right becomes how far each document “leans” between two volumes you pick, with time running up the side. Any two volumes should produce a spread, so read it as a contrast you are interested in investigating — not one the corpus found.

<!-- END SOURCE: semanticMap.axis.whatItAdds -->

#### After one pole is set
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3173–3174 | key: semanticMap.axis.needsSecondPole.v2 | shared: iOS+macOS (single edit point) -->

Select a document in a different volume and choose “…to here.” The map will then display every document in the series by where it falls between your chosen documents’ enclosing volumes.

<!-- END SOURCE: semanticMap.axis.needsSecondPole.v2 -->

#### Refused: both documents in one volume
<!-- An axis runs between two volume summaries, not the two documents tapped. Before build 42 this refusal was silent and read as a dead control. -->

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapSlice.swift | lines: 426–427 | key: semanticMap.axis.sameVolume | shared: iOS+macOS (single edit point) -->

An axis runs between two volumes, and both of these documents are in the same one. Pick a document from a different volume as the second end.

<!-- END SOURCE: semanticMap.axis.sameVolume -->

#### Refused: the two volumes are too alike
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapSlice.swift | lines: 434–435 | key: semanticMap.axis.tooAlike | shared: iOS+macOS (single edit point) -->

These two volumes were measured as so similar that there is no direction between them to lay the corpus along. Try two volumes you expect to differ.

<!-- END SOURCE: semanticMap.axis.tooAlike -->

#### Refused: no summary for a volume
<!-- Split from the message above in build 42. A missing summary is a property of the build, not of the volumes, and saying 'too alike' there sent the reader to change the wrong thing. -->

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapSlice.swift | lines: 430–431 | key: semanticMap.axis.noSummary | shared: iOS+macOS (single edit point) -->

This version of the app has no language summary for one of these volumes, so it cannot place an axis between them. Try a different volume as that end.

<!-- END SOURCE: semanticMap.axis.noSummary -->

#### Reading a slice’s vertical axis, by the documents’ dates
*Since row L179 (your answer 758) a slice stands each document at its own date. On an iPhone, where the strip at the foot has no room for its label beside the two ends' names, the line ends on what the strip holds (`semanticMap.plate.slice.strip %@`, with the plate's strings in `08-Reading-Research-Collections.md`). Until L189 (#2393) the axis card covered the strip there; it stands under the slice now. The strip's own label is Timeline's “455 dated before 1860” (`seriesMaps.chronology.unplaced.early %@ %@`, §13.9).*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapSlice.swift | SemanticMapSlice.caveat(from:to:height:) | lines: 364–365 | key: semanticMap.caveat.slice.vertical.dates | shared: iOS+macOS (single edit point) -->

Up and down is each document’s date, with later dates higher. One dated to a span sits at the middle of its span.

<!-- END SOURCE: semanticMap.caveat.slice.vertical.dates -->

#### Reading a slice's vertical axis
*Since row L179 only where the app can't read the documents' dates, as in a build whose files don't belong together: then a slice is laid out as it was before.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapSlice.swift | lines: 367–368 | key: semanticMap.caveat.slice.vertical.v2 | shared: iOS+macOS (single edit point) -->

Up and down is the middle year each document’s volume covers, with later years higher, not the document’s own date.

<!-- END SOURCE: semanticMap.caveat.slice.vertical.v2 -->


### 13.4 Arriving from a document, and leaving by its neighbors

The rail's **On the Map** tile is a menu since L147 (the owner's answer 674). Its three items open Series Maps on
**Meaning**, **Timeline** or **Cross-References**, with the document held on each, and they take the window's own names
for its maps: §13.9's blocks under *Choosing the view*.

#### Research-rail tile
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1275–1275 | key: researchRail.tile.semanticMap | shared: iOS+macOS (single edit point) -->

On the Map

<!-- END SOURCE: researchRail.tile.semanticMap -->

#### Research-rail tile help
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1276–1277 | key: researchRail.tile.semanticMap.help.v2 | shared: iOS+macOS (single edit point) -->

Show this document on one of the series maps: Meaning, Timeline, or Cross-References

<!-- END SOURCE: researchRail.tile.semanticMap.help.v2 -->

#### Nearest-documents heading
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3450–3451 | key: semanticMap.nearest.header | shared: iOS+macOS (single edit point) -->

Nearest in meaning

<!-- END SOURCE: semanticMap.nearest.header -->

#### A region or a selection of more than 15,000 documents

*(L176, your answer 831. The numbers are what a corpus holds and the whole, and the last is a volume, “FRUS, 1933, vol. III.”)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapCopy.regionCutShort | lines: 68–76 | keys: semanticMap.region.saved.cutShort %@ %@ %@, semanticMap.lasso.cutShort %@ %@ %@ | shared: iOS+macOS (single edit point) -->

**On a region’s card, once it’s saved:** It has the first %1$@ of the region’s %2$@ documents, in order by volume, so it stops in %3$@. A working corpus can hold no more.

**On a selection’s card, before it’s saved:** A working corpus can hold %1$@ documents. This one would have the first %1$@ of these %2$@, in order by volume, and stop in %3$@.

<!-- END SOURCE: semanticMap.region.saved.cutShort %@ %@ %@/.cutShort %@ %@ %@ -->

#### What the nearest list is drawn from
<!-- The map draws all 553 volumes; this list can only score documents whose vectors are on the device. Saying so is not optional — without it the ten rows read as the ten nearest in the corpus. -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | lines: 3433–3434 | key: semanticMap.nearest.fence | shared: iOS+macOS (single edit point) -->

This list covers only volumes you’ve indexed that have a match file on this device. The series may hold nearer documents.

<!-- END SOURCE: semanticMap.nearest.fence -->

#### The nearest list, with nothing to list

*(L176, your answer 831. Whichever is so stands under “Nearest in meaning.” The asterisks set a name in bold.)*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapNearest.text(_:) | lines: 189–196 | keys: semanticMap.nearest.nothingIndexed, semanticMap.nearest.downloading, semanticMap.nearest.filesMissing | shared: iOS+macOS (single edit point) -->

**No volume is indexed:** This list compares the volumes you’ve indexed, and there are none on this device yet.

**Match files are on their way:** The match files this list needs are downloading. It will appear here when they arrive.

**Match files are missing:** This list needs match files that aren’t on this device. You can download them under **Match Files**, in Settings → Volumes & Storage.

<!-- END SOURCE: semanticMap.nearest.nothingIndexed/.downloading/.filesMissing -->

#### A page with no point on the map

*(L176, your answer 831. The day is the one the map’s file was made, “October 15, 2026.” The last sentence follows either of the two before it.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapCopy.noPoint | lines: 47–55 | keys: semanticMap.reveal.noPoint.title, semanticMap.reveal.noPoint.asOf %@, semanticMap.reveal.noPoint.whenMade, semanticMap.reveal.noPoint.others | shared: iOS+macOS (single edit point) -->

**Title:** This page has no point on the map

**What has one:** The map has a point for each document in the series as of %@.

**Before the map’s file is read:** The map has a point for each document in the series when it was made.

**What has none:** Front matter, chapter openings, and other pages that aren’t documents have none.

<!-- END SOURCE: semanticMap.reveal.noPoint.title/.asOf %@/.whenMade/.others -->

### 13.5 Related Documents — the semantic axis


#### Axis caption when the weight is 0
<!-- The axis shipped OFF until 2026-09-10 and is on at half weight since, so a reader sees this caption only after turning it down to 0. Until build 42 the only prose describing it lived in a feedback screen in Settings ▸ Data & Recovery, so the app's most usable semantic feature was its least discoverable. -->

<!-- SOURCE: FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift | lines: 503–504 | key: related.weights.semantic.off.v2 | shared: iOS+macOS (single edit point) -->

Off. Raise it to also match documents whose meaning an AI model measured as alike, even when they share no words, citations, or archive. It’s experimental, and no one knows yet how well it works on nineteenth-century material.

<!-- END SOURCE: related.weights.semantic.off.v2 -->

#### Axis caption when the weight is raised
<!-- SOURCE: FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift | lines: 505–506 | key: related.weights.semantic.on | shared: iOS+macOS (single edit point) -->

Each match shows the distinctive words it shares with this document. If there are none, a percentage shows how close its meaning is. Consider providing feedback to say whether it helped. Those verdicts are how this axis gets judged.

<!-- END SOURCE: related.weights.semantic.on -->

#### Similar-wording axis name (W-17)
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | key: related.axis.lexical | shared: iOS+macOS (single edit point) -->

Similar wording (experimental)

<!-- END SOURCE: related.axis.lexical -->

#### Similar-wording axis caption while off
<!-- SOURCE: FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift | key: related.weights.lexical.off | shared: iOS+macOS (single edit point) -->

Off. Raise it to also match documents that reuse this one’s distinctive wording. Experimental; searches only the volumes indexed on this device, so results vary with your library.

<!-- END SOURCE: related.weights.lexical.off -->

#### Similar-wording axis caption when the weight is raised
<!-- SOURCE: FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift | key: related.weights.lexical.on | shared: iOS+macOS (single edit point) -->

Matches share this document’s distinctive wording. Searches only the volumes indexed on this device, so results vary with your library.

<!-- END SOURCE: related.weights.lexical.on -->


### 13.6 Settings ▸ Volumes & Storage ▸ Match Files

*One view mounted by both storage hubs, so every string here is a single edit point.*


#### Section header
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 84–84 | key: settings.vectors.header | shared: iOS+macOS (single edit point) -->

Match Files

<!-- END SOURCE: settings.vectors.header -->

#### Storage used — the key under the bar

*Row L174 (your answers 801 and 804). Each is followed by its size, and a part that holds nothing is left out. “Volumes” read “XML”, and “Match Files” read “Vectors”. The search model, 310 MB, was counted as part of the index until then.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | StorageUsageBreakdown.make(…) | lines: 71–76 | keys: settings.storage.segment.xml, settings.storage.segment.figures, settings.storage.segment.index, settings.storage.segment.summaries, settings.storage.segment.vectors, settings.storage.segment.model | shared: iOS+macOS (single edit point) -->

Volumes / Figures / Index / Summaries / Match Files / Search Model

<!-- END SOURCE: settings.storage.segment.xml/.figures/.index/.summaries/.vectors/.model -->

#### Section footer
<!-- Rewritten in build 42: the previous version opened 'Vectors let the app…', which asks the reader to know what a vector is before the sentence will parse. -->

<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 100–101 | key: settings.vectors.footer.v4 | shared: iOS+macOS (single edit point) -->

The app can find documents on the same subject even when they use none of the same words. Each volume needs a small extra file for this, its match file, which downloads with the volume and is removed with it (unless you disabled this). Meaning searches need these files, and so do the semantic matches in Related Documents. The feature is experimental, and how well it works on nineteenth-century material is not yet established.

<!-- END SOURCE: settings.vectors.footer.v4 -->

#### Download-with-volumes toggle
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 158–159 | key: settings.vectors.auto.label | shared: iOS+macOS (single edit point) -->

Download With Volumes

<!-- END SOURCE: settings.vectors.auto.label -->

#### …its detail
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 166–167 | key: settings.vectors.auto.detail.v3 %@ | shared: iOS+macOS (single edit point) -->

Lets Meaning searches and Related Documents find documents on the same subject, even when they use none of the same words. About %@ per volume.

<!-- END SOURCE: settings.vectors.auto.detail.v3 %@ -->

#### …its accessibility hint
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 181–182 | key: settings.vectors.auto.a11y.v3 | shared: iOS+macOS (single edit point) -->

When this is off, the app downloads none of these files on its own — not with a volume, and not when you open Related Documents or search by meaning. You can still download them all with Download Match Files for Every Volume, above.

<!-- END SOURCE: settings.vectors.auto.a11y.v3 -->

#### Manual download button
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 194–195 | key: settings.vectors.download.label | shared: iOS+macOS (single edit point) -->

Download Missing Match Files

<!-- END SOURCE: settings.vectors.download.label -->

#### …its detail
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 224–227 | keys: settings.vectors.download.detail.v3.one, settings.vectors.download.detail.v3.many | shared: iOS+macOS (single edit point) -->

**One volume / several:** Meaning searches leave out %1$@ volume on this device until its match file downloads. About %2$@. / Meaning searches leave out %1$@ volumes on this device until their match files download. About %2$@ in all.

<!-- END SOURCE: settings.vectors.download.detail.v3.one/.many -->

#### Remove downloaded vectors
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 356–357 | key: settings.vectors.remove.detail.v2 %@ | shared: iOS+macOS (single edit point) -->

Frees %@. Your volumes, notes, and keyword searches stay exactly as they are. Related Documents keeps working, but semantic matches and Meaning searches are unavailable until the match files download again.

<!-- END SOURCE: settings.vectors.remove.detail.v2 %@ -->

#### The button over it

<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | SemanticStorageSection.removeButton | lines: 352–353 | key: settings.vectors.remove.label | shared: iOS+macOS (single edit point) -->

Remove Downloaded Match Files

<!-- END SOURCE: settings.vectors.remove.label -->

#### Retry failed downloads
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 329–330 | key: settings.vectors.retry.detail.v2 | shared: iOS+macOS (single edit point) -->

*Row L174 (your answer 802). The button downloads the files that failed, at once. Until then it only forgot the failures, and downloaded nothing.*

Worth using if you were offline when they failed.

<!-- END SOURCE: settings.vectors.retry.detail.v2 -->

#### When the build carries no vectors
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | lines: 376–377 | key: settings.vectors.unavailable.detail.v2 | shared: iOS+macOS (single edit point) -->

This version of the app can’t match documents by subject, so Meaning searches and the semantic matches in Related Documents aren’t available. Nothing is wrong with your library.

<!-- END SOURCE: settings.vectors.unavailable.detail.v2 -->

#### Problems — nothing noticed
<!-- This deliberately REFUSES to give a clean bill of health: the app only notices a problem when it downloads or searches a volume, so 'no problems' would claim more than it knows. -->

<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | lines: 151–152 | key: settings.vectors.problems.none.v2 | shared: iOS+macOS (single edit point) -->

The app has no problems on record. It finds one only when it downloads or uses a match file, so a file it hasn’t used yet may still have one.

<!-- END SOURCE: settings.vectors.problems.none.v2 -->

#### Problems — with some on record

*Row L174 (your answer 802). %@ is the count.*

<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | SemanticStorageReport.problemsCaption | lines: 156–159 | keys: settings.vectors.problems.some.one, settings.vectors.problems.some.many | shared: iOS+macOS (single edit point) -->

**One file / several:** The app has a problem on record for %@ match file. It finds one only when it downloads or uses a file, so others may have one too. / The app has problems on record for %@ match files. It finds one only when it downloads or uses a file, so others may have one too.

<!-- END SOURCE: settings.vectors.problems.some.one/.many -->

#### Match files that failed, while others download

<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | SemanticStorageReport.failedSoFar(_:) | lines: 168–171 | keys: settings.vectors.download.failed.one, settings.vectors.download.failed.many | shared: iOS+macOS (single edit point) -->

**One file / several:** The app couldn’t download %@ match file. See Problems, below. / The app couldn’t download %@ match files. See Problems, below.

<!-- END SOURCE: settings.vectors.download.failed.one/.many -->

#### A file that did not arrive intact
<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | lines: 198–199 | key: settings.vectors.error.integrity.v2 | shared: iOS+macOS (single edit point) -->

The file didn’t arrive intact, so the app discarded it. Downloading it again usually fixes this.

<!-- END SOURCE: settings.vectors.error.integrity.v2 -->

---

### 13.7 The map as an exported figure — frames and slices

*W-3 (#1100–#1101) and W-2a gave the map an offscreen figure-export path. These are the method
sentences stamped on what leaves the app; like §10, they must stand alone once the file has
traveled.*

#### The frame sequence's grain sentence
<!-- The publication animation's per-frame claim. The refusal in the second clause is the point:
     a frame lights the documents of the volumes published so far — a scope is a SET OF VOLUMES —
     and a reader will want it to mean "the documents about my subject", which it never does. -->
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapFrameSequence.swift | lines: 120–121 | key: semanticMap.frames.grain -->

Each frame lights every mapped document in the volumes published so far — whole volumes, whatever each document is about.

<!-- END SOURCE: semanticMap.frames.grain -->

#### The slice figure’s method, by the documents’ dates
<!-- Placeholder note: `%1$@` and `%2$@` are the slice's two volumes, as in the sentence below, and `%3$@` and `%4$@` the
     first and the last day of the axis, in the reader's form of a date. What the strip holds follows it
     (`semanticMap.plate.slice.strip %@`), and then the sentence on the region names. Row L179. -->
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceCaveat(from:to:scale:locale:) | lines: 411–412 | key: semanticMap.export.caveat.slice.dates %@ %@ %@ %@ -->

Slice: in place of the map, this figure lays the documents out between two volumes. Left to right is how far each document leans in meaning from %1$@ toward %2$@. Up and down is the date its editors gave it, from %3$@ to %4$@, with later dates higher. A document dated to a span sits at the middle of its span.

<!-- END SOURCE: semanticMap.export.caveat.slice.dates %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceCaveat(from:to:scale:locale:) | lines: 417–418 | key: semanticMap.export.caveat.slice.names -->

The map’s region names are left out, because a region’s place is on the map and not on the slice.

<!-- END SOURCE: semanticMap.export.caveat.slice.names -->

#### The slice figure's caveat
<!-- Placeholder note: `%1$@` and `%2$@` are the slice's two volumes, each by its short citation, “FRUS,
     1961–1963, vol. V”, the second by its volume alone where the two share their years, “vol. XIV” (your
     answer 382). Keep them, positional numbers included. Row Copy-5 rewrote it to the guide and moved it into
     the kit. Since row L179 only where the app can't read the documents' dates. -->
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceCaveat(from:to:scale:locale:) | lines: 422–424 | key: semanticMap.export.caveat.slice %@ %@ -->

Slice: in place of the map, this figure lays the documents out between two volumes. Left to right is how far each document leans in meaning from %1$@ toward %2$@. Up and down is the middle year its volume covers, with later years higher, not the document’s own date. The map’s region names are left out, because a region’s place is on the map and not on the slice.

<!-- END SOURCE: semanticMap.export.caveat.slice %@ %@ -->

---

### 13.8 Settings ▸ Data & Recovery ▸ Semantic Match Feedback

*The feedback screen for the "Semantically similar (experimental)" Related Documents axis. Shipped
before build 44 but never carried here. The `unknown` block is the honest center of the screen —
the axis has been measured least exactly where it should help most — and any edit that softens that
admission is a defect. The heading and the first two blocks are the owner's picks of December 6, 2026, with what
wasn't true in them changed (L174, answer 815). Short chrome not carried: `settings.semanticFeedback.how.header`,
`.recorded.header`, `.total`, `.helpful`, `.share`, `.export`, `.clear`,
`.clear.confirm`, `.clear.confirmAction`, and since #1545 `.email` (**Email Feedback File**).*

#### Window title
<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 165–166 | key: settings.semanticFeedback.title -->

Semantic Match Feedback

<!-- END SOURCE: settings.semanticFeedback.title -->

#### The heading over what the axis is

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | SemanticFeedbackView.body | lines: 74–75 | key: settings.semanticFeedback.about.header | shared: iOS+macOS (single edit point) -->

About the “Semantically similar” axis

<!-- END SOURCE: settings.semanticFeedback.about.header -->

#### What the axis is
<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 56–64 | key: settings.semanticFeedback.what -->

The “Semantically similar (experimental)” axis in Related Documents finds documents whose language an AI model scores as close in meaning, rather than by citations or archival provenance. It contributes to every Related Documents list unless you lower its weight there to zero. It’s still experimental: no one knows yet how well it works on nineteenth-century material, and that’s what your verdicts below are for.

<!-- END SOURCE: settings.semanticFeedback.what -->

#### What is not known
<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 65–72 | key: settings.semanticFeedback.unknown -->

An automatic check can’t answer that question. It relies on the editors’ cross-references, and that citation style was rare before 1900, so the check reaches fewer than 1,000 early documents in the whole series. Nineteenth-century volumes are where the axis should help most, and where it has been measured least.

<!-- END SOURCE: settings.semanticFeedback.unknown -->

#### How to give feedback, on iPhone and iPad
<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | SemanticFeedbackView.howToGive | lines: 226–227 | key: settings.semanticFeedback.how | shared: iOS only (iPhone and iPad) -->

In Related Documents, long-press a document marked with seven dots in a circle, then choose whether the match was helpful. Verdicts are worth the most when you start from a nineteenth-century document.

<!-- END SOURCE: settings.semanticFeedback.how -->

#### How to give feedback, on the Mac

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | SemanticFeedbackView.howToGive | lines: 223–224 | key: settings.semanticFeedback.how.mac | shared: macOS only -->

In Related Documents, right-click a document marked with seven dots in a circle, then choose whether the match was helpful. Verdicts are worth the most when you start from a nineteenth-century document.

<!-- END SOURCE: settings.semanticFeedback.how.mac -->

#### The privacy footer
*Re-keyed from `settings.semanticFeedback.privacy` for #1545 (2026-10-18): it names where the file goes. `\(address)` is feedback@frusexplorer.app, the one constant the draft is addressed from; at the accessibility text sizes the screen gives it an invisible place for the line to break, after "frus" (L174, answer 854).*

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 207–215 | key: settings.semanticFeedback.privacy.v2 -->

Stored on-device and not synced to iCloud. Each verdict records the two documents, your judgment, the match score, which release of the match files it applies to, and when you made it. The app shares none of this on its own: to contribute your verdicts, choose Prepare Feedback File, then send the file to \(address). Where this device can send mail, Email Feedback File drafts that message with the file attached; Share Feedback File lets you share it another way.

<!-- END SOURCE: settings.semanticFeedback.privacy.v2 -->

#### In the counts by era: verdicts on documents with no date

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | SemanticFeedbackView.eraLabel | lines: 241–242 | key: settings.semanticFeedback.era.unknown | shared: iOS+macOS (single edit point) -->

Undated documents

<!-- END SOURCE: settings.semanticFeedback.era.unknown -->

#### The mail draft's subject
*Added for #1545 (2026-10-18). Email Feedback File opens Mail with this subject, the file attached and feedback@frusexplorer.app filled in; the reader sends it, changes it or throws it away.*

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 287–288 | key: settings.semanticFeedback.mail.subject -->

FRUS Explorer Semantic Match Feedback

<!-- END SOURCE: settings.semanticFeedback.mail.subject -->

#### The mail draft's body
*Added for #1545 (2026-10-18). `\(version)` is the app's version and build, as About writes them: 1.0 (1861).*

<!-- SOURCE: FRUSExplorer/Settings/SemanticFeedbackView.swift | lines: 289–290 | key: settings.semanticFeedback.mail.body -->

My Semantic Match Feedback verdicts from FRUS Explorer \(version) are attached.

<!-- END SOURCE: settings.semanticFeedback.mail.body -->

### 13.7 Your Research — the map scoped to your own documents (L77)

*New in row L77 of the plan of record from 2026-11-25 (#2120). The map takes one of the reader's own sets of documents as its scope — a tag, a collection, a working corpus or a saved search — from a menu of its own beside **Administration**, and only the set's own documents keep their color. The menu's name and its lists are the owner's (decision 354): *Your Research*, holding *Tag*, *Collection*, *Working Corpus* and *Saved Search*, as the Word Cloud names them. The line's sentences are the row's proposal, the owner's to keep or change (§4), and they say why a word cloud of the same set can count fewer (decision 355). The line names the set's documents and never says "whole volumes", which the volume scopes' line must (§13.1's caveat stands beside it).*

#### The menu beside Administration
*The owner's name (decision 354). Its lists are titled by the four kinds' names, below. Since L194 it heads the same four lists in Corpus Analytics' scope menu too, where the code declares it again (`ReaderSetLists.swift`): change both.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapReaderSetsMenu.body | lines: 5225–5225 | key: semanticMap.scope.research | shared: iOS+macOS (single edit point) -->

Your Research

<!-- END SOURCE: semanticMap.scope.research -->

#### A saved search with no name, in its list
*As the Word Cloud's scope menu names one.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift | SemanticMapScopeReader.name(of:) | lines: 467–467 | key: semanticMap.scope.research.untitled | shared: iOS+macOS (single edit point) -->

Untitled

<!-- END SOURCE: semanticMap.scope.research.untitled -->

#### The line under the controls, by kind of set
*The first sentence of the line when the set has documents on the map. `%1$@` is its documents and `%2$@` the volumes they fall in, each a count with its noun: “12 documents”, “1 volume”.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.inScopeFormat | lines: 1155–1165 | keys: semanticMap.scope.set.tag %@ %@, semanticMap.scope.set.collection %@ %@, semanticMap.scope.set.workingCorpus %@ %@, semanticMap.scope.set.savedSearch %@ %@ | shared: iOS+macOS (single edit point) -->

**A tag:** In scope: the tag’s %1$@ on the map, in %2$@.

**A collection:** In scope: the collection’s %1$@ on the map, in %2$@.

**A working corpus:** In scope: the working corpus’s %1$@ on the map, in %2$@.

**A saved search:** In scope: the saved search’s %1$@ on the map, in %2$@.

<!-- END SOURCE: semanticMap.scope.set.tag/.collection/.workingCorpus/.savedSearch -->

#### A scope of volumes

*(L176, your answer 831. The second number is the scope’s volumes, and the third the series’.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(documents:volumes:ofVolumes:locale:) | lines: 960–963 | keys: semanticMap.scope.summary.one, semanticMap.scope.summary.many | shared: iOS+macOS (single edit point) -->

**One:** In scope: the %1$@ document on the map from %2$@ of the series’ %3$@ volumes.

**More:** In scope: all %1$@ documents on the map from %2$@ of the series’ %3$@ volumes.

<!-- END SOURCE: semanticMap.scope.summary.one/.many -->

#### Its documents a word cloud does not count
*After the first sentence: the set's documents on the map that are in volumes this device has not indexed. The map draws them; a word cloud of the same set counts the text of what is indexed here, so where its count is smaller this says why (decision 355). `%@` is the count.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:indexedVolumeIDs:locale:) | lines: 1111–1115 | keys: semanticMap.scope.set.notIndexed.one, semanticMap.scope.set.notIndexed.many %@ | shared: iOS+macOS (single edit point) -->

**One:** One of them is in a volume not indexed on this device, so a word cloud does not count it.

**More:** Of them, %@ are in volumes not indexed on this device, so a word cloud does not count them.

<!-- END SOURCE: semanticMap.scope.set.notIndexed.one/.many -->

#### Its documents with no point on the map
*After the first sentence, or after* No mapped documents in this scope. *when none has a point. A chapter's opening, front matter and an appendix carry no point, nor does a volume newer than the map. `%@` is the count.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 1123–1127 | keys: semanticMap.scope.set.unplaced.one, semanticMap.scope.set.unplaced.many %@ | shared: iOS+macOS (single edit point) -->

**One:** One of its documents has no point on the map.

**More:** Of its documents, %@ have no point on the map.

<!-- END SOURCE: semanticMap.scope.set.unplaced.one/.many -->

#### What a search reached
*For a saved search, and a collection linked to one, which run on the device over the volumes indexed there. `%@` in the second is a count of volumes with its noun, and in the third a number of results, 1,000: the most of a saved search the map places.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 1132–1141 | keys: semanticMap.scope.set.searchedNone, semanticMap.scope.set.searched %@, semanticMap.scope.set.keptFirst %@ | shared: iOS+macOS (single edit point) -->

**No volume indexed:** No volume is indexed on this device, so the search found nothing.

**The volumes it ran over:** The search ran over the %@ indexed on this device.

**At Search's limit:** Only its first %@ results are in scope.

<!-- END SOURCE: semanticMap.scope.set.searchedNone/.searched/.keptFirst -->

#### While a search runs
*Corpus Analytics shows it too since L194, under its scope's button, where the code declares it again (`CorpusAnalyticsCopy.swift`): change both.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.readerSetCaption | lines: 4028–4029 | key: semanticMap.scope.set.searching | shared: iOS+macOS (single edit point) -->

Running the saved search…

<!-- END SOURCE: semanticMap.scope.set.searching -->

#### A set that has gone
*The whole line, with no count: a set deleted here or on another device scopes the map to nothing, never to the whole series.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.goneSentence | lines: 1176–1186 | keys: semanticMap.scope.set.gone.tag, semanticMap.scope.set.gone.collection, semanticMap.scope.set.gone.workingCorpus, semanticMap.scope.set.gone.savedSearch | shared: iOS+macOS (single edit point) -->

**A tag:** This tag has been deleted, here or on another device, so nothing is in scope.

**A collection:** This collection has been deleted, here or on another device, so nothing is in scope.

**A working corpus:** This working corpus has been deleted, here or on another device, so nothing is in scope.

**A saved search:** This saved search has been deleted, here or on another device, so nothing is in scope.

<!-- END SOURCE: semanticMap.scope.set.gone.* -->

#### A search that cannot give documents
*The whole line, with no count. The first is a collection linked to a saved search that has gone; the second a search the device could not run.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(reading:mask:locale:) | lines: 1092–1096 | keys: semanticMap.scope.set.linkedSearchGone, semanticMap.scope.set.searchFailed | shared: iOS+macOS (single edit point) -->

**Its saved search gone:** The saved search this collection follows has been deleted, so nothing is in scope.

**The search could not run:** The saved search could not run on this device, so nothing is in scope.

<!-- END SOURCE: semanticMap.scope.set.linkedSearchGone/.searchFailed -->

#### The four kinds: the menu's lists, and a set's name when its record has gone
*The titles of the four lists under *Your Research*, as the Word Cloud's scope menu names them (decision 354), each shown when the reader has a set of its kind; and the scope chip's name for a map continued from another device whose set this device no longer holds, when the other device sent no name.*

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift | SemanticMapScopeReader.kindName | lines: 478–482 | keys: semanticMap.scope.set.kind.tag, semanticMap.scope.set.kind.collection, semanticMap.scope.set.kind.workingCorpus, semanticMap.scope.set.kind.savedSearch | shared: iOS+macOS (single edit point) -->

**A tag:** Tag

**A collection:** Collection

**A working corpus:** Working Corpus

**A saved search:** Saved Search

<!-- END SOURCE: semanticMap.scope.set.kind.* -->

### 13.9 The series' chronology and cross-references beside the map (L76)

*New in row L76 of the plan of record from 2026-11-25 (#2119), and on the iPhone since row L100 (the owner's answer 178, decision 479). The map's window puts two pictures of the whole series in the map's place, drawn under the map's own scope and lens (decision 367), from four bundled files the series maps tool computes. Every name in them is counted, none chosen (decision 370). The words are the row's proposal, the owner's to keep or change (§4).*

**Choosing the view.** *Segments on an iPad and the Mac; on an iPhone, and in an iPad window at an iPhone's width, a menu that shows the view chosen, with the same name and items (decision 368, changed by decisions 479 and 480).*

#### Choosing the view: the picker's name, which VoiceOver reads
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.seriesViewPickerName | lines: 2078–2078 | key: seriesMaps.kind.picker | shared: iOS+macOS (single edit point) -->

Show

<!-- END SOURCE: seriesMaps.kind.picker -->

#### Choosing the view: the map
<!-- *Map* until L93 (the owner's answer 146), a word that named all three. -->
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 70–70 | key: seriesMaps.kind.language | shared: iOS+macOS (single edit point) -->

Meaning

<!-- END SOURCE: seriesMaps.kind.language -->

#### Choosing the view: the chronology
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 72–72 | key: seriesMaps.kind.chronology | shared: iOS+macOS (single edit point) -->

Timeline

<!-- END SOURCE: seriesMaps.kind.chronology -->

#### Choosing the view: the graph
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.Kind.title | lines: 74–74 | key: seriesMaps.kind.crossReferences | shared: iOS+macOS (single edit point) -->

Cross-References

<!-- END SOURCE: seriesMaps.kind.crossReferences -->

#### While the series maps load, or when they cannot: loading
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesViewsModel.swift | SeriesViewsModel.describe(_:) | lines: 453–453 | key: seriesMaps.pending | shared: iOS+macOS (single edit point) -->

Loading the series maps…

<!-- END SOURCE: seriesMaps.pending -->

#### When a map can’t be drawn

*(L176, your answer 831: the same for Meaning, Timeline, and Cross-References.)*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapCopy.unreadable | lines: 114–134 | keys: semanticMap.unavailable, semanticMap.unreadable, semanticMap.noMetal | shared: iOS+macOS (single edit point) -->

**Title:** Map Unavailable

**Its data can’t be read:** The app couldn’t read its data for this map. Quit the app and open it again. If the map still doesn’t load, check for an update to the app.

**The device can’t draw it:** This device can’t draw the map.

<!-- END SOURCE: semanticMap.unavailable/.unreadable/.noMetal -->

**The chronology's rows.** *Computed, never chosen (decision 370): a row's densest month and its busiest day are counted from the documents, under the scope.*

#### The chronology's rows: a row's decade
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.decadeName(_:) | lines: 193–193 | key: seriesMaps.chronology.decade %@ | shared: iOS+macOS (single edit point) -->

%@s

<!-- END SOURCE: seriesMaps.chronology.decade %@ -->

#### The chronology's rows: a row's densest month
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.densestMonthLabel(_:locale:) | lines: 161–162 | key: seriesMaps.chronology.densestMonth %@ %@ | shared: iOS+macOS (single edit point) -->

Densest month: %1$@, %2$@

<!-- END SOURCE: seriesMaps.chronology.densestMonth %@ %@ -->

#### The chronology's rows: a row's busiest day
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.busiestDayLabel(days:documents:locale:) | lines: 178–179 | key: seriesMaps.chronology.busiestDay %@ %@ | shared: iOS+macOS (single edit point) -->

Busiest day: %1$@, %2$@

<!-- END SOURCE: seriesMaps.chronology.busiestDay %@ %@ -->

#### The chronology's rows: a row's busiest days, when several tie
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.busiestDayLabel(days:documents:locale:) | lines: 184–185 | key: seriesMaps.chronology.busiestDays %@ %@ | shared: iOS+macOS (single edit point) -->

Busiest days: %1$@, each with %2$@

<!-- END SOURCE: seriesMaps.chronology.busiestDays %@ %@ -->

#### The chronology's rows: a row with no document placed
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyRows.labels(_:isScoped:) | lines: 346–347 | key: seriesMaps.chronology.emptyDecade | shared: iOS+macOS (single edit point) -->

No document placed in this decade

<!-- END SOURCE: seriesMaps.chronology.emptyDecade -->

#### The chronology's rows: under a scope, a row with none of the scope's documents placed

*Added by row L137 (#2245), in your words (answer 651). Under a scope each strip still draws the whole series'
documents, in gray beneath the scope's, so a decade with none of the scope's documents says that, and not that it has
none at all. Over the whole series a decade keeps the line above.*

<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyRows.labels(_:isScoped:) | lines: 343–344 | key: seriesMaps.chronology.emptyDecade.scoped | shared: iOS+macOS (single edit point) -->

No document in scope placed in this decade

<!-- END SOURCE: seriesMaps.chronology.emptyDecade.scoped -->

**The line under the chronology.** *Says what it places, and what it counts and does not draw; the pieces are joined as a list.*

#### The line under the chronology: the whole series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 222–225 | keys: seriesMaps.chronology.summary.whole.one, seriesMaps.chronology.summary.whole.many | shared: iOS+macOS (single edit point) -->

**One:** The timeline draws %@ document, on the day it is dated.

**More:** The timeline draws %@ documents, each on the day it is dated.

<!-- END SOURCE: seriesMaps.chronology.summary.whole.one/.many -->

#### The line under the chronology: under a scope

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 211–218 | keys: seriesMaps.chronology.summary.scoped.none, seriesMaps.chronology.summary.scoped.one, seriesMaps.chronology.summary.scoped.many | shared: iOS+macOS (single edit point) -->

**None:** The timeline draws no document in this scope.

**One:** In scope: the timeline draws %@ document, on the day it is dated.

**More:** In scope: the timeline draws %@ documents, each on the day it is dated.

<!-- END SOURCE: seriesMaps.chronology.summary.scoped.none/.one/.many -->

#### The line under the chronology: what it does not draw
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 242–243 | key: seriesMaps.chronology.unplaced %@ | shared: iOS+macOS (single edit point) -->

It leaves out %@.

<!-- END SOURCE: seriesMaps.chronology.unplaced %@ -->

#### The line under the chronology: documents dated to a span
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 234–235 | key: seriesMaps.chronology.unplaced.span %@ | shared: iOS+macOS (single edit point) -->

%@ dated to a span of days, months, or years

<!-- END SOURCE: seriesMaps.chronology.unplaced.span %@ -->

#### The line under the chronology: documents dated before 1860
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 249–250 | key: seriesMaps.chronology.unplaced.early %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ dated before %2$@

<!-- END SOURCE: seriesMaps.chronology.unplaced.early %@ %@ -->

#### The line under the chronology: documents with no date
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologySummary(_:isScoped:locale:) | lines: 255–256 | key: seriesMaps.chronology.unplaced.undated %@ | shared: iOS+macOS (single edit point) -->

%@ with no date

<!-- END SOURCE: seriesMaps.chronology.unplaced.undated %@ -->

**The graph's key, labels and line.** *A label names a document as the map's selection card does, by its volume's title and its id (decision 370).*

#### The graph's key, labels and line: the key: a footnote's line
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphKey.body | lines: 244–244 | key: seriesMaps.graph.key.footnote | shared: iOS+macOS (single edit point) -->

In a footnote

<!-- END SOURCE: seriesMaps.graph.key.footnote -->

#### The graph's key, labels and line: the key: a line of an editorial note or the text
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphKey.body | lines: 248–249 | key: seriesMaps.graph.key.text | shared: iOS+macOS (single edit point) -->

In an editorial note or other text

<!-- END SOURCE: seriesMaps.graph.key.text -->

#### The graph's key, labels and line: under a label
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesGraphView.swift | SeriesGraphLabels.named(model:volumeTitle:) | lines: 565–566 | key: seriesMaps.graph.citedBy %@ | shared: iOS+macOS (single edit point) -->

Cited by %@

<!-- END SOURCE: seriesMaps.graph.citedBy %@ -->

#### The graph's key, labels and line: one link
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.links(_:locale:) | lines: 266–266 | key: seriesMaps.count.links.one | shared: iOS+macOS (single edit point) -->

%@ link

<!-- END SOURCE: seriesMaps.count.links.one -->

#### The graph's key, labels and line: links
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.links(_:locale:) | lines: 267–267 | key: seriesMaps.count.links.many | shared: iOS+macOS (single edit point) -->

%@ links

<!-- END SOURCE: seriesMaps.count.links.many -->

#### The graph’s key, labels and line: the line, the whole series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphSummary(links:linkedDocuments:mask:locale:) | lines: 286–295 | keys: seriesMaps.graph.summary.whole %@ %@, seriesMaps.graph.summary.footnotes.one, seriesMaps.graph.summary.footnotes.many | shared: iOS+macOS (single edit point) -->

**First:** The graph draws %1$@ between %2$@.

**Then, one:** Of these links, %@ is in a footnote.

**Or more:** Of these links, %@ are in footnotes.

<!-- END SOURCE: seriesMaps.graph.summary.whole %@ %@/.one/.many -->

#### The graph’s key, labels and line: the line under a scope

*(L176, your answer 831.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.insideSentence | lines: 307–327 | keys: seriesMaps.graph.summary.scoped.none, seriesMaps.graph.summary.scoped.one.footnote, seriesMaps.graph.summary.scoped.one, seriesMaps.graph.summary.scoped.noFootnotes %@, seriesMaps.graph.summary.scoped.many.footnote, seriesMaps.graph.summary.scoped.many | shared: iOS+macOS (single edit point) -->

**No link:** In scope: no links between its documents.

**One, in a footnote:** In scope: 1 link between its documents, in a footnote.

**One, not in a footnote:** In scope: 1 link between its documents, not in a footnote.

**More, none in footnotes:** In scope: %@ between its documents, none of them in footnotes.

**More, one in a footnote:** In scope: %2$@ between its documents, %1$@ of them in a footnote.

**More:** In scope: %2$@ between its documents, %1$@ of them in footnotes.

<!-- END SOURCE: seriesMaps.graph.summary.scoped.none/.footnote/.one/.noFootnotes %@/.footnote/.many -->

#### The graph’s key, labels and line: the links that leave or enter the scope

*(L176, your answer 831. The first placeholder has its noun, “157 links.”)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.crossingSentence | lines: 340–366 | keys: seriesMaps.graph.summary.crossing %@ %@, seriesMaps.graph.summary.crossing.one %@ %@, seriesMaps.graph.summary.crossing.oneLeaves %@ %@, seriesMaps.graph.summary.crossing.oneEnters %@ %@, seriesMaps.graph.summary.crossing.leaving.one, seriesMaps.graph.summary.crossing.leaving.many, seriesMaps.graph.summary.crossing.entering.one, seriesMaps.graph.summary.crossing.entering.many | shared: iOS+macOS (single edit point) -->

**Some leave and some enter:** The dimmer lines are %1$@ that leave the scope and %2$@ that enter it.

**One leaves, and one enters:** The dimmer lines are %1$@ that leaves the scope and %2$@ that enters it.

**One leaves:** The dimmer lines are %1$@ that leaves the scope and %2$@ that enter it.

**One enters:** The dimmer lines are %1$@ that leave the scope and %2$@ that enters it.

**Only one, leaving:** The dimmer line is %@ link that leaves the scope.

**Only leaving:** The dimmer lines are %@ links that leave the scope.

**Only one, entering:** The dimmer line is %@ link that enters the scope.

**Only entering:** The dimmer lines are %@ links that enter the scope.

<!-- END SOURCE: seriesMaps.graph.summary.crossing %@ %@/.one %@ %@/.oneLeaves %@ %@/.oneEnters %@ %@/.one/.many/.one/.many -->

**The chronology's export.** *The methods statement a figure prints and a table carries above its rows.*

#### The chronology's export: its title
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 448–449 | key: seriesMaps.chronology.export.title | shared: iOS+macOS (single edit point) -->

The series’ chronology

<!-- END SOURCE: seriesMaps.chronology.export.title -->

#### The chronology's export: its grouping
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 450–451 | key: seriesMaps.chronology.export.axis | shared: iOS+macOS (single edit point) -->

Decade

<!-- END SOURCE: seriesMaps.chronology.export.axis -->

#### The chronology's export: what it counts
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 456–456 | key: seriesMaps.export.unit | shared: iOS+macOS (single edit point) -->

Documents

<!-- END SOURCE: seriesMaps.export.unit -->

#### The chronology's export: its dating rule
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 459–460 | key: seriesMaps.chronology.export.dating %@ | shared: iOS+macOS (single edit point) -->

Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, %@. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.

<!-- END SOURCE: seriesMaps.chronology.export.dating %@ -->

#### The chronology's export: how to read it
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyProvenance | lines: 469–470 | key: seriesMaps.chronology.export.reading | shared: iOS+macOS (single edit point) -->

How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.

<!-- END SOURCE: seriesMaps.chronology.export.reading -->

#### The chronology's export: the table's title
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1128–1129 | key: seriesMaps.chronology.table.title | shared: iOS+macOS (single edit point) -->

The series’ chronology, by decade

<!-- END SOURCE: seriesMaps.chronology.table.title -->

#### The chronology's export: column: the decade
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1109–1109 | key: seriesMaps.chronology.column.decade | shared: iOS+macOS (single edit point) -->

Decade

<!-- END SOURCE: seriesMaps.chronology.column.decade -->

#### The chronology's export: column: its documents
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1110–1110 | key: seriesMaps.chronology.column.documents | shared: iOS+macOS (single edit point) -->

Documents

<!-- END SOURCE: seriesMaps.chronology.column.documents -->

#### The chronology's export: column: its densest month
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1111–1111 | key: seriesMaps.chronology.column.month | shared: iOS+macOS (single edit point) -->

Densest month

<!-- END SOURCE: seriesMaps.chronology.column.month -->

#### The chronology's export: column: the month's documents
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1112–1112 | key: seriesMaps.chronology.column.monthDocuments | shared: iOS+macOS (single edit point) -->

Its documents

<!-- END SOURCE: seriesMaps.chronology.column.monthDocuments -->

#### The chronology's export: column: its busiest day
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1113–1113 | key: seriesMaps.chronology.column.days | shared: iOS+macOS (single edit point) -->

Busiest day

<!-- END SOURCE: seriesMaps.chronology.column.days -->

#### The chronology's export: column: the day's documents
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyTable(_:locale:) | lines: 1114–1114 | key: seriesMaps.chronology.column.dayDocuments | shared: iOS+macOS (single edit point) -->

Its documents

<!-- END SOURCE: seriesMaps.chronology.column.dayDocuments -->

**The graph's export.** *The footnotes' sentence is the website's image's: they chart the editors' annotation practice, not a relation between the documents.*

#### The graph's export: its title
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 698–699 | key: seriesMaps.graph.export.title | shared: iOS+macOS (single edit point) -->

The series’ cross-references

<!-- END SOURCE: seriesMaps.graph.export.title -->

#### The graph's export: its grouping
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 700–701 | key: seriesMaps.graph.export.axis | shared: iOS+macOS (single edit point) -->

Documents and the editorial cross-references between them

<!-- END SOURCE: seriesMaps.graph.export.axis -->

#### The graph's export: what it counts
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 705–705 | key: seriesMaps.graph.export.unit | shared: iOS+macOS (single edit point) -->

Links

<!-- END SOURCE: seriesMaps.graph.export.unit -->

#### The graph's export: the footnotes
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 665–666 | key: seriesMaps.graph.export.footnotes.v2 | shared: iOS+macOS (single edit point) -->

*(Your answer 390 dropped the sentence that opened it, “139,285 of the 146,699 links stand in footnotes.”, which the summary line before it already says; the key is new because the line takes no counts.)*

These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.

<!-- END SOURCE: seriesMaps.graph.export.footnotes.v2 -->

#### The graph's export: how to read position
<!-- L93 (the sitting's A1): the layout in words of its own, the seed from the index. L76's sentence took the index's note for the tool's maintainers as its %1$@, and read "laid out by The largest connected web laid out by igraph's DrL … (tools/series-maps/maps_graph.py) with seed 18610810". A test holds each step named here to the bundled index's note, so a new layout fails it until this sentence is written again. -->
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 674–675 | key: seriesMaps.graph.export.layout.v2 %@ | shared: iOS+macOS (single edit point) -->

How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is %@, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.

<!-- END SOURCE: seriesMaps.graph.export.layout.v2 %@ -->

*(Interpolated with the index's seed, 18610810.)*

#### The graph's export: the lines
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 677–678 | key: seriesMaps.graph.export.links | shared: iOS+macOS (single edit point) -->

Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.

<!-- END SOURCE: seriesMaps.graph.export.links -->

#### The graph’s export: citations with no line

*(Follows the sentences above. New with L176, your answer 831.)*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 680–681 | key: seriesMaps.graph.export.links.unlinked | shared: iOS+macOS (single edit point) -->

A citation printed without a link in the published volume is not drawn.

<!-- END SOURCE: seriesMaps.graph.export.links.unlinked -->

#### The graph’s export: the labels, on a figure of a scope
<!-- L189 (your answers 760 and 968): “the name historians use”, in this and the seven after it. L93 (the sitting's A2): said only when the labels are the first ranks with none skipped; the three sentences after it say the rest. Until L93 a figure named "the 3 most cited" while its three labels named ranks 1, 2 and 5. -->
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:isScoped:locale:) | lines: 949–950 | key: seriesMaps.graph.export.labels %@ | shared: iOS+macOS (single edit point) -->

Labels name the %@ documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels %@ -->

#### The graph's export: one label, on the most cited
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:isScoped:locale:) | lines: 945–946 | key: seriesMaps.graph.export.labels.one | shared: iOS+macOS (single edit point) -->

A label names the document in the scope most cited from anywhere in the series, by the name historians use or by its short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.one -->

#### The graph's export: one label, on another rank
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:isScoped:locale:) | lines: 954–955 | key: seriesMaps.graph.export.labels.rank %@ | shared: iOS+macOS (single edit point) -->

A label names one of the scope’s documents: the one ranked %@ among them by its citations from anywhere in the series. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. It names its document by the name historians use or by its short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.rank %@ -->

#### The graph's export: labels that skip a rank
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:isScoped:locale:) | lines: 959–960 | key: seriesMaps.graph.export.labels.ranks %@ %@ | shared: iOS+macOS (single edit point) -->

Labels name %1$@ of the scope’s documents: those ranked %2$@ among them by their citations from anywhere in the series. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.ranks %@ %@ -->

#### The graph’s export: the labels, on a figure of the whole series

*(New with L176, your answer 831. Until then a figure of the whole series said “in the scope” too.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.labelsSentence(ranks:isScoped:locale:) | lines: 927–942 | keys: seriesMaps.graph.export.labels.whole %@, seriesMaps.graph.export.labels.whole.one, seriesMaps.graph.export.labels.whole.rank %@ %@, seriesMaps.graph.export.labels.whole.ranks %@ %@ %@ | shared: iOS+macOS (single edit point) -->

**The first ranks:** Labels name the %@ documents most cited in the series, each by the name historians use or by its short form volume and id.

**One, the most cited:** A label names the document most cited in the series, by the name historians use or by its short form volume and id.

**One, on another rank:** A label names one of the %1$@ documents most cited in the series: the one ranked %2$@. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. It names its document by the name historians use or by its short form volume and id.

**Labels that skip a rank:** Labels name %1$@ of the %2$@ documents most cited in the series: those ranked %3$@. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id.

<!-- END SOURCE: seriesMaps.graph.export.labels.whole %@/.one/.rank %@ %@/.ranks %@ %@ %@ -->

*(Interpolated with how many labels the figure draws, and their ranks, such as "1, 2, and 5".)*

#### The graph's export: where a label sits
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphProvenance | lines: 691–692 | key: seriesMaps.graph.export.labels.placed | shared: iOS+macOS (single edit point) -->

A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

<!-- END SOURCE: seriesMaps.graph.export.labels.placed -->

#### The graph's export: the whole graph, on a figure
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.frameSentence | lines: 732–733 | key: seriesMaps.graph.export.frame.whole | shared: iOS+macOS (single edit point) -->

Frame: the figure shows the whole graph. *(Row L126: the graph’s method said nothing of how much a figure shows. Said where every document is in the figure.)*

<!-- END SOURCE: seriesMaps.graph.export.frame.whole -->

#### The graph's export: part of the graph, on a figure
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.frameSentence | lines: 737–738 | key: seriesMaps.graph.export.frame.part %@ %@ | shared: iOS+macOS (single edit point) -->

Frame: the figure shows part of the graph, with %1$@ of its %2$@. *(In its place where the figure leaves some documents out. Interpolated with how many documents the figure shows, “701”, and “314,616 documents”. The two sentences below follow it on the same line.)*

<!-- END SOURCE: seriesMaps.graph.export.frame.part %@ %@ -->

#### The graph's export: which part
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.frameSentence | lines: 742–743 | key: seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The figure is centered at %1$@ across and %2$@ up on the graph’s own grid, which runs from %3$@ to %4$@ each way. It is %5$@ units wide and %6$@ high. These numbers only record which part of the graph is shown. *(Interpolated with the center, “5,555” and “-1,000”, the grid’s ends, “-30,000” and “30,000”, and the width and height in view, “2,288” and “1,800”.)*

<!-- END SOURCE: seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@ -->

#### The graph's export: the table's title
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1163–1164 | key: seriesMaps.graph.table.title | shared: iOS+macOS (single edit point) -->

The series’ most-cited documents

<!-- END SOURCE: seriesMaps.graph.table.title -->

#### The graph's export: column: the rank
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1146–1146 | key: seriesMaps.graph.column.rank | shared: iOS+macOS (single edit point) -->

Rank

<!-- END SOURCE: seriesMaps.graph.column.rank -->

#### The graph's export: column: the volume
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1147–1147 | key: seriesMaps.graph.column.volume | shared: iOS+macOS (single edit point) -->

Volume

<!-- END SOURCE: seriesMaps.graph.column.volume -->

#### The graph's export: column: the document
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1148–1148 | key: seriesMaps.graph.column.document | shared: iOS+macOS (single edit point) -->

Document

<!-- END SOURCE: seriesMaps.graph.column.document -->

#### The graph's export: column: its name
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1149–1149 | key: seriesMaps.graph.column.name | shared: iOS+macOS (single edit point) -->

Name

<!-- END SOURCE: seriesMaps.graph.column.name -->

#### The graph's export: column: the name historians use
*(L189, your answers 760 and 968. Empty for a document that has none.)*

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1150–1150 | key: seriesMaps.graph.column.known | shared: iOS+macOS (single edit point) -->

Known as

<!-- END SOURCE: seriesMaps.graph.column.known -->

#### The graph's export: column: the documents citing it
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.mostCitedTable(rows:citedBy:document:volumeTitle:) | lines: 1151–1151 | key: seriesMaps.graph.column.citedBy | shared: iOS+macOS (single edit point) -->

Cited by

<!-- END SOURCE: seriesMaps.graph.column.citedBy -->

#### Both exports: the corpus

> ⚠️ **RETIRED — editing this block has no effect.** Copy-3 replaced it with the next block, which names the day the
> semantic map counted the documents the series maps draw, as an export’s claim to the whole series must (decision
> 566). Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.corpusStatement | key: seriesMaps.export.corpus %@ | shared: iOS+macOS (single edit point) -->

Corpus: the series maps are bundled files covering the %@ of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded.

<!-- END SOURCE: seriesMaps.export.corpus %@ -->

#### Both exports: the corpus (Copy-3)
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.corpusSentence | lines: 994–995 | key: seriesMaps.export.corpus.counted %@ %@ | shared: iOS+macOS (single edit point) -->

Corpus: the series maps cover the %1$@ FRUS Explorer counted in the published series on %2$@, as the semantic map does. They are drawn whether or not a volume has been downloaded. *(Interpolated with the documents and their noun, “314,616 documents”, and the day the semantic map counted them, “October 15, 2026”. Where a scope’s own sentence follows, the timeline’s line between the two is `semanticMap.export.caveat.scoped.described`, in `08-Reading-Research-Collections.md`; the cross-references’ table has a line of its own below, and their figure has none.)*

<!-- END SOURCE: seriesMaps.export.corpus.counted %@ %@ -->

#### Both exports: the corpus, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.corpusSentence | lines: 996–997 | key: seriesMaps.export.corpus.counted.server %@ %@ -->

Corpus: the series maps cover the %1$@ FRUS Explorer counted in the published series on %2$@, as the semantic map does. They are drawn whether or not a volume is on this server. *(In place of the sentence above where the host keeps its volumes on a server, as the web edition does. Interpolated as the sentence above. The app never prints it.)*

<!-- END SOURCE: seriesMaps.export.corpus.counted.server %@ %@ -->

#### The timeline’s export: the scope
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyCorpusStatement | lines: 1018–1019 | key: seriesMaps.export.scoped %@ | shared: iOS+macOS (single edit point) -->

The current scope covers %@ of them; every count in this export is taken inside that scope.

<!-- END SOURCE: seriesMaps.export.scoped %@ -->

#### The cross-references’ table: a scope of volumes (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphCorpusStatement | lines: 1059–1060 | key: seriesMaps.graph.export.scoped.table %@ | shared: iOS+macOS (single edit point) -->

The current scope covers %@ of them, and this table lists the most cited of those. Their citations are counted from the whole series, not only from these documents. *(Interpolated with the scope’s documents, “10,476”. Until row L126 the line after the corpus said that every count in the export was taken inside the scope, which the table’s “Cited by” is not.)*

<!-- END SOURCE: seriesMaps.graph.export.scoped.table %@ -->

#### The cross-references’ table: a tag, a set or a president’s term (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphCorpusStatement | lines: 1047–1048 | key: seriesMaps.graph.export.scoped.table.described | shared: iOS+macOS (single edit point) -->

This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. *(The scope’s own sentence follows, and counts its documents: “In scope: the tag’s 3 documents on the map, in 2 volumes.”)*

<!-- END SOURCE: seriesMaps.graph.export.scoped.table.described -->

#### The cross-references’ figure: a scope of volumes (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphCorpusStatement | lines: 1055–1056 | key: seriesMaps.graph.export.scoped %@ | shared: iOS+macOS (single edit point) -->

The current scope covers %@ of them. *(Interpolated with the scope’s documents, “10,476”. The figure’s lines on its labels say that their citations come from anywhere in the series. For a tag, a set or a president’s term the figure prints only the scope’s own sentence here.)*

<!-- END SOURCE: seriesMaps.graph.export.scoped %@ -->

#### Both exports: the color lens
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.lensSentence(_:) | lines: 1067–1068 | key: seriesMaps.export.lens %@ | shared: iOS+macOS (single edit point) -->

Color lens in effect when this export was taken: %@, the semantic map’s. The lens changes only how the documents are colored.

<!-- END SOURCE: seriesMaps.export.lens %@ -->

#### Both exports: the files
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.artifactSentence(_:locale:) | lines: 1084–1085 | key: seriesMaps.export.artifact.v2 %@ | shared: iOS+macOS (single edit point) -->

*(Interpolated with the day the files were made, “December 1, 2026”, written for the reader’s region. Your answer 387: no corpus commit or map digest, and the day month first.)*

Files: made on %@, from the FRUS volumes as published that day, with the documents in the semantic map’s order.

<!-- END SOURCE: seriesMaps.export.artifact.v2 %@ -->

**The figures’ short plates (Copy-3).** *Your answer 284 (D1): what each figure prints under it in place of the method above, which goes to the CSV and into the image file’s own metadata. The title, the facts line with the lens (`semanticMap.lens.cluster.plate` and the three after it), the credit and the pointer are shared. The cross-references’ plate has coverage sentences of its own (`seriesMaps.graph.plate.covers %@ %@` and `.part %@ %@ %@`), and under a scope, where the figure shows no labels, it takes the semantic map’s two (`semanticMap.plate.scope %@` and `.part %@ %@`, in `08-Reading-Research-Collections.md`).*

#### Of the %1$@ FRUS Explorer counted in the series on %2$@…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 532–533 | key: seriesMaps.chronology.plate.coverage %@ %@ %@ %@ | shared: iOS+macOS (single edit point) -->

Of the %1$@ FRUS Explorer counted in the series on %2$@, the figure draws the %3$@ dated to a single day from %4$@ on. *(Your own wording, from the blind comparison (answer 287). It opens the paragraph for the whole series. Interpolated with “314,616 documents”, “October 15, 2026”, “303,056” and “1860”.)*

<!-- END SOURCE: seriesMaps.chronology.plate.coverage %@ %@ %@ %@ -->

#### Each decade has its own row, with columns for every day.
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlate | lines: 502–503 | key: seriesMaps.chronology.plate.rows | shared: iOS+macOS (single edit point) -->

Each decade has its own row, with columns for every day. *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: seriesMaps.chronology.plate.rows -->

#### Those columns show a scaled count of the documents that…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlate | lines: 504–505 | key: seriesMaps.chronology.plate.columns | shared: iOS+macOS (single edit point) -->

Those columns show a scaled count of the documents that were dated to that day. *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: seriesMaps.chronology.plate.columns -->

#### Each row marks its densest month and busiest day.
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlate | lines: 507–508 | key: seriesMaps.chronology.plate.marks | shared: iOS+macOS (single edit point) -->

Each row marks its densest month and busiest day. *(Your own wording, from the blind comparison (answer 287). It closes the paragraph, after the lens’s sentence on the colors.)*

<!-- END SOURCE: seriesMaps.chronology.plate.marks -->

#### Of the %1$@, the figure draws the %2$@ dated to a single…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 568–569 | key: seriesMaps.chronology.plate.scope %@ %@ %@ | shared: iOS+macOS (single edit point) -->

Of the %1$@, the figure draws the %2$@ dated to a single day from %3$@ on. *(Under a scope it opens the paragraph in place of the series’ sentence, since the chronology draws the scope alone. Interpolated with the scope’s documents, counted and named (see the map’s phrases), “784” and “1860”.)*

<!-- END SOURCE: seriesMaps.chronology.plate.scope %@ %@ %@ -->

#### Of the %1$@, the figure draws the %2$@ dated to a single…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 563–564 | key: seriesMaps.chronology.plate.scope.term %@ %@ | shared: iOS+macOS (single edit point) -->

Of the %1$@, the figure draws the %2$@ dated to a single day. *(The same under a president’s term, whose days all follow 1860.)*

<!-- END SOURCE: seriesMaps.chronology.plate.scope.term %@ %@ -->

#### one
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 550–550 | key: seriesMaps.chronology.plate.scope.oneDrawn | shared: iOS+macOS (single edit point) -->

one *(Stands for the count where the figure draws one.)*

<!-- END SOURCE: seriesMaps.chronology.plate.scope.oneDrawn -->

#### Of the %1$@, none is dated to a single day from %2$@ on…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 545–546 | key: seriesMaps.chronology.plate.scope.noneDrawn %@ %@ | shared: iOS+macOS (single edit point) -->

Of the %1$@, none is dated to a single day from %2$@ on, so the figure draws none. *(Where none of the scope’s documents is dated to a single day.)*

<!-- END SOURCE: seriesMaps.chronology.plate.scope.noneDrawn %@ %@ -->

#### No document FRUS Explorer counted in the series on %1$@…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.chronologyPlateOpening | lines: 538–539 | key: seriesMaps.chronology.plate.scope.none %@ %@ | shared: iOS+macOS (single edit point) -->

No document FRUS Explorer counted in the series on %1$@, is %2$@, so the figure draws none. *(Where the scope has no document on the map.)*

<!-- END SOURCE: seriesMaps.chronology.plate.scope.none %@ %@ -->

#### The figure covers all %1$@ FRUS Explorer counted in the…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 784–785 | key: seriesMaps.graph.plate.covers %@ %@ | shared: iOS+macOS (single edit point) -->

The figure covers all %1$@ FRUS Explorer counted in the series on %2$@, and draws lines to show the cross-references between them that are established in editorial annotation. *(Your own wording, from the blind comparison (answer 287). It opens the plate where the figure shows every document on the graph. Interpolated with “314,616 documents” and “October 15, 2026”.)*

<!-- END SOURCE: seriesMaps.graph.plate.covers %@ %@ -->

#### The figure shows part of the graph, with %1$@ of the %2$@…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 776–777 | key: seriesMaps.graph.plate.covers.part %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The figure shows part of the graph, with %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@. *(Your answer 567, “Use the first”. It opens the plate in place of the sentence above where the figure, zoomed in, leaves some documents out. Interpolated with how many documents the figure shows, “701”, then “314,616 documents” and “October 15, 2026”.)*

<!-- END SOURCE: seriesMaps.graph.plate.covers.part %@ %@ %@ -->

#### It draws lines to show the cross-references that are…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 779–780 | key: seriesMaps.graph.plate.lines | shared: iOS+macOS (single edit point) -->

It draws lines to show the cross-references that are established in editorial annotation. *(Your answer 567. It follows the sentence above.)*

<!-- END SOURCE: seriesMaps.graph.plate.lines -->

#### Blue-gray lines show footnote references, while amber show…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 813–814 | key: seriesMaps.graph.plate.links | shared: iOS+macOS (single edit point) -->

Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes). *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: seriesMaps.graph.plate.links -->

#### Documents are drawn by date, running clockwise from 1860…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 791–792 | key: seriesMaps.graph.plate.position | shared: iOS+macOS (single edit point) -->

Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. *(Your own wording, from the blind comparison (answer 287). It opens the second paragraph.)*

<!-- END SOURCE: seriesMaps.graph.plate.position -->

#### Text labels identify the %@ most cited across the series.
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 879–880 | key: seriesMaps.graph.plate.labels.whole %@ | shared: iOS+macOS (single edit point) -->

Text labels identify the %@ most cited across the series. *(Your own wording, from the blind comparison (answer 287). It closes the second paragraph for the whole series. Interpolated with “10 documents”.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.whole %@ -->

#### A text label identifies the document most cited across the…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 876–877 | key: seriesMaps.graph.plate.labels.whole.one | shared: iOS+macOS (single edit point) -->

A text label identifies the document most cited across the series. *(The same, for one label.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.whole.one -->

#### A text label identifies the most cited document that fits…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 883–884 | key: seriesMaps.graph.plate.labels.whole.rank %@ | shared: iOS+macOS (single edit point) -->

A text label identifies the most cited document that fits, ranked %@ by citations across the series. *(The same, for one label that is not the most cited, which did not fit.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.whole.rank %@ -->

#### Text labels identify the most cited documents that fit…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 887–888 | key: seriesMaps.graph.plate.labels.whole.ranks %@ | shared: iOS+macOS (single edit point) -->

Text labels identify the most cited documents that fit, ranked %@ by citations across the series. *(The same, for labels that skip ranks that did not fit. Interpolated with “1, 2, and 5”.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.whole.ranks %@ -->

#### This figure only colors and labels the %@.
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphScopeSentence | lines: 848–849 | key: seriesMaps.graph.plate.scope %@ | shared: iOS+macOS (single edit point) -->

This figure only colors and labels the %@. *(Under a scope, its own paragraph after the body, with the labels’ sentence below after it, since the labels name the scope’s most cited. Where the figure shows no labels it says the map’s “This figure only colors the %@.” instead, in `08-Reading-Research-Collections.md` (row L169, your answer 728).)*

<!-- END SOURCE: seriesMaps.graph.plate.scope %@ -->

#### This figure only colors and labels the %1$@, and shows…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphScopeSentence | lines: 852–853 | key: seriesMaps.graph.plate.scope.part %@ %@ | shared: iOS+macOS (single edit point) -->

This figure only colors and labels the %1$@, and shows %2$@ of them. *(In its place where the figure leaves some of the scope’s documents out: the map’s sentence, which you saw with answer 567, for the graph.)*

<!-- END SOURCE: seriesMaps.graph.plate.scope.part %@ %@ -->

#### None of the documents is %@, so this figure colors and labels…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphPlate | lines: 797–798 | key: seriesMaps.graph.plate.scope.none %@ | shared: iOS+macOS (single edit point) -->

None of the documents is %@, so this figure colors and labels none. *(In its place, for a scope with no document on the map.)*

<!-- END SOURCE: seriesMaps.graph.plate.scope.none %@ -->

#### This figure does not show the %@, so it colors and labels…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.graphScopeSentence | lines: 840–841 | key: seriesMaps.graph.plate.scope.outside %@ | shared: iOS+macOS (single edit point) -->

This figure does not show the %@, so it colors and labels none. *(In place of it where every document of the scope is outside the figure: the map’s sentence, which you saw with answer 567, for the graph.)*

<!-- END SOURCE: seriesMaps.graph.plate.scope.outside %@ -->

#### Text labels identify the %@ most cited of these documents.…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 894–895 | key: seriesMaps.graph.plate.labels %@ | shared: iOS+macOS (single edit point) -->

Text labels identify the %@ most cited of these documents. Their citations are counted from the whole series, not only from these documents. *(Under a scope. Interpolated with “10”.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels %@ -->

#### A text label identifies the most cited of these documents.…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 891–892 | key: seriesMaps.graph.plate.labels.one | shared: iOS+macOS (single edit point) -->

A text label identifies the most cited of these documents. Its citations are counted from the whole series, not only from these documents. *(The same, for one label.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.one -->

#### A text label identifies the most cited of these documents…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 898–899 | key: seriesMaps.graph.plate.labels.rank %@ | shared: iOS+macOS (single edit point) -->

A text label identifies the most cited of these documents whose label fits: the one ranked %@. Its citations are counted from the whole series, not only from these documents. *(The same, for one label that is not the most cited.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.rank %@ -->

#### Text labels identify the most cited of these documents…
<!-- SOURCE: FRUSCoreKit/Semantic/SeriesMapsExport.swift | SeriesMapsExport.plateLabelsSentence(ranks:isScoped:locale:) | lines: 902–903 | key: seriesMaps.graph.plate.labels.ranks %@ | shared: iOS+macOS (single edit point) -->

Text labels identify the most cited of these documents whose labels fit: those ranked %@. Their citations are counted from the whole series, not only from these documents. *(The same, for labels that skip ranks. Interpolated with “1, 2, and 5”.)*

<!-- END SOURCE: seriesMaps.graph.plate.labels.ranks %@ -->

### 13.10 What a tap selects in the series views, and the map card's way to Browse (L79)

*New in row L79 of the plan of record from 2026-11-25, the owner's request of 2026-12-01 (decision 371). A tap on the series' chronology picks a day and on its cross-reference graph a document, as a tap on the map picks one, and each opens a card; the map's own card gains a way to the document's cluster in Browse. The words are the row's proposal, the owner's to keep or change (§4).*

**The chronology's day card.** *A tap on a strip picks a day, not a document (the owner's answer of 2026-12-01): the nearest day within a fingertip's reach that carries a document. Its card lists the day's documents, the scope's first.*

#### The chronology's day card: stepping to the previous day, which VoiceOver reads
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 145–146 | key: seriesMaps.card.day.previous | shared: iOS+macOS (single edit point) -->

Previous day with documents

<!-- END SOURCE: seriesMaps.card.day.previous -->

#### The chronology's day card: stepping to the next day
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 149–150 | key: seriesMaps.card.day.next | shared: iOS+macOS (single edit point) -->

Next day with documents

<!-- END SOURCE: seriesMaps.card.day.next -->

#### The chronology's day card: how many documents the day holds
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.countLine(_:) | lines: 203–204 | key: seriesMaps.card.day.count %@ | shared: iOS+macOS (single edit point) -->

%@ dated to this day

<!-- END SOURCE: seriesMaps.card.day.count %@ -->

#### The chronology's day card: how many of them the scope holds
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.countLine(_:) | lines: 207–208 | key: seriesMaps.card.day.inScope %@ | shared: iOS+macOS (single edit point) -->

%@ in scope

<!-- END SOURCE: seriesMaps.card.day.inScope %@ -->

#### The chronology's day card: the heading over the documents outside the scope
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 168–168 | key: seriesMaps.card.day.outside | shared: iOS+macOS (single edit point) -->

Outside the scope

<!-- END SOURCE: seriesMaps.card.day.outside -->

#### The chronology's day card: the door to Analytics' Chronology
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 180–180 | key: seriesMaps.card.day.openChronology | shared: iOS+macOS (single edit point) -->

Open in Chronology

<!-- END SOURCE: seriesMaps.card.day.openChronology -->

#### The chronology's day card: what Chronology shows
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDayCard.body | lines: 186–187 | key: seriesMaps.card.day.chronologyNote | shared: iOS+macOS (single edit point) -->

Chronology lists the documents in the volumes on this device, by day, around this one.

<!-- END SOURCE: seriesMaps.card.day.chronologyNote -->

#### The chronology's day card: voiceOver's action on a decade's row
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesChronologyView.swift | SeriesChronologyRows.row(_:image:) | lines: 308–309 | key: seriesMaps.chronology.a11y.busiestDay | shared: iOS+macOS (single edit point) -->

Show the busiest day

<!-- END SOURCE: seriesMaps.chronology.a11y.busiestDay -->

**The graph's document card.** *Its lists are the series', from the bundled links, which name every document; the cross-reference graph it opens reads the device's index, so for a volume not on the device it shows fewer links, and the card says so.*

#### The graph's document card: the door to the document's cross-reference graph
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 287–287 | key: seriesMaps.card.graph.open | shared: iOS+macOS (single edit point) -->

Cross-Reference Graph

<!-- END SOURCE: seriesMaps.card.graph.open -->

#### The graph's document card: when the volume is not on this device
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 295–296 | key: seriesMaps.card.graph.notOnDevice | shared: iOS+macOS (single edit point) -->

This volume is not on this device, so its cross-reference graph shows only the documents in other volumes that cite it.

<!-- END SOURCE: seriesMaps.card.graph.notOnDevice -->

#### The graph's document card: the documents it cites
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 306–307 | key: seriesMaps.card.graph.cites %@ | shared: iOS+macOS (single edit point) -->

Cites %@

<!-- END SOURCE: seriesMaps.card.graph.cites %@ -->

#### The graph's document card: the documents that cite it
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesDocumentCard.body | lines: 310–311 | key: seriesMaps.card.graph.citedBy %@ | shared: iOS+macOS (single edit point) -->

Cited by %@

<!-- END SOURCE: seriesMaps.card.graph.citedBy %@ -->

#### A document in a card's list: its Open
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesCardDocumentRow.body | lines: 460–460 | key: seriesMaps.card.row.open | shared: iOS+macOS (single edit point) -->

Open

<!-- END SOURCE: seriesMaps.card.row.open -->

#### A document in a card's list: when its volume is not on this device
<!-- SOURCE: FRUSExplorer/Semantic/Series/SeriesSelectionCards.swift | SeriesCardDocumentRow.body | lines: 464–464 | key: seriesMaps.card.row.notOnDevice | shared: iOS+macOS (single edit point) -->

Not on this device

<!-- END SOURCE: seriesMaps.card.row.notOnDevice -->

**The map's card.** *A document's region is a cluster on Browse's Semantic Clusters axis, which lists its documents; a document between regions has none.*

#### The map's card: the door to the document's cluster in Browse
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.selectionCard | lines: 3567–3568 | key: semanticMap.selection.showInBrowse | shared: iOS+macOS (single edit point) -->

Show Cluster in Browse

<!-- END SOURCE: semanticMap.selection.showInBrowse -->

### 13.11 A small scope drawn as markers, and the links crossing a scope (L81)

*New in row L81 of the plan of record from 2026-11-25, the owner's answer of 2026-12-01 (decision 383). A scope of a hundred documents on the map or fewer draws each of them as a ringed marker, on the map and on the series graph, so that each can be seen, and a figure that draws markers says so among its caveats. And the line under the series graph, with its export's, takes one of four sentences, so that its verbs agree with its counts: L76's one sentence said that 1 link *leave* the scope. The words are the row's proposal, the owner's to keep or change (§4).*

**A figure with markers.** *Among the caveats of a figure of the map or of the series graph, when it draws a small scope's documents as markers. The map's two sentences are first, then the graph's two, which are new in row L169 (your answer 728): the graph's figure said “on the map” until then.*

#### A figure's sentence when it marks one document
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:on:locale:) | lines: 112–113 | key: semanticMap.export.caveat.markers.one | shared: iOS+macOS (single edit point) -->

The scope’s one document on the map is drawn as a ringed marker, enlarged only so that it can be seen.

<!-- END SOURCE: semanticMap.export.caveat.markers.one -->

#### A figure's sentence when it marks several documents
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:on:locale:) | lines: 121–122 | key: semanticMap.export.caveat.markers.many %@ | shared: iOS+macOS (single edit point) -->

The scope’s %@ documents on the map are drawn as ringed markers, enlarged only so that they can be seen.

<!-- END SOURCE: semanticMap.export.caveat.markers.many %@ -->

#### The same on the graph's figure, for one document
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:on:locale:) | lines: 115–116 | key: seriesMaps.graph.export.markers.one | shared: iOS+macOS (single edit point) -->

The scope’s one document on the graph is drawn as a ringed marker, enlarged only so that it can be seen.

<!-- END SOURCE: seriesMaps.graph.export.markers.one -->

#### The same on the graph's figure, for several
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.figureCaveat(markedDocumentCount:on:locale:) | lines: 124–125 | key: seriesMaps.graph.export.markers.many %@ | shared: iOS+macOS (single edit point) -->

The scope’s %@ documents on the graph are drawn as ringed markers, enlarged only so that they can be seen.

<!-- END SOURCE: seriesMaps.graph.export.markers.many %@ -->

#### The document on the figure is drawn as a ringed marker…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.plateSentence(markedDocumentCount:) | lines: 141–142 | key: semanticMap.plate.markers.one -->

This document is drawn as a ringed marker, enlarged only so that it can be seen. *(A figure’s plate, after the scope’s sentence, when it draws one document as a marker. Row Copy-4.)*

<!-- END SOURCE: semanticMap.plate.markers.one -->

#### Each of these documents on the figure is drawn as a ringed marker…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapMarkers.swift | SemanticMapMarkers.plateSentence(markedDocumentCount:) | lines: 144–145 | key: semanticMap.plate.markers.many -->

These documents are drawn as ringed markers, enlarged only so that they can be seen. *(The same, for two documents or more, up to the 100 a figure draws as markers.)*

<!-- END SOURCE: semanticMap.plate.markers.many -->

**The links crossing a scope, by their counts.** *The line under the series graph, and its export's, after its sentence on the links inside the scope. The first count is a phrase of links (*1 link*, *310 links*), the second a number. When neither count is one, the sentence is L76's, in §13.9.*

### 13.12 A president's term (L97)

*New in row L97 (#2157). **Administration** scopes the map, and the series' Timeline and Cross-References with it, to the documents dated in a president's term, wherever their volumes are, where until L97 it took whole every volume with a document in the term: Theodore Roosevelt's 22 volumes hold 18,347 documents on the map, 7,567 of them dated in his term. The term runs from its first day to the day the successor took office, which the two share: a document dated on that day is in the term of the president in office when it was written, as the administrations' profiles count it (row L168, your answer 743; until then the term ended the day before). A document dated to a span is in scope where the span meets the term. The line names the documents and never says "whole volumes", which the volume scopes' line must. The words are the row's proposal, the owner's to keep or change (§4).*

#### The line under the controls
*The first sentence of the line. `%1$@` is the term's documents on the map, a count with its noun (“10,376 documents”); `%2$@` and `%3$@` the term's first and last days in the reader's form of a date (“January 20, 1961”), the last being the day the successor took office; `%4$@` the volumes they fall in, a count with its noun. Where the reader's form of a date puts a comma before the year, `%2$@` takes one after it too: “January 20, 1961, to November 22, 1963” (answer 399). The sitting president's term has no last day.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(term:mask:locale:) | lines: 996–1002 | keys: semanticMap.scope.term %@ %@ %@ %@, semanticMap.scope.term.sitting %@ %@ %@ | shared: iOS+macOS (single edit point) -->

**A term that has ended:** In scope: the %1$@ on the map dated in the term, %2$@ to %3$@, in %4$@.

**The sitting president's:** In scope: the %1$@ on the map dated in the term, from %2$@, in %3$@.

<!-- END SOURCE: semanticMap.scope.term/.term.sitting -->

#### Its documents dated to a span
*After the first sentence, where any of the term's documents is dated to a span of days, months or years rather than a day: such a document may begin before the term or end after it. `%@` is the count.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(term:mask:locale:) | lines: 1008–1014 | keys: semanticMap.scope.term.spans.one, semanticMap.scope.term.spans.many %@ | shared: iOS+macOS (single edit point) -->

**One:** One of them is dated to a span rather than a day, and is in scope because the span overlaps the term.

**More:** Of them, %@ are dated to a span rather than a day, and are in scope because the span overlaps the term.

<!-- END SOURCE: semanticMap.scope.term.spans.one/.many -->

#### While the documents' dates are read
*The line, beside a spinner, the first time a president is chosen before Timeline or Cross-References has been shown: the dates come with the app and are read once, and nothing is in scope until they are. Also in **Dates**, and on a slice's card, while they're read (row L179).*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.readingDatesLine | lines: 4119–4120 | key: semanticMap.scope.term.reading | shared: iOS+macOS (single edit point) -->

Reading the documents’ dates…

<!-- END SOURCE: semanticMap.scope.term.reading -->

### 13.12a Moving in on a scope's documents (L189)

*New with L189 (idea 4, your answer 968). Where two thirds of a scope's documents lie close together on **Meaning**, a button over the map's far top corner moves in on them, at least four times closer, and then takes the reader back. A range of dates, a president's term and a scope of volumes have it, since none of them moves the map by itself; one of the reader's own sets does, and has none.*

#### The button, and the way back
*`%1$@` is how many of the scope's documents lie together, and `%2$@` how many the scope has: “Zoom In on 204 of 304”. The way back has the words of the Mac's own command, which are this same string.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapZoomButton.body | lines: 5394–5401 | keys: semanticMap.gathering.zoom %@ %@, semanticMap.zoomFit | shared: iOS+macOS (single edit point) -->

**In:** Zoom In on %1$@ of %2$@

**Back:** Fit the Map

<!-- END SOURCE: semanticMap.gathering.zoom %@ %@/semanticMap.zoomFit -->

### 13.13 A range of dates (L179)

*New in row L179 of the plan of record from 2026-12-12 (your answer 757). **Dates**, beside **Your Research**, scopes the map, and Timeline and Cross-References with it, to the documents dated between two days the reader chooses, whichever volumes hold them. A document dated to a span is in scope when its whole span falls inside those days, where a president's term takes every span that meets it (§13.12), and the line counts the ones that run past them. Most of those are editorial notes: of the 8,468 on the map, 8,226 carry the dates of their whole volume, measured on 2026-12-25 on the dates the app ships.*

#### The button, and the title of the sheet it opens on an iPhone

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.datesButton(showsName:) | lines: 4143–4143 | key: semanticMap.scope.dates | shared: iOS+macOS (single edit point) -->

Dates

<!-- END SOURCE: semanticMap.scope.dates -->

#### The two days

<!-- SOURCE: FRUSExplorer/Theme/DateRangePanel.swift | DateRangePickers.pickers(over:) | lines: 211–213 | keys: semanticMap.dates.from, semanticMap.dates.to | shared: iOS+macOS (single edit point) -->

**The first:** From

**The last:** To

<!-- END SOURCE: semanticMap.dates.from/.to -->

#### Under them, before a choice
*Two strings, one after the other. After a choice the range's own line, below, takes the first one's place, and the second stays where the line counts documents left out.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapDatesPicker.words(line:leavesSomeOut:) | lines: 5671–5672 | key: semanticMap.dates.rule | shared: iOS+macOS (single edit point) -->

The three maps will color only the documents dated from the first day to the last. A document dated to a span is colored only when its whole span falls inside those days.

<!-- END SOURCE: semanticMap.dates.rule -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapDatesPicker.words(line:leavesSomeOut:) | lines: 5667–5668 | key: semanticMap.dates.notes | shared: iOS+macOS (single edit point) -->

Most editorial notes carry the dates of their whole volume, so a short range leaves them out.

<!-- END SOURCE: semanticMap.dates.notes -->

#### The way back to the whole series

<!-- SOURCE: FRUSExplorer/Theme/DateRangePanel.swift | DateRangePickers.body | lines: 191–191 | key: semanticMap.dates.clear | shared: iOS+macOS (single edit point) -->

Clear Dates

<!-- END SOURCE: semanticMap.dates.clear -->

#### The line under the controls
*Its first sentence, on screen and in every export. `%1$@` is the documents dated inside the range, a count with its noun (“304 documents”); `%2$@`, and `%@` in the other two, is the words below that say which days (“dated from October 16 to 28, 1962”); and `%3$@` is the volumes they fall in, a count with its noun.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(range:mask:locale:) | lines: 1036–1043 | keys: semanticMap.scope.range.many %@ %@ %@, semanticMap.scope.range.one %@, semanticMap.scope.range.none %@ | shared: iOS+macOS (single edit point) -->

**More:** In scope: the %1$@ on the map %2$@, in %3$@.

**One:** In scope: the one document on the map %@.

**None:** No document on the map is %@.

<!-- END SOURCE: semanticMap.scope.range.many/.one/.none -->

#### What the range leaves out
*After the first sentence, where any document is dated to a span that meets the range and runs past it. `%@` is the count.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.scopeSummary(range:mask:locale:) | lines: 1051–1061 | keys: semanticMap.scope.range.leftOut.many, semanticMap.scope.range.leftOut.one, semanticMap.scope.range.leftOut.day.many, semanticMap.scope.range.leftOut.day.one | shared: iOS+macOS (single edit point) -->

**More, past a range:** The %@ dated to spans that run past those days are left out.

**One, past a range:** The one dated to a span that runs past those days is left out.

**More, past a single day:** The %@ dated to spans that run past that day are left out.

**One, past a single day:** The one dated to a span that runs past that day is left out.

<!-- END SOURCE: semanticMap.scope.range.leftOut.many/.one/.day.many/.day.one -->

#### Which days, in the words of a sentence
*In the line, on a figure's plate (“This figure only colors the 304 documents dated from October 16 to 28, 1962.”) and in the name of a working corpus saved from a lasso. `%@` is the range's name, below.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapDateRange.phrase(locale:) | lines: 1570–1571 | keys: semanticMap.scope.range.dated %@, semanticMap.scope.range.dated.day %@ | shared: iOS+macOS (single edit point) -->

**A range:** dated from %@

**A single day:** dated %@

<!-- END SOURCE: semanticMap.scope.range.dated/.dated.day -->

#### The range's name
*On the scope control and in an export's facts: “October 16 to 28, 1962”, or “October 16, 1962, to March 3, 1963”. The days are written in the reader's form of a date, and the parts two days share are said once. A single day is its own name.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapDateRange.name(locale:) | lines: 1552–1552 | key: semanticMap.scope.range.name %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ to %2$@

<!-- END SOURCE: semanticMap.scope.range.name %@ %@ -->

#### Its name on a device with an older build
*Handoff sends such a build the range's volumes, since it knows no document's date, and this is what it calls them. `%@` is the words above.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapDateRange.volumesName(locale:) | lines: 1582–1582 | key: semanticMap.scope.range.volumes %@ | shared: iOS+macOS (single edit point) -->

Volumes with documents %@

<!-- END SOURCE: semanticMap.scope.range.volumes %@ -->

### 13.14 One kind of source or era at a time (L217)

*A second menu stands beside **Color by** when the maps are colored by Era, Downloaded or Provenance (your answer 1126). Choose a kind, and only its documents keep their color, on all three maps. The kinds are named in the menu as the key names them. Regions has no such menu, because its regions have their names on the map.*

#### The menu, before one is chosen
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.allKindsName | lines: 297–299 | keys: semanticMap.kinds.era.all, semanticMap.kinds.availability.all, semanticMap.kinds.provenance.all | shared: iOS+macOS (single edit point) -->

**Era:** All Eras

**Downloaded:** All Volumes

**Provenance:** All Sources

<!-- END SOURCE: semanticMap.kinds.*.all -->

#### What VoiceOver calls the menu
*Before the one chosen: “Sources, Lot Files”.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.kindsName | lines: 287–289 | keys: semanticMap.kinds.era, semanticMap.kinds.availability, semanticMap.kinds.provenance | shared: iOS+macOS (single edit point) -->

**Era:** Eras

**Downloaded:** Volumes

**Provenance:** Sources

<!-- END SOURCE: semanticMap.kinds.* -->

#### The key, while one is shown
*After the kind's name: “35,737 documents in 109 volumes”. Both are counts with their nouns.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.kindCount(_:locale:) | lines: 826–826 | key: semanticMap.kind.count %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ in %2$@

<!-- END SOURCE: semanticMap.kind.count %@ %@ -->

#### Which documents, in the words of a sentence
*On an exported figure's plate (“This figure only colors the 35,737 documents in volumes whose source notes name presidential and other libraries most often.”), in the methods of a figure or a table, and in what a working corpus saved from the map says of itself. `%@` is which volumes, in the words below.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapKind.phrase(for:) | lines: 357–357 | key: semanticMap.kind.volumes %@ | shared: iOS+macOS (single edit point) -->

in volumes %@

<!-- END SOURCE: semanticMap.kind.volumes %@ -->

#### Which volumes
*After “in volumes”, or after a scope’s volumes: “in those of the 27 volumes of “1961-63” whose source notes name lot files most often”. `%@` is the kind of source, below. The two about a server are the web edition’s, and the app never prints them.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapKind.whichVolumes(for:) | lines: 369–383 | keys: semanticMap.kind.source %@, semanticMap.kind.era.pre1900, semanticMap.kind.era.earlyTwentieth, semanticMap.kind.era.coldWar, semanticMap.kind.era.contemporary, semanticMap.kind.downloaded, semanticMap.kind.notDownloaded, semanticMap.kind.downloaded.server, semanticMap.kind.notDownloaded.server | shared: iOS+macOS (single edit point) -->

**A kind of source:** whose source notes name %@ most often

**An era, before 1900:** of the era before 1900

**1900–1944:** of the era 1900 to 1944

**1945–1990:** of the era 1945 to 1990

**1991–present:** of the era from 1991

**Downloaded:** downloaded on this device

**Not downloaded:** not downloaded on this device

**Downloaded, on a server:** on this server

**Not downloaded, on a server:** not on this server

<!-- END SOURCE: semanticMap.kind.source/.era.*/.downloaded/.notDownloaded -->

#### Each kind of source, in that sentence
<!-- SOURCE: FRUSCoreKit/Analytics/Series/SourceProvenanceData.swift | SourceProvenanceCategory.nameInSentence | lines: 229–249 | keys: series.provenance.sentence.centralDecimalFile, series.provenance.sentence.subjectNumericFile, series.provenance.sentence.centralForeignPolicyFile, series.provenance.sentence.lotFile, series.provenance.sentence.presidentialLibrary, series.provenance.sentence.naraCollection, series.provenance.sentence.intelligence, series.provenance.sentence.namedFileSeries, series.provenance.sentence.foreignArchive, series.provenance.sentence.previouslyPublished, series.provenance.sentence.unrecognized | shared: iOS+macOS (single edit point) -->

**Central Decimal File:** the Central Decimal File

**Subject-Numeric File:** the Subject-Numeric File

**Central Foreign Policy File:** the Central Foreign Policy File

**Lot Files:** lot files

**Presidential and Other Libraries:** presidential and other libraries

**Other NARA Collections:** other NARA collections

**Intelligence Records:** intelligence records

**Named File Series:** named file series

**Foreign Archives:** foreign archives

**Previously Published:** earlier publications

**Other Sources:** other sources

<!-- END SOURCE: series.provenance.sentence.* -->

#### In the methods of a figure or a table
*After what they say of the scope. `%1$@` is the count with its noun, and `%2$@` the words above that say which documents: “Shown alone: the 35,737 documents in volumes whose source notes name presidential and other libraries most often.” `%@` is the same words, where the scope has no such document.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapColouring.kindSentence(_:mask:place:locale:) | lines: 842–845 | keys: semanticMap.kind.alone.none %@, semanticMap.kind.alone %@ %@ | shared: iOS+macOS (single edit point) -->

**Any:** Shown alone: the %1$@ %2$@.

**None:** Shown alone: the documents %@, of which there are none.

<!-- END SOURCE: semanticMap.kind.alone/.none -->

#### A kind within a scope
*Joins the scope's name or words to the kind's: “1961–1963, Lot Files” in an export's facts, and “dated from October 16 to 28, 1962, in volumes whose source notes name lot files most often” in a sentence.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapKind.joined(_:_:) | lines: 401–401 | key: semanticMap.plate.scope.kind %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@, %2$@

<!-- END SOURCE: semanticMap.plate.scope.kind %@ %@ -->

#### A kind within a scope of volumes
*In a sentence, the kind is some of the scope’s volumes (your answer 1135): “This figure only colors the 3,951 documents in those of the 27 volumes of “1961-63” whose source notes name presidential and other libraries most often.” `%1$@` is the count with its noun, and the last is which volumes, in the words above.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1093–1097 | keys: semanticMap.plate.scope.kind.volumes %@ %@ %@, semanticMap.plate.scope.kind.volumes.unnamed %@ %@ | shared: iOS+macOS (single edit point) -->

**A scope with a name:** in those of the %1$@ of “%2$@” %3$@

**One with none:** in those of the %1$@ %2$@

<!-- END SOURCE: semanticMap.plate.scope.kind.volumes -->

---

## 14. Short strings bumped since the build-42 pass — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### Word cloud

#### The meaningful terms in the chosen scope — a document, vo…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with
> `wordcloud.info.shows.detail.v3`, whose one block is in §5 (Word Cloud). Kept so the wording is not lost; delete
> it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.info.shows.detail.v2 -->

The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, working corpus, or the whole corpus. “Size words by” chooses what the sizes mean.

<!-- END SOURCE: wordcloud.info.shows.detail.v2 -->

> Same string also in §5 (Word Cloud) — edit one copy only.

#### Reading every indexed document. On a full library this ta…
<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1546–1547 | key: wordcloud.loading.corpus.v2 -->

Processing every indexed document. On a full library this takes about twenty minutes, and longer on an older device; the finished cloud is kept, but closing this screen before then stops it.

<!-- END SOURCE: wordcloud.loading.corpus.v2 -->

#### Processing the documents dated in this range. A range of seve…
<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | lines: 1555–1556 | key: wordcloud.loading.dateRange -->

Processing the documents dated in this range. A range of several years can take a few minutes, and longer on an older device. The app keeps the finished cloud, but closing this screen before it’s finished stops the count.

<!-- END SOURCE: wordcloud.loading.dateRange -->

### Semantic map lenses

#### Too few source notes
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | lines: 210–211 | key: semanticMap.legend.noProvenance.v2 -->

Too few source notes

<!-- END SOURCE: semanticMap.legend.noProvenance.v2 -->

#### Each volume takes the category its source notes name most…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | lines: 132–133 | key: semanticMap.lens.provenance.caption.v4 -->

Each volume takes the category its source notes name most often — a plurality, not a majority, for 76 of the 478 volumes it colors. Volumes with fewer than ten notes are left uncolored.

<!-- END SOURCE: semanticMap.lens.provenance.caption.v4 -->

#### On This Server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.displayName(for:) | lines: 231–232 | key: semanticMap.lens.availability.server -->

*The availability lens's name where the host keeps its volumes on a server, as the web edition does, in place of the app's “Downloaded” (`semanticMap.lens.availability`). An exported map's caveat names the lens in effect by it. The app never prints it.*

On This Server

<!-- END SOURCE: semanticMap.lens.availability.server -->

#### Not on this server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.legend(for:) | lines: 264–265 | key: semanticMap.legend.notDownloaded.server -->

*The availability lens's legend where the host keeps its volumes on a server, as the web edition does: its first entry, in place of the app's “Not downloaded” (`semanticMap.legend.notDownloaded`). The app never prints it.*

Not on this server

<!-- END SOURCE: semanticMap.legend.notDownloaded.server -->

#### On this server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.legend(for:) | lines: 266–267 | key: semanticMap.legend.downloaded.server -->

*Its second entry, in place of the app's “Downloaded” (`semanticMap.legend.downloaded`). The app never prints it.*

On this server

<!-- END SOURCE: semanticMap.legend.downloaded.server -->

#### Colored by semantic-map region (Copy-3)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColoring | lines: 144–144 | key: semanticMap.lens.cluster.plate -->

Colored by semantic-map region *(Set in an exported figure’s facts line, after the scope and the years, on the three maps’ short plates.)*

<!-- END SOURCE: semanticMap.lens.cluster.plate -->

#### Colored by era (Copy-3)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColoring | lines: 146–146 | key: semanticMap.lens.era.plate -->

Colored by era *(Set in an exported figure’s facts line, after the scope and the years, on the three maps’ short plates.)*

<!-- END SOURCE: semanticMap.lens.era.plate -->

#### Colored by whether each volume is downloaded on this device
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColoring | lines: 148–149 | key: semanticMap.lens.availability.plate -->

Colored by whether each volume is downloaded on this device *(Set in an exported figure’s facts line, after the scope and the years, on the three maps’ short plates.)*

<!-- END SOURCE: semanticMap.lens.availability.plate -->

#### Colored by whether each volume is on this server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColoring(for:) | lines: 242–243 | key: semanticMap.lens.availability.plate.server -->

Colored by whether each volume is on this server *(Set in an exported figure’s facts line in place of the fragment above where the host keeps its volumes on a server, as the web edition does. The app never prints it.)*

<!-- END SOURCE: semanticMap.lens.availability.plate.server -->

#### Colored by archival category (Copy-3)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColoring | lines: 151–151 | key: semanticMap.lens.provenance.plate -->

Colored by archival category *(Set in an exported figure’s facts line, after the scope and the years, on the three maps’ short plates.)*

<!-- END SOURCE: semanticMap.lens.provenance.plate -->

#### The colors come from similarity clusters measured by an…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColorSentence | lines: 161–162 | key: semanticMap.lens.cluster.plateSentence -->

The colors come from similarity clusters measured by an AI model. *(Your own wording, from the blind comparison (answer 287). The chronology’s plate, under the regions’ colors.)*

<!-- END SOURCE: semanticMap.lens.cluster.plateSentence -->

#### Each document takes the color of the era its volume covers:…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColorSentence | lines: 164–165 | key: semanticMap.lens.era.plateSentence -->

Each document takes the color of the era its volume covers: before 1900, 1900 to 1944, 1945 to 1990, or from 1991. *(The chronology’s plate, under the era’s colors.)*

<!-- END SOURCE: semanticMap.lens.era.plateSentence -->

#### The colors show whether each document’s volume is downloaded…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColorSentence | lines: 167–168 | key: semanticMap.lens.availability.plateSentence -->

The colors show whether each document’s volume is downloaded on this device. *(The chronology’s plate, under the download colors.)*

<!-- END SOURCE: semanticMap.lens.availability.plateSentence -->

#### The colors show whether each document’s volume is on this… (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColorSentence(for:) | lines: 253–254 | key: semanticMap.lens.availability.plateSentence.server -->

The colors show whether each document’s volume is on this server. *(The chronology’s plate, in place of the sentence above where the host keeps its volumes on a server, as the web edition does. The app never prints it.)*

<!-- END SOURCE: semanticMap.lens.availability.plateSentence.server -->

#### Each document takes the color of the archival category its…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapLens.swift | SemanticMapLens.plateColorSentence | lines: 170–171 | key: semanticMap.lens.provenance.plateSentence -->

Each document takes the color of the archival category its volume’s source notes name most often. *(The chronology’s plate, under the archival categories’ colors.)*

<!-- END SOURCE: semanticMap.lens.provenance.plateSentence -->

### Chronology summary line

#### \(editorialNotes) editorial note\(editorialNotes == 1 ? "" : "s")
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | lines: 1683–1684 | key: chronology.agg.editorial.v2 -->

\(editorialNotes) editorial note\(editorialNotes == 1 ? "" : "s")

<!-- END SOURCE: chronology.agg.editorial.v2 -->

### Cross-Reference Graph — unprinted archival material (#837, #834)

#### Navigating the graph, and what a teal node is
<!-- The graph's ⓘ "Navigating the graph" item — the retired graph.help.body's successor, repointed
     2026-08-23. Keeps the shipped shape vocabulary: unit and class nodes are CIRCLES like every
     other node (owner's decision 2026-08-19) — the design handoff drew rounded squares, which
     would have inverted the archival Network view's circle=collection / square=class reading.
     #834's last commit put central-file class nodes on this canvas; the body names all three
     citation kinds and says a class node carries its number with NO subject gloss (the filing
     schedule was renumbered in 1950 and only the earlier schedule ships — #828's standard: where
     the table cannot place something, say nothing; the owner's 2026-09-30 wording keeps the
     refusal and drops that reason). The last sentence is a refusal and must
     survive editing: an unmatched citation is left off rather than guessed. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.info.interact.body.v2 | shared: macOS (the iPhone and iPad text is graph.info.interact.body.ios, in §5) -->

Click a node to see its details. Right-click to recenter the graph on that document or open it in the main window. Use drag to pan.

Teal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).

This graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.

<!-- END SOURCE: graph.info.interact.body.v2 -->

> Same string also in §5 (About the Graph popover) — edit one copy only.

#### The legend key
<!-- Shown only when the canvas actually carries a unit node — a permanent key for something
     usually absent teaches a vocabulary the reader will not see. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.legend.unit -->

Not printed — opens the collection

<!-- END SOURCE: graph.legend.unit -->

#### A class node's context-menu heading
<!-- #834: the central-file counterpart of graph.context.unprinted. "Central file" and not the
     class number, because the menu heading names the KIND — the number is on the node. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.context.centralFile -->

Central file, not printed

<!-- END SOURCE: graph.context.centralFile -->


## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.2 Corpus, Person and Cross-Reference Analytics

*Help text, captions and empty states on the three analytics dashboards that §5 does not carry. Several are tooltips — read on hover, not on the page — so they are easy to miss in a review of the screen itself.*

#### Tooltip — Open these documents in Search.
<!-- #1756: re-keyed from analytics.handoff.help.v2. The link prints Search's own count of the search
     it opens. How that count can differ from the chart's is in the ⓘ since L176, on every platform. -->
<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.searchHandoffBar | lines: 1438–1439 | key: analytics.handoff.help.v3 -->

Open these documents in Search. Search’s count can differ from the chart’s, and the ⓘ says why.

<!-- END SOURCE: analytics.handoff.help.v3 -->

#### Tooltip — Show how many documents match each term, or what share…

*(Reworded with L206, your answer 961, to match Person Analytics’ below.)*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | AnalyticsView.toolbarContent | lines: 3200–3201 | key: analytics.normalize.help -->

Show how many documents match each term, or what share of the indexed documents do. With shares, you can compare years that have many documents with years that have few.

<!-- END SOURCE: analytics.normalize.help -->

#### Tooltip — Show how many references documents make, beside how many they…
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.distributionControls | lines: 878–879 | key: crossRefAnalytics.outDegree.help -->

Show how many references documents make, beside how many they receive.

<!-- END SOURCE: crossRefAnalytics.outDegree.help -->

#### A chart of documents with nothing to show
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.rankingSection | lines: 934–935 | key: crossRefAnalytics.empty.documents -->

The app found no references from one document to another for these years and volumes. Choose other years or another scope.

<!-- END SOURCE: crossRefAnalytics.empty.documents -->

#### A chart whose read of the index failed

*(New with L176, in the words you approved for Corpus Analytics.)*

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.failedReadText | lines: 928–929 | key: crossRefAnalytics.failed | shared: iOS+macOS (single edit point) -->

The app couldn’t count these references, because the search index didn’t answer. Close Cross-Reference Analytics and open it again.

<!-- END SOURCE: crossRefAnalytics.failed -->

#### Each bar counts the documents that receive that many references…
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.distributionSection | lines: 1012–1013 | key: crossRefAnalytics.distribution.subtitle -->

Each bar counts the documents that receive that many references. Documents that receive none aren’t shown. Turn on References made to compare how many references documents make.

<!-- END SOURCE: crossRefAnalytics.distribution.subtitle -->

#### The app found too few references between volumes to draw…
<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.matrixSection | lines: 1108–1109 | key: crossRefAnalytics.matrix.empty -->

The app found too few references between volumes to draw this. Choose other years or another scope.

<!-- END SOURCE: crossRefAnalytics.matrix.empty -->

#### Empty state — The search index is not available. Index at least one…

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: since L173 (your answer 799) the page waits for the
> index, or says that the app couldn’t open it, as every page does (`searchIndex.failed.title`, in `09-Settings-and-App.md`).
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift | CrossReferenceAnalyticsView.unavailablePlaceholder | key: crossRefAnalytics.unavailable.detail -->

The search index is not available. Index at least one volume to build the citation network.

<!-- END SOURCE: crossRefAnalytics.unavailable.detail -->

#### Tooltip — Show how many dated documents name each person, or what share…

*(Reworded with L206; your answers 954 and 961.)*

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.comparisonControls | lines: 804–805 | key: personAnalytics.normalize.help -->

Show how many dated documents name each person, or what share of the dated documents do, counting only the volumes whose editors tagged people. With shares, you can compare years that have many documents with years that have few.

<!-- END SOURCE: personAnalytics.normalize.help -->

#### The people tagged in the most dated documents, \(…)–\(…). Select…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.rankingSubtitle | lines: 39–40 | key: personAnalytics.ranking.subtitle -->

The people tagged in the most dated documents, \(String(years.lowerBound))–\(String(years.upperBound)). Select a person to compare them below.

<!-- END SOURCE: personAnalytics.ranking.subtitle -->

#### Empty state — No document from these years has a person tagged in…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.rankingSection | lines: 870–871 | key: personAnalytics.ranking.empty.detail -->

No document from these years has a person tagged in the volumes you’ve indexed. The editors tagged people in few volumes for the years before 1952. Choose other years above the chart.

<!-- END SOURCE: personAnalytics.ranking.empty.detail -->

#### Add up to \(…) people — from the ranking above or the…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.comparisonSection | lines: 1080–1083 | keys: personAnalytics.comparison.empty.one, personAnalytics.comparison.empty.many -->

**One:** Add up to %@ person — from the ranking above or the search field — to compare how often each is tagged over time.

**More:** Add up to %@ people — from the ranking above or the search field — to compare how often each is tagged over time.

<!-- END SOURCE: personAnalytics.comparison.empty.one/.many -->

#### How often \(…) and \(…) are mentioned together over time.
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.relationshipSection | lines: 1133–1134 | key: personAnalytics.relationship.subtitle -->

How often \(selectedPeople[0].canonicalName) and \(selectedPeople[1].canonicalName) are tagged together over time.

<!-- END SOURCE: personAnalytics.relationship.subtitle -->

#### Co-occurrences in dated documents only; documents…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.relationshipSection | lines: 1158–1159 | key: personAnalytics.relationship.caption -->

Co-occurrences in dated documents only; documents tagging mentions of both people. Undated documents cannot be placed on the year axis.

<!-- END SOURCE: personAnalytics.relationship.caption -->

#### Empty state — Search for a person above to center the co-mention network…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.networkContent | lines: 1248–1249 | key: personAnalytics.network.noFocus.detail -->

Search for a person above to center the network on them.

<!-- END SOURCE: personAnalytics.network.noFocus.detail -->

#### Comparison — at its limit on people
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | lines: 1361–1364 | keys: personAnalytics.search.cap.one, personAnalytics.search.cap.many -->

**One:** Comparison is limited to %@ person. Remove one to add another.

**More:** Comparison is limited to %@ people. Remove one to add another.

<!-- END SOURCE: personAnalytics.search.cap.one/.many -->

#### Counts the dated documents in which each person is tagged…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.trajectoryCaption | lines: 1540–1541 | key: personAnalytics.comparison.caption -->

Counts the dated documents in which each person is tagged. A document counts once, however often it names them. Undated documents cannot be placed on the year axis.

<!-- END SOURCE: personAnalytics.comparison.caption -->

#### Under both charts — the years before 1952

*(Whenever the years chosen start before 1952. New with L176; your answer 838. Under a chart of shares, the next block’s sentences stand in its place: L206.)*

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.sparseTaggingNote(_:) | lines: 50–51 | key: personAnalytics.sparseTagging | shared: iOS+macOS (single edit point) -->

The editors tagged people in few volumes for the years before 1952, so people from those years are missing or undercounted.

<!-- END SOURCE: personAnalytics.sparseTagging -->

#### Under a chart of shares — what each is a share of

*(New with L206; your answers 954, 960 and 961. Its sentences are read as one line. The first always shows, the second whenever the years chosen start before 1952, and the third when someone in the chart is named in a year, or a decade, with too few documents.)*

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.shareNote(_:byDecade:leavesOutShares:) | lines: 67–68 | key: personAnalytics.normalize.caption | shared: iOS+macOS (single edit point) -->

Each share is of the dated documents in volumes whose editors tagged people.

<!-- END SOURCE: personAnalytics.normalize.caption -->

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.shareNote(_:byDecade:leavesOutShares:) | lines: 71–74 | keys: personAnalytics.normalize.caption.few.decade, personAnalytics.normalize.caption.few | shared: iOS+macOS (single edit point) -->

**By year:** There are few such volumes for the years before 1952, so a year’s share can rest on one or two of them.

**By decade:** There are few such volumes for the years before 1952, so a decade’s share can rest on one or two of them.

<!-- END SOURCE: personAnalytics.normalize.caption.few/.decade -->

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.shareNote(_:byDecade:leavesOutShares:) | lines: 78–81 | keys: personAnalytics.normalize.caption.none.decade, personAnalytics.normalize.caption.none | shared: iOS+macOS (single edit point) -->

**By year:** A year with fewer than 15 such documents has no share.

**By decade:** A decade with fewer than 15 such documents has no share.

<!-- END SOURCE: personAnalytics.normalize.caption.none/.decade -->

#### Empty state — No Shares for These Years, or for These Decades

*(New with L206; your answers 960 and 961. It stands where the chart would, when everyone chosen is named only in years, or decades, with too few documents for a share.)*

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.noShares(byDecade:) | lines: 93–100 | keys: personAnalytics.comparison.noShares.title.decade, personAnalytics.comparison.noShares.detail.decade, personAnalytics.comparison.noShares.title, personAnalytics.comparison.noShares.detail | shared: iOS+macOS (single edit point) -->

**Title, by year:** No Shares for These Years

**Text, by year:** The people you chose are named only in years with fewer than 15 dated documents in volumes whose editors tagged people. Choose Raw count to see how many documents name them.

**Title, by decade:** No Shares for These Decades

**Text, by decade:** The people you chose are named only in decades with fewer than 15 dated documents in volumes whose editors tagged people. Choose Raw count to see how many documents name them.

<!-- END SOURCE: personAnalytics.comparison.noShares.title/.detail/.decade -->

#### Under the charts by decade, when the years chosen start or end partway through one

*(New with L176, your answer 838.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsCopy.swift | PersonAnalyticsCopy.wholeDecadesNote(outside:) | lines: 108–109 | key: personAnalytics.wholeDecades | shared: iOS+macOS (single edit point) -->

By decade, this chart counts whole decades, so it includes years outside %@. *(e.g. “… includes years outside 1953–1961.”)* *(Also under the three charts by decade of About the Series, your answer 866.)*

<!-- END SOURCE: personAnalytics.wholeDecades -->

#### Tooltip — Show charts of people over time, or a network of…
<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.toolbarContent | lines: 1564–1565 | key: personAnalytics.mode.help -->

Show charts of people over time, or a network of people named in the same documents.

<!-- END SOURCE: personAnalytics.mode.help -->

#### Help — Export relationship CSV

<!-- SOURCE: FRUSExplorer/Analytics/PersonAnalyticsView.swift | PersonAnalyticsView.comparisonControls | lines: 825–826 | key: personAnalytics.export.relationship.help | shared: iOS+macOS (single edit point) -->

Save the number of documents that name both people, with how they were counted.

<!-- END SOURCE: personAnalytics.export.relationship.help -->

#### Empty state — \(…) is not co-mentioned with any other indexed person.…
<!-- SOURCE: FRUSExplorer/Analytics/PersonCoMentionGraphView.swift | PersonCoMentionGraphView.body | lines: 884–885 | key: personCoMention.empty.detail -->

\(vm.focusName) is not co-mentioned with any other indexed person. Index more volumes, or pick a more frequently tagged focus person.

<!-- END SOURCE: personCoMention.empty.detail -->

#### VoiceOver hint — Selects or deselects this person. While they are selected,…
<!-- SOURCE: FRUSExplorer/Analytics/PersonCoMentionGraphView.swift | PersonCoMentionGraphView.nodeHitAreas | lines: 1128–1129 | key: personCoMention.node.hint -->

*Read by VoiceOver on a partner node in the co-mention network. It used to say “Tap to see the connection and re-center the network on this person”, but activating a node only selects it, or deselects it when it is already selected; Explore connections, in the dock or the node's menu, is what re-centers.*

Selects or deselects this person. While they are selected, the network shows how many documents they share with the focus person, and Explore connections re-centers it on them. Right-click or long-press for actions

<!-- END SOURCE: personCoMention.node.hint -->

#### The same person, when the pointer rests on them

<!-- SOURCE: FRUSExplorer/Analytics/PersonCoMentionGraphView.swift | PersonCoMentionGraphView.nodeHitAreas | lines: 1090–1091 | key: personCoMention.node.help | shared: iOS+macOS (single edit point) -->

Click to see how many documents name both people. Right-click for more.

<!-- END SOURCE: personCoMention.node.help -->

#### These are the 24 people who share the most documents with…
<!-- SOURCE: FRUSCoreKit/Analytics/PersonCoMentionNetwork.swift | PersonCoMentionNetwork.capDisclosure | lines: 166–169 | keys: personCoMention.cap.disclosed.one, personCoMention.cap.disclosed.many -->

*Shown only when the cap bites, so it always says 24. The app asks for one person past the 24 it draws, so it can say that there are more, but not how many.*

**One:** This is the person who shares the most documents with the focus person. There are more. A thicker line means more documents that name both people.

**More:** These are the %@ people who share the most documents with the focus person. There are more. A thicker line means more documents that name both people.

<!-- END SOURCE: personCoMention.cap.disclosed.one/.many -->

#### These are all \(…) people who share a document with the…
<!-- SOURCE: FRUSExplorer/Analytics/PersonCoMentionGraphView.swift | PersonCoMentionGraphView.legendBar | lines: 1267–1270 | keys: personCoMention.cap.all.one, personCoMention.cap.all.many -->

**One:** One person shares a document with the focus person. A thicker line means more documents that name both people.

**More:** These are all %@ people who share a document with the focus person. A thicker line means more documents that name both people.

<!-- END SOURCE: personCoMention.cap.all.one/.many -->

#### What do the numbers mean? Multi-word handling, phrases…
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | FeatureInfoButton.corpusAnalytics | lines: 311–312 | key: analytics.info.help -->

What do the numbers mean? Multi-word handling, phrases, stemming, and how dates are determined.

<!-- END SOURCE: analytics.info.help -->

### 18.6 The semantic map

*The map's own screen text that §13 does not carry: the frame-sequence film's specification line, the slice-position caveat, the empty lasso and nearest-neighbor states, and the VoiceOver summary of the whole map.*

#### \(…) frames: one volume added per frame in PUBLICATION…
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapFrameSequence.swift | SemanticMapFrameSequence.provenanceText | lines: 262–263 | key: semanticMap.frames.spec -->

\(frameCount.formatted()) frames: one volume added per frame in PUBLICATION order — the record as it was released, not as it was lived — plus a closing unscoped frame. Out-of-scope documents are ghosted, never removed.

<!-- END SOURCE: semanticMap.frames.spec -->

#### Everything you drew around is outside the current scope. Widen…
<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.lassoCard | lines: 3774–3778 | key: semanticMap.lasso.emptyInScope.detail -->

Everything you drew around is outside the current scope. Widen the scope, or draw around the colored documents.

<!-- END SOURCE: semanticMap.lasso.emptyInScope.detail -->

#### Where a corpus drawn on the map came from
*Saved with a working corpus made from a region or a lasso while the map shows a scope, and shown in Settings → Working Corpora, in Browse, in Search’s filters and in the research export. With everything on the map it is “Semantic map selection” alone. `%@` says what the map was showing in the words its exported figures use (`semanticMap.plate.scope.…`), such as tagged “Berlin crisis” or in the 27 volumes of “1961-63”. Until row L169 (your answer 738) it read “Semantic map selection, scoped to” and the name, so a tag, a collection, a saved search and a working corpus of one name read alike. A corpus already saved keeps its line.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapCapture.swift | SemanticMapCapture.sourceDescription(scope:locale:) | lines: 169–170 | key: semanticMap.lasso.source.documents %@ -->

Semantic map selection from the documents %@

<!-- END SOURCE: semanticMap.lasso.source.documents %@ -->

#### Semantic map: %1$lld regions covering %2$lld documents.…

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: L110 (#2086) split the region list’s
> header into the strings below, each count through `CountCopy`, and its last sentence is the map’s or, on a
> slice, the slice’s own. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.accessibilitySummary | key: semanticMap.a11y.summary %lld %lld %lld -->

Semantic map: %1$lld regions covering %2$lld documents. %3$lld more sit between regions and are not listed. Position shows similarity, not time — distances between far-apart regions are not meaningful.

<!-- END SOURCE: semanticMap.a11y.summary %lld %lld %lld -->

#### Semantic map: \(regionCount) covering…

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

*The region list’s header, as VoiceOver reads it: this sentence, then how many more documents sit between regions, then what a position means on the map or on a slice. `\(regionCount)` is the region count below (“1 region”, “140 regions”), and the second placeholder the documents those regions cover (“1 document”, “12,067 documents”).*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4615–4616 | key: semanticMap.a11y.summary.counts -->

Semantic map: \(regionCount) covering \(CountCopy.documents(covered)).

<!-- END SOURCE: semanticMap.a11y.summary.counts -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4613–4613 | key: semanticMap.a11y.summary.regions.one -->

%@ region

<!-- END SOURCE: semanticMap.a11y.summary.regions.one -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4614–4614 | key: semanticMap.a11y.summary.regions.many -->

%@ regions

<!-- END SOURCE: semanticMap.a11y.summary.regions.many -->

#### Not listed: %@ documents that sit between…

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4619–4620 | key: semanticMap.a11y.summary.between.one -->

Not listed: %@ document that sits between regions.

<!-- END SOURCE: semanticMap.a11y.summary.between.one -->

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4621–4622 | key: semanticMap.a11y.summary.between.many -->

Not listed: %@ documents that sit between regions.

<!-- END SOURCE: semanticMap.a11y.summary.between.many -->

#### On this slice, by the documents’ dates

*Interpolated at runtime — keep every `\(…)` placeholder exactly as written.*

*What VoiceOver says of a slice (row L179). `\(ends.from)` and `\(ends.to)` are the slice’s two volumes, and `\(first)` and `\(last)` the years its dates run from and to. What the strip holds follows it (`semanticMap.plate.slice.strip %@`).*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4627–4628 | key: semanticMap.a11y.summary.position.slice.dates -->

On this slice, left to right is how far each document leans from \(SemanticMapExport.closed(ends.from)) toward \(ends.to). Up and down is each document’s date, from \(first) to \(last), with later dates higher.

<!-- END SOURCE: semanticMap.a11y.summary.position.slice.dates -->

#### On this slice, left to right is how far each document…

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

*Said on a slice in place of the sentence above (#2086). `\(ends.from)` and `\(ends.to)` are the slice’s two volumes, as the caveat under the slice names them. Its first sentence is that caveat’s, after “On this slice,” (`semanticMap.caveat.slice.position.nobits.v2 %@ %@`), and its second the caveat’s last (`semanticMap.caveat.slice.vertical.v2`). Since row L179 only where the app can't read the documents' dates.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift | SemanticMapSpikeView.spokenSummary(regions:covered:between:slice:scale:locale:) | lines: 4632–4633 | key: semanticMap.a11y.summary.position.slice -->

On this slice, left to right is how far each document leans from \(SemanticMapExport.closed(ends.from)) toward \(ends.to). Up and down is the middle year each document’s volume covers, with later years higher, not the document’s own date.

<!-- END SOURCE: semanticMap.a11y.summary.position.slice -->
