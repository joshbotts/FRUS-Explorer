// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - ModelContainer Factory

extension ModelContainer {

    /// Returns the ordered list of model types for the FRUS schema.
    ///
    /// A fresh `Schema` is constructed from this list each time `makeFRUSContainer`
    /// or `makeTestContainer` is called. Sharing a single `Schema` instance across
    /// a CloudKit config attempt and a local/test config can cause SwiftData to
    /// apply CloudKit validation to every subsequent container, so we never reuse
    /// a Schema that has been passed to a CloudKit `ModelConfiguration`.
    ///
    /// Version history:
    ///   1.0 — Session 04: initial implementation
    ///   1.1 — Session 130: `makeFRUSContainer()` returns `(container:, cloudKitEnabled:)` tuple;
    ///          CloudKit error logging promoted from #if DEBUG to always-on for diagnostics
    ///   1.2 — Session 2026-06-07: added `SearchHistoryEntry` (mirrors `ReadingHistoryEntry`
    ///          for executed search queries) — backs the new macOS "History" menu and
    ///          "Complete History" window
    ///   1.3 — Session 2026-06-07: `makeFRUSContainer()` return tuple gained `initError: NSError?`
    ///   1.4 — test processes get an EPHEMERAL in-memory store rather than the shared on-disk
    ///          one, so no test run can leave state behind for another to trip over
    ///          so callers can run the actual CloudKit init failure through
    ///          `FRUSExplorerApp.cloudKitDiagnostic(_:)` and surface the real domain/code/
    ///          description in the UI, instead of a hardcoded "check console" placeholder
    ///   1.4 — `PersonClusterOverride` (2026-06-17) and `SyncedPreferences` (2026-06-27)
    ///          added to the schema. Both are new CloudKit record types —
    ///          deploy the Development schema to Production before shipping (see note).
    ///   1.5 — Wave R-7: the list had grown to 18 while this block went on claiming 16, through
    ///          two additions (`CustomVolumeScope`, #258; `ProjectLeadEntry`,
    ///          #377 Phase 3). That drift is the reason for the gate: `CloudKitSchemaInventory`
    ///          holds a checked-in inventory of every mirrored identifier, and
    ///          `FRUSExplorerTests/CloudKitSchemaInventoryTests` fails the suite — with the
    ///          deploy checklist in the failure message — the moment this list changes. It also
    ///          pins the number above, so this sentence cannot go stale again. The member list
    ///          itself is unchanged; only its visibility (`private` → internal, so the test can
    ///          build a `Schema` from it) and these comments.
    ///   1.6 — Wave R-2a: `ExportHistoryEntry` added (contract D1 — the only record that a
    ///          collection was exported, and the Zotero Web-API push has a real external side
    ///          effect), adding one record type. `ResearchSession`/`SessionEvent`
    ///          were **retiring but still listed**: the migration had to be able to read them.
    ///   1.7 — Wave R-2b: `ResearchSession`/`SessionEvent` removed — two fewer mirrored types
    ///          (the count lives in `CloudKitSchemaInventory.recordTypeCount`, not here, for the
    ///          reason the stale-count test states) and 15 identifiers out of the inventory. `ResearchTrailMigration` and
    ///          `ResearchSessionAdmin` went with them; the trail is `ReadingHistoryEntry` /
    ///          `SearchHistoryEntry` / `ExportHistoryEntry` and sessions are derived from those.
    ///          **No Production deploy**: CloudKit's schema is append-only, so the two types stay
    ///          in Production unmirrored rather than being removed. See
    ///          `CloudKitSchemaInventory.deployedIdentifierCount` for what that does to the
    ///          baseline's meaning.
    ///   1.8 — Archive Visits Phase 2: `ArchiveVisitPlan` + `ArchiveVisitDocument` +
    ///          `ArchiveVisitTarget` — three new CloudKit record types (the persistent archival
    ///          research plan, child-model-per-target per the design's §2a conflict-grain
    ///          decision). Boards the reserved W-4+W-5 Production promotion; held in
    ///          `identifiersAwaitingDeploy` until then.
    ///   1.9 — W-4 (#279): `DocumentClassificationOverride` — one new CloudKit record type
    ///          (the user's reversible document-vs-editorial-note reclassifications). Boards
    ///          the same reserved promotion; held in `identifiersAwaitingDeploy` until then.
    ///   2.0 — R-5 P3b-2: `AnnotationReview` — one new CloudKit record type (the cross-device
    ///          review ledger). Opens the ninth promotion with `GeneratedSummary.sourceContentHash`.
    ///   2.1 — #1531: a Debug build opens stores of its own (``FRUSStoreConfiguration``), and
    ///          `makeFRUSContainer()` installs ``SyncEventMonitor`` before the CloudKit container
    ///          starts; a requested reset goes through `performRequestedReset`. The model list is
    ///          unchanged.
    ///   2.2 — L47: `CollectionTemplate` — one new CloudKit record type (a template the reader saves
    ///          with Save as Template…: step 1's seven settings under a name, decision 195). Boards
    ///          R11's one promotion with L43's and L48's fields; held in `identifiersAwaitingDeploy`
    ///          until then. That promotion ran on 2026-11-29, before build 1863, R8b's, was archived
    ///          (`CloudKitSchemaInventory` 2.4). The model list is unchanged.
    ///
    /// ## A note on schema migrations
    /// Every new `PersistentModel` type added to this list — most recently
    /// `SyncedPreferences` and `PersonClusterOverride`, and before them `SearchHistoryEntry`
    /// (1.2), `DocumentTagAssignment` (Session 130), and `DocumentHighlight` (Session 102) —
    /// introduces a *new CloudKit record type* that does
    /// not yet exist in the deployed CloudKit schema. Per the "CloudKit schema note" below,
    /// SwiftData/`NSPersistentCloudKitContainer` creates these record types lazily in the
    /// **Development** schema the first time a record of that type is pushed; they must then
    /// be promoted via CloudKit Dashboard → Schema → "Deploy Schema Changes to Production"
    /// before Production/TestFlight/App Store builds can sync them. Until that promotion
    /// happens, Production builds will see sync failures for the new record type — typically
    /// `serverRejectedRequest` (15), `incompatibleVersion` (18), or `invalidArguments` (12) —
    /// surfaced by `cloudKitDiagnostic(_:)` as e.g. "CKErrorDomain serverRejectedRequest: …".
    /// **Whenever you add a model type here, deploy the CloudKit schema before shipping.**
    ///
    /// ## The gate (Wave R-7)
    /// That instruction used to be a comment and nothing else, which is how #488 shipped: build 35
    /// added four CloudKit identifiers, the Production schema was never promoted, and every user's
    /// export failed. Editing this list now fails `CloudKitSchemaInventoryTests` until
    /// ``CloudKitSchemaInventory`` is updated, and the failure message carries the deploy
    /// checklist. Internal rather than `private` for exactly that reason — the test builds a
    /// `Schema` from this list and reads the mirrored identifiers back out of it, so the inventory
    /// is pinned against the real schema rather than against another hand-written list.
    static var frusModelTypes: [any PersistentModel.Type] {
        [
            Project.self,
            ResearchNote.self,
            GeneratedSummary.self,
            UserTag.self,
            Collection.self,
            CollectionEntry.self,
            ReadingHistoryEntry.self,
            SearchHistoryEntry.self,
            // Wave R-2a / contract D1 — NEW CloudKit record type (collection exports): deploy the
            // schema to Production before shipping, per the note above.
            ExportHistoryEntry.self,
            SummarizationPrompt.self,
            SavedSearch.self,
            DocumentHighlight.self,
            DocumentTagAssignment.self,
            PersonClusterOverride.self,
            SyncedPreferences.self,
            // #258 Phase 1 — NEW CloudKit record type: deploy the schema to Production
            // (CloudKit Dashboard -> Schema -> Deploy) before shipping, per the note above.
            CustomVolumeScope.self,
            // #377 Phase 3 — NEW CloudKit record type (project discovery leads): deploy the
            // schema to Production before shipping, per the note above.
            ProjectLeadEntry.self,
            // M-1 — NEW CloudKit record type (document-grain working corpora): deploy the
            // schema to Production before shipping, per the note above. The current count is
            // `CloudKitSchemaInventory.recordTypeCount`, which is derived and cannot drift —
            // restating it in prose is what `CodingStandards`' stale-count audit exists to catch.
            WorkingCorpus.self,
            // Archive Visits Phase 2 — THREE new CloudKit record types (the persistent archival
            // research plan: parent + seeded documents + per-target state overlay; see
            // Archive-Visit-Plan-Design §2/§2a). Boards the reserved W-4+W-5 promotion: deploy
            // the schema to Production before shipping, per the note above.
            ArchiveVisitPlan.self,
            ArchiveVisitDocument.self,
            ArchiveVisitTarget.self,
            // W-4 (#279) — NEW CloudKit record type (document-classification overrides).
            // Boards the same reserved W-4+W-5 promotion: deploy the schema to Production
            // before shipping, per the note above.
            DocumentClassificationOverride.self,
            // R-5 P3b-2 (design §8.2 Q-3/Q-6) — NEW CloudKit record type (the review ledger, so a
            // disposition made on one device reaches the others). Opens the NINTH promotion
            // together with `CD_GeneratedSummary.CD_sourceContentHash`: deploy the schema to
            // Production before shipping, per the note above.
            AnnotationReview.self,
            // L47 (decisions 164 and 195) — NEW CloudKit record type (a saved template: step 1's seven settings
            // under a name). Boards R11's one promotion with L43's and L48's fields: deploy the schema to
            // Production before shipping, per the note above.
            CollectionTemplate.self,
        ]
    }

    /// Creates the production `ModelContainer` backed by CloudKit private database.
    ///
    /// CloudKit container: `iCloud.bottsywattsy.FRUS-Explorer`
    /// All model types are synced. The container falls back to a local-only store
    /// if CloudKit is unavailable (e.g., user not signed in), logging a warning.
    ///
    /// When running under the XCTest host (detected via `XCTestConfigurationFilePath`)
    /// or the UI test app process (detected via `FRUS_UI_TEST_MODE = "1"`), CloudKit
    /// is skipped entirely. Without a CloudKit entitlement the background sync setup
    /// fires a SIGTRAP ~30 s after launch, crashing the host before tests can run.
    ///
    /// ## Return value
    /// Returns a named tuple so the caller can surface the CloudKit status in `AppState` and the
    /// status bar without re-querying the container. `cloudKitEnabled` is `false` whenever the
    /// container fell back to the local store. `initError` carries the actual `NSError` behind a
    /// fallback, and `storeDiagnostic` names the record-type difference between the store on disk
    /// and this build (see ``StoreSchemaDiagnostic``) — non-`nil` only on the fallback path, and
    /// only when there was a store to inspect.
    ///
    /// ## Calling convention
    /// Call once at app startup from `FRUSExplorerApp`. The resulting container
    /// is injected into the SwiftUI environment via `.modelContainer(_:)`.
    // MARK: - CloudKit schema note
    //
    // SwiftData's NSPersistentCloudKitContainer.initializeCloudKitSchema(options:) cannot
    // be called directly because SwiftData wraps the container and does not expose it in
    // any public API. The container's managed object model is generated internally and is
    // not accessible via Schema or ModelContainer public interfaces.
    //
    // Instead, CloudKit record types are created lazily when the first record of each
    // type is pushed. This means model types that have never had a record (e.g.
    // SavedSearch if no user has saved a search, DocumentHighlight if no one has
    // highlighted text) will be ABSENT from the CloudKit schema until that happens.
    //
    // To proactively populate the CloudKit schema with every type in `frusModelTypes`
    // (`CloudKitSchemaInventory.installedIdentifiers` is the maintained list; this comment
    // deliberately no longer restates the count, which is what went stale before):
    //   1. Run a Development build with a real iCloud account signed in.
    //   2. Save at least one search → creates SavedSearch schema entry.
    //   3. Highlight text in a document → creates DocumentHighlight schema entry.
    //   4. CloudKit Dashboard → Deploy Schema Changes to Production.
    //   5. Clear `CloudKitSchemaInventory.identifiersAwaitingDeploy` and re-run
    //      `CloudKitSchemaInventoryTests`, which prints the new baseline to paste in.
    //
    // See Planning/130-CloudKit-SchemaInit.md for full context.

    /// The on-disk locations of the two stores this build manages: the CloudKit-mirrored store and
    /// the local-only fallback, for the configuration this binary was compiled in.
    ///
    /// Derived from `ModelConfiguration.url` rather than assembled from a path, so the app and
    /// ``PendingStoreReset`` can never disagree with SwiftData about where a store lives — the
    /// class of bug that made the old reset a no-op. Order is significant only in that the first
    /// element is the mirrored store; both are cleared together by a reset.
    ///
    /// A Debug build's **Fix iCloud Sync** therefore clears only the Debug build's own stores
    /// (#1531) — never the shipped app's, which sit beside them in the same container.
    static var managedStoreURLs: [URL] { managedStoreURLs(for: .current) }

    /// The two store locations for one build configuration — ``managedStoreURLs`` for the running
    /// build, and the other configuration's for the test that pins the two apart.
    static func managedStoreURLs(for configuration: FRUSStoreConfiguration) -> [URL] {
        // Separate `Schema` instances: a Schema handed to a CloudKit configuration can carry
        // CloudKit validation state into any later container built from it (see `frusModelTypes`).
        // Neither of these configurations is used to build a container, but the rule is cheap to
        // keep and expensive to rediscover.
        let cloud = mirroredStoreConfiguration(configuration, schema: Schema(frusModelTypes),
                                               cloudKitDatabase: .none)
        let local = localStoreConfiguration(configuration, schema: Schema(frusModelTypes))
        return [cloud.url, local.url]
    }

    /// The configuration of the CloudKit-mirrored store, for every caller that needs one — the
    /// container and ``managedStoreURLs(for:)`` alike, so the two can never name different files.
    ///
    /// The release build keeps SwiftData's UNNAMED default configuration, so its file is still
    /// `default.store`, exactly where every shipped build has kept a reader's data. Only a Debug
    /// build is named (#1531, see ``FRUSStoreConfiguration``).
    static func mirroredStoreConfiguration(
        _ configuration: FRUSStoreConfiguration,
        schema: Schema,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase
    ) -> ModelConfiguration {
        if let name = configuration.mirroredStoreName {
            return ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: false,
                                      cloudKitDatabase: cloudKitDatabase)
        }
        return ModelConfiguration(schema: schema, isStoredInMemoryOnly: false,
                                  cloudKitDatabase: cloudKitDatabase)
    }

    /// The configuration of the local-only fallback store for one build configuration.
    static func localStoreConfiguration(_ configuration: FRUSStoreConfiguration,
                                        schema: Schema) -> ModelConfiguration {
        ModelConfiguration(configuration.localStoreName, schema: schema,
                           isStoredInMemoryOnly: false, cloudKitDatabase: .none)
    }

    /// Performs a Fix iCloud Sync reset requested for `configuration`, sends the reader to the welcome,
    /// and ends the remembered upload failure (``SyncExportFailureMemory``) when the reset removed every
    /// store file it found.
    ///
    /// The welcome is asked for here, and not as the reader confirms, since L174 (the owner's answer 792):
    /// this runs before `AppState` is made, which reads the welcome's flags, and only a reset that has been
    /// carried out brings it. One that was canceled leaves the reader where they were.
    ///
    /// The failure was about changes in the mirrored store that never reached iCloud. A clean reset
    /// has just discarded them, so nothing is left unsent, and forgetting the failure here is what
    /// keeps a "Sync Stopped" banner from surviving the repair that discarded its cause (#1531). A
    /// reset that could NOT remove a file has not shown that: the unsent changes may still be in the
    /// store it left, so the failure is kept, and the next successful upload ends it as usual.
    ///
    /// - Parameters:
    ///   - storeURLs: the stores to clear — ``managedStoreURLs`` for the running build.
    ///   - configuration: the build whose request is read and whose failure is forgotten.
    ///   - defaults: where they live, with the welcome's flags; injectable for tests.
    ///   - fileManager: injectable for tests.
    /// - Returns: what the reset did, or `nil` when none was requested.
    @discardableResult
    static func performRequestedReset(
        storeURLs: [URL],
        configuration: FRUSStoreConfiguration = .current,
        defaults: UserDefaults = .standard,
        fileManager: FileManager = .default
    ) -> PendingStoreReset.Outcome? {
        guard let outcome = PendingStoreReset.performIfRequested(
            storeURLs: storeURLs, fileManager: fileManager, defaults: defaults,
            configuration: configuration) else { return nil }
        AppState.returnToWelcome(in: defaults)
        if outcome.isClean {
            SyncExportFailureMemory.forget(defaults: defaults, configuration: configuration)
        }
        return outcome
    }

    /// Builds the app's container — see the "Return value" and "Calling convention" notes above.
    ///
    /// `@MainActor` because it installs ``SyncEventMonitor`` on the CloudKit path, immediately
    /// before the container starts (#1531); its one caller, `FRUSExplorerApp`'s stored property,
    /// is main-actor isolated already.
    @MainActor
    static func makeFRUSContainer() -> (container: ModelContainer, cloudKitEnabled: Bool,
                                       initError: NSError?, storeDiagnostic: StoreSchemaDiagnostic?) {
        // Skip CloudKit when running under the unit-test host (XCTestConfigurationFilePath)
        // or the UI-test app process (FRUS_UI_TEST_MODE injected via launchEnvironment).
        // Without this, CloudKit's background sync fires a SIGTRAP ~30 s after launch
        // when the entitlement is absent, crashing the host before tests can run.
        let isTestHost = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || ProcessInfo.processInfo.environment["FRUS_UI_TEST_MODE"] == "1"
        guard !isTestHost else {
            let reason = ProcessInfo.processInfo.environment["FRUS_UI_TEST_MODE"] == "1"
                ? "UI test mode" : "XCTest host"
            print("[SwiftData] \(reason) detected — using an in-memory store (no CloudKit)")
            return (makeEphemeralContainer(), false, nil, nil)
        }

        // A reset requested from Settings ▸ Data & Recovery ▸ Fix iCloud Sync. This is the only
        // point in the process where no store is open, which is why the button defers to here
        // rather than deleting the files under a live connection. Deliberately AFTER the test-host
        // guard: a test process must never consume the owner's pending reset.
        if let outcome = performRequestedReset(storeURLs: managedStoreURLs) {
            print("[SwiftData] Fix iCloud Sync: removed \(outcome.removed.count) file(s) — \(outcome.removed.joined(separator: ", "))")
            if !outcome.isClean {
                print("[SwiftData] ⚠️  Fix iCloud Sync could not remove: \(outcome.failed.joined(separator: ", ")) — the remembered upload failure is kept")
            }
        }

        #if FRUS_MAC_CHECK
        // The isolated Mac check copy (`tools/mac-check-copy/`) ONLY: a local-only store, never
        // CloudKit. That copy is ad-hoc signed under its own bundle id with no iCloud entitlement,
        // and CloudKit's setup traps at launch without one. Only the tool's `build.sh` defines the
        // condition, on its xcodebuild command line, and nothing that ships compiles this branch:
        // `CodingStandardsAuditTests.macCheckStoreSwitchNeverShips` fails if project.yml, the
        // Xcode project or a script in Scripts/ names it. (Building it warns at one site that the
        // CloudKit attempt below will never be executed; in this build it never is.)
        print("[SwiftData] Mac check copy (FRUS_MAC_CHECK) — local-only store, no CloudKit")
        return (makeLocalContainer(), false, nil, nil)
        #endif

        // Use a fresh schema for the CloudKit attempt.
        let cloudSchema = Schema(frusModelTypes)
        let cloudConfig = mirroredStoreConfiguration(
            .current,
            schema: cloudSchema,
            cloudKitDatabase: .private("iCloud.bottsywattsy.FRUS-Explorer")
        )
        // #1531: listen BEFORE the container starts. Its mirroring delegate begins setup, import
        // and export the moment the container exists, and in #1531 the export failed 1.3 s into the
        // process — long before the old observer, installed in `bootDownloadManager`, existed. That
        // launch recorded nothing, the status stayed idle, and no banner showed while sync was
        // stopped in both directions. The monitor records every event from here on and holds them
        // until `AppState` attaches.
        SyncEventMonitor.shared.install()
        do {
            let container = try ModelContainer(for: cloudSchema, configurations: [cloudConfig])
            print("[SwiftData] ModelContainer created — CloudKit sync ENABLED")
            // Wave R-7: the startup line the build-28 plan specified and #488 needed. Only on
            // this path — a local-only or test-host container never talks to CloudKit, so its
            // deploy state is not a fact about anything. Costs one `isEmpty` on an array literal.
            CloudKitSchemaInventory.logDeployStateIfNeeded()
            return (container, true, nil, nil)
        } catch {
            // CloudKit unavailable: log the full error so developers/testers can diagnose
            // the exact failure reason (schema migration, entitlement, sign-in, etc.).
            // This is intentionally NOT gated on #if DEBUG because sync failures are
            // critical operational events that must be visible in all build configurations.
            //
            // The NSError is also returned (not just logged) so the caller can run it
            // through `FRUSExplorerApp.cloudKitDiagnostic(_:)` and surface the actual
            // domain/code/description in the UI — `AppState.cloudKitInitError` previously
            // held a hardcoded "check console for details" placeholder, which left users
            // and testers with literally no way to self-diagnose an init failure (e.g. a
            // CloudKit schema migration that hasn't been deployed to Production yet) from
            // the running app; the only record was this console line.
            let nsError = error as NSError
            print("[SwiftData] ⚠️  CloudKit container FAILED — falling back to local-only store")
            print("[SwiftData] ⚠️  Error: \(nsError)")
            print("[SwiftData] ⚠️  localizedDescription: \(nsError.localizedDescription)")
            print("[SwiftData] ⚠️  Data changes will NOT sync across devices until this is resolved.")
            // Name the record-type difference between the store on disk and this build, at the
            // moment of failure. Diagnosing this by hand took a sqlite3 session against
            // Z_METADATA; the comparison is two sets and a subtraction, so the app does it. Safe
            // here specifically because the failure means nothing holds the file open.
            let diagnostic = StoreSchemaDiagnostic.diagnose(
                storeURL: cloudConfig.url,
                modelEntityNames: cloudSchema.entities.map(\.name)
            )
            if let diagnostic {
                print("[SwiftData] ⚠️  \(diagnostic.summary)")
            }
            return (makeLocalContainer(), false, nsError, diagnostic)
        }
    }

    /// Creates an ephemeral in-memory container for unit tests.
    ///
    /// Each call returns a fresh container with an independent Schema instance.
    /// Using a fresh Schema ensures that any CloudKit-validation state from a prior
    /// container attempt does not affect this container. CloudKit sync is disabled.
    static func makeTestContainer() throws -> ModelContainer {
        let schema = Schema(frusModelTypes)
        // `.none` is explicit: the default `.automatic` adopts the test host app's
        // iCloud entitlement and spins up real CloudKit sync machinery for the
        // in-memory container (visible as CKNotificationListener registrations and
        // no-account recovery errors in the simulator log).
        let config = ModelConfiguration(
            schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [config])
    }

    /// A store that exists only for the lifetime of a test process.
    ///
    /// ## Why this is not the on-disk local store
    /// It was, and that made every test run share one mutable database with every other test
    /// run, forever. There is no reset between runs, none between suites, and none between
    /// the unit-test host and the UI-test app process.
    ///
    /// The failure that exposed it is worth recording, because nothing about it pointed here.
    /// A UI test's fixture helper created a project each time it ran, with no idempotence
    /// guard. Seven accumulated over one afternoon. Each project row renders a three-line
    /// detail, so at seven rows an unrelated suite's "New Project…" row was pushed below the
    /// fold of a lazy `List` — not merely off-screen but never materialised — and that suite
    /// began failing with "Could not find the 'New Project…' row". A fixture in one file
    /// broke an assertion in another through a database neither of them mentions.
    ///
    /// Idempotent fixtures (fixed in #554) stop that particular leak. This stops the class:
    /// no file, so nothing can accumulate, and every launch starts from the same empty state.
    ///
    /// ## Safe because nothing needs to outlive a launch
    /// No UI test depends on SwiftData surviving a process boundary. Two `UIObstructionTests`
    /// scenarios terminate and relaunch, but only to change launch arguments (a content size, and
    /// onboarding); neither reads data from the first launch. In-memory data persists for the whole
    /// process, which is all any test uses.
    ///
    /// Unit tests are unaffected either way: they build their own in-memory containers and
    /// never call ``makeFRUSContainer()``. They reach this path only as the app-hosted test
    /// runner's incidental app launch, which likewise wants a clean slate.
    ///
    /// Version history:
    ///   1.0 — after a leaked fixture in one UI suite broke an assertion in another
    private static func makeEphemeralContainer() -> ModelContainer {
        do {
            let schema = Schema(frusModelTypes)
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                            cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // The schema itself is broken, which fails every path. Falling back to the local
            // store keeps the app launchable so the real failure is visible in the test
            // output rather than masked by a crash at init.
            print("[SwiftData] In-memory test store failed (\(error)); falling back to the local store")
            return makeLocalContainer()
        }
    }

    /// Creates the persistent local-only (non-CloudKit) store.
    ///
    /// A FALLBACK, not a test path: used when CloudKit init fails, and when the ephemeral store above
    /// cannot be built. Under the XCTest host and `FRUS_UI_TEST_MODE` the primary container is
    /// ``makeEphemeralContainer()`` (#555). The doc that said otherwise was this function's, orphaned
    /// onto the ephemeral store when #555 inserted it above — which is how two readers of #1273 came to
    /// believe UI-test data persists between runs.
    private static func makeLocalContainer() -> ModelContainer {
        do {
            let localSchema = Schema(frusModelTypes)
            let localConfig = localStoreConfiguration(.current, schema: localSchema)
            let container = try ModelContainer(for: localSchema, configurations: [localConfig])
            #if DEBUG
            print("[SwiftData] ModelContainer created with local store")
            #endif
            return container
        } catch {
            // Schema is fundamentally broken — use in-memory so the app can at least start.
            // Data won't persist across launches; this path should not occur in production.
            #if DEBUG
            print("[SwiftData] Local store failed (\(error)); using in-memory store")
            #endif
            let memSchema = Schema(frusModelTypes)
            // `.none` explicitly: the default `.automatic` would adopt the app's iCloud
            // entitlement and attach a mirroring delegate to a store that exists only because
            // the real one failed to open. This branch has never been observed to run.
            let memConfig = ModelConfiguration(
                schema: memSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return try! ModelContainer(for: memSchema, configurations: [memConfig])
        }
    }
}

// MARK: - FRUSStoreConfiguration (#1531)

/// Which SwiftData stores a build opens: the shipped app's, or a Debug build's own.
///
/// ## Why a Debug build may not share the shipped app's store
/// A Debug build is signed for CloudKit's **Development** environment, a TestFlight or App Store
/// build for **Production**, and until #1531 both opened the same `default.store` — same bundle
/// id, same container, same file. That file holds the mirroring delegate's change token, which
/// belongs to ONE environment. On 2026-09-27 a Debug Mac build synced the store against
/// Development; the shipped app's next launch found its Production token "expired", reset, and
/// re-uploaded the whole store — and that full upload reached the summary field Production had
/// never been taught, which stopped sync on that Mac for every launch after.
///
/// So a Debug build keeps its own pair of files. Nothing a Development session does can touch the
/// Production token again, and a Debug **Fix iCloud Sync** clears only the Debug files
/// (``ModelContainer/managedStoreURLs``).
///
/// ## Why the bundle id stays
/// The plan of record's choice (2026-09-28, lane SYNC): a separate store FILE rather than a
/// separate bundle id. The id is shared with entitlements, the iCloud container, Keychain items and
/// every preference, and a second id would split all of those to fix one file.
///
/// ## What it costs
/// The first launch of a Debug build after this change opens an empty store and downloads the
/// Development data once. The search index (`frus.db`), the volumes and `UserDefaults` are still
/// shared. The first two are not CloudKit state, and the index's per-document note and summary
/// text is rewritten from whichever store last reconciled it (see `ResearchNote.reconcileNoteText`).
/// `UserDefaults` is not CloudKit state either, but some of it describes a store, and a build must
/// not act on the other build's: the remembered upload failure (``SyncExportFailureMemory``) and
/// the Fix iCloud Sync request (``PendingStoreReset/requestKey(for:)``) are kept per configuration,
/// and `activeProjectId` — one key, which UI tests pin by that name — is never reconciled against a
/// Debug store (`ProjectAdminService.clearActiveProjectIfDeleted`), since the shipped app's active
/// project is usually not in it.
///
/// ## What it cannot see
/// The switch is the compile-time `DEBUG` flag, so it follows the build CONFIGURATION, not the
/// CloudKit environment a binary is signed for. An AppStore-configuration build run straight from
/// Xcode, never archived, is development-signed and talks to Development while using the release
/// files. The flag was chosen because it cannot misfire on an archived build: a runtime reading of
/// the signature that misread a TestFlight build would open an empty store in front of a reader.
///
/// Version history:
///   1.0 — #1531: Debug builds open `FRUSExplorerDebug.store` and `FRUSExplorerLocalDebug.store`
enum FRUSStoreConfiguration: String, Sendable, CaseIterable {
    /// AppStore and DirectDistribution: the stores every shipped build has used.
    case release
    /// The Debug configuration: stores of its own.
    case debug

    /// The configuration this binary was compiled in.
    static var current: FRUSStoreConfiguration {
        #if DEBUG
        return .debug
        #else
        return .release
        #endif
    }

    /// The CloudKit-mirrored store's configuration name, or `nil` for SwiftData's unnamed default,
    /// whose file is `default.store`.
    var mirroredStoreName: String? {
        switch self {
        case .release: return nil
        case .debug: return "FRUSExplorerDebug"
        }
    }

    /// The local-only fallback store's configuration name.
    var localStoreName: String {
        switch self {
        case .release: return "FRUSExplorerLocal"
        case .debug: return "FRUSExplorerLocalDebug"
        }
    }

    /// What a Sync Log row records as the build configuration. "Release" covers both shipping
    /// configurations, AppStore and DirectDistribution, which this flag cannot tell apart.
    var logLabel: String {
        switch self {
        case .release: return "Release"
        case .debug: return "Debug"
        }
    }
}
