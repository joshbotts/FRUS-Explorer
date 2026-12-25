// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - SubseriesTagFiltersTests

/// Tests for the rule that narrows a subseries by its volumes' tags, which Browse on iPhone and iPad and the Mac's Corpus
/// Browser share (row L180, the owner's answer 762). The Mac has no runtime tests, so the rule is held here by value, over
/// made-up volumes and over the shipped catalogue.
///
/// Version history:
///   1.0 — L180: initial implementation
@Suite("A subseries narrowed by its volumes' tags — the rule iPhone, iPad and the Mac share")
@MainActor
struct SubseriesTagFiltersTests {

    // MARK: Fixtures

    private func entry(_ volumeId: String, in subseries: String, tags: [String]) -> VolumeManifestEntry {
        VolumeManifestEntry(volumeId: volumeId, filename: "\(volumeId).xml", subseries: subseries, title: volumeId,
                            dateRange: DateRange(earliest: "1961-01-20", latest: "1963-11-22"), publicationDate: "1997",
                            status: .published, editors: [], generalEditor: nil, sizeBytes: 1, tags: tags)
    }

    private func tag(_ slug: String, _ name: String, _ category: TagCategory) -> TagTaxonomyEntry {
        TagTaxonomyEntry(slug: slug, displayName: name, category: category.rawValue, subcategory: "", parentSlug: nil,
                         description: nil)
    }

    /// Four volumes of 1961–63 and one of 1964–68, out of order by id, so that a list sorted by id would show.
    private var volumes: [VolumeManifestEntry] {
        [entry("frus1961-63v10", in: "1961-63", tags: ["cuba", "bay-of-pigs"]),
         entry("frus1961-63v05", in: "1961-63", tags: ["cuba", "berlin", "khrushchev"]),
         entry("frus1961-63v14", in: "1961-63", tags: ["berlin"]),
         entry("frus1961-63v01", in: "1961-63", tags: ["vietnam"]),
         entry("frus1964-68v32", in: "1964-68", tags: ["cuba"])]
    }

    private var store: VolumeLevelTagStore {
        VolumeLevelTagStore(taxonomyEntries: [
            tag("cuba", "Cuba", .places), tag("berlin", "Berlin", .places), tag("vietnam", "Vietnam", .places),
            tag("bay-of-pigs", "Bay of Pigs", .topics), tag("khrushchev", "Khrushchev, Nikita S.", .people),
        ], manifestEntries: volumes)
    }

    private func listed(_ filters: SubseriesTagFilters, in subseries: String = "1961-63") -> [String] {
        filters.volumes(in: subseries, of: volumes).map(\.volumeId)
    }

    // MARK: The rule

    @Test("No tag lists the whole subseries, one its volumes that carry it, two those that carry both")
    func eachTagNarrows() {
        var filters = SubseriesTagFilters()
        #expect(filters.isEmpty)
        #expect(listed(filters) == ["frus1961-63v10", "frus1961-63v05", "frus1961-63v14", "frus1961-63v01"],
                "the catalogue's order, and no volume of another subseries")

        filters.choose("cuba", in: "1961-63")
        #expect(listed(filters) == ["frus1961-63v10", "frus1961-63v05"])

        filters.choose("berlin", in: "1961-63")
        #expect(listed(filters) == ["frus1961-63v05"], "with two tags chosen a volume must carry both")
    }

    @Test("A tag no other volume of the subseries carries lists the one volume that does")
    func aTagOfOneVolume() {
        var filters = SubseriesTagFilters()
        filters.choose("vietnam", in: "1961-63")
        #expect(listed(filters) == ["frus1961-63v01"])
    }

    @Test("Tags that no volume carries together leave nothing, and the page says that nothing matches")
    func nothingLeft() {
        var filters = SubseriesTagFilters()
        filters.choose("vietnam", in: "1961-63")
        filters.choose("berlin", in: "1961-63")
        #expect(listed(filters).isEmpty)
        #expect(SubseriesVolumesHeader.text(count: 0) == "No Matching Volumes")
        #expect(EmptySubseriesReason.noMatch.sentence == "No volumes match the current filters.")

        // A tag that only another subseries's volume carries, which the picker doesn't offer (``SubseriesTagChoice/offered``).
        var other = SubseriesTagFilters()
        other.choose("berlin", in: "1964-68")
        #expect(listed(other, in: "1964-68").isEmpty)
    }

    @Test("Taking a tag off widens the list again, and clearing them lists the whole subseries")
    func tagsComeOff() {
        var filters = SubseriesTagFilters()
        filters.choose("cuba", in: "1961-63")
        filters.choose("berlin", in: "1961-63")
        filters.remove("berlin", in: "1961-63")
        #expect(listed(filters) == ["frus1961-63v10", "frus1961-63v05"])

        // The last one taken off by its ✕ narrows nothing, as Clear All does.
        filters.remove("cuba", in: "1961-63")
        #expect(listed(filters).count == 4)
        filters.choose("vietnam", in: "1961-63")
        filters.clear("1961-63")
        #expect(filters["1961-63"] == nil)
        #expect(listed(filters).count == 4)
    }

    /// A click on a volume's tag promises the volumes that share it, so the volume itself is always among them, whatever was
    /// chosen before, from another volume's page or the picker.
    @Test("A tag clicked on a volume's page keeps only the earlier tags the volume has, so the volume is always listed")
    func aClickedTagListsItsVolume() {
        let soviet = volumes[1], vietnam = volumes[3]
        var filters = SubseriesTagFilters()
        filters.choose("cuba", on: soviet)
        #expect(listed(filters) == ["frus1961-63v10", "frus1961-63v05"])
        filters.choose("berlin", on: soviet)
        #expect(filters["1961-63"] == ["cuba", "berlin"], "a second tag of the same volume narrows the list further")
        #expect(listed(filters) == ["frus1961-63v05"])

        filters.choose("vietnam", on: vietnam)
        #expect(filters["1961-63"] == ["vietnam"], "the volume has neither Cuba nor Berlin, and they would leave it out")
        #expect(listed(filters) == ["frus1961-63v01"])

        filters.choose("cuba", on: volumes[4])
        #expect(filters["1961-63"] == ["vietnam"], "a volume of another subseries leaves this one's tags alone")
        #expect(filters["1964-68"] == ["cuba"])
    }

    @Test("Each subseries keeps its own tags")
    func eachSubseriesKeepsItsOwn() {
        var filters = SubseriesTagFilters()
        filters.choose("berlin", in: "1961-63")
        #expect(listed(filters, in: "1964-68") == ["frus1964-68v32"], "a tag chosen in one subseries narrows no other")
        filters.choose("cuba", in: "1964-68")
        filters.clear("1961-63")
        #expect(filters["1964-68"] == ["cuba"], "clearing one leaves the other's")
    }

    /// The store's index of which volumes carry a tag is made from the catalogue the app ships with. A volume the reader added
    /// has tags of its own, from its file's header, and its page draws them.
    @Test("A volume added from the reader's own file is listed by its own tags")
    func aVolumeOfTheReadersOwn() {
        var own = entry("frus1961-63v98", in: "1961-63", tags: ["cuba"])
        own.provenance = .sideloaded
        #expect(!store.volumes(forTagSlug: "cuba").contains(own.volumeId), "the fixture's volume must not be in the store's index")
        var filters = SubseriesTagFilters()
        filters.choose("cuba", on: own)
        #expect(filters.volumes(in: "1961-63", of: volumes + [own]).map(\.volumeId)
                == ["frus1961-63v10", "frus1961-63v05", "frus1961-63v98"])
        filters.choose("berlin", in: "1961-63")
        #expect(filters.volumes(in: "1961-63", of: volumes + [own]).map(\.volumeId) == ["frus1961-63v05"])
    }

    /// iPhone and iPad's half of ``aClickedTagListsItsVolume()``: a chip on a volume's page, after a tag of another volume's.
    @Test("On iPhone and iPad too, a tag tapped on a volume's page lists that volume, whatever was chosen before")
    func aTappedTagListsItsVolume() {
        let vm = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: volumes), tagStore: store,
                                  downloadManager: nil, indexingPipeline: nil)
        vm.activateTagFilter(slug: "cuba", on: volumes[1])
        vm.navigationPath = [.catalogue, .volume(volumes[3])]
        vm.activateTagFilter(slug: "vietnam", on: volumes[3])
        #expect(vm.filteredVolumes(for: "1961-63").map(\.volumeId) == ["frus1961-63v01"])
        #expect(vm.navigationPath.count == 3, "from All Volumes, the subseries is pushed over the volume's page")
    }

    /// iPhone and iPad's page builds its list anew at each landing (`BrowserViewModel.tagLandings`), which opens it at its top.
    @Test("A tag tapped on a volume's page opens the subseries's list anew, and one chosen in the picker over it doesn't")
    func aTappedTagOpensTheListAnew() {
        let vm = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: volumes), tagStore: store,
                                  downloadManager: nil, indexingPipeline: nil)
        let group = SubseriesGroup(subseries: "1961-63", volumes: volumes.filter { $0.subseries == "1961-63" })
        vm.navigationPath = [.subseriesIndex, .subseries(group), .volume(volumes[1])]
        vm.activateTagFilter(slug: "cuba", forSubseries: "1961-63")
        #expect(vm.tagLandings == 1 && vm.navigationPath == [.subseriesIndex, .subseries(group)])
        vm.activateTagFilter(slug: "berlin", forSubseries: "1961-63")
        #expect(vm.tagLandings == 1, "the picker's: the reader is on the page already")
        #expect(vm.tagFilters["1961-63"] == ["cuba", "berlin"])
    }

    // MARK: The two platforms

    /// The bar and the picker reach the tags through ``SubseriesTagChoice``, made from the view model on iPhone and iPad and
    /// from the window's own tags on the Mac. The same steps through each must leave the same tags, and list the same volumes.
    @Test("The same choices leave the same list on iPhone and iPad and on the Mac")
    func bothPlatformsAgree() {
        let manifest = volumes
        let vm = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: manifest), tagStore: store,
                                  downloadManager: nil, indexingPipeline: nil)
        var window = SubseriesTagFilters()
        let binding = Binding(get: { window }, set: { window = $0 })
        let phone = SubseriesTagChoice(vm: vm, subseries: "1961-63")
        let mac = SubseriesTagChoice(filters: binding, subseries: "1961-63", volumes: manifest, tagStore: store)
        #expect(phone.offered().map(\.slug) == ["khrushchev", "berlin", "cuba", "vietnam", "bay-of-pigs"],
                "the picker offers the subseries's own tags, by category and then by name")
        #expect(mac.offered() == phone.offered())

        let steps: [(name: String, step: @MainActor (SubseriesTagChoice) -> Void, lists: Int)] = [
            ("nothing chosen", { _ in }, 4),
            ("Cuba", { $0.choose("cuba") }, 2),
            ("Berlin too", { $0.choose("berlin") }, 1),
            ("Cuba taken off", { $0.remove("cuba") }, 2),
            ("Vietnam added", { $0.choose("vietnam") }, 0),
            ("Clear All", { $0.clear() }, 4),
        ]
        for each in steps {
            each.step(phone)
            each.step(mac)
            #expect(phone.chosen() == mac.chosen(), "\(each.name)")
            let onPhone = vm.filteredVolumes(for: "1961-63").map(\.volumeId)
            #expect(onPhone == listed(window), "\(each.name)")
            #expect(onPhone.count == each.lists, "\(each.name)")
        }
    }

    // MARK: A volume's tags

    @Test("A volume's tags stand under people, places and topics, each by name, and an empty category has no heading")
    func tagsInTheirCategories() {
        let soviet = store.tagGroups(of: volumes[1])
        #expect(soviet.map(\.category) == [.people, .places], "no heading for a category without a tag")
        #expect(soviet.map { $0.tags.map(\.displayName) } == [["Khrushchev, Nikita S."], ["Berlin", "Cuba"]])
        #expect(store.tags(of: volumes[1]).map(\.slug) == ["khrushchev", "berlin", "cuba"],
                "iPhone and iPad's one row is the same tags in the same order")
        #expect(store.tagGroups(of: entry("frus1981-88v04", in: "1981-88", tags: [])).isEmpty)
    }

    // MARK: The shipped catalogue

    /// The figures the owner was given with the question (answer 762), and the one volume whose page has no Tags.
    @Test("In the shipped catalogue Cuba is on 19 of 1961–63's volumes, and one volume of the series has no tags")
    func theShippedCatalogue() throws {
        let manifest = ManifestStore().bundledEntries
        let tagStore = VolumeLevelTagStore()
        try #require(manifest.count > 500, "the catalogue did not load")

        var filters = SubseriesTagFilters()
        filters.choose("cuba", in: "1961-63")
        #expect(filters.volumes(in: "1961-63", of: manifest).count == 19)
        #expect(manifest.filter { $0.subseries == "1961-63" }.count == 27)

        #expect(tagStore.allEntries.count == 509)
        #expect(tagStore.entries(carriedIn: "1961-63", of: manifest).count == 211, "the other 298 would list nothing")

        #expect(manifest.filter { tagStore.tagGroups(of: $0).isEmpty }.map(\.volumeId) == ["frus1981-88v04"])
        let most = try #require(manifest.max { tagStore.tags(of: $0).count < tagStore.tags(of: $1).count })
        #expect(most.volumeId == "frus1977-80v02")
        #expect(tagStore.tagGroups(of: most).map(\.tags.count) == [3, 140, 11])
    }

    /// A tag's promise is the volumes that share it, so the one whose page it was chosen on is always among them.
    @Test("No tag on a volume's page leads to a list without the volume")
    func everyTagListsItsOwnVolume() throws {
        let manifest = ManifestStore().bundledEntries
        let tagStore = VolumeLevelTagStore()
        var tried = 0
        var missing: [String] = []
        for (subseries, volumes) in Dictionary(grouping: manifest, by: \.subseries) {
            for slug in Set(volumes.flatMap(\.tags)) {
                var filters = SubseriesTagFilters()
                filters.choose(slug, in: subseries)
                let listed = Set(filters.volumes(in: subseries, of: volumes).map(\.volumeId))
                // The rule until L180, by the store's index of the catalogue: the same volumes, for every tag.
                let indexed = Set(tagStore.volumes(forTagSlug: slug))
                #expect(listed == Set(volumes.map(\.volumeId)).intersection(indexed), "\(subseries) \(slug)")
                for volume in volumes where volume.tags.contains(slug) {
                    tried += 1
                    if !listed.contains(volume.volumeId) { missing.append("\(volume.volumeId) \(slug)") }
                }
                #expect(listed.count == volumes.filter { $0.tags.contains(slug) }.count, "\(subseries) \(slug)")
            }
        }
        #expect(missing.isEmpty)
        #expect(tried > 20_000, "the sweep reached \(tried) tags on volumes")
    }
}

// MARK: - VolumeColumnRoomTests

/// Tests for how the Mac's volume column shares its height among its open blocks and the volume's contents (row L180). The
/// column is Mac code, so only its arithmetic runs here; the check copy walks the column itself.
///
/// Version history:
///   1.0 — L180: initial implementation
@Suite("The Mac's volume column — what an open block of chips may take")
struct VolumeColumnRoomTests {

    /// The column's height at the window's least size, 540 by 492, less a title of two lines, and the figures the column
    /// passes: each block's title row, the caption under open subjects, and the two floors.
    private let least: CGFloat = 440 - 53, row: CGFloat = 41, caption: CGFloat = 58
    private let annotations: CGFloat = 64, contents: CGFloat = 60, line: CGFloat = 40
    /// The floor in the contents' place while the volume isn't on the Mac: the offer of its download, button and all.
    private let offer: CGFloat = 126

    private func cap(room: CGFloat, chips: Int, annotationsOpen: Bool = false, over floor: CGFloat? = nil) -> CGFloat {
        VolumeColumnRoom.chipsCap(room: room, openChips: chips, annotationsFloor: annotationsOpen ? annotations : nil,
                                  contentsFloor: floor ?? contents, least: line)
    }

    @Test("One open block takes no more than the contents do, and two or three no more than an equal share")
    func equalShares() {
        #expect(cap(room: 300, chips: 1) == 150)
        #expect(cap(room: 300, chips: 2) == 100)
        #expect(cap(room: 600, chips: 1, annotationsOpen: true) == 200)
        #expect(cap(room: 600, chips: 2, annotationsOpen: true) == 150)
    }

    @Test("At the window's least height every combination leaves the contents their floor")
    func theLeastHeight() {
        for tags in [false, true] {
            for subjects in [false, true] {
                for open in [false, true] where tags || subjects {
                    let room = least - 3 * row - (subjects ? caption : 0)
                    let chips = (tags ? 1 : 0) + (subjects ? 1 : 0)
                    let each = cap(room: room, chips: chips, annotationsOpen: open)
                    let left = room - each * CGFloat(chips) - (open ? annotations : 0)
                    #expect(each >= line && left >= contents,
                            "tags \(tags), subjects \(subjects), annotations \(open): \(each) each, and \(left) left")
                }
            }
        }
    }

    @Test("At the least height the offer of a volume's download fits whole under Tags, Top subjects, or both")
    func theDownloadOffer() {
        for (tags, subjects) in [(true, false), (false, true), (true, true)] {
            let room = least - 3 * row - (subjects ? caption : 0)
            let chips = (tags ? 1 : 0) + (subjects ? 1 : 0)
            let left = room - cap(room: room, chips: chips, over: offer) * CGFloat(chips)
            #expect(left >= offer, "tags \(tags), subjects \(subjects): \(left) left for the offer's \(offer)")
        }
        let underSubjects = least - 3 * row - caption
        #expect(underSubjects - cap(room: underSubjects, chips: 1) < offer, "the contents' own floor is too low for it")
    }

    @Test("A column too short for them all still gives each open block a heading and a line of chips")
    func neverUnderALine() {
        #expect(cap(room: 100, chips: 2, annotationsOpen: true) == line)
        #expect(cap(room: -400, chips: 1) == line, "the first pass, before the column is measured")
        #expect(cap(room: 1_000, chips: 0) == line, "no block of chips is open")
    }

    @Test("In a tall window the share is past the blocks' own cap, which then decides")
    func aTallWindow() {
        #expect(cap(room: 900 - 37 - 3 * row - caption, chips: 2, annotationsOpen: true) > 160)
        #expect(cap(room: 1_100 - 37 - 3 * row - caption, chips: 2, annotationsOpen: true) > 192)
    }
}
