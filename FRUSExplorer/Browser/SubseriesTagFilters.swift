// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - SubseriesTagFilters

/// The tags a reader has chosen to narrow each subseries by, and the volumes they let through: the one rule behind
/// *Filter by Tag* in Browse on iPhone and iPad, and behind the Mac's Corpus Browser since row L180 (the owner's answer
/// 762).
///
/// The tags are the Office of the Historian's own, for people, places and topics, from each volume's TEI header. With two
/// chosen in a subseries, a volume must carry both. Each window's browser keeps its own in memory: nothing here is saved or
/// synced.
///
/// Version history:
///   1.0 — L180: moved out of `BrowserViewModel`, which kept the tags in a dictionary, so that the Mac shares the rule.
///          With it a tag chosen on a volume's page always lists that volume, on all three (the owner's answer 895)
public struct SubseriesTagFilters: Equatable, Sendable {

    /// The chosen tags' slugs, by subseries. One whose last tag was taken off keeps an empty set, which narrows nothing.
    private var chosen: [String: Set<String>] = [:]

    /// No tag chosen in any subseries.
    public init() {}

    /// Whether no subseries has a tag chosen, nor has had one that was only taken off.
    public var isEmpty: Bool { chosen.isEmpty }

    /// The slugs of the tags chosen in `subseries`, or `nil` where none has been.
    public subscript(subseries: String) -> Set<String>? {
        get { chosen[subseries] }
        set { chosen[subseries] = newValue }
    }

    /// Adds a tag to the ones `subseries` is narrowed by.
    ///
    /// - Parameters:
    ///   - slug: The tag.
    ///   - subseries: The subseries identifier.
    public mutating func choose(_ slug: String, in subseries: String) {
        chosen[subseries, default: []].insert(slug)
    }

    /// Narrows a volume's subseries by one of the volume's own tags, as a click on it on the volume's page does.
    ///
    /// Of the tags chosen there before, only the ones the volume has too stay beside it, so that the list always holds the
    /// volume. With *Cuba* chosen from another volume, *Laos* on 1961–63's Volume I, which isn't tagged *Cuba*, otherwise
    /// listed ten volumes and not Volume I (the hidden copy's walk, 2026-12-25).
    ///
    /// - Parameters:
    ///   - slug: The tag.
    ///   - volume: The volume whose page it was chosen on.
    public mutating func choose(_ slug: String, on volume: VolumeManifestEntry) {
        chosen[volume.subseries] = (chosen[volume.subseries] ?? []).intersection(volume.tags).union([slug])
    }

    /// Takes one tag off `subseries`.
    ///
    /// - Parameters:
    ///   - slug: The tag.
    ///   - subseries: The subseries identifier.
    public mutating func remove(_ slug: String, in subseries: String) {
        chosen[subseries]?.remove(slug)
    }

    /// Takes every tag off `subseries`.
    ///
    /// - Parameter subseries: The subseries identifier.
    public mutating func clear(_ subseries: String) {
        chosen.removeValue(forKey: subseries)
    }

    /// The volumes of `subseries` that carry every tag chosen in it, downloaded or not, and all its volumes while none is.
    ///
    /// It goes by each volume's own tags, and not by `VolumeLevelTagStore`'s index of the volumes that carry a tag, which is
    /// made from the catalogue alone: by that, a volume added from the reader's own file was never listed, even by a tag
    /// chosen on its own page. For the catalogue's volumes the two agree.
    ///
    /// - Parameters:
    ///   - subseries: The subseries identifier.
    ///   - volumes: The volumes the browser lists.
    /// - Returns: The volumes, in the order given.
    public func volumes(in subseries: String, of volumes: [VolumeManifestEntry]) -> [VolumeManifestEntry] {
        let tags = chosen[subseries] ?? []
        return volumes.filter { $0.subseries == subseries && tags.isSubset(of: $0.tags) }
    }
}

// MARK: - A volume's tags, in the order its page lists them

/// One category's tags on a volume's page: the Mac's Tags block draws a heading over each (L180).
struct VolumeTagGroup: Identifiable, Equatable {
    /// People, places or topics.
    let category: TagCategory
    /// The volume's tags in that category, by name.
    let tags: [VolumeLevelTag]

    var id: TagCategory { category }
}

extension VolumeLevelTagStore {

    /// A volume's tags as its page lists them: people, then places, then topics, each by name.
    ///
    /// - Parameter volume: The volume.
    /// - Returns: The tags the taxonomy knows.
    func tags(of volume: VolumeManifestEntry) -> [VolumeLevelTag] {
        tagGroups(of: volume).flatMap(\.tags)
    }

    /// The tags that a volume of `subseries` has, in the tag picker's order: by category, then by name.
    ///
    /// - Parameters:
    ///   - subseries: The subseries identifier.
    ///   - volumes: The volumes the browser lists.
    /// - Returns: The tags, each once.
    func entries(carriedIn subseries: String, of volumes: [VolumeManifestEntry]) -> [TagTaxonomyEntry] {
        let slugs = volumes.reduce(into: Set<String>()) { if $1.subseries == subseries { $0.formUnion($1.tags) } }
        return allEntries.filter { slugs.contains($0.slug) }
    }

    /// ``tags(of:)`` in their categories, without a category the volume has no tag in.
    ///
    /// - Parameter volume: The volume.
    /// - Returns: One group for each category the volume has a tag in, in the page's order.
    func tagGroups(of volume: VolumeManifestEntry) -> [VolumeTagGroup] {
        let byCategory = Dictionary(grouping: resolve(slugs: volume.tags), by: \.category)
        return TagCategory.allCases.compactMap { category in
            guard let tags = byCategory[category] else { return nil }
            return VolumeTagGroup(category: category, tags: tags.sorted { $0.displayName < $1.displayName })
        }
    }
}

// MARK: - SubseriesTagChoice

/// One subseries's tag filter as its bar and its tag picker read and change it, whichever window keeps the tags (L180).
///
/// iPhone and iPad's go through `BrowserViewModel`, whose choice of a tag also brings the reader to the subseries. The Mac's
/// change its window's own ``SubseriesTagFilters``, and the window decides where the reader goes.
///
/// Version history:
///   1.0 — L180: initial implementation
@MainActor
struct SubseriesTagChoice {
    /// Where the tags' names come from.
    let tagStore: VolumeLevelTagStore
    /// The tags the picker offers: the ones the subseries's volumes have, and no other, since any other lists nothing.
    let offered: () -> [TagTaxonomyEntry]
    /// The chosen tags' slugs. A closure, so that each view that reads it hears the tags change.
    let chosen: () -> Set<String>
    /// Adds a tag.
    let choose: (String) -> Void
    /// Takes one tag off.
    let remove: (String) -> Void
    /// Takes every tag off.
    let clear: () -> Void
}

extension SubseriesTagChoice {
    /// iPhone and iPad's: the view model's tags for `subseries`.
    init(vm: BrowserViewModel, subseries: String) {
        self.init(tagStore: vm.tagStore,
                  offered: { vm.tagStore.entries(carriedIn: subseries, of: vm.allVolumes) },
                  chosen: { vm.tagFilters[subseries] ?? [] },
                  choose: { vm.activateTagFilter(slug: $0, forSubseries: subseries) },
                  remove: { vm.removeTagFilter(slug: $0, forSubseries: subseries) },
                  clear: { vm.clearTagFilters(forSubseries: subseries) })
    }

    /// The Mac's: its window's tags for `subseries`.
    init(filters: Binding<SubseriesTagFilters>, subseries: String, volumes: [VolumeManifestEntry],
         tagStore: VolumeLevelTagStore) {
        self.init(tagStore: tagStore,
                  offered: { tagStore.entries(carriedIn: subseries, of: volumes) },
                  chosen: { filters.wrappedValue[subseries] ?? [] },
                  choose: { filters.wrappedValue.choose($0, in: subseries) },
                  remove: { filters.wrappedValue.remove($0, in: subseries) },
                  clear: { filters.wrappedValue.clear(subseries) })
    }
}
