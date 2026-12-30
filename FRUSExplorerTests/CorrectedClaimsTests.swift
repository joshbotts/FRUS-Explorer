// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import FRUSExplorer

// MARK: - CorrectedClaimsTests

/// User-facing sentences that described behaviour the app does not have.
///
/// Each test below pins one corrected claim AND asserts the false wording is gone, because the
/// failure mode is a revert rather than a typo: every one of these sentences was true when it was
/// written and was falsified by a later change nobody traced back to the copy.
///
/// The negative assertions are scoped to CODE, not to the whole file: the corrections carry
/// comments quoting the wording they replaced, and a file-wide scan would match the quotation —
/// the trap this repo's source-scan tests have hit three phases running.
///
/// Version history:
///   1.0 — B-6 + the honesty batch: initial implementation
///   1.1 — 2026-12-21 (row L169): the three facet enumerations take the serial comma, and none says the facets describe the
///         whole match before any narrowing, which narrowing by a facet makes untrue (the owner's answer 728); and two empty
///         screens name commands the reader can find (answer 738)
///   1.2 — 2026-12-29 (row L205): Refresh Available List says that it adds new volumes, which it does now
@Suite("Claims the code stopped supporting")
struct CorrectedClaimsTests {

    /// Strips `//` comment lines so a negative scan cannot match a quotation of the old wording.
    private static func code(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(relative)
        return try String(contentsOf: url, encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    // MARK: - The storage-hub footer

    /// It promised that every changed document "opens with a banner". Since R-5 P3b-1 a VANISHED
    /// document opens the REVIEW SHEET — no document view can load a document the update removed —
    /// and `ResearchDocumentAggregation.rowDestination` is where that is decided. The footer named the sheet as the
    /// exception until L174 (the owner's answer 801), which cut it to what the reader can do: opening the document says
    /// what changed, whichever of the two opens.
    ///
    /// One text on every platform, since it names Research and not the tab or the window: until L174 it had a key for each,
    /// because one noun was wrong on one of them.
    @Test("The After an Update footer promises no banner, and names no tab or window")
    func footerPromisesNoBanner() throws {
        let source = try Self.code("FRUSExplorer/Settings/VolumeUpdateReviewSection.swift")
        let footerStart = try #require(source.range(of: "} footer: {")).upperBound
        // The footer alone, to its own closing brace: the code after it differs by platform (L186).
        let footerEnd = try #require(source.range(of: "\n        }\n", range: footerStart..<source.endIndex)).lowerBound
        let footer = String(source[footerStart..<footerEnd])
        #expect(footer.contains("\"settings.updateReview.footer.v3\""))
        #expect(!footer.contains("#if os("), "one text on every platform")
        for word in ["banner", "review sheet", "Research tab", "Research window"] { #expect(!footer.contains(word), "\(word)") }
        #expect(footer.contains("Open it to see what changed."))
        // And the two ways a row opens are the ones that ship.
        #expect(ResearchDocumentAggregation.rowDestination(revision: nil, isVanished: true) == .reviewSheet)
        #expect(ResearchDocumentAggregation.rowDestination(revision: nil, isVanished: false) == .document)
    }

    /// P3b-4 made a frozen quotation count toward the changed-document set via
    /// `countsAsAnnotation`; the footer's list of what makes a document "yours" never gained it.
    @Test("The footer's list of what counts matches countsAsAnnotation")
    func footerListsQuotations() throws {
        let source = try Self.code("FRUSExplorer/Settings/VolumeUpdateReviewSection.swift")
        #expect(source.contains("(a note, tag, highlight, quotation, collection, summary, or Archives Visit)"))
        #expect(ResearchDocumentAggregation.countsAsAnnotation(CollectionEntryKind.excerpt.rawValue),
                "the string is only true while an excerpt still counts")
    }

    // MARK: - The catalogue refresh

    /// Both platforms promised that refreshing surfaces newly published volumes while every download surface
    /// read a filter over the bundled manifest, which can only shrink. Decision D-1 left that gap silent, and the
    /// copy went on claiming it was closed until it was cut. Row L205 closed the gap (the owner's answer 933), so
    /// the two texts say so again, and this holds what makes them true: a read of the list goes on to read the new
    /// volumes, and the lists the screens read have them. `NewVolumeStoreTests` runs it.
    ///
    /// Since #1660 both platforms' Keeping Current is one shared view, `KeepingCurrentSection`, so
    /// the iOS detail and the Mac help are read there; the hubs are still read for the old text.
    @Test("Refresh Available List says that it adds new volumes, and a read of the list does")
    func catalogRefreshAddsNewVolumes() throws {
        for file in ["FRUSExplorer/Settings/VolumesStorageHubView.swift",
                     "FRUSExplorer/Settings/MacVolumesStorageHub.swift",
                     "FRUSExplorer/Settings/KeepingCurrentSection.swift"] {
            let source = try Self.code(file)
            #expect(!source.contains("Look for newly published volumes"), "\(file)")
            #expect(!source.contains("so newly published volumes appear in the download browser"),
                    "\(file)")
        }
        let shared = try Self.code("FRUSExplorer/Settings/KeepingCurrentSection.swift")
        #expect(shared.contains("Re-read the published list for new volumes, and to refresh sizes and download links."))
        #expect(shared.contains("adding any volume the Office of the Historian has published since"))
        let store = try Self.code("FRUSExplorer/Models/Manifest/ManifestStore.swift")
        let fetch = try #require(store.range(of: "private func performLiveFetch(session: URLSession) async {"))
        #expect(store[fetch.upperBound...].prefix(1_200).contains("await readNewVolumes(session: session)"))
        #expect(store.contains("var catalogueEntries: [VolumeManifestEntry] { diffResult?.known ?? offeredEntries }"))
    }

    // MARK: - Commands named on empty screens

    /// Row L169 (the owner's answer 738). Saved Searches sent the reader to a bookmark button Search doesn't have on iPhone
    /// or iPad: the command is in its More menu, under the bookmark. The Mac's Research Note window sent them to a
    /// "Research strip" and a "Research panel", and the button to an "Add note" under neither.
    @Test("Two empty screens name the commands that fill them, as those commands are named")
    func emptyScreensNameCommandsThatExist() throws {
        let saved = try Self.code("FRUSExplorer/Search/SavedSearchesView.swift")
        #expect(saved.contains("After you run a search, open the More menu (•••) and tap Save this search. You can then run it again from here."))
        #expect(!saved.contains("Tap the bookmark button"))
        let search = try Self.code("FRUSExplorer/Search/SearchView.swift")
        let items = try #require(search.range(of: "private var moreMenuItems: some View"))
        let menu = try #require(search.range(of: "private var moreMenu: some View"))
        #expect(search[items.upperBound..<menu.lowerBound].contains("defaultValue: \"Save this search\""))
        #expect(search[menu.upperBound...].prefix(400).contains("Image(systemName: \"ellipsis.circle\")"))

        let scenes = try Self.code("FRUSExplorer/App/FRUSExplorerApp.swift")
        #expect(scenes.contains("Open a document, then click Add Note under Notes in its Research rail. To edit a note, click it there."))
        #expect(!scenes.contains("Research strip"))
        let rail = try Self.code("FRUSExplorer/DocumentView/ResearchRailView.swift")
        #expect(rail.contains("String(localized: \"panel.notes.title\", defaultValue: \"Notes\")"))
        #expect(rail.contains("String(localized: \"panel.notes.add\", defaultValue: \"Add Note\")"))
    }

    // MARK: - The facet enumerations

    /// Three strings enumerate what the facets panel breaks a result set down by. The panel has
    /// SIX sections and renders them unconditionally on both platforms; the tip named three and
    /// the two help strings named five, all of them missing Subjects, which arrived with #308.
    @Test("Every facet enumeration names all six sections")
    func facetEnumerationsAreComplete() throws {
        #expect(FacetSection.allCases.count == 6, "the strings below are written against six")
        let sites = [
            ("FRUSExplorer/App/DiscoveryTips.swift", "tip.examine.message.v2"),
            ("FRUSExplorer/Search/SearchView.swift", "search.mode.help.v2"),
            ("FRUSExplorer/App/SearchSheet.swift", "search.facets.on.help.v3"),
        ]
        for (file, key) in sites {
            let source = try Self.code(file)
            #expect(source.contains(key), "\(file) must use the new key")
            #expect(source.contains("document type, archival provenance, and subject"),
                    "\(file) must name the full set")
            #expect(!source.contains("the whole match down"), "\(file) says the facets describe the whole match")
            #expect(!source.contains("person, type and provenance"), "\(file) stale enumeration")
        }
        #expect(!(try Self.code("FRUSExplorer/App/DiscoveryTips.swift"))
            .contains("down by year, volume and person"))
    }

    /// The indexing education said "Any of those facets becomes a filter with one tap" over a list
    /// that included archival provenance — which `FacetNarrowing.isNarrowable` excludes, and which
    /// the panel itself discloses in place as descriptive only.
    @Test("The education text does not claim provenance narrows")
    func educationDoesNotClaimProvenanceNarrows() throws {
        let source = try Self.code("FRUSExplorer/Onboarding/IndexingEducationView.swift")
        #expect(!source.contains("Any of those facets becomes a filter with one tap"))
        #expect(source.contains("archival provenance is the exception — it is descriptive only"))
        // The correction must not cost the guide its only mention of the subjects facet —
        // `ResearchGuideCoverageTests` pins that, and the first draft of this fix dropped it. Since
        // the owner's 2026-09-30 rewrite the mention is the facet list itself: subjects is named
        // among the facets that "become a filter", with provenance alone excepted.
        #expect(source.contains("archival provenance and subjects. Most of those become a filter"))
        #expect(!FacetNarrowing.isNarrowable(.provenance), "the claim is only false while this holds")
        #expect(FacetNarrowing.isNarrowable(.years))
    }
}
