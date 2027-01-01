# EditableContent — Settings & app-wide messages

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers parts of §6, §18.13–§18.15, parts of §14. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 546 blocks · no ⚑ wording issues

✓ #1476 written in by lane STOR at Volumes & Storage (Library) · ✓ the five two-text keys settled 2026-10-01 (18.15 One key, one text (#1483), its last part) · ✓ the Privacy Policy's sentences on turning iCloud off for the app, answered and written into the policy 2026-11-29 (iCloud Sync, Settings Sync & Privacy)

---

## 6. Settings, Tips & Collections

*Explanatory footers in Settings — the ones that tell a reader what a control costs or protects, across the four groups (Library · Research · Reading & Search · System). Functional and error strings are intentionally excluded. Also the discovery tips and the Collections native-export explanation. Strings shared across platforms via one localization key are marked; where the two platforms genuinely say different things (the Volumes & Storage hub is still two views, and search logging differs by platform) each is a separate edit point and says so.*

---

### iCloud Sync, Settings Sync & Privacy

#### Settings-sync toggle detail
<!-- S-5b made the "single edit point" claim on the three keys below actually true: the macOS Sync pane used to hardcode its own near-identical copy (and had drifted — "shares those settings" vs "shares the settings above"). Both platforms now render `SyncSettingsSection`. -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SyncSettingsSection.rows | lines: 1632–1633 | key: settings.sync.toggle.detail | shared: iOS+macOS (single edit point) -->

Word Cloud’s filters, thresholds, and hidden words; your citation style; how documents open; and Log Research Sessions.

<!-- END SOURCE: settings.sync.toggle.detail -->

#### Settings-sync unavailable notice
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SyncSettingsSection.rows | lines: 1644–1645 | key: settings.sync.unavailable | shared: iOS+macOS (single edit point) -->

The app couldn’t open your iCloud data when it started, so you can’t turn this on now. Quit the app and open it again.

<!-- END SOURCE: settings.sync.unavailable -->

#### iCloud Sync section footer
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SyncSettingsSection.footerText | lines: 1654–1655 | key: settings.sync.footer | shared: iOS+macOS (single edit point) -->

Your research syncs through iCloud whether this is on or off. The switch is only for the settings above. When you turn it on, this device takes any settings already in iCloud, and shares its own changes with your other devices that have it on.

<!-- END SOURCE: settings.sync.footer -->

#### The Privacy Policy's iCloud paragraph — what turning iCloud off for the app does (a document's, not app copy)
<!-- Added 2026-11-29 by the iCloud-off check, and written into the policy the same day on the owner's word. The app does not ship these sentences: they are the Privacy Policy's, a document of record. Their copies are Docs/Privacy-Policy.md (the source), Docs/Website/privacy.html, Planning/website-drafts/paste/privacy.txt and Planning/website-drafts/page-drafts.html; Scripts/build_website_pages.py and Planning/website-drafts/build_paste.py write the last three from the first. -->

<!-- SOURCE: Docs/Privacy-Policy.md | ## iCloud, its first paragraph | lines: 36 | key: privacy-policy.icloud.turned-off (a document's sentences, not a localization key) -->

If you turn off iCloud for FRUS Explorer in your device's iCloud settings, your research is removed from that device. What has reached iCloud stays there and on your other devices, and returns when you turn iCloud on for the app on that device again. What you add while iCloud is off stays on the device, and syncs when you turn it on.

<!-- END SOURCE: privacy-policy.icloud.turned-off -->

*Answered 2026-11-29: "Say what it does", the session's draft word for word, "Now, before 1.1" (the owner's answers 60 and 61 of the day). These sentences replaced "To keep your research on one device, turn off iCloud for FRUS Explorer in your device's iCloud settings.", which the iCloud-off check found said the opposite of what the switch does: turning it off removed the research from the device (`Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md` §7). Not tried: a change made offline that had not reached iCloud when the switch went off, which by the log would be lost. The live page changes when the owner publishes it.*

### After an Update — the storage hubs' post-update summary (R-5 P2)

One shared section mounted by both storage hubs. It says, per updated volume, how many changed
documents carry the reader's research and splits them by what moved. Numbers are interpolated
where `%lld` appears.

#### Section header
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 144–144 | key: settings.updateReview.header | shared: iOS+macOS (single edit point) -->

After an Update

<!-- END SOURCE: settings.updateReview.header -->

#### Section footer
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 149–150 | key: settings.updateReview.footer.v3 | shared: iOS only (the macOS wording is the next block) -->

When a volume update changes a document that carries your research (a note, tag, highlight, quotation, collection, summary, or Archives Visit), Research lists it under “Changed by an update.” Open it to see what changed.

<!-- END SOURCE: settings.updateReview.footer.v3 -->

#### Nothing waiting — label
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 109–110 | key: settings.updateReview.none.label | shared: iOS+macOS (single edit point) -->

No changes waiting

<!-- END SOURCE: settings.updateReview.none.label -->

#### Nothing waiting — detail
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 111–112 | key: settings.updateReview.none.detail | shared: iOS+macOS (single edit point) -->

There are no changes from volume updates for you to review.

<!-- END SOURCE: settings.updateReview.none.detail -->

#### Summary row — label
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 116–117 | key: settings.updateReview.summary.label | shared: iOS+macOS (single edit point) -->

Updates changed documents

<!-- END SOURCE: settings.updateReview.summary.label -->

#### Summary row — detail
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 318–353| keys: settings.updateReview.summary.detail.one, settings.updateReview.summary.detail.many, settings.updateReview.summary.volumes.one, settings.updateReview.summary.volumes.many, settings.updateReview.summary.yours.it, settings.updateReview.summary.yours.it.none, settings.updateReview.summary.yours.none, settings.updateReview.summary.yours.one, settings.updateReview.summary.yours.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ document changed in %2$@. %3$@

**More:** %1$@ documents changed in %2$@. %3$@

*(Interpolated with the changed documents, then their volumes and the sentence that says how many of them carry your research.)*

**The updated volumes (`%2$@`), one / more:** %@ updated volume / %@ updated volumes

**Your research (`%3$@`), for one changed document, yours / not:** It carries your research. / It doesn’t carry your research.

**…for several, none of them yours:** None of them carry your research.

**…for several, some of them yours, one / more:** %@ of them carries your research. / %@ of them carry your research.

<!-- END SOURCE: settings.updateReview.summary -->

#### Volume row — lead
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 376–379 | keys: settings.updateReview.volume.lead.one, settings.updateReview.volume.lead.many | shared: iOS+macOS (single edit point) -->

**One:** %1$@ of %2$@ carries your research

**More:** %1$@ of %2$@ carry your research *(followed by a colon and the non-zero parts below, or a full stop when none apply)*

<!-- END SOURCE: settings.updateReview.volume.lead.one/.many -->

#### Volume row — part: text
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 364–365 | key: settings.updateReview.part.body %lld | shared: iOS+macOS (single edit point) -->

%lld with changed text

<!-- END SOURCE: settings.updateReview.part.body %lld -->

#### Volume row — part: apparatus
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 368–369 | key: settings.updateReview.part.apparatus %lld | shared: iOS+macOS (single edit point) -->

%lld with changed footnotes, source note, or heading

<!-- END SOURCE: settings.updateReview.part.apparatus %lld -->

#### Volume row — part: gone
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 372–373 | key: settings.updateReview.part.vanished %lld | shared: iOS+macOS (single edit point) -->

%lld no longer in the volume

<!-- END SOURCE: settings.updateReview.part.vanished %lld -->

#### More volumes
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 130–133 | keys: settings.updateReview.more.one, settings.updateReview.more.many | shared: iOS+macOS (single edit point) -->

**One / several:** And %@ more volume with changes to documents that carry your research. / And %@ more volumes with changes to documents that carry your research.

<!-- END SOURCE: settings.updateReview.more.one/.many -->

#### Loading
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 139–139 | key: settings.updateReview.loading | shared: iOS+macOS (single edit point) -->

Checking for changed documents…

<!-- END SOURCE: settings.updateReview.loading -->

#### Open Research button
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 298–298 | key: settings.updateReview.openResearch | shared: iOS+macOS (single edit point) -->

Open Research

<!-- END SOURCE: settings.updateReview.openResearch -->

### After an Update — per-volume Mark Reviewed (R-5 P3)

#### Row button
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 212–212 | key: settings.updateReview.markVolumeReviewed | shared: iOS+macOS (single edit point) -->

*Since row L186 it stands on the line “Updates changed documents” too, while no changed document carries the reader’s research. There it asks nothing first (your answer 944).*

Mark Reviewed

<!-- END SOURCE: settings.updateReview.markVolumeReviewed -->

#### Dialog title
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 222–225 | keys: settings.updateReview.markVolume.title.one, settings.updateReview.markVolume.title.many | shared: iOS+macOS (single edit point) -->

**One:** Mark %@ changed document as reviewed?

**More:** Mark %@ changed documents as reviewed?

<!-- END SOURCE: settings.updateReview.markVolume.title.one/.many -->

#### Dialog confirm
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 230–230 | key: settings.updateReview.markVolume.confirm | shared: iOS+macOS (single edit point) -->

Mark Reviewed

<!-- END SOURCE: settings.updateReview.markVolume.confirm -->

#### Dialog cancel
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 235–235 | key: settings.updateReview.markVolume.cancel | shared: iOS+macOS (single edit point) -->

Cancel

<!-- END SOURCE: settings.updateReview.markVolume.cancel -->

#### Dialog message
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | lines: 239–240 | key: settings.updateReview.markVolume.message.v2 | shared: iOS+macOS (single edit point) -->

This marks every changed document in the volume as reviewed. With iCloud sync it reaches your other devices too, a few seconds after they next sync or when they next open. Highlights stay flagged until you confirm each one, and the next update re-opens anything that changes again.

<!-- END SOURCE: settings.updateReview.markVolume.message.v2 -->

### After an Update — the documents an update added (row L186)

*A volume that gained documents has a row of its own in After an Update, above the changed ones: its title, and how many came. The row opens their list, under the headings the volume prints. The list is a page on iPhone and iPad, and a sheet on the Mac.*

#### Volume row — how many came
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | NewDocumentsCopy.count | lines: 438–439 | keys: settings.updateReview.new.count.one, settings.updateReview.new.count.many | shared: iOS+macOS (single edit point) -->

**One / several:** %@ new document / %@ new documents

<!-- END SOURCE: settings.updateReview.new.count.one/.many -->

#### The list's title
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | NewDocumentsCopy.title | lines: 425–425 | key: settings.updateReview.new.title | shared: iOS+macOS (single edit point) -->

New Documents

<!-- END SOURCE: settings.updateReview.new.title -->

#### Under the volume's title — what added them
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | NewDocumentsCopy.added | lines: 451–457 | keys: settings.updateReview.new.added.one, settings.updateReview.new.added.many, settings.updateReview.new.added.updates | shared: iOS+macOS (single edit point) -->

**One document:** A volume update added this document.

**Several, from one update:** A volume update added these %@ documents.

**Several, from more than one update:** Volume updates added these %@ documents.

<!-- END SOURCE: settings.updateReview.new.added -->

#### The button that puts the list away
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | NewDocumentsCopy.markReviewed | lines: 427–427 | key: settings.updateReview.new.markReviewed | shared: iOS+macOS (single edit point) -->

Mark Reviewed

<!-- END SOURCE: settings.updateReview.new.markReviewed -->

#### What the button does
<!-- SOURCE: FRUSExplorer/Settings/VolumeUpdateReviewSection.swift | NewDocumentsCopy.footer | lines: 429–430 | key: settings.updateReview.new.footer | shared: iOS+macOS (single edit point) -->

Mark Reviewed takes this list out of After an Update. With iCloud sync, it goes from your other devices too.

<!-- END SOURCE: settings.updateReview.new.footer -->

### Volumes & Storage (Library)

<!-- The merged Library destination. Replaces the retired Volume Updates and Storage & Backup subsections, whose keys (`settings.volumes.updates.footer`, `settings.storage.aggregate.footer`, `settings.storage.backup.note`) went with the panes S-2b/S-2c deleted. The hub is still TWO views — VolumesStorageHubView.swift for iOS, MacVolumesStorageHub.swift for macOS — so each footer below is a separate edit point unless noted. -->

#### Keeping Current footer

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection footer | lines: 79–80 | key: settings.hub.keepingCurrent.footer | shared: iOS+macOS (single edit point since #1660, when the two hubs' sections became one shared view) -->

Updating re-downloads and re-indexes a volume. Your notes, highlights, tags, and summaries are preserved.

<!-- END SOURCE: settings.hub.keepingCurrent.footer -->

#### Check for Corrections — nothing differs

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.body | lines: 70–71 | key: settings.hub.corrections.upToDate.detail | shared: iOS+macOS (single edit point) -->

Your volumes in the app’s catalog match their published copies.

<!-- END SOURCE: settings.hub.corrections.upToDate.detail -->

#### Under Check for Corrections, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.listButtons | lines: 166–167 | key: settings.hub.corrections.detail | shared: iOS only (iPhone and iPad) -->

Lists your volumes that differ from the published copies.

<!-- END SOURCE: settings.hub.corrections.detail -->

#### Check for Corrections, on the Mac — its name to VoiceOver

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.listButtons | lines: 122–123 | key: settings.hub.corrections.a11y | shared: macOS only -->

Check your volumes against the published copies

<!-- END SOURCE: settings.hub.corrections.a11y -->

#### Keeping Current — an update's progress, and why a check could not run (#1660)

*Since build 51 (#1660, the owner's answers of 2026-10-16) a listed volume's row stays after Update or Update All and shows where its update stands; a failed update offers Retry with its reason; a side-loaded copy's row says Update replaces it; and when the published list cannot be read, a row under the two buttons says why. One shared view on every platform, so each block below is a single edit point.*

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentModel.swift | KeepingCurrentCopy | lines: 375–391 | keys: settings.hub.corrections.status.queued, settings.hub.corrections.status.downloading, settings.hub.corrections.status.alreadyDownloading, settings.hub.corrections.status.indexing, settings.hub.corrections.status.updated, settings.hub.corrections.retry | shared: iOS+macOS (single edit point) -->

**Waiting in the queue:** Queued

**Downloading:** Downloading…

**A download of the volume was already under way:** Already downloading…

**Re-indexing:** Indexing…

**Done:** Updated

**A failed row's button:** Retry

<!-- END SOURCE: settings.hub.corrections.status -->

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentModel.swift | KeepingCurrentCopy.sideloaded | lines: 394–395 | key: settings.hub.corrections.sideloaded | shared: iOS+macOS (single edit point) -->

You added this copy from your own file. Update replaces it with the published volume.

<!-- END SOURCE: settings.hub.corrections.sideloaded -->

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentModel.swift | KeepingCurrentCopy.failure(_:) | lines: 404–437 | keys: settings.hub.corrections.failed.offline, settings.hub.corrections.failed.timedOut, settings.hub.corrections.failed.server, settings.hub.corrections.failed.dropped, settings.hub.corrections.failed.unreachable, settings.hub.corrections.failed.noSpace, settings.hub.corrections.failed.other.v2, settings.hub.corrections.failed.indexing.noSpace, settings.hub.corrections.failed.indexing.v2, settings.hub.corrections.failed.noURL | shared: iOS+macOS (single edit point) -->

**No connection:** The download failed because this device isn’t connected to the internet.

**Timed out:** The download took too long, so the app stopped it. Try again on a steadier connection.

**GitHub sent no volume:** The download failed because GitHub didn’t send the volume.

**The connection dropped partway:** The download failed because the connection dropped. Try again.

**GitHub couldn’t be reached:** The download failed because the app couldn’t reach GitHub. Check your connection and try again.

**No space for the file:** The download failed because there isn’t enough space on this device. Free up some space, then try again.

**Any other cause:** The download failed. Try again.

**It downloaded, and there’s no space to index it:** The volume downloaded, but there isn’t enough space on this device to index it. Free up some space, then choose Retry.

**It downloaded, and couldn’t be indexed:** The volume downloaded, but the app couldn’t index it. Choose Retry to download and index it again.

**No catalogue address (not expected, since every listed volume has one):** This volume has no published copy to download.

*(The first three you picked on December 6, 2026. The rest are yours of December 29, 2026 (977), and until then ended in the system’s own words for the error.)*

<!-- END SOURCE: settings.hub.corrections.failed -->

*L20 (#1920, HCD-3): a volume's own page shows the download lines above, with **Retry** (`settings.hub.corrections.retry`) in Download Volume's place, when its download fails with its retries spent, on iPhone and iPad and in the Mac's Corpus Browser, and VoiceOver hears the line as it arrives. Until L20 such a download vanished, and the Mac's page stayed on Downloading….*

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentModel.swift | KeepingCurrentCopy.listProblem(_:) | lines: 442–466 | keys: settings.hub.corrections.listProblem, settings.hub.corrections.listProblem.offline, settings.hub.corrections.listProblem.rateLimited, settings.hub.corrections.listProblem.rateLimited.noTime, settings.hub.corrections.listProblem.server, settings.hub.corrections.listProblem.unreachable, settings.hub.corrections.listProblem.unreadable.v2 | shared: iOS+macOS (single edit point) -->

**The row’s label:** Couldn’t read the published list

**Offline:** This device is offline. Checking compares your volumes with the list on GitHub.

**GitHub’s request limit, when it says when it lifts:** GitHub limits how often it answers one network, and this network has reached the limit. Try again after \(time).

**GitHub’s request limit, when it does not:** GitHub limits how often it answers one network, and this network has reached the limit. Try again later.

**GitHub answered with an error:** GitHub answered with error \(status). Try again later.

**GitHub couldn’t be reached:** The app couldn’t reach GitHub, which has the list. Check your connection and try again.

**What GitHub sent isn’t the list:** The app couldn’t read what GitHub sent. Try again later.

<!-- END SOURCE: settings.hub.corrections.listProblem -->

<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentRow.control | lines: 275–280 | keys: settings.hub.corrections.update.a11y, settings.hub.corrections.retry.a11y | shared: iOS+macOS (single edit point) -->

**VoiceOver, a row's Update:** Update \(volumeId)

**VoiceOver, a row's Retry:** Retry the update of \(volumeId)

<!-- END SOURCE: settings.hub.corrections.rowButtons -->

#### Storage & Index footer

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | storageAndIndexSection footer | lines: 580–581 | key: settings.hub.storageIndex.footer | shared: iOS (macOS carries the same text separately) -->

Removing volumes or rebuilding the index doesn’t touch your notes, highlights, or tags. The whole series takes about 3.3 GB for its volumes, and 3 to 3.5 GB for its search index.

<!-- END SOURCE: settings.hub.storageIndex.footer -->

*Measured on two full libraries at index version 74 (L20, #1920): 3.34 GB of XML and an index of 2.88 GB as first built, 3.57 GB after a re-index, whose free pages Compact Database returns. The 9–10 GB this said until then was measured on 2026-05-31, and the index has shrunk since.*

#### Cancel All — the button, the question it asks first, and the Mac's queue line

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy (Cancel All) | lines: 53–77 | keys: settings.hub.active.cancelAll, settings.hub.active.queueLine, settings.hub.active.cancelAll.title, settings.hub.active.cancelAll.message, settings.hub.active.cancelAll.confirm, settings.hub.active.cancelAll.keep | shared: iOS+macOS (single edit point) -->

**The button:** Cancel All

**The Mac hub's queue line, while anything is queued:** \(volumes(count)) in the download queue

**The question it asks first:** Stop downloading \(volumes(count))?

**Its message:** Volumes already on this device stay. Use “Download from GitHub…” to download the others later.

**Its buttons:** Cancel All Downloads · Keep Downloading

<!-- END SOURCE: settings.hub.active.cancelAll -->

*L20 (#1920): on iPhone and iPad the button sits above Active Downloads' rows when more than one volume is queued, each row keeping its own Cancel; on the Mac, which lists no queue, it sits on the queue line under Download from GitHub… and Sideload XML File…. \(volumes(count)) reads "1 volume" or "553 volumes". Reset This Device and Erase Everything stop every download too, with no question of their own, since each already asks; so does Back from onboarding's Ready step.*

#### Rebuild From Scratch — confirmation message

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.rebuildMessage(_:) | lines: 98–99 | key: settings.hub.rebuild.message.v3 %@ | shared: iOS+macOS (single edit point) -->

The app deletes its search index and builds it again by rereading the %@ you have. The index holds document text, cross-references, page numbers, dates, and the people named in each document.

Your notes, highlights, summaries, collections, and tags are kept.

<!-- END SOURCE: settings.hub.rebuild.message.v3 %@ -->

*%@ is “12 volumes”. With none, the button is dimmed, unless the index itself wouldn’t open; then it asks:*

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.rebuildMessage(_:) | lines: 95–96 | key: settings.hub.rebuild.message.none | shared: iOS+macOS (single edit point) -->

The app deletes its search index and starts a new one. Your notes, highlights, summaries, collections, and tags are kept.

<!-- END SOURCE: settings.hub.rebuild.message.none -->

#### Rebuild From Scratch — the lines under the button, when the app couldn’t open its index

*L173 (your answer 799). The button tries the old index once more before it replaces it. The first pair shows when no new index could be made, and the second when the old one opened after all, so the app has to say that it did neither thing the reader confirmed. The line goes when the reader leaves the page or presses the button again. You were told of both pairs on 2026-12-22, and not asked.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | SearchIndexToRebuild.statusRow | lines: 539–540 | key: settings.hub.rebuild.notMade | shared: iOS+macOS (single edit point) -->

The app couldn’t build a new search index

<!-- END SOURCE: settings.hub.rebuild.notMade -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | SearchIndexToRebuild.statusRow | lines: 541–542 | key: settings.hub.rebuild.notMade.detail | shared: iOS+macOS (single edit point) -->

Nothing was deleted. Make sure this device has free space, then choose Rebuild From Scratch again.

<!-- END SOURCE: settings.hub.rebuild.notMade.detail -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | SearchIndexToRebuild.statusRow | lines: 546–547 | key: settings.hub.rebuild.kept | shared: iOS+macOS (single edit point) -->

The search index opened this time, so the app kept it

<!-- END SOURCE: settings.hub.rebuild.kept -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | SearchIndexToRebuild.statusRow | lines: 548–549 | key: settings.hub.rebuild.kept.detail | shared: iOS+macOS (single edit point) -->

Nothing was deleted or rebuilt.

<!-- END SOURCE: settings.hub.rebuild.kept.detail -->

#### Free Up Space — removal confirmation

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | MacManageStorageSheet / FreeUpSpaceSheet confirmation | lines: 1767–1768 | key: settings.hub.freeUp.confirm.message | shared: iOS+macOS (single edit point — the Mac adopted these keys when its missing confirmation was added) -->

The app deletes these volumes’ files and their part of the search index. Any highlights and tags on them are kept, and you can download the volumes again.

<!-- END SOURCE: settings.hub.freeUp.confirm.message -->

#### Free Up Space — size-estimate note

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | FreeUpSpaceSheet | lines: 1727–1728 | key: settings.hub.freeUp.estimateNote | shared: iOS (macOS carries the same text separately) -->

Each size is the volume’s files plus an estimate of its share of the search index. Removing one volume frees only its files. With two or more, the app frees the index’s share too.

<!-- END SOURCE: settings.hub.freeUp.estimateNote -->

#### Free Up Space… — nothing chosen yet

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacManageStorageSheet.body | lines: 1787–1788 | key: settings.hub.freeUp.selectPrompt | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

Select volumes to see how much space they take.

<!-- END SOURCE: settings.hub.freeUp.selectPrompt -->

#### Free Up Space… — what the chosen volumes would free

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacManageStorageSheet.body | lines: 1793–1794 | key: settings.hub.freeUp.recovery | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

Frees up to about \(ByteCountFormatter.string(fromByteCount: Int64(plan.estimatedRecovery(for: selected)), countStyle: .file))

<!-- END SOURCE: settings.hub.freeUp.recovery -->

#### Free Up Space…, on the Mac — while it removes them

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacManageStorageSheet.body | lines: 1840–1841 | key: settings.hub.freeUp.removing | shared: macOS only -->

Removing volumes…

<!-- END SOURCE: settings.hub.freeUp.removing -->

#### Under Free Up Space…, on iPhone and iPad, with no volume to list

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | VolumesStorageHubView.freeUpSpaceDetail | lines: 589–590 | key: settings.hub.freeUp.detail.none | shared: iOS only (iPhone and iPad) -->

No volumes to remove. This lists only volumes the app can download again that have no notes, collections, or summaries.

<!-- END SOURCE: settings.hub.freeUp.detail.none -->

#### Needs Attention footer

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.interruptedFooter(_:) | lines: 87–88 | key: settings.hub.interrupted.footer.v2 | shared: iOS+macOS (single edit point) -->

The app didn’t finish indexing these volumes, so a search may miss some of their documents. Re-index them one at a time, or all at once.

<!-- END SOURCE: settings.hub.interrupted.footer.v2 -->

#### Needs Attention — a volume’s row

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacVolumesStorageHub.needsAttentionSection | lines: 451–452 | key: settings.hub.interrupted.row | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

Indexing didn’t finish.

<!-- END SOURCE: settings.hub.interrupted.row -->

#### Needs Attention — the button for all of them

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacVolumesStorageHub.needsAttentionSection | lines: 479–480 | key: settings.hub.interrupted.all | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

Re-index All

<!-- END SOURCE: settings.hub.interrupted.all -->

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.interruptedFooter(_:), for one volume | lines: 85–86 | key: settings.hub.interrupted.footer.one | shared: iOS+macOS (single edit point) -->

The app didn’t finish indexing this volume, so a search may miss some of its documents. Re-index it to search all of it.

<!-- END SOURCE: settings.hub.interrupted.footer.one -->


#### Hero summary line, and the Measuring… placeholder (#1476)

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | key: settings.hub.summary.downloaded %lld %lld | LibraryStatusSummary.text | shared: iOS+macOS (single edit point) -->

%lld of %lld downloaded

<!-- END SOURCE: settings.hub.summary.downloaded %lld %lld -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | key: settings.hub.summary.nothingYet | LibraryStatusSummary.text | shared: iOS+macOS (single edit point) -->

nothing indexed yet

<!-- END SOURCE: settings.hub.summary.nothingYet -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | key: settings.hub.summary.someIndexed %lld | LibraryStatusSummary.text | shared: iOS+macOS (single edit point) -->

%lld not yet indexed

<!-- END SOURCE: settings.hub.summary.someIndexed %lld -->

*The hero states no measurement it has not taken (#1476, your 2026-09-30 wording). Until the first
measurement lands its size reads the dash below and its sentence “Measuring…”, and VoiceOver reads the
dash as that sentence. After a measurement fails with no earlier one to show, the dash and “Could not
measure storage”, the words of the failure row beneath it, which the Mac now shows too. A re-measure
that fails keeps the last figures beside that row. A measured library that really is empty keeps
“0 of 553 downloaded · nothing indexed yet”. While volumes are removed they are counted in neither
“downloaded” nor “not yet indexed” but in their own clause, after the index clause and before the
attention clause: “29 of 553 downloaded · all indexed · 1 being removed · nothing needs attention”.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | LibraryStatusSummary.text | lines: 147–148 | key: settings.hub.summary.removing.one | shared: iOS+macOS (single edit point) -->

1 being removed

<!-- END SOURCE: settings.hub.summary.removing.one -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | LibraryStatusSummary.text | lines: 150–151 | key: settings.hub.summary.removing %lld | shared: iOS+macOS (single edit point) -->

%lld being removed

<!-- END SOURCE: settings.hub.summary.removing %lld -->

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | key: settings.hub.loading | the Downloaded section while measuring; also the hero's sentence while measuring, which VoiceOver reads for its dash too (`DownloadedVolumesListModel.heroContent`) | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift, FRUSExplorer/Settings/StorageHubModel.swift -->

Measuring…

<!-- END SOURCE: settings.hub.loading -->

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | StorageHeroContent.unmeasuredValue | lines: 322–322 | key: settings.hub.hero.unmeasured | shared: iOS+macOS (single edit point) — the hero's size before a measurement, or after one fails with no earlier one -->

—

<!-- END SOURCE: settings.hub.hero.unmeasured -->

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | DownloadedVolumesListModel.heroContent | lines: 563–564 | key: settings.hub.measureFailed | the hero's sentence after a measurement fails with no earlier one, and what VoiceOver reads for its dash then | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift, FRUSExplorer/Settings/MacVolumesStorageHub.swift (the failure row's label) -->

Could not measure storage

<!-- END SOURCE: settings.hub.measureFailed -->

#### Download options footer (iOS only)

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | optionsSection footer | lines: 695–696 | key: settings.hub.options.footer | shared: iOS only — absorbed the retired iCloud-Backup exclusion note -->

Volume files are large, so Wi-Fi is best. iCloud Backup leaves them out, because the app can download them again. If you added a volume from your own file, keep that file.

<!-- END SOURCE: settings.hub.options.footer -->

#### Allow Cellular Downloads — what VoiceOver says it does

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | VolumesStorageHubView.advancedSection | lines: 676–677 | key: settings.volumes.allowCellular.a11y | shared: iOS only (iPhone and iPad) -->

When this is off, the app downloads volumes and the search model only over Wi-Fi. Match files, about 294 KB each, can still download over cellular.

<!-- END SOURCE: settings.volumes.allowCellular.a11y -->

#### Remove-volume confirmation

*Two forms of one message, the same on every device since row L174 (your answer 801): for a volume the app can download again, and for one its catalog doesn’t list, because you added it from a file or the Office of the Historian has withdrawn it since. The bold sentence is the one that matters, since that copy may be the only one. Keep the `**…**` emphasis intact.*

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.removeMessage(canDownloadAgain:) | lines: 109–110 | key: settings.hub.remove.message.v2 | shared: iOS+macOS (single edit point) -->

The app deletes this volume’s files and its part of the search index. Your notes, highlights, tags, and summaries are kept, and you can download the volume again.

<!-- END SOURCE: settings.hub.remove.message.v2 -->

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | HubCopy.removeMessage(canDownloadAgain:) | lines: 111–112 | key: settings.hub.remove.message.v2.unlisted | shared: iOS+macOS (single edit point) -->

The app deletes this volume’s files and its part of the search index. Your notes, highlights, tags, and summaries are kept. **The app can’t download this volume again, because its catalog doesn’t list it.** Unless you have the file, you can’t undo this.

<!-- END SOURCE: settings.hub.remove.message.v2.unlisted -->

#### Side-loaded — Not in the bundled catalog

<!-- New with #1523 (owner decision D7). Shown in Volumes & Storage, on iPhone, iPad and Mac, under
     the import's own result ("Imported 1 volume") when a file the reader side-loads is a volume the
     app's bundled catalogue does not list. A file named after a catalogue volume is that volume and
     draws no notice. The row's title is "Not in the bundled catalog"
     (`settings.hub.sideload.notCatalogued`, the `label` declared in the same file just above this
     block's `detail`); this is its detail line.
     Both storage hubs show the one shared row, so this is a single edit point. Citation Lookup and
     Add Documents' Citations tab resolve citations and links against the bundled catalogue only, so
     they refuse such a volume however it is cited; Browse and Search reach it. -->
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SideloadCatalogueNotice.detail | lines: 408–409 | key: settings.hub.sideload.notCatalogued.detail | shared: iOS+macOS (single edit point) -->

Volumes added from your own files cannot be used with some features that rely on the app’s bundled publication data. Citation Lookup and Add Documents do not resolve a citation or history.state.gov link to them; open them from Browse or find them with Search.

<!-- END SOURCE: settings.hub.sideload.notCatalogued.detail -->

#### Sideload XML File… — a file that was added but couldn’t be indexed

*Row L174 (your answers 801 and 803). %@ is “2 volumes”. Such a file used to read “Import failed”, with an error code, though the volume was on the device and in the list.*

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.title | lines: 50–58 | keys: settings.hub.sideload.notIndexed.one, settings.hub.sideload.notIndexed.all %@, settings.hub.sideload.notIndexed.some %@ %@ | shared: iOS+macOS (single edit point) -->

**One file / all of several / some of several:** Imported 1 volume, but couldn’t index it / Imported %@, but couldn’t index them / Imported %1$@, but couldn’t index %2$@ of them

<!-- END SOURCE: settings.hub.sideload.notIndexed.one/.all %@/.some %@ %@ -->

#### Sideload XML File… — the volumes were added

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.title | lines: 45–45 | key: settings.hub.sideload.done | shared: iOS+macOS (single edit point) -->

Imported \(volumes)

<!-- END SOURCE: settings.hub.sideload.done -->

#### Under it

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.detail | lines: 66–66 | key: settings.hub.sideload.done.detail | shared: iOS+macOS (single edit point) -->

Indexed and ready to search.

<!-- END SOURCE: settings.hub.sideload.done.detail -->

#### Sideload XML File… — some of the files weren’t FRUS volumes

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.title | lines: 46–47 | key: settings.hub.sideload.partial | shared: iOS+macOS (single edit point) -->

Imported \(volumes); some files were skipped

<!-- END SOURCE: settings.hub.sideload.partial -->

#### Sideload XML File… — none of the files was added

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.title | lines: 41–41 | key: settings.hub.sideload.failed | shared: iOS+macOS (single edit point) -->

Import failed

<!-- END SOURCE: settings.hub.sideload.failed -->

#### Sideload XML File… — a file that isn’t a FRUS volume

<!-- SOURCE: FRUSCoreKit/Settings/SideloadValidator.swift | SideloadError.errorDescription | lines: 43–44 | key: sideload.error.notFRUS.v2 | shared: iOS+macOS (single edit point) -->

This file doesn’t appear to be a FRUS volume.

<!-- END SOURCE: sideload.error.notFRUS.v2 -->

#### Sideload XML File… — a volume that’s here already

<!-- SOURCE: FRUSCoreKit/Settings/SideloadValidator.swift | SideloadError.errorDescription | lines: 46–47 | key: sideload.error.duplicate | shared: iOS+macOS (single edit point) -->

You already have \(id). To replace it, remove it first.

<!-- END SOURCE: sideload.error.duplicate -->

#### Sideload XML File… — a file the app couldn’t copy

<!-- SOURCE: FRUSCoreKit/Settings/SideloadValidator.swift | SideloadError.errorDescription | lines: 49–50 | key: sideload.error.copy.v2 | shared: iOS+macOS (single edit point) -->

The app couldn’t copy the file. Make sure this device has free space, then add it again.

<!-- END SOURCE: sideload.error.copy.v2 -->

#### Sideload XML File… — what to do about it

*%@ is the volume’s id, or a list of them.*

<!-- SOURCE: FRUSExplorer/Settings/SideloadImport.swift | SideloadResult.detail | lines: 70–73 | keys: settings.hub.sideload.notIndexed.detail.one %@, settings.hub.sideload.notIndexed.detail.many %@ | shared: iOS+macOS (single edit point) -->

**One volume:** Searches can’t find the documents in %@ yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volume and add a fresh copy of its file.

**Several:** Searches can’t find the documents in %@ yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volumes and add fresh copies of their files.

<!-- END SOURCE: settings.hub.sideload.notIndexed.detail.one %@/.many %@ -->

### Connections (System)

<!-- The merged outside-services destination (S-4a). One shared view, so these are single edit points. -->

#### Connections footer

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView services section footer | lines: 71–72 | key: settings.connections.footer | shared: iOS+macOS (single edit point) -->

Both keys are held in your keychain and travel with iCloud Keychain to your other devices. Neither service is required — the app works without them.

<!-- END SOURCE: settings.connections.footer -->

#### NARA Catalog — about

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | NARACatalogConnectionView About section | lines: 281–282 | key: settings.connections.nara.about | shared: iOS+macOS (single edit point) -->

This is a free key from the National Archives. Source Explorer and Look Up in NARA need it to search the NARA Catalog. Everything else in the app works without it.

<!-- END SOURCE: settings.connections.nara.about -->

#### Zotero — about

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView About section | lines: 516–517 | key: settings.zotero.about.body | shared: iOS+macOS (single edit point) -->

Send FRUS documents to your Zotero library with your tags and research notes attached. Zotero syncs them to all your devices. On iPhone and iPad, this is the only way to bring your tags and notes into Zotero.

<!-- END SOURCE: settings.zotero.about.body -->

### Data & Recovery (System)

<!-- The merged export/diagnostics/recovery destination (S-4b). Replaces the retired Reset & Data Safety subsection: the recovery ladder renamed its rungs, so all seven `settings.reset.*` keys are gone. -->

#### Recovery ladder footer

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | recoverySection footer | lines: 426–427 | key: settings.dataRecovery.recovery.footer | shared: iOS+macOS (single edit point) -->

If sync is the problem, try Fix iCloud Sync first. It deletes nothing from iCloud, but changes this device hasn’t uploaded are lost. Reset This Device keeps your research. Erase Everything deletes it.

<!-- END SOURCE: settings.dataRecovery.recovery.footer -->

#### Recovery ladder footer — while an upload is unrecovered (#1531)

*Added by lane SYNC (#1531), and reworded by row L174. Shown in place of the footer above while an upload from this device has failed and none has succeeded since: then Fix iCloud Sync would discard the changes that never reached iCloud. Reset This Device does not touch them.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.recoveryFooter | lines: 429–430 | key: settings.dataRecovery.recovery.footer.unrecovered | shared: iOS+macOS (single edit point) -->

This device has changes that haven’t reached iCloud, and Fix iCloud Sync would discard them. Reset This Device keeps your research. Erase Everything deletes it.

<!-- END SOURCE: settings.dataRecovery.recovery.footer.unrecovered -->

#### Recovery ladder footer — while iCloud has nothing to download

*Added by row L174 (your answers 791 and 815). Shown in place of the footer above while Fix iCloud Sync is off: iCloud’s copy is missing, or the app can’t use the iCloud account. The row says which, in the two lines below.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.recoveryFooter | lines: 422–423 | key: settings.dataRecovery.recovery.footer.nothingToDownload | shared: iOS+macOS (single edit point) -->

Reset This Device keeps your research. Erase Everything deletes it.

<!-- END SOURCE: settings.dataRecovery.recovery.footer.nothingToDownload -->

#### Fix iCloud Sync — confirmation message

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | fixSync confirmation | lines: 350–351 | key: settings.dataRecovery.fixSync.message | shared: iOS+macOS (single edit point) -->

This clears the local copy of your synced data and downloads it again. Nothing in iCloud is deleted, but unsynced local data could be lost. The app returns to onboarding while it restores. The clearing happens the next time the app starts, so quit and reopen it.

<!-- END SOURCE: settings.dataRecovery.fixSync.message -->

#### Fix iCloud Sync — the warning while an upload is unrecovered (#1531)

*Added by lane SYNC (#1531). While an upload from this device has failed and none has succeeded since, the confirmation opens with this paragraph and then shows the message above, unchanged. %@ is the date and time of the first failed upload, as the device writes dates. It shows whether the failure began in this session or an earlier one.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.fixSyncMessage | lines: 354–355 | key: settings.dataRecovery.fixSync.warning %@ | shared: iOS+macOS (single edit point) -->

Warning: no upload from this device has succeeded since %@, so it holds changes that are not in iCloud yet. Fix iCloud Sync would discard them.

<!-- END SOURCE: settings.dataRecovery.fixSync.warning %@ -->

#### Fix iCloud Sync — the row’s line while an upload is unrecovered (#1531)

*Added by lane SYNC (#1531). Replaces “Re-download from iCloud at next launch” under the Fix iCloud Sync row in the same state, so the cost shows before the row is tapped.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.fixSyncRowDetail | lines: 411–412 | key: settings.dataRecovery.fixSync.detail.unrecovered | shared: iOS+macOS (single edit point) -->

Would discard changes not yet in iCloud

<!-- END SOURCE: settings.dataRecovery.fixSync.detail.unrecovered -->

#### Fix iCloud Sync — the row’s line while iCloud’s copy is missing

*Added by row L174 (your answer 791). The row is dimmed then, since Fix iCloud Sync would clear what may be the only copy.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.fixSyncRowDetail | lines: 399–400 | key: settings.dataRecovery.fixSync.detail.copyMissing | shared: iOS+macOS (single edit point) -->

Off while the app can’t find your research in iCloud

<!-- END SOURCE: settings.dataRecovery.fixSync.detail.copyMissing -->

#### Fix iCloud Sync — the row’s line while the app can’t use the account

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.fixSyncRowDetail | lines: 402–403 | key: settings.dataRecovery.fixSync.detail.accountUnavailable | shared: iOS+macOS (single edit point) -->

Off while the app can’t use your iCloud account

<!-- END SOURCE: settings.dataRecovery.fixSync.detail.accountUnavailable -->

#### Fix iCloud Sync — the row’s line until the app is reopened

*Added by row L174 (your answer 792). The row shows it from the moment the reader confirms until the app has been reopened, with the button **Cancel Fix iCloud Sync** under it.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.fixSyncRowDetail | lines: 396–397 | key: settings.dataRecovery.fixSync.detail.waiting | shared: iOS+macOS (single edit point) -->

Quit the app and open it again to finish

<!-- END SOURCE: settings.dataRecovery.fixSync.detail.waiting -->

#### Reset This Device — confirmation message

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | resetDevice confirmation | lines: 297–298 | key: settings.dataRecovery.resetDevice.message | shared: iOS+macOS (single edit point) -->

Your notes, highlights, tags, collections, and projects stay on this device. You’ll need to download your volumes again, and to add again any that came from your own files. The app goes back to its welcome.

<!-- END SOURCE: settings.dataRecovery.resetDevice.message -->

#### Reset This Device — its row

*Row L174 (your answer 815). Until then the row and the question said that your research stays in iCloud and comes back, but it never leaves the device, and a reader who doesn’t use iCloud has none there.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.recoverySection | lines: 276–277 | key: settings.dataRecovery.resetDevice.detail | shared: iOS+macOS (single edit point) -->

Removes your volumes and the search index, and keeps your research

<!-- END SOURCE: settings.dataRecovery.resetDevice.detail -->

#### Broken Cross-References report footer

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | reports section footer | lines: 752–753 | key: settings.export.brokenRefs.footer | shared: iOS+macOS (single edit point) -->

Every cross-reference in the printed FRUS volumes that points to a document, page, or volume the corpus does not contain. The list covers the whole corpus. The CSV lists a broken target once for each document that cites it, or once for the volume when the reference is outside any document.

<!-- END SOURCE: settings.export.brokenRefs.footer -->

#### Broken Cross-References — the app can’t make a file

*Added by row L174 (your answer 823). Shown in place of the files it couldn’t make, where the screen used to say “Preparing export…” for good. If one of the two was made, it’s offered above this.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | BrokenReferencesReportView | lines: 774–775 | key: settings.export.brokenRefs.failed | shared: iOS+macOS (single edit point) -->

The app couldn’t make these files. Make sure this device has free space, then open Broken Cross-References again.

<!-- END SOURCE: settings.export.brokenRefs.failed -->

#### Research-data export — JSON footer

<!-- Wave R-5, NEW key (`settings.export.json.footer` listed six things; the file now carries seven). The research trail is named explicitly rather than folded into "your research data" because it is the part a reader would not assume was in there — and the part they may want to check before sharing the file, since it includes the text of every search they ran. -->

<!-- Archives Visits Phase 2, NEW key (`…json.footer.trail` listed seven things; the file now also carries archive visit plans). -->

<!-- FRUS Explorer Light's S16a, format version 7, NEW key (`…json.footer.visits` listed seven kinds of record; the file now also carries saved searches, working corpora, volume scopes, the two kinds of correction, reviewed changes, Suggested Next leads and synced settings). -->

<!-- L47, format version 8, NEW key (`…json.footer.searches` listed what version 7 carries; the file now also carries the collection templates the reader saved). -->

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections JSON section footer | key: settings.export.json.footer.templates | shared: iOS+macOS (single edit point — hosted by Data & Recovery on both) -->

One JSON file with your notes, tags, highlights, collections, collection templates, custom prompts, projects, Archives Visits, saved searches, working corpora, volume scopes, corrections, reviewed changes, Suggested Next leads, and synced settings. It also holds the research trail the app recorded: the documents you opened, the searches you ran and how many documents each one found, and the collections and lists of citations you exported.

<!-- END SOURCE: settings.export.json.footer.templates -->

<!-- #1915 (L24), NEW keys: Import from JSON… in Data & Recovery, the report it shows before anything is written, its progress and its done line. One declaration on both platforms (`ResearchImportCopy`), so each block is a single edit point. -->

#### Import from JSON — Import from JSON…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.rowAction | lines: 417–417 | key: settings.import.json.action | shared: iOS+macOS (single edit point) -->

Import from JSON…

<!-- END SOURCE: settings.import.json.action -->

#### Import from JSON — Brings back a file from Export as JSON, written by this app…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.rowFooter | lines: 422–423 | key: settings.import.json.footer | shared: iOS+macOS (single edit point) -->

Brings back a file from Export as JSON, written by this app on any device or by FRUS Explorer Light. Before anything is written, you see what importing it will add and replace.

<!-- END SOURCE: settings.import.json.footer -->

#### Import from JSON — Import from JSON
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.title | lines: 430–430 | key: settings.import.title | shared: iOS+macOS (single edit point) -->

Import from JSON

<!-- END SOURCE: settings.import.title -->

#### Import from JSON — Reading the file…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.reading | lines: 435–435 | key: settings.import.reading | shared: iOS+macOS (single edit point) -->

Reading the file…

<!-- END SOURCE: settings.import.reading -->

#### Import from JSON — Import
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.importAction | lines: 439–439 | key: settings.import.action.import | shared: iOS+macOS (single edit point) -->

Import

<!-- END SOURCE: settings.import.action.import -->

#### Import from JSON — Cancel
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.cancel | lines: 443–443 | key: settings.import.action.cancel | shared: iOS+macOS (single edit point) -->

Cancel

<!-- END SOURCE: settings.import.action.cancel -->

#### Import from JSON — Done
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.done | lines: 447–447 | key: settings.import.action.done | shared: iOS+macOS (single edit point) -->

Done

<!-- END SOURCE: settings.import.action.done -->

#### Import from JSON — File
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fileHeader | lines: 453–453 | key: settings.import.file.header | shared: iOS+macOS (single edit point) -->

File

<!-- END SOURCE: settings.import.file.header -->

#### Import from JSON — Name
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fileNameLabel | lines: 457–457 | key: settings.import.file.name | shared: iOS+macOS (single edit point) -->

Name

<!-- END SOURCE: settings.import.file.name -->

#### Import from JSON — Exported
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.exportedLabel | lines: 461–461 | key: settings.import.file.exported | shared: iOS+macOS (single edit point) -->

Exported

<!-- END SOURCE: settings.import.file.exported -->

#### Import from JSON — Format version
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.versionLabel | lines: 465–465 | key: settings.import.file.version | shared: iOS+macOS (single edit point) -->

Format version

<!-- END SOURCE: settings.import.file.version -->

#### Import from JSON — Exported under the project
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.projectLabel | lines: 469–469 | key: settings.import.file.project | shared: iOS+macOS (single edit point) -->

Exported under the project

<!-- END SOURCE: settings.import.file.project -->

#### Import from JSON — This file is from an earlier version of the export, which…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.olderFileFooter | lines: 479–480 | key: settings.import.fieldsNotCarried | shared: iOS+macOS (single edit point) -->

This file is from an earlier version of the export, which doesn’t include \(list). Anything the import replaces keeps what it has here, and anything new takes the app’s defaults.

<!-- END SOURCE: settings.import.fieldsNotCarried -->

#### Import from JSON — An export of this version cannot hold \(…), so the file…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.olderFileFooter | lines: 485–486 | key: settings.import.typesNotCarried | shared: iOS+macOS (single edit point) -->

An export of this version cannot hold \(list), so the file brings none.

<!-- END SOURCE: settings.import.typesNotCarried -->

#### Import from JSON — a note’s formatting
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 495–496 | key: settings.import.field.noteFormatting | shared: iOS+macOS (single edit point) -->

a note’s formatting

<!-- END SOURCE: settings.import.field.noteFormatting -->

#### Import from JSON — a collection’s front matter and export settings
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 498–499 | key: settings.import.field.collectionSettings | shared: iOS+macOS (single edit point) -->

a collection’s front matter and export settings

<!-- END SOURCE: settings.import.field.collectionSettings -->

#### Import from JSON — a collection entry’s kind, text, and own settings
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 501–502 | key: settings.import.field.collectionEntryContent | shared: iOS+macOS (single edit point) -->

a collection entry’s kind, text, and own settings

<!-- END SOURCE: settings.import.field.collectionEntryContent -->

#### Import from JSON — a project’s focus tags and Suggested Next weights
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 504–505 | key: settings.import.field.projectFocus | shared: iOS+macOS (single edit point) -->

a project’s focus tags and Suggested Next weights

<!-- END SOURCE: settings.import.field.projectFocus -->

#### Import from JSON — a recorded search’s scope and counts
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 507–508 | key: settings.import.field.searchCaptureProvenance | shared: iOS+macOS (single edit point) -->

a recorded search’s scope and counts

<!-- END SOURCE: settings.import.field.searchCaptureProvenance -->

#### Import from JSON — who wrote a summary
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 510–511 | key: settings.import.field.summaryAuthorship | shared: iOS+macOS (single edit point) -->

who wrote a summary

<!-- END SOURCE: settings.import.field.summaryAuthorship -->

#### Import from JSON — a collection’s citation style
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 514–515 | key: settings.import.field.collectionCitationStyle | shared: iOS+macOS (single edit point) -->

a collection’s citation style

<!-- END SOURCE: settings.import.field.collectionCitationStyle -->

#### Import from JSON — which line leads a collection’s documents
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 517–518 | key: settings.import.field.collectionOpening | shared: iOS+macOS (single edit point) -->

which line leads a collection’s documents

<!-- END SOURCE: settings.import.field.collectionOpening -->

#### Import from JSON — a collection’s own words for its labels
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 520–521 | key: settings.import.field.collectionWording | shared: iOS+macOS (single edit point) -->

a collection’s own words for its labels

<!-- END SOURCE: settings.import.field.collectionWording -->

#### Import from JSON — a collection’s See also setting
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 523–524 | key: settings.import.field.collectionSeeAlso | shared: iOS+macOS (single edit point) -->

a collection’s See also setting

<!-- END SOURCE: settings.import.field.collectionSeeAlso -->

#### Import from JSON — a document’s date line in a collection
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 526–527 | key: settings.import.field.entryDateLine | shared: iOS+macOS (single edit point) -->

a document’s date line in a collection

<!-- END SOURCE: settings.import.field.entryDateLine -->

#### Import from JSON — a section’s headnote setting
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 529–530 | key: settings.import.field.sectionHeadnoteDefault | shared: iOS+macOS (single edit point) -->

a section’s headnote setting

<!-- END SOURCE: settings.import.field.sectionHeadnoteDefault -->

#### Import from JSON — who wrote a headnote
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 532–533 | key: settings.import.field.headnoteWriter | shared: iOS+macOS (single edit point) -->

who wrote a headnote

<!-- END SOURCE: settings.import.field.headnoteWriter -->

#### Import from JSON — where a collection’s exports break the page between documents (L48)
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 536–536 | key: settings.import.field.collectionDocumentBreak | shared: iOS+macOS (single edit point) -->

where a collection’s exports break the page between documents

<!-- END SOURCE: settings.import.field.collectionDocumentBreak -->

#### Import from JSON — whether a collection’s Word file numbers its pages (L48)
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 539–539 | key: settings.import.field.collectionWordPageNumbers | shared: iOS+macOS (single edit point) -->

whether a collection’s Word file numbers its pages

<!-- END SOURCE: settings.import.field.collectionWordPageNumbers -->

#### Import from JSON — whether a collection numbers its documents (L193)
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 543–543 | key: settings.import.field.collectionDocumentNumbers | shared: iOS+macOS (single edit point) -->

whether a collection numbers its documents

<!-- END SOURCE: settings.import.field.collectionDocumentNumbers -->

#### Import from JSON — the names of your highlight colors (L207)
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.fieldsName | lines: 546–547 | key: settings.import.field.highlightColorNames | shared: iOS+macOS (single edit point) -->

the names of your highlight colors

<!-- END SOURCE: settings.import.field.highlightColorNames -->

#### Import from JSON — Made by FRUS Explorer Light
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webHeader | lines: 554–554 | key: settings.import.web.header | shared: iOS+macOS (single edit point) -->

Made by FRUS Explorer Light

<!-- END SOURCE: settings.import.web.header -->

#### Import from JSON — Summaries
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webSummariesLabel | lines: 558–558 | key: settings.import.web.summaries | shared: iOS+macOS (single edit point) -->

Summaries

<!-- END SOURCE: settings.import.web.summaries -->

#### Import from JSON — Corrections
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webCorrectionsLabel | lines: 562–562 | key: settings.import.web.corrections | shared: iOS+macOS (single edit point) -->

Corrections

<!-- END SOURCE: settings.import.web.corrections -->

#### Import from JSON — Included
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webValue | lines: 569–569 | key: settings.import.web.included | shared: iOS+macOS (single edit point) -->

Included

<!-- END SOURCE: settings.import.web.included -->

#### Import from JSON — Left out
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webValue | lines: 571–571 | key: settings.import.web.leftOut | shared: iOS+macOS (single edit point) -->

Left out

<!-- END SOURCE: settings.import.web.leftOut -->

#### Import from JSON — Not said
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webValue | lines: 573–573 | key: settings.import.web.unsaid | shared: iOS+macOS (single edit point) -->

Not said

<!-- END SOURCE: settings.import.web.unsaid -->

#### Import from JSON — FRUS Explorer Light says what its export leaves out by…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.webFooter | lines: 578–579 | key: settings.import.web.footer | shared: iOS+macOS (single edit point) -->

FRUS Explorer Light says what its export leaves out by choice. Its corrections come only in a curator’s export.

<!-- END SOURCE: settings.import.web.footer -->

#### Import from JSON — What the Import Does
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.recordsHeader | lines: 585–585 | key: settings.import.records.header | shared: iOS+macOS (single edit point) -->

What the Import Does

<!-- END SOURCE: settings.import.records.header -->

#### Import from JSON — In all
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.totalLabel | lines: 589–589 | key: settings.import.total | shared: iOS+macOS (single edit point) -->

In all

<!-- END SOURCE: settings.import.total -->

#### Import from JSON — This library already has everything in the file, as new or…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.nothingToDo | lines: 593–594 | key: settings.import.nothingToDo | shared: iOS+macOS (single edit point) -->

This library already has everything in the file, as new or newer, so importing it would change nothing.

<!-- END SOURCE: settings.import.nothingToDo -->

#### Import from JSON — Anything already here is replaced only by a newer copy, and…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.recordsFooter | lines: 600–601 | key: settings.import.records.footer | shared: iOS+macOS (single edit point) -->

Anything already here is replaced only by a newer copy, and only in what this file’s version includes. Nothing here is deleted, so anything you’ve deleted since this file was made comes back.

<!-- END SOURCE: settings.import.records.footer -->

#### Import from JSON — This device takes the file’s synced settings as they are…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.settingsApplied | lines: 608–609 | key: settings.import.settings.applied | shared: iOS+macOS (single edit point) -->

This device takes the file’s synced settings as they are imported, since Sync Settings Across Devices is on.

<!-- END SOURCE: settings.import.settings.applied -->

#### Import from JSON — The file’s synced settings are kept with your library. This…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.settingsKept | lines: 614–615 | key: settings.import.settings.kept | shared: iOS+macOS (single edit point) -->

The file’s synced settings are kept with your library. This device takes them when Sync Settings Across Devices is turned on.

<!-- END SOURCE: settings.import.settings.kept -->

#### Import from JSON — \(…) set aside
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.counts | lines: 625–626 | key: settings.import.count.setAside | shared: iOS+macOS (single edit point) -->

\(count.setAside) set aside

<!-- END SOURCE: settings.import.count.setAside -->

#### Import from JSON — \(…) repeated
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.counts | lines: 629–630 | key: settings.import.count.repeated | shared: iOS+macOS (single edit point) -->

\(count.repeated) repeated

<!-- END SOURCE: settings.import.count.repeated -->

#### Import from JSON — \(…) to add
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.added | lines: 641–641 | key: settings.import.count.add | shared: iOS+macOS (single edit point) -->

\(count) to add

<!-- END SOURCE: settings.import.count.add -->

#### Import from JSON — \(…) to replace
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.replaced | lines: 645–645 | key: settings.import.count.replace | shared: iOS+macOS (single edit point) -->

\(count) to replace

<!-- END SOURCE: settings.import.count.replace -->

#### Import from JSON — \(…) already here
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.kept | lines: 649–649 | key: settings.import.count.keep | shared: iOS+macOS (single edit point) -->

\(count) already here

<!-- END SOURCE: settings.import.count.keep -->

#### Import from JSON — Research Notes
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 657–657 | key: settings.import.type.researchNote | shared: iOS+macOS (single edit point) -->

Research Notes

<!-- END SOURCE: settings.import.type.researchNote -->

#### Import from JSON — Tags
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 659–659 | key: settings.import.type.userTag | shared: iOS+macOS (single edit point) -->

Tags

<!-- END SOURCE: settings.import.type.userTag -->

#### Import from JSON — Tag Assignments
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 661–661 | key: settings.import.type.documentTagAssignment | shared: iOS+macOS (single edit point) -->

Tag Assignments

<!-- END SOURCE: settings.import.type.documentTagAssignment -->

#### Import from JSON — Highlights
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 663–663 | key: settings.import.type.documentHighlight | shared: iOS+macOS (single edit point) -->

Highlights

<!-- END SOURCE: settings.import.type.documentHighlight -->

#### Import from JSON — Collections
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 665–665 | key: settings.import.type.collection | shared: iOS+macOS (single edit point) -->

Collections

<!-- END SOURCE: settings.import.type.collection -->

#### Import from JSON — Collection Entries
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 667–667 | key: settings.import.type.collectionEntry | shared: iOS+macOS (single edit point) -->

Collection Entries

<!-- END SOURCE: settings.import.type.collectionEntry -->

#### Import from JSON — Custom Prompts
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 669–669 | key: settings.import.type.summarizationPrompt | shared: iOS+macOS (single edit point) -->

Custom Prompts

<!-- END SOURCE: settings.import.type.summarizationPrompt -->

#### Import from JSON — Projects
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 671–671 | key: settings.import.type.project | shared: iOS+macOS (single edit point) -->

Projects

<!-- END SOURCE: settings.import.type.project -->

#### Import from JSON — Summaries
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 673–673 | key: settings.import.type.generatedSummary | shared: iOS+macOS (single edit point) -->

Summaries

<!-- END SOURCE: settings.import.type.generatedSummary -->

#### Import from JSON — Documents Visited
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 675–675 | key: settings.import.type.readingHistoryEntry | shared: iOS+macOS (single edit point) -->

Documents Visited

<!-- END SOURCE: settings.import.type.readingHistoryEntry -->

#### Import from JSON — Searches Executed
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 677–677 | key: settings.import.type.searchHistoryEntry | shared: iOS+macOS (single edit point) -->

Searches Executed

<!-- END SOURCE: settings.import.type.searchHistoryEntry -->

#### Import from JSON — Exports
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 679–679 | key: settings.import.type.exportHistoryEntry | shared: iOS+macOS (single edit point) -->

Exports

<!-- END SOURCE: settings.import.type.exportHistoryEntry -->

#### Import from JSON — Archives Visits
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 681–681 | key: settings.import.type.archiveVisitPlan | shared: iOS+macOS (single edit point) -->

Archives Visits

<!-- END SOURCE: settings.import.type.archiveVisitPlan -->

#### Import from JSON — Archives Visit Documents
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 683–683 | key: settings.import.type.archiveVisitDocument | shared: iOS+macOS (single edit point) -->

Archives Visit Documents

<!-- END SOURCE: settings.import.type.archiveVisitDocument -->

#### Import from JSON — Archives Visit Targets
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 685–685 | key: settings.import.type.archiveVisitTarget | shared: iOS+macOS (single edit point) -->

Archives Visit Targets

<!-- END SOURCE: settings.import.type.archiveVisitTarget -->

#### Import from JSON — Saved Searches
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 687–687 | key: settings.import.type.savedSearch | shared: iOS+macOS (single edit point) -->

Saved Searches

<!-- END SOURCE: settings.import.type.savedSearch -->

#### Import from JSON — Working Corpora
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 689–689 | key: settings.import.type.workingCorpus | shared: iOS+macOS (single edit point) -->

Working Corpora

<!-- END SOURCE: settings.import.type.workingCorpus -->

#### Import from JSON — Volume Scopes
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 691–691 | key: settings.import.type.customVolumeScope | shared: iOS+macOS (single edit point) -->

Volume Scopes

<!-- END SOURCE: settings.import.type.customVolumeScope -->

#### Import from JSON — Classification Corrections
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 693–693 | key: settings.import.type.documentClassificationOverride | shared: iOS+macOS (single edit point) -->

Classification Corrections

<!-- END SOURCE: settings.import.type.documentClassificationOverride -->

#### Import from JSON — Person Corrections
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 695–695 | key: settings.import.type.personClusterOverride | shared: iOS+macOS (single edit point) -->

Person Corrections

<!-- END SOURCE: settings.import.type.personClusterOverride -->

#### Import from JSON — Reviewed Changes
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 697–697 | key: settings.import.type.annotationReview | shared: iOS+macOS (single edit point) -->

Reviewed Changes

<!-- END SOURCE: settings.import.type.annotationReview -->

#### Import from JSON — Suggested Next Leads
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 699–699 | key: settings.import.type.projectLeadEntry | shared: iOS+macOS (single edit point) -->

Suggested Next Leads

<!-- END SOURCE: settings.import.type.projectLeadEntry -->

#### Import from JSON — Synced Settings
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 701–701 | key: settings.import.type.syncedPreferences | shared: iOS+macOS (single edit point) -->

Synced Settings

<!-- END SOURCE: settings.import.type.syncedPreferences -->

#### Import from JSON — Collection Templates
<!-- L47, NEW key: the type of record format version 8 adds, the templates saved with Save as Template…, named as Data & Recovery's Contents names them. -->
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.typeName | lines: 703–703 | key: settings.import.type.collectionTemplate | shared: iOS+macOS (single edit point) -->

Collection Templates

<!-- END SOURCE: settings.import.type.collectionTemplate -->

#### Import from JSON — From an Earlier Export
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.readingsHeader | lines: 710–710 | key: settings.import.readings.header | shared: iOS+macOS (single edit point) -->

From an Earlier Export

<!-- END SOURCE: settings.import.readings.header -->

#### Import from JSON — Collection entries with no document
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.inertLabel | lines: 714–714 | key: settings.import.inert | shared: iOS+macOS (single edit point) -->

Collection entries with no document

<!-- END SOURCE: settings.import.inert -->

#### Import from JSON — Summaries that name no author
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.noAuthorshipLabel | lines: 718–718 | key: settings.import.noAuthorship | shared: iOS+macOS (single edit point) -->

Summaries that name no author

<!-- END SOURCE: settings.import.noAuthorship -->

#### Import from JSON — Headnote drafts
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.headnotesLabel | lines: 722–722 | key: settings.import.headnotes | shared: iOS+macOS (single edit point) -->

Headnote drafts

<!-- END SOURCE: settings.import.headnotes -->

#### Import from JSON — Collections whose saved search is not here
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.unlinkedLabel | lines: 726–726 | key: settings.import.unlinked | shared: iOS+macOS (single edit point) -->

Collections whose saved search is not here

<!-- END SOURCE: settings.import.unlinked -->

#### Import from JSON — An earlier export wrote a heading, a prose block, and a…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.readingsFooter | lines: 733–734 | key: settings.import.inert.detail | shared: iOS+macOS (single edit point) -->

An earlier export wrote a heading, a prose block, and a section block alike, without saying which, so these come in as entries the collection editor leaves untouched and no export prints.

<!-- END SOURCE: settings.import.inert.detail -->

#### Import from JSON — A summary that names no author comes in as AI-generated, as…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.readingsFooter | lines: 737–738 | key: settings.import.noAuthorship.detail | shared: iOS+macOS (single edit point) -->

A summary that names no author comes in as AI-generated, as the app reads any such summary.

<!-- END SOURCE: settings.import.noAuthorship.detail -->

#### Import from JSON — A headnote draft is a summary a collection keeps for a…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.readingsFooter | lines: 741–742 | key: settings.import.headnotes.detail | shared: iOS+macOS (single edit point) -->

A headnote draft is a summary a collection keeps for a headnote, which no list or search shows; an earlier export marks it by its prompt.

<!-- END SOURCE: settings.import.headnotes.detail -->

#### Import from JSON — A collection keeps its link to a saved search this library…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.readingsFooter | lines: 745–746 | key: settings.import.unlinked.detail | shared: iOS+macOS (single edit point) -->

A collection keeps its link to a saved search this library does not hold, and shows it as it shows a link to a deleted search.

<!-- END SOURCE: settings.import.unlinked.detail -->

#### Import from JSON — Importing %2$@ of %1$@ item…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.progress | lines: 757–758 | key: settings.import.progress.one %@ %@ | shared: iOS+macOS (single edit point) -->

Importing %2$@ of %1$@ item…

<!-- END SOURCE: settings.import.progress.one %@ %@ -->

#### Import from JSON — Importing %2$@ of %1$@ items…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.progress | lines: 759–760 | key: settings.import.progress.many %@ %@ | shared: iOS+macOS (single edit point) -->

Importing %2$@ of %1$@ items…

<!-- END SOURCE: settings.import.progress.many %@ %@ -->

#### Import from JSON — Imported
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.doneHeader | lines: 765–765 | key: settings.import.done.header | shared: iOS+macOS (single edit point) -->

Imported

<!-- END SOURCE: settings.import.done.header -->

#### Import from JSON — Added
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.addedLabel | lines: 769–769 | key: settings.import.done.added | shared: iOS+macOS (single edit point) -->

Added

<!-- END SOURCE: settings.import.done.added -->

#### Import from JSON — Replaced
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.replacedLabel | lines: 773–773 | key: settings.import.done.replaced | shared: iOS+macOS (single edit point) -->

Replaced

<!-- END SOURCE: settings.import.done.replaced -->

#### Import from JSON — Already here
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.keptLabel | lines: 777–777 | key: settings.import.done.kept | shared: iOS+macOS (single edit point) -->

Already here

<!-- END SOURCE: settings.import.done.kept -->

#### Import from JSON — Notes now in plain text
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.plainNotesLabel | lines: 781–781 | key: settings.import.done.plainNotes | shared: iOS+macOS (single edit point) -->

Notes now in plain text

<!-- END SOURCE: settings.import.done.plainNotes -->

#### Import from JSON — Summaries now AI-generated
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.aiSummariesLabel | lines: 785–785 | key: settings.import.done.aiSummaries | shared: iOS+macOS (single edit point) -->

Summaries now AI-generated

<!-- END SOURCE: settings.import.done.aiSummaries -->

#### Import from JSON — An earlier export cannot carry a note’s formatting or say…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.doneFooter | lines: 792–793 | key: settings.import.done.textChanged | shared: iOS+macOS (single edit point) -->

An earlier export cannot carry a note’s formatting or say who wrote a summary, so a note or summary whose text it replaced reads as plain text or as AI-generated.

<!-- END SOURCE: settings.import.done.textChanged -->

#### Import from JSON — What you imported reaches your other devices through…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.doneFooter | lines: 796–797 | key: settings.import.done.sync | shared: iOS+macOS (single edit point) -->

What you imported reaches your other devices through iCloud, as your own changes do.

<!-- END SOURCE: settings.import.done.sync -->

#### Import from JSON — Can’t Import This File
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.failedHeader | lines: 805–805 | key: settings.import.failed.header | shared: iOS+macOS (single edit point) -->

Can’t Import This File

<!-- END SOURCE: settings.import.failed.header -->

#### Import from JSON — Import Stopped
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.stoppedHeader | lines: 809–809 | key: settings.import.stopped.header | shared: iOS+macOS (single edit point) -->

Import Stopped

<!-- END SOURCE: settings.import.stopped.header -->

#### Import from JSON — This file was exported by a newer version of FRUS Explorer,…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.problem | lines: 816–817 | key: settings.import.error.newer | shared: iOS+macOS (single edit point) -->

This file was exported by a newer version of FRUS Explorer, at format version \(version). Update the app to import it.

<!-- END SOURCE: settings.import.error.newer -->

#### Import from JSON — This file names format version \(…), which no version…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.problem | lines: 819–820 | key: settings.import.error.unknownVersion | shared: iOS+macOS (single edit point) -->

This file names format version \(version), which no version of FRUS Explorer has written.

<!-- END SOURCE: settings.import.error.unknownVersion -->

#### Import from JSON — This file is not a research export from Export as JSON, or…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.problem | lines: 822–823 | key: settings.import.error.notAnExport | shared: iOS+macOS (single edit point) -->

This file is not a research export from Export as JSON, or it is damaged.

<!-- END SOURCE: settings.import.error.notAnExport -->

#### Import from JSON — The app couldn’t compare this file with your research…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.problem | lines: 827–828 | key: settings.import.error.notCompared | shared: iOS+macOS (single edit point) -->

*Where the file was read, and what the library holds couldn’t be. A file that can’t be opened says `failure.file.open`, in *When something fails*, below.*

The app couldn’t compare this file with your research, so it imported nothing. Make sure this device has free space, then try again.

<!-- END SOURCE: settings.import.error.notCompared -->

#### Import from JSON — The import stopped partway. The app kept what it had saved…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataImportView.swift | ResearchImportCopy.stopped | lines: 835–836 | key: settings.import.error.stopped.v2 | shared: iOS+macOS (single edit point) -->

The import stopped partway. The app kept what it had saved. Make sure this device has free space, then import the file again to add the rest.

<!-- END SOURCE: settings.import.error.stopped.v2 -->

#### Erase Everything — warning

<!-- Wave R-5, NEW key. Wave R-2a extended `EraseEverythingView.performReset` to delete the whole research trail but left this list — the screen's entire account of what is about to go — unchanged, so the warning under-stated its own reach. -->

> ⚠️ **RETIRED — editing this block has no effect.** The app no longer ships this
> string: the Research Trail erase warning; the trail schema was retired (R-2b). Kept so the
> wording is not lost; delete it, or point it at a live key, when you next revise this section.

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView | key: settings.erase.warning.trail | shared: iOS+macOS (single edit point — reached from the macOS Data & Recovery sheet) -->

This deletes every downloaded volume, the search index, and all of your research notes, projects, tags, collections, highlights, and AI-generated summaries — along with your whole research trail: every document you opened, every search you ran, and every collection you exported. Because your research data syncs, it goes from your other devices too. This cannot be undone.

<!-- END SOURCE: settings.erase.warning.trail -->

#### Erase Everything — first confirmation

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView | lines: 1520–1521 | key: settings.erase.confirm1.message | shared: iOS+macOS (single edit point) -->

Everything listed above will be deleted from this device and from iCloud.

<!-- END SOURCE: settings.erase.confirm1.message -->

#### Erase Everything — first confirmation, while the app can’t use iCloud

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView.firstQuestion(reachesICloud:) | lines: 1522–1523 | key: settings.erase.confirm1.message.unreachable | shared: iOS+macOS (single edit point) -->

This deletes the volumes and research you see in the app. What’s in iCloud and on your other devices stays for now.

<!-- END SOURCE: settings.erase.confirm1.message.unreachable -->

#### Erase Everything — final confirmation

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView | lines: 1468–1469 | key: settings.erase.confirm2.message | shared: iOS+macOS (single edit point) -->

Export your research data first if you might want it back.

<!-- END SOURCE: settings.erase.confirm2.message -->

#### Erase Everything — the footer

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView | lines: 1473–1474 | key: settings.erase.footer | shared: iOS+macOS (single edit point) -->

The app asks you twice. Afterwards it goes back to its welcome.

<!-- END SOURCE: settings.erase.footer -->

#### Erase Everything — its row in Data & Recovery

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.eraseRowDetail(reachesICloud:) | lines: 438–439 | key: settings.dataRecovery.erase.detail.trail | shared: iOS+macOS (single edit point) -->

Every note, tag, collection, project, and recorded session, on every device

<!-- END SOURCE: settings.dataRecovery.erase.detail.trail -->

#### Erase Everything — its row, while the app can’t use iCloud

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.eraseRowDetail(reachesICloud:) | lines: 440–441 | key: settings.dataRecovery.erase.detail.unreachable | shared: iOS+macOS (single edit point) -->

Every note, tag, collection, project, and recorded session in the app now

<!-- END SOURCE: settings.dataRecovery.erase.detail.unreachable -->

#### Erase All Data — what exactly goes

<!-- W-4 (#279), NEW key (`…inventory.visits` under-stated the reach once the reset began deleting document-classification corrections — the same fault each predecessor key was minted to fix). -->

<!-- L47, NEW key (`…inventory.corrections` under-stated the reach once the reset began deleting the collection templates the reader saved — the fault each predecessor key was minted to fix). -->

*Row L174 (your answer 815), from your words of December 3. It names the queries you saved in Corpus Analytics, which it now deletes, and the prompts you wrote, and says that your NARA and Zotero keys stay. %@ is one of the two sentences below.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView.inventory(reachesICloud:) | lines: 1512–1513 | key: settings.erase.warning.inventory.v2 %@ | shared: iOS+macOS (single edit point) -->

This deletes every volume on this device and the search index. It deletes all of your research notes, projects, tags, collections, highlights, and AI-generated summaries. It also deletes your saved searches, saved Corpus Analytics queries, working corpora, custom volume scopes, Archives Visits, project leads, collection templates, the summarization prompts you wrote, and any person-identity or document-classification corrections you have made. It deletes your whole research trail as well: every document you opened, every search you ran, and every collection and list of citations you exported. %@ Your app preferences are kept, and so are your NARA and Zotero keys. This cannot be undone.

<!-- END SOURCE: settings.erase.warning.inventory.v2 %@ -->

#### Erase All Data — what it means for your other devices

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView.inventory(reachesICloud:) | lines: 1508–1509 | key: settings.erase.warning.otherDevices | shared: iOS+macOS (single edit point) -->

Erasing your data here will erase it from your other devices too.

<!-- END SOURCE: settings.erase.warning.otherDevices -->

#### Erase All Data — the same, while the app can’t use iCloud

*Shown when the device is signed out of iCloud, when iCloud is off for the app, or when the app couldn’t open the research that syncs.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | EraseEverythingView.inventory(reachesICloud:) | lines: 1510–1511 | key: settings.erase.warning.otherDevices.unreachable | shared: iOS+macOS (single edit point) -->

The app can’t use iCloud on this device, so what’s in iCloud and on your other devices stays for now. It can come back here once the app can use iCloud again.

<!-- END SOURCE: settings.erase.warning.otherDevices.unreachable -->

---

#### When iCloud has not been told about a record type yet

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | lines: 686–687 | key: settings.dataRecovery.schema.about.pending -->

iCloud has to be told about each kind of record the app saves before it will accept one. Some additions in this version have not been published yet. Records that use them will not upload until they are. Everything else keeps syncing. This is a problem with the app, not with your account. There is nothing you can do here except report it.

<!-- END SOURCE: settings.dataRecovery.schema.about.pending -->

---

#### Language Analysis — the Diagnostics row (#1539)

*Added by #1539. A read-only row in Data & Recovery's Diagnostics section, on iPhone, iPad and Mac (one shared view), saying what this device's language analysis can do in this session. The row's title, then its trailing value and detail line for each state: while the app is still checking, when all three parts work, and when one or more does not.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisRow.body | lines: 843–844 | key: settings.dataRecovery.languageAnalysis | shared: iOS+macOS (single edit point) -->

Language Analysis

<!-- END SOURCE: settings.dataRecovery.languageAnalysis -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1000–1001 | key: settings.dataRecovery.languageAnalysis.value.checking | shared: iOS+macOS (single edit point) -->

Checking

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.value.checking -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1002–1003 | key: settings.dataRecovery.languageAnalysis.detail.checking | shared: iOS+macOS (single edit point) -->

Finding out what this device’s language analysis can do.

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.detail.checking -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1007–1008 | key: settings.dataRecovery.languageAnalysis.value.working | shared: iOS+macOS (single edit point) -->

Working

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.value.working -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1009–1010 | key: settings.dataRecovery.languageAnalysis.detail.working | shared: iOS+macOS (single edit point) -->

Dictionary forms, parts of speech, and names all work on this device.

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.detail.working -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1012–1013 | key: settings.dataRecovery.languageAnalysis.value.limited | shared: iOS+macOS (single edit point) -->

Limited

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.value.limited -->

*Interpolated with the parts that are not working, joined as a list from the three names below — for example “dictionary forms” or “dictionary forms and names”.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.init | lines: 1015–1016 | key: settings.dataRecovery.languageAnalysis.detail.limited %@ | shared: iOS+macOS (single edit point) -->

Not working right now: %@. The app checks again each time you come back to it.

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.detail.limited %@ -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.missingCapabilities | lines: 1028–1029 | key: settings.dataRecovery.languageAnalysis.capability.lemmas | shared: iOS+macOS (single edit point) -->

dictionary forms

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.capability.lemmas -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.missingCapabilities | lines: 1032–1033 | key: settings.dataRecovery.languageAnalysis.capability.classes | shared: iOS+macOS (single edit point) -->

parts of speech

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.capability.classes -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisSummary.missingCapabilities | lines: 1036–1037 | key: settings.dataRecovery.languageAnalysis.capability.names | shared: iOS+macOS (single edit point) -->

names

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.capability.names -->

#### Language Analysis — Copy Language Analysis Record (#1608)

*Added by #1608. The row under Language Analysis, on iPhone, iPad and Mac (one shared view). It copies what the language check has logged since the app opened, so a tester can paste it into a report: an iPhone’s own log held those lines for about nine hours when it was read on 2026-10-11, and reading that log takes a Mac. Three strings: the button’s title; its title for two seconds after it is pressed, which is also what VoiceOver is told; and its explanation, which is the pointer’s tooltip on the Mac and VoiceOver’s hint on iPhone and iPad. The copied text is not in these files. It is the log’s own lines, each with its time, under the app’s version and build, the system’s version and the device’s model, and it is not translated.*

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisRow.copyLabel | lines: 862–863 | key: settings.dataRecovery.languageAnalysis.copy | shared: iOS+macOS (single edit point) -->

Copy Language Analysis Record

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.copy -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisRow.copiedLabel | lines: 868–868 | key: settings.dataRecovery.languageAnalysis.copied | shared: iOS+macOS (single edit point) -->

Copied

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.copied -->

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | LanguageAnalysisRow.body | lines: 855–856 | key: settings.dataRecovery.languageAnalysis.copy.help | shared: iOS+macOS (single edit point) -->

Copies what the language check has found since the app opened, with the app’s and the system’s versions. Paste it into a bug report.

<!-- END SOURCE: settings.dataRecovery.languageAnalysis.copy.help -->

---

### Background Summarization

#### Continue-in-background footer
<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.backgroundContinuationSection footer | lines: 122–123 | key: bg.summarizer.continue.hint.v2 | shared: iOS+macOS (single edit point) -->

When this is on, the app keeps summarizing after you leave it, a few documents at a time, when the system gives it time. It uses the on-device model and some battery.

<!-- END SOURCE: bg.summarizer.continue.hint.v2 -->

#### New Batch Run — a scope’s name

<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | ScopeType.displayName | lines: 30–30 | key: bg.summarizer.scope.type.userTag | shared: iOS+macOS (single edit point) -->

Tag

<!-- END SOURCE: bg.summarizer.scope.type.userTag -->

#### New Batch Run — the Tag scope, with no tags

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.userTagPicker | lines: 216–217 | key: bg.summarizer.scope.userTag.empty | shared: iOS+macOS (single edit point) -->

No tags yet. Tag some documents first.

<!-- END SOURCE: bg.summarizer.scope.userTag.empty -->

#### New Batch Run — the Saved Search scope, with none saved

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.savedSearchPicker | lines: 244–245 | key: bg.summarizer.scope.savedSearch.empty | shared: iOS+macOS (single edit point) -->

No saved searches yet. Run a search, then choose “Save this search.”

<!-- END SOURCE: bg.summarizer.scope.savedSearch.empty -->

#### New Batch Run — with no prompts

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.promptSection | lines: 474–475 | key: bg.summarizer.prompt.empty | shared: iOS+macOS (single edit point) -->

No prompts yet. Create one with New Prompt… on the Summarization screen.

<!-- END SOURCE: bg.summarizer.prompt.empty -->

---

### Display & Reading

*The reading-mode footers in Settings ▸ Display, and the Browse error a broken index produces. New in this regeneration.*

---

#### Reading Width (#1665)

*Settings ▸ Display's Reading Width, beside Document Text Size (#1665, the owner's decisions 20 and 50 of 2026-10-15 and 2026-10-16). Three steps on two ladders: on iPhone 60, 70 and 87ch, on iPad and the Mac 70, 87 and 120ch, so each footer below states its device's figures — the mean characters a line at Medium text, measured on the Long Telegram (`ReadingWidth`). A footer's figures change only with a rung, and `ReadingWidthTests` measures them again.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | lines: 1789–1799 | keys: settings.display.readingWidth.label, settings.display.readingWidth.a11y | shared: iOS+macOS (single edit point) -->

**The control's name:** Reading Width

**VoiceOver:** Document reading width

<!-- END SOURCE: settings.display.readingWidth.control -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | lines: 1802–1803 | key: settings.display.readingWidth.header | shared: iOS+macOS (single edit point) -->

Reading Width

<!-- END SOURCE: settings.display.readingWidth.header -->

<!-- SOURCE: FRUSExplorer/TEI/ReadingWidth.swift | ReadingWidth.label | lines: 53–56 | keys: settings.display.readingWidth.narrow, settings.display.readingWidth.standard, settings.display.readingWidth.wide | shared: iOS+macOS (single edit point) -->

**The three steps:** Narrow · Standard · Wide

<!-- END SOURCE: settings.display.readingWidth.steps -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.readingWidthFooter | lines: 1758–1759 | key: settings.display.readingWidth.footer.phone | shared: iPhone only -->

How long a document’s lines may grow: about 63 characters at Narrow, 77 at Standard, and 100 at Wide, at Medium text. In portrait the screen is narrower than all three.

<!-- END SOURCE: settings.display.readingWidth.footer.phone -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.readingWidthFooter | lines: 1761–1762 | key: settings.display.readingWidth.footer.wide | shared: iPad and macOS -->

How long a document’s lines may grow: about 77 characters at Narrow, 100 at Standard, and 145 at Wide, at Medium text. A narrower window, or the Research rail beside the document, makes them shorter.

<!-- END SOURCE: settings.display.readingWidth.footer.wide -->

#### Display — Text Size’s footer

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.textSizeFooter | lines: 1743–1744 | key: settings.display.textSize.footer | shared: iOS+macOS (single edit point) -->

Changes the size of a document’s text, its headings and footnotes included.

<!-- END SOURCE: settings.display.textSize.footer -->

#### Display — Text Size’s footer, its second sentence on iPhone and iPad

*It follows the one above. A Mac's own text size reaches only the apps that its Settings list, so the Mac has the first alone (row L201, your answer 1096).*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.textSizeFooter | lines: 1746–1747 | key: settings.display.textSize.footer.system | shared: iOS only -->

The text also grows with the text size you’ve set in iOS’s Settings.

<!-- END SOURCE: settings.display.textSize.footer.system -->

---

#### Reading mode — footer (iPad and Mac)

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | lines: 1899–1900 | key: settings.display.reading.footer -->

“Remember Last” reopens documents in the mode you used last, Read or Research. Research mode shows the Research rail in a side panel beside the document. Read mode hides the rail so you can just read. The rail toggle inside a document always wins for that document.

<!-- END SOURCE: settings.display.reading.footer -->

---

#### Reading mode — footer (iPhone)

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | lines: 1891–1892 | key: settings.display.reading.footer.iphone -->

The Research rail opens as a bottom sheet from the toolbar’s Research button. It never opens on its own, so it cannot cover a document you only meant to read. Edge-Tap Page Turn moves you between documents while the rail is closed.

<!-- END SOURCE: settings.display.reading.footer.iphone -->

#### Reading mode — footer (iPhone), one more sentence at the text sizes for accessibility

*It follows the one above, at iOS's five sizes for accessibility alone (row L201, your answer 1096).*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.body | lines: 1895–1896 | key: settings.display.reading.footer.iphone.bar | shared: iOS only -->

At your text size, with the iPhone upright, the bar under the text does that instead.

<!-- END SOURCE: settings.display.reading.footer.iphone.bar -->

---

#### Custom volume scopes — the coverage-years facet

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | lines: 1048–1049 | key: settings.scopes.facet.coverage.footer -->

Adds volumes whose coverage overlaps the years you set. You can also narrow by editor. Leave both years blank to add by editor name alone. Volumes with no coverage dates never match a year range.

<!-- END SOURCE: settings.scopes.facet.coverage.footer -->

---

#### Every page that reads the search index — the app couldn’t open it

*L173 (your answer 799). A page shows the first as its title and the second under it, and Index Health the title alone. An error from Browse’s **Index Now** would say both as one text, with a period between them.*

<!-- SOURCE: FRUSExplorer/App/BootPlaceholderView.swift | SearchIndexFailureCopy.title | lines: 84–85 | key: searchIndex.failed.title -->

The app couldn’t open its search index

<!-- END SOURCE: searchIndex.failed.title -->

<!-- SOURCE: FRUSExplorer/App/BootPlaceholderView.swift | SearchIndexFailureCopy.detail | lines: 88–89 | key: searchIndex.failed.detail -->

Quit the app and open it again. If this message comes back, the index is damaged. Choose Rebuild From Scratch in Settings → Volumes & Storage to build a new one from the volumes on this device. Your notes, tags, and highlights aren’t affected.

<!-- END SOURCE: searchIndex.failed.detail -->

> ⚠️ **RETIRED — editing this block has no effect.** L173 (your answer 799) replaced it with the two blocks above, since
> **Rebuild From Scratch** now makes a new index where this one told the reader to reinstall the app.
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Browser/BrowserViewModel.swift | key: browser.indexing.pipelineUnavailable -->

FRUS Explorer could not open its search index. This volume cannot be indexed or checked until you restart. Relaunch the app. If the message comes back, the index database is damaged and only reinstalling will rebuild it.

<!-- END SOURCE: browser.indexing.pipelineUnavailable -->

---

### Discovery Tips (TipKit)

*Small popovers that appear beside easy-to-miss controls the first few times you reach them. Each
retires once the control is used. Every tip has a **title** and a **message**; both are editable.
The set is re-armable from Settings ▸ Display ▸ **Show Tips Again**.*

#### Tip — Your Research Tools Live Here
*iPhone / iPad only. Appears on the Research-rail toggle in the document toolbar.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | ResearchRailTip.title | key: tip.researchRail.title | shared: iOS only -->

Your Research Tools Live Here

<!-- END SOURCE: tip.researchRail.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | ResearchRailTip.message | key: tip.researchRail.message | shared: iOS only -->

Citations, the word cloud, archival sources, the cross-reference graph, related documents, and your notes, tags and collections for this document.

<!-- END SOURCE: tip.researchRail.message -->

#### Tip — Tap the Edges to Turn the Page
*iOS only. Appears over the document reading area.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | EdgeTapNavigationTip.title | key: tip.edgeTap.title | shared: iOS only -->

Tap the Edges to Turn the Page

<!-- END SOURCE: tip.edgeTap.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | EdgeTapNavigationTip.message | key: tip.edgeTap.message | shared: iOS only -->

In Read mode, tapping the left or right edge moves to the previous or next document in this volume — the order the editors arranged them in.

<!-- END SOURCE: tip.edgeTap.message -->

#### Tip — Four Ways to Read These Results
*iOS only. Appears on the binoculars menu above search results.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | ExamineResultsTip.title | key: tip.examine.title | shared: iOS only -->

Four Ways to Read These Results

<!-- END SOURCE: tip.examine.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | lines: 137–138 | key: tip.examine.message.v2 | shared: iOS only -->

Place them on a timeline, line every occurrence up on your search term, rank the words that keep company with it, or break them down six ways: by year, volume, person, document type, archival provenance, and subject.

<!-- END SOURCE: tip.examine.message.v2 -->

#### Tip — Facet Rows Are Filters
*iPhone, iPad and macOS — the one tip with a shared anchor. Appears on the facet panel.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | FacetNarrowTip.title | key: tip.facetNarrow.title | shared: iOS+macOS (single edit point) -->

Facet Rows Are Filters

<!-- END SOURCE: tip.facetNarrow.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | FacetNarrowTip.message | key: tip.facetNarrow.message | shared: iOS+macOS (single edit point) -->

Select a person, a document type, or a subject to narrow your search to it. In Years and Volumes, select rows and then Apply. Each narrowing becomes a chip you can clear. The counts cover every result your search found, including any the list doesn’t show.

<!-- END SOURCE: tip.facetNarrow.message -->

#### Tip — Browse References as a List
*iOS and macOS. Appears on the reference-list toggle in the cross-reference graph.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | GraphReferenceListTip.title | key: tip.graphList.title | shared: iOS+macOS (single edit point) -->

Browse References as a List

<!-- END SOURCE: tip.graphList.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | GraphReferenceListTip.message | key: tip.graphList.message | shared: iOS+macOS (single edit point) -->

Open a side panel listing every reference with its date, volume, and the footnote that linked it.

<!-- END SOURCE: tip.graphList.message -->

#### Tip — Timeline or Network
*iOS and macOS. Appears on the layout picker in the cross-reference graph.*

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | TimelineLayoutTip.title | key: tip.timeline.title | shared: iOS+macOS (single edit point) -->

Timeline or Network

<!-- END SOURCE: tip.timeline.title -->

<!-- SOURCE: FRUSExplorer/App/DiscoveryTips.swift | TimelineLayoutTip.message | key: tip.timeline.message | shared: iOS+macOS (single edit point) -->

Timeline places each document at its date — earlier sources left, later responses right. Network shows the citation web instead.

<!-- END SOURCE: tip.timeline.message -->

#### The tip-recall control (Settings ▸ Display)

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | key: settings.display.tips.header | shared: iOS+macOS (single edit point) -->

Discovery Tips

<!-- END SOURCE: settings.display.tips.header -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | key: settings.display.tips.reset | shared: iOS+macOS (single edit point) -->

Show Tips Again

<!-- END SOURCE: settings.display.tips.reset -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | key: settings.display.tips.reset.done | shared: iOS+macOS (single edit point) -->

Tips will appear again as you reach the controls they point at.

<!-- END SOURCE: settings.display.tips.reset.done -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | lines: 1930–1931 | key: settings.display.tips.footer | shared: iOS only (iPhone and iPad) -->

Tips point out controls that are easy to miss, such as the page-turn edges and the ways to read a result set. A tip stops appearing once you use its control, close it, or have seen it three times. This brings them all back.

<!-- END SOURCE: settings.display.tips.footer -->

#### Footer — Tips point out controls that are easy to miss, on the Mac

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView | lines: 1927–1928 | key: settings.display.tips.footer.mac | shared: macOS only -->

Tips point out controls that are easy to miss, such as the rows in Search’s Facets and the reference list in the cross-reference graph. A tip stops appearing once you use its control, close it, or have seen it three times. This brings them all back.

<!-- END SOURCE: settings.display.tips.footer.mac -->

---

## 14. Short strings bumped since the build-42 pass — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### Storage hub — the reindex and maintenance controls

#### No volumes on this device yet. Download them from GitHub,…
<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | lines: 420–421 | key: settings.hub.downloaded.empty.iOS.v2 -->

No volumes on this device yet. Download them from GitHub, or add an XML file you already have.

<!-- END SOURCE: settings.hub.downloaded.empty.iOS.v2 -->

#### Add Volumes, on iPhone and iPad — while the device is offline

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | VolumesStorageHubView.addVolumesSection | lines: 397–398 | key: settings.hub.offline.detail | shared: iOS only (iPhone and iPad) -->

Downloads start when you reconnect.

<!-- END SOURCE: settings.hub.offline.detail -->

#### No volumes on this Mac yet. Download them from GitHub, or…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 402–403 | key: settings.hub.downloaded.empty.v2 -->

No volumes on this Mac yet. Download them from GitHub, or add an XML file you already have.

<!-- END SOURCE: settings.hub.downloaded.empty.v2 -->

#### \(HubCopy.volumes(failures)) could not be indexed
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 560–561 | key: settings.hub.indexFailures.v2 -->

The app couldn’t index \(HubCopy.volumes(failures))

<!-- END SOURCE: settings.hub.indexFailures.v2 -->

#### Under it, on the Mac

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacVolumesStorageHub.storageAndIndexSection | lines: 562–563 | key: settings.hub.indexFailures.detail | shared: macOS only -->

Try Index Remaining again. If it keeps failing, choose Rebuild From Scratch.

<!-- END SOURCE: settings.hub.indexFailures.detail -->

#### Under it, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | VolumesStorageHubView.storageAndIndexSection | lines: 571–572 | key: settings.hub.indexFailures.detail.iOS | shared: iOS only (iPhone and iPad) -->

Try Index Remaining again. If it keeps failing, choose Rebuild From Scratch.

<!-- END SOURCE: settings.hub.indexFailures.detail.iOS -->

#### Only volumes not yet fully indexed.
<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | lines: 543–544 | key: settings.hub.indexRemaining.detail.v2 -->

*The line under **Index Remaining** in Volumes & Storage ▸ Storage & Index on iPhone and iPad. The button indexes each downloaded volume the index holds no document of, and since #1689 each one whose indexing stopped before the app finished writing it to the index, which can hold some of its documents and not the rest. Until then it passed the second kind over, and the line read "Only volumes not yet indexed." (`settings.hub.indexRemaining.detail`).*

Only volumes not yet fully indexed.

<!-- END SOURCE: settings.hub.indexRemaining.detail.v2 -->

#### Index volumes not yet fully indexed
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 531–532 | key: settings.hub.indexRemaining.a11y.v2 -->

*What VoiceOver calls the Mac's **Index Remaining** button; its tooltip is the next block. Since #1689 the button also takes a volume whose indexing stopped before the app finished writing it to the index, so its name no longer reads "Index volumes that have not been indexed yet" (`settings.hub.indexRemaining.a11y`).*

Index volumes not yet fully indexed

<!-- END SOURCE: settings.hub.indexRemaining.a11y.v2 -->

#### Indexes only the volumes that still need it, and leaves t…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 533–534 | key: settings.hub.indexRemaining.help.v2 -->

Indexes only the volumes that still need it, and leaves the rest untouched

<!-- END SOURCE: settings.hub.indexRemaining.help.v2 -->

#### Deletes what the app has built for searching and builds i…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 550–551 | key: settings.hub.rebuild.help.v2 -->

Deletes what the app has built for searching and builds it again from every downloaded volume. Use this if search results look wrong, or if leftovers remain from volumes you deleted.

<!-- END SOURCE: settings.hub.rebuild.help.v2 -->

#### Rebuilds what Spotlight knows about your documents. Quick…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 608–609 | key: settings.hub.spotlight.help.v2 -->

Rebuilds what Spotlight knows about your documents. Quicker than a full reindex, because it reuses text the app has already read.

<!-- END SOURCE: settings.hub.spotlight.help.v2 -->

### Storage hub — index health

#### The app updates the index by itself when a new version im…
<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | lines: 607–608 | key: settings.storage.indexHealth.footer.v2 -->

The app updates the index by itself when a new version improves how indexing works. Check Integrity runs a full check whenever you ask for one.

<!-- END SOURCE: settings.storage.indexHealth.footer.v2 -->

#### Under the Spotlight Index’s rebuild, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | VolumesStorageHubView.advancedSection | lines: 626–627 | key: settings.hub.spotlight.detail | shared: iOS only (iPhone and iPad) -->

Rebuilds what Spotlight knows about your documents.

<!-- END SOURCE: settings.hub.spotlight.detail -->

### Match files — what went wrong with one

*Shown under **Problems** in Settings ▸ Volumes & Storage since row L174 (your answer 805), one line for each reason with how many volumes it covers: “The download didn’t finish. (3 volumes)”. Until then the app wrote these sentences and showed none. Two for things that can’t happen are gone.*

#### A match file the app didn’t keep
<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | lines: 206–207 | key: settings.vectors.error.rejected.v2 -->

This file was made for a different version of the app, so the app didn’t keep it. An app update may fix this.

<!-- END SOURCE: settings.vectors.error.rejected.v2 -->

#### A match file whose download didn’t finish
<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | lines: 203–204 | key: settings.vectors.error.transport.v2 -->

The download didn’t finish.

<!-- END SOURCE: settings.vectors.error.transport.v2 -->

#### A match file from another version
<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | lines: 224–225 | key: settings.vectors.refused.provenance.v2 -->

This file was made for a different version of the app, so this one can’t use it. Download it again.

<!-- END SOURCE: settings.vectors.refused.provenance.v2 -->

#### A damaged match file

<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | SemanticStorageReport.describe(_:) | lines: 227–228 | key: settings.vectors.refused.malformed | shared: iOS+macOS (single edit point) -->

The file is damaged, so the app doesn’t use it. Download it again.

<!-- END SOURCE: settings.vectors.refused.malformed -->

#### A match file the server refused

<!-- SOURCE: FRUSExplorer/Semantic/SemanticStorageReport.swift | SemanticStorageReport.describe(_:) | lines: 194–195 | key: settings.vectors.error.http.v2 %lld | shared: iOS+macOS (single edit point) -->

The server refused the download (error %lld). Try again later.

<!-- END SOURCE: settings.vectors.error.http.v2 %lld -->

### Menus, tooltips, and short labels

#### Chronology, Corpus Analytics, Person Analytics, Cross-Ref…
<!-- L93 (the owner's answer 146): `.v4`, *Series Maps* where it listed *Semantic Analytics*, a new key for a new meaning. -->
<!-- SOURCE: FRUSExplorer/Browser/BrowserView.swift | lines: 532–533 | key: browse.analysisTools.help.v4 -->

Chronology, Corpus Analytics, Person Analytics, Cross-Reference Analytics, Archival Analytics, Series Maps, and the corpus Word Cloud

<!-- END SOURCE: browse.analysisTools.help.v4 -->

#### Corpus, Person, Cross-Reference, and Archival analytics, …
<!-- L93 (the owner's answer 146): `.v4`, *Series Maps* where it listed *Semantic* analytics. -->
<!-- SOURCE: FRUSExplorer/App/MainWindowView.swift | lines: 465–466 | key: mainwindow.tools.analytics.menu.help.v4 -->

Corpus, Person, Cross-Reference, and Archival analytics, Series Maps, Chronology, and Word Cloud

<!-- END SOURCE: mainwindow.tools.analytics.menu.help.v4 -->

#### Research window (⌘⌥R), Collections (⇧⌘K), Archives Visits…
<!-- Archives Visits Phase 3, NEW key (`…help.v2` named three windows; the menu carries four now — the same re-mint `.v2` itself was). -->

<!-- SOURCE: FRUSExplorer/App/MainWindowView.swift | key: mainwindow.tools.myResearch.help.v3 -->

Research window (⌘⌥R), Collections (⇧⌘K), Archives Visits, and Complete History

<!-- END SOURCE: mainwindow.tools.myResearch.help.v3 -->

#### Open Document
<!-- SOURCE: FRUSExplorer/Research/ResearchView.swift | lines: 1253–1254 | key: research.action.openDocument.v2 -->

Open Document

<!-- END SOURCE: research.action.openDocument.v2 -->

#### How the list of collections counts

*(L176, your answer 839.)*

<!-- SOURCE: FRUSExplorer/SeriesAnalytics/SeriesAnalyticsCopy.swift | TopCollectionsCopy.method | lines: 268–269 | key: series.provenance.topCollections.method.v5 | shared: iOS+macOS (single edit point) -->

The colors show who holds the records, not the eleven kinds of source note above, and the Categories menu doesn’t change this list. The list counts whole eras, so years that end partway through an era still count all of it. The first era takes in the volumes for years before 1900, which the charts above leave out.

<!-- END SOURCE: series.provenance.topCollections.method.v5 -->

#### Digitized Scans
<!-- SOURCE: FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift | lines: 2313–2314 | key: source.explorer.scans.header.v2 -->

Digitized Scans

<!-- END SOURCE: source.explorer.scans.header.v2 -->


## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.13 Settings

*Footers, empty states and confirmations across Settings that §6 does not carry — Tags, Projects, Volume Scopes, Search, Display, Summarization, Connections (NARA and Zotero), Data & Recovery, the storage hubs, vector and model storage, index health and the research data export. Settings is assembled from more than one view file, so several strings are declared twice; the SOURCE line names every file that carries one.*

#### Footer — Adds all \(…) generated summaries to the JSON export. Off…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.summariesFooter(_:) | lines: 966–973 | keys: settings.export.includeSummaries.footer.none, settings.export.includeSummaries.footer.one, settings.export.includeSummaries.footer.many -->

**None:** You have no generated summaries to add yet.

**One:** Adds %@ generated summary to the JSON export. Off by default since AI output can be large.

**More:** Adds all %@ generated summaries to the JSON export. Off by default since AI output can be large.

<!-- END SOURCE: settings.export.includeSummaries.footer -->

#### Footer — One Markdown file per research note, with a citation and…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.body | lines: 225–226 | key: settings.export.markdown.footer -->

One Markdown file per research note, with a citation and link back to the source document. Compatible with Obsidian and similar note-taking tools.

<!-- END SOURCE: settings.export.markdown.footer -->

#### Footer — A complete copy of the search index, for analysis with your…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.databaseExportSection | lines: 309–310 | key: settings.export.database.footer | shared: macOS only -->

A complete copy of the search index, for analysis with your own tools. With the switch off, your notes, summaries, and tags are erased from the copy for good. The app checks the copy, and tells you if anything is wrong with it. The file can be as large as the index itself.

<!-- END SOURCE: settings.export.database.footer -->

#### Under Export Research Database…, when the copy fails its check
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.integrityProblem | lines: 705–706 | key: settings.export.database.integrity.v2 %@ %@ | shared: macOS only -->

*%1$@ is the copy’s size, and %2$@ what SQLite found wrong.*

The app saved the copy (%1$@), but something is wrong with it. Export it again. If the same thing happens, choose Rebuild From Scratch, in Volumes & Storage, then export once more.

Diagnostic: %2$@

<!-- END SOURCE: settings.export.database.integrity.v2 %@ %@ -->

*The line under Export Research Database… on the Mac (#1910): the index version the copy will carry, which a tool that reads the copy may require, or why the button waits. The Mac shows one of the five at a time, and the done line after a copy that verified.*

#### The copy will carry index version \(…).
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.line | lines: 682–683 | key: settings.export.database.indexVersion | shared: macOS only -->

The copy will carry index version \(installed).

<!-- END SOURCE: settings.export.database.indexVersion -->

#### The copy will carry index version \(…), not this build’s \(…).
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.line | lines: 679–680 | key: settings.export.database.indexVersion.older | shared: macOS only -->

The copy will carry index version \(installed), not this build’s \(current).

<!-- END SOURCE: settings.export.database.indexVersion.older -->

#### The index is being updated to version \(…). You can export it…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.line | lines: 668–669 | key: settings.export.database.indexVersion.updatingTo | shared: macOS only -->

The index is being updated to version \(current). You can export it when the update is done.

<!-- END SOURCE: settings.export.database.indexVersion.updatingTo -->

#### The index is being updated. You can export it when the update is done.
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.line | lines: 671–672 | key: settings.export.database.indexVersion.updating | shared: macOS only -->

The index is being updated. You can export it when the update is done.

<!-- END SOURCE: settings.export.database.indexVersion.updating -->

#### The index has no version recorded yet.
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.line | lines: 675–676 | key: settings.export.database.indexVersion.none | shared: macOS only -->

The index has no version recorded yet.

<!-- END SOURCE: settings.export.database.indexVersion.none -->

#### Exported \(…), index version \(…).
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DatabaseExportIndexVersion.doneLine | lines: 692–693 | key: settings.export.database.done.withVersion | shared: macOS only -->

Exported \(size), index version \(version).

<!-- END SOURCE: settings.export.database.done.withVersion -->

*On the Mac each of the three file exports is also saved where the reader chooses (R6a, F3): the JSON in a save panel, and the notes and the query log in a new folder inside the folder an open panel chooses, numbered when one of the name is there. The share menu stays beside each, and a line under the row says where the files went. iOS keeps its share sheet.*

#### Export as JSON…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.jsonExportRow | lines: 435–435 | key: settings.export.json.action.mac | shared: macOS only -->

Export as JSON…

<!-- END SOURCE: settings.export.json.action.mac -->

#### Share…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.shareTitle | lines: 421–421 | key: settings.export.share | shared: macOS only -->

Share…

<!-- END SOURCE: settings.export.share -->

#### Export Notes as Markdown (\(…))…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.markdownExportRow | lines: 487–488 | key: settings.export.markdown.action.mac | shared: macOS only -->

Export Notes as Markdown (\(markdownExportURLs.count))…

<!-- END SOURCE: settings.export.markdown.action.mac -->

#### FRUS Research Notes
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.markdownExportRow | lines: 480–481 | key: settings.export.markdown.folderName | shared: macOS only -->

FRUS Research Notes

<!-- END SOURCE: settings.export.markdown.folderName -->

#### Choose a folder. Your notes are saved in a new folder inside…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.markdownExportRow | lines: 482–483 | key: settings.export.markdown.panelMessage | shared: macOS only -->

Choose a folder. Your notes are saved in a new folder inside it, “FRUS Research Notes,” one Markdown file per note.

<!-- END SOURCE: settings.export.markdown.panelMessage -->

#### Export Query Log as a Method Appendix…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.appendixExportRow | lines: 533–534 | key: settings.export.appendix.action.mac | shared: macOS only -->

Export Query Log as a Method Appendix…

<!-- END SOURCE: settings.export.appendix.action.mac -->

#### FRUS Query Log
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.appendixExportRow | lines: 526–527 | key: settings.export.appendix.folderName | shared: macOS only -->

FRUS Query Log

<!-- END SOURCE: settings.export.appendix.folderName -->

#### Choose a folder. The query log is saved in a new folder inside…
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.appendixExportRow | lines: 528–529 | key: settings.export.appendix.panelMessage | shared: macOS only -->

Choose a folder. The query log is saved in a new folder inside it, “FRUS Query Log,” as a Markdown table and a CSV.

<!-- END SOURCE: settings.export.appendix.panelMessage -->

#### Export Here
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.saveFolderExport | lines: 396–396 | key: settings.export.folder.prompt | shared: macOS only -->

Export Here

<!-- END SOURCE: settings.export.folder.prompt -->

#### Saved “\(…)” in \(…).
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.savedFileLine | lines: 860–861 | key: settings.export.saved.file | shared: macOS only -->

Saved “\(name)” in \(folder).

<!-- END SOURCE: settings.export.saved.file -->

#### Saved %1$@ file in a new folder, “%2$@,” in %3$@.
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.savedFolderLine | lines: 872–873 | key: settings.export.saved.folder.one %@ | shared: macOS only -->

Saved %1$@ file in a new folder, “%2$@,” in %3$@.

<!-- END SOURCE: settings.export.saved.folder.one %@ -->

#### Saved %1$@ files in a new folder, “%2$@,” in %3$@.
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.savedFolderLine | lines: 874–875 | key: settings.export.saved.folder.many %@ | shared: macOS only -->

Saved %1$@ files in a new folder, “%2$@,” in %3$@.

<!-- END SOURCE: settings.export.saved.folder.many %@ -->

#### A file that couldn’t be saved — the disk is full
*In Data & Recovery, under the export; in a collection’s Export Complete window, under the file’s name; and in the alert over a chart, a map, a word cloud, a citation or a catalog record. The app puts the period inside the quotation mark: “There isn’t enough space on “Stick.” Free up some space there, or choose another folder.” `%@` is the disk’s name.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.failedLine | lines: 898–899 | key: failure.save.noSpace %@ | shared: macOS only -->

There isn’t enough space on “%@”. Free up some space there, or choose another folder.

<!-- END SOURCE: failure.save.noSpace %@ -->

#### A file that couldn’t be saved — the app may not write in the folder
*The same places. `%@` is the folder’s name, as Finder shows it.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.failedLine | lines: 904–905 | key: failure.save.notAllowed %@ | shared: macOS only -->

The app can’t save in “%@”. Choose another folder.

<!-- END SOURCE: failure.save.notAllowed %@ -->

#### A file that couldn’t be saved — the file it would replace is locked
*The same places, where the file the reader chose to replace is locked. `%@` is its name.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.lockedLine | lines: 923–924 | key: failure.save.locked %@ | shared: macOS only -->

“%@” is locked, so the app can’t replace it. Unlock the file in Finder, or save under another name.

<!-- END SOURCE: failure.save.locked %@ -->

#### A file that couldn’t be saved — anything else
*The same places, for any other cause: a folder that has gone, for one.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.failedLine | lines: 908–909 | key: failure.save.other %@ | shared: macOS only -->

The app couldn’t save in “%@”. Make sure the folder is still there, or choose another one.

<!-- END SOURCE: failure.save.other %@ -->

#### The alert when a file can’t be saved
*Over a document’s BibTeX or Zotero file, and over a catalog record from Source Explorer (your answer 776). Under it the alert gives the Mac’s own reason, as above. The Zotero file’s alert was titled “Could Not Save File.”*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | ExportDestinationWriter.saveOrSayWhy | lines: 946–946 | key: export.save.failed.title | shared: macOS only -->

Couldn’t Save the File

<!-- END SOURCE: export.save.failed.title -->

#### The included copy of the terms could not be loaded. The…

> ⚠️ **RETIRED — editing this block has no effect.** The bundled Gemma Terms screen went with
> EmbeddingGemma 300m (B4, 2026-10-15). Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSExplorer/Settings/AboutView.swift | GemmaTermsView.body | key: about.gemmaTerms.missing -->

The included copy of the terms could not be loaded. The authoritative text is at the link below.

<!-- END SOURCE: about.gemmaTerms.missing -->

#### No key yet. Source Explorer and Look Up in NARA need one…
<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView.statusDetail | lines: 171–172 | key: settings.connections.nara.off -->

No key yet. Source Explorer and Look Up in NARA need one to search the NARA Catalog.

<!-- END SOURCE: settings.connections.nara.off -->

#### Connections — the NARA Catalog’s row, with a key

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView.statusDetail | lines: 169–170 | key: settings.connections.nara.on | shared: iOS+macOS (single edit point) -->

Key stored. Source Explorer and Look Up in NARA can search the NARA Catalog.

<!-- END SOURCE: settings.connections.nara.on -->

#### NARA Catalog — under the status

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | NARACatalogConnectionView.body | lines: 276–277 | key: settings.connections.nara.status.footer | shared: iOS+macOS (single edit point) -->

The app keeps your key in your keychain, and iCloud Keychain shares it with your other devices.

<!-- END SOURCE: settings.connections.nara.status.footer -->

#### Alert message — Source Explorer and Look Up in NARA can’t search the NARA…
<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | NARACatalogConnectionView.body | lines: 396–397 | key: settings.connections.nara.remove.message -->

Source Explorer and Look Up in NARA can’t search the NARA Catalog without it, here or on any device that shares your iCloud Keychain. Nothing you’ve already saved is affected.

<!-- END SOURCE: settings.connections.nara.remove.message -->

#### This counts the requests from this device that NARA…
<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | NARACatalogConnectionView.usageFooter | lines: 410–411 | key: settings.connections.nara.usage.footer -->

This counts the requests from this device that NARA answered in the last 30 days. NARA limits how many you can make, and the app can’t see how close you are.

<!-- END SOURCE: settings.connections.nara.usage.footer -->

#### Alert message — This disconnects every device that shares your iCloud…
<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.body | lines: 576–577 | key: settings.connections.zotero.disconnect.message -->

This disconnects every device that shares your iCloud Keychain. You can no longer send documents with your tags and notes, and sending a collection saves a file, which Zotero can import on a Mac. Anything already sent stays in your Zotero library.

<!-- END SOURCE: settings.connections.zotero.disconnect.message -->

#### Connections — Zotero’s row, not connected

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView.zoteroDetail | lines: 153–154 | key: settings.connections.zotero.off | shared: iOS+macOS (single edit point) -->

Not connected. Connect to send documents, tags, and notes to your Zotero library.

<!-- END SOURCE: settings.connections.zotero.off -->

#### Connections — Zotero’s row, connected

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView.zoteroDetail | lines: 160–161 | key: settings.connections.zotero.on | shared: iOS+macOS (single edit point) -->

Connected as \(username). The app can send documents, tags, and notes to your Zotero library.

<!-- END SOURCE: settings.connections.zotero.on -->

#### Connections — Zotero’s row, connected, where Zotero gave no name

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionsView.zoteroDetail | lines: 157–158 | key: settings.connections.zotero.on.unnamed | shared: iOS+macOS (single edit point) -->

Connected. The app can send documents, tags, and notes to your Zotero library.

<!-- END SOURCE: settings.connections.zotero.on.unnamed -->

#### Zotero — under the status

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.body | lines: 511–512 | key: settings.connections.zotero.status.footer | shared: iOS+macOS (single edit point) -->

The app keeps your key in your keychain, and iCloud Keychain shares it with your other devices.

<!-- END SOURCE: settings.connections.zotero.status.footer -->

#### Zotero — under Account, connected

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.accountSection | lines: 610–611 | key: settings.connections.zotero.account.footer.on | shared: iOS+macOS (single edit point) -->

While you’re connected, a document’s Share button offers Send to Zotero Library, and a collection you send goes straight there instead of to a file.

<!-- END SOURCE: settings.connections.zotero.account.footer.on -->

#### Footer — The key is checked with Zotero before it’s stored, so a bad…
<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.accountSection | lines: 612–613 | key: settings.connections.zotero.account.footer.off -->

The key is checked with Zotero before it’s stored, so a bad paste is caught here rather than the first time you try to send something.

<!-- END SOURCE: settings.connections.zotero.account.footer.off -->

#### Connections — the keychain refuses a key

*Added by row L174 (your answers 815 and 823). In red beside **Save** for the NARA key and beside **Connect** for Zotero’s, and the key stays in its field. The NARA screen used to print the error’s own words, “The operation couldn’t be completed. (FRUSExplorer.KeychainError error 0.)”, and Zotero’s said nothing.*

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionKeychainCopy.notSaved | lines: 20–21 | key: settings.connections.keychain.notSaved | shared: iOS+macOS (single edit point) -->

The app couldn’t save the key in your keychain. Try again.

<!-- END SOURCE: settings.connections.keychain.notSaved -->

#### Connections — the keychain won’t give a key up

*After **Remove Key** for NARA, and after **Disconnect** for Zotero, whose connection stays as it was.*

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ConnectionKeychainCopy.notRemoved | lines: 26–27 | key: settings.connections.keychain.notRemoved | shared: iOS+macOS (single edit point) -->

The app couldn’t remove the key from your keychain. Try again.

<!-- END SOURCE: settings.connections.keychain.notRemoved -->

#### Create a named set of volumes to use as a search scope…
<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopesView.body | lines: 93–94 | key: settings.scopes.empty.detail | same text also in: FRUSExplorer/Settings/FRUSSettingsView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

Create a named set of volumes to use as a search scope — for example, every volume covering a crisis, a region, or an administration.

<!-- END SOURCE: settings.scopes.empty.detail -->

#### Footer — Scopes sync to your other devices via iCloud. Deleting a…
<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopesView.body | lines: 130–131 | key: settings.scopes.footer -->

Scopes sync to your other devices via iCloud. Deleting a scope does not affect searches already run with it.

<!-- END SOURCE: settings.scopes.footer -->

#### %lld volumes selected · %lld indexed. Volumes you haven’t…
<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopeEditorView.footerLine(selected:indexed:) | lines: 333–336 | keys: settings.scopes.editor.footer.one, settings.scopes.editor.footer.many -->

**One:** %1$@ volume selected · %2$@ indexed. Volumes you haven’t downloaded stay in the scope and take effect once indexed.

**More:** %1$@ volumes selected · %2$@ indexed. Volumes you haven’t downloaded stay in the scope and take effect once indexed.

<!-- END SOURCE: settings.scopes.editor.footer.one/.many -->

#### Add Volumes By… — under Person…

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopeEditorView.addByFacetMenu | lines: 372–373 | key: settings.scopes.facet.person.detail | shared: iOS+macOS (single edit point) -->

Looks only in volumes you’ve indexed

<!-- END SOURCE: settings.scopes.facet.person.detail -->

#### Add Volumes By… ▸ Person… — what VoiceOver says choosing a person does

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopeEditorView.facetPicker | lines: 639–640 | key: settings.scopes.facet.person.hint | shared: iOS+macOS (single edit point) -->

Adds the volumes that mention this person to the scope

<!-- END SOURCE: settings.scopes.facet.person.hint -->

#### Add Volumes By… — the Office’s own tags

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopeEditorView.addByFacetMenu | lines: 380–381 | key: settings.scopes.facet.tag | shared: iOS+macOS (single edit point) -->

Office of the Historian Tag…

<!-- END SOURCE: settings.scopes.facet.tag -->

#### Add Volumes By… — what VoiceOver says choosing a subject or a tag does

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | SubjectFacetPicker.catalogList | lines: 863–864 | key: settings.scopes.facet.add.hint | shared: iOS+macOS (single edit point) -->

Adds these volumes to the scope

<!-- END SOURCE: settings.scopes.facet.add.hint -->

#### Alert message — Nothing has been deleted yet… (iPhone)
<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.relaunchMessage | lines: 380–381 | key: settings.dataRecovery.fixSync.relaunch.message.iPhone | shared: iOS only -->

*Under the heading “Quit and Reopen to Finish”, right after the reader confirms Fix iCloud Sync, on iPhone. Reworded by row L174 (your answers 792 and 815): the reader stays in Settings and sees it, where the welcome took its place. The iPad and the Mac have the next two.*

Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost. To quit, open the App Switcher and swipe up on the app.

<!-- END SOURCE: settings.dataRecovery.fixSync.relaunch.message.iPhone -->

#### Alert message — Nothing has been deleted yet… (iPad)

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.relaunchMessage | lines: 383–384 | key: settings.dataRecovery.fixSync.relaunch.message.iPad | shared: iPadOS only -->

Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost. To quit, open the App Switcher and swipe up on each of the app’s windows.

<!-- END SOURCE: settings.dataRecovery.fixSync.relaunch.message.iPad -->

#### Alert message — Nothing has been deleted yet… (Mac)

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.relaunchMessage | lines: 386–387 | key: settings.dataRecovery.fixSync.relaunch.message.mac | shared: macOS only -->

Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost.

<!-- END SOURCE: settings.dataRecovery.fixSync.relaunch.message.mac -->

#### The button that withdraws a Fix iCloud Sync that’s waiting

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.recoverySection | lines: 237–238 | key: settings.dataRecovery.fixSync.cancelRequest | shared: iOS+macOS (single edit point) -->

Cancel Fix iCloud Sync

<!-- END SOURCE: settings.dataRecovery.fixSync.cancelRequest -->

#### Footer — Records that use these will fail to upload until the…
<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | SchemaDeployStatusView.body | lines: 628–629 | key: settings.dataRecovery.schema.awaiting.footer -->

Records that use these will fail to upload until the developer publishes the schema update in the CloudKit Dashboard. Everything else syncs normally.

<!-- END SOURCE: settings.dataRecovery.schema.awaiting.footer -->

#### Footer — Fields the app declares but nothing writes yet. They cannot…
<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | SchemaDeployStatusView.body | lines: 648–649 | key: settings.dataRecovery.schema.reserved.footer -->

Fields the app declares but nothing writes yet. They cannot be published until a future version records one, and nothing syncs differently because of them.

<!-- END SOURCE: settings.dataRecovery.schema.reserved.footer -->

#### iCloud has to be told about each kind of record the app…
<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | SchemaDeployStatusView.explanation | lines: 683–684 | key: settings.dataRecovery.schema.about.current -->

iCloud has to be told about each kind of record the app saves before it will accept one. Everything this version saves has been published, so nothing is being held back for this reason.

<!-- END SOURCE: settings.dataRecovery.schema.about.current -->

#### Data & Recovery — the iCloud Schema row, up to date

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | DataRecoveryView.schemaRow | lines: 209–210 | key: settings.dataRecovery.schema.detail.current | shared: iOS+macOS (single edit point) -->

Published \(CloudKitSchemaInventory.deployedDay()), and matches this version of the app

<!-- END SOURCE: settings.dataRecovery.schema.detail.current -->

#### iCloud Schema — under Last published

<!-- SOURCE: FRUSExplorer/Settings/DataRecoveryView.swift | SchemaDeployStatusView.body | lines: 600–601 | key: settings.dataRecovery.schema.lastPublished.detail | shared: iOS+macOS (single edit point) -->

Build \(CloudKitSchemaInventory.deployedThroughBuild)

<!-- END SOURCE: settings.dataRecovery.schema.lastPublished.detail -->

#### Footer — The app files your new notes, collections, Archives…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsProjectsPane.body | lines: 262–263 | key: settings.projects.active.footer | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

The app files your new notes, collections, Archives Visits, summaries, and history under the active project. Your lists still show everything, whichever project is active. In Global Context, new work belongs to no project.

<!-- END SOURCE: settings.projects.active.footer -->

#### No projects yet. A project gathers the notes, collections,…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsProjectsPane.body | lines: 270–271 | key: settings.projects.empty.where | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

No projects yet. A project gathers the notes, collections, Archives Visits, summaries, and history of one line of research.

<!-- END SOURCE: settings.projects.empty.where -->

#### A project’s row, with nothing filed in it

<!-- SOURCE: FRUSCoreKit/Models/ResearchItemCounts.swift | ResearchItemCounts.summary | lines: 144–144 | key: settings.list.project.empty | shared: iOS+macOS (single edit point) -->

No notes or collections yet

<!-- END SOURCE: settings.list.project.empty -->

#### Footer — This order is also the order of the Active Project picker…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsProjectsPane.body | lines: 332–333 | key: settings.projects.list.footer.order.mac | shared: macOS only -->

This order is also the order of the Active Project picker, the Switch Project menu, and the note editor’s project list. Right-click a project to move it.

<!-- END SOURCE: settings.projects.list.footer.order.mac -->

#### Footer — Open Tags to rename, merge, or delete a tag. Open Volume…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsProjectsPane.body | lines: 357–358 | key: settings.projects.related.footer | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

Open Tags to rename, merge, or delete a tag. Open Volume Scopes to edit or delete a scope — scopes cannot be merged.

<!-- END SOURCE: settings.projects.related.footer -->

#### Projects ▸ Related, on iPhone and iPad — one working corpus

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | WorkingCorporaRow.detail | lines: 641–641 | key: settings.corpora.detail.one | shared: iOS+macOS (single edit point) -->

%@ corpus

<!-- END SOURCE: settings.corpora.detail.one -->

#### Projects ▸ Related, on iPhone and iPad — several working corpora

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | WorkingCorporaRow.detail | lines: 642–642 | key: settings.corpora.detail.many | shared: iOS+macOS (single edit point) -->

%@ corpora

<!-- END SOURCE: settings.corpora.detail.many -->

#### Projects ▸ Related, on iPhone and iPad — how many aren’t fully indexed

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | WorkingCorporaRow.detail | lines: 644–645 | key: settings.corpora.detail.notFullyIndexed %@ | shared: iOS+macOS (single edit point) -->

%@ not fully indexed

<!-- END SOURCE: settings.corpora.detail.notFullyIndexed %@ -->

#### Footer — Named sets of volumes usable as search scopes. Scopes sync…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsScopesPane.body | lines: 500–501 | key: settings.scopes.pane.subtitle | shared: macOS only -->

Named sets of volumes usable as search scopes. Scopes sync to your other devices via iCloud; volumes you haven’t downloaded stay in a scope and take effect once indexed.

<!-- END SOURCE: settings.scopes.pane.subtitle -->

#### No tags yet. Tags are the labels you apply to research…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsTagsPane.body | lines: 640–641 | key: settings.tags.empty.where | same text also in: FRUSExplorer/Settings/SettingsView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

No tags yet. Tags are the labels you apply to research notes and documents as you read — create one here, or from any note.

<!-- END SOURCE: settings.tags.empty.where -->

#### Tags, on iPhone and iPad — the list’s footer, its first sentence

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | UserTagsView.body | lines: 550–551 | key: settings.tags.list.footer.grammar | shared: iOS+macOS (single edit point) -->

Your tags work in every project.

<!-- END SOURCE: settings.tags.list.footer.grammar -->

#### Footer — Tags are labels you apply to research notes and documents.…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsTagsPane.body | lines: 704–705 | key: settings.tags.pane.subtitle | shared: macOS only -->

Tags are labels you apply to research notes and documents. They work in every project.

<!-- END SOURCE: settings.tags.pane.subtitle -->

#### Footer — This order is also the order of your tags in the note…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsTagsPane.body | lines: 706–707 | key: settings.tags.list.footer.order.mac | shared: macOS only -->

This order is also the order of your tags in the note editor, the document tag picker, and Search. Right-click a tag to move it.

<!-- END SOURCE: settings.tags.list.footer.order.mac -->

#### Not available on this device. You can still edit your…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.body | lines: 786–787 | key: settings.summarization.availability.unavailable | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

Not available on this device. You can still edit your prompts, and use them on a device that has Apple Intelligence once they sync.

<!-- END SOURCE: settings.summarization.availability.unavailable -->

#### Apple Intelligence can write summaries here

<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.body | lines: 776–777 | key: settings.summarization.availability.ready | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

Ready. Apple Intelligence writes summaries on this device.

<!-- END SOURCE: settings.summarization.availability.ready -->

*L20 (#1920, HCD-5): said only where the device cannot run Apple Intelligence. Turned off, or with its model not ready yet, the row says why (`ai.availability.*`, in 08), then the block below.*

#### You can still edit your prompts, and use them on a device…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.body | lines: 788–789 | key: settings.summarization.availability.unavailable.prompts | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

You can still edit your prompts, and use them on a device that has Apple Intelligence once they sync.

<!-- END SOURCE: settings.summarization.availability.unavailable.prompts -->

#### Footer — The prompts the app ships with. They can’t be edited…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.body | lines: 816–817 | key: settings.summarization.standard.footer | same text also in: FRUSExplorer/Settings/SettingsView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

The prompts the app ships with. They can’t be edited — start from one with Use as Template.

<!-- END SOURCE: settings.summarization.standard.footer -->

#### No prompts of your own yet. Prompts you create appear here…
<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.body | lines: 825–826 | key: settings.summarization.user.empty.where | same text also in: FRUSExplorer/Settings/SettingsView.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

No prompts of your own yet. Prompts you create appear here and sync to your other devices via iCloud.

<!-- END SOURCE: settings.summarization.user.empty.where -->

#### Under New Batch Run…

<!-- SOURCE: FRUSExplorer/Settings/FRUSSettingsView.swift | SettingsSummarizationPane.generateSection | lines: 915–916 | key: settings.summarization.newRun.detail | same text also in: FRUSExplorer/Settings/SettingsView.swift -->

Scope, prompt, and progress.

<!-- END SOURCE: settings.summarization.newRun.detail -->

#### Under Generate Summaries, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SummarizationPromptsSettingsView.headnoteFooter | lines: 1338–1339 | key: settings.summarization.generate.footer | shared: iOS+macOS (single edit point) -->

Runs continue after you leave the app if “Continue in the background” is on in New Batch Run. The switch applies to every run.

<!-- END SOURCE: settings.summarization.generate.footer -->

#### Under Generated so far — one headnote draft

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | PromptSummaryTally.headnoteDraftsNote | lines: 71–72 | key: settings.summarization.headnotes.v2.one | shared: iOS+macOS (single edit point) -->

The count above leaves out %@ collection headnote draft.

<!-- END SOURCE: settings.summarization.headnotes.v2.one -->

#### Under Generated so far — several headnote drafts

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | PromptSummaryTally.headnoteDraftsNote | lines: 73–74 | key: settings.summarization.headnotes.v2.many | shared: iOS+macOS (single edit point) -->

The count above leaves out %@ collection headnote drafts.

<!-- END SOURCE: settings.summarization.headnotes.v2.many -->

#### Last run — none yet

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 120–121 | key: settings.summarization.lastRun.none | shared: iOS+macOS (single edit point) -->

None since you opened the app

<!-- END SOURCE: settings.summarization.lastRun.none -->

#### Last run — a run that has just started

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 128–129 | key: settings.summarization.lastRun.enumerating | shared: iOS+macOS (single edit point) -->

Running · finding the documents

<!-- END SOURCE: settings.summarization.lastRun.enumerating -->

#### Last run — a run under way

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 124–125 | key: settings.summarization.lastRun.running %@ %@ | shared: iOS+macOS (single edit point) -->

Running · %1$@ of %2$@

<!-- END SOURCE: settings.summarization.lastRun.running %@ %@ -->

#### Last run — it finished, and some documents failed

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 146–147 | key: settings.summarization.lastRun.partial %@ %@ | shared: iOS+macOS (single edit point) -->

Finished · %1$@ summarized, %2$@ failed

<!-- END SOURCE: settings.summarization.lastRun.partial %@ %@ -->

#### Last run — it was stopped

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 154–155 | key: settings.summarization.lastRun.cancelled.partial %@ | shared: iOS+macOS (single edit point) -->

Stopped · %@ summarized

<!-- END SOURCE: settings.summarization.lastRun.cancelled.partial %@ -->

#### Last run — it found no documents

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationPaneModel.swift | BatchRunReceipt.text | lines: 136–137 | key: settings.summarization.lastRun.noDocuments | shared: iOS+macOS (single edit point) -->

Nothing to do · no matching documents

<!-- END SOURCE: settings.summarization.lastRun.noDocuments -->

#### The prompt editor — under Prompt Text

<!-- SOURCE: FRUSExplorer/Summarization/PromptEditorView.swift | PromptEditorView.promptTextSection | lines: 362–363 | key: prompt.editor.promptText.hint | shared: iOS+macOS (single edit point) -->

Put {{DOCUMENT}} where the document’s text belongs. Without it, Apple Intelligence never sees the document.

<!-- END SOURCE: prompt.editor.promptText.hint -->

#### The prompt editor — the button that puts a template in the prompt’s place

<!-- SOURCE: FRUSExplorer/Summarization/PromptEditorView.swift | PromptEditorView.templateSection | lines: 343–344 | key: prompt.editor.template.reset | shared: iOS+macOS (single edit point) -->

Replace with a Template…

<!-- END SOURCE: prompt.editor.template.reset -->

#### The prompt editor — the fields’ header

<!-- SOURCE: FRUSExplorer/Summarization/PromptEditorView.swift | SchemaBuilderSection.body | lines: 448–449 | key: prompt.editor.schema.header | shared: iOS+macOS (single edit point) -->

Fields

<!-- END SOURCE: prompt.editor.schema.header -->

#### Tooltip (macOS) / VoiceOver hint (iOS) — Copies a record of this index to cite with your research:…
<!-- SOURCE: FRUSExplorer/Settings/IndexHealthView.swift | IndexHealthView.researchStateButton | lines: 216–217 | key: indexHealth.researchState.help -->

Copies a record of this index to cite with your research: the app’s version, the index’s version, the volumes in it, and the versions of its subjects and match files.

<!-- END SOURCE: indexHealth.researchState.help -->

#### Index health — an earlier version of the app built the index

<!-- SOURCE: FRUSExplorer/Settings/IndexHealthView.swift | IndexHealthView.statusDetail | lines: 171–172 | key: indexHealth.detail.pending.v2 | shared: iOS+macOS (single edit point) -->

An earlier version of the app built this index. The app updates it by itself.

<!-- END SOURCE: indexHealth.detail.pending.v2 -->

#### Tooltip (macOS) / VoiceOver hint (iOS) — Read the whole search index and list any problems in it…
<!-- SOURCE: FRUSExplorer/Settings/IndexHealthView.swift | IndexHealthView.integrityButton | lines: 271–272 | key: indexHealth.integrity.help -->

Read the whole search index and list any problems in it. With a large library, this can take a minute or more.

<!-- END SOURCE: indexHealth.integrity.help -->

#### Check Integrity — what to do about problems

<!-- SOURCE: FRUSExplorer/Settings/IndexHealthView.swift | IndexHealthView.integrityResultRows | lines: 297–298 | key: settings.storage.integrity.suggestion | shared: iOS+macOS (single edit point) -->

To fix these problems, choose Rebuild From Scratch, under Storage & Index.

<!-- END SOURCE: settings.storage.integrity.suggestion -->

#### Tooltip — Compares your volumes with the published copies, and lists…
<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.listButtons | lines: 124–125 | key: settings.hub.corrections.help | shared: macOS only -->

Compares your volumes with the published copies, and lists any that differ

<!-- END SOURCE: settings.hub.corrections.help -->

#### Tooltip — Re-reads the FRUS repository’s volume list, adding any volume…
<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.listButtons | lines: 148–149 | key: settings.hub.catalog.help.v3 | shared: macOS only -->

Re-reads the FRUS repository’s volume list, adding any volume the Office of the Historian has published since, refreshing each volume’s download link and size, and dropping any the Office has withdrawn

<!-- END SOURCE: settings.hub.catalog.help.v3 -->

#### Tooltip — Lists volumes the app can download again that have no…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacVolumesStorageHub.storageAndIndexSection | lines: 516–517 | key: settings.hub.freeUp.help | shared: macOS only -->

Lists volumes the app can download again that have no notes, collections, or summaries, so you can remove them

<!-- END SOURCE: settings.hub.freeUp.help -->

#### Tooltip — This volume has notes, collections, or summaries, so Free…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacAllVolumesSheet.row | lines: 1293–1294 | key: settings.hub.protected.help | shared: macOS only -->

This volume has notes, collections, or summaries, so Free Up Space doesn’t list it.

<!-- END SOURCE: settings.hub.protected.help -->

#### Empty state — The app downloads every volume in the series that isn’t…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacDownloadVolumesSheet.body | lines: 1426–1427 | key: settings.hub.browse.corpus.body | shared: macOS only -->

The app downloads every volume in the series that isn’t already on this Mac.

<!-- END SOURCE: settings.hub.browse.corpus.body -->

#### Download from GitHub… — under Subseries

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacDownloadVolumesSheet.body | lines: 1394–1395 | key: settings.hub.browse.subseries.detail | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

Choose one or more subseries, each named for the year or years it covers.

<!-- END SOURCE: settings.hub.browse.subseries.detail -->

#### Download from GitHub… — the summary for the whole series

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacDownloadVolumesSheet.selectionSummary | lines: 1614–1615 | key: settings.hub.browse.summary.corpus | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

The series has \(HubCopy.volumes(allVolumes.count)). The app downloads the ones you don’t have.

<!-- END SOURCE: settings.hub.browse.summary.corpus -->

#### \(…) · \(…) of XML, plus about as much again in search index.…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacDownloadVolumesSheet.corpusDetail | lines: 1607–1608 | key: settings.hub.browse.corpus.detail | shared: iOS+macOS (one text on both hubs since #1483; VolumesStorageHubView.swift declares it too, in DownloadVolumesBrowseView.scopeFooter) | same text also in: FRUSExplorer/Settings/VolumesStorageHubView.swift -->

\(HubCopy.volumes(allVolumes.count)) · \(xml) of XML, plus about as much again in search index. Downloads run in the background and resume across launches.

<!-- END SOURCE: settings.hub.browse.corpus.detail -->

*The Entire Corpus card’s detail in the Mac’s download sheet, and the footer under the iPhone and iPad picker. The Mac took the second sentence on 2026-10-01: its downloads use the same background transfer and keep the volumes still waiting in their queue. That was checked in the code, not yet tried on a Mac, and a volume that is mid-download when the app quits comes back only if macOS kept that transfer going. On the Mac the panel below the card, the block above this one, says it too.*

#### Select volumes to remove. Volumes with notes, collections,…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacManageStorageSheet.body | lines: 1739–1740 | key: settings.hub.freeUp.subtitle | shared: macOS only -->

Select volumes to remove. Volumes with notes, collections, or summaries aren’t listed, nor are volumes the app can’t download again.

<!-- END SOURCE: settings.hub.freeUp.subtitle -->

#### Empty state — Free Up Space lists only volumes the app can download…
<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | MacManageStorageSheet.body | lines: 1758–1759 | key: settings.hub.freeUp.none.detail | shared: macOS only -->

Free Up Space lists only volumes the app can download again that have no notes, collections, or summaries. To remove any other volume, use the full list in Volumes & Storage.

<!-- END SOURCE: settings.hub.freeUp.none.detail -->

#### Frees %@. Everything else — volumes, notes, keyword search…
<!-- SOURCE: FRUSExplorer/Settings/SemanticModelSection.swift | SemanticModelSection.removeButton | lines: 217–218 | key: settings.model.remove.detail %@ -->

Frees %@. Everything else — volumes, notes, keyword search — stays exactly as it is. You can download it again any time.

<!-- END SOURCE: settings.model.remove.detail %@ -->

#### Download With Volumes is off, so the app won’t download…
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | SemanticStorageSection.downloadDetail | lines: 231–232 | key: settings.vectors.download.detail.switchOff -->

Download With Volumes is off, so the app won’t download match files on its own.

<!-- END SOURCE: settings.vectors.download.detail.switchOff -->

#### Download Match Files for Every Volume — what’s still to download
<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | SemanticStorageSection.corpusWideDownloadButton | lines: 261–264 | keys: settings.vectors.downloadAll.detail.one, settings.vectors.downloadAll.detail.many -->

**One file / several:** Still to download: %1$@ match file, about %2$@. With it here, a Meaning search covers the whole series, including volumes you haven’t downloaded. / Still to download: %1$@ match files, about %2$@. With all of them here, a Meaning search covers the whole series, including volumes you haven’t downloaded.

<!-- END SOURCE: settings.vectors.downloadAll.detail.one/.many -->

#### The button over it

<!-- SOURCE: FRUSExplorer/Settings/SemanticStorageSection.swift | SemanticStorageSection.corpusWideDownloadButton | lines: 257–258 | key: settings.vectors.downloadAll.label | shared: iOS+macOS (single edit point) -->

Download Match Files for Every Volume

<!-- END SOURCE: settings.vectors.downloadAll.label -->

#### Footer — This order is also the order of your tags in the note…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | UserTagsView.body | lines: 552–553 | key: settings.tags.list.footer.order -->

This order is also the order of your tags in the note editor, the document tag picker, and Search.

<!-- END SOURCE: settings.tags.list.footer.order -->

#### Footer — This order is also the order of the Active Project picker…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | ProjectsSettingsView.body | lines: 808–809 | key: settings.projects.list.footer.order -->

This order is also the order of the Active Project picker, the project switcher, and the note editor’s project list.

<!-- END SOURCE: settings.projects.list.footer.order -->

#### Highlight Colors — the page's name (row L207, your answer 1061)

*It stands under Tags on both platforms, and holds a field for each of the seven colors, empty over the color's own name until it's given another.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsPaneModel.swift | SettingsPane.label | lines: 126–126 | key: settings.pane.highlightColors | shared: iOS+macOS (single edit point) -->

Highlight Colors

<!-- END SOURCE: settings.pane.highlightColors -->

#### Highlight Colors — under the seven fields

<!-- SOURCE: FRUSExplorer/Settings/HighlightColorsView.swift | HighlightColorsView.body | lines: 35–36 | key: settings.highlightColors.footer | shared: iOS+macOS (single edit point) -->

The name you give a color shows wherever the color does, and on your other devices. To go back to the color’s own name, clear the field.

<!-- END SOURCE: settings.highlightColors.footer -->

#### The app switches every note, document, and saved search…

*The app sets the period inside the name’s closing quotation mark: “Berlin.”*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | MergeTagSheet.explanation(merging:) | lines: 965–966 | key: settings.tags.merge.explanation | shared: iOS+macOS (single edit point) -->

The app switches every note, document, and saved search that uses “\(name)” to the tag you choose. Then it deletes “\(name)”.

<!-- END SOURCE: settings.tags.merge.explanation -->

#### Merge Tag — over the list of tags to choose from

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | MergeTagSheet.macBody | lines: 1013–1014 | key: settings.tags.merge.source.header | shared: macOS only -->

Merge “\(sourceTag.name)” into:

<!-- END SOURCE: settings.tags.merge.source.header -->

#### Asking before a delete — the title

*Added by row L174 (your answers 788 and 813). The app asks before it deletes a tag, a project, a summary prompt, a working corpus or a saved search, wherever the reader starts it: a swipe, a menu, or the thing’s own page. %@ is its name. The buttons are **Delete** and **Cancel**.*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.title(naming:unnamed:) | lines: 167–167 | key: settings.delete.title.named %@ | shared: iOS+macOS (single edit point) -->

Delete “%@”?

<!-- END SOURCE: settings.delete.title.named %@ -->

#### Asking before a delete — a tag on notes and documents

*Interpolated with the counts: “12 notes” and “3 documents”.*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tagUse(_:) | lines: 71–72 | key: tag.delete.message.both %@ %@ | shared: iOS+macOS (single edit point) -->

The app removes it from %1$@ and %2$@, on your other devices too once they sync. It deletes nothing else.

<!-- END SOURCE: tag.delete.message.both %@ %@ -->

#### Asking before a delete — a tag on notes or documents alone

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tagUse(_:) | lines: 75–76 | key: tag.delete.message.one %@ | shared: iOS+macOS (single edit point) -->

The app removes it from %@, on your other devices too once they sync. It deletes nothing else.

<!-- END SOURCE: tag.delete.message.one %@ -->

#### Asking before a delete — a tag that’s on nothing

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tagUse(_:) | lines: 68–69 | key: tag.editor.delete.message.unused | shared: iOS+macOS (single edit point) -->

This tag isn’t applied to anything.

<!-- END SOURCE: tag.editor.delete.message.unused -->

#### Asking before a delete — a tag that one saved search filters by

*Follows the sentence above. The app sets the comma inside the name’s closing quotation mark: “Berlin, 1961,” which will…*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tag(named:tally:searches:) | lines: 47–48 | key: tag.delete.savedSearch %@ | shared: iOS+macOS (single edit point) -->

This tag is a filter in the saved search “%@”, which will find nothing without it.

<!-- END SOURCE: tag.delete.savedSearch %@ -->

#### Deleting a tag with no name — the question

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tag | lines: 57–58 | key: tag.editor.delete.title | shared: iOS+macOS (single edit point) -->

Delete Tag?

<!-- END SOURCE: tag.editor.delete.title -->

#### Deleting a tag that one saved search filters by, counted

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tag | lines: 52–53 | key: tag.delete.savedSearches.one | shared: iOS+macOS (single edit point) -->

This tag is a filter in %@ saved search, which will find nothing without it.

<!-- END SOURCE: tag.delete.savedSearches.one -->

#### Asking before a delete — a tag that several saved searches filter by

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.tag(named:tally:searches:) | lines: 54–55 | key: tag.delete.savedSearches.many | shared: iOS+macOS (single edit point) -->

This tag is a filter in %@ saved searches, which will find nothing without it.

<!-- END SOURCE: tag.delete.savedSearches.many -->

#### Asking before a delete — a project

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.project(named:) | lines: 88–89 | key: project.delete.message | shared: iOS+macOS (single edit point) -->

Its research question and focus settings go with it, on your other devices too once they sync. Your notes, collections, Archives Visits, summaries, and history stay, but they no longer belong to this project.

<!-- END SOURCE: project.delete.message -->

#### Deleting a project with no name — the question

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.project | lines: 86–87 | key: settings.projects.delete.title | shared: iOS+macOS (single edit point) -->

Delete Project?

<!-- END SOURCE: settings.projects.delete.title -->

#### Deleting a summary prompt with no name — the question

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.prompt | lines: 105–106 | key: prompt.delete.title | shared: iOS+macOS (single edit point) -->

Delete Prompt?

<!-- END SOURCE: prompt.delete.title -->

#### Deleting a summary prompt — it wrote one summary

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.prompt | lines: 102–102 | key: prompt.delete.summaries.one | shared: iOS+macOS (single edit point) -->

Its summary stays.

<!-- END SOURCE: prompt.delete.summaries.one -->

#### Deleting a summary prompt — it wrote several

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.prompt | lines: 103–103 | key: prompt.delete.summaries.many | shared: iOS+macOS (single edit point) -->

Its %@ summaries stay.

<!-- END SOURCE: prompt.delete.summaries.many -->

#### Asking before a delete — a summary prompt or a saved search

*A prompt that has written summaries adds “Its summary stays.” or “Its 14 summaries stay.”*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.syncs | lines: 159–160 | key: settings.delete.message.syncs | shared: iOS+macOS (single edit point) -->

The app deletes it on your other devices too, once they sync.

<!-- END SOURCE: settings.delete.message.syncs -->

#### Asking before a delete — a saved search that supplies one smart collection

*Follows the sentence above. The comma goes inside the name’s closing quotation mark.*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.savedSearch(named:smartCollections:) | lines: 140–141 | key: savedSearches.delete.smartCollection %@ | shared: iOS+macOS (single edit point) -->

This search supplies the documents for the smart collection “%@”, which will have none without it.

<!-- END SOURCE: savedSearches.delete.smartCollection %@ -->

#### Deleting a saved search with no name — the question

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.savedSearch | lines: 150–151 | key: savedSearches.delete.title | shared: iOS+macOS (single edit point) -->

Delete Saved Search?

<!-- END SOURCE: savedSearches.delete.title -->

#### Deleting a saved search that supplies one smart collection, counted

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.savedSearch | lines: 145–146 | key: savedSearches.delete.smartCollections.one | shared: iOS+macOS (single edit point) -->

This search supplies the documents for %@ smart collection, which will have none without it.

<!-- END SOURCE: savedSearches.delete.smartCollections.one -->

#### Asking before a delete — a saved search that supplies several

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.savedSearch(named:smartCollections:) | lines: 147–148 | key: savedSearches.delete.smartCollections.many | shared: iOS+macOS (single edit point) -->

This search supplies the documents for %@ smart collections, which will have none without it.

<!-- END SOURCE: savedSearches.delete.smartCollections.many -->

#### Footer — How many colors the Chronology and Corpus Analytics charts…
<!-- #1756: re-keyed from settings.display.chartColors.footer. The count is of colors, the gray
     "Other volumes" among them, so the default of 8 names seven volumes; the row above it reads
     "Colors per chart: %lld" (settings.display.chartColors.value.v2), where it said volumes. -->
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.body | lines: 1821–1822 | key: settings.display.chartColors.footer.v2 -->

How many colors the Chronology and Corpus Analytics charts use for their volumes. When more volumes contribute than there are colors, the last color is a gray “Other volumes” holding the rest, so a chart names one volume fewer than its colors. To change it for one chart, use Colors per chart in that chart’s menu.

<!-- END SOURCE: settings.display.chartColors.footer.v2 -->

#### Footer — Used when you copy or share a citation. Cite, in the…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.body | lines: 1847–1848 | key: settings.display.citationStyle.footer.mac | shared: macOS only -->

Used when you copy or share a citation. Cite, in the Research rail, opens with it and lets you compare the others. New collections start with it too, and each can choose its own.

<!-- END SOURCE: settings.display.citationStyle.footer.mac -->

#### Display — Citations’ footer, on iPhone and iPad

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.body | lines: 1850–1851 | key: settings.display.citationStyle.footer | shared: iOS only (iPhone and iPad) -->

Used when you copy or share a citation. New collections start with it too, and each can choose its own.

<!-- END SOURCE: settings.display.citationStyle.footer -->

#### VoiceOver hint — When on, tapping near the left or right edge of a document…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | DisplaySettingsView.body | lines: 1882–1883 | key: settings.display.edgeTapNavigation.a11y | shared: iOS only -->

When on, tapping near the left or right edge of a document opens the previous or next one — available whenever the Research rail is closed

<!-- END SOURCE: settings.display.edgeTapNavigation.a11y -->

#### Footer — Search starts with these, and at least one stays on. You…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 1990–1991 | key: settings.search.scope.footer -->

Search starts with these, and at least one stays on. You can change them in its filters. If Search is already open, it keeps the settings it has until you change them there. Meaning search ignores them and covers only the documents.

<!-- END SOURCE: settings.search.scope.footer -->

#### Search — under Research Notes

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2012–2013 | key: settings.search.scope.notes.detail | shared: iOS+macOS (single edit point) -->

Find documents by the words in your notes on them.

<!-- END SOURCE: settings.search.scope.notes.detail -->

#### Search — the Research Notes switch’s name to VoiceOver

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2009–2010 | key: settings.search.scope.notes.a11y | shared: iOS+macOS (single edit point) -->

Search your research notes by default

<!-- END SOURCE: settings.search.scope.notes.a11y -->

#### Search — under AI Summaries

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2024–2025 | key: settings.search.scope.summaries.detail | shared: iOS+macOS (single edit point) -->

Find documents by the words in their AI summaries.

<!-- END SOURCE: settings.search.scope.summaries.detail -->

#### Search — the AI Summaries switch’s name to VoiceOver

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2021–2022 | key: settings.search.scope.summaries.a11y | shared: iOS+macOS (single edit point) -->

Search AI summaries by default

<!-- END SOURCE: settings.search.scope.summaries.a11y -->

#### Footer — Documents Only leaves out editorial notes and…
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | DocumentTypeFilter.documentsOnlySettingsNote | key: settings.search.typeFilter.footer | shared: iOS+macOS (single edit point) -->

Documents Only leaves out editorial notes and the front matter that a volume’s editors wrote, such as its preface.

*Under **Default Document Type**, whose three choices are All, Documents Only, and Editorial Notes Only. Search's Filters has the same names and sentence with small letters.*

<!-- END SOURCE: settings.search.typeFilter.footer -->

#### Footer — The documents you’ve reclassified as editorial notes, and…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2060–2061 | key: settings.search.classificationCorrections.footer -->

The documents you’ve reclassified as editorial notes, and the editorial notes you’ve reclassified as documents. Search’s filters, badges, counts, and exports follow your corrections. The charts in the FRUS Research Guide don’t.

<!-- END SOURCE: settings.search.classificationCorrections.footer -->

#### Footer — How many lines of a document’s text each search result shows.…
<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2075–2076 | key: settings.search.snippet.footer -->

How many lines of a document’s text each search result shows. Search and Add Documents can each use a different number.

<!-- END SOURCE: settings.search.snippet.footer -->

#### Search — the preview length’s name

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SearchDefaultsView.body | lines: 2065–2066 | key: settings.search.snippet.label | shared: iOS+macOS (single edit point) -->

Preview length

<!-- END SOURCE: settings.search.snippet.label -->

#### Sync Log — This is a record of the app’s syncs with iCloud…
<!-- SOURCE: FRUSExplorer/Settings/SyncDiagnosticsView.swift | SyncDiagnosticsView.body | lines: 40–41 | key: settings.syncDiag.about -->

This is a record of the app’s syncs with iCloud, kept on this device. It lists each one’s type, time, and any error, with the kinds of record the error named. It also says which app version, system, and device made it. It holds no personal information and nothing from your research. Export it to help diagnose a sync problem.

<!-- END SOURCE: settings.syncDiag.about -->

#### The Sync Log’s title

<!-- SOURCE: FRUSExplorer/Settings/SyncDiagnosticsView.swift | SyncDiagnosticsView.body | lines: 94–94 | key: settings.syncDiag.title | shared: iOS+macOS (single edit point) -->

Sync Log

<!-- END SOURCE: settings.syncDiag.title -->

#### Footer — Merging needs a second tag to merge into. Deleting removes…
<!-- SOURCE: FRUSExplorer/Settings/TagEditorView.swift | TagEditorView.editorForm | lines: 204–205 | key: tag.editor.manage.footer.only -->

Merging needs a second tag to merge into. Deleting removes this tag from every note and document that carries it; nothing else is deleted.

<!-- END SOURCE: tag.editor.manage.footer.only -->

#### Footer — Merging re-tags everything here with the tag you choose…
<!-- SOURCE: FRUSExplorer/Settings/TagEditorView.swift | TagEditorView.editorForm | lines: 206–207 | key: tag.editor.manage.footer -->

Merging re-tags everything here with the tag you choose, then removes this one. Deleting removes this tag from every note and document that carries it; nothing else is deleted.

<!-- END SOURCE: tag.editor.manage.footer -->

#### Re-read the published list for new volumes, and to refresh…
<!-- SOURCE: FRUSExplorer/Settings/KeepingCurrentSection.swift | KeepingCurrentSection.listButtons | lines: 191–192 | key: settings.hub.catalog.detail.v3 | shared: iOS only -->

Re-read the published list for new volumes, and to refresh sizes and download links.

<!-- END SOURCE: settings.hub.catalog.detail.v3 -->

#### \(…) · \(…) of XML, plus about as much again in search index.… (iOS)

*One text on both hubs since #1483 (2026-10-01): its one block, `settings.hub.browse.corpus.detail`, is with the Mac hub’s earlier in §18.13, and an edit there is applied to this footer too.*

#### Empty state — Free Up Space lists only volumes the app can download…
<!-- SOURCE: FRUSExplorer/Settings/VolumesStorageHubView.swift | FreeUpSpaceSheet.body | lines: 1714–1715 | key: settings.hub.freeUp.none.detail.iOS | shared: iOS only -->

Free Up Space lists only volumes the app can download again that have no notes, collections, or summaries. To remove any other volume, use the full list in Volumes & Storage.

<!-- END SOURCE: settings.hub.freeUp.none.detail.iOS -->

#### No volumes are downloaded yet. Summarization reads the…
<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | BatchRunBlocker.reason | lines: 96–97 | key: bg.summarizer.blocked.nothingDownloaded -->

No volumes are downloaded yet. Summarization reads the volume text, so there is nothing to run against.

<!-- END SOURCE: bg.summarizer.blocked.nothingDownloaded -->

#### None of this scope’s volumes are downloaded. Summarization…
<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | BatchRunBlocker.reason | lines: 123–124 | key: bg.summarizer.blocked.customScopeNotDownloaded -->

None of this scope’s volumes are downloaded. Summarization reads the volume text, so download at least one first.

<!-- END SOURCE: bg.summarizer.blocked.customScopeNotDownloaded -->

#### None of this corpus’s documents are in a downloaded volume.…
<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | BatchRunBlocker.reason | lines: 126–127 | key: bg.summarizer.blocked.workingCorpusNotDownloaded -->

None of this corpus’s documents are in a downloaded volume. Summarization requires the volume text, so download at least one of its volumes to proceed.

<!-- END SOURCE: bg.summarizer.blocked.workingCorpusNotDownloaded -->

#### A saved search with more results than a run takes
<!-- SOURCE: FRUSExplorer/Summarization/BatchRunReadiness.swift | BatchSavedSearch.cutLine | key: bg.summarizer.scope.savedSearch.cut %@ %@ -->

*Under the picker, when a run is scoped to a saved search with more than 10,000 results. The numbers are the run's limit and the search's own count, with commas. The first results are the ones the search lists first.*

Summarizes the first %1$@ of this search’s %2$@ results.

<!-- END SOURCE: bg.summarizer.scope.savedSearch.cut %@ %@ -->

#### The run's form, a working corpus — none saved yet (L65)
<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | corpusPicker | lines: 373–374 | key: bg.summarizer.scope.workingCorpus.empty -->

No working corpora yet. Run a search, then choose “Save as Working Corpus,” or choose it in the menu of a collection, a tag, or a saved search.

<!-- END SOURCE: bg.summarizer.scope.workingCorpus.empty -->

#### The run's form, a working corpus with no document in a downloaded volume (L65)
<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | corpusPicker | lines: 400–401 | key: bg.summarizer.scope.workingCorpus.noneDownloaded -->

None of this corpus’s documents are in a downloaded volume. Summarization requires the volume text, so download at least one of its volumes to proceed.

<!-- END SOURCE: bg.summarizer.scope.workingCorpus.noneDownloaded -->

#### New Batch Run — under Earliest (YYYY) and Latest (YYYY)

*Added by row L174 (your answer 811). A run over years takes whole volumes, not documents by their dates. Until then it also left out every volume that begins in the last year entered.*

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | dateRangePickers | lines: 315–316 | key: bg.summarizer.scope.dateRange.caption | shared: iOS+macOS (single edit point) -->

Summarizes every document in your downloaded volumes that cover any of these years, including documents dated outside them.

<!-- END SOURCE: bg.summarizer.scope.dateRange.caption -->

#### Footer — Closing this doesn’t stop a run. Progress and the result…
<!-- SOURCE: FRUSExplorer/Summarization/BatchRunSheet.swift | BatchRunSheet.footer | lines: 43–44 | key: settings.summarization.runSheet.footer -->

Closing this doesn’t stop a run. Progress and the result appear on the Summarization screen.

<!-- END SOURCE: settings.summarization.runSheet.footer -->

### 18.14 App-wide status, sync and schema messages

*The iCloud and sync notices in the status bar, the store-schema diagnostic and its recovery alert, and the macOS indexing queue's finalizing line.*

#### The iCloud account line — no account, or iCloud turned off for the app (L116, #2106)

*Shown whenever CloudKit reports no iCloud account: under **Account Issue** on the iPhone and iPad Settings iCloud Sync row, under **iCloud Account Issue** in the iPhone and iPad banner, and as the help of the Mac status bar’s **iCloud Account Issue** chip. CloudKit reports it both for a device not signed in to iCloud and for one signed in with iCloud turned off for FRUS Explorer, which the run of 2026-11-29 measured, so the app can’t tell which, and the line names both. Until L116 it read “Not signed in to iCloud — notes, highlights, and collections won’t sync. Sign in via Settings → Apple ID.” (`cloudkit.account.noAccount`), which told a reader who was signed in the wrong cause. The banner shows two lines of it: at 81 characters it fits on an iPhone SE, and a longer text is cut off with “…” there.*

<!-- SOURCE: FRUSExplorer/App/AppState.swift | AppState.accountStatusDescription | lines: 1125–1126 | key: cloudkit.account.noAccount.v2 | shared: iOS+macOS (single edit point) -->

This device isn’t signed in to iCloud, or iCloud is turned off for FRUS Explorer.

<!-- END SOURCE: cloudkit.account.noAccount.v2 -->

#### Account Issue — iCloud is restricted on this device

<!-- SOURCE: FRUSExplorer/App/AppState.swift | AppState.accountStatusDescription | lines: 1128–1129 | key: cloudkit.account.restricted | shared: iOS+macOS (single edit point) -->

Screen Time or a device manager is restricting iCloud on this device.

<!-- END SOURCE: cloudkit.account.restricted -->

#### The iCloud account line — the app couldn’t check the account (L136, #2259)

*Shown when CloudKit can’t determine the iCloud account’s status: under **Account Issue** on the iPhone and iPad Settings iCloud Sync row, under **iCloud Account Issue** in the iPhone and iPad banner, and as the help of the Mac status bar’s **iCloud Account Issue** chip. The app checks the account again by itself at launch and each time it comes back to the foreground, so the line asks the reader only to be online. Until L136 it read “Could not determine iCloud account status. Check your network connection and try again.” (`cloudkit.account.couldNotDetermine`), which needed three lines on an iPhone SE and was cut off there. These are your words (answer 597). The banner shows two lines of it, and `SyncStatusBannerLineFitTests` fails a text that needs a third on an iPhone SE.*

<!-- SOURCE: FRUSExplorer/App/AppState.swift | AppState.accountStatusDescription | lines: 1131–1132 | key: cloudkit.account.couldNotDetermine.v2 | shared: iOS+macOS (single edit point) -->

The app couldn’t check your iCloud account. Make sure you’re online.

<!-- END SOURCE: cloudkit.account.couldNotDetermine.v2 -->

#### The iCloud account title — the iPhone and iPad banner and the Mac status bar (L116)

*The banner’s bold first line, and the Mac status bar chip’s label, for every account status but a usable one: no account or iCloud turned off for the app, restricted, or undetermined. The status’s own line explains which (above, for no account). The Mac chip read “Not Signed In” until L116, which told a reader with a restricted account, or with iCloud turned off for the app, the wrong cause. The iPhone and iPad Settings row says **Account Issue** (`settings.icloud.accountIssue`), under its iCloud Sync heading.*

<!-- SOURCE: FRUSExplorer/App/ICloudStatusSummary.swift | ICloudAccountCopy.title | lines: 316–316 | key: sync.banner.account.title | shared: iOS+macOS (single edit point) -->

iCloud Account Issue

<!-- END SOURCE: sync.banner.account.title -->

#### Alert message — This build is using a separate local store, so nothing you…
<!-- SOURCE: FRUSExplorer/App/StoreSchemaMismatchAlert.swift | StoreSchemaMismatchAlert.message | lines: 89–90 | key: storeSchema.alert.recovery -->

This build is using a separate local store, so nothing you add here will sync. A build that declares the same record types can still open this data. To start again from iCloud’s copy instead, use Settings → System → Data & Recovery → Fix iCloud Sync, then quit and reopen the app. That clears both stores, and this build can’t check whether iCloud has a copy, so make sure it does first.

<!-- END SOURCE: storeSchema.alert.recovery -->

#### The app couldn’t open the research that syncs with iCloud,…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.cloudKitStatusChip | lines: 626–629 | key: statusBar.sync.disabled.help | shared: macOS only -->

The app couldn’t open the research that syncs with iCloud, so it’s keeping a separate set on this device. Your earlier notes and collections don’t show here, and what you add now won’t sync. Update the app if you can, then quit it and open it again. If that doesn’t help, use Export as JSON to save what you’ve added, then choose Fix iCloud Sync, both in Data & Recovery. That clears both sets from this device and downloads what iCloud has, so any earlier work that never reached iCloud is lost.

<!-- END SOURCE: statusBar.sync.disabled.help -->

#### The Mac’s status bar — iCloud’s copy is missing

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.cloudKitStatusChip | lines: 664–664 | key: statusBar.sync.zoneMissing | shared: macOS only -->

iCloud Copy Missing

<!-- END SOURCE: statusBar.sync.zoneMissing -->

#### Tooltip — The app can’t find your research in iCloud, so nothing…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.cloudKitStatusChip | lines: 671–672 | key: statusBar.sync.zoneMissing.help | shared: macOS only -->

The app can’t find your research in iCloud, so nothing syncs. This device may hold the only copy, so first save it with Export as JSON, in Data & Recovery. Then quit the app and open it again. Don’t use Fix iCloud Sync, which would clear this device’s copy.

<!-- END SOURCE: statusBar.sync.zoneMissing.help -->

#### This last step makes searches faster. With a large library…
<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | MacIndexingQueuePanel.body | lines: 937–938 | key: indexing.queue.mac.finalizing.detail | shared: macOS only -->

*Under “Finalizing index…” in the Mac's status bar, on the last step of indexing. Until row L169 (your answer 728) it read “Merging FTS5 segments for” and a count of documents, “This may take 30–60 seconds.”*

This last step makes searches faster. With a large library, it can take a minute.

<!-- END SOURCE: indexing.queue.mac.finalizing.detail -->

#### \(…) holds the same \(…) record types this build declares…
<!-- SOURCE: FRUSExplorer/Models/StoreSchemaDiagnostic.swift | StoreSchemaDiagnostic.summary | lines: 96–97 | key: storeSchema.summary.match -->

\(storeName) holds the same \(storeEntityNames.count) record types this build declares, so a stale store is not the cause of this failure.

<!-- END SOURCE: storeSchema.summary.match -->

#### \(…) was created with \(…) record types; this build…
<!-- SOURCE: FRUSExplorer/Models/StoreSchemaDiagnostic.swift | StoreSchemaDiagnostic.summary | lines: 102–103 | key: storeSchema.summary.counts -->

\(storeName) was created with \(storeEntityNames.count) record types; this build declares \(modelEntityNames.count).

<!-- END SOURCE: storeSchema.summary.counts -->

#### In the store but not in this build: \(…). This store was…
<!-- SOURCE: FRUSExplorer/Models/StoreSchemaDiagnostic.swift | StoreSchemaDiagnostic.summary | lines: 114–115 | key: storeSchema.summary.extra -->

In the store but not in this build: \(absentFromModel.joined(separator: ", ")). This store was written by a newer build.

<!-- END SOURCE: storeSchema.summary.extra -->


#### Sync banner — the red failed banner’s title (#1531)

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | key: sync.banner.failed.title | SyncStatusBanner.content -->

iCloud Sync Failed

<!-- END SOURCE: sync.banner.failed.title -->

#### Sync banner — the red failed banner’s detail line (#1531)

*#1531: the line under the title. It used to be the redacted error itself, such as “CKErrorDomain partialFailure (2)”; that error is still on the Settings iCloud Sync row, which the banner’s **Details** button opens, and the error’s code is in Sync Diagnostics. VoiceOver reads the title and this line. It is the wording for one failed sync; a failure the app remembers across launches has its own wording, **iCloud Sync Stopped**, below (lane SYNC). Since lane SYNC an upload that failed keeps this banner up, in that session, until an upload succeeds: a later successful download no longer hides it.*

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | key: sync.banner.failed.detail | SyncStatusBanner.content -->

Your changes are kept on this device. Relaunch the app to try again.

<!-- END SOURCE: sync.banner.failed.detail -->

#### Sync banner — iCloud’s copy is missing (#1376)

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | key: sync.banner.zoneMissing.detail | SyncStatusBanner.content -->

Nothing syncs, and this device may hold the only copy. See Details.

<!-- END SOURCE: sync.banner.zoneMissing.detail -->

#### The banner over it: its title

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | SyncStatusBanner.content | lines: 157–158 | key: sync.banner.zoneMissing.title | shared: iOS only (iPhone and iPad) -->

iCloud Copy Missing

<!-- END SOURCE: sync.banner.zoneMissing.title -->

#### Sync banner — a stopped sync, remembered across launches (#1531)

*Added by lane SYNC (#1531): the wording for a failure the app remembers across launches. It shows when an upload from this device failed in an EARLIER session and none has succeeded since — so the reader has already relaunched, and the banner neither tells them to relaunch nor promises a retry. A successful download does not hide it; only a successful upload ends it. The one-session failure keeps its own line above. VoiceOver reads the title and the line. Details opens the Settings iCloud Sync row, which says since when (next blocks).*

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | key: sync.banner.stopped.title | SyncStatusBanner.content -->

iCloud Sync Stopped

<!-- END SOURCE: sync.banner.stopped.title -->

<!-- SOURCE: FRUSExplorer/App/SyncStatusBanner.swift | key: sync.banner.stopped.detail | SyncStatusBanner.content -->

Sync stopped on this device; your changes are kept here.

<!-- END SOURCE: sync.banner.stopped.detail -->

#### A stopped sync — the Settings row and the Mac status bar (#1531)

*Added by lane SYNC (#1531). The iPhone and iPad Settings iCloud Sync row reads **Sync Stopped**, and the Mac status bar's chip reads **Sync Stopped** and opens a popover titled **iCloud Sync Stopped**. Both show the explanation below, with %@ the date and time of the first failed upload, then “Diagnostic:” and the redacted error and any record-type and field names it carried, for a bug report. The Mac chip's tooltip is the explanation alone.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsView.swift | SettingsView.iCloudSyncStatusRow | lines: 288–288 | key: settings.icloud.stopped -->

Sync Stopped

<!-- END SOURCE: settings.icloud.stopped -->

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.cloudKitStatusChip | lines: 714–714 | key: statusBar.sync.stopped | shared: macOS only -->

Sync Stopped

<!-- END SOURCE: statusBar.sync.stopped -->

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.cloudKitStatusChip | lines: 724–725 | key: statusBar.sync.stopped.title | shared: macOS only -->

iCloud Sync Stopped

<!-- END SOURCE: statusBar.sync.stopped.title -->

#### The button in the Mac’s sync popover

<!-- SOURCE: FRUSExplorer/App/SupportingViews.swift | StatusBarView.syncDetailPopover | lines: 775–776 | key: statusBar.sync.error.diagnostics | shared: macOS only -->

Open Sync Log

<!-- END SOURCE: statusBar.sync.error.diagnostics -->

<!-- SOURCE: FRUSExplorer/App/ICloudStatusSummary.swift | SyncStoppedCopy.detail | lines: 252–253 | key: sync.stopped.detail %@ | shared: iOS+macOS (single edit point) -->

No upload from this device has succeeded since %@. Your changes are kept here, and Fix iCloud Sync would discard them.

<!-- END SOURCE: sync.stopped.detail %@ -->

<!-- SOURCE: FRUSExplorer/App/ICloudStatusSummary.swift | SyncStoppedCopy.diagnostic | lines: 268–269 | key: sync.stopped.diagnostic %@ | shared: iOS+macOS (single edit point) -->

Diagnostic: %@

<!-- END SOURCE: sync.stopped.diagnostic %@ -->

#### Sync Error — the explanation, in Settings and in the Mac’s popover

<!-- SOURCE: FRUSExplorer/App/ICloudStatusSummary.swift | SyncFailedCopy.detail | lines: 289–290 | key: sync.failed.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t finish syncing with iCloud. Your changes are kept on this device. To try again, quit the app and reopen it.

<!-- END SOURCE: sync.failed.detail -->

#### Mac status bar — a volume's indexing counts (#1478)

*Added 2026-09-30 (lane WB). The Mac status bar's line after a volume indexes, "Indexed <title> · 12,067 docs · 1 person · 78 links" (after a queue of several, since L172, "Indexed 27 volumes · 10,544 docs"), and its detail while indexing, "56 persons · 78 links · 1,200/1,234 dated". They were plain strings that printed "1 persons" and ungrouped numbers; the docs count uses the shared `count.docs.one`/`.many` forms.*

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.indexedSummary | key: statusBar.indexed %@ -->

Indexed %@

<!-- END SOURCE: statusBar.indexed %@ -->

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.counts | key: statusBar.persons.one -->

%@ person

<!-- END SOURCE: statusBar.persons.one -->

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.counts | key: statusBar.persons.many -->

%@ persons

<!-- END SOURCE: statusBar.persons.many -->

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.counts | key: statusBar.links.one -->

%@ link

<!-- END SOURCE: statusBar.links.one -->

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.counts | key: statusBar.links.many -->

%@ links

<!-- END SOURCE: statusBar.links.many -->

<!-- SOURCE: FRUSCoreKit/Models/CountCopy.swift | StatusBarCopy.metaSummary | key: statusBar.dated %@ %@ -->

%1$@/%2$@ dated

<!-- END SOURCE: statusBar.dated %@ %@ -->

#### The Live Activity, once the app has stopped updating it (#1642)

*Added 2026-10-12 (#1642). What the Lock Screen and the Dynamic Island say under the activity’s title when the app has stopped updating it: iOS suspended the app after you left it, or the app was closed. The system marks the activity two minutes after the app’s last update, and until then it shows the progress as it stood. One sentence for an index run and two for a summarization run. The widget cannot tell a suspended app from a closed one, so each sentence has to be true of both: opening the app carries a suspended run on, and after the app was closed the launch removes the activity. A summarization run started with Continue in the background switched on, which the app will take up again by itself between your visits, reads the third sentence (#1695, plan of record decision 64, 2026-10-19); with it off, or switched on only after the run began, the second. Since #1695 the three are in `FRUSExplorer/Models/IndexingActivityAttributes.swift`, the file the app and the widget both compile, where they were in the widget’s own file, so a test reads what the widget prints. The indexing sentence fits one line on an iPhone 17’s Lock Screen and the summarization sentence wraps to two; the second was seen only on a build that labelled an index run as a summarization run, since no summarization runs on a simulator.*

<!-- SOURCE: FRUSExplorer/Models/IndexingActivityAttributes.swift | ContentState.stoppedLabel | lines: 129–130 | key: liveactivity.stopped.indexing -->

Indexing has stopped. Open FRUS Explorer to continue.

<!-- END SOURCE: liveactivity.stopped.indexing -->

<!-- SOURCE: FRUSExplorer/Models/IndexingActivityAttributes.swift | ContentState.stoppedLabel | lines: 136–137 | key: liveactivity.stopped.summarizing -->

Summarizing has stopped. Open FRUS Explorer to continue.

<!-- END SOURCE: liveactivity.stopped.summarizing -->

<!-- SOURCE: FRUSExplorer/Models/IndexingActivityAttributes.swift | ContentState.stoppedLabel | lines: 133–134 | key: liveactivity.stopped.summarizing.background -->

Summarizing will continue in the background. Open FRUS Explorer to continue now.

<!-- END SOURCE: liveactivity.stopped.summarizing.background -->

#### The Live Activity while the app is updating it (#1695)

*Added 2026-10-20 (#1695). The activity’s other words, which had no block: what it says under the title before a volume’s documents are counted, and before a summarization run knows how many documents it has; the title of the merge that ends a whole-library index pass, which had been empty; and the title of a summarization run. Since #1695 one activity follows a whole indexing queue, titled by each volume in turn (plan of record decision 63), and the finishing merge’s words are its title, where they had been a line under an empty one. The count under the bar (“312/740 docs”) and the seconds left (“~12s”, none under five since #1695) are not keyed strings, and have no block.*

<!-- SOURCE: FRUSExplorerWidgets/IndexingLiveActivity.swift | ContentState.indeterminateLabel | lines: 48–48 | key: liveactivity.parsing -->

Parsing…

<!-- END SOURCE: liveactivity.parsing -->

<!-- SOURCE: FRUSExplorerWidgets/IndexingLiveActivity.swift | ContentState.indeterminateLabel | lines: 52–53 | key: liveactivity.summarizing.preparing -->

Preparing to summarize…

<!-- END SOURCE: liveactivity.summarizing.preparing -->

<!-- SOURCE: FRUSExplorer/App/AppState.swift | LiveActivityLifecycle.indexingState | lines: 5686–5686 | key: liveactivity.optimizing -->

Finalizing index…

<!-- END SOURCE: liveactivity.optimizing -->

<!-- SOURCE: FRUSExplorer/App/AppState.swift | LiveActivityLifecycle.summarizationState | lines: 5728–5729 | key: liveactivity.summarizing.title -->

Summarizing FRUS documents

<!-- END SOURCE: liveactivity.summarizing.title -->

<!-- SOURCE: FRUSExplorer/Models/IndexingActivityAttributes.swift | ContentState.queuePosition(isStale:) | lines: 153–154 | key: liveactivity.queuePosition -->

Volume \(queueCurrent) of \(queueTotal)

*On the Lock Screen while a queue of volumes is indexed, with the count of documents: “Volume 3 of 20.” The Dynamic Island has “3/20” in its place, which VoiceOver reads in these words. It isn’t there for a volume indexed by itself, for the merge at the end, or once the activity says that indexing has stopped (row L200, your answer 1088).*

<!-- END SOURCE: liveactivity.queuePosition -->

### 18.15 One key, one text (#1483)

*Added 2026-09-27 for this review and closed on 2026-09-30 with your choice, “all A”. Each key below was declared with two different texts. Each now carries one text, or its second text has a key of its own. Each block shows the text with every place it ships, by file and line after the close-out. The Source Explorer key of the same kind, `source.explorer.unrecognized.explanation`, is in §11.1. A test now fails when any key in the app is declared with two texts. It found five more, each an iPhone/iPad text beside a Mac one, and you settled those on 2026-10-01 with “all recommended” (the last part of this section). The test now lets no key through.*

#### `analytics.export.column.occurrences`

<!-- SOURCE: FRUSCoreKit/Analytics/AnalyticsValueUnit.swift | key: analytics.export.column.occurrences | ships at: AnalyticsValueUnit.swift:91 -->

Occurrences (every form)

<!-- END SOURCE: analytics.export.column.occurrences -->

*Corpus Analytics’ CSV column. The Word Cloud CSV’s count column now has a key of its own, because it counts something else: NLTagger lemmas in document text, not index stems.*

<!-- SOURCE: FRUSCoreKit/Analytics/Export/AnalyticsChartTables.swift | key: analytics.export.column.wordcloud.occurrences | ships at: AnalyticsChartTables.swift:442 -->

Occurrences

<!-- END SOURCE: analytics.export.column.wordcloud.occurrences -->

#### `archiveVisit.picker.new`

<!-- SOURCE: FRUSExplorer/TripPacket/PlanPickerSheet.swift | key: archiveVisit.picker.new | ships at: PlanPickerSheet.swift:179, MacArchiveVisitManagerView.swift:235 | same text also in: FRUSExplorer/TripPacket/MacArchiveVisitManagerView.swift -->

New Archives Visit

<!-- END SOURCE: archiveVisit.picker.new -->

*The Mac plan menu’s item has no ellipsis now. Like the iOS row, it creates the visit at once and opens no dialog.*

#### `browser.volume.partial`

<!-- SOURCE: FRUSExplorer/Browser/SubseriesView.swift | key: browser.volume.partial | ships at: SubseriesView.swift:476 -->

Partial

<!-- END SOURCE: browser.volume.partial -->

*The badge on a volume’s row. The volume page’s header label now has a key of its own, as Planned’s does:*

<!-- SOURCE: FRUSExplorer/Browser/VolumeView.swift | key: browser.volume.partial.label | ships at: VolumeView.swift:524 -->

Partially Published

<!-- END SOURCE: browser.volume.partial.label -->

#### `graph.panel.close.a11y`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.panel.close.a11y | ships at: CrossReferenceGraphView.swift:1241, ReferenceListPanel.swift:367, ReferenceListPanel.swift:559 | same text also in: FRUSExplorer/CrossReference/ReferenceListPanel.swift -->

Close details

<!-- END SOURCE: graph.panel.close.a11y -->

*The close button on the graph’s node panel had a second VoiceOver name stacked on it, “Close details panel”. It now has one name, like the reference list’s two close buttons.*

#### `series.geography.totals.title`

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ChartInspectorAdapters.swift | key: series.geography.totals.title | ships at: ChartInspectorAdapters.swift:243, SeriesGeographyDashboard.swift:258, SeriesGeographyDashboard.swift:264 | same text also in: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift -->

Overall regional emphasis

<!-- END SOURCE: series.geography.totals.title -->

*The exported figure uses this title too: on the image, in the CSV’s “Figure:” line and in the file name. All three said “Volumes by region” before.*

#### `series.geography.trend.y`

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ChartInspectorAdapters.swift | key: series.geography.trend.y | ships at: ChartInspectorAdapters.swift:221, SeriesGeographyDashboard.swift:218, SeriesGeographyDashboard.swift:247 | same text also in: FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift -->

Share of volumes

<!-- END SOURCE: series.geography.trend.y -->

*Used for the chart’s axis title, the name of the value the chart plots, and the table and CSV column.*

#### `series.provenance.trend.y`

<!-- SOURCE: FRUSCoreKit/Analytics/Export/ChartInspectorAdapters.swift | key: series.provenance.trend.y | ships at: ChartInspectorAdapters.swift:410, ChartInspectorAdapters.swift:438, SourceProvenanceDashboard.swift:438, SourceProvenanceDashboard.swift:468 | same text also in: FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift -->

Share of source notes

<!-- END SOURCE: series.provenance.trend.y -->

*Used for the chart’s axis title, the name of the value the chart plots, and the share column in the tables and CSVs of both the trend and the overall composition.*

#### `wordcloud.scope.corpus`

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says what the cloud counts, the volumes indexed on the device, where “Entire Corpus” read as the whole
> series. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.scope.corpus | same text also in: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift -->

Entire Corpus

<!-- END SOURCE: wordcloud.scope.corpus -->

#### `wordcloud.scope.corpus.v2` (Copy-2a)

<!-- SOURCE: FRUSExplorer/Analytics/WordCloud/WordCloudView.swift | key: wordcloud.scope.corpus.v2 | ships at: WordCloudView.swift:2336, WordCloudView.swift:2499, WordCloudScopeResolver.swift:99 | same text also in: FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift -->

All Indexed Volumes

<!-- END SOURCE: wordcloud.scope.corpus.v2 -->

*Used for the scope menu, the scope bar, the cloud’s header, a comparison column, and the export’s title and file name. Your answer 266; a test holds its one text at its three declarations, as #1483 settled the key before it.*

#### `graph.resetView.a11y`

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphView.swift | key: graph.resetView.a11y | ships at: CrossReferenceGraphView.swift:1519 -->

Reset view

<!-- END SOURCE: graph.resetView.a11y -->

*“Reset View” never shipped under this key (three other graphs ship it under keys of their own). It was the example in a code comment in `ControlHelp.swift`, which now says “Reset view” too.*

#### The five keys found after the ten

*The new test found these five on 2026-09-30, after the ten above were settled. In each, iPhone and iPad showed one text and the Mac another. You settled them on 2026-10-01 with “all recommended”: one now has one text on both platforms, and in the other four the Mac’s text has a key of its own, ending `.mac`, beside the iPhone and iPad key.*

#### `document.crossref.download.message %@` and `document.crossref.download.message.mac %@`

*Two keys, each keeping its text. The alert for a link into a volume that is not downloaded offers View Connections on iPhone and iPad, and its message says so. The Mac’s alert offers Download Volume and Cancel only, so its message, “… Download it to open the document.”, now has the `.mac` key. Both blocks are in §18.10 of `08-Reading-Research-Collections.md`.*

#### `settings.hub.browse.corpus.detail`

*One text on both hubs, the iPhone and iPad one: the Mac’s size line for the entire corpus gained “Downloads run in the background and resume across launches.” The code bears that out on the Mac, which downloads through the same background transfer and keeps the volumes still waiting in its queue; it was not tried on a Mac, and a volume that is mid-download when the app quits comes back only if macOS kept that transfer going. Its one block is in §18.13 of this file.*

#### `personNotFound.dismiss` and `personNotFound.dismiss.mac`

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentView.personNotFoundSheet | lines: 2052–2053 | key: personNotFound.dismiss | shared: iOS (the Mac’s is personNotFound.dismiss.mac, the next block) | ships at: DocumentView.swift:1841 -->

Done

<!-- END SOURCE: personNotFound.dismiss -->

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentView.body | lines: 408–408 | key: personNotFound.dismiss.mac | shared: macOS (a key of its own since #1483) | ships at: MacDocumentView.swift:331 -->

OK

<!-- END SOURCE: personNotFound.dismiss.mac -->

*What closes the notice that a person’s details are unavailable: the iPhone and iPad sheet’s Done, the Mac alert’s OK.*

#### `glossNotFound.dismiss` and `glossNotFound.dismiss.mac`

<!-- SOURCE: FRUSExplorer/DocumentView/DocumentView.swift | DocumentView.glossNotFoundSheet | lines: 2085–2086 | key: glossNotFound.dismiss | shared: iOS (the Mac’s is glossNotFound.dismiss.mac, the next block) | ships at: DocumentView.swift:1874 -->

Done

<!-- END SOURCE: glossNotFound.dismiss -->

<!-- SOURCE: FRUSExplorer/App/MacDocumentView.swift | MacDocumentView.body | lines: 418–418 | key: glossNotFound.dismiss.mac | shared: macOS (a key of its own since #1483) | ships at: MacDocumentView.swift:341 -->

OK

<!-- END SOURCE: glossNotFound.dismiss.mac -->

*What closes the notice that a glossary term’s definition is unavailable: the iPhone and iPad sheet’s Done, the Mac alert’s OK.*

#### `menu.find.search` and `menu.find.search.mac`

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | IOSFindMenuContent.body | lines: 5403–5403| key: menu.find.search | shared: iOS (the Mac’s is menu.find.search.mac, the next block) | ships at: FRUSExplorerApp.swift:4393 -->

Search

<!-- END SOURCE: menu.find.search -->

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | FindMenuContent.body | lines: 4787–4787| key: menu.find.search.mac | shared: macOS (a key of its own since #1483) | ships at: FRUSExplorerApp.swift:3895 -->

Search…

<!-- END SOURCE: menu.find.search.mac -->

*The Find menu item that opens Search. In the keyboard menu on iPhone and iPad it switches to the Search tab and reads “Search”; on the Mac it opens the Search window, so it ends in an ellipsis.*

---

### 18.16 When something fails (row L198)

*What the app says when something fails, in its own words, where it gave the system’s own sentence (“The operation couldn’t be completed. (NSSQLiteErrorDomain error 13.)”) or nothing: your answers 977 and 978 of December 29, 2026. Each says what failed and what to do. The ones with a place of their own are there: a download’s and an update’s under After an Update, a file that couldn’t be saved on the Mac under Data & Recovery, and Source Explorer’s in `06-Archives.md`.*

#### A file the reader chose — it couldn’t be opened
*Import Collection… and Import from JSON…, a collection’s file opened from Files or Finder, and Sideload XML File….*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.fileNotOpened | lines: 77–78 | key: failure.file.open | shared: iOS+macOS (single edit point) -->

The app couldn’t open this file. Make sure it’s still there. If it’s in iCloud, download it first.

<!-- END SOURCE: failure.file.open -->

#### Import Collection… — it isn’t a collection’s file, or it isn’t whole
*The alert *Couldn’t Import Collection*, or *Couldn’t Open Collection*.*

<!-- SOURCE: FRUSExplorer/Collections/NativeCollectionFormat+App.swift | CollectionImportError.errorDescription | lines: 50–51 | key: collection.import.error.damaged | shared: iOS+macOS (single edit point) -->

This file isn’t a FRUS Explorer collection, or it’s damaged.

<!-- END SOURCE: collection.import.error.damaged -->

#### Import Collection… — it couldn’t be saved
<!-- SOURCE: FRUSExplorer/Collections/NativeCollectionFormat+App.swift | CollectionImportError.errorDescription | lines: 53–54 | key: collection.import.error.notSaved | shared: iOS+macOS (single edit point) -->

The app couldn’t save the collection, so nothing was added. Make sure this device has free space, then try again.

<!-- END SOURCE: collection.import.error.notSaved -->

#### Create Static Snapshot — it couldn’t be saved
*The alert *Couldn’t Create Snapshot*.*

<!-- SOURCE: FRUSExplorer/Collections/SmartCollectionSnapshot+App.swift | SmartCollectionSnapshot.sentence(for:) | lines: 120–121 | key: collection.snapshot.error.notSaved | shared: iOS+macOS (single edit point) -->

The app couldn’t save the snapshot, so nothing was added. Make sure this device has free space, then try again.

<!-- END SOURCE: collection.snapshot.error.notSaved -->

#### A smart collection — its saved search couldn’t be run
*A smart collection’s preview, its export, Create Static Snapshot and Add to Archives Visit….*

<!-- SOURCE: FRUSExplorer/Collections/SmartCollectionSnapshot+App.swift | CollectionSearchError.errorDescription | lines: 137–138 | key: collection.resolve.error.search | shared: iOS+macOS (single edit point) -->

The app couldn’t run this collection’s saved search. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: collection.resolve.error.search -->

#### The search index — a search
**Search Error*, in Search on each platform and in a collection’s Add Documents; and under *No Lines*, where the Concordance can’t be read.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.indexNotSearched | lines: 85–86 | key: failure.index.search | shared: iOS+macOS (single edit point) -->

The app couldn’t search this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.search -->

#### The search index — a citation
**Lookup Error*, in Citation Lookup.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.citationNotLookedFor | lines: 91–92 | key: failure.index.citation | shared: iOS+macOS (single edit point) -->

The app couldn’t look for this citation in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.citation -->

#### The search index — one citation of a list
*Beside one citation of a pasted block, and of a list in Add Documents.*

<!-- SOURCE: FRUSCoreKit/Citation/CitationBlockSplitter.swift | BatchCitationRunner.notLookedUp | lines: 359–360 | key: citation.notLookedUp | shared: iOS+macOS (single edit point) -->

Not looked up: the app couldn’t read its index.

<!-- END SOURCE: citation.notLookedUp -->

#### The search index — a citation, with no index
*Beside each citation in Add Documents, where the index wouldn’t open at all.*

<!-- SOURCE: FRUSExplorer/Collections/CollectionAddDocumentsSheet.swift | CollectionAddDocumentsSheet.resolveCitations | lines: 1089–1090 | key: collection.addDocs.citations.indexFailed | shared: iOS+macOS (single edit point) -->

Not looked up: the app couldn’t open its search index.

<!-- END SOURCE: collection.addDocs.citations.indexFailed -->

#### The search index — what cites an archival collection
*A collection’s page in Source Explorer, in place of how many documents cite it, and since row L210 under the button that adds those documents to an Archives Visit. Since L210 also under *This List Didn’t Load* in an Archives Visit and in its packet, which isn’t made; and in a document’s settings in a collection, in place of *No archival source note indexed*.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.sourceNotesNotRead | lines: 97–98 | key: failure.index.sourceNotes | shared: iOS+macOS (single edit point) -->

The app couldn’t read the source notes in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.sourceNotes -->

#### The search index — a volume's documents, in a list to choose from
*In a collection’s Add Documents, under Browse; and on the Mac in the Cross-Reference Graph’s Browse Documents, under the title in the block after this one. Since row L193, also under a document’s headnote in a collection, where the app can’t read the text to summarize.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.volumeDocumentsNotRead | lines: 103–104 | key: failure.index.volumeDocuments | shared: iOS+macOS (single edit point) -->

The app couldn’t read this volume’s documents from this device’s index. Try again in a moment, or index the volume again if this keeps happening.

<!-- END SOURCE: failure.index.volumeDocuments -->

#### A list that couldn’t be read — its title
*Added by row L210, with the eight after it (your answer 1069). Over the sentence that says which list, in People and Merge With…, Abbreviations, Related Documents, Research’s *Changed by an update*, and an Archives Visit and its packet. Each of them said that there was nothing there. Under it stands **Retry**.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.listNotLoaded | lines: 114–114 | key: failure.list.title | shared: iOS+macOS (single edit point) -->

This List Didn’t Load

<!-- END SOURCE: failure.list.title -->

#### A volume’s Sources
**This List Didn’t Load* isn’t over it: the sentence is a row of the volume’s own page, where it said *No Sources Listed*.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.volumeSourcesNotRead | lines: 129–130 | key: failure.index.volumeSources | shared: iOS+macOS (single edit point) -->

The app couldn’t read this volume’s list of sources from this device’s index. Try again in a moment, or index the volume again if this keeps happening.

<!-- END SOURCE: failure.index.volumeSources -->

#### Abbreviations
*On iPhone and iPad, from Search. It said *No Results*.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.abbreviationsNotRead | lines: 135–136 | key: failure.index.abbreviations | shared: iOS+macOS (single edit point) -->

The app couldn’t read the abbreviations in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.abbreviations -->

#### The Timeline of a search or a collection
*Under Chronology’s own title, *These Dates Didn’t Load*. It said *No Dated Documents*.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.documentDatesNotRead | lines: 142–143 | key: failure.index.documentDates | shared: iOS+macOS (single edit point) -->

The app couldn’t read these documents’ dates from this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.documentDates -->

#### Related Documents
*It said *No Related Documents*. Where another of the signals found some, they are listed as before.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.relatedDocumentsNotLookedFor | lines: 148–149 | key: failure.index.relatedDocuments | shared: iOS+macOS (single edit point) -->

The app couldn’t look for related documents in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

<!-- END SOURCE: failure.index.relatedDocuments -->

#### What volume updates changed
*In Settings, under After an Update, beside the label in the block after this one, where a check mark stood by *No changes waiting*; and in Research, under *Changed by an update*. It doesn’t say to index the volumes again, which wouldn’t bring this list back.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.updateChangesNotRead | lines: 154–155 | key: failure.index.updateChanges | shared: iOS+macOS (single edit point) -->

The app couldn’t read what volume updates changed. Try again in a moment. If this keeps happening, choose Check Integrity in Settings → Volumes & Storage.

<!-- END SOURCE: failure.index.updateChanges -->

#### What volume updates changed — the label
*Beside the sentence above, in Settings.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.updateChangesNotReadLabel | lines: 160–160 | key: failure.index.updateChanges.label | shared: iOS+macOS (single edit point) -->

Couldn’t read the changes

<!-- END SOURCE: failure.index.updateChanges.label -->

<!-- SOURCE: FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift | CrossReferenceGraphWindowView.documentPickerList | lines: 439–439 | key: xref.picker.unread.title | macOS -->

Couldn’t Read the Documents

<!-- END SOURCE: xref.picker.unread.title -->

#### A volume that couldn’t be indexed — the device is full
*Under Index Now in Browse, and on the volume’s page in the Mac’s Corpus Browser.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.volumeNotIndexed(_:) | lines: 182–183 | key: failure.index.volume.noSpace | shared: iOS+macOS (single edit point) -->

The app couldn’t index this volume, because there isn’t enough space on this device. Free up some space, then try again.

<!-- END SOURCE: failure.index.volume.noSpace -->

#### A volume that couldn’t be indexed — anything else
*The same places.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.volumeNotIndexed(_:) | lines: 184–185 | key: failure.index.volume.other | shared: iOS+macOS (single edit point) -->

The app couldn’t index this volume. Try again. If it keeps failing, choose Rebuild From Scratch in Settings → Volumes & Storage.

<!-- END SOURCE: failure.index.volume.other -->

#### A volume’s file — it couldn’t be opened
*The same places, and in the reader for a document that won’t open. Since row L193, also under a document’s headnote in a collection, as is the one after it.*

<!-- SOURCE: FRUSCoreKit/TEI/FRUSDocumentParser.swift | FRUSParserError.errorDescription | lines: 1019–1020 | key: volume.file.unreadable | shared: iOS+macOS (single edit point) -->

The app couldn’t open this volume’s file. Try again. If that fails too, remove the volume in Settings → Volumes & Storage, then download it or add it again.

<!-- END SOURCE: volume.file.unreadable -->

#### A volume’s file — it’s damaged
*The same places.*

<!-- SOURCE: FRUSCoreKit/TEI/FRUSDocumentParser.swift | FRUSParserError.errorDescription | lines: 1022–1023 | key: volume.file.damaged | shared: iOS+macOS (single edit point) -->

This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again.

<!-- END SOURCE: volume.file.damaged -->

#### The Mac’s Corpus Browser — the page’s title
*Over one of the last two sentences above, with a **Retry** button (`settings.hub.corrections.retry`) under it.*

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDetailView.Attempt.failedTitle | lines: 1844–1844 | key: corpus.volume.failed.title | shared: macOS only -->

Couldn’t Open This Volume

<!-- END SOURCE: corpus.volume.failed.title -->

#### The Mac’s Corpus Browser — the page’s title after Index
*When the reader chose **Index**, over whichever of the four sentences above says why it failed. **Retry** indexes it again.*

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDetailView.Attempt.failedTitle | lines: 1842–1842 | key: corpus.volume.notIndexed.title | shared: macOS only -->

Couldn’t Index This Volume

<!-- END SOURCE: corpus.volume.notIndexed.title -->

#### Volumes & Storage — the folder couldn’t be read
*Under *Could not measure storage*.*

<!-- SOURCE: FRUSExplorer/Settings/StorageHubModel.swift | DownloadedVolumesListModel.measure | lines: 498–499 | key: settings.hub.measureFailed.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t read the folder that holds your volumes. It tries again each time you open this page.

<!-- END SOURCE: settings.hub.measureFailed.detail -->

#### Volumes & Storage — Compact Database
*The row under Compact Database, and the line below it.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | IndexCompaction.failedRow | lines: 759–759 | key: settings.storage.compact.failed | shared: iOS+macOS (single edit point) -->

Couldn’t compact the database

<!-- END SOURCE: settings.storage.compact.failed -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | IndexCompaction.failedRow | lines: 760–761 | key: settings.storage.compact.failed.detail | shared: iOS+macOS (single edit point) -->

Nothing was lost, and searches work as before. Make sure this device has free space, then try again.

<!-- END SOURCE: settings.storage.compact.failed.detail -->

#### Volumes & Storage — Check Integrity couldn’t finish
*Under Check Integrity.*

<!-- SOURCE: FRUSExplorer/Settings/IndexHealthView.swift | IndexHealthView.checkUnfinished | lines: 330–331 | key: settings.storage.integrity.unfinished | shared: iOS+macOS (single edit point) -->

The app couldn’t read the whole index, so it may be damaged. Check it again. If that fails too, choose Rebuild From Scratch, under Storage & Index.

<!-- END SOURCE: settings.storage.integrity.unfinished -->

#### Volumes & Storage — the Spotlight index
*Under *Spotlight rebuild failed*.*

<!-- SOURCE: FRUSExplorer/Diagnostics/FailureWords.swift | FailureWords.spotlightNotRebuilt(_:) | lines: 168–169 | key: settings.hub.spotlight.failed.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t give Spotlight your documents. Try again in a moment. Searches in the app work as before.

<!-- END SOURCE: settings.hub.spotlight.failed.detail -->

#### Data & Recovery — the export couldn’t be prepared, on a full device
*In Data & Recovery, in place of Export as JSON.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.notPrepared(_:) | lines: 719–720 | key: settings.export.json.error.noSpace | shared: iOS+macOS (single edit point) -->

The app couldn’t prepare the export, because there isn’t enough space on this device. Free up some space, then open this page again.

<!-- END SOURCE: settings.export.json.error.noSpace -->

#### Data & Recovery — the export couldn’t be prepared
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | DataExportSections.notPrepared(_:) | lines: 721–722 | key: settings.export.json.error.other | shared: iOS+macOS (single edit point) -->

The app couldn’t prepare the export. Open this page again to try once more.

<!-- END SOURCE: settings.export.json.error.other -->

#### Export Research Database… — the index couldn’t be read
*Under Export Research Database….*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExporter.swift | IndexDatabaseExporter.ExportError.errorDescription | lines: 994–995 | key: export.database.error.source.v2 | shared: macOS only -->

The app couldn’t read its search index to copy it. Try again in a moment.

<!-- END SOURCE: export.database.error.source.v2 -->

#### Export Research Database… — the disk is full
*The disk’s name stands in the quotation marks.*

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExporter.swift | IndexDatabaseExporter.ExportError.errorDescription | lines: 997–998 | key: export.database.error.noSpace %@ | shared: macOS only -->

There isn’t enough space on “\(disk)” for the copy. Free up some space there, or choose another folder.

<!-- END SOURCE: export.database.error.noSpace %@ -->

#### Export Research Database… — anything else
<!-- SOURCE: FRUSExplorer/Export/ResearchDataExporter.swift | IndexDatabaseExporter.ExportError.errorDescription | lines: 1006–1007 | key: export.database.error.unfinished | shared: macOS only -->

The app couldn’t finish the copy, so nothing was saved. Try again, or choose another folder.

<!-- END SOURCE: export.database.error.unfinished -->

#### An export — the file couldn’t be made, on a full device
*A collection’s export, a chart’s, a map’s and a word cloud’s.*

<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | ExportError.fileNotMade(_:) | lines: 2892–2893 | key: export.error.write.noSpace | shared: iOS+macOS (single edit point) -->

The app couldn’t make the file, because there isn’t enough space on this device. Free up some space, then export again.

<!-- END SOURCE: export.error.write.noSpace -->

#### An export — the file couldn’t be made
<!-- SOURCE: FRUSCoreKit/Collections/CollectionExporter.swift | ExportError.fileNotMade(_:) | lines: 2894–2895 | key: export.error.write.other | shared: iOS+macOS (single edit point) -->

The app couldn’t make the file. Try exporting it again.

<!-- END SOURCE: export.error.write.other -->

#### A volume scope — it couldn’t be saved
*The alert over the scope’s editor.*

<!-- SOURCE: FRUSExplorer/Settings/CustomScopesView.swift | CustomScopeEditorView.save | lines: 681–682 | key: settings.scopes.save.failed.detail | shared: iOS+macOS (single edit point) -->

The volumes you chose are still selected here. Make sure this device has free space, then save the scope again.

<!-- END SOURCE: settings.scopes.save.failed.detail -->

#### A summary — it may work later
**Summarization Failed*, over a document; and beside a changed document’s Summarize Again and a headnote’s Regenerate.*

<!-- SOURCE: FRUSExplorer/Summarization/SummarizationModels.swift | SummarizationError.sentence(forModel:) | lines: 211–212 | key: summ.error.unfinished | shared: iOS+macOS (single edit point) -->

Apple Intelligence couldn’t finish this summary. Try again in a moment.

<!-- END SOURCE: summ.error.unfinished -->

#### A summary — the language
<!-- SOURCE: FRUSExplorer/Summarization/SummarizationModels.swift | SummarizationError.sentence(forModel:) | lines: 201–202 | key: summ.error.language | shared: iOS+macOS (single edit point) -->

Apple Intelligence can’t summarize this document, because it doesn’t support the document’s language or this device’s.

<!-- END SOURCE: summ.error.language -->

#### A summary — the prompt is too long
<!-- SOURCE: FRUSExplorer/Summarization/SummarizationModels.swift | SummarizationError.sentence(forModel:) | lines: 206–207 | key: summ.error.promptTooLong | shared: iOS+macOS (single edit point) -->

This prompt and this document together are too long for Apple Intelligence. Choose a shorter prompt, then try again.

<!-- END SOURCE: summ.error.promptTooLong -->

#### A summary — it was written, and couldn’t be saved
<!-- SOURCE: FRUSExplorer/Summarization/SummarizationModels.swift | SummarizationError.errorDescription | lines: 152–153 | key: summ.error.notSaved | shared: iOS+macOS (single edit point) -->

The app couldn’t save the summary. Make sure this device has free space, then try again.

<!-- END SOURCE: summ.error.notSaved -->

#### An export’s summaries — they stopped partway
*A collection’s export that writes its missing summaries first.*

<!-- SOURCE: FRUSExplorer/Collections/CollectionContentResolver.swift | CollectionSummaryExportError.errorDescription | lines: 1126–1127 | key: export.summaries.stoppedPartway | shared: iOS+macOS (single edit point) -->

Apple Intelligence couldn’t write every summary this export prints. The app kept the ones it finished. Export again to go on from there.

<!-- END SOURCE: export.summaries.stoppedPartway -->

#### A reset that left something — Erase Everything’s title
*An alert over the welcome, after Erase Everything. Whichever of the three sentences are true follow, and then what to do.*

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.title | lines: 109–109 | key: reset.shortfall.erase.title | shared: iOS+macOS (single edit point) -->

Not Everything Was Erased

<!-- END SOURCE: reset.shortfall.erase.title -->

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 122–123 | key: reset.shortfall.erase.index | shared: iOS+macOS (single edit point) -->

The app couldn’t clear its search index, so text from your volumes and notes may still be on this device.

<!-- END SOURCE: reset.shortfall.erase.index -->

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 128–129 | key: reset.shortfall.research | shared: iOS+macOS (single edit point) -->

The app couldn’t erase all of your research, so some of it may still be on this device and in iCloud.

<!-- END SOURCE: reset.shortfall.research -->

*After Reset This Device too.*

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 132–133 | key: reset.shortfall.volumes | shared: iOS+macOS (single edit point) -->

The app couldn’t delete all of your volumes.

<!-- END SOURCE: reset.shortfall.volumes -->

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 136–137 | key: reset.shortfall.erase.whatToDo | shared: iOS+macOS (single edit point) -->

Quit the app and open it again. Then choose Erase Everything again, in Settings → Data & Recovery.

<!-- END SOURCE: reset.shortfall.erase.whatToDo -->

#### A reset that left something — Reset This Device’s titles
*After Reset This Device, where the search index stayed.*

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.title | lines: 111–111 | key: reset.shortfall.device.title | shared: iOS+macOS (single edit point) -->

The Search Index Wasn’t Cleared

<!-- END SOURCE: reset.shortfall.device.title -->

*Where only a volume’s file stayed.*

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.title | lines: 113–113 | key: reset.shortfall.device.volumes.title | shared: iOS+macOS (single edit point) -->

Some Volumes Weren’t Deleted

<!-- END SOURCE: reset.shortfall.device.volumes.title -->

*The rest of Reset This Device’s message.*

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 124–125 | key: reset.shortfall.device.index | shared: iOS+macOS (single edit point) -->

Text from your volumes may still be on this device.

<!-- END SOURCE: reset.shortfall.device.index -->

<!-- SOURCE: FRUSExplorer/Settings/ResetService.swift | ResetShortfall.message | lines: 138–139 | key: reset.shortfall.device.whatToDo | shared: iOS+macOS (single edit point) -->

Quit the app and open it again. Then choose Reset This Device again, in Settings → Data & Recovery.

<!-- END SOURCE: reset.shortfall.device.whatToDo -->

#### Zotero — connected, with no name
*The page’s first line and Account’s first row, where Zotero gives no name with the key.*

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.statusLine(isConnected:username:) | lines: 624–624 | key: settings.connections.zotero.status.on.unnamed | shared: iOS+macOS (single edit point) -->

Connected to your library

<!-- END SOURCE: settings.connections.zotero.status.on.unnamed -->

<!-- SOURCE: FRUSExplorer/Settings/ConnectionsView.swift | ZoteroConnectionView.accountRow(username:) | lines: 632–632 | key: settings.zotero.connectedTo | shared: iOS+macOS (single edit point) -->

Connected to

<!-- END SOURCE: settings.zotero.connectedTo -->

#### A smart collection — where its documents come from
*Not a failure: under a smart collection’s link to its saved search, in its settings.*

<!-- SOURCE: FRUSExplorer/Collections/CollectionEditorView.swift | SmartCollectionLinkRows.explanation | lines: 2892–2893 | key: collection.editor.smart.explanation.v2 | shared: iOS+macOS (single edit point) -->

This collection takes its documents from the saved search each time you preview or export it. It leaves out any documents, headings, notes, and passages you added before you linked it.

<!-- END SOURCE: collection.editor.smart.explanation.v2 -->
