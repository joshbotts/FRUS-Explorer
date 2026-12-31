// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - SemanticStorageSection

/// The storage hubs' semantic-vectors section (#900).
///
/// ## One view, both hubs, on purpose
/// `VolumesStorageHubView` (iOS, ~1,850 lines) and `MacVolumesStorageHub` (~1,960) are
/// hand-maintained twins: their section order, copy and behaviour match because someone keeps them
/// matching, not because anything enforces it. Adding this to each separately would put four
/// numbers and six sentences in two places, and the repo has a recorded defect from exactly that
/// shape — a Settings toggle that shipped on one platform and was invisible on the other for
/// months. So both hubs mount **this**, and there is nothing to keep in step.
///
/// ## What it may claim
/// Two of the report's figures are authoritative (what is on disk, what is published) and two are
/// structurally partial (failures this session, refusals for volumes something has asked about).
/// `SemanticStorageReport` carries that distinction and the sentence that discloses it; this view
/// renders it and does not re-word it.
///
/// Version history:
///   1.0 — #900
///   1.1 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.2 — L173 (the owner's answer 761): the count follows a match file that lands or goes while the page is open, and
///      the hero's size and bar follow the count
///   1.3 — 2026-12-30 (row L210): a spinner until the launch has loaded what says which match files there are, where it said
///      that this version of the app can't match documents by subject
struct SemanticStorageSection: View {

    @Environment(AppState.self) private var appState

    /// The current figures. Reloaded on appearance, after any action that changes them, and after a match file lands or
    /// goes (L173).
    @State private var report: SemanticStorageReport = .unavailable
    /// Whether ``report`` was counted once the launch had loaded the app's files, so that an empty one means what it says.
    @State private var isCounted = false
    /// Set while a destructive action runs, so the buttons cannot be pressed twice.
    @State private var busy = false
    /// Shards this device could fetch right now — published, missing, and for a volume it holds.
    @State private var awaiting: [String] = []
    /// The off switch (#926). Device-local, like the cellular-downloads twin beside it.
    @AppStorage(SettingsKeys.autoDownloadSemanticShards)
    private var autoDownload: Bool = true
    /// Bumped to re-run the loader after an action.
    @State private var reloadToken = 0
    /// Volumes with a shard the reader does not have, counting the WHOLE corpus rather than only
    /// downloaded volumes (W-19 row L-6). Kept separate from `awaiting` so #926's default count is
    /// untouched: this number is only ever read by the button that states its own size.
    @State private var awaitingCorpusWide: [String] = []
    /// Runs ``reload()`` once at a time: a run of downloads brings files faster than it counts them (L173).
    @State private var measurement = OneMeasurementAtATime()

    var body: some View {
        Section {
            if report.isAvailable {
                summaryRow
                if let progress = appState.semanticShardDownload {
                    downloadProgressRow(progress)
                } else if !awaiting.isEmpty {
                    downloadButton
                }
                if appState.semanticShardDownload == nil, !awaitingCorpusWide.isEmpty {
                    corpusWideDownloadButton
                }
                autoDownloadToggle
                problemsRow
                if !report.failures.isEmpty, appState.semanticShardDownload == nil { retryButton }
                if report.volumesOnDisk > 0 { removeButton }
            } else if isCounted {
                unavailableRow
            } else {
                HStack { ProgressView(); Spacer() }
            }
        } header: {
            Text(String(localized: "settings.vectors.header", defaultValue: "Match Files"))
        } footer: {
            // Says WHERE the benefit appears and WHAT ITS STANDING IS. "Experimental" is not
            // hedging, and it matters MORE since 2026-09-10, not less: the axis was raised from
            // weight 0 to 0.5 by owner decision, so it now contributes to a document's aggregate
            // score for every reader instead of none, while its early-era quality remains a
            // declared unknown rather than a measured pass. A reader deciding whether to spend
            // 162 MB deserves to know they are funding an experiment — and one that is now on.
            // **Plain-language pass, build 42.** The v2 wording opened on "Vectors let the app…",
            // which asks the reader to know what a vector is before the sentence will parse. It
            // now opens on what the reader gets and names the file second. The hedges are kept
            // word for word: the early-era quality is a declared unknown, so "experimental" and
            // "not yet established" are findings rather than throat-clearing. (The clause that read
            // "this ships at weight 0" went with the 2026-09-10 default change; the hedges it sat
            // beside did not, because nothing about the evidence moved.)
            Text(String(
                localized: "settings.vectors.footer.v4",
                defaultValue: "The app can find documents on the same subject even when they use none of the same words. Each volume needs a small extra file for this, its match file, which downloads with the volume and is removed with it (unless you disabled this). Meaning searches need these files, and so do the semantic matches in Related Documents. The feature is experimental, and how well it works on nineteenth-century material is not yet established."))
        }
        .task(id: reloadToken) { await measurement.ask(atOnce: true, reload) }
        .onChange(of: isLoading) { Task { await measurement.ask(atOnce: true, reload) } }
        // L173: a volume's match file lands after its text, and a removed volume takes its file with it, while the page
        // is open. Each left the count as it was until the page was opened again.
        .onChange(of: appState.semanticShardsGeneration) {
            Task { await measurement.ask(atOnce: false, reload) }
        }
    }

    // MARK: - Rows

    /// How much is here, against how much there is.
    ///
    /// Both halves of the ratio are authoritative: the numerator is a directory listing and the
    /// denominator is the bundled manifest, so neither is an estimate.
    private var summaryRow: some View {
        SettingsNavRow(
            label: String(localized: "settings.vectors.downloaded.label",
                          defaultValue: "Downloaded"),
            systemImage: SemanticGlyph.feature,
            detail: String(
                format: String(localized: "settings.vectors.downloaded.detail %@ %@",
                               defaultValue: "%@ of %@ on this device."),
                Self.bytes(report.bytesOnDisk), Self.bytes(report.bytesPublished)),
            value: String(
                format: String(localized: "settings.vectors.downloaded.value %lld %lld",
                               defaultValue: "%lld of %lld"),
                Int64(report.volumesOnDisk), Int64(report.volumesPublished))
        )
    }

    // MARK: - Why there is no PER-FILE progress, but there is per-shard progress
    //
    // #900 asked to "report download progress"; #925 shipped none, and this adds a count. Both are
    // the same rule applied at two granularities, so neither contradicts the other:
    //
    // * **Within one shard there is nothing to read.** The transfer is a one-shot
    //   `URLSession.download(from:)` with no progress callback — passing a delegate to
    //   `download(from:delegate:)` compiles and delivers zero callbacks, so a bar would sit at 0%.
    //   The file is ~294 KB and lands in about 0.1 s; a bar would be a flash even if it worked.
    // * **Across many shards the completed COUNT is observable and worth showing.** A manual
    //   download of 340 volumes is a minutes-long action, and "downloading 12 of 340" is a true
    //   sentence the app can produce. That is `AppState.SemanticShardDownloadProgress`.
    //
    // What is still not shown is an in-flight row for the AUTOMATIC path: that fetch is one file,
    // fired from a background task, and a one-shot read of its state is stale before it renders —
    // measured in #925, which wrote such a row and deleted it rather than ship one that sticks.

    /// The off switch, and the only place the reader learns these downloads happen at all.
    ///
    /// Default ON, matching what the app has always done: a switch whose *introduction* changed
    /// behaviour for people who never touched it would be a worse trade than the request it saves.
    private var autoDownloadToggle: some View {
        Toggle(isOn: $autoDownload) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "settings.vectors.auto.label",
                            defaultValue: "Download With Volumes"))
                // **Value, then price, then where it shows up.** The first draft of this line stated
                // only the cost — "Adds about 287 KB per volume" — so the one control that decides
                // whether to spend the bytes said nothing about what they buy, while the section
                // footer explaining that sat *below every row* in the Form. The reader was being
                // asked to price something the screen described afterwards.
                Text(String(
                    format: String(localized: "settings.vectors.auto.detail.v3 %@",
                                   defaultValue: "Lets Meaning searches and Related Documents find documents on the same subject, even when they use none of the same words. About %@ per volume."),
                    Self.bytes(report.perVolumeEstimate)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // "a volume you look at semantically fetches its own" asked the reader to picture looking
        // at a volume semantically. Says the same thing as a sequence of plain events instead.
        // .v3: .v2 promised that with the switch OFF, opening Related Documents still fetched the
        // volume's file. #1265 (2026-09-10) made the switch govern that path too — see
        // `AppState.SemanticShardFetchReason.readerAskedForSemantics` — so with it off the app
        // fetches nothing on its own, for Related or for a search by meaning.
        .accessibilityHint(String(
            localized: "settings.vectors.auto.a11y.v3",
            defaultValue: "When this is off, the app downloads none of these files on its own — not with a volume, and not when you open Related Documents or search by meaning. You can still download them all with Download Match Files for Every Volume, above."))
    }

    /// Fetches every shard this device is missing for the volumes it holds.
    private var downloadButton: some View {
        Button {
            Task {
                await appState.downloadAllSemanticShards()
                reloadToken += 1
            }
        } label: {
            SettingsNavRow(
                label: String(localized: "settings.vectors.download.label",
                              defaultValue: "Download Missing Match Files"),
                systemImage: "arrow.down.circle",
                detail: Self.downloadDetail(
                    missing: awaiting.count,
                    estimate: Self.bytes(awaiting.count * report.perVolumeEstimate))
            )
        }
        .buttonStyle(.plain)
        .disabled(busy || !appState.isOnline)
    }

    /// The download row's detail line, which **names the switch when the switch is the cause**.
    ///
    /// Since 2026-09-10 `automaticSemanticShardDownloads` governs the lazy path too, so a reader who
    /// turned it off no longer gets shards as they read — which is the right answer to a 31 MB
    /// burst per Related-panel open (the measurement is on `SemanticShardFetchReason`), and it is
    /// also the case the old exemption existed to prevent: the semantic axis needs the anchor's own
    /// shard to build a query vector, so with the switch off and no shard it scores nothing.
    ///
    /// That silence has to be explainable somewhere the remedy also is, and this is that place. The
    /// count alone would not do it: "97 volumes are missing this file" states the symptom, and a
    /// reader who set the switch months ago has no reason to connect the two.
    ///
    /// - Parameters:
    ///   - missing: Volumes on this device with no shard.
    ///   - estimate: The formatted download size.
    /// - Returns: The detail sentence.
    private static func downloadDetail(missing: Int, estimate: String) -> String {
        let base = CountCopy.phrase(missing,
                                    one: String(localized: "settings.vectors.download.detail.v3.one",
                                                defaultValue: "Meaning searches leave out %1$@ volume on this device until its match file downloads. About %2$@."),
                                    many: String(localized: "settings.vectors.download.detail.v3.many",
                                                 defaultValue: "Meaning searches leave out %1$@ volumes on this device until their match files download. About %2$@ in all."),
                                    then: [estimate])
        guard !AppState.automaticSemanticShardDownloads else { return base }
        return base + " " + String(
            localized: "settings.vectors.download.detail.switchOff",
            defaultValue: "Download With Volumes is off, so the app won’t download match files on its own.")
    }

    /// Fetches every remaining shard, including for volumes whose text is not on this device.
    ///
    /// Tier-2 shards exist only where the library reaches, so an outside agent working the vectors
    /// gets exact int8 rerank for downloaded volumes and Tier-1 Hamming everywhere else. This makes
    /// the whole corpus rerankable in one action.
    ///
    /// **It does not relitigate #926.** That refusal was about a *count shown by default* — a
    /// corpus-wide missing figure would tell a twelve-volume library it was missing 544, which is a
    /// fact about the corpus dressed as a fact about them. Everything automatic, and the count in
    /// the row above, are exactly as shipped. This is the manual path, where #926's own design
    /// already treats pressing a button as the consent the switch withholds — so the one obligation
    /// is that the button names its cost *before* it is pressed, which the detail line does.
    private var corpusWideDownloadButton: some View {
        Button {
            busy = true
            Task {
                await appState.downloadAllSemanticShards(scope: .entireCorpus)
                busy = false
                reloadToken += 1
            }
        } label: {
            SettingsNavRow(
                label: String(localized: "settings.vectors.downloadAll.label",
                              defaultValue: "Download Match Files for Every Volume"),
                systemImage: "square.and.arrow.down.on.square",
                detail: CountCopy.phrase(awaitingCorpusWide.count,
                                         one: String(localized: "settings.vectors.downloadAll.detail.one",
                                                     defaultValue: "Still to download: %1$@ match file, about %2$@. With it here, a Meaning search covers the whole series, including volumes you haven’t downloaded."),
                                         many: String(localized: "settings.vectors.downloadAll.detail.many",
                                                      defaultValue: "Still to download: %1$@ match files, about %2$@. With all of them here, a Meaning search covers the whole series, including volumes you haven’t downloaded."),
                                         then: [Self.bytes(awaitingCorpusWide.count * report.perVolumeEstimate)])
            )
        }
        .buttonStyle(.plain)
        .disabled(busy || !appState.isOnline)
    }

    /// A COUNT, not a byte bar.
    ///
    /// One shard is a single `URLSession.download(from:)` with no progress callback, so
    /// bytes-within-a-file are not observable — but across many files the completed count is, and it
    /// is what a reader wants from a bulk action anyway. #925 refused to show a per-file bar for
    /// exactly this reason; this is the same rule reaching the opposite, honest answer at a
    /// different granularity.
    private func downloadProgressRow(_ progress: AppState.SemanticShardDownloadProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: progress.fraction) {
                Text(String(
                    format: String(localized: "settings.vectors.download.progress %lld %lld",
                                   defaultValue: "Downloading %lld of %lld"),
                    Int64(progress.completed), Int64(progress.total)))
            }
            if progress.failed > 0 {
                Text(SemanticStorageReport.failedSoFar(progress.failed))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(String(localized: "settings.vectors.download.cancel", defaultValue: "Stop")) {
                appState.cancelSemanticShardDownload()
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
        }
    }

    /// What has gone wrong that the app has actually noticed.
    ///
    /// The words come from `SemanticStorageReport` rather than being written here, because they
    /// carry a disclosure — the scan behind them is partial — that must not be re-worded into a
    /// clean bill of health by either platform. Under it, each reason files have, with how many volumes
    /// it covers (L174).
    private var problemsRow: some View {
        SettingsStatusRow(
            label: String(localized: "settings.vectors.problems.label", defaultValue: "Problems"),
            detail: report.problemsDetail,
            state: report.problemVolumeIDs.isEmpty ? .ok : .warning
        )
    }

    /// Downloads again what failed this session, with the progress and the Stop of the two buttons above
    /// (`AppState.retrySemanticShardFetches()`; L174, the owner's answer 802). Offline it can't, so it's dimmed.
    private var retryButton: some View {
        Button {
            Task {
                busy = true
                await appState.retrySemanticShardFetches()
                reloadToken += 1
                busy = false
            }
        } label: {
            SettingsNavRow(
                label: String(localized: "settings.vectors.retry.label",
                              defaultValue: "Try Failed Downloads Again"),
                systemImage: "arrow.clockwise",
                detail: String(localized: "settings.vectors.retry.detail.v2",
                               defaultValue: "Worth using if you were offline when they failed.")
            )
        }
        .buttonStyle(.plain)
        .disabled(busy || !appState.isOnline)
    }

    /// Removes every shard on disk.
    ///
    /// Non-destructive to the library: the volumes and their index are untouched. Meaning searches and semantic matches
    /// stop until the files are back, since `SemanticQuerySearcher` drops every candidate whose volume has none, and the
    /// detail line says both. (It said here that they went on with the bundled tier alone, until L174.)
    private var removeButton: some View {
        Button(role: .destructive) {
            Task {
                busy = true
                await appState.semanticShardStore?.removeAllShards()
                reloadToken += 1
                busy = false
            }
        } label: {
            SettingsNavRow(
                label: String(localized: "settings.vectors.remove.label",
                              defaultValue: "Remove Downloaded Match Files"),
                systemImage: "trash",
                detail: String(
                    format: String(localized: "settings.vectors.remove.detail.v2 %@",
                                   defaultValue: "Frees %@. Your volumes, notes, and keyword searches stay exactly as they are. Related Documents keeps working, but semantic matches and Meaning searches are unavailable until the match files download again."),
                    Self.bytes(report.bytesOnDisk))
            )
            .foregroundStyle(.red)
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    /// Shown when the semantic stack never booted.
    ///
    /// Distinct from "nothing downloaded", which is a library state. This is a build state: the
    /// bundled artifacts are missing or pinned to a different generation, so the store cannot exist
    /// at all. Saying "0 of 553" here would invite a reader to go looking for a download that
    /// cannot happen.
    private var unavailableRow: some View {
        SettingsStatusRow(
            label: String(localized: "settings.vectors.unavailable.label",
                          defaultValue: "Not available"),
            detail: String(localized: "settings.vectors.unavailable.detail.v2",
                           defaultValue: "This version of the app can’t match documents by subject, so Meaning searches and the semantic matches in Related Documents aren’t available. Nothing is wrong with your library."),
            state: .warning
        )
    }

    // MARK: - Loading

    /// Whether the launch hasn't loaded yet what says which match files there are, or that this version has none.
    private var isLoading: Bool { appState.semanticShardStore == nil && !appState.hasLoadedSemanticFiles }

    private func reload() async {
        // Asked first: a store that arrives while this counts is counted again.
        let isLoading = isLoading
        report = await appState.semanticStorageReport()
        isCounted = !isLoading
        awaiting = await appState.semanticShardsAwaitingDownload()
        awaitingCorpusWide = await appState.semanticShardsAwaitingDownload(scope: .entireCorpus)
        if report.isAvailable { appState.downloadedVolumes.noteVectorBytes(report.bytesOnDisk) }
    }

    /// Human byte sizes, one formatter for every figure in this section.
    private static func bytes(_ count: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }
}
