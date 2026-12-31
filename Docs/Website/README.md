# The website's pages: Home, the tour, the Privacy Policy, Support and the quick starts

App Store Connect requires a Privacy Policy URL and a Support URL. Plan of record decision 36
(2026-10-15) keeps each page in two copies, in step, with the store's fields naming the domain's.
The two quick starts are kept the same way since 2026-11-03, on the owner's word that they should
be on frusexplorer.app when the site launches; the Support page links to them there. The home page
and the tour are kept here too since 2026-11-29, on the owner's word ("Fold them into Docs/", the
plan of record's decision 308); until then they were drafts in `Planning/website-drafts/`.

| Page | GitHub copy (edited) | Domain copy (written from it) | Address |
|---|---|---|---|
| Privacy Policy | `Docs/Privacy-Policy.md` | `Docs/Website/privacy.html` | `https://frusexplorer.app/privacy`, App Store Connect's Privacy Policy URL |
| Support | `Docs/Support.md` | `Docs/Website/support.html` | `https://frusexplorer.app/support`, its Support URL |
| Quick start, iPad and iPhone | `Docs/iOS-Quick-Start.md` | `Docs/Website/quick-start-ios.html` | `https://frusexplorer.app/quick-start-ios` |
| Quick start, Mac | `Docs/macOS-Quick-Start.md` | `Docs/Website/quick-start-mac.html` | `https://frusexplorer.app/quick-start-mac` |
| Home | `Docs/Website/home.html` | the Code Block `Planning/website-drafts/build_paste.py` cuts from it, `paste/home-launch.txt` | `https://frusexplorer.app/` |
| Tour | `Docs/Website/tour/tour.html`, its screens in `Docs/Website/tour/img/` | the blocks the same script cuts from it, `paste/tour-block-1.txt`, `tour-block-2.txt` and the closing's, with a Video block for the film | `https://frusexplorer.app/tour` |

The two quick-start addresses are the app's too since 2026-11-20, when its links moved to them for
1.0 (1861) on the owner's word: a different slug is a change to `PAGES` in the script, to the two
links in `Docs/Support.md` and to `AboutLinks.iosQuickStart` and `macQuickStart`, which
`AboutViewTests.quickStartsAreTheWebsitesPages` holds to `PAGES`, and the pages are written again.

The GitHub copies are read at `https://github.com/joshbotts/FRUS-Explorer/blob/HEAD/Docs/…`, so
they are live once merged to `v2`, the default branch. **The two user manuals are the exception,
since 2026-12-29** (the owner's answer 1040): `v2`'s describe the next version, so the site's 39
links to them name the tag of the version on the App Store, `1.1.1-release` now, and a visitor reads
the manual of the app they have. The tag is `RELEASED_TAG` in `Scripts/build_website_pages.py`, and
it's written out in the two links of `Docs/Support.md`. On a version's release day, change both, run
the two scripts below, and change the same lines on the site.

## Keeping the two in step

Edit the Markdown, never the HTML, then run

```bash
python3 Scripts/build_website_pages.py
```

and commit the Markdown and the HTML together. `--check` writes nothing and exits 1 when any
HTML file is not what its Markdown makes. While `Planning/website-drafts/` holds the paste kit, run
`python3 Planning/website-drafts/build_paste.py` after it and commit `paste/` too: it cuts each
page's paste from the HTML, and refuses when the HTML is not what the Markdown makes. The script reads only the Markdown these pages use;
a construct it does not know passes through as text, so it shows in the HTML diff.

A quick start differs from the other two in three ways. A relative link becomes the linked file's
page here when it has one (the other quick start) and its GitHub copy otherwise (the manuals). Its
screenshots are not copied to the site: each loads from `raw.githubusercontent.com` at the default
branch's head, so a retaken capture shows on the site with no new paste, and the repository has to
stay public for the pictures to load. And the page carries a short `<style>`, scoped to its own
wrapper, that underlines its links, sizes the screenshots and rules the tables; type and colour
stay the site's.

Home and the tour are kept the other way round. Their HTML is the copy that is edited, by hand or
by a session folding in the owner's edits to their editing copies (`Planning/website-drafts/Home-draft.md`
and `Tour-draft.md`, which no build reads), and `python3 Planning/website-drafts/build_paste.py`
cuts from it the blocks Squarespace shows: Home's in each version, and the tour's two large blocks
and its small ones. Its `--check` fails when a block is not what the HTML makes. The tour's screens
load from `Docs/Website/tour/img/` on GitHub, as the quick starts' load from `Docs/screenshots/`.
The blocks on the site have loaded them from there since 2026-12-13, when 1.1's went up
(`Planning/website-drafts/Squarespace-Entry.md`, its first section). Until then they loaded
`Planning/website-drafts/tour/img/`, which was deleted on 2026-12-22 (answer 825).

A published page is a third copy the repository cannot see: after a change lands, the owner
pastes the new HTML into the site, and the two copies are in step again only then.

## Publishing on frusexplorer.app

The domain is a Squarespace site (it answered `server: Squarespace` on 2026-10-15, as a private
site behind a password, and every path still answered 401 on 2026-11-10). It is on Squarespace's
Basic plan, where a Code Block renders HTML and a `<style>`, up to 400 KB, and runs no `<script>`
or `<iframe>`: the four pages hold neither, and `build_paste.py` refuses one that does. The pages' addresses are in place, named by the owner on 2026-10-18
(decision 26): **help@frusexplorer.app** on the Support page and for the policy's questions, and
**feedback@frusexplorer.app** for Semantic Match Feedback's file, which the app's own mail draft
addresses (`SemanticFeedbackMail.address`). A change to either is made in the Markdown, in the
script's `ADDRESSES` and, for feedback@, in that constant. For each page:

1. Make a page whose URL slug is `privacy` (or `support`, `quick-start-ios`, `quick-start-mac`),
   add a blank section, in it a Code Block, and paste everything between `<main>` and `</main>` of
   the HTML file. `Planning/website-drafts/paste/` holds exactly that for each page, under a first
   line that names the page, its source and a fingerprint of what follows, so a block on the site
   says which version it holds; `Planning/website-drafts/Squarespace-Entry.md` has the owner's
   steps in the editor, for these four pages and for the home page and the tour. The site's own
   type and colours apply; the `<style>` in the file's `<head>` is only for viewing it on its own.
   Every page's `<main>` opens with a `<style>` of its own, scoped to the wrapper it opens and
   pasted with the rest. It underlines the page's links: a Squarespace theme underlines a link in
   a Text block and leaves one in a Code Block as plain as the words around it. Seen in the site's
   preview on 2026-11-10, none of the Support page's 11 links was underlined or coloured, and a
   rule of this form was. A quick start's `<style>` also sizes its screenshots and rules its
   tables.
2. Make the site public before the submission. App Review opens both URLs, and on 2026-10-15
   both answered 401. `https://frusexplorer.app/privacy` redirects to `www.`, keeping the path.
3. Publish the two quick starts with the Support page, or at least before it: the Support page
   links to both, and until they are up those two links fail.

## What each factual sentence rests on

Read at `v2` @ `470f818c` on 2026-10-15. On 2026-11-10, at `f179c1bd` (1.0 (1812), `build-53`),
the links row was read again and the policy brought to it, and the call sites and the model types
were compared with `1c18b51`: no network call site and no `@Model` was added. On 2026-12-03, for
1.1, the tree at `b85831e4` (1.1 (1864)) was compared with `1.0-release`: one `@Model` was added,
`CollectionTemplate` (L47, the templates **Save as Template…** saves), which the policy's list of
your research now names, and no network call site, host or entitlement. The owner approved the
policy's 1.1 text on 2026-12-11 (answer 511), dated December 3, 2026. On 2026-12-25, for 1.1.1, the
tree at `4313ab3a` (1.1.1 (1867)) was compared with `1.1-release`: no network call site, host,
`@Model` or entitlement was added. The owner approved the policy's 1.1.1 text that day (answer 906):
the two match-file buttons' new names, *judgment*, and the sentence on an erase while the app can't use
iCloud, all L174's. Its date is
December 29, 2026, the day 1.1.1 went out on iPhone and iPad. A change to anything
in the right-hand column owes the policy an edit. In particular: **the mail draft for Semantic Match Feedback** (decision 26,
built on 2026-10-18 for build 51) needed no edit beyond its address, since the policy already named
email as one way to share the file; **a new network request, a new `@Model`, or a new kind of
record** does.

### The policy

| Claim | Where it is true |
|---|---|
| No data collected, no tracking; the label reads Data Not Collected | `FRUSExplorer/Resources/PrivacyInfo.xcprivacy` (`NSPrivacyTracking` false, `NSPrivacyCollectedDataTypes` empty); plan of record decision 35. No analytics, telemetry or crash-reporting import in the app, the widgets, `FRUSCoreKit` or the kits the app compiles in (every `import` read 2026-10-15), and no MetricKit |
| No account; the developer runs no server the app reports to | Every network call site in the app: `ManifestStore.fetchGitHubListing`, `BackgroundDownloadEngine` and `DownloadManager.performTestDownload` (volumes), `FigureImageLibrary.session`, `SemanticShardFetcher`, `SemanticModelFetcher`, `NARACatalogClient.executeSearch`, `ZoteroAPIClient`. Found by searching for `URLSession`, `.data(for:`, `.download(from:`, `Data(contentsOf:` of a remote URL and every `https://` literal |
| The listing's privacy sentence | Decision 28, verbatim |
| What stays on the device: library, research, trail | Volumes are files under the app's container; research is `ModelContainer.frusModelTypes` (`Models/ModelContainer+FRUS.swift`), every type listed in the policy's second bullet, `CollectionTemplate` among them since 1.1 (*the collection templates you save*); the trail is `ReadingHistoryEntry`, `SearchHistoryEntry`, `ExportHistoryEntry` |
| Log Research Sessions governs the trail, is on by default, and Delete Recorded Sessions… removes it | `AppState.isResearchLoggingEnabled(in:)` (default `true`); `Settings/ResearchSessionsView.swift` (`settings.notes.logging`, `settings.sessions.logging.footer.trail.v3` / `…mac.v2`, `settings.sessions.deleteAll`, whose action deletes the whole trail) |
| A question typed into a search by meaning does not leave the device | The encoder runs in `Vendor/llama.xcframework` on the device; `settings.model.download.detail`: "Runs on this device only; nothing you search leaves it." |
| Summaries come from Apple Intelligence's on-device model | `Summarization/AppleIntelligenceProvider.swift` (`FoundationModels`, `SystemLanguageModel.default`); both manuals §13 ("no document text leaves your device") |
| Diagnostic records stay unless copied or exported | `Settings/SyncDiagnosticsView.swift` (`settings.syncDiag.about`: each sync's type, time and any error, and nothing personal or from the research; Copy to Clipboard and Export…); `DataRecoveryView` (`Copy Report`, `Copy Language Analysis Record`); `IndexHealthView` (`Copy Research-State Record`). None is sent by the app |
| Semantic Match Feedback is on the device, not synced, sent only by the reader, and what each verdict holds | `Semantic/SemanticFeedbackLog.swift`, with each verdict's fields in `FRUSCoreKit/RelatedDocuments/SemanticFeedbackEntry.swift` (`SemanticFeedbackEntry`); `Settings/SemanticFeedbackView.swift` (`settings.semanticFeedback.privacy.v2`) |
| The file goes by email to feedback@frusexplorer.app only when the reader sends it | `Settings/SemanticFeedbackView.swift` (`SemanticFeedbackMail.address`; **Email Feedback File** writes a draft the reader sends from their own mail app: `MFMailComposeViewController` on iPhone and iPad, `NSSharingService(named: .composeEmail)` on the Mac), beside **Share Feedback File** |
| Spotlight index on the device | `Search/IndexingPipeline+App.swift` (`CSSearchableIndex.default().indexSearchableItems`) |
| Files the reader exports go only where they are saved or sent | Every export leaves through a share sheet or a save panel, and none is among the network call sites above: `DataExportSections` (`Export/ResearchDataExportView.swift`: `ShareLink` for the JSON export, the notes and the method appendix; `NSSavePanel` for **Export Research Database…**, under `#if os(macOS)`); `Collections/CollectionExportSheet.swift`; `Analytics/Export/AnalyticsExportDelivery.swift` |
| Handoff names the document, or the map's volumes and scope | `DocumentView.swift` and `MacDocumentView.swift` (`userInfo` = volume and document ids); `Semantic/Map/SemanticMapSpikeView.swift` (`SemanticMapRequest`: volume ids, scope label, lens, axis poles) |
| iCloud: the private database; local-only without iCloud | `ModelContainer+FRUS.swift` (`cloudKitDatabase: .private("iCloud.bottsywattsy.FRUS-Explorer")`, and `makeLocalContainer()` when CloudKit cannot start) |
| iCloud turned off for the app in the device's settings: the research is removed from the device, comes back when it is turned on again, and what is added while off stays, then syncs | Not the app's code: Core Data's mirroring (`NSCloudKitMirroringDelegate`) reads the switch as an account signed out and removes every mirrored row. Measured on 2026-11-29 in a Debug build, `Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md` §7 |
| Volumes and the index are not synced | They are files on disk, outside SwiftData; `Reset This Device` in both manuals' recovery ladder: "iCloud data survives" |
| Sync Settings Across Devices: off by default, and what it shares | `SettingsSyncCoordinator` (`enabledKey`, every path gated on `isEnabled`); `SyncSettingsSection` (`settings.sync.toggle.detail`) |
| API keys in the keychain, carried by iCloud Keychain | `KeychainStore`, `NARAAPIKeyStore`, `ZoteroAccountStore` (`kSecAttrSynchronizable` true); `ConnectionsView` (`settings.connections.nara.status.footer`) |
| Requests carry no identifier of the reader or device | The only headers set are `User-Agent: FRUSExplorer/2.0`, GitHub's `Accept` and API version, NARA's `x-api-key` and Zotero's key and write token; no `identifierForVendor`, advertising identifier, DeviceCheck or App Attest anywhere |
| The volume list: `api.github.com`, at launch and on opening Volumes & Storage (in Settings' Library group, `SettingsPaneModel.group`, as both pages have written the path since 2026-11-10) or refreshing | `ManifestStore.fetchGitHubListing`; `FRUSExplorerApp` (`fetchLiveManifest()` at launch when online); `VolumesStorageHubView` and `MacVolumesStorageHub` (`manifestStore.refresh()` in each one's `.task`); `KeepingCurrentModel.refreshList(manifest:isOnline:session:)`, behind Refresh Available List |
| Volumes: `raw.githubusercontent.com/HistoryAtState/frus`, on download or update, and at launch or reconnect to finish | `VolumeManifestEntry.downloadUrl` (`FRUSCoreKit/Models/Manifest/ManifestModels.swift`); `DownloadManager.resumeQueuedDownloads()` at launch and in `onChange(of: appState.isOnline)` |
| Figure images: `static.history.state.gov`, after a download, at launch and reconnect, and one at a time when needed | `FigureImageLibrary.remoteBase`, its ephemeral `session`; `FRUSExplorerApp.fetchMissingFigureImages(with:appState:)`; `PrivacyInfo.xcprivacy`'s comment; `CLAUDE.md` § Figure images |
| Match files: the developer's `frus-semantic-vectors` repository, with each volume and when a semantic feature needs one, unless Download With Volumes is off; or by the two buttons | `SemanticShardFetcher.defaultBaseURL`; `AppState.fetchSemanticShardIfNeeded(for:reason:)` (gated on `isOnline` and the switch); `SemanticStorageSection` (`Download With Volumes`, `Download Missing Match Files`, `Download Match Files for Every Volume`) |
| Which match files a semantic feature fetches shows GitHub the volumes it found, never the question | `SemanticQuerySearcher` asks `AppState.requestSemanticShardForSearch` for the volumes of its top unscored candidates; `SemanticSimilarityGenerator` asks for the anchor's volume and its candidates' (`reason: .readerAskedForSemantics`). The question is encoded on the device and sent nowhere |
| The search model: EmbeddingGemma 2, 310 MB, a release of the same repository, only on Download Search Model | `SemanticModelFetcher` (`releases/download/encoder-2/embeddinggemma-2-Q8_0.gguf`); `AppState.downloadSemanticModel()`, called only from `SemanticModelSection` and `SemanticSearchSharedViews` buttons |
| Neither service is used without the reader's key; Remove Key and Disconnect | `NARACatalogClient.fetchAPIKey()` throws `missingAPIKey`; `SourceExplorerView.load()` returns before any query when `hasAPIKey()` is false; `ConnectionsView` (`Remove Key`, `Disconnect`) |
| NARA: on opening Source Explorer or running a lookup, the note's terms and the key | `SourceExplorerView.load()` (run by `.task(id: loadIdentity)`), `MacSourceExplorerView`, `NARACatalogLookupView`; `NARACatalogClient.executeSearch` (`x-api-key`) |
| Zotero: citation details with tags and notes, never the text; account lookup on connect and on a device the key reached through iCloud Keychain | `ZoteroAPIClient.send(items:…)`, `resolveAccount(key:)`; `ZoteroAccountStore.resolveAccountIfNeeded()` (at launch and on foreground, only with a key and no user ID); `CollectionExportSheet` (`Over the Zotero web API — carries your tags & research notes.`, and "The Zotero formats render citations and notes — never body content") |
| About and the Research Guide open a built-in browser, as does the Quick Start on the Research tab of iPhone and iPad; other links the default browser; the built-in one keeps cookies | `Theme/InAppBrowserView.swift` (`WKWebView()` with the default, persistent website data store), which `AboutView`, `IndexingEducationView` and, under `#if os(iOS)`, `ResearchView` (`showQuickStart`, added by #1848 on 2026-11-03 and named in the policy since 2026-11-10) present; the Mac's Help item, `QuickStartHelpMenuItem`, calls `openURL`, the default browser; iOS manual §2.4 |
| The Quick Start, this policy and the Support page are on the app's own website, which Squarespace hosts; Squarespace counts page visits for the developer; the site sets no analytics cookies (added 2026-11-20, on the owner's word) | `AboutLinks.iosQuickStart`, `macQuickStart`, `privacyPolicy` and `support` (`Settings/AboutView.swift`) are `frusexplorer.app` addresses; the site answers `server: Squarespace`. The visit counts are Squarespace Analytics'; its help centre's page on the cookies Squarespace uses says that with non-essential cookies restricted each page view counts as a separate visit. **Not a code fact**: the last sentence holds only while the site's Cookies & Data Privacy ▸ Advanced Privacy Settings ▸ Non-essential cookies stays at Restrict Cookies. Read on 2026-11-20 before the change: a fresh visit set `crumb` (Squarespace's request-forgery cookie, which it lists as necessary) and the analytics cookies `ss_cvr` and `ss_cvt`, with `cookieSettings.isRestrictiveCookiePolicyEnabled` false; checked after it in a fresh visit's `document.cookie` |
| Erase Everything… and what it removes; settings kept; what iCloud and the other devices keep when the app can't use iCloud here (since 1.1.1) | `settings.erase.warning.inventory.v2` and `settings.erase.warning.otherDevices.unreachable`, chosen by `reachesICloud(_:)` (`SettingsView.swift`, L174, answer 815); `DataRecoveryView` (`.eraseEverything`) |
| Keys stay in the keychain after the app is deleted | Keychain items outlive the app on Apple platforms; the app removes them only through `Remove Key` and `Disconnect` |
| Apple's crash reports reach the developer only with the reader's analytics consent, with nothing added by the app | Apple's *Share With App Developers* setting; the app has no crash reporter or MetricKit subscriber |

**Owner commitments, not code facts**: the developer's name (it should match the App Store
seller); how the developer handles an email (used only to answer and improve the app, not sold or
shared, deleted on request); and that the page changes when the app's handling of data does.

### The quick starts

Their labels, paths and shortcuts were read in the source at `f02b330` (the 2026-11-03 entry of
`Planning/DEVELOPMENT-PLAN.md` names each). They were read again at `f179c1bd` (1.0 (1812),
`build-53`) on 2026-11-10. Of the screens they describe, only Browse had changed (#1861, #1884), so
the iPad guide's line on Browse, the Mac guide's list of the Corpus Browser's doors and both guides'
note on what works before a download now name Editors’ Annotations; no shortcut changed, and every
link into the manuals resolves. Their notice names build 1861, the build the site describes, on the
owner's assumption of that day that 1.0 (1812) becomes it unchanged; until then it named 1787, the
build they were written for. **Read against 1.1 (1864) on 2026-12-03**, at `b85831e4`, each against
its manual's sections at that commit: of what they describe, 1.1 changed the Mac's window title,
which since L38 is the volume and number with the heading in the toolbar's centre (the Mac guide's
section 3, now as the Mac manual's *Title and center* has it), and the window L93 renamed *Series
Maps* (already in the Mac guide's table since L93). The rest holds as written, checked two ways:
each of the guides' 189 bold labels that is a string of the app's is in `b85831e4`'s source as it
was in `1.0-release`'s, with none gone, and each menu path's parts the same; and the Mac guide's
seventeen shortcuts are bound as in 1.0 (⇧⌘R and ⌥⌘R in `FRUSExplorerApp.swift`, the other fifteen
also in the Mac manual's §19). The onboarding's source has not changed since 1.0. The owner
approved the Mac guide's window sentence on 2026-12-11 (answer 510). **Read against 1.1.1 (1867) on
2026-12-25**, at `4313ab3a`: every button and menu that either guide names is a string of the app's
there. The owner approved both guides' words for 1.1.1 that day (answer 906): the row in Browse that
says what an update brings (`WhatsNewRow`, L133), which `CorpusView` puts under *Continue reading*;
the *On the Map* tile's three maps and *Meanwhile*, the rail's eighth tile (both L147); and what the
facets break down (L169). The notice names 1.1.1 (build 1867). Their screenshots are 1.1.1's where
1.1.1 changed the screen (sitting T4), and otherwise as 1.1's release had them. A change to the onboarding's steps, the Research
rail's tiles, the selection verbs, the menus and their shortcuts, the Settings tree, the Citation
sheet or popover, the search actions bar, Source Explorer's Add to Archives Visit or the status
bar owes them an edit. `Docs/screenshots/README.md` names the twenty captures they embed.

### The support page

| Claim | Where it is true |
|---|---|
| The disclaimer | `Planning/Store-Listing-Draft.md` §2, the listing's wording, word for word (since 2026-10-27 *independent, private-capacity*, and personal views *about historical research methodology* that make *no interpretive claims about the history of U.S. foreign policy*); the app's own, `about.dos.disclaimer`, keeps the earlier wording by the owner's decision of 2026-10-27 |
| Manual titles and links | `Docs/iOS-User-Manual.md` and `Docs/macOS-User-Manual.md` line 1 |
| Quick-start titles, and their addresses here | `Docs/iOS-Quick-Start.md` and `Docs/macOS-Quick-Start.md` line 1; `PAGES` in `Scripts/build_website_pages.py` |
| About links to the platform's quick start and manual | `AboutLinks.iosQuickStart`, `iosManual`, `macQuickStart` and `macManual`, each under its platform's branch of the Resources section (`Settings/AboutView.swift`) |
| The quick start opens from the Research tab on iPhone and iPad, and from Help on a Mac | `research.sidebar.quickStart`, the row beside the Research Guide's (`Research/ResearchView.swift`, iOS only), which opens `AboutLinks.iosQuickStart` in `InAppBrowserView`; `QuickStartHelpMenuItem` (`App/FRUSExplorerApp.swift`), first in the Help group, `menu.help.quickStart` |
| Where the Research Guide is | iOS manual §16 (Research tab row; Settings → System → About → FRUS Research Guide); macOS manual's menu table (Help → FRUS Research Guide) |
| Version and build in About, as *Version 1.1.1 (1867)*, the build that ships (*Version 1.0 (1861)* until 2026-12-03, *Version 1.1 (1864)*, the build the pages were read against, until R11's bump, and *Version 1.1 (1865)* until 2026-12-25) | `AboutView.appVersion` (`"\(v) (\(b))"`) and `about.version`; decision 25 |
| The Sync Log path, Export…, and what it holds | `SettingsPaneModel` (System group: Connections, Data & Recovery, About); `DataRecoveryView` (`settings.dataRecovery.syncLog`); `SyncDiagnosticsView` |
| Requirements | `project.yml` (`deploymentTarget: "26.0"` for every target); both manuals §2.1 |
| Where the documents come from; offline after download; the Office publishes the series as open TEI | `VolumeManifestEntry.downloadUrl`; `Store-Listing-Draft.md` §2 |
| What TEI is, and that the app reads its marks to tell a heading from a footnote, or a person's name from the words around it (since the plain-language fold of 2026-11-20) | `FRUSCoreKit/TEI/FRUSDocumentParser.swift`, which builds the reader's AST from the TEI's elements: `head` for a heading, `note` for a footnote or source note, `persName` for a tagged person |
| Free keys, where they are entered, the NARA card's link | `ConnectionsView` (`This is a free key from the National Archives…`, `Get a free key from NARA`); iOS manual (Create a Zotero API key) |
| Meaning search, the app's own name for it (*natural-language search* until 2026-12-25): experimental, 310 MB, on the device, where to download | `SemanticModelSection` (`settings.model.footer`, `settings.model.download.detail`, `Download Search Model`), mounted by both Volumes & Storage hubs, a pane of Settings' Library group (`SettingsPaneModel.group`) |
| The research database export: Mac only, its path, a checked copy, the reader's writing left out unless switched on; the guide | `DataExportSections` (`Export/ResearchDataExportView.swift`: the section under `#if os(macOS)`, `Export Research Database…`, `Include My Notes, Summaries, and Tags`, a `@State` that is `false` on every entry, an `NSSavePanel` named `frus-index.sqlite`), hosted by `DataRecoveryView` in Settings' System group (`SettingsPaneModel.group`); `ResearchDataExporter` (`PRAGMA quick_check` and each FTS table's `integrity-check` after the copy; a copy that fails is named on screen, `settings.export.database.integrity`, never reported as a plain success); `Docs/Agentic-Analysis-Guide.md` |
| Where the iCloud status is, and the recovery ladder | iOS manual §17 (Settings opens with the status); macOS manual §4.4 (the status bar's iCloud chip); both manuals' Data & Recovery ladder |
| Source code public under Apache 2.0 | `LICENSE`; `AboutLinks.frusExplorerRepo` |

### The home page

Read at `9af47de0` on 2026-11-29, the tree its fold began from. The page described 1.0 (1861), as the
website row read it on 2026-11-20 (`Planning/website-drafts/README.md`). **Read against 1.1 (1864)
on 2026-12-03**, at `b85831e4`, on the owner's word: two of the four boxes of *What it does* name what
1.1 adds (the rows marked 1.1 below), every other sentence holds, and every figure recounts the
same. **Reviewed by the owner on 2026-12-11**, box by box (answer 505): *Share what you find* says
"Turn collections into", where the draft said "Publish collections as". On 2026-12-12 they added the
question on Android and Windows (decision 843). The site has had this page since 2026-12-13, the day
1.1 was released. A change to anything on the right owes it an edit.

| Claim | Where it is true |
|---|---|
| Free, for iPhone, iPad and Mac | Decisions 28 to 36 (the listing, free in every storefront); the app's page, `APP_STORE_URL` in `Planning/website-drafts/build_paste.py` |
| All 553 volumes, and 130 years of U.S. diplomatic history | `manifest.json`'s entries, which the preview's review sheet recounts on every build (`Planning/website-drafts/build_site.py`, `figures()`); the years in the volumes' own titles, 1861 (`frus1861`) to 1991 (`frus1989-92v31`), with documents from every year between, counted on 2026-12-31 (`Planning/Store-Listing-Draft.md` §5). It changes when a volume for a later year comes out, and not with the calendar (answer 999c). Home and the promotional text said 165 until then, which is the series' own age |
| FRUS editors' practices changed over 165 years | The series' own age. Lincoln sent Congress the first volume on December 3, 1861 (the Office's [history of the series](https://history.state.gov/historicaldocuments/frus-history/chapter-2), chapter 2), so it's 165 until December 3, 2027, and 166 after. The app's Research Guide counts the same way, in its second page's title |
| The disclaimer, in the hero and the first question | As the Support page's row: `Planning/Store-Listing-Draft.md` §2. The hero's shorter form is the owner's of 2026-11-06 (`Planning/website-drafts/README.md`, *What the drafts already follow*) |
| Search what is downloaded, offline; narrow by year, volume, person or subject; or search by meaning | `SearchService` over the index on the device (`FRUSCoreKit/Search/`); the facet panel's narrowing (`FacetNarrowing`, `FRUSCoreKit/Search/FacetNarrowing.swift`); a search by meaning through the downloaded model, as the policy's row has it |
| Highlight, note and tag as you read; save searches, gather collections, plan a trip to the archives | `SelectionVerb` (`FRUSCoreKit/DocumentView/`); `ModelContainer.frusModelTypes`, which holds the tags, saved searches, collections and Archives Visit plans (`Models/ModelContainer+FRUS.swift`) |
| Chart a word across the years, lay out a crisis day by day, follow documents' references | Corpus Analytics (`FRUSCoreKit/Analytics/`), Chronology (`Chronology/ChronologyView.swift`) and the cross-reference graph (`CrossReference/CrossReferenceGraphView.swift`) |
| 1.1: map the whole series at once | Series Maps (`seriesMaps.title` in `Semantic/Map/SemanticMapSpikeView.swift`, its headers in `Semantic/SemanticAnalyticsView.swift`, L93): three maps on every device since L100, by L95's names: *Meaning*, the semantic map, from the bundled layout, and *Timeline* and *Cross-References*, from bundled files (L76); both manuals' §15.6 |
| Export analytics and word clouds | The analytics exports (`FRUSCoreKit/Analytics/Export/`) and `WordCloudExport` |
| 1.1: publish collections as a web page, PDF or Word file, cited in the style you choose, with your own annotations | A collection's three formats (`FRUSCoreKit/Collections/`; iOS manual §12.10), its **Citation style** (`CitationStyle`: History at State, Chicago, Turabian; §12.7), and the templates that print your notes and highlights (§12.7's table) |
| The editors' work, and the series as open TEI | The Office's repository, `HistoryAtState/frus`, from which every volume downloads (`VolumeManifestEntry.downloadUrl`); `Planning/Store-Listing-Draft.md` §2 |
| Each volume's page shows its kinds of annotation before a download, and Browse lays each kind out across the eras | `VolumeAnnotationsSection` (`Browser/VolumeAnnotationsSection.swift`), over the bundled `volume-annotations-index.json`; Browse's Annotations tile (`Browser/AnnotationsAxisViews.swift`) |
| The app labels where each value came from | `ProvenanceSource`'s labels (`FRUSCoreKit/Provenance/ProvenanceSource.swift:113-136`): *FRUS text*, *FRUS + NARA Catalog*, *FRUS + OH people data*, *FRUS + OH subjects*, *FRUS + State Dept. schedule*, *FRUS + this app's word lists*, *This app's model* and *Your reading* |
| A record of searches, saved sets and charts, down to the searches that found nothing | The research trail (the policy's *Log Research Sessions* row); the method appendix's query log, which names its rows that found nothing (`QueryMethodAppendix.zeroResultRowCount`, `FRUSCoreKit/Export/QueryMethodAppendix.swift:274-276`) |
| Paste a footnote, or a chapter's notes, and review the documents they identify | Citation Lookup, with its batch of pasted notes (`Citation/CitationLookupView.swift`; `CitationMatchingEngine`, `FRUSCoreKit/Citation/`) |
| When the Office corrects a volume, the app shows what changed in the documents you marked | The corrections check (`VolumeUpdateChecker`, `FRUSCoreKit/Downloads/`) and the review of what moved (`HighlightReview` and `ExcerptReview`, `FRUSCoreKit/DocumentView/`) |
| No data collected; sync only through your own iCloud; NARA and Zotero only when asked | As the policy's rows: *No data collected*, *iCloud: the private database*, and its NARA and Zotero rows |
| What it needs: iOS or iPadOS 26, macOS 26; summaries need Apple Intelligence | As the Support page's *Requirements* row (`project.yml`, `deploymentTarget: "26.0"`); Apple Intelligence, as the policy's row on summaries |
| The internet only to download, and for NARA and Zotero with a key | As the policy's rows on network requests |
| About 3.3 GB; the index about as much again; about 7 GB in all | `manifest.json`'s `sizeBytes`, summed (3.34 GB), and the hub's sentence, measured on two full libraries for L20 (#1920), both recounted by the review sheet (`figures()`); the app's own line, *about 7 GB once indexed* (`Onboarding/OnboardingView.swift:642`) |
| Two optional models on the device; a summary is labeled as generated; nothing typed leaves the device | As the policy's rows on summaries and on a question typed into a search by meaning |
| The quick starts take a first session from a download to a cited document | `Docs/iOS-Quick-Start.md` and `Docs/macOS-Quick-Start.md` (*The quick starts*, above) |
| English only | Decisions 28 to 36 |
| No Android or Windows version; a personal-capacity project, built in the developer's spare time with the devices on hand; most of the app could be ported | The owner's own words (2026-12-12, decision 843). `project.yml` has targets for iOS and macOS alone, and `FRUSCoreKit/` holds the parts that use none of Apple's interface frameworks |
| The source code is public, under a permissive license | As the Support page's row: `LICENSE`, Apache 2.0, and `AboutLinks.frusExplorerRepo` |
| The address for questions | Decision 26: help@frusexplorer.app, as the Support page has it |
| The FRUS series is in the public domain | `Planning/Store-Listing-Draft.md` §2, the listing's wording |

### The tour

Its twenty steps, the section on the editors' work and its closing were read against 1.0 (1861) on
2026-11-20 and 2026-11-21, screen by screen and label by label (`Planning/website-drafts/README.md`,
*What the review owes*). Each screen is a crop of a capture in `Docs/screenshots/`, which its
production note names, and the labels, paths and counts a screen shows are that capture's. The
figures its text states are those the review sheet recounts from the bundle on every build
(`Planning/website-drafts/build_site.py`, `figures()`), and one a screen shows:

| Figure | Stated | Where it is counted |
|---|---|---|
| Volumes in the catalogue | 553 | `manifest.json`, its entries |
| Source notes paired with a document | 263,644 (264,598 until 1.1.1) | `collection-usage-index.json`, `coverage.noteCount` |
| Volumes with source notes | 478, so 75 with none (502 and 51 until 1.1.1) | the same, `volumesWithNotes` |
| Cross-references between volumes | 8,637 | `resolved-edge-index.json`: its document edges less those within a volume |
| Documents on the semantic map | 314,616 | `semantic-map-index.json`, `documentCount` |
| Volumes whose editors tagged people | 288 | `volume-annotations-index.json`, by the kit's rule: at least half a volume's documents link a name |
| Kinds of annotation | sixteen | the cases of `AnnotationLayer` (`FRUSExplorer/Browser/AnnotationsAxis.swift`) |
| Kissinger's documents, in step 5's screen | 13,177 | the capture `ipad/people-detail`, at person rollup v15 (`Docs/screenshots/README.md`, its retake's entry) |

A change to a screen the tour shows owes it a new crop, its caption and its alt text, and a change to
a label it names owes it an edit. R10's corpus moves the source notes paired with a document to
264,736 (`Planning/New-Volume-Release-Plan.md`, step 20b).

**Read against 1.1 (1864) on 2026-12-03**, at `b85831e4`, on the owner's word, and **reviewed by the
owner on 2026-12-11** (answers 506 to 509), for 1.1's release (both large blocks went up then, on 2026-12-13, `Planning/website-drafts/Squarespace-Entry.md`, its first section).
Every figure in the table above recounts the same. The words that name 1.1's additions, each read in
both manuals at that commit and each label found in the source as written:

| Where | What 1.1 adds | Where it is true |
|---|---|---|
| Step 6 | A working corpus as a batch run's scope | iOS manual §13.4's **Working Corpus** (L65) |
| Step 8 | A corpus from a graph or a range of dates; **Combine…**, **Documents in Common…** and **Subtract…**; each new corpus says how it was made; a corpus as the scope of a word cloud or a batch of summaries | §7.9, §8.6's **Save As**, §15.7's **This Range** (L42, L56); L66; L65 |
| Part III's introduction, step 13 | Series Maps' **Meaning**, **Timeline** and **Cross-References** on every device (L95's names; the iPhone since L100), the last two from bundled files, a day's documents on their day with each decade's busiest day named, every printed link with the most-cited named; **Your Research**'s scopes, the rest in grey, the semantic map and Cross-References framing the set, a hundred documents or fewer as rings | Both manuals' §15.6 (L76, L77, L79 to L81, L93, L95, L100) |
| Step 11 | **This Range**: search, word cloud, working corpus | §15.7 (L56) |
| Step 12 | **Save As**: a working corpus or an Archives Visit | §8.6 (L42) |
| Step 15 | Chicago and Turabian in the *Chicago Manual of Style*'s form for a FRUS document | §11.1; decision 161 |
| Step 16 | Two steps, **Documents** and **Apparatus**; your own templates; a section's or a document's settings, **Same Settings for Others…**, selected passages; the archival files cited; the collection's citation style; three formats with the same parts in the same order, on Letter or A4 | §12.5, §12.7 and §12.10 (L34 to L60) |

Sitting T3 re-cut six screens from its captures of 1.1's release candidate, build 1865, each at the
box its build-1861 crop was cut from (`Docs/screenshots/README.md`, T3's entry): step 8's
`browse.jpg` (the line under the list, L66), step 10's `analytics.jpg` (*All indexed volumes*,
Copy-2a), step 12's `graph.jpg` (**Save As**, L42), step 13's `map.jpg` (Series Maps' window and
header, L93), step 16's `reader.jpg` (1.1's collection editor) and step 17's `table.jpg`. Their
captions name build 1865, and step 13's gives Series Maps' route, as the owner approved them
(answers 530 and 531). Only `Docs/Website/tour/img/` changed: until the tour was pasted again on
2026-12-13, at 1.1's release, the live one loaded its screens from `Planning/website-drafts/tour/img/`,
which kept 1.0's. The other crops were read against what 1.1 changed and hold: step 11's `chronology.jpg`
starts below the toolbar that gained **This Range**, and step 19's `lookup.jpg` and step 9's
`packet.jpg` show nothing a row changed.

**Read against 1.1.1 (1867) on 2026-12-25** (sitting T4), whole, with every label it names looked up in
1867's strings and every figure above counted again from its bundle. Fifteen of its sentences change:

| Where | What it says now | Why |
|---|---|---|
| Before Part I | *263,644* source notes, in *478* volumes; *75* volumes with none; its footnote, *December 2026* | No mark in a volume for 1906 or earlier is a source note (answer 795, L171) |
| *How this tour labels sources*, twice | *FRUS + NARA Catalog* | The label's own capital (L176) |
| Step 6 | *Meanwhile*, among the rail's tiles | L147 |
| Step 14 | *the years it covers*, for the years its documents cover | A volume's lag runs from the last year it covers (answer 839, L176) |
| Step 18 | *at least 15,000*, for 1,000 | A search lists 15,000 results (L178) |
| Steps 2, 4, 8, 11 and 19 | What their pictures show, in five descriptions and two captions | The pictures below |

Sitting T4 re-cut nineteen of the twenty-five screens from its captures of 1.1.1 (1867)
(`Docs/screenshots/README.md`, T4's entry), each at its old crop's size, and their captions but
`packet.jpg`'s, which names no build, say so. The other six show nothing 1.1.1 changed: `people.jpg`,
`research.jpg`, `annotations.jpg`, `cite.jpg`, `reader.jpg` and `history.jpg`. The live tour loads its
screens from `Docs/Website/tour/img/` on `v2`, so the merge changed them there at once, on
2026-12-26, beside 1.1's words until the tour was pasted again on 2026-12-29 (decision 1536).
