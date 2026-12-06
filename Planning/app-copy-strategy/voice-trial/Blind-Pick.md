# The voice trial: the blind pick (row Copy-2a)

For each pair, which would you rather a reader met? Mark A, B or neither, and a word on why if one comes. The pairs are the review file's items in a shuffled order, with no tags or figures, and either text may be the app's. The answers are in `Answer-Key.md`: read it after you pick.

Seed 20261205, Python's `random.Random`: the order is a shuffle of the items, and each item's sides are drawn after it, one draw per item in that order.

## Pair 1

*The semantic map, after you draw a lasso around documents that all lie outside the scope you chose.*

**A**

> Nothing in scope here
>
> Everything you drew around is outside the current scope. Widen the scope, or draw around the colored documents.

**B**

> Nothing in scope here
>
> Everything you enclosed is outside the current scope. Widen the scope, or draw around the coloured documents.

Your pick: A / B / neither

## Pair 2

*A paragraph of the plate printed under the series' chronology when you export its figure, here over the whole series. It is the export's text exactly: `Docs/EditableContent/Proofs/series-chronology.md`, §1.*

**A**

> Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

**B**

> Dating: each document is drawn on the day the editors dated it, as FRUS Explorer reads their date range. A document is drawn only if that range is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.

Your pick: A / B / neither

## Pair 3

*A volume's page in Browse, in place of a section's list of documents, when the app cannot read the list.*

**A**

> FRUS Explorer could not read this section from its search index. Retry below; if it keeps failing, index this volume again.

**B**

> The app couldn’t read this section from its search index. Retry below; if that keeps failing, index this volume again.

Your pick: A / B / neither

## Pair 4

*Settings ▸ Export Research Data, under the switch that adds the appendix of your searches.*

**A**

> Every search you ran, in a Markdown table and a CSV. Each row gives the scope the search ran under and how many volumes were indexed at the time. Counts that hit the app’s row ceiling appear as “at least N”, so a partial result is never printed as a total.

**B**

> Every search you ran, in a Markdown table and a CSV. Each row lists the scope the search ran under and how many volumes were indexed at the time. A search that reached the app’s limit of 7,500 counted documents shows its count as “at least 7,500”, so a partial count is never printed as a total.

Your pick: A / B / neither

## Pair 5

*A smart collection's list of documents in the collection editor, which stays empty until you export.*

**A**

> This is a smart collection. Its documents are resolved from the linked saved search when you export — use Export in Actions below.

**B**

> This is a smart collection: when you export, the app runs its saved search, and the results become its documents. Use Export in Actions below.

Your pick: A / B / neither

## Pair 6

*The method block at the head of an Archival Analytics CSV, and on the ranking's plate.*

**A**

> Grain: central-file rows are one unit deep. A decimal file number (763.72) stands for itself; subject-numeric designators are grouped to their category and number (POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27), or to their category alone when they have no number (POL US-USSR counts under POL). A grouped row’s own leaves, with their counts, are listed under the chart in the app. A volume citing two designators in one group counts once for the group.

**B**

> Grain: the chart groups central files one level deep. A decimal file number, such as 763.72, counts as itself. A subject-numeric file counts under its category and number, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. A file with no number counts under its category alone, so POL US-USSR counts under POL. FRUS Explorer lists the files in each group, with their counts, under the chart. A volume that cites two files in one group counts once for that group.

Your pick: A / B / neither

## Pair 7

*Reviewing a volume after its update, beside a document you had marked up that the new volume no longer holds.*

**A**

> This document is no longer in the volume: the Office of the Historian’s correction removed it, or the app reads the volume differently now and no longer finds it. Everything you attached to the document stays until you remove it.

**B**

> This document is no longer in the volume — either a volume update removed it, or a change to how the app reads the volume no longer finds it. Everything you attached to it is kept until you remove it.

Your pick: A / B / neither

## Pair 8

*The ranking line at the head of the Word Cloud's CSV when you export it with Distinctive chosen.*

**A**

> Ranked by keyness (log-likelihood) against the bundled FRUS corpus reference

**B**

> Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series.

Your pick: A / B / neither

## Pair 9

*Settings ▸ Semantic Match Feedback, the section "About this experiment", read before you give verdicts on related documents.*

**A**

> About this experiment
>
> The “Semantically similar (experimental)” axis in Related Documents finds documents by an AI model’s scoring of the meaning of their language rather than by citations or archival provenance. It contributes to every Related Documents list unless you lower its weight there. It is still experimental: how well it works on nineteenth-century material is not established, which is what the verdicts below are for.
>
> What we do not know is how good it is before 1900. The automatic check we can run relies on the editors’ cross-references, and that citation style only becomes common after 1945 — so it reaches barely 500 early documents out of the whole corpus. Nineteenth-century volumes are exactly where this axis is meant to help most, and exactly where nothing has measured it.

**B**

> About the “Semantically similar” axis
>
> The “Semantically similar (experimental)” axis in Related Documents finds documents whose language an AI model scores as close in meaning, rather than by citations or archival provenance. It contributes to every Related Documents list unless you lower its weight there. It’s still experimental: no one has measured how well it works on nineteenth-century material, and that’s what your verdicts below are for.
>
> The app’s automatic check can’t answer that question. It relies on the editors’ cross-references, and that citation style became common only after 1945, so the check reaches barely 500 early documents in the whole series. Nineteenth-century volumes are where the axis should help most, and where nothing has measured it yet.

Your pick: A / B / neither

## Pair 10

*The first screen the app shows on a new device, before anything is downloaded.*

**A**

> Welcome to FRUS Explorer
>
> The official documentary record of U.S. foreign policy since 1861 — searchable and enriched, on your device.

**B**

> Welcome to FRUS Explorer
>
> The official documentary record of U.S. foreign policy since 1861, searchable and enriched on your device.

Your pick: A / B / neither

## Pair 11

*Under the formatted citation, when you cite a document from a volume you added to the app yourself rather than downloading it from the catalog.*

**A**

> You added this volume from a file; it wasn’t downloaded from the published catalog. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.

**B**

> This volume was side-loaded, not downloaded from the published catalogue. The app cannot confirm it is published, so no history.state.gov link is included — check the citation before using it.

Your pick: A / B / neither

## Pair 12

*An Archives Visit's packet, in the advance inquiry drafted to the Lyndon B. Johnson Presidential Library, under "Before you write:", which is addressed to you and not to the library. The packet prints it for every presidential library, since the app confirms no library's address or email.*

**A**

> FRUS Explorer has no confirmed postal address or reference email for the Lyndon B. Johnson Presidential Library, so this draft has no recipient yet. Find the current contact on the library’s own pages, linked below, before you send it.

**B**

> This app holds no confirmed postal address or reference email for Lyndon B. Johnson Presidential Library, so this draft has no recipient yet — find the current contact on its own pages below before you send it.

Your pick: A / B / neither

## Pair 13

*The Word Cloud's information popover, under "The numbers", when the cloud ranks by Distinctive.*

**A**

> Each row carries two numbers, and they answer different questions. The score on the right is log-likelihood (G²). It measures how strong the evidence is that the difference is real, and the list is ranked on it. “38× more often here” is the effect size: how much more often the word is used here than across the corpus, per word of text. G² grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” occurs too rarely across the corpus to be counted in the reference, so its multiple is an upper bound.

**B**

> Each row shows two numbers, and they answer different questions. The score on the right, log-likelihood (G²), measures how strong the evidence is that the difference is real, and the list is ranked by it. “38× more often here” is the effect size: how much more often the word is used here than across the whole series, per word of text. The score grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” is too rare across the series to be counted in the reference, so its multiple is an upper bound.

Your pick: A / B / neither

## Pair 14

*Settings, under a corrected volume the app is fetching, when the download fails. One line shows at a time, by its cause; the fourth and fifth end with the system's own description of the error, here two that iOS gives.*

**A**

> The download failed: no connection.
>
> The download failed: it timed out.
>
> The download failed: GitHub did not send the volume.
>
> The download failed: The network connection was lost.
>
> The volume downloaded, and indexing it failed: The file couldn’t be opened.
>
> This volume has no published copy to download.

**B**

> The download failed because this device isn’t connected to the internet.
>
> The download took too long, so the app stopped it. Try again on a steadier connection.
>
> The download failed because GitHub didn’t send the volume.
>
> The download failed: The network connection was lost.
>
> The volume downloaded, but the app couldn’t index it: The file couldn’t be opened.
>
> This volume has no published copy to download.

Your pick: A / B / neither

## Pair 15

*Add Documents, browsing a volume that has downloaded but has not been indexed.*

**A**

> This volume is downloaded but not yet indexed. Indexing usually starts right after a download; give it a moment, or check Settings if it doesn’t.

**B**

> This volume is downloaded but not yet indexed. Indexing normally starts right after download — give it a moment, or check Settings if it doesn’t.

Your pick: A / B / neither

## Pair 16

*The method appendix of your searches (Settings ▸ Export Research Data), in its Markdown table's notes, when one search counted as many documents as the app counts.*

**A**

> One search hit the app’s row ceiling. Its count is shown as “at least N” and is a floor, not a total — do not sum it with the others.

**B**

> One search reached the most documents FRUS Explorer counts for a search, 7,500. Its count is shown as “at least 7,500”: a lower bound, not a total, so do not add it to the other counts.

Your pick: A / B / neither

## Pair 17

*The note about this collection, printed in its PDF, Word and HTML exports, when you rename one of the labels the export prints. Here the compiler called the headnote "Introduction".*

**A**

> One label uses the collection author’s own word in place of the app’s default: _Introduction_ for Headnote.

**B**

> One label uses the collection author’s own word in place of FRUS Explorer’s default: _Introduction_ for Headnote.

Your pick: A / B / neither

## Pair 18

*The method block at the head of a Person Analytics CSV, and on the figure's plate.*

**A**

> Identity: mentions are grouped by the app’s person authority, so spelling variants and name forms for one individual merge into a single identity. The person id column is that grouped identity.

**B**

> Identity: FRUS Explorer groups mentions by its own list of the people the volumes name, so different spellings and forms of one person’s name count as one person. The person id column identifies that person.

Your pick: A / B / neither

## Pair 19

*The line above Meaning search's results, searching the whole series.*

**A**

> Meaning search (experimental): ranked by what your question means, across the whole series — your exact words may not appear. Front matter and chapter headings are not reachable this way.

**B**

> Meaning search (experimental): results are ranked by what your question means, across the whole series, so your exact words may not appear. Meaning search can’t reach front matter or chapter headings.

Your pick: A / B / neither

## Pair 20

*Search ▸ Collocates, when no word near your matches reaches the minimum count, here 3.*

**A**

> No word appears at least 3 times near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read.

**B**

> No word appears at least 3 times near your matches. A word used once or twice can top a ranking while telling you nothing about the documents, so nothing is ranked. Widen the window or run a broader search to give this more text to read.

Your pick: A / B / neither

## Pair 21

*Browse ▸ Annotations, which explains the editors' aids a volume prints and where the app shows them. The two lines are one paragraph on screen.*

**A**

> Besides its documents, a volume prints front and back matter to help you use it: a preface; lists of sources, abbreviations, and persons; and an index. A volume's page lists them under Front Matter and Back Matter, and you can open each one.

**B**

> Besides its documents, a volume prints front and back matter to help readers use it: a preface, lists of sources, abbreviations and persons, an index. A volume's page lists them under Front Matter and Back Matter, and the reader opens each one.

Your pick: A / B / neither

## Pair 22

*Settings ▸ Volumes & Storage, under the button that compacts the index.*

**A**

> Rewrites the search index to return its unused space to your device. You can’t search while it runs, which usually takes a few seconds, longer on a large library. Nothing you’ve written changes.

**B**

> Rewrites the index to give the free space back. Searching is unavailable while it runs — usually a few seconds, longer on a large library. Nothing you have written is affected.

Your pick: A / B / neither

## Pair 23

*Settings ▸ Research Sessions, under the switch that records your research history.*

**A**

> Despite its name, this switch covers everything the app can track about your work: the documents you open, the text of the searches you run, and the collections you export. The app keeps one record of each. The History screen, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes without activity. The records stay on this device, and in your private iCloud database if iCloud sync is on. When you turn the switch off, the recording stops, and those screens and cards empty over time; that’s the switch working, not a fault. Anything recorded before you turned it off stays until you delete it.

**B**

> Despite the name, this switch covers everything the app can track about your work. That means the documents you open, the text of the searches you run, and the collections you export. The app keeps one record of each. The History screen, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes of inactivity. The records stay on this device, and in your private iCloud database if iCloud sync is on. Turn the switch off and all of that recording stops. Those surfaces will thin out and eventually empty. That is the switch working, not a fault. Anything recorded before you turned it off stays until you delete it.

Your pick: A / B / neither

## Pair 24

*Search, when a keyword search finds nothing and the search model is not yet on the device.*

**A**

> Keyword search found nothing, but the app can also search by meaning: an AI model reads what your question means, so it can find documents that never use your words. The model is a one-time 310 MB download and runs entirely on this device.

**B**

> Keyword search found nothing, but the app can also search by what an AI model detects your question to mean — including questions whose words never appear in the documents. This needs a one-time 310 MB model download that runs entirely on this device.

Your pick: A / B / neither

## Pair 25

*Opening a document from a link, a note or a collection when its volume, here `frus1961-63v05`, has not been downloaded.*

**A**

> This document is in FRUS, 1961–1963, vol. V, Soviet Union, which isn’t on this device. Download that volume from the Browse tab to read the document.

**B**

> This document is in frus1961-63v05, which is not on this device. Download the volume from the Browse tab to read it.

Your pick: A / B / neither

## Pair 26

*On the Mac, the help tag that appears when the pointer rests on Browse's All Volumes tile.*

**A**

> One catalogue of every volume — search it, or arrange it by title, publication year, era, or length

**B**

> One catalog of every volume: search it, or arrange it by title, publication year, era, or length.

Your pick: A / B / neither

## Pair 27

*Printed under the map when you export its figure (an image or a PDF), here with the map scoped to a working corpus, "Berlin and the Soviet Union, 1961–1963", of three volumes. It is the export's text exactly: `Docs/EditableContent/Proofs/semantic-map.md`, §2.*

**A**

> Semantic map
>
> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> Corpus: the map is a bundled artifact covering all 314616 documents in the published series, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 963 of those documents; every count in this export is taken inside that scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
>
> How to read position: the projection preserves local similarity, so documents near each other are alike. Distances between far-apart regions are not meaningful, and neither is direction — there is no axis, no scale and no origin.
>
> This surface is experimental. The regions are detected by an AI model and a clustering algorithm, not by an editor, and their names are the most distinctive words in a sample of each region’s documents — not subject headings.
>
> Coverage: 140 regions cover 226557 documents. The other 88059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
>
> Method: PCA-50 -> UMAP-2 (cosine) from 256 dimensions (neighbors 15), clustered with HDBSCAN(min_cluster_size=250) over the 2-D embedding. Labels: c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered).
>
> Artifact: generated 2026-10-15, provenance 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101. The layout is pinned to a fixed seed, so the same artifact always draws the same map.
>
> Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
>
> The map artifact stores positions and region membership only — no document titles and no dates — so an export from it can name regions and counts, and cannot name a document.
>
> Color separates neighboring regions rather than naming them; the names are on the map.
>
> Frame: rendered at 1144 × 900 points, centered on grid (-16131, -5132) — 46230 × 36370 grid units in view. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.
>
> Region names shown: 4 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.
>
> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.
>
> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.
>
> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.
>
> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

**B**

> Semantic map
>
> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> Corpus: the map comes with FRUS Explorer and places all 314,616 documents in the published series, whether or not you have downloaded their volumes. You can open a document from the map only if its volume is indexed on this device, and 3 volumes are. This export covers your working corpus, 963 documents in those 3 volumes, and every count in it is taken inside that corpus.
>
> How to read position: documents near each other on the map discuss similar things. Distances between far-apart regions mean nothing, and neither does direction; the map has no axes, no scale, and no origin.
>
> The semantic map is experimental. An AI model and a clustering algorithm detected its regions, not an editor. Each region's name is the most distinctive words in a sample of its documents, not a subject heading.
>
> Coverage: 140 regions hold 226,557 documents. The other 88,059 documents sit between regions and belong to none, so the regions table does not list them, and the map draws them without a region name.
>
> Method: an AI model turns each document's text into 256 numbers, which PCA and UMAP reduce to two (cosine distance, 15 neighbors). HDBSCAN groups dense areas of at least 250 documents into regions, and c-TF-IDF names each one from up to 300 of its documents: 41,670 in all.
>
> Data file: made on October 15, 2026, and identified by the fingerprint in the CSV. Its layout uses a fixed starting point for its random choices, so the same data file always draws the same map.
>
> Color lens: Regions, as you chose when you made this export. A lens changes only the points' colors, never where they sit.
>
> The map's data file holds only each document's position and region, with no titles or dates, so this export can name regions and count documents but cannot name a document.
>
> Color separates neighboring regions rather than naming them; the names are on the map.
>
> Frame: drawn at 1,144 × 900 points and centered on (−16,131, −5,132) in the data file's own grid, with 46,230 × 36,370 grid units in view. FRUS Explorer records these coordinates so this exact view can be restored; they are not a measurement.
>
> Region names shown: 4 of 140, chosen to fit this plate. FRUS Explorer's window has a different shape, and the same rule may name other regions there. A region named here can be unnamed on screen, and the reverse.
>
> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was drawn from printed prose, FRUS Explorer did the reading.
>
> Computed by FRUS Explorer rather than read from a source: an AI model or a scoring rule stands between the volumes and this figure. Cite it as FRUS Explorer's output, not the record's.
>
> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.
>
> You can export this figure's numbers from FRUS Explorer as a CSV, with the full method statement.

Your pick: A / B / neither
