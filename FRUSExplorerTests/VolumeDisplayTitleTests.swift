// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - VolumeDisplayTitleTests

/// The screens name each volume as its full citation does (L119, the owner's answer 238; the plan of record's §3,
/// *Found by L104*).
///
/// Since L104 (#2175) a full citation names every volume by `VolumeManifestEntry.citationTitle`: the manifest's title,
/// with what the volume's id names and the volume's own title where the manifest's title does not say them. The
/// screens went on showing the manifest's `title`, which says less than the citation for eight volumes:
/// - `frus1877app`'s is `frus1877`'s, word for word, so a screen that does not show the id cannot tell them apart;
/// - `frus1894app2`'s, Appendix II, *Affairs in Hawaii*, stops at "Foreign Relations of the United States, 1894";
/// - `frus1961-63v07-09mSupp`'s never says that it is a microfiche supplement;
/// - the five 1872 Part II volumes' end at "Part II, Volume I" to "Volume V", without *Papers Relating to the Treaty
///   of Washington*.
///
/// The suite reads the screens through the code they draw from, against the bundled manifest:
/// - Browse's breadcrumb, which names the volume's page too (`BrowserViewModel.BrowserLevel.breadcrumbLabel`);
/// - the filter of Browse's All Volumes (`VolumeCatalogueGrouping.sections(entries:mode:query:documentCount:)`) and
///   onboarding's search for one volume (`OnboardingViewModel.singleVolumeResults`), each of which matches the text a
///   reader types against a volume's title;
/// - the reading history's rule for a stored title that only names its volume (`ReadingHistoryTitle`), which a
///   screen that shows the fuller title must keep.
///
/// Version history:
///   1.0 — L119: initial implementation, shown failing first on `v2` at `bd843643` (decision 183)
@MainActor
struct VolumeDisplayTitleTests {

    /// The eight volumes L104 found, each with the words its citation names that its manifest title leaves out, as
    /// they read in place.
    static let theEight: [(volumeId: String, names: String)] = [
        ("frus1877app", "December 3, 1877, Appendix"),
        ("frus1894app2", "1894, Appendix II, Affairs in Hawaii"),
        ("frus1961-63v07-09mSupp", "Volumes VII, VIII, IX, Microfiche Supplement, Arms Control"),
        ("frus1872p2v1", "Part II, Volume I, Papers Relating to the Treaty of Washington"),
        ("frus1872p2v2", "Part II, Volume II, Papers Relating to the Treaty of Washington"),
        ("frus1872p2v3", "Part II, Volume III, Papers Relating to the Treaty of Washington"),
        ("frus1872p2v4", "Part II, Volume IV, Papers Relating to the Treaty of Washington"),
        ("frus1872p2v5", "Part II, Volume V, Papers Relating to the Treaty of Washington"),
    ]

    /// The title Browse names a volume by: its crumb's label in the breadcrumb bar, which VoiceOver reads, and its
    /// page's name. The crumb draws it without the series' name (L150, `VolumeBarTitleRuleTests`).
    private func browseTitle(_ entry: VolumeManifestEntry) -> String {
        BrowserViewModel.BrowserLevel.volume(entry).breadcrumbLabel
    }

    /// The volumes the All Volumes filter keeps for `query`.
    private func catalogueFinds(_ query: String, in entries: [VolumeManifestEntry]) -> Set<String> {
        let sections = VolumeCatalogueGrouping.sections(entries: entries, mode: .title, query: query,
                                                        documentCount: { _ in nil })
        return Set(sections.flatMap(\.entries).map(\.volumeId))
    }

    /// The volumes onboarding's search for one volume offers for `query`.
    private func onboardingFinds(_ query: String, in store: ManifestStore) -> Set<String> {
        let model = OnboardingViewModel(manifestStore: store, volumesDirectory: nil)
        model.singleVolumeSearchText = query
        return Set(model.singleVolumeResults.map(\.volumeId))
    }

    // MARK: - What a screen shows

    /// Two volumes of the manifest shared the title Browse showed: `frus1877` and `frus1877app`.
    @Test("No two volumes of the manifest share the title Browse shows them by")
    func noTwoVolumesShareTheTitleBrowseShows() {
        let entries = ManifestStore().bundledEntries
        #expect(entries.count == 553)
        let shared = Dictionary(grouping: entries, by: browseTitle)
            .values
            .filter { $0.count > 1 }
            .map { $0.map(\.volumeId).sorted() }
        #expect(shared.isEmpty, "volumes Browse shows by one title: \(shared)")
    }

    /// Browse shows every volume by the title its full citation names: the manifest's for 545 volumes, and the fuller
    /// one for the eight.
    @Test("Browse shows each volume by the title its full citation names")
    func browseShowsTheCitationsTitle() throws {
        let store = ManifestStore()
        let differing = store.bundledEntries
            .filter { browseTitle($0) != $0.citationTitle }
            .map(\.volumeId)
        #expect(differing.isEmpty, "shown otherwise than cited: \(differing)")
        for (volumeId, names) in Self.theEight {
            let entry = try #require(store.entry(forVolumeId: volumeId))
            #expect(browseTitle(entry).contains(names), "\(volumeId) is shown as “\(browseTitle(entry))”")
        }
    }

    // MARK: - What a reader types

    /// Words a citation names, and the title shows, find the volume in Browse's All Volumes and in onboarding.
    @Test("The words a volume's citation names find it in All Volumes and in onboarding")
    func citedWordsFindTheVolume() {
        let store = ManifestStore()
        let treatyVolumes: Set<String> = ["frus1872p2v1", "frus1872p2v2", "frus1872p2v3", "frus1872p2v4",
                                          "frus1872p2v5"]
        let cases: [(query: String, volumes: Set<String>)] = [
            ("Affairs in Hawaii", ["frus1894app2"]),
            ("Treaty of Washington", treatyVolumes),
            ("December 3, 1877, Appendix", ["frus1877app"]),
            ("IX, Microfiche Supplement", ["frus1961-63v07-09mSupp"]),
        ]
        for (query, volumes) in cases {
            #expect(catalogueFinds(query, in: store.bundledEntries) == volumes, "All Volumes, “\(query)”")
            #expect(onboardingFinds(query, in: store) == volumes, "onboarding, “\(query)”")
        }
    }

    /// The control: what a filter found before is still found. Each volume's manifest title finds it, whole, and so
    /// does text that runs across the place the supplement's fuller title adds "Microfiche Supplement".
    @Test("Every manifest title still finds its volume, and so does the supplement's old wording")
    func nothingFoundBeforeIsLost() {
        let store = ManifestStore()
        let entries = store.bundledEntries
        let lost = entries.filter { !catalogueFinds($0.title, in: entries).contains($0.volumeId) }.map(\.volumeId)
        #expect(lost.isEmpty, "All Volumes no longer finds by its manifest title: \(lost)")
        #expect(catalogueFinds("IX, Arms Control", in: entries) == ["frus1961-63v07-09mSupp"])
        #expect(onboardingFinds("IX, Arms Control", in: store) == ["frus1961-63v07-09mSupp"])
    }

    // MARK: - What the reading history keeps

    /// A visit's stored title that only names its volume is no title (#1361), in the manifest's words, as before, and
    /// in the words the volume's citation names, which a header now shows. A link into a volume that is not on the
    /// Mac arrives with the volume's title as its header, and the writer passes that header through this rule, so a
    /// rule that knew only the manifest's words would store the fuller title as the document's own.
    @Test("A stored title naming the volume, in either form, is not a document's title")
    func aTitleNamingTheVolumeIsRefusedInEitherForm() throws {
        let store = ManifestStore()
        for (volumeId, _) in Self.theEight {
            let entry = try #require(store.entry(forVolumeId: volumeId))
            #expect(ReadingHistoryTitle.documentTitle(stored: entry.title, volumeTitle: entry.title,
                                                      volumeId: volumeId, documentId: "d1") == nil,
                    "\(volumeId), the manifest's words")
            #expect(ReadingHistoryTitle.documentTitle(stored: entry.citationTitle, volumeTitle: entry.title,
                                                      volumeId: volumeId, documentId: "d1") == nil,
                    "\(volumeId), its citation's words")
        }
        // A document's own heading stands.
        #expect(ReadingHistoryTitle.documentTitle(stored: "4. Mr. Evarts to Mr. Welsh", volumeTitle: "Papers",
                                                  volumeId: "frus1877app", documentId: "d4")
                == "4. Mr. Evarts to Mr. Welsh")
    }
}
