# EditableContent — Reading, Research & Collections (and export method statements)

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers parts of §6, §10, §18.5, §18.10–§18.12, parts of §14. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 962 blocks · no ⚑ wording issues

---

## 6. Settings, Tips & Collections (continued)

*The rest of §6 is in `09-Settings-and-App.md`.*

### Research Sessions

<!-- Settings ▸ Research ▸ Research Sessions. One view on both platforms. The recording footer still has TWO keys, but no longer for the original reason: the platforms once recorded into DIFFERENT stores (iOS wrote `.searchSubmit` session events, macOS wrote `SearchHistoryEntry`), and since Wave R-2a there is exactly one writer of each kind on both. What still differs is one name, the History window or the History screen.

This whole block was refreshed in Wave R-5. Every key below changed in R-2a, and this file had been left describing the R-1 wording, some of which had become false — see the per-entry notes. -->

#### Research-session recording footer (iOS)

<!-- Rewritten TWICE, each time under a NEW key, because no String Catalog ships and reusing a key with different text is a silent collision. R-1 replaced `settings.sessions.logging.footer` (which described a switch that governed the session log alone) with `…footer.trail`; R-4 replaced that with `…trail.v2` when iOS gained a `SearchHistoryEntry` writer; R-2a replaced THAT with `…trail.v3`, because sessions became derived rather than stored and exports joined the trail. The label stays "Log Research Sessions" (owner decision, R-0 Q3), so this footer carries the whole explanatory burden. -->

*Row L174 (your answer 812), from the words you picked on December 6. The switch now covers Corpus Analytics’ recent queries too, so “everything the app can track” is true. Until then it also said that History and a project’s cards would empty over time, which they don’t: nothing recorded is dropped.*

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.recordingSection footer | lines: 162–163 | key: settings.sessions.logging.footer.trail.v3 | shared: iOS only (see the note above) -->

Despite its name, this switch covers everything the app can track about your work: the documents you open, the text of the searches you run, and the collections and lists of citations you export. The app keeps one record of each. The History screen, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes without activity. The records stay on this device, and in your private iCloud database if iCloud sync is on. When you turn the switch off, the recording stops. Anything recorded before you turned it off stays until you delete it.

<!-- END SOURCE: settings.sessions.logging.footer.trail.v3 -->

#### Research-session recording footer (macOS)

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.recordingSection footer | lines: 159–160 | key: settings.sessions.logging.footer.trail.mac.v2 | shared: macOS only (see the note above) -->

Despite its name, this switch covers everything the app can track about your work: the documents you open, the text of the searches you run, and the collections and lists of citations you export. The app keeps one record of each. The History window, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes without activity. The records stay on this device, and in your private iCloud database if iCloud sync is on. When you turn the switch off, the recording stops. Anything recorded before you turned it off stays until you delete it.

<!-- END SOURCE: settings.sessions.logging.footer.trail.mac.v2 -->

#### Recorded-activity footer (empty)

<!-- One key on both platforms since Wave R-2a. A macOS variant used to exist because the session log read `SessionEvent`, which macOS never wrote for a search — so "run a search" would have been a promise the Mac did not keep. The log is derived from `SearchHistoryEntry` now, of which macOS has always been a producer, so the fence is gone. -->

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.recordedActivitySection footer | lines: 268–269 | key: settings.sessions.activity.footer.empty | shared: iOS+macOS (single edit point) -->

Nothing has been recorded yet. While the switch is on, the documents you open and the searches you run appear here.

<!-- END SOURCE: settings.sessions.activity.footer.empty -->

#### Recorded-activity footer (no sessions, but recent queries in Corpus Analytics)

*Added by row L174 (your answer 812). Corpus Analytics keeps the last ten queries you ran, on this device alone, and they are in no session. While there are any, the **Session Log** row reads “No sessions recorded yet” in place of “Nothing recorded yet”.*

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.nothingRecordedFooter(_:) | lines: 266–267 | key: settings.sessions.activity.footer.empty.noSessions | shared: iOS+macOS (single edit point) -->

No sessions have been recorded yet. While the switch is on, the documents you open and the searches you run appear here.

<!-- END SOURCE: settings.sessions.activity.footer.empty.noSessions -->

#### Recorded-activity footer (non-empty)

<!-- Wave R-2a, NEW key. The R-1 text under `settings.sessions.activity.footer` said "No other part of the app reads this log — it is groundwork for a research-trail view." That was true of the `SessionEvent` store and became false the moment the log was derived from the same reading, search and export history the History surface and Project Home are built from. -->

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.recordedActivitySection footer | lines: 207–208 | key: settings.sessions.activity.footer.derived | shared: iOS+macOS (single edit point) -->

The app infers sessions from the times you opened documents, ran searches, and exported collections and lists of citations. A gap of 30 minutes starts a new session. The same records fill the History screen and a project’s Recents.

<!-- END SOURCE: settings.sessions.activity.footer.derived -->

#### Delete-sessions footer

<!-- Wave R-2a, NEW key. The R-1 text under `settings.sessions.manage.footer.trail` ended "…and so does the reading and search history the switch above also governs — this button does not reach that." That gap is closed: sessions are derived from that history, so deleting sessions IS deleting it, and the button now calls `HistoryTrailAdmin.deleteAll`. Leaving the old sentence in place would have under-warned about an irreversible, CloudKit-propagating delete. -->

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.manageSection footer | lines: 255–256 | key: settings.sessions.manage.footer.whole | shared: iOS+macOS (single edit point) -->

This deletes the whole record of your work: every document you opened, every search you ran, and every collection and list of citations you exported. It goes from this device, and from iCloud and your other devices if iCloud sync is on. Your notes, highlights, tags, and collections are not touched. To delete single entries instead, use the History screen.

<!-- END SOURCE: settings.sessions.manage.footer.whole -->

#### iCloud unavailable (Local Only) detail
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SettingsView.iCloudSyncStatusRow | lines: 244–245 | key: settings.icloud.localOnly.detail | shared: iOS only (the macOS status lives in the main window's status bar) -->

The app couldn’t open the research that syncs with iCloud, so it’s keeping a separate set on this device. Your earlier notes and collections don’t show here, and what you add now won’t sync. Update the app if you can, then quit it and open it again. If that doesn’t help, use Export as JSON to save what you’ve added, then choose Fix iCloud Sync, both in Data & Recovery. That clears both sets from this device and downloads what iCloud has, so any earlier work that never reached iCloud is lost.

<!-- END SOURCE: settings.icloud.localOnly.detail -->

#### iCloud copy missing — detail
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SettingsView.iCloudSyncStatusRow | lines: 280–281 | key: settings.icloud.zoneMissing.detail | shared: iOS only (the macOS status lives in the main window's status bar) -->

The app can’t find your research in iCloud, so nothing syncs. This device may hold the only copy, so first save it with Export as JSON, in Data & Recovery. Then quit the app and open it again. Don’t use Fix iCloud Sync, which would clear this device’s copy.

<!-- END SOURCE: settings.icloud.zoneMissing.detail -->

#### The label over it

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SettingsView.iCloudSyncStatusRow | lines: 274–274 | key: settings.icloud.zoneMissing | shared: iOS+macOS (single edit point) -->

iCloud Copy Missing

<!-- END SOURCE: settings.icloud.zoneMissing -->

#### Synced, on iPhone and iPad — the word after how long it has been

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SettingsView.iCloudSyncStatusRow | lines: 325–325 | key: settings.icloud.synced.ago | shared: iOS+macOS (single edit point) -->

ago

<!-- END SOURCE: settings.icloud.synced.ago -->

---

#### Delete Recorded Sessions? — the question

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | lines: 291–292 | key: settings.sessions.delete.message.trail.v2 %@ | shared: iOS+macOS (single edit point) -->

The app permanently deletes %@: every document you opened, every search you ran, and every collection and list of citations you exported. If iCloud sync is on, they go from iCloud and your other devices too. Your notes, highlights, tags, and collections are kept.

<!-- END SOURCE: settings.sessions.delete.message.trail.v2 %@ -->

#### Delete Recent Queries? — the question’s title

*What the same button asks when no session is recorded but Corpus Analytics has recent queries (row L174, your answer 812).*

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.deleteTitle(_:) | lines: 275–276 | key: settings.sessions.delete.title.recentQueries | shared: iOS+macOS (single edit point) -->

Delete Recent Queries?

<!-- END SOURCE: settings.sessions.delete.title.recentQueries -->

#### Delete Recent Queries? — the question

<!-- SOURCE: FRUSExplorer/Settings/ResearchSessionsView.swift | ResearchSessionsView.deleteMessage(_:) | lines: 288–289 | key: settings.sessions.delete.message.recentQueries | shared: iOS+macOS (single edit point) -->

There are no recorded sessions. This deletes the recent queries in Corpus Analytics, which are only on this device. The queries you saved there are kept.

<!-- END SOURCE: settings.sessions.delete.message.recentQueries -->

---

### Document Change Banner (R-5 P2)

One shared banner above a document in both document views. Which sentence shows depends on the
recorded change (text, apparatus, gone) and on whether any stored highlight was made against an
earlier rendering. The first key is the pre-existing highlight hedge, now declared here only.

#### No recorded change, stale highlights
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 126–127 | key: highlight.stale.warning | shared: iOS+macOS (single edit point) -->

Some highlights may be misaligned — the document has been updated since they were created.

<!-- END SOURCE: highlight.stale.warning -->

#### Text changed
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 129–130 | key: document.changed.body | shared: iOS+macOS (single edit point) -->

The text of this document changed in a volume update. Highlight positions may have moved.

<!-- END SOURCE: document.changed.body -->

#### Text changed, stale highlights
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 132–133 | key: document.changed.body.stale | shared: iOS+macOS (single edit point) -->

The text of this document changed in a volume update. Some highlights may be misaligned.

<!-- END SOURCE: document.changed.body.stale -->

#### Apparatus changed
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 135–136 | key: document.changed.apparatus | shared: iOS+macOS (single edit point) -->

Footnotes, the source note, or the heading changed in a volume update. The text did not.

<!-- END SOURCE: document.changed.apparatus -->

#### Apparatus changed, stale highlights
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 138–139 | key: document.changed.apparatus.stale | shared: iOS+macOS (single edit point) -->

Footnotes, the source note, or the heading changed in a volume update, and some highlights may be misaligned.

<!-- END SOURCE: document.changed.apparatus.stale -->

#### No longer in the volume
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 141–142 | key: document.changed.vanished | shared: iOS+macOS (single edit point) -->

This document is no longer in the volume.

<!-- END SOURCE: document.changed.vanished -->

### Research — Changed by an update (R-5 P2)

#### Sidebar row
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | lines: 848–849 | key: research.sidebar.updated -->

Changed by an update

<!-- END SOURCE: research.sidebar.updated -->

#### Row line — text changed
<!-- SOURCE: FRUSCoreKit/Research/ResearchDocumentAggregation.swift | lines: 147–148 | key: research.row.changed.body -->

Text changed in an update — highlight positions may have moved

<!-- END SOURCE: research.row.changed.body -->

#### Row line — apparatus changed
<!-- SOURCE: FRUSCoreKit/Research/ResearchDocumentAggregation.swift | lines: 150–151 | key: research.row.changed.apparatus -->

Footnotes, source note, or heading changed in an update — the text did not

<!-- END SOURCE: research.row.changed.apparatus -->

#### Row line — gone
<!-- SOURCE: FRUSCoreKit/Research/ResearchDocumentAggregation.swift | lines: 137–137 | key: research.row.changed.vanished -->

No longer in the volume

<!-- END SOURCE: research.row.changed.vanished -->

### Review Changes sheet (R-5 P3)

One shared sheet, opened from the change banner's *Review…* control in both document views and
from *Review Changes…* on a Research row. Lists what changed, every highlight with its standing
and its Confirm / Remove actions, and the other annotations the app cannot judge.

#### Banner control
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeBanner.swift | lines: 82–82 | key: document.changed.review | shared: iOS+macOS (single edit point) -->

Review…

<!-- END SOURCE: document.changed.review -->

#### Research row action
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | lines: 1271–1271 | key: research.action.reviewChanges -->

Review Changes…

<!-- END SOURCE: research.action.reviewChanges -->

#### Done
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 190–190 | key: document.review.done | shared: iOS+macOS (single edit point) -->

Done

<!-- END SOURCE: document.review.done -->

#### Loading
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 265–265 | key: document.review.loading | shared: iOS+macOS (single edit point) -->

Reading the change record…

<!-- END SOURCE: document.review.loading -->

#### What Changed — header
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 293–293 | key: document.review.change.header | shared: iOS+macOS (single edit point) -->

What Changed

<!-- END SOURCE: document.review.change.header -->

#### What Changed — vanished
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 268–269 | key: document.review.vanished | shared: iOS+macOS (single edit point) -->

This document is no longer in the volume — either a volume update removed it, or a change to how the app reads the volume no longer finds it. Everything you attached to it is kept until you remove it.

<!-- END SOURCE: document.review.vanished -->

#### What Changed — nothing recorded
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 276–277 | key: document.review.noChange | shared: iOS+macOS (single edit point) -->

No change to this document is recorded on this device.

<!-- END SOURCE: document.review.noChange -->

#### Mark Reviewed button
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 285–285 | key: document.review.markReviewed | shared: iOS+macOS (single edit point) -->

Mark Reviewed

<!-- END SOURCE: document.review.markReviewed -->

#### What Changed — footer
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 296–297 | key: document.review.change.footer.v2 | shared: iOS+macOS (single edit point) -->

Marking the document reviewed clears it from “Changed by an update.” With iCloud sync it reaches your other devices too, a few seconds after they next sync or when they next open. Highlights stay flagged until you confirm each one, and the next update re-opens the document if it changes again.

<!-- END SOURCE: document.review.change.footer.v2 -->

#### Highlights — header
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 309–309 | key: document.review.highlights.header | shared: iOS+macOS (single edit point) -->

Highlights

<!-- END SOURCE: document.review.highlights.header -->

#### Highlights — footer
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 311–312 | key: document.review.highlights.footer.v2 | shared: iOS+macOS (single edit point) -->

Confirm keeps a highlight exactly where it is and clears its warning everywhere you are signed in. Where the app can find the passage again it offers to move the highlight, showing you the words and what surrounds them — it never moves one on its own, and it never guesses when the words appear more than once.

<!-- END SOURCE: document.review.highlights.footer.v2 -->

#### Highlight with no stored passage
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 325–325 | key: document.review.highlight.noPassage | shared: iOS+macOS (single edit point) -->

Highlighted passage

<!-- END SOURCE: document.review.highlight.noPassage -->

#### Highlight — Confirm
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 352–352 | key: document.review.highlight.confirm | shared: iOS+macOS (single edit point) -->

Confirm

<!-- END SOURCE: document.review.highlight.confirm -->

#### Highlight — Remove
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1107–1107 | key: document.review.highlight.remove | shared: iOS+macOS (single edit point) -->

Remove…

<!-- END SOURCE: document.review.highlight.remove -->

#### Highlight standing — orphaned
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1049–1050 | key: document.review.highlight.orphaned | shared: iOS+macOS (single edit point) -->

The document it was made on is no longer in the volume.

<!-- END SOURCE: document.review.highlight.orphaned -->

#### Highlight standing — aligned
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1054–1055 | key: document.review.highlight.aligned | shared: iOS+macOS (single edit point) -->

Matches the current text.

<!-- END SOURCE: document.review.highlight.aligned -->

#### Highlight standing — stale
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1057–1058 | key: document.review.highlight.stale | shared: iOS+macOS (single edit point) -->

Made against an earlier version of the text — its position may have moved.

<!-- END SOURCE: document.review.highlight.stale -->

#### Highlight standing — stale, no passage
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1060–1061 | key: document.review.highlight.stale.noPassage | shared: iOS+macOS (single edit point) -->

Made against an earlier version of the text, and the words it covered were not stored — it can only be checked by eye.

<!-- END SOURCE: document.review.highlight.stale.noPassage -->

#### Highlight standing — unverifiable
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1063–1064 | key: document.review.highlight.unverifiable | shared: iOS+macOS (single edit point) -->

This device has no record to compare it against.

<!-- END SOURCE: document.review.highlight.unverifiable -->

#### Other Annotations — header
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 578–578 | key: document.review.other.header | shared: iOS+macOS (single edit point) -->

Other Annotations

<!-- END SOURCE: document.review.other.header -->

#### Other Annotations — none
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 522–522 | key: document.review.other.none | shared: iOS+macOS (single edit point) -->

No other annotations on this document.

<!-- END SOURCE: document.review.other.none -->

#### Other Annotations — notes
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 498–501 | keys: document.review.other.notes.one, document.review.other.notes.many | shared: iOS+macOS (single edit point) -->

**One:** %@ note

**More:** %@ notes

<!-- END SOURCE: document.review.other.notes.one/.many -->

#### Other Annotations — tags
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 503–506 | keys: document.review.other.tags.one, document.review.other.tags.many | shared: iOS+macOS (single edit point) -->

**One:** %@ tag

**More:** %@ tags

<!-- END SOURCE: document.review.other.tags.one/.many -->

#### Other Annotations — collections
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 508–511 | keys: document.review.other.collections.one, document.review.other.collections.many | shared: iOS+macOS (single edit point) -->

**One:** in %@ collection

**More:** in %@ collections

<!-- END SOURCE: document.review.other.collections.one/.many -->

#### Other Annotations — summaries
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 513–516 | keys: document.review.other.summaries.one, document.review.other.summaries.many | shared: iOS+macOS (single edit point) -->

**One:** %@ summary

**More:** %@ summaries

<!-- END SOURCE: document.review.other.summaries.one/.many -->

#### Other Annotations — visit plan
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 517–518 | key: document.review.other.visit | shared: iOS+macOS (single edit point) -->

in an archive-visit plan

<!-- END SOURCE: document.review.other.visit -->

#### Other Annotations — footer
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 586–587 | key: document.review.other.footer.v3 | shared: iOS+macOS (single edit point) -->

These carry no position in the text, so the app cannot judge them against the change — it can take you to them, and it can summarize the document again. Review them by eye; a summary describes the text as it was when it was written, and the app cannot tell you which of these predate the correction.

<!-- END SOURCE: document.review.other.footer.v3 -->

#### Other Annotations — footer when no summary can be made
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 589–590 | key: document.review.other.footer.noSummarizer.v3 | shared: iOS+macOS (single edit point) -->

These carry no position in the text, so the app cannot judge them against the change — it can only take you to them. Review them by eye; a summary describes the text as it was when it was written, and the app cannot tell you which of these predate the correction.

<!-- END SOURCE: document.review.other.footer.noSummarizer.v3 -->

#### Other Annotations — make another summary
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 665–666 | key: document.review.other.summarizeAgain | shared: iOS+macOS (single edit point) -->

Summarize Again

<!-- END SOURCE: document.review.other.summarizeAgain -->

#### Other Annotations — Summarize Again will substitute a prompt
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 650–651 | key: document.review.summarizeAgain.fallback %@ | shared: iOS+macOS (single edit point) -->

Summarize Again will use “%@” — the prompt that made the newest summary is no longer on this device.

<!-- END SOURCE: document.review.summarizeAgain.fallback %@ -->

#### Other Annotations — a new summary was added
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 751–752 | key: document.review.other.summarizeAgain.done | shared: iOS+macOS (single edit point) -->

A new summary was added. The earlier ones are kept — step through them in the document’s Summary panel.

<!-- END SOURCE: document.review.other.summarizeAgain.done -->

#### Other Annotations — Edit Tags
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 552–553 | key: document.review.other.editTags | shared: iOS+macOS (single edit point) -->

Edit Tags…

<!-- END SOURCE: document.review.other.editTags -->

#### Other Annotations — a note with nothing written in it yet
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 877–877 | key: document.review.other.note.untitled | shared: iOS+macOS (single edit point) -->

Open note

<!-- END SOURCE: document.review.other.note.untitled -->

#### Other Annotations — open an archive-visit plan
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 567–568 | key: document.review.other.openPlan %@ | shared: iOS+macOS (single edit point) -->

Open the plan “%@”

<!-- END SOURCE: document.review.other.openPlan %@ -->

#### Other Annotations — closing the plan editor
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 249–250 | key: document.review.other.plan.done | shared: iOS only — #1462: the Mac opens the plan in the Archives Visits window, not this sheet -->

Done

<!-- END SOURCE: document.review.other.plan.done -->

### Research rail — the Document tools popover (#1351)

The rail header's ⓘ button opens a **Document tools** popover: a heading, then one row per tile in
the order the tiles appear, then the classification section below. Each tile's two strings are
written once, in `RailTileCopy`, and each is shown in more than one place: the caption is the tile's
label, its VoiceOver name, its iOS Large Content Viewer title and the bold title of its row in this
popover; the sentence is the tile's macOS tooltip, its iOS VoiceOver hint and the text of that row.
An edit here changes every one of those — except the **Share** tile on iOS, which is a menu with its
own VoiceOver name and hint (`document.toolbar.share` and `document.toolbar.share.help`). There the
Share caption below is only the visible label and the popover row's title, and the Share sentence
only the popover row, so renaming it without editing those two — the last two blocks in this section
— leaves VoiceOver saying something else.
The heading is also the ⓘ button's VoiceOver name and its macOS tooltip. The **On the Map** tile's caption and sentence are in §13.4 ("Research-rail tile" and
"Research-rail tile help"); this section does not repeat them, because two blocks for one key would
be two places to edit one string.

**Meanwhile** (row L147) is dimmed for a document the index has no date for, or whose volume isn't
indexed on the device. Then one of its two reasons, the last two of its four blocks below, takes the
sentence's place in its macOS tooltip and its iOS VoiceOver hint, and the popover row keeps the
sentence.

#### The popover's heading
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.toolsInfoHeading | lines: 454–454 | key: researchRail.tools.info.heading | shared: iOS+macOS (single edit point) -->

Document tools

<!-- END SOURCE: researchRail.tools.info.heading -->

#### Cite — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.cite | lines: 1282–1282 | key: researchRail.tile.cite | shared: iOS+macOS (single edit point) -->

Cite

<!-- END SOURCE: researchRail.tile.cite -->

#### Cite — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.cite | lines: 1283–1284 | key: researchRail.tile.cite.help | shared: iOS+macOS (single edit point) -->

Cite this document — copy a formatted citation or export BibTeX/RIS

<!-- END SOURCE: researchRail.tile.cite.help -->

#### Word Cloud — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.wordCloud | lines: 1289–1289 | key: researchRail.tile.wordCloud | shared: iOS+macOS (single edit point) -->

Word Cloud

<!-- END SOURCE: researchRail.tile.wordCloud -->

#### Word Cloud — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.wordCloud | lines: 1290–1291 | key: researchRail.tile.wordCloud.help | shared: iOS+macOS (single edit point) -->

Show a word cloud of this document’s most frequent terms

<!-- END SOURCE: researchRail.tile.wordCloud.help -->

#### Sources — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.sources | lines: 1296–1296 | key: researchRail.tile.sources | shared: iOS+macOS (single edit point) -->

Sources

<!-- END SOURCE: researchRail.tile.sources -->

#### Sources — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.sources | lines: 1297–1298 | key: researchRail.tile.sources.help | shared: iOS+macOS (single edit point) -->

Resolve this document’s source note in the NARA Catalog or RG-59 records

<!-- END SOURCE: researchRail.tile.sources.help -->

#### Graph — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.graph | lines: 1303–1303 | key: researchRail.tile.graph | shared: iOS+macOS (single edit point) -->

Graph

<!-- END SOURCE: researchRail.tile.graph -->

#### Graph — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.graph | lines: 1304–1305 | key: researchRail.tile.graph.help | shared: iOS+macOS (single edit point) -->

Show this document’s cross-reference graph

<!-- END SOURCE: researchRail.tile.graph.help -->

#### Related — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.related | lines: 1310–1310 | key: researchRail.tile.related | shared: iOS+macOS (single edit point) -->

Related

<!-- END SOURCE: researchRail.tile.related -->

#### Related — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.related | lines: 1311–1312 | key: researchRail.tile.related.help | shared: iOS+macOS (single edit point) -->

Find related documents by archival provenance, cross-references, date, and shared people

<!-- END SOURCE: researchRail.tile.related.help -->

#### Meanwhile — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.week | lines: 1317–1317 | key: researchRail.tile.week | shared: iOS+macOS (single edit point) -->

Meanwhile

<!-- END SOURCE: researchRail.tile.week -->

#### Meanwhile — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.week | lines: 1318–1319 | key: researchRail.tile.week.help | shared: iOS+macOS (single edit point) -->

Show the documents dated within a week of this one, in Chronology

<!-- END SOURCE: researchRail.tile.week.help -->

#### Meanwhile — why it's dimmed, for a document with no date
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.weekUndated | lines: 1324–1325 | key: researchRail.tile.week.undated | shared: iOS+macOS (single edit point) -->

This document has no date, so there’s no week to show

<!-- END SOURCE: researchRail.tile.week.undated -->

#### Meanwhile — why it's dimmed, for a volume that isn't indexed
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.weekUnindexed | lines: 1330–1331 | key: researchRail.tile.week.unindexed | shared: iOS+macOS (single edit point) -->

Index this volume to see what else was happening that week

<!-- END SOURCE: researchRail.tile.week.unindexed -->

#### Meanwhile — why it's dimmed, for a document whose date couldn't be read
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.weekUnread | lines: 1337–1338 | key: researchRail.tile.week.unread | shared: iOS+macOS (single edit point) -->

The app couldn’t read this document’s date, so there’s no week to show

<!-- END SOURCE: researchRail.tile.week.unread -->

#### Share — the tile's caption
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.share | lines: 1349–1349 | key: researchRail.tile.share | shared: iOS+macOS (single edit point) -->

Share

<!-- END SOURCE: researchRail.tile.share -->

#### Share — what the tile does
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | RailTileCopy.share | lines: 1350–1351 | key: researchRail.tile.share.help | shared: iOS+macOS (single edit point) -->

Share or export this document

<!-- END SOURCE: researchRail.tile.share.help -->

#### Share (iOS) — the menu's VoiceOver name
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu | lines: 2728–2728 | key: document.toolbar.share | shared: iOS only -->

Share

<!-- END SOURCE: document.toolbar.share -->

#### Share (iOS) — the menu's VoiceOver hint
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu | lines: 2729–2730 | key: document.toolbar.share.help | shared: iOS only -->

Send this document to your Zotero library, export a Zotero file, or share its citation

<!-- END SOURCE: document.toolbar.share.help -->

### Reading — the actions on a selection (#1540)

Selecting text in a document offers a highlight in each of seven colours, then Excerpt, Look Up in
NARA and Note. On the Mac they are the floating selection bar above the selection, with a dot for
each colour. On iPhone and iPad they lead the system edit menu, before Copy (the bar there was
retired, since UIKit could draw its menu over it), with a dot for each of the two colours used last
and **Highlight**, which lists all seven by name (row L207, your answer 1059). Each name is written
once, in `SelectionVerb`, and serves both: on the Mac it is the button's label and VoiceOver name; on
iPhone and iPad it is the menu item's title. For a colour drawn as a dot, the block below is what
VoiceOver reads, and what the Mac says as the pointer rests on it. The colour names themselves
(*Yellow*, *Green*, *Blue*, *Pink*, *Purple*, *Teal*, *Gray*) are the `highlight.color.*` strings, and
a reader can give any of them a name of their own, which every screen shows in its place (the next
section). A selection inside a footnote offers only Look Up in NARA and Note.

#### A highlight colour — what VoiceOver reads
<!-- SOURCE: FRUSExplorer/DocumentView/FloatingSelectionBar.swift | SelectionVerb.title | lines: 58–59 | key: selectionBar.highlightColor.a11y | shared: iOS+macOS (single edit point) -->

Highlight \(color.displayName)

<!-- END SOURCE: selectionBar.highlightColor.a11y -->

#### A highlight colour with a name of the reader's own

*%@ is the name, as in “Highlight as Policy.” VoiceOver says the colour too, as it has only a dot to go by: “Highlight as Policy, blue.”*

<!-- SOURCE: FRUSExplorer/DocumentView/FloatingSelectionBar.swift | SelectionVerb.highlight(as:) | lines: 51–51 | key: selectionBar.highlightAs %@ | shared: iOS+macOS (single edit point) -->

Highlight as %@

<!-- END SOURCE: selectionBar.highlightAs %@ -->

#### Highlight — the list of all seven colours

<!-- SOURCE: FRUSExplorer/TEI/FRUSDocumentWebView.swift | SelectionEditMenu.list(names:perform:) | lines: 1262–1262 | key: selectionBar.highlight | shared: iOS only -->

Highlight

<!-- END SOURCE: selectionBar.highlight -->

#### Excerpt
<!-- SOURCE: FRUSExplorer/DocumentView/FloatingSelectionBar.swift | SelectionVerb.title | lines: 61–61 | key: selectionBar.excerpt | shared: iOS+macOS (single edit point) -->

Excerpt

<!-- END SOURCE: selectionBar.excerpt -->

#### Look Up in NARA
<!-- SOURCE: FRUSExplorer/DocumentView/FloatingSelectionBar.swift | SelectionVerb.title | lines: 63–63 | key: selectionBar.lookUpInNARA | shared: iOS+macOS (single edit point) -->

Look Up in NARA

<!-- END SOURCE: selectionBar.lookUpInNARA -->

*New in #1540. It replaces “Look Up” (`selectionBar.lookUp`), because the iPhone and iPad edit menu has a Look Up of its own, the dictionary, and the two sat in one menu. It hands the selected text to the NARA Catalog lookup.*

#### Note
<!-- SOURCE: FRUSExplorer/DocumentView/FloatingSelectionBar.swift | SelectionVerb.title | lines: 65–65 | key: selectionBar.note | shared: iOS+macOS (single edit point) -->

Note

<!-- END SOURCE: selectionBar.note -->

### Highlight colors — the reader's names for them (row L207)

*Your answers 1061, 1063, and 1064, each “Yes.” A color can have a name of the reader's own, given in Settings (`09-Settings-and-App.md`, §18.13) or with **Rename** on the color's row in Research, and every screen shows it in place of the color's own. **Rename**, **Cancel**, and **Save** are the app's words for these everywhere, and **Remove Highlight**, on the card that a highlight opens, was the question's title before, so none has a block here.*

#### Research, a color's Rename — the question

*%@ is what the color is called now: “Rename Gray,” or “Rename Policy.”*

<!-- SOURCE: FRUSExplorer/DocumentView/HighlightColorControls.swift | HighlightColorQuestion.title | lines: 330–330 | key: highlight.rename.title %@ | shared: iOS+macOS (single edit point) -->

Rename %@

<!-- END SOURCE: highlight.rename.title %@ -->

#### Research, a color's Rename — under the question

*%@ is the color's own name.*

<!-- SOURCE: FRUSExplorer/DocumentView/HighlightColorControls.swift | HighlightColorQuestion.message | lines: 335–336 | key: highlight.rename.message %@ | shared: iOS+macOS (single edit point) -->

The name shows wherever the color does. To go back to “%@,” clear the field.

<!-- END SOURCE: highlight.rename.message %@ -->

#### A color with a name, where a dot stands for it — what VoiceOver reads

*The name, then the color: “Policy, blue.”*

<!-- SOURCE: FRUSExplorer/Models/HighlightColorNames.swift | HighlightColorNames.spoken | lines: 81–81 | key: highlight.color.named.a11y %1$@ %2$@ | shared: iOS+macOS (single edit point) -->

%1$@, %2$@

<!-- END SOURCE: highlight.color.named.a11y %1$@ %2$@ -->

#### What VoiceOver says once a passage is highlighted, or a highlight changes color

*Your answer 1095 (row L201). %@ is the color: “Highlighted in yellow.”*

<!-- SOURCE: FRUSExplorer/DocumentView/HighlightColorControls.swift | HighlightAnnouncement.words | lines: 264–264 | key: highlight.said %@ | shared: iOS+macOS (single edit point) -->

Highlighted in %@

<!-- END SOURCE: highlight.said %@ -->

#### The same, for a color with a name of the reader's own

*%@ is the name, then the color: “Highlighted as Policy, blue.”*

<!-- SOURCE: FRUSExplorer/DocumentView/HighlightColorControls.swift | HighlightAnnouncement.words | lines: 262–262 | key: highlight.said.named %@ | shared: iOS+macOS (single edit point) -->

Highlighted as %@

<!-- END SOURCE: highlight.said.named %@ -->

#### What VoiceOver says once a highlight is taken off

<!-- SOURCE: FRUSExplorer/DocumentView/HighlightColorControls.swift | HighlightAnnouncement.words | lines: 267–267 | key: highlight.said.removed | shared: iOS+macOS (single edit point) -->

Highlight removed

<!-- END SOURCE: highlight.said.removed -->

### Research rail — the document's highlights (row L216)

*Your answers 1107 to 1110, the last a “Yes” to every word here. The rail lists a document's highlights between Notes and Tags, each with the color's name, a menu, and a tap that goes to its passage. The section's title, **Highlights**, and **Review…**, **Add Note**, and **Remove Highlight** in the menu are the app's words for these elsewhere, so none has a block here. What VoiceOver says once a highlight changes is in the section before this one.*

#### With no highlights

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.none | lines: 26–27 | key: panel.highlights.empty | shared: iOS+macOS (single edit point) -->

No highlights yet. To make one, select a passage and choose a color.

<!-- END SOURCE: panel.highlights.empty -->

#### Under a passage’s words, where there’s a note on it

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.note | lines: 31–31 | key: panel.highlights.note | shared: iOS+macOS (single edit point) -->

Note

<!-- END SOURCE: panel.highlights.note -->

#### Under a passage’s words, where an update changed the document since

*In the warning color, beside a warning sign. VoiceOver says it too.*

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.needsReview | lines: 34–34 | key: panel.highlights.needsReview | shared: iOS+macOS (single edit point) -->

Needs review

<!-- END SOURCE: panel.highlights.needsReview -->

#### After the first ten

*%@ is how many more there are: “+30 more.”*

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.more(_:) | lines: 41–41 | key: panel.highlights.more %@ | shared: iOS+macOS (single edit point) -->

+%@ more

<!-- END SOURCE: panel.highlights.more %@ -->

#### In a row’s menu, where there’s a note on the passage

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.openNote | lines: 37–37 | key: panel.highlights.openNote | shared: iOS+macOS (single edit point) -->

Open Note

<!-- END SOURCE: panel.highlights.openNote -->

#### A row — what VoiceOver calls it

*The color, as VoiceOver says it, and then the passage’s first words: “Policy, blue. so strange to our form of thought.”*

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.spoken(_:_:) | lines: 57–57 | key: panel.highlights.row.a11y %1$@ %2$@ | shared: iOS+macOS (single edit point) -->

%1$@. %2$@

<!-- END SOURCE: panel.highlights.row.a11y %1$@ %2$@ -->

#### A row with a note — what VoiceOver says next

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.spokenState(hasNote:needsReview:) | lines: 62–62 | key: panel.highlights.hasNote.a11y | shared: iOS+macOS (single edit point) -->

Has a note

<!-- END SOURCE: panel.highlights.hasNote.a11y -->

#### What a row does — what VoiceOver says last

<!-- SOURCE: FRUSExplorer/DocumentView/RailHighlights.swift | RailHighlightCopy.goesToThePassage | lines: 48–48 | key: panel.highlights.row.hint | shared: iOS+macOS (single edit point) -->

Goes to the passage

<!-- END SOURCE: panel.highlights.row.hint -->

#### Every section’s header, open — what VoiceOver says after its name

*All six sections of the rail, in the words of the two other screens whose sections fold.*

<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.openState(_:) | lines: 1081–1081 | key: panel.section.expanded | shared: iOS+macOS (single edit point) -->

Expanded

<!-- END SOURCE: panel.section.expanded -->

#### Every section’s header, folded

<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.openState(_:) | lines: 1082–1082 | key: panel.section.collapsed | shared: iOS+macOS (single edit point) -->

Collapsed

<!-- END SOURCE: panel.section.collapsed -->

### Research rail — the classification disagreement (R-5 P3b-5)

The one sentence the rail prints when a reader has reclassified a document. It was never mirrored
here, and R-5 P3b-5 is the phase that made it truthful: the value it names used to come from a
snapshot frozen on the day of the correction, so once the Office of the Historian fixed the same
mistag the app went on quoting the old reading — and the Undo beside it put that old reading back
into the index. Both now read FRUS's parse as it stands.

#### When FRUS adopts the reader's correction
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1473–1474 | key: panel.classification.overrideNowRedundant | shared: iOS+macOS (single edit point) -->

FRUS now tags this the same way, so your correction no longer changes anything. You can restore FRUS’s classification.

<!-- END SOURCE: panel.classification.overrideNowRedundant -->

#### FRUS's own tagging, beside the reader's correction
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1476–1477 | key: panel.classification.overridden %@ | shared: iOS+macOS (single edit point) -->

FRUS tags this as %@ — reclassified by you.

<!-- END SOURCE: panel.classification.overridden %@ -->

#### The inline noun for an editorial note
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1479–1480 | key: panel.classification.note.inline | shared: iOS+macOS (single edit point) -->

an editorial note

<!-- END SOURCE: panel.classification.note.inline -->

#### The inline noun for a document
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | lines: 1481–1482 | key: panel.classification.document.inline | shared: iOS+macOS (single edit point) -->

a document

<!-- END SOURCE: panel.classification.document.inline -->

### Review Changes sheet — finding a moved passage (R-5 P3b-3)

When a correction moves the text under a highlight, the sheet looks for the exact words the
reader stored and, if it finds them in one place, offers to move the highlight there. These
are the sentences it uses. None of them may claim the passage was deleted: about half of what
a real correction changes is renumbering, where the document id now names a different
document and the passage is elsewhere rather than gone.

#### Move button
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 342–342 | key: document.review.highlight.move | shared: iOS+macOS (single edit point) -->

Move Here

<!-- END SOURCE: document.review.highlight.move -->

#### Found, unmoved
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1021–1022 | key: document.review.search.here | shared: iOS+macOS (single edit point) -->

Found once, still in this position.

<!-- END SOURCE: document.review.search.here -->

#### Found at a new position
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1024–1025 | key: document.review.search.moved | shared: iOS+macOS (single edit point) -->

Found once, at a new position in the corrected text.

<!-- END SOURCE: document.review.search.moved -->

#### Found far away
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1027–1028 | key: document.review.search.far | shared: iOS+macOS (single edit point) -->

Found once, but far from where it was. This can mean the document was renumbered and this one is not the same document — check it before moving anything by hand.

<!-- END SOURCE: document.review.search.far -->

#### Not found
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1030–1031 | key: document.review.search.notFound | shared: iOS+macOS (single edit point) -->

Not found in the current text. The passage may have been edited, or this document may have been renumbered.

<!-- END SOURCE: document.review.search.notFound -->

#### Found more than once
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1034–1037 | keys: document.review.search.ambiguous.one, document.review.search.ambiguous.many | shared: iOS+macOS (single edit point) -->

**One:** Found %@ time, so the app cannot tell which one is yours.

**More:** Found %@ times, so the app cannot tell which one is yours.

<!-- END SOURCE: document.review.search.ambiguous.one/.many -->

#### Too short to search
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 1039–1040 | key: document.review.search.tooShort.v2 | shared: iOS+macOS (single edit point) -->

Too short to look for: a passage this brief can repeat, so finding it once would not prove anything.

<!-- END SOURCE: document.review.search.tooShort.v2 -->

### AI summaries — the prompt a regeneration runs (R-5 P3b-6)

A summary is made with a PROMPT, and until now neither surface said which. macOS printed
“· custom prompt” beside every summary, including the standard-prompt ones, and its Regenerate ran
whichever prompt happened to be oldest — so regenerating a summary made with a prompt of your own
quietly produced one in a different voice. iOS had no regenerate control at all.

Both now name the prompt that MADE the summary, and regenerate with it. A substitute is never
printed as provenance: if the prompt has been deleted, both surfaces say which one Regenerate will
use instead, before it is pressed.

**Read the `shared:` line on each block below.** Most of these strings live in a `#if os(macOS)`
file and exist on that platform alone; three are declared on BOTH surfaces, at two call sites, and
editing one of those without the other makes the twins describe one summary two different ways.

#### The AI-summary badge
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 166–166 | key: summary.block.label | shared: macOS only -->

AI summary

<!-- END SOURCE: summary.block.label -->

#### The prompt that made this summary
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 180–181 | key: summary.block.prompt %@ | shared: iOS+macOS (declared in BOTH — edit both call sites) -->

· %@

<!-- END SOURCE: summary.block.prompt %@ -->

#### Change prompt
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 198–199 | key: summary.block.changePrompt | shared: macOS only -->

Change prompt

<!-- END SOURCE: summary.block.changePrompt -->

#### Regenerate
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 211–212 | key: summary.block.regenerate | shared: iOS+macOS (declared in BOTH — edit both call sites) -->

Regenerate

<!-- END SOURCE: summary.block.regenerate -->

#### No prompt to summarize with
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 230–231 | key: summary.block.noPrompt | shared: macOS only -->

No summarization prompt is available. Add one in Settings → Research → Summarization.

<!-- END SOURCE: summary.block.noPrompt -->

#### Regenerate will substitute a prompt
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 237–238 | key: summary.block.regenerate.fallback %@ | shared: iOS+macOS (declared in BOTH — edit both call sites) -->

Regenerate will use “%@” — the prompt that made this summary is no longer on this device.

<!-- END SOURCE: summary.block.regenerate.fallback %@ -->

#### Where you are in the summary history
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 128–129 | key: summary.history.position %lld %lld | shared: macOS only -->

%lld/%lld

<!-- END SOURCE: summary.history.position %lld %lld -->

#### Where you are in the summary history — spoken
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | lines: 134–135 | key: summary.history.position.a11y %lld %lld | shared: macOS only -->

Summary %lld of %lld

<!-- END SOURCE: summary.history.position.a11y %lld %lld -->

#### Regenerate — spoken
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | lines: 3164–3165 | key: summary.block.regenerate.a11y | shared: iOS only -->

Regenerate this summary

<!-- END SOURCE: summary.block.regenerate.a11y -->

### AI summaries — while one is being made (L197)

*The line beside the spinner, with its button. It stands in the **Summary** section of the rail on iPhone, iPad and the Mac, over the page on an iPhone or an iPad while the rail is out of sight, and in the place of **Summarize Again** in the review of a changed document. A document that fits one call has no parts, and its line is only “Summarizing…” (`panel.summary.generating`), as it was.*

#### The part of a long document that’s being summarized
<!-- SOURCE: FRUSExplorer/Summarization/SummaryRun.swift | SummaryRunCopy.line(for:) | lines: 236–237 | key: summary.run.part %@ %@ | shared: iOS+macOS (single edit point) -->

Summarizing part %1$@ of %2$@…

<!-- END SOURCE: summary.run.part %@ %@ -->

*(Interpolated with the part’s number and how many there are: “Summarizing part 2 of 5…”.)*

#### A long document’s parts, being made into one summary
<!-- SOURCE: FRUSExplorer/Summarization/SummaryRun.swift | SummaryRunCopy.line(for:) | lines: 240–241 | key: summary.run.combining %@ | shared: iOS+macOS (single edit point) -->

Combining the %@ parts…

<!-- END SOURCE: summary.run.combining %@ -->

*(Interpolated with how many parts there are, always two or more: “Combining the 5 parts…”.)*

#### The button that stops it
<!-- SOURCE: FRUSExplorer/Summarization/SummaryRun.swift | SummaryRunCopy.stop | lines: 260–260 | key: summary.run.stop | shared: iOS+macOS (single edit point) -->

Stop

<!-- END SOURCE: summary.run.stop -->

#### The button that stops it — spoken
<!-- SOURCE: FRUSExplorer/Summarization/SummaryRun.swift | SummaryRunCopy.stopLabel | lines: 265–265 | key: summary.run.stop.a11y | shared: iOS+macOS (single edit point) -->

Stop summarizing

<!-- END SOURCE: summary.run.stop.a11y -->

#### Under a finished summary that was made in parts
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | SummaryStripView.body | lines: 3236–3237 | key: document.summary.chunked | shared: iOS only -->

Summarized in parts

<!-- END SOURCE: document.summary.chunked -->

#### The summary over an iPhone's page, as one line — what VoiceOver says it does

*At iOS's text sizes for accessibility the summary over the page is one line, *Summary*, which opens it in the rail (row L201, your answers 1093 and 1095).*

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | SummaryStripView.oneLine | lines: 3072–3073 | key: document.summary.openInRail.hint | shared: iOS only -->

Opens the summary in the Research rail

<!-- END SOURCE: document.summary.openInRail.hint -->

*(It said “Summarized in sections” until L197, your answer 981: the line above says “part,” and so does a batch run.)*

### Review Changes sheet — quotations (R-5 P3b-4)

An excerpt is a copy, not a pointer: the passage was frozen into its collection when it was
captured and renders from that copy, so a correction cannot change what it prints. What a
correction can change is whether those words are still in the record the quotation cites. Each
row therefore says up to two independent things — always what an exact search of the current
text found, and, when there is something to report, which version of the text the quotation was
taken from. The version line is deliberately SILENT when the quotation was taken from the text as
it now reads, and when the sheet has no current version to compare against: a row that speaks is
a row saying something real. The two sentences must never read as though the app were
contradicting itself, and neither mentions the other's subject.

Absence of a version is NOT staleness. A quotation taken from a footnote carries no version at
all, because a footnote selection reports text without offsets, and it is perfectly checkable;
its sentence has to say how it was taken, never that something moved.

#### Quotations — header
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 412–412 | key: document.review.excerpts.header | shared: iOS+macOS (single edit point) -->

Quotations

<!-- END SOURCE: document.review.excerpts.header -->

#### Quotations — footer
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 414–415 | key: document.review.excerpts.footer | shared: iOS+macOS (single edit point) -->

A quotation is a copy, so a correction cannot change what it prints — what it can change is whether those words are still in the record it cites. This is the same check that runs when a collection is exported, and it reads the whole document, footnotes included. So a quotation can be affected by a correction described above as touching only the notes, and a quotation can fail this check for reasons older than any correction. Nothing here edits or removes a quotation: it belongs to its collection, and the collection editor is where you change it.

<!-- END SOURCE: document.review.excerpts.footer -->

#### Quotation — checking
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentChangeReviewSheet.swift | lines: 446–447 | key: document.review.excerpt.checking | shared: iOS+macOS (single edit point) -->

Checking this quotation against the current text…

<!-- END SOURCE: document.review.excerpt.checking -->

#### Quotation — found
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 157–158 | key: document.review.excerpt.verified | shared: iOS+macOS (single edit point) -->

These words are still in the document as it reads now.

<!-- END SOURCE: document.review.excerpt.verified -->

#### Quotation — not found
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 160–161 | key: document.review.excerpt.notFound | shared: iOS+macOS (single edit point) -->

These words are not in the document as it reads now. The passage may have been corrected, or this document may have been renumbered and this one may not be the same document.

<!-- END SOURCE: document.review.excerpt.notFound -->

#### Quotation — the document is gone
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 163–164 | key: document.review.excerpt.vanished | shared: iOS+macOS (single edit point) -->

The document is no longer in the volume, so there is nothing to check the quotation against.

<!-- END SOURCE: document.review.excerpt.vanished -->

#### Quotation — no indexed text to check against
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 169–170 | key: document.review.excerpt.notIndexed.v2 | shared: iOS+macOS (single edit point) -->

There is no indexed text for this document on this device, so the quotation could not be checked.

<!-- END SOURCE: document.review.excerpt.notIndexed.v2 -->

#### Quotation — too short to check
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 172–173 | key: document.review.excerpt.inconclusive | shared: iOS+macOS (single edit point) -->

Too short, or too heavily elided, to check: a fragment this brief appears in too many documents to prove anything.

<!-- END SOURCE: document.review.excerpt.inconclusive -->

#### Quotation — captured from an earlier version
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 188–189 | key: document.review.excerpt.capturedEarlier | shared: iOS+macOS (single edit point) -->

Captured from an earlier version of the text.

<!-- END SOURCE: document.review.excerpt.capturedEarlier -->

#### Quotation — captured with no version recorded
<!-- SOURCE: FRUSCoreKit/DocumentView/ExcerptReview.swift | lines: 191–192 | key: document.review.excerpt.capturedUnversioned | shared: iOS+macOS (single edit point) -->

Captured without a record of which version of the text it came from.

<!-- END SOURCE: document.review.excerpt.capturedUnversioned -->

### The excerpt check on export (M-3, unmirrored until R-5 P3b-4)

The same verifier, reporting on a whole collection in the export sheet. These six sentences
shipped with M-3 and P3b-1 and had never been mirrored here, so their wording could not be
edited from this file. The order they appear in is deliberate: failures lead, because they are
the only category saying something is wrong with the work; the rest are stated as limits on the
check rather than as problems with the quotations.

#### Export check — one quotation not found
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 310–311 | key: excerpt.verify.failures.one | shared: iOS+macOS (single edit point) -->

One quotation was not found in the document it cites.

<!-- END SOURCE: excerpt.verify.failures.one -->

#### Export check — several not found
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 312–313 | key: excerpt.verify.failures.many | shared: iOS+macOS (single edit point) -->

%@ quotations were not found in the documents they cite.

<!-- END SOURCE: excerpt.verify.failures.many -->

#### Export check — one document removed by an update
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 318–319 | key: excerpt.verify.vanished.one | shared: iOS+macOS (single edit point) -->

One quotation cites a document that is no longer in its volume.

<!-- END SOURCE: excerpt.verify.vanished.one -->

#### Export check — several documents removed by an update
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 320–321 | key: excerpt.verify.vanished.many | shared: iOS+macOS (single edit point) -->

%@ quotations cite documents that are no longer in their volumes.

<!-- END SOURCE: excerpt.verify.vanished.many -->

#### Export check — volumes not downloaded
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 326–329 | keys: excerpt.verify.unindexed.one, excerpt.verify.unindexed.many | shared: iOS+macOS (single edit point) -->

**One:** %@ could not be checked — its volume is not downloaded.

**More:** %@ could not be checked — their volumes are not downloaded.

<!-- END SOURCE: excerpt.verify.unindexed.one/.many -->

#### Export check — too short to check
<!-- SOURCE: FRUSCoreKit/Export/ExcerptVerifier.swift | lines: 334–335 | keys: excerpt.verify.inconclusive.one, excerpt.verify.inconclusive.many | shared: iOS+macOS (single edit point) -->

**One:** %@ was too short to check.

**More:** %@ were too short to check.

<!-- END SOURCE: excerpt.verify.inconclusive.one/.many -->

### Collections Export

#### Native-format export explanation
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | CollectionExportSheet.nativeShareOptions | lines: 921–922 | key: export.native.hint | shared: iOS+macOS (single edit point) -->

Shares an editable copy of this collection: its documents, settings, sections, prose and headnotes, each headnote named by who wrote it. Recipients open it in FRUS Explorer and download any volumes they don’t have. Your research notes stay private unless you include them above.

<!-- END SOURCE: export.native.hint -->

Note: the apostrophe in "don’t" is a curly quote (U+2019), copied verbatim from source.

#### What the export will print — the export sheet's sentence (L35)
<!-- L35 (2026-11-27; the third review's J9, decision 192): the first thing the export sheet says, on every platform, written from what the export counts of the collection's documents, where 1.0 read the collection's defaults ("Exports the full text of each document, with headnotes, …"). The sentence is put together from the pieces below: a lead that counts the documents and says how they print, then ", with" and a list of what prints with them, joined in the system's list form ("a, b, and c"). Every `%@` is a number the app formats. The reused key `collection.export.summary.wordCloud` is also 1.0's sentence's, in Models/Collection.swift, which the editor still shows; an edit here reaches both. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExportSentence.swift | CollectionExportSentence | lines: 57–181 | keys: export.sentence.noDocuments, export.sentence.native.one %@, export.sentence.native.many %@, export.sentence.highlights, collection.export.summary.wordCloud, export.sentence.notes, export.sentence.with %1$@ %2$@, export.sentence.citations.one %@, export.sentence.citations.many %@, export.sentence.passages.one %@, export.sentence.passages.many %@, export.sentence.full.one %@, export.sentence.full.many %@, export.sentence.summaries.one %@, export.sentence.summaries.many %@, export.sentence.mixed.full %@, export.sentence.mixed.passages %@, export.sentence.mixed.summaries.one %@, export.sentence.mixed.summaries.many %@, export.sentence.mixed.citations.one %@, export.sentence.mixed.citations.many %@, export.sentence.mixed %1$@ %2$@, export.sentence.headnote.one, export.sentence.headnote.none, export.sentence.headnotes %1$@ %2$@ | shared: iOS+macOS (single edit point) | same text also in: FRUSExplorer/Models/Collection.swift (collection.export.summary.wordCloud) -->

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

#### What this device lacks for an export of summaries (#2018, L35)
<!-- L35 (#2018, decision 198): the line under the export sheet's sentence, and the message an export stops with, where documents print a summary that is not stored and Apple Intelligence cannot write one on this device. The count comes first; the reason after it is the app's own sentence for why Apple Intelligence cannot summarize here (`ai.availability.notEnabled`, `.notEnabled.mac` and `.modelNotReady`, in 09-Settings-and-App.md), or, on a device that cannot run it, the sentence below. Until L35 such an export ended "The export could not be rendered.", even with every summary stored. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionContentResolver.swift | CollectionSummaryExportError.errorDescription | lines: 1120–1134 | keys: export.summaries.missing.one %@, export.summaries.missing.many %@, export.summaries.notEligible | shared: iOS+macOS (single edit point) -->

**One document / several:** %@ document has no stored summary. / %@ documents have no stored summary.

**On a device that cannot run Apple Intelligence:** Apple Intelligence, which writes summaries, is not available on this device.

<!-- END SOURCE: export.summaries -->

#### Format — the export sheet's menu at the accessibility text sizes (L35)
<!-- L35: on iPhone and iPad at the accessibility text sizes the export sheet chooses its format from a menu at its foot, beside this label, in place of the grid of cards. Each name in the menu has its card’s line under it, drawn since row L169 (2026-12-22). -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.formatMenu, ExportSheetView.iOSExportBar | lines: 289–289, 646–646 | key: export.format.menu | shared: iOS only -->

Format

<!-- END SOURCE: export.format.menu -->

#### Paper size — under the PDF and Word cards (L48)
<!-- L48 (2026-11-28; the owner's answer of 2026-11-27, "Split by who it follows"): the paper the PDF and the Word file are laid out on, shown under those two cards. It is the device's choice, kept for every collection, and not the collection's: a paper size follows the person who prints. The menu's first choice, until one is made, is *Not chosen*; the line under it depends on the card and on whether a paper is chosen. The two sizes' names and dimensions are the next block's. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | CollectionPaperSizeMemory | lines: 1538–1561 | keys: export.paper.label, export.paper.notChosen, export.paper.caption.notChosen.word, export.paper.caption.notChosen.pdf, export.paper.caption.chosen | shared: iOS+macOS (single edit point) -->

**The control:** Paper size

**Its first choice, until one is made:** Not chosen

**Under it, with the Word card and no paper chosen:** Until you choose, the Word file names no paper size, so Word or Pages uses its own. Your choice is kept on this device, for every collection.

**With the PDF card and no paper chosen:** Until you choose, the PDF prints on Letter. Your choice is kept on this device, for every collection.

**With a paper chosen:** Kept on this device, for every collection’s PDF and Word file.

<!-- END SOURCE: export.paper -->

#### Paper size — the two sizes (L48)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPaperSize.displayName, CollectionPaperSize.dimensions | lines: 924–933 | keys: export.paper.letter, export.paper.a4, export.paper.letter.dimensions, export.paper.a4.dimensions | shared: iOS+macOS (single edit point) -->

**Their names:** Letter / A4

**Under each name in the menu:** 8.5 × 11 in / 210 × 297 mm

<!-- END SOURCE: export.paper.sizes -->

#### Export format grid — Web page
<!-- #1688 (2026-10-19), decision 67: the caption under the HTML card in the export sheet's format grid, where it
     read "Web page + word cloud" though PDF and Word carry the word-cloud overview too when it is on. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExporter+App.swift | ExportFormat.gridCaption | key: export.grid.html.caption.v2 -->

Web page

<!-- END SOURCE: export.grid.html.caption.v2 -->

#### The words before the volume's heading under a title of the author's (L34)
<!-- L34 (2026-11-27), decision 154: the owner's words, fixed. They stand before the volume's heading wherever a
     title of the author's leads a document, in every export, and open a titled contents row's second line. An
     author cannot change or empty them. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.asPublishedLabel | lines: 418–418 | key: collection.document.asPublished | shared: iOS+macOS (single edit point) -->

As published:

<!-- END SOURCE: collection.document.asPublished -->

#### The label over a document's headnote in an export
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.headnoteLabel | lines: 729–729 | key: collection.headnote.label | same text also in: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

Headnote

<!-- END SOURCE: collection.headnote.label -->

#### The label over a summary printed in a document's place
<!-- L34: a key of its own from L34; the three exporters each printed the word as written in their code. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.summaryLabel | lines: 734–734 | key: collection.summary.label | shared: iOS+macOS (single edit point) -->

Summary

<!-- END SOURCE: collection.summary.label -->

#### The label before a document's source note in an export
<!-- L34: a key of its own from L34; the three exporters each printed the word as written in their code. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.sourceLabel | lines: 739–739 | key: collection.source.label | shared: iOS+macOS (single edit point) -->

Source:

<!-- END SOURCE: collection.source.label -->

#### The label before the documents a document names in the collection
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.seeAlsoLabel | lines: 744–744 | key: collection.related.label | shared: iOS+macOS (single edit point) -->

See also:

<!-- END SOURCE: collection.related.label -->

#### The label over a research note in an export
<!-- L34: a key of its own from L34; the three exporters each printed the words as written in their code. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.researchNoteLabel | lines: 749–749 | key: collection.researchNote.label | shared: iOS+macOS (single edit point) -->

Research Note

<!-- END SOURCE: collection.researchNote.label -->

#### A document's region, where another region shares its name (L121)
<!-- L121 (2026-12-09), the owner's answer 355 (#2199): where the volume's heading leads, each document's section in the web page, its preview and the tagged PDF is a region named by the document's short citation, which a screen reader says as its reader moves from one landmark to the next. Until L121 a region was named "Document N" alone, which every volume repeats. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionDocumentPlan.swift | CollectionDocumentPlan.regionName(_:entry:of:) | lines: 771–772 | key: collection.region.entry %@ %@ %@ | shared: iOS+macOS (single edit point) -->

*The name of a document's region where two or more regions of the export would share it, as one document added twice does: `%1$@` is the document's short citation without its italics or its closing period, `%2$@` this region's place among those that share it, from 1, and `%3$@` how many share it: *FRUS, 1977–1980, vol. VI, doc. 1, entry 2 of 2*. A region whose name no other shares is named by the short citation alone.*

%1$@, entry %2$@ of %3$@

<!-- END SOURCE: collection.region.entry %@ %@ %@ -->

#### Under a headnote in an export — Apple Intelligence wrote it (L58)
<!-- L58 (2026-11-28; decision 194): the line under a headnote names its writer, `\(label)` being the word the collection labels a headnote with (Headnote, or the compiler's own). Until L58 it read "AI-generated summary · Apple Intelligence (on-device)", and an edited one "AI-generated summary, edited by you", which a recipient's export printed under the sender's headnote (the third review's J8). -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2045–2046 | key: export.headnote.by.appleIntelligence | shared: iOS+macOS (single edit point) -->

\(label) by Apple Intelligence (on-device)

<!-- END SOURCE: export.headnote.by.appleIntelligence -->

#### Under a headnote in an export — a person wrote it, by name (L58)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2048–2049 | key: export.headnote.by.person | shared: iOS+macOS (single edit point) -->

\(label) by \(name)

<!-- END SOURCE: export.headnote.by.person -->

#### Under a headnote in an export — a person edited Apple Intelligence's draft (L58)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2053–2054 | key: export.headnote.by.personFromDraft | shared: iOS+macOS (single edit point) -->

\(label) by \(name), from a draft by Apple Intelligence

<!-- END SOURCE: export.headnote.by.personFromDraft -->

#### Under a headnote in an export — an edit of Apple Intelligence's draft that names no one (L58)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionAIAttribution.headnoteLabel(writer:label:) | lines: 2056–2057 | key: export.headnote.by.unnamedFromDraft | shared: iOS+macOS (single edit point) -->

\(label) drafted by Apple Intelligence and edited

<!-- END SOURCE: export.headnote.by.unnamedFromDraft -->

### The headnote card's chip, in a document's settings (L69)

*L69 (2026-11-29; decision 297): the chip at the top of a document's headnote card says whose headnote it is, as every export names the writer under the headnote (the four blocks above). VoiceOver reads the export's own line for it, in the collection's word for a headnote, and where an export prints none, the chip's words. Until L69 the chip read the headnote's authorship alone, so a colleague's headnote that came in a collection file read *Yours*, and so did your own. **Three of the six are new, the row's proposal, and the words are yours to choose** (the plan of record's L69): the name alone, *AI · edited by* a name, and *Writer not named*.*

#### The chip — Apple Intelligence's draft, unedited
<!-- 1.0's words, unchanged. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2243–2243 | key: collection.inspector.headnote.chip.ai | shared: iOS+macOS (single edit point) -->

AI draft

<!-- END SOURCE: collection.inspector.headnote.chip.ai -->

#### The chip — a person's headnote, by name (L69)
<!-- L69, new: the name the headnote carries, the one it was stamped with, else the collection's author line (decision 234). So your own headnote shows your author line where it read *Yours*, and a colleague's the colleague's name. The name alone, since an author line can be a byline such as "Prepared for HIST 310", which reads badly after "By". -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2245–2245 | key: collection.inspector.headnote.chip.person | shared: iOS+macOS (single edit point) -->

\(name)

<!-- END SOURCE: collection.inspector.headnote.chip.person -->

#### The chip — Apple Intelligence's draft, edited by a person, by name (L69)
<!-- L69, new: where the export prints *Headnote by Jane Doe, from a draft by Apple Intelligence*. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2247–2248 | key: collection.inspector.headnote.chip.aiEditedBy | shared: iOS+macOS (single edit point) -->

AI · edited by \(name)

<!-- END SOURCE: collection.inspector.headnote.chip.aiEditedBy -->

#### The chip — Apple Intelligence's draft, edited, where no one is named
<!-- 1.0's words, now for an edit that names no one, where the export prints *Headnote drafted by Apple Intelligence and edited*. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2250–2250 | key: collection.inspector.headnote.chip.aiEdited | shared: iOS+macOS (single edit point) -->

AI · edited

<!-- END SOURCE: collection.inspector.headnote.chip.aiEdited -->

#### The chip — your headnote, where it names no one (L69)
<!-- L69: 1.0's word, now for one case only: a headnote you wrote while the collection had no author line, which carries no name and has no line under it in an export. Give the collection an author line and the chip and the export both name it by that line. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2252–2252 | key: collection.inspector.headnote.chip.user | shared: iOS+macOS (single edit point) -->

Yours

<!-- END SOURCE: collection.inspector.headnote.chip.user -->

#### The chip — a headnote whose collection file named no one (L69)
<!-- L69, new: a person's headnote that came in a collection file which named no writer for it. No author line of yours claims it, and an export prints no line under it. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | HeadnoteWriterChip.text | lines: 2254–2254 | key: collection.inspector.headnote.chip.unnamed | shared: iOS+macOS (single edit point) -->

Writer not named

<!-- END SOURCE: collection.inspector.headnote.chip.unnamed -->

### The headnote card's blank start, in a document's settings (L83)

*L83 (2026-12-02; #2130): the card opens on a document's stored summary, and **Edit** keeps Apple Intelligence's part in the caption however much of its text you replace. **Write Your Own**, beside Edit wherever the card shows Apple Intelligence's draft or an edit of it, opens the editor blank, and what you save there is captioned as yours alone (*Headnote by* the author line). **Both are new, the row's proposal, and the words are yours to choose** (the plan of record's L83).*

#### The card's action that opens the editor blank (L83)
<!-- L83, new: a button beside Edit and Regenerate, with the compose glyph, offered only over Apple Intelligence's draft or an edit of it: over your own headnote, or none, Edit's save is already yours. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteActions(summary:) | lines: 2131–2131 | key: collection.inspector.headnote.writeYourOwn | shared: iOS+macOS (single edit point) -->

Write Your Own

<!-- END SOURCE: collection.inspector.headnote.writeYourOwn -->

#### Under Edit's editor, over Apple Intelligence's text (L83)
<!-- L83, new: a small line between the editor and its Cancel and Save, shown only where Edit opened on Apple Intelligence's draft or an edit of it. It names the action above by its label, so keep the two alike. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteCard | lines: 1283–1284 | key: collection.inspector.headnote.editsDraft | shared: iOS+macOS (single edit point) -->

Saved as an edit of Apple Intelligence’s draft. To write your own instead, cancel and choose Write Your Own.

<!-- END SOURCE: collection.inspector.headnote.editsDraft -->

#### Regenerate's question, over a headnote you wrote or edited (L94)
<!-- L94 (D5 of the Mac sitting of 2026-12-03), new: an alert, with Replace and Cancel, before Apple Intelligence's new draft takes the place of a headnote you wrote or your edit of a draft; an untouched draft is redrafted at once, with no question. The words are yours, from your answer (148). -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.replaceHeadnoteQuestion | lines: 1333–1334 | key: collection.inspector.headnote.replace.question | shared: iOS+macOS (single edit point) -->

Replace your headnote with a new draft?

<!-- END SOURCE: collection.inspector.headnote.replace.question -->

#### Its button that replaces the headnote (L94)
<!-- L94, new: the question's destructive button, beside Cancel. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteCard | lines: 1322–1322 | key: collection.inspector.headnote.replace | shared: iOS+macOS (single edit point) -->

Replace

<!-- END SOURCE: collection.inspector.headnote.replace -->


### The Note on the Text (L58)

*L58 (2026-11-28; the Collections design's §3.6): the Note on the Text, a block of the collection's that says what its documents print beside the volumes' text. Each paragraph prints only where it has something to say, and the Note prints nothing at all where none has. **These are the row's proposal, and the words are yours to choose** (the plan of record's L58): edit any of them here. A document is named by its number in the contents list, `\(names.phrase(…))` giving "document 3", "documents 2 and 5" or "documents 1–4 and 7", or in the collection’s own word where it numbers its documents (L193), "Item 3" or "Items 1–4 and 7"; `\(names.opening(…))` is the same at the start of a sentence, with a capital. A sentence is said for the whole collection where it holds for every document. `_…_` prints in italics.*

#### The Note's row in the outline — the line under its name
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionGeneratedEntryRow.caption | lines: 955–956 | key: collection.entry.generated.noteOnTheText.caption | shared: iOS+macOS (single edit point) -->

Written from your overrides on what the collection’s documents print: your titles, dates, headnotes, and numbers, and what is left out. Prints nothing where there is nothing to say.

<!-- END SOURCE: collection.entry.generated.noteOnTheText.caption -->

#### Which numbers — the collection’s own (L193)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.numbersParagraph(_:) | lines: 2449–2449 | key: collection.note.numbers.own | shared: iOS+macOS (single edit point) -->

*Your answers 1047 and 1052. The Note’s first paragraph wherever the collection numbers its documents, even where it has nothing else to say. The two are the collection’s own words for its first two numbers: “Item 1” and “Item 2”, or “Reading 1” and “Reading 2”.*

This collection numbers its documents in its own order, as _\(first)_, _\(second)_, and so on. A number after _Document_ or _doc._ is the document’s number in its volume.

<!-- END SOURCE: collection.note.numbers.own -->

#### Which numbers — the contents list’s (L193)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.numbersParagraph(_:) | lines: 2443–2443 | key: collection.note.numbers.contents | shared: iOS+macOS (single edit point) -->

*Your answers 1049 and 1052. The Note’s first paragraph where the collection doesn’t number its documents, and only where a sentence after it calls a document by its number.*

This note numbers the documents as the contents list does, not as their volumes do.

<!-- END SOURCE: collection.note.numbers.contents -->

#### Titles — every document titled
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2460–2461 | key: collection.note.titles.all | shared: iOS+macOS (single edit point) -->

This collection’s author set every document’s title; under each, the _As published:_ line shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.all -->

#### Titles — one document titled
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2463–2464 | key: collection.note.titles.one | shared: iOS+macOS (single edit point) -->

This collection’s author set the title of \(names.phrase(titled)); under that title, the _As published:_ line shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.one -->

#### Titles — some documents titled
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2466–2467 | key: collection.note.titles.some | shared: iOS+macOS (single edit point) -->

This collection’s author set the titles of \(names.phrase(titled)); under each, the _As published:_ line shows the document’s heading as its volume printed it.

<!-- END SOURCE: collection.note.titles.some -->

#### Date lines — the one titled document has one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2475–2476 | key: collection.note.dateLines.underIt | shared: iOS+macOS (single edit point) -->

The author also set the date line under that title.

<!-- END SOURCE: collection.note.dateLines.underIt -->

#### Date lines — every titled document has one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2477–2478 | key: collection.note.dateLines.underEach | shared: iOS+macOS (single edit point) -->

The author also set the date line under each title.

<!-- END SOURCE: collection.note.dateLines.underEach -->

#### Date lines — one of the titled documents has one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2480–2481 | key: collection.note.dateLines.one | shared: iOS+macOS (single edit point) -->

The author also set the date line under the title of \(names.phrase(dated)).

<!-- END SOURCE: collection.note.dateLines.one -->

#### Date lines — some of the titled documents have one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.titlesParagraph | lines: 2483–2484 | key: collection.note.dateLines.some | shared: iOS+macOS (single edit point) -->

The author also set the date lines under the titles of \(names.phrase(dated)).

<!-- END SOURCE: collection.note.dateLines.some -->

#### Left out — every document a summary
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2499–2500 | key: collection.note.summaries.all | shared: iOS+macOS (single edit point) -->

Apple Intelligence summarized every document; each summary stands in place of its text.

<!-- END SOURCE: collection.note.summaries.all -->

#### Left out — one document a summary
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2502–2503 | key: collection.note.summaries.one | shared: iOS+macOS (single edit point) -->

Apple Intelligence summarized \(names.phrase(summaries)); the summary stands in place of its text.

<!-- END SOURCE: collection.note.summaries.one -->

#### Left out — some documents summaries
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2505–2506 | key: collection.note.summaries.some | shared: iOS+macOS (single edit point) -->

Apple Intelligence summarized \(names.phrase(summaries)); each summary stands in place of its text.

<!-- END SOURCE: collection.note.summaries.some -->

#### Left out — every document by its citation
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2515–2516 | key: collection.note.citations.all | shared: iOS+macOS (single edit point) -->

Every document is listed by its citation alone.

<!-- END SOURCE: collection.note.citations.all -->

#### Left out — one document by its citation
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2518–2519 | key: collection.note.citations.one | shared: iOS+macOS (single edit point) -->

\(names.opening(citations)) is listed by its citation alone.

<!-- END SOURCE: collection.note.citations.one -->

#### Left out — some documents by their citations
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2521–2522 | key: collection.note.citations.some | shared: iOS+macOS (single edit point) -->

\(names.opening(citations)) are listed by their citations alone.

<!-- END SOURCE: collection.note.citations.some -->

#### Left out — every document's footnotes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2528–2529 | key: collection.note.footnotes.all | shared: iOS+macOS (single edit point) -->

Footnotes’ text is left out; their numbers remain in the text.

<!-- END SOURCE: collection.note.footnotes.all -->

#### Left out — some documents' footnotes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2530–2531 | key: collection.note.footnotes.some | shared: iOS+macOS (single edit point) -->

Footnotes’ text is left out of \(names.phrase(footnotes)); their numbers remain in the text.

<!-- END SOURCE: collection.note.footnotes.some -->

#### Left out — every archival source note
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2536–2537 | key: collection.note.sourceNotes.all | shared: iOS+macOS (single edit point) -->

The archival source notes are left out.

<!-- END SOURCE: collection.note.sourceNotes.all -->

#### Left out — one archival source note
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2539–2540 | key: collection.note.sourceNotes.one | shared: iOS+macOS (single edit point) -->

The archival source note of \(names.phrase(sourceNotes)) is left out.

<!-- END SOURCE: collection.note.sourceNotes.one -->

#### Left out — some archival source notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.leftOutParagraph | lines: 2542–2543 | key: collection.note.sourceNotes.some | shared: iOS+macOS (single edit point) -->

The archival source notes of \(names.phrase(sourceNotes)) are left out.

<!-- END SOURCE: collection.note.sourceNotes.some -->

#### Headnotes — Apple Intelligence wrote them: every headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2626–2627 | key: collection.note.headnotes.appleIntelligence.all | shared: iOS+macOS (single edit point) -->

Apple Intelligence wrote the headnotes.

<!-- END SOURCE: collection.note.headnotes.appleIntelligence.all -->

#### Headnotes — Apple Intelligence wrote them: one document’s
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2629–2630 | key: collection.note.headnotes.appleIntelligence.one | shared: iOS+macOS (single edit point) -->

Apple Intelligence wrote the headnote to \(documents).

<!-- END SOURCE: collection.note.headnotes.appleIntelligence.one -->

#### Headnotes — Apple Intelligence wrote them: some documents’
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2632–2633 | key: collection.note.headnotes.appleIntelligence.some | shared: iOS+macOS (single edit point) -->

Apple Intelligence wrote the headnotes to \(documents).

<!-- END SOURCE: collection.note.headnotes.appleIntelligence.some -->

#### Headnotes — a person wrote them, by name: every headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2635–2636 | key: collection.note.headnotes.person.all | shared: iOS+macOS (single edit point) -->

\(name) wrote the headnotes.

<!-- END SOURCE: collection.note.headnotes.person.all -->

#### Headnotes — a person wrote them, by name: one document’s
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2638–2639 | key: collection.note.headnotes.person.one | shared: iOS+macOS (single edit point) -->

\(name) wrote the headnote to \(documents).

<!-- END SOURCE: collection.note.headnotes.person.one -->

#### Headnotes — a person wrote them, by name: some documents’
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2641–2642 | key: collection.note.headnotes.person.some | shared: iOS+macOS (single edit point) -->

\(name) wrote the headnotes to \(documents).

<!-- END SOURCE: collection.note.headnotes.person.some -->

#### Headnotes — a person wrote them, and names no one: every headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2644–2645 | key: collection.note.headnotes.byHand.all | shared: iOS+macOS (single edit point) -->

This collection’s author wrote the headnotes by hand, without Apple Intelligence.

<!-- END SOURCE: collection.note.headnotes.byHand.all -->

#### Headnotes — a person wrote them, and names no one: one document’s
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2647–2648 | key: collection.note.headnotes.byHand.one | shared: iOS+macOS (single edit point) -->

This collection’s author wrote the headnote to \(documents) by hand, without Apple Intelligence.

<!-- END SOURCE: collection.note.headnotes.byHand.one -->

#### Headnotes — a person wrote them, and names no one: some documents’
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2650–2651 | key: collection.note.headnotes.byHand.some | shared: iOS+macOS (single edit point) -->

This collection’s author wrote the headnotes to \(documents) by hand, without Apple Intelligence.

<!-- END SOURCE: collection.note.headnotes.byHand.some -->

#### Headnotes — a person edited Apple Intelligence’s draft, by name: every headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2653–2654 | key: collection.note.headnotes.fromDraftByPerson.all | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnotes, and \(name) edited them.

<!-- END SOURCE: collection.note.headnotes.fromDraftByPerson.all -->

#### Headnotes — a person edited Apple Intelligence’s draft, by name: one document’s
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2656–2657 | key: collection.note.headnotes.fromDraftByPerson.one | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnote to \(documents), and \(name) edited it.

<!-- END SOURCE: collection.note.headnotes.fromDraftByPerson.one -->

#### Headnotes — a person edited Apple Intelligence’s draft, by name: some documents’
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2659–2660 | key: collection.note.headnotes.fromDraftByPerson.some | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnotes to \(documents), and \(name) edited them.

<!-- END SOURCE: collection.note.headnotes.fromDraftByPerson.some -->

#### Headnotes — an edit of Apple Intelligence’s draft that names no one: every headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2662–2663 | key: collection.note.headnotes.fromDraftByHand.all | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnotes, and this collection’s author edited them.

<!-- END SOURCE: collection.note.headnotes.fromDraftByHand.all -->

#### Headnotes — an edit of Apple Intelligence’s draft that names no one: one document’s
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2665–2666 | key: collection.note.headnotes.fromDraftByHand.one | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnote to \(documents), and this collection’s author edited it.

<!-- END SOURCE: collection.note.headnotes.fromDraftByHand.one -->

#### Headnotes — an edit of Apple Intelligence’s draft that names no one: some documents’
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.headnotesSentence(_:_:) | lines: 2668–2669 | key: collection.note.headnotes.fromDraftByHand.some | shared: iOS+macOS (single edit point) -->

Apple Intelligence drafted the headnotes to \(documents), and this collection’s author edited them.

<!-- END SOURCE: collection.note.headnotes.fromDraftByHand.some -->

#### Quoted passages — one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.quotedPassagesParagraph | lines: 2679–2680 | key: collection.note.excerpts.one | shared: iOS+macOS (single edit point) -->

The passage quoted in this collection is an excerpt from its cited document, with any omission marked. FRUS Explorer looks for it in that document’s text, allowing for differences of spacing, quotation marks, dashes, and capitals, and for the omissions marked, but not for any difference of wording.

<!-- END SOURCE: collection.note.excerpts.one -->

#### Quoted passages — more than one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.quotedPassagesParagraph | lines: 2681–2682 | key: collection.note.excerpts.many | shared: iOS+macOS (single edit point) -->

The %@ passages quoted in this collection are excerpts from their cited documents, with any omission marked. FRUS Explorer looks for each in its document’s text, allowing for differences of spacing, quotation marks, dashes, and capitals, and for the omissions marked, but not for any difference of wording.

<!-- END SOURCE: collection.note.excerpts.many -->

#### Reworded labels — one word and the app's it stands for
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2695–2696 | key: collection.note.labels.pair | shared: iOS+macOS (single edit point) -->

_\(word)_ for \(label.appWord)

<!-- END SOURCE: collection.note.labels.pair -->

#### Reworded labels — one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2701–2702 | key: collection.note.labels.one | shared: iOS+macOS (single edit point) -->

One label uses the collection author’s own word in place of FRUS Explorer’s default: \(list).

<!-- END SOURCE: collection.note.labels.one -->

#### Reworded labels — more than one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.labelsParagraph | lines: 2703–2704 | key: collection.note.labels.some | shared: iOS+macOS (single edit point) -->

These labels use the collection author’s own words in place of FRUS Explorer’s defaults: \(list).

<!-- END SOURCE: collection.note.labels.some -->

#### Naming documents — one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.documentsPhrase(_:) | lines: 2714–2714 | key: collection.note.document | shared: iOS+macOS (single edit point) -->

document \(list)

<!-- END SOURCE: collection.note.document -->

#### Naming documents — more than one
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.documentsPhrase(_:) | lines: 2715–2715 | key: collection.note.documents | shared: iOS+macOS (single edit point) -->

documents \(list)

<!-- END SOURCE: collection.note.documents -->

#### Naming documents — the word before the last of a list
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.joined(_:) | lines: 2723–2723 | key: collection.note.and | shared: iOS+macOS (single edit point) -->

and

<!-- END SOURCE: collection.note.and -->

### A block with nothing to list (row Copy-5)

*Row Copy-5 (2026-12-09): the one row a generated block prints when the collection's documents give it no entries and no line of coverage stands in its place. Until Copy-5 it read *Nothing to list — this collection’s documents provided no entries for this block.*, which the voice guide's rule 12 (fewer dashes) and rule 17 ("block" is the app's own word, and whoever reads an export hasn't seen the screen) rewrite.*

#### The row under a generated block's title, when it has nothing to list
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.emptyRowText | lines: 471–472 | key: collection.generated.emptyRow | shared: iOS+macOS (single edit point) -->

None of this collection’s documents has anything to list here.

<!-- END SOURCE: collection.generated.emptyRow -->

#### The Persons Index's row, when its rule leaves no one (L134)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.personsIndexBelowThresholdText | lines: 479–480 | key: collection.generated.personsIndex.belowThreshold | shared: iOS+macOS (single edit point) -->

*L134 (#2228, 2026-12-17): the Persons Index's one row where the collection holds four or more documents and the editors tagged nobody in two of them, as in R12's collection *R12 L112*, where they tagged ten people in its one document from 1955–1957 vol. VI. Until L134 the index printed the row above, which says the documents named no one. Its numbers are the rule's: a change to the rule changes this text. The wording is the owner's answer 593 ("Say the rule, tagged", 02:44:56 UTC on 2026-12-17), over listing everyone where the rule would leave no one. It says *tagged* where R12's draft and the row's first wording said *named*: read under the line of coverage, *named* was false where a document names people its editors did not tag.*

In a collection of four or more documents, FRUS Explorer lists only the people the editors tagged in at least two of them. No one in this collection is tagged in more than one.

<!-- END SOURCE: collection.generated.personsIndex.belowThreshold -->

### The line of coverage (L50)

*L50 (2026-11-28; the Collections design's §8.2, A1): a line under a block's title, under its tick in step 2 of Collection settings and on its row in the outline, saying what the collection's volumes give the block where some or all of them give it nothing — the Persons Index fills from the people the volumes' editors tagged, and Sources & Archives from the source notes they wrote, and 265 of the 553 volumes tag no one, 53 write no source note. Where no volume gives the block anything, the line takes the place of *Nothing to list*. It is read from the bundled count of each volume's annotations (`volume-annotations-index.json`), so it names volumes and never documents. **Your choice for the two sentences over several volumes** was "The browser's line, adapted" (Wave 6 prep, decision 6), after the People browser's caption, *People are tagged in 288 of 553 volumes, and only those volumes' people appear here.* The one-volume sentence ("in this collection's one volume") and the other three lists' sentences in the same shape are the row's proposal, yours to edit here: Sources & Archives' now, *Documents Cited, Not Included*'s since L51 and *Abbreviations & Terms*' since L52 (the sections below). `%1$@` is how many of the collection's volumes give the block something and `%2$@` how many volumes the collection's documents are from; the first sentence of each set is said when one volume does, the second when several do. The *See also* line has no tick, row or title of its own, so it has no line.*

#### Persons Index — the people the editors tagged: some of the volumes, one of them giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2863–2864 | key: collection.coverage.people.some.one | shared: iOS+macOS (single edit point) -->

The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only that volume’s people are listed.

<!-- END SOURCE: collection.coverage.people.some.one -->

#### Persons Index — the people the editors tagged: some of the volumes, several giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2865–2866 | key: collection.coverage.people.some.many | shared: iOS+macOS (single edit point) -->

The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only those volumes’ people are listed.

<!-- END SOURCE: collection.coverage.people.some.many -->

#### Persons Index — the people the editors tagged: none of several volumes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2867–2868 | key: collection.coverage.people.none | shared: iOS+macOS (single edit point) -->

The editors tagged people in none of this collection’s volumes, so no one is listed.

<!-- END SOURCE: collection.coverage.people.none -->

#### Persons Index — the people the editors tagged: the collection's one volume gives it nothing
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2869–2870 | key: collection.coverage.people.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not tag people in this collection’s one volume, so no one is listed.

<!-- END SOURCE: collection.coverage.people.none.oneVolume -->

#### Sources & Archives — the source notes the editors wrote: some of the volumes, one of them giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2873–2874 | key: collection.coverage.sourceNotes.some.one | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only that volume’s sources are listed.

<!-- END SOURCE: collection.coverage.sourceNotes.some.one -->

#### Sources & Archives — the source notes the editors wrote: some of the volumes, several giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2875–2876 | key: collection.coverage.sourceNotes.some.many | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only those volumes’ sources are listed.

<!-- END SOURCE: collection.coverage.sourceNotes.some.many -->

#### Sources & Archives — the source notes the editors wrote: none of several volumes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2877–2878 | key: collection.coverage.sourceNotes.none | shared: iOS+macOS (single edit point) -->

The editors wrote source notes in none of this collection’s volumes, so no source is listed.

<!-- END SOURCE: collection.coverage.sourceNotes.none -->

#### Sources & Archives — the source notes the editors wrote: the collection's one volume gives it nothing
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2879–2880 | key: collection.coverage.sourceNotes.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not write source notes in this collection’s one volume, so no source is listed.

<!-- END SOURCE: collection.coverage.sourceNotes.none.oneVolume -->

#### Documents Cited, Not Included (L51) — the editors' references to other documents: some of the volumes, one of them giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2883–2884 | key: collection.coverage.documentReferences.some.one | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only that volume’s references are listed.

<!-- END SOURCE: collection.coverage.documentReferences.some.one -->

#### Documents Cited, Not Included (L51) — the editors' references to other documents: some of the volumes, several giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2885–2886 | key: collection.coverage.documentReferences.some.many | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only those volumes’ references are listed.

<!-- END SOURCE: collection.coverage.documentReferences.some.many -->

#### Documents Cited, Not Included (L51) — the editors' references to other documents: none of several volumes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2887–2888 | key: collection.coverage.documentReferences.none | shared: iOS+macOS (single edit point) -->

The editors referred to other documents in none of this collection’s volumes, so no document is listed.

<!-- END SOURCE: collection.coverage.documentReferences.none -->

#### Documents Cited, Not Included (L51) — the editors' references to other documents: the collection's one volume gives it nothing
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2889–2890 | key: collection.coverage.documentReferences.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not refer to other documents in this collection’s one volume, so no document is listed.

<!-- END SOURCE: collection.coverage.documentReferences.none.oneVolume -->

#### Abbreviations & Terms (L52) — the abbreviations the editors linked: some of the volumes, one of them giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2893–2894 | key: collection.coverage.abbreviations.some.one | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only that volume’s terms are listed.

<!-- END SOURCE: collection.coverage.abbreviations.some.one -->

#### Abbreviations & Terms (L52) — the abbreviations the editors linked: some of the volumes, several giving it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2895–2896 | key: collection.coverage.abbreviations.some.many | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only those volumes’ terms are listed.

<!-- END SOURCE: collection.coverage.abbreviations.some.many -->

#### Abbreviations & Terms (L52) — the abbreviations the editors linked: none of several volumes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2897–2898 | key: collection.coverage.abbreviations.none | shared: iOS+macOS (single edit point) -->

The editors linked abbreviations in none of this collection’s volumes, so no term is listed.

<!-- END SOURCE: collection.coverage.abbreviations.none -->

#### Abbreviations & Terms (L52) — the abbreviations the editors linked: the collection's one volume gives it nothing
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionBlockCoverage.words(for:) | lines: 2899–2900 | key: collection.coverage.abbreviations.none.oneVolume | shared: iOS+macOS (single edit point) -->

The editors did not link abbreviations in this collection’s one volume, so no term is listed.

<!-- END SOURCE: collection.coverage.abbreviations.none.oneVolume -->

### Documents Cited, Not Included, and See also by page (L51)

*L51 (2026-11-28; the Collections design's A4 and candidate 10): a block of the documents the collection's documents cite that the collection does not hold, the most cited first, each with the documents citing it beneath by their short form, and a cited document in full. Where the editors cited a page and the index cannot say which document they meant — several documents begin on it and the note names none of them, or the reference runs on ("ff.") or spans documents — the block names the page as they cited it, never a document chosen for them (decision 190): a volume's pages that the same documents cite are one entry, and a page several documents begin on says which. The *See also* line names each of the collection's documents on such a page, with the page after it. **The block's title is yours** (Wave 6 prep, decision 243: "Documents Cited, Not Included (Recommended)"), and an author can still reword it under Wording. The other strings are the row's proposal, yours to edit here. In the page's two forms the first `%@` is the volume's short form (*FRUS*, 1943, vol. III) and the second the page or pages (531; 531, 532 and 543); in the sentences under a page, `%@` is the documents' numbers in their volume (659 and 660); in the See also form, `%@` is the document's short form without its final period and the second the page. The block's line of coverage is L50's, under the section above (the references to documents).*

#### Documents Cited, Not Included — the block's title
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 115–116 | key: collection.generated.documentsCited | shared: iOS+macOS (single edit point) -->

Documents Cited, Not Included

<!-- END SOURCE: collection.generated.documentsCited -->

#### A page, as the editors cited it — one page
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageCitation(volume:pages:) | lines: 1641–1642 | key: collection.generated.documentsCited.page | shared: iOS+macOS (single edit point) -->

%@, p. %@.

<!-- END SOURCE: collection.generated.documentsCited.page -->

#### A page, as the editors cited it — a volume's pages that the same documents cite
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageCitation(volume:pages:) | lines: 1644–1645 | key: collection.generated.documentsCited.pages | shared: iOS+macOS (single edit point) -->

%@, pp. %@.

<!-- END SOURCE: collection.generated.documentsCited.pages -->

#### Under a page: one document begins on it
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1661–1662 | key: collection.generated.documentsCited.begins.one | shared: iOS+macOS (single edit point) -->

Document %@ begins on this page.

<!-- END SOURCE: collection.generated.documentsCited.begins.one -->

#### Under a page: several documents begin on it, and the note names none of them
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1663–1664 | key: collection.generated.documentsCited.begins.many | shared: iOS+macOS (single edit point) -->

Documents \(list) begin on this page. The note does not say which one the editors meant.

<!-- END SOURCE: collection.generated.documentsCited.begins.many -->

#### Under a page: one document is printed on it, none beginning there
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1667–1668 | key: collection.generated.documentsCited.printed.one | shared: iOS+macOS (single edit point) -->

Document %@ is printed on this page.

<!-- END SOURCE: collection.generated.documentsCited.printed.one -->

#### Under a page: several documents are printed on it, none beginning there
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1669–1670 | key: collection.generated.documentsCited.printed.many | shared: iOS+macOS (single edit point) -->

Documents \(list) are printed on this page. The note does not say which one the editors meant.

<!-- END SOURCE: collection.generated.documentsCited.printed.many -->

#### Under a page of a volume that numbers its pages afresh in each document: one document
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1673–1674 | key: collection.generated.documentsCited.numbered.one | shared: iOS+macOS (single edit point) -->

Document %@ prints a page of this number.

<!-- END SOURCE: collection.generated.documentsCited.numbered.one -->

#### Under a page of a volume that numbers its pages afresh in each document: several
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.pageDocumentsText(_:volumeId:numbers:) | lines: 1675–1676 | key: collection.generated.documentsCited.numbered.many | shared: iOS+macOS (single edit point) -->

Documents \(list) each print a page of this number. The note does not say which one the editors meant.

<!-- END SOURCE: collection.generated.documentsCited.numbered.many -->

#### The See also line: a document of the collection on a page the note cites
<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionContentAssembly.citedByPage(_:page:) | lines: 1939–1940 | key: collection.seeAlso.byPage | shared: iOS+macOS (single edit point) -->

%@ (p. %@).

<!-- END SOURCE: collection.seeAlso.byPage -->

### Abbreviations & Terms, and a term's and a name's links in the web page (L52)

*L52 (2026-11-28; the Collections design's A2): a block of the abbreviations and terms the editors linked to their volume's list in the collection's documents, each as the volume prints it, with the volume's own definition and the documents that use it, read from index version 76's table of each document's linked terms (decision 172). A term is listed for a document only where the collection prints the part of it that links the term (decision 188), and the block's line says how many terms were left out and where; a term the editors name only in the list below a document, as 1981–1988 vol. XVI names them, is left out with a sentence of its own, since no export prints that list (J40). An abbreviation that means two things is an entry for each meaning, and an entry the volume prints with two spellings is an entry for each (decision 189); across volumes each definition names its volume. In the web page a term in a document's text links to its entry where the collection has the block, and a name the editors tagged to the person's entry where it has a Persons Index (decisions 174 and 202); elsewhere each is plain text, as a name the editors did not tag always is. **The block's title is yours** (Wave 6 prep, decision 245: "Abbreviations & Terms (Recommended)"), and an author can still reword it under Wording. The other strings are the row's proposal, yours to edit here. In the two sentences for terms linked where the collection does not print, `%1$@` is how many and `%2$@` the parts, from the four below, joined as the Note joins a list (*the text and the footnotes*); in the two for terms named only in a document's list, `%@` is how many. In the definition's form across volumes, the first `%@` is the volume's definition and the second the volume's short form (*FRUS*, 1946, vol. XI). The block's line of coverage is L50's, under the section above (the abbreviations), and these sentences follow it in one paragraph.*

#### Abbreviations & Terms — the block's title
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 118–119 | key: collection.generated.abbreviations | shared: iOS+macOS (single edit point) -->

Abbreviations & Terms

<!-- END SOURCE: collection.generated.abbreviations -->

#### A definition, in a collection that spans volumes: the definition, then its volume
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.abbreviationsRows(documents:numbers:dataSource:) | lines: 1747–1748 | key: collection.generated.abbreviations.inVolume | shared: iOS+macOS (single edit point) -->

%@ (%@)

<!-- END SOURCE: collection.generated.abbreviations.inVolume -->

#### Left out — one term linked only where the collection does not print
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1818–1819 | key: collection.generated.abbreviations.leftOut.one | shared: iOS+macOS (single edit point) -->

%1$@ term is not listed: the documents link it only in %2$@, which this collection does not print.

<!-- END SOURCE: collection.generated.abbreviations.leftOut.one -->

#### Left out — several terms linked only where the collection does not print
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1820–1821 | key: collection.generated.abbreviations.leftOut.many | shared: iOS+macOS (single edit point) -->

%1$@ terms are not listed: the documents link them only in %2$@, which this collection does not print.

<!-- END SOURCE: collection.generated.abbreviations.leftOut.many -->

#### Left out — one term the editors name only in the list below its document
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1827–1828 | key: collection.generated.abbreviations.namedOnly.one | shared: iOS+macOS (single edit point) -->

%@ term is not listed: the editors name it only in the list below its document, which no export prints.

<!-- END SOURCE: collection.generated.abbreviations.namedOnly.one -->

#### Left out — several terms the editors name only in the list below each document
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.line(locale:) | lines: 1829–1830 | key: collection.generated.abbreviations.namedOnly.many | shared: iOS+macOS (single edit point) -->

%@ terms are not listed: the editors name them only in the list below each document, which no export prints.

<!-- END SOURCE: collection.generated.abbreviations.namedOnly.many -->

#### The parts a left-out term is linked in — the headings
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1841–1842 | key: collection.generated.abbreviations.part.heading | shared: iOS+macOS (single edit point) -->

the headings

<!-- END SOURCE: collection.generated.abbreviations.part.heading -->

#### The parts a left-out term is linked in — the text
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1845–1845 | key: collection.generated.abbreviations.part.text | shared: iOS+macOS (single edit point) -->

the text

<!-- END SOURCE: collection.generated.abbreviations.part.text -->

#### The parts a left-out term is linked in — the footnotes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1848–1849 | key: collection.generated.abbreviations.part.footnote | shared: iOS+macOS (single edit point) -->

the footnotes

<!-- END SOURCE: collection.generated.abbreviations.part.footnote -->

#### The parts a left-out term is linked in — the source notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.TermsLeftOut.partNames(_:) | lines: 1852–1853 | key: collection.generated.abbreviations.part.sourceNote | shared: iOS+macOS (single edit point) -->

the source notes

<!-- END SOURCE: collection.generated.abbreviations.part.sourceNote -->

### Archival Files Cited (L53)

*L53 (2026-11-28; the Collections design's A3, *Unprinted material cited*): a block of the archival files the collection's documents' footnotes name, the unprinted material the editors point to, read from the pointers the index stores for each note (`external_citations`), as Source Explorer's *Unprinted Material* shows them for one document. It lists what the footnote grammar reads, which since index version 76 is the post-1963 central files too (decision 191): lot files, presidential library collections, the Department's central files by decimal number and by subject, and the Central Foreign Policy File. Each file is a row, a central file by its class and the Central Foreign Policy File as one file; under it, each note that names it, the document by its short form and the note by the number its volume printed (none where it printed none), then the editors' words, the clause the pointer was read from. It is never part of Sources & Archives, which lists where each document was printed from. **The block's title and the first two sentences of its line are yours** (Wave 6 prep, decision 253: "Archival Files Cited + line (Recommended)", the line as drafted), and an author can still reword the title under Wording. The line's third sentence, after Source Explorer's footer, and the forms of a file's and a note's rows are the row's proposal, yours to edit here. In *Lot %@* the `%@` is the lot's number as the note prints it; in *Central Files, %@* the class (*861.00*, *POL 27 VIET S*); in *%@, note %@.* the first `%@` is the document's short form without its closing period and the second the note's printed number. The block has no line of coverage: the line below is printed under its title on every page that prints the block, with rows or without.*

#### Archival Files Cited — the block's title
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift | CollectionGeneratedBlockType.displayName | lines: 121–122 | key: collection.generated.archivalFilesCited | shared: iOS+macOS (single edit point) -->

Archival Files Cited

<!-- END SOURCE: collection.generated.archivalFilesCited -->

#### The line — the kinds of file listed, for which years
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 2060–2061 | key: collection.generated.archivalFilesCited.line.kinds | shared: iOS+macOS (single edit point) -->

This list names the archival files that the documents’ footnotes cite. They are lot files, presidential library collections, the Department’s central files (by decimal number to 1963, and by subject from 1963 to 1973), and the Central Foreign Policy File (from 1973).

<!-- END SOURCE: collection.generated.archivalFilesCited.line.kinds -->

#### The line — what the grammar does not read
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 2062–2063 | key: collection.generated.archivalFilesCited.line.unread | shared: iOS+macOS (single edit point) -->

A subject file cited without a number, such as POL US–USSR, is not listed.

<!-- END SOURCE: collection.generated.archivalFilesCited.line.unread -->

#### The line — a document's own file
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.archivalFilesCitedLine | lines: 2064–2065 | key: collection.generated.archivalFilesCited.line.ownFile | shared: iOS+macOS (single edit point) -->

A file is listed wherever a footnote cites it, even when the document itself was printed from that file.

<!-- END SOURCE: collection.generated.archivalFilesCited.line.ownFile -->

#### A lot file's row
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CitedFile.init(_:) | lines: 1990–1990 | key: collection.generated.archivalFilesCited.lot | shared: iOS+macOS (single edit point) -->

Lot %@

<!-- END SOURCE: collection.generated.archivalFilesCited.lot -->

#### A central file's row, by its class
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CitedFile.init(_:) | lines: 1999–2000 | key: collection.generated.archivalFilesCited.centralFiles | shared: iOS+macOS (single edit point) -->

Central Files, %@

<!-- END SOURCE: collection.generated.archivalFilesCited.centralFiles -->

#### A note under its file: the document and the note's printed number
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.noteCitation(_:label:) | lines: 2042–2043 | key: collection.generated.archivalFilesCited.note | shared: iOS+macOS (single edit point) -->

%@, note %@.

<!-- END SOURCE: collection.generated.archivalFilesCited.note -->

### Sources & Archives by file class, the Bibliography by volume, the Chronology by administration (L54)

*L54 (2026-11-28; the Collections design's A8, A10 and A11, which decision 171 took with no switch): three of 1.0's blocks print differently, for every collection that has them. **Sources & Archives** groups the Department's central files by class, each document's row naming its own file number, the class in words where the filing manuals let the app say it and, for a decimal class, the classification it was filed under, since the Department renumbered its classes on 1 January 1950; the Central Foreign Policy File is one entry; a central file whose class the index did not read stands by its number; and where NARA scanned what a document was printed from, its row links to the scan with the caveat of its route, the range's in Source Explorer's own words (`source.explorer.scans.caveat`, under Archives) and the roll's below. **The Bibliography** cites each volume once, in the collection's style, and its documents under it by number and the pages each is printed on. **The Chronology** heads each president's documents where they fall under more than one, and a line says how they fall; since L168 (your answer 743) a document dated on a day the presidency changed is under the president in office when it was written, where such a day had a heading of its own. None of these strings is the owner's yet (Wave 6 prep named no decision for L54): all are the row's proposal, yours to edit here. In *Central Files, %@* the `%@` is the class (*861.00*, *POL 27 VIET S*) or the number of a file whose class was not read; in *%@ (%@)* the class in words and then the classification; in the Bibliography's forms the document's number, then a page or two; in the Chronology's, a president and the term's years (*Harry S. Truman*, *1945–1953*).*

#### Sources & Archives — a central file's entry
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1209–1210 | key: collection.generated.sources.centralFiles | shared: iOS+macOS (single edit point) -->

*Before the record group: "Central Files, 861.00, RG 59".*

Central Files, %@

<!-- END SOURCE: collection.generated.sources.centralFiles -->

#### Sources & Archives — an entry of the Paris Peace Conference's own file (L72)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1214–1215 | key: collection.generated.sources.parisPeaceConference | shared: iOS+macOS (single edit point) -->

*L72 (2026-11-29; the owner's answer "By class"): the American Commission to Negotiate Peace kept a decimal file of its own, Record Group 256, and its documents are grouped by the class of the Commission's scheme, keyed with the record group, since many of its numbers are the Department's too. The `%@` is the class (*184.01102*); the record group follows: "Paris Peace Conference Records, 184.01102, RG 256". The row's proposal, not yet the owner's wording.*

Paris Peace Conference Records, %@

<!-- END SOURCE: collection.generated.sources.parisPeaceConference -->

#### Sources & Archives — a case of the Numerical File (L72)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.name | lines: 1217–1218 | key: collection.generated.sources.numericalFileCase | shared: iOS+macOS (single edit point) -->

*L72 (2026-11-29; the owner's answer "Take L72's picks"): from 1906 to 1910 the Department filed by case, and the volumes of 1907 to 1911 cite a document by its case and item (`File No. 4478/1.`). Its documents are grouped by case. The `%@` is the case (*4478*); the record group follows: "Numerical File, case 4478, RG 59". The row's proposal, not yet the owner's wording.*

Numerical File, case %@

<!-- END SOURCE: collection.generated.sources.numericalFileCase -->

#### Sources & Archives — a job of the Central Intelligence Agency's (L167)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.label(for:) | lines: 1349–1349 | key: collection.generated.sources.job | shared: iOS+macOS (single edit point) -->

*L167 (2026-12-22; the owner's answer 741): the Agency's notes print a job number where the Department's print a lot's, and both were headed "Lot %@". The `%@` is the number (*83–00036*), and the repository follows: "Job 83–00036, Central Intelligence Agency". An Archives Visit heads the job the same way.*

Job %@

<!-- END SOURCE: collection.generated.sources.job -->

#### Sources & Archives — the class in words, with its classification
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.description(coveringYears:indexes:) | lines: 1230–1231 | key: collection.generated.sources.classReading | shared: iOS+macOS (single edit point) -->

%@ (%@)

<!-- END SOURCE: collection.generated.sources.classReading -->

#### Sources & Archives — the decimal classification before 1950
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.Classification.phrase | lines: 1127–1128 | key: collection.generated.sources.classification1910 | shared: iOS+macOS (single edit point) -->

*Capitalized where it stands alone, with no class in words.*

classification of 1910–1949

<!-- END SOURCE: collection.generated.sources.classification1910 -->

#### Sources & Archives — the decimal classification from 1950
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.CentralFile.Classification.phrase | lines: 1130–1131 | key: collection.generated.sources.classification1950 | shared: iOS+macOS (single edit point) -->

classification of 1950–1963

<!-- END SOURCE: collection.generated.sources.classification1950 -->

#### Sources & Archives — a scanned range that is one of several
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1288–1289 | key: collection.generated.sources.scan.narrowest | shared: iOS+macOS (single edit point) -->

*After Source Explorer's sentence for a range.*

The link is the narrowest of the %lld scanned ranges that contain it.

<!-- END SOURCE: collection.generated.sources.scan.narrowest -->

#### Sources & Archives — a roll of the Numerical File
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1291–1292 | key: collection.generated.sources.scan.roll | shared: iOS+macOS (single edit point) -->

This is the scan of the entire microfilm roll that holds the case, not a link to this specific document. The roll’s documents are filed in numeric order by case.

<!-- END SOURCE: collection.generated.sources.scan.roll -->

#### Sources & Archives — a roll that is one of several
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.scanCaveat(_:) | lines: 1294–1295 | key: collection.generated.sources.scan.firstRoll | shared: iOS+macOS (single edit point) -->

The link is the first of the %lld rolls that hold it.

<!-- END SOURCE: collection.generated.sources.scan.firstRoll -->

#### Bibliography — a document under its volume, in Chicago and Turabian
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 741–741 | key: collection.generated.bibliography.doc | shared: iOS+macOS (single edit point) -->

*History at State reads "Document %@", the blocks' own form.*

doc. %@

<!-- END SOURCE: collection.generated.bibliography.doc -->

#### Bibliography — the page a document is printed on
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 746–746 | key: collection.generated.bibliography.page | shared: iOS+macOS (single edit point) -->

p. %@

<!-- END SOURCE: collection.generated.bibliography.page -->

#### Bibliography — the pages a document is printed on
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.bibliographyDocumentLine(_:numbers:pages:style:) | lines: 747–748 | key: collection.generated.bibliography.pages | shared: iOS+macOS (single edit point) -->

pp. %@–%@

<!-- END SOURCE: collection.generated.bibliography.pages -->

#### Chronology — a president's heading
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.AdministrationHeading.text(terms:locale:) | lines: 892–893 | key: collection.generated.chronology.administration | shared: iOS+macOS (single edit point) -->

%@, %@

<!-- END SOURCE: collection.generated.chronology.administration -->

#### Chronology — the heading of the days before the first president the app holds
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.AdministrationHeading.text(terms:locale:) | lines: 884–885 | key: collection.generated.chronology.before | shared: iOS+macOS (single edit point) -->

*"Before March 4, 1861", Lincoln's inauguration.*

Before %@

<!-- END SOURCE: collection.generated.chronology.before -->

#### Chronology — the line, where it heads its documents
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.chronologyByAdministrationLine(placesSharedDays:) | lines: 906–907 | key: collection.generated.chronology.line | shared: iOS+macOS (single edit point) -->

FRUS Explorer lists each document under the president in office on the first day it is dated.

<!-- END SOURCE: collection.generated.chronology.line -->

#### Chronology — the line's second part, where the block holds a document of a day two presidents share
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionGeneratedBlocks.chronologyByAdministrationLine(placesSharedDays:) | lines: 910–912 | key: collection.generated.chronology.line.sharedDays | shared: iOS+macOS (single edit point) -->

*Follows the sentence above in the same paragraph.*

A document dated on the day the presidency changed, or to a span of a month or less that includes it, goes under the president in office when it was written. If the document does not show when that was, it goes under the president who held office for most of that working day or span.

<!-- END SOURCE: collection.generated.chronology.line.sharedDays -->

### The word cloud's terms as tables (L55)

*L55 (2026-11-28; the Collections design's A12, the third review's J22): the word cloud a PDF, web page or Word export prepends prints its terms under the image, as two tables: the terms the image places, at most 140, with how often each occurs; and the same count's distinctive terms, ranked by the keyness the Word Cloud's *Distinctive* uses, with the caveats it carries on screen. The web page and Word print them as tables with a header for each column, numbers to the right; a PDF prints the same rows as lines, a row's cells between bars, as it prints a volume's tables. Lines under each table say what was counted (every document's full text with its notes, whatever the export prints, under the Word Cloud settings of the device that made it) and what the ranking could see; where there is no ranking, the distinctive table is its caption and one sentence that says why. The image's description in the web page and Word, which was one sentence for every collection, names the terms it is led by. No switch (decision 171): every collection whose word cloud is on prints the tables. The wording is the row's proposal, yours to edit here. All the strings are in FRUSCoreKit, one edit point for iOS, macOS and FRUS Explorer Light. A `%@` is a number written for the export's locale unless its note says otherwise; keep each `%@`, `%1$@` and `%2$@`.*

#### The image — its description, the web page's and Word's alternative text
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.imageDescription(locale:) | lines: 3074–3075 | key: collection.wordCloud.image.description %@ | shared: iOS+macOS (single edit point) -->

*`%@` is the cloud's first three terms, the largest, listed as the export's locale lists them: "quarantine, blockade, and missile" in American English. A cloud with no terms, which a host that passes none hands the export, keeps the sentence every collection had: "Word cloud of the most frequent terms in this collection".*

Word cloud of this collection’s most frequent terms, led by %@. The table after it lists every term it shows, with its count.

<!-- END SOURCE: collection.wordCloud.image.description %@ -->

#### The terms — the table's caption
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3126–3126 | key: collection.wordCloud.table.caption | shared: iOS+macOS (single edit point) -->

Terms in the word cloud

<!-- END SOURCE: collection.wordCloud.table.caption -->

#### The terms — the first column's header (both tables)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termColumn | lines: 3136–3136 | key: collection.wordCloud.table.term | shared: iOS+macOS (single edit point) -->

Term

<!-- END SOURCE: collection.wordCloud.table.term -->

#### The terms — the second column's header
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3128–3128 | key: collection.wordCloud.table.occurrences | shared: iOS+macOS (single edit point) -->

Occurrences

<!-- END SOURCE: collection.wordCloud.table.occurrences -->

#### What was counted — in dictionary forms
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3108–3109 | key: collection.wordCloud.table.counted %@ | shared: iOS+macOS (single edit point) -->

*Under the table. `%@` is one of the two forms below.*

Counted in the full text of %@, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the device that made the export.

<!-- END SOURCE: collection.wordCloud.table.counted %@ -->

#### What was counted — in dictionary forms, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3111–3112 | key: collection.wordCloud.table.counted.server %@ -->

*In place of the line above where the export was made on a server, as the web edition's are. `%@` is one of the two forms below, as above. The web edition counts in dictionary forms, so the as-printed line below has no form for a server. The app never prints it.*

Counted in the full text of %@, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the server that made the export.

<!-- END SOURCE: collection.wordCloud.table.counted.server %@ -->

#### What was counted — as printed
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3114–3115 | key: collection.wordCloud.table.countedAsPrinted %@ | shared: iOS+macOS (single edit point) -->

*In its place, where the device that made the export was not reducing words to their dictionary forms (#1608).*

Counted in the full text of %@, notes included, whatever this export prints: each word as printed, which another device may count differently, leaving out common words and those hidden by the user on the device that made the export.

<!-- END SOURCE: collection.wordCloud.table.countedAsPrinted %@ -->

#### What was counted — one document
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3101–3102 | key: collection.wordCloud.table.documents.one | shared: iOS+macOS (single edit point) -->

this collection’s one document

<!-- END SOURCE: collection.wordCloud.table.documents.one -->

#### What was counted — several documents
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3103–3104 | key: collection.wordCloud.table.documents.many %@ | shared: iOS+macOS (single edit point) -->

this collection’s %@ documents

<!-- END SOURCE: collection.wordCloud.table.documents.many %@ -->

#### What the cloud shows — of more terms
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3121–3122 | key: collection.wordCloud.table.shown %@ %@ | shared: iOS+macOS (single edit point) -->

*`%1$@` is how many terms the image places: of the 140 most frequent, those that fit it, so a term can be left out where a rarer one after it fits (86 for the eight telegrams of Wave 6 prep); `%2$@` how many the count kept.*

The cloud shows %1$@ of the %2$@ terms counted, the most frequent that fit it.

<!-- END SOURCE: collection.wordCloud.table.shown %@ %@ -->

#### What the cloud shows — every term
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.termsTable(locale:) | lines: 3119–3120 | key: collection.wordCloud.table.shownAll | shared: iOS+macOS (single edit point) -->

The cloud shows every term counted.

<!-- END SOURCE: collection.wordCloud.table.shownAll -->

#### Distinctive terms — the table's caption
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3144–3144 | key: collection.wordCloud.distinctive.caption | shared: iOS+macOS (single edit point) -->

Distinctive terms

<!-- END SOURCE: collection.wordCloud.distinctive.caption -->

#### Distinctive terms — the keyness column's header
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3166–3166 | key: collection.wordCloud.distinctive.keyness | shared: iOS+macOS (single edit point) -->

Keyness (G²)

<!-- END SOURCE: collection.wordCloud.distinctive.keyness -->

#### Distinctive terms — the fold difference's header
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3167–3167 | key: collection.wordCloud.distinctive.moreOften | shared: iOS+macOS (single edit point) -->

*Over cells such as "38×", as the Word Cloud's list reads "38× more often here".*

More often here

<!-- END SOURCE: collection.wordCloud.distinctive.moreOften -->

#### Distinctive terms — a fold difference
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.fold(_:locale:) | lines: 3275–3275 | key: collection.wordCloud.distinctive.fold %@ | shared: iOS+macOS (single edit point) -->

%@×

<!-- END SOURCE: collection.wordCloud.distinctive.fold %@ -->

#### Distinctive terms — the collection's count's header
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3168–3168 | key: collection.wordCloud.distinctive.here | shared: iOS+macOS (single edit point) -->

In this collection

<!-- END SOURCE: collection.wordCloud.distinctive.here -->

#### Distinctive terms — the series’ count’s header
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3169–3169 | key: collection.wordCloud.distinctive.series | shared: iOS+macOS (single edit point) -->

In the series

<!-- END SOURCE: collection.wordCloud.distinctive.series -->

#### Distinctive terms — a word the reference does not price
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.distinctiveTable(_:place:locale:) | lines: 3159–3160 | key: collection.wordCloud.distinctive.unpriced %@ | shared: iOS+macOS (single edit point) -->

*In the corpus column, in place of a count. `%@` is the reference's cutoff.*

fewer than %@ (unpriced)

<!-- END SOURCE: collection.wordCloud.distinctive.unpriced %@ -->

#### Distinctive terms — what was ranked
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3197–3198 | key: collection.wordCloud.distinctive.ranked.v2 %@ %@ | shared: iOS+macOS (single edit point) -->

*Under the table. `%1$@` is one of the three forms below, and `%2$@` the day FRUS Explorer counted the series for the comparison: “October 12, 2026” in this build.*

Ranked by keyness (log-likelihood): how clearly %1$@ stands out against the whole FRUS series, as FRUS Explorer counted it on %2$@. A word is listed only where this collection uses it more often than the series does.

<!-- END SOURCE: collection.wordCloud.distinctive.ranked.v2 %@ %@ -->

#### Distinctive terms — what was ranked, where the count doesn’t say its day
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3202–3203 | key: collection.wordCloud.distinctive.ranked.undated %@ | shared: iOS+macOS (single edit point) -->

*In its place, for a host whose count doesn’t say which day it was made. The app’s own always does. `%@` is one of the three forms below.*

Ranked by keyness (log-likelihood): how clearly %@ stands out against the whole FRUS series. A word is listed only where this collection uses it more often than the series does.

<!-- END SOURCE: collection.wordCloud.distinctive.ranked.undated %@ -->

#### Distinctive terms — every word that occurs often enough
*In the sentence above, for the app’s own export. `%@` is "once" or "3 times", the two forms below: the fewest times a word had to occur, 3, or the reader’s minimum count in the Word Cloud’s settings where that is higher.*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3189–3190 | key: collection.wordCloud.distinctive.everyWord %@ | shared: iOS+macOS (single edit point) -->

each word that occurs at least %@ in this collection

<!-- END SOURCE: collection.wordCloud.distinctive.everyWord %@ -->

#### Distinctive terms — the most frequent word
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3183–3184 | key: collection.wordCloud.distinctive.frequentWords.one.v2 | shared: iOS+macOS (single edit point) -->

this collection’s most frequent word

<!-- END SOURCE: collection.wordCloud.distinctive.frequentWords.one.v2 -->

#### Distinctive terms — the most frequent words
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3185–3186 | key: collection.wordCloud.distinctive.frequentWords.many.v2 %@ | shared: iOS+macOS (single edit point) -->

each of this collection’s %@ most frequent words

<!-- END SOURCE: collection.wordCloud.distinctive.frequentWords.many.v2 %@ -->

#### Distinctive terms — once
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.times(_:locale:) | lines: 3263–3263 | key: collection.wordCloud.distinctive.times.one | shared: iOS+macOS (single edit point) -->

once

<!-- END SOURCE: collection.wordCloud.distinctive.times.one -->

#### Distinctive terms — times
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.times(_:locale:) | lines: 3264–3264 | key: collection.wordCloud.distinctive.times.many %@ | shared: iOS+macOS (single edit point) -->

%@ times

<!-- END SOURCE: collection.wordCloud.distinctive.times.many %@ -->

#### Distinctive terms — the unpriced words
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3208–3209 | key: collection.wordCloud.distinctive.unpricedNote.v2 %@ | shared: iOS+macOS (single edit point) -->

*Where the app counts only words that occur at least `%@` times in the whole series, as it does.*

A word that occurs fewer than %@ times in the whole series is unpriced: it has no series-wide count, so it scores as if the series never used it.

<!-- END SOURCE: collection.wordCloud.distinctive.unpricedNote.v2 %@ -->

#### Distinctive terms — compared as printed
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3213–3214 | key: collection.wordCloud.distinctive.comparedAsPrinted | shared: iOS+macOS (single edit point) -->

*Where the count and the reference were both counted as printed (#1608), in the words of the device caveat you chose for an exported cloud (decision 38 of the plan of 2026-10-14).*

Counted and compared as printed on this device; another device may count and compare differently.

<!-- END SOURCE: collection.wordCloud.distinctive.comparedAsPrinted -->

#### Distinctive terms — the rows left out
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.caveats(_:locale:) | lines: 3218–3219 | key: collection.wordCloud.distinctive.listed.v2 %@ %@ | shared: iOS+macOS (single edit point) -->

*Where more words are distinctive than the table's 140 rows: `%1$@` is the rows, `%2$@` all of them.*

The table lists the %1$@ most distinctive of the %2$@ words this collection uses more often than the series does.

<!-- END SOURCE: collection.wordCloud.distinctive.listed.v2 %@ %@ -->

#### Distinctive terms — none: too few occurrences
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3232–3233 | key: collection.wordCloud.distinctive.unavailable.floor %@ | shared: iOS+macOS (single edit point) -->

*In place of the table, under its caption. `%@` is "once" or "3 times".*

None is listed: no word occurs at least %@ in this collection, too few to rank.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.floor %@ -->

#### Distinctive terms — none: nothing used more often
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3236–3237 | key: collection.wordCloud.distinctive.unavailable.nothing.v2 | shared: iOS+macOS (single edit point) -->

None is listed: this collection uses no word more often than the FRUS series does.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.nothing.v2 -->

#### Distinctive terms — none: the settings differ
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3242–3243 | key: collection.wordCloud.distinctive.unavailable.settings.v2 | shared: iOS+macOS (single edit point) -->

None is listed: the Word Cloud’s settings on the device that made this export count words differently from FRUS Explorer’s count of the whole FRUS series, so the two cannot be compared.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.settings.v2 -->

#### Distinctive terms — none: the settings differ, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3239–3240 | key: collection.wordCloud.distinctive.unavailable.settings.server.v2 -->

*In place of the line above where the export was made on a server, as the web edition's are. The app never prints it.*

None is listed: the Word Cloud’s settings on the server that made this export count words differently from FRUS Explorer’s count of the whole FRUS series, so the two cannot be compared.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.settings.server.v2 -->

#### Distinctive terms — none: no reference
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3248–3249 | key: collection.wordCloud.distinctive.unavailable.reference.v2 | shared: iOS+macOS (single edit point) -->

*Where the bundled reference could not be read, or does not count these words.*

None is listed: the device that made this export could not compare its count with the whole FRUS series.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.reference.v2 -->

#### Distinctive terms — none: no reference, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWordCloud.unavailableSentence(_:place:locale:) | lines: 3245–3246 | key: collection.wordCloud.distinctive.unavailable.reference.server.v2 -->

*In place of the line above where the export was made on a server, as the web edition's are. The app never prints it.*

None is listed: the server that made this export could not compare its count with the whole FRUS series.

<!-- END SOURCE: collection.wordCloud.distinctive.unavailable.reference.server.v2 -->

### Collections — the six templates (L25, decision 139; L44's step 1, decisions 158 and 167)

*Step 1, **Documents**, of Collection settings (12.7 of the iOS manual, 12.6 of the Mac's). On iPad and the Mac each template is a card in a grid of two, which goes to one column at the accessibility text sizes; on iPhone it is a row. A card's name is over a line saying what each document prints, and two lines say what a template needs. A template's name is also what VoiceOver says for its card, and the Documents row's words while it is in force. Since L44 a template sets step 1's seven settings and nothing else, and the apparatus decision 139's templates added is only suggested for each, in step 2. Decision 167 renamed three of the six, for what step 1 now does. All these strings are in FRUSCoreKit, one edit point for iOS, macOS and FRUS Explorer Light, which compiles the kit too.*

#### Full text as printed
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 97–98 | key: collection.preset.fullTextAsPrinted | shared: iOS+macOS (single edit point) -->

*The card's name, template 1 of 6.*

Full text as printed

<!-- END SOURCE: collection.preset.fullTextAsPrinted -->

#### Full text · footnotes · source notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 122–123 | key: collection.preset.fullTextAsPrinted.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 1 of 6: what each document prints.*

Full text · footnotes · source notes

<!-- END SOURCE: collection.preset.fullTextAsPrinted.documents -->

#### Full text with your annotations
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 100–101 | key: collection.preset.fullTextWithAnnotations | shared: iOS+macOS (single edit point) -->

*The card's name, template 2 of 6.*

Full text with your annotations

<!-- END SOURCE: collection.preset.fullTextWithAnnotations -->

#### Full text · source notes · notes · highlights · headnotes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 125–126 | key: collection.preset.fullTextWithAnnotations.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 2 of 6: what each document prints.*

Full text · source notes · notes · highlights · headnotes

<!-- END SOURCE: collection.preset.fullTextWithAnnotations.documents -->

#### A headnote prints only where the document has one.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.needs | lines: 152–153 | key: collection.preset.headnotes.needs | shared: iOS+macOS (single edit point) -->

*A third line on the cards of templates 2 and 6, which turn headnotes on.*

A headnote prints only where the document has one.

<!-- END SOURCE: collection.preset.headnotes.needs -->

#### Summaries
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 103–104 | key: collection.preset.summaries | shared: iOS+macOS (single edit point) -->

*The card's name, template 3 of 6. Decision 167's name; decision 139's was *Summaries with overview*.*

Summaries

<!-- END SOURCE: collection.preset.summaries -->

#### A summary of each · notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 128–129 | key: collection.preset.summaries.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 3 of 6: what each document prints.*

A summary of each · notes

<!-- END SOURCE: collection.preset.summaries.documents -->

#### Needs a summary prompt, and Apple Intelligence for…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.needs | lines: 149–150 | key: collection.preset.summaries.needs | shared: iOS+macOS (single edit point) -->

*A third line on the card of template 3, what it needs (decision 192: the cards may say a template's needs).*

Needs a summary prompt, and Apple Intelligence for a document with no summary yet.

<!-- END SOURCE: collection.preset.summaries.needs -->

#### Citations with your notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 106–107 | key: collection.preset.citationsWithNotes | shared: iOS+macOS (single edit point) -->

*The card's name, template 4 of 6.*

Citations with your notes

<!-- END SOURCE: collection.preset.citationsWithNotes -->

#### The citation alone · notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 131–132 | key: collection.preset.citationsWithNotes.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 4 of 6: what each document prints.*

The citation alone · notes

<!-- END SOURCE: collection.preset.citationsWithNotes.documents -->

#### Citations with source notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 109–110 | key: collection.preset.citationsWithSourceNotes | shared: iOS+macOS (single edit point) -->

*The card's name, template 5 of 6. Decision 167's name; decision 139's was *Citations with archival sources*.*

Citations with source notes

<!-- END SOURCE: collection.preset.citationsWithSourceNotes -->

#### The citation alone · source notes
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 134–135 | key: collection.preset.citationsWithSourceNotes.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 5 of 6: what each document prints.*

The citation alone · source notes

<!-- END SOURCE: collection.preset.citationsWithSourceNotes.documents -->

#### Full text with everything
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.displayName | lines: 112–113 | key: collection.preset.fullTextWithEverything | shared: iOS+macOS (single edit point) -->

*The card's name, template 6 of 6. Decision 167's name; decision 139's was *Everything included*.*

Full text with everything

<!-- END SOURCE: collection.preset.fullTextWithEverything -->

#### Full text · every option
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionPreset.subtitle | lines: 137–138 | key: collection.preset.fullTextWithEverything.documents | shared: iOS+macOS (single edit point) -->

*The line under the card's name, template 6 of 6: what each document prints.*

Full text · every option

<!-- END SOURCE: collection.preset.fullTextWithEverything.documents -->

### Collections — the two steps (L44, decisions 153, 157, 168 to 170)

*Collection settings open on ten controls: the name, a row for each step, the note and the title page, *Citation style*, *Wording* and the linked saved search. *1 · Documents* opens the six templates and the seven settings a template sets; *2 · Apparatus* the three shortcuts, the contents list and the word cloud, a tick for each block, and the colophon, the project stamp and the query log. On iPhone and iPad each step is a screen of its own; on the Mac it opens in place under its row. A choice writes a line where it was made, what changed, with **Undo** beside it. The lines are built from the forms below, each part a block of its own: a name is a setting's or a block's, a value *On*, *Off* or a body depth's.*

#### Choose how each document is presented, then what is added…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionSettingsSteps.body | lines: 344–345 | key: collection.settings.steps.footer -->

*Under the two step rows, *1 · Documents* and *2 · Apparatus*.*

Choose how each document is presented, then what is added around the documents. Each step can be opened by itself.

<!-- END SOURCE: collection.settings.steps.footer -->

#### Like %2$@ · %1$@ differs
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.summary | lines: 479–479 | key: collection.documents.like.one | shared: iOS+macOS (single edit point) -->

*The Documents row's words for a collection whose seven settings are no template's, where one setting differs from the nearest: *Like Full text as printed · 1 differs*. A collection made before 1.1 that equals a template but for its opening reads so (decision 158).*

Like %2$@ · %1$@ differs

<!-- END SOURCE: collection.documents.like.one -->

#### Like %2$@ · %1$@ differ
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.summary | lines: 480–480 | key: collection.documents.like.many | shared: iOS+macOS (single edit point) -->

*The same, where more than one differs: a new collection reads *Like Full text as printed · 2 differ* (decision 159; the third review's J26).*

Like %2$@ · %1$@ differ

<!-- END SOURCE: collection.documents.like.many -->

#### Like \(template), except \(list).
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.differencesSentence(_:) | lines: 498–499 | key: collection.documents.differences | shared: iOS+macOS (single edit point) -->

*Under step 1's templates for such a collection: *Like Full text as printed, except Archival source note, Off; and Research notes, On.* Each item is the next block. Since L134 (#2249) semicolons join the items, since each holds a comma; a list of one item has none.*

Like \(template), except \(list).

<!-- END SOURCE: collection.documents.differences -->

#### \(name), \(value)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentsState.differencesSentence(_:) | lines: 494–494 | key: collection.documents.difference.item | shared: iOS+macOS (single edit point) -->

*One setting that differs, and its value in this collection.*

\(name), \(value)

<!-- END SOURCE: collection.documents.difference.item -->

#### A template sets the seven settings below and nothing else…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.body | lines: 650–651 | key: collection.documents.templates.footer -->

*Under step 1's templates.*

A template sets the seven settings below and nothing else: not the apparatus, nor what a section or a document sets for itself.

<!-- END SOURCE: collection.documents.templates.footer -->

#### Changed \(list).
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 437–437 | key: collection.template.change.sentence | shared: iOS+macOS (single edit point) -->

*The line under a card just chosen, with **Undo**: *Changed Archival source note from Off to On and Research notes from On to Off.* Each item is the next block; VoiceOver says the line when it appears.*

Changed \(list).

<!-- END SOURCE: collection.template.change.sentence -->

#### \(name) from \(old) to \(now)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 429–430 | key: collection.template.change.item | shared: iOS+macOS (single edit point) -->

*One setting a choice changed, old to new.*

\(name) from \(old) to \(now)

<!-- END SOURCE: collection.template.change.item -->

#### Nothing changed: this collection’s documents already had…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentSettings.changeSentence(to:) | lines: 433–434 | key: collection.template.change.none | shared: iOS+macOS (single edit point) -->

*The line under a card chosen again.*

Nothing changed: this collection’s documents already had these settings.

<!-- END SOURCE: collection.template.change.none -->

#### Sets the seven settings below. Undo stays offered while…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionTemplateCard.body | lines: 1149–1150 | key: collection.template.hint -->

*What VoiceOver says after a card's name and line.*

Sets the seven settings below. Undo stays offered while this screen is open.

<!-- END SOURCE: collection.template.hint -->

#### A shortcut sets the contents list, the word cloud and the…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionApparatusStep.body | lines: 1331–1332 | key: collection.apparatus.shortcuts.footer -->

*Under step 2's three shortcuts, *Suggested for…*, *All* and *None* (decisions 168 and 170).*

A shortcut sets the contents list, the word cloud and the blocks below, adding and removing. It leaves the three switches at the end as they are.

<!-- END SOURCE: collection.apparatus.shortcuts.footer -->

#### A ticked block has its row in the outline, a Chronology…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionApparatusStep.body | lines: 1384–1385 | key: collection.apparatus.blocks.footer -->

*Under step 2's ticks, one for each block.*

A ticked block has its row in the outline, a Chronology first and the others at the end. Unticking removes the row; the outline’s Apparatus menu still adds one.

<!-- END SOURCE: collection.apparatus.blocks.footer -->

#### Added \(list).
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 655–655 | key: collection.apparatus.change.added | shared: iOS+macOS (single edit point) -->

*The first sentence of the line a shortcut writes, with **Undo**: *Added Bibliography, Sources & Archives and Note on the Text.* Where a block's name holds a comma, semicolons join the list (L134, #2249), as after **All**: *Added Bibliography; Chronology; Sources & Archives; Persons Index; Thematic Index; Documents Cited, Not Included; Abbreviations & Terms; Archival Files Cited; and Note on the Text.**

Added \(list).

<!-- END SOURCE: collection.apparatus.change.added -->

#### Removed \(list).
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 659–659 | key: collection.apparatus.change.removed | shared: iOS+macOS (single edit point) -->

*Its second sentence, for what the shortcut took away: *Removed Chronology.**

Removed \(list).

<!-- END SOURCE: collection.apparatus.change.removed -->

#### Contents list from \(old) to \(new).
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 663–664 | key: collection.apparatus.change.contents | shared: iOS+macOS (single edit point) -->

*Where a shortcut changed the contents list's style.*

Contents list from \(old) to \(new).

<!-- END SOURCE: collection.apparatus.change.contents -->

#### Word-cloud overview on.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 668–668 | key: collection.apparatus.change.wordCloudOn | shared: iOS+macOS (single edit point) -->

*Where a shortcut turned the word cloud on.*

Word-cloud overview on.

<!-- END SOURCE: collection.apparatus.change.wordCloudOn -->

#### Word-cloud overview off.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 669–669 | key: collection.apparatus.change.wordCloudOff | shared: iOS+macOS (single edit point) -->

*Where it turned it off.*

Word-cloud overview off.

<!-- END SOURCE: collection.apparatus.change.wordCloudOff -->

#### Nothing changed: this collection already had this apparatus.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.sentence | lines: 649–650 | key: collection.apparatus.change.none | shared: iOS+macOS (single edit point) -->

*Where a shortcut changed nothing.*

Nothing changed: this collection already had this apparatus.

<!-- END SOURCE: collection.apparatus.change.none -->

#### Add \(list)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionApparatusChange.addLabel | lines: 682–682 | key: collection.apparatus.offer.add | shared: iOS+macOS (single edit point) -->

*The button under step 2's row once the documents are a template's and the collection lacks some of its suggested set: *Add Bibliography, Sources & Archives and Note on the Text*. It only adds, and names everything it adds (the third review's J14); its line and **Undo** then stand where it stood.*

Add \(list)

<!-- END SOURCE: collection.apparatus.offer.add -->

#### Suggested for %@. Adds and removes nothing else.
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionSettingsSteps.body | lines: 335–336 | key: collection.settings.offer.hint %@ -->

*What VoiceOver says after that button's label.*

Suggested for %@. Adds and removes nothing else.

<!-- END SOURCE: collection.settings.offer.hint %@ -->

#### Follow the section: \(value)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionSetting.follows(_:fromSection:) | lines: 324–324 | key: collection.setting.followSection | shared: iOS+macOS (single edit point) -->

*The first choice of a section's or a document's picker, where a section above sets the value: *Follow the section: On* (the design's §4.2). It read *Default*, over a caption *Default → On*.*

Follow the section: \(value)

<!-- END SOURCE: collection.setting.followSection -->

#### Follow the collection: \(value)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionSetting.follows(_:fromSection:) | lines: 325–325 | key: collection.setting.followCollection | shared: iOS+macOS (single edit point) -->

*The same, where no section above sets it: *Follow the collection: Off*, *Follow the collection: Full document*.*

Follow the collection: \(value)

<!-- END SOURCE: collection.setting.followCollection -->

#### %@ sets its own
<!-- SOURCE: FRUSExplorer/Collections/CollectionOutline+App.swift | CollectionOwnSettings.countPhrase(_:) | lines: 643–643 | key: collection.setting.ownCount.one -->

*Under a setting of step 1 that one section or document sets for itself: a button that opens the list of them, with **Clear**.*

%@ sets its own

<!-- END SOURCE: collection.setting.ownCount.one -->

#### %@ set their own
<!-- SOURCE: FRUSExplorer/Collections/CollectionOutline+App.swift | CollectionOwnSettings.countPhrase(_:) | lines: 644–644 | key: collection.setting.ownCount.many -->

*The same, for more than one.*

%@ set their own

<!-- END SOURCE: collection.setting.ownCount.many -->

#### Lists the sections and documents that set %@ for themselves.
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.ownCount(_:) | lines: 1061–1062 | key: collection.setting.ownCount.hint %@ -->

*What VoiceOver says after that button's label.*

Lists the sections and documents that set %@ for themselves.

<!-- END SOURCE: collection.setting.ownCount.hint %@ -->

#### The chosen sections and documents follow the collection again.
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionOwnSettingsList.body | lines: 1216–1217 | key: collection.setting.own.clear.hint -->

*What VoiceOver says after **Clear**, in that list.*

The chosen sections and documents follow the collection again.

<!-- END SOURCE: collection.setting.own.clear.hint -->

### Collections — Show Parts on the Mac (L45; the design's §5.3)

*In the Mac's Collections window, **Show Parts** — a switch at the foot of the live preview, and an item in the View menu — outlines each part of every document on the page and writes the part's name on the outline's corner. A click of the pointer on a part selects that document's row in the outline, opens the inspector column on it (or turns the open column to it) and brings the part's control into view there; keyboard focus stays on the page, and VoiceOver is told what was selected. With the parts shown a click points and does nothing else: a link, a term's or a person's link, or a footnote call it lands on is not followed, so the page does not move (the third review's J34). From the keyboard, or with VoiceOver, a link still does what it always did. The iPhone is unchanged; the iPad points too since L59, in the next section.*

#### Show Parts
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.showPartsTitle | lines: 903–903 | key: collection.preview.showParts -->

*The switch at the foot of the Mac's live preview, beside its caption, and the View menu's item, which is dimmed while the preview is hidden. Off until you turn it on; kept on this Mac.*

Show Parts

<!-- END SOURCE: collection.preview.showParts -->

#### Hide Parts
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.hidePartsTitle | lines: 908–908 | key: collection.preview.hideParts -->

*The View menu's name for the same item while the parts are shown (your answer 1029). It was **Show Parts** with a checkmark until row L196. The switch keeps its one name.*

Hide Parts

<!-- END SOURCE: collection.preview.hideParts -->

#### Outlines and names each part of the collection and of its documents…
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.showPartsHelp | lines: 914–915 | key: collection.preview.showParts.help -->

*The switch's help tag, and what VoiceOver says after its name. It says "select", not "click": the text is compiled for iPhone and iPad too (#1481), where L59 shows the same switch. Since L84 (its section, below) it names the collection's own parts with its documents', and no longer says that selecting a part selects its document, which a tap on the iPad never did and a part of the collection's own has none to select. Until then it read: *Outlines and names each part of a document. Selecting a part selects its document and shows the setting that changes it.**

Outlines and names each part of the collection and of its documents. Selecting a part shows the setting that changes it.

<!-- END SOURCE: collection.preview.showParts.help -->

#### Selected %1$@: %2$@. %3$@ is in the inspector.
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.announcement(row:part:) | lines: 923–924 | key: collection.preview.pointed %@ %@ %@ -->

*What VoiceOver says when a click on a part selects its document's row: the row as its first line reads (your title, or the document's number), the part's name from the blocks below, and the name of the control that sets it, as its own label reads: *Selected Document 475: Source note. Archival source note is in the inspector.* The citation is set by *Title override*, since a title of yours leads in its place; the address by the document it is the address of, at the column's head; the text, and the volume's heading and dateline where they stand alone, by *Body depth*; a summary by its *Summary prompt*.*

Selected %1$@: %2$@. %3$@ is in the inspector.

<!-- END SOURCE: collection.preview.pointed %@ %@ %@ -->

#### %@: this document comes from the saved search…
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.noRowAnnouncement(part:) | lines: 942–943 | key: collection.preview.pointed.noRow %@ -->

*What VoiceOver says, with the Mac's alert sound, when the part clicked is in a smart collection's document, which no row holds.*

%@: this document comes from the saved search, so it has no row. Its settings are the collection’s, in Collection Settings.

<!-- END SOURCE: collection.preview.pointed.noRow %@ -->

#### The parts' names

*Each is written on its part's outline with Show Parts on, and said in the sentence above. A part is a line of the document's plan (L34), and is named for the line, not by the word the collection prints over it: a research note printed under *Commentary* is still a *Research note*, as the control that sets it is. All thirteen are in FRUSCoreKit, one edit point for both platforms.*

#### Number (L193)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1914–1914 | key: collection.part.number | shared: iOS+macOS (single edit point) -->

*Your answer 1052. The collection’s own number over a document, where it numbers them. It’s the collection’s to change, so a click or a tap on it opens the collection’s settings at **Number the documents**: *Opened the collection’s settings: Number. Citations & wording is in view.**

Number

<!-- END SOURCE: collection.part.number -->

#### Title
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1916–1916 | key: collection.part.title | shared: iOS+macOS (single edit point) -->

*The author’s title, where the document has one.*

Title

<!-- END SOURCE: collection.part.title -->

#### Date line
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1918–1918 | key: collection.part.titleDateLine | shared: iOS+macOS (single edit point) -->

*The author’s date line under that title (L43).*

Date line

<!-- END SOURCE: collection.part.titleDateLine -->

#### Citation
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1920–1920 | key: collection.part.citation | shared: iOS+macOS (single edit point) -->

*The document’s citation: its heading where it leads, a small line under a title or over the volume’s heading.*

Citation

<!-- END SOURCE: collection.part.citation -->

#### Address
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1922–1922 | key: collection.part.address | shared: iOS+macOS (single edit point) -->

*The document’s address on history.state.gov.*

Address

<!-- END SOURCE: collection.part.address -->

#### Headnote
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1924–1924 | key: collection.part.headnote | shared: iOS+macOS (single edit point) -->

*The headnote, or, in the preview, the note that one is turned on and not yet written.*

Headnote

<!-- END SOURCE: collection.part.headnote -->

#### Volume’s heading
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1926–1926 | key: collection.part.volumeHeading | shared: iOS+macOS (single edit point) -->

*The volume’s heading as a line of its own, where the text does not print: under a title, after *As published:*, or leading where the collection’s opening says so.*

Volume’s heading

<!-- END SOURCE: collection.part.volumeHeading -->

#### Volume’s dateline
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1928–1928 | key: collection.part.dateline | shared: iOS+macOS (single edit point) -->

*The volume’s dateline under that heading.*

Volume’s dateline

<!-- END SOURCE: collection.part.dateline -->

#### Text
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1930–1930 | key: collection.part.text | shared: iOS+macOS (single edit point) -->

*The volume’s text: its heading, dateline, body and notes, as one part.*

Text

<!-- END SOURCE: collection.part.text -->

#### Summary
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1932–1932 | key: collection.part.summary | shared: iOS+macOS (single edit point) -->

*A summary in the text’s place, or, in the preview, the card that one will be made at export.*

Summary

<!-- END SOURCE: collection.part.summary -->

#### Source note
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1934–1934 | key: collection.part.sourceNote | shared: iOS+macOS (single edit point) -->

*The *Source:* line after the text.*

Source note

<!-- END SOURCE: collection.part.sourceNote -->

#### See also
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1936–1936 | key: collection.part.seeAlso | shared: iOS+macOS (single edit point) -->

*The *See also:* line.*

See also

<!-- END SOURCE: collection.part.seeAlso -->

#### Research note
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionDocumentPlan.Role.partName | lines: 1938–1938 | key: collection.part.researchNote | shared: iOS+macOS (single edit point) -->

*One research note, under whatever word the collection prints over it.*

Research note

<!-- END SOURCE: collection.part.researchNote -->

### Collections — the iPad's settings column, pointing there, and the opening drawn (L59; the design's §8.1, item 13)

*On an iPad wide enough for the outline, the preview and a third column together — a 13-inch or an 11-inch iPad held sideways, with the tab bar along the top and the text at one of its standard sizes — a document's settings open in a column beside the preview. Its head reads *Document Details* and **Done**, words the app already has (`collection.inspector.title`, `common.done`); elsewhere, and at every accessibility text size, the settings are the sheet they were. **Show Parts** is on the iPad's preview too, with the Mac's name and help (above): a tap on a part opens that document's settings at the control that sets it, beside the page where the column fits. And every document's settings, on iPhone, iPad and the Mac, draw the document's opening as it prints, under **Title override** and **Date line**.*

#### Opened the settings of %1$@: %2$@. %3$@ is in view.
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.openedAnnouncement(row:part:) | lines: 934–935 | key: collection.preview.pointed.opened %@ %@ %@ -->

*What VoiceOver says when a tap on a part in the iPad's preview opens its document's settings: the document as its row shows it (your title, else the volume's heading), the part's name from the blocks above, and the name of the control that sets it, as its own label reads: *Opened the settings of The Long Telegram: Source note. Archival source note is in view.* The iPad selects no row, so the sentence names what opened, where the Mac's names the row it selected.*

Opened the settings of %1$@: %2$@. %3$@ is in view.

<!-- END SOURCE: collection.preview.pointed.opened %@ %@ %@ -->

#### Opening, as it prints
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.caption | lines: 1978–1978 | key: collection.inspector.opening.caption -->

*The small line over a document's opening, drawn in its settings under Title override and Date line: its first lines as every export prints them, changing as you type. At an accessibility text size it is the name the opening is closed under until opened. VoiceOver starts its reading of the opening with these words.*

Opening, as it prints

<!-- END SOURCE: collection.inspector.opening.caption -->

#### %1$@, the heading: %2$@
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.spoken(_:) | lines: 2078–2079 | key: collection.inspector.opening.heading %@ %@ -->

*How VoiceOver reads the opening's line that leads: the part's name, from the blocks above (*Title*, *Citation* or *Volume’s heading*), then the line's words: *Title, the heading: The Long Telegram.**

%1$@, the heading: %2$@

<!-- END SOURCE: collection.inspector.opening.heading %@ %@ -->

#### %1$@: %2$@
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionOpeningDrawing.spoken(_:) | lines: 2080–2081 | key: collection.inspector.opening.line %@ %@ -->

*How VoiceOver reads each other line of the opening, the part's name then its words: *Volume’s heading: As published: The Chargé in the Soviet Union (Kennan) to the Secretary of State.**

%1$@: %2$@

<!-- END SOURCE: collection.inspector.opening.line %@ %@ -->

### Collections — Show Parts and the collection's own parts (L84; #2131)

*With **Show Parts** on, on the Mac and on the iPad, the preview outlines and names the collection's own parts beside its documents': its title, its subtitle, its author line and its note on the title page, and its introduction. A click on one on the Mac opens the **⚙ Collection** popover, and a tap on one on the iPad the **Collection settings** sheet, with the part's field in view, and VoiceOver is told what opened; on the Mac the popover takes keyboard focus, as it does from its button. What stands between and around the documents is marked too since L191, in the next section. The exports mark nothing. Show Parts' help, above, names the collection's parts too. The five names and the sentence are the row's proposal, for you to keep or reword.*

#### Opened the collection’s settings: %1$@. %2$@ is in view.
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.openedSettingsAnnouncement(part:section:) | lines: 970–971 | key: collection.preview.pointed.settings %@ %@ -->

*What VoiceOver says when a click or a tap on one of the collection's own parts opens its settings: the part's name, from the blocks below, and the header of the section that holds its field, as the settings show it. The two places hold two of the fields apart, so the sentence differs between them: on the Mac, whose popover puts the subtitle and the author line under the name, *Opened the collection’s settings: Subtitle. Name is in view.*; on the iPad, whose sheet puts them with the introduction, *Opened the collection’s settings: Subtitle. Title Page & Introduction is in view.* The headers (*Name*, *Note*, *Title Page & Introduction*) are the settings' own, drawn now from one place for both.*

Opened the collection’s settings: %1$@. %2$@ is in view.

<!-- END SOURCE: collection.preview.pointed.settings %@ %@ -->

#### The collection's parts' names

*Each is written on its part's outline with Show Parts on, and said in the sentence above. Each names the field that sets its line, as a document's part is named as its control is, with *Collection* where a document's part has a like name (*Title*, *Research note*). All five are in FRUSCoreKit, one edit point for both platforms.*

#### Collection name
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1973–1973 | key: collection.part.frontMatter.name | shared: iOS+macOS (single edit point) -->

*The collection's title, at the head of the title page: its name, which **Name** sets.*

Collection name

<!-- END SOURCE: collection.part.frontMatter.name -->

#### Subtitle
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1975–1975 | key: collection.part.frontMatter.subtitle | shared: iOS+macOS (single edit point) -->

*The title page's subtitle, under the title.*

Subtitle

<!-- END SOURCE: collection.part.frontMatter.subtitle -->

#### Author line
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1977–1977 | key: collection.part.frontMatter.authorLine | shared: iOS+macOS (single edit point) -->

*The title page's author line, under the subtitle.*

Author line

<!-- END SOURCE: collection.part.frontMatter.authorLine -->

#### Collection note
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1979–1979 | key: collection.part.frontMatter.note | shared: iOS+macOS (single edit point) -->

*The note under the title, which **Note** sets.*

Collection note

<!-- END SOURCE: collection.part.frontMatter.note -->

#### Introduction
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionFrontMatterPart.partName | lines: 1981–1981 | key: collection.part.frontMatter.introduction | shared: iOS+macOS (single edit point) -->

*The introduction, which opens the body after the table of contents and before the first document.*

Introduction

<!-- END SOURCE: collection.part.frontMatter.introduction -->

### Collections — Show Parts and what stands between and around the documents (L191; #2426)

*With **Show Parts** on, on the Mac and on the iPad, the preview outlines and names a section's heading and a note, each of which opens its row in **Contents** for typing, and what **Apparatus** adds: the app's own lists, the lines **Stamp active project on export** prints, the query log and the colophon. A click on one of those opens the **⚙ Collection** popover, and a tap the **Collection settings** sheet, on **Apparatus** with its switch in view, and VoiceOver says the sentence of the last section, *Opened the collection’s settings: Chronology. Apparatus is in view.* Until then a click on any of them did nothing. A list is named by its own name (*Chronology*, *Persons Index*, *Bibliography* and the rest), as it is in **Apparatus**. A passage stays unmarked, since nothing in the app changes one, and so does the contents list, whose lines would lead nowhere if it were a part. The five names and the sentence are the row's proposal, for you to keep or reword.*

#### %@. It’s open for editing in Contents.
<!-- SOURCE: FRUSExplorer/Collections/CollectionPreviewView.swift | CollectionPreviewPointing.editingAnnouncement(part:) | lines: 978–979 | key: collection.preview.pointed.row %@ -->

*What VoiceOver says when a click or a tap on a section's heading or a note opens its row: the part's name, from the two blocks below, then where it is. *Section heading. It’s open for editing in Contents.* The row then takes keyboard focus, and VoiceOver reads its words.*

%@. It’s open for editing in Contents.

<!-- END SOURCE: collection.preview.pointed.row %@ -->

#### Section heading
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionRowPart.partName | lines: 2005–2005 | key: collection.part.sectionHeading | shared: iOS+macOS (single edit point) -->

*A section's heading, at any level: what the **Add** menu's **Add Section Heading** makes.*

Section heading

<!-- END SOURCE: collection.part.sectionHeading -->

#### Note block
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionRowPart.partName | lines: 2007–2007 | key: collection.part.noteBlock | shared: iOS+macOS (single edit point) -->

*A note between the documents: what the **Add** menu's **Add Note Block** makes. A document's own *Research note* and the title page's *Collection note* are other parts.*

Note block

<!-- END SOURCE: collection.part.noteBlock -->

#### Project
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionApparatusPart.partName | lines: 2055–2055 | key: collection.part.project | shared: iOS+macOS (single edit point) -->

*The project's name, and its research question under it, on the title page: two lines, each outlined and named so, which **Stamp active project on export** prints.*

Project

<!-- END SOURCE: collection.part.project -->

#### Query log
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionApparatusPart.partName | lines: 2057–2057 | key: collection.part.queryLog | shared: iOS+macOS (single edit point) -->

*The searches of the project, at the page's end, which **Append the query log** prints.*

Query log

<!-- END SOURCE: collection.part.queryLog -->

#### Colophon
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionApparatusPart.partName | lines: 2059–2059 | key: collection.part.colophon | shared: iOS+macOS (single edit point) -->

*The closing line and the sources under it, last on the page, which **Include colophon** prints.*

Colophon

<!-- END SOURCE: collection.part.colophon -->

### Collections — selected passages as a document's text (L46; the design's §8.1, candidate 1)

*A fourth choice of **Body depth**, at the collection, a section and a document: a document prints the passages you highlighted in it (the ones checked in its settings, else all of them), in its own order, under its heading and its dateline, which always print, with the sign below wherever its text is left out (and under it any editors' mark of omission that text held, since L70), and the footnotes the passages call; its source note prints as at Full depth, wherever the volume calls it (since L74). A document with no passage prints its citation alone, as at *Index / outline*. A highlight made before a correction to its volume prints where its words are found in the corrected text, and is otherwise left out. Passages that came with a collection file print until you check passages of your own. The sign is your choice of 2026-11-27 (Wave 6 prep); the depth's name, its chip and the sentences below are the row's proposal, for you to keep or reword.*

#### Left out of this collection.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionSelectedPassages.swift | CollectionSelectedPassages.omissionSign | lines: 64–64 | key: collection.passages.omission | shared: iOS+macOS (single edit point) -->

*The sign that stands, in italics on a line of its own, wherever a document's text is left out: before its first passage, between two, and after its last. Your choice (Wave 6 prep, its §2), over *Omitted by the compiler.* and a sign: words a screen reader reads as words, found in no volume, where a row of asterisks, an ellipsis and *[omission]* are each the editors' mark of an era. Since L70 (2026-11-29; your answer "A short row in 1.1"), where the text left out held one of those marks, the mark prints on the line under the sign, as the volume prints it, and a screen reader reads it as the volume's text: a row of asterisks in a volume published before 1992; an ellipsis, or a row of periods across the page, in one published from 1925 to 1991, but not one the volume's own note says is the source's; a bracket such as *[omission]* or *[apparent omission]* in any year. Where the text held more than one of a kind, the first prints. Where the text left out is nothing but such a mark, the mark prints in its place, as the volume prints it, and the sign does not. The marks' line, which marks count in which years, and the mark in its place are the row's proposal, for you to keep or change.*

Left out of this collection.

<!-- END SOURCE: collection.passages.omission -->

#### Selected passages
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionBodyDepth.displayName | lines: 756–757 | key: export.bodyDepth.selectedPassages | shared: iOS+macOS (single edit point) -->

*The depth's name in every Body depth menu — the collection's, a section's and a document's — after *Full document*, *Summary only* and *Index / outline*, and in the settings' count of what sets its own.*

Selected passages

<!-- END SOURCE: export.bodyDepth.selectedPassages -->

#### Passages
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionBodyDepth.chipLabel | lines: 771–772 | key: collection.entry.chip.bodyDepth.selectedPassages | shared: iOS+macOS (single edit point) -->

*The chip on a document's row when the document sets this depth for itself, beside *Full*, *Summary* and *Index*.*

Passages

<!-- END SOURCE: collection.entry.chip.bodyDepth.selectedPassages -->

#### %@ passage / %@ passages
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 124–124 | key: collection.entry.chip.passages.one | shared: iOS+macOS (single edit point) -->

*The chip on the row of a document at this depth, its own or followed: how many passages it prints. One form for one, the next block's for more.*

%@ passage

<!-- END SOURCE: collection.entry.chip.passages.one -->

#### %@ passages
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 125–125 | key: collection.entry.chip.passages.many | shared: iOS+macOS (single edit point) -->

*The same chip, for more than one.*

%@ passages

<!-- END SOURCE: collection.entry.chip.passages.many -->

#### No passages
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 111–111 | key: collection.entry.chip.passages.none | shared: iOS+macOS (single edit point) -->

*The chip of a document with no passage chosen, which prints its citation alone.*

No passages

<!-- END SOURCE: collection.entry.chip.passages.none -->

#### No passage found
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 114–114 | key: collection.entry.chip.passages.noneFound | shared: iOS+macOS (single edit point) -->

*The chip of a document whose every passage is left out, its words not in the text as it now reads, so it prints its citation alone.*

No passage found

<!-- END SOURCE: collection.entry.chip.passages.noneFound -->

#### %@ passage left out
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 118–119 | key: collection.entry.chip.passages.leftOut.one | shared: iOS+macOS (single edit point) -->

*The chip of a document one of whose passages is left out, its words not in the text as it now reads.*

%@ passage left out

<!-- END SOURCE: collection.entry.chip.passages.leftOut.one -->

#### %@ passages left out
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.chipText(_:) | lines: 120–121 | key: collection.entry.chip.passages.leftOut.many | shared: iOS+macOS (single edit point) -->

*The same chip, for more than one.*

%@ passages left out

<!-- END SOURCE: collection.entry.chip.passages.leftOut.many -->

#### No passage of this document is chosen…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 133–134 | key: collection.passages.sentence.none | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the *No passages* chip, and the line under a document's passages in its settings.*

No passage of this document is chosen, so it prints its heading only.

<!-- END SOURCE: collection.passages.sentence.none -->

#### None of this document’s passages is found…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 137–138 | key: collection.passages.sentence.noneFound | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the *No passage found* chip, and the line in the document's settings.*

None of this document’s passages is found in its text as it now reads, so it prints its heading only.

<!-- END SOURCE: collection.passages.sentence.noneFound -->

#### %@ passage is left out…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 142–143 | key: collection.passages.sentence.leftOut.one | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for a *left out* chip of one, and the line in the document's settings, in orange.*

%@ passage is left out: its words are not found in the document’s text as it now reads.

<!-- END SOURCE: collection.passages.sentence.leftOut.one -->

#### %@ passages are left out…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 144–145 | key: collection.passages.sentence.leftOut.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

%@ passages are left out: their words are not found in the document’s text as it now reads.

<!-- END SOURCE: collection.passages.sentence.leftOut.many -->

#### Left out
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.leftOutMark | lines: 103–103 | key: collection.passages.mark.leftOut | shared: iOS+macOS (single edit point) -->

*The mark under each passage the export leaves out, in the list of a document's highlights in its settings, and of the passages a collection file brought, in orange with a warning sign (#2090). The line above says how many are left out and why, so the mark says only which.*

Left out

<!-- END SOURCE: collection.passages.mark.leftOut -->

#### %@ passage prints…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 148–149 | key: collection.passages.sentence.one | shared: iOS+macOS (single edit point) -->

*What VoiceOver reads for the chip of a document that prints its one passage, and the line in its settings.*

%@ passage prints, under the document’s heading and dateline.

<!-- END SOURCE: collection.passages.sentence.one -->

#### %@ passages print…
<!-- SOURCE: FRUSExplorer/Collections/CollectionSelectedPassages+App.swift | CollectionSelectedPassages.sentence(_:) | lines: 150–151 | key: collection.passages.sentence.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

%@ passages print, under the document’s heading and dateline.

<!-- END SOURCE: collection.passages.sentence.many -->

#### At Selected passages, the checked passages are this document’s text…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.annotationsSection | lines: 809–810 | key: collection.inspector.highlight.passagesCaption | shared: iOS+macOS (single edit point) -->

*Under a document's highlights in its settings, where the document prints in selected passages, in place of the caption that says the checked passages are annotated when highlights apply.*

At Selected passages, the selected passages are this document’s text, and the rest of it is left out. Unselecting every one prints the document’s heading only. Highlights in body says whether the passages print in their colors.

<!-- END SOURCE: collection.inspector.highlight.passagesCaption -->

#### At Selected passages… the passages from the collection file instead (L134)
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.annotationsSection | lines: 811–812 | key: collection.inspector.highlight.passagesCaption.fileKept | shared: iOS+macOS (single edit point) -->

*L134 (#2217, 2026-12-17): the same caption, for a document whose entry keeps passages a collection file brought. Since L134, unselecting every highlight of yours prints those again, as the section under the list says, where it printed the heading only. The owner's answer 594 ("Change the behaviour", 02:46:27 UTC on 2026-12-17), over keeping the behaviour and changing the words.*

At Selected passages, the selected passages are this document’s text, and the rest of it is left out. Unselecting every one prints the passages from the collection file instead. Highlights in body says whether the passages print in their colors.

<!-- END SOURCE: collection.inspector.highlight.passagesCaption.fileKept -->

#### From the collection file
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 856–857 | key: collection.inspector.passages.fromFile | shared: iOS+macOS (single edit point) -->

*The label over the passages a collection file brought for a document, listed in its settings by their words.*

From the collection file

<!-- END SOURCE: collection.inspector.passages.fromFile -->

#### These passages came with the collection file, and print…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 877–879 | key: collection.inspector.passages.fromFile.prints | shared: iOS+macOS (single edit point) -->

*Under those passages while no passage of yours is checked.*

These passages came with the collection file, and print until you select passages of your own above.

<!-- END SOURCE: collection.inspector.passages.fromFile.prints -->

#### These passages came with the collection file. They are kept…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.importedPassagesRows | lines: 879–881 | key: collection.inspector.passages.fromFile.kept | shared: iOS+macOS (single edit point) -->

*Under them once a passage of yours is checked. Since L134 (#2217) it holds: unchecking the last passage of yours returns the document to these, where until then it chose none and printed the heading.*

These passages came with the collection file. They are kept, and print again if no passage of yours is selected.

<!-- END SOURCE: collection.inspector.passages.fromFile.kept -->

#### Every document is given in selected passages…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2560–2561 | key: collection.note.passages.all | shared: iOS+macOS (single edit point) -->

*The Note on the Text, where every document of the collection prints in selected passages. It follows the sentences on summaries and before those on citations alone (above).*

Every document is given in selected passages; the words _Left out of this collection._ stand where its text is left out.

<!-- END SOURCE: collection.note.passages.all -->

#### Left out — one document in selected passages
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2563–2564 | key: collection.note.passages.one | shared: iOS+macOS (single edit point) -->

*The same, for one document, named by its number in the contents list.*

\(names.opening(inPassages)) is given in selected passages; the words _Left out of this collection._ stand where its text is left out.

<!-- END SOURCE: collection.note.passages.one -->

#### Left out — some documents in selected passages
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2566–2567 | key: collection.note.passages.some | shared: iOS+macOS (single edit point) -->

*The same, for some of the collection's documents.*

\(names.opening(inPassages)) are given in selected passages; the words _Left out of this collection._ stand where their text is left out.

<!-- END SOURCE: collection.note.passages.some -->

#### Left out — a document with no passage to print
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2572–2573 | key: collection.note.passages.none.one | shared: iOS+macOS (single edit point) -->

*A document at this depth that prints no passage — none is chosen, or none is found — and so prints its citation alone.*

\(names.opening(headingOnly)) has no passage to print, and is included with its citation alone.

<!-- END SOURCE: collection.note.passages.none.one -->

#### Left out — documents with no passage to print
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2574–2575 | key: collection.note.passages.none.some | shared: iOS+macOS (single edit point) -->

*The same, for more than one.*

\(names.opening(headingOnly)) have no passage to print, and are included with their citations alone.

<!-- END SOURCE: collection.note.passages.none.some -->

#### Left out — one passage not found
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2582–2583 | key: collection.note.passages.notFound.one | shared: iOS+macOS (single edit point) -->

*A passage left out because its words are not in its document's text as it now reads: a highlight made before a correction to the volume, or a passage a collection file brought.*

One passage chosen in \(phrase) is left out: its words are not found in the volume’s text as it now reads.

<!-- END SOURCE: collection.note.passages.notFound.one -->

#### Left out — passages not found
<!-- SOURCE: FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift | CollectionNoteOnTheText.passagesParagraph | lines: 2585–2586 | key: collection.note.passages.notFound.many | shared: iOS+macOS (single edit point) -->

*The same, for more than one; the count first, then the documents.*

%1$@ passages chosen in %2$@ are left out: their words are not found in the volume’s text as it now reads.

<!-- END SOURCE: collection.note.passages.notFound.many -->
---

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

---

### Collections — Save as Template and Same settings as… (L47; the design's candidates 2 and 9)

*Two of the owner's picks from the design's §8.1 (decision 164). **Save as Template…** keeps a collection's seven step-1 settings under a name (C2-4, decision 195): step 1 lists the templates saved under the six, as **Your Templates**, on every platform, each chosen as one of the six is, and renamed and deleted from its card's menu. **Same Settings for Others…**, on a document's row, gives that document's eight settings to other documents of the collection; a title, a date line, which notes and highlights print and a headnote's text are never given (the third review's J1). Each change writes a line where it was made, with **Undo**, as L44's choices do. The words are the row's proposal.*

#### Your Templates, and the footer under it
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.savedTemplatesSection | lines: 865–867 | keys: collection.savedTemplate.header, collection.savedTemplate.footer | same text also in: FRUSExplorer/Collections/CollectionCompositionRows.swift (CollectionDocumentsMenu, the header) -->

*Step 1's section under the six templates, and its footer. On the Mac's New Collection form, the header also heads the Documents menu's saved templates.*

**Header:** Your Templates

**Footer:** Save the seven settings below as a named template so you can reuse them for other collections. Templates you save are listed here for every collection, on each of your devices. Renaming or deleting templates doesn’t affect collections that use them.

<!-- END SOURCE: collection.savedTemplate.header -->

#### Save as Template…, Rename… and Delete Template
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.saveTitle, renameTitle, deleteTitle | lines: 1003–1013 | keys: collection.savedTemplate.saveAction, collection.savedTemplate.rename, collection.savedTemplate.delete -->

*The button at the foot of Your Templates, and a saved card's two menu items, which VoiceOver offers as the card's actions.*

**The button:** Save as Template…

**A saved card's menu:** Rename… / Delete Template

<!-- END SOURCE: collection.savedTemplate.saveAction -->

#### Keeps the seven settings below under a name you type.
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.saveButton(refusal:) | lines: 882–882 | key: collection.savedTemplate.saveAction.hint -->

*What VoiceOver says after Save as Template…'s name, where it is offered. Where it is not, it says the next block's line instead.*

Keeps the seven settings below as a template you name.

<!-- END SOURCE: collection.savedTemplate.saveAction.hint -->

#### \(name) already has these settings…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.saveRefusal(for:saved:) | lines: 120–120 | key: collection.savedTemplate.refusal | shared: iOS+macOS (single edit point) -->

*Under Save as Template…, not offered while a template already has the collection's seven: one of the six (*Full text as printed already has these settings…*) or one saved. Two templates of the same seven would both be drawn chosen.*

\(name) already has these settings. Change one to save a template of your own.

<!-- END SOURCE: collection.savedTemplate.refusal -->

#### The name field
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionDocumentsStep.nameField(_:) | lines: 902–915 | keys: collection.savedTemplate.name.new, collection.savedTemplate.name.saveButton, collection.savedTemplate.name.rename %@, collection.savedTemplate.name.renameButton, collection.savedTemplate.name.prompt -->

*Opened in place under the saved cards by Save as Template… or by a card's Rename…, with Cancel. The label over the field is also what VoiceOver calls the field; the button that writes the name waits for one.*

**Saving (the label / the button):** Name for the new template / Save Template

**Renaming (the label / the button):** New name for %@ / Rename

**In the empty field:** Template name

<!-- END SOURCE: collection.savedTemplate.name.new -->

#### A saved card's line
<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.documentsLine(_:) | lines: 140–165 | keys: collection.savedTemplate.line.full, collection.savedTemplate.line.summary, collection.savedTemplate.line.index, collection.savedTemplate.line.passages, collection.savedTemplate.line.footnotes, collection.savedTemplate.line.sourceNotes, collection.savedTemplate.line.notes, collection.savedTemplate.line.highlights, collection.savedTemplate.line.headnotes, collection.savedTemplate.line.headingLeads, collection.savedTemplate.line.citationLeads | shared: iOS+macOS (single edit point) -->

*Under a saved template's name, in the six's words (*Full text · footnotes · source notes · notes · the volume’s heading leads*), written from its seven: one of the four depths, then each switch that is on, then which line leads. Highlights are named where the text prints, at full text or in selected passages (L46), the two depths that draw them.*

**The depth:** Full text / A summary of each / The citation alone / Selected passages

**What prints with it:** footnotes / source notes / notes / highlights / headnotes

**What leads:** the volume’s heading leads / the citation leads

<!-- END SOURCE: collection.savedTemplate.line.full -->

#### Saved \(name)… and Deleted \(name)…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionSavedTemplates.swift | CollectionSavedTemplates.savedSentence(name:), deletedSentence(name:) | lines: 172–179 | keys: collection.savedTemplate.saved, collection.savedTemplate.deleted | shared: iOS+macOS (single edit point) -->

*The line a save or a delete writes at the foot of Your Templates, with **Undo**; VoiceOver says it when it appears.*

**Saved:** Saved \(name). It is listed here for every collection, on each of your devices.

**Deleted:** Deleted \(name). Every collection keeps the settings it has.

<!-- END SOURCE: collection.savedTemplate.saved -->

#### Same Settings for Others…, the action and the sheet's title
<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.title, actionTitle | lines: 181–186 | keys: collection.sameSettings.title, collection.sameSettings.action | shared: iOS+macOS (single edit point) -->

*On a document's row in the outline, in its menu (a long-press on iPhone and iPad, a right-click on the Mac) and as a VoiceOver action, on every platform, where the collection holds another document and is not a smart collection. The sheet's title is the action's name without its ellipsis.*

**The sheet's title:** Same Settings for Others

**The action:** Same Settings for Others…

<!-- END SOURCE: collection.sameSettings.title -->

#### The settings of %@, and what is never given
<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 201–204 | keys: collection.sameSettings.source.header %@, collection.sameSettings.source.footer | shared: iOS+macOS (single edit point) -->

*The sheet's first section lists the eight settings the document gives, each as its settings show it (*Follow the collection: Full document*, *On*, a prompt's name), under the document's name.*

**Header:** The settings of %@

**Footer:** Gives the eight settings above, as they are here. A setting on “Follow” stays “Follow,” so a document elsewhere in the collection may get a different value. Titles, date lines, selected notes and highlights, and headnote text are never changed.

<!-- END SOURCE: collection.sameSettings.source.header %@ -->

#### Give them to
<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 210–226 | keys: collection.sameSettings.none, collection.sameSettings.targets.header | shared: iOS+macOS (single edit point) -->

*The second section: the collection's other documents, each chosen with a tap, and Choose All. A collection with no other document says so in its place.*

**Header:** Give them to

**With no other document:** This collection has no other document to give these settings to.

<!-- END SOURCE: collection.sameSettings.none -->

#### Give These Settings
<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 234–239 | keys: collection.sameSettings.give.none, collection.sameSettings.give.one, collection.sameSettings.give.many | shared: iOS+macOS (single edit point) -->

*The button, which counts the documents chosen; with none chosen it is not offered. `%@` is the count.*

**None chosen:** Give These Settings

**One / several:** Give %@ Document These Settings / Give %@ Documents These Settings

<!-- END SOURCE: collection.sameSettings.give.none -->

#### What the copy did
<!-- SOURCE: FRUSCoreKit/Collections/CollectionSameSettings.swift | CollectionSameSettings.doneSentence(count:changed:source:) | lines: 153–163 | keys: collection.sameSettings.done.unchanged.one, collection.sameSettings.done.unchanged.many, collection.sameSettings.done.one, collection.sameSettings.done.many | shared: iOS+macOS (single edit point) -->

*The line under the button, with **Undo** while the sheet is open; VoiceOver says it when it appears. `%1$@` is the count, `%2$@` the document's name as its row shows it.*

**Where every document chosen already had them (one / several):** The %1$@ document chosen already had the same settings as %2$@. / The %1$@ documents chosen already had the same settings as %2$@.

**Otherwise (one / several):** %1$@ document now has the same settings as %2$@. / %1$@ documents now have the same settings as %2$@.

<!-- END SOURCE: collection.sameSettings.done.unchanged.one -->

#### This document is no longer in the collection.
<!-- SOURCE: FRUSExplorer/Collections/CollectionSameSettingsSheet.swift | CollectionSameSettingsSheet.content | lines: 255–255 | key: collection.sameSettings.gone | shared: iOS+macOS (single edit point) -->

*In the sheet's place where the document was deleted, on another device or in another window, while the sheet was open.*

This document is no longer in the collection.

<!-- END SOURCE: collection.sameSettings.gone -->

### Collections — Sort by Date (L173; the owner’s answers 747 and 786)

*What a sort can do to the reader’s sections, under each of its two choices, and what it did, in a line at the top of the list. Until L173 a choice replaced the order a reader had arranged by hand, with no word of it and no way back.*

#### Sort by Date’s first choice — its second line
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryData.swift | CollectionDateSortScope.detail | lines: 48–49 | key: collection.sort.date.scope.whole.detail -->

*Under **Across the Whole Collection**, in every *Sort by Date* menu: the iPad’s and the Mac window’s **Sort**, the iPhone’s Add menu and Actions, and **Collection ▸ Sort by Date** in the Mac’s menu bar.*

Documents can move to another section

<!-- END SOURCE: collection.sort.date.scope.whole.detail -->

#### Sort by Date’s second choice — its second line
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryData.swift | CollectionDateSortScope.detail | lines: 51–52 | key: collection.sort.date.scope.sections.detail -->

*Under **Within Each Section**, in the same menus.*

Documents stay in their sections

<!-- END SOURCE: collection.sort.date.scope.sections.detail -->

#### The line after a sort — none changed section
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryData.swift | CollectionDateSort.sentence(locale:) | lines: 143–144 | key: collection.sort.date.change.sorted -->

*At the top of the list, with **Undo** beside it, until the reader adds, moves or removes something, or leaves the collection. `%@` is every document the collection lists, with its noun: “Sorted 24 documents by date.”*

Sorted %@ by date.

<!-- END SOURCE: collection.sort.date.change.sorted -->

#### The line after a sort — some changed section
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryData.swift | CollectionDateSort.sentence(locale:) | lines: 148–149 | key: collection.sort.date.change.moved -->

*The same line where a sort across the whole collection took documents to another section. `%2$@` is every document the collection lists, with its noun, and `%1$@` how many of them moved, which is never one: “Sorted 24 documents by date. That moved 3 of them to another section.”*

Sorted %2$@ by date. That moved %1$@ of them to another section.

<!-- END SOURCE: collection.sort.date.change.moved -->

#### The line after a sort — nothing moved
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryData.swift | CollectionDateSort.sentence(locale:) | lines: 138–139 | key: collection.sort.date.change.none -->

*The same line, with no **Undo**.*

These documents were already in date order.

<!-- END SOURCE: collection.sort.date.change.none -->

### Collections — Add Highlighted Passages (L192; your answers 771 and 962)

*The sheet that puts passages the reader has highlighted into a collection. Since L192 it chooses many at once, by color or with **Choose All**. That button and **Choose None** have the words of *Same Settings for Others*. A passage that the collection has already says **In collection**, as a document does in *Add Documents*. The colors go by the names that the reader's highlighting menus have.*

#### Add Highlighted Passages, the title, and the sheet with nothing to offer
<!-- SOURCE: FRUSExplorer/Collections/CollectionExcerpts.swift | CollectionAddHighlightsSheet.title, nothingToOffer | lines: 459–469 | keys: collection.addHighlights.title, collection.addHighlights.empty.title, collection.addHighlights.empty.detail | shared: iOS+macOS (single edit point) -->

*The last two are shown where the reader has highlighted nothing in the collection's documents.*

**Title:** Add Highlighted Passages

**With nothing to offer, the heading:** No Highlighted Passages

**And the line under it:** Highlight passages in this collection’s documents to insert them here as excerpts.

<!-- END SOURCE: collection.addHighlights.title -->

#### Insert Excerpts, the button
<!-- SOURCE: FRUSExplorer/Collections/CollectionExcerpts.swift | CollectionPassageCopy.insert(_:) | lines: 353–358 | keys: collection.addHighlights.insert.none, collection.addHighlights.insert.one, collection.addHighlights.insert.many | shared: iOS+macOS (single edit point) -->

*At the bottom of the sheet. With nothing chosen it's dimmed, and until L192 it read “Insert 0 Excerpts.” `%@` is the count.*

**Nothing chosen:** Insert Excerpts

**One / several:** Insert %@ Excerpt / Insert %@ Excerpts

<!-- END SOURCE: collection.addHighlights.insert.none -->

#### What VoiceOver says for a color
<!-- SOURCE: FRUSExplorer/Collections/CollectionExcerpts.swift | CollectionPassageCopy.color(_:_:) | lines: 365–366 | keys: collection.addHighlights.color.one %1$@ %2$@, collection.addHighlights.color.many %1$@ %2$@ | shared: iOS+macOS (single edit point) -->

*The screen shows the color's name and a number. `%2$@` is the name, and `%1$@` how many passages it chooses: “Yellow, 6 passages.”*

**One / several:** %2$@, %1$@ passage / %2$@, %1$@ passages

<!-- END SOURCE: collection.addHighlights.color.one %1$@ %2$@ -->

#### What VoiceOver says is chosen
<!-- SOURCE: FRUSExplorer/Collections/CollectionExcerpts.swift | CollectionPassageCopy.chosen(_:) | lines: 373–378 | keys: collection.addHighlights.chosen.none, collection.addHighlights.chosen.one, collection.addHighlights.chosen.many | shared: iOS+macOS (single edit point) -->

*After a color, **Choose All** or **Choose None** has changed what's chosen, since the rows it changed say nothing themselves. `%@` is the count.*

**None:** No passages chosen

**One / several:** %@ passage chosen / %@ passages chosen

<!-- END SOURCE: collection.addHighlights.chosen.none -->

## 10. Export Method Statements

*Every analytics figure and table that leaves the app carries a methods statement above its numbers — on a CSV, a row for each of its lines, a `#` in the first cell and the line in the second; on a figure plate, a printed block. This is the prose a reader sees when the file has traveled without the app, so it has to stand alone. §5 already carries the corpus, Person, Cross-Reference and Word Cloud statements; the Archival and About-the-Series ones are new here.*

---

### 10.1 Archival Analytics

#### The sentence every archival export carries

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 159–160 | key: archival.export.caveat.base -->

Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.

<!-- END SOURCE: archival.export.caveat.base -->

---

#### The corpus sentence of the exports drawn from the whole series

*The ranking's figure and CSV, the network's CSV, both flows' CSVs and a collection's timeline print this in place of §5's corpus-coverage caveat (row L118, your answers 237 and 260). They are counted from the bundled archival indexes, so the sentence that named the device's indexed volumes was wrong on every one of them (Copy-1's finding 1). Since your answer 260 (“claims to represent “the whole series” are only valid when accompanied with a date”) the sentence names how many volumes the export's own data file counted and the day it counted them: the usage index for the ranking's documents and its central-file classes, the collection authority for its named collections' volumes, the network and the timeline, the external-citation index for its pointers and the unprinted flows, and the flow index for the flows between printed documents. Your library's export counts the device's own volumes and keeps §5's sentences.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.corpusStatement(counted:locale:) | lines: 131–132 | key: archival.export.caveat.corpus.counted %@ %@ | shared: iOS+macOS (single edit point) -->

Corpus: these figures cover the whole published FRUS series, %1$@, as counted on %2$@. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device. *(Interpolated with the volumes the data file counted, in the count's own noun — “553 volumes” — and the day it counted them, written as the reader writes a date, with no time — “October 20, 2026”, the same day in every time zone. “As counted on” because the day is when the file was counted, not a date of the series, which may have grown since.)*

<!-- END SOURCE: archival.export.caveat.corpus.counted %@ %@ -->

#### The corpus sentence of the exports drawn from the whole series — on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.corpusStatement(counted:place:locale:) | lines: 151–152 | key: archival.export.caveat.corpus.counted.server %@ %@ -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does. Interpolated as the sentence above. The app never prints it.*

Corpus: these figures cover the whole published FRUS series, %1$@, as counted on %2$@. They come from data files that ship with FRUS Explorer, not from the volumes this server has indexed.

<!-- END SOURCE: archival.export.caveat.corpus.counted.server %@ %@ -->

---

#### The corpus sentence when the data file names no count or no day

*Printed in place of the sentence above when the export's data file names no count of volumes or no day it was counted, so the export claims no whole series without a date (your answer 260). No file that ships reaches it.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.corpusStatement(counted:locale:) | lines: 127–128 | key: archival.export.caveat.corpus.undated | shared: iOS+macOS (single edit point) -->

Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.

<!-- END SOURCE: archival.export.caveat.corpus.undated -->

#### The corpus sentence when the data file names no count or no day — on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.corpusStatement(counted:place:locale:) | lines: 147–148 | key: archival.export.caveat.corpus.undated.server -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does. The app never prints it.*

Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes this server has indexed.

<!-- END SOURCE: archival.export.caveat.corpus.undated.server -->

---

#### The pointers exports' own base sentence

*A separate base, not an appended correction: `archival.export.caveat.base` above describes work a
pointers (unprinted-references) export did not do — those figures are parsed from editorial
footnotes, not source notes. Two contradictory methods statements in one file would leave the
reader trusting the first, so the pointers exports swap the base out entirely.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | pointerBaseCaveat | lines: 955–956 | key: archival.export.caveat.base.pointers -->

These figures are parsed from the editorial footnotes of published FRUS documents, not from the source notes that record where those documents came from, and not from an archive’s catalog. They count references pointing at material the editors did not print. A reference is an annotation practice, so the figures describe how FRUS annotated its volumes rather than a relation between archives.

<!-- END SOURCE: archival.export.caveat.base.pointers -->

---

#### The class lens's grain sentence

*Stamped when the export ranks central-file classes (#826, owner decision D-3): decimal rows stand
for themselves, subject-numeric rows are folded to category+number. The sentence exists because the
fold hides the designator a reader writes on a pull slip — it says the fold happened and points at
the app's leaf listing. The POL 27 example is the explanation; keep a concrete pair.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | grainCaveat | lines: 171–172 | key: archival.export.caveat.grain.v2 -->

Grain: the chart groups central files one level deep. A decimal file number, such as 763.72, counts as itself. A subject-numeric file counts under its category and number, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. A file with no number counts under its category alone, so POL US-USSR counts under POL. FRUS Explorer lists the files in each group, with their counts, under the chart. A volume that cites two files in one group counts once for that group.

<!-- END SOURCE: archival.export.caveat.grain.v2 -->

---

#### What a saved ranking counts

*One line, for the count the file holds (row L176, your answer 834). Until then one line of 82 words explained all three counts in every file.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 312–313 | key: archival.export.caveat.counted.documents.collections -->

What is counted: the documents whose own source note names the collection.

<!-- END SOURCE: archival.export.caveat.counted.documents.collections -->

#### The same, for classes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 315–316 | key: archival.export.caveat.counted.documents.classes -->

What is counted: the documents whose own source note names the class.

<!-- END SOURCE: archival.export.caveat.counted.documents.classes -->

#### When it counts volumes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 318–319 | key: archival.export.caveat.counted.volumes.collections -->

What is counted: the volumes whose front matter or source notes name the collection. A collection can have volumes and no documents.

<!-- END SOURCE: archival.export.caveat.counted.volumes.collections -->

#### When it counts volumes, for classes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 321–322 | key: archival.export.caveat.counted.volumes.classes -->

What is counted: the volumes whose source notes name the class.

<!-- END SOURCE: archival.export.caveat.counted.volumes.classes -->

#### When it counts unprinted pointers

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 324–325 | key: archival.export.caveat.counted.pointers.collections -->

What is counted: citations, in the editors’ footnotes, to material in the collection that FRUS did not print. One footnote can make several.

<!-- END SOURCE: archival.export.caveat.counted.pointers.collections -->

#### When it counts unprinted pointers, for classes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.countedCaveat | lines: 327–328 | key: archival.export.caveat.counted.pointers.classes -->

What is counted: citations, in the editors’ footnotes, to material in the class that FRUS did not print. One footnote can make several.

<!-- END SOURCE: archival.export.caveat.counted.pointers.classes -->

---

#### Why an era can look empty

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 965–966 | key: archival.export.caveat.coverage -->

Coverage is uneven by era. Through 1947, nine in ten source notes name a central-file class, and few name a collection. After 1976 almost none names a class, and about half name a presidential library. A short table usually means that the era’s source notes name the other kind.

<!-- END SOURCE: archival.export.caveat.coverage -->

---

#### Collections ranking — what the era covers

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 360–361 | key: archival.export.caveat.scope.v3 %@ %@ -->

Scope: the %1$@ whose middle year falls in %2$@. *(%1$@ is the volumes with their noun, and %2$@ the era. One of the next four sentences follows it: “Their source notes name 698 collections, and this table has the 12 with the most documents.” Row L176 (your answer 834).)*

<!-- END SOURCE: archival.export.caveat.scope.v3 %@ %@ -->

#### What the source notes name

*When the ranking counts documents, or ranks classes. It joins the end below with “, and”.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 366–368 | keys: archival.export.caveat.scope.notes.one %@, archival.export.caveat.scope.notes.many %@ -->

**One:** Its source notes name %@

**More:** Their source notes name %@

<!-- END SOURCE: archival.export.caveat.scope.notes.one %@/.many %@ -->

#### What the front matter and source notes name

*When it counts the volumes that name a collection.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 375–379 | keys: archival.export.caveat.scope.matter.one %@, archival.export.caveat.scope.matter.many %@ -->

**One:** Its front matter and source notes name %@

**More:** Their front matter and source notes name %@

<!-- END SOURCE: archival.export.caveat.scope.matter.one %@/.many %@ -->

#### What the footnotes cite

*When it counts unprinted pointers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 381–385 | keys: archival.export.caveat.scope.footnotes.one %@, archival.export.caveat.scope.footnotes.many %@ -->

**One:** Its footnotes cite unprinted material in %@

**More:** Their footnotes cite unprinted material in %@

<!-- END SOURCE: archival.export.caveat.scope.footnotes.one %@/.many %@ -->

#### How many of them the table has

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 395–395 | key: archival.export.caveat.scope.has.documents %@ -->

this table has the %@ with the most documents

<!-- END SOURCE: archival.export.caveat.scope.has.documents %@ -->

#### The same, by volumes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 397–397 | key: archival.export.caveat.scope.has.volumes %@ -->

this table has the %@ that the most volumes name

<!-- END SOURCE: archival.export.caveat.scope.has.volumes %@ -->

#### The same, by unprinted pointers

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 399–399 | key: archival.export.caveat.scope.has.pointers %@ -->

this table has the %@ cited most

<!-- END SOURCE: archival.export.caveat.scope.has.pointers %@ -->

#### When it has every one

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.scopeCaveat | lines: 391–391 | key: archival.export.caveat.scope.has.all -->

this table has them all *(“this table has it” when there is only one.)*

<!-- END SOURCE: archival.export.caveat.scope.has.all -->

---

#### Collections ranking — what the umbrella filter withheld

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.withheldCaveat | lines: 344–347 | keys: archival.export.caveat.withheld.counted.one %@, archival.export.caveat.withheld.counted.many %@ -->

**One:** Withheld: the Central Files cited without years, which %@ in these volumes names. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.

**More:** Withheld: the Central Files cited without years, which %@ in these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection. *(“…which 12,017 documents in these volumes name.” Row L176 (your answer 834).)*

<!-- END SOURCE: archival.export.caveat.withheld.counted.one %@/.many %@ -->

#### The same, by volumes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.withheldCaveat | lines: 337–340 | keys: archival.export.caveat.withheld.volumes.one, archival.export.caveat.withheld.volumes.many -->

**One:** Withheld: the Central Files cited without years, which %@ of these volumes names. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.

**More:** Withheld: the Central Files cited without years, which %@ of these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.

<!-- END SOURCE: archival.export.caveat.withheld.volumes.one/.many -->

#### Collections ranking — a figure's short plate (row Copy-5)

The ranking's figure prints these in place of the method block, which stays in the CSV (D1). The first paragraph joins the sentence on which volumes the figure covers with the sentence on a bar's length under the weight, the color sentence under the named collections, and the withheld Central Files when the filter is on. The second joins what the counts show with how FRUS Explorer groups a collection or a central-file class. The facts line names the era once. `Proofs/archival-analytics.md` shows them joined.

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift | ArchivalEraBand.inSentence | lines: 344–345 | key: archival.plate.ranking.era.first %@ -->

%@ or earlier *(The open first era inside a sentence, on screen and in a file: that year, then “or earlier”. Its title is “Through 1947”.)*

<!-- END SOURCE: archival.plate.ranking.era.first %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 455–456 | key: archival.plate.ranking.covers.series %@ %@ %@ %@ -->

The figure covers the %1$@ whose middle year falls in %2$@, of the %3$@ FRUS Explorer counted in the series on %4$@. *(The plate's first sentence when a data file gave its day: the era's volume count, the era, the series' volume count and the day FRUS Explorer counted it.)*

<!-- END SOURCE: archival.plate.ranking.covers.series %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 458–459 | key: archival.plate.ranking.covers %@ %@ -->

The figure covers the %1$@ whose middle year falls in %2$@. *(The same sentence when no data file gave a day.)*

<!-- END SOURCE: archival.plate.ranking.covers %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 463–463 | key: archival.plate.unit.collection -->

collection *(Joins the three length sentences below after “its”, under the named collections.)*

<!-- END SOURCE: archival.plate.unit.collection -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 464–464 | key: archival.plate.unit.class -->

central-file class *(The same, under the central-file classes.)*

<!-- END SOURCE: archival.plate.unit.class -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 468–469 | key: archival.plate.ranking.length.documents %@ -->

A bar’s length is the number of documents whose source note names its %@. *(Under the Documents weight.)*

<!-- END SOURCE: archival.plate.ranking.length.documents %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 472–473 | key: archival.plate.ranking.length.volumes %@ -->

A bar’s length is the number of these volumes that name its %@. *(Under the Volumes weight.)*

<!-- END SOURCE: archival.plate.ranking.length.volumes %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 476–477 | key: archival.plate.ranking.length.pointers %@ -->

A bar’s length is the number of times these volumes’ footnotes cite material in its %@ that the volumes do not print. *(Under the Unprinted pointers weight.)*

<!-- END SOURCE: archival.plate.ranking.length.pointers %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 481–482 | key: archival.plate.ranking.color -->

A bar’s color marks its collection’s custodian, as the legend shows. *(Under the named collections only: a class's bars are all one color.)*

<!-- END SOURCE: archival.plate.ranking.color -->

<!-- SOURCE: FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift | ArchivalCounts.umbrellaLeftOut | lines: 249–250 | key: archival.plate.ranking.umbrella %@ -->

The ranking leaves out the Central Files cited without years, since a bar of %@ would flatten the scale. *(Said in the figure and on the screen when the ranking withholds the Central Files cited without years and their bar would be at least twice the longest one drawn; its %@ is their count. Anywhere else, §9.2’s sentence with the count alone stands in its place.)*

<!-- END SOURCE: archival.plate.ranking.umbrella %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 490–491 | key: archival.plate.ranking.shows.pointers -->

These counts show how the editors annotated the volumes, not what an archive holds. *(Opens the second paragraph under the Unprinted pointers weight.)*

<!-- END SOURCE: archival.plate.ranking.shows.pointers -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 492–493 | key: archival.plate.ranking.shows -->

These counts show where the editors drew documents from, not what an archive holds. *(Opens the second paragraph under the other two weights.)*

<!-- END SOURCE: archival.plate.ranking.shows -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 495–496 | key: archival.plate.ranking.grouping -->

FRUS Explorer matches collections by name, so two spellings can make two bars. *(Closes it under the named collections.)*

<!-- END SOURCE: archival.plate.ranking.grouping -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 497–498 | key: archival.plate.ranking.grain -->

FRUS Explorer counts a subject-numeric file under its category and number, so POL 27 VIET S counts as POL 27. *(Closes it under the central-file classes.)*

<!-- END SOURCE: archival.plate.ranking.grain -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 503–504 | key: archival.plate.ranking.scope %@ -->

This figure only counts the volumes in “%@”. *(A paragraph of its own under a scope: the scope's name as the screen shows it. The app moves the period inside the closing quotation mark, and adds none after a name that ends in one (row L169, your answer 738).)*

<!-- END SOURCE: archival.plate.ranking.scope %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.rankingPlate | lines: 509–509 | key: archival.plate.coloring.custodian -->

Colored by custodian *(The facts line's color fragment, under the named collections.)*

<!-- END SOURCE: archival.plate.coloring.custodian -->

---

#### Cited Over Time export — what the bars count

*#1478, your close-out answer: the sentence no longer counts the eras (the table beside it has a row for each, and a chart needs two or more), and its last sentences give the buckets as the chart draws them — decades through 1940, three groupings to 1954, FRUS’s own subseries from 1955.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answer 260) replaced it with the next block: its
> opening said the whole published series with no date, a line after the corpus sentence, which now says it with
> the day the data was counted. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | key: archival.export.caveat.timeline.v2 -->

Scope: the whole published series, not this device’s library. Each bar counts the volumes in one coverage era whose front matter or document source notes name this collection — volumes, not documents, so a volume citing it once counts the same as a volume built on it. The eras run contiguously from the first era that cites it to the last, so an interior gap is a real gap. From 1955 on, the buckets are FRUS’s own subseries rather than decades, because a decade axis splits a published subseries across two bars. Earlier years are grouped: by decade before 1941, then 1941–1947, 1948–1950 and 1951–1954.

<!-- END SOURCE: archival.export.caveat.timeline.v2 -->

---

#### Cited Over Time export — what a bar counts (L118)

*Your answer 260: that the chart covers the whole series is the corpus sentence's to say, with the day the collection authority was counted, so this sentence opens on what a bar counts. Its other sentences are the retired block's.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 581–582 | key: archival.export.caveat.timeline.v3 -->

What each row counts: the volumes of one era whose front matter or source notes name this collection. Each volume is in one era, by the years in its title. It counts volumes, not documents, so a volume citing it once counts the same as a volume built on it. Every era from the first that cites it to the last has a row, so an empty one means that no volume of that era cites it. From 1955 on, the eras are FRUS’s own subseries. Earlier years are grouped: by decade before 1941, then 1941–1947, 1948–1950, and 1951–1954.

<!-- END SOURCE: archival.export.caveat.timeline.v3 -->

---

#### Network — the table's name

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.networkTitle | lines: 707–708 | key: archival.export.title.network.v2 %@ -->

Collections cited in the same volumes as %@

<!-- END SOURCE: archival.export.title.network.v2 %@ -->

---

#### Network — what a link means

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.network | lines: 698–699 | key: archival.export.caveat.network.link -->

What a link means: the same volumes cite both collections. It does not mean that the same documents do, since FRUS Explorer counts each document under one collection. Shared documents takes, for each volume that cites both, the smaller of the two collections’ document counts, and adds these up. A blank cell means that the count is not known, because FRUS Explorer matched no document to one of the two, or could not read its counts.

<!-- END SOURCE: archival.export.caveat.network.link -->

---

#### Network — what the table lists, where some partners are held back

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.networkScopeCaveat | lines: 753–754 | key: archival.export.caveat.network.scope.some %@ %@ %@ %@ %@ -->

Scope: this table lists the %1$@ partners that the graph drew, six at most for each custodian. Of the %2$@ collections that share two or more volumes with %3$@, %4$@ had a link at least %5$@ as strong as the strongest. *(“Scope: this table lists the 18 partners that the graph drew, six at most for each custodian. Of the 511 collections that share two or more volumes with Whitman File, 38 had a link at least 25% as strong as the strongest.”)*

<!-- END SOURCE: archival.export.caveat.network.scope.some %@ %@ %@ %@ %@ -->

---

#### Network — the same, with classes of the Central Files among them

*A class is a partner, and is none of the collections counted in all.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.networkScopeCaveat | lines: 746–749 | keys: archival.export.caveat.network.scope.classes.one, archival.export.caveat.network.scope.classes.many -->

**One:** Scope: this table lists the %2$@ partners that the graph drew, six at most for each custodian and six at most of the Central Files’ classes. In all, %3$@ partners had a link at least %4$@ as strong as the strongest, and %1$@ collection shares two or more volumes with %5$@.

**More:** Scope: this table lists the %2$@ partners that the graph drew, six at most for each custodian and six at most of the Central Files’ classes. In all, %3$@ partners had a link at least %4$@ as strong as the strongest, and %1$@ collections share two or more volumes with %5$@. *(%1$@ is the collections in all, %2$@ the partners drawn, %3$@ those with a link that strong, %4$@ the share, and %5$@ the collection at the center.)*

<!-- END SOURCE: archival.export.caveat.network.scope.classes.one/.many -->

---

#### Network — what the table lists, where it has them all

*The next sentence follows it.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.networkScopeCaveat | lines: 729–732 | keys: archival.export.caveat.network.scope.all.one, archival.export.caveat.network.scope.all.many -->

**One:** Scope: this table lists the %1$@ partner that the graph drew, which is all that had a link at least %2$@ as strong as the strongest.

**More:** Scope: this table lists the %1$@ partners that the graph drew, which are all that had a link at least %2$@ as strong as the strongest.

<!-- END SOURCE: archival.export.caveat.network.scope.all.one/.many -->

---

#### Network — how many collections share volumes with the one at the center

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.networkScopeCaveat | lines: 736–739 | keys: archival.export.caveat.network.inAll.one, archival.export.caveat.network.inAll.many -->

**One:** In all, %1$@ collection shares two or more volumes with %2$@.

**More:** In all, %1$@ collections share two or more volumes with %2$@.

<!-- END SOURCE: archival.export.caveat.network.inAll.one/.many -->

---

#### Flows — the footnote share, stated first

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 801–802 | key: archival.export.caveat.flows.footnotes %@ -->

Read this first: of these references, %@ are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves.

<!-- END SOURCE: archival.export.caveat.flows.footnotes %@ -->

---

#### Flows — coverage and the absence of dates

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answer 260) replaced it with the next block, which
> counts “the volumes counted”: “the volumes in the series” claimed the whole series with no date. Kept so the
> wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | key: archival.export.caveat.flows.coverage %lld %lld -->

Coverage: only %1$lld of the %2$lld volumes in the series contribute any of these references. The cross-reference style they come from postdates 1945. The figures carry no dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.

<!-- END SOURCE: archival.export.caveat.flows.coverage %lld %lld -->

---

#### Flows — coverage and the absence of dates (L118)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 809–812 | keys: archival.export.caveat.flows.coverage.v3.one, archival.export.caveat.flows.coverage.v3.many -->

**One:** Coverage: of the %2$@ counted, %1$@ has a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.

**More:** Coverage: of the %2$@ counted, %1$@ have a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period. *(Interpolated with the volumes that lead from one collection to another, grouped — “317” — and the volumes the flow index counted, in the count's own noun — “553 volumes”.)*

<!-- END SOURCE: archival.export.caveat.flows.coverage.v3 -->

---

#### Flows — why the class axis is excluded

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answer 260) replaced it with the next block, which
> counts across “the volumes counted”, where this said “the whole series” with no date. Kept so the wording is not
> lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | key: archival.export.caveat.flows.classes %lld %lld -->

Excluded: central-file classes. Between them the whole series carries %1$lld references over %2$lld pairs — under two per pair — which is too thin to rank, and there are no labels to rank it with.

<!-- END SOURCE: archival.export.caveat.flows.classes %lld %lld -->

---

#### Flows between central files — what a row says

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.centralFileCaveats | lines: 853–854 | key: archival.export.caveat.flows.files.footnotes %@ | shared: iOS+macOS (single edit point) -->

Read this first: of all the references between printed documents, %@ are footnotes. A row describes how the editors annotated. While annotating a document from one central file, they pointed the reader to a document from another. It is not a relationship between the files themselves.

<!-- END SOURCE: archival.export.caveat.flows.files.footnotes %@ -->

#### Flows between central files — the volumes covered

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.centralFileCaveats | lines: 859–862 | keys: archival.export.caveat.flows.files.coverage.one, archival.export.caveat.flows.files.coverage.many | shared: iOS+macOS (single edit point) -->

**One:** Coverage: of the %2$@ counted, %1$@ has a reference from one of the State Department’s central files to another. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a pair of files and a count. You cannot narrow this view to a period.

**More:** Coverage: of the %2$@ counted, %1$@ have a reference from one of the State Department’s central files to another. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a pair of files and a count. You cannot narrow this view to a period.

<!-- END SOURCE: archival.export.caveat.flows.files.coverage.one/.many -->

#### Flows between central files — the references inside one file, where a file is chosen

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.centralFileCaveats | lines: 868–871 | keys: archival.export.caveat.flows.files.sameFile.one, archival.export.caveat.flows.files.sameFile.many | shared: iOS+macOS (single edit point) -->

**One:** Excluded: %@ reference from one document in this file to another. This table counts only references between files.

**More:** Excluded: %@ references from one document in this file to another. This table counts only references between files.

<!-- END SOURCE: archival.export.caveat.flows.files.sameFile.one/.many -->

#### Flows between central files — the same, for the whole series

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.centralFileCaveats | lines: 876–879 | keys: archival.export.caveat.flows.files.inside.one, archival.export.caveat.flows.files.inside.many | shared: iOS+macOS (single edit point) -->

**One:** Excluded: %@ reference from one document to another in the same file. This table counts only references between files.

**More:** Excluded: %@ references from one document to another in the same file. This table counts only references between files.

<!-- END SOURCE: archival.export.caveat.flows.files.inside.one/.many -->

#### Flows between central files — where the names come from

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.fileNamesCaveat | lines: 911–912 | key: archival.export.caveat.flows.files.names | shared: iOS+macOS (single edit point) -->

Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals, for the years of the volumes that cite the file. The number 00 is The World, for a file that is not about one particular country. FRUS Explorer names the files of the two World Wars for the war. A number with two meanings counts as two files here, each with its own years and name. FRUS Explorer also names the files on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. From 1950 on, it names those of conferences, organizations, embassies, official visits, and the Department itself, too. Most files with no name are from before 1950, on conferences, embassies, and the U.S. government’s own offices. For some, the manuals do not list the file.

<!-- END SOURCE: archival.export.caveat.flows.files.names -->

#### Flows between collections and central files — what a row says

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.crossingCaveats | lines: 890–891 | key: archival.export.caveat.flows.crossing.footnotes %@ | shared: iOS+macOS (single edit point) -->

Read this first: of all the references between printed documents, %@ are footnotes. A row describes how the editors annotated. While annotating a document from a collection, they pointed the reader to a document from a central file, or the other way around. It is not a relationship between the records themselves.

<!-- END SOURCE: archival.export.caveat.flows.crossing.footnotes %@ -->

#### Flows between collections and central files — the volumes covered

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.crossingCaveats | lines: 896–899 | keys: archival.export.caveat.flows.crossing.coverage.one, archival.export.caveat.flows.crossing.coverage.many | shared: iOS+macOS (single edit point) -->

**One:** Coverage: of the %2$@ counted, %1$@ has a reference between a collection and one of the State Department’s central files. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot narrow this view to a period.

**More:** Coverage: of the %2$@ counted, %1$@ have a reference between a collection and one of the State Department’s central files. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot narrow this view to a period.

<!-- END SOURCE: archival.export.caveat.flows.crossing.coverage.one/.many -->

#### Flows between collections and central files — which end a document counts under

*Then where the names come from, as between central files.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.crossingCaveats | lines: 903–904 | key: archival.export.caveat.flows.crossing.counted | shared: iOS+macOS (single edit point) -->

Counted: a document counts under a central file where its source note gives the file’s number, and under its collection where the note gives no number. Many notes name the State Department’s Central Files and give a number too. The table of references between collections counts those documents under the Central Files.

<!-- END SOURCE: archival.export.caveat.flows.crossing.counted -->

---

#### Flows — same-unit references

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 828–831 | keys: archival.export.caveat.flows.sameUnit.one, archival.export.caveat.flows.sameUnit.many -->

**One:** Excluded: %@ reference from one document in this collection to another. This table counts only references between collections.

**More:** Excluded: %@ references from one document in this collection to another. This table counts only references between collections.

<!-- END SOURCE: archival.export.caveat.flows.sameUnit.one/.many -->

#### Flows, unprinted material — citations inside one collection

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.flows | lines: 821–824 | keys: archival.export.caveat.flows.sameUnit.unprinted.one, archival.export.caveat.flows.sameUnit.unprinted.many -->

**One:** Excluded: %@ citation to unprinted material in this collection itself. This table counts only citations from one collection to another.

**More:** Excluded: %@ citations to unprinted material in this collection itself. This table counts only citations from one collection to another.

<!-- END SOURCE: archival.export.caveat.flows.sameUnit.unprinted.one/.many -->

---

#### Flows, unprinted material — what a row claims

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 784–785 | key: archival.export.caveat.flows.unprinted.claim %@ %@ -->

Read this first: each row counts citations, in the editors’ footnotes, to archival material FRUS did not print. A row says the editors, working on material from one collection, told the reader that something unprinted is in another. It is not a relationship between the archives and not a count of documents held anywhere. FRUS Explorer found %1$@ citations, and matched %2$@ of them to a known collection.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.claim %@ %@ -->

---

#### Flows, unprinted material — scope

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answer 260) replaced it with the next block, which
> counts “the volumes counted”: “the volumes in the series” claimed the whole series with no date. Kept so the
> wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | key: archival.export.caveat.flows.unprinted.scope %lld %lld -->

Scope: State Department central-file numbers (decimal and, from February 1963, Subject-Numeric), lot files, and presidential-library collections. The latter two emerged after 1945. Most central-file citations name the citing document’s own file rather than another — about three in five — so they are counted but are not movement between archives. %1$lld of the %2$lld volumes in the series contribute a row.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.scope %lld %lld -->

---

#### Flows, unprinted material — scope

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.unprintedScopeCaveat | lines: 922–923 | key: archival.export.caveat.flows.unprinted.scope.v3 -->

Scope: citations to State Department lot files and to collections in the presidential libraries, two ways of filing that emerged after 1945. Citations to central-file numbers are not in this table.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.scope.v3 -->

---

#### Flows, unprinted material — method

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 790–791 | key: archival.export.caveat.flows.unprinted.ibid %@ -->

Method: of these citations, %@ come from an “Ibid.” that refers back to an archive named earlier. FRUS Explorer follows that back as a reader would, so the result is a reading, not a quotation.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.ibid %@ -->

---

#### Flows, unprinted material — scope, the volumes

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.unprintedScopeCaveat | lines: 928–931 | keys: archival.export.caveat.flows.unprinted.volumes.one, archival.export.caveat.flows.unprinted.volumes.many -->

**One:** Of the %2$@ counted, %1$@ has a citation that FRUS Explorer matched, and it covers %3$@ to %4$@.

**More:** Of the %2$@ counted, %1$@ have a citation that FRUS Explorer matched, and they cover %3$@ to %4$@. *(%2$@ is the volumes counted with their noun: “Of the 553 volumes counted, 287 have a citation that FRUS Explorer matched, and they cover 1939 to 1991.”)*

<!-- END SOURCE: archival.export.caveat.flows.unprinted.volumes.one/.many -->

#### The same, when it can’t tell the years

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.unprintedScopeCaveat | lines: 936–939 | keys: archival.export.caveat.flows.unprinted.volumes.undated.one, archival.export.caveat.flows.unprinted.volumes.undated.many -->

**One:** Of the %2$@ counted, %1$@ has a citation that FRUS Explorer matched.

**More:** Of the %2$@ counted, %1$@ have a citation that FRUS Explorer matched.

<!-- END SOURCE: archival.export.caveat.flows.unprinted.volumes.undated.one/.many -->

---

---

#### Your Library — what these figures cover

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answers 260 and 263) replaced it with the next two
> blocks, which count the volumes “FRUS Explorer offers”: “volumes in the series” claimed the whole series with no
> date. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | key: archival.export.caveat.library %lld %lld %lld -->

Scope: counted from what you have indexed on this device. That is %1$lld source notes across the %2$lld indexed volumes that carry them, out of %3$lld volumes in the series. These figures change as you index more volumes. Do not compare them with the figures for the whole series.

<!-- END SOURCE: archival.export.caveat.library %lld %lld %lld -->

---

#### Your Library — what these figures cover (L118: one volume)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 643–644 | key: archival.export.caveat.library.offered.one %@ %@ %@ -->

Scope: counted from what you have indexed on this device. That is %2$@ in the %1$@ indexed volume that carries any, out of the %3$@ FRUS Explorer offers. *(Interpolated with the indexed volumes whose documents carry a source note, “1”; the source notes, in their count's own noun, “40 source notes”; and the volumes this version of FRUS Explorer offers, in theirs, “553 volumes”. Each count is grouped for the reader's locale, where the retired block printed “1200”.)*

<!-- END SOURCE: archival.export.caveat.library.offered.one %@ %@ %@ -->

#### Your Library — what these figures cover, on a server (L118: one volume; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.library | lines: 634–635 | key: archival.export.caveat.library.offered.one.server %@ %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. Interpolated as the block above. The app never prints it.*

Scope: counted from what this server has indexed. That is %2$@ in the %1$@ indexed volume that carries any, out of the %3$@ FRUS Explorer offers.

<!-- END SOURCE: archival.export.caveat.library.offered.one.server %@ %@ %@ -->

---

#### Your Library — what these figures cover (L118: several volumes)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 645–646 | key: archival.export.caveat.library.offered.many %@ %@ %@ -->

Scope: counted from what you have indexed on this device. That is %2$@ across the %1$@ indexed volumes that carry them, out of the %3$@ FRUS Explorer offers. *(Interpolated as the block above: “3”, “1,200 source notes”, “553 volumes”.)*

<!-- END SOURCE: archival.export.caveat.library.offered.many %@ %@ %@ -->

#### Your Library — what these figures cover, on a server (L118: several volumes; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.library | lines: 636–637 | key: archival.export.caveat.library.offered.many.server %@ %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. Interpolated as the block above. The app never prints it.*

Scope: counted from what this server has indexed. That is %2$@ across the %1$@ indexed volumes that carry them, out of the %3$@ FRUS Explorer offers.

<!-- END SOURCE: archival.export.caveat.library.offered.many.server %@ %@ %@ -->

---

#### Your Library — while it lacks a volume (row Copy-5)

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 658–659 | key: archival.export.caveat.library.partial -->

These figures change as you index more volumes. Do not compare them with the figures for the whole series. *(Said only while the device has not indexed every volume FRUS Explorer offers; on a complete device the corpus line says the counts cover the whole series. Until Copy-5 it ended the Scope line above on every device.)*

<!-- END SOURCE: archival.export.caveat.library.partial -->

#### Your Library — while it lacks a volume, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.library | lines: 656–657 | key: archival.export.caveat.library.partial.server -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does: said only while the server has not indexed every volume FRUS Explorer offers. The app never prints it.*

These figures change as this server indexes more volumes. Do not compare them with the figures for the whole series.

<!-- END SOURCE: archival.export.caveat.library.partial.server -->

#### Your Library — the scope, on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.library | lines: 615–616 | key: archival.export.scope.library.server -->

*The CSV's Scope field where the host keeps its volumes on a server, as the web edition does, in place of the app's “Your indexed volumes” (`archival.export.scope.library`, which `Proofs/archival-analytics.md` quotes). The app never prints it.*

This server’s indexed volumes

<!-- END SOURCE: archival.export.scope.library.server -->

---

#### Your Library — what a source note is

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | lines: 662–663 | key: archival.export.caveat.notes -->

Unit: a source note is not a document. Only documents whose editors recorded where the original was found are counted, so this total is smaller than the indexed document count.

<!-- END SOURCE: archival.export.caveat.notes -->

---

### 10.2 The four About-the-Series dashboards

*One builder per dashboard in `SeriesAnalyticsExport.swift`. Three of the four never read a document's date, so each states its own dating rule rather than inheriting the corpus one — that is what these `dating` blocks are.*

#### What corpus these figures cover

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answers 261 and 263) replaced it with the next nine
> blocks, which say what each dashboard counts, and when. This one named no day, and “all %lld cataloged volumes of the
> series” miscounted the volumes Archival Provenance reads. Kept so the wording is not lost; delete it when you next
> revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | key: series.export.caveat.corpus %lld -->

Corpus: these figures come from a data file that ships with the app and covers all %lld cataloged volumes of the series. They do not depend on which volumes you have indexed on this device. Every device shows the same numbers, and they are available before you download anything.

<!-- END SOURCE: series.export.caveat.corpus %lld -->

---

#### What corpus these figures cover — Production and Regional Emphasis, checked online (L118: one volume)

*Publication Production and Regional Emphasis count the volumes this version of FRUS Explorer offers. This sentence is printed when FRUS Explorer has read the online listing of published volumes since it was launched and this version offers every volume it names (your answer 263). The day is your own calendar day of the last read, with no time; a file in the listing under 20,000 bytes is a placeholder and is not counted. The listing names 553 published volumes, so the app prints the form for several; this one is the count rule's.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 101–102 | key: series.export.caveat.corpus.checked.one %@ %@ -->

Corpus: these figures come from the whole FRUS series as checked online on %2$@, its %1$@ published volume. They do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the published volumes as a count, “1”, and the day of the check, “December 6, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.checked.one %@ %@ -->

#### What corpus these figures cover — Production and Regional Emphasis, checked online, on a server (L118: one volume; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(catalog:place:locale:timeZone:) | lines: 145–146 | key: series.export.caveat.corpus.checked.one.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the whole FRUS series as checked online on %2$@, its %1$@ published volume. They do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.checked.one.server %@ %@ -->

---

#### What corpus these figures cover — Production and Regional Emphasis, checked online (L118: several volumes)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 103–104 | key: series.export.caveat.corpus.checked.many %@ %@ -->

Corpus: these figures come from the whole FRUS series as checked online on %2$@, all %1$@ published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the published volumes as a count, grouped, “553”, and the day of the check, “December 6, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.checked.many %@ %@ -->

#### What corpus these figures cover — Production and Regional Emphasis, checked online, on a server (L118: several volumes; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(catalog:place:locale:timeZone:) | lines: 147–148 | key: series.export.caveat.corpus.checked.many.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the whole FRUS series as checked online on %2$@, all %1$@ published volumes. They do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.checked.many.server %@ %@ -->

---

#### What corpus these figures cover — Production and Regional Emphasis, a volume published since this version (L118)

*Printed when the online listing names a published volume this version of FRUS Explorer does not offer, so the figures miss it.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 111–112 | key: series.export.caveat.corpus.partial %@ %@ -->

Corpus: these figures come from only the %1$@ this version of FRUS Explorer offers, not the entire FRUS series as checked online on %2$@. They do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes offered, in their count's own noun, “553 volumes”, and the day of the check, “December 6, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.partial %@ %@ -->

#### What corpus these figures cover — Production and Regional Emphasis, a volume published since this version, on a server (L118; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(catalog:place:locale:timeZone:) | lines: 154–155 | key: series.export.caveat.corpus.partial.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from only the %1$@ this version of FRUS Explorer offers, not the entire FRUS series as checked online on %2$@. They do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.partial.server %@ %@ -->

---

#### What corpus these figures cover — Production and Regional Emphasis, not checked online (L118: one volume)

*Printed when FRUS Explorer has not read the online listing since it was launched: it claims no whole series, since volumes may have been published since this version. The bundled catalog offers 553 volumes, so the app prints the form for several; this one is the count rule's.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 118–119 | key: series.export.caveat.corpus.offered.one %@ -->

Corpus: these figures come from the %@ volume this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes offered as a count, “1”.)*

<!-- END SOURCE: series.export.caveat.corpus.offered.one %@ -->

#### What corpus these figures cover — Production and Regional Emphasis, not checked online, on a server (L118: one volume; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(catalog:place:locale:timeZone:) | lines: 161–162 | key: series.export.caveat.corpus.offered.one.server %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the %@ volume this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.offered.one.server %@ -->

---

#### What corpus these figures cover — Production and Regional Emphasis, not checked online (L118: several volumes)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 120–121 | key: series.export.caveat.corpus.offered.many %@ -->

Corpus: these figures come from all %@ volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes offered as a count, grouped, “553”.)*

<!-- END SOURCE: series.export.caveat.corpus.offered.many %@ -->

#### What corpus these figures cover — Production and Regional Emphasis, not checked online, on a server (L118: several volumes; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(catalog:place:locale:timeZone:) | lines: 163–164 | key: series.export.caveat.corpus.offered.many.server %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from all %@ volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.offered.many.server %@ -->

---

#### What corpus these figures cover — Documents per Administration (L118)

*Administration Profiles reads one data file that ships with FRUS Explorer, `administration-profiles-index.json`. The sentence names how many volumes it counted and the day it counted them, the same day in every time zone (your answer 261).*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 180–181 | key: series.export.caveat.corpus.documents %@ %@ -->

Corpus: these figures come from the documents of the whole published FRUS series, %1$@, as counted on %2$@. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes the file counted, in their count's own noun, “553 volumes”, and its day, “December 19, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.documents %@ %@ -->

#### What corpus these figures cover — Documents per Administration, on a server (L118; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(documentsCounted:place:locale:) | lines: 199–200 | key: series.export.caveat.corpus.documents.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the documents of the whole published FRUS series, %1$@, as counted on %2$@. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.documents.server %@ %@ -->

---

#### What corpus these figures cover — Archival Provenance (L118: one volume)

*Archival Provenance reads one data file that ships with FRUS Explorer, `source-provenance-index.json`. The sentence names the day it was counted and the volumes whose documents carry a source note, which is the file's own count: the earliest volumes are published correspondence and carry none. Every figure on the dashboard comes from that one file, so the day also tells two plates drawn from different versions of it apart, which the retired “Artifact” line said a second time (your answer 261). The file counts 523 volumes, so the app prints the form for several; this one is the count rule's.*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 222–223 | key: series.export.caveat.corpus.sourceNotes.one %@ %@ -->

Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volume carries them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes that carry a source note as a count, “1”, and the file's day, “October 10, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.sourceNotes.one %@ %@ -->

#### What corpus these figures cover — Archival Provenance, on a server (L118: one volume; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(sourceNotesCounted:place:locale:) | lines: 245–246 | key: series.export.caveat.corpus.sourceNotes.one.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volume carries them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.sourceNotes.one.server %@ %@ -->

---

#### What corpus these figures cover — Archival Provenance (L118: several volumes)

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 224–225 | key: series.export.caveat.corpus.sourceNotes.many %@ %@ -->

Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything. *(Interpolated with the volumes that carry a source note as a count, grouped, “523”, and the file's day, “October 10, 2026”.)*

<!-- END SOURCE: series.export.caveat.corpus.sourceNotes.many %@ %@ -->

#### What corpus these figures cover — Archival Provenance, on a server (L118: several volumes; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.corpusStatement(sourceNotesCounted:place:locale:) | lines: 247–248 | key: series.export.caveat.corpus.sourceNotes.many.server %@ %@ -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. Interpolated as the block above. The app never prints it.*

Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.sourceNotes.many.server %@ %@ -->

---

#### What corpus these figures cover — a data file that names no count or day (L118)

*Printed by Documents per Administration or Archival Provenance in place of its sentence above when its data file names no count or no day: it claims no whole series (your answer 260). No file that ships reaches it.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 256–257 | key: series.export.caveat.corpus.undated -->

Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes you have indexed on this device, and they are available before you download anything.

<!-- END SOURCE: series.export.caveat.corpus.undated -->

#### What corpus these figures cover — a data file that names no count or day, on a server (L118; #2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.undatedCorpusStatement(for:) | lines: 267–268 | key: series.export.caveat.corpus.undated.server -->

*In place of the block above where the host keeps its volumes on a server, as the web edition does. It leaves out “and they are available before you download anything”, which speaks to a reader who downloads volumes. The app never prints it.*

Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes this server has indexed.

<!-- END SOURCE: series.export.caveat.corpus.undated.server -->

---

#### When a subseries scope is active

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 276–277 | key: series.export.caveat.scope %@ -->

Scoped to %@: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.

<!-- END SOURCE: series.export.caveat.scope %@ -->

---

#### Production & timeliness — dating rule

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 319–320 | key: series.export.dating.production -->

Dating: a volume sits at its print year, from the publication details in its source file. Its lag is that print year minus the last year it covers, which is the last one in its title, or its last document’s year where that is earlier. A volume whose title gives no year takes the year in its subseries’ name.

<!-- END SOURCE: series.export.dating.production -->

---

#### Geographic emphasis — dating rule

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 371–372 | key: series.export.dating.geography -->

Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.

<!-- END SOURCE: series.export.dating.geography -->

---

#### Archival sourcing — dating rule

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 452–453 | key: series.export.dating.provenance -->

Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.

<!-- END SOURCE: series.export.dating.provenance -->

---

#### Archival sourcing — what a source note is

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 437–438 | key: series.export.caveat.provenanceNotes %@ -->

Unit: %@ that FRUS Explorer read. A source note is the citation naming where a document’s archival original was found. “Other Sources” marks a note FRUS Explorer could not sort, not a missing one.

<!-- END SOURCE: series.export.caveat.provenanceNotes %@ -->

---

#### Archival sourcing — when categories are hidden

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 432–433 | key: series.export.caveat.hiddenCategories %@ -->

Re-based: %@ are hidden, and every share in this table is a share of the categories shown rather than of all source notes. A decade with nothing in any shown category is zero here, not absent.

<!-- END SOURCE: series.export.caveat.hiddenCategories %@ -->

---

#### Administration profiles — dating rule

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 558–559 | key: series.export.dating.administration.v2 -->

Dating: each document is placed by the date range its editors gave it. The volumes record those dates at five hours behind UTC, so where the document’s own dateline names the same moment, its day is taken from the dateline; otherwise the day at five hours behind UTC stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.

<!-- END SOURCE: series.export.dating.administration.v2 -->

---

#### Administration profiles — what the year range does

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | lines: 472–473 | key: series.export.caveat.adminYears -->

Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.

<!-- END SOURCE: series.export.caveat.adminYears -->

---

#### Administration profiles — how a document is attributed

*(L176, your answer 839: a document counts once when it has one day. The third part is from L168, your answer 743.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.adminAttributionCaveat(countsSpans:) | lines: 488–495 | keys: series.export.caveat.adminOverlap, series.export.caveat.adminOnce, series.export.caveat.adminHandover, series.export.caveat.adminCoverage -->

**With documents dated to a span counted:** Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series.

**With them left out, as the page opens:** Attribution: each document counts once, for the administration in office on its date.

**Then, either way:** A document dated on the day the presidency changed counts once, for the president in office when it was written. If the document does not show when that was, it counts for the president who held office for most of that working day.

**And last:** These counts measure whose foreign policy the documents cover, not when the volumes were published.

<!-- END SOURCE: series.export.caveat.adminOverlap/.adminOnce/.adminHandover/.adminCoverage -->

---

#### Administration profiles — the switch for documents dated to a span

*(L176, your answer 839.)*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.adminSpansCaveat(counted:) | lines: 506–509 | keys: series.export.caveat.adminSpans.excluded, series.export.caveat.adminSpans.included -->

**Off:** Documents dated to a span: excluded. Most of them are editorial notes. A volume whose only tie to an administration is such a document is left out too.

**On:** Documents dated to a span: included. Most of them are editorial notes.

<!-- END SOURCE: series.export.caveat.adminSpans.excluded/.included -->

---

---

## 14. Short strings bumped since the build-42 pass — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

#### About the Series — a figure's short plate (row Copy-5)

Each dashboard's figures print these in place of the method block, which stays in the CSV (D1). The first paragraph opens on one of the sentences that say what the figure covers, in the corpus line's cases, then joins the sentences on the chart's marks and colors. The second joins how FRUS Explorer made the values. Under a scope, the scope's sentence is a paragraph of its own. `Proofs/about-the-series.md` shows them joined.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 614–615 | key: series.plate.covers.checked %@ %@ -->

The figure covers the %1$@ published when FRUS Explorer checked online on %2$@. *(The first sentence of the production and geography figures' plates, when FRUS Explorer read the live listing and this version offers every published volume: the count, then the day it checked.)*

<!-- END SOURCE: series.plate.covers.checked %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 620–621 | key: series.plate.covers.partial %@ %@ -->

The figure covers only the %1$@ this version of FRUS Explorer offers, not every volume published when it checked online on %2$@. *(The same, when the listing named a volume this version does not offer.)*

<!-- END SOURCE: series.plate.covers.partial %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 624–625 | key: series.plate.covers.offered %@ -->

The figure covers the %@ this version of FRUS Explorer offers, since it could not check online for newer ones. *(The same, when FRUS Explorer has not read the listing since it launched.)*

<!-- END SOURCE: series.plate.covers.offered %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 631–632 | key: series.plate.covers.sourceNotes.one %@ %@ -->

The figure covers the source notes in the %1$@ volume that carries them, as FRUS Explorer counted the series on %2$@. *(The first sentence of the source-provenance figures' plates: the count of volumes the data file counted that carry source notes, then its day.)*

<!-- END SOURCE: series.plate.covers.sourceNotes.one %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 633–634 | key: series.plate.covers.sourceNotes.many %@ %@ -->

The figure covers the source notes in the %1$@ volumes that carry them, as FRUS Explorer counted the series on %2$@.

<!-- END SOURCE: series.plate.covers.sourceNotes.many %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 639–640 | key: series.plate.covers.volumes %@ %@ -->

The figure covers the %1$@ FRUS Explorer counted in the series on %2$@. *(The first sentence of the volumes-per-administration-year figure's plate: the data file's count of volumes and its day.)*

<!-- END SOURCE: series.plate.covers.volumes %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 642–643 | key: series.plate.covers.documents %@ %@ -->

The figure covers the documents in the %1$@ FRUS Explorer counted in the series on %2$@. *(The first sentence of the documents-per-administration figure's plate.)*

<!-- END SOURCE: series.plate.covers.documents %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plateCovers | lines: 646–647 | key: series.plate.covers.undated -->

The figure counts from a data file that ships with FRUS Explorer. *(The first sentence of a source-provenance or administrations plate when the data file names no count or no day: it claims no whole series.)*

<!-- END SOURCE: series.plate.covers.undated -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 668–668 | key: series.plate.coloring.era -->

Colored by era *(The facts line's color fragment under the lag and per-year figures; the next three are the region, provenance and administration figures'.)*

<!-- END SOURCE: series.plate.coloring.era -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 669–669 | key: series.plate.coloring.region -->

Colored by region

<!-- END SOURCE: series.plate.coloring.region -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 670–670 | key: series.plate.coloring.kind -->

Colored by kind of collection

<!-- END SOURCE: series.plate.coloring.kind -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 671–671 | key: series.plate.coloring.party -->

Colored by party

<!-- END SOURCE: series.plate.coloring.party -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 672–673 | key: series.plate.printYear -->

FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates. *(Closes the per-year and cumulative figures' plates.)*

<!-- END SOURCE: series.plate.printYear -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 674–675 | key: series.plate.tags -->

A volume’s regions and places come from the Office of the Historian’s subject tags for it. *(Closes the three geography figures' plates.)*

<!-- END SOURCE: series.plate.tags -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 676–677 | key: series.plate.provenance.sorted -->

FRUS Explorer sorted each source note by the kind of archival collection it cites. *(Opens the second paragraph of the provenance-over-time and composition figures' plates; the next sentence follows it.)*

<!-- END SOURCE: series.plate.provenance.sorted -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 678–679 | key: series.plate.provenance.unsorted -->

“Other Sources” marks a note it could not sort, not a missing one.

<!-- END SOURCE: series.plate.provenance.unsorted -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 681–682 | key: series.plate.admin.bars -->

Each bar is a presidential administration, in the order they served. *(Follows the first sentence of both administration figures' plates.)*

<!-- END SOURCE: series.plate.admin.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 683–684 | key: series.plate.admin.party -->

Its color marks the president’s party, as the legend shows. *(Closes their first paragraph.)*

<!-- END SOURCE: series.plate.admin.party -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 686–687 | key: series.plate.admin.spans.included -->

Documents dated to a span of days, most of them editorial notes, are counted. *(In their second paragraph, as the switch for documents dated to a span stands. L176, your answer 839.)*

<!-- END SOURCE: series.plate.admin.spans.included -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 688–689 | key: series.plate.admin.spans.excluded -->

Documents dated to a span of days, most of them editorial notes, are left out.

<!-- END SOURCE: series.plate.admin.spans.excluded -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 690–691 | key: series.plate.admin.years -->

The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years. *(Closes their second paragraph.)*

<!-- END SOURCE: series.plate.admin.years -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 694–695 | key: series.plate.lag.points -->

Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. *(The publication-lag figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.lag.points -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 696–697 | key: series.plate.lag.color -->

Its color marks that year’s era, as the legend shows.

<!-- END SOURCE: series.plate.lag.color -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 698–699 | key: series.plate.lag.target -->

The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.

<!-- END SOURCE: series.plate.lag.target -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 700–701 | key: series.plate.lag.years -->

FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.

<!-- END SOURCE: series.plate.lag.years -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 704–705 | key: series.plate.perYear.bars -->

Each bar’s height is the number of volumes printed in its year. *(The per-year figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.perYear.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 706–707 | key: series.plate.perYear.color -->

Its color marks the era that year falls in, as the legend shows.

<!-- END SOURCE: series.plate.perYear.color -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 711–712 | key: series.plate.cumulative.line -->

The line’s height at each year is the number of volumes printed by the end of that year. *(The cumulative figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.cumulative.line -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 717–718 | key: series.plate.regionTrend.decades -->

It places each volume in the decade of the middle year it covers. *(The regional-emphasis-over-time figure's plate, after its first sentence, “The figure covers …”, whose figure “It” names (answer 394).)*

<!-- END SOURCE: series.plate.regionTrend.decades -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 719–720 | key: series.plate.regionTrend.bands -->

Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent.

<!-- END SOURCE: series.plate.regionTrend.bands -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 721–722 | key: series.plate.regionTrend.split -->

A volume that covers several regions is split evenly among them.

<!-- END SOURCE: series.plate.regionTrend.split -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 726–727 | key: series.plate.regionTotals.bars -->

Each bar’s length is the number of volumes that cover its region. *(The overall-regional-emphasis figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.regionTotals.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 728–729 | key: series.plate.regionTotals.overlap -->

A volume that covers several regions counts in each, so the bars add up to more than the volumes.

<!-- END SOURCE: series.plate.regionTotals.overlap -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 733–734 | key: series.plate.countries.rank -->

It ranks the countries and other places tagged on the most volumes. *(The most-covered-countries figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.countries.rank -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 735–736 | key: series.plate.countries.bars -->

Each bar’s length is the number of volumes tagged with its place.

<!-- END SOURCE: series.plate.countries.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 739–740 | key: series.plate.provenanceTrend.decades -->

It places each volume in the decade of the middle year it covers, from 1900 on. *(The provenance-over-time figure's plate, after its first sentence, “The figure covers …”, whose figure “It” names (answer 394).)*

<!-- END SOURCE: series.plate.provenanceTrend.decades -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 741–742 | key: series.plate.provenanceTrend.bands -->

Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent.

<!-- END SOURCE: series.plate.provenanceTrend.bands -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 744–745 | key: series.plate.provenance.hidden.trend %@ -->

The figure leaves out the notes that cite %@, so each decade’s shares are of the notes shown. *(Said when you hide a kind of collection: its %@ lists the hidden kinds.)*

<!-- END SOURCE: series.plate.provenance.hidden.trend %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 751–752 | key: series.plate.composition.bars -->

Each bar’s length is the number of those source notes that cite its kind of archival collection. *(The composition figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.composition.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 754–755 | key: series.plate.provenance.hidden %@ -->

The figure leaves out the notes that cite %@. *(The composition figure's, when you hide a kind of collection. The density figure counts every kind, so it says neither.)*

<!-- END SOURCE: series.plate.provenance.hidden %@ -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 761–762 | key: series.plate.density.bars -->

Each bar’s height is the number of source notes in the volumes whose middle year falls in its decade. *(The documentary-base figure's plate, after its first sentence.)*

<!-- END SOURCE: series.plate.density.bars -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 763–764 | key: series.plate.density.growing -->

Volumes covering the 1970s, 1980s, and 1990s are still being published, so those decades will grow.

<!-- END SOURCE: series.plate.density.growing -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 767–768 | key: series.plate.adminDocuments.length -->

Its length counts the documents dated within that president’s term. *(The documents-per-administration figure's plate.)*

<!-- END SOURCE: series.plate.adminDocuments.length -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 771–772 | key: series.plate.adminDocuments.overlap -->

A document whose dates span two terms counts in both, so the bars add up to more than the documents. *(Only with documents dated to a span counted, since L176: with them left out no document counts twice.)*

<!-- END SOURCE: series.plate.adminDocuments.overlap -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 777–778 | key: series.plate.adminPerYear.length -->

Its length is the number of volumes that cover the administration, divided by the years of its term. *(The volumes-per-administration-year figure's plate.)*

<!-- END SOURCE: series.plate.adminPerYear.length -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 780–781 | key: series.plate.adminPerYear.overlap -->

A volume that covers two terms counts in both.

<!-- END SOURCE: series.plate.adminPerYear.overlap -->

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.plate | lines: 788–789 | key: series.plate.scope %@ -->

This figure only counts the volumes in “%@”. *(A paragraph of its own under a scope: the scope's name as the screen shows it. The app moves the period inside the closing quotation mark, and adds none after a name that ends in one (row L169, your answer 738).)*

<!-- END SOURCE: series.plate.scope %@ -->

### The document reader's person and term popovers

#### This volume was indexed before the app recorded definitio…
<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | lines: 428–429 | key: glossNotFound.detail.v2 -->

This volume was indexed before the app recorded definitions. To add them, re-index the volume in Settings → Volumes & Storage.

<!-- END SOURCE: glossNotFound.detail.v2 -->

#### This volume was indexed before the app recorded details a…
<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | lines: 418–419 | key: personNotFound.detail.v2 -->

This volume was indexed before the app recorded details about people. To add them, re-index the volume in Settings → Volumes & Storage.

<!-- END SOURCE: personNotFound.detail.v2 -->

### Collections and Zotero

#### Search is not ready yet. Try again in a moment.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | lines: 52–53 | key: export.smart.noSearchService.v2 -->

Search is not ready yet. Try again in a moment.

<!-- END SOURCE: export.smart.noSearchService.v2 -->

#### Zotero is receiving too many requests right now. Try agai…
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIModels.swift | lines: 221–222 | key: zotero.error.rateLimited.v2 -->

Zotero is receiving too many requests right now. Try again in a moment.

<!-- END SOURCE: zotero.error.rateLimited.v2 -->

#### Error message: Zotero is down for maintenance. Try again later.
<!-- L108 of the plan of record from 2026-12-05 (#2044), new 2026-12-05. What a send to Zotero, or connecting
     a Zotero account in Settings, says when Zotero answers that its API is down for maintenance (HTTP 503
     with a Retry-After) and asks the app to wait longer than a minute, or is still down after the app has
     tried three more times. A send that stops part-way adds how far it got, and offers to finish. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIModels.swift | ZoteroAPIError.errorDescription | lines: 224–225 | key: zotero.error.unavailable -->

Zotero is down for maintenance. Try again later.

<!-- END SOURCE: zotero.error.unavailable -->

#### A Zotero send waiting to try again — one second
<!-- L41 of the plan of record from 2026-11-25 (#1925), new 2026-11-27. What a send to Zotero says before it
     waits out a refusal (HTTP 429) and tries again: in a collection export sheet's progress line, under the
     Mac Share popover's Send to Zotero Library, and as the iOS Share menu's send row while the send runs.
     `%@` is the wait in whole seconds, rounded up. This form is for ONE second, so keep it singular. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.retryStatus(seconds:locale:) | lines: 739–740 | key: zotero.status.retry.one -->

Zotero is busy: trying again in %@ second…

<!-- END SOURCE: zotero.status.retry.one -->

#### A Zotero send waiting to try again — two or more seconds
<!-- The same line for any other number of seconds, up to 60, the longest the app waits at once. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.retryStatus(seconds:locale:) | lines: 741–742 | key: zotero.status.retry.many -->

Zotero is busy: trying again in %@ seconds…

<!-- END SOURCE: zotero.status.retry.many -->

#### A Zotero send waiting out Zotero's pause — one second
<!-- L41 (#1924, #1925), new 2026-11-27. What a send says before its next request when Zotero has asked
     the app to slow down (its `Backoff`), whether that send's last write asked or an earlier send's did: the
     pause is waited before the next request, from any send, and not after the write that asked for it. Shown
     where the line above is. `%@` is the wait in whole seconds, rounded up. Keep this form singular. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.backoffStatus(seconds:locale:) | lines: 750–751 | key: zotero.status.backoff.one -->

Zotero asked for a pause: continuing in %@ second…

<!-- END SOURCE: zotero.status.backoff.one -->

#### A Zotero send waiting out Zotero's pause — two or more seconds
<!-- The same line for any other number of seconds, up to 60. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.backoffStatus(seconds:locale:) | lines: 752–753 | key: zotero.status.backoff.many -->

Zotero asked for a pause: continuing in %@ seconds…

<!-- END SOURCE: zotero.status.backoff.many -->

#### A Zotero send waiting out Zotero's maintenance — one second
<!-- L108 of the plan of record from 2026-12-05 (#2044), new 2026-12-05. What a send says before it waits to
     try again when Zotero answers that its API is down for maintenance (HTTP 503 with a Retry-After). Shown
     where the lines above are. `%@` is the wait in whole seconds, rounded up. Keep this form singular. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.maintenanceStatus(seconds:locale:) | lines: 762–763 | key: zotero.status.maintenance.one -->

Zotero is down for maintenance: trying again in %@ second…

<!-- END SOURCE: zotero.status.maintenance.one -->

#### A Zotero send waiting out Zotero's maintenance — two or more seconds
<!-- The same line for any other number of seconds, up to 60. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.maintenanceStatus(seconds:locale:) | lines: 764–765 | key: zotero.status.maintenance.many -->

Zotero is down for maintenance: trying again in %@ seconds…

<!-- END SOURCE: zotero.status.maintenance.many -->

### Finishing a Zotero send that stopped part-way (#1923)

L64 of the plan of record from 2026-11-25, new 2026-11-28 (decision 236). A send to Zotero that stops
part-way, because Zotero refuses it, the connection drops or the app ends first, is kept on the device for
12 hours, and can be finished: the rest is sent, and nothing twice. These are what the collection's export
sheet and a document's Share tile say of it. `%@` and `%1$@` are a count, grouped for the reader's locale;
`%2$@` is the day and time the send stopped.

#### What a finish says while it checks what a lost answer wrote
<!-- When a send's answer from Zotero was lost, the finish sends that write again, Zotero refuses it as
     already done, and the app reads what it made. Shown where the send's steps are shown. -->
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIClient.swift | ZoteroAPIClient.checkingStatus | lines: 795–795 | key: zotero.status.check -->

Checking what reached Zotero…

<!-- END SOURCE: zotero.status.check -->

#### The collection's send row — a send to finish
<!-- In place of "Send to Zotero Library" while this collection has a stopped send to the connected account. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroSendRow | lines: 316–317 | key: export.zotero.finish | shared: iOS+macOS (single edit point) -->

Finish Sending to Zotero Library

<!-- END SOURCE: export.zotero.finish -->

#### The row's caption — when Zotero confirmed none of the documents
<!-- The first sentence of the caption, when the stop came before Zotero confirmed any document: the
     collection was made, or a write's answer was lost. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1166–1167 | key: export.zotero.stopped.none %@ | shared: iOS+macOS (single edit point) -->

A send on %@ stopped before Zotero confirmed any of its documents.

*(Interpolated with the day and time the send stopped.)*

<!-- END SOURCE: export.zotero.stopped.none %@ -->

#### The row's caption — one document reached Zotero
<!-- This form is for ONE document, so keep it singular. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1171–1172 | key: export.zotero.stopped.one | shared: iOS+macOS (single edit point) -->

%1$@ document reached Zotero on %2$@, before the send stopped.

<!-- END SOURCE: export.zotero.stopped.one -->

#### The row's caption — two or more documents reached Zotero
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1173–1174 | key: export.zotero.stopped.many | shared: iOS+macOS (single edit point) -->

%1$@ documents reached Zotero on %2$@, before the send stopped.

<!-- END SOURCE: export.zotero.stopped.many -->

#### The row's caption — what Finish Sending does
<!-- The caption's last sentence, after the count and, where it is known, why the send stopped. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroStoppedCaption(_:locale:) | lines: 1178–1179 | key: export.zotero.finish.caption | shared: iOS+macOS (single edit point) -->

Finish Sending sends the rest into the same Zotero collection, and nothing twice.

<!-- END SOURCE: export.zotero.finish.caption -->

#### The result of a finish — one document removed from the collection since
<!-- Added to the "Sent to Zotero" alert's message when the collection lost documents between the stop and
     the finish: Zotero keeps what was already sent. Keep this form singular. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroResultMessage | lines: 1210–1211 | key: export.zotero.result.leftInLibrary.one | shared: iOS+macOS (single edit point) -->

%@ document removed from this collection since the send stopped stays in your Zotero library.

<!-- END SOURCE: export.zotero.result.leftInLibrary.one -->

#### The result of a finish — two or more documents removed since
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroResultMessage | lines: 1212–1213 | key: export.zotero.result.leftInLibrary.many | shared: iOS+macOS (single edit point) -->

%@ documents removed from this collection since the send stopped stay in your Zotero library.

<!-- END SOURCE: export.zotero.result.leftInLibrary.many -->

#### A document's Share menu — a send to finish (iPhone and iPad)
<!-- In place of "Send to Zotero Library…" while this document has a stopped send to the connected account. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu.body | lines: 2674–2675 | key: document.share.finishZoteroLibrary | shared: iOS only -->

Finish Sending to Zotero Library…

<!-- END SOURCE: document.share.finishZoteroLibrary -->

#### A document's Share popover — a send to finish (Mac)
<!-- In place of "Send to Zotero Library" while this document has a stopped send to the connected account. -->
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | DocumentSharePopover.body | lines: 1583–1584 | key: document.share.finishZoteroLibrary.mac | shared: macOS only -->

Finish Sending to Zotero Library

<!-- END SOURCE: document.share.finishZoteroLibrary.mac -->

#### The stop's alert — its button
<!-- The alert "Couldn’t Send to Zotero" after a document's send stopped part-way, beside OK. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentShareMenu.body | lines: 2742–2742 | key: document.share.zotero.finishButton | shared: iOS+macOS (the same key in DocumentView.swift for iPhone and iPad and SupportingViews.swift for the Mac — edit both) -->

Finish Sending

<!-- END SOURCE: document.share.zotero.finishButton -->

#### A document's stopped send — its notes did not all arrive
<!-- After the reason, in the stop's alert, and on the Mac in the line under the row. The document went
     first, so this is a stop at its notes. -->
<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.documentStopSentence | lines: 33–34 | key: document.share.zotero.stopped.notes | shared: iOS+macOS (single edit point) -->

The document is in your Zotero library, but not all of its notes are. Finish Sending adds the rest, and nothing twice.

<!-- END SOURCE: document.share.zotero.stopped.notes -->

#### A document's stopped send — the document itself may not have arrived
<!-- The same place, for a stop whose answer from Zotero about the document was lost. -->
<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.documentStopSentence | lines: 36–37 | key: document.share.zotero.stopped.item | shared: iOS+macOS (single edit point) -->

The document may not have reached your Zotero library. Finish Sending checks, and adds what did not arrive, nothing twice.

<!-- END SOURCE: document.share.zotero.stopped.item -->

#### A document's finish that added notes alone — one note
<!-- The "Sent to Zotero" alert's message after Finish Sending of a send that stopped at the document's
     notes: the document was already in Zotero. Keep this form singular. -->
<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.notesOnlyMessage(_:) | lines: 46–47 | key: document.share.zotero.result.notes.one | shared: iOS+macOS (single edit point) -->

Added %@ note to Zotero.

<!-- END SOURCE: document.share.zotero.result.notes.one -->

#### A document's finish that added notes alone — two or more notes
<!-- SOURCE: FRUSExplorer/Zotero/ZoteroSendProgressStore.swift | StoppedZoteroSend.notesOnlyMessage(_:) | lines: 48–49 | key: document.share.zotero.result.notes.many | shared: iOS+macOS (single edit point) -->

Added %@ notes to Zotero.

<!-- END SOURCE: document.share.zotero.result.notes.many -->

### A document with no printed title

Most FRUS documents carry a printed head, and that is what the app shows in every list. A few do
not — almost all of them editorial notes, which are the editors' own connective prose rather than a
document reproduced from the archives. These two strings are what such a row says instead. Before
they existed the row showed the raw record id, and before that it showed nothing at all.

#### An editorial note, with its document number
<!-- SOURCE: FRUSCoreKit/DocumentView/DocumentDisplayTitle.swift | lines: 93–94 | key: document.title.editorialNote %@ | shared: iOS+macOS (single edit point) -->

Editorial Note %@

<!-- END SOURCE: document.title.editorialNote %@ -->

#### An editorial note carrying no number
<!-- SOURCE: FRUSCoreKit/DocumentView/DocumentDisplayTitle.swift | lines: 96–97 | key: document.title.editorialNote.unnumbered | shared: iOS+macOS (single edit point) -->

Editorial Note

<!-- END SOURCE: document.title.editorialNote.unnumbered -->

### Where an export says what it drew on

These are wave PV's export sentences — the part a reader can actually cite, because a chip cannot
travel into a PDF somebody else opens. Each names a source the exported material used; an export
prints only the ones that apply to its own contents.

#### provenance.source.frusText
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 119–119 | key: provenance.source.frusText | shared: iOS+macOS (single edit point) -->

FRUS text

<!-- END SOURCE: provenance.source.frusText -->

#### provenance.source.nara
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 121–121 | key: provenance.source.nara | shared: iOS+macOS (single edit point) -->

FRUS + NARA Catalog

<!-- END SOURCE: provenance.source.nara -->

#### provenance.source.ohPeople
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 123–124 | key: provenance.source.ohPeople | shared: iOS+macOS (single edit point) -->

FRUS + OH people data

<!-- END SOURCE: provenance.source.ohPeople -->

#### provenance.source.ohSubjects
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 126–127 | key: provenance.source.ohSubjects | shared: iOS+macOS (single edit point) -->

FRUS + OH subjects

<!-- END SOURCE: provenance.source.ohSubjects -->

#### provenance.source.stateSchedule
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 129–130 | key: provenance.source.stateSchedule | shared: iOS+macOS (single edit point) -->

FRUS + State Dept. schedule

<!-- END SOURCE: provenance.source.stateSchedule -->

#### provenance.source.wordLists
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 132–133 | key: provenance.source.wordLists | shared: iOS+macOS (single edit point) -->

FRUS + this app’s word lists

<!-- END SOURCE: provenance.source.wordLists -->

#### provenance.source.model
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 135–135 | key: provenance.source.model | shared: iOS+macOS (single edit point) -->

This app’s model

<!-- END SOURCE: provenance.source.model -->

#### provenance.source.yourReading
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 137–137 | key: provenance.source.yourReading | shared: iOS+macOS (single edit point) -->

Your reading

<!-- END SOURCE: provenance.source.yourReading -->

#### provenance.method.frusText
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 152–153 | key: provenance.method.frusText | shared: iOS+macOS (single edit point) -->

FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.

<!-- END SOURCE: provenance.method.frusText -->

#### The volumes, where another source is named too

**The block above is for a file that drew on the volumes alone. Every other file gives this one in its place, and names its other sources after it (row L176, the owner’s answer 836).**

<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | ProvenanceSource.frusTextAmongOthers | lines: 170–171 | key: provenance.method.frusText.amongOthers | shared: iOS+macOS (single edit point) -->

FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.

<!-- END SOURCE: provenance.method.frusText.amongOthers -->

#### provenance.method.joined %@
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 155–156 | key: provenance.method.joined %@ | shared: iOS+macOS (single edit point) -->

FRUS Explorer also matched the volumes to %@. The matching is FRUS Explorer’s own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.

<!-- END SOURCE: provenance.method.joined %@ -->

#### provenance.method.computed
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 159–160 | key: provenance.method.computed | shared: iOS+macOS (single edit point) -->

FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.

<!-- END SOURCE: provenance.method.computed -->

#### provenance.method.yourReading
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 162–163 | key: provenance.method.yourReading | shared: iOS+macOS (single edit point) -->

Your own notes, tags, and highlights. FRUS Explorer never mixes them into the published text.

<!-- END SOURCE: provenance.method.yourReading -->

#### provenance.partner.nara
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 189–190 | key: provenance.partner.nara | shared: iOS+macOS (single edit point) -->

the National Archives catalog

<!-- END SOURCE: provenance.partner.nara -->

#### provenance.partner.ohPeople
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 192–193 | key: provenance.partner.ohPeople | shared: iOS+macOS (single edit point) -->

the Office of the Historian’s working data for people (its HistoryAtState/people repository) and its Principal Officers and Chiefs of Mission

<!-- END SOURCE: provenance.partner.ohPeople -->

#### provenance.partner.ohSubjects
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 195–196 | key: provenance.partner.ohSubjects | shared: iOS+macOS (single edit point) -->

the Office of the Historian’s subject taxonomy

<!-- END SOURCE: provenance.partner.ohSubjects -->

#### provenance.partner.stateSchedule
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 198–199 | key: provenance.partner.stateSchedule | shared: iOS+macOS (single edit point) -->

the State Department’s decimal classification schedule

<!-- END SOURCE: provenance.partner.stateSchedule -->

#### provenance.partner.filingManuals — the same, in a saved table of central files (L209)
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | ProvenanceSource.methodPartnerName | lines: 181–182 | key: provenance.partner.filingManuals | shared: iOS+macOS (single edit point) -->

the State Department’s filing manuals

<!-- END SOURCE: provenance.partner.filingManuals -->

This is what the sentence “FRUS Explorer also matched the volumes to …” says in a table saved from Archival Analytics ▸ *Collections* with **Show** on **Central-file classes**, and from **All Classes** (your answer 1082). It said what the block above says. That one is now only what VoiceOver says of the source label beside a decimal file’s number in Source Explorer.

#### provenance.curated.disclosure
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 213–214 | key: provenance.curated.disclosure | shared: iOS+macOS (single edit point) -->

Some archival identifiers in this material were matched by hand rather than found in the catalog, because NARA publishes no control number for them.

<!-- END SOURCE: provenance.curated.disclosure -->

#### provenance.parseResidual.disclosure.v2
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceSource.swift | lines: 244–245 | key: provenance.parseResidual.disclosure.v2 | shared: iOS+macOS (single edit point) -->

FRUS Explorer reads archival units from the volumes’ own source notes. The volumes for 1906 and earlier print none, and neither do some later documents. On December 22, 2026, FRUS Explorer counted 263,696 notes in the series and could not read 1,064 of them, or 0.4%. So a unit missing from this list may be one that FRUS Explorer could not read, not one that the editors did not cite.

<!-- END SOURCE: provenance.parseResidual.disclosure.v2 -->

Printed only in an export that actually contains an archival-sources block, since that block is the parse. The figures are counted in a full index at version 81, one note a document, by the rule written beside the string (your answer 829). The app holds no count to read them from, so they are typed, with their day.

#### provenance.block.heading
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | lines: 48–48 | key: provenance.block.heading | shared: iOS+macOS (single edit point) -->

Where this came from

<!-- END SOURCE: provenance.block.heading -->

#### provenance.collection.compilersLines — a collection's own sentence for its compiler's lines (L58)
<!-- L58 (2026-11-28; #2005; the Collections design's §3.7): printed last in a collection export's "Where this came from", wherever a document prints a title, a date line or a headnote the compiler wrote. The shared sentences above are left as the other exports print them. -->
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.compilersLinesSentence | lines: 151–152 | key: provenance.collection.compilersLines | shared: iOS+macOS (single edit point) -->

Titles, date lines and headnotes set by the collection’s author are distinguished from the volumes’ text: a title and the date line under it stand above the words “As published:”, and a headnote names its writer.

<!-- END SOURCE: provenance.collection.compilersLines -->

#### provenance.plate.source — a short plate’s source line (Copy-3)
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.plateSourceLine(for:) | lines: 142–143 | key: provenance.plate.source | shared: iOS+macOS (single edit point) -->

Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain). *(Printed on a figure’s short plate after its paragraphs and before the pointer to the method, in place of the sources’ sentences and the publisher’s credit, where its sources are the volumes and FRUS Explorer’s own computation, as the three maps’ are, or, since row Copy-5, the volumes alone, as Corpus Analytics’ are. A plate with a partner’s source prints its sources whole. Your answers 284 (D1) and 288.)*

<!-- END SOURCE: provenance.plate.source -->

#### provenance.plate.source.ohPeople — the source line of Person Analytics’ plates (Copy-5)
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.plateSourceLine(for:) | lines: 129–130 | key: provenance.plate.source.ohPeople | shared: iOS+macOS (single edit point) -->

Sources: Foreign Relations of the United States (public domain) and records of people, both from the Office of the Historian, U.S. Department of State. *(Printed on a Person Analytics figure’s short plate in place of the two sources’ sentences and the publisher’s credit, which the CSV keeps. It names both sources; “public domain” is said of the volumes only. The plate’s own paragraph says that FRUS Explorer matched the names to the Office’s records. The Office is named once, as both sources’ publisher (row 1.1’s copy pass, the owner’s answer 435); it was named twice.)*

<!-- END SOURCE: provenance.plate.source.ohPeople -->

<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.plateSourceLine(for:) | lines: 133–134 | key: provenance.plate.source.ohSubjects | shared: iOS+macOS (single edit point) -->

Sources: Foreign Relations of the United States (public domain) and subject tags, both from the Office of the Historian, U.S. Department of State. *(Printed on an About the Series geography figure’s short plate in place of the two sources’ sentences and the publisher’s credit, which the CSV keeps. The plate’s own paragraph says that a volume’s regions and places come from those tags. The Office is named once, as Person Analytics’ line names it (row 1.1’s copy pass, the owner’s answer 435).)*

<!-- END SOURCE: provenance.plate.source.ohSubjects -->

#### provenance.plate.source.filingManuals — the source line of a picture of the central files (L209)
<!-- SOURCE: FRUSCoreKit/Provenance/ProvenanceStatement.swift | ProvenanceStatement.plateSourceLine(for:) | lines: 137–138 | key: provenance.plate.source.filingManuals | shared: iOS+macOS (single edit point) -->

Sources: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain), and the Department’s filing manuals, for what each number means. *(Printed under the picture saved from Archival Analytics ▸ Collections with Show on Central-file classes, whatever Count by is set to, in place of the two sources’ sentences and the publisher’s credit, which the CSV keeps. The picture has shown what each number means since row L209. Your answer 1082.)*

<!-- END SOURCE: provenance.plate.source.filingManuals -->

### What VoiceOver reads from a provenance chip

The chip beside a value carries three channels — a shape, the short label above, and this spoken
sentence. VoiceOver reads **only this sentence**, in place of the glyph and the label, so it is
what a reader using the screen reader learns about the value's provenance. Keep each one a
complete sentence.

#### provenance.chip.a11y.frusOnly
<!-- SOURCE: FRUSExplorer/Provenance/ProvenanceChip.swift | lines: 205–206 | key: provenance.chip.a11y.frusOnly | shared: iOS+macOS (single edit point) -->

Source: the FRUS volumes only.

<!-- END SOURCE: provenance.chip.a11y.frusOnly -->

#### provenance.chip.a11y.joined %@
<!-- SOURCE: FRUSExplorer/Provenance/ProvenanceChip.swift | lines: 208–209 | key: provenance.chip.a11y.joined %@ | shared: iOS+macOS (single edit point) -->

Source: FRUS joined to %@.

<!-- END SOURCE: provenance.chip.a11y.joined %@ -->

#### provenance.chip.a11y.computed
<!-- SOURCE: FRUSExplorer/Provenance/ProvenanceChip.swift | lines: 212–213 | key: provenance.chip.a11y.computed | shared: iOS+macOS (single edit point) -->

Source: computed by this app.

<!-- END SOURCE: provenance.chip.a11y.computed -->

#### provenance.chip.a11y.yourReading
<!-- SOURCE: FRUSExplorer/Provenance/ProvenanceChip.swift | lines: 215–216 | key: provenance.chip.a11y.yourReading | shared: iOS+macOS (single edit point) -->

Source: your own reading.

<!-- END SOURCE: provenance.chip.a11y.yourReading -->


#### \(volumes) volume\(volumes == 1 ? "" : "s")
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | lines: 1680–1681 | key: chronology.agg.volumes.v2 -->

\(volumes) volume\(volumes == 1 ? "" : "s")

<!-- END SOURCE: chronology.agg.volumes.v2 -->

### The classification override — the rail warning and the Settings corrections list (W-4, #1097)

*W-4 let a reader reclassify a document the corpus filed oddly; #1097 moved the control into the
Research rail's classification ⓘ popover by owner decision. The question before a correction says what
follows it (styling, badges, filters, counts, exports, and other devices) and what doesn't, which #279
requires: the charts in the FRUS Research Guide, computed from the published corpus. Leaving that sentence
out would turn a disclosed limit into a silent inconsistency. Restoring FRUS's classification has a question of
its own since L174, and an iPhone's leaves out other windows, which it never has.*

#### The question before a correction, on iPad and the Mac
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ClassificationQuestion.message | lines: 1389–1390 | key: classification.override.warning.v3 | shared: iPad and macOS -->

The document’s styling and badges, Search’s filters, counts, and exports will follow your correction, on your other devices too once they sync. The charts in the FRUS Research Guide won’t. Other open windows show the change when you reopen them. You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search.

<!-- END SOURCE: classification.override.warning.v3 -->

#### The question before a correction, on iPhone

<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ClassificationQuestion.message | lines: 1392–1393 | key: classification.override.warning.phone | shared: iPhone only -->

The document’s styling and badges, Search’s filters, counts, and exports will follow your correction, on your other devices too once they sync. The charts in the FRUS Research Guide won’t. You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search.

<!-- END SOURCE: classification.override.warning.phone -->

#### The question before restoring FRUS’s classification, on iPad and the Mac

<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ClassificationQuestion.message | lines: 1395–1396 | key: classification.restore.warning | shared: iPad and macOS -->

The document’s styling and badges, Search’s filters, counts, and exports will follow FRUS’s classification again, on your other devices too once they sync. Other open windows show the change when you reopen them.

<!-- END SOURCE: classification.restore.warning -->

#### The question before restoring FRUS’s classification, on iPhone

<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ClassificationQuestion.message | lines: 1398–1399 | key: classification.restore.warning.phone | shared: iPhone only -->

The document’s styling and badges, Search’s filters, counts, and exports will follow FRUS’s classification again, on your other devices too once they sync.

<!-- END SOURCE: classification.restore.warning.phone -->

#### The corrections list — empty state
<!-- SOURCE: FRUSExplorer/Settings/ClassificationCorrectionsView.swift | lines: 106–107 | key: classification.corrections.empty.detail -->

Documents you reclassify from the Research rail appear here, where you can restore FRUS’s own classification.

<!-- END SOURCE: classification.corrections.empty.detail -->

#### The corrections list — footer
<!-- SOURCE: FRUSExplorer/Settings/ClassificationCorrectionsView.swift | lines: 136–137 | key: classification.corrections.footer -->

Undoing a correction restores FRUS’s own classification and syncs across your devices. A correction for a volume not indexed on this device takes effect when the volume is indexed.

<!-- END SOURCE: classification.corrections.footer -->

---

## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.5 Export method statements

*Prose stamped into an exported file, where it has to stand alone because the app is not there to explain it. §10 carries the archival and series statements already mirrored; these are the rest — above all the semantic map's regions table and figure plate, whose caveats had never been here except the slice line in §13.*

#### Scope: only the volumes in “%@” are counted, and all of them…
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.ranking | lines: 237–238 | key: archival.export.caveat.scope.volumes %@ -->

Scope: only the volumes in “%@” are counted, and all of them are, whether or not they are on this device.

<!-- END SOURCE: archival.export.caveat.scope.volumes %@ -->

#### Scope: only the volumes in “%@” are counted — on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.ranking | lines: 239–240 | key: archival.export.caveat.scope.volumes.server %@ -->

*In place of the sentence above where the table's host keeps its volumes on a server, as the web edition does. The app never prints it.*

Scope: only the volumes in “%@” are counted, and all of them are, whether or not they are on this server.

<!-- END SOURCE: archival.export.caveat.scope.volumes.server %@ -->

#### What a saved ranking’s rows account for
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.sourceNotesCaveat | lines: 412–415 | keys: archival.export.caveat.notes.account.one %@ %@, archival.export.caveat.notes.account.many %@ %@ -->

**One:** Of the %1$@ in this volume, this table’s rows account for %2$@.

**More:** Of the %1$@ in these volumes, this table’s rows account for %2$@. *(“Of the 59,736 source notes in these volumes, this table’s rows account for 5,826.” Row L176 (your answer 834).)*

<!-- END SOURCE: archival.export.caveat.notes.account.one %@ %@/.many %@ %@ -->

#### And what the rest name
<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.sourceNotesCaveat | lines: 435–435 | key: archival.export.caveat.notes.rest %@ -->

The rest name %@. *(%@ lists what does: “the Central Files left out above” where they are, “a collection further down the ranking” where the table has the first twelve, “a central-file class”, and “nothing FRUS Explorer recognizes”. For a ranking of classes it says “a central-file class further down the ranking” and “a collection”.)*

<!-- END SOURCE: archival.export.caveat.notes.rest %@ -->

#### What the rest name, where it’s in the file already

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.sourceNotesCaveat | lines: 420–421 | key: archival.export.caveat.notes.rest.umbrella -->

the Central Files left out above

<!-- END SOURCE: archival.export.caveat.notes.rest.umbrella -->

#### What the rest name, further down

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.sourceNotesCaveat | lines: 424–425 | key: archival.export.caveat.notes.rest.collection.further -->

a collection further down the ranking

<!-- END SOURCE: archival.export.caveat.notes.rest.collection.further -->

#### The same, for classes

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | ArchivalAnalyticsExport.sourceNotesCaveat | lines: 426–427 | key: archival.export.caveat.notes.rest.class.further -->

a central-file class further down the ranking

<!-- END SOURCE: archival.export.caveat.notes.rest.class.further -->

#### ranked by meaning (on-device model), not by keywords — the…
<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.meaningPhrases | lines: 459–460 | key: appendix.scope.semantic -->

ranked by meaning, not by keywords; the search’s words did not have to appear

<!-- END SOURCE: appendix.scope.semantic -->

#### ranked inside a set of %@, not across the whole series
<!-- #1577 lane 1 (2026-10-10): the method appendix's second phrase for a Meaning search that ran inside
     a document set, after the phrase above. %@ is the set's size with its noun ("212 documents").
     The second text is for a set that held no documents. -->
<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.rankedInsidePhrase | lines: 757–758 | key: appendix.scope.semantic.within %@ -->

ranked inside a set of %@, not across the whole series

<!-- END SOURCE: appendix.scope.semantic.within %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.meaningPhrases | lines: 464–465 | key: appendix.scope.semantic.within.empty -->

ranked inside a set that held no documents

<!-- END SOURCE: appendix.scope.semantic.within.empty -->

#### filters applied only to the %@ closest matches
<!-- Row L170 (2026-12-22, the owner's answer 833): the log names a Meaning search's filters, and this ends them where the
     app ranked more documents than it lists. A row that 1.0 or 1.1 wrote says instead that its filters, if any, were not
     recorded. That phrase, and the plural here, are printed in Proofs/method-appendix.md. -->
<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.askedOfPhrase | keys: appendix.scope.semantic.filters.askedOf.one, appendix.scope.semantic.filters.askedOf.many -->

**One:** filters applied only to the closest match

**More:** filters applied only to the %@ closest matches

<!-- END SOURCE: appendix.scope.semantic.filters.askedOf.one/.many -->

#### documents only, leaving out editorial notes and all front matter
<!-- Row L170 (2026-12-22, the owner's answers 832 and 833): what *Documents only* left out of a search that excluded front
     matter as well. Its two other forms are printed in Proofs/method-appendix.md. The second text is for a question that
     ranked a keyword list with front matter excluded and another document type, or none. -->
<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.typePhrase | key: appendix.scope.type.documents.noFrontMatter -->

documents only, leaving out editorial notes and all front matter

<!-- END SOURCE: appendix.scope.type.documents.noFrontMatter -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.meaningFilterPhrases | key: appendix.scope.semantic.noFrontMatter -->

leaving out all front matter

<!-- END SOURCE: appendix.scope.semantic.noFrontMatter -->


#### inside the closest matches of a Meaning search for…
<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.basePhrase | key: appendix.scope.base.meaning %@ %@ -->

*The method appendix's phrase for a search run inside a held Meaning list (#1577 lane 4), from the trail row's `base=` part: %2$@ is the list's question and %1$@ its size with its noun ("100 documents"). %2$@ is quoted as the row quoted it, so a question or words typed as one phrase in quotation marks fill it without their own marks; the trail still records them as typed (plan of record §6g, 2026-10-19). The same holds for the keyword list's phrase below.*

inside the closest matches of a Meaning search for “%2$@” (%1$@)

<!-- END SOURCE: appendix.scope.base.meaning %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.basePhrase | key: appendix.scope.base.keywords %@ %@ -->

*The same for a ranking of a held keyword list.*

inside the results of a keyword search for “%2$@” (%1$@)

<!-- END SOURCE: appendix.scope.base.keywords %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.basePhrase | key: appendix.scope.base.browse %@ %@ -->

*The same for a ranking of a held browse, by its filter's name. A browse writes no trail row of its own, so this phrase is the only record of it.*

inside the results of a browse of %2$@ (%1$@)

<!-- END SOURCE: appendix.scope.base.browse %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScopeSignature.swift | SearchScopeSignature.basePhrase | key: appendix.scope.base.browse.unnamed %@ -->

*The same for a browse with no name to give.*

inside the results of a browse (%@)

<!-- END SOURCE: appendix.scope.base.browse.unnamed %@ -->

#### Corpus: the map is a bundled artifact covering all %1$lld…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-3 replaced it with the next block, which names the day FRUS Explorer
> counted the series, as an export’s claim to the whole series must (decision 566), and groups the count. Kept so
> the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | key: semanticMap.export.caveat.corpus.whole %lld -->

Corpus: the map is a bundled artifact covering all %1$lld documents in the published series, and draws them whether or not a volume has been downloaded.

<!-- END SOURCE: semanticMap.export.caveat.corpus.whole %lld -->

#### Corpus: the map covers all %1$@ FRUS Explorer counted in the…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 627–628 | key: semanticMap.export.caveat.corpus.counted %@ %@ -->

Corpus: the map covers all %1$@ FRUS Explorer counted in the published series on %2$@, and draws them whether or not a volume has been downloaded. *(Interpolated with the documents the map places and their noun, “314,616 documents”, and the day the map counted them, “October 15, 2026”, written in your region’s form.)*

<!-- END SOURCE: semanticMap.export.caveat.corpus.counted %@ %@ -->

#### Corpus: the map covers all %1$@ FRUS Explorer counted in the… on a server (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 629–630 | key: semanticMap.export.caveat.corpus.counted.server %@ %@ -->

Corpus: the map covers all %1$@ FRUS Explorer counted in the published series on %2$@, and draws them whether or not a volume is on this server. *(In place of the sentence above where the host keeps its volumes on a server, as the web edition does. Interpolated as the sentence above. The app never prints it.)*

<!-- END SOURCE: semanticMap.export.caveat.corpus.counted.server %@ %@ -->

#### Only the %@ indexed on this device can be opened from it.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 639–640 | key: semanticMap.export.caveat.corpus.reach %@ -->

Only the %@ indexed on this device can be opened from it. *(Interpolated with the indexed volumes as a count and its noun — “1 volume”, “12 volumes” (#1374 review, round 1, where it read “1 volume(s)”).)*

<!-- END SOURCE: semanticMap.export.caveat.corpus.reach %@ -->

#### Only the %@ indexed on this server can be opened from it. (#2197)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 641–642 | key: semanticMap.export.caveat.corpus.reach.server %@ -->

Only the %@ indexed on this server can be opened from it. *(In place of the sentence above where the host keeps its volumes on a server, as the web edition does. Interpolated as the sentence above. The app never prints it.)*

<!-- END SOURCE: semanticMap.export.caveat.corpus.reach.server %@ -->

#### The current scope covers %1$lld of those documents; every…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-3 replaced it with the next two blocks: the first groups
> the count, and the second is printed in its place where a scope’s own sentence follows and counts its documents.
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | key: semanticMap.export.caveat.scoped %lld -->

The current scope covers %1$lld of those documents; every count in this export is taken inside that scope.

<!-- END SOURCE: semanticMap.export.caveat.scoped %lld -->

#### The current scope covers %@ of those documents; every count…

> ⚠️ **RETIRED — editing this block has no effect.** L126 replaced it with the three blocks after it: not every count
> in the map’s exports is taken inside the scope, so the regions’ CSV says what it counts and a figure gives the
> scope’s count alone. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | key: semanticMap.export.caveat.scoped.v2 %@ -->

The current scope covers %@ of those documents; every count in this export is taken inside that scope. *(Interpolated with the scope’s documents on the map, grouped: “963”. Printed for a scope of whole volumes, which has no sentence of its own.)*

<!-- END SOURCE: semanticMap.export.caveat.scoped.v2 %@ -->

#### The current scope covers %@ of those documents, and this table… (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 664–665 | key: semanticMap.export.caveat.scoped.table %@ -->

The current scope covers %@ of those documents, and this table counts only documents inside it. *(In the regions’ CSV, for a scope of whole volumes. Interpolated with the scope’s documents on the map, grouped: “10,476”.)*

<!-- END SOURCE: semanticMap.export.caveat.scoped.table %@ -->

#### This table counts only documents inside the current scope. (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 652–653 | key: semanticMap.export.caveat.scoped.table.described -->

This table counts only documents inside the current scope. *(In the regions’ CSV, for a tag, a set or a president’s term. The scope’s own sentence follows, and counts its documents.)*

<!-- END SOURCE: semanticMap.export.caveat.scoped.table.described -->

#### The current scope covers %@ of those documents. (L126)
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.corpusStatement | lines: 660–661 | key: semanticMap.export.caveat.scoped.figure %@ -->

The current scope covers %@ of those documents. *(In a figure’s file, the map’s or a slice’s, for a scope of whole volumes. For a tag, a set or a president’s term the file has only the scope’s own sentence here.)*

<!-- END SOURCE: semanticMap.export.caveat.scoped.figure %@ -->

#### Every count in this export is taken inside the current scope.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.scopedDescribedSentence | lines: 672–673 | key: semanticMap.export.caveat.scoped.described -->

Every count in this export is taken inside the current scope. *(In the timeline’s export alone since L126, where it is true of every count: printed where a tag, a set or a president’s term follows with its own sentence, which counts the scope’s documents, so the count is said once.)*

<!-- END SOURCE: semanticMap.export.caveat.scoped.described -->

#### How to read position: documents near each other are alike…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 775–776 | key: semanticMap.export.caveat.layout -->

How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.

<!-- END SOURCE: semanticMap.export.caveat.layout -->

#### The semantic map is experimental. An AI model and a…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 780–781 | key: semanticMap.export.caveat.experimental -->

The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.

<!-- END SOURCE: semanticMap.export.caveat.experimental -->

#### Coverage: %1$lld regions cover %2$lld documents. The other…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-3 replaced it with the next block, which groups its counts:
> this one printed “140 regions cover 226557 documents”. Kept so the wording is not lost; delete it when you next
> revise this section.

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | key: semanticMap.export.caveat.unclustered %lld %lld %lld -->

Coverage: %1$lld regions cover %2$lld documents. The other %3$lld sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.

<!-- END SOURCE: semanticMap.export.caveat.unclustered %lld %lld %lld -->

#### Coverage: %1$@ regions cover %2$@. The other %3$@ sit between…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 784–785 | key: semanticMap.export.caveat.unclustered.v2 %@ %@ %@ -->

Coverage: %1$@ regions cover %2$@. The other %3$@ sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name. *(Interpolated with the regions, “140”, the documents in them with their noun, “226,557 documents”, and the rest, “88,059”.)*

<!-- END SOURCE: semanticMap.export.caveat.unclustered.v2 %@ %@ %@ -->

#### Eras: a document counts in the era its volume covers…

*(In the table of regions the map saves, after the line on its coverage. The figure has no eras and doesn’t print it. New with L176; your answer 831.)*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 790–791 | key: semanticMap.export.caveat.eras -->

Eras: a document counts in the era its volume covers, by the years in the volume’s title, not by its own date.

<!-- END SOURCE: semanticMap.export.caveat.eras -->

#### Method: each document’s %1$@-dimension embedding was…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.methodLine(_:locale:) | lines: 697–698 | key: semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@ -->

*(Your answer 386. Interpolated with the map data’s figures: the embedding’s dimensions, “256”, PCA’s, “50”, UMAP’s distance, “cosine”, its neighbors, “15”, and the smallest cluster, “250”. The next sentence follows it on the same line.)*

Method: each document’s %1$@-dimension embedding was reduced to %2$@ dimensions (PCA) and then to the map’s two (UMAP, %3$@ distance, %4$@ neighbors), and clustered with HDBSCAN, at least %5$@ documents to a cluster.

<!-- END SOURCE: semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@ -->

#### Each cluster’s name comes from its most distinctive words…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.methodLine(_:locale:) | lines: 702–703 | key: semanticMap.export.caveat.method.labels %@ %@ %@ -->

*(Interpolated with the most documents read to name a cluster, “300”, the documents read, “41,670”, and the documents in a cluster, “226,557”.)*

Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to %1$@ of its documents, sampled evenly: %2$@ of the %3$@ clustered.

<!-- END SOURCE: semanticMap.export.caveat.method.labels %@ %@ %@ -->

#### Method: %1$@ from %2$@ dimensions (neighbors %3$@)…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.methodLine(_:locale:) | lines: 690–691 | key: semanticMap.export.caveat.method.notes %@ %@ %@ %@ %@ -->

*(Shown only if the map’s data stops naming its steps in the form the two sentences above read, as after the map is made by another method: the steps, then, as the map’s data writes them. The map that ships is in that form, and a test keeps it so.)*

Method: %1$@ from %2$@ dimensions (neighbors %3$@), clustered with %4$@. Labels: %5$@.

<!-- END SOURCE: semanticMap.export.caveat.method.notes %@ %@ %@ %@ %@ -->

#### Map data: made on %@, from a fixed random seed, so the same…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 797–798 | key: semanticMap.export.caveat.artifact.v2 %@ -->

*(Interpolated with the day the map’s data was made, “October 15, 2026”, written for the reader’s region. Your answer 387: no digest, and the day month first.)*

Map data: made on %@, from a fixed random seed, so the same data always draws the same map.

<!-- END SOURCE: semanticMap.export.caveat.artifact.v2 %@ -->

#### Color lens in effect when this export was taken: %1$@. The…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 801–802 | key: semanticMap.export.caveat.lens %@ -->

Color lens in effect when this export was taken: %1$@. The lens changes only what the points are colored by, never where they sit.

<!-- END SOURCE: semanticMap.export.caveat.lens %@ -->

#### The map’s data holds each document’s position and region…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.caveats | lines: 806–807 | key: semanticMap.export.caveat.identity -->

The map’s data holds each document’s position and region, but no titles. So an export from it can name regions and counts, but not a document.

<!-- END SOURCE: semanticMap.export.caveat.identity -->

#### Frame: the figure shows the whole map.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.frameSentence | lines: 870–871 | key: semanticMap.export.frame.whole -->

Frame: the figure shows the whole map. *(Said where every document on the map is in the figure. Row L169, your answer 728: until then one line gave the figure’s size in points and where its center was, “recorded so this exact view can be restored,” and the app has nowhere to enter the numbers.)*

<!-- END SOURCE: semanticMap.export.frame.whole -->

#### Frame: the figure shows part of the map, with %1$@ of its…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.frameSentence | lines: 875–876 | key: semanticMap.export.frame.part %@ %@ -->

Frame: the figure shows part of the map, with %1$@ of its %2$@. *(In its place where the figure leaves some documents out. Interpolated with how many documents the figure shows, “21,085,” and “314,616 documents.” An image’s own metadata holds this line and not the plate’s sentence, so the count is given here too. The next block follows it on the same line.)*

<!-- END SOURCE: semanticMap.export.frame.part %@ %@ -->

#### The figure is centered at %1$@ across and %2$@ up on the map’s…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.frameSentence | lines: 880–881 | key: semanticMap.export.frame.place %@ %@ %@ %@ %@ %@ -->

The figure is centered at %1$@ across and %2$@ up on the map’s own grid, which runs from %3$@ to %4$@ each way. It is %5$@ units wide and %6$@ high. These numbers only record which part of the map is shown. *(Interpolated with the center, “-16,379” and “-978,” the grid’s ends, “-30,000” and “30,000,” and the width and height in view, “9,152” and “7,200.” The cross-references’ figure says the same of its graph, in `05-Analytics.md`.)*

<!-- END SOURCE: semanticMap.export.frame.place %@ %@ %@ %@ %@ %@ -->

#### Region names shown, on a figure of the map

*(L176, your answer 831.)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.frameCaveats | lines: 837–845 | keys: semanticMap.export.caveat.frame.labels.some.one, semanticMap.export.caveat.frame.labels.some.many, semanticMap.export.caveat.frame.labels.all %@ | shared: iOS+macOS (single edit point) -->

**One:** Region names shown: the %1$@ of %2$@ that fits this figure. FRUS Explorer’s own window may show others.

**More:** Region names shown: the %1$@ of %2$@ that fit this figure. FRUS Explorer’s own window may show others.

**All:** Region names shown: all %@.

<!-- END SOURCE: semanticMap.export.caveat.frame.labels.some.one/.many/.all %@ -->

**The figure’s short plate (Copy-3).** *Your answer 284 (D1): what the map’s figure prints under it, in place of the method above, which goes to the CSV and into the image file’s own metadata. Its title, its facts line with the lens, its credit and its pointer are shared with the other figures (`05-Analytics.md`). A slice’s figure has a short plate of its own, further down (row Copy-5).*

#### The figure covers all %1$@ FRUS Explorer counted in the…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 496–497 | key: semanticMap.plate.coverage.whole %@ %@ -->

The figure covers all %1$@ FRUS Explorer counted in the series on %2$@. *(Your own wording, from the blind comparison (answer 287). The first paragraph opens with it, in every scope, where the figure shows every document on the map. Interpolated with “314,616 documents” and the day the map counted them, “October 15, 2026”.)*

<!-- END SOURCE: semanticMap.plate.coverage.whole %@ %@ -->

#### The figure shows part of the map, with %1$@ of the %2$@…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.coverageSentence | lines: 503–504 | key: semanticMap.plate.coverage.part %@ %@ %@ -->

The figure shows part of the map, with %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@. *(Your answer 567, “Use the first”. The first paragraph opens with it in place of the sentence above where the figure, zoomed in, leaves some documents out. Interpolated with how many documents the figure shows, “21,085”, then “314,616 documents” and “October 15, 2026”.)*

<!-- END SOURCE: semanticMap.plate.coverage.part %@ %@ %@ -->

#### none
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.FigureFrame.documentsShown(locale:) | lines: 154–154 | key: semanticMap.plate.coverage.none -->

none *(Stands for the first count in the sentence above, and in the graph’s, where the figure shows no document.)*

<!-- END SOURCE: semanticMap.plate.coverage.none -->

#### The map has no axis, scale, or origin.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 593–593 | key: semanticMap.plate.axis -->

The map has no axis, scale, or origin. *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: semanticMap.plate.axis -->

#### Documents near each other are alike in meaning, but distance…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 336–337 | key: semanticMap.plate.position -->

Documents near each other are alike in meaning, but distance between far-apart regions means nothing. *(Your own wording, from the blind comparison (answer 287).)* *(Under the map on screen as well, and from VoiceOver, since L176 (your answer 831).)*

<!-- END SOURCE: semanticMap.plate.position -->

#### An AI model and a clustering algorithm measured the entire…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 583–584 | key: semanticMap.plate.regions %@ -->

An AI model and a clustering algorithm measured the entire FRUS corpus and placed %@ in similarity clusters, represented on the map as colored regions. *(Your own wording, from the blind comparison (answer 287). The second paragraph opens with it under the regions’ colors. Interpolated with “226,557 documents”.)*

<!-- END SOURCE: semanticMap.plate.regions %@ -->

#### An AI model and a clustering algorithm measured the entire…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 587–588 | key: semanticMap.plate.regions.named %@ -->

An AI model and a clustering algorithm measured the entire FRUS corpus and placed %@ in similarity clusters, represented on the map as named regions. *(The same sentence under any other lens, where the regions are named and the points take the lens’s colors.)*

<!-- END SOURCE: semanticMap.plate.regions.named %@ -->

#### These clusters reflect a computational measurement, not…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 597–598 | key: semanticMap.plate.measurement -->

These clusters reflect a computational measurement, not any editor’s judgment. *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: semanticMap.plate.measurement -->

#### FRUS Explorer assigned each cluster’s name from the most…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 599–600 | key: semanticMap.plate.names -->

FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents. *(Your own wording, from the blind comparison (answer 287).)*

<!-- END SOURCE: semanticMap.plate.names -->

#### This figure only colors the %@.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.colorsSentence | lines: 560–561 | key: semanticMap.plate.scope %@ -->

This figure only colors the %@. *(Under a scope, its own paragraph after the body. Interpolated with the scope’s documents, counted and named by the phrases below. The cross-references’ figure takes it too, where it shows no labels (row L169, your answer 728).)*

<!-- END SOURCE: semanticMap.plate.scope %@ -->

#### This figure only colors the %1$@, and shows %2$@ of them.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.colorsSentence | lines: 564–565 | key: semanticMap.plate.scope.part %@ %@ -->

This figure only colors the %1$@, and shows %2$@ of them. *(In its place where the figure leaves some of the scope’s documents out; you saw it with answer 567. Interpolated with the scope’s documents, as above, and how many of them the figure shows: “963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963,”” and “874.” The cross-references’ figure takes this one too, where it shows no labels.)*

<!-- END SOURCE: semanticMap.plate.scope.part %@ %@ -->

#### It names only their regions.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 541–542 | key: semanticMap.plate.scope.regions -->

It names only their regions. *(After it, where the scope holds five documents or more and the figure names a region: the map names a region under a scope only where it holds five of them.)*

<!-- END SOURCE: semanticMap.plate.scope.regions -->

#### None of the documents is %@, so this figure colors none.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.plate | lines: 524–525 | key: semanticMap.plate.scope.none %@ -->

None of the documents is %@, so this figure colors none. *(In place of both, for a scope with no document on the map.)*

<!-- END SOURCE: semanticMap.plate.scope.none %@ -->

#### This figure does not show the %@, so it colors none.
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.scopeSentences | lines: 532–533 | key: semanticMap.plate.scope.outside %@ -->

This figure does not show the %@, so it colors none. *(In place of both where every document of the scope is outside the figure; you saw it with answer 567.)*

<!-- END SOURCE: semanticMap.plate.scope.outside %@ -->

#### in the working corpus “%@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1037–1038 | key: semanticMap.plate.scope.workingCorpus %@ -->

in the working corpus “%@” *(Interpolated with the working corpus’s name. This phrase and those below it also end the line saved with a corpus drawn on the map: “Semantic map selection from the documents” and the phrase (row L169, your answer 738).)*

<!-- END SOURCE: semanticMap.plate.scope.workingCorpus %@ -->

#### in the collection “%@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1040–1041 | key: semanticMap.plate.scope.collection %@ -->

in the collection “%@” *(Interpolated with the collection’s name.)*

<!-- END SOURCE: semanticMap.plate.scope.collection %@ -->

#### tagged “%@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1043–1044 | key: semanticMap.plate.scope.tag %@ -->

tagged “%@” *(Interpolated with the tag’s name.)*

<!-- END SOURCE: semanticMap.plate.scope.tag %@ -->

#### found by the saved search “%@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1046–1047 | key: semanticMap.plate.scope.savedSearch %@ -->

found by the saved search “%@” *(Interpolated with the saved search’s name.)*

<!-- END SOURCE: semanticMap.plate.scope.savedSearch %@ -->

#### dated in the %1$@ administration, from %2$@, to %3$@, the…
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1064–1065 | key: semanticMap.plate.scope.term %@ %@ %@ %@ -->

dated in the %1$@ administration, from %2$@, to %3$@, the day %4$@ took office *(A president’s term, by its days (rows L97 and L168): interpolated with “Kennedy”, “January 20, 1961”, “November 22, 1963” and “Johnson”.)*

<!-- END SOURCE: semanticMap.plate.scope.term %@ %@ %@ %@ -->

#### dated in the %1$@ administration, from %2$@, to %3$@
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1059–1060 | key: semanticMap.plate.scope.term.days %@ %@ %@ -->

dated in the %1$@ administration, from %2$@, to %3$@ *(The same, where the profiles do not name the successor.)*

<!-- END SOURCE: semanticMap.plate.scope.term.days %@ %@ %@ -->

#### dated in the %1$@ administration, from %2$@
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1053–1054 | key: semanticMap.plate.scope.term.sitting %@ %@ -->

dated in the %1$@ administration, from %2$@ *(The sitting administration’s, which has no last day.)*

<!-- END SOURCE: semanticMap.plate.scope.term.sitting %@ %@ -->

#### in the %1$@ of “%2$@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1072–1073 | key: semanticMap.plate.scope.volumes %@ %@ -->

in the %1$@ of “%2$@” *(A scope of volumes from the scope bar: interpolated with “27 volumes” and its name.)*

<!-- END SOURCE: semanticMap.plate.scope.volumes %@ %@ -->

#### in “%@”
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1076–1077 | key: semanticMap.plate.scope.volumes.named %@ -->

in “%@” *(The same, for one volume.)*

<!-- END SOURCE: semanticMap.plate.scope.volumes.named %@ -->

#### in %@
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1079–1080 | key: semanticMap.plate.scope.volumes.unnamed %@ -->

in %@ *(The same, for a scope of volumes with no name.)*

<!-- END SOURCE: semanticMap.plate.scope.volumes.unnamed %@ -->

#### in its volumes
<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapPlateScope.phrase(locale:) | lines: 1082–1082 | key: semanticMap.plate.scope.volumes.unknown -->

in its volumes *(The same, where the app passes neither.)*

<!-- END SOURCE: semanticMap.plate.scope.volumes.unknown -->

---

### A slice's short plate (row Copy-5, decision 632)

*The plate under a figure of a slice, which lays the documents out between two volumes in place of the map. It opens on the map's coverage sentence (above), then these.*

#### In place of the coverage sentence, zoomed in

*Interpolated at runtime — keep every `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.coverageSentence | lines: 501–502 | key: semanticMap.plate.coverage.part.slice %@ %@ %@ -->

The figure shows %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@. *(For a slice that leaves some documents out. Row L126 wrote it after your answer 567’s sentence for the map, and it began “The figure shows part of the layout, with” until row L169 (your answer 728).)*

<!-- END SOURCE: semanticMap.plate.coverage.part.slice %@ %@ %@ -->

---

#### Left to right

*Interpolated at runtime — keep every `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 347–349 | key: semanticMap.plate.slice.across %@ %@ -->

Left to right is how far each document leans in meaning from %1$@ toward %2$@. *(The slice's two volumes, each by its short citation, the second by its volume alone where the two share their years (your answer 382): “FRUS, 1961–1963, vol. V”, “vol. XIV”.)* *(Under a slice on screen as well, since L176.)*

<!-- END SOURCE: semanticMap.plate.slice.across %@ %@ -->

---

#### Up and down, by the documents’ dates

*Since row L179 (your answer 758). `%1$@` and `%2$@` are the first year and the last.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 449–450 | key: semanticMap.plate.slice.height.dates %@ %@ -->

Up and down is each document’s date, from %1$@ to %2$@, with later dates higher.

<!-- END SOURCE: semanticMap.plate.slice.height.dates %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 452–453 | key: semanticMap.plate.slice.spans -->

A document dated to a span sits at the middle of its span.

<!-- END SOURCE: semanticMap.plate.slice.spans -->

---

#### The strip at the foot of a slice

*After the sentences above, where the figure shows the strip; in the figure’s method; in what VoiceOver says; and under a slice on an iPhone. `%@` is what the strip holds, in Timeline’s words, which are also the strip’s own label: “455 dated before 1860”.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceStrip(_:locale:) | lines: 388–389 | key: semanticMap.plate.slice.strip %@ -->

The strip at the bottom holds the %@.

<!-- END SOURCE: semanticMap.plate.slice.strip %@ -->

*And over a strip that holds a single document. No document in the app’s data has no date; the second is for a map whose data does. `%@` is the year the axis begins.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceStrip(_:locale:) | lines: 381–386 | keys: semanticMap.plate.slice.strip.early.one %@, semanticMap.plate.slice.strip.undated.one -->

**One, before the axis:** The strip at the bottom holds the one dated before %@.

**One, with no date:** The strip at the bottom holds the one with no date.

<!-- END SOURCE: semanticMap.plate.slice.strip.early.one/.undated.one -->

---

#### How far to trust it, by the documents’ dates

*A date isn’t approximate, so the sentence speaks of left to right alone. Under a slice on screen as well.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.sliceApproximate(_:) | lines: 360–361 | key: semanticMap.plate.slice.approximate.dates -->

That distance is approximate, so a small gap means little.

<!-- END SOURCE: semanticMap.plate.slice.approximate.dates -->

---

#### Up and down

*Since row L179 only where the app can't read the documents' dates.*

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 461–462 | key: semanticMap.plate.slice.height -->

Up and down is the middle year its volume covers, with later years higher, not its own date.

<!-- END SOURCE: semanticMap.plate.slice.height -->

---

#### How far to trust it

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 363–364 | key: semanticMap.plate.slice.approximate -->

Positions are approximate, so a small gap means little. *(Under a slice on screen as well, since L176. Since row L179 only where the app can't read the documents' dates.)*

<!-- END SOURCE: semanticMap.plate.slice.approximate -->

---

#### Who measured it

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 466–467 | key: semanticMap.plate.slice.measured -->

An AI model measured each document’s meaning, and FRUS Explorer placed the documents by it.

<!-- END SOURCE: semanticMap.plate.slice.measured -->

---

#### The colors, under the regions' lens

<!-- SOURCE: FRUSCoreKit/Semantic/SemanticMapExport.swift | SemanticMapExport.slicePlate | lines: 469–470 | key: semanticMap.plate.slice.colors -->

The colors show the semantic map’s regions: similarity clusters that an AI model and a clustering algorithm measured. *(Said only when the figure is colored by region; under another lens the facts line names the colors.)*

<!-- END SOURCE: semanticMap.plate.slice.colors -->

---

#### Artifact: drawn from the bundled source-provenance…

> ⚠️ **RETIRED — editing this block has no effect.** L118 (your answer 261) dropped this line: the corpus line now
> names the file's day (§10.2, `series.export.caveat.corpus.sourceNotes.one` and `.many`), so it is said once.
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift | SeriesAnalyticsExport.provenance | key: series.export.caveat.artifact %@ -->

Artifact: drawn from the bundled source-provenance aggregate generated %@. Every figure on this surface reads that one file; a plate from a different generation is a different figure.

<!-- END SOURCE: series.export.caveat.artifact %@ -->

### 18.10 Reading — the document, its rail, Related, Chronology, cross-references and citations

*Text a reader meets while reading: the missing-volume state, the rail's subject and summary notes, the Related list's pool and off-device captions, the Chronology's footers and its overflow chip's VoiceOver label, the cross-reference graph's banners and help, citation lookup, the notice for a link that only works inside a document, and the line a volume's page in Browse shows when a page link opened it.*

#### This is a “%@” link from inside a FRUS document. It works…
<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | FRUSExplorerApp.handleDeepLink | lines: 3941–3942| key: deepLink.inAppOnly %@ -->

This is a “%@” link from inside a FRUS document. It works while reading that document in the app, not on its own.

<!-- END SOURCE: deepLink.inAppOnly %@ -->

#### Alert message — The linked document is in %@, which isn’t downloaded yet.… (macOS)
<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentView.body | lines: 461–462 | key: document.crossref.download.message.mac %@ | shared: macOS (a key of its own since #1483; the iPhone and iPad text is document.crossref.download.message %@, later in §18.10) -->

The linked document is in %@, which isn’t downloaded yet. Download the volume to open the document.

<!-- END SOURCE: document.crossref.download.message.mac %@ -->

*The Mac’s alert offers Download Volume and Cancel only, so its message does not mention the connections view the iPhone and iPad alert offers.*

#### Apple Intelligence is not available on this device, so new…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | SummaryBlockView.body | lines: 284–285 | key: summary.unavailable.explanation | shared: macOS only -->

Apple Intelligence is not available on this device, so new summaries cannot be generated. Summaries created on your other devices still appear here via iCloud.

<!-- END SOURCE: summary.unavailable.explanation -->

*L20 (#1920, HCD-5): the sentence above is now said only where the Mac cannot run Apple Intelligence. Turned off, or with its model not ready yet, the Mac says why (the blocks under "Apple Intelligence — why it cannot summarize", with the iPhone and iPad rail's), then the line below.*

#### Summaries created on your other devices still appear here…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | SummaryBlockView.body | lines: 288–289 | key: summary.unavailable.explanation.otherDevices | shared: macOS only -->

Summaries created on your other devices still appear here via iCloud.

<!-- END SOURCE: summary.unavailable.explanation.otherDevices -->

#### The Mac’s status bar during a batch run — how many are done, of how many

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.activeTask | lines: 567–568 | key: activetask.summarizing %@ %@ | shared: macOS only -->

Summarizing %1$@/%2$@

<!-- END SOURCE: activetask.summarizing %@ %@ -->

#### Tooltip — Choose citation style (history.state.gov, Chicago…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | CitationPopoverView.body | lines: 1291–1292 | key: citation.popover.stylePicker.help | shared: macOS only -->

Choose citation style (history.state.gov, Chicago, Turabian) for this view — change the default in Settings → Display

<!-- END SOURCE: citation.popover.stylePicker.help -->

#### Tooltip — Copy this citation as BibTeX or RIS, or save a .bib file.…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | CitationPopoverView.body | lines: 1407–1408 | key: citation.popover.copyAs.help | shared: macOS only -->

Copy this citation as BibTeX or RIS, or save a .bib file. Sharing and Zotero are on the document’s Share button.

<!-- END SOURCE: citation.popover.copyAs.help -->

#### Chronology — its count, for a range of more than 5,000 documents

*(L176, your answer 839. “6,938 documents. The chart shows them all, and the list the first 5,000. …”)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyCopy.swift | ChronologyCopy.summary(_:chartShowsAll:isCapped:locale:) | lines: 34–37 | keys: chronology.summary.chartFull.v2 %@ %@, chronology.summary.capped.v2 %@ %@ -->

**The chart counts them all:** %1$@. The chart shows them all, and the list the first %2$@. Choose fewer days to see the rest.

**It counts the list’s:** %1$@. The list shows the first %2$@. Choose fewer days to see the rest.

<!-- END SOURCE: chronology.summary.chartFull.v2 %@ %@/.v2 %@ %@ -->

#### Chronology — when the dates don’t load

*(L176, your answer 839. It was “Error,” with the system’s own message.)*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyCopy.swift | ChronologyCopy.failedDetail | lines: 50–56 | keys: chronology.error.title, chronology.error.detail -->

**Title:** These Dates Didn’t Load

**Under it:** The app couldn’t read these dates, because the search index didn’t answer. Close Chronology and open it again.

<!-- END SOURCE: chronology.error.title/.detail -->

#### Under Chronology’s list

*(L176, your answer 839.)*

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.listView | lines: 644–645 | key: chronology.undated.note -->

Documents with no date aren’t shown.

<!-- END SOURCE: chronology.undated.note -->

#### Empty state — Pick a start and end date, then tap Show to browse every…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says the list holds “every indexed document”, where “every corpus document” claimed the whole series. Kept
> so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.promptDetail | key: chronology.prompt.detail | shared: iOS only (the macOS wording is the next block) -->

Pick a start and end date, then tap Show to browse every corpus document from that period.

<!-- END SOURCE: chronology.prompt.detail -->

#### Empty state (macOS) — Pick a start and end date, then click Show to browse every…

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says the list holds “every indexed document”, where “every corpus document” claimed the whole series. Kept
> so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.promptDetail | key: chronology.prompt.detail.mac | shared: macOS only -->

*#1380: the Mac's own key, because the sentence names the Show button and the Mac reader clicks it. Two keys, because one key with two default values collides.*

Pick a start and end date, then click Show to browse every corpus document from that period.

<!-- END SOURCE: chronology.prompt.detail.mac -->

#### Empty state — Pick a start and end date, then tap Show to browse every indexed… (Copy-2a)
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.promptDetail | lines: 484–485 | key: chronology.prompt.detail.v2 | shared: iOS only (the macOS wording is the next block) -->

Pick a start and end date, then tap Show to browse every indexed document from that period.

<!-- END SOURCE: chronology.prompt.detail.v2 -->

#### Empty state (macOS) — Pick a start and end date, then click Show to browse every indexed… (Copy-2a)
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.promptDetail | lines: 481–482 | key: chronology.prompt.detail.mac.v2 | shared: macOS only -->

Pick a start and end date, then click Show to browse every indexed document from that period.

<!-- END SOURCE: chronology.prompt.detail.mac.v2 -->

#### Empty state — No indexed documents fall within this date range. Try…
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.contentArea | lines: 510–511 | key: chronology.empty.detail -->

No indexed documents fall within this date range. Try widening it or indexing more volumes.

<!-- END SOURCE: chronology.empty.detail -->

#### VoiceOver label — Document distribution over the selected dates, stacked by…
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.distributionChart | lines: 870–871 | key: chronology.chart.a11y -->

Document distribution over the selected dates, stacked by volume. Counts are listed in the legend and in each date section below.

<!-- END SOURCE: chronology.chart.a11y -->

#### Header — Spans more than a year

*#1422: the header of the section the chip below opens. It read “Spans this period”, but a row is listed because its dates overlap your range, so it can begin or end inside it; what every row here does is span more than a year, which is the rule that sorts it here. It now lives beside the chip’s sentences in `ChronologyGrouping.swift` (FRUSCoreKit, since FRUS Explorer Light’s S24b; `ChronologyViewModel.swift` before), so the two are worded together.*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | ChronologyGrouping.spanningSectionHeader | lines: 437–437 | key: chronology.spanning.header -->

Spans more than a year

<!-- END SOURCE: chronology.spanning.header -->

#### Footer — These documents (mostly editorial notes) cover a span of…
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.spanningSection | lines: 1072–1073 | key: chronology.spanning.footer -->

These documents (mostly editorial notes) cover a span of dates rather than a single day, so they’re listed here instead of on the timeline.

<!-- END SOURCE: chronology.spanning.footer -->

#### Chip — one document spans more than a year

*#1422: the chip counts documents, not editorial notes — 36 of the 7,137 rows wider than a year in a 553-volume index, in 8 volumes, are not editorial notes — and the footer above keeps “(mostly editorial notes)”.*

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | key: chronology.spanning.chip.one -->

1 document spans more than a year

<!-- END SOURCE: chronology.spanning.chip.one -->

#### Chip — several documents span more than a year

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | key: chronology.spanning.chip.many -->

%@ documents span more than a year

<!-- END SOURCE: chronology.spanning.chip.many -->

#### VoiceOver label — the chip, one document

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | key: chronology.spanning.chip.a11y.one -->

1 document spans more than a year. Toggle to show it.

<!-- END SOURCE: chronology.spanning.chip.a11y.one -->

#### VoiceOver label — the chip, several documents

<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | key: chronology.spanning.chip.a11y.many -->

%@ documents span more than a year. Toggle to show them.

<!-- END SOURCE: chronology.spanning.chip.a11y.many -->

#### Footer — These documents are dated to a span that starts before your…
<!-- SOURCE: FRUSExplorer/Chronology/ChronologyView.swift | ChronologyView.overflowSection | lines: 1140–1141 | key: chronology.overflow.footer -->

These documents are dated to a span that starts before your range or ends after it, so they’re listed here, not on the chart.

<!-- END SOURCE: chronology.overflow.footer -->

#### VoiceOver label — 1 document has dates that extend beyond…
<!-- The Chronology's "extend beyond this range" chip, read aloud (#1387). The label replaces both
     of the chip's lines, so it carries the breakdown the screen prints in parentheses:
     `%2$@` is the chip's non-zero parts joined by commas, each already singular or plural
     — "1 reaches past both ends", or "2 begin before, 24 reach past both ends" — the same words the
     screen shows between middle dots. This form is for ONE document, so keep it singular. -->
<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | ChronologyOverflowCounts.chipAccessibilityLabel | lines: 162–163 | key: chronology.overflow.chip.a11y.one -->

%1$@ document has dates that extend beyond this range: %2$@. Toggle to show it.

<!-- END SOURCE: chronology.overflow.chip.a11y.one -->

#### VoiceOver label — \(…) documents have dates that extend beyond…
<!-- The same label for two or more documents. `%1$@` is their number, grouped for the
     reader's region ("12,072"); `%2$@` is as above. -->
<!-- SOURCE: FRUSCoreKit/Chronology/ChronologyGrouping.swift | ChronologyOverflowCounts.chipAccessibilityLabel | lines: 164–165 | key: chronology.overflow.chip.a11y.many -->

%1$@ documents have dates that extend beyond this range: %2$@. Toggle to show them.

<!-- END SOURCE: chronology.overflow.chip.a11y.many -->

#### Footer — Paste a chapter’s footnotes. Numbered notes are split on…
<!-- SOURCE: FRUSExplorer/Citation/CitationLookupView.swift | CitationLookupView.inputSection | lines: 238–239 | key: citation.batch.footer -->

Paste a chapter’s footnotes. Numbered notes are split on their numbers, and a note wrapped across lines is rejoined; an unnumbered list is one citation per line.

<!-- END SOURCE: citation.batch.footer -->

#### Empty state — No FRUS documents matched the provided citation. Check the…
<!-- SOURCE: FRUSExplorer/Citation/CitationLookupView.swift | CitationLookupView.resultsSection | lines: 422–423 | key: citation.noMatch.detail -->

No FRUS documents matched the provided citation. Check the subseries and volume, then try again.

<!-- END SOURCE: citation.noMatch.detail -->

#### This result comes from a volume the citation does not…
<!-- The note under a Citation Lookup result whose volume does not carry a field the citation
     names (#1474) — usually because no volume had the cited subseries, volume or part and the lookup
     looked past it. The result's label reads "Best guess — this volume does not match the cited
     volume XX" (or subseries, or part). It appears under a document found that way and under a
     volume offered for download. Other lines may follow it, one to a line (corrected in review
     round 2, which found this note naming only two): the note about a cited page the document is
     not on, when that is wrong too (the "The citation’s page is not one…" block below); and how the
     result was found, when it was more than a hit on the cited number — the page-match label
     ("Matched by page number — …") or the label "Match — document number assigned digitally". (A
     nearest-document note, "Document 500 was not found…", was listed here until #1504 deleted it
     with the strategy that wrote it, which never ran.) Since #1503, one of several documents
     a page-only citation names carries two lines after it: its label ("Possible match — one of 2
     documents that begin on page 48") and the "A page alone cannot say…" note (the block after
     "The citation’s page is not one…"). A document found through the text
     beside a history.state.gov link carries the next block's note instead of this one. Until #1507
     a footnote that opens with its date and gives its volume's years without naming the series —
     "Memorandum, May 5, 1962, 1961–1963, vol. V, doc. 84" — was read as the subseries 1962 and drew
     this note under Volume V, though the citation names Volume V; it now reads 1961–1963. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.unmetFieldsNote | lines: 1420–1421 | key: citation.match.unmetFieldsNote -->

This result comes from a volume the citation does not name, so it may not be the document cited. Check the citation before relying on it.

<!-- END SOURCE: citation.match.unmetFieldsNote -->

#### The link names this volume, but the citation’s text names a…
<!-- The note under a Citation Lookup best guess found through the text beside a history.state.gov
     link (#1474 review round 2): the link names a volume, or a chapter of it, the text beside it
     gives the document number or page, and that text also names a different volume, subseries or
     part — "FRUS, 1961–1963, vol. XIV, doc. 84, https://history.state.gov/historicaldocuments/
     frus1961-63v05". The result is Volume V's document 84, labelled "Best guess — this volume does
     not match the cited volume XIV". It replaces the previous block's note, whose "a volume the
     citation does not name" is untrue here: the link names it. The text's subseries is the year
     that follows "FRUS" or "Foreign Relations" — until review round 3 it was the first year in the
     text, so a footnote opening with the document's date ("Memorandum of Conversation, Moscow, May
     5, 1962, FRUS, 1961–1963, vol. V, doc. 84, https://…/frus1961-63v05") drew this note, and "the
     cited subseries 1962", when its text named Volume V's own subseries. A text that names the
     series nowhere — the link is its only "frus" — or names it with no year after it still reads
     its first year, the date the note opens with; since review round 5 that year is not checked
     and never draws this note, so "National Intelligence Estimate, December 1, 1960, vol. V, doc.
     1, https://…/frus1961-63v05" is an exact match. A year after the series' name is checked, and
     draws it when the linked volume does not carry it: "FRUS, 1961–1963, vol. XXIII, doc. 5,
     https://…/frus1964-68v23" does, though that Congo volume's title prints 1960–1968, and so does
     "FRUS, 1964–1968, vol. V, doc. 84" beside a link to Volume V. Since #1507, when no year follows
     the series' name with no other number between — the text names no series, or names it before
     another number — the first range it gives is checked too: "1964–68, vol. V, doc. 84,
     https://…/frus1961-63v05" draws this note. A single year read that way is a date and is not:
     "FRUS, vol. V, doc. 84, Memorandum, May 5, 1962" and "Senate Committee on Foreign Relations,
     May 5, 1962, vol. V, doc. 84" beside the Volume V link drew it until then, and no longer do. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.linkProseNote | lines: 1433–1434 | key: citation.match.linkProseNote -->

The link names this volume, but the citation’s text names a different one, and this document was found by the text’s document number or page — so it may not be the document cited. Check the citation before relying on it.

<!-- END SOURCE: citation.match.linkProseNote -->

#### Best guess — this volume does not match the cited \(…)
<!-- The explanation after "Best guess — " on a Citation Lookup result whose volume does not carry
     a field the citation names (#1474; reworded in review round 1 from "no volume matches the cited
     …", which is untrue when a long title fragment moves the lookup out of a subseries other volumes
     carry). `\(fields)` is the fields it misses, each as "subseries 1999-00", "volume XX" or
     "part 2", joined as a list: "volume XX and part 2". It may be followed by "and page 50 is
     outside the pages this document may be printed on …" (the next two blocks). Keep it
     lower-case: it continues the label. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.unmetFields | lines: 1414–1415 | key: citation.match.unmetFields -->

this volume does not match the cited \(fields)

<!-- END SOURCE: citation.match.unmetFields -->

#### Best guess — page \(…) is outside the pages this document may be printed on (\(…)–\(…))
<!-- The explanation after "Best guess — " on a Citation Lookup document found by its number when
     the page the citation also names is not one it may be printed on (#1474 review round 1;
     reworded in review round 2 from "page 50 is outside this document (pages 200–203)", whose
     numbers were the document's page breaks and so left out the page before the first, which the
     check accepts — and read "pages 200–200" for a document with one break). `\(page)` is the
     cited page; `\(first)`–`\(last)` are exactly the pages the check accepts: since #1503, from
     the page the document begins on to its last page break, which for a short document with no
     break of its own is the one page it begins on. Until #1503 the index kept no record of that
     page, and the range ran from the page before the document's first break — as it still does
     for the few documents the index records no start for, but never from page 0: a document whose
     first page break is page 1 shows "(1–2)", where it showed "(0–2)" until review round 3 — and
     for a short document with none, over the pages between the breaks on either side of it. When
     the range is one page, the next block is shown instead. Keep it lower-case: it continues the
     label, and may follow the previous block after "and". -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.pageOutside | lines: 1468–1469 | key: citation.match.pageOutside -->

page \(page) is outside the pages this document may be printed on (\(first)–\(last))

<!-- END SOURCE: citation.match.pageOutside -->

#### Best guess — page \(…) is not the page this document is printed on (\(…))
<!-- The previous block's one-page form (#1474 review round 2): a short document with no page break
     of its own is printed on one page, `\(first)` — since #1503 always the page it begins on, until
     then only when the breaks on either side of it were one page apart — so "vol. V, doc. 17, p.
     500" reads "page 500 is not the page this document is printed on (40)". Since review round 3's
     page-1 floor it is also the form for a document the index records no start for whose only
     arabic page break of its own is page 1, which reads "(1)" (corrected in review round 4, which
     found this note naming only the first case). Keep it lower-case: it continues the label. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.pageOutside | lines: 1465–1466 | key: citation.match.pageOutsideOnePage -->

page \(page) is not the page this document is printed on (\(first))

<!-- END SOURCE: citation.match.pageOutsideOnePage -->

#### The citation’s page is not one this document is printed on…
<!-- The note under that best guess (#1474 review round 1). The document on the cited page, when
     there is one, is listed after it as a second result — since #1503 the document that begins on
     that page, or every one of them when several do, each carrying the next block's note. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.pageOutsideNote | lines: 1474–1475 | key: citation.match.pageOutsideNote -->

The citation’s page is not one this document is printed on, so its document number or its page may be wrong. Check the citation before relying on it.

<!-- END SOURCE: citation.match.pageOutsideNote -->

#### Best guess — this volume prints no document \(…)
<!-- The explanation after "Best guess — " on a Citation Lookup document found by the number of a
     citation whose letter the volume does not print (#1977, the owner's choice of 2026-11-26):
     "FRUS, 1898, Document 1190c" finds the 1898 volume's Document 1190, labelled "Best guess — this
     volume prints no document 1190c". `\(number)` is the cited number as the lookup read it. A
     number the volume prints with its letter — 1190b, or 550A typed as 550a — finds its own
     document and never shows this. Nor does a microfiche supplement's prefixed number (GT–6) or an
     appendix's letter (C), which a volume that does not print them answers with nothing, nor a
     history.state.gov link, whose volume answers alone. It may follow the explanation "this
     volume does not match the cited …" and come before "page … is outside the pages …", the three
     joined as a list. Keep it lower-case: it continues the label. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.numberNotPrinted | lines: 1442–1443 | key: citation.match.numberNotPrinted -->

this volume prints no document \(number)

<!-- END SOURCE: citation.match.numberNotPrinted -->

#### This volume prints no document with the citation’s number and letter…
<!-- The note under that best guess (#1977). In a volume before 1955 the line "Match — document
     number assigned digitally" follows it, as it follows every best guess found by number there. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.numberNotPrintedNote | lines: 1448–1449 | key: citation.match.numberNotPrintedNote -->

This volume prints no document with the citation’s number and letter, so this is the document with that number alone, which may not be the one cited. Check the citation before relying on it.

<!-- END SOURCE: citation.match.numberNotPrintedNote -->

#### A page alone cannot say which of the documents printed on it…
<!-- The note under each result of a citation that names a page but no document when that page
     names several documents (#1503): several begin on it — short documents often share a page — or,
     none beginning there, several are printed on it (a page whose breaks run out of order). Each
     result's label reads "Possible match — one of 2 documents that begin on page 48" (or "… printed
     on page 269"); up to ten are listed, and the count is every one. None is treated as a match:
     Batch counts the note as ambiguous, and a collection's Add Documents never adds it as
     resolved. In the E-volumes that number their pages afresh in every document the next block is
     shown instead (#1503 review round 1). -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.sharedPageNote | lines: 1364–1365 | key: citation.match.sharedPageNote -->

A page alone cannot say which of the documents printed on it the citation means. Add the document number to the citation, or compare these documents with the citation.

<!-- END SOURCE: citation.match.sharedPageNote -->

#### This volume numbers its pages afresh in every document…
<!-- The note under each result of a citation that names a page but no document in a volume that
     numbers its pages afresh in every document — fourteen of the E-volumes and 1981–1988 Volume
     XVI — where a page number alone names no document (#1503 review round 1). Every document with
     a page of that number is listed, up to ten, each labelled "Possible match — one of 12
     documents printed on page 2", or, when one document alone has such a page, "Possible match —
     page 57 is printed only in this document"; even that one is not treated as a match. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.perDocumentPageNote | lines: 1380–1381 | key: citation.match.perDocumentPageNote -->

This volume numbers its pages afresh in every document, so a page number alone does not say which document the citation means. Add the document number to the citation.

<!-- END SOURCE: citation.match.perDocumentPageNote -->

#### Volume identified — no document the citation names was found in it
<!-- The label on the one result a history.state.gov link gives when its volume is downloaded but
     nothing it names is found in it (#1474 review round 1): a link to the whole volume or to a
     chapter, with no document number or page beside it that the volume holds, or a link to a
     document id the volume's index lacks. The result shows the volume's title and has no button.
     Since #1522 it is shown only when the volume's index can say what the volume holds; a volume
     downloaded and not yet indexed, or whose indexing is running or was cut short, shows the next
     block's label instead — except for a link to the whole volume with no document or page beside
     it, which names nothing an index could find and shows this label either way (#1522 review
     round 1). -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.linkVolumeOnly | lines: 1482–1483 | key: citation.match.linkVolumeOnly -->

Volume identified — no document the citation names was found in it

<!-- END SOURCE: citation.match.linkVolumeOnly -->

#### Volume identified — downloaded but not yet indexed; look it up again once it is
<!-- The label on the one result a volume gives when it is downloaded, the citation names a
     document or a page in it, nothing it names was found there, and its index cannot yet say what
     it holds (#1522): the volume is waiting to be indexed after its download, Settings' Rebuild
     Index has not reached it yet, or its indexing is running or was cut short. Until #1522 a
     history.state.gov link to such a volume read "Volume identified — no document the citation
     names was found in it" (the block above), and a citation of it found nothing at all — "No
     Matches Found", and "No match" in Batch — though the document may well be in it. It is not
     shown where indexing could not change the answer (#1522 review round 1): a citation naming
     only the volume, a link to the whole volume with no document or page beside it, and a citation
     naming only a page of one of the microfiche supplements, whose pages are never looked up, read
     as they would in an indexed volume. (A document numbered past the volume's last was to show the
     nearest document instead, "Possible match — document … not found; nearest is document …"; that
     strategy never ran, and #1504 deleted it.) It is shown in Citation Lookup (in Batch it is the row's caption),
     and in a collection's Add Documents as the reason a line stays unresolved; a link to a numbered
     document in such a volume is added instead, by the id the link names, and resolves once the
     volume is indexed. On a best guess the label reads "Best guess — …" and this line follows the
     best guess's note in Citation Lookup; Add Documents gives only the best guess's label as the
     reason (review round 1 corrected this note, which said it gave this line). The result shows the
     volume's title and has no button. It says "not yet indexed" rather than "being indexed"
     because a volume whose indexing was cut short is not being indexed until it is indexed again. -->
<!-- SOURCE: FRUSCoreKit/Citation/CitationMatchingEngine.swift | ConfidenceLabels.notYetIndexed | lines: 1497–1498 | key: citation.match.notYetIndexed -->

Volume identified — downloaded but not yet indexed; look it up again once it is

<!-- END SOURCE: citation.match.notYetIndexed -->

#### Tooltip — Find other FRUS documents drawn from the same archival…
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.nodeContextMenuItems | lines: 1201–1202 | key: graph.contextMenu.archivalNeighbors.help -->

Find other FRUS documents drawn from the same archival source — lot file, central file, collection, or library

<!-- END SOURCE: graph.contextMenu.archivalNeighbors.help -->

#### Tooltip — Timeline places each document at its date. Network places documents…
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.filterToolbar | lines: 2180–2181 | key: graph.layout.help -->

Timeline places each document at its date. Network places documents by their connections. Timeline is dimmed when too few documents have dates.

<!-- END SOURCE: graph.layout.help -->

#### Beside Depth, when the graph opens at two hops by itself

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.filterToolbar | lines: 2234–2235 | key: graph.autoExpanded.note | shared: iOS+macOS (single edit point) -->

Few direct references, so this shows 2 hops

<!-- END SOURCE: graph.autoExpanded.note -->

#### %1$lld documents in %2$lld volumes you have not downloaded…

> ⚠️ **RETIRED — editing this block has no effect.** L94 (A5 of the Mac sitting of 2026-12-03) replaced it with
> the three blocks after it, which say the counts in the singular where this read "1 documents in 1 volumes".
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedBanner | key: graph.banner.undownloaded.v2 %lld %lld -->

%1$lld documents in %2$lld volumes you have not downloaded also cite this one. They are shown without titles until you download them.

<!-- END SOURCE: graph.banner.undownloaded.v2 %lld %lld -->

#### 1 document in a volume you have not downloaded also cites this one… (L94)
<!-- L94, new: the banner's form for one document, which a volume not on this device holds. The app ships no localization, so each count has a sentence of its own. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1744–1745 | key: graph.banner.undownloaded.oneVolume.one %@ -->

%@ document in a volume you have not downloaded also cites this one. It is shown without its title until you download the volume. *(%@ is 1.)*

<!-- END SOURCE: graph.banner.undownloaded.oneVolume.one %@ -->

#### %@ documents in a volume you have not downloaded also cite this one… (L94)
<!-- L94, new: several documents, all in one volume not on this device. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1746–1747 | key: graph.banner.undownloaded.oneVolume.many %@ -->

%@ documents in a volume you have not downloaded also cite this one. They are shown without titles until you download the volume.

<!-- END SOURCE: graph.banner.undownloaded.oneVolume.many %@ -->

#### %1$@ documents in %2$@ volumes you have not downloaded also cite this one… (L94)
<!-- L94: the retired block's words, its counts grouped (1,204, not 1204). Two volumes or more always hold two documents or more, so it has one form. -->
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | CrossReferenceGraphView.undownloadedCitingSentence(documentCount:volumeCount:locale:) | lines: 1751–1752 | key: graph.banner.undownloaded.volumes %@ %@ -->

%1$@ documents in %2$@ volumes you have not downloaded also cite this one. They are shown without titles until you download them.

<!-- END SOURCE: graph.banner.undownloaded.volumes %@ %@ -->

#### Footer — The volumes this one cites, and the volumes you’ve indexed…
<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 391–392 | key: xref.picker.volumeGraph.footer | shared: macOS only -->

The volumes this one cites, and the volumes you’ve indexed that cite it.

<!-- END SOURCE: xref.picker.volumeGraph.footer -->

#### The same, to VoiceOver on Volume Connections

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 383–384 | key: xref.picker.volumeGraph.hint | shared: macOS -->

The volumes this one cites, and the volumes you’ve indexed that cite it.

<!-- END SOURCE: xref.picker.volumeGraph.hint -->

#### The same, when the pointer rests on it

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 387–388 | key: xref.picker.volumeGraph.help | shared: macOS -->

The volumes this one cites, and the volumes you’ve indexed that cite it.

<!-- END SOURCE: xref.picker.volumeGraph.help -->

#### Footer — Browse Documents

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 421–422 | key: xref.picker.browseDocuments.footer | shared: macOS -->

Choose a document to see what it cites and what cites it.

<!-- END SOURCE: xref.picker.browseDocuments.footer -->

#### The same, to VoiceOver on Browse Documents

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 413–414 | key: xref.picker.browseDocuments.hint | shared: macOS -->

Choose a document to see what it cites and what cites it.

<!-- END SOURCE: xref.picker.browseDocuments.hint -->

#### The same, when the pointer rests on it

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.modeChoiceView | lines: 417–418 | key: xref.picker.browseDocuments.help | shared: macOS -->

Choose a document to see what it cites and what cites it.

<!-- END SOURCE: xref.picker.browseDocuments.help -->

#### Tooltip — View cross-volume reference counts for this volume — click…
<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionGraphView.nodeHitAreas | lines: 934–935 | key: volumeGraph.node.help -->

View cross-volume reference counts for this volume — click for details and to explore its connections

<!-- END SOURCE: volumeGraph.node.help -->

#### A volume’s graph with nothing in it

**Under “No Cross-Volume References”. The app finds what cites this volume by reading the volumes on the device (row L176, the owner’s answer 838).**

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionGraphView.body | lines: 694–695 | key: volumeGraph.empty.detail | shared: iOS+macOS (single edit point) -->

This volume cites no other volume, and no volume you’ve indexed cites it.

<!-- END SOURCE: volumeGraph.empty.detail -->

#### A volume’s graph — a volume that the catalog doesn’t list

*In the card, in the place of the volume’s title. Its name is over it, read from its file’s: “FRUS, 1981–1988, vol. XII” (row L190, #2439, your answer 1006).*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionPanel.notListed | lines: 1137–1138 | key: volumeGraph.panel.notListed | shared: iOS+macOS (single edit point) -->

The app’s catalog doesn’t list this volume, so you can’t download it here.

<!-- END SOURCE: volumeGraph.panel.notListed -->

#### A volume’s graph — the key: blue

*The key is a strip under the graph (row L190, #2438, your answer 1005).*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1219–1219 | key: volumeGraph.key.cites | shared: iOS+macOS (single edit point) -->

Cites this volume

<!-- END SOURCE: volumeGraph.key.cites -->

#### The same — orange

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1222–1222 | key: volumeGraph.key.citedBy | shared: iOS+macOS (single edit point) -->

Cited by this volume

<!-- END SOURCE: volumeGraph.key.citedBy -->

#### The same — half blue, half orange

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1224–1224 | key: volumeGraph.key.both | shared: iOS+macOS (single edit point) -->

Both

<!-- END SOURCE: volumeGraph.key.both -->

#### The same — the lines, where there’s room to say it

*On the Mac and an iPad.*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1174–1174 | key: volumeGraph.key.thicker | shared: iOS+macOS (single edit point) -->

Thicker line = more references

<!-- END SOURCE: volumeGraph.key.thicker -->

#### The same — blue, at the largest text sizes

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1218–1218 | key: volumeGraph.key.cites.short | shared: iOS+macOS (single edit point) -->

Cites

<!-- END SOURCE: volumeGraph.key.cites.short -->

#### The same — orange, at the largest text sizes

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionKey | lines: 1221–1221 | key: volumeGraph.key.citedBy.short | shared: iOS+macOS (single edit point) -->

Cited by

<!-- END SOURCE: volumeGraph.key.citedBy.short -->

#### A volume’s graph — what VoiceOver says of a volume that cites it and is cited by it

*Row L190, #2438, your answer 1007. Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionGraphViewModel.spokenLabel(for:locale:) | lines: 248–249 | keys: volumeGraph.a11y.both.one, volumeGraph.a11y.both.many | shared: iOS+macOS (single edit point) -->

**One:** %2$@. %1$@ reference to this volume, %3$@ from it.

**More:** %2$@. %1$@ references to this volume, %3$@ from it. *(“FRUS, 1961–1963, vol. V. 70 references to this volume, 13 from it.”)*

<!-- END SOURCE: volumeGraph.a11y.both.one/.many -->

#### The same — of one that only cites it

*Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionGraphViewModel.spokenLabel(for:locale:) | lines: 255–256 | keys: volumeGraph.a11y.to.one, volumeGraph.a11y.to.many | shared: iOS+macOS (single edit point) -->

**One:** %2$@. %1$@ reference to this volume.

**More:** %2$@. %1$@ references to this volume. *(“FRUS, 1945, vol. VI. 15 references to this volume.”)*

<!-- END SOURCE: volumeGraph.a11y.to.one/.many -->

#### The same — of one that it only cites

*Interpolated at runtime. Keep every `%@` and `%1$@` exactly as written.*

<!-- SOURCE: FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift | VolumeConnectionGraphViewModel.spokenLabel(for:locale:) | lines: 260–261 | keys: volumeGraph.a11y.from.one, volumeGraph.a11y.from.many | shared: iOS+macOS (single edit point) -->

**One:** %2$@. %1$@ reference from this volume.

**More:** %2$@. %1$@ references from this volume. *(“FRUS, 1906, pt. II. 14 references from this volume.”)*

<!-- END SOURCE: volumeGraph.a11y.from.one/.many -->

#### Empty state — This document is in \(…), which isn’t on this device.…
<!-- SOURCE: FRUSCoreKit/DocumentView/ReaderCopy.swift | ReaderCopy.volumeMissingDetail(volume:) | lines: 46–47 | key: document.volumeMissing.detail | shared: iOS only -->

*`\(volume)` is the volume's short citation, such as “FRUS, 1961–1963, vol. XIV” (row 1.1's copy pass, the owner's answer 413). A volume the app's catalogue doesn't list has the sentence in the next block instead (L173).*

This document is in \(volume), which isn’t on this device. Download the volume in Browse to read it.

<!-- END SOURCE: document.volumeMissing.detail -->

#### Empty state — The app can’t download this document’s volume… (L173)
<!-- L173, new: under the title Volume Not Downloaded, in place of the sentence above, or the Mac's *Document Not Found*, for a volume the app's catalogue doesn't list. Most often the reader added it from their own file and has since removed it. No button goes with it (the owner's answer 747, 2026-12-22). Until L173 the iPhone and iPad sent the reader to Browse, which doesn't list the volume, and the Mac said that its copy has no such document, when it had no copy. -->
<!-- SOURCE: FRUSCoreKit/DocumentView/ReaderCopy.swift | ReaderCopy.volumeNotListedDetail | lines: 56–57 | key: document.volumeMissing.notListed | shared: iOS+macOS -->

The app can’t download this document’s volume, because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.

<!-- END SOURCE: document.volumeMissing.notListed -->

#### Empty state — Not in Your Copy (L133)
<!-- L133, new: the reader's title for a document the copy of its volume on this device doesn't hold, where that copy isn't the catalogue's file. Most often the Office published the document after the volume was downloaded, and Series Maps, a shared link, a cross-reference or Continue reading from another device still reaches it. Until L133 the reader said “Failed to Load” and “Document 'd460' was not found in the volume.” -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.olderTitle | lines: 402–402 | key: document.notInCopy.title | shared: iOS+macOS -->

Not in Your Copy

<!-- END SOURCE: document.notInCopy.title -->

#### Empty state — The Office of the Historian published this document after you downloaded… (L133)
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.olderDetail(volume:) | lines: 410–411 | key: document.notInCopy.detail | shared: iOS+macOS -->

*`\(volume)` is the volume's short citation, such as “FRUS, 1981–1988, vol. XVI”. The button under it reads the next block.*

The Office of the Historian published this document after you downloaded \(volume). Update the volume to read the document.

<!-- END SOURCE: document.notInCopy.detail -->

#### Button — Update Volume, and the line while it runs (L133)
<!-- The button downloads the volume's newest file, as Update in Settings does; while it runs the reader shows the second line, and when it ends it opens the document from the new copy. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.update | lines: 416–416 | key: document.notInCopy.update | shared: iOS+macOS -->

Update Volume

<!-- END SOURCE: document.notInCopy.update -->

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.updating | lines: 421–421 | key: document.notInCopy.updating | shared: iOS+macOS -->

Updating the volume…

<!-- END SOURCE: document.notInCopy.updating -->

#### Empty state — Document Not Found (L133)
<!-- L133, new: the title where the copy on this device is the catalogue's file, or the catalogue doesn't list the volume, and the copy has no such document: a link to a number the volume doesn't have, for one. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.notFoundTitle | lines: 426–426 | key: document.notFound.title | shared: iOS+macOS -->

Document Not Found

<!-- END SOURCE: document.notFound.title -->

#### Empty state — The copy of … on this device has no document… (L133)
<!-- The reader joins one of these two sentences to the third, with a space. `\(number)` is the document's number, “460” for d460; a document with no number takes the second sentence. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.notFoundDetail(volume:documentId:) | lines: 439–440 | key: document.notFound.detail.number | shared: iOS+macOS -->

The copy of \(volume) on this device has no document \(number).

<!-- END SOURCE: document.notFound.detail.number -->

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.notFoundDetail(volume:documentId:) | lines: 442–443 | key: document.notFound.detail | shared: iOS+macOS -->

The copy of \(volume) on this device doesn’t have this document.

<!-- END SOURCE: document.notFound.detail -->

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentNotInCopyView.swift | DocumentNotInCopyCopy.notFoundDetail(volume:documentId:) | lines: 445–446 | key: document.notFound.corrections | shared: iOS+macOS -->

You can look for a newer copy of the volume with Check for Corrections, in Settings → Volumes & Storage.

<!-- END SOURCE: document.notFound.corrections -->

#### The error's own sentence — This document isn’t in the copy of its volume on this device. (L133)
<!-- L133: the description the reader's load error carries, where a screen shows the error itself rather than the two states above. Until L133 it was “Document 'd460' was not found in the volume.”, not localized. -->
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentViewModel.swift | DocumentLoadError.errorDescription | lines: 1051–1052 | key: document.error.notFound | shared: iOS+macOS -->

This document isn’t in the copy of its volume on this device.

<!-- END SOURCE: document.error.notFound -->

#### Alert message — The linked document is in %@, which isn’t downloaded yet.… (iOS)
<!-- SOURCE: FRUSCoreKit/DocumentView/ReaderCopy.swift | ReaderCopy.crossReferenceDownloadMessage(volume:) | lines: 64–65 | key: document.crossref.download.message %@ | shared: iOS (the Mac’s text is document.crossref.download.message.mac %@, a key of its own since #1483, earlier in §18.10) -->

The linked document is in %@, which isn’t downloaded yet. Download the volume to open the document, or view how the two documents connect.

<!-- END SOURCE: document.crossref.download.message %@ -->

*The iPhone and iPad alert has a View Connections button beside Download Volume, which the last clause names.*

#### Alert message — The app can’t download the linked document’s volume… (L173)
<!-- L173, new: the message of the same alert, on iPhone, iPad and the Mac, for a volume the app's catalogue doesn't list. The alert keeps its title, Volume Not Downloaded, and offers View Connections and Cancel on iPhone and iPad, and OK on the Mac. Until L173 it was the message above, and its Download Volume button did nothing. -->
<!-- SOURCE: FRUSCoreKit/DocumentView/ReaderCopy.swift | ReaderCopy.crossReferenceNotListedMessage(volume:) | lines: 75–76 | key: document.crossref.notListed.message | shared: iOS+macOS -->

*`\(volume)` is the volume's identifier, such as “frus1961-63v99”: a volume the catalogue doesn't list has no title there.*

The app can’t download the linked document’s volume, \(volume), because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.

<!-- END SOURCE: document.crossref.notListed.message -->

#### Browse — You followed a link to page %lld of this volume, which isn’t downloaded.
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 482–483 | key: browser.volume.followedPage %lld | shared: iOS and macOS (one text, under the not-downloaded heading of a volume's page in Browse on iPhone and iPad and in the Corpus Browser on the Mac) -->

You followed a link to page %lld of this volume, which isn’t downloaded.

<!-- END SOURCE: browser.volume.followedPage %lld -->

*Shown when a link to a printed page of a volume that is not on the device opened the volume's page instead of a document (#1766): the app's map of the series does not list that page — mostly the first page of a compilation cited with "ff.", or one end of a range of pages running across several documents. Where the map lists the page, the link offers the download as a link to a document does, with the alert above. On iPhone and iPad the section this line sits in leads the volume's page on such a visit. `%lld` is the page number as the volume prints it.*

#### Browse — You followed a link to page %@ of this volume. No document or section that the app can open…
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 486–487 | key: browser.volume.followedPage.unopened %@ | shared: iOS and macOS (one text, above the contents of a downloaded volume's page in Browse on iPhone and iPad and in the Corpus Browser on the Mac) -->

You followed a link to page %@ of this volume. No document or section that the app can open is printed on that page, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unopened %@ -->

*Shown when a link to a printed page of a volume that is on the device opened the volume's page, because nothing in the volume that the app can open is printed on that page (#2075, index version 77): a page the volume does not print, or a blank page between its parts. Until version 1.1's second index such a link did nothing. A page that a document or a section is printed on opens it instead. `%@` is the page as the link names it, in Roman numerals for a page of the front matter (`XIV`). The line must not say the volume is not downloaded: it is.*

#### Browse — You followed a link to a page of this volume. No document or section that the app can open…
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 490–491 | key: browser.volume.followedPage.unopened.noPage | shared: iOS and macOS (one text, where the one above shows) -->

You followed a link to a page of this volume. No document or section that the app can open is printed on that page, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unopened.noPage -->

*The same line for a link that names its page by the page's own identifier rather than by a number, which only a plate does (a chart, a map, a photograph): shown when the volume prints no such page (#2075).*

#### Browse — You followed a link to page %@ of this volume. The app couldn’t read what’s on that page…
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 493–494 | key: browser.volume.followedPage.unread %@ | shared: iOS and macOS (one text, where the ones above show) -->

You followed a link to page %@ of this volume. The app couldn’t read what’s on that page from this device’s index, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unread %@ -->

*Added by row L210 (your answer 1069). Shown where the line before last would be, when the app couldn’t read its index to find what is printed on the page. That line says that nothing the app can open is there, which nobody knows here.*

#### Browse — You followed a link to a page of this volume. The app couldn’t read what’s on that page…
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.notice | lines: 497–498 | key: browser.volume.followedPage.unread.noPage | shared: iOS and macOS (one text, where the ones above show) -->

You followed a link to a page of this volume. The app couldn’t read what’s on that page from this device’s index, so the volume’s contents are shown instead.

<!-- END SOURCE: browser.volume.followedPage.unread.noPage -->

*The same line for a link that names its page by the page’s own identifier.*

#### Browse — Open Page %@ on history.state.gov
<!-- SOURCE: FRUSExplorer/TEI/FRUSURLSchemeHandler.swift | FollowedPageLink.printedPageTitle | lines: 461–462 | key: browser.volume.followedPage.printed %@ | shared: iOS and macOS (one text, under either of the two lines above: a button in Browse on iPhone and iPad, and a link in the Corpus Browser on the Mac) -->

Open Page %@ on history.state.gov

<!-- END SOURCE: browser.volume.followedPage.printed %@ -->

*A button under the line that says why a page link opened the volume's page (#2107), drawn as a link on the Mac (#2231). It opens the Office of the Historian's page for that printed page, the scan of the page with its documents, in the app's built-in browser. It shows for a volume that isn't downloaded, and for a downloaded volume whose copy prints the page; the site has no page for one the volume doesn't print. `%@` is the page as the link names it.*

#### VoiceOver hint — Read mode also enables edge-tap navigation to the previous…
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentView.documentToolbar | lines: 1878–1879 | key: document.toolbar.panelMode.hint | shared: iOS only -->

Read mode also enables edge-tap navigation to the previous and next document in this volume

<!-- END SOURCE: document.toolbar.panelMode.hint -->

#### The Research rail’s button, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentView.researchRailName | lines: 1903–1903 | key: document.toolbar.researchRail.a11y | shared: iOS only (iPhone and iPad) -->

Research rail

<!-- END SOURCE: document.toolbar.researchRail.a11y -->

#### The Research rail’s button, on the Mac — its name to VoiceOver

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentWindowView.body | lines: 1612–1613 | key: researchRail.toggle.a11y | same text also in: FRUSExplorer/App/MainWindowView.swift -->

Research rail

<!-- END SOURCE: researchRail.toggle.a11y -->

#### The Research rail’s button, on the Mac — its help

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentWindowView.body | lines: 1610–1611 | key: researchRail.toggle.help | same text also in: FRUSExplorer/App/MainWindowView.swift -->

Research rail (⌘⇧R)

<!-- END SOURCE: researchRail.toggle.help -->

#### The button that closes the rail over a narrow window — its name to VoiceOver

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentView.webKitDocumentView | lines: 513–514 | key: researchRail.overlay.close.a11y | shared: macOS only -->

Close Research rail

<!-- END SOURCE: researchRail.overlay.close.a11y -->

#### The button that closes the rail over a narrow window — its help

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentView.webKitDocumentView | lines: 511–512 | key: researchRail.overlay.close.help | shared: macOS only -->

Close Research rail

<!-- END SOURCE: researchRail.overlay.close.help -->

#### The Document menu’s item for the rail

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | DocumentMenuContent.body | lines: 4734–4735 | key: menu.document.researchPanel | shared: iOS+macOS (single edit point) -->

Show Research Rail

<!-- END SOURCE: menu.document.researchPanel -->

#### The same item while the rail is showing

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | DocumentMenuContent.body | lines: 4733–4733 | key: menu.document.researchPanel.hide | shared: iOS+macOS (single edit point) -->

Hide Research Rail

*Until row L196 the item kept its name, with a checkmark while the rail showed (your answer 1029).*

<!-- END SOURCE: menu.document.researchPanel.hide -->

#### You added this volume from a file; it wasn’t downloaded…
<!-- SOURCE: FRUSExplorer/DocumentView/DocumentViewModel.swift | DocumentViewModel.citationProvenanceNote | lines: 350–351 | key: citation.sideloaded.note -->

You added this volume from a file; it wasn’t downloaded from the published catalog. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.

<!-- END SOURCE: citation.sideloaded.note -->

#### The same note, for a volume the app’s catalog doesn’t list

*Added by row L174 (your answer 803), for a volume you downloaded that the Office of the Historian has withdrawn since. A file you added before build 51 gets it too, since the app kept no record of those.*

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentViewModel.swift | DocumentViewModel.provenanceNote(readerAddedIt:) | lines: 352–353 | key: citation.unlisted.note | shared: iOS+macOS (single edit point) -->

The app’s catalog doesn’t list this volume. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.

<!-- END SOURCE: citation.unlisted.note -->

#### Most distinctive first. (after the subject data's caption)
<!-- The app shows the subject data's caption (`subjects.caption`, 07-Search-and-Browse.md §16.4) before this sentence, where the old account stood (#1905). -->
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.subjectsAccordion | lines: 579–580 | key: panel.subjects.caveat -->

Most distinctive first.

<!-- END SOURCE: panel.subjects.caveat -->

#### Apple Intelligence is not available on this device, so new…
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.summaryAccordion | lines: 723–724 | key: panel.summary.unavailable | shared: iOS only -->

Apple Intelligence is not available on this device, so new summaries cannot be generated. Summaries from your other devices still appear here via iCloud.

<!-- END SOURCE: panel.summary.unavailable -->

*L20 (#1920, HCD-5): the sentence above is now said only where the device cannot run Apple Intelligence. Turned off, or with its model not ready yet, the rail says why (below), then its own last sentence, the next block.*

#### Summaries from your other devices still appear here…
<!-- SOURCE: FRUSExplorer/DocumentView/ResearchRailView.swift | ResearchRailView.summaryAccordion | lines: 725–726 | key: panel.summary.unavailable.otherDevices | shared: iOS only -->

Summaries from your other devices still appear here via iCloud.

<!-- END SOURCE: panel.summary.unavailable.otherDevices -->

#### Apple Intelligence — why it cannot summarize
<!-- SOURCE: FRUSExplorer/Summarization/AppleIntelligenceProvider.swift | AppleIntelligenceAvailability | lines: 415–425 | keys: ai.availability.notEnabled.mac, ai.availability.notEnabled, ai.availability.modelNotReady | shared: iOS+macOS (single edit point; the Mac's own sentence for switched off) -->

Apple Intelligence is turned off on this Mac. Turn it on in System Settings → Apple Intelligence & Siri to generate summaries here.

<!-- END SOURCE: ai.availability -->

*L20 (#1920, HCD-5): until then every surface said only that Apple Intelligence was not available on this device, which is still what a device that cannot run it is told. Seven surfaces read these: the iPhone and iPad rail's summary and the Mac's, each followed by its own last sentence (the blocks above); both Settings ▸ Summarization panes, followed by their sentence on prompts (`settings.summarization.availability.unavailable.prompts`); and alone, a batch run's footer, the summarizer's error and a collection headnote's Regenerate.*

#### Ranked from the first %1$@ of %2$@ documents that share…
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.poolCut | lines: 403–404 | key: related.poolCut %@ %@ -->

Ranked from the first %1$@ of %2$@ documents that share this anchor’s archival container. The rest were not scored. Narrow the scope to reach them.

<!-- END SOURCE: related.poolCut %@ %@ -->

#### No indexed documents share this document’s archival…
<!-- SOURCE: FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift | RelatedDocumentsContent.emptyDetail | lines: 389–390 | key: related.empty.detail -->

No indexed documents share this document’s archival provenance or cross-references — indexing more volumes may surface some.

<!-- END SOURCE: related.empty.detail -->

#### Shared words compared as printed: this device’s language…
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SemanticSharedTerms.swift | SemanticSharedTerms.Evidence.printedFormsNote | lines: 113–114 | key: related.sharedTerms.printedForms.note -->

*Added by #1608 (2026-10-12). A line above Related Documents' rows on a launch whose language analysis has no lemmatiser, whenever the rows' shared words were compared (one of the two experimental wording signals is raised). The* shares: *chips used to be left out on such a launch; they now compare the two documents' words as printed, and this says that they did, why, and that another device can name different words, as the owner's condition for the fallback asks. It is shown whether or not a row has a chip: with none, every row shows a percentage where a device that reduces words can name the words, and this line is what says why.*

Shared words compared as printed: this device’s language analysis isn’t reducing words to their dictionary forms right now, so two documents share a word only where both print the same form (“negotiate” in one and “negotiated” in the other is not a match). A device that does reduce them (a Mac, or another iPhone or iPad) can name different shared words.

<!-- END SOURCE: related.sharedTerms.printedForms.note -->

#### At least %1$@ documents in %2$@ you have not downloaded…
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 445–446 | key: related.offIndex.caption.capped %@ %@ -->

*The opening sentence of Related Documents' Beyond your library section when the scan stopped at its cap of 4,096 documents, so the count is a floor: "At least 4,096 documents in 12 volumes you have not downloaded read as close…". `%1$@` is the number of documents and `%2$@` the volumes with their noun, "1 volume" or "12 volumes". Until #1618 the two numbers were not grouped and this read "At least 4096 documents".*

At least %1$@ documents in %2$@ you have not downloaded read as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.capped %@ %@ -->

#### At least %1$@ documents in %2$@ this server does not serve… (#2197)
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 478–479 | key: related.offIndex.caption.capped.server %@ %@ -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does: the volumes beyond its library are the ones it does not serve. The app never prints it.*

At least %1$@ documents in %2$@ this server does not serve read as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.capped.server %@ %@ -->

#### %1$@ document in %2$@ you have not downloaded reads as…
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 451–452 | key: related.offIndex.caption.one %@ %@ -->

*The same sentence for exactly one document: "1 document in 1 volume you have not downloaded reads as close…". Until #1618 there was one form for every count, and it read "1 documents in 1 volumes … read as close".*

%1$@ document in %2$@ you have not downloaded reads as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.one %@ %@ -->

#### %1$@ document in %2$@ this server does not serve reads as… (#2197)
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 484–485 | key: related.offIndex.caption.one.server %@ %@ -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does. The app never prints it.*

%1$@ document in %2$@ this server does not serve reads as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.one.server %@ %@ -->

#### %1$@ documents in %2$@ you have not downloaded read as…
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 453–454 | key: related.offIndex.caption.many %@ %@ -->

*The same sentence for any other count: "94 documents in 19 volumes you have not downloaded read as close…". `%2$@` is the volumes with their noun, so many documents in one volume read "1,204 documents in 1 volume".*

%1$@ documents in %2$@ you have not downloaded read as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.many %@ %@ -->

#### %1$@ documents in %2$@ this server does not serve read as… (#2197)
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 486–487 | key: related.offIndex.caption.many.server %@ %@ -->

*In place of the sentence above where the host keeps its volumes on a server, as the web edition does. The app never prints it.*

%1$@ documents in %2$@ this server does not serve read as close to this one as the matches ranked above.

<!-- END SOURCE: related.offIndex.caption.many.server %@ %@ -->

#### %1$@ documents in %2$@ you haven’t downloaded may be related to this one. (L218)
<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.offIndexCaption | lines: 432–441 | keys: related.offIndex.caption.alone.capped %@ %@, related.offIndex.caption.alone.one %@ %@, related.offIndex.caption.alone.many %@ %@ -->

**Where the scan stopped at its cap:** At least %1$@ documents in %2$@ you haven’t downloaded may be related to this one.

**For one document:** %1$@ document in %2$@ you haven’t downloaded may be related to this one.

**For any other count:** %1$@ documents in %2$@ you haven’t downloaded may be related to this one.

*The opening sentence of Beyond your library where the list above it is empty, because the library has no match for the document or its index couldn’t be read: "94 documents in 19 volumes you haven’t downloaded may be related to this one." Until row L218 it said "as close to this one as the matches ranked above" there too.*

<!-- END SOURCE: related.offIndex.caption.alone.capped/.one/.many -->

### 18.11 Research, projects and history

*The Research tab's empty states, Project Home's captions and footers, the project editor, and the history and session-log states.*

#### Research logging is off, so new activity is not being…
<!-- SOURCE: FRUSExplorer/History/HistoryView.swift | HistoryView.loggingFooter | lines: 314–315 | key: history.logging.off -->

Research logging is off, so new activity is not being recorded. Turn it back on in Settings under Research Sessions.

<!-- END SOURCE: history.logging.off -->

#### History — what left the app

*(L195, your answer 1042. It was “Collections Exported,” and a working corpus's list of citations is recorded here too. *Export as JSON* counts them under the header's word, which `ResearchDataExportView.swift` declares again as `settings.export.exportHistory`, and the import's report has it as `settings.import.type.exportHistoryEntry`: change all three.)*

<!-- SOURCE: FRUSExplorer/History/HistoryView.swift | HistoryView.exportsSection | lines: 270–287 | keys: history.section.exports, history.exports.empty.title, history.exports.empty.detail -->

**Its header:** Exports

**With none yet, the title:** No Exports

**And the text:** Collections and lists of citations that you export will appear here.

<!-- END SOURCE: history.section.exports, history.exports.empty.title/.detail -->

#### The Mac’s Research ▸ History ▸ Searches Executed — a search and its count
<!-- SOURCE: FRUSExplorer/Models/HistoryPaneSnapshot.swift | SearchHistoryTitle.label(for:locale:) | lines: 255–255 | key: menu.history.searchesExecuted.item %@ %@ | shared: macOS only -->

*The search’s words, then the count that the History window gives it (your answer 1081): “berlin airlift (282 results)”, or “how did Kennedy answer Khrushchev on Berlin (93 closest matches)” for a question. The line was the words alone until row L196.*

%1$@ (%2$@)

<!-- END SOURCE: menu.history.searchesExecuted.item %@ %@ -->

#### The app moves every note, collection, Archives Visit,…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectContextView.swift | MergeProjectSheet.macBody | lines: 67–68 | key: project.merge.explanation -->

*The app sets the comma inside the name’s second closing quotation mark: “Berlin,” with its research question…*

The app moves every note, collection, Archives Visit, summary, and history entry in “\(sourceProject.name)” to the project you choose. Then it deletes “\(sourceProject.name)”, with its research question and focus settings.

<!-- END SOURCE: project.merge.explanation -->

#### Footer — Merging needs a second project to merge into. Deleting…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectEditorView.swift | ProjectEditorView.manageSection | lines: 277–278 | key: project.editor.manage.footer.only -->

Merging needs a second project to merge into. Deleting keeps your notes, collections, and history — it only unlinks them from this project.

<!-- END SOURCE: project.editor.manage.footer.only -->

#### Footer — Merging moves everything filed here into the project you…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectEditorView.swift | ProjectEditorView.manageSection | lines: 279–280 | key: project.editor.manage.footer -->

Merging moves everything filed here into the project you choose. Deleting keeps your notes, collections, and history — it only unlinks them from this project.

<!-- END SOURCE: project.editor.manage.footer -->

#### Footer — Subjects that recur across the volumes you’ve already…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectFocusSubjectsEditor.swift | ProjectFocusSubjectsEditor.content | lines: 111–112 | key: project.focus.suggested.detail -->

Subjects that recur across the volumes you’ve already collected, annotated, or opened in this project.

<!-- END SOURCE: project.focus.suggested.detail -->

#### %lld documents in volumes you have not downloaded read as…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectHomeView.reachCaption | lines: 814–822 | keys: project.reach.caption.one, project.reach.caption.many, project.reach.caption.seeds.one, project.reach.caption.seeds.many -->

**One:** %1$@ document in volumes you have not downloaded reads as close to %2$@ as that document’s nearest neighbors already on this device.

**More:** %1$@ documents in volumes you have not downloaded read as close to %2$@ as that document’s nearest neighbors already on this device.

**The project's documents (`%2$@`), one / more:** this project’s %@ document / one of this project’s %@ documents

<!-- END SOURCE: project.reach.caption -->

#### As you add documents to this project’s collections, related…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectHomeView.leadsSection | lines: 856–857 | key: project.home.leads.placeholder -->

As you add documents to this project’s collections, related documents you haven’t gathered yet will surface here.

<!-- END SOURCE: project.home.leads.placeholder -->

#### No activity in this project yet. Read documents, take…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectHomeView.recentSection | lines: 1134–1135 | key: project.home.recent.empty -->

No activity in this project yet. Read documents, take notes, or build a collection while this project is active and it will appear here.

<!-- END SOURCE: project.home.recent.empty -->

#### Footer — A collection can belong to more than one project. Attaching…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectCollectionsEditor.body | lines: 1385–1386 | key: project.collections.manage.footer -->

A collection can belong to more than one project. Attaching it here doesn’t remove it from any others.

<!-- END SOURCE: project.collections.manage.footer -->

#### A collection with no name — Project Home, its Manage sheet, and every other list row

<!-- #1464 (2026-09-30): your option (a). You capitalized the Manage row; option (a) covers both rows.
     Since lane EXPORT (2026-10-01) both Project Home rows — and the Collections list, the Mac window's
     picker, the Research sidebar, its rows and its list title, and the document change review — print
     this one key through `CollectionEditorNaming.listName`, trimmed. The two Project Home keys
     (`project.home.collections.untitled`, `project.collections.manage.untitled`) are gone, so their
     two blocks are this one, the one place the wording lives. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionEditorNaming.swift | CollectionEditorNaming.navigationTitle | lines: 60–60 | key: collection.untitled.name | same text also in: FRUSExplorer/Collections/MacCollectionManagerView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

Untitled Collection

<!-- END SOURCE: collection.untitled.name -->

#### Empty state — Tag documents while you research, then choose which tags…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectFocusTagsEditor.body | lines: 1550–1551 | key: project.focusTags.empty.detail -->

Tag documents while you research, then choose which tags focus this project’s suggestions here.

<!-- END SOURCE: project.focusTags.empty.detail -->

#### %lld documents · reached from %lld of yours
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectHomeView.swift | ProjectReachVolumeRow.body | lines: 1656–1659 | keys: project.reach.volumeDetail.one, project.reach.volumeDetail.many -->

**One:** %1$@ document · reached from %2$@ of yours

**More:** %1$@ documents · reached from %2$@ of yours

<!-- END SOURCE: project.reach.volumeDetail.one/.many -->

#### Alert message — Projects keep separate research threads — each with its own…
<!-- SOURCE: FRUSExplorer/ProjectContext/ProjectPickerMenu.swift | SecondProjectNudgeModifier.body | lines: 384–385 | key: project.nudge.secondProject.message -->

Projects keep separate research threads — each with its own collections, notes, and suggestions. Project Home is where you steer one; switch between them from the project menu.

<!-- END SOURCE: project.nudge.secondProject.message -->

#### Empty state — Your research activity will appear here as you open…
<!-- SOURCE: FRUSExplorer/ProjectContext/SessionLogView.swift | SessionLogView.body | lines: 82–83 | key: sessionLog.empty.detail.trail -->

Your research activity will appear here as you open documents, run searches, and export collections.

<!-- END SOURCE: sessionLog.empty.detail.trail -->

#### Research Sessions — the Session Log’s row, with nothing recorded

<!-- SOURCE: FRUSExplorer/Models/ResearchSessionsSummary.swift | ResearchSessionsSummary.text | lines: 84–85 | key: settings.sessions.log.empty.noSessions | shared: iOS+macOS (single edit point) -->

No sessions recorded yet

<!-- END SOURCE: settings.sessions.log.empty.noSessions -->

#### The Session Log — a long record isn’t shown whole

<!-- SOURCE: FRUSExplorer/ProjectContext/SessionLogView.swift | SessionLogView.showMoreSection | lines: 137–138 | key: sessionLog.showing %@ %@ | shared: iOS+macOS (single edit point) -->

Showing the most recent %1$@ of %2$@ events.

<!-- END SOURCE: sessionLog.showing %@ %@ -->

#### Research notes, tags, highlights, and collections you add…
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | ResearchView.documentList | lines: 980–981 | key: research.empty.noDocs.allNotes -->

Research notes, tags, highlights, and collections you add from the document view will appear here.

<!-- END SOURCE: research.empty.noDocs.allNotes -->

#### Notes you write on a document will appear here. A document…
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | ResearchView.documentList | lines: 983–984 | key: research.empty.noDocs.hasNotes -->

Notes you write on a document will appear here. A document you have only tagged, highlighted, or collected appears under All Research Documents instead.

<!-- END SOURCE: research.empty.noDocs.hasNotes -->

#### No document you have annotated has changed since it was…
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | ResearchView.documentList | lines: 995–996 | key: research.empty.noDocs.updated -->

No document you have annotated has changed since it was indexed on this device.

<!-- END SOURCE: research.empty.noDocs.updated -->


#### Empty state — Choose a tag or All Research Documents…

<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | key: research.empty.noSelection.detail.v2 -->

Choose a tag or All Research Documents from the sidebar.

<!-- END SOURCE: research.empty.noSelection.detail.v2 -->

#### Discard Changes?
<!-- SOURCE: FRUSExplorer/ResearchNoteEditor/ResearchNoteEditorView.swift | NoteEditorDialogCopy.discardTitle | lines: 498–498 | key: note.editor.discard.title -->

*The title of the dialog the note editor shows before it closes a note that holds something unsaved — its text, its formatting, its tags, its projects or its summaries (L19, #1919): from the editor's Discard, and on iPhone and iPad from a swipe down on the editor (a tap beside an iPad's editor leaves it open); on the Mac from Discard, Esc and closing the note's window. Its buttons are Keep Editing and Discard Changes, and one of the two messages below follows the title.*

Discard Changes?

<!-- END SOURCE: note.editor.discard.title -->

#### This note has not been saved.
<!-- SOURCE: FRUSExplorer/ResearchNoteEditor/ResearchNoteEditorView.swift | NoteEditorDialogCopy.discardMessage(isNewNote:) | lines: 513–514 | key: note.editor.discard.message.new -->

*The dialog's message for a note being written, which has never been saved.*

This note has not been saved.

<!-- END SOURCE: note.editor.discard.message.new -->

#### Your changes to this note have not been saved.
<!-- SOURCE: FRUSExplorer/ResearchNoteEditor/ResearchNoteEditorView.swift | NoteEditorDialogCopy.discardMessage(isNewNote:) | lines: 515–516 | key: note.editor.discard.message.edit -->

*The dialog's message for a note saved before and changed since.*

Your changes to this note have not been saved.

<!-- END SOURCE: note.editor.discard.message.edit -->

#### The Mac’s Research Note window, when it holds no note
*Under “No Note Being Composed”. Few readers meet it: nothing opens the window empty, but macOS can reopen one left open. Until row L169 (your answer 738) it named a Research strip and a Research panel.*

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | the Research Note window | lines: 1762–1763 | key: note.composer.empty.detail | shared: macOS only -->

Open a document, then click Add Note under Notes in its Research rail. To edit a note, click it there.

<!-- END SOURCE: note.composer.empty.detail -->

### 18.12 Collections, Zotero and the trip packet

*The collection editor and inspector captions, the add-documents sheet, the export sheet's Zotero captions, the headnote and colophon printed in exports, and the trip packet's topic placeholder and footnote citation.*

#### This volume is downloaded but not yet indexed. Indexing…
<!-- SOURCE: FRUSExplorer/Collections/CollectionAddDocumentsSheet.swift | CollectionAddDocumentsSheet.browseDocumentLevel | lines: 838–839 | key: collection.addDocs.browse.notIndexed -->

This volume is downloaded but not yet indexed. Indexing usually starts right after a download; give it a moment, or check Settings if it doesn’t.

<!-- END SOURCE: collection.addDocs.browse.notIndexed -->

#### Add Documents — the preview length’s help

<!-- SOURCE: FRUSExplorer/Collections/CollectionAddDocumentsSheet.swift | CollectionAddDocumentsSheet.searchTab | lines: 593–594 | key: collection.addDocs.snippet.help | shared: iOS+macOS (single edit point) -->

How many lines of a document’s text each result shows.

<!-- END SOURCE: collection.addDocs.snippet.help -->

#### Each line is resolved against the FRUS manifest and your…
<!-- SOURCE: FRUSExplorer/Collections/CollectionAddDocumentsSheet.swift | CollectionAddDocumentsSheet.citationsTab | lines: 993–994 | key: collection.addDocs.citations.hint -->

Each line is resolved against the FRUS manifest and your local index — footnotes, bibliography entries, and document links all work.

<!-- END SOURCE: collection.addDocs.citations.hint -->

#### Summaries are generated on demand for documents that don’t…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.body | lines: 686–687 | key: composition.summaryPrompt.hint -->

Summaries are generated on demand for documents that don’t already have one for this prompt. Requires Apple Intelligence.

<!-- END SOURCE: composition.summaryPrompt.hint -->

#### See also — Under each document, the documents it cites that are also…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.body | lines: 709–710 | key: composition.seeAlso.subtitle -->

Under each document, the documents it cites that are also part of this collection.

<!-- END SOURCE: composition.seeAlso.subtitle -->

#### Number the documents (L193)
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCitationsRows.body | lines: 1569–1636 | keys: composition.numbersDocuments, composition.numbersDocuments.subtitle | shared: iOS+macOS (single edit point) -->

*Your answers 1046 and 1052. Between Citation style and Wording, under Citations & wording, on every platform; off until someone turns it on. The line under it begins with the collection’s own word: “Item 1, Item 2, and so on, …”, or “Reading 1, Reading 2, and so on, …”.*

**The switch:** Number the documents

**Under it:** \(first), \(second), and so on, over each document and in the lists that name it. They follow the collection’s order, so they change when you move a document.

<!-- END SOURCE: composition.numbersDocuments -->

#### Wording — the word before a number, and before several (L193)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionWording.Label.appWord | lines: 1346–1347 | keys: collection.number.item, collection.number.items | shared: iOS+macOS (single edit point) -->

*Your answer 1052. “Item 3” over a document, and “Items 10–12, 23, 24” in a list. Each is a field of Wording, after Contents, while the collection numbers its documents. *Items* follows the word given to *Item* until it has one of its own.*

**Before one:** Item

**Before several:** Items

<!-- END SOURCE: collection.number -->

#### Wording — Your own words for the labels an export prints…
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.body | lines: 1644–1645 | key: composition.wording.subtitle -->

Your own words for the labels an export prints. A word left empty prints the app’s default.

<!-- END SOURCE: composition.wording.subtitle -->

#### The page — its section in Collection settings (L48)
<!-- L48 (2026-11-28; the Collections design's §8.1, candidate 7; the owner's answer of 2026-11-27, "Split by who it follows"): the page's two choices a collection keeps, in a section of their own under *Citations & wording*, on every platform. The section's footer points to the third choice, the paper, which is the device's and is chosen in the export sheet. The choice *Between documents* and its lines are the next block's. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionPageRows.body | lines: 1708–1721 | keys: composition.page.numbersInWord, composition.page.numbersInWord.subtitle, composition.group.page, composition.group.page.footer | shared: iOS+macOS (single edit point) -->

**The switch:** Page numbers in Word

**Under it:** At the foot of each page of the Word file. A PDF numbers its pages whatever this says.

**The section's header:** Page

**The section's footer:** Paper size, Letter or A4, is chosen when you export a PDF or a Word file, and kept on this device for every collection.

<!-- END SOURCE: composition.page -->

#### The page — Between documents, its choices and the line under it (L48)
<!-- L48: the control's name, its three choices and the line under it, one for each choice. Until a collection chooses, it follows *Each format’s own*, and the line says what each format printed in FRUS Explorer 1.0 (the third review's J28), so the one control shows every format's default. In the label, so VoiceOver says the line with the choice. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionDocumentBreak | lines: 967–996 | keys: collection.page.break.newPage, collection.page.break.runOn, collection.page.break.formatDefault, collection.page.break.label, collection.page.break.formatDefault.sentence, collection.page.break.newPage.sentence, collection.page.break.runOn.sentence | shared: iOS+macOS (single edit point) -->

**The control:** Between documents

**Its choices:** Each format’s own / A new page for each / Run on

**The line under it, with *Each format’s own*:** A PDF starts each document on a new page, a printed web page starts a new page after each document, and a Word file runs on.

**With *A new page for each*:** Each document starts on a new page, in a PDF, a printed web page and a Word file.

**With *Run on*:** Each document follows the one before it on the page, in a PDF, a printed web page and a Word file.

<!-- END SOURCE: collection.page.break -->

#### Analysis & apparatus — the Note on the Text would say something (L58)
<!-- L58 (2026-11-28; the design's §3.6): shown where the collection has no Note on the Text and one would say something. Since L44 it is under the Note's tick in step 2, which adds the Note as its button **Add Note on the Text** did. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionCompositionRows.swift | CollectionCompositionRows.noteOnTheTextLine(onAdd:) | lines: 1362–1363 | key: composition.noteOnTheText.line | shared: iOS+macOS (single edit point) -->

This collection’s export adds your own changes to what FRUS volumes printed: it adds your titles, headnotes, or numbers, or leaves something out. A Note on the Text would say so.

<!-- END SOURCE: composition.noteOnTheText.line -->

#### Choose a summary prompt in the collection’s settings, under…
<!-- L44 (the third review's J11): it named a "Composition section" that no screen has had since the Composer's redesign. -->
*Shown in the export sheet before Export since L191 (#2373), under its first sentence, where a document has a summary to write and no prompt is chosen for it, and when an export stops for it, which was all it did until then.*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionResolveError.errorDescription | lines: 63–64 | key: export.summaryNoPrompt -->

Choose a summary prompt in the collection’s settings, under Documents, to export summaries.

<!-- END SOURCE: export.summaryNoPrompt -->

#### The index couldn’t be read for something the collection prints
*Added by row L210 (your answer 1069). In the export sheet, where no file is made, and in the preview, with **Retry**. The file was made without it until then: a Chronology with every document under *Undated*, and Sources & Archives saying that none of them has anything to list.*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionResolveError.errorDescription | lines: 68–69 | key: export.index.notRead -->

The app couldn’t read everything it needs for this collection from this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: export.index.notRead -->

#### A summary prompt that’s gone — the collection’s

*Added by row L174 (your answers 789 and 813). Shown in the export sheet before Export, and when an export stops, but only when a document still needs a summary written. An export that met a deleted prompt used to say only “The export could not be rendered.”, or, on a device without Apple Intelligence, that Apple Intelligence was missing.*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 118–119 | key: export.promptNotFound.collection | shared: iOS+macOS (single edit point) -->

The app can’t find this collection’s summary prompt, which may have been deleted. Choose another in the collection’s settings, under Documents, to export summaries.

<!-- END SOURCE: export.promptNotFound.collection -->

#### A summary prompt that’s gone — a section’s

*The app sets the period inside the name’s closing quotation mark: “Berlin, 1961.”*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 124–125 | key: export.promptNotFound.section.one %@ | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompt chosen for the section “%@”. Choose another in its Section Defaults to export summaries.

<!-- END SOURCE: export.promptNotFound.section.one %@ -->

#### An export whose section has lost its summary prompt — one section, counted

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 130–131 | key: export.promptNotFound.section.counted | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompt chosen for %@ section. Choose another in its Section Defaults to export summaries.

<!-- END SOURCE: export.promptNotFound.section.counted -->

#### A summary prompt that’s gone — several sections’

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 132–133 | key: export.promptNotFound.section.many | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompts chosen for %@ sections. Choose others in their Section Defaults to export summaries.

<!-- END SOURCE: export.promptNotFound.section.many -->

#### A summary prompt that’s gone — a document’s

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 137–138 | key: export.promptNotFound.document.one %@ | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompt for “%@”. Choose another in the document’s settings to export its summary.

<!-- END SOURCE: export.promptNotFound.document.one %@ -->

#### An export whose document has lost its summary prompt — one document, counted

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 143–144 | key: export.promptNotFound.document.counted | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompt for %@ document. Choose another in the document’s settings to export its summary.

<!-- END SOURCE: export.promptNotFound.document.counted -->

#### A summary prompt that’s gone — several documents’

<!-- SOURCE: FRUSCoreKit/Collections/CollectionMissingPrompts.swift | CollectionMissingPrompts.sentences | lines: 145–146 | key: export.promptNotFound.document.many | shared: iOS+macOS (single edit point) -->

The app can’t find the summary prompts for %@ documents. Choose others in the documents’ settings to export their summaries.

<!-- END SOURCE: export.promptNotFound.document.many -->

#### A summary prompt that’s gone — its name in the settings

*In a collection’s, a section’s and a document’s Summary prompt, in “Follow the collection: …”, and in the lists of what each sets for itself. It read “None”, as if no prompt had ever been chosen.*

<!-- SOURCE: FRUSExplorer/Collections/CollectionOutline+App.swift | CollectionOwnSettings.promptNotFound | lines: 539–539 | key: collection.setting.prompt.notFound | shared: iOS+macOS (single edit point) -->

Prompt not found

<!-- END SOURCE: collection.setting.prompt.notFound -->

#### Footer — Rendered on the exported title page; the introduction opens…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | CollectionEditorView.frontMatterSection | lines: 1251–1252 | key: collection.frontmatter.footer -->

Rendered on the exported title page; the introduction opens the body, after the table of contents and before the first document. Leave blank to keep the plain document layout.

<!-- END SOURCE: collection.frontmatter.footer -->

#### This is a smart collection. Its documents are resolved from…

> ⚠️ **RETIRED — editing this block has no effect.** #1619 replaced it with the next block, the picker's
> sentence, which a smart collection's Contents now opens with whether or not it holds entries. Kept so
> the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | CollectionEditorView.documentsSection | key: collection.editor.docs.smartEmpty -->

This is a smart collection. Its documents are resolved from the linked saved search when you export — use Export in Actions below.

<!-- END SOURCE: collection.editor.docs.smartEmpty -->

#### Smart collection. Its documents come from its saved search.
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.sentence | lines: 1205–1206 | key: collection.picker.smart -->

*The line under a smart collection's name in Add to Collection and Add Excerpt to Collection, on iPhone, iPad and Mac, where an ordinary collection's row prints its document count; the row is listed and does not take a tap (#1593). Since #1619 it is also the first row of a smart collection's Contents, in the iPhone and iPad editor and in the Mac's Collections window, whose Add menus then take no hand-added document, section heading, note block or passage.*

Smart collection. Its documents come from its saved search.

<!-- END SOURCE: collection.picker.smart -->

#### Smart collection
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.listLabel | lines: 1213–1213 | key: collection.smart.listLabel -->

*What a smart collection's row prints where an ordinary collection's prints its document count (#1619): in the Collections list on iPhone and iPad, in the Mac Collections window's collection picker and its Manage Collections sheet, and since #1687 in Project Home's Collections sheet (**Manage**), on every platform. On the Mac's toolbar the picker shows a bolt in its place, which VoiceOver reads as these words.*

Smart collection

<!-- END SOURCE: collection.smart.listLabel -->

#### Not part of the smart collection: added before it was…
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.entriesFromBeforeLinkHeading | lines: 1168–1169 | key: collection.smart.earlier.heading -->

*The dimmed heading over a smart collection's entries from before its link (#1619; decision 22 of the 2026-10-14 plan of record), in a section of its own under the collection's Contents: in the iPhone and iPad editor, which is also the Mac's New Collection sheet, and in the Mac's Collections window. A smart collection takes no hand-added document, section heading, note block or passage, so an entry of those kinds is one it held before it was linked, and every export, the preview and the Archives Visit list leave it out. The section shows only while there is such an entry; each is listed dimmed, by its title or its words.*

Not part of the smart collection: added before it was linked to its saved search.

<!-- END SOURCE: collection.smart.earlier.heading -->

#### Remove These Entries
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.removeEntriesFromBeforeLink | lines: 1174–1174 | key: collection.smart.earlier.remove -->

*The button under those entries, on iPhone, iPad and Mac, and the destructive button of the dialog it opens. It removes nothing itself: the dialog asks first, and only its button removes them. Nothing else removes them; unlinked, the collection counts them again.*

Remove These Entries

<!-- END SOURCE: collection.smart.earlier.remove -->

#### Remove These Entries?
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.removeEntriesFromBeforeLinkTitle | lines: 1179–1179 | key: collection.smart.earlier.remove.confirm.title -->

*The title of the dialog that asks before the entries from before the link are removed. Its message is the next block, or the one after it for more than one entry.*

Remove These Entries?

<!-- END SOURCE: collection.smart.earlier.remove.confirm.title -->

#### Removes the entry added before this collection was linked…
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count:locale:) | lines: 1190–1191 | key: collection.smart.earlier.remove.confirm.message.one -->

*The dialog's message when one entry would go.*

Removes the entry added before this collection was linked to its saved search.

<!-- END SOURCE: collection.smart.earlier.remove.confirm.message.one -->

#### Removes the %@ entries added before this collection was…
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.removeEntriesFromBeforeLinkMessage(count:locale:) | lines: 1192–1193 | key: collection.smart.earlier.remove.confirm.message.many -->

*The dialog's message when more than one entry would go. `%@` is the count, grouped: "Removes the 1,204 entries added before…".*

Removes the %@ entries added before this collection was linked to its saved search.

<!-- END SOURCE: collection.smart.earlier.remove.confirm.message.many -->

#### Empty note block
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | SmartCollectionRule.emptyNoteBlock | lines: 1199–1199 | key: collection.smart.earlier.emptyNote -->

*What a row in that section prints for a note block that holds no text. A section heading with none reads "Untitled section", as it does in the entry inspector.*

Empty note block

<!-- END SOURCE: collection.smart.earlier.emptyNote -->

#### Saved search not found
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkRows.body | lines: 2902–2902 | key: collection.editor.smart.missing -->

*Where a smart collection's Smart Collection section names its saved search, when no saved search has the linked one's id any more (#1619 review): in Collection settings on iPhone and iPad, and in the Mac Collections window's ⚙ Collection popover. Unlink sits beside it either way.*

Saved search not found

<!-- END SOURCE: collection.editor.smart.missing -->

#### The linked saved search could not be found. It may have…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkRows.body | lines: 2885–2886 | key: collection.editor.smart.missing.explanation -->

*The line under it, in place of the line that says what the link does. A smart collection takes nothing by hand, so the line says how to take it back (#1619 review).*

The linked saved search could not be found. It may have been deleted. Unlink it to add to this collection by hand.

<!-- END SOURCE: collection.editor.smart.missing.explanation -->

#### A smart collection whose search filters by a deleted tag — its settings

*Added by row L174 (your answers 787 and 811).*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkRows.explanation | lines: 2889–2890 | key: collection.editor.smart.deletedTag | shared: iOS+macOS (single edit point) -->

This saved search filters by a tag that has been deleted, here or on another device, so this collection has no documents. Unlink it, then link another saved search or add documents by hand.

<!-- END SOURCE: collection.editor.smart.deletedTag -->

#### A smart collection whose search filters by a deleted tag — the export sheet and the preview

*Added by row L174 (your answers 787 and 811).*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionContentAssembly.swift | CollectionResolveError.errorDescription | lines: 58–59 | key: export.smart.deletedTag | shared: iOS+macOS (single edit point) -->

The linked saved search filters by a tag that has been deleted, here or on another device, so this collection has no documents.

<!-- END SOURCE: export.smart.deletedTag -->

#### Link to Saved Search…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkButton.body | lines: 2943–2944 | key: collection.editor.smart.link -->

*A Smart Collection section's button for a collection that is not linked: in Collection settings on iPhone and iPad, and since #1687 in the Mac Collections window's ⚙ Collection popover, which until then could unlink a collection and not link one. The Mac's New Collection sheet held it too until L44, which made that sheet a name and the two steps. It opens the list of saved searches, newest first; in the Collections window it first closes the popover, and the list opens over the window. It is dimmed until a search is saved, over the next block's line (on the Mac, the one after it).*

Link to Saved Search…

<!-- END SOURCE: collection.editor.smart.link -->

#### Save a search from the Search tab to enable smart collections.
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkButton.body | lines: 2959–2960 | key: collection.editor.smart.noSearches -->

*Under the dimmed Link to Saved Search… on iPhone and iPad, while no search is saved.*

Save a search from the Search tab to enable smart collections.

<!-- END SOURCE: collection.editor.smart.noSearches -->

#### Save a search from the Search window to enable smart collections.
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkButton.body | lines: 2954–2955 | key: collection.editor.smart.noSearches.mac -->

*The same line on the Mac (#1687): in the Collections window's ⚙ Collection popover, and in the New Collection sheet, where it had named the Search tab, which the Mac does not have.*

Save a search from the Search window to enable smart collections.

<!-- END SOURCE: collection.editor.smart.noSearches.mac -->

#### Couldn’t Add to Archives Visit
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | CollectionEditorView.body | lines: 452–452 | key: archiveVisit.collection.error.title | same text also in: FRUSExplorer/Collections/MacCollectionManagerView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

*The title of the alert Add to Archives Visit… shows when a smart collection's search cannot run (#1619), on iPhone, iPad and Mac. Its message is the export's own: "Search is not ready yet. Try again in a moment." before the index has opened, or "The linked saved search could not be found. It may have been deleted."*

Couldn’t Add to Archives Visit

<!-- END SOURCE: archiveVisit.collection.error.title -->

#### Add %@ Documents to Collection
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.documentsTitle(count:locale:) | lines: 47–48 | key: collection.picker.title.documents.many -->

*The Add to Collection sheet's title when a command on search results carries more than one document (#1576), on iPhone, iPad and Mac: "Add 37 Documents to Collection". `%@` is the count. For one document the sheet keeps its plain title, "Add to Collection".*

Add %@ Documents to Collection

<!-- END SOURCE: collection.picker.title.documents.many -->

#### Not Added
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.addFailedTitle | lines: 79–79 | key: collection.picker.addFailed.title -->

*The title of the alert the Add to Collection sheet shows when documents from search results could not be added (#1576). One of the three messages below follows it, and the sheet stays open.*

Not Added

<!-- END SOURCE: collection.picker.addFailed.title -->

#### This is a smart collection. Its documents come from its saved search, so nothing…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.addFailureSmartCollection | lines: 84–85 | key: collection.picker.addFailed.smart -->

*The alert's message when the collection is a smart one. A smart collection's row takes no tap, so the sheet does not reach this today; it is what the add itself answers with if anything else asks.*

This is a smart collection: its saved search chooses its documents, so you can’t add any by hand.

<!-- END SOURCE: collection.picker.addFailed.smart -->

#### A collection takes up to %2$@ at a time, and %1$@ were chosen.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.addFailureOverLimit(count:limit:locale:) | lines: 98–99 | key: collection.picker.addFailed.overLimit %@ %@ -->

*The alert's message when more documents were chosen than one add takes: "A collection takes up to 1,000 documents at a time, and 1,200 documents were chosen." `%1$@` is the number chosen and `%2$@` the limit, each with its noun. Keep both tokens and their numbers.*

You chose %1$@, but you can add only %2$@ at a time.

<!-- END SOURCE: collection.picker.addFailed.overLimit %@ %@ -->

#### The app couldn’t save the collection, so nothing was added. Try again in a moment.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.addFailureSave | lines: 107–108 | key: collection.picker.addFailed.save.v2 -->

*The alert's message when saving failed. The documents are taken back out of the collection, so the sentence is true as it stands. Until 1.1's copy pass it ended on the system's own description of the failure (`collection.picker.addFailed.save %@`), which the owner left out (answer 410).*

The app couldn’t save the collection, so nothing was added. Try again in a moment.

<!-- END SOURCE: collection.picker.addFailed.save.v2 -->

#### Added to “\(…)”
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.announcement(_:collectionName:) | lines: 61–61 | key: collection.picker.announce.added -->

*What VoiceOver says when Add to Collection has put the document, or a passage of it, into the collection the reader chose (L19, #1919), as the collection's row shows its green check and the sheet closes. `\(collectionName)` is the collection's name as its row shows it. Search's results say what an add did themselves, with its Undo, so the picker says nothing there.*

Added to “\(collectionName)”

<!-- END SOURCE: collection.picker.announce.added -->

#### Already in “\(…)”
<!-- SOURCE: FRUSCoreKit/Collections/CollectionPickerCopy.swift | CollectionPickerCopy.announcement(_:collectionName:) | lines: 63–63 | key: collection.picker.announce.alreadyIn -->

*What VoiceOver says when the collection held the document already, so nothing was added. The row shows "Already here" beside a hollow check, where an add shows the green one.*

Already in “\(collectionName)”

<!-- END SOURCE: collection.picker.announce.alreadyIn -->

### Adding tags to search results: the tag picker's adding mode (iOS and macOS)

*The tag picker as Add Tags… on search results opens it (#1576 lane 5), for one result or a selection. It is titled "Tag 37 Documents", every tag starts off, and Done adds the tags switched on and takes none off.*

#### The tags you choose are added to every document, and each keeps the tags it already has.
<!-- SOURCE: FRUSCoreKit/DocumentView/UserTagPickerCopy.swift | UserTagPickerCopy.addingFooter | lines: 44–45 | key: tags.picker.adding.footer -->

*The line under the list of tags in the adding mode. It is what tells a reader that switching a tag on here cannot take another tag off.*

The tags you choose are added to every document, and each keeps the tags it already has.

<!-- END SOURCE: tags.picker.adding.footer -->

#### Up to %2$@ can be tagged at a time, and %1$@ were chosen.
<!-- SOURCE: FRUSCoreKit/DocumentView/UserTagPickerCopy.swift | UserTagPickerCopy.addFailureOverLimit(count:limit:locale:) | lines: 88–89 | key: tags.picker.addFailed.overLimit %@ %@ -->

*The message of the "Not Tagged" alert when more documents were chosen than one Add Tags takes. `%1$@` is the number chosen and `%2$@` the limit, each with its noun. The command is dimmed over the limit, so a reader should not reach this.*

You chose %1$@, but you can tag only %2$@ at a time.

<!-- END SOURCE: tags.picker.addFailed.overLimit %@ %@ -->

#### The app couldn’t read or save the tags, so no document was tagged. Try again in a moment.
<!-- SOURCE: FRUSCoreKit/DocumentView/UserTagPickerCopy.swift | UserTagPickerCopy.addFailureSave | lines: 97–98 | key: tags.picker.addFailed.save.v2 -->

*The alert's message when the tags could not be read or saved. Nothing is written then, so the sentence is true as it stands. Until 1.1's copy pass it ended on the system's own description of the failure (`tags.picker.addFailed.save %@`), which the owner left out (answer 410).*

The app couldn’t read or save the tags, so no document was tagged. Try again in a moment.

<!-- END SOURCE: tags.picker.addFailed.save.v2 -->

#### VoiceOver label — Add documents, a section heading, a note block, highlighted…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | CollectionEditorView.iPhoneAddMenu | lines: 1591–1592 | key: collection.add.menu | shared: iOS only -->

Add documents, a section heading, a note block, highlighted passages, or an apparatus block

<!-- END SOURCE: collection.add.menu -->

#### Footer — Search the index, browse volumes, paste citations or…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | CollectionEditorView.addDocumentsSection | lines: 2015–2016 | key: collection.editor.addDocuments.footer -->

Search the index, browse volumes, paste citations or history.state.gov links, or gather a tag. New documents are added to the end of the list.

<!-- END SOURCE: collection.editor.addDocuments.footer -->

#### Field prompt — Overrides the document title in the table of contents and…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.identitySection | lines: 472–473 | key: collection.inspector.titleOverride.caption -->

Overrides the document title in the table of contents and the export heading. Leave blank to use the derived title.

<!-- END SOURCE: collection.inspector.titleOverride.caption -->

#### Field caption — Prints under your title, above the words As published…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.dateLineField | lines: 505–506 | key: collection.inspector.dateLine.caption -->

Prints under your title, above the words As published: and the volume’s own heading and dateline.

<!-- END SOURCE: collection.inspector.dateLine.caption -->

#### Field caption — Not printed: a date line prints only under a title of yours…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.dateLineField | lines: 507–508 | key: collection.inspector.dateLine.withoutTitle -->

Not printed: a date line that you set prints only under a title of yours. Give the document a title to print it.

<!-- END SOURCE: collection.inspector.dateLine.withoutTitle -->

#### Checked notes are included when research notes apply to…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.annotationsSection | lines: 707–708 | key: collection.inspector.note.selectionCaption -->

Selected notes are included when research notes apply to this document. Unselecting every note turns notes off for it.

<!-- END SOURCE: collection.inspector.note.selectionCaption -->

#### Checked passages are included when highlights apply to this…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.annotationsSection | lines: 824–825 | key: collection.inspector.highlight.selectionCaption -->

Selected passages are included when highlights apply to this document. Unselecting every passage turns highlights off for it.

<!-- END SOURCE: collection.inspector.highlight.selectionCaption -->

#### Adds a “See also” line listing cross-referenced documents…
<!-- L44: a key of its own, since its words are new (decision 9's rule for a reworded string): a picker's first choice says what it follows, where it read *Default*. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.overrideControls | lines: 975–976 | key: collection.inspector.override.related.caption.v2 -->

Adds a “See also” line listing cross-referenced documents that are also in this collection.

<!-- END SOURCE: collection.inspector.override.related.caption.v2 -->

#### A setting that follows takes its section’s value where the…
<!-- L44: a key of its own, since its words are new (decision 9's rule for a reworded string): a picker's first choice says what it follows, where it read *Default*. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.overridesSection | lines: 1018–1019 | key: collection.inspector.overrides.caption.v2 -->

“Follow” uses the setting of the section this document is in, or the collection’s if no section sets one. Any other choice applies to this document only, and later changes to the section or collection won’t change it.

<!-- END SOURCE: collection.inspector.overrides.caption.v2 -->

#### Documents in this section follow these settings unless they…
<!-- L44: a key of its own, since its words are new (decision 9's rule for a reworded string): a picker's first choice says what it follows, where it read *Default*. -->
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.sectionDefaultsSection | lines: 1042–1043 | key: collection.inspector.sectionDefaults.caption.v2 -->

Documents in this section adopt these settings as their defaults. You can override them for each document.

<!-- END SOURCE: collection.inspector.sectionDefaults.caption.v2 -->

#### Reorder or delete excerpts in the collection list. Insert…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.excerptsSection | lines: 1182–1183 | key: collection.inspector.excerpts.caption -->

Reorder or delete excerpts in the collection list. Insert new ones from the highlight rows above.

<!-- END SOURCE: collection.inspector.excerpts.caption -->

#### No headnote yet. Edit to write a key takeaway, or generate…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryInspector.swift | CollectionEntryInspector.headnoteCard | lines: 1308–1309 | key: collection.inspector.headnote.empty -->

No headnote yet. Edit to write a key takeaway, or generate a document summary to seed one.

<!-- END SOURCE: collection.inspector.headnote.empty -->

#### Connect a Zotero account to send with your tags & research…
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroCaption | lines: 993–994 | key: export.zotero.send.caption.iosNoAccount | shared: iOS only -->

Connect a Zotero account to send with your tags & research notes. Without one this saves an RIS file, which Zotero can import on a Mac — not on iPhone or iPad.

<!-- END SOURCE: export.zotero.send.caption.iosNoAccount -->

#### Connect a Zotero account to send with your tags & research…
<!-- SOURCE: FRUSExplorer/Collections/CollectionExportSheet.swift | ExportSheetView.zoteroCaption | lines: 996–997 | key: export.zotero.send.caption.macNoAccount | shared: macOS only -->

Connect a Zotero account to send with your tags & research notes. Without one this saves an RIS file for Zotero’s File → Import.

<!-- END SOURCE: export.zotero.send.caption.macNoAccount -->

#### Send to Zotero Library — the Zotero collection made for a collection with no name
<!-- #1497, your decision D16 (2026-09-28): new in lane EXPORT. Only the Zotero send uses it; a file
     export of the same collection keeps "Untitled Collection". -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionExportNaming.zoteroCollectionName | lines: 2716–2717 | key: export.zotero.collection.untitled %@ -->

FRUS Explorer Collection - %@

*(Interpolated with the day of the send, written yyyy-mm-dd in the reader's own time zone.)*

<!-- END SOURCE: export.zotero.collection.untitled %@ -->

#### Collection preview and entry inspector — a Section heading with no text
<!-- #1465, your decision D4 (2026-09-28): the live preview now shows an untitled heading under this
     name, in its body and its Contents, set apart in grey italics; every export leaves the heading
     out, and the editor's own row keeps its "Section heading" prompt. The inspector's identity row
     has always used it. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionEditorNaming.swift | CollectionEditorNaming.untitledSection | lines: 98–98 | key: collection.inspector.section.untitled -->

Untitled section

<!-- END SOURCE: collection.inspector.section.untitled -->

#### Compiled with FRUS Explorer · \(…) document\(…) from \(…)…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | CollectionColophon.text | lines: 1931–1932 | key: export.colophon.line -->

Compiled with FRUS Explorer · \(docCount) document\(docCount == 1 ? "" : "s") from \(volCount) volume\(volCount == 1 ? "" : "s") · \(df.string(from: date))

<!-- END SOURCE: export.colophon.line -->

#### No stored summary for this document — generate one in the…
<!-- L34 (2026-11-27, J10): the live preview's line alone. An export prints nothing for a requested headnote with
     nothing stored, where until L34 all three formats printed these words, meant for the author, to the reader. -->
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionItemHTMLRenderer.headnoteMissingHTML | lines: 696–697 | key: collection.headnote.missing -->

No stored summary for this document — generate one in the document view to fill this headnote.

<!-- END SOURCE: collection.headnote.missing -->

#### Volume not on this server — citation only (#2197)
<!-- SOURCE: FRUSCoreKit/Collections/CollectionItemHTMLRenderer.swift | CollectionItemHTMLRenderer.citationOnlyCardHTML | lines: 653–654 | key: collection.preview.volumeNotDownloaded.server -->

*The note on a citation-only card in a collection's preview where the host keeps its volumes on a server, as the web edition does, in place of the app's “Volume not downloaded — citation only” (`collection.preview.volumeNotDownloaded`). An export prints no such card. The app never prints it.*

Volume not on this server — citation only

<!-- END SOURCE: collection.preview.volumeNotDownloaded.server -->

#### Showing collections from every project, including ones…
<!-- SOURCE: FRUSCoreKit/Collections/CollectionScreenCopy.swift | CollectionScreenCopy.filterBannerShowingAll(projectName:) | lines: 39–40 | key: collections.filterBanner.showingAll | shared: iOS+macOS -->

*The banner over the Collections list while it shows every project's collections. The app moves the period inside the closing quotation mark, so the reader sees “Cold War Berlin.” (row L169, your answer 728).*

Showing collections from every project, including ones outside “\(activeProjectDisplayName)”.

<!-- END SOURCE: collections.filterBanner.showingAll -->

#### Showing collections for “%2$@”. %1$@ other collection is hidden.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionScreenCopy.swift | CollectionScreenCopy.filterBannerFiltered(projectName:hidden:locale:) | lines: 58–59 | key: collections.filterBanner.filtered.withHidden.one %1$@ %2$@ | shared: iOS+macOS -->

*The banner over the Collections list while it shows the active project's collections and hides one other; the next block is the same for more than one. `%2$@` is the project's name and `%1$@` the count, written with its commas. Until row Copy-6m one string built the plural by hand: “— 3 other collections hidden.” The app moves the first period inside the closing quotation mark: “Showing collections for “Cold War Berlin.” 1 other collection is hidden.” (row L169, your answer 728).*

Showing collections for “%2$@”. %1$@ other collection is hidden.

<!-- END SOURCE: collections.filterBanner.filtered.withHidden.one %1$@ %2$@ -->

#### Showing collections for “%2$@”. %1$@ other collections are hidden.
<!-- SOURCE: FRUSCoreKit/Collections/CollectionScreenCopy.swift | CollectionScreenCopy.filterBannerFiltered(projectName:hidden:locale:) | lines: 60–61 | key: collections.filterBanner.filtered.withHidden.many %1$@ %2$@ | shared: iOS+macOS -->

Showing collections for “%2$@”. %1$@ other collections are hidden.

<!-- END SOURCE: collections.filterBanner.filtered.withHidden.many %1$@ %2$@ -->

#### Rename Collection
<!-- SOURCE: FRUSExplorer/Collections/CollectionListView.swift | CollectionRenameAlert.body | lines: 737–737 | key: collection.rename.title -->

*The title of the alert that asks for a collection's new name (#1823): from a row's menu in the Collections list on iPhone and iPad, and from Collection ▸ Rename Collection… on the Mac. Leaving the name empty keeps the old one.*

Rename Collection

<!-- END SOURCE: collection.rename.title -->

#### Delete “\(…)”?
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.title(for:locale:) | lines: 1054–1055 | key: collection.delete.confirm.title.named -->

*The title of the dialog that asks before one collection is deleted (#1823), naming it. It asks wherever a collection is deleted: a row's swipe, its menu or Edit's Delete in the Collections list on iPhone and iPad, and Manage Collections and Collection ▸ Delete Collection… on the Mac. Its message follows the title blocks below.*

Delete “\(name)”?

<!-- END SOURCE: collection.delete.confirm.title.named -->

#### Delete %@ collection?
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.title(for:locale:) | lines: 1059–1059 | key: collection.delete.confirm.title.one -->

*The count form of the title for one collection. The dialog names a single collection instead (the block above), so this form is the grammar's and is not drawn today.*

Delete %@ collection?

<!-- END SOURCE: collection.delete.confirm.title.one -->

#### Delete %@ collections?
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.title(for:locale:) | lines: 1060–1060 | key: collection.delete.confirm.title.many -->

*The title when Edit's Delete in the Collections list on iPhone and iPad deletes several collections at once; `%@` is the count, grouped for the reader's locale.*

Delete %@ collections?

<!-- END SOURCE: collection.delete.confirm.title.many -->

#### Delete Collection?
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.title(for:locale:) | lines: 1050–1050 | key: collection.delete.confirm.title.none -->

*What the title reads for the moment the dialog takes to close after its Delete, once there is nothing left for it to name.*

Delete Collection?

<!-- END SOURCE: collection.delete.confirm.title.none -->

#### Its section headings, note blocks and headnotes go with it…
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.message(count:) | lines: 1069–1070 | key: collection.delete.confirm.message.one -->

*The dialog's message when one collection would go. A collection's headings, note blocks and headnotes are the reader's own writing, and the delete reaches every device, which is why the dialog asks at all.*

Its section headings, note blocks and headnotes go with it, on your other devices too once they sync. The documents in it, and your notes and highlights on them, stay.

<!-- END SOURCE: collection.delete.confirm.message.one -->

#### Their section headings, note blocks and headnotes go with them…
<!-- SOURCE: FRUSExplorer/Models/Collection.swift | CollectionDeletion.message(count:) | lines: 1071–1072 | key: collection.delete.confirm.message.many -->

*The dialog's message when several collections would go.*

Their section headings, note blocks and headnotes go with them, on your other devices too once they sync. The documents in them, and your notes and highlights on them, stay.

<!-- END SOURCE: collection.delete.confirm.message.many -->

#### Delete Note Block?
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.title(for:) | lines: 442–442 | key: collection.entry.delete.confirm.title.prose -->

*The title of the dialog that asks before a note block with text is deleted from a collection's outline (L19, #1919), in the form of the collection's own delete dialog above: by a swipe or Edit's delete on iPhone and iPad, and by its trash on the Mac. A row that holds nothing of the reader's — an empty note block, a heading with no section defaults, a document at its defaults, a passage, an apparatus block — goes at once. Its button is Delete Note Block, and the first message below follows the title.*

Delete Note Block?

<!-- END SOURCE: collection.entry.delete.confirm.title.prose -->

#### Delete Heading?
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.title(for:) | lines: 444–444 | key: collection.entry.delete.confirm.title.heading -->

*The title when the row is a heading that sets defaults for its section's documents, deleted alone: by a swipe or Edit's delete, Delete Heading Only, or the Mac's trash. Its button is Delete Heading.*

Delete Heading?

<!-- END SOURCE: collection.entry.delete.confirm.title.heading -->

#### Remove Document?
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.title(for:) | lines: 446–446 | key: collection.entry.delete.confirm.title.document -->

*The title when the row is a document with a headnote, or with settings of its own in the collection: a title, a body depth, an override, a headnote setting, or a choice of its notes or highlights. Its button is Remove Document.*

Remove Document?

<!-- END SOURCE: collection.entry.delete.confirm.title.document -->

#### Its text goes with it, on your other devices too…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.message(for:) | lines: 466–467 | key: collection.entry.delete.confirm.message.prose -->

*The message under Delete Note Block?. Nothing undoes a collection row's deletion, and it reaches the reader's other devices, which is why the dialog asks.*

Its text goes with it, on your other devices too once they sync.

<!-- END SOURCE: collection.entry.delete.confirm.message.prose -->

#### Its section defaults go with it, on your other devices…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.message(for:) | lines: 469–470 | key: collection.entry.delete.confirm.message.heading -->

*The message under Delete Heading?.*

Its section defaults go with it, on your other devices too once they sync. The entries under it stay.

<!-- END SOURCE: collection.entry.delete.confirm.message.heading -->

#### Its headnote and its settings in this collection go with it…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.message(for:) | lines: 472–473 | key: collection.entry.delete.confirm.message.headnote -->

*The message under Remove Document? when the document has a headnote, which goes with its row.*

Its headnote and its settings in this collection go with it, on your other devices too once they sync. The document, and your notes and highlights on it, stay.

<!-- END SOURCE: collection.entry.delete.confirm.message.headnote -->

#### Its settings in this collection go with it, on your other…
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionEntryDeletion.message(for:) | lines: 475–476 | key: collection.entry.delete.confirm.message.settings -->

*The message under Remove Document? when the document has settings of its own and no headnote.*

Its settings in this collection go with it, on your other devices too once they sync. The document, and your notes and highlights on it, stay.

<!-- END SOURCE: collection.entry.delete.confirm.message.settings -->

#### Delete Section — the alert’s message
<!-- SOURCE: FRUSExplorer/Collections/CollectionEntryRows.swift | CollectionHeadingRow.deleteSectionMessage(entries:) | lines: 1566–1573 | keys: collection.section.delete.confirm.message.none, collection.section.delete.confirm.message.one, collection.section.delete.confirm.message.many -->

**None:** Deletes this heading. It contains no entries.

**One:** Deletes this heading and the %@ entry it contains.

**More:** Deletes this heading and the %@ entries it contains.

<!-- END SOURCE: collection.section.delete.confirm.message -->

#### No content yet. Use the Add menu in the toolbar to add…
<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | CollectionDetailPane.documentsSection | lines: 1678–1679 | key: collection.documents.empty | shared: macOS only -->

No content yet. Use the Add menu in the toolbar to add documents, headings, notes, and apparatus.

<!-- END SOURCE: collection.documents.empty -->

#### Tooltip — Export this collection as a PDF, HTML page, or Word…
<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | CollectionDetailPane.toolbarContent | lines: 2137–2138 | key: collection.toolbar.export.help | shared: macOS only -->

Export this collection as a PDF, HTML page, or Word document — includes document text and any attached research notes

<!-- END SOURCE: collection.toolbar.export.help -->

#### Tooltip — Show this document’s notes, highlights, tags, and…
<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | MacEntryRow.body | lines: 2606–2607 | key: collection.entry.inspect.help | shared: macOS only -->

Show this document’s notes, highlights, tags, and provenance in the inspector panel — click again to close it

<!-- END SOURCE: collection.entry.inspect.help -->

#### VoiceOver label — Open in Reader
<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | MacEntryRow.body | lines: 2622–2623 | key: collection.entry.openInApp.accessibility | shared: macOS only -->

*The name of a document row's book, which opens the document in the reader (L92; the owner's "Distinct icons", answer 149).*

Open in Reader

<!-- END SOURCE: collection.entry.openInApp.accessibility -->

#### VoiceOver label — Open on history.state.gov
<!-- SOURCE: FRUSExplorer/Collections/MacCollectionManagerView.swift | MacEntryRow.body | lines: 2639–2640 | key: collection.entry.openExternal.accessibility | shared: macOS only -->

*The name of a document row's globe, which opens the document on history.state.gov in the browser (L92; answer 149).*

Open on history.state.gov

<!-- END SOURCE: collection.entry.openExternal.accessibility -->

#### Error message — This collection was made with a newer version of FRUS…
<!-- SOURCE: FRUSCoreKit/Collections/NativeCollectionFormat.swift | NativeCollectionError.errorDescription | lines: 517–518 | key: collection.import.error.version -->

This collection was made with a newer version of FRUS Explorer (format \(version)). Update the app to open it.

<!-- END SOURCE: collection.import.error.version -->

#### %@, footnote (no printed number recorded).
<!-- SOURCE: FRUSCoreKit/TripPacket/TripPacketExporter.swift | TripPacketExporter.footnoteLine | lines: 1417–1418 | key: archiveVisit.seeding.footnote.unrecorded %@ -->

%@, footnote (no printed number recorded).

*Interpolated with the document's citation, less its own closing period (#1392) — so the period after the parenthesis is the line's only closing period (the citation keeps any periods inside it, such as “Washington, D.C.”). Keep the placeholder.*

<!-- END SOURCE: archiveVisit.seeding.footnote.unrecorded %@ -->

#### %@, footnote %@.
<!-- SOURCE: FRUSCoreKit/TripPacket/TripPacketExporter.swift | TripPacketExporter.footnoteLine | lines: 1421–1422 | key: archiveVisit.seeding.footnote.printed %@ %@ -->

%@, footnote %@.

*Interpolated with the document's citation, less its own closing period (#1392), and then the footnote number the volume printed — so the final period is the line's only closing period (the citation keeps any periods inside it, such as “Washington, D.C.”). Keep both placeholders.*

<!-- END SOURCE: archiveVisit.seeding.footnote.printed %@ %@ -->

#### [Describe your research topic in one or two sentences…
<!-- SOURCE: FRUSCoreKit/TripPacket/TripPacketModel.swift | TripPacketTopicSentence | lines: 50–51 | key: packet.topic.placeholder -->

[Describe your research topic in one or two sentences, as narrowly and specifically as you can. NARA asks for a succinct description, never “everything you have.”]

<!-- END SOURCE: packet.topic.placeholder -->

#### This Zotero key lacks write access to your library. Create…
<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIModels.swift | ZoteroAPIError.errorDescription | lines: 208–209 | key: zotero.error.permissions -->

This Zotero key lacks write access to your library. Create a key with write and notes permission.

<!-- END SOURCE: zotero.error.permissions -->

#### Zotero’s answer couldn’t be read

<!-- SOURCE: FRUSCoreKit/Zotero/ZoteroAPIModels.swift | ZoteroAPIError.errorDescription | lines: 218–219 | key: zotero.error.decoding | shared: iOS+macOS (single edit point) -->

Zotero returned a response the app couldn’t read.

<!-- END SOURCE: zotero.error.decoding -->
