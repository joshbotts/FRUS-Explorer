// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import SwiftData

// MARK: - BrowseScopeFilterState

/// What the "Browsing within" filter is doing right now (#1051 B-3, owner decision Q-3).
///
/// The filter is a LIVE REFERENCE — a scope UUID in UserDefaults, resolved against the
/// SwiftData store at render — so edits to the scope reflect immediately and a scope
/// deleted on another device becomes an explicit `.unavailable` state. The one behaviour
/// every state forbids is the #258 HIGH inversion: an empty or failed resolution must
/// NEVER fall through to the whole corpus under the scope's name. `.empty` and
/// `.unavailable` therefore filter to NOTHING, with the banner saying why.
enum BrowseScopeFilterState: Equatable {
    /// No filter — Browse shows the whole corpus.
    case inactive
    /// Filtering to the scope's manifest-resolvable members.
    case active(name: String, allowed: Set<String>)
    /// The scope exists but has no members this device's catalogue can show.
    case empty(name: String)
    /// The stored id resolves to no scope (deleted here or on another device).
    case unavailable
}

// MARK: - ScopeAxis

/// The custom-scopes browse axis's pure logic (#1051 B-3, A-5): filter resolution, the
/// hierarchy restriction, membership mutation, and the R-1 drill spec — split from the
/// views for testability (the Topic Index pattern).
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
///   1.1 — #1364: `subseriesTileCaption(volumes:state:)`, the corpus root's Subseries tile caption
///          under each filter state (moved here from `CorpusView`, which counted the series only)
///   1.2 — #1374, on merging #1364: the tile caption's counts through `CountCopy.volumes`
///   1.3 — row L101: a scope's spec names its scope in the page on an iPad (`namesItselfInPage`)
///   1.4 — row L110: `spokenRow(name:volumes:)`, a scope's row as VoiceOver reads it, its count through `CountCopy`
///          (`browser.scopes.row.a11y.v2`)
///   1.5 — row Copy-2a (the owner's answer 259): `rowCaption(volumes:lastModified:)`, the caption under a scope's
///          name in My Scopes, lifted from `ScopeIndexView` so a test can read it, its count through `CountCopy`
///          (`browser.scopes.row.caption.v2`; with no edit recorded, `CountCopy`'s phrase alone)
///   1.6 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
enum ScopeAxis {

    /// The scope's display name — scopes may legitimately be saved unnamed.
    ///
    /// - Parameter scope: The scope.
    /// - Returns: The name, or the untitled placeholder.
    static func displayName(_ scope: CustomVolumeScope) -> String {
        scope.name.isEmpty
            ? String(localized: "browser.scopes.untitled", defaultValue: "Untitled Scope")
            : scope.name
    }

    /// What VoiceOver reads for a scope's row in My Scopes: its name, then how many volumes it holds, "Berlin, 3
    /// volumes". The count is `CountCopy`'s, so one volume reads "1 volume" and a count past 999 is grouped (row L110,
    /// from L103's §5: the label read "Berlin, 1 volumes" for a scope of one volume).
    ///
    /// - Parameters:
    ///   - name: The scope's name, as `displayName(_:)` gives it.
    ///   - volumes: How many volumes the scope lists.
    /// - Returns: The label.
    static func spokenRow(name: String, volumes: Int) -> String {
        String(localized: "browser.scopes.row.a11y.v2",
               defaultValue: "\(name), \(CountCopy.volumes(volumes))")
    }

    /// The caption under a scope's name in My Scopes: how many volumes it holds, then the day it was last edited,
    /// "3 volumes · edited Dec 6, 2026", or the count alone when the scope records no edit; "No volumes yet" for a
    /// scope that holds none. The count is `CountCopy`'s, so one volume reads "1 volume" (row Copy-2a, the owner's
    /// answer 259: it read "1 volumes").
    ///
    /// - Parameters:
    ///   - volumes: How many volumes the scope lists.
    ///   - lastModified: When the scope was last edited, if it says.
    /// - Returns: The caption.
    static func rowCaption(volumes: Int, lastModified: Date?) -> String {
        if volumes == 0 {
            return String(localized: "browser.scopes.row.empty", defaultValue: "No volumes yet")
        }
        if let modified = lastModified {
            return String(localized: "browser.scopes.row.caption.v2",
                          defaultValue: "\(CountCopy.volumes(volumes)) · edited \(modified.formatted(date: .abbreviated, time: .omitted))")
        }
        return CountCopy.volumes(volumes)
    }

    /// Resolves the browse filter (Q-3 live reference).
    ///
    /// - Parameters:
    ///   - filterId: The persisted scope id, or `nil` for no filter.
    ///   - scopes: The device's scopes.
    ///   - manifestIds: Every browsable volume id.
    /// - Returns: The filter state — never a silent whole-corpus fallback.
    static func filterState(
        filterId: UUID?,
        scopes: [CustomVolumeScope],
        manifestIds: Set<String>
    ) -> BrowseScopeFilterState {
        guard let filterId else { return .inactive }
        guard let scope = scopes.first(where: { $0.id == filterId }) else { return .unavailable }
        let allowed = Set(scope.volumeIds).intersection(manifestIds)
        guard !allowed.isEmpty else { return .empty(name: displayName(scope)) }
        return .active(name: displayName(scope), allowed: allowed)
    }

    /// The caption of the corpus root's Subseries tile, which says whether the subseries hierarchy
    /// is narrowed to a scope (#1364), and whether it is narrowed to downloaded volumes (L186, #2421).
    ///
    /// The tile opens the subseries list, and the subseries list is what the "Browsing within"
    /// filter narrows, so the caption counts the volumes the filter leaves that list. It used to count
    /// every volume in the series whatever the
    /// filter, and the filter persists across launches in UserDefaults, so a reader could come back
    /// to a narrowed list whose root read "553 volumes by era, 1861–1989" and had nothing to say
    /// the filter was on. The same went for the toolbar's downloaded-only filter until L186: with it on, each form below
    /// counts the downloaded volumes, and calls them that: "5 downloaded volumes by era, 1894–1981".
    ///
    /// - `.inactive`: every volume, and the years their subseries span — "553 volumes by era,
    ///   1861–1989", unchanged.
    /// - `.active`: the banner's own words, "Browsing within: <scope>", then the scope's volumes
    ///   and the years THEIR subseries name, never the series'. Both forms read only a subseries'
    ///   four-digit years, so "1969-76" contributes 1969 and the span runs from the earliest era's
    ///   first year to the latest era's first year — "1861–1989" for a series whose last era is
    ///   1989-92. That approximation predates #1364 and is kept, so the two forms agree.
    /// - `.empty`: the scope's name and that it has nothing this catalogue can show — the list
    ///   below it is empty, and a count of the series here would contradict it.
    /// - `.unavailable`: that the scope is gone. Never the series' count: the list is explicitly
    ///   empty, and the whole corpus under a vanished scope is the #258 inversion.
    ///
    /// Counts and years come from the live manifest (side-loaded volumes move both), and the year
    /// scan is `VolumeCatalogueGrouping`'s, not a view's: a `View`'s statics are MainActor-isolated.
    /// Each count goes through `CountCopy.volumes` (#1374, applied when that lane merged this one),
    /// which reads the same as the interpolation it replaced for any count above one and is what
    /// `CodingStandardsAuditTests`' count scan asks of a count set before a noun.
    ///
    /// - Parameters:
    ///   - volumes: Every browsable volume — `BrowserViewModel.allVolumes`.
    ///   - state: The browse-within filter, from `filterState(filterId:scopes:manifestIds:)`.
    ///   - isDownloaded: Which volumes are on this device, while the downloaded-only filter is on; `nil` while it's off.
    /// - Returns: The caption.
    static func subseriesTileCaption(volumes: [VolumeManifestEntry],
                                     state: BrowseScopeFilterState,
                                     isDownloaded: ((String) -> Bool)? = nil) -> String {
        if let isDownloaded {
            return downloadedTileCaption(volumes: volumes.filter { isDownloaded($0.volumeId) }, state: state)
        }
        switch state {
        case .inactive:
            if let span = eraSpan(of: volumes) {
                return String(localized: "browser.corpus.tile.subseries.caption",
                              defaultValue: "\(CountCopy.volumes(volumes.count)) by era, \(String(span.first))–\(String(span.last))")
            }
            return String(localized: "browser.corpus.tile.subseries.caption.plain",
                          defaultValue: "\(CountCopy.volumes(volumes.count)) by era")
        case .active(let name, let allowed):
            let scoped = volumes.filter { allowed.contains($0.volumeId) }
            if scoped.count == 1 {
                return String(localized: "browser.corpus.tile.subseries.caption.scoped.one",
                              defaultValue: "Browsing within: \(name) · 1 volume")
            }
            if let span = eraSpan(of: scoped) {
                return String(localized: "browser.corpus.tile.subseries.caption.scoped",
                              defaultValue: "Browsing within: \(name) · \(CountCopy.volumes(scoped.count)) by era, \(String(span.first))–\(String(span.last))")
            }
            return String(localized: "browser.corpus.tile.subseries.caption.scoped.plain",
                          defaultValue: "Browsing within: \(name) · \(CountCopy.volumes(scoped.count)) by era")
        case .empty(let name):
            return String(localized: "browser.corpus.tile.subseries.caption.scopedEmpty",
                          defaultValue: "Browsing within: \(name) · no volumes this device’s catalog can show")
        case .unavailable:
            return String(localized: "browser.corpus.tile.subseries.caption.scopeUnavailable",
                          defaultValue: "Browsing within a scope that is no longer available")
        }
    }

    /// The Subseries tile's caption while the list it opens is narrowed to downloaded volumes (L186, #2421).
    ///
    /// - Parameters:
    ///   - volumes: The volumes on this device.
    ///   - state: The browse-within filter, which narrows them further. One that is empty or gone lists nothing whatever is
    ///     downloaded, and the caption says so as it does with this filter off.
    /// - Returns: The caption.
    private static func downloadedTileCaption(volumes: [VolumeManifestEntry], state: BrowseScopeFilterState) -> String {
        let listed: [VolumeManifestEntry], prefix: String
        switch state {
        case .inactive:
            (listed, prefix) = (volumes, "")
        case .active(let name, let allowed):
            listed = volumes.filter { allowed.contains($0.volumeId) }
            prefix = String(localized: "browser.scopes.banner.active", defaultValue: "Browsing within: \(name)") + " · "
        case .empty, .unavailable:
            return subseriesTileCaption(volumes: volumes, state: state)
        }
        let count = CountCopy.phrase(listed.count,
                                     one: String(localized: "browser.corpus.tile.subseries.downloaded.one",
                                                 defaultValue: "%@ downloaded volume"),
                                     many: String(localized: "browser.corpus.tile.subseries.downloaded.many",
                                                  defaultValue: "%@ downloaded volumes"))
        guard let span = eraSpan(of: listed) else { return prefix + count }
        return prefix + String(localized: "browser.corpus.tile.subseries.downloaded.span",
                               defaultValue: "\(count) by era, \(String(span.first))–\(String(span.last))")
    }

    /// The first and last years the volumes' subseries name, or `nil` when they name fewer than
    /// two different years (one era, or none).
    ///
    /// - Parameter volumes: The volumes whose subseries are scanned.
    /// - Returns: The span, or `nil`.
    private static func eraSpan(of volumes: [VolumeManifestEntry]) -> (first: Int, last: Int)? {
        let years = volumes.flatMap { VolumeCatalogueGrouping.fourDigitRuns(in: $0.subseries) }
        guard let first = years.min(), let last = years.max(), first < last else { return nil }
        return (first, last)
    }

    /// Restricts the subseries hierarchy to the filter (manifest grain — undownloaded
    /// members still render, matching Browse's own behaviour).
    ///
    /// - Parameters:
    ///   - groups: The unrestricted groups.
    ///   - state: The filter state.
    /// - Returns: Groups holding only allowed volumes, empties dropped; `[]` under
    ///   `.empty`/`.unavailable` (the explicit nothing, never the whole corpus).
    static func scopedGroups(
        _ groups: [SubseriesGroup],
        state: BrowseScopeFilterState
    ) -> [SubseriesGroup] {
        switch state {
        case .inactive:
            return groups
        case .active(_, let allowed):
            return groups.compactMap { group in
                let volumes = group.volumes.filter { allowed.contains($0.volumeId) }
                return volumes.isEmpty ? nil : SubseriesGroup(subseries: group.subseries, volumes: volumes)
            }
        case .empty, .unavailable:
            return []
        }
    }

    /// Restricts one subseries' volume list to the filter.
    ///
    /// - Parameters:
    ///   - volumes: The unrestricted volumes.
    ///   - state: The filter state.
    /// - Returns: The allowed volumes; `[]` under `.empty`/`.unavailable`.
    static func scopedVolumes(
        _ volumes: [VolumeManifestEntry],
        state: BrowseScopeFilterState
    ) -> [VolumeManifestEntry] {
        switch state {
        case .inactive:
            return volumes
        case .active(_, let allowed):
            return volumes.filter { allowed.contains($0.volumeId) }
        case .empty, .unavailable:
            return []
        }
    }

    /// The R-1 drill spec for one scope: members resolved against the manifest in the
    /// scope's own (sorted) order, with the caption disclosing any entries the current
    /// catalogue cannot show. The caption names no scope, so on an iPad the list begins
    /// with the scope's name (`namesItselfInPage`, row L101).
    ///
    /// - Parameters:
    ///   - scope: The scope.
    ///   - manifestIds: Every browsable volume id.
    /// - Returns: The spec.
    static func spec(for scope: CustomVolumeScope, manifestIds: Set<String>) -> VolumeListSpec {
        let resolved = scope.volumeIds.filter { manifestIds.contains($0) }
        let missing = scope.volumeIds.count - resolved.count
        var caption = CountCopy.phrase(resolved.count,
                                       one: String(localized: "browser.scopes.drill.caption.one",
                                                   defaultValue: "%@ volume in this scope, by volume number."),
                                       many: String(localized: "browser.scopes.drill.caption.many",
                                                    defaultValue: "%@ volumes in this scope, by volume number."))
        if missing > 0 {
            caption += " " + String(localized: "browser.scopes.drill.missing",
                                    defaultValue: "Entries referencing volumes outside this device’s catalog: \(missing).")
        }
        return VolumeListSpec(
            axisKey: "scope:\(scope.id.uuidString)",
            title: displayName(scope),
            volumeIds: resolved,
            caption: caption,
            namesItselfInPage: true
        )
    }

    // MARK: Membership mutation

    /// Adds a volume to a scope. A no-op when already a member (the 3b contract), and a
    /// full-array REASSIGNMENT when not — SwiftData's `@Model` array `didSet` never fires
    /// on in-place mutation, so append-in-place would sync nothing.
    ///
    /// - Parameters:
    ///   - volumeId: The volume to add.
    ///   - scope: The scope to mutate.
    /// - Returns: `true` when membership changed.
    @discardableResult
    static func add(_ volumeId: String, to scope: CustomVolumeScope) -> Bool {
        guard !scope.volumeIds.contains(volumeId) else { return false }
        scope.volumeIds = (scope.volumeIds + [volumeId]).sorted()
        scope.lastModified = Date()
        return true
    }

    /// Removes a volume from a scope (reassignment, as above). A no-op for non-members.
    ///
    /// - Parameters:
    ///   - volumeId: The volume to remove.
    ///   - scope: The scope to mutate.
    /// - Returns: `true` when membership changed.
    @discardableResult
    static func remove(_ volumeId: String, from scope: CustomVolumeScope) -> Bool {
        guard scope.volumeIds.contains(volumeId) else { return false }
        scope.volumeIds = scope.volumeIds.filter { $0 != volumeId }
        scope.lastModified = Date()
        return true
    }

    /// Creates and inserts a new scope (the 3c capture and both New-Scope doors).
    ///
    /// - Parameters:
    ///   - name: The scope name (may be empty; lists show the untitled placeholder).
    ///   - volumeIds: Initial membership.
    ///   - context: The model context to insert into.
    /// - Returns: The inserted scope, already saved.
    @MainActor
    static func create(named name: String, volumeIds: [String],
                       in context: ModelContext) -> CustomVolumeScope {
        let scope = CustomVolumeScope(name: name, volumeIds: volumeIds)
        context.insert(scope)
        // Never dismiss past a failed save silently succeeded — but here there is no
        // dismissal to guard; a throw would surface via the context's own error path.
        try? context.save()
        return scope
    }
}

// MARK: - ScopeIndexView

/// The My Scopes level (#1051 B-3, design 1i): the user's custom volume scopes, most
/// recently edited first, each opening its R-1 volume list — with editing and creation in
/// Browse (the owner call that superseded capture-only *for scopes*; working corpora stay
/// capture-only).
///
/// Shared across both platforms behind `onOpen`/`onEdit` closures (the catalogue's
/// pattern). The browse-within filter rides the same pattern: a mount that supplies
/// `onBrowseWithin` gets the menu items and the row's filter glyph, and one that does not — the
/// Mac corpus browser — gets neither. That is a runtime check where it used to be a compile-time
/// `#if os(iOS)`, so three tests in `BrowseScopeTests` stand where the gate stood: a mount passing
/// nothing gets `nil` (`aMountThatPassesNoActionOffersNoFilter`), only the iOS mount passes the
/// action in any spelling (`onlyTheIOSMountOffersBrowseWithin`), and nothing in this view reaches
/// the filter except behind the action (`everyFilterAffordanceWaitsForTheAction`).
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
///   1.1 — #1364: `onBrowseWithin` replaces the `#if os(iOS)` menu items, whose action only wrote
///          the filter's id and left the reader looking at an unchanged list; the scope the
///          subseries hierarchy is narrowed to now carries the banner's filter glyph and says so
///          to VoiceOver
///   1.2 — row L110: a row's VoiceOver label says its count through `CountCopy`, "1 volume" at one, where it said
///          "1 volumes" (`ScopeAxis.spokenRow(name:volumes:)`)
struct ScopeIndexView: View {

    /// Every browsable volume id, for membership resolution.
    let manifestIds: Set<String>
    /// Opens a scope's R-1 volume list.
    let onOpen: @MainActor (VolumeListSpec) -> Void
    /// Opens the scope editor.
    let onEdit: @MainActor (UUID) -> Void
    /// Browse Within This Scope: narrows the subseries hierarchy to the scope with this id AND shows
    /// the reader the narrowed list (#1364) — the iOS mount is `BrowseScopesLevel.browseWithin`.
    ///
    /// `nil` where the mount has no browse-within filter: the Mac corpus browser, whose sidebar has
    /// no filter surface and where no view reads `AppState.browseScopeFilterId`. `nil` hides both
    /// menu items and the row's filter glyph, so the Mac never offers, or shows, a filter that
    /// nothing there would honour.
    var onBrowseWithin: (@MainActor (UUID) -> Void)? = nil

    @Query(sort: \CustomVolumeScope.lastModified, order: .reverse)
    private var scopes: [CustomVolumeScope]
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            if scopes.isEmpty {
                Section {
                    ContentUnavailableView(
                        String(localized: "browser.scopes.empty.title",
                               defaultValue: "No Scopes Yet"),
                        systemImage: "square.stack.3d.up",
                        description: Text(String(
                            localized: "browser.scopes.empty.detail",
                            defaultValue: "A scope is a set of volumes you assemble yourself. Create one here, or use “Save as Scope” on any axis’s volume list."))
                    )
                }
            } else {
                Section {
                    Text(String(localized: "browser.scopes.coverage",
                                defaultValue: "Volume sets you assemble yourself, most recently edited first. Scopes also narrow Search, analytics, and word clouds — and sync via iCloud."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section {
                    ForEach(scopes) { scope in
                        row(scope)
                    }
                }
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        .navigationTitle(String(localized: "browser.scopes.title", defaultValue: "My Scopes"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    let scope = ScopeAxis.create(named: "", volumeIds: [], in: modelContext)
                    onEdit(scope.id)
                    #if DEBUG
                    print("[ScopeIndexView] New scope created: \(scope.id)")
                    #endif
                } label: {
                    Label(String(localized: "browser.scopes.new", defaultValue: "New Scope"),
                          systemImage: "plus")
                }
                .help(String(localized: "browser.scopes.new.help",
                             defaultValue: "Create an empty scope and choose its volumes"))
            }
        }
    }

    @ViewBuilder
    private func row(_ scope: CustomVolumeScope) -> some View {
        // #1364: the one scope the subseries hierarchy is narrowed to, marked where the reader
        // chose it. Only where the mount offers the filter at all — see `onBrowseWithin`.
        let isNarrowedTo = onBrowseWithin != nil && appState.browseScopeFilterId == scope.id
        let narrowedNote = String(localized: "browser.scopes.row.filterActive",
                                  defaultValue: "The subseries list is narrowed to this scope")
        HStack(spacing: 8) {
            Button {
                onOpen(ScopeAxis.spec(for: scope, manifestIds: manifestIds))
                #if DEBUG
                print("[ScopeIndexView] Navigate → scope \(scope.id)")
                #endif
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ScopeAxis.displayName(scope))
                        .font(.body)
                    Text(ScopeAxis.rowCaption(volumes: scope.volumeIds.count, lastModified: scope.lastModified))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                // Both modifiers, in this order — the #312 full-row tap-target idiom.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ScopeAxis.spokenRow(name: ScopeAxis.displayName(scope),
                                                    volumes: scope.volumeIds.count))
            .accessibilityValue(isNarrowedTo ? narrowedNote : "")
            if isNarrowedTo {
                // The banner's glyph and colour, so the row reads as the source of that banner.
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .foregroundStyle(FRUSTheme.warningText)
                    .accessibilityHidden(true)
                    .help(narrowedNote)
            }
            Button {
                onEdit(scope.id)
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(
                String(localized: "browser.scopes.edit.a11y",
                       defaultValue: "Edit \(ScopeAxis.displayName(scope))")
            )
            .help(String(localized: "browser.scopes.edit.help",
                         defaultValue: "Rename this scope or change its volumes"))
        }
        .contextMenu {
            Button {
                onEdit(scope.id)
            } label: {
                Label(String(localized: "browser.scopes.menu.edit", defaultValue: "Edit Scope"),
                      systemImage: "pencil")
            }
            // Only where a mount supplies the action: the iOS Browse tab. The Mac corpus browser
            // supplies none — its sidebar has no filter surface (B-3 scope), and no Mac view reads
            // the filter, so an item there would narrow nothing.
            if let onBrowseWithin {
                if appState.browseScopeFilterId == scope.id {
                    Button {
                        appState.browseScopeFilterId = nil
                    } label: {
                        Label(String(localized: "browser.scopes.menu.stopBrowsing",
                                     defaultValue: "Stop Browsing Within"),
                              systemImage: "xmark.circle")
                    }
                } else {
                    Button {
                        onBrowseWithin(scope.id)
                    } label: {
                        Label(String(localized: "browser.scopes.menu.browseWithin",
                                     defaultValue: "Browse Within This Scope"),
                              systemImage: "line.3.horizontal.decrease.circle")
                    }
                }
            }
        }
    }
}

// MARK: - VolumeScopeMenuItems

/// The pan-axis "Add to Scope…" context-menu items (#1051 B-3, design 3b) — declared once
/// and attached to every R-1 volume row, so all axes inherit them.
///
/// Adding an existing member is a NO-OP (`ScopeAxis.add`); the submenu marks member rows
/// with a checkmark so the no-op is visible before the tap.
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
struct VolumeScopeMenuItems: View {

    /// The volume the menu acts on.
    let volumeId: String
    /// Navigates to the editor after "New Scope from Volume…" (iOS pushes the browse
    /// level, macOS the detail-column case).
    let onEditCreatedScope: @MainActor (UUID) -> Void

    @Query(sort: \CustomVolumeScope.lastModified, order: .reverse)
    private var scopes: [CustomVolumeScope]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if let recent = scopes.first {
            Button {
                if ScopeAxis.add(volumeId, to: recent) {
                    try? modelContext.save()
                }
            } label: {
                Label(String(localized: "browser.scopes.menu.addToRecent",
                             defaultValue: "Add to “\(ScopeAxis.displayName(recent))”"),
                      systemImage: "square.stack.3d.up")
            }
            .disabled(recent.volumeIds.contains(volumeId))
        }
        if !scopes.isEmpty {
            Menu {
                ForEach(scopes) { scope in
                    Button {
                        if ScopeAxis.add(volumeId, to: scope) {
                            try? modelContext.save()
                        }
                    } label: {
                        if scope.volumeIds.contains(volumeId) {
                            Label(ScopeAxis.displayName(scope), systemImage: "checkmark")
                        } else {
                            Text(ScopeAxis.displayName(scope))
                        }
                    }
                }
            } label: {
                Label(String(localized: "browser.scopes.menu.addTo",
                             defaultValue: "Add to Scope…"),
                      systemImage: "square.stack.3d.up")
            }
        }
        Button {
            let scope = ScopeAxis.create(named: "", volumeIds: [volumeId], in: modelContext)
            onEditCreatedScope(scope.id)
            #if DEBUG
            print("[VolumeScopeMenuItems] New scope from \(volumeId): \(scope.id)")
            #endif
        } label: {
            Label(String(localized: "browser.scopes.menu.newFromVolume",
                         defaultValue: "New Scope from Volume…"),
                  systemImage: "plus.square.on.square")
        }
    }
}

// MARK: - BrowseScopeFilterSection

/// The "Browsing within" banner (#1051 B-3, design 1i), rendered as the top section of
/// the subseries hierarchy while a scope filter is active — amber, with the one-tap
/// clear. The `.empty`/`.unavailable` states explain themselves here while the lists
/// below show the explicit nothing (never the whole corpus — the #258 rule).
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
///   1.1 — #1364: the message carries the identifier `browse.scopeFilter.banner` for UI tests
struct BrowseScopeFilterSection: View {

    let state: BrowseScopeFilterState
    /// Clears the filter.
    let onClear: @MainActor () -> Void

    var body: some View {
        if state != .inactive {
            Section {
                HStack(spacing: 8) {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .foregroundStyle(FRUSTheme.warningText)
                        .accessibilityHidden(true)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("browse.scopeFilter.banner")
                    Spacer(minLength: 4)
                    Button {
                        onClear()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(
                        String(localized: "browser.scopes.banner.clear.a11y",
                               defaultValue: "Stop browsing within this scope")
                    )
                    .help(String(localized: "browser.scopes.banner.clear.help",
                                 defaultValue: "Show the whole corpus again"))
                }
                .listRowBackground(Color.orange.opacity(0.12))
            }
        }
    }

    private var message: String {
        switch state {
        case .inactive:
            return ""
        case .active(let name, _):
            return String(localized: "browser.scopes.banner.active",
                          defaultValue: "Browsing within: \(name)")
        case .empty(let name):
            return String(localized: "browser.scopes.banner.empty",
                          defaultValue: "Browsing within: \(name) — this scope has no volumes this device’s catalog can show.")
        case .unavailable:
            return String(localized: "browser.scopes.banner.unavailable",
                          defaultValue: "The scope this browse was narrowed to is no longer available.")
        }
    }
}

// MARK: - DownloadedFilter

/// The filter that leaves what isn't downloaded out of Browse's Subseries list, as each window draws and says it (L186,
/// #2421): the picture on its button, on iPhone, iPad and the Mac, and the line over a list it narrows on iPhone and iPad.
///
/// Version history:
///   1.0 — L186: initial implementation. The button had the picture of a download, which reads as something to press for
///          one, and nothing said that Browse had opened narrowed by a choice made before the app was last quit
enum DownloadedFilter {

    /// The button's symbol, filled while the filter is on: the one Search's Filters and an Archives Visit's filters have.
    ///
    /// - Parameter isOn: Whether the filter is on.
    /// - Returns: The SF Symbol's name.
    static func symbol(isOn: Bool) -> String {
        isOn ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle"
    }

    /// The line over the list of subseries. Each of its rows counts every volume of its subseries ("13 vol."), so the line
    /// says which subseries are listed, and not that the volumes are downloaded.
    static let subseriesLine = String(localized: "browser.filter.downloaded.subseries",
                                      defaultValue: "This list shows only subseries with downloaded volumes.")
    /// The line over one subseries's volumes: what the same list says, with a reason, where the filter leaves it empty
    /// (`EmptySubseriesReason`).
    static let volumesLine = String(localized: "browser.filter.downloaded.volumes",
                                    defaultValue: "This list shows downloaded volumes only.")
}

// MARK: - BrowseDownloadedFilterSection

/// The row at the head of a list that the downloaded-only filter narrows, with the way to turn the filter off (L186,
/// #2421). It stands where, and looks as, a scope's does (``BrowseScopeFilterSection``).
///
/// Drawn while the filter is on and the list holds something. A list it leaves empty says so in words of its own, with
/// Show All Volumes (`EmptyLibraryNotice`, `EmptySubseriesReason`).
///
/// Version history:
///   1.0 — L186: initial implementation
struct BrowseDownloadedFilterSection: View {

    /// What the list is narrowed to.
    let line: String
    /// Turns the filter off.
    let onClear: @MainActor () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Section {
            HStack(spacing: 8) {
                // At the largest text sizes the picture grows with the words and leaves them a column a word wide.
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: DownloadedFilter.symbol(isOn: true))
                        .foregroundStyle(FRUSTheme.warningText)
                        .accessibilityHidden(true)
                }
                Text(line)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("browse.downloadedFilter.banner")
                Spacer(minLength: 4)
                Button {
                    onClear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "browser.filter.off.a11y", defaultValue: "Show all volumes"))
                .accessibilityIdentifier("browse.downloadedFilter.clear")
            }
            .listRowBackground(Color.orange.opacity(0.12))
        }
    }
}

// MARK: - iOS mounts

#if os(iOS)

/// The iOS mount of the My Scopes level (`BrowserLevel.scopes`).
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
///   1.1 — #1364: supplies `onBrowseWithin`, which narrows the subseries hierarchy and opens the
///          subseries list
struct BrowseScopesLevel: View {
    let vm: BrowserViewModel

    /// Holds the browse-within filter.
    @Environment(AppState.self) private var appState

    var body: some View {
        ScopeIndexView(
            manifestIds: Set(vm.allVolumes.map(\.volumeId)),
            onOpen: { [vm] spec in vm.navigationPath.append(.volumeList(spec)) },
            onEdit: { [vm] id in vm.navigationPath.append(.scopeEditor(id)) },
            onBrowseWithin: { [vm, appState] id in
                Self.browseWithin(id, vm: vm, appState: appState)
            }
        )
    }

    /// Browse Within This Scope: narrows the subseries hierarchy to the scope, then opens the
    /// subseries list (#1364).
    ///
    /// **The second step is the fix.** The menu item used to write the id and stop, so the menu
    /// closed over an unchanged My Scopes list: the "Browsing within" banner is on the subseries
    /// list and the subseries view, and the reader had opened neither. Opening the list lands them
    /// under the banner at the moment they choose the filter, which is what the iOS manual always
    /// described.
    ///
    /// `select(_:)` rather than an append: this is the level the root's Subseries tile opens, by the
    /// same call, so Back leads to the corpus root on iPhone and the iPad two-pane's detail pane
    /// shows the list beside the root whose tile now names the scope. An append would stack the
    /// list above My Scopes, a history the reader did not walk.
    ///
    /// `BrowseScopeTests.browseWithinNarrowsAndOpensTheSubseriesList` calls this function; the
    /// closure `body` hands `ScopeIndexView` is reached only through the UI suite
    /// `BrowseWithinScopeTests`, which chooses the menu item on both idioms.
    ///
    /// - Parameters:
    ///   - scopeId: The scope to narrow the subseries hierarchy to.
    ///   - vm: The Browse tab's view model.
    ///   - appState: Holds the filter.
    static func browseWithin(_ scopeId: UUID, vm: BrowserViewModel, appState: AppState) {
        appState.browseScopeFilterId = scopeId
        vm.select(.subseriesIndex)
    }
}

/// The iOS mount of the scope editor (`BrowserLevel.scopeEditor`). Done pops the level —
/// there is no navigation container to `dismiss()` through in the two-pane layout, where
/// levels render directly.
///
/// Version history:
///   1.0 — #1051 B-3: initial implementation
struct BrowseScopeEditorLevel: View {
    let vm: BrowserViewModel
    let scopeId: UUID

    var body: some View {
        ScopeEditorView(scopeId: scopeId, onDone: { [vm] in
            if case .scopeEditor = vm.navigationPath.last {
                vm.navigationPath.removeLast()
            }
        })
    }
}

#endif // os(iOS)
