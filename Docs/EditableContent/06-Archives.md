# EditableContent — Archives — Archival Analytics, Source Explorer, Archives Visits

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers §9, §11, §15, §18.3, §18.9, parts of §14. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 512 blocks · no ⚑ wording issues

---

## 9. Archival Analytics — Dashboard Prose

*The Archival Analytics family (`FRUSExplorer/Analytics/`): four modes — Collections, Network, Flows and Your Library — behind one mode picker, on iOS/iPadOS and in the macOS Archival Analytics window. Three of the four read bundled data and render with nothing downloaded; Your Library reads your own index. This section is new in this regeneration.*

---

### 9.1 The mode picker, and what it says when data is missing

#### Mode picker — help text

*Shown under the Mode control on both platforms.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 433–434 | key: archival.mode.help.v2 -->

Choose what to see: collections ranked by era, the network of collections that the same volumes cite, references between collections, or where your own volumes’ documents come from.

<!-- END SOURCE: archival.mode.help.v2 -->

---

#### Network mode is unavailable

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 505–506 | key: archival.network.unavailable -->

The app couldn’t read its data on archival collections. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: archival.network.unavailable -->

---

#### Flows mode is unavailable

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 530–531 | key: archival.flows.unavailable -->

The app couldn’t read its data on references between collections. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: archival.flows.unavailable -->

---

#### Document counts are unavailable, so only the volume weight is offered

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1363–1364 | key: archival.caveats.noUsageIndex -->

The app couldn’t read its document counts, so you can’t count by documents.

<!-- END SOURCE: archival.caveats.noUsageIndex -->

---

#### Unprinted pointers on the classes lens — the self-citation disclosure
<!-- #834: the class lens gained its own pointer vocabulary, so Unprinted pointers is no longer
     withheld there — but most central-file citations name the citing document's own file, so
     without this footnote a reader comparing the two lenses compares two different things. The
     shares are measured (three in five overall, three in four before 1946); do not round them
     away. -->

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | key: archival.caveats.classPointersSelfCitation -->

Most central-file citations name the file the citing document itself came from — about three in five, and closer to three in four before 1946. They are counted here, because the file was still cited, but they are not movement between archives.

<!-- END SOURCE: archival.caveats.classPointersSelfCitation -->

---

### 9.2 Collections — the ranking

#### While the archival authority loads

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 564–565 | key: archival.collections.loading -->

Loading collections…

<!-- END SOURCE: archival.collections.loading -->

---

#### Ranking caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 202–202 | key: archival.ranking.caption.v2.many %@ %@ %@ -->

The %1$@ for %2$@ draw on %3$@. *(“The 122 volumes for 1948–1960 draw on 698 collections.” %1$@ is the volumes with their noun, %2$@ the era, “1947 or earlier” for the first, and %3$@ what they reach: “698 collections”, “3,696 classes”. The next two sentences follow it. Row L176 (your answer 834).)*

<!-- END SOURCE: archival.ranking.caption.v2.many %@ %@ %@ -->

#### Ranking caption, for one volume

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 200–200 | key: archival.ranking.caption.v2.one %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The %1$@ for %2$@ draws on %3$@.

<!-- END SOURCE: archival.ranking.caption.v2.one %@ %@ %@ -->

#### Ranking caption, how a volume gets its era

*The caption’s second sentence. 74 of the 553 volumes have documents from more than one of these eras.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 208–209 | key: archival.ranking.caption.era.many | shared: iOS+macOS (single edit point) -->

Each volume counts in one era, by the middle year it covers.

<!-- END SOURCE: archival.ranking.caption.era.many -->

#### The same, for one volume

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 206–207 | key: archival.ranking.caption.era.one | shared: iOS+macOS (single edit point) -->

It counts in this era by the middle year it covers.

<!-- END SOURCE: archival.ranking.caption.era.one -->

#### Ranking caption, the colors

*The last sentence, and only when the chart ranks collections: a class’s bars are all one color.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 211–212 | key: archival.ranking.caption.colors | shared: iOS+macOS (single edit point) -->

Bars are colored by who holds the records.

<!-- END SOURCE: archival.ranking.caption.colors -->

#### The line above the chart

*“The volumes for 1948–1960 have 59,736 source notes.” The sentence on the bars follows it when the chart counts documents.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.sourceNoteLine | lines: 120–123 | keys: archival.ranking.notes.one %@ %@ %@, archival.ranking.notes.many %@ %@ | shared: iOS+macOS (single edit point) -->

**One:** The %1$@ volume for %2$@ has %3$@.

**More:** The volumes for %1$@ have %2$@.

<!-- END SOURCE: archival.ranking.notes.one %@ %@ %@/.many %@ %@ -->

#### The same, in a scope

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.sourceNoteLine | lines: 112–116 | keys: archival.ranking.notes.scoped.one %@ %@ %@ %@, archival.ranking.notes.scoped.many %@ %@ %@ | shared: iOS+macOS (single edit point) -->

**One:** In “%1$@”, the %2$@ volume for %3$@ has %4$@.

**More:** In “%1$@”, the volumes for %2$@ have %3$@. *(The app moves the comma inside the closing quotation mark.)*

<!-- END SOURCE: archival.ranking.notes.scoped.one %@ %@ %@ %@/.many %@ %@ %@ -->

#### What the bars account for

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.sourceNoteLine | lines: 128–131 | keys: archival.ranking.notes.bars.one, archival.ranking.notes.bars.many | shared: iOS+macOS (single edit point) -->

**One:** The %1$@ bar below accounts for %2$@ of them.

**More:** The %1$@ bars below account for %2$@ of them.

<!-- END SOURCE: archival.ranking.notes.bars.one/.many -->

---

#### The line under the chart, and its button

*Wherever the chart has a bar. The button opens every unit as a list, each row opening what its bar opens. Until row L169 (your answer 738) the line sent a reader to a “list below” that this screen doesn’t have, and the button appeared only when the chart was cut at twelve bars.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.drillInHint | lines: 929–930 | key: archival.ranking.drillIn.collections -->

Select a bar, or a row in the full list, to open that collection’s record.

<!-- END SOURCE: archival.ranking.drillIn.collections -->

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.drillInHint | lines: 931–932 | key: archival.ranking.drillIn.classes -->

Select a bar, or a row in the full list, to see that file number’s documents. *(When the chart ranks file numbers.)*

<!-- END SOURCE: archival.ranking.drillIn.classes -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.showAll | lines: 308–309 | keys: archival.allUnits.button.v2.one %@, archival.allUnits.button.v2.many %@ -->

**One:** Show the %@ in this era *(“Show the 1 collection in this era”.)*

**More:** Show all %@ in this era *(“Show all 698 collections in this era”, and “classes” when the chart ranks those.)*

<!-- END SOURCE: archival.allUnits.button.v2.one %@/.many %@ -->

---

#### Nothing to rank in this era

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1111–1112 | key: archival.ranking.empty -->

*In place of a chart with no bar. It names two of the page’s menus.*

There’s nothing to rank for these choices. Try another era, or change **Show** or **Count by**.

<!-- END SOURCE: archival.ranking.empty -->

---

#### Under Flows’ diagrams — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 1012–1012, 1040–1040, 1063–1063 | key: archival.caveats.measured -->

Measured here

<!-- END SOURCE: archival.caveats.measured -->

---

#### The method statement, in the info popover

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.method.title | popover item title — the heading above is this string -->

Where the figures come from

<!-- END SOURCE: archival.info.method.title -->

*Moved off the page into **About These Figures** by #838, and unchanged in substance: it is what stops the two counts, the era asymmetry and the name-clustering from being read as defects. The disclosures that change with the controls — what the Central Files filter withheld, and a failed artifact load — stayed on the page and have their own blocks above.*

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 389–390 | key: archival.info.method.detail -->

Archival locations are parsed from the source note on each published document, not read from an archive’s catalog. So they say where the editors drew documents from — an editorial and archival signal, not a census of what the archives hold. Coverage is uneven by era, and switching what the chart shows is the way through it. Through 1947, nine in ten source notes name a central-file number, and few name a collection. After 1976 almost none names such a number, and about half name a presidential library. Collections are grouped across volumes by name, so when two spellings of one name fail to merge, the same body of records can appear twice under similar names.

<!-- END SOURCE: archival.info.method.detail -->

---

#### The caveat block — what the umbrella filter withheld

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.umbrellaLeftOut | lines: 263–266 | keys: archival.ranking.umbrella.counted.one %@, archival.ranking.umbrella.counted.many %@ -->

**One:** The ranking leaves out the Central Files cited without years, which %@ names.

**More:** The ranking leaves out the Central Files cited without years, which %@ name. *(“…which 43 documents name.” Said on screen and in the figure where the bar wouldn’t flatten the others. Where it would, at least twice the longest one, §10’s sentence with that reason stands in its place. Row L176 (your answer 834).)*

<!-- END SOURCE: archival.ranking.umbrella.counted.one %@/.many %@ -->

#### The same, when the chart counts volumes

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.umbrellaLeftOut | lines: 256–259 | keys: archival.ranking.umbrella.volumes.one, archival.ranking.umbrella.volumes.many | shared: iOS+macOS (single edit point) -->

**One:** The ranking leaves out the Central Files cited without years, which %@ of these volumes names.

**More:** The ranking leaves out the Central Files cited without years, which %@ of these volumes name.

<!-- END SOURCE: archival.ranking.umbrella.volumes.one/.many -->

#### And where to include them

*The screen’s second sentence. The figure doesn’t have it.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.umbrellaCaveat | lines: 275–276 | key: archival.ranking.umbrella.include | shared: iOS+macOS (single edit point) -->

To include them, set **Central Files** to **Shown**.

<!-- END SOURCE: archival.ranking.umbrella.include -->

---

### 9.3 Network — one collection and everything cited beside it

#### Before a collection is chosen — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 911–912 | key: archival.network.empty.title -->

Choose a Collection

<!-- END SOURCE: archival.network.empty.title -->

---

#### Before a collection is chosen — detail

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 914–915 | key: archival.network.empty.detail -->

Pick a collection to see which other bodies of records the same volumes drew on.

<!-- END SOURCE: archival.network.empty.detail -->

#### The list to choose a focus from — where it stops

*The last line, where the list was cut: at 200 collections, out of 1,559.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | ArchivalNetworkView.focusPicker | lines: 966–967 | key: archival.network.picker.stops | shared: iOS+macOS (single edit point) -->

The list stops at 200 collections, the ones that the most volumes cite. To find another, search for its name.

<!-- END SOURCE: archival.network.picker.stops -->

---

#### Nothing to draw — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | ArchivalNetworkView.emptyState | lines: 919–920 | key: archival.network.none.title -->

No Links to Show

<!-- END SOURCE: archival.network.none.title -->

---

#### Nothing to draw — the app matched no document to the collection

*With **Link strength** set to **Shared documents**. 524 of the 1,559 collections you can choose are like this.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkNothingToDraw | lines: 439–442 | keys: archival.network.none.unmatched.one, archival.network.none.unmatched.many -->

**One:** The app matched no document to %2$@, so it has no shared documents to count. To see the %1$@ collection cited in two or more of the same volumes, set **Link strength** to **Shared volumes**.

**More:** The app matched no document to %2$@, so it has no shared documents to count. To see the %1$@ collections cited in two or more of the same volumes, set **Link strength** to **Shared volumes**. *(“The app matched no document to INR–NIE Files, so it has no shared documents to count. To see the 260 collections…”)*

<!-- END SOURCE: archival.network.none.unmatched.one/.many -->

---

#### Nothing to draw — it matched some, and counts none as shared

*The same setting. Four collections are like this.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkNothingToDraw | lines: 433–436 | keys: archival.network.none.shared.one, archival.network.none.shared.many -->

**One:** The app counts no shared documents between %2$@ and the %1$@ collection cited in two or more of the same volumes. To see it, set **Link strength** to **Shared volumes**.

**More:** The app counts no shared documents between %2$@ and the %1$@ collections cited in two or more of the same volumes. To see them, set **Link strength** to **Shared volumes**. *(“…between OSS-INR Intelligence Reports and the 52 collections…”)*

<!-- END SOURCE: archival.network.none.shared.one/.many -->

---

#### Nothing to draw — no other collection shares two volumes with it

*With either setting. 16 collections are like this.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkNothingToDraw | lines: 426–427 | key: archival.network.none.partners %@ -->

No other collection is cited in two or more of the same volumes as %@. *(“…as Lot 66 D 199.”)*

<!-- END SOURCE: archival.network.none.partners %@ -->

---

#### The info dock, with nothing selected

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 878–879 | key: archival.network.dock.title -->

Select a circle or a square to see its link

<!-- END SOURCE: archival.network.dock.title -->

---

#### The info dock — how many partners it draws, where some are held back

*The dock’s sentences follow one another in this order, as one paragraph.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 358–359 | key: archival.network.dock.draws.some %@ %@ -->

The graph draws %1$@ of the %2$@ partners whose link is strong enough to show, six circles at most for each custodian. *(“The graph draws 18 of the 38 partners whose link is strong enough to show, six circles at most for each custodian.”)*

<!-- END SOURCE: archival.network.dock.draws.some %@ %@ -->

---

#### The info dock — how many partners it draws, where it draws them all

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 362–365 | keys: archival.network.dock.draws.all.one, archival.network.dock.draws.all.many -->

**One:** The graph draws the %@ partner whose link is strong enough to show.

**More:** The graph draws the %@ partners whose link is strong enough to show.

<!-- END SOURCE: archival.network.dock.draws.all.one/.many -->

---

#### The info dock — what distance shows, with shared volumes

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 371–372 | key: archival.network.dock.distance.volumes -->

Distance from the center shows link strength: of all the volumes that cite either collection, the share that cite both.

<!-- END SOURCE: archival.network.dock.distance.volumes -->

---

#### The info dock — what distance shows, with shared documents

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 375–376 | key: archival.network.dock.distance.documents -->

Distance from the center shows link strength: for each volume that cites both collections, the app takes the smaller of their two document counts, and adds these up.

<!-- END SOURCE: archival.network.dock.distance.documents -->

---

#### The info dock — what the rings mark

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 378–379 | key: archival.network.dock.rings %@ -->

The dashed rings mark three quarters, one half, and one quarter of the strongest link here (%@). *(%@ is the strongest link: “69%” with shared volumes, “1,326” with shared documents.)*

<!-- END SOURCE: archival.network.dock.rings %@ -->

---

#### The info dock — how many collections share volumes with this one

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 382–385 | keys: archival.network.dock.partners.one, archival.network.dock.partners.many -->

**One:** In all, %@ collection shares two or more volumes with this one.

**More:** In all, %@ collections share two or more volumes with this one.

<!-- END SOURCE: archival.network.dock.partners.one/.many -->

---

#### The info dock — what a link means

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 387–388 | key: archival.network.dock.link -->

A link means that the same volumes cite both, not that the same documents do.

<!-- END SOURCE: archival.network.dock.link -->

---

#### The info dock — the classes of the Central Files

*Only where squares are drawn.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 391–394 | keys: archival.network.dock.squares.one, archival.network.dock.squares.many -->

**One:** The %@ square is a class of the Central Files, drawn in place of their circle.

**More:** The %@ squares are classes of the Central Files, drawn in place of their circle, six at most.

<!-- END SOURCE: archival.network.dock.squares.one/.many -->

---

#### The info dock — no decimal class to draw

*Where **Central Files** is set to **Decimal classes** and every one of them has too weak a link.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 401–402 | key: archival.network.dock.noClass.decimal -->

No decimal class has a link strong enough to show.

<!-- END SOURCE: archival.network.dock.noClass.decimal -->

---

#### The info dock — no subject-numeric class to draw

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkSummary | lines: 404–405 | key: archival.network.dock.noClass.subjectNumeric -->

No subject-numeric class has a link strong enough to show.

<!-- END SOURCE: archival.network.dock.noClass.subjectNumeric -->

---

#### A selected partner's card — the volumes

*The card’s first sentence. One of the ones below follows it.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 447–448 | key: archival.network.card.cited.collection %@ %@ -->

Both this collection and %1$@ are cited in %2$@. *(“Both this collection and Whitman File are cited in 64 volumes.”)*

<!-- END SOURCE: archival.network.card.cited.collection %@ %@ -->

---

#### A selected class's card — the volumes

*A square is a class of the Central Files, and no collection.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 449–450 | key: archival.network.card.cited.class %@ %@ -->

Both this class and %1$@ are cited in %2$@.

<!-- END SOURCE: archival.network.card.cited.class %@ %@ -->

---

#### A selected partner's card — the shared documents

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 455–456 | key: archival.network.card.shared.collection %@ -->

Their shared documents come to %@: for each of those volumes, the app takes the smaller of the two collections’ document counts, and adds these up. No document is counted for both.

<!-- END SOURCE: archival.network.card.shared.collection %@ -->

---

#### A selected class's card — the shared documents

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 457–458 | key: archival.network.card.shared.class %@ -->

Their shared documents come to %@: for each of those volumes, the app takes the smaller of their two document counts, and adds these up. No document is counted for both.

<!-- END SOURCE: archival.network.card.shared.class %@ -->

---

#### A selected partner's card — the app matched no document to it

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 462–463 | key: archival.network.card.uncounted.partner -->

The app matched no document to this collection, so it can’t count their shared documents.

<!-- END SOURCE: archival.network.card.uncounted.partner -->

---

#### A selected partner's card — the app matched no document to the one at the center

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 464–465 | key: archival.network.card.uncounted.focus %@ -->

The app matched no document to %@, so it can’t count their shared documents. *(“The app matched no document to INR–NIE Files, so it can’t count their shared documents.”)*

<!-- END SOURCE: archival.network.card.uncounted.focus %@ -->

---

#### A selected partner's card — the app couldn’t read its counts

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift | ArchivalNetworkBuilder.cardDetail | lines: 468–469 | key: archival.network.card.uncounted.index -->

The app couldn’t read its document counts, so it can’t count their shared documents.

<!-- END SOURCE: archival.network.card.uncounted.index -->

---

#### A selected group’s card — what else to select

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | ArchivalNetworkView.groupCard | lines: 827–828 | key: archival.network.group.caption -->

Select another group to see its partners, or a circle for one collection.

<!-- END SOURCE: archival.network.group.caption -->

---

#### A selected class's card — what it is

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 868–869 | key: archival.network.class.caption.v2 -->

Central-file class — a subject heading inside one of the State Department’s central filing systems, not a collection

<!-- END SOURCE: archival.network.class.caption.v2 -->

---

#### Node accessibility hint

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 734–735 | key: archival.network.node.hint -->

Select to see this link’s detail; right-click or long-press for actions

<!-- END SOURCE: archival.network.node.hint -->

---

#### Threshold slider — accessibility label

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | lines: 341–342 | key: archival.network.threshold.a11y -->

Minimum link strength, as a share of the strongest link

<!-- END SOURCE: archival.network.threshold.a11y -->

---

### 9.4 Flows — where an editor's cross-reference led

#### What this mode is for

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 289–290 | key: archival.flows.intro -->

When a FRUS editor annotated one published document by pointing to another, the two documents sometimes came from different archives. Added up across the series, those pointers map the research paths the editors walked between bodies of records.

<!-- END SOURCE: archival.flows.intro -->

#### What Between central files is for

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.introText | lines: 292–293 | key: archival.flows.intro.files | shared: iOS+macOS (single edit point) -->

The State Department kept its central files by number, such as 793.94 for China and Japan. When a FRUS editor annotated a document from one file by pointing to a document from another, that counts here as a reference between the two files.

<!-- END SOURCE: archival.flows.intro.files -->

#### What Between collections and central files is for

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.introText | lines: 295–296 | key: archival.flows.intro.crossing | shared: iOS+macOS (single edit point) -->

The State Department kept its central files by number, such as 793.94 for China and Japan. When a FRUS editor annotated a document from a collection by pointing to a document from one of those files, or the other way around, that counts here as a reference between the two.

<!-- END SOURCE: archival.flows.intro.crossing -->

---

#### The unfocused view — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 513–514 | key: archival.flows.top.title | shared: iOS+macOS (the same key in both views — edit both) -->

The pairs with the most references

<!-- END SOURCE: archival.flows.top.title -->

#### Between central files — the unfocused view, title

*It is the saved table’s title too.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.corpusWideCard | lines: 523–524 | key: archival.flows.top.title.files | shared: iOS+macOS (single edit point) -->

The pairs of central files with the most references

<!-- END SOURCE: archival.flows.top.title.files -->

---

#### The unfocused view — caption

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 515–516 | key: archival.flows.top.caption -->

Choose a focus collection above to see everywhere its documents point.

<!-- END SOURCE: archival.flows.top.caption -->

#### Between central files — the unfocused view, caption

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.corpusWideCard | lines: 525–526 | key: archival.flows.top.caption.files | shared: iOS+macOS (single edit point) -->

Choose a focus file above to see everywhere its documents point.

<!-- END SOURCE: archival.flows.top.caption.files -->

#### Between collections and central files — the unfocused view, caption

*Under “The pairs with the most references,” as between collections.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.corpusWideCard | lines: 530–531 | key: archival.flows.top.caption.crossing | shared: iOS+macOS (single edit point) -->

Choose a collection above to see the files its documents point to, or a file to see the collections.

<!-- END SOURCE: archival.flows.top.caption.crossing -->

#### The list to choose a focus from — where it stops

*The last line, where the list was cut: at 200 collections, out of more than 1,000.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.focusPicker | lines: 1118–1119 | key: archival.flows.picker.stops | shared: iOS+macOS (single edit point) -->

The list stops at 200 collections, the ones with the most references. To find another, search for its name.

<!-- END SOURCE: archival.flows.picker.stops -->

#### The list of files to choose a focus from — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1204–1204 | key: archival.flows.picker.files.title | shared: iOS+macOS (single edit point) -->

Focus File

<!-- END SOURCE: archival.flows.picker.files.title -->

#### The same — in its search field

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1200–1201 | key: archival.flows.picker.files.prompt | shared: iOS+macOS (single edit point) -->

A file’s number or name

<!-- END SOURCE: archival.flows.picker.files.prompt -->

#### The same — a file found by another name of its country

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowChoice.listedName | lines: 1530–1530 | key: archival.flows.picker.files.alsoNamed %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ (also %2$@) *(The file’s name, then the name the search found it by.)*

<!-- END SOURCE: archival.flows.picker.files.alsoNamed %@ %@ -->

#### The same — where the file has its years

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowChoice.listedName | lines: 1532–1532 | key: archival.flows.picker.files.alsoNamed.dated %@ %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ (%2$@; also %3$@) *(The file’s name, its years, then the name the search found it by: “Union of Soviet Socialist Republics — Political affairs (1910–1949; also Russia)”.)*

<!-- END SOURCE: archival.flows.picker.files.alsoNamed.dated %@ %@ %@ -->

#### The same — where it stops

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1182–1183 | key: archival.flows.picker.files.stops | shared: iOS+macOS (single edit point) -->

The list stops at 200 files, the ones with the most references. To find another, search for its number or its name.

<!-- END SOURCE: archival.flows.picker.files.stops -->

#### The one list of collections and files to choose a focus from — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1203–1203 | key: archival.flows.picker.crossing.title | shared: iOS+macOS (single edit point) -->

Focus Collection or File

<!-- END SOURCE: archival.flows.picker.crossing.title -->

#### The same — in its search field

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1198–1199 | key: archival.flows.picker.crossing.prompt | shared: iOS+macOS (single edit point) -->

A name or a file’s number

<!-- END SOURCE: archival.flows.picker.crossing.prompt -->

#### The same — where it stops

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.choicePicker | lines: 1180–1181 | key: archival.flows.picker.crossing.stops | shared: iOS+macOS (single edit point) -->

The list stops at 200 collections and files, the ones with the most references. To find another, search for its name or its number.

<!-- END SOURCE: archival.flows.picker.crossing.stops -->

---

#### Focused, outgoing — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 650–651 | key: archival.flows.title.outgoing -->

Where these documents point

<!-- END SOURCE: archival.flows.title.outgoing -->

---

#### Focused, incoming — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 652–653 | key: archival.flows.title.incoming -->

What points at these documents

<!-- END SOURCE: archival.flows.title.incoming -->

---

#### Focused, outgoing — caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1174–1177 | keys: archival.flows.caption.outgoing.one, archival.flows.caption.outgoing.many -->

**One:** %@ reference runs from this collection to others.

**More:** %@ references run from this collection to others.

<!-- END SOURCE: archival.flows.caption.outgoing.one/.many -->

---

#### Focused, incoming — caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1181–1184 | keys: archival.flows.caption.incoming.one, archival.flows.caption.incoming.many -->

**One:** %@ reference runs from other collections to this one.

**More:** %@ references run from other collections to this one.

<!-- END SOURCE: archival.flows.caption.incoming.one/.many -->

#### Either way — what the caption says it left out

*The caption’s second sentence, only where the diagram leaves something out.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1248–1251 | keys: archival.flows.caption.sameUnit.one, archival.flows.caption.sameUnit.many | shared: iOS+macOS (single edit point) -->

**One:** A further %@ stays inside the collection itself and is excluded.

**More:** A further %@ stay inside the collection itself and are excluded.

<!-- END SOURCE: archival.flows.caption.sameUnit.one/.many -->

#### Between central files — focused, outgoing caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1188–1191 | keys: archival.flows.caption.files.outgoing.one, archival.flows.caption.files.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** This file has %@ reference to another.

**More:** This file has %@ references to others.

<!-- END SOURCE: archival.flows.caption.files.outgoing.one/.many -->

#### Between central files — focused, incoming caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1195–1198 | keys: archival.flows.caption.files.incoming.one, archival.flows.caption.files.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** Another file has %@ reference to this one.

**More:** Other files have %@ references to this one.

<!-- END SOURCE: archival.flows.caption.files.incoming.one/.many -->

#### Between central files — what the caption says it left out

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. The caption’s second sentence, only where the file has such references.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1255–1258 | keys: archival.flows.caption.files.sameUnit.one, archival.flows.caption.files.sameUnit.many | shared: iOS+macOS (single edit point) -->

**One:** A further %@ stays inside the file itself and is excluded.

**More:** A further %@ stay inside the file itself and are excluded.

<!-- END SOURCE: archival.flows.caption.files.sameUnit.one/.many -->

#### Between collections and central files — caption, a collection’s central files

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1202–1205 | keys: archival.flows.caption.crossing.collection.outgoing.one, archival.flows.caption.crossing.collection.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** This collection has %@ reference to a central file.

**More:** This collection has %@ references to central files.

<!-- END SOURCE: archival.flows.caption.crossing.collection.outgoing.one/.many -->

#### Between collections and central files — caption, the central files that point to a collection

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1209–1212 | keys: archival.flows.caption.crossing.collection.incoming.one, archival.flows.caption.crossing.collection.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** A central file has %@ reference to this collection.

**More:** Central files have %@ references to this collection.

<!-- END SOURCE: archival.flows.caption.crossing.collection.incoming.one/.many -->

#### Between collections and central files — caption, a file’s collections

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1216–1219 | keys: archival.flows.caption.crossing.file.outgoing.one, archival.flows.caption.crossing.file.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** This file has %@ reference to a collection.

**More:** This file has %@ references to collections.

<!-- END SOURCE: archival.flows.caption.crossing.file.outgoing.one/.many -->

#### Between collections and central files — caption, the collections that point to a file

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1223–1226 | keys: archival.flows.caption.crossing.file.incoming.one, archival.flows.caption.crossing.file.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** A collection has %@ reference to this file.

**More:** Collections have %@ references to this file.

<!-- END SOURCE: archival.flows.caption.crossing.file.incoming.one/.many -->

---

#### A flow’s card — outgoing

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1401–1404 | keys: archival.flows.card.v2.outgoing.one, archival.flows.card.v2.outgoing.many -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from this collection to others.

**More:** %1$@ references, %2$@ of the %3$@ that run from this collection to others. *(“461 references, 26% of the 1,774 that run from this collection to others.” A share below 1% reads “under 1%”.)*

<!-- END SOURCE: archival.flows.card.v2.outgoing.one/.many -->

---

#### A flow’s card — incoming

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1408–1411 | keys: archival.flows.card.v2.incoming.one, archival.flows.card.v2.incoming.many -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from other collections to this one.

**More:** %1$@ references, %2$@ of the %3$@ that run from other collections to this one.

<!-- END SOURCE: archival.flows.card.v2.incoming.one/.many -->

#### Unprinted material — a flow’s card, outgoing

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1457–1460 | keys: archival.flows.card.v2.unprinted.outgoing.one, archival.flows.card.v2.unprinted.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ citation, %2$@ of the %3$@ that footnotes on this collection’s documents make to others.

**More:** %1$@ citations, %2$@ of the %3$@ that footnotes on this collection’s documents make to others. *(“542 citations, 47% of the 1,150 that footnotes on this collection’s documents make to others.”)*

<!-- END SOURCE: archival.flows.card.v2.unprinted.outgoing.one/.many -->

#### Unprinted material — a flow’s card, incoming

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1464–1467 | keys: archival.flows.card.v2.unprinted.incoming.one, archival.flows.card.v2.unprinted.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ citation, %2$@ of the %3$@ that footnotes on other collections’ documents make to this one.

**More:** %1$@ citations, %2$@ of the %3$@ that footnotes on other collections’ documents make to this one.

<!-- END SOURCE: archival.flows.card.v2.unprinted.incoming.one/.many -->

#### A flow’s card, for the diagram’s only reference — outgoing

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1365–1366 | key: archival.flows.card.only.outgoing %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from this collection to others. *(%@ is always 1.)*

<!-- END SOURCE: archival.flows.card.only.outgoing %@ -->

#### The same — incoming

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1368–1369 | key: archival.flows.card.only.incoming %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from other collections to this one.

<!-- END SOURCE: archival.flows.card.only.incoming %@ -->

#### The same, for its only citation — outgoing

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1389–1390 | key: archival.flows.card.only.unprinted.outgoing %@ | shared: iOS+macOS (single edit point) -->

%@ citation, the only one that footnotes on this collection’s documents make to others.

<!-- END SOURCE: archival.flows.card.only.unprinted.outgoing %@ -->

#### The same, for its only citation — incoming

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1392–1393 | key: archival.flows.card.only.unprinted.incoming %@ | shared: iOS+macOS (single edit point) -->

%@ citation, the only one that footnotes on other collections’ documents make to this one.

<!-- END SOURCE: archival.flows.card.only.unprinted.incoming %@ -->

#### Between central files — a flow’s card, outgoing

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1415–1418 | keys: archival.flows.card.files.outgoing.one, archival.flows.card.files.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from this file to others.

**More:** %1$@ references, %2$@ of the %3$@ that run from this file to others.

<!-- END SOURCE: archival.flows.card.files.outgoing.one/.many -->

#### Between central files — a flow’s card, incoming

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1422–1425 | keys: archival.flows.card.files.incoming.one, archival.flows.card.files.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from other files to this one.

**More:** %1$@ references, %2$@ of the %3$@ that run from other files to this one.

<!-- END SOURCE: archival.flows.card.files.incoming.one/.many -->

#### Between central files — the card of the diagram’s only reference, outgoing

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1371–1372 | key: archival.flows.card.only.files.outgoing %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from this file to others.

<!-- END SOURCE: archival.flows.card.only.files.outgoing %@ -->

#### The same — incoming

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1374–1375 | key: archival.flows.card.only.files.incoming %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from other files to this one.

<!-- END SOURCE: archival.flows.card.only.files.incoming %@ -->

#### Between collections and central files — a flow’s card, a collection’s central files

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1429–1432 | keys: archival.flows.card.crossing.collection.outgoing.one, archival.flows.card.crossing.collection.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from this collection to central files.

**More:** %1$@ references, %2$@ of the %3$@ that run from this collection to central files.

<!-- END SOURCE: archival.flows.card.crossing.collection.outgoing.one/.many -->

#### Between collections and central files — a flow’s card, the central files that point to a collection

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1436–1439 | keys: archival.flows.card.crossing.collection.incoming.one, archival.flows.card.crossing.collection.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from central files to this collection.

**More:** %1$@ references, %2$@ of the %3$@ that run from central files to this collection.

<!-- END SOURCE: archival.flows.card.crossing.collection.incoming.one/.many -->

#### Between collections and central files — a flow’s card, a file’s collections

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1443–1446 | keys: archival.flows.card.crossing.file.outgoing.one, archival.flows.card.crossing.file.outgoing.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from this file to collections.

**More:** %1$@ references, %2$@ of the %3$@ that run from this file to collections.

<!-- END SOURCE: archival.flows.card.crossing.file.outgoing.one/.many -->

#### Between collections and central files — a flow’s card, the collections that point to a file

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1450–1453 | keys: archival.flows.card.crossing.file.incoming.one, archival.flows.card.crossing.file.incoming.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ reference, %2$@ of the %3$@ that run from collections to this file.

**More:** %1$@ references, %2$@ of the %3$@ that run from collections to this file.

<!-- END SOURCE: archival.flows.card.crossing.file.incoming.one/.many -->

#### Between collections and central files — the card of the diagram’s only reference, a collection’s central files

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1377–1378 | key: archival.flows.card.only.crossing.collection.outgoing %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from this collection to a central file.

<!-- END SOURCE: archival.flows.card.only.crossing.collection.outgoing %@ -->

#### Between collections and central files — the card of the diagram’s only reference, the central files that point to a collection

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1380–1381 | key: archival.flows.card.only.crossing.collection.incoming %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from a central file to this collection.

<!-- END SOURCE: archival.flows.card.only.crossing.collection.incoming %@ -->

#### Between collections and central files — the card of the diagram’s only reference, a file’s collections

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1383–1384 | key: archival.flows.card.only.crossing.file.outgoing %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from this file to a collection.

<!-- END SOURCE: archival.flows.card.only.crossing.file.outgoing %@ -->

#### Between collections and central files — the card of the diagram’s only reference, the collections that point to a file

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.card | lines: 1386–1387 | key: archival.flows.card.only.crossing.file.incoming %@ | shared: iOS+macOS (single edit point) -->

%@ reference, the only one that runs from a collection to this file.

<!-- END SOURCE: archival.flows.card.only.crossing.file.incoming %@ -->

#### Between central files — the card’s button to the file’s page in Browse

*A file cited in more than one filing period has a page for each, so the button is a menu of the periods.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.fileActions | lines: 901–901 | key: archival.flows.card.browse | shared: iOS+macOS (single edit point) -->

Show Volumes in Browse

<!-- END SOURCE: archival.flows.card.browse -->

---

#### Nothing to show — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 925–925 | key: archival.flows.none.title -->

No References to Show

<!-- END SOURCE: archival.flows.none.title -->

---

#### Nothing to show — detail

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. One of the ten is drawn, for the layer, the direction and the focus you chose; `%@` is the collection’s name, or the file’s number.*

**Between collections, going out**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 949–950 | key: archival.flows.none.printed.outgoing %@ -->

No reference runs from %@ to another collection.

<!-- END SOURCE: archival.flows.none.printed.outgoing %@ -->

**Between collections, coming in**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 952–953 | key: archival.flows.none.printed.incoming %@ -->

No reference runs from another collection to %@.

<!-- END SOURCE: archival.flows.none.printed.incoming %@ -->

**Between central files, going out**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 955–956 | key: archival.flows.none.files.outgoing %@ | shared: iOS+macOS (single edit point) -->

No reference runs from %@ to another central file.

<!-- END SOURCE: archival.flows.none.files.outgoing %@ -->

**Between central files, coming in**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 958–959 | key: archival.flows.none.files.incoming %@ | shared: iOS+macOS (single edit point) -->

No reference runs from another central file to %@.

<!-- END SOURCE: archival.flows.none.files.incoming %@ -->

**Between collections and central files, from a collection, going out**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 967–968 | key: archival.flows.none.crossing.collection.outgoing %@ | shared: iOS+macOS (single edit point) -->

No reference runs from %@ to a central file.

<!-- END SOURCE: archival.flows.none.crossing.collection.outgoing %@ -->

**Between collections and central files, to a collection, coming in**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 970–971 | key: archival.flows.none.crossing.collection.incoming %@ | shared: iOS+macOS (single edit point) -->

No reference runs from a central file to %@.

<!-- END SOURCE: archival.flows.none.crossing.collection.incoming %@ -->

**Between collections and central files, from a file, going out**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 961–962 | key: archival.flows.none.crossing.file.outgoing %@ | shared: iOS+macOS (single edit point) -->

No reference runs from %@ to a collection.

<!-- END SOURCE: archival.flows.none.crossing.file.outgoing %@ -->

**Between collections and central files, to a file, coming in**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.noFlowsSentence | lines: 964–965 | key: archival.flows.none.crossing.file.incoming %@ | shared: iOS+macOS (single edit point) -->

No reference runs from a collection to %@.

<!-- END SOURCE: archival.flows.none.crossing.file.incoming %@ -->

**To unprinted material, going out**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 973–974 | key: archival.flows.none.unprinted.outgoing %@ -->

No footnote on a document from %@ names unprinted material in another collection.

<!-- END SOURCE: archival.flows.none.unprinted.outgoing %@ -->

**To unprinted material, coming in**

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 976–977 | key: archival.flows.none.unprinted.incoming %@ -->

No footnote on a document from another collection names unprinted material in %@.

<!-- END SOURCE: archival.flows.none.unprinted.incoming %@ -->

#### Between central files — what VoiceOver says of the block that folds the rest

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.block | lines: 794–795 | key: archival.flows.block.hint.remainder.files | shared: iOS+macOS (single edit point) -->

Shows the rest of the files

<!-- END SOURCE: archival.flows.block.hint.remainder.files -->

---

#### The caveat block — the footnote share, stated first

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 1067–1068 | key: archival.flows.caveats.footnotes %@ -->

Of these references, %@ are footnotes. While annotating material from one collection, the editors pointed the reader to material from another. It is not necessarily a relationship between the archives themselves.

<!-- END SOURCE: archival.flows.caveats.footnotes %@ -->

---

#### The caveat block — coverage and dates

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.printedCaveats | lines: 1076–1079 | keys: archival.flows.caveats.body.v5.one, archival.flows.caveats.body.v5.many | shared: iOS+macOS (single edit point) -->

**One:** Across the series, %1$@ of %2$@ has a reference from one collection to another. These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period.

**More:** Across the series, %1$@ of %2$@ have a reference from one collection to another. These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period. *(“Across the series, 317 of the 553 volumes have…”)*

<!-- END SOURCE: archival.flows.caveats.body.v5.one/.many -->

#### Between central files — the caveat block, the footnote share

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.fileCaveats | lines: 989–990 | key: archival.flows.caveats.files.footnotes %@ | shared: iOS+macOS (single edit point) -->

Of all the references between printed documents, %@ are footnotes. While annotating a document from one file, the editors pointed the reader to a document from another. It is not necessarily a relationship between the files themselves.

<!-- END SOURCE: archival.flows.caveats.files.footnotes %@ -->

#### The same — how many volumes have such a reference

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. This sentence and the next two are drawn as one line.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.filesMeasured | lines: 1277–1280 | keys: archival.flows.files.measured.volumes.one, archival.flows.files.measured.volumes.many | shared: iOS+macOS (single edit point) -->

**One:** Of the series’ %2$@ volumes, %1$@ has a reference from one central file to another.

**More:** Of the series’ %2$@ volumes, %1$@ have a reference from one central file to another.

<!-- END SOURCE: archival.flows.files.measured.volumes.one/.many -->

#### The same — how many references, over how many pairs

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.filesMeasured | lines: 1284–1287 | keys: archival.flows.files.measured.references.one, archival.flows.files.measured.references.many | shared: iOS+macOS (single edit point) -->

**One:** There is %1$@ of those references, over %2$@.

**More:** There are %1$@ of those references, over %2$@.

<!-- END SOURCE: archival.flows.files.measured.references.one/.many -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.filesMeasured | lines: 1289–1292 | keys: archival.flows.files.measured.pairs.one, archival.flows.files.measured.pairs.many | shared: iOS+macOS (single edit point) -->

**One:** %@ pair of files

**More:** %@ pairs of files *(That sentence’s `%2$@`.)*

<!-- END SOURCE: archival.flows.files.measured.pairs.one/.many -->

#### The same — how many stay inside one file

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.filesMeasured | lines: 1296–1299 | keys: archival.flows.files.measured.inside.one, archival.flows.files.measured.inside.many | shared: iOS+macOS (single edit point) -->

**One:** Another %@ stays inside one file, and the diagrams leave it out.

**More:** Another %@ stay inside one file, and the diagrams leave them out.

<!-- END SOURCE: archival.flows.files.measured.inside.one/.many -->

#### The same — what they cover, and the files with no name

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.fileCaveats | lines: 1017–1018 | key: archival.flows.caveats.files.reach | shared: iOS+macOS (single edit point) -->

These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period. The ⓘ says why some files have a number and no name.

<!-- END SOURCE: archival.flows.caveats.files.reach -->

#### Between collections and central files — the caveat block, the footnote share

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.caveats | lines: 994–995 | key: archival.flows.caveats.crossing.footnotes %@ | shared: iOS+macOS (single edit point) -->

Of all the references between printed documents, %@ are footnotes. While annotating a document from a collection, the editors pointed the reader to one from a central file, or the other way around. It is not necessarily a relationship between the records themselves.

<!-- END SOURCE: archival.flows.caveats.crossing.footnotes %@ -->

#### The same — how many volumes have such a reference

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. After it comes the sentence that begins “There are,” as between central files, and then the last one below. The three are drawn as one line.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.crossingMeasured | lines: 1317–1320 | keys: archival.flows.crossing.measured.volumes.one, archival.flows.crossing.measured.volumes.many | shared: iOS+macOS (single edit point) -->

**One:** Of the series’ %2$@ volumes, %1$@ has a reference between a collection and a central file.

**More:** Of the series’ %2$@ volumes, %1$@ have a reference between a collection and a central file.

<!-- END SOURCE: archival.flows.crossing.measured.volumes.one/.many -->

#### The same — how many pairs

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.crossingMeasured | lines: 1329–1330 | keys: archival.flows.crossing.measured.pairs.one, archival.flows.crossing.measured.pairs.many | shared: iOS+macOS (single edit point) -->

**One:** %@ pair

**More:** %@ pairs *(The `%2$@` of “There are %1$@ of those references, over %2$@.”)*

<!-- END SOURCE: archival.flows.crossing.measured.pairs.one/.many -->

#### The same — how many are between collections too

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.crossingMeasured | lines: 1335–1338 | keys: archival.flows.crossing.measured.twice.one, archival.flows.crossing.measured.twice.many | shared: iOS+macOS (single edit point) -->

**One:** Of them, %@ also counts in **Between collections**, but under the State Department’s Central Files and not under its file.

**More:** Of them, %@ also count in **Between collections**, but under the State Department’s Central Files and not under each file.

<!-- END SOURCE: archival.flows.crossing.measured.twice.one/.many -->

---

#### The caveat block — why you cannot browse the citations

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.flows.browse.title | popover item title — the heading above is this string -->

You cannot browse these citations

<!-- END SOURCE: archival.info.flows.browse.title -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.flows.browse.detail -->

The app can only list the references for the volumes you have indexed and it has no way to tell which of those are the footnotes this bundled measure is built on. A generated list would disagree with the pre-bundled diagram above it, and nothing on screen would explain why.

<!-- END SOURCE: archival.info.flows.browse.detail -->

---

#### The References menu — first option

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowLayer.title | lines: 80–81 | key: archival.flows.layer.collections | shared: iOS+macOS (single edit point) -->

Between collections

<!-- END SOURCE: archival.flows.layer.collections -->

---

#### The References menu — second option

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowLayer.title | lines: 83–84 | key: archival.flows.layer.centralFiles | shared: iOS+macOS (single edit point) -->

Between central files

<!-- END SOURCE: archival.flows.layer.centralFiles -->

#### The References menu — third option

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowLayer.title | lines: 86–87 | key: archival.flows.layer.crossing | shared: iOS+macOS (single edit point) -->

Between collections and central files

<!-- END SOURCE: archival.flows.layer.crossing -->

---

#### The References menu — fourth option

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | lines: 89–90 | key: archival.flows.layer.unprinted -->

To unprinted material

<!-- END SOURCE: archival.flows.layer.unprinted -->

---

#### The References menu — its label

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 314–314 | key: archival.flows.layer -->

References

<!-- END SOURCE: archival.flows.layer -->

---

#### Unprinted material — what this layer is for

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 298–299 | key: archival.flows.intro.unprinted -->

FRUS editors often include references to documents they did not print, and say where they are filed. Added up across the series, those pointers show where in the archives the editors sent readers for records they left out.

<!-- END SOURCE: archival.flows.intro.unprinted -->

---

#### Unprinted material — unfocused title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 518–519 | key: archival.flows.top.title.unprinted -->

The pairs with the most citations to unprinted material

<!-- END SOURCE: archival.flows.top.title.unprinted -->

---

#### Unprinted material — unfocused caption

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 520–521 | key: archival.flows.top.caption.unprinted -->

Choose a focus collection above to see everywhere its footnotes send you.

<!-- END SOURCE: archival.flows.top.caption.unprinted -->

#### A diagram’s last block, to VoiceOver

*The hint for the block that holds every collection after the first ten.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | ArchivalFlowsView.block | lines: 796–797 | key: archival.flows.block.hint.remainder | shared: iOS+macOS (single edit point) -->

Shows the rest of the collections

<!-- END SOURCE: archival.flows.block.hint.remainder -->

---

#### Unprinted material — focused, outgoing title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 644–645 | key: archival.flows.title.unprinted.outgoing -->

Where the footnotes send you

<!-- END SOURCE: archival.flows.title.unprinted.outgoing -->

---

#### Unprinted material — focused, incoming title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 646–647 | key: archival.flows.title.unprinted.incoming -->

Which collections’ footnotes send you here

<!-- END SOURCE: archival.flows.title.unprinted.incoming -->

---

#### Unprinted material — focused, outgoing caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1160–1163 | keys: archival.flows.caption.unprinted.outgoing.v2.one, archival.flows.caption.unprinted.outgoing.v2.many -->

**One:** Footnotes on documents from this collection cite unprinted material in other collections once.

**More:** Footnotes on documents from this collection cite unprinted material in other collections %@ times.

<!-- END SOURCE: archival.flows.caption.unprinted.outgoing.v2.one/.many -->

#### Unprinted material — focused, outgoing: what the caption says it left out

*The caption’s second sentence, only where the diagram leaves something out.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1234–1237 | keys: archival.flows.caption.unprinted.outgoing.sameUnit.v2.one, archival.flows.caption.unprinted.outgoing.sameUnit.v2.many | shared: iOS+macOS (single edit point) -->

**One:** Another citation is to unprinted material in this collection itself, and it is left out because the diagram only shows where FRUS editors sent you *away* to.

**More:** Another %@ citations are to unprinted material in this collection itself, and these are left out because the diagram only shows where FRUS editors sent you *away* to.

<!-- END SOURCE: archival.flows.caption.unprinted.outgoing.sameUnit.v2.one/.many -->

---

#### Unprinted material — focused, incoming caption

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1167–1170 | keys: archival.flows.caption.unprinted.incoming.v2.one, archival.flows.caption.unprinted.incoming.v2.many -->

**One:** Footnotes on documents from other collections cite unprinted material in this one once.

**More:** Footnotes on documents from other collections cite unprinted material in this one %@ times.

<!-- END SOURCE: archival.flows.caption.unprinted.incoming.v2.one/.many -->

#### Unprinted material — focused, incoming: what the caption says it left out

*The caption’s second sentence, only where the diagram leaves something out.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.caption | lines: 1241–1244 | keys: archival.flows.caption.unprinted.incoming.sameUnit.v2.one, archival.flows.caption.unprinted.incoming.sameUnit.v2.many | shared: iOS+macOS (single edit point) -->

**One:** Another citation comes from a document already in this collection, and is left out.

**More:** Another %@ citations come from documents already in this collection, and are left out.

<!-- END SOURCE: archival.flows.caption.unprinted.incoming.sameUnit.v2.one/.many -->

---

#### Unprinted material — the citations the app found

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.unprintedScope | lines: 1485–1493 | keys: archival.flows.scope.matched, archival.flows.scope.unmatched, archival.flows.scope.found.one, archival.flows.scope.found.many -->

**One:** The app found %1$@ citation to lot files and to collections in the presidential libraries, and %2$@.

**More:** The app found %1$@ citations to lot files and to collections in the presidential libraries, and matched %2$@ of them to a collection it knows.

**What became of the one citation (`%2$@` in the first), matched / not:** matched it to a collection it knows / couldn’t match it to a collection it knows

<!-- END SOURCE: archival.flows.scope.matched/.unmatched/.one/.many -->

---

#### Unprinted material — the volumes they are in

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.unprintedScope | lines: 1498–1501 | keys: archival.flows.scope.volumes.one, archival.flows.scope.volumes.many -->

**One:** Of the series’ %2$@ volumes, %1$@ has a match, and it covers %3$@ to %4$@.

**More:** Of the series’ %2$@ volumes, %1$@ have a match, and they cover %3$@ to %4$@. *(“Of the series’ 553 volumes, 287 have a match, and they cover 1939 to 1991.”)*

<!-- END SOURCE: archival.flows.scope.volumes.one/.many -->

#### The same, when the app can’t tell the years

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.unprintedScope | lines: 1506–1507 | keys: archival.flows.scope.volumes.undated.one, archival.flows.scope.volumes.undated.many | shared: iOS+macOS (single edit point) -->

**One:** Of the series’ %2$@ volumes, %1$@ has a match.

**More:** Of the series’ %2$@ volumes, %1$@ have a match.

<!-- END SOURCE: archival.flows.scope.volumes.undated.one/.many -->

#### Unprinted material — where to read why

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift | ArchivalFlowsCopy.unprintedScope | lines: 1510–1511 | key: archival.flows.scope.why | shared: iOS+macOS (single edit point) -->

The ⓘ says why there’s so little from before 1945.

<!-- END SOURCE: archival.flows.scope.why -->

---

#### Unprinted material — the “Ibid.” caveat

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalFlowsView.swift | lines: 1048–1049 | key: archival.flows.caveats.unprinted.ibid.v2 %@ -->

Of these citations, %@ come from an “Ibid.” that the app follows back. That’s a reading, not a quotation, as the ⓘ explains.

<!-- END SOURCE: archival.flows.caveats.unprinted.ibid.v2 %@ -->

---

#### What Flows reads of unprinted material, and what it does not

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 420–421 | key: archival.info.flows.scope.title.v2 | popover item title — the heading above is this string -->

What Flows reads of unprinted material, and what it does not

<!-- END SOURCE: archival.info.flows.scope.title.v2 -->

<!-- #834/#1012: this ⓘ item was rewritten when the central-file channel shipped. The old text
     ("what a ribbon claims") lives on in archival.info.flows.detail; this one now carries the
     scope — three citation kinds — and the self-file share, which is why a citation count reads
     roughly three times the number of pointers that lead somewhere new. -->
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 422–423 | key: archival.info.flows.scope.detail.v2 -->

**To unprinted material** reads three kinds of citation: central-file indexing classifications (such as 763.72/10417 or, from February 1963, POL 27 VIET S), State Department lot files, and collections in the presidential libraries. The latter two filing methods emerged after 1945. It draws the last two kinds. Citations to central-file numbers count only in the ranking, under **Unprinted pointers**.

Most central-file citations point at the citing document’s immediate archival neighbors that share its own source file rather than somewhere else — about three in five, and closer to three in four before 1946. FRUS Explorer counts these self-references to the same file when ranking archival locations but not when tracing archival flows annotated by FRUS editors.

<!-- END SOURCE: archival.info.flows.scope.detail.v2 -->

---

### 9.5 Your Library — the same questions asked of your own index

#### What this mode counts, where every indexed volume has source notes

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryIntro | lines: 565–568 | keys: archival.library.counts.all.one, archival.library.counts.all.many -->

**One:** These charts count **your** library: %2$@, in the %1$@ volume you’ve indexed.

**More:** These charts count **your** library: %2$@, in the %1$@ volumes you’ve indexed. *(%2$@ is the source notes with their noun: “These charts count your library: 794 source notes, in the 3 volumes you’ve indexed.”)*

<!-- END SOURCE: archival.library.counts.all.one/.many -->

---

#### What this mode counts, where some have none

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryIntro | lines: 561–562 | key: archival.library.counts.some %@ %@ %@ -->

These charts count **your** library: %1$@, in %2$@ of the %3$@ volumes you’ve indexed. *(“…794 source notes, in 3 of the 5 volumes you’ve indexed.”)*

<!-- END SOURCE: archival.library.counts.some %@ %@ %@ -->

---

#### The rest of the series

*The next sentence.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryIntro | lines: 574–575 | keys: archival.library.others.one, archival.library.others.many -->

**One:** The series has %@ more volume.

**More:** The series has %@ more volumes.

<!-- END SOURCE: archival.library.others.one/.many -->

---

#### The rest of the series, when you’ve indexed all of it

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryIntro | lines: 572–572 | key: archival.library.others.none -->

The series has no other volumes.

<!-- END SOURCE: archival.library.others.none -->

---

#### While your source notes are counted

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1419–1420 | key: archival.library.loading -->

Counting your indexed source notes…

<!-- END SOURCE: archival.library.loading -->

---

#### Composition card — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1572–1573 | key: archival.library.composition.title | shared: iOS+macOS (the same key in both views — edit both) -->

Where your documents come from

<!-- END SOURCE: archival.library.composition.title -->

---

#### Composition card — caption

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1444–1445 | key: archival.library.composition.caption -->

Every source note in your index, by the kind of source it cites.

<!-- END SOURCE: archival.library.composition.caption -->

---

#### Citation-forms card — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1592–1593 | key: archival.library.bands.title | shared: iOS+macOS (the same key in both views — edit both) -->

Citation forms across your volumes

<!-- END SOURCE: archival.library.bands.title -->

---

#### Citation-forms card — caption

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1518–1519 | key: archival.library.bands.caption -->

The same source notes, by era. Each volume counts in one era, by the middle year it covers.

<!-- END SOURCE: archival.library.bands.caption -->

---

#### Your collections card — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1673–1674 | key: archival.library.collections.title | shared: iOS+macOS (the same key in both views — edit both) -->

Your most-cited collections

<!-- END SOURCE: archival.library.collections.title -->

---

#### Your collections card — caption, where the list stops at 12

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 596–597 | key: archival.library.collections.first %@ %@ -->

These are the %1$@ collections your source notes name most, of %2$@. *(“These are the 12 collections your source notes name most, of 32.”)*

<!-- END SOURCE: archival.library.collections.first %@ %@ -->

#### The same, on a server (FRUS Explorer Light’s saved table)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollectionsListed | lines: 594–595 | key: archival.library.collections.first.server %@ %@ | shared: iOS+macOS (single edit point) -->

These are the %1$@ collections this server’s source notes name most, of %2$@.

<!-- END SOURCE: archival.library.collections.first.server %@ %@ -->

---

#### Your collections card — caption, where it has them all

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 605–611 | keys: archival.library.collections.all.one, archival.library.collections.all.many -->

**One:** This is the %@ collection your source notes name.

**More:** These are the %@ collections your source notes name.

<!-- END SOURCE: archival.library.collections.all.one/.many -->

#### The same, on a server

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollectionsListed | lines: 603–609 | keys: archival.library.collections.all.one.server, archival.library.collections.all.many.server | shared: iOS+macOS (single edit point) -->

**One:** This is the %@ collection this server’s source notes name.

**More:** These are the %@ collections this server’s source notes name.

<!-- END SOURCE: archival.library.collections.all.one.server/.server -->

---

#### Your collections card — caption, with no collection to list

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 624–625 | key: archival.library.collections.empty -->

None of your volumes’ source notes names a collection the app recognizes.

<!-- END SOURCE: archival.library.collections.empty -->

---

#### Your collections card — what the list leaves out

*The caption’s second sentence, only where there is something to say.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 656–656 | key: archival.library.collections.apart %@ -->

Not counted among them: %@. *(%@ is one of the three below.)*

<!-- END SOURCE: archival.library.collections.apart %@ -->

---

#### The same, with no collection to list

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 655–655 | key: archival.library.collections.apart.alone %@ -->

Not counted: %@.

<!-- END SOURCE: archival.library.collections.apart.alone %@ -->

---

#### What it leaves out — notes to the central files

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 630–633 | keys: archival.library.collections.apart.central.one, archival.library.collections.apart.central.many -->

**One:** %@ note that cites the central files, which are filing systems, not collections

**More:** %@ notes that cite the central files, which are filing systems, not collections

<!-- END SOURCE: archival.library.collections.apart.central.one/.many -->

---

#### What it leaves out — those, and notes the app doesn’t recognize

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 638–641 | keys: archival.library.collections.apart.both.one, archival.library.collections.apart.both.many -->

**One:** %2$@, and %1$@ that names something the app doesn’t recognize

**More:** %2$@, and %1$@ that name something the app doesn’t recognize *(“Not counted among them: 464 notes that cite the central files, which are filing systems, not collections, and 36 that name something the app doesn’t recognize.”)*

<!-- END SOURCE: archival.library.collections.apart.both.one/.many -->

---

#### What it leaves out — only notes the app doesn’t recognize

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.libraryCollections | lines: 647–650 | keys: archival.library.collections.apart.unknown.one, archival.library.collections.apart.unknown.many -->

**One:** %@ note that names something the app doesn’t recognize

**More:** %@ notes that name something the app doesn’t recognize

<!-- END SOURCE: archival.library.collections.apart.unknown.one/.many -->

---

#### Your collections card — row hint

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1660–1661 | key: archival.library.collections.hint -->

Shows the documents in your index drawn from this collection

<!-- END SOURCE: archival.library.collections.hint -->

---

#### Nothing indexed yet — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1700–1700 | key: archival.library.empty.title -->

No Source Notes Yet

<!-- END SOURCE: archival.library.empty.title -->

---

#### Nothing indexed yet — detail

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | lines: 1702–1703 | key: archival.library.empty.detail -->

Download and index a volume and this page will show where its documents came from. The Collections mode works without any downloads.

<!-- END SOURCE: archival.library.empty.detail -->

#### The index could not be read — title

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.libraryFailedState | lines: 1712–1712 | key: archival.library.failed.title | shared: iOS+macOS (single edit point) -->

Your Library Didn’t Load

<!-- END SOURCE: archival.library.failed.title -->

#### The same — detail

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.libraryFailedState | lines: 1715–1716 | key: archival.library.failed.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t read the source notes in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: archival.library.failed.detail -->

#### The same — button

<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.libraryFailedState | lines: 1718–1718 | key: archival.library.failed.retry | shared: iOS+macOS (single edit point) -->

Retry

<!-- END SOURCE: archival.library.failed.retry -->

---

### 9.6 The info popover ("About Archival Analytics")

*Shared: `FeatureInfoButton.archivalAnalytics` in `FRUSTheme.swift` feeds both platforms. Edit once.*

#### What you're seeing — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 383–383 | key: archival.info.shows.title -->

What you’re seeing

<!-- END SOURCE: archival.info.shows.title -->

---

#### What you're seeing — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 384–385 | key: archival.info.shows.detail.v2 -->

Where FRUS editors found the documents they published. Collections ranks the archival collections and central-file numbers each era’s volumes drew on. Network puts one collection at the center and groups everything cited alongside it by custodian. Flows maps where an editor’s cross-reference led when it pointed from one document to another. Your Library counts the same things in the volumes you have indexed.

<!-- END SOURCE: archival.info.shows.detail.v2 -->

---

#### The three counts — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 392–392 | key: archival.info.weights.title.v2 -->

The three counts measure different things

<!-- END SOURCE: archival.info.weights.title.v2 -->

> Same string also in §14 (Archival analytics — the three counts) — edit one copy only.

---

#### The three counts — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 393–394 | key: archival.info.weights.detail.v2 -->

Documents counts how many published documents came out of a collection. Volumes counts how many volumes drew on it at all. Unprinted pointers counts something else entirely: the times editorial footnotes point at material there that FRUS did not print. The first two measure where FRUS historians found the documents they printed; the third measures where they sent readers to learn more. They are never added together because they measure different things. Switching the count changes the order and, especially for unprinted pointers, changes which collections appear at all — a thousand collections that supplied documents have no editorial footnotes pointing to unpublished documents, and about a hundred and ninety collections appear only under such footnotes, having supplied no printed document. A collection named only in a volume’s front matter has volumes but no documents.

<!-- END SOURCE: archival.info.weights.detail.v2 -->

> Same string also in §14 (Archival analytics — the three counts) — edit one copy only.

---

#### Why Central Files is hidden — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 396–396 | key: archival.info.umbrella.title -->

Why Central Files is hidden

<!-- END SOURCE: archival.info.umbrella.title -->

---

#### Why Central Files is hidden — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 397–398 | key: archival.info.umbrella.detail.v4 -->

The State Department’s Central Files, cited without their years, are named in 157 volumes and supply more than eighteen thousand documents. That’s over twice as many as the next-largest collection, and their bar would flatten the others. So the chart leaves them out and says how many documents or volumes name them. To include them, set **Central Files** to **Shown**. Central Files cited with their years are always ranked. Those of 1964–66, 1967–69, and 1970–73 are the Subject-Numeric File’s blocks of years, as the editors of later volumes cited them at the National Archives. Your Library counts the same citations under the Subject-Numeric File instead of listing them as collections.

<!-- END SOURCE: archival.info.umbrella.detail.v4 -->

---

#### A flow is an editor's footnote — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 400–400 | key: archival.info.flows.title -->

A flow is an editor’s footnote, not an archive’s

<!-- END SOURCE: archival.info.flows.title -->

---

#### A flow is an editor's footnote — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 406–407 | key: archival.info.flows.detail.v4 -->

About 95% of the references behind Flows are footnotes. A linking ribbon means the editors annotated material from one collection or file with a reference directed toward material from another. It does not mean the two archives cite each other. Coverage is uneven: most volumes that cover the years before 1945 have no reference from one collection to another, because their source notes name no collection. They give the number of a central file instead, so to see where their editors pointed, set **References** to **Between central files**. The chart states how many volumes have a reference of each kind.

<!-- END SOURCE: archival.info.flows.detail.v4 -->

#### What a central file is called — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 415–416 | key: archival.info.flows.files.title -->

A central file’s name comes from its number

<!-- END SOURCE: archival.info.flows.files.title -->

#### What a central file is called — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 417–418 | key: archival.info.flows.files.detail -->

A number such as 893.51 gives a country and a subject: China, and its financial conditions. Many give a second country as well: 724.3415 is Bolivia, Paraguay, and their boundary. The number 00 is The World, for a file that isn’t about one particular country. The app reads these meanings from the State Department’s filing manuals, for the years of the volumes that cite the file. The Department gave many numbers new meanings in 1950. A number with two meanings counts as two files here, each with its own years and name. The app names the files of the two World Wars for the war. It also names those on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. From 1950 on, it names those of conferences, organizations, embassies, official visits, and the Department itself, too. Most files that show a number and no name are from before 1950, on conferences, embassies, and the U.S. government’s own offices. For some, the manuals don’t list the file.

<!-- END SOURCE: archival.info.flows.files.detail -->

---

#### Your Library's rule — title
<!-- #838(2): Your Library's rule, moved off the page into this ⓘ item. The two counts it used to
     carry stay on the chart footer (archival.library.footer.detail) — they are measurements of
     the reader's own library; this is the rule they obey. -->

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.library.title -->

A source note is not a document

<!-- END SOURCE: archival.info.library.title -->

---

#### Your Library's rule — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.library.detail.v2 -->

Only documents whose editors recorded where the original was found as a source note appear in this mode of browsing Your Library. Its total may be smaller than your indexed document count because volumes with no source notes add nothing. The collections list matches each citation to a named body of records; notes citing the central files — the decimal file, the Subject-Numeric File and the Central Foreign Policy File — cite a filing system rather than a collection and are counted in the composition instead. Your Library counts only what you have indexed, while Collections reflects bundled data and does not change with your downloads.

<!-- END SOURCE: archival.info.library.detail.v2 -->

---

#### Collections and classes — title

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 447–447 | key: archival.info.units.title -->

Collections and classes are different things

<!-- END SOURCE: archival.info.units.title -->

---

#### Collections and classes — detail

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 448–449 | key: archival.info.units.detail.v3 -->

A named collection is a body of records with a custodian. A central-file class is a subject heading inside one of the State Department’s central filing systems — 763.72 in the decimal file for World War I, POL 27 VIET S in the Subject-Numeric File for the war in South Vietnam. The two are never mixed in one ranking. Classes are ranked at one depth: a decimal file number stands for itself, while subject-numeric designators are grouped to their category and number, or to their category alone when they have no number, and a grouped row opens to the exact designators underneath it. Before 1948 the series cites classes far more than collections. After 1976 it barely cites classes at all.

<!-- END SOURCE: archival.info.units.detail.v3 -->

---

## 11. Source Explorer — Panel Prose

*The explanatory notes inside Source Explorer: what a citation resolved to, what it did not, and what a researcher should do about it. §5 already carries the Source Explorer info popover; this section carries the panels themselves. Almost every key here exists twice — once in `SourceExplorerView.swift` (iOS) and once in `MacSourceExplorerView.swift` — so a revision has to be applied to both. This section is new in this regeneration.*

---

### 11.1 When there is no source note, or no key to look one up by

#### No source note on this document

*Shown while the pre-1906 check runs, when it found no roll, and when it resolved. When the check did not run, or does not apply, the left column shows one of the two blocks below instead.*

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1907–1908 | key: source.explorer.noNote.body -->

This document has no archival source note. The app looks for its likely filing from the dateline and the FRUS chapter, and shows what it finds on the right.

<!-- END SOURCE: source.explorer.noNote.body -->

#### The Mac’s Export button — help

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | MacSourceExplorerView.explorerToolbar | lines: 316–317 | key: source.explorer.toolbar.export.tooltip | shared: macOS only -->

Save the first catalog record as a text file

<!-- END SOURCE: source.explorer.toolbar.export.tooltip -->

#### The Mac’s Add to Archives Visit button — help

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | MacSourceExplorerView.explorerToolbar | lines: 375–376 | key: source.explorer.addVisit.help | shared: macOS only -->

Add this document’s archival source, its unprinted references, or both, to an Archives Visit

<!-- END SOURCE: source.explorer.addVisit.help -->

#### The Mac’s Refresh button — help

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | MacSourceExplorerView.explorerToolbar | lines: 292–293 | key: source.explorer.toolbar.refresh.tooltip | shared: macOS only -->

Look this document up again, and clear your own search

<!-- END SOURCE: source.explorer.toolbar.refresh.tooltip -->

---

#### No source note — the pre-1906 check ran and found no roll

*Shown only in that one state. While the check runs, when it could not run, and for a document from 1906 on, the section shows the sentences in the blocks that follow instead — each of which would make this one false.*

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1876–1877 | key: source.explorer.noNote.detail | shared: iOS+macOS (the same key in both views — edit both) -->

This document has no archival source note, and its exact filing couldn’t be predicted from its dateline and FRUS chapter.

<!-- END SOURCE: source.explorer.noNote.detail -->

---

#### No source note — the left column, when the check did not run (macOS)

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1901–1902 | key: source.explorer.noNote.body.notChecked -->

This document has no archival source note, and its likely filing has not been checked — the right column says why.

<!-- END SOURCE: source.explorer.noNote.body.notChecked -->

---

#### No source note — the left column, for a document from 1906 on (macOS)

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1904–1905 | key: source.explorer.noNote.body.notApplicable -->

This document has no archival source note. Without one, the app can suggest digitized rolls only for older documents.

<!-- END SOURCE: source.explorer.noNote.body.notApplicable -->

---

#### Pre-1906 check — while it runs

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1439–1440 | key: source.explorer.countrySeries.state.loading | shared: iOS+macOS (single edit point) -->

Checking the digitized records for this document…

<!-- END SOURCE: source.explorer.countrySeries.state.loading -->

---

#### Pre-1906 check — a document from 1906 on, where it does not apply

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1445–1446 | key: source.explorer.countrySeries.state.notApplicable | shared: iOS+macOS (single edit point) -->

This document has no archival source note. Without one, the app can suggest digitized rolls only for documents from before August 15, 1906, when the Department of State changed how it filed its correspondence.

<!-- END SOURCE: source.explorer.countrySeries.state.notApplicable -->

---

#### Pre-1906 check not run — the search index is still starting

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1387–1388 | key: source.explorer.countrySeries.state.notChecked.indexStarting | shared: iOS+macOS (single edit point) -->

Not checked yet — the search index is still starting. This section fills in when it is ready.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.indexStarting -->

---

#### Pre-1906 check not run — the search index wouldn’t open

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1390–1391 | key: source.explorer.countrySeries.state.notChecked.indexFailed | shared: iOS+macOS (single edit point) -->

Not checked — the app couldn’t open its search index. Quit the app and open it again. If that doesn’t help, choose Rebuild From Scratch in Settings → Volumes & Storage.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.indexFailed -->

---

#### Pre-1906 check not run — no document to look up

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1393–1394 | key: source.explorer.countrySeries.state.notChecked.noDocumentIdentity | shared: iOS+macOS (single edit point) -->

Not checked — Source Explorer was opened without a document to look up, so there is no dateline or FRUS chapter to read.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.noDocumentIdentity -->

---

#### Pre-1906 check not run — the search index could not be read

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1396–1397 | key: source.explorer.countrySeries.state.notChecked.indexReadFailed | shared: iOS+macOS (single edit point) -->

Not checked — the search index could not be read. Close Source Explorer and open it again.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.indexReadFailed -->

---

#### Pre-1906 check not run — the document is not indexed

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1399–1400 | key: source.explorer.countrySeries.state.notChecked.documentNotIndexed | shared: iOS+macOS (single edit point) -->

Not checked — this document is not in the search index on this device, so its dateline and FRUS chapter could not be read.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.documentNotIndexed -->

---

#### Pre-1906 check not run — no dateline

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1402–1403 | key: source.explorer.countrySeries.state.notChecked.noDateline | shared: iOS+macOS (single edit point) -->

Not checked — this document prints no dateline, and the app needs one to place the document in a series.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.noDateline -->

---

#### Pre-1906 check not run — no year

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1405–1406 | key: source.explorer.countrySeries.state.notChecked.noYear | shared: iOS+macOS (single edit point) -->

Not checked — this document’s dateline gives no year, so no roll’s dates can be compared.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.noYear -->

---

#### Pre-1906 check not run — the roll list did not load

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1408–1409 | key: source.explorer.countrySeries.state.notChecked.centralFilesIndexMissing | shared: iOS+macOS (single edit point) -->

Not checked — the app’s list of digitized rolls could not be loaded.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.centralFilesIndexMissing -->

---

#### Pre-1906 check not run — no chapter structure

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1411–1412 | key: source.explorer.countrySeries.state.notChecked.noVolumeStructure | shared: iOS+macOS (single edit point) -->

Not checked — this volume’s chapters are not in the search index on this device, and the chapter is what names the country.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.noVolumeStructure -->

---

#### Pre-1906 check not run — the document is not in its volume's chapters

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1414–1415 | key: source.explorer.countrySeries.state.notChecked.documentNotInStructure | shared: iOS+macOS (single edit point) -->

Not checked — this document was not found among its volume’s chapters, so no chapter names its country.

<!-- END SOURCE: source.explorer.countrySeries.state.notChecked.documentNotInStructure -->

---

#### No source note — the diplomatic series

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.likelyFiling | lines: 237–238 | key: source.explorer.noNote.series.diplomatic | shared: iOS+macOS (single edit point) -->

Until August 1906, the Department of State filed its diplomatic correspondence by country. Those records are at the National Archives, in Record Group 59.

<!-- END SOURCE: source.explorer.noNote.series.diplomatic -->

---

#### No source note — the numerical file

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.likelyFiling | lines: 240–241 | key: source.explorer.noNote.series.numerical | shared: iOS+macOS (single edit point) -->

Until August 1906, the Department of State filed its diplomatic correspondence by country. From then to 1910, its main file was the Numerical File, arranged by case number. Both are at the National Archives, in Record Group 59.

<!-- END SOURCE: source.explorer.noNote.series.numerical -->

---

#### The iPhone and iPad text (`SourceExplorerView.swift`, key `source.explorer.noKey.explanation`)

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.keyNeeded | lines: 350–351 | key: source.explorer.noKey.explanation | shared: iOS+macOS (single edit point) -->

A free API key is required to search the NARA Catalog. Add your key in Settings → Connections.

<!-- END SOURCE: source.explorer.noKey.explanation -->

---

#### The citation form was not recognized

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1279–1280 | key: source.explorer.unrecognized.explanation | shared: iOS+macOS (one text in both views since #1483; SourceExplorerView.swift declares it too — the raw note sits under the Source Note heading in each) -->

The source note format was not recognized. Its raw text is shown under Source Note. Automated NARA Catalog resolution is unavailable for this entry.

<!-- END SOURCE: source.explorer.unrecognized.explanation -->

---

#### The macOS window with no document selected

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 2286–2287 | key: source.explorer.window.empty.detail -->

*#1380: it said “tap Sources in the toolbar”. On the Mac the reader clicks, and Sources is a tile in the document’s Research rail, not a toolbar item.*

Open a document with a source note, then click Sources in its Research rail. Or switch to Collections to browse the archival collections FRUS cites.

<!-- END SOURCE: source.explorer.window.empty.detail -->

---

### 11.2 Central files — decimal and subject-numeric

#### Requesting a decimal-file record from NARA

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.centralFilesRequest | lines: 109–110 | key: source.explorer.centralFiles.cite.note | shared: iOS+macOS (single edit point) -->

To request the original record from NARA, give them the file number above. Add any telegram serial number, the from/to information, and the document’s date. Archivists use these details to find the record within the file.

<!-- END SOURCE: source.explorer.centralFiles.cite.note -->

#### A central file — what to give NARA, where the app found no number

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.centralFilesRequest | lines: 106–107 | key: source.explorer.centralFiles.cite.noNumber | shared: iOS+macOS (single edit point) -->

The app found no file number in this source note. To request the original record from NARA, give them the whole note, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.centralFiles.cite.noNumber -->

---

#### Which filing period a decimal number belongs to

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.findingAidsNote | lines: 218–219 | key: source.explorer.decimalPeriod.hint | shared: iOS+macOS (single edit point) -->

The filing manual for this period is available on the linked NARA page, which also describes the purport indexes. Box lists are available on-site at the National Archives at College Park.

<!-- END SOURCE: source.explorer.decimalPeriod.hint -->

#### NARA Finding Aids by Period — under the link, for 1789–1906 and 1906–1910

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.findingAidsNote | lines: 215–216 | key: source.explorer.decimalPeriod.hint.early | shared: iOS+macOS (single edit point) -->

The linked NARA page describes the finding aids for this period.

<!-- END SOURCE: source.explorer.decimalPeriod.hint.early -->

#### NARA Finding Aids by Period — under the link, for 1963–1973

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.findingAidsNote | lines: 221–222 | key: source.explorer.decimalPeriod.hint.subjectNumeric | shared: iOS+macOS (single edit point) -->

The filing manuals for this period are available on the linked NARA page. Box lists are available on-site at the National Archives at College Park.

<!-- END SOURCE: source.explorer.decimalPeriod.hint.subjectNumeric -->

#### NARA Finding Aids by Period — under the link, for 1973–1979

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.findingAidsNote | lines: 224–225 | key: source.explorer.decimalPeriod.hint.foreignPolicy | shared: iOS+macOS (single edit point) -->

The linked NARA page covers the central files of 1973 to 1979, and says that the Department of State still holds later ones.

<!-- END SOURCE: source.explorer.decimalPeriod.hint.foreignPolicy -->

#### A collection — the volumes that cite it
<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 528–531 | keys: source.explorer.collection.cited.one, source.explorer.collection.cited.many | shared: iOS+macOS (the same key in both views; SourceExplorerView.swift declares it too) -->

**One:** Cited in %@ volume across the series

**More:** Cited in %@ volumes across the series

<!-- END SOURCE: source.explorer.collection.cited.one/.many -->

---

#### Requesting a Subject-Numeric File record from NARA

*#1543: a Subject-Numeric citation (February 1963–1973) has its own panel in every wording, through the Department or through the National Archives. Its rows are short labels with no block: “State Dept. Subject-Numeric File (February 1963–1973)”, “File Designation”, “File Years” and, for the Filing Period row, “February 1963–1973 (Subject-Numeric File)”.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.subjectNumericRequest | lines: 119–120 | key: source.explorer.subjectNumeric.cite.note | shared: iOS+macOS (single edit point) -->

To request the original record from NARA, you will need the file designation above and the block of years it was filed in (1963, 1964–66, 1967–69 or 1970–73). Add any telegram or airgram number, the from/to information, and the document’s date. NARA asks that a central-file citation name the file designation, not a folder or a box.

<!-- END SOURCE: source.explorer.subjectNumeric.cite.note -->

---

#### Where the Subject-Numeric File's handbooks and box lists are

*The second sentence is yours, from the decimal-file hint above.*

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 752–753 | key: source.explorer.subjectNumeric.hint | shared: iOS+macOS (the same key in both views — edit both) -->

The filing handbooks are on the linked NARA page: the 1963 handbook for 1963 and the 1965 handbook for 1964–1973. Box lists are available on-site at the National Archives at College Park.

<!-- END SOURCE: source.explorer.subjectNumeric.hint -->

---

#### The Central Foreign Policy File

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 157–158 | key: source.explorer.cfpf.note | shared: iOS+macOS (single edit point) -->

CFPF records are available as printouts from microfilm (P-Reels and N-Reels) at NARA and as P-Reel index descriptions and electronic telegrams in the AAD database. No API key is required for either resource.

<!-- END SOURCE: source.explorer.cfpf.note -->

#### The Central Foreign Policy File — under its resources, for a document from 1980 on

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 169–170 | key: source.explorer.cfpf.note.from1980 | shared: iOS+macOS (single edit point) -->

NARA’s frequently asked questions say which parts of this file it holds, and where to send a request for the rest.

<!-- END SOURCE: source.explorer.cfpf.note.from1980 -->

#### The Central Foreign Policy File — under its resources, for an earlier document filmed from 1980 on

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 181–182 | key: source.explorer.cfpf.note.filmed1980 | shared: iOS+macOS (single edit point) -->

The AAD database has index entries for documents dated through 1979, so it may list this one. No API key is required for either resource.

<!-- END SOURCE: source.explorer.cfpf.note.filmed1980 -->

---

#### Requesting a CFPF record from NARA

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 153–154 | key: source.explorer.cfpf.cite.note | shared: iOS+macOS (single edit point) -->

To request the original record from NARA, give them the file identifier above. Add any telegram channel and serial numbers, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.note -->

#### The Central Foreign Policy File — what to give NARA, where the app found no film number

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 155–156 | key: source.explorer.cfpf.cite.noNumber | shared: iOS+macOS (single edit point) -->

The app found no film number in this source note. To request the original record from NARA, give them the whole note, any telegram number, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.noNumber -->

#### The Central Foreign Policy File — the type

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 146–147 | key: source.explorer.cfpf.typeValue | shared: iOS+macOS (single edit point) -->

State Dept. Central Foreign Policy File (1973–1979)

<!-- END SOURCE: source.explorer.cfpf.typeValue -->

#### The Central Foreign Policy File — the type, for a document from 1980 on

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 162–163 | key: source.explorer.cfpf.typeValue.from1980 | shared: iOS+macOS (single edit point) -->

State Dept. Central Foreign Policy File (from 1980 on)

<!-- END SOURCE: source.explorer.cfpf.typeValue.from1980 -->

#### The Central Foreign Policy File — a document from 1980 on, which the Department of State still holds

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 165–166 | key: source.explorer.cfpf.cite.from1980 | shared: iOS+macOS (single edit point) -->

NARA says that the Department of State still holds its central files from 1980 on. To see the original record, send the Department a request under the Freedom of Information Act. Give the file identifier above, any telegram number, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.from1980 -->

#### The Central Foreign Policy File — the same, where the app found no film number

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 167–168 | key: source.explorer.cfpf.cite.from1980.noNumber | shared: iOS+macOS (single edit point) -->

NARA says that the Department of State still holds its central files from 1980 on. To see the original record, send the Department a request under the Freedom of Information Act. Give the whole note, any telegram number, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.from1980.noNumber -->

#### The Central Foreign Policy File — an earlier document, filmed from 1980 on

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 176–177 | key: source.explorer.cfpf.cite.filmed1980 | shared: iOS+macOS (single edit point) -->

NARA sends requests for film numbers from P80 on to the Department of State. To see the original record, send the Department a request under the Freedom of Information Act. Give the file identifier above, any telegram number, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.filmed1980 -->

#### The Central Foreign Policy File — the same, where the film number is misprinted

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.foreignPolicyFile | lines: 179–180 | key: source.explorer.cfpf.cite.filmed1980.noNumber | shared: iOS+macOS (single edit point) -->

NARA sends requests for film numbers from P80 on to the Department of State. To see the original record, send the Department a request under the Freedom of Information Act. Give the whole note, any telegram number, the from/to information, and the document’s date.

<!-- END SOURCE: source.explorer.cfpf.cite.filmed1980.noNumber -->

---

#### The Numerical File — over the one roll that holds the file

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.numericalFileRolls | lines: 312–313 | key: source.explorer.numericalFile.found.one | shared: iOS+macOS (single edit point) -->

This digitized roll holds File No. \(fileIdentifier). Its documents are filed in numeric order by case, so page through the images to find it.

<!-- END SOURCE: source.explorer.numericalFile.found.one -->

#### The Numerical File — over several rolls

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.numericalFileRolls | lines: 314–315 | key: source.explorer.numericalFile.found.many | shared: iOS+macOS (single edit point) -->

File No. \(fileIdentifier) is on one of these digitized rolls. Their documents are filed in numeric order by case, so page through the images to find it.

<!-- END SOURCE: source.explorer.numericalFile.found.many -->

---

#### The 1906–1910 Numerical File — no roll covers it

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 2111–2112 | key: source.explorer.numericalFile.gap | shared: iOS+macOS (the same key in both views — edit both) -->

No digitized roll directly covers this file number. Use the Card Index to confirm the case number, then browse the Numerical File series.

<!-- END SOURCE: source.explorer.numericalFile.gap -->

---

### 11.3 Lot files

#### Requesting a lot file from NARA

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.entryNumberNote | lines: 455–456 | key: source.explorer.lotFile.cite.note | shared: iOS+macOS (single edit point) -->

When you ask NARA for the original records, give the HMS/MLR entry number with the lot number. NARA’s staff use it to find the series.

<!-- END SOURCE: source.explorer.lotFile.cite.note -->

---

#### Resolved from the bundled lot index

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.lotSeriesNote | lines: 461–462 | key: source.explorer.lotFile.bundled.note | shared: iOS+macOS (single edit point) -->

The app found this series by its lot number. NARA’s record describes the series as a whole, and may have no scans of its pages.

<!-- END SOURCE: source.explorer.lotFile.bundled.note -->

#### Archival Collection — under the match

<!-- SOURCE: FRUSExplorer/SourceExplorer/SourceExplorerView.swift | SourceExplorerView.archivalCollectionSection | lines: 405–406 | key: source.explorer.collection.footer | shared: iOS only (iPhone and iPad) -->

The app matched this source note to its own list of the collections FRUS cites.

<!-- END SOURCE: source.explorer.collection.footer -->

---

#### HMS / MLR entry numbers

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1479–1480 | key: source.explorer.lotFile.hmsMlr.series.note | shared: iOS+macOS (the same key in both views — edit both) -->

These entry numbers identify the enclosing file series, not this specific file unit.

<!-- END SOURCE: source.explorer.lotFile.hmsMlr.series.note -->

---

#### A possible match, not a confirmed one

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.possibleSeriesNote | lines: 447–448 | key: source.explorer.curatedLot.possible.note | shared: iOS+macOS (single edit point) -->

Confirm the lot number with NARA before you cite this series.

<!-- END SOURCE: source.explorer.curatedLot.possible.note -->

---

#### Several candidate lots

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1625–1626 | key: source.explorer.curatedLot.candidates.note | shared: iOS+macOS (the same key in both views — edit both) -->

NARA did not accession this lot as a single series, so no one record is the answer. Review the candidates against the document’s date and type and consult with NARA archivist staff.

<!-- END SOURCE: source.explorer.curatedLot.candidates.note -->

---

#### A lot file NARA divided across several series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/LotClaimantsIndex.swift | lines: 130–131 | key: source.explorer.dividedLot.rationale %lld -->

NARA divided this lot file across %lld series. Each series lists the lot among its own control numbers, so each holds part of the records this citation names. The citation alone does not say which one. Consult with NARA archivist staff for further assistance.

<!-- END SOURCE: source.explorer.dividedLot.rationale %lld -->

---

#### A divided lot on a volume's Sources outline

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Browser/VolumeSourcesView.swift | lines: 340–341 | key: browser.sources.lotFile.divided %@ -->

NARA divided this lot file across %@ series. Choose Collection below to see them.

<!-- END SOURCE: browser.sources.lotFile.divided %@ -->

This line replaces the catalogue link and the `HMS/MLR Entry` caption on a Sources row whose lot NARA divided. The app withholds those rather than naming one of several claiming series (#1205); the claimants themselves are listed in the Collection sheet the row's own button opens.

---

### 11.4 Presidential libraries and other repositories

#### Presidential library — provenance

<!-- SOURCE: FRUSCoreKit/SourceExplorer/PresidentialLibraryOutcome.swift | lines: 224–228 | key: source.explorer.presLib.offline.provenance -->

The app matched this to the National Archives’ own description of the library’s collections, which comes with the app.

<!-- END SOURCE: source.explorer.presLib.offline.provenance -->

---

#### A library’s collection — the app couldn’t match the citation to one of its series

<!-- SOURCE: FRUSCoreKit/SourceExplorer/PresidentialLibraryOutcome.swift | PresidentialLibraryOutcome.caveat | lines: 198–199 | key: source.explorer.presLib.offline.collectionOnly.many | shared: iOS+macOS (single edit point) -->

The app found this collection in the NARA Catalog, but couldn’t match the citation to one of the collection’s %@ series. Open the collection’s record to look for it.

<!-- END SOURCE: source.explorer.presLib.offline.collectionOnly.many -->

#### A library’s collection — the same, where it has one series

<!-- SOURCE: FRUSCoreKit/SourceExplorer/PresidentialLibraryOutcome.swift | PresidentialLibraryOutcome.caveat | lines: 196–197 | key: source.explorer.presLib.offline.collectionOnly.one | shared: iOS+macOS (single edit point) -->

The app found this collection in the NARA Catalog, but couldn’t match the citation to the collection’s one series. Open the collection’s record to check it.

<!-- END SOURCE: source.explorer.presLib.offline.collectionOnly.one -->

---

#### Presidential library — several candidate series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/PresidentialLibraryOutcome.swift | lines: 202–208 | key: source.explorer.presLib.offline.candidates -->

The collection is identified. The series named in the citation matches \(candidates.count) of its records, and \(shown) of those are listed below. No single record is the answer on its own, so check the titles and dates and consider consulting archivist staff at the library before citing.

<!-- END SOURCE: source.explorer.presLib.offline.candidates -->

---

#### A repository outside NARA's custody

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 894–901 | key: source.explorer.nara.outsideCustody | shared: macOS (SourceExplorerView.swift declares the same key and wording with its own placeholder — its iOS block follows) -->

\(library) is not a National Archives repository, so the NARA Catalog has no record of this collection. A search on the collection name alone can return results that look authoritative but are not. None are shown here.

<!-- END SOURCE: source.explorer.nara.outsideCustody -->

#### The same key on iPhone and iPad (`SourceExplorerView.swift`)

<!-- SOURCE: FRUSExplorer/SourceExplorer/SourceExplorerView.swift | key: source.explorer.nara.outsideCustody | shared: iOS (the Mac text is in the block above) -->

\(repository) is not a National Archives repository, so the NARA Catalog has no record of this collection. A search on the collection name alone can return results that look authoritative but are not. None are shown here.

<!-- END SOURCE: source.explorer.nara.outsideCustody (iOS) -->

> The two views word this identically but name the repository differently in code — `\(library)` on the Mac, `\(repository)` on iPhone and iPad — so edit both blocks, keeping each one's own placeholder.

---

#### A foreign archive

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1221–1222 | key: source.explorer.foreignArchive.note | shared: iOS+macOS (the same key in both views — edit both) -->

Foreign government archives are not indexed in the NARA Catalog. Consult the archive directly for access.

<!-- END SOURCE: source.explorer.foreignArchive.note -->

---

#### Previously published material

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.note | shared: one definition since W-11 — PublishedSourceGuidanceView renders this for BOTH platforms when the citation grammar declines the note -->

This document was previously published. Consult the cited publication for the original source.

<!-- END SOURCE: source.explorer.published.note -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.lookFor -->

*Interpolated with the extracted designation — a series number, an issue date and page, or a president–year–page. Keep the `\(designation)` placeholder.*

Look for \(designation) in this publication.

<!-- END SOURCE: source.explorer.published.lookFor -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.linkStale -->

*Shown under the link button only when the table’s verification stamp is older than the freshness window. Interpolated with the stamp date — keep the `\(…)` placeholder.*

Link last verified \(checked.formatted(date: .abbreviated, time: .omitted)).

<!-- END SOURCE: source.explorer.published.linkStale -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.link.treaties -->

Open the U.S. treaties research guide (Library of Congress)

<!-- END SOURCE: source.explorer.published.link.treaties -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.link.bulletin -->

Browse the Bulletin on the Internet Archive

<!-- END SOURCE: source.explorer.published.link.bulletin -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.link.publicPapers -->

Browse the Public Papers on GovInfo

<!-- END SOURCE: source.explorer.published.link.publicPapers -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.family.treatySeries -->

Treaty Series (Department of State)

<!-- END SOURCE: source.explorer.published.family.treatySeries -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.family.eas -->

Executive Agreement Series (Department of State)

<!-- END SOURCE: source.explorer.published.family.eas -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.family.bulletin -->

Department of State Bulletin

<!-- END SOURCE: source.explorer.published.family.bulletin -->

<!-- SOURCE: FRUSExplorer/SourceExplorer/PublishedSourceLinkTable.swift | key: source.explorer.published.family.publicPapers -->

Public Papers of the Presidents

<!-- END SOURCE: source.explorer.published.family.publicPapers -->

---

#### Intelligence records

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.ciaNote | lines: 197–198 | key: source.explorer.cia.note | shared: iOS+macOS (single edit point) -->

The app doesn’t search the NARA Catalog for CIA records. The CREST database (cia.gov/readingroom) holds declassified CIA documents, including released operational files and historical collections.

<!-- END SOURCE: source.explorer.cia.note -->

---

#### A named file series

*Mac. Since build 49 this wording and the next block's both live in `NamedFileSeriesRouting.swift`, shared by the two Source Explorer views; the next block shows instead when the series' name opens with the agency holding it.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NamedFileSeriesRouting.swift | lines: 384–385 | key: source.explorer.namedSeries.note -->

A named file series cited without a lot number. The citation does not state the holding repository, so no automated NARA Catalog query is available.

<!-- END SOURCE: source.explorer.namedSeries.note -->

---

#### A named file series the citation places with an agency

*Mac. New in build 49 (#1514): a Department of State series that is not the central files (the INR/IL, INR–NIE, Bundy and USUN files) and another agency's own series (`National Security Council, Carter Intelligence Files`) name their holder, so "does not state the holding repository" was false for them. Interpolated with the agency — the Department of State, the National Security Council, the Department of Defense. Keep the `\(holder)` placeholder; the sentence supplies "the" before it. Beside this note the provenance column no longer offers the link "Department of State records at the National Archives" (review round 1): the citation places the Department's own series it names with the Department and does not say whether any was accessioned since, and another agency's are not State records.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NamedFileSeriesRouting.swift | lines: 381–382 | key: source.explorer.namedSeries.note.held -->

A file series the citation attributes generally to the \(holder), cited without a lot number, so no automated NARA Catalog query is available.

<!-- END SOURCE: source.explorer.namedSeries.note.held -->

---

#### What a named file series is

*iPhone and iPad.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NamedFileSeriesRouting.swift | lines: 374–375 | key: source.explorer.namedSeries.explainer -->

A named file series cited without a lot number. The repository is not stated in the citation.

<!-- END SOURCE: source.explorer.namedSeries.explainer -->

---

#### What a named file series is, when the citation names its agency

*iPhone and iPad. New in build 49 (#1514), the twin of the Mac block above. Keep the `\(holder)` placeholder. Under it the panel no longer offers the link "Department of State records at the National Archives" (review round 1), as on the Mac.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NamedFileSeriesRouting.swift | lines: 371–372 | key: source.explorer.namedSeries.explainer.held -->

A file series the citation attributes generally to the \(holder), cited without a lot number.

<!-- END SOURCE: source.explorer.namedSeries.explainer.held -->

---

#### A country series

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.countrySeriesIntro | lines: 249–250 | key: source.explorer.countrySeries.intro | shared: iOS+macOS (single edit point) -->

This document is older than the Department’s Numerical File, which began in August 1906. The app matched its dateline and FRUS chapter to the digitized series below, and says how likely each one is. Open a roll and look for the document’s date.

<!-- END SOURCE: source.explorer.countrySeries.intro -->

#### The heading over the rolls

<!-- SOURCE: FRUSExplorer/SourceExplorer/SourceExplorerView.swift | SourceExplorerView.countrySeriesSection | lines: 1215–1216 | key: source.explorer.countrySeries.header.v2 | shared: iOS+macOS (the same key and text in MacSourceExplorerView.swift) -->

Digitized Department of State Records (to August 1906)

<!-- END SOURCE: source.explorer.countrySeries.header.v2 -->

#### A country series — under a roll whose title has the wrong year

*Added for L187 (your answer 957). The app shows a roll by its title in the NARA Catalog, and 165 of those titles misprint a year: General Read’s letter from Athens of August 3, 1876, is on a roll titled “Feb. 26-Aug. 19, 1878.” %@ is the days it covers: “February 26 to August 19, 1876,” or, across two years, “April 15, 1890, to March 31, 1891.”*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.misprintedRollTitle | lines: 270–271 | key: source.explorer.countrySeries.misprintedTitle %@ | shared: iOS+macOS (single edit point) -->

The NARA Catalog’s title for this roll misprints a year. The roll covers %@.

<!-- END SOURCE: source.explorer.countrySeries.misprintedTitle %@ -->

#### A country series — a roll that has no title

*Added for L214 (your answer 1106). The NARA Catalog calls 12 of the 93 rolls of our ministers’ letters from Central America “No Title,” so for 114 letters the app could say only that their filing couldn’t be predicted. Each goes by the first of these now, with the second under it. The first %@ is the days the roll covers, “January 4 to October 26, 1896,” and the second is whose list says so, “University of Colorado.”*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.rollName | lines: 278–278 | key: source.explorer.countrySeries.untitled.name | shared: iOS+macOS (single edit point) -->

Untitled roll

<!-- END SOURCE: source.explorer.countrySeries.untitled.name -->

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.untitledRoll | lines: 291–292 | key: source.explorer.countrySeries.untitled %@ %@ | shared: iOS+macOS (single edit point) -->

The NARA Catalog gives this roll no title. It covers %1$@, by the %2$@’s list of the film.

<!-- END SOURCE: source.explorer.countrySeries.untitled %@ %@ -->

---

#### A country series — the serial, on a despatch

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1327–1328 | key: source.explorer.countrySeries.serial %@ | shared: iOS+macOS (single edit point) -->

Despatch No. %@

*%@ is the serial FRUS prints above the document.*

<!-- END SOURCE: source.explorer.countrySeries.serial %@ -->

---

#### A country series — the serial's caption, on a despatch

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1342–1343 | key: source.explorer.countrySeries.serial.caption | shared: iOS+macOS (single edit point) -->

FRUS prints this number above the document. It’s the post’s own number for its despatch, not the National Archives’, so look for it on the images, beside the date.

<!-- END SOURCE: source.explorer.countrySeries.serial.caption -->

---

#### A country series — the serial, on an instruction

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1324–1325 | key: source.explorer.countrySeries.serial.instruction %@ | shared: iOS+macOS (single edit point) -->

Instruction No. %@

<!-- END SOURCE: source.explorer.countrySeries.serial.instruction %@ -->

---

#### A country series — the serial's caption, on an instruction

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1339–1340 | key: source.explorer.countrySeries.serial.instruction.caption | shared: iOS+macOS (single edit point) -->

FRUS prints this number above the document. It’s the Department’s own number for its instruction, not the National Archives’, so look for it on the images, beside the date.

<!-- END SOURCE: source.explorer.countrySeries.serial.instruction.caption -->

---

#### A country series — the serial, on a note or letter

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1330–1331 | key: source.explorer.countrySeries.serial.neutral %@ | shared: iOS+macOS (single edit point) -->

No. %@

<!-- END SOURCE: source.explorer.countrySeries.serial.neutral %@ -->

---

#### A country series — the serial's caption, on a note or letter

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1345–1346 | key: source.explorer.countrySeries.serial.neutral.caption | shared: iOS+macOS (single edit point) -->

FRUS prints this number above the document. It’s the sender’s own number, not the National Archives’, so look for it on the images, beside the date.

<!-- END SOURCE: source.explorer.countrySeries.serial.neutral.caption -->

---

#### A country series — why an instruction is Likely

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1930–1931 | key: centralFiles.rationale.instructionToChiefOfMission %@ %@ %@ %@ | shared: iOS+macOS (single edit point) -->

From the Department of State to %1$@, U.S. %2$@ to %3$@ (%4$@): an instruction.

*In order: the chief of mission's name as the Office of the Historian's register prints it, their role, the FRUS chapter's country, and the years of their tenure there.*

<!-- END SOURCE: centralFiles.rationale.instructionToChiefOfMission %@ %@ %@ %@ -->

---

#### A country series — why a minister’s letter is a despatch

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1801–1802 | key: centralFiles.rationale.despatchFromChiefOfMission %@ %@ %@ %@ | shared: iOS+macOS (single edit point) -->

From %1$@, U.S. %2$@ to %3$@ (%4$@), to the Department of State: a despatch.

*In order: the chief of mission's name as the Office of the Historian's register prints it, their role, the country, and the years of their tenure there. The country is the FRUS chapter's, as printed, or, in a foreign legation's chapter, the legation's.*

<!-- END SOURCE: centralFiles.rationale.despatchFromChiefOfMission %@ %@ %@ %@ -->

---

#### A country series — the U.S. legation to Mexico, writing from the United States

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | lines: 1808–1809 | key: centralFiles.rationale.legationToMexico | shared: iOS+macOS (single edit point) -->

The U.S. legation to Mexico was in the United States when this was written, so this is likely its despatch.

<!-- END SOURCE: centralFiles.rationale.legationToMexico -->

---

### 11.5 The Paris Peace Conference records (RG 256)

#### Why these are not RG 59

<!-- SOURCE: FRUSCoreKit/SourceExplorer/ParisPeaceRecords.swift | lines: 177–182 | key: source.explorer.parisPeace.provenance -->

The American Commission to Negotiate Peace kept its own decimal file, separate from the State Department’s. These records are Record Group 256, so the RG 59 central-file finding aids and filing manual do not describe them.

<!-- END SOURCE: source.explorer.parisPeace.provenance -->

---

#### Why the panel will not name a roll

<!-- SOURCE: FRUSCoreKit/SourceExplorer/ParisPeaceRecords.swift | lines: 192–198 | key: source.explorer.parisPeace.rolls -->

Microfilm publication M820 reproduces the series. Most of its 538 file units are digitized, each covering a range of decimal numbers. This panel does not say which one holds this document. The ranges overlap and are not always continuous, so use the index below to find it.

<!-- END SOURCE: source.explorer.parisPeace.rolls -->

---

### 11.6 Digitized scans

#### Digitized Scans — part of the class is scanned, and not this file

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.classOnlyPartlyScanned | lines: 340–341 | key: source.explorer.scans.classOnly.many | shared: iOS+macOS (single edit point) -->

NARA has scanned %1$@ file ranges in decimal class %2$@, but none covers %3$@. This class is only partly scanned.

<!-- END SOURCE: source.explorer.scans.classOnly.many -->

#### Digitized Scans — the same, where one range of the class is scanned

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.classOnlyPartlyScanned | lines: 338–339 | key: source.explorer.scans.classOnly.one | shared: iOS+macOS (single edit point) -->

NARA has scanned %1$@ file range in decimal class %2$@, but it doesn’t cover %3$@. This class is only partly scanned.

<!-- END SOURCE: source.explorer.scans.classOnly.one -->

---

---

#### Several ranges contain this file

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.overlappingScans | lines: 325–326 | key: source.explorer.scans.multiple | shared: iOS+macOS (single edit point) -->

NARA’s scans overlap here, and \(ranges) of its scanned file ranges cover \(fileIdentifier). The narrowest comes first, because it’s the most specific.

<!-- END SOURCE: source.explorer.scans.multiple -->

---

#### What a scan range does and does not tell you

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerPanels.swift | lines: 35–39 | key: source.explorer.scans.caveat -->

This is the scan of the file range the citation falls in, not of this document. The document is somewhere inside it.

<!-- END SOURCE: source.explorer.scans.caveat -->

---

### 11.7 Catalog evidence and manual searches

#### Matched on the record group alone

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CatalogQueryEvidence.swift | lines: 183–188 | key: source.explorer.nara.candidates.recordGroupOnly -->

Matched by keyword within record group \(recordGroup). The record group is the one cited; nothing here ties these records to the series cited. Check the series title and dates before citing.

<!-- END SOURCE: source.explorer.nara.candidates.recordGroupOnly -->

---

#### Matched on the collection name alone

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CatalogQueryEvidence.swift | lines: 190–195 | key: source.explorer.nara.candidates.collectionNameOnly -->

The app searched by the names of the library and the collection alone, so these records may not belong to the collection cited. Treat them as leads.

<!-- END SOURCE: source.explorer.nara.candidates.collectionNameOnly -->

---

#### An unverified manual search

<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 1367–1368 | key: source.explorer.manualSearch.unverified.detail -->

From a manual search. Not checked against the cited lot number or record group.

<!-- END SOURCE: source.explorer.manualSearch.unverified.detail -->

---

#### What an export says about a manual search

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CatalogQueryEvidence.swift | lines: 156–160 | key: source.explorer.manualSearch.exportCaveat -->

NOTE: Result of a manual free-text search. It has not been checked against the cited lot number or record group.

<!-- END SOURCE: source.explorer.manualSearch.exportCaveat -->

---

### 11.8 Related collections

#### Why these collections are listed together

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | lines: 770–771 | key: collection.detail.related.footer -->

These collections are cited in the same volumes as this one, in a list of sources or in a document’s source note. Each bar shows what share of the less-cited collection’s volumes cite both, and the largest share comes first. The same volume doesn’t mean the same documents.

<!-- END SOURCE: collection.detail.related.footer -->

#### Archival Collections — nothing matches the search

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionBrowserView.swift | CollectionBrowserView | lines: 207–208 | key: collection.browser.empty.detail | shared: iOS+macOS (single edit point) -->

No collection’s name, other spellings, or lot number matches your search.

<!-- END SOURCE: collection.browser.empty.detail -->

---

#### No related collections

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.noNeighbors | lines: 379–380 | key: source.explorer.related.empty.noNeighbors | shared: iOS+macOS (single edit point) -->

No other document in your indexed volumes cites this archival source. You can index more volumes and look again.

<!-- END SOURCE: source.explorer.related.empty.noNeighbors -->

---

#### This citation matched no collection

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.noNeighbors | lines: 368–369 | key: source.explorer.related.empty.unmatched | shared: iOS+macOS (single edit point) -->

The app can’t match this source note to other documents. It matches a lot number, a central-files number, a film number, a CIA job number, a series in a record group, or a library’s collection.

<!-- END SOURCE: source.explorer.related.empty.unmatched -->

#### Archival Neighbors in Source Explorer — a document with no source note

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.noNeighbors | lines: 371–372 | key: source.explorer.related.empty.noSourceNote | shared: iOS+macOS (single edit point) -->

This document has no source note, so the app can’t match it to other documents.

<!-- END SOURCE: source.explorer.related.empty.noSourceNote -->

#### Archival Neighbors in Source Explorer — the search index didn’t answer

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.neighborsUnavailable | lines: 386–387 | key: source.explorer.related.empty.failed | shared: iOS+macOS (single edit point) -->

The app couldn’t look for archival neighbors, because the search index didn’t answer. Close Source Explorer and open it again.

<!-- END SOURCE: source.explorer.related.empty.failed -->

#### Archival Neighbors — under a list that leaves out one

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.neighborsNotShown | lines: 437–438 | key: source.explorer.related.overflow.one | shared: iOS+macOS (single edit point) -->

Not shown: %@ more document that shares this source.

<!-- END SOURCE: source.explorer.related.overflow.one -->

#### Archival Neighbors — under a list that leaves out several

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.neighborsNotShown | lines: 439–440 | key: source.explorer.related.overflow.many | shared: iOS+macOS (single edit point) -->

Not shown: %@ more documents that share this source.

<!-- END SOURCE: source.explorer.related.overflow.many -->

---

#### A Subject-Numeric citation, and no other document matched to its file

*Shown under the Subject-Numeric File panel when the Archival Neighbors list is empty and the citation's file (`POL 27 VIET S`) was searched for: a note worded through the Department whose designation the app stored, or one worded through the National Archives whose designation the app reads as a class.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.noNeighbors | lines: 362–363 | key: source.explorer.related.empty.subjectNumeric | shared: iOS+macOS (single edit point) -->

This source note cites the Subject-Numeric File, and no other document in your indexed volumes cites the same file. You can index more volumes and look again.

<!-- END SOURCE: source.explorer.related.empty.subjectNumeric -->

---

#### A Subject-Numeric citation the app cannot match on

*Shown under the same panel when there was nothing to search for: a designation the app does not read as a class (`POL FR-US`, `ORG 4–COMM`, `AID (US) S VIET`), a citation that gives only its block of years, or a note whose first sentence the app reads another way. Indexing more volumes does not change it.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.noNeighbors | lines: 365–366 | key: source.explorer.related.empty.subjectNumeric.unkeyed | shared: iOS+macOS (single edit point) -->

This source note cites the Subject-Numeric File, but not in a form the app can match to other documents.

<!-- END SOURCE: source.explorer.related.empty.subjectNumeric.unkeyed -->

---

## 14. Short strings bumped since the build-42 pass — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### Archival analytics — the three counts

#### Documents counts how many published documents came out of…
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 393–394 | key: archival.info.weights.detail.v2 -->

Documents counts how many published documents came out of a collection. Volumes counts how many volumes drew on it at all. Unprinted pointers counts something else entirely: the times editorial footnotes point at material there that FRUS did not print. The first two measure where FRUS historians found the documents they printed; the third measures where they sent readers to learn more. They are never added together because they measure different things. Switching the count changes the order and, especially for unprinted pointers, changes which collections appear at all — a thousand collections that supplied documents have no editorial footnotes pointing to unpublished documents, and about a hundred and ninety collections appear only under such footnotes, having supplied no printed document. A collection named only in a volume’s front matter has volumes but no documents.

<!-- END SOURCE: archival.info.weights.detail.v2 -->

> Same string also in §9.6 — edit one copy only.

#### The three counts measure different things
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 392–392 | key: archival.info.weights.title.v2 -->

The three counts measure different things

<!-- END SOURCE: archival.info.weights.title.v2 -->

> Same string also in §9.6 — edit one copy only.

### Archival Flows — a document in two diagrams

#### A document can count in two diagrams

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 430–431 | key: archival.info.flows.twice.title | popover item title — the heading above is this string -->

A document can count in two diagrams

<!-- END SOURCE: archival.info.flows.twice.title -->

<!-- L208: it took the place of the item that said such citations are counted in neither diagram, with a number typed by hand. The page
     prints the number now, from the data. -->
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 432–433 | key: archival.info.flows.twice.detail -->

In the volumes for 1950 and later, many source notes name the State Department’s Central Files and then give the file’s number, as “Central Files, 751J.00/11–261” does. **Between collections** counts a document like that under Central Files. **Between collections and central files** counts it under 751J.00. There, a document counts under its collection only when its note gives no number.

<!-- END SOURCE: archival.info.flows.twice.detail -->

#### Some citations are read through an “Ibid.”

<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | key: archival.info.flows.ibid.title | popover item title — the heading above is this string -->

An “Ibid.” is followed, which is a reading

<!-- END SOURCE: archival.info.flows.ibid.title -->

<!-- The mixed-systems item's sibling in the same Flows ⓘ, never carried here before. The middle
     sentence is the honest claim — the app follows the editor's back-reference "the way a reader
     would, but it is a reading, not a quotation" — and the last sentence delegates the size of
     the effect to the chart rather than fixing a number in prose. Both must survive editing. -->
<!-- SOURCE: FRUSExplorer/Theme/FRUSTheme.swift | lines: 427–428 | key: archival.info.flows.ibid.detail -->

Some of these citations come from an “Ibid.” — the editor wrote the archive out once and then referred back to it. The app follows that back the way a reader would, but it is a reading, not a quotation. The share it accounts for is stated on the chart.

<!-- END SOURCE: archival.info.flows.ibid.detail -->


## 15. Archives Visits — the research-trip planner

*Build 44's flagship (#1086–#1097): an Archives Visit turns documents' source notes and their
footnotes' citations to unprinted material into a prioritized plan for a research trip. The prose
below is the feature's entire editorial voice — the names of its two counts, which the packet prints
too since row L175, your answer 818 (**published from this file** = the document's own source note;
**cited in footnotes** = a footnote citing something unprinted), and the rule
that the two counts are NEVER added are stated in the info popover and echoed by every footer.
Edits must keep those names consistent across all the blocks in this section, and must keep
the sparsity disclosure honest: such footnotes are on about 13% of the series' documents, most of them
from 1946 or later, so a plan of earlier documents may show few. The trip-packet sheet (15.6) predates
the feature but was rescoped by Phase 0 (#1088) and its empty states rewritten.*

### 15.1 The plan list, and the Mac manager window

#### Empty state — title
<!-- Shared: the same key is used by ArchiveVisitListView (iOS) and MacArchiveVisitManagerView. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitListView.swift | lines: 96–97 | key: archiveVisit.empty.title -->

No Archives Visits

<!-- END SOURCE: archiveVisit.empty.title -->

#### Empty state — detail
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitListView.swift | lines: 100–101 | key: archiveVisit.empty.detail -->

An Archives Visit uses information drawn from documents’ source notes and footnotes to generate a draft research-trip plan. Seed one from Source Explorer, Archival Neighbors, a collection, or a project — or start empty below.

<!-- END SOURCE: archiveVisit.empty.detail -->

#### Add to Archives Visit — its top line, for source notes and references

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 244–245 | key: archiveVisit.picker.adding.both.many | shared: iOS+macOS (single edit point) -->

Adding %1$@ documents: their archival sources and unprinted references, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.both.many -->

#### The same, with one document

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 242–243 | key: archiveVisit.picker.adding.both.one | shared: iOS+macOS (single edit point) -->

Adding %1$@ document: its archival source and unprinted references, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.both.one -->

#### Add to Archives Visit — its top line, for source notes alone

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 252–253 | key: archiveVisit.picker.adding.source.many | shared: iOS+macOS (single edit point) -->

Adding %1$@ documents: their archival sources, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.source.many -->

#### The same, with one document

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 250–251 | key: archiveVisit.picker.adding.source.one | shared: iOS+macOS (single edit point) -->

Adding %1$@ document: its archival source, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.source.one -->

#### Add to Archives Visit — its top line, for references alone

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 260–261 | key: archiveVisit.picker.adding.refs.many | shared: iOS+macOS (single edit point) -->

Adding %1$@ documents: their unprinted references, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.refs.many -->

#### The same, with one document

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.adding | lines: 258–259 | key: archiveVisit.picker.adding.refs.one | shared: iOS+macOS (single edit point) -->

Adding %1$@ document: its unprinted references, %2$@

<!-- END SOURCE: archiveVisit.picker.adding.refs.one -->

#### After it, from a collection’s page

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.fetchCitingDocumentsForPlan | lines: 703–704 | key: archiveVisit.basis.unit %@ | shared: iOS+macOS (single edit point) -->

from the documents that cite “%@”

<!-- END SOURCE: archiveVisit.basis.unit %@ -->

#### After it, from a collection’s page, where the app read only some of its documents

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.fetchCitingDocumentsForPlan | lines: 698–699 | key: archiveVisit.basis.unit.partial.many | shared: iOS+macOS (single edit point) -->

from the first %2$@ of %1$@ documents that cite “%3$@”

<!-- END SOURCE: archiveVisit.basis.unit.partial.many -->

#### The same, with one document

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.fetchCitingDocumentsForPlan | lines: 696–697 | key: archiveVisit.basis.unit.partial.one | shared: iOS+macOS (single edit point) -->

from the first %2$@ of %1$@ document that cites “%3$@”

<!-- END SOURCE: archiveVisit.basis.unit.partial.one -->

#### List footer — what a plan is
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitListView.swift | lines: 107–108 | key: archiveVisit.list.footer -->

An Archives Visit is an initial draft of a plan for consulting the records behind these documents — what to see, in what order, at which repository. The whole plan syncs to your other devices.

<!-- END SOURCE: archiveVisit.list.footer -->

#### Per-plan coverage line
<!-- Placeholder note: keep `\(indexed.formatted())` and `\(CountCopy.documents(seeds.count))` intact. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitListView.swift | lines: 177–178 | key: archiveVisit.coverage.v3 -->

\(indexed.formatted()) of \(CountCopy.documents(seeds.count)) indexed on this device

*The second interpolation is the plan's documents as a count and its noun — “1 document”, “1,204 documents” (#1374 review, round 1, where a one-document plan read “0 of 1 documents”).*

<!-- END SOURCE: archiveVisit.coverage.v3 -->

#### Mac manager — no selection
<!-- SOURCE: FRUSExplorer/TripPacket/MacArchiveVisitManagerView.swift | lines: 174–175 | key: archiveVisit.mac.noSelection.title -->

No Archives Visit Selected

<!-- END SOURCE: archiveVisit.mac.noSelection.title -->

<!-- SOURCE: FRUSExplorer/TripPacket/MacArchiveVisitManagerView.swift | lines: 178–179 | key: archiveVisit.mac.noSelection.detail -->

Create a plan, or choose one from the picker in the toolbar. Plans can also be seeded from Source Explorer, Archival Neighbors, a collection, or a project.

<!-- END SOURCE: archiveVisit.mac.noSelection.detail -->

#### Deleting a plan
<!-- Shared: the same key is used from the editor, the list, and the Mac manager (three call
     sites, one string each — a change to the defaultValue must be made in all three). The message
     draws the sync boundary: the plan's own data goes, from every device; documents and volumes
     are untouched. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitListView.swift | lines: 298–299 | key: archiveVisit.delete.message -->

This deletes the plan, its priority tiers, and its per-target notes — from your other devices too, after sync. Documents and volumes are untouched.

<!-- END SOURCE: archiveVisit.delete.message -->

### 15.2 The editor — its toolbar tooltips, coverage and derivation states

#### The summary line
<!-- Placeholder note: keep `\(ArchiveVisitCounts.targets(targets))` and `\(ArchiveVisitCounts.repositories(repositories))` intact. -->
<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | lines: 152–153 | key: archiveVisit.editor.summary.v3 -->

\(ArchiveVisitCounts.targets(targets)) across \(ArchiveVisitCounts.repositories(repositories)).

*Each interpolation is a count and its noun — “8 targets”, “1 repository” — grouped and singular at one (#1374), where this line had read “8 targets across 1 repositories.”*

<!-- END SOURCE: archiveVisit.editor.summary.v3 -->

#### The plan’s first line — none of its targets is at a repository

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: row L182 (your answer 966) gives the
> number of targets alone, in the block after these three. Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.editorSummary | key: archiveVisit.editor.summary.noRepository.many | shared: iOS+macOS (single edit point) -->

None of the %@ targets is placed at a repository.

<!-- END SOURCE: archiveVisit.editor.summary.noRepository.many -->

#### The same, with two targets

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: row L182 (your answer 966) gives the
> number of targets alone, in the block after these three. Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.editorSummary | key: archiveVisit.editor.summary.noRepository.two | shared: iOS+macOS (single edit point) -->

Neither of the 2 targets is placed at a repository.

<!-- END SOURCE: archiveVisit.editor.summary.noRepository.two -->

#### The same, with one target

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: row L182 (your answer 966) gives the
> number of targets alone, in the block after these three. Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.editorSummary | key: archiveVisit.editor.summary.noRepository.one | shared: iOS+macOS (single edit point) -->

The one target isn’t placed at a repository.

<!-- END SOURCE: archiveVisit.editor.summary.noRepository.one -->

#### The plan’s first line, where none of its targets is at a repository

*`%@` is the number of targets and its noun: “6 targets”, “1 target”. Where they are, the headings under it say: “At the Central Intelligence Agency”, or “Confirm before you travel”.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.editorSummary | lines: 149–150 | key: archiveVisit.editor.summary.targetsAlone %@ | shared: iOS+macOS (single edit point) -->

%@.

<!-- END SOURCE: archiveVisit.editor.summary.targetsAlone %@ -->

#### The Targets list — the group for records the Department of State still holds

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.stateDepartmentSectionHeading | lines: 73–73 | key: archiveVisit.section.stateDepartment | shared: iOS+macOS (single edit point) -->

Still at the Department of State

<!-- END SOURCE: archiveVisit.section.stateDepartment -->

#### Under that heading

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.stateDepartmentSectionNote | lines: 78–79 | key: archiveVisit.section.stateDepartment.note | shared: iOS+macOS (single edit point) -->

NARA says that the Department of State still holds its central files from 1980 on, and NARA sends requests for film numbers from P80 on there too. To see these records, send the Department a request under the Freedom of Information Act.

<!-- END SOURCE: archiveVisit.section.stateDepartment.note -->

#### The Targets list — the group for the CIA's records

*After the Department of State's group, in the plan and in the packet (row L182, your answer 950). Each job number that FRUS cites is a target in it.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.intelligenceSectionHeading | lines: 85–85 | key: archiveVisit.section.intelligence | shared: iOS+macOS (single edit point) -->

At the Central Intelligence Agency

<!-- END SOURCE: archiveVisit.section.intelligence -->

#### Under that heading

*With a link below it, in the plan, to CREST: “Browse CIA CREST Database”, as Source Explorer's button says.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCounts.swift | ArchiveVisitCounts.intelligenceSectionNote | lines: 90–91 | key: archiveVisit.section.intelligence.note | shared: iOS+macOS (single edit point) -->

The editors of FRUS found these records at the CIA, not at the National Archives. Look first in its CREST database, at cia.gov/readingroom, which holds declassified CIA documents. For a record that is not there, ask the CIA to review it for release, under the Freedom of Information Act or by mandatory declassification review, and give its job number, box, and folder.

<!-- END SOURCE: archiveVisit.section.intelligence.note -->

#### The CIA's records with no job number

*What the one target for them is called, before “, Central Intelligence Agency”. The others are called by their files and their number: “DDO Files, Job 79–01228A, Central Intelligence Agency”.*

<!-- SOURCE: FRUSCoreKit/TripPacket/TripPacketBuilder.swift | TripPacketBuilder.entryLabel | lines: 596–596 | key: archiveVisit.target.noJob | shared: iOS+macOS (single edit point) -->

No job number

<!-- END SOURCE: archiveVisit.target.noJob -->

#### How much of a plan is indexed here — some of it
<!-- Phase 4's honesty line: targets derive from the search index, so a document that isn't indexed here
     can silently contribute nothing. In the packet's words since row L175 (your answer 816), with one
     of the two sentences below after it. Placeholder note: keep %2$@, the plan's documents, and %1$@,
     the ones indexed here. -->
<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 55–56 | key: archiveVisit.editor.coverage.some.many | shared: iOS+macOS (single edit point) -->

Of the %2$@ documents this plan is built from, %1$@ are indexed on this device.

<!-- END SOURCE: archiveVisit.editor.coverage.some.many -->

#### How much of a plan is indexed here — one of its documents

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 53–54 | key: archiveVisit.editor.coverage.some.one | shared: iOS+macOS (single edit point) -->

Of the %2$@ documents this plan is built from, %1$@ is indexed on this device.

<!-- END SOURCE: archiveVisit.editor.coverage.some.one -->

#### After it, where several documents aren’t indexed

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 62–63 | key: archiveVisit.editor.coverage.missing.many | shared: iOS+macOS (single edit point) -->

Targets from the other %@ may be missing.

<!-- END SOURCE: archiveVisit.editor.coverage.missing.many -->

#### After it, where one document isn’t indexed

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 60–61 | key: archiveVisit.editor.coverage.missing.one | shared: iOS+macOS (single edit point) -->

Targets from the other document may be missing.

<!-- END SOURCE: archiveVisit.editor.coverage.missing.one -->

#### How much of a plan is indexed here — none of it

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 48–49 | key: archiveVisit.editor.coverage.none.many | shared: iOS+macOS (single edit point) -->

None of the %@ documents this plan is built from are indexed on this device, so their targets may be missing.

<!-- END SOURCE: archiveVisit.editor.coverage.none.many -->

#### How much of a plan is indexed here — its one document isn’t

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.coverage | lines: 46–47 | key: archiveVisit.editor.coverage.none.one | shared: iOS+macOS (single edit point) -->

The one document this plan is built from isn’t indexed on this device, so its targets may be missing.

<!-- END SOURCE: archiveVisit.editor.coverage.none.one -->

#### Deriving
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 534–535 | key: archiveVisit.editor.deriving -->

Deriving research targets from the plan’s documents…

<!-- END SOURCE: archiveVisit.editor.deriving -->

#### No documents seeded
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 872–873 | key: archiveVisit.editor.noSeeds.title -->

No documents seeded

<!-- END SOURCE: archiveVisit.editor.noSeeds.title -->

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 876–877 | key: archiveVisit.editor.noSeeds.detail -->

Seed this plan from Source Explorer, Archival Neighbors, or a collection. Each can add its documents to an Archives Visit. If the plan belongs to a project, choose Re-seed from Project in its menu.

<!-- END SOURCE: archiveVisit.editor.noSeeds.detail -->

#### Documents seeded, no targets derived
<!-- Two different empty states, and the difference is the diagnosis: `noTargets` means derivation
     ran and found no target; `allOff` means the reader switched every contribution off.
     Neither may be blurred into a generic "nothing here". -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1532–1533 | key: archiveVisit.editor.noTargets -->

The app finds no targets for these documents. Their volumes may not be indexed on this device, or what’s switched on for them may name no records. Look under Documents to see what each one offers.

<!-- END SOURCE: archiveVisit.editor.noTargets -->

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1529–1530 | key: archiveVisit.editor.allOff -->

Every document’s contributions are switched off — turn a document’s archival source or unprinted references back on under Documents.

<!-- END SOURCE: archiveVisit.editor.allOff -->

#### Toolbar tooltip — Filter
<!-- On the Mac the plan editor's toolbar draws Filter, Export packet, About research targets and
     the ⋯ menu as icons alone, so each one's tooltip is where it says what it does (#1378 and its
     review). This one names what the Filter menu narrows; keep it in step with the menu's four
     controls (Repository, Tier, Named In, Included only). -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.filterToolbarMenu | lines: 788–789 | key: archiveVisit.filter.menu.help | shared: macOS only -->

Narrow the Targets list by repository, by tier, or by where a target is named, or hide the targets excluded from the packet

<!-- END SOURCE: archiveVisit.filter.menu.help -->

#### Toolbar tooltip — Export packet
<!-- It names the three parts What to Include turns on by default and the sheet's two share
     buttons (Share, Share as PDF); keep it in step with both. The button's label, "Export packet",
     is shared with the iPhone menu's item and the Mac ⋯ menu's, and the macOS manual names it —
     keep all three one wording. SwiftUI draws a tooltip on the Mac alone: where iOS shows this
     button, it is VoiceOver's hint and nothing a sighted reader sees. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.exportToolbarItem | lines: 610–611 | key: archiveVisit.editor.export.help | shared: iOS+macOS (single edit point — the Mac's tooltip; VoiceOver's hint alone at regular width, on iPad and on a large iPhone in landscape) -->

Open this plan’s packet, with its research targets, repository visit-planning links, and inquiry email drafts, to share as plain text or as a PDF

<!-- END SOURCE: archiveVisit.editor.export.help -->

#### Toolbar tooltip — About research targets
<!-- It names what the §15.3 popover explains; keep it in step with that popover. As with Export
     packet, iOS reads it as VoiceOver's hint and draws nothing. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.infoToolbarItem | lines: 641–642 | key: archiveVisit.editor.about.help | shared: iOS+macOS (single edit point — the Mac's tooltip; VoiceOver's hint alone at regular width, on iPad and on a large iPhone in landscape) -->

What a research target is, what its two counts mean, and why they are never added

<!-- END SOURCE: archiveVisit.editor.about.help -->

#### Toolbar tooltip — ⋯
<!-- It lists the Mac ⋯ menu's items, Export packet first, because the menu is where the packet is
     when the window is too narrow to show its button. Mac only: iPad's ⋯ menu holds neither Export
     packet nor Rename. Re-seed from Project appears only for a plan that belongs to a project. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.moreToolbarItem | lines: 662–663 | key: archiveVisit.editor.more.help | shared: macOS only -->

Export packet, Rename, Priority Tiers, Duplicate, and Delete. A plan that belongs to a project also has Re-seed from Project.

<!-- END SOURCE: archiveVisit.editor.more.help -->

### 15.3 The info popover ("About research targets")

#### Title
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 803–804 | key: archiveVisit.info.title -->

About research targets

<!-- END SOURCE: archiveVisit.info.title -->

#### Body — the two claims, and the never-summed rule
<!-- The feature's defining paragraph. “The two counts are never added, because they answer different
     questions” is owner decision 1b's rule stated to the reader; the last sentence explains why a plan
     stays correct as volumes index (stored rows are only the reader's own tiers/notes/exclusions —
     everything else re-derives). Both must survive editing. The two names in it are the ones a target's
     row prints, and the packet (row L175, your answer 818). -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 806–807 | key: archiveVisit.info.body -->

A target is one archival unit, such as a lot file or a central-file class. “Published from this file” counts the documents whose own source notes name it. “Cited in footnotes” counts the footnotes that cite something there that FRUS doesn’t print. A target can have either or both, and the two counts are never added, because they answer different questions. One document can seed several targets, each prioritized on its own. A row is stored only once you give it a tier, a note, or an exclusion — the rest derives from the document seeds each time, so it always reflects the current app index.

<!-- END SOURCE: archiveVisit.info.body -->

#### The corpus sparsity disclosure
<!-- “One in eight” is 41,603 of the series' 321,749 documents, and 88% of those are from 1946 or later,
     measured over a full index at version 81 (row L175, your answer 816). If the index is ever rebuilt
     over a different corpus, measure both again. The footer under Documents (15.5) and both manuals
     give the same share, as 13%. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 809–810 | key: archiveVisit.info.sparsity -->

About one FRUS document in eight has a footnote that cites unprinted records the app can list as targets. Most of those documents are from 1946 or later, so a plan of earlier documents may show few.

<!-- END SOURCE: archiveVisit.info.sparsity -->

#### The measured local line
<!-- Phase 4's device-local companion: beside the corpus claim, never replacing it — the two
     describe different populations. Placeholder note: keep both `\(sparsity.…formatted())`
     interpolations intact. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1577–1580 | keys: archiveVisit.info.sparsity.measured.v2.one, archiveVisit.info.sparsity.measured.v2.many -->

**One:** On this device: %1$@ of %2$@ carries such references.

**More:** On this device: %1$@ of %2$@ carry such references.

<!-- END SOURCE: archiveVisit.info.sparsity.measured.v2.one/.many -->

### 15.4 Targets — tiers, orphans, substitution

#### Tiers footer
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1984–1985 | key: archiveVisit.tiers.footer -->

Targets without a tier stay in Unprioritized, always listed last. An unlabeled tier reads “Priority 1.”

<!-- END SOURCE: archiveVisit.tiers.footer -->

#### Delete Tier — the alert’s message
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitTierSheet.tierDeleteMessage(targets:) | lines: 1932–1939 | keys: archiveVisit.tiers.delete.message.none, archiveVisit.tiers.delete.message.one, archiveVisit.tiers.delete.message.many -->

**None:** It has no targets. Nothing is removed from the plan.

**One:** Its %@ target moves to Unprioritized. Nothing is removed from the plan.

**More:** Its %@ targets move to Unprioritized. Nothing is removed from the plan.

<!-- END SOURCE: archiveVisit.tiers.delete.message -->

#### An orphaned stored target
<!-- A stored row whose target nothing in the plan leads to on this device. The app can't tell why, so
     the text gives both reasons. “The app keeps your tier, note, or exclusion until you remove it” is
     the promise: they survive reseeding. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1454–1455 | key: archiveVisit.orphan.caption -->

None of this plan’s documents leads to this target on this device. A volume may not be indexed here, or you may have removed or switched off the document it came from. The app keeps your tier, note, or exclusion until you remove it.

<!-- END SOURCE: archiveVisit.orphan.caption -->

#### A stored target now part of another
<!-- A stored row that answers for a target another stored row is shown on (decision 62, A15): two
     targets the reader had set became one, as when a Department of State note citing a file with no
     subject number joins its file's target. The target shows its own row's tier, note and exclusion,
     or else the first created; this one is listed under Stored targets. %@ is the target's title, and
     the app moves the comma after it inside the closing quotation mark (row L169, your answer 728). -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1463–1464 | key: archiveVisit.superseded.caption %@ -->

This target is now part of “%@”, which shows its own tier, note, or exclusion. The app keeps the ones you gave this target until you remove it.

<!-- END SOURCE: archiveVisit.superseded.caption %@ -->

#### …when it had excluded its own target
<!-- Under the caption above, when the listed row had excluded the target it was. Its exclusion is
     kept with it and does not apply to the target it is now part of. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1476–1477 | key: archiveVisit.superseded.excluded -->

You excluded it from the packet when it was a target of its own.

<!-- END SOURCE: archiveVisit.superseded.excluded -->

#### A stored target whose documents are now in several

*Under Stored targets, for one whose documents are now in two targets, as those of “Box 70” are in two shipments (row L182, your answers 930 and 964). %@ is their names, each in quotation marks. The app moves the period after the last name inside its closing quotation mark.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.dividedCaption | lines: 203–204 | key: archiveVisit.divided.caption.two %@ | shared: iOS+macOS (single edit point) -->

The documents behind this target are now in 2 targets: %@. The app can’t tell which one you meant, so neither shows the tier, note, or exclusion you gave it. The app keeps it here until you remove it.

<!-- END SOURCE: archiveVisit.divided.caption.two %@ -->

#### …where they are in three or more

*%1$@ is how many targets, and %2$@ their names.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.dividedCaption | lines: 208–209 | key: archiveVisit.divided.caption %@ %@ | shared: iOS+macOS (single edit point) -->

The documents behind this target are now in %1$@ targets: %2$@. The app can’t tell which one you meant, so none of them shows the tier, note, or exclusion you gave it. The app keeps it here until you remove it.

<!-- END SOURCE: archiveVisit.divided.caption %@ %@ -->

#### …where there are more than four

*The list then names the first three, and ends with this: “A,” “B,” “C,” and 2 more.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.dividedCaption | lines: 197–197 | key: archiveVisit.divided.more %@ | shared: iOS+macOS (single edit point) -->

%@ more

<!-- END SOURCE: archiveVisit.divided.more %@ -->

#### Removing an orphan
<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.removeStoredMessage | lines: 219–220 | key: archiveVisit.orphan.remove.message | shared: iOS+macOS (single edit point) -->

This deletes its tier, note, or exclusion, from your other devices too, after sync. If the plan still leads to this target on another device, it stays there without them.

<!-- END SOURCE: archiveVisit.orphan.remove.message -->

#### Remove this stored target? — a target that became part of another

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.removeStoredMessage | lines: 222–223 | key: archiveVisit.superseded.remove.message %@ | shared: iOS+macOS (single edit point) -->

This deletes its tier, note, or exclusion, from your other devices too, after sync. “%@” keeps its own.

<!-- END SOURCE: archiveVisit.superseded.remove.message %@ -->

#### The digitized-substitute hint
<!-- Shown when some of the target's records are digitized or microfilmed. The rule is NARA's own, from
     its research-visit guidance. Keep the leading ⇄ glyph: it is the row's badge, and the packet's
     summary names it. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1157–1158 | key: archiveVisit.target.substitute -->

⇄ Some of these records are digitized or on microfilm. NARA requires you to read those copies instead of the originals.

<!-- END SOURCE: archiveVisit.target.substitute -->

#### A document with a digitized copy

*The line under each document in an opened target whose own file NARA has digitized or filmed. VoiceOver reads the words and leaves out the ⇄, here and in the line above.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.digitized | lines: 151–151 | key: archiveVisit.seeding.digitized | shared: iOS+macOS (single edit point) -->

⇄ Digitized or on microfilm

<!-- END SOURCE: archiveVisit.seeding.digitized -->

#### A lot stated apart inside a target
<!-- A target the National Archives holds under one series whose documents cite several lots, or a lot
     not every document cites (#1692): each lot heads its own boxes, records line and access line in
     the target's row. %1$@ is the lot as the first document citing it prints it; %2$@ is the count,
     “1 document” or “3 documents”. The lines under it are the packet's English sentences, with no key. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1175–1176 | key: archiveVisit.target.lot %@ %@ -->

Lot %1$@ — %2$@

<!-- END SOURCE: archiveVisit.target.lot %@ %@ -->

#### A target's boxes

*Under a target's counts, and under a lot's line where the target states its lots apart, in the plan and in the packet (row L182, your answers 930 and 949): the boxes of a National Archives series, a library's collection, a lot or an agency's own files. A line holds the boxes that are numbered together, under what the documents' source notes print before them. “1953–1955, classified general files: box 10.” “Brzezinski Material, Subject File: boxes 8, 34, 38, and 50.” %1$@ is the notes' own words, with a capital to open the line, and %2$@ is the box, or the list of them.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.boxes | lines: 83–84 | keys: archiveVisit.boxes.words.one %@ %@, archiveVisit.boxes.words.many %@ %@ | shared: iOS+macOS (single edit point) -->

**One box:** %1$@: box %2$@

**More:** %1$@: boxes %2$@

<!-- END SOURCE: archiveVisit.boxes.words.one %@ %@/.many %@ %@ -->

#### The same, where the notes print nothing before the box

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.boxes | lines: 78–79 | keys: archiveVisit.boxes.one %@, archiveVisit.boxes.many %@ | shared: iOS+macOS (single edit point) -->

**One box:** Box %@

**More:** Boxes %@

<!-- END SOURCE: archiveVisit.boxes.one %@/.many %@ -->

#### Show all boxes

*The button under the first six lines of a target's boxes in the plan, where there are more (row L182, your answer 949). The packet prints every line. It gives no number, since a line can hold one box or many, and one box can stand on two lines.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.showAllBoxes | lines: 106–106 | key: archiveVisit.boxes.showAll | shared: iOS+macOS (single edit point) -->

Show all boxes

<!-- END SOURCE: archiveVisit.boxes.showAll -->

#### Documents whose notes print no box

*Under the boxes, where some of a target's notes print a box and some don't. %@ is “1 document” or “11 documents”. A target with no box in any note says nothing about boxes, and in the packet a central file says why instead.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.withoutBox | lines: 96–96 | key: archiveVisit.boxes.none %@ | shared: iOS+macOS (single edit point) -->

FRUS gives no box for %@.

<!-- END SOURCE: archiveVisit.boxes.none %@ -->

#### Records that FRUS cites in Suitland

*Under a target's boxes, in the plan and in the packet, in the warning color on screen (row L182): the source notes of its documents place them at the Washington National Records Center. The app lists such a target under the National Archives at College Park, whose staff can say where the records are. The second form is for a target only some of whose documents are cited there: “3 of these 6 documents”.*

<!-- SOURCE: FRUSCoreKit/TripPacket/ArchiveVisitCopy.swift | ArchiveVisitCopy.recordsCenter | lines: 121–125 | keys: archiveVisit.recordsCenter.all, archiveVisit.recordsCenter.some %@ %@ | shared: iOS+macOS (single edit point) -->

**All of them:** FRUS cites these records at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now.

**Some:** FRUS cites %1$@ of these %2$@ documents at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now.

<!-- END SOURCE: archiveVisit.recordsCenter.all/.some %@ %@ -->

#### An inherited (Ibid.) seeding
<!-- The W-1b rule surfacing in the seeding detail: the citation names no file of its own, and the row
     says so rather than presenting the reading as a quotation. The source cited before it can be in the
     footnote before, earlier in the same footnote, or the document's own source note. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1294–1295 | key: archiveVisit.seeding.inherited -->

This footnote cites the file as “Ibid.,” which refers to the source cited before it.

<!-- END SOURCE: archiveVisit.seeding.inherited -->

### 15.5 The Documents tab

#### Footer — the two switches
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1554–1555 | key: archiveVisit.documents.footer -->

Each document contributes through two kinds of annotation: its own source note and its footnotes’ citations to unprinted material. References beyond FRUS exist on only about 13% of documents, and the control discloses when only one annotation type can provide Archives Visits research targets.

<!-- END SOURCE: archiveVisit.documents.footer -->

#### A document whose volume isn’t indexed on this device

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.SeedFacts | lines: 187–188 | key: archiveVisit.document.notIndexed | shared: iOS+macOS (single edit point) -->

This volume isn’t indexed on this device, so the app can’t read this document’s notes

<!-- END SOURCE: archiveVisit.document.notIndexed -->

#### A document with no source note

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.SeedFacts | lines: 170–171 | key: archiveVisit.document.noSource | shared: iOS+macOS (single edit point) -->

This document carries no source note

<!-- END SOURCE: archiveVisit.document.noSource -->

#### A document whose footnotes add no targets

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | ArchiveVisitEditorView.SeedFacts | lines: 178–179 | key: archiveVisit.document.noRefs | shared: iOS+macOS (single edit point) -->

This document’s footnotes cite no unprinted records that the app can list as targets

<!-- END SOURCE: archiveVisit.document.noRefs -->

### 15.6 The trip-packet sheet

*Phase 0 (#1088) rescoped the packet to the documents the reader has actually engaged with, and
rewrote its empty states so each names its real cause. The two causes are distinct diagnoses —
no documents in the plan, no search index yet — and an edit must not collapse them into one
generic message. There was a third, "This collection’s search can’t run yet", for a packet built
straight from a smart collection; no screen could open one, so lane HYG (2026-10-01, #1423) deleted
that path and its two strings.*

#### The page’s title, on iPhone and iPad
<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | TripPacketSheet.body | lines: 224–224 | key: packet.page.title | shared: iOS only -->

Packet

*Since row L200 the packet is the next page of the visit’s own sheet there, and Back goes to the visit (your answer 1086). On the Mac it’s a sheet still, titled Archives Visit.*

<!-- END SOURCE: packet.page.title -->

#### Empty — no documents to plan over
<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | lines: 283–284 | key: packet.empty.noDocuments.message -->

This plan has no documents. Add some, and the packet will list the records behind them.

<!-- END SOURCE: packet.empty.noDocuments.message -->

#### Empty — the index is not ready
<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | lines: 269–270 | key: packet.empty.noIndex.title -->

The search index isn’t ready

<!-- END SOURCE: packet.empty.noIndex.title -->

<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | lines: 273–274 | key: packet.empty.noIndex.message -->

The packet reads source notes from the search index, which isn’t available yet. Finish indexing and try again.

<!-- END SOURCE: packet.empty.noIndex.message -->

#### The research-topic field captions
<!-- Two states of one caption. The seeded form's second sentence is a privacy boundary — the
     drafts send what the reader writes HERE, never the stored project note — and must survive.
     Since #1366 the seeded form shows only while the field still reads the plan's project's
     research question (a plan copies it when it is created); before, the sheet was never told
     the question and this form could not appear. -->
<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | lines: 429–430 | key: packet.topic.caption.seeded -->

Seeded from your project’s research question — edit freely. The drafts include what you write here, never the stored note.

<!-- END SOURCE: packet.topic.caption.seeded -->

<!-- SOURCE: FRUSExplorer/TripPacket/TripPacketSheet.swift | lines: 431–432 | key: packet.topic.caption.unseeded -->

The inquiry drafts include what you write here.

<!-- END SOURCE: packet.topic.caption.unseeded -->

#### Re-seed from Project — offering the project's question to the topic
<!-- #1366. A plan copies its project's research question into the inquiry topic when it is
     created; Re-seed from Project (the plan editor's menu) is the only way the project's CURRENT
     question reaches it afterwards. It writes the question into an empty topic and says so with
     the toast below — the topic lives in the packet sheet, not on the editor's screen — and asks
     with the message below before replacing a topic that says something else. It asks even when
     that topic is only the project's old question: the plan keeps no record of what it was seeded
     with, so the question must not claim the reader wrote it — neither the message nor the cancel
     button below. It is an alert rather than a confirmation dialog, which iPad drew as a popover
     pointing at the whole editor; iPad centres the alert (checked on screen), and the Mac shows an
     alert as a sheet on the editor's window (not checked on screen). The menu offers Re-seed from
     Project only while the plan's project exists. Each quoted text ends a paragraph of its own:
     a research question ends in "?", and a sentence that went on after the quotation printed a
     full stop after it (#1366 review, round 2) — keep each closing ” at the end of its paragraph.
     Placeholder note: keep `\(pending.question)` and `\(pending.current)` intact. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 436–437 | key: archiveVisit.reseed.topic.message -->

The project’s research question now reads:

“\(pending.question)”

This plan’s inquiry drafts include:

“\(pending.current)”

Replace the topic with the question?

<!-- END SOURCE: archiveVisit.reseed.topic.message -->

<!-- The question's cancel button. It read "Keep My Topic" until the #1366 review: the topic it
     keeps may be the project's old question, which the reader never wrote. -->
<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 429–430 | key: archiveVisit.reseed.topic.keep -->

Keep Current Topic

<!-- END SOURCE: archiveVisit.reseed.topic.keep -->

<!-- SOURCE: FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift | lines: 1767–1768 | key: archiveVisit.reseed.topic.filled -->

The inquiry topic now reads the project’s research question.

<!-- END SOURCE: archiveVisit.reseed.topic.filled -->

### 15.7 The packet's own text, and where to review it

*The packet's sentences have no blocks here, and cannot: the exporter writes them as English literals, by design
(#830), because its letters go to U.S. archives staff and its quotations are NARA's own words, so there is no key for a
block to name. Row Copy-5 (2026-12-09) rewrote them to the voice guide. The proof `Proofs/trip-packet.md` prints them
as a reader gets them: the whole plan with every deliverable, and one repository's slice. Review them there.
`ExportProofTests` rewrites that proof after any change to `FRUSCoreKit/TripPacket/`. The inquiry's topic placeholder
is the one keyed string the packet prints, and its block is in `08-Reading-Research-Collections.md`.*

---

## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.3 Archival Analytics

*Captions, pointers and the Network mode's grouping sentences, plus the gloss popover's explanation of why one filing code can name several places. §9 carries the rest of this dashboard.*

#### Footer — This list leaves out the Central Files cited without…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.fullListFooter | lines: 330–331 | key: archival.allUnits.footer.umbrella -->

This list leaves out the Central Files cited without years, as the chart does.

<!-- END SOURCE: archival.allUnits.footer.umbrella -->

#### Footer — the full list’s first sentence

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.fullListFooter | lines: 327–328 | key: archival.allUnits.footer.v2 %@ | shared: iOS+macOS (single edit point) -->

Ranked by %@, as in the chart. *(“Ranked by documents, as in the chart.”)*

<!-- END SOURCE: archival.allUnits.footer.v2 %@ -->

#### Far more of these source notes name a central-file number…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.switchLens | lines: 164–165 | key: archival.denominator.tryClasses -->

Far more of these source notes name a central-file number than a collection. To rank those, set **Show** to **Central-file classes**.

<!-- END SOURCE: archival.denominator.tryClasses -->

#### Far more of these source notes name a collection than a…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.switchLens | lines: 167–168 | key: archival.denominator.tryCollections -->

Far more of these source notes name a collection than a central-file number. To rank those, set **Show** to **Named collections**.

<!-- END SOURCE: archival.denominator.tryCollections -->

#### The chart ranks related files together… Their counts add up…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.groupsCaption | lines: 291–292 | key: archival.families.caption.documents -->

The chart ranks related files together, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. Open a group for each file’s full number, which a pull slip needs. Their counts add up to the group’s bar. *(Under **Files in These Groups**, when the chart counts documents or unprinted pointers.)*

<!-- END SOURCE: archival.families.caption.documents -->

#### The chart ranks related files together… Their counts don’t…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.groupsCaption | lines: 289–290 | key: archival.families.caption.volumes -->

The chart ranks related files together, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. Open a group for each file’s full number, which a pull slip needs. Their counts don’t add up to the group’s bar, because a volume that cites two of its files counts once for the group. *(The same, when it counts volumes.)*

<!-- END SOURCE: archival.families.caption.volumes -->

#### Files with no subject number
*The reading beside a family that is a category alone, such as `POL` or `AID (US)`, in the Central-file classes ranking and in the Network's subject-numeric families (index version 69). Its files are the ones cited with a category and a country and no subject number between them, `POL US-USSR`; each is listed under the family with its country.*

<!-- SOURCE: FRUSCoreKit/Analytics/SubjectNumericLabelTable.swift | SubjectNumericLabelTable.gloss | lines: 235–236 | key: archival.classLabel.noSubjectNumber -->

Files with no subject number

<!-- END SOURCE: archival.classLabel.noSubjectNumber -->

#### A file on a country’s export trade
*Added for L187 (your answers 934 and 957). From 1950 to 1963 the State Department filed a country’s export trade under 400, with the country after the point. The country’s name comes first, as in “United States — Export controls” for `400.119`. Three of the five are the exporter’s own measures, by the filing manuals’ headings, and the last two can stand alone, for a file on every country’s trade.*

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileReading.swift | DecimalClassLabelTable.reading(of:by:) | lines: 395–395 | key: archival.classLabel.exportTrade -->

Export trade

<!-- END SOURCE: archival.classLabel.exportTrade -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalClassLabelTable.swift | DecimalClassLabelTable.exportSubject | lines: 245–245 | key: archival.classLabel.exportDuties -->

Export duties and subsidies

<!-- END SOURCE: archival.classLabel.exportDuties -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalClassLabelTable.swift | DecimalClassLabelTable.exportSubject | lines: 246–246 | key: archival.classLabel.armsTraffic -->

Arms traffic

<!-- END SOURCE: archival.classLabel.armsTraffic -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalClassLabelTable.swift | DecimalClassLabelTable.exportSubject | lines: 247–247 | key: archival.classLabel.exportControls -->

Export controls

<!-- END SOURCE: archival.classLabel.exportControls -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalClassLabelTable.swift | DecimalClassLabelTable.exportSubject | lines: 249–249 | key: archival.classLabel.tradeRelations -->

Trade relations

<!-- END SOURCE: archival.classLabel.tradeRelations -->

#### A file on two countries
*Added for L209 (your answers 971, 1051 and 1053 to 1055). A number such as `724.3415` gives two countries, Bolivia and Paraguay, and a subject. The app read the second country only where nothing followed it, and read no claim, extradition or protection of citizens at all. Where the two countries stand alike, the name has both. Where one is the place and the other is whose case it is, the name says which is which. The word for the second is an adjective for 39 countries, and a country without one is named. Code 00 is The World, wherever it stands.*

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.both | lines: 83–83 | key: archival.classLabel.relations %@ %@ -->

%1$@ and %2$@ *(“China and Japan,” for `793.94`. Until L209 this had no block.)*

<!-- END SOURCE: archival.classLabel.relations %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.named | lines: 89–89 | key: archival.classLabel.subject %@ %@ -->

%1$@ — %2$@ *(“Bolivia and Paraguay — Boundary questions. Composition of differences,” for `724.3415`. The words after the dash are the State Department’s, from its filing manuals, but for the headings you shortened. Until L209 this had no block.)*

<!-- END SOURCE: archival.classLabel.subject %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 222–223 | key: archival.classLabel.protection %@ %@ -->

Protection of %1$@ interests in %2$@ *(“Protection of American interests in Mexico,” for `312.11`.)*

<!-- END SOURCE: archival.classLabel.protection %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 224–225 | key: archival.classLabel.protection.named %@ %@ -->

Protection of interests of %1$@ in %2$@ *(The same for a country with no adjective: “Protection of interests of the Ryukyu Islands in Japan — Welfare and whereabouts,” for `294.94C22`.)*

<!-- END SOURCE: archival.classLabel.protection.named %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 231–231 | key: archival.classLabel.claims -->

Claims *(After the dash, where a file is on the claims of both: “United States and Mexico — Claims,” for `411.12`.)*

<!-- END SOURCE: archival.classLabel.claims -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 233–234 | key: archival.classLabel.claims %@ %@ -->

%1$@ claims against %2$@ *(“American claims against Mexico,” for `412.11`.)*

<!-- END SOURCE: archival.classLabel.claims %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 235–236 | key: archival.classLabel.claims.named %@ %@ -->

Claims against %1$@ by %2$@ *(The same for a country with no adjective: “Claims against Nicaragua by The World,” for `417.00`.)*

<!-- END SOURCE: archival.classLabel.claims.named %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 239–239 | key: archival.classLabel.reparations -->

Reparations *(After the dash, for the files the Department marked with an R: “Claims against Germany by The World — Reparations,” for `462.00R296`.)*

<!-- END SOURCE: archival.classLabel.reparations -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 243–243 | key: archival.classLabel.extradition -->

Extradition *(After the dash, where a file is on both countries’ extraditions, or a treaty: “United States and Greece — Extradition,” for `211.68`.)*

<!-- END SOURCE: archival.classLabel.extradition -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.name(of:) | lines: 244–245 | key: archival.classLabel.extradition %@ %@ -->

Extradition from %1$@ to %2$@ *(“Extradition from Egypt to the United States,” for `283.11`.)*

<!-- END SOURCE: archival.classLabel.extradition %@ %@ -->

#### A file on a World War
*Added for L209 (your answers 976 and 1054). The Department filed World War I under `763.72`, which is Austria and Serbia, and World War II under `740.0011`, which is Europe and The World. The app calls those files by the war. `EW` and `PW` are the Department’s marks for the war in Europe and in the Pacific, and the other initials are bodies, which stand after a dash: “World War II — European Advisory Commission.” The plain `740.0011` is not the war’s, since it holds Locarno and the Four Power Pact, and it keeps the manual’s heading.*

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 285–285 | key: archival.classLabel.war.first -->

World War I *(`763.72`, and with a subject “World War I — Neutrality,” for `763.72111`.)*

<!-- END SOURCE: archival.classLabel.war.first -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 299–299 | key: archival.classLabel.war.second -->

World War II *(“World War II — Termination of war,” for `740.00119`.)*

<!-- END SOURCE: archival.classLabel.war.second -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 301–301 | key: archival.classLabel.war.europe -->

World War II in Europe *(`740.0011-EW`.)*

<!-- END SOURCE: archival.classLabel.war.europe -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 302–302 | key: archival.classLabel.war.pacific -->

World War II in the Pacific *(`740.0011-PW`.)*

<!-- END SOURCE: archival.classLabel.war.pacific -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 303–303 | key: archival.classLabel.war.eac -->

European Advisory Commission *(`EAC`.)*

<!-- END SOURCE: archival.classLabel.war.eac -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 304–304 | key: archival.classLabel.war.feac -->

Far Eastern Advisory Commission *(`FEAC`.)*

<!-- END SOURCE: archival.classLabel.war.feac -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 305–305 | key: archival.classLabel.war.aci -->

Advisory Council for Italy *(`ACI`.)*

<!-- END SOURCE: archival.classLabel.war.aci -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 306–306 | key: archival.classLabel.war.mpc -->

Military-Political Commission *(`MPC`.)*

<!-- END SOURCE: archival.classLabel.war.mpc -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 306–307 | key: archival.classLabel.war.lcc -->

London Political Warfare Coordinating Committee *(`LCC`.)*

<!-- END SOURCE: archival.classLabel.war.lcc -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 309–309 | key: archival.classLabel.war.arnc -->

Inter-American Neutrality Committee *(`ARNC`.)*

<!-- END SOURCE: archival.classLabel.war.arnc -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.war(of:) | lines: 310–310 | key: archival.classLabel.war.ar -->

Neutrality: American republics *(`AR`.)*

<!-- END SOURCE: archival.classLabel.war.ar -->

#### Other names that find a World War’s file
*Added for L209. The list you choose a file from in Flows finds one by these too, and says which it matched. They are what the volumes print for the file, or a body’s other name.*

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.searchNames(of:) | lines: 335–335 | key: archival.classLabel.war.first.printed -->

European War *(for `763.72` and what begins with it.)*

<!-- END SOURCE: archival.classLabel.war.first.printed -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.searchNames(of:) | lines: 331–331 | key: archival.classLabel.war.europe.printed -->

European War 1939 *(for a number marked `EW`.)*

<!-- END SOURCE: archival.classLabel.war.europe.printed -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.searchNames(of:) | lines: 332–332 | key: archival.classLabel.war.pacific.printed -->

Pacific War *(for a number marked `PW`.)*

<!-- END SOURCE: archival.classLabel.war.pacific.printed -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.searchNames(of:) | lines: 333–333 | key: archival.classLabel.war.feac.later -->

Far Eastern Commission *(for `FEAC`, by the commission’s later name.)*

<!-- END SOURCE: archival.classLabel.war.feac.later -->

<!-- SOURCE: FRUSCoreKit/Analytics/DecimalFileNames.swift | DecimalClassLabelTable.Schedule.searchNames(of:) | lines: 334–334 | key: archival.classLabel.war.mpc.printed -->

Political-Military Commission *(for `MPC`, as some volumes have it.)*

<!-- END SOURCE: archival.classLabel.war.mpc.printed -->

#### Footnotes in the %1$@ for %2$@ cite unprinted material in…
<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.rankingCaption | lines: 197–198 | key: archival.ranking.caption.pointers.v2 %@ %@ %@ -->

Footnotes in the %1$@ for %2$@ cite unprinted material in %3$@. *(In place of the caption’s first sentence when the chart counts unprinted pointers.)*

<!-- END SOURCE: archival.ranking.caption.pointers.v2 %@ %@ %@ -->

#### When one collection entered the published record, and how…
<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.perCollectionTimingPointer | lines: 1335–1336 | key: archival.collections.timingPointer -->

When one collection entered the published record, and how long the editors kept returning to it, is on that collection’s own record, under Cited Over Time.

<!-- END SOURCE: archival.collections.timingPointer -->

#### The app couldn’t read its data on unprinted material, so you…
<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.collectionsConditionalCaveats | lines: 1381–1382 | key: archival.caveats.noExternalIndex -->

The app couldn’t read its data on unprinted material, so you can’t count unprinted pointers.

<!-- END SOURCE: archival.caveats.noExternalIndex -->

#### Where these figures come from, what each count measures…
<!-- SOURCE: FRUSExplorer/Analytics/ArchivalAnalyticsView.swift | ArchivalAnalyticsView.methodPointer | lines: 1393–1394 | key: archival.caveats.pointer -->

Where these figures come from, what each count measures, and how coverage changes by era — in About These Figures, above.

<!-- END SOURCE: archival.caveats.pointer -->

#### The card for a group of partners

*On the Network, when you select a group’s wedge: its heading names who holds the records, and one of these sentences follows, one for each state a group can be in (row L169, your answer 738). Until then one sentence served every group with a partner, “5 of this focus’s 23 partners are held by department of state. Strongest: …”, which picked out a partner where every one shares the same number and gave a group’s strongest as though it were the whole graph’s. A name longer than 80 characters is cut and ends in “…”, and a name loses the period, colon or comma its volume’s list printed after it, but for an abbreviation’s period: “Rusk Files:” is Rusk Files here, and “Washington, D.C.” is as it was.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 530–531 | key: archival.network.group.sentence.several.leader %@ %@ %@ %@ -->

The full graph shows %1$@ partners, %2$@ of them in this group. Of those %2$@, %3$@ shares the most volumes: %4$@. *(Some of the graph’s partners, one of which shares the most volumes. The second sentence speaks of the group alone, since a partner outside it may share more.)*

<!-- END SOURCE: archival.network.group.sentence.several.leader %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 535–536 | key: archival.network.group.sentence.several.tie %@ %@ %@ %@ %@ -->

The full graph shows %1$@ partners, %2$@ of them in this group. Of those %2$@, %3$@ is one of %4$@ that share the most volumes: %5$@ each. *(The same, where some tie for the most.)*

<!-- END SOURCE: archival.network.group.sentence.several.tie %@ %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 525–526 | key: archival.network.group.sentence.several.same %@ %@ %@ -->

The full graph shows %1$@ partners, %2$@ of them in this group, with %3$@ each. *(The same, where all share one number. The last is that number with its noun: 14 shared volumes.)*

<!-- END SOURCE: archival.network.group.sentence.several.same %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 520–521 | key: archival.network.group.sentence.one %@ %@ %@ -->

The full graph shows %1$@ partners, 1 of them in this group: %2$@, with %3$@. *(One of the graph’s partners.)*

<!-- END SOURCE: archival.network.group.sentence.one %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 487–488 | key: archival.network.group.sentence.only %@ %@ -->

The full graph shows 1 partner, and it’s in this group: %1$@, with %2$@. *(The graph’s only partner.)*

<!-- END SOURCE: archival.network.group.sentence.only %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 496–497 | key: archival.network.group.sentence.both.leader %@ %@ -->

The full graph shows 2 partners, both in this group. %1$@ shares the most volumes: %2$@. *(Both of a graph’s two partners.)*

<!-- END SOURCE: archival.network.group.sentence.both.leader %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 492–493 | key: archival.network.group.sentence.both.same %@ -->

The full graph shows 2 partners, both in this group, with %@ each. *(Both, sharing one number.)*

<!-- END SOURCE: archival.network.group.sentence.both.same %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 506–507 | key: archival.network.group.sentence.all.leader %@ %@ %@ -->

The full graph shows %1$@ partners, all in this group. %2$@ shares the most volumes: %3$@. *(Every one of the graph’s partners, three or more.)*

<!-- END SOURCE: archival.network.group.sentence.all.leader %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 511–512 | key: archival.network.group.sentence.all.tie %@ %@ %@ %@ -->

The full graph shows %1$@ partners, all in this group. %2$@ is one of %3$@ that share the most volumes: %4$@ each. *(The same, where some tie for the most.)*

<!-- END SOURCE: archival.network.group.sentence.all.tie %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 501–502 | key: archival.network.group.sentence.all.same %@ %@ -->

The full graph shows %1$@ partners, all in this group, with %2$@ each. *(The same, where all share one number.)*

<!-- END SOURCE: archival.network.group.sentence.all.same %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 468–469 | key: archival.network.group.sentence.none.lower -->

No partner in this group has a link strong enough to show. Lower “Show links above” to look for weaker ones. *(No partner in the group.)*

<!-- END SOURCE: archival.network.group.sentence.none.lower -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.networkGroup(_:in:canLowerThreshold:locale:) | lines: 470–471 | key: archival.network.group.sentence.none -->

No partner in this group has a link strong enough to show. *(The same, with the slider already at its lowest.)*

<!-- END SOURCE: archival.network.group.sentence.none -->

#### Only this group is drawn, and the rings now mark shares…
<!-- SOURCE: FRUSExplorer/Analytics/ArchivalNetworkView.swift | ArchivalNetworkView.groupCard | lines: 837–838 | key: archival.network.group.rescaled -->

Only this group is drawn, and the rings now mark shares of its own strongest link. So don’t compare these distances with the full graph’s.

<!-- END SOURCE: archival.network.group.rescaled -->

#### A central file whose number names other places too
*Amended for L214 (your answer 1102). Several places can share a number, so a line under a file’s name says what else it names, in All Classes, in Browse’s Archives, and on a file’s card in Flows. Until L214 it stood after the name and said “and 1 other,” which read as one more subject: “Cuba — Financial conditions and 1 other.” That had no block. The first of these is for one other place, “61 also names Russia,” and the second for more, “11F also names 4 other places,” which opens their list. A saved table has the same words in parentheses.*

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.alsoNames(number:places:) | lines: 673–673 | key: archival.gloss.alsoNames.one %@ %@ -->

%1$@ also names %2$@

<!-- END SOURCE: archival.gloss.alsoNames.one %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.alsoNames(number:places:) | lines: 676–676 | key: archival.gloss.alsoNames.many %@ %@ -->

%1$@ also names %2$@ other places

<!-- END SOURCE: archival.gloss.alsoNames.many %@ %@ -->

#### Under that list — One number can stand for several places…
<!-- SOURCE: FRUSExplorer/Analytics/GlossAlternatesLink.swift | GlossAlternatesLink.alternatesList | lines: 83–84 | key: archival.gloss.alsoNames.why -->

One number can stand for several places. The Department filed a territory under the number of the power that held it, and its manuals list a country’s other names there too.

<!-- END SOURCE: archival.gloss.alsoNames.why -->


#### Measure detail — shared documents not known (a fragment)

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift | key: archival.measure.detail.documents.uncounted -->

shared documents not known

<!-- END SOURCE: archival.measure.detail.documents.uncounted -->

### 18.9 Source Explorer and the NARA Catalog

*Central-file routing rationales (the sentence that says why a document went to the series it did), the NARA lookup's strategy hints and key warnings, and the collection record's timeline narratives and footers. §11 carries the panel prose already mirrored.*

#### No document in your indexed volumes cites this archival…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.emptyNeighborsList | lines: 426–427 | key: archivalNeighbors.empty.detail | shared: iOS+macOS (single edit point) -->

No document in your indexed volumes cites this archival source. You can index more volumes and look again.

<!-- END SOURCE: archivalNeighbors.empty.detail -->

#### No document in this scope cites this archival source.…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.emptyNeighborsList | lines: 423–424 | key: archivalNeighbors.empty.detail.scoped | shared: iOS+macOS (single edit point) -->

No document in this scope cites this archival source. Choose All volumes to search everything you’ve indexed.

<!-- END SOURCE: archivalNeighbors.empty.detail.scoped -->

#### An empty Archival Neighbors list — opened from a document, in one volume or subseries

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.emptyNeighborsList | lines: 418–419 | key: archivalNeighbors.empty.scoped.document | shared: iOS+macOS (single edit point) -->

No other document in this scope cites this archival source. Choose All volumes to search everything you’ve indexed.

<!-- END SOURCE: archivalNeighbors.empty.scoped.document -->

#### An empty Archival Neighbors list — the document gives nothing to match on

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.emptyNeighborsList | lines: 412–413 | key: archivalNeighbors.empty.unmatched | shared: iOS+macOS (single edit point) -->

The app can’t match this document to others. For that, it needs a source note with a lot number, a central-files number, a film number, a CIA job number, a series in a record group, or a library’s collection.

<!-- END SOURCE: archivalNeighbors.empty.unmatched -->

#### An empty Archival Neighbors list — the search index didn’t answer

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerCopy.swift | SourceExplorerCopy.emptyNeighborsList | lines: 415–416 | key: archivalNeighbors.empty.failed | shared: iOS+macOS (single edit point) -->

The app couldn’t look for archival neighbors, because the search index didn’t answer. Close this list and open it again.

<!-- END SOURCE: archivalNeighbors.empty.failed -->

#### Archival Neighbors — the last button

<!-- SOURCE: FRUSExplorer/SourceExplorer/ArchivalNeighborsSheet.swift | ArchivalNeighborsContent | lines: 449–450 | key: archivalNeighbors.addToVisit.many | shared: iOS+macOS (single edit point) -->

Add the %@ documents shown to an Archives Visit…

<!-- END SOURCE: archivalNeighbors.addToVisit.many -->

#### Archival Neighbors — the last button, with one document

<!-- SOURCE: FRUSExplorer/SourceExplorer/ArchivalNeighborsSheet.swift | ArchivalNeighborsContent | lines: 447–448 | key: archivalNeighbors.addToVisit.one | shared: iOS+macOS (single edit point) -->

Add the %@ document shown to an Archives Visit…

<!-- END SOURCE: archivalNeighbors.addToVisit.one -->

#### An enclosure was often filmed in its own series rather than…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesDocumentPart.enclosureNote | lines: 93–94 | key: centralFiles.part.enclosureNote.v2 -->

An enclosure was often filmed in its own series rather than with the document that enclosed it. Each row below says which text its rolls hold; check both.

<!-- END SOURCE: centralFiles.part.enclosureNote.v2 -->

#### This document’s dateline prints no date, so its rolls below…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CountrySeriesRollDates.indexedNote | lines: 1536–1537 | key: centralFiles.rolls.indexedNote -->

This document’s dateline prints no date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.

<!-- END SOURCE: centralFiles.rolls.indexedNote -->

#### This document’s dateline misprints its date, so its rolls below…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CountrySeriesRollDates.correctedNote | lines: 1543–1544 | key: centralFiles.rolls.correctedNote -->

This document’s dateline misprints its date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.

<!-- END SOURCE: centralFiles.rolls.correctedNote -->

#### From the Department of State to a special agent: an…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 291–292 | key: centralFiles.rationale.specialAgentInstruction -->

From the Department of State to a special agent: an instruction, in the Special Missions volumes. The app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.specialAgentInstruction -->

#### From a special agent to the Department of State: a…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 296–297 | key: centralFiles.rationale.specialAgentDespatch -->

From a special agent to the Department of State: a despatch, filed with the agent’s mission in Despatches from Special Agents. The app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.specialAgentDespatch -->

#### The dateline names another executive department, so this…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 309–310 | key: centralFiles.rationale.letterReceived -->

The dateline names another executive department, so this is a letter to the Department of State. Letters Received is filed by date, and the app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.letterReceived -->

#### The dateline names a foreign consulate in the United…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 320–321 | key: centralFiles.rationale.noteFromConsul -->

The dateline names a foreign consulate in the United States, so this is a note from its consul to the Department of State. That series is filed by date, and the app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.noteFromConsul -->

#### Why this series — a consular despatch

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 331–332 | key: centralFiles.rationale.consular | shared: iOS+macOS (single edit point) -->

The dateline names a U.S. consulate abroad, so this is a consular despatch to the Department of State.

<!-- END SOURCE: centralFiles.rationale.consular -->

#### Why this series — a despatch

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 364–365 | key: centralFiles.rationale.despatch | shared: iOS+macOS (single edit point) -->

The dateline names a U.S. mission abroad, so this is a despatch to the Department of State.

<!-- END SOURCE: centralFiles.rationale.despatch -->

#### From the Department of State, in FRUS’s correspondence…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 382–383 | key: centralFiles.rationale.legationNoteTo -->

From the Department of State, in FRUS’s correspondence with the foreign legation in Washington: a note to the legation.

<!-- END SOURCE: centralFiles.rationale.legationNoteTo -->

#### From the Department of State. If it went to the U.S.…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 387–388 | key: centralFiles.rationale.instruction -->

From the Department of State. If it went to the U.S. minister abroad, it’s an instruction.

<!-- END SOURCE: centralFiles.rationale.instruction -->

#### From the Department of State. If it went to the foreign…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 391–392 | key: centralFiles.rationale.noteTo -->

From the Department of State. If it went to the foreign minister in Washington, it’s a note to the legation.

<!-- END SOURCE: centralFiles.rationale.noteTo -->

#### From the Department of State to a consul. If that’s a U.S.…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 397–398 | key: centralFiles.rationale.consularInstruction -->

From the Department of State to a consul. If that’s a U.S. consul abroad, it’s a consular instruction. The app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.consularInstruction -->

#### From the Department of State to a consul. If that’s a…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 401–402 | key: centralFiles.rationale.noteToConsul -->

From the Department of State to a consul. If that’s a foreign consul in the United States, it’s a note to the consul. The app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.noteToConsul -->

#### From the Department of State to a U.S. official at home: a…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 1938–1939 | key: centralFiles.rationale.domesticLetter -->

From the Department of State to a U.S. official at home: a letter in Domestic Letters, which is filed by date. The app chose the roll by the document’s date.

<!-- END SOURCE: centralFiles.rationale.domesticLetter -->

#### Why this series — a note from a foreign mission

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 420–421 | key: centralFiles.rationale.noteFrom | shared: iOS+macOS (single edit point) -->

The dateline names a foreign legation in Washington, so this is a note from that mission.

<!-- END SOURCE: centralFiles.rationale.noteFrom -->

#### FRUS prints this in its correspondence with the foreign…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 448–449 | key: centralFiles.rationale.legationNoteFrom -->

FRUS prints this in its correspondence with the foreign legation in Washington, and the Department of State didn’t write it, so it’s a note from the legation.

<!-- END SOURCE: centralFiles.rationale.legationNoteFrom -->

#### The dateline names a foreign legation or embassy, so this…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 431–432 | key: centralFiles.rationale.noteFromNamedLegation -->

The dateline names a foreign legation or embassy, so this is a note from that mission.

<!-- END SOURCE: centralFiles.rationale.noteFromNamedLegation -->

#### The writer represented a country in Washington at the time, so this…
*Added for L187 (your answer 957), for a letter whose dateline says only “Washington,” or no place. The app knows the writer for an envoy by the letter’s own heading, or by the volumes’ other notes. %@ is the country, as in “Great Britain,” “the Netherlands” or “Sweden and Norway.”*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.homeByEnvoy | lines: 1833–1834 | key: centralFiles.rationale.noteFromEnvoy %@ | shared: iOS+macOS (single edit point) -->

The writer represented %@ in Washington at the time, so this is a note from that mission.

<!-- END SOURCE: centralFiles.rationale.noteFromEnvoy %@ -->

#### This went to someone who represented a country in Washington at the time, so…
*Added for L214 (your answer 1101), for a letter from the Department. 1,148 of them were offered as an instruction to our own minister too, or had no roll. The app knows an envoy as it does for the sentence above, and %@ is the country.*

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.homesByAddressee | lines: 1894–1895 | key: centralFiles.rationale.noteToEnvoy %@ | shared: iOS+macOS (single edit point) -->

This went to someone who represented %@ in Washington at the time, so it’s a note to that mission.

<!-- END SOURCE: centralFiles.rationale.noteToEnvoy %@ -->

#### The dateline is abroad, so this is likely a despatch from…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift | CentralFilesClassifier.classify | lines: 465–466 | key: centralFiles.rationale.despatchAbroad -->

The dateline is abroad, so this is likely a despatch from the U.S. mission, or an enclosure filed with one.

<!-- END SOURCE: centralFiles.rationale.despatchAbroad -->

#### No document in your indexed volumes cites this collection. The…
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.localSection | lines: 637–638 | key: collection.detail.local.empty -->

No document in your indexed volumes cites this collection. The volumes that cite it, or list it as a source, are below, under Cited Across the Series.

<!-- END SOURCE: collection.detail.local.empty -->

#### On your device — the documents that cite this collection
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | lines: 584–587 | keys: collection.detail.local.counts.one, collection.detail.local.counts.many -->

*Interpolated with the citing documents, which choose the form, and the volumes they are in.*

In your indexed volumes, %1$@ documents in %2$@ cite this collection.

<!-- END SOURCE: collection.detail.local.counts.one/.many -->

#### On your device — the button that adds them to a visit
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | lines: 624–627 | keys: collection.detail.addToVisit.one, collection.detail.addToVisit.many -->

**One:** Add the %@ citing document to an Archives Visit…

**More:** Add the %@ citing documents to an Archives Visit…

<!-- END SOURCE: collection.detail.addToVisit.one/.many -->

#### Footer — This counts only the volumes you’ve indexed. Cited Across…
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.localSection | lines: 655–656 | key: collection.detail.local.footer -->

This counts only the volumes you’ve indexed. Cited Across the Series, below, covers every volume, downloaded or not.

<!-- END SOURCE: collection.detail.local.footer -->

#### The NARA Catalog link above points to one of them; the…
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.dividedAtNARASection | lines: 992–993 | key: collection.detail.divided.oneOfThem -->

The NARA Catalog link above points to one of them; the citation alone does not say which holds a given document.

<!-- END SOURCE: collection.detail.divided.oneOfThem -->

#### Footer — FRUS cites \(…) lots that NARA divided among more than one…
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.dividedAtNARASection | lines: 1032–1035 | keys: collection.detail.divided.footer.one, collection.detail.divided.footer.many -->

FRUS cites %@ lots that NARA divided among more than one series.

<!-- END SOURCE: collection.detail.divided.footer.one/.many -->

#### Divided at NARA — its first line

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.dividedAtNARASection | lines: 987–988 | key: collection.detail.divided.intro %@ | shared: iOS+macOS (single edit point) -->

NARA divided this lot file across %@ series.

<!-- END SOURCE: collection.detail.divided.intro %@ -->

#### Footer — These are records the editors cite but don’t print. The…
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.unprintedPointersSection | lines: 1130–1131 | key: collection.detail.unprinted.footer -->

These are records the editors cite but don’t print. The counts above are of documents the volumes print, so the two are never added together.

<!-- END SOURCE: collection.detail.unprinted.footer -->

#### Unprinted material — how often the editors point here
<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | lines: 1076–1079 | keys: collection.detail.unprinted.counts.one, collection.detail.unprinted.counts.many -->

*Interpolated with the footnotes, which choose the form, and the volumes they are in, with their noun.*

In %2$@, the editors’ footnotes cite unprinted records in this collection %1$@ times.

<!-- END SOURCE: collection.detail.unprinted.counts.one/.many -->

#### The first bar is \(…), and the last is \(…). Some years…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 287–288 | key: collection.detail.timeline.narrative.gapped %@ %@ -->

The first bar is %1$@, and the last is %2$@. Some years between them have no bar.

<!-- END SOURCE: collection.detail.timeline.narrative.gapped %@ %@ -->

#### Cited Over Time — the caption, before one of the sentences here

<!-- SOURCE: FRUSExplorer/SourceExplorer/CollectionDetailView.swift | CollectionDetailView.citedOverTimeSection | lines: 880–881 | key: collection.detail.timeline.caption %@ | shared: iOS+macOS (single edit point) -->

Each bar counts the volumes that cite this collection, and each volume is in one bar. %@

<!-- END SOURCE: collection.detail.timeline.caption %@ -->

#### The first bar is \(…), and the last is \(…).
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 292–293 | key: collection.detail.timeline.narrative.flat %@ %@ -->

The first bar is %1$@, and the last is %2$@.

<!-- END SOURCE: collection.detail.timeline.narrative.flat %@ %@ -->

#### The first bar is \(…). The last, \(…), is the tallest.
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 304–305 | key: collection.detail.timeline.narrative.peak %@ %@ -->

The first bar is %1$@. The last, %2$@, is the tallest.

<!-- END SOURCE: collection.detail.timeline.narrative.peak %@ %@ -->

#### Cited Over Time — several bars side by side are the tallest, to the last

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 308–309 | key: collection.detail.timeline.narrative.peak.several %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The first bar is %1$@. The last %2$@, %3$@, are the tallest.

<!-- END SOURCE: collection.detail.timeline.narrative.peak.several %@ %@ %@ -->

#### The first bar, \(…), is the tallest. The last is \(…).
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 316–317 | key: collection.detail.timeline.narrative.entersAtPeak %@ %@ -->

The first bar, %1$@, is the tallest. The last is %2$@.

<!-- END SOURCE: collection.detail.timeline.narrative.entersAtPeak %@ %@ -->

#### Cited Over Time — several bars side by side are the tallest, from the first

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 320–321 | key: collection.detail.timeline.narrative.entersAtPeak.several %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The first %1$@ bars, %2$@, are the tallest. The last is %3$@.

<!-- END SOURCE: collection.detail.timeline.narrative.entersAtPeak.several %@ %@ %@ -->

#### The first bar is \(…), and the last is \(…). The tallest…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 326–327 | key: collection.detail.timeline.narrative.fade %@ %@ %@ -->

The first bar is %1$@, and the last is %3$@. The tallest is %2$@.

<!-- END SOURCE: collection.detail.timeline.narrative.fade %@ %@ %@ -->

#### Cited Over Time — several bars side by side are the tallest

<!-- SOURCE: FRUSCoreKit/SourceExplorer/CollectionRelations.swift | CollectionRelations.timelineNarrative | lines: 330–331 | key: collection.detail.timeline.narrative.fade.several %@ %@ %@ | shared: iOS+macOS (single edit point) -->

The first bar is %1$@, and the last is %3$@. The tallest are %2$@.

<!-- END SOURCE: collection.detail.timeline.narrative.fade.several %@ %@ %@ -->

#### These are records that this document’s footnotes cite and…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | UnprintedPointer.sectionFooter | lines: 659–660 | key: source.explorer.unprinted.footer.v3 | shared: iOS+macOS (single edit point) -->

These are records that this document’s footnotes cite and FRUS doesn’t print. The source note says where the document itself came from, which is a separate claim even when both name the same records.

<!-- END SOURCE: source.explorer.unprinted.footer.v3 -->

#### Unprinted Material — under the list, for a document with no source note

<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | UnprintedPointer.sectionFooter | lines: 661–662 | key: source.explorer.unprinted.footer.noSourceNote | shared: iOS+macOS (single edit point) -->

These are records that this document’s footnotes cite and FRUS doesn’t print.

<!-- END SOURCE: source.explorer.unprinted.footer.noSourceNote -->

#### fn %1$@ · %2$@
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | SourceExplorerResolution.UnprintedPointer.rowText | lines: 581–582 | key: source.explorer.unprinted.row.title %@ %@ | shared: iOS+macOS (declared once; both Source Explorer twins draw it) -->

fn %1$@ · %2$@

*The first line of each Unprinted Material row (#1390): the footnote number the volume printed, then the archival unit — “fn 2 · Lot 66 D 95”. When no printed number is recorded the row shows the unit alone and claims no number. Keep both placeholders.*

<!-- END SOURCE: source.explorer.unprinted.row.title %@ %@ -->

#### Footnote %1$@, %2$@
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | SourceExplorerResolution.UnprintedPointer.rowText | lines: 584–585 | key: source.explorer.unprinted.row.spokenTitle %@ %@ | shared: iOS+macOS (declared once; both Source Explorer twins draw it) -->

Footnote %1$@, %2$@

*What VoiceOver says for the line above — “Footnote 2, Lot 66 D 95” — because “fn” is read as two letters. Keep both placeholders.*

<!-- END SOURCE: source.explorer.unprinted.row.spokenTitle %@ %@ -->

#### Same lot as the source note
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | SourceExplorerResolution.UnprintedPointer.rowText | lines: 594–595 | key: source.explorer.unprinted.row.sameLot | shared: iOS+macOS (declared once; both Source Explorer twins draw it) -->

Same lot as the source note

*Marks an Unprinted Material row whose lot is the one the document's own source note names (#1390). The row stays listed: the footnote still points at material FRUS did not print.*

<!-- END SOURCE: source.explorer.unprinted.row.sameLot -->

#### %1$lld of %2$lld citations worded alike
<!-- SOURCE: FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift | SourceExplorerResolution.UnprintedPointer.rowText | lines: 601–604 | keys: source.explorer.unprinted.row.repeat.one, source.explorer.unprinted.row.repeat.many | shared: iOS+macOS (declared once; both Source Explorer twins draw it) -->

**One:** %2$@ of %1$@ citation worded alike

**More:** %2$@ of %1$@ citations worded alike

*Shown under an Unprinted Material row only when another row of the same document prints exactly the same words (#1390): a footnote that repeats a citation word for word — `frus1952-54v04` d90's footnote 1 quotes two different memoranda and closes each with the same parenthetical, lot 62 D 430, “Rio Conference” — or two footnotes the volume printed with the same number and the same file. It reads “1 of 2 citations worded alike”, then “2 of 2”, in reading order; rows nothing repeats carry no number. Keep both placeholders, in that order.*

<!-- END SOURCE: source.explorer.unprinted.row.repeat.one/.many -->

#### You’ve reached the NARA Catalog’s limit on requests for…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/NARACatalogClient.swift | NARACatalogError.errorDescription | lines: 89–90 | key: nara.error.rateLimited -->

You’ve reached the NARA Catalog’s limit on requests for now. Try again later.

<!-- END SOURCE: nara.error.rateLimited -->

#### A NARA Catalog search — no answer

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NARACatalogClient.swift | NARACatalogError.errorDescription | lines: 86–87 | key: nara.error.network | shared: iOS+macOS (single edit point) -->

The app couldn’t reach the NARA Catalog. Check your connection and try again.

<!-- END SOURCE: nara.error.network -->

#### A NARA Catalog search — a key that doesn’t work

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NARACatalogClient.swift | NARACatalogError.errorDescription | lines: 92–93 | key: nara.error.keyRejected | shared: iOS+macOS (single edit point) -->

The NARA Catalog didn’t accept your API key. Check it in Settings → Connections.

<!-- END SOURCE: nara.error.keyRejected -->

#### A NARA Catalog search — an error

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NARACatalogClient.swift | NARACatalogError.errorDescription | lines: 95–96 | key: nara.error.response | shared: iOS+macOS (single edit point) -->

The NARA Catalog answered with an error. Try again later.

<!-- END SOURCE: nara.error.response -->

#### A NARA Catalog search — an answer the app can’t read

<!-- SOURCE: FRUSCoreKit/SourceExplorer/NARACatalogClient.swift | NARACatalogError.errorDescription | lines: 98–99 | key: nara.error.decoding | shared: iOS+macOS (single edit point) -->

The app couldn’t read the NARA Catalog’s answer. Try again later.

<!-- END SOURCE: nara.error.decoding -->

#### Archival citations found in the selected text and around it —…
<!-- SOURCE: FRUSExplorer/SourceExplorer/NARACatalogLookupView.swift | NARACatalogLookupView.candidateCitationsSection | lines: 280–281 | key: nara.lookup.detected.hint.v2 -->

*Added by #1380, which changed “tap one” to “select one” (the Mac shows this too) and so took the sentence from 89 characters to 92, past this section's prose rule.*

Archival citations found in the selected text and around it — select one to fill the search.

<!-- END SOURCE: nara.lookup.detected.hint.v2 -->

#### A NARA Catalog API key is required for this strategy. Add…
<!-- SOURCE: FRUSExplorer/SourceExplorer/NARACatalogLookupView.swift | NARACatalogLookupView.strategySection | lines: 388–389 | key: nara.lookup.noKey.warning -->

A NARA Catalog API key is required for this strategy. Add your key in Settings → Connections. The “Central files identifier” strategy does not require a key.

<!-- END SOURCE: nara.lookup.noKey.warning -->

#### Select the filing period that matches the document’s date.…
<!-- SOURCE: FRUSExplorer/SourceExplorer/NARACatalogLookupView.swift | NARACatalogLookupView.periodLinksSection | lines: 406–407 | key: nara.lookup.periodLinks.intro -->

Select the filing period that matches the document’s date. Each link opens NARA’s page for that period or one of its filing manuals.

<!-- END SOURCE: nara.lookup.periodLinks.intro -->

#### Look Up in NARA — under the search text

<!-- SOURCE: FRUSExplorer/SourceExplorer/NARACatalogLookupView.swift | NARACatalogLookupView | lines: 262–263 | key: nara.lookup.queryField.hint | shared: iOS+macOS (single edit point) -->

You can edit this text before you search.

<!-- END SOURCE: nara.lookup.queryField.hint -->

#### Look Up in NARA — on a record the app already knows

<!-- SOURCE: FRUSExplorer/SourceExplorer/NARACatalogLookupView.swift | NARACatalogLookupView.candidateLabel | lines: 329–330 | key: nara.lookup.detected.resolved %@ | shared: iOS+macOS (single edit point) -->

NAID %@, from the records that come with the app

<!-- END SOURCE: nara.lookup.detected.resolved %@ -->

#### Use for D-designator lot numbers (e.g. “63D135” or “68 D…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 89–90 | key: nara.lookup.strategy.lotFileRG59.hint -->

Use for D-designator lot numbers (e.g. “63D135” or “68 D 277”). Queries State Dept. lot file series in RG 59.

<!-- END SOURCE: nara.lookup.strategy.lotFileRG59.hint -->

#### Use for F-designator lot numbers (e.g. “55F44” or “56 F…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 92–93 | key: nara.lookup.strategy.lotFileRG84.hint -->

Use for F-designator lot numbers (e.g. “55F44” or “56 F 28”). Queries diplomatic post record lots in RG 84.

<!-- END SOURCE: nara.lookup.strategy.lotFileRG84.hint -->

#### Use for series names, collection descriptions, or partial…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 95–96 | key: nara.lookup.strategy.keywordRG59.hint -->

Use for series names, collection descriptions, or partial citation text. Restricts results to RG 59 (State Dept.).

<!-- END SOURCE: nara.lookup.strategy.keywordRG59.hint -->

#### Use for series names or collection descriptions. Restricts…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 98–99 | key: nara.lookup.strategy.keywordRG84.hint -->

Use for series names or collection descriptions. Restricts results to RG 84 (State Dept. post records).

<!-- END SOURCE: nara.lookup.strategy.keywordRG84.hint -->

#### Use for a number such as 862S.01/10-1646 from the central…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 101–102 | key: nara.lookup.strategy.centralURL.hint -->

Use for a number such as 862S.01/10-1646 from the central files. The app doesn’t search the catalog for these numbers. It lists NARA’s finding aids by filing period instead, and you don’t need an API key.

<!-- END SOURCE: nara.lookup.strategy.centralURL.hint -->

#### Searches the whole NARA Catalog and lists up to five records.…
<!-- SOURCE: FRUSCoreKit/SourceExplorer/LookupStrategy.swift | LookupStrategy.hint | lines: 104–105 | key: nara.lookup.strategy.keyword.hint -->

Searches the whole NARA Catalog and lists up to five records. Useful when you don’t know which kind of collection it is.

<!-- END SOURCE: nara.lookup.strategy.keyword.hint -->
