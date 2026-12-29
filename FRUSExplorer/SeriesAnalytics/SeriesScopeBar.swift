// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - SeriesScope

/// A subseries scope for the "About the Series" analytics dashboards (#236): a set of
/// manifest volume ids to restrict a dashboard to, or `nil` for the whole series.
///
/// Deliberately distinct from corpus analytics' `AnalyticsScopeBar`, which scopes over
/// the user's *indexed* FTS volumes via `CorpusAnalyticsService`. The Series dashboards
/// derive from the bundled manifest and must render zero-index (mid-onboarding), so their
/// scope is over manifest entries and carries no service dependency.
struct SeriesScope: Sendable, Equatable {
    /// The in-scope volume ids, or `nil` for the whole series.
    var volumeIds: Set<String>?
    /// A human-readable label for the active scope (the subseries name), or `nil`.
    var label: String?

    /// The whole-series scope.
    static let whole = SeriesScope(volumeIds: nil, label: nil)

    /// `true` when a subseries (or any subset) is active.
    var isNarrowed: Bool { volumeIds != nil }

    /// Whether a volume is in scope (always `true` for the whole-series scope).
    ///
    /// - Parameter volumeId: The volume id to test.
    /// - Returns: `true` when the volume should be included.
    func contains(_ volumeId: String) -> Bool {
        volumeIds?.contains(volumeId) ?? true
    }

    /// Filters manifest entries to those in scope (identity for the whole-series scope).
    ///
    /// - Parameter entries: The manifest entries to filter.
    /// - Returns: The in-scope entries, order preserved.
    func filter(_ entries: [VolumeManifestEntry]) -> [VolumeManifestEntry] {
        guard let ids = volumeIds else { return entries }
        return entries.filter { ids.contains($0.volumeId) }
    }
}

// MARK: - SeriesScopeBar

/// A "Scope: Whole series / By Subseries" selector for the Series-analytics dashboards
/// (#236), sharing `AnalyticsScopeBar`'s visual language but scoping over **manifest**
/// entries rather than indexed volumes.
///
/// Volume-level scope is deliberately omitted: a single volume yields a degenerate
/// series chart (one point / one bar) and the manifest's ~553 volumes would make a
/// giant nested menu. The per-volume story is already told by SA-2b's detail volume list.
///
/// The parent owns the `SeriesScope` as a binding and supplies the manifest entries to
/// derive subseries buckets from; the scope resets per-visit (`@State`, not persisted),
/// because these dashboards are an educational "About the Series" narrative and silently
/// re-opening on a stale narrowed scope would misrepresent the series.
///
/// Version history:
///   1.0 — Session 3 / #236: subseries scope for the Series dashboards
///   1.1 — Session 3 review: the trailing reset button gains an `onReset` hook so
///         hosts can clear their year range with it (the plan's combined reset);
///         selected menu items carry `.isSelected` for VoiceOver
///   1.2 — #1274: the Topic-index door switches to the Browse tab on iOS, tells its host to
///         close the Research Guide sheet first, and is withheld where the hand-off cannot
///         be delivered
///   1.3 — 2026-11-15: #1905 (L15) — *By Subject*, *Subjects — experimental*, *Browse all subjects…*
///   1.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.5 — 2026-12-29 (row L188): its menu has one arrow on the Mac, the label's
struct SeriesScopeBar: View {

    /// Shared app state — for the Topic-index door (#1040).
    ///
    /// `@Environment` rather than an injected closure: all four hosts already hold `appState`, the
    /// scene audit guarantees every scene provides it, and this file has no previews — the three
    /// conditions under which the declaration-time trap (an `@Environment(Observable.self)` is
    /// resolved when the view is CREATED, not when `body` runs) cannot fire.
    @Environment(AppState.self) private var appState
    /// The scene this bar renders in, so the hand-off addresses the presenting window (#338).
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    /// The manifest entries the dashboard summarises — the source of the subseries buckets.
    let entries: [VolumeManifestEntry]
    /// User-defined volume scopes (#258 Phase 4), live via `@Query`. Resolved at the
    /// MANIFEST grain (`CustomScopeResolver.manifestVolumeIds`) — un-downloaded members
    /// stay in scope, matching these dashboards' zero-index rendering. Requires the
    /// hosting scene to carry the model container (the macOS Research Guide window
    /// gained it in the same commit — the Phase-3 container lesson, applied).
    @Query(sort: \CustomVolumeScope.name) private var customScopes: [CustomVolumeScope]
    /// The active scope. `nil` volumeIds means the whole series.
    @Binding var scope: SeriesScope
    /// Invoked after the scope changes so the host can rebuild its derived data.
    var onChange: () -> Void = {}
    /// Invoked when the trailing **reset** button restores the whole series, after
    /// `onChange`. Hosts use it to reset their year range in the same tap — the plan's
    /// "reset affordances clear scope + range together" (#236). Selecting "Whole
    /// series" from the menu is scope *selection* and does not fire this.
    var onReset: () -> Void = {}
    /// Invoked just before the Topic-index door navigates away, so the host can close the Research
    /// Guide it is a page of (#1274). Defaulted, so no existing call site has to name it.
    ///
    /// Injected rather than read as `@Environment(\.dismiss)` here: on macOS the guide is its own
    /// window (the value-based `ResearchGuideWindowID` scene, #363), and a `dismiss()` read inside
    /// this bar would close it out from under a reader who only changed scope. Read in the host it
    /// resolves to that host's own presentation — a sheet on iOS — which is the surface that has to
    /// go.
    var onNavigateAway: (() -> Void)? = nil

    /// One subseries' menu entry: its display name and member volume ids.
    private struct SubseriesBucket {
        /// The subseries identifier (e.g. `"1969-76"` or `"1861"`).
        let subseries: String
        /// The volume ids belonging to the subseries.
        let volumeIds: Set<String>
    }

    /// One decade's submenu: the label (e.g. `"1860s"`) and its subseries, sorted.
    private struct DecadeGroup {
        /// The decade's leading year (e.g. `1860`), the sort key.
        let decade: Int
        /// The subseries whose leading year falls in this decade.
        let buckets: [SubseriesBucket]
        /// The submenu label (e.g. `"1860s"`).
        var label: String { "\(decade)s" }
    }

    /// The manifest's subseries grouped by the **decade of their leading year** — the
    /// manifest carries ~107 distinct subseries (the early annual volumes each use their
    /// year, e.g. `"1861"`), and a flat submenu of 107 items is unusable (verified live).
    /// Decade nesting yields ~14 submenus of at most a dozen entries each.
    private var decadeGroups: [DecadeGroup] {
        var byName: [String: Set<String>] = [:]
        for entry in entries where !entry.subseries.isEmpty {
            byName[entry.subseries, default: []].insert(entry.volumeId)
        }
        var byDecade: [Int: [SubseriesBucket]] = [:]
        for (name, ids) in byName {
            let leadingYear = Int(name.prefix(4)) ?? 0
            let decade = (leadingYear / 10) * 10
            byDecade[decade, default: []].append(SubseriesBucket(subseries: name, volumeIds: ids))
        }
        return byDecade
            .map { DecadeGroup(decade: $0.key, buckets: $0.value.sorted { $0.subseries < $1.subseries }) }
            .sorted { $0.decade < $1.decade }
    }

    /// The label shown in the menu button for the active scope.
    private var currentLabel: String {
        scope.label ?? String(localized: "series.scope.wholeSeries", defaultValue: "Whole series")
    }

    /// Applies a new scope and notifies the host.
    private func setScope(_ newScope: SeriesScope) {
        scope = newScope
        onChange()
    }

    /// One custom-scope menu item (#258 Phase 4): manifest-grain resolution — enabled with
    /// its resolvable volume count, disabled when no member volume exists in this
    /// dashboard's manifest entries (so an empty `SeriesScope` set is unconstructable here).
    @ViewBuilder
    private func customScopeItem(_ customScope: CustomVolumeScope) -> some View {
        let resolved = CustomScopeResolver.manifestVolumeIds(
            memberVolumeIds: customScope.volumeIds,
            manifestIds: Set(entries.map(\.volumeId)))
        if resolved.isEmpty {
            Button {
                // Unreachable: disabled below. Present for the shared Button shape.
            } label: {
                Text(String(format: String(
                    localized: "series.scope.customScope.none %@",
                    defaultValue: "%@ — no volumes in this series"), customScope.name))
            }
            .disabled(true)
        } else {
            // #332 review: scope names are non-unique by design, so the checkmark keys on
            // the resolved SET as well as the label — two same-named scopes (or a scope
            // named after a subseries) no longer both render selected.
            let isActive = scope.label == customScope.name && scope.volumeIds == resolved
            Button {
                setScope(SeriesScope(volumeIds: resolved, label: customScope.name))
            } label: {
                let title = CountCopy.phrase(resolved.count,
                                             one: String(localized: "series.scope.customScope.one",
                                                         defaultValue: "%2$@ (%1$@ volume)"),
                                             many: String(localized: "series.scope.customScope.many",
                                                          defaultValue: "%2$@ (%1$@ volumes)"),
                                             then: [customScope.name])
                if isActive {
                    Label(title, systemImage: "checkmark")
                } else {
                    Text(title)
                }
            }
            .accessibilityAddTraits(isActive ? .isSelected : [])
        }
    }

    /// The "By Subject" facet sub-menu (#308 Phase 1), manifest grain. Each category/sub-category
    /// volume set is intersected with the dashboard's `entries`; categories and sub-categories
    /// with no volumes in this series are omitted (not shown disabled), so the drill-down never
    /// dead-ends. The whole-category item scopes the coarse level; sub-categories discriminate.
    @ViewBuilder
    private func subjectScopeMenu(
        _ resolved: [String: [VolumeSubjectProfiles.ResolvedSubject]]
    ) -> some View {
        let manifestIds = Set(entries.map(\.volumeId))
        Menu(String(localized: "analytics.scope.bySubject", defaultValue: "By Subject")) {
          Section(String(localized: "analytics.scope.subject.experimental",
                         defaultValue: "Subjects — experimental")) {
            // A category is a HEADING, not a scope (#1040) — see `narrowingCategories`.
            ForEach(ScopeFacets.narrowingCategories(resolvedByVolume: resolved)) { category in
                let catIds = ScopeFacets.volumeIds(forCategory: category.label,
                                                   resolvedByVolume: resolved)
                    .intersection(manifestIds)
                if !catIds.isEmpty {
                    Menu(category.label) {
                        ForEach(ScopeFacets.subCategoryCatalog(forCategory: category.label,
                                                              resolvedByVolume: resolved)) { sub in
                            let subIds = ScopeFacets.volumeIds(forCategory: sub.category,
                                                              subcategory: sub.subcategory,
                                                              resolvedByVolume: resolved)
                                .intersection(manifestIds)
                            if !subIds.isEmpty {
                                Button(sub.subcategory) {
                                    setScope(SeriesScope(volumeIds: subIds,
                                                         label: "\(sub.category) · \(sub.subcategory)"))
                                }
                            }
                        }
                    }
                }
            }

            // #1040: where a reader goes when no topic AREA narrows enough. Subject grain does, and
            // since #1023 there is a surface for it. After the categories — the finer alternative,
            // not the headline.
            topicIndexDoor
          }
        }
    }

    /// The Topic-index door, and — on iOS — whether it is offered at all (#1023, #1274).
    ///
    /// **On iOS the door is WITHHELD where this hand-off cannot be delivered.** The two halves fail
    /// differently: the subject request is consumed STRICTLY, so a scene that is nil or `.anyWindow`
    /// can never receive it, while the tab switch accepts `.anyWindow` — and the pair would leave
    /// some window sitting on an empty Browse tab, worse than not offering the door at all.
    ///
    /// **It costs this bar's four hosts nothing today, and they are the reason it is stated rather
    /// than assumed.** All four are Research Guide pages and the guide is a sheet on iOS; only one
    /// of its four presenters injects `\.sceneID`, and the other three were measured on the
    /// simulator to inherit it from the tab shell. That is the whole basis for the door working
    /// from Settings ▸ About, from a guide link button, and mid-index — an inheritance this repo's
    /// own comments elsewhere say is unreliable. The guard is what makes a future presenter that
    /// really has no scene withhold the door instead of half-firing it.
    ///
    /// The test is `SceneID.tabHandoffOpensInFront(from:)`, which the rail's topic chips and the
    /// person sheet's Find all mentions are gated on too; since #1351 it also refuses a BORROWED
    /// scene, the launcher's identity an aux window republishes, which delivers both halves to a
    /// window the reader is not in.
    ///
    /// No withhold on macOS: `openSubjectExplorer` self-addresses the Topics window there and never
    /// reads the scene.
    @ViewBuilder
    private var topicIndexDoor: some View {
        #if os(macOS)
        Divider()
        topicIndexButton
        #else
        if SceneID.tabHandoffOpensInFront(from: sceneID) {
            Divider()
            topicIndexButton
        }
        #endif
    }

    /// The door itself: close the guide, hand the Topic index to this scene, then show it.
    ///
    /// On iOS the tab switch is the whole of #1274 — without it the index is written to a Browse tab
    /// nobody is looking at, opening out of sight and replacing whatever history Browse held. The
    /// host is notified BEFORE the hand-off, matching the ordering `CrossReferenceAnalyticsView`
    /// records: a sheet's dismissal must not race the push it is getting out of the way of. On iOS
    /// the guide is ALWAYS a sheet, so without that notification the index lands underneath it.
    private var topicIndexButton: some View {
        Button(String(localized: "analytics.scope.subject.browseIndex",
                      defaultValue: "Browse all subjects…")) {
            #if os(macOS)
            appState.openSubjectExplorer(.all, from: sceneID)
            openWindow.fronting(id: "frus.subjects")
            #else
            onNavigateAway?()
            appState.openSubjectExplorer(.all, from: sceneID)
            appState.openTab(.browse, from: sceneID)
            #endif
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "scope")
                .foregroundStyle(.secondary)
                .font(.caption)
            Menu {
                Button {
                    setScope(.whole)
                } label: {
                    Label(String(localized: "series.scope.wholeSeries", defaultValue: "Whole series"),
                          systemImage: scope.isNarrowed ? "globe" : "checkmark")
                }
                // The checkmark icon alone is not voiced inside a Menu; the trait
                // lets VoiceOver announce the active scope per item (Session 3 review).
                .accessibilityAddTraits(scope.isNarrowed ? [] : .isSelected)
                let groups = decadeGroups
                if !groups.isEmpty {
                    Divider()
                    Menu(String(localized: "series.scope.bySubseries", defaultValue: "By Subseries")) {
                        ForEach(groups, id: \.decade) { group in
                            Menu(group.label) {
                                ForEach(group.buckets, id: \.subseries) { bucket in
                                    Button {
                                        setScope(SeriesScope(volumeIds: bucket.volumeIds, label: bucket.subseries))
                                    } label: {
                                        if scope.label == bucket.subseries {
                                            Label(bucket.subseries, systemImage: "checkmark")
                                        } else {
                                            Text(bucket.subseries)
                                        }
                                    }
                                    .accessibilityAddTraits(scope.label == bucket.subseries ? .isSelected : [])
                                }
                            }
                        }
                    }
                }
                // #258 Phase 4 — custom scopes at the MANIFEST grain. The Menu idiom from
                // Phase 3: a scope that resolves to zero manifest volumes renders disabled
                // with an honest note (an empty Set here would filter the dashboards to
                // visible emptiness — honest but useless; disabled is better).
                if !customScopes.isEmpty {
                    Divider()
                    Menu(String(localized: "analytics.scope.customScopes",
                                defaultValue: "My Volume Scopes")) {
                        ForEach(customScopes) { customScope in
                            customScopeItem(customScope)
                        }
                    }
                }
                // #308 Phase 1 — subject facet at the MANIFEST grain: each category/sub-category
                // volume set is intersected with THIS dashboard's entries, and empty
                // intersections are dropped (the manifest idiom — an empty set would render the
                // dashboards visibly empty).
                // #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled,
                // so a category scope covers every volume its subjects occur in rather than only
                // those where one of them reaches the top-15 profile (10.8% of memberships).
                if let resolved = DocumentSubjectStore.shared?.subjectsByVolume
                    ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume,
                   !resolved.isEmpty {
                    Divider()
                    subjectScopeMenu(resolved)
                }
            } label: {
                HStack(spacing: 4) {
                    Text(String(format: String(localized: "series.scope.label %@",
                                                defaultValue: "Scope: %@"), currentLabel))
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                }
            }
            .menuIndicator(.hidden)
            .accessibilityLabel(String(localized: "series.scope.menu.a11y",
                                       defaultValue: "Analysis scope"))
            .accessibilityValue(currentLabel)
            Spacer()
            if scope.isNarrowed {
                Button {
                    setScope(.whole)
                    onReset()
                } label: {
                    Text(String(localized: "series.scope.reset", defaultValue: "Whole series"))
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "series.scope.reset.a11y",
                                           defaultValue: "Reset scope to the whole series"))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }
}
