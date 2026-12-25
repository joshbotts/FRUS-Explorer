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

// MARK: - CompleteSubjectMembershipTests

/// Pins the #308 Phase 3 facet fix: subject scopes resolve through **complete** membership.
///
/// ## What was wrong
/// The facets resolved through `VolumeSubjectProfiles.volumesBySubjectRef`, documented as "the
/// volumes whose PROFILE carries the subject". That is accurate and easy to read past, because a
/// profile is the volume's TOP-15. Measured over the shipped artifacts: of 76,574 (subject, volume)
/// memberships only **8,268 were selectable — 10.8%**. Scoping to *Agriculture* offered 51 volumes
/// when 526 contain it; *Water* offered 79 of 545.
///
/// A ranking artifact was being used as a membership index. The top-15 cut is right for "what is
/// this volume about" and wrong for "which volumes touch this subject".
///
/// Version history:
///   1.0 — Session 2026-08-21: #308 Phase 3
@Suite("Complete subject membership (#308)")
struct CompleteSubjectMembershipTests {

    @MainActor
    private func index() throws -> DocumentSubjectIndex {
        try #require(DocumentSubjectStore.shared,
                     "document-subject-index.json must decode from the app bundle")
    }

    /// The headline property: the document index reaches strictly more than the profiles.
    @MainActor
    @Test("Complete membership strictly exceeds the profile-derived membership")
    func completeExceedsProfiles() throws {
        let index = try index()
        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        var profilePairs = 0
        for (_, volumes) in profiles.volumesBySubjectRef { profilePairs += volumes.count }
        var completePairs = 0
        for (_, volumes) in index.volumesBySubjectRef { completePairs += volumes.count }
        #expect(completePairs > profilePairs * 5, """
            Complete membership is \(completePairs) against the profiles' \(profilePairs). If these \
            ever converge, either the facets have been pointed back at the top-15 profiles or the \
            profiles have stopped being a top-15 ranking.
            """)
    }

    /// Every volume the profiles claim must still be present — the fix must ADD reach, never move
    /// it. A complete map that dropped a volume the profiles had would be a regression wearing the
    /// costume of an improvement.
    @MainActor
    @Test("The complete map is a superset of the profile map")
    func completeIsASuperset() throws {
        let index = try index()
        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        var missing: [String] = []
        for (ref, volumes) in profiles.volumesBySubjectRef {
            let complete = index.volumeIds(forSubjectRef: ref)
            guard !complete.isEmpty else { continue }   // subject absent from the newer drop
            for volume in volumes where !complete.contains(volume) {
                missing.append("\(ref)/\(volume)")
            }
        }
        #expect(missing.isEmpty, """
            \(missing.count) (subject, volume) pairs the profiles carry are absent from the \
            complete map. First few: \(missing.prefix(5).joined(separator: ", "))
            """)
    }

    /// The catalogue must offer subjects that never rank anywhere — those are exactly the ones a
    /// facet is for: spread thinly across many volumes, top-15 in none.
    @MainActor
    @Test("The catalogue includes subjects that reach no volume's top-15")
    func catalogueIncludesUnrankedSubjects() throws {
        let index = try index()
        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        let ranked = Set(profiles.volumesBySubjectRef.keys)
        let complete = Set(index.subjectVocabulary.map(\.ref))
        let unranked = complete.subtracting(ranked)
        #expect(!unranked.isEmpty, """
            Every subject in the complete vocabulary also ranks in some volume's profile, which \
            means the catalogue gained nothing. 111 subjects were unranked when this shipped.
            """)
        // And they must be reachable, not merely listed.
        for ref in unranked.prefix(5) {
            #expect(!index.volumeIds(forSubjectRef: ref).isEmpty,
                    "\(ref) is in the catalogue but resolves to no volumes")
        }
    }

    /// The volume-grain view the category facets read must agree with the subject-grain one — they
    /// are two shapes of one fact, and a category scope built from a disagreeing view would differ from
    /// the subject scope beneath it.
    @MainActor
    @Test("The volume-grain view agrees with the subject-grain map")
    func viewsAgree() throws {
        let index = try index()
        let byVolume = index.subjectsByVolume
        var reconstructed: [String: Set<String>] = [:]
        for (volumeId, subjects) in byVolume {
            for subject in subjects { reconstructed[subject.ref, default: []].insert(volumeId) }
        }
        var disagreements = 0
        for (ref, volumes) in index.volumesBySubjectRef where Set(volumes) != (reconstructed[ref] ?? []) {
            disagreements += 1
        }
        #expect(disagreements == 0, """
            \(disagreements) subjects disagree between the subject-grain map and the volume-grain \
            view. A category facet built from one and a subject facet from the other would scope \
            differently for the same data.
            """)
    }
}


// MARK: - PivotSheetMembershipTests

/// Pins #1027: the subject pivot sheet's row list resolves through **complete membership**, the
/// same set its archival-profile button below already used.
///
/// ## What was wrong
/// One sheet, two resolvers. The rows came from `VolumeSubjectProfilesStore.otherVolumes`, whose
/// reach is each volume's top-15 subjects, while `coveringVolumeIds` — feeding the "Archival
/// profile of these volumes" button and its footer count — came from the complete document-subject
/// index. So the header said "8 other volumes cover this subject" directly above a button offering
/// the profile of 82, for one subject, in one sheet. The smaller number was the one wearing the
/// word *cover*.
///
/// These tests drive `VolumeSubjectVolumesSheet`'s own resolver rather than re-deriving membership,
/// because a test that re-derives it passes no matter what the sheet reads.
///
/// Version history:
///   1.0 — Session 2026-08-21: #1027
@Suite("Subject pivot sheet membership (#1027)")
struct PivotSheetMembershipTests {

    @MainActor
    private func index() throws -> DocumentSubjectIndex {
        try #require(DocumentSubjectStore.shared,
                     "document-subject-index.json must decode from the app bundle")
    }

    /// The subject where the two routes disagreed most, with a volume that carries it — the
    /// fixture is chosen from the data so it cannot go stale against a re-drop.
    @MainActor
    private func widestGapSubject() throws -> (ref: String, volumeId: String, complete: Int, profile: Int) {
        let index = try index()
        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        var best: (ref: String, volumeId: String, complete: Int, profile: Int)?
        for (ref, profileVolumes) in profiles.volumesBySubjectRef {
            let complete = index.volumeIds(forSubjectRef: ref)
            guard let anchor = complete.sorted().first else { continue }
            let gap = complete.count - profileVolumes.count
            if gap > (best.map { $0.complete - $0.profile } ?? 0) {
                best = (ref, anchor, complete.count, profileVolumes.count)
            }
        }
        return try #require(best, "no subject is carried by both the profiles and the document index")
    }

    /// The headline: the rows are membership, not the top-15 ranking.
    @MainActor
    @Test("The row list resolves through complete membership, not the volume profiles")
    func rowsUseCompleteMembership() throws {
        let fixture = try widestGapSubject()
        let sheet = VolumeSubjectVolumesSheet(
            subject: .init(ref: fixture.ref, name: "fixture", category: "c", subcategory: "s", score: 1),
            currentVolumeId: fixture.volumeId)

        // Exactly membership minus the volume in hand.
        #expect(sheet.otherVolumeIds.count == fixture.complete - 1, """
            The sheet listed \(sheet.otherVolumeIds.count) volumes where complete membership for             \(fixture.ref) is \(fixture.complete) (minus the one being viewed). If this reads             \(max(0, fixture.profile - 1)) the rows have been pointed back at the top-15 profiles.
            """)
        #expect(!sheet.otherVolumeIds.contains(fixture.volumeId),
                "the volume being viewed must not appear among the OTHER volumes")

        // And strictly more than the pre-#1027 answer, so a silent regression to profiles fails
        // here even if the counts above were somehow satisfied.
        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        let profileRoute = profiles.otherVolumes(forSubjectRef: fixture.ref,
                                                 excluding: fixture.volumeId)
        #expect(sheet.otherVolumeIds.count > profileRoute.count, """
            Membership (\(sheet.otherVolumeIds.count)) must exceed the profile route             (\(profileRoute.count)) for \(fixture.ref) — that gap is the whole of #1027.
            """)
    }

    /// The bug's actual shape: one sheet must not state two counts for one subject.
    @MainActor
    @Test("The row list and the archival-profile button describe the same set")
    func listAndButtonAgree() throws {
        let fixture = try widestGapSubject()
        let sheet = VolumeSubjectVolumesSheet(
            subject: .init(ref: fixture.ref, name: "fixture", category: "c", subcategory: "s", score: 1),
            currentVolumeId: fixture.volumeId)
        #expect(Set(sheet.coveringVolumeIds) == Set(sheet.otherVolumeIds).union([fixture.volumeId]), """
            The button's set (\(sheet.coveringVolumeIds.count)) is not the row list             (\(sheet.otherVolumeIds.count)) plus the volume being viewed. Two resolvers have grown             back, which is exactly what #1027 removed.
            """)
    }

    /// The person-affinity context (#264) excludes nothing, so both sets are identical there.
    @MainActor
    @Test("With no current volume, nothing is excluded")
    func personContextExcludesNothing() throws {
        let fixture = try widestGapSubject()
        let sheet = VolumeSubjectVolumesSheet(
            subject: .init(ref: fixture.ref, name: "fixture", category: "c", subcategory: "s", score: 1),
            currentVolumeId: "")
        #expect(sheet.otherVolumeIds == sheet.coveringVolumeIds)
        #expect(sheet.otherVolumeIds.count == fixture.complete)
    }
}

// MARK: - SubjectFacetCopyTests

/// Pins the detected-topic picker's PROSE against the reach its resolver actually delivers.
///
/// ## What was wrong
/// #1017 repointed every subject facet at complete document-grain membership. That is right for
/// the subject grain — *Agriculture* reaches 526 volumes, not the 51 whose top-15 ranked it — and
/// it **saturates** at the category grain, because a category is a union over ~40 subjects.
/// Measured over the shipped artifacts, seven of thirteen categories reach 552 of 552 volumes.
///
/// The two footers, written for the old route, still told the reader *"A volume appears when a
/// topic is among its most distinctive, not merely mentioned."* So the surface promised a
/// distinctiveness filter and delivered the whole corpus. The reach column beside each row was
/// honest the whole time; only the sentences were not.
///
/// These tests fail if either half moves: prose that re-asserts distinctiveness, or a resolver
/// whose reach stops being saturating (which would mean the prose needs rewriting the other way).
///
/// Version history:
///   1.0 — Session 2026-08-21: from the #1027/#1024 adversarial review
///   1.1 — 2026-11-15: #1905 (L15) — the suite is titled for subjects
@Suite("Subject facet copy matches its reach")
struct SubjectFacetCopyTests {

    /// The measurement the copy rests on. If categories ever stop saturating, the sentences
    /// this suite protects become the wrong ones and should be revisited deliberately.
    @MainActor
    @Test("Category reach is saturating, which is what the copy must describe")
    func categoryReachIsSaturating() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let catalog = ScopeFacets.categoryCatalog(resolvedByVolume: index.subjectsByVolume)
        let corpusVolumes = index.taggedVolumeIds.count
        #expect(catalog.count >= 13, "the taxonomy's categories must all be present")

        let widest = try #require(catalog.map(\.volumeCount).max())
        #expect(widest == corpusVolumes, """
            The widest category reaches \(widest) of \(corpusVolumes) volumes. The picker's copy \
            says a broad category "reaches most of the series"; if the widest no longer reaches \
            ALL of it, re-read that sentence before changing this number.
            """)
        let saturating = catalog.filter { $0.volumeCount == corpusVolumes }.count
        #expect(saturating >= 5, """
            Only \(saturating) categories select the whole corpus. Measured at 7 of 13 when the \
            copy was written — a filter that selects everything is the thing the reader has to be \
            told about.
            """)
    }

    /// The prose itself. A source scan, because the strings are the deliverable.
    @MainActor
    @Test("Neither footer claims the picker selects on distinctiveness")
    func copyDoesNotPromiseDistinctiveness() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Search/SearchFilterView.swift"),
            encoding: .utf8)

        #expect(!source.contains("one of their most distinctive"), """
            The section footer promised volumes "where that topic is one of their most \
            distinctive". The resolver selects every volume containing the topic — measured, that \
            is all 552 for seven of thirteen categories.
            """)
        #expect(!source.contains("among its most distinctive, not merely mentioned"), """
            The picker footer promised the opposite of what it does: mentioned IS enough, and \
            saying otherwise is the difference between a filter and no filter.
            """)
        #expect(source.contains("mentioned is enough"), """
            The picker footer must say plainly that a mention is sufficient. Softening this puts \
            the reader back where the review found them.
            """)
        // "count beside each", not "the count beside each": #1040 rewrote this footer to say
        // "the VOLUME count beside each", and the assertion is about pointing at the reach column
        // rather than about one wording of it.
        #expect(source.contains("count beside each"), """
            The copy must point at the reach column. With categories no longer selectable it is \
            what distinguishes a sub-category selecting 162 volumes from one selecting 550.
            """)
    }
}

// MARK: - SubjectsByVolumeCostTests

/// Pins that `DocumentSubjectIndex.subjectsByVolume` is a stored map, not a rebuild.
///
/// ## What was wrong
/// It was a computed property that rebuilt all 76,574 entries on every read — allocating a
/// `ResolvedSubject` per (subject, volume) pair, appending each through a dictionary lookup, then
/// sorting all 552 arrays. Measured on an iPhone 17 simulator: **278 ms per access, on the main
/// actor.**
///
/// Six scope surfaces read it, and one reads it in a loop. `SearchFilterView.categories` reads it
/// once and then calls `subCategoryCatalog(resolvedByVolume:)` once per category inside a `filter`
/// closure, so the measured cost of **typing one character** into the topic picker's search field
/// was **3,623 ms**, and expanding one category was **3,204 ms** — single main-actor blocks, on a
/// control the reader is expected to type into.
///
/// After: 193 ms and 121 ms. The remaining time is the catalogs themselves walking the map, which
/// is a separate and much smaller question.
///
/// Version history:
///   1.0 — Session 2026-08-21: from the #1027/#1024 review
@Suite("subjectsByVolume is stored, not rebuilt")
struct SubjectsByVolumeCostTests {

    /// The guard. Absolute rather than ratio because there is no longer a slow path to compare
    /// against, and the headroom is enormous: 200 reads of a stored map is microseconds, while 200
    /// rebuilds would be ~56 seconds. Nothing between those two numbers is a plausible regression.
    @MainActor
    @Test("Repeated reads are free")
    func repeatedReadsAreFree() throws {
        let index = try #require(DocumentSubjectStore.shared)
        _ = index.subjectsByVolume   // fault in whatever the first touch costs

        let started = ContinuousClock.now
        var total = 0
        for _ in 0..<200 { total += index.subjectsByVolume.count }
        let elapsed = ContinuousClock.now - started

        #expect(total == 200 * index.subjectsByVolume.count)
        #expect(elapsed < .milliseconds(500), """
            200 reads took \(elapsed). A stored map makes this microseconds; if `subjectsByVolume` \
            has gone back to rebuilding, this is ~56 seconds and the topic picker freezes for 3.6 s \
            per keystroke.
            """)
    }

    /// The cache must be RIGHT, not merely fast — a stored map that disagrees with the data would
    /// be a worse bug than the one it fixes, and would show as wrong volume counts on six surfaces.
    @MainActor
    @Test("The stored map matches the membership it is derived from")
    func storedMapMatchesMembership() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let byVolume = index.subjectsByVolume

        // Rebuild independently from the subject-grain map and compare.
        var expected: [String: Set<String>] = [:]
        for (ref, volumeIds) in index.volumesBySubjectRef {
            for volumeId in volumeIds { expected[volumeId, default: []].insert(ref) }
        }
        #expect(byVolume.count == expected.count, "volume coverage differs")
        var mismatched: [String] = []
        for (volumeId, subjects) in byVolume where Set(subjects.map(\.ref)) != expected[volumeId] {
            mismatched.append(volumeId)
        }
        #expect(mismatched.isEmpty, """
            \(mismatched.count) volumes' subject sets disagree with the membership map they are \
            built from. First few: \(mismatched.prefix(3).joined(separator: ", "))
            """)

        // And the documented ordering survives: IDF-descending, ties by name.
        for (_, subjects) in byVolume.prefix(50) {
            let resorted = subjects.sorted { ($0.score, $1.name) > ($1.score, $0.name) }
            #expect(subjects.map(\.ref) == resorted.map(\.ref),
                    "a volume's subjects are not in the documented IDF-descending order")
        }
    }
}

// MARK: - SubjectRefShapeTests

/// Pins the ref-shape split the durable-key design rests on — because three shipped comments got
/// it wrong, and the obvious way to check it is also wrong.
///
/// ## The design, and the claim under it
/// A saved subject search stores `subjectRef` and resolves ref-first, with `subjectName` as a
/// fallback. That is only worth doing if some refs move when the display name moves.
///
/// ## What is actually in the vocabulary — THREE shapes, not two
/// - **470** opaque upstream record ids (`rec00812a40defabcb`), stable across drops;
/// - **2** name-derived slugs wearing a `rec_` prefix (`rec_korean_war`, `rec_world_war_ii`);
/// - **19** plain name-derived slugs (`collective-security`, `east-asia-and-pacific`).
///
/// The middle pair is the trap, and it is why this suite exists rather than a comment. A
/// `hasPrefix("rec")` test — the obvious discriminator, and the one my first draft of this test
/// used — counts them as stable ids and reports 472/19. They are not stable: they are the display
/// name, lower-cased with separators. The discriminator that holds is that an opaque id is
/// `rec` followed by alphanumerics ONLY, so a separator character is the tell.
///
/// The shipped comments had said "472 `rec`-style … roughly 95 synthetic". Both numbers were
/// wrong, and ~95 is the count of refs the upstream generator re-mints per export — a different
/// quantity, carried across from a note about that generator. The design was right and the
/// arithmetic was not, which is the easiest kind of error to propagate by quotation.
///
/// Version history:
///   1.0 — Session 2026-08-21: from the #1023 scoping pass
@Suite("Subject ref shapes")
struct SubjectRefShapeTests {

    /// An opaque upstream id: `rec` then alphanumerics only. A separator means name-derived.
    private static func isOpaqueRecordID(_ ref: String) -> Bool {
        ref.hasPrefix("rec") && ref.dropFirst(3).allSatisfy { $0.isLetter || $0.isNumber }
    }

    @MainActor
    @Test("The vocabulary splits 470 opaque ids to 21 name-derived refs")
    func refShapeSplitIsAsDocumented() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let refs = index.subjectVocabulary.map(\.ref)
        let opaque = refs.filter(Self.isOpaqueRecordID)
        let derived = refs.filter { !Self.isOpaqueRecordID($0) }

        #expect(refs.count == 491, "the shipped vocabulary is 491 subjects; got \(refs.count)")
        #expect(opaque.count == 470, """
            \(opaque.count) opaque record ids, not 470. The durable-key comments quote this number.
            """)
        #expect(derived.count == 21, """
            \(derived.count) name-derived refs, not 21. These are what the name fallback exists for.
            """)
        #expect(opaque.count + derived.count == refs.count, "every ref is one shape or the other")
    }

    /// The specific trap: refs that LOOK like stable ids by prefix and are not. If a future drop
    /// removes these two, the fallback is protecting less than the docs claim and the docs should
    /// shrink to match.
    @MainActor
    @Test("Two name-derived refs wear a rec_ prefix, which prefix-matching would miss")
    func recPrefixedSlugsAreNotOpaqueIDs() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let refs = index.subjectVocabulary.map(\.ref)
        let prefixed = refs.filter { $0.hasPrefix("rec") && !Self.isOpaqueRecordID($0) }
        #expect(Set(prefixed) == ["rec_korean_war", "rec_world_war_ii"], """
            Expected exactly the two known rec_-prefixed slugs; found \(prefixed.sorted()). A \
            `hasPrefix("rec")` discriminator counts these as stable ids and reports 472/19 — which \
            is how the shipped comments came to say 472.
            """)
    }

    /// The property the fallback depends on, and it is exact rather than approximate: strip
    /// non-alphanumerics from a name-derived ref and from its display name and the two are
    /// **identical**, for all 21. So the ref is a pure function of the name, and a renamed subject
    /// is a re-minted ref — which is precisely the case `subjectName` exists to catch.
    ///
    /// Verified for every one of them, not sampled: if this ever became approximate, the fallback
    /// would be resting on a coincidence rather than on a rule.
    @MainActor
    @Test("A name-derived ref is its display name, alphanumerics only")
    func derivedRefsAreTheirNames() throws {
        let index = try #require(DocumentSubjectStore.shared)
        func alphanumerics(_ s: String) -> String {
            String(s.lowercased().filter { $0.isLetter || $0.isNumber })
        }
        var checked = 0
        for entry in index.subjectVocabulary where !Self.isOpaqueRecordID(entry.ref) {
            let slug = entry.ref.hasPrefix("rec_") ? String(entry.ref.dropFirst(4)) : entry.ref
            #expect(alphanumerics(slug) == alphanumerics(entry.name), """
                Ref \(entry.ref) is not its name "\(entry.name)" reduced to alphanumerics \
                (\(alphanumerics(slug)) vs \(alphanumerics(entry.name))). The name fallback assumes \
                the ref is derived from the name; if that is now only approximately true, say so \
                rather than loosening this test.
                """)
            checked += 1
        }
        #expect(checked == 21, "all 21 name-derived refs must be checked, not a sample")
    }
}

// MARK: - SubjectCatalogueTests

/// Pins the Subject Explorer's catalogue (#1023 data layer).
///
/// Version history:
///   1.0 — Session 2026-08-21: #1023
@Suite("Subject catalogue (#1023)")
struct SubjectCatalogueTests {

    /// The catalogue must carry the WHOLE vocabulary, including the subjects no volume's top-15
    /// ranks — those are exactly what an index is for, and any profile-derived list omits them.
    @MainActor
    @Test("Every subject in the vocabulary appears, including the unranked ones")
    func catalogueIsComplete() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let catalogue = index.subjectCatalogue
        #expect(catalogue.count == index.subjectVocabulary.count)
        #expect(catalogue.count > 450, "the shipped vocabulary is 491 subjects; got \(catalogue.count)")

        let profiles = try #require(VolumeSubjectProfilesStore.shared)
        let ranked = Set(profiles.volumesBySubjectRef.keys)
        let unranked = catalogue.filter { !ranked.contains($0.ref) }
        #expect(!unranked.isEmpty, """
            Every catalogue subject also reaches some volume's top-15, so the explorer would show \
            nothing a profile-derived list could not. The 111 unranked subjects are the reason this \
            surface reads the vocabulary rather than the profiles.
            """)
    }

    /// Reach must agree with the artifact it came from, on both axes.
    @MainActor
    @Test("Document and volume counts agree with the index")
    func reachAgreesWithTheIndex() throws {
        let index = try #require(DocumentSubjectStore.shared)
        var checked = 0
        for row in index.subjectCatalogue.prefix(60) {
            #expect(row.documentCount == index.documentFrequency(forSubjectRef: row.ref),
                    "\(row.ref): catalogue and documentFrequency disagree")
            #expect(row.volumeCount == index.volumeIds(forSubjectRef: row.ref).count,
                    "\(row.ref): catalogue and volumeIds disagree")
            checked += 1
        }
        #expect(checked == 60)
    }

    /// The corpus/device split this surface inherits: the artifact counts all 552 volumes, so a
    /// reach figure can exceed anything a search on this device returns. Pinned because the copy
    /// that discloses it is only honest while this is true.
    @MainActor
    @Test("Reach is corpus-wide, so it can exceed one device's library")
    func reachIsCorpusWide() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let widest = try #require(index.subjectCatalogue.max { $0.volumeCount < $1.volumeCount })
        #expect(widest.volumeCount > 400, """
            The widest subject reaches \(widest.volumeCount) volumes. The explorer's copy says these \
            counts describe the whole series rather than the reader's library; if reach ever became \
            device-scoped, that sentence would be the thing to rewrite.
            """)
        #expect(widest.documentCount > 1_000)
    }

    /// Alphabetical, not by reach — an index is read, not chosen from.
    @MainActor
    @Test("The catalogue is ordered by name")
    func catalogueIsAlphabetical() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let names = index.subjectCatalogue.map(\.name)
        #expect(names == names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending },
                "a 491-row index sorted by a number the reader did not ask about is unnavigable")
    }
}

// MARK: - SubjectIndexGroupingTests

/// Pins the Subject Explorer's grouping and filtering (#1023).
///
/// Drives `SubjectIndexGrouping.sections` — the real rule the view calls — rather than re-deriving
/// it, which is why that rule is a pure static function on a type of its own.
///
/// Version history:
///   1.0 — Session 2026-08-22: #1023
///   1.1 — Session 2026-08-23: #1051 B-6 — the `.group(categoryKey:)` arrival
///         (`groupFilter(forCategoryKey:rows:)` + `filtered(_:by:)`)
///   1.2 — Session 2026-09-23: #1365 — an arrival replaces the reader's search, chip and sheet
///         (`IndexState.land`, one fixture per case and per fallback), the chip's caption
///         (`groupFilterCaption`, one fixture per form) and `Arrival`'s identity; the host's
///         `HostState` (a delivery lands once, landing again with nothing waiting keeps what the
///         reader left, Browse's Topics row resets it) and the macOS Topics window's routing, by
///         source scan
///   1.3 — 2026-11-15: #1905 (L15) — the area chip reads *Subject area: … — N subjects*
@Suite("Subject index grouping (#1023)")
struct SubjectIndexGroupingTests {

    private func row(_ name: String, category: String = "Warfare",
                     subcategory: String = "General") -> SubjectIndexGrouping.SubjectIndexRow {
        .init(ref: "ref-\(name)", name: name, category: category, subcategory: subcategory,
              documentCount: 1, volumeCount: 1)
    }

    @Test("Rows group under their initial letter")
    func groupsByInitial() {
        let sections = SubjectIndexGrouping.sections(
            from: [row("Agriculture"), row("Arms control"), row("Berlin")], query: "")
        #expect(sections.map(\.letter) == ["A", "B"])
        #expect(sections[0].subjects.count == 2)
    }

    /// The non-letter bucket sorts LAST, not by code point. A heading whose position a reader
    /// cannot predict belongs at the end.
    @Test("A non-letter initial files under # and sorts last")
    func nonLetterSortsLast() {
        let sections = SubjectIndexGrouping.sections(
            from: [row("1956 crisis"), row("Berlin"), row("Agriculture")], query: "")
        #expect(sections.map(\.letter) == ["A", "B", "#"], """
            Got \(sections.map(\.letter)). "#" sorts before "A" by code point, which would put an \
            unpredictable heading at the top of a 491-row index.
            """)
        #expect(sections.last?.subjects.map(\.name) == ["1956 crisis"])
    }

    /// Search matches the sub-category too, because the sub-category is ON SCREEN in every row: a
    /// row visibly containing the typed word must not be filtered out.
    @Test("Search matches name, category and sub-category")
    func searchMatchesWhatIsVisible() {
        let rows = [row("Berlin blockade", category: "Warfare", subcategory: "Cold War"),
                    row("Agriculture", category: "Global Issues", subcategory: "Food")]
        #expect(SubjectIndexGrouping.sections(from: rows, query: "berlin")
            .flatMap(\.subjects).map(\.name) == ["Berlin blockade"])
        #expect(SubjectIndexGrouping.sections(from: rows, query: "cold war")
            .flatMap(\.subjects).map(\.name) == ["Berlin blockade"], """
            A row showing "Warfare · Cold War" must be findable by typing "cold war" — the \
            sub-category is visible in the row, so filtering it out reads as a broken search.
            """)
        #expect(SubjectIndexGrouping.sections(from: rows, query: "food")
            .flatMap(\.subjects).map(\.name) == ["Agriculture"])
    }

    @Test("Whitespace-only search does not filter")
    func whitespaceIsNotAQuery() {
        let rows = [row("Agriculture"), row("Berlin")]
        #expect(SubjectIndexGrouping.sections(from: rows, query: "   ").flatMap(\.subjects).count == 2)
    }

    @Test("A search matching nothing yields no sections, not empty ones")
    func noMatchesYieldsNoSections() {
        #expect(SubjectIndexGrouping.sections(from: [row("Agriculture")], query: "zzz").isEmpty, """
            Empty sections would render as headings with nothing under them; the view's \
            ContentUnavailableView overlay keys on this being empty.
            """)
    }

    /// The real vocabulary, so the grouping is exercised at production scale and shape.
    @MainActor
    @Test("The shipped catalogue groups without loss")
    func shippedCatalogueGroupsCompletely() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let rows = index.subjectCatalogue.map {
            SubjectIndexGrouping.SubjectIndexRow(
                ref: $0.ref, name: $0.name, category: $0.category, subcategory: $0.subcategory,
                documentCount: $0.documentCount, volumeCount: $0.volumeCount)
        }
        let grouped = SubjectIndexGrouping.sections(from: rows, query: "")
        #expect(grouped.flatMap(\.subjects).count == rows.count, "grouping must not drop a subject")
        #expect(grouped.count > 10, "491 subjects should span many initials")
        #expect(Set(grouped.flatMap(\.subjects).map(\.ref)).count == rows.count, "no duplication")
    }

    // MARK: The .group arrival (#1051 B-6)

    /// The key is the `SubjectBucketVocabulary` durable form: `category`, U+001F, `subcategory`.
    @Test("A valid bucket key resolves to its filter")
    func validKeyResolves() throws {
        let rows = [row("Berlin blockade", category: "Warfare", subcategory: "Cold War"),
                    row("Agriculture", category: "Global Issues", subcategory: "Food")]
        let filter = try #require(
            SubjectIndexGrouping.groupFilter(forCategoryKey: "Warfare\u{1F}Cold War", rows: rows))
        #expect(filter.category == "Warfare")
        #expect(filter.subcategory == "Cold War")
        #expect(filter.label == "Cold War",
                "a sub-category naming one bucket labels itself bare, without the category prefix")
    }

    /// All thirteen top-level categories have a "General" bucket, so a bare "General" chip would
    /// not say WHICH — mirroring `SubjectBucketVocabulary.label(at:)`'s disambiguation rule.
    @Test("A shared sub-category labels with its category prefix")
    func sharedSubcategoryLabelsWithCategory() throws {
        let rows = [row("Armistices", category: "Warfare", subcategory: "General"),
                    row("Exports", category: "Trade", subcategory: "General")]
        let filter = try #require(
            SubjectIndexGrouping.groupFilter(forCategoryKey: "Warfare\u{1F}General", rows: rows))
        #expect(filter.label == "Warfare · General", """
            Got "\(filter.label)". Thirteen buckets are called "General"; a chip that does not name \
            the category cannot tell the reader which topic area is narrowing the index.
            """)
    }

    /// A malformed key (no U+001F separator) and a stale key (a bucket from an older data drop
    /// that no loaded subject belongs to) both resolve to `nil` — the index then shows everything,
    /// the same honest fallback `.all` is, rather than an empty list under a phantom chip.
    @Test("A malformed or stale key resolves to nil")
    func malformedAndStaleKeysResolveToNil() {
        let rows = [row("Berlin blockade", category: "Warfare", subcategory: "Cold War")]
        #expect(SubjectIndexGrouping.groupFilter(forCategoryKey: "Warfare — Cold War",
                                                 rows: rows) == nil,
                "a key without the U+001F separator is not the durable form and cannot land")
        #expect(SubjectIndexGrouping.groupFilter(forCategoryKey: "Warfare\u{1F}World War II",
                                                 rows: rows) == nil,
                "a bucket no loaded subject belongs to would filter the index to an empty list")
        #expect(SubjectIndexGrouping.groupFilter(forCategoryKey: "Cold War\u{1F}Warfare",
                                                 rows: rows) == nil,
                "category and sub-category are positional — a swapped key names no bucket")
    }

    /// The filter matches on BOTH halves: a sub-category name can recur across categories, so
    /// filtering on the sub-category alone would leak the other category's rows in.
    @Test("Filtering keeps exactly the bucket's rows; nil keeps everything")
    func filterApplication() {
        let rows = [row("Armistices", category: "Warfare", subcategory: "General"),
                    row("Exports", category: "Trade", subcategory: "General"),
                    row("Berlin blockade", category: "Warfare", subcategory: "Cold War")]
        let filter = SubjectIndexGrouping.GroupFilter(
            category: "Warfare", subcategory: "General", label: "Warfare · General")
        #expect(SubjectIndexGrouping.filtered(rows, by: filter).map(\.name) == ["Armistices"], """
            "Trade · General" shares the sub-category and must not leak in; "Warfare · Cold War" \
            shares the category and must not either.
            """)
        #expect(SubjectIndexGrouping.filtered(rows, by: nil).count == rows.count,
                "no active narrowing shows the whole catalogue")
    }

    /// Every bucket key the vocabulary can mint resolves against the shipped catalogue — the two
    /// artifacts (`subject-bucket` vocabulary and subject catalogue) come from the same drop, so a
    /// mintable key that cannot land would mean the sender and this resolver disagree about the
    /// durable form itself.
    @MainActor
    @Test("Every mintable vocabulary key lands on the shipped catalogue")
    func everyVocabularyKeyLands() throws {
        let index = try #require(DocumentSubjectStore.shared)
        let vocabulary = index.bucketVocabulary
        let rows = index.subjectCatalogue.map {
            SubjectIndexGrouping.SubjectIndexRow(
                ref: $0.ref, name: $0.name, category: $0.category, subcategory: $0.subcategory,
                documentCount: $0.documentCount, volumeCount: $0.volumeCount)
        }
        #expect(vocabulary.buckets.count > 100,
                "the shipped vocabulary has 106 buckets; the fixture is broken")
        for id in vocabulary.buckets.indices {
            let key = try #require(vocabulary.key(at: id))
            let filter = SubjectIndexGrouping.groupFilter(forCategoryKey: key, rows: rows)
            #expect(filter != nil, """
                vocabulary bucket \(id) (\(vocabulary.buckets[id].label)) minted key \
                \(key.replacingOccurrences(of: "\u{1F}", with: "␟")) that no catalogue row answers
                """)
            #expect(SubjectIndexGrouping.filtered(rows, by: filter).isEmpty == false,
                    "bucket \(id) resolved but filters to an empty index")
        }
    }

    // MARK: Arrivals replace the reader's narrowing (#1365)

    /// The durable key of the Cold War area in the fixture below.
    private static let coldWarKey = "Warfare\u{1F}Cold War"

    /// #1365's own shape, from the shipped catalogue: six topics in Warfare · Cold War, of which a
    /// search for "Berlin" matches one, plus one topic in another area.
    private var coldWarRows: [SubjectIndexGrouping.SubjectIndexRow] {
        ["Berlin crisis", "Cold War", "Detente", "German reunification debate",
         "Mutual and Balanced Force Reductions (1973–1989)", "Truman Doctrine"]
            .map { row($0, category: "Warfare", subcategory: "Cold War") }
            + [row("Agriculture", category: "Global Issues", subcategory: "Food")]
    }

    /// What a reader leaves behind before an arrival: a search, a chip for ANOTHER area, and an open
    /// sheet. Every field is set, so a landing that keeps any one of them fails the whole-value
    /// comparison each arrival test makes.
    private func busyState(_ rows: [SubjectIndexGrouping.SubjectIndexRow]) throws
        -> SubjectIndexGrouping.IndexState {
        let food = try #require(SubjectIndexGrouping.groupFilter(
            forCategoryKey: "Global Issues\u{1F}Food", rows: rows))
        let open = try #require(rows.first { $0.name == "Agriculture" })
        return .init(query: "Berlin", groupFilter: food, selected: open)
    }

    /// The issue's reproduction, through the same three calls the view draws from: the list's
    /// sections, the chip's caption, and the landing. Before #1365 the landing kept "Berlin", so
    /// the list showed one topic under a chip that counted six.
    @Test("A .group arrival over a search lists the whole area, and the chip counts what is listed")
    func groupArrivalListsTheWholeArea() throws {
        let rows = coldWarRows
        var state = SubjectIndexGrouping.IndexState(query: "Berlin")
        #expect(SubjectIndexGrouping.sections(from: rows, query: state.query)
            .flatMap(\.subjects).map(\.name) == ["Berlin crisis"],
                "precondition: the search leaves one topic, the one whose sheet has the door")

        state.land(.group(categoryKey: Self.coldWarKey), rows: rows)
        let filter = try #require(state.groupFilter, "the area key is valid and must land")
        let listed = SubjectIndexGrouping.sections(
            from: SubjectIndexGrouping.filtered(rows, by: filter), query: state.query)
            .flatMap(\.subjects)
        #expect(state.query.isEmpty, """
            The landing kept the search "\(state.query)". The reader asked for every topic in the \
            area and got back the one they already had (#1365).
            """)
        #expect(listed.count == 6, "the area holds six topics; the list shows \(listed.count)")
        #expect(SubjectIndexGrouping.groupFilterCaption(
            filter, areaRows: SubjectIndexGrouping.filtered(rows, by: filter), query: state.query)
            == "Subject area: Cold War — 6 subjects")
    }

    /// One fixture per case of `SubjectExplorerRequest`, each from the same busy state.
    @Test("A .group arrival keeps nothing but its own area")
    func groupArrivalReplacesEverything() throws {
        let rows = coldWarRows
        var state = try busyState(rows)
        state.land(.group(categoryKey: Self.coldWarKey), rows: rows)
        let coldWar = SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey, rows: rows)
        #expect(state == .init(query: "", groupFilter: coldWar, selected: nil), """
            Got \(state). A topic-area arrival replaces the reader's search, their chip for another \
            area and any open sheet with the area it names — the index lands as a fresh one would.
            """)
    }

    @Test("An .all arrival clears the search, the chip and the sheet")
    func allArrivalClearsEverything() throws {
        let rows = coldWarRows
        var state = try busyState(rows)
        state.land(.all, rows: rows)
        #expect(state == .init(), """
            Got \(state). The whole-index door must show the whole index — an "all topics" hand-off \
            that keeps a chip or a search lands somewhere the reader did not ask to go (#1365).
            """)
    }

    @Test("A .subject arrival opens that subject over the whole index")
    func subjectArrivalOpensOnlyThatSubject() throws {
        let rows = coldWarRows
        var state = try busyState(rows)
        let detente = try #require(rows.first { $0.name == "Detente" })
        state.land(.subject(ref: detente.ref, name: detente.name), rows: rows)
        #expect(state == .init(query: "", groupFilter: nil, selected: detente), """
            Got \(state). The subject's sheet opens over the whole index, so dismissing it does not \
            reveal a search or an area the reader never chose on this visit.
            """)
    }

    /// The fallback branches: a payload that cannot be resolved lands as `.all` does, which is the
    /// honest arrival state `SubjectExplorerRequest.all` documents.
    @Test("A .group arrival whose key names no loaded area lands as .all")
    func staleGroupKeyLandsAsAll() throws {
        let rows = coldWarRows
        var state = try busyState(rows)
        state.land(.group(categoryKey: "Warfare\u{1F}World War II"), rows: rows)
        #expect(state == .init(), "a stale key must not keep the old chip or search; got \(state)")
    }

    @Test("A .subject arrival whose ref names no loaded subject lands as .all")
    func staleSubjectRefLandsAsAll() throws {
        let rows = coldWarRows
        var state = try busyState(rows)
        state.land(.subject(ref: "rec-no-such-subject", name: "No such subject"), rows: rows)
        #expect(state == .init(), "a stale ref must not keep the old sheet, chip or search; got \(state)")
    }

    /// The view lands an arrival when the host's waiting `Arrival` CHANGES. The same door taken twice
    /// sends an equal request, so two deliveries of it must still be two different values — the
    /// identity that keeps "an equal hand-off is a change" from resting on the slot being emptied.
    /// `TopicIndexArrivalTests` drives the second tap on a device; this pins the value.
    @Test("Two deliveries of an equal request are two different arrivals")
    func equalRequestsAreDistinctArrivals() {
        let request = SubjectExplorerRequest.group(categoryKey: Self.coldWarKey)
        let first = SubjectIndexGrouping.Arrival(request)
        let second = SubjectIndexGrouping.Arrival(request)
        #expect(first.request == second.request)
        #expect(first != second, """
            Two hand-offs of \(request) compare equal, so `.onChange(of: host.pending)` would not \
            fire for the second where the slot still held the first (#1365).
            """)
        #expect(first == SubjectIndexGrouping.Arrival(request, id: first.id),
                "one delivery must equal itself, or every render would re-land the index")
    }

    // MARK: The host holds the index's state (#1365 review)

    /// The host's state, driven the way the hosts and the index drive it: a hand-off is posted, the
    /// index lands it, the reader narrows what landed, and `landPending(rows:)` is called again
    /// with nothing waiting — what a NEW index's `load()` does when it mounts on the same host (the
    /// iPad two-pane's Back from a covering volume, or the layout crossing its gate). That second
    /// call must land nothing and leave what the reader left. It fails two ways, both inside
    /// `HostState`: a slot `landPending` never empties (the second call lands the delivery again,
    /// over the reader's search — the first version's defect, which review round 1 fixed), and a
    /// `landPending` that resets `index` when nothing is waiting.
    ///
    /// It drives `HostState` alone, so it cannot see an index VIEW that keeps its own `IndexState`
    /// instead of binding to the host's — round 1's shape, which took the reader's area away on the
    /// iPad's Back. Such a view starts empty on a re-mount while this value survives untouched, and
    /// this test passes. The guard for that is
    /// `TopicIndexArrivalTests.testBackFromAVolumeKeepsTheAreaAndTheSearch` run on an iPad
    /// two-pane; on an iPhone it is a control that passes either way, and CLAUDE.md gives both
    /// commands. In this target such a view fails only by chance: if it stops calling
    /// `host.landPending(rows: rows)`, which `macTopicsWindowRoutesThroughTheRule` reads for
    /// another reason.
    @Test("A delivery lands once, and a re-mounted index shows what the reader left")
    func aDeliveryLandsOnceAndAReMountRestores() throws {
        let rows = coldWarRows
        let detente = try #require(rows.first { $0.name == "Detente" })
        let coldWar = SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey, rows: rows)
        let deliveries: [(request: SubjectExplorerRequest, lands: SubjectIndexGrouping.IndexState)] = [
            (.group(categoryKey: Self.coldWarKey), .init(groupFilter: coldWar)),
            (.subject(ref: detente.ref, name: detente.name), .init(selected: detente)),
        ]
        for delivery in deliveries {
            var host = SubjectIndexGrouping.HostState()
            host.post(delivery.request)
            let landed = host.landPending(rows: rows)
            #expect(landed, "\(delivery.request) was posted and must land")
            #expect(host.index == delivery.lands, "\(delivery.request) landed as \(host.index)")
            #expect(host.pending == nil, """
                Landing \(delivery.request) left it waiting, so the next index this host mounts lands \
                it again, over whatever the reader has done since.
                """)

            // The reader closes any sheet and searches inside what landed.
            host.index.selected = nil
            host.index.query = "Berlin"
            let left = host.index

            // A re-mount: the new index's load() lands whatever is waiting — which is nothing.
            let relanded = host.landPending(rows: rows)
            #expect(!relanded,
                    "a re-mount after \(delivery.request) landed took something from an empty slot")
            #expect(host.index == left, """
                A re-mounted index after \(delivery.request) shows \(host.index), not what the reader \
                left (\(left)) — the iPad two-pane's Back would lose the area and the search.
                """)
        }
    }

    /// Browse's Topics row hands nothing off, so it must RESET the host's state — the area the last
    /// door landed and the search typed inside it — as well as select the index. Both paths: from
    /// another level, and with the index ALREADY the level on screen, which only the iPad two-pane
    /// allows (its list pane stays beside the index), where the path assignment is equal and the
    /// same index view stays, so the reset is all that can tell it to show the whole index.
    @Test("Browse's Topics row opens the whole index, whatever the host held")
    @MainActor
    func topicsRowOpensTheWholeIndex() throws {
        let rows = coldWarRows
        let from: [[BrowserViewModel.BrowserLevel]] = [[.people], [.subjects]]
        for path in from {
            let vm = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: []),
                                      tagStore: VolumeLevelTagStore(),
                                      downloadManager: nil, indexingPipeline: nil)
            vm.topicIndex.post(.group(categoryKey: Self.coldWarKey))
            vm.topicIndex.landPending(rows: rows)
            vm.topicIndex.index.query = "Berlin"
            #expect(vm.topicIndex.index.groupFilter != nil, "precondition: the door landed an area")
            vm.navigationPath = path

            vm.openTopicIndex()
            #expect(vm.navigationPath == [.subjects], "the row must show the index; path \(vm.navigationPath)")
            #expect(vm.topicIndex == .init(), """
                Browse ▸ Subjects, tapped from \(path), opened the index as \(vm.topicIndex) — the \
                last door's area and the reader's search, where the row asks for the whole index.
                """)
        }
    }

    /// The rule both hosts call when they consume a hand-off — the macOS Topics window's `consume()`
    /// as well as Browse's drain. An equal request posted twice must be two different slot values,
    /// even when the index never took the first, or `.onChange(of: host.pending)` misses the second.
    @Test("Posting is a new delivery every time, taken or not")
    func postingIsANewDeliveryEveryTime() {
        let request = SubjectExplorerRequest.group(categoryKey: Self.coldWarKey)
        var host = SubjectIndexGrouping.HostState()
        host.post(request)
        let first = host.pending
        #expect(first?.request == request)

        host.post(request)
        #expect(host.pending?.request == request)
        #expect(host.pending != first, """
            A second post of \(request), before the index took the first, left the slot unchanged, \
            so a live index would not see it and the door would do nothing the second time (#1365).
            """)
    }

    /// The macOS Topics window has no test target (`FRUSExplorerTests` is iOS-only), so its host
    /// cannot be driven. This reads the one path it has: its `consume()` posts through
    /// ``SubjectIndexGrouping/HostState/post(_:)`` (pinned above) into the state its `body` binds
    /// the index to, and the index lands that state's slot through `HostState.landPending(rows:)` —
    /// which calls `IndexState.land(_:rows:)` — from `load()` and from its
    /// `.onChange(of: host.pending)`. Each assertion is scoped to the one call it names, by
    /// balanced braces, never to a window of text.
    @Test("The macOS Topics window routes its hand-off through post and land")
    func macTopicsWindowRoutesThroughTheRule() throws {
        let app = try Self.appSource("App/FRUSExplorerApp.swift")
        let host = try Self.block(after: "private struct SubjectExplorerWindowContent: View", in: app)
        let consume = try Self.block(after: "private func consume()", in: host)
        #expect(consume.contains("topics.post(payload)"), """
            The macOS Topics window's consume() no longer posts through HostState.post, so nothing \
            guarantees each hand-off a new identity: consume() reads
            \(consume)
            """)
        // A statement that assigns the state or a member of it. The `@State` declaration starts
        // with its attribute, so it is not one.
        let assignments = host.components(separatedBy: "\n")
            .filter { $0.range(of: #"^\s*(self\.)?topics(\.\w+)*\s*=[^=]"#,
                               options: .regularExpression) != nil }
        #expect(assignments.isEmpty, """
            The window assigns its state directly, around post(_:): \(assignments)
            """)
        let body = try Self.block(after: "var body: some View", in: host)
        #expect(body.contains("SubjectIndexView(host: $topics)"),
                "the window's index must be bound to the state consume() posts into; body reads \(body)")

        let index = try Self.appSource("Browser/SubjectIndexView.swift")
        let land = try Self.block(after: "private func landPendingArrival()", in: index)
        #expect(land.contains("host.landPending(rows: rows)"),
                "the index must land the host's slot through landPending(rows:); it reads \(land)")
        let load = try Self.block(after: "private func load()", in: index)
        #expect(load.contains("landPendingArrival()"), "load() must land a waiting delivery; it reads \(load)")
        let observer = try Self.block(after: ".onChange(of: host.pending)", in: index)
        #expect(observer.contains("landPendingArrival()"),
                "the arrival observer must land a delivery into a live index; it reads \(observer)")
    }

    /// The app's source file at `relative`, under `FRUSExplorer/`.
    private static func appSource(_ relative: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(relative),
                   encoding: .utf8)
    }

    /// The brace-balanced block that opens after the first occurrence of `declaration` — a
    /// struct's, a function's or a closure's own braces, and nothing past its closing one.
    private static func block(after declaration: String, in source: String) throws -> String {
        let start = try #require(source.range(of: declaration),
                                 "\(declaration) not found — did it move or get renamed?")
        let open = try #require(source[start.upperBound...].firstIndex(of: "{"),
                                "\(declaration) opens no block")
        var depth = 0
        var index = open
        while index < source.endIndex {
            switch source[index] {
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return String(source[open...index]) }
            default: break
            }
            index = source.index(after: index)
        }
        Issue.record("\(declaration)'s block never closes")
        return ""
    }

    // MARK: The chip counts what the list shows (#1365)

    /// Four forms, one fixture each: the whole area or part of it, one topic or several.
    @Test("With no search the chip counts the area, singular at one")
    func captionCountsTheWholeArea() throws {
        let rows = coldWarRows
        let coldWar = try #require(SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey,
                                                                    rows: rows))
        #expect(SubjectIndexGrouping.groupFilterCaption(
            coldWar, areaRows: SubjectIndexGrouping.filtered(rows, by: coldWar), query: "")
            == "Subject area: Cold War — 6 subjects")
        let food = try #require(SubjectIndexGrouping.groupFilter(
            forCategoryKey: "Global Issues\u{1F}Food", rows: rows))
        #expect(SubjectIndexGrouping.groupFilterCaption(
            food, areaRows: SubjectIndexGrouping.filtered(rows, by: food), query: "")
            == "Subject area: Food — 1 subject", "one subject is not \"1 subjects\"")
    }

    @Test("A search that hides topics makes the chip say how many of the area are listed")
    func captionSaysHowManyTheSearchLeaves() throws {
        let rows = coldWarRows
        let coldWar = try #require(SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey,
                                                                    rows: rows))
        let area = SubjectIndexGrouping.filtered(rows, by: coldWar)
        #expect(SubjectIndexGrouping.groupFilterCaption(coldWar, areaRows: area, query: "Berlin")
            == "Subject area: Cold War — 1 of 6 subjects", """
            The list shows one subject; a chip saying "6 subjects" over it is the contradiction #1365 \
            reports for a reader who types after landing.
            """)
        let food = try #require(SubjectIndexGrouping.groupFilter(
            forCategoryKey: "Global Issues\u{1F}Food", rows: rows))
        #expect(SubjectIndexGrouping.groupFilterCaption(
            food, areaRows: SubjectIndexGrouping.filtered(rows, by: food), query: "zzz")
            == "Subject area: Food — 0 of 1 subject", "the noun follows the area's size, which is one")
    }

    /// A search that matches every topic in the area hides nothing, so the chip keeps the plain
    /// form rather than reading "6 of 6".
    @Test("A search that hides nothing leaves the plain count")
    func captionIgnoresASearchThatHidesNothing() throws {
        let rows = coldWarRows
        let coldWar = try #require(SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey,
                                                                    rows: rows))
        #expect(SubjectIndexGrouping.groupFilterCaption(
            coldWar, areaRows: SubjectIndexGrouping.filtered(rows, by: coldWar), query: "cold war")
            == "Subject area: Cold War — 6 subjects",
                "\"cold war\" matches every row's sub-category, so all six are listed")
    }

    /// Grouped, through `.formatted()`. No area holds a thousand topics today (the three largest of
    /// the shipped 106 hold 24 each), so this is the only fixture that can see an ungrouped `%lld`.
    @Test("Counts are grouped")
    func captionGroupsLargeCounts() throws {
        let rows = (0..<1_000).map { row("Match \($0)", category: "Warfare", subcategory: "Cold War") }
            + (0..<200).map { row("Other \($0)", category: "Warfare", subcategory: "Cold War") }
        let filter = try #require(SubjectIndexGrouping.groupFilter(forCategoryKey: Self.coldWarKey,
                                                                   rows: rows))
        #expect(1_200.formatted() != "1200",
                "this platform's locale does not group, so the assertion below proves nothing")
        #expect(SubjectIndexGrouping.groupFilterCaption(filter, areaRows: rows, query: "match")
            == "Subject area: Cold War — \(1_000.formatted()) of \(1_200.formatted()) subjects")
        #expect(SubjectIndexGrouping.groupFilterCaption(filter, areaRows: rows, query: "")
            == "Subject area: Cold War — \(1_200.formatted()) subjects")
    }
}

// MARK: - SubjectExplorerRequestTests

/// Pins the payload shape (#1023) — specifically that the facet door cannot express a subject.
///
/// Version history:
///   1.0 — Session 2026-08-22: #1023
@Suite("Subject explorer request (#1023)")
struct SubjectExplorerRequestTests {

    /// It rides a macOS window's restoration payload, so it must survive a Codable round-trip.
    @Test("Every case round-trips through Codable")
    func casesRoundTrip() throws {
        for value: SubjectExplorerRequest in [.all, .group(categoryKey: "Warfare\u{1F}General"),
                                              .subject(ref: "rec1", name: "Berlin blockade")] {
            let data = try JSONEncoder().encode(value)
            #expect(try JSONDecoder().decode(SubjectExplorerRequest.self, from: data) == value)
        }
    }

    /// The distinction the sum type exists for: three doors, three amounts of knowledge. If this
    /// ever collapses to `(ref, name)`, the facet door has to invent a ref it does not possess.
    @Test("The cases carry different amounts of knowledge")
    func casesAreDistinct() {
        #expect(SubjectExplorerRequest.all != .group(categoryKey: "Warfare\u{1F}General"))
        #expect(SubjectExplorerRequest.group(categoryKey: "a") != .group(categoryKey: "b"))
        #expect(SubjectExplorerRequest.subject(ref: "r", name: "A")
                != .subject(ref: "r", name: "B"), """
            The name is part of identity, not decoration: it is the fallback half of the durable \
            key and what the filter chip shows.
            """)
    }
}


// MARK: - NarrowingCategoryTests

/// Pins #1040: a category is a heading, not a scope.
///
/// ## The measurements this rests on
/// - 7 of 13 categories select **all 552** volumes; the narrowest selects 438.
/// - No document-count threshold rescues them: at 20 documents per volume, seven still select
///   476–548. The taxonomy's top level describes the series rather than partitioning it.
/// - `General` sub-categories reach a **median 542 of 552** — so unfolding them, the obvious way to
///   keep every category non-empty, would move a control that cannot narrow one level down.
/// - Non-`General` sub-categories reach a median **162**. That is the grain that narrows, and it is
///   what the menus now offer.
///
/// Version history:
///   1.0 — Session 2026-08-22: #1040
@Suite("Categories are headings, not scopes (#1040)")
struct NarrowingCategoryTests {

    @MainActor
    private func resolved() throws -> [String: [VolumeSubjectProfiles.ResolvedSubject]] {
        let index = try #require(DocumentSubjectStore.shared)
        return index.subjectsByVolume
    }

    /// The premise. If categories ever stopped saturating, this whole change would want revisiting
    /// rather than preserving.
    @MainActor
    @Test("Categories saturate, which is why they are not offered as scopes")
    func categoriesSaturate() throws {
        let map = try resolved()
        let all = ScopeFacets.categoryCatalog(resolvedByVolume: map)
        let corpus = map.count
        let saturating = all.filter { $0.volumeCount == corpus }.count
        #expect(saturating >= 5, """
            Only \(saturating) of \(all.count) categories select the whole corpus. Measured at 7 of \
            13 when this shipped; if categories have become discriminating, re-read #1040 before \
            keeping them out of the menus.
            """)
    }

    /// The rule itself: only categories with something under them that narrows.
    @MainActor
    @Test("Only categories with a non-General sub-category are offered")
    func onlyNarrowingCategoriesAreOffered() throws {
        let map = try resolved()
        let offered = ScopeFacets.narrowingCategories(resolvedByVolume: map)
        let all = ScopeFacets.categoryCatalog(resolvedByVolume: map)
        #expect(offered.count < all.count, """
            Every category is still offered (\(offered.count) of \(all.count)). Two of them — \
            Information Programs and Uncategorized — have only a folded `General` bucket, so with \
            no "All of X" row they would open onto an empty menu.
            """)
        for category in offered {
            #expect(!ScopeFacets.subCategoryCatalog(forCategory: category.label,
                                                    resolvedByVolume: map).isEmpty,
                    "\(category.label) is offered but has nothing under it")
        }
        let withheld = Set(all.map(\.label)).subtracting(offered.map(\.label))
        for label in withheld {
            #expect(ScopeFacets.subCategoryCatalog(forCategory: label,
                                                   resolvedByVolume: map).isEmpty,
                    "\(label) was withheld but has sub-categories a reader could have used")
        }
    }

    /// Why `General` was not unfolded instead — the alternative that would have kept every category
    /// non-empty. It fails on the same measurement the categories fail on.
    @MainActor
    @Test("General sub-categories are as saturating as the categories, so unfolding would not help")
    func generalWouldNotHelp() throws {
        let index = try #require(DocumentSubjectStore.shared)
        var generalReach: [Int] = []
        var specificReach: [Int] = []
        var byBucket: [String: Set<String>] = [:]
        for (volumeId, subjects) in index.subjectsByVolume {
            for subject in subjects {
                byBucket["\(subject.category)\u{1F}\(subject.subcategory)", default: []].insert(volumeId)
            }
        }
        for (key, volumes) in byBucket {
            if key.hasSuffix("\u{1F}\(ScopeFacets.generalSubcategory)") {
                generalReach.append(volumes.count)
            } else {
                specificReach.append(volumes.count)
            }
        }
        let generalMedian = generalReach.sorted()[generalReach.count / 2]
        let specificMedian = specificReach.sorted()[specificReach.count / 2]
        #expect(generalMedian > specificMedian * 2, """
            General rows reach a median \(generalMedian) against the specific rows' \
            \(specificMedian). Unfolding General was rejected because it moves a control that \
            cannot narrow one level down and renames it; if that gap has closed, the decision is \
            worth re-opening.
            """)
    }

    /// The menus must not offer a whole-category scope. A source scan, because the control is a
    /// SwiftUI Button inside a Menu and its absence is the deliverable.
    @Test("No scope surface offers an All-of-category row")
    func noSurfaceOffersWholeCategory() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        for path in ["FRUSExplorer/SeriesAnalytics/SeriesScopeBar.swift",
                     "FRUSExplorer/Analytics/AnalyticsChartChrome.swift",
                     "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                     "FRUSExplorer/Search/SearchFilterView.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(!source.contains("wholeCategory"), """
                \(path) still offers an "All of <category>" row. Measured, that selects 438–552 of \
                552 volumes — a control that cannot narrow, under copy promising a filter.
                """)
            #expect(source.contains("narrowingCategories"), """
                \(path) builds its category list from something other than the shared rule. That \
                rule is one function precisely because the last per-site enumeration in this area \
                was written five times and three disagreed (#1022).
                """)
        }
    }
}

// MARK: - DocumentTopicRowTests

/// Pins the document-level topics row (#308) — and the measurements that chose its shape.
///
/// D1 retired the document-view Subjects section and specified the replacement be "a separate view,
/// not an accordion". Both halves are now discharged: the separate view shipped as the Topic Index
/// (#1023), and the owner explicitly overruled the accordion clause on 2026-08-22.
///
/// Version history:
///   1.0 — Session 2026-08-22: #308
@Suite("Document topics row (#308)")
struct DocumentTopicRowTests {

    /// Why the row is a FLAT chip list and not `hierarchy(forDocument:)`. If documents ever start
    /// spanning several categories routinely, grouping becomes worth its cost and this is the
    /// measurement that would say so.
    @MainActor
    @Test("Most documents' topics sit in one or two categories, so grouping would be overhead")
    func groupingWouldBeOverhead() throws {
        let index = try #require(DocumentSubjectStore.shared)
        var single = 0, total = 0, spans: [Int] = []
        for volumeId in index.taggedVolumeIds.prefix(60) {
            for row in index.bucketRows(forVolume: volumeId) {
                let key = DocumentKey(volumeId: volumeId, documentId: row.documentId)
                let categories = Set(index.subjects(forDocument: key).map(\.category))
                guard !categories.isEmpty else { continue }
                total += 1
                spans.append(categories.count)
                if categories.count == 1 { single += 1 }
            }
        }
        #expect(total > 1_000, "the sample must be large enough to mean something")
        let singleShare = Double(single) / Double(total)
        #expect(singleShare > 0.25, """
            Only \(Int(singleShare * 100))% of documents keep their topics in one category. Measured \
            at 36.7% corpus-wide when the flat row was chosen; if documents now span categories \
            routinely, `hierarchy(forDocument:)` starts earning its cost.
            """)
        #expect(spans.sorted()[spans.count / 2] <= 3, "the median document spans few categories")
    }

    /// The cut at five. Chosen because it shows 81.7% of documents in full; this pins that the
    /// figure still holds, since a cut that truncated most documents would be the wrong shape.
    @MainActor
    @Test("A five-chip cut shows most documents in full")
    func fiveChipCutCoversMostDocuments() throws {
        let index = try #require(DocumentSubjectStore.shared)
        var within = 0, total = 0, maxSeen = 0
        for volumeId in index.taggedVolumeIds.prefix(60) {
            for row in index.bucketRows(forVolume: volumeId) {
                let key = DocumentKey(volumeId: volumeId, documentId: row.documentId)
                let count = index.subjects(forDocument: key).count
                guard count > 0 else { continue }
                total += 1
                maxSeen = max(maxSeen, count)
                if count <= 5 { within += 1 }
            }
        }
        let share = Double(within) / Double(total)
        #expect(share > 0.7, """
            A five-chip cut shows \(Int(share * 100))% of documents in full — measured at 81.7% \
            corpus-wide. Below about 70% the cut is hiding the common case rather than the tail.
            """)
        #expect(maxSeen > 20, """
            The richest document in this sample carries \(maxSeen) topics, so the "+N more" path is \
            exercised by real data rather than only in principle.
            """)
    }

    /// Chips arrive most-distinctive-first, which is the whole reason a five-chip cut is defensible:
    /// what survives it is what narrows.
    @MainActor
    @Test("Chips arrive IDF-descending, so the cut keeps the informative topics")
    func chipsAreMostDistinctiveFirst() throws {
        let index = try #require(DocumentSubjectStore.shared)
        var checked = 0
        for volumeId in index.taggedVolumeIds.prefix(30) {
            for row in index.bucketRows(forVolume: volumeId) {
                let subjects = index.subjects(
                    forDocument: DocumentKey(volumeId: volumeId, documentId: row.documentId))
                guard subjects.count > 1 else { continue }
                let scores = subjects.map(\.score)
                #expect(scores == scores.sorted(by: >), """
                    A document's topics are not IDF-descending. The row shows only the first five, \
                    so an unsorted list would cut the informative topics and keep the generic ones.
                    """)
                checked += 1
                if checked > 200 { return }
            }
        }
        #expect(checked > 50)
    }

    /// The row must be ABSENT, not empty, on the quarter of the corpus with no topics.
    @Test("The rail withholds the section rather than showing an empty one")
    func rowIsWithheldWhenEmpty() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/DocumentView/ResearchRailView.swift"),
            encoding: .utf8)
        #expect(source.contains("if !topics.isEmpty {"), """
            The topics accordion must render nothing when a document has none. 78,537 documents — \
            24.8% of the corpus — carry no topics, so an empty state there is furniture on one \
            document in four.
            """)
        #expect(source.contains("frus.document.researchPanel.subjects"), """
            The expansion key C1 orphaned should be reused, so a reader who had this section open \
            before D1 retired it still does.
            """)
    }
}

// MARK: - SubjectDataCaptionTests

/// Holds the one caption the subject surfaces carry (#1905; the plan of record's decision 135).
///
/// ## What was wrong
/// The Office of the Historian's subject data, matched to documents by name before the app reads
/// it, was explained five ways — "detected automatically from the text", "inferred from the text",
/// "experimental enrichment data", "assigned", "detected topics … matched by name" — and named
/// seven, *Detected Topic* among them, which says the app does the detecting. The owner renamed it
/// *Subjects* on 2026-11-15 and set one caption, which credits the Office and claims no review of
/// the data either way.
///
/// ## What these pin
/// The caption's text, which is a language pin and so an advisory reminder (decision 9): an edit to
/// the wording edits it here too, with the owner's reason beside it. Then that each surface that
/// explained the data joins the caption to its own sentence on the side its account stood, and the
/// facet panel shows it alone, as do the two surfaces the owner added (a volume's Top subjects and
/// the person sheet's Subjects); and that no string the app or the kit ships uses a retired name or
/// account again. That last scan reads `FRUSCoreKit/` with `FRUSExplorer/` (``AppSourceTree``),
/// since Related's label is the kit's; measured on the tree before #1905, it finds 37 strings.
///
/// Version history:
///   1.0 — 2026-11-15: #1905 (L15)
///   1.1 — 2026-12-03: L94 (B2) — the Mac's volume column gives its header its height first
@Suite("The subject data's one caption (#1905)")
struct SubjectDataCaptionTests {

    /// The repository root, from this file's place in it.
    private static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()

    /// A source file under `FRUSExplorer/`.
    ///
    /// - Parameter path: The path under `FRUSExplorer/`.
    /// - Returns: The file's text.
    private static func appSource(_ path: String) throws -> String {
        try String(contentsOf: repoRoot.appendingPathComponent("FRUSExplorer").appendingPathComponent(path),
                   encoding: .utf8)
    }

    @Test("The caption is the owner's, word for word")
    func captionIsTheOwners() {
        // Decision 135's text, set by the owner on 2026-11-15: it credits the Office, says the data
        // is experimental and not published, and names no reviewer. A change to it is the owner's.
        #expect(SubjectDataCaption.text == "Experimental subject data from the Office of the Historian, not published on history.state.gov. Subjects are matched to documents by name in the text; they are not editorial headings from the FRUS publication process, so some are wrong.")
    }

    @Test("A surface's sentence joins the caption with one space, on the side its account stood")
    func joinsWithOneSpace() {
        let caption = SubjectDataCaption.text
        #expect(SubjectDataCaption.leading("Most distinctive first.") == caption + " Most distinctive first.")
        #expect(SubjectDataCaption.trailing("Counts describe the series.") == "Counts describe the series. " + caption)
    }

    /// Each surface that gave an account of the data: its file, the side its account stood on, and
    /// the key of the sentence it keeps.
    private static let surfaces: [(path: String, join: String, key: String)] = [
        ("DocumentView/ResearchRailView.swift", "leading", "panel.subjects.caveat"),
        ("Search/SearchFilterView.swift", "leading", "search.subject.facet.footer"),
        ("Search/SearchFilterView.swift", "leading", "search.subject.facet.picker.footer"),
        ("Browser/SubjectIndexView.swift", "trailing", "subjects.index.coverage.v2.one"),
        ("Browser/SubjectIndexView.swift", "trailing", "subjects.detail.footer"),
        ("Browser/VolumeSubjectsView.swift", "trailing", "browser.volume.subjectVolumes.archival.footer.one"),
        // Gave no account before #1905; the owner asked for the caption here too.
        ("Browser/PersonIndexView.swift", "trailing", "people.detail.subjects.note"),
    ]

    @Test("Every surface that explained the data joins its sentence to the caption")
    func everySurfaceCarriesTheCaption() throws {
        for surface in Self.surfaces {
            let source = try Self.appSource(surface.path)
            let call = "SubjectDataCaption.\(surface.join)("
            // The surface's key is the first localized string inside the call. Row L139 (#2229) put two of them inside
            // a `CountCopy.phrase(` for their singulars, so the window reaches past its count and indentation.
            let carried = source.ranges(of: call).contains { range in
                source[range.upperBound...].prefix(240).contains("localized: \"\(surface.key)\"")
            }
            #expect(carried, """
                \(surface.path) shows \(surface.key) without \(call)…). Every surface that explains \
                the subject data carries the one caption, where its old account stood.
                """)
        }
        let facets = try Self.appSource("Search/FacetPanelView.swift")
        #expect(facets.contains("Text(SubjectDataCaption.text)"),
                "the facet panel's Subjects section must show the caption, where its own account stood")
        let volumePage = try Self.appSource("Browser/VolumeSubjectsView.swift")
        #expect(volumePage.contains("if showsCaption && !groups.isEmpty {") && volumePage.contains("Text(SubjectDataCaption.text)"),
                "a volume's Top subjects must show the caption under the subjects it describes")
        // The Mac caps the block's height and scrolls inside it, so its caption is drawn below the
        // capped scroll view: inside it, the walk found it hidden under a tall profile's groups.
        let macBrowser = try Self.appSource("App/MacCorpusBrowserWindow.swift")
        let chips = try #require(macBrowser.range(of: "VolumeSubjectsChips(volume: volume, showsCaption: false)"),
                                 "the Mac's Top subjects block must take the caption out of the capped chips")
        let afterCap = try #require(macBrowser[chips.upperBound...].range(of: ".scrollDisabled(naturalHeight <= cap)"))
        let below = String(macBrowser[afterCap.upperBound...].prefix(1_000))
        #expect(below.contains("Text(SubjectDataCaption.text)"),
                "the Mac's Top subjects block must draw the caption below its capped scroll view")
        // Measured in the check copy: fixed in size there, the caption raised the window's minimum
        // height to the caption wrapped at no width, and the volume page drew nothing.
        let caption = try #require(below.range(of: "Text(SubjectDataCaption.text)"))
        #expect(!below[caption.upperBound...].prefix(200).contains(".fixedSize("),
                "the Mac's caption sits in a column that does not scroll, so it must not be fixed in size")
        #expect(!facets.contains("\"facets.subjects.provenance\""),
                "the facet panel's own account is the caption now, and its key is retired")
    }

    /// L94 (B2 of the owner's Mac sitting of 2026-12-03): at the Corpus Browser's 540-point minimum width the caption
    /// under an open Top subjects read one line, "…not publi…", losing "some are wrong", while the structure list below
    /// it had room. The column's `VStack` shared its height by each part's flexibility, and the caption is the one part
    /// of the header that can shorten. A harness of the column (540 × 600 and 700) gave it one line; with the header's
    /// layout priority, four, and at the window's least height the page still drew. No test runs the Mac's view, so
    /// this reads its source, as the caption's other pins do.
    ///
    /// Since L180 a third block, Tags, stands above Top subjects. The chips of both take the share `VolumeColumnRoom` gives
    /// them (`VolumeColumnRoomTests` has the figures), and the column answers for its own least height: passing its content's
    /// on, it stood the title 9 points up, under the toolbar, with two blocks open at the window's least height.
    @Test("The Mac's volume column gives its title, Tags and Top subjects their height first, so the caption wraps whole")
    func macColumnGivesTheHeaderItsHeightFirst() throws {
        let macBrowser = try Self.appSource("App/MacCorpusBrowserWindow.swift")
        let block = try #require(macBrowser.range(of: "BoundedSubjectsBlock(volume: volume, room: cap)"),
                                 "the Mac's volume column no longer draws Top subjects in the share it has")
        #expect(macBrowser[..<block.lowerBound].contains("BoundedTagsBlock(groups: tagGroups, room: cap, onChoose: onChooseTag)"),
                "Tags must stand above Top subjects, in the same share")
        let measured = try #require(macBrowser[block.upperBound...].range(of: "{ headerHeight = $0 }"),
                                    "the column no longer measures its header")
        #expect(macBrowser[block.upperBound..<measured.lowerBound].contains(".layoutPriority(1)"),
                "the column's header group must take its height first, or its caption is cut to a line")
        // And the structure keeps a row where the column is short, so the caption gives way only there.
        let phase = try #require(macBrowser[measured.upperBound...].range(of: "phaseContent\n"),
                                 "the column no longer draws its phase content")
        #expect(macBrowser[phase.upperBound...].prefix(120).contains(".frame(minHeight: Self.structureFloor)"),
                "the structure list must keep its floor under the header's priority")
        #expect(macBrowser[phase.upperBound...].prefix(1_000).contains(".frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)"),
                "without a least height of its own the column passes its content's on, and the title rides up under the toolbar")
    }

    /// The names and accounts #1905 retired, as a reader met them, lower-cased.
    private static let retired = [
        "detected topic", "detected-topic", "topics detected", "subjects detected", "assigned topics",
        "enrichment data", "inferred from the text", "detected automatically", "topic index",
        "topic area", "topic-area", "shared topics", "browse all topics", "search topics",
        "topics unavailable",
    ]

    @Test("No string the app or the kit ships uses a retired name or account")
    func noRetiredWording() throws {
        let alternation = Self.retired.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        let literal = try NSRegularExpression(pattern: #""[^"]*("# + alternation + #")[^"]*""#,
                                              options: [.caseInsensitive])
        var found: [String] = []
        let files = AppSourceTree.swiftFiles(in: Self.repoRoot)
        #expect(files.count > 500, "the walk found \(files.count) files; did the folders move?")
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for (index, line) in text.components(separatedBy: "\n").enumerated() {
                // Comments may name the old words, which is how they record what changed.
                if line.trimmingCharacters(in: .whitespaces).hasPrefix("//") { continue }
                if literal.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil {
                    found.append("\(file.deletingLastPathComponent().lastPathComponent)/\(file.lastPathComponent):\(index + 1)")
                }
            }
        }
        #expect(found.isEmpty, """
            These strings use a name or an account #1905 retired. The data is *Subjects*, and the one \
            account of it is `SubjectDataCaption.text`: \(found.joined(separator: ", "))
            """)
    }
}

// MARK: - SubjectSheetDoorOrderTests

/// A subject's sheet puts its two doors above *Covering volumes* (L38, #1931, decision 220).
///
/// #1931 read the Mac's sheet as drawing no *All «area» subjects* door. In the check copy of `v2`
/// the door was built and drawn: its accessibility element was there, enabled, under
/// `subjects.detail.browseArea`. But the Mac's list measured a row only as it came on screen
/// (#2088, until L115's `measuresLastRows()`), so its first scroll to the end stopped 51 pt short
/// for *Berlin crisis*, whose six previewed volumes have one- and two-line titles, and the door
/// sat under the sheet's Done bar until a second scroll. The owner's choice was to move both doors
/// above the volume list on every platform, so they show when the sheet opens. The unit target
/// runs no Mac code; this reads the sheet's source, comments removed, and the check copy shows
/// the sheet itself.
///
/// Version history:
///   1.0 — L38 (#1931): initial implementation
///   1.1 — L115 (#2088): the short first scroll is told in the past; the doors' order stays
@Suite("A subject's sheet: the doors above the covering volumes (#1931)")
struct SubjectSheetDoorOrderTests {

    @Test("Find documents and the area door come before Covering volumes in the sheet's list")
    func doorsComeBeforeTheVolumes() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Browser/SubjectIndexView.swift"),
                                encoding: .utf8)
        let code = NaturalLanguageReadinessScanTests.code(source)
        let sheet = try #require(code.range(of: "struct SubjectDetailSheet: View"), "no SubjectDetailSheet")
        let bodyStart = try #require(code.range(of: "var body: some View", range: sheet.upperBound..<code.endIndex),
                                     "SubjectDetailSheet has no body")
        let body = code[try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: bodyStart.upperBound))]
        let find = try #require(body.range(of: "findDocuments()"), "the sheet's body has no Find documents door")
        let area = try #require(body.range(of: "browseTopicArea(key)"), "the sheet's body has no area door")
        let volumes = try #require(body.range(of: "coveringVolumesSection"), "the sheet's body lists no covering volumes")
        #expect(find.lowerBound < volumes.lowerBound,
                "Find documents on this subject comes after Covering volumes, where the Mac's list can hide it")
        #expect(area.lowerBound < volumes.lowerBound,
                "All «area» subjects comes after Covering volumes, where the Mac's list can hide it")
        #expect(body.components(separatedBy: "coveringVolumesSection").count == 2,
                "the sheet draws its covering volumes more than once")
    }
}
