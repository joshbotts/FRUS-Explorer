# A switch that turns iCloud sync off: an assessment, 2026-11-28

**What this is.** The reading made for the third part of the owner's request of 2026-11-28, "User option to turn off iCloud sync" (the live plan of record's decision 263). The owner planned the switch after 1.1 (decision 264), so it has no row yet. This memo keeps what was read, for the row that takes it. Based on `v2` at `4a370cf7`; §7's check of the system's switch was run on 2026-11-29, on `8fd6faf5`.

**How.**
- **The code,** read at `4a370cf7`: the store's configuration and its fallback, the app's one container, the iCloud status, the iCloud Sync section, Data & Recovery's repairs, the two keys, and the Privacy Policy.
- **Three threads of Apple's developer forums,** in which Apple's engineers answer developers who built such a switch, or who met what the system's own switch does (§4).
- **Nothing was built or run.** The session's container has no Xcode, no Swift toolchain and no device. Every statement about the app is read from its code. Every statement about what CloudKit's container does is an engineer's or a developer's report, and says whose. None was tried in this app.
- **One check since, on 2026-11-29:** the system's switch, tried in a Debug build on a simulator signed into iCloud (§7). The rest of this memo is still read, not run.

## 1. In brief

- **The app has no switch for research.** Every launch opens one store, mirrored to the reader's private iCloud database. The one switch it has shares the settings, and starts off.
- **A reader who wants research on one device is sent to the system's switch.** The Privacy Policy says to turn iCloud off for FRUS Explorer in the device's iCloud settings.
- **That switch takes the research off the device while it is off.** Tried on 2026-11-29 in a Debug build (§7). When the app next came forward, Core Data's mirroring removed every row of the research store, as it does when an account signs out. When iCloud was turned on for the app again and the app relaunched, every record came back from iCloud. An Apple engineer had reported the first for a sign-out, and a developer for one app's switch (§4).
- **A switch in the app can be built three ways, and each has a cost** (§3): the same store, opened without mirroring; two stores, with the research copied between them; or no switch, and a row in Settings that explains the system's.
- **Apple's engineer advises against a switch in an app** over a store that has synced, and would leave the choice to the system's switch (§4).
- **Before any code, a run on two devices** in CloudKit's Development environment shows what turning sync off, and on again, does to this app's store (§5). No path in the app opens the mirrored store without mirroring today.
- **The owner's choice, 2026-11-28: after 1.1** (decision 264). The session had recommended the same store with the run first, in 1.1. The owner chose over that, over two stores, and over explaining the system's switch.

## 2. What sync is today

- **Every launch opens one store, mirrored to the reader's private iCloud database,** and the app has no switch for it (`ModelContainer.makeFRUSContainer()`, `FRUSExplorer/Models/ModelContainer+FRUS.swift:283`; the CloudKit configuration, `:321-327`).
- **All of a reader's research is in that store** (`frusModelTypes`, `ModelContainer+FRUS.swift:100`): projects, notes, highlights, tags, collections, summaries and prompts, saved searches, reading and search history, volume scopes, working corpora, Archives Visits, and the settings record.
- **The one switch the app has, *Sync Settings Across Devices*,** shares the settings and starts off (`FRUSExplorer/Settings/SettingsView.swift:1547`; `SettingsSyncCoordinator.enabledKey`, `FRUSExplorer/Settings/SettingsSyncCoordinator.swift:47`). It is kept on the device and never synced.
- **The Privacy Policy sends a reader who wants research on one device to the system's switch** (`Docs/Privacy-Policy.md:36`).
- **The container is built once, as the app starts** (`FRUSExplorer/App/FRUSExplorerApp.swift:410`). So a switch is read before the container is built, and a change takes hold at the next launch. Fix iCloud Sync works that way already, for the reason its own note gives: the launch is the only point at which no store is open (`ModelContainer+FRUS.swift:298-301`).
- **Off cannot be the app's local-only fallback.** When CloudKit cannot start, the app opens another file, `FRUSExplorerLocal.store` (`ModelContainer+FRUS.swift:240-244`, `:372`, `:445`, `:541`). The reader's research is in the mirrored file, `default.store` (`ModelContainer+FRUS.swift:226-237`), so a reader sent to the fallback would open a library without it.
- **No path opens the mirrored file without mirroring.** A test's host and a UI-test process get a store in memory (`ModelContainer+FRUS.swift:289-296`), and the Mac check copy gets the fallback's file (`:309-319`). `managedStoreURLs(for:)` makes the mirrored configuration with no CloudKit database, and only to read its path (`ModelContainer+FRUS.swift:209-218`).

## 3. Three ways to build it

- **A. The same file, opened without mirroring.** `mirroredStoreConfiguration` already takes the CloudKit database as a parameter (`ModelContainer+FRUS.swift:226-237`), so the launch would pass none where the switch is off. The research stays where it is, and nothing is copied.
  - It is the way an Apple frameworks engineer gives for Core Data: the store's CloudKit options left out, and history tracking left on, so that the container can catch up when sync is turned on again (thread 118924, §4).
  - The app deletes no history. Nothing under `FRUSExplorer/` or `FRUSCoreKit/` names a history request, and a developer's purge of history is what an engineer named as the likely cause of that developer's lost data (thread 764080).
  - **What A gives up,** by what the engineer says in thread 764080: without its CloudKit options a store is no longer held to one iCloud account, and the container does not handle a change of account. If the device's account changes while sync is off, the research stays on the device for whoever uses it, and what is made meanwhile may reach the first account's store when sync is turned on. The engineer was not sure whether that behaviour had changed, and recommended testing it.
  - **A guard A could have:** the account's record name, hashed, kept on the device when sync is turned off, and sync not turned on under another account, with the reason said.
- **B. Two stores, with the research copied between them** when the switch moves: a local store and a CloudKit store, the app moving the data. It is the shape the engineer suggested in thread 764080 for an app whose reader opts in to sync.
  - Here the nearest thing to that copy is the research export and its import. Whether they carry every type the store holds was not read.
  - It is the larger row, and its copy is a new way to lose or double a record.
- **C. No switch in the app:** a row in Settings that says where the system's switch is, and what it does. It is that engineer's own choice.
  - The system's switch does not keep the research on the device while it is off: in §7's check it removed every row. Keeping it there is what a switch in the app is for.

## 4. What Apple's engineers have said

Each speaks of Core Data's `NSPersistentCloudKitContainer`. Each is paraphrased here, and the thread has the words.

- **Thread 118924, *Toggle sync with NSPersistentCloudKitContainer*** (https://developer.apple.com/forums/thread/118924).
  - A developer asked whether sync can be turned off and on while an app runs. Removing the store's CloudKit options had left the store read-only, with an error that says it was opened without history tracking after it had been opened with it.
  - An Apple frameworks engineer answered that the error comes from removing history tracking, which should stay on once it is on. Sync is turned off by leaving the store's CloudKit options out, with history tracking kept, so that the container can catch up when sync returns.
  - Other developers in the thread report that removing the options after the stores had loaded did not stop sync. One set them before the stores loaded.
- **Thread 764080, *NSPersistentCloudKitContainer losing data*** (September 2024; https://developer.apple.com/forums/thread/764080).
  - A developer's readers reported losing all their data when they turned sync on. The app had a switch of its own, which removed the store's CloudKit options and asked for a restart, and it purged history older than a week.
  - An Apple DTS engineer, Ziqiao Chen, answered twice. The engineer does not think a switch in an app a good idea, since the system's settings already turn sync off for one app, and an app's switch cannot turn it on where the system's is off.
  - The engineer says the container clears the device's store when the reader signs out of iCloud, and that nothing is lost by it, since the data downloads again when the same account signs in.
  - The engineer names the purge as the likely cause of the loss: history removed before the container has read it means changes that never reach iCloud.
  - In the second answer the engineer suggests two stores in one stack, a local one and a CloudKit one, with the app moving data to the second when the reader opts in. With the CloudKit options removed a store is no longer a CloudKit store, and the container does not handle a change of account for it.
- **Thread 771870, *Disable SwiftData CloudKit sync when iCloud account is unavailable*** (https://developer.apple.com/forums/thread/771870).
  - A developer writes that when a reader signs out of iCloud, or turns iCloud off for the app, the container erases the device's records at the app's next launch, and takes that for intended.
  - The same engineer's reply does not dispute it. It says a check of the account at launch does not cover an account that changes while the app runs, when the container may erase the data before the app has let go of its store.

**What the threads do not settle for this app.** They speak of Core Data's container. The app opens its store through SwiftData's `ModelConfiguration`, which takes the CloudKit database as a parameter and has no parameter for history tracking. Whether a store that mirroring has used opens for writing under a configuration with no database is the run's first reading (§5). §7's check settled one report for this app: thread 771870's, of the device's records erased when iCloud is turned off for the app.

## 5. First, a run on two devices

Before any code lands. It is made in CloudKit's Development environment, with two Debug builds on one iCloud account, as the two-device run before L43 was made (the plan's §2). A Debug build's stores are its own (`FRUSStoreConfiguration`, `ModelContainer+FRUS.swift:514-541`), so nothing of the shipped app's is touched and nothing reaches Production. A branch gives a Debug build the switch and nothing else. The run reads:

- **Whether the mirrored store opens for writing with mirroring off.** The console is read for thread 118924's error, and a note is saved.
- **What is made while off, and what reaches iCloud after.** On device A, with sync off: a note edited, a collection made, a tag deleted. On device B meanwhile: another note edited, and the note A edited, edited again. A is turned on: what B holds, what A holds, and whose edit of the one note stands.
- **The Sync Log's first import against its first export** after sync is turned on. It is the question of an update opened offline, which the plan's decision 231 leaves to R12.
- **A store first made while off,** on a device that has never synced, then turned on: whether its records reach iCloud.
- **Erase Everything while off,** then on: whether the erasure reaches the other device.
- **The account:** signed out of iCloud while off, and in again; then the same under a second account, which the guard should refuse.
- **The system's own switch,** with the app's on: iCloud turned off for the app in the device's settings. Today's app, whose store is always mirrored, was tried so on 2026-11-29 (§7): every row went, and came back when iCloud was turned on again. With the branch's build the step is made once more, to see that the switch changes nothing there. The change of account and this step are ones only the owner can take.

**If the run does not hold** (the store opens read-only, or what was made while off does not reach iCloud, or a record is lost or doubled), A is not built, and the owner chooses between B and C.

## 6. What a switch touches

Read for way A. B and C touch less of the launch, and the same sentences.

- **The switch.** *Sync Research with iCloud*, the words the owner's, in the iCloud Sync section on iPhone and iPad and in the iCloud Sync pane on the Mac (`SyncSettingsSection`, `SettingsView.swift:1510`), above *Sync Settings Across Devices*. It is on, as today, on every device until its reader turns it off.
  - **Kept on the device and never synced,** as the settings switch is, and as the download switch for search by meaning is (`CLAUDE.md`, the `SemanticVectorsKit` entry).
  - **Turning it either way says what will happen, and that it takes hold when the app is next opened,** as Fix iCloud Sync says it (`FRUSExplorer/Settings/DataRecoveryView.swift:175-182`). Until then the section shows the choice as waiting.
  - ***Sync Settings Across Devices* already switches itself off where sync is unavailable** (`SettingsView.swift:1555-1561`). Its sentence there tells the reader to sign in to iCloud, which is wrong for a reader who chose off, so that case needs a sentence of its own.
- **Turning it off deletes nothing,** on the device or in iCloud, and the reader's other devices go on syncing with one another. The switch says so. Taking research out of iCloud is Erase Everything's, as today.
- **Turning it on again** sends what this device changed while off, its deletions among them, and brings what the others changed, if the run shows that it does. The switch says so before it is turned on.
- **A status of its own.** `ICloudStatusSummary` needs a case for sync turned off by the reader, first in its order (`FRUSExplorer/App/ICloudStatusSummary.swift:53-98`). Today a store without mirroring reads *Local Only*, whose sentence tells the reader to check their iCloud sign-in (`SettingsView.swift:243`, `:255`). Three surfaces read the summary: the Settings row (`:234`), the Mac's status bar (`FRUSExplorer/App/SupportingViews.swift:611`), and the iPhone's and iPad's banner (`FRUSExplorer/App/SyncStatusBanner.swift`).
- **Data & Recovery while sync is off:**
  - ***Fix iCloud Sync*** clears the device's copy and downloads it again (`DataRecoveryView.swift:312`). With sync off nothing would download, so it is not offered, and its row says why.
  - ***Reset This Device*** says the research stays in iCloud and comes back at the next launch (`DataRecoveryView.swift:198`, `:276`). With sync off it stays on the device, and the sentence says that.
  - ***Erase Everything…*** says "on every device" (`DataRecoveryView.swift:288`; `SettingsView.swift:1433`). With sync off it erases this device's copy, and its sentence says what the run found of the others.
  - ***iCloud Schema*** is already hidden where sync is off (`DataRecoveryView.swift:100`).
- **The sentences that say research syncs.** 118 of the app's strings, in 34 files, name iCloud or sync (`defaultValue` lines under `FRUSExplorer/` and `FRUSCoreKit/`, counted at `4a370cf7`). *The whole set syncs to your other devices*, under the list of working corpora, is one (`FRUSExplorer/Settings/WorkingCorporaView.swift:63`). Each is read, and those that state sync as a fact about this device get a form for a device that has it off. The research import's last screen already takes the fact as a parameter (`FRUSExplorer/Export/ResearchDataImportView.swift:132`).
- **What the switch does not govern,** and says so: the NARA and Zotero keys, which iCloud Keychain carries where the reader uses it (`FRUSExplorer/SourceExplorer/NARAAPIKeyStore.swift:83`, `FRUSExplorer/Zotero/ZoteroAccountStore.swift:59`); and what is already in iCloud.
- **A launch with sync off** runs what a local-only launch runs today: the tag repair at once, since no import is awaited (`FRUSExplorerApp.swift:2785-2786`); no account check (`FRUSExplorer/App/AppState.swift:565`); no sync events. A test's host and the Mac check copy are untouched, since neither reaches the switch (`ModelContainer+FRUS.swift:289-296`, `:309-319`).
- **Tests:** the launch's choice of configuration, as a function of the switch, the host and the build, with no container made; the summary's order with the new case; Data & Recovery's rows in both states; the guard on the account. A UI-test process has a store in memory, so no test turns mirroring off and on: that is the run's, and a device pass's.
- **Documents:** both manuals' passages on iCloud (20 lines of the iOS manual name it, and 18 of the Mac's); the EditableContent blocks, in `Docs/EditableContent/09-Settings-and-App.md`; one sentence of the Privacy Policy (`Docs/Privacy-Policy.md:36`), and the website's page after approval, both the owner's words; and the review notes' *ICLOUD AND BACKGROUND WORK* paragraph, which says research syncs (`Planning/app-store-connect/paste/review-notes.txt:27`).

## 7. Found on the way

- **The Privacy Policy's way to keep research on one device takes it off that device. Tried on 2026-11-29.** The policy tells the reader to turn iCloud off for the app in the device's settings (`Docs/Privacy-Policy.md:36`). By the engineer's report in thread 764080, the container clears the device's copy when the account signs out. By the developer's in thread 771870, it erases the device's records when iCloud is turned off for the app, too. On the owner's word of 2026-11-29 ("Try it now, in a session"), a session tried it apart from any switch, and the developer's report holds here.
  - **The run.** `v2` at `8fd6faf5`, built in the Debug configuration as 1.1 (1862), so its stores were its own and it reached CloudKit's Development environment (`FRUSStoreConfiguration`). The device was a new simulator, an iPhone 17 under iOS 27.2, which the owner signed into iCloud. Times are UTC. At each step the session read the store from a copy: its rows, and the mirror's own record of events and uploads. It also read the Sync Log's file, the console, the unified log of Core Data's mirroring, and the screens. The evidence is kept on the Mac, in `~/Library/Caches/FRUS-Explorer/icloud-off/runs/`, and not in the repository.
  - **Made and synced (03:16 to 03:20).** On document 2 of `frus1917-72PubDip`: a note, a tag on the note and on the document, a yellow highlight, and a collection holding the document. Every upload succeeded, and the mirror recorded each record as uploaded. The Research tab counted one of each, Settings read *Synced*, and the device's iCloud settings listed FRUS Explorer at 293.3 KB.
  - **iCloud turned off for the app (03:21).** The system's switch asked nothing. The app was in the background, and its store still held every row seven seconds later. The app came forward at 03:21:19, and within two seconds Core Data's mirroring read the switch as an account signed out. CloudKit answered *"CloudKit access was denied by user settings"* (`CKError` 9/1002), and the mirroring reset with the reason `AccountLogout`. It removed every row of all 23 mirrored types: the note, the tag, the highlight, the collection, the project and the reading history. The device kept none of them.
    - The file stayed, at 528,384 bytes. The deletions are in its write-ahead log, so a file's size does not show them. No fallback store was made.
    - On screen, Data & Recovery counted 0 of everything, and so did the Research tab. The reader drew the passage without its highlight. The note editor said *No tags yet* and *No projects yet*.
    - A relaunch with iCloud still off opened the same store, mirrored (the console's *CloudKit sync ENABLED*), and its setup failed: *Unable to initialize without an iCloud account* (134400). The downloaded volume and its index stayed, since they are not in the store.
    - A note made while iCloud was off (03:25) was kept on the device.
  - **iCloud turned on again (03:26).** The device's iCloud settings still listed FRUS Explorer at 293.3 KB. The running app did not sync, and said so: *iCloud Sync Failed. Your changes are kept on this device. Relaunch the app to try again.* At the relaunch the mirroring set up again (03:26:45) and imported (03:26:51). Every record came back, one of each and none doubled, and the note made while off was uploaded.
  - **What it means for the sentence.** A reader who follows it opens the app to none of their research on that device. The research stays in iCloud and on their other devices, and it comes back when iCloud is turned on for the app again and the app next opens. What the reader adds while iCloud is off stays on the device until then, and then goes to iCloud. So the switch keeps on one device only what is added while it is off, and only until it is turned on again.
  - **Not tried:**
    - A change not yet uploaded when the switch is turned off (made offline, say). By the log the mirroring removes every row of every mirrored type, so such a change would go and not come back. The run's own changes had all reached iCloud first.
    - A first use with iCloud already off for the app.
    - The Mac, an iPad, another iOS version, Production, and a change of account.
  - **The sentence is corrected (2026-11-29).** By the owner's answer that day, a sentence the check found wrong went to the owner before 1.1. The owner took the session's draft word for word ("Say what it does"), now ("Now, before 1.1"). `Docs/Privacy-Policy.md` and its three copies now read: *If you turn off iCloud for FRUS Explorer in your device's iCloud settings, your research is removed from that device. What has reached iCloud stays there and on your other devices, and returns when you turn iCloud on for the app again. What you add while iCloud is off stays on the device, and syncs when you turn it on.* The owner publishes the live page.
  - It is in the plan's §5, answered.
- **The status calls iCloud off for the app *Not signed in*.** With the switch off, CloudKit reported no account (`accountStatus` 3, the Sync Log's `account` row), as it does for a device signed out of iCloud. So Settings and the banner told a reader who was signed in *Not signed in to iCloud — notes, highlights, and collections won’t sync. Sign in via Settings → Apple ID.* CloudKit gives the one status for both, so `ICloudStatusSummary` cannot tell them apart by it (§6, *A status of its own*). Seen in the run; unfiled.

## 8. Not done

- **Nothing was built or run but §7's check** (*How*, above).
- **SwiftData's own behaviour was not established:** whether a configuration with no CloudKit database keeps history tracking on for a store that had it, which thread 118924's error turns on.
- **The research export was not read as way B's copy:** which of the store's types it carries, and what an import does to a store that already holds them.
- **Apple's documentation was not searched** for a statement of what the system's switch does to an app's mirrored store. The two threads are reports, not documentation.

## 9. The owner's

- **When the switch gets a row,** and which way it is built. The session's recommendation was A, after the run.
- **The switch's name and its sentences.**
- **Whether a first launch asks before anything syncs.** Not proposed: with a switch alone, a new device syncs until its reader turns the switch off.
- ~~**The Privacy Policy's sentence**~~ (§7): answered on 2026-11-29. It was tried, and the owner took its rewording, which the policy now carries.
