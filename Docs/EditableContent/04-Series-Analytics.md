# EditableContent — Series Analytics (About the Series dashboards)

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers §4, §18.4. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 45 blocks · no ✎ edits held or changed · no ⚑ wording issues

---

## 4. Series Analytics — Dashboard Prose

*The four Series-analytics dashboards (reached from the Research Guide's live dashboard pages and from Corpus Analytics). Each has an intro paragraph, per-chart subtitles, and an "About these figures" methodology footnote. These are shared SwiftUI views — one edit point changes both iOS and macOS.*

---

### Source Provenance dashboard (Series Analytics SA-3b)

#### Page intro

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | intro (SourceProvenanceDashboard) | lines: 272–273 | key: series.provenance.intro -->

Where did the editors of Foreign Relations of the United States find the documents they published? Since the early 20th century, nearly every document carries a source note naming the archival file it came from. These charts read those notes across the whole series to trace how its archival provenance changed. The State Department’s central files predominated until bureau lot files and presidential libraries appeared after World War II. Modern volumes draw on a much wider range of sources.

<!-- END SOURCE: series.provenance.intro -->

#### Chart 1 subtitle — Archival provenance over time

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | mixOverTimeChart caption | lines: 432–433 | key: series.provenance.trend.caption -->

Each decade’s source notes divided among the archival collections they cite, so every decade totals 100%. Each volume counts in one decade, by the middle year it covers. The trend begins in 1900 because earlier volumes carry no archival source notes.

<!-- END SOURCE: series.provenance.trend.caption -->

#### Chart 2 subtitle — Overall provenance composition

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | compositionChart caption | lines: 501–502 | key: series.provenance.composition.caption -->

How many source notes, from 1900 on, cite each kind of archival collection. In the whole series, the Central Decimal File dwarfs the rest. Most published FRUS documents came from the State Department’s various central filing systems, but recent volumes draw from presidential records and other kinds of federal record collections.

<!-- END SOURCE: series.provenance.composition.caption -->

#### Chart 3 subtitle — The documentary base by decade

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | densityChart caption | lines: 558–559 | key: series.provenance.density.caption -->

How many source notes each decade contributes. These are the counts behind the shares above. The 1940s carry the deepest base. Volumes covering the 1970s, 1980s, and 1990s are still in production, so those decades will grow as new volumes are released.

<!-- END SOURCE: series.provenance.density.caption -->

#### Category-filter caveat — shown while categories are hidden

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | caveats filtered line | lines: 660–661 | key: series.provenance.caveats.filtered.v2 -->

Some categories are hidden. Each share is of the kinds still shown, not of all source notes. A decade with none of those kinds shows as zero. Use the Categories menu above to show them all.

<!-- END SOURCE: series.provenance.caveats.filtered.v2 -->

#### Where a scope has no source notes

*(New with L176, in place of the charts, with the scope menu still above. The page said that its data was unavailable, and took the menu away. The words are the row’s own, for you to keep or change.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | SourceProvenanceDashboard.noNotesInScope | lines: 689–692 | keys: series.provenance.scopeEmpty.title, series.provenance.scopeEmpty.message | shared: iOS+macOS (single edit point) -->

**Title:** No Source Notes in This Scope

**Under it:** No volume in this scope prints source notes. The volumes for 1906 and earlier have none. Choose another scope above.

<!-- END SOURCE: series.provenance.scopeEmpty.title/.message -->

#### "About these figures" methodology footnote

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | caveats body | lines: 671–674 | keys: series.provenance.caveats.body.v3.one, series.provenance.caveats.body.v3.many -->

**One:** These figures come from parsing each document’s source note, the citation naming where its archival original was found. They are not drawn from a catalog of the archives. “Other Sources” means a citation the parser could not classify, not a missing source note. Coverage spans %2$@ of the %1$@ cataloged volume. Pre-1900 volumes are largely published diplomatic correspondence with no archival source notes, so the trend begins around 1900. The categories follow State Department filing practice. Between 1906 and 1910, the Department used a case-based Numerical File. After 1910, it adopted a classification-based Central Decimal File that persisted (with incremental revisions) until January 1963. The Subject-Numeric File replaced the decimal file in February 1963 and ran through 1973, and the Central Foreign Policy File followed from July 1973. A citation to the central files is placed by what it gives: a decimal file number, a Subject-Numeric file designation or its block of years, or the Central Foreign Policy File’s name or a film number. Lot files were kept by individual bureaus, offices, and posts. Presidential libraries hold the White House records that dominate modern volumes. Remember that these counts show where FRUS editors found the documents they selected for publication. That is an editorial and archival signal, not a full census of the underlying archives.

**More:** These figures come from parsing each document’s source note, the citation naming where its archival original was found. They are not drawn from a catalog of the archives. “Other Sources” means a citation the parser could not classify, not a missing source note. Coverage spans %2$@ of the %1$@ cataloged volumes. Pre-1900 volumes are largely published diplomatic correspondence with no archival source notes, so the trend begins around 1900. The categories follow State Department filing practice. Between 1906 and 1910, the Department used a case-based Numerical File. After 1910, it adopted a classification-based Central Decimal File that persisted (with incremental revisions) until January 1963. The Subject-Numeric File replaced the decimal file in February 1963 and ran through 1973, and the Central Foreign Policy File followed from July 1973. A citation to the central files is placed by what it gives: a decimal file number, a Subject-Numeric file designation or its block of years, or the Central Foreign Policy File’s name or a film number. Lot files were kept by individual bureaus, offices, and posts. Presidential libraries hold the White House records that dominate modern volumes. Remember that these counts show where FRUS editors found the documents they selected for publication. That is an editorial and archival signal, not a full census of the underlying archives.

<!-- END SOURCE: series.provenance.caveats.body.v3.one/.many -->

---

The `AdministrationProfilesDashboard` is a single shared SwiftUI view (used via `EducationDashboardView`), so its `String(localized:)` keys are single edit points shared across iOS and macOS.

### Administration Profiles Dashboard

#### Dashboard intro
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.intro | lines: 261–262 | key: series.admin.intro | shared: iOS+macOS (single edit point) -->

Whose foreign policy does Foreign Relations of the United States document? Every dated document is assigned to the presidential administration in office on its date. These charts show how many documents each administration draws, and how densely the series covers each term. Select any administration to see which volumes carry its record.

<!-- END SOURCE: series.admin.intro -->
Note: `AdministrationProfilesDashboard` is one shared SwiftUI view rendered on both iOS and macOS; editing this key changes both platforms.

#### Narrowed-empty state — shown when scope and year range match no administration
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.narrowedEmptyState | lines: 226–227 | key: series.admin.narrowedEmpty.message | shared: iOS+macOS (single edit point) -->

No administration has documents in this scope and these years. Choose another scope or other years above.

<!-- END SOURCE: series.admin.narrowedEmpty.message -->

#### The switch for documents dated to a span

*(L176, your answer 839. It said “editorial notes,” which a quarter of these documents aren’t. Off as the page opens.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.editorialNotesToggle | lines: 275–279 | keys: series.admin.toggle.title, series.admin.toggle.subtitle | shared: iOS+macOS (single edit point) -->

**The switch:** Include documents dated to a span

**Under it:** Some documents are dated to a span of days, not to a single day. Most of them are editorial notes. If you include these documents, they count in every number on this page.

<!-- END SOURCE: series.admin.toggle.title/.subtitle -->

#### An administration’s documents, with the switch on

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.documents(_:oneDay:span:locale:) | lines: 99–100 | key: series.admin.docs.dayAndSpan %@ %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ (%2$@ dated to one day, and %3$@ to a span) *(L176. For Kennedy, “10,376 (9,431 dated to one day, and 945 to a span).” With the switch off, the first number alone.)*

<!-- END SOURCE: series.admin.docs.dayAndSpan %@ %@ %@ -->

#### Chart 1 subtitle — Documents per administration
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.documentsChart | lines: 300–301 | key: series.admin.docs.caption | shared: iOS+macOS (single edit point) -->

How many published documents concern each administration’s foreign policy, in chronological order. Any date overlap counts, so a volume spanning two terms counts in both.

Volumes covering the 1970s, 1980s, and 1990s are still in production. Coverage of the Carter, Reagan, H.W. Bush, and Clinton administrations will expand as new volumes are released.

<!-- END SOURCE: series.admin.docs.caption -->

#### Chart 2 subtitle — Volumes per Year in Office
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.volumesPerYearChart | lines: 361–362 | key: series.admin.perYear.caption | shared: iOS+macOS (single edit point) -->

How many volumes cover each administration, divided by the length of its term in years. This measures how densely the series covers each presidency.

Volumes covering the 1970s, 1980s, and 1990s are still in production. Coverage of the Carter, Reagan, H.W. Bush, and Clinton administrations will expand as new volumes are released.

<!-- END SOURCE: series.admin.perYear.caption -->

#### Volumes per Year in Office — the chart’s name, its axis, its table’s, and the line on an administration’s card

*(L176, your answer 839. One measure had three names.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.volumesPerYearChart | lines: 359–382 | keys: series.admin.perYear.title, series.admin.perYear.y, series.export.axis.adminPerYear | shared: iOS+macOS (single edit point) -->

**Chart and table:** Volumes per Year in Office

**Axis and column:** Volumes per Year in Office

**In a saved table, what it’s grouped by:** By administration, volumes per year in office

<!-- END SOURCE: series.admin.perYear.title/.y/.adminPerYear -->

#### Volume-list subtitle — per-administration shares
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.volumeList | lines: 499–500 | key: series.admin.volumes.caption | shared: iOS+macOS (single edit point) -->

Each volume’s share is the part of its documents dated in this administration. If you include documents dated to a span, one can count in two terms, so a volume’s shares can add up to more than 100%.

<!-- END SOURCE: series.admin.volumes.caption -->

#### Volume list — in a scope with none to list

*In place of the volumes, where every document of the term in the scope is dated to a span and the switch above is off. The switch’s name is in bold.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.noVolumeToList | lines: 56–57 | key: series.admin.volumes.empty | shared: iOS+macOS (single edit point) -->

In this scope, this administration’s documents are all dated to a span of days. To list their volumes, turn on **Include documents dated to a span**.

<!-- END SOURCE: series.admin.volumes.empty -->

#### Scope caveat — shown while a scope is active
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.administrationsScopeLine(_:) | lines: 42–43 | key: series.admin.caveats.scope %@ | shared: iOS+macOS (single edit point) -->

These charts count only the volumes in your scope, “%@”. An administration’s coverage span isn’t shown, because the app has it only for the whole series. To see the rest, choose Whole series above.

<!-- END SOURCE: series.admin.caveats.scope %@ -->
Note: `%@` is the scope’s name: a subseries, a subject, or a volume scope of the reader’s own. Keep the placeholder verbatim.

#### Any-overlap attribution footnote — "About these figures"
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift | AdministrationProfilesDashboard.caveats | lines: 586–589 | keys: series.admin.caveats.body.v2.one, series.admin.caveats.body.v2.many | shared: iOS+macOS (single edit point) -->

**One:** A document counts toward an administration if its dates overlap that president’s term at all. A volume spanning two administrations therefore counts in both. That is why the volume counts add up to more than the series’ %@ volume. It is also why one volume’s proportions can total over 100%% across administrations. Some documents, most of them editorial notes, carry a range of dates rather than a single date. The toggle above decides whether they are counted, and it is off by default. Each president is counted separately: Nixon and Ford are distinct, as are Grover Cleveland’s two non-consecutive terms. Administrations the series has not yet published do not appear.

**More:** A document counts toward an administration if its dates overlap that president’s term at all. A volume spanning two administrations therefore counts in both. That is why the volume counts add up to more than the series’ %@ volumes. It is also why one volume’s proportions can total over 100%% across administrations. Some documents, most of them editorial notes, carry a range of dates rather than a single date. The toggle above decides whether they are counted, and it is off by default. Each president is counted separately: Nixon and Ford are distinct, as are Grover Cleveland’s two non-consecutive terms. Administrations the series has not yet published do not appear.

<!-- END SOURCE: series.admin.caveats.body.v2.one/.many -->

---

#### When a page of About the Series can’t read its data

*(L176, your answer 839: the words you approved for Archival Analytics, each with its own subject.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.noData(_:) | lines: 121–143 | keys: series.empty.title, series.empty.message, series.geography.empty.title, series.geography.empty.message, series.provenance.empty.title, series.provenance.empty.message, series.admin.empty.title, series.admin.empty.message | shared: iOS+macOS (single edit point) -->

**Production:** No Data on Volumes

**Under it:** The app couldn’t read its data on volumes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

**Regions:** No Data on Regions

**Under it:** The app couldn’t read its data on the places volumes cover. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

**Source notes:** No Data on Source Notes

**Under it:** The app couldn’t read its data on source notes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

**Administrations:** No Data on Administrations

**Under it:** The app couldn’t read its data on administrations. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: series.empty.title/.message/.title/.message/.title/.message/.title/.message -->

### Geographic Emphasis dashboard

#### Intro paragraph
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift | SeriesGeographyDashboard.intro | lines: 185–186 | key: series.geography.intro -->

Where in the world does Foreign Relations of the United States look? The Office of the Historian tags volumes with the places they cover, and the app groups those by the State Department’s six regional bureaus. These charts show how the series’ geographic emphasis shifted over time. Europe has the largest share in most decades. East Asia’s is highest in the 1910s. After World War II, the shares of the Near East, South and Central Asia, and Africa grow. The charts also show which regions and countries the series covers most.

<!-- END SOURCE: series.geography.intro -->

#### Chart 1 caption — Regional emphasis over time
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift | SeriesGeographyDashboard.regionTrendChart | lines: 225–226 | key: series.geography.trend.caption -->

Each decade’s volumes divided among the regions they cover. A volume spanning several regions splits evenly between them, so every decade totals 100%. Each volume counts in one decade, by the middle year it covers.

<!-- END SOURCE: series.geography.trend.caption -->

#### Under charts of shares by decade — a last decade with few volumes

*Under Regional emphasis over time and Archival provenance over time, while the last decade drawn has fewer than five volumes. Their saved figures say it under the picture, and their CSVs in the note on dating. The decade is written with its first year, so `%@s` is “1990s”.*

<!-- SOURCE: FRUSCoreKit/Analytics/Series/SeriesAxisRange.swift | LastDecade.note(isScoped:locale:) | lines: 217–218 | keys: series.lastDecade.one %@, series.lastDecade.many %@ %@ | shared: iOS+macOS (single edit point) -->

**One:** The %@s have one volume so far.

**More:** The %2$@s have %1$@ volumes so far.

<!-- END SOURCE: series.lastDecade.one/.many -->

*The same under a scope, where the last decade can be one that is complete. For the chart of regions:*

<!-- SOURCE: FRUSCoreKit/Analytics/Series/SeriesAxisRange.swift | LastDecade.note(isScoped:locale:) | lines: 224–225 | keys: series.lastDecade.scoped.one %@, series.lastDecade.scoped.many %@ %@ | shared: iOS+macOS (single edit point) -->

**One:** In this scope, the %@s have one volume.

**More:** In this scope, the %2$@s have %1$@ volumes.

<!-- END SOURCE: series.lastDecade.scoped.one/.many -->

*For the chart of source notes, which some volumes don’t have:*

<!-- SOURCE: FRUSCoreKit/Analytics/Series/SeriesAxisRange.swift | LastDecade.note(isScoped:locale:) | lines: 229–232 | keys: series.lastDecade.scoped.notes.one %@, series.lastDecade.scoped.notes.many %@ %@ | shared: iOS+macOS (single edit point) -->

**One:** In this scope, the %@s have one volume with source notes.

**More:** In this scope, the %2$@s have %1$@ volumes with source notes.

<!-- END SOURCE: series.lastDecade.scoped.notes.one/.many -->

#### Chart 2 caption — Overall regional emphasis
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift | SeriesGeographyDashboard.regionTotalsChart | lines: 291–292 | key: series.geography.totals.caption -->

How many volumes touch each region. A volume that covers several regions counts once in each, so these totals overlap.

<!-- END SOURCE: series.geography.totals.caption -->

#### Chart 3 caption — Most-covered countries
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift | SeriesGeographyDashboard.topCountriesChart | lines: 356–357 | key: series.geography.countries.caption -->

The countries and other places tagged on the most volumes.

<!-- END SOURCE: series.geography.countries.caption -->

#### Regional-bureau mapping footnote
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift | SeriesGeographyDashboard.caveats | lines: 430–433 | keys: series.geography.caveats.body.v2.one, series.geography.caveats.body.v2.many -->

**One:** Place tags are editorial tags on the volume, not on the document. A volume touches a region if it carries a place tag that maps to that region. These are volume counts, not document counts, and a volume commonly spans several regions. The stacked chart splits each volume across its regions. A volume covering three regions contributes a third to each, so every decade totals 100%%. The overall bars work differently: they count a multi-region volume once in every region it touches. Regions roughly follow the State Department’s six current regional bureaus, with dependencies and territories folded into “Other.” %1$@ of %2$@ carries a place tag that maps to a region. These figures cover the volumes the app currently catalogs, so the newest volumes may not appear yet.

**More:** Place tags are editorial tags on the volume, not on the document. A volume touches a region if it carries a place tag that maps to that region. These are volume counts, not document counts, and a volume commonly spans several regions. The stacked chart splits each volume across its regions. A volume covering three regions contributes a third to each, so every decade totals 100%%. The overall bars work differently: they count a multi-region volume once in every region it touches. Regions roughly follow the State Department’s six current regional bureaus, with dependencies and territories folded into “Other.” %1$@ of %2$@ carry a place tag that maps to a region. These figures cover the volumes the app currently catalogs, so the newest volumes may not appear yet.

<!-- END SOURCE: series.geography.caveats.body.v2.one/.many -->
Note: while a scope is active, this dashboard’s caveats also show the shared scope line, `series.caveats.scope %@`, whose block is in the Production & Timeliness subsection below.

---

### Production & Timeliness dashboard (`SeriesProductionDashboard.swift`)

Shared iOS+macOS surface — a single SwiftUI view rendered in both the onboarding sheet and the Research Guide. Every string below is keyed via `String(localized:)`, so editing the `defaultValue` is a single edit point for both platforms.

#### Intro paragraph

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | var intro | lines: 157–158 | key: series.production.intro | shared: iOS+macOS (single edit point) -->

How long does the official record lag events? These charts trace the timeliness of Foreign Relations of the United States across its whole span. They show the lag between the events a volume documents and its publication. That lag is measured against the publication-timeliness target in force at the time. They also show the pace of publication over time and the growth of the series.

<!-- END SOURCE: series.production.intro -->

#### Chart 1 caption — Publication lag over time

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | var lagChart (caption) | lines: 200–201 | key: series.chart.lag.caption | shared: iOS+macOS (single edit point) -->

Each point is a volume. The horizontal axis is its publication year. The vertical axis is the lag: the years from the last year it covers to its publication. The dashed step line is the timeliness target in force when the volume appeared. That target was 15 years from the 1961 directive, 20 years from 1972, and 30 years from 1985, codified by the 1991 statute.

<!-- END SOURCE: series.chart.lag.caption -->

#### Chart 2 caption — Volumes published per year

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | var perYearChart (caption) | lines: 283–284 | key: series.chart.peryear.caption | shared: iOS+macOS (single edit point) -->

How many volumes were printed in each year, colored by era.

<!-- END SOURCE: series.chart.peryear.caption -->

#### Chart 3 caption — Cumulative volumes published

*(L176, your answer 839. The chart counts volumes by the year each was printed.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.cumulativeCaption(_:isScoped:locale:) | lines: 73–82 | keys: series.chart.cumulative.caption.v2.one, series.chart.cumulative.caption.v2.many, series.chart.cumulative.caption.scoped.one, series.chart.cumulative.caption.scoped.many | shared: iOS+macOS (single edit point) -->

**One:** The series has grown to the %@ volume in the app’s catalog. It is counted from the year it was printed.

**More:** The series has grown to the %@ volumes in the app’s catalog. Each is counted from the year it was printed.

**In a scope, one:** The %@ volume in this scope, counted from the year it was printed.

**In a scope, more:** The %@ volumes in this scope, each counted from the year it was printed.

<!-- END SOURCE: series.chart.cumulative.caption.v2.one/.many/.one/.many -->

#### Scope caveat — shown while a scope is active (Production & Timeliness, and Geographic Emphasis)

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | SeriesAnalyticsCopy.scopeLine(_:) | lines: 31–32 | key: series.caveats.scope %@ | shared: iOS+macOS (single edit point) -->

These charts count only the volumes in your scope, “%@”. To see the rest, choose Whole series above.

<!-- END SOURCE: series.caveats.scope %@ -->
Note: both dashboards draw it. `%@` is the scope’s name: a subseries, a subject, or a volume scope of the reader’s own. The app moves the first period inside the closing quotation mark, so the reader sees “Kennedy’s Soviet volumes.” Keep the placeholder verbatim.

#### Publication-timeliness footnote ("About these figures")

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | var caveats (body) | lines: 414–417 | keys: series.caveats.body.v2.one, series.caveats.body.v2.many | shared: iOS+macOS (single edit point) -->

**One:** These figures cover only published, digitized volumes. A volume’s publication year is the print year in its source file. The last year it covers is the last one in its title, or its last document’s year where that is earlier. The lag is the years between the two. For the near-contemporaneous early volumes that lag can be close to zero. The timeliness target changed over time. There was no formal target before 1961. It was then 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive and as codified by the 1991 statute. The step line is drawn against each volume’s publication year, so it shows exactly the target in force when that volume was published. These charts cover the %@ volume the app currently catalogs, so the newest volumes may not appear yet.

**More:** These figures cover only published, digitized volumes. A volume’s publication year is the print year in its source file. The last year it covers is the last one in its title, or its last document’s year where that is earlier. The lag is the years between the two. For the near-contemporaneous early volumes that lag can be close to zero. The timeliness target changed over time. There was no formal target before 1961. It was then 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive and as codified by the 1991 statute. The step line is drawn against each volume’s publication year, so it shows exactly the target in force when that volume was published. These charts cover the %@ volumes the app currently catalogs, so the newest volumes may not appear yet.

<!-- END SOURCE: series.caveats.body.v2.one/.many -->

---

## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.4 About the Series dashboards

*The Top Collections card and the other dashboard sentences §4 does not carry.*

#### This dashboard groups source notes into eleven broad…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift | SourceProvenanceDashboard.archivalAnalyticsLink | lines: 639–640 | key: series.provenance.archivalLink.detail.v2 -->

This dashboard groups source notes into eleven broad categories. Archival Analytics names the individual collections inside them, ranks them era by era, and shows which ones the same volumes drew on together.

<!-- END SOURCE: series.provenance.archivalLink.detail.v2 -->

#### The years selected above fall outside the eras this ranking…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift | TopCollectionsCard.body | lines: 88–89 | key: series.provenance.topCollections.noBands -->

The years selected above fall outside the eras this ranking covers, which run from 1861 to 1992. Widen the range to see the collections.

<!-- END SOURCE: series.provenance.topCollections.noBands -->

#### The collections under the source-note charts: the heading

*(L176, your answer 839.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift | TopCollectionsCard.header | lines: 173–174 | key: series.provenance.topCollections.title | shared: iOS+macOS (single edit point) -->

The Collections These Volumes Draw On Most

<!-- END SOURCE: series.provenance.topCollections.title -->

#### The charts above group source notes into broad kinds of…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift | TopCollectionsCard.header | lines: 176–177 | key: series.provenance.topCollections.caption -->

The charts above group source notes into broad kinds of record. These are the individual bodies of records inside them, ranked by how many documents each supplied.

<!-- END SOURCE: series.provenance.topCollections.caption -->

#### The app found no named collection in these…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift | TopCollectionsCard.emptyState | lines: 196–197 | key: series.provenance.topCollections.empty -->

The app found no named collection in these volumes’ source notes. Before 1948, source notes cite central-file numbers far more often.

<!-- END SOURCE: series.provenance.topCollections.empty -->

#### The largest collection here has %@. To see both, open…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | TopCollectionsCopy.centralFiles(_:weight:locale:) | lines: 261–262 | key: series.provenance.topCollections.umbrella.v3 %@ -->

The largest collection here has %@. To see both, open Archival Analytics. *(Follows the sentence Archival Analytics prints: “The ranking leaves out the Central Files cited without years, which 12,076 documents name.” L176, your answer 839.)*

<!-- END SOURCE: series.provenance.topCollections.umbrella.v3 %@ -->

#### The app couldn’t read its document counts, so…
<!-- SOURCE: FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift | TopCollectionsCard.footnotes | lines: 294–295 | key: series.provenance.topCollections.volumesFallback -->

The app couldn’t read its document counts, so these bars count volumes.

<!-- END SOURCE: series.provenance.topCollections.volumesFallback -->

#### How many collections the list has, of how many

*(L176, your answer 839: “The list shows 12 of the 753 collections that the volumes for 1948–1960 draw on. Together they account for 30% of those volumes’ source notes.” The next block has whose collections they are.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | TopCollectionsCopy.howMany(_:share:of:locale:) | lines: 197–218 | keys: series.provenance.topCollections.list.some %@ %@ %@, series.provenance.topCollections.list.one, series.provenance.topCollections.list.all, series.provenance.topCollections.share.one %@ %@, series.provenance.topCollections.share.many %@ %@, series.provenance.topCollections.whose.series, series.provenance.topCollections.whose.volumes, series.provenance.topCollections.whose.volume | shared: iOS+macOS (single edit point) -->

**Some of them:** The list shows %1$@ of the %2$@ collections that %3$@.

**Only one:** The list shows the %1$@ collection that %2$@.

**All of them:** The list shows all %1$@ collections that %2$@.

**Then, one collection:** It accounts for %1$@ of %2$@.

**Or more:** Together they account for %1$@ of %2$@.

**Whose source notes, in the second:** its source notes

**Or:** those volumes’ source notes

**Or, of one volume:** that volume’s source notes

<!-- END SOURCE: series.provenance.topCollections.list.some %@ %@ %@/.one/.all/.one %@ %@/.many %@ %@/.series/.volumes/.volume -->

#### …and whose they are

*(L176. It said “the whole series” in a scope too.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | TopCollectionsCopy.drawing(_:) | lines: 227–241 | keys: series.provenance.topCollections.of.series, series.provenance.topCollections.of.eras.many %@, series.provenance.topCollections.of.eras.one %@, series.provenance.topCollections.of.scope.many, series.provenance.topCollections.of.scope.one, series.provenance.topCollections.of.scopeEras.many %@, series.provenance.topCollections.of.scopeEras.one %@ | shared: iOS+macOS (single edit point) -->

**The whole series:** the whole series draws on

**In some eras:** the volumes for %@ draw on

**One volume:** the volume for %@ draws on

**In a scope:** the volumes in this scope draw on

**One volume:** the volume in this scope draws on

**In a scope, in some eras:** this scope’s volumes for %@ draw on

**One volume:** this scope’s volume for %@ draws on

<!-- END SOURCE: series.provenance.topCollections.of.series/.many %@/.one %@/.many/.one/.many %@/.one %@ -->

#### Publication lag — what VoiceOver reads at a decade

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers. It took the place of a sentence on each volume’s point, which VoiceOver never read (L188).*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | SeriesProductionCounts.lags(_:) | lines: 505–505 | key: series.chart.lag.stop %@ %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@, lag %2$@ to %3$@ *(“73 volumes, lag 27 to 46 years”, at the 1990s.)*

<!-- END SOURCE: series.chart.lag.stop %@ %@ %@ -->

#### The same — where every volume’s lag is one

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | SeriesProductionCounts.lags(_:) | lines: 504–504 | key: series.chart.lag.stop.one %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@, lag %2$@ *(“1 volume, lag 24 years”.)*

<!-- END SOURCE: series.chart.lag.stop.one %@ %@ -->

#### The running total — what VoiceOver reads at a decade

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift | SeriesProductionCounts.toDate(_:) | lines: 511–511 | key: series.chart.cumulative.stop %@ | shared: iOS+macOS (single edit point) -->

%@ to date *(“289 volumes to date”, at the 1970s.)*

<!-- END SOURCE: series.chart.cumulative.stop %@ -->
