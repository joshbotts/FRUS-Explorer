// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - FRUSCanonicalURL

/// The one spelling of a document's public `history.state.gov` address.
///
/// It was already spelled in `DocumentExportSupport.canonicalURL`, but that lives in
/// `SupportingViews.swift`, which is entirely `#if os(macOS)` — so the iOS share menu could not
/// reach it and would have had to spell the URL a second time. That matters more than tidiness
/// here: on iOS this URL **is** the Zotero integration for anyone without an API key (#358), since
/// Zotero's share extension ingests `public.url` through its web translators and cannot read an
/// RIS at all. A second spelling that drifted would break the fallback on one platform only.
///
/// Version history:
///   1.0 — Session 2026-08-10: #358 (F-8)
///   1.1 — FRUSCoreKit, part 1: moved to `FRUSCoreKit/Citation/`, and public, with both members,
///          for FRUS Explorer Light's Cite
///   1.2 — Session 2026-10-09: #1603 — `volumeURL(volumeId:)`, a volume's own page
///   1.3 — FRUS Explorer Light: `volumeURL(volumeId:)` is public, so the web edition's reader opens
///          a volume outside its catalogue where the app does
///   1.4 — L113 (#2107): `pageURL(volumeId:page:)`, a printed page's own page, the one rule L68's
///          exports and the readers' offer of a page both read
///   1.5 — 2026-12-30 (row L194, the owner's answer 1022): `personEntry(_:inSection:)`, a person's entry in a volume's list
public enum FRUSCanonicalURL {

    /// The document's public page, e.g.
    /// `https://history.state.gov/historicaldocuments/frus1969-76v01/d1`.
    public static func string(volumeId: String, documentId: String) -> String {
        "https://history.state.gov/historicaldocuments/\(volumeId)/\(documentId)"
    }

    /// The same address as a `URL`, or `nil` if either identifier is unusable.
    ///
    /// Percent-encoding is deliberate rather than assumed-unnecessary: FRUS volume and document
    /// ids are ASCII today, and a `URL(string:)` that silently returned nil on some future id
    /// would remove the share entry with no other symptom.
    public static func url(volumeId: String, documentId: String) -> URL? {
        guard !volumeId.isEmpty, !documentId.isEmpty else { return nil }
        return URL(string: string(volumeId: volumeId, documentId: documentId))
    }

    /// A volume's public page, e.g. `https://history.state.gov/historicaldocuments/frus1961-63v05`,
    /// or `nil` when `volumeId` is not one path component.
    ///
    /// The site answers for volumes the app's catalogue does not hold: a microfiche supplement
    /// (`frus1958-60v11mSupp`) and a volume not yet published (`frus1981-88v19`) each returned
    /// 200 on 2026-10-09, and an invented id 404.
    public static func volumeURL(volumeId: String) -> URL? {
        guard FRUSURLScheme.isSafeComponent(volumeId) else { return nil }
        return URL(string: "https://history.state.gov/historicaldocuments/\(volumeId)")
    }

    /// A person's entry in a volume's list of persons (row L194, the owner's answer 1022), e.g.
    /// `https://history.state.gov/historicaldocuments/frus1969-76v25/persons#p_KHA_1`.
    ///
    /// Tried on the site on 2026-12-29 for the 60 people whom the series' documents name most: 49 open at the person, and 11,
    /// in nine volumes, at the top of their list, which has no anchors there.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - section: The section that prints the volume's list (`VolumeStructure.personsSectionId`), or `nil` where it can't be
    ///     told, when the address is the volume's.
    /// - Returns: The address.
    public static func personEntry(_ entry: PersonRollupAnchor, inSection section: String?) -> String {
        guard let section else { return volumeURL(volumeId: entry.volumeId)?.absoluteString ?? "" }
        return string(volumeId: entry.volumeId, documentId: section) + "#" + entry.ref
    }

    /// A printed page's own page, e.g.
    /// `https://history.state.gov/historicaldocuments/frus1961-63v06/pg_315`: the scan of the page,
    /// with *Show Documents on this Page* (decision 319). The site names a page by its break's
    /// `xml:id`, `pg_` and the page as the volume numbers it, so `page` is `315` or `III`. `nil` when
    /// either is not one path component.
    ///
    /// The site answers for a page the volume prints and for no other: read by HEAD request on
    /// 2026-12-07, 200 for `frus1961-63v06/pg_315`, `frus1955-57v17/pg_313`, `frus1861/pg_5` and
    /// `frus1961-63v06/pg_III`, and 404 for `frus1961-63v06/pg_9999` and for a microfiche
    /// supplement's `frus1958-60v11mSupp/pg_1`, whose volume page answers 200.
    public static func pageURL(volumeId: String, page: String) -> URL? {
        guard FRUSURLScheme.isSafeComponent(volumeId), FRUSURLScheme.isSafeComponent(page) else { return nil }
        return url(volumeId: volumeId, documentId: "pg_\(page)")
    }
}
