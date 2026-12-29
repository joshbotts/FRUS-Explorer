# The series maps: the whole series' chronology and cross-references, drawn outside the app

Two pictures of the whole series in the semantic map's look, made on the owner's word of
2026-11-29 for the website tour, slides and other marketing. They are drawn here, not by the app.
Each run writes six images and `figures.json` to `Planning/series-maps/`, the copies of record,
and they are committed together.

- **`frus-chronology`** places every document dated to a single day on that day, one pixel per
  day and one row per decade. A column's height counts the day's documents on a square-root
  scale, stacked in the semantic map's region colours. Each row labels its densest month and marks
  its busiest day.
- **`frus-cross-references`** draws every link from one printed document to another: a
  cross-reference in a footnote, an editorial note or the text. The largest connected web sits in
  the centre. The smaller groups sit in a band at the angle of their dates, the smaller the group
  the nearer the rim. Documents with no link run around the rim, clockwise by date from 1860.
- **`frus-cross-references-linked`** is the same graph without the rim, laid out on its own for
  standalone use: the web and the band grow into the space the rim used, so its positions are not
  the full map's.

Each comes as a 3840 × 2160 master and a 1920 × 1080 copy for slides. At 3840 pixels a decade's
row gives each day its own pixel.

```bash
python3 -m venv .cache/series-maps-venv                    # once: Python 3.9, as on the owner's Macs
.cache/series-maps-venv/bin/python -m pip install -r tools/series-maps/requirements.txt
CORPUS_COMMIT=$(git -C ~/Development/frus rev-parse HEAD) \
  .cache/series-maps-venv/bin/python tools/series-maps/build_series_maps.py
```

| | |
|---|---|
| in | the corpus at `VOLUMES_DIR` (default `~/Development/frus/volumes`); from `FRUSExplorer/Resources/`, `manifest.json`, `semantic-map.bin` with `semantic-map-index.json` and `semantic-vectors-index.json`, `resolved-edge-index.json`, and the app icon |
| out | `Planning/series-maps/` (`OUT_DIR`): each image as `-3840x2160.png` and `-1920x1080.png` (JPEGs too with `JPEG=1`), and `figures.json`, every figure the images print with what made them |
| env | `CORPUS_COMMIT` (required, no default), `GENERATED_DATE` (default today), `ONLY` (`chronology`, `cross-references`, `linked`), `WORK_DIR` (default `.cache/series-maps`), `FONT_DIR`, `WORKERS` (default 2) |
| needs | Python 3.9 with `requirements.txt`'s five packages (the resolved set is in `requirements-lock.txt`), and Inter 4's static fonts: unzip Inter's release from github.com/rsms/inter and point `FONT_DIR` at its `extras/otf` folder |

**A run takes about two minutes.** 138 s from nothing, on a two-core Linux machine with
Python 3.9.25: 30 s to read the corpus, about a minute for the central web's DrL layout, and the
rest to draw the three images. With the layout cached in `WORK_DIR` it took 78 s. The layout is cached under a
digest of the web's own links, so a changed web is laid out again. A run with the layout cached and
one from nothing wrote the same seven files byte for byte (2026-11-29). DrL is seeded, and the
groups' layouts are seeded again after it, so the cache cannot change what they draw.

## What a run writes for the app

Since #2119 (row L76) the app draws the same two pictures beside the semantic map, on an iPad and
the Mac, for any scope the map takes. It cannot compute them: it knows a document's date, and its
links inside a volume, only for volumes the device has indexed, and it has no DrL. So a run also
writes, after the images, what the app needs, in the semantic map's row order (the segments of
`semantic-vectors-index.json`), to `WORK_DIR/data/`:

| file | what | bytes at corpus `216cdb76` |
|---|---|---|
| `dates.i32` | each row's first and last day, the earlier first, as days since 1970-01-01 on the proleptic Gregorian calendar, `-2**31` for none | 2,516,928 |
| `links.u32` | each link as its citing row, its cited row and its kind (0 a footnote, 1 an editorial note or the text) | 1,760,388 |
| `positions.f64` | each row's place in the cross-reference image's layout, in its pixels | 5,033,856 |
| `series-data.json` | the counts and the files' SHA-256, written last, so a run cut short leaves none | |

Then `SeriesMapsGenerator` packs them into four bundled files, with
`FRUSExplorer/Resources/` (`RESOURCES_DIR`) as it stands:

```bash
SERIES_MAPS_DATA=.cache/series-maps/data swift run -c release SeriesMapsGenerator
```

| file | layout | bytes |
|---|---|---|
| `series-dates.bin` | `FRSD`: two `Int32` a row, the first and last day | 2,516,992 |
| `series-links.bin` | `FRSL`: two `UInt32` a link, the citing and the cited row, the footnotes first, each block in row order | 1,173,656 |
| `series-layout.bin` | `FRSG`: two `Int16` a row, the place in the semantic map's grid of ±30,000, the rim's outer edge at 30,000 and y growing up | 1,258,528 |
| `series-maps-index.json` | the counts, the files' lengths and SHA-256, and the map they were made for | about 3 KB |

Each binary has the map's 64-byte header: its magic, version, rows, records, one detail (the
footnotes; the grid's extent) and the SHA-256 of the rows' keys, `volume\tdocument\n` a row in row
order. **The packer refuses** data in another row order or made for another map (the map's
`layoutIdentity`), a file whose length or SHA-256 is not the one `series-data.json` records, a day
range dated at one end only or backwards, a link to a row past the rows, a document citing itself, a
pair listed twice, and any count it makes that is not the tool's. The app refuses the set as the map
refuses itself: a file made for another map is treated as absent, and the views say so. **The six
images, `figures.json` and the four bundled files are the output of one run, and are committed
together**: a layout drawn again by DrL on another machine is not the one the images show.

## When to run it, and what it refuses

Run it after a release has relaid the map and regenerated the edge index: the release runbook's
step 12a (`Planning/New-Volume-Release-Plan.md` §10). **It refuses to draw (`NOT DRAWN`) when the
bundled artifacts were not made from the corpus it reads,** because the colours and half the links
would then be another corpus's:

- `semantic-map.bin` must place exactly the corpus's documents, every one matched by id.
- `resolved-edge-index.json`'s `coverage` must count what this run counts: `referencesScanned`,
  `referencesInsideDocuments`, `documentEdges` and `sameVolumeEdges`.

It also refuses without `CORPUS_COMMIT`, when a manifest volume is missing from `VOLUMES_DIR`,
and before the corpus is read when an Inter weight is missing.

**Two tables are written by hand, and a release can outgrow them.** The run checks both and prints
a `REVIEW:` line for each thing to read (they are also in `figures.json`'s `warnings`):

- **`SUBJECTS`** in `maps_chronology.py` gives a decade's densest month a short subject from its
  volumes' titles, such as "Potsdam Conference". A subject is drawn only while one of its volumes
  leads the month, and reads "led by" unless they print at least half of it. A month with no entry
  is drawn without one, and the run says so. `None` records a month read and left without one.
- **The names** are the app's own: `SeriesDocumentNames.table`, in
  `FRUSCoreKit/Semantic/SeriesDocumentNames.swift`, which `maps_names.py` reads (row L189; it was
  `HUBS`, ten lines of `maps_graph.py`, until then). It gives 564 documents the name historians use,
  each with the start of the heading it must still carry. The image names the ten most cited, as the
  app's graph does. The run refuses when any named document is gone or its heading changed, since
  the app would call another document by that name. It reports one of the ten that has no name, and
  draws it without a label: give it a name in the table, by the rule in the table's own notes.

**A document dated backwards is reported too.** #1326's rule takes each end of a range from its
own `<date>`, so a start moved to the editors' day can pass an end left on the attribute's −05:00
day. Where the two ends are one moment, the document has one day, the start's. The app's index has
read it so since version 78 (#2071, the owner's answer 212), and this port since 2026-12-13 (#2256).
A range between two moments could still end before it starts. The app's index would keep it as it is;
the run counts it as its two days in order, a span, since `SeriesMapsGenerator` refuses a backwards
range, and prints a `REVIEW:` line. There is none at `216cdb76` or at `e971439b`. The one the tool
reported until #2256 was `frus1981-88v13` d322, whose ends are one moment: it was dated 1982-06-04 to
1982-06-03, and is now dated June 4.

## How it agrees with the app

`maps_corpus.py` ports the app's rules rather than inventing its own:

- **Documents.** `DocumentIdInventory`: every `div` whose `type` is `document`, with an `xml:id`.
- **References.** `RefHarvester` and `CrossRefGrammar.resolveDestination`: every `<ref target>`
  inside a document, read as the footnote's when a `<note>` holds it.
- **Dates.** `IndexingPipeline.extractDateRange`, with #1326's same-instant rule, #2257's, that a
  date given with no time takes its day from its own bound where the bound names the same instant,
  and #2071's, that two ends at one moment are one day. Compared on 2026-12-19 with a full index at
  version 79, all 314,616 documents have the index's two days. Before #2256, all but d322 did.

At corpora `216cdb76` and `e971439b` the port reproduces the app's own counts exactly. It finds
314,616 documents and 2,714,106 references, 181,907 of them inside documents. Of those, 77,898 cite
a document and 69,261 stay in their volume. Three departures:

- **A page of the same volume** cites the document that begins on it, else the first printed on
  it (#1503). The app's tie-break by what the footnote names (#1509) is not ported, so a page that
  several documents begin on goes to the first; in the app's measurement that moves about 2,200 of
  55,000 such references. This run resolved 54,870 and left 179.
- **A page of another volume** is not resolved here. Those pairs come from
  `resolved-edge-index.json`, which the app resolved itself.
- **A range between two moments that ends before it starts** is put in order (above), where the
  app's index keeps it as it is. No document has one at `e971439b`.

A link is one source and one target, however often the source cites it, and a self-citation (a
reference to a footnote in the same document) is no link.

## What the images carry

`Planning/Visual-Marketing-Plan.md` §5 makes the caveats travel in the pixels, so each image
prints the app's own sentences, cut where they would claim more than the image draws:

- **The attribution.** `AnalyticsProvenance.plateAttribution`.
- **The independence line.** The first two sentences of About's Department of State disclaimer.
- **The experimental line.** The semantic map's experimental caveat, without its clause on region
  names, since no region is named here.
- **A stamp.** The corpus commit, the map artifact's date and the date drawn.

The graph adds what the provenance flow plate is held to: how many of its links are footnotes, and
that they chart the editors' annotation practice rather than a relation between the documents.

## Figures at corpus `e971439b` (drawn 2026-12-19, at index version 79)

- **Chronology.**
  - 303,056 documents dated to a single day, from 1860 to 20 November 1991.
  - Not drawn: 11,140 dated only to a span of days, months or years, and 420 dated before 1860.
  - The busiest days are 21 and 25 July 1945, at Potsdam, with 81 documents each.
- **Cross-references.**
  - 146,699 links: 112,325 within a volume and 34,374 between volumes.
  - 139,285 of the links are footnotes; 7,414 are in an editorial note or other text.
  - 122,545 documents have a link. 70,720 of them are in the central web, and 51,825 are in
    16,325 smaller groups.
  - 192,071 documents, 61%, have none.
  - The most cited is the Atlantic Charter, cited by 161 documents.

`figures.json` has every figure an image prints, decade by decade and hub by hub.

## Choices made along the way

- **A fainter layer for documents dated to a span was planned and dropped.** They are 3.5% of the
  series, a faint layer of them could not be seen, and the footer counts them instead.
- **The heights are on a square-root scale.** On a linear one the median day, five documents, was
  three pixels tall at slide size, and the decades before 1910 were a flat line.
- **The web is turned to the clock.** The central web's layout is turned, and mirrored where that
  fits better, so its eras run clockwise as the rim's do. The fit is loose (0.41 on a 0-to-1
  circular measure), and only the rim and the band are placed by date.
