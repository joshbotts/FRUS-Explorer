// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AnalyticsProvenance + the app

/// The methods statement as the app renders it: for its own host.
///
/// `AnalyticsProvenance` moved into FRUSCoreKit (`FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift`)
/// for FRUS Explorer Light, which stamps the same method block on its exports. What the renderings read
/// from the app is passed in there, and passed here: the bundle's short version string for the credit
/// line, and the reader's locale, calendar and time zone for the export date and the volume count. Every
/// call site keeps the names it used, as `QueryMethodAppendix+App.swift` keeps the appendix's.
///
/// Version history:
///   1.0 — 2026-11-11 (FRUS Explorer Light, S24a): initial implementation, when the methods statement
///          moved into the kit
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): `AppState.catalogedVolumeIds` and
///          `AppState.indexedVolumes`, the device's volumes set against the catalog, which the analytics
///          builders take so an export says when its counts cover the whole series
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): `AppState.seriesListing` and
///          `AppState.seriesCatalog`, the live listing's published volumes and when FRUS Explorer read them, so
///          an export claims the whole series only with the day it checked online
///   1.3 — 2026-12-29 (row L205): the catalogue has the volumes published since this version was made, and a file that waits for
///          its day isn't a published volume
extension AnalyticsProvenance.Host {

    /// The app's host: its bundle's short version string and the reader's locale, calendar and time
    /// zone, read each time a statement is rendered, as the renderings read them before they moved.
    static var app: AnalyticsProvenance.Host {
        AnalyticsProvenance.Host(
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
    }
}

extension AnalyticsProvenance {

    /// The app's marketing version, or `"—"` when unavailable.
    static var appVersion: String { Host.app.appVersion ?? "—" }

    /// `FRUS Explorer 1.2` — the wordmark + version used on the figure and in the preamble.
    static var appCredit: String { appCredit(for: .app) }

    /// The corpus statement, its volume count grouped for the reader's locale.
    var corpusCaveat: String { corpusCaveat(for: .app) }

    /// The export timestamp, in the reader's locale, calendar and time zone.
    var formattedDate: String { formattedDate(for: .app) }

    /// The two lines baked onto an exported figure, for the app's host.
    var captionLines: [String] { captionLines(for: .app) }

    /// Every caveat the CSV method block states, for the app's host.
    var allCaveats: [String] { allCaveats(for: .app) }

    /// The caveats printed on an exported figure, for the app's host.
    var plateCaveatLines: [String] { plateCaveatLines(for: .app) }

    /// Everything an exported plate prints beneath its chart, for the app's host.
    var plateLines: [AnalyticsPlateLine] { plateLines(for: .app) }

    /// The complete method block as the rows that open a CSV, `#` in each one's first cell, for the app's host.
    var csvPreambleLines: [String] { csvPreambleLines(for: .app) }
}

extension AppState {

    /// The volumes the app catalogs: the ones the download browser offers (row L118).
    ///
    /// The catalogue's volumes (`ManifestStore.catalogueEntries`), the ones published since this version was made among them
    /// (row L205), each of 20,000 bytes or more: the rule Volumes & Storage's hero counts its denominator by
    /// (`VolumesStorageHubView.catalogCount`, `MacVolumesStorageHub.catalogCount`), so an export that says
    /// "all 553 volumes this version of FRUS Explorer offers" names the number the hero shows. Measured
    /// against the bundled manifest, the floor excludes none of its 553 volumes.
    var catalogedVolumeIds: Set<String> {
        let source = manifestStore.catalogueEntries
        return Set(source.filter { $0.sizeBytes >= 20_000 }.map(\.volumeId))
    }

    /// The live listing of published volumes as FRUS Explorer last read it, or `nil` until a read
    /// succeeds (row L118, the owner's answer 263): its files of 20,000 bytes or more but for one that waits for the
    /// day the Office publishes it (`ManifestStore.publishedVolumeIds`, row L205), and when it was read
    /// (`ManifestStore.listingReadAt`), in memory only.
    var seriesListing: AnalyticsProvenance.SeriesCatalog.Listing? {
        guard let published = manifestStore.publishedVolumeIds, let readAt = manifestStore.listingReadAt else { return nil }
        return AnalyticsProvenance.SeriesCatalog.Listing(publishedVolumeIds: published, readAt: readAt)
    }

    /// The volumes the app catalogs, and the live listing as it last read it: what an analytics export's
    /// claim of the series is checked against (row L118, the owner's answer 263).
    var seriesCatalog: AnalyticsProvenance.SeriesCatalog {
        AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: catalogedVolumeIds, listing: seriesListing)
    }

    /// The volumes indexed on this device, set against the series as FRUS Explorer last checked it: what
    /// an analytics export's corpus caveat reads to say whether its counts cover the whole series, and
    /// from which day (row L118, the owner's answers 237 and 263).
    var indexedVolumes: AnalyticsProvenance.IndexedVolumes {
        AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: indexedVolumeIds, catalog: seriesCatalog)
    }
}

extension ChartInspectorData {

    /// The table's CSV preceded by `provenance`, a row marked `#` for each line (D3), for the app's host.
    ///
    /// - Parameter provenance: The methods statement to stamp above the header row.
    /// - Returns: The provenance-stamped CSV text, newline-terminated.
    func provenancedCSV(_ provenance: AnalyticsProvenance) -> String {
        provenancedCSV(provenance, for: .app)
    }
}
