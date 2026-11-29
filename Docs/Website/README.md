# The website's pages: Privacy Policy, Support and the quick starts

App Store Connect requires a Privacy Policy URL and a Support URL. Plan of record decision 36
(2026-10-15) keeps each page in two copies, in step, with the store's fields naming the domain's.
The two quick starts are kept the same way since 2026-11-03, on the owner's word that they should
be on frusexplorer.app when the site launches; the Support page links to them there.

| Page | GitHub copy (edited) | Domain copy (written from it) | Address |
|---|---|---|---|
| Privacy Policy | `Docs/Privacy-Policy.md` | `Docs/Website/privacy.html` | `https://frusexplorer.app/privacy`, App Store Connect's Privacy Policy URL |
| Support | `Docs/Support.md` | `Docs/Website/support.html` | `https://frusexplorer.app/support`, its Support URL |
| Quick start, iPad and iPhone | `Docs/iOS-Quick-Start.md` | `Docs/Website/quick-start-ios.html` | `https://frusexplorer.app/quick-start-ios` |
| Quick start, Mac | `Docs/macOS-Quick-Start.md` | `Docs/Website/quick-start-mac.html` | `https://frusexplorer.app/quick-start-mac` |

The two quick-start addresses are the app's too since 2026-11-20, when its links moved to them for
1.0 (1861) on the owner's word: a different slug is a change to `PAGES` in the script, to the two
links in `Docs/Support.md` and to `AboutLinks.iosQuickStart` and `macQuickStart`, which
`AboutViewTests.quickStartsAreTheWebsitesPages` holds to `PAGES`, and the pages are written again.

The GitHub copies are read at `https://github.com/joshbotts/FRUS-Explorer/blob/HEAD/Docs/…`, the
form `AboutLinks` uses for the manuals, so they are live once merged to `v2`, the default branch.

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
were compared with `1c18b51`: no network call site and no `@Model` was added. A change to anything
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
| What stays on the device: library, research, trail | Volumes are files under the app's container; research is `ModelContainer.frusModelTypes` (`Models/ModelContainer+FRUS.swift`), every type listed in the policy's second bullet; the trail is `ReadingHistoryEntry`, `SearchHistoryEntry`, `ExportHistoryEntry` |
| Log Research Sessions governs the trail, is on by default, and Delete Recorded Sessions… removes it | `AppState.isResearchLoggingEnabled(in:)` (default `true`); `Settings/ResearchSessionsView.swift` (`settings.notes.logging`, `settings.sessions.logging.footer.trail.v3` / `…mac.v2`, `settings.sessions.deleteAll`, whose action deletes the whole trail) |
| A question typed into a search by meaning does not leave the device | The encoder runs in `Vendor/llama.xcframework` on the device; `settings.model.download.detail`: "Runs on this device only; nothing you search leaves it." |
| Summaries come from Apple Intelligence's on-device model | `Summarization/AppleIntelligenceProvider.swift` (`FoundationModels`, `SystemLanguageModel.default`); both manuals §13 ("no document text leaves your device") |
| Diagnostic records stay unless copied or exported | `Settings/SyncDiagnosticsView.swift` (`settings.syncDiag.footer`: event types, timing and error codes; Copy and Export…); `DataRecoveryView` (`Copy Report`, `Copy Language Analysis Record`); `IndexHealthView` (`Copy Research-State Record`). None is sent by the app |
| Semantic Match Feedback is on the device, not synced, sent only by the reader, and what each verdict holds | `Semantic/SemanticFeedbackLog.swift`, with each verdict's fields in `FRUSCoreKit/RelatedDocuments/SemanticFeedbackEntry.swift` (`SemanticFeedbackEntry`); `Settings/SemanticFeedbackView.swift` (`settings.semanticFeedback.privacy.v2`) |
| The file goes by email to feedback@frusexplorer.app only when the reader sends it | `Settings/SemanticFeedbackView.swift` (`SemanticFeedbackMail.address`; **Email Feedback File** writes a draft the reader sends from their own mail app: `MFMailComposeViewController` on iPhone and iPad, `NSSharingService(named: .composeEmail)` on the Mac), beside **Share Feedback File** |
| Spotlight index on the device | `Search/IndexingPipeline+App.swift` (`CSSearchableIndex.default().indexSearchableItems`) |
| Files the reader exports go only where they are saved or sent | Every export leaves through a share sheet or a save panel, and none is among the network call sites above: `DataExportSections` (`Export/ResearchDataExportView.swift`: `ShareLink` for the JSON export, the notes and the method appendix; `NSSavePanel` for **Export Research Database…**, under `#if os(macOS)`); `Collections/CollectionExportSheet.swift`; `Analytics/Export/AnalyticsExportDelivery.swift` |
| Handoff names the document, or the map's volumes and scope | `DocumentView.swift` and `MacDocumentView.swift` (`userInfo` = volume and document ids); `Semantic/Map/SemanticMapSpikeView.swift` (`SemanticMapRequest`: volume ids, scope label, lens, axis poles) |
| iCloud: the private database; local-only without iCloud | `ModelContainer+FRUS.swift` (`cloudKitDatabase: .private("iCloud.bottsywattsy.FRUS-Explorer")`, and `makeLocalContainer()` when CloudKit cannot start) |
| iCloud turned off for the app in the device's settings: the research is removed from the device, comes back when it is turned on again, and what is added while off stays, then syncs | Not the app's code: Core Data's mirroring (`NSCloudKitMirroringDelegate`) reads the switch as an account signed out and removes every mirrored row. Measured on 2026-11-29 in a Debug build, `Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md` §7 |
| Volumes and the index are not synced | They are files on disk, outside SwiftData; `Reset This Device` in both manuals' recovery ladder: "iCloud data survives" |
| Sync Settings Across Devices: off by default, and what it shares | `SettingsSyncCoordinator` (`enabledKey`, every path gated on `isEnabled`); `SyncSettingsSection` (`settings.sync.toggle.detail`) |
| API keys in the keychain, carried by iCloud Keychain | `KeychainStore`, `NARAAPIKeyStore`, `ZoteroAccountStore` (`kSecAttrSynchronizable` true); `ConnectionsView` (`Held in your keychain and synced via iCloud Keychain…`) |
| Requests carry no identifier of the reader or device | The only headers set are `User-Agent: FRUSExplorer/2.0`, GitHub's `Accept` and API version, NARA's `x-api-key` and Zotero's key and write token; no `identifierForVendor`, advertising identifier, DeviceCheck or App Attest anywhere |
| The volume list: `api.github.com`, at launch and on opening Volumes & Storage (in Settings' Library group, `SettingsPaneModel.group`, as both pages have written the path since 2026-11-10) or refreshing | `ManifestStore.fetchGitHubListing`; `FRUSExplorerApp` (`fetchLiveManifest()` at launch when online); `VolumesStorageHubView` and `MacVolumesStorageHub` (`refresh()` in `.task` and `refreshCatalog()`) |
| Volumes: `raw.githubusercontent.com/HistoryAtState/frus`, on download or update, and at launch or reconnect to finish | `VolumeManifestEntry.downloadUrl` (`FRUSCoreKit/Models/Manifest/ManifestModels.swift`); `DownloadManager.resumeQueuedDownloads()` at launch and in `onChange(of: appState.isOnline)` |
| Figure images: `static.history.state.gov`, after a download, at launch and reconnect, and one at a time when needed | `FigureImageLibrary.remoteBase`, its ephemeral `session`; `FRUSExplorerApp.fetchMissingFigureImages(with:appState:)`; `PrivacyInfo.xcprivacy`'s comment; `CLAUDE.md` § Figure images |
| Match files: the developer's `frus-semantic-vectors` repository, with each volume and when a semantic feature needs one, unless Download With Volumes is off; or by the two buttons | `SemanticShardFetcher.defaultBaseURL`; `AppState.fetchSemanticShardIfNeeded(for:reason:)` (gated on `isOnline` and the switch); `SemanticStorageSection` (`Download With Volumes`, `Download Missing Vectors`, `Download Vectors for Every Volume`) |
| Which match files a semantic feature fetches shows GitHub the volumes it found, never the question | `SemanticQuerySearcher` asks `AppState.requestSemanticShardForSearch` for the volumes of its top unscored candidates; `SemanticSimilarityGenerator` asks for the anchor's volume and its candidates' (`reason: .readerAskedForSemantics`). The question is encoded on the device and sent nowhere |
| The search model: EmbeddingGemma 2, 310 MB, a release of the same repository, only on Download Search Model | `SemanticModelFetcher` (`releases/download/encoder-2/embeddinggemma-2-Q8_0.gguf`); `AppState.downloadSemanticModel()`, called only from `SemanticModelSection` and `SemanticSearchSharedViews` buttons |
| Neither service is used without the reader's key; Remove Key and Disconnect | `NARACatalogClient.fetchAPIKey()` throws `missingAPIKey`; `SourceExplorerView.load()` returns before any query when `hasAPIKey()` is false; `ConnectionsView` (`Remove Key`, `Disconnect`) |
| NARA: on opening Source Explorer or running a lookup, the note's terms and the key | `SourceExplorerView.load()` (run by `.task(id: loadIdentity)`), `MacSourceExplorerView`, `NARACatalogLookupView`; `NARACatalogClient.executeSearch` (`x-api-key`) |
| Zotero: citation details with tags and notes, never the text; account lookup on connect and on a device the key reached through iCloud Keychain | `ZoteroAPIClient.send(items:…)`, `resolveAccount(key:)`; `ZoteroAccountStore.resolveAccountIfNeeded()` (at launch and on foreground, only with a key and no user ID); `CollectionExportSheet` (`Over the Zotero web API — carries your tags & research notes.`, and "The Zotero formats render citations and notes — never body content") |
| About and the Research Guide open a built-in browser, as does the Quick Start on the Research tab of iPhone and iPad; other links the default browser; the built-in one keeps cookies | `Theme/InAppBrowserView.swift` (`WKWebView()` with the default, persistent website data store), which `AboutView`, `IndexingEducationView` and, under `#if os(iOS)`, `ResearchView` (`showQuickStart`, added by #1848 on 2026-11-03 and named in the policy since 2026-11-10) present; the Mac's Help item, `QuickStartHelpMenuItem`, calls `openURL`, the default browser; iOS manual §2.4 |
| The Quick Start, this policy and the Support page are on the app's own website, which Squarespace hosts; Squarespace counts page visits for the developer; the site sets no analytics cookies (added 2026-11-20, on the owner's word) | `AboutLinks.iosQuickStart`, `macQuickStart`, `privacyPolicy` and `support` (`Settings/AboutView.swift`) are `frusexplorer.app` addresses; the site answers `server: Squarespace`. The visit counts are Squarespace Analytics'; its help centre's page on the cookies Squarespace uses says that with non-essential cookies restricted each page view counts as a separate visit. **Not a code fact**: the last sentence holds only while the site's Cookies & Data Privacy ▸ Advanced Privacy Settings ▸ Non-essential cookies stays at Restrict Cookies. Read on 2026-11-20 before the change: a fresh visit set `crumb` (Squarespace's request-forgery cookie, which it lists as necessary) and the analytics cookies `ss_cvr` and `ss_cvt`, with `cookieSettings.isRestrictiveCookiePolicyEnabled` false; checked after it in a fresh visit's `document.cookie` |
| Erase Everything… and what it removes; settings kept | `settings.erase.warning.inventory.corrections` (`SettingsView.swift`); `DataRecoveryView` (`.eraseEverything`) |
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
build they were written for. A change to the onboarding's steps, the Research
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
| Version and build in About, as *Version 1.0 (1861)* | `AboutView.appVersion` (`"\(v) (\(b))"`) and `about.version`; decision 25 |
| The Sync Log path, Export…, and what it holds | `SettingsPaneModel` (System group: Connections, Data & Recovery, About); `DataRecoveryView` (`settings.dataRecovery.syncLog`); `SyncDiagnosticsView` |
| Requirements | `project.yml` (`deploymentTarget: "26.0"` for every target); both manuals §2.1 |
| Where the documents come from; offline after download; the Office publishes the series as open TEI | `VolumeManifestEntry.downloadUrl`; `Store-Listing-Draft.md` §2 |
| What TEI is, and that the app reads its marks to tell a heading from a footnote, or a person's name from the words around it (since the plain-language fold of 2026-11-20) | `FRUSCoreKit/TEI/FRUSDocumentParser.swift`, which builds the reader's AST from the TEI's elements: `head` for a heading, `note` for a footnote or source note, `persName` for a tagged person |
| Free keys, where they are entered, the NARA card's link | `ConnectionsView` (`A free key from the National Archives Catalog…`, `Get a free key from NARA`); iOS manual (Create a Zotero API key) |
| Natural-language search: experimental, 310 MB, on the device, where to download | `SemanticModelSection` (`settings.model.footer`, `settings.model.download.detail`, `Download Search Model`), mounted by both Volumes & Storage hubs, a pane of Settings' Library group (`SettingsPaneModel.group`) |
| The research database export: Mac only, its path, a checked copy, the reader's writing left out unless switched on; the guide | `DataExportSections` (`Export/ResearchDataExportView.swift`: the section under `#if os(macOS)`, `Export Research Database…`, `Include My Notes, Summaries, and Tags`, a `@State` that is `false` on every entry, an `NSSavePanel` named `frus-index.sqlite`), hosted by `DataRecoveryView` in Settings' System group (`SettingsPaneModel.group`); `ResearchDataExporter` (`PRAGMA quick_check` and each FTS table's `integrity-check` after the copy; a copy that fails is named on screen, `settings.export.database.integrity`, never reported as a plain success); `Docs/Agentic-Analysis-Guide.md` |
| Where the iCloud status is, and the recovery ladder | iOS manual §17 (Settings opens with the status); macOS manual §4.4 (the status bar's iCloud chip); both manuals' Data & Recovery ladder |
| Source code public under Apache 2.0 | `LICENSE`; `AboutLinks.frusExplorerRepo` |
