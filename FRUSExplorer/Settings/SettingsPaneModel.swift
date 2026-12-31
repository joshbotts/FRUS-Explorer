// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SettingsGroup

/// The four task-first groups the Settings root is organised into (North Star IA option `1c`).
///
/// Ordered by researcher job: get material onto the device, work with it, tune how it reads, then
/// the plumbing you touch once. `allCases` order **is** the render order on both platforms.
///
/// Version history:
///   1.0 — S-1: initial implementation
enum SettingsGroup: String, CaseIterable, Identifiable, Hashable, Sendable {
    /// Getting the corpus onto this device and keeping it indexed.
    case library
    /// The research apparatus: projects, tags, scopes, and the tools that read them.
    case research
    /// How documents and results are presented.
    case readingAndSearch
    /// Sync, connected services, data export, and the app's own identity.
    case system

    var id: String { rawValue }

    /// The section header shown on both platforms.
    var label: String {
        switch self {
        case .library:          return String(localized: "settings.group.library", defaultValue: "Library")
        case .research:         return String(localized: "settings.group.research", defaultValue: "Research")
        case .readingAndSearch: return String(localized: "settings.group.readingAndSearch", defaultValue: "Reading & Search")
        case .system:           return String(localized: "settings.group.system", defaultValue: "System")
        }
    }
}

// MARK: - SettingsPlatform

/// Which renderer a pane appears in.
///
/// The two Settings trees are symmetric except for iCloud Sync, which only macOS renders as a
/// pushed destination (`platforms` returns `[.macOS]` for `.sync`) because iOS presents sync as
/// the inline toggle section at the top of its Settings root. Declaring
/// that here keeps the asymmetry *stated* rather than implied by two divergent view bodies, which
/// is what let the trees drift apart in the first place.
///
/// Version history:
///   1.0 — S-1: initial implementation
enum SettingsPlatform: Hashable, Sendable {
    case iOS
    case macOS

    /// The platform this build renders for.
    static var current: SettingsPlatform {
        #if os(macOS)
        .macOS
        #else
        .iOS
        #endif
    }
}

// MARK: - SettingsPane

/// One Settings destination, declared once and rendered by both platforms.
///
/// Before S-1 the macOS sidebar owned this enum (labels, icons, and five hand-maintained section
/// arrays) while iOS hard-coded its own rows and section headers in `SettingsView`. The two drifted
/// — different titles for the same pane, different grouping, different order — and every settings
/// change had to be made twice by hand. This type is the single source of truth for **identity,
/// label, icon, group, search keywords, and platform availability**; each renderer supplies only
/// the destination view.
///
/// Adding a pane: add the case, its `label`/`icon`/`group`/`keywords`/`platforms`, and a
/// destination in each renderer that lists it. `assertCoverage()` catches a case that never
/// reaches a group.
///
/// Version history:
///   1.0 — S-1: promoted from the macOS-only sidebar enum to the shared cross-platform model;
///          gained `group`, `keywords`, and `platforms`
///   1.1 — S-2b: `.volumesStorage`, the merged macOS Library destination. `.storage` and
///          `.downloads` narrow to `[.iOS]` for the duration
///   1.2 — S-2c: the iOS hub lands, so `.volumesStorage` renders on both platforms and
///          `.storage`, `.downloads`, and `.sideload` are deleted. Library is one row now.
///   1.3 — S-4a: `.connections` replaces `.naraAPI` and `.zotero` — both are the same kind of
///          thing (an account elsewhere this app talks to) and now share one destination
///   1.4 — S-4b: `.dataRecovery` replaces `.data`, `.syncDiagnostics` and `.reset`. System is
///          four rows now, down from nine before S-4.
///   1.5 — S-5: `.researchGuide` retires — it is content, not a setting, and now lives in
///          About's Resources on both platforms. The tree is symmetric except for Notes and
///          iCloud Sync.
///   1.6 — #1275: `.notes` retires on the SAME ground, and the parallel is exact — the pane held a
///          list of the reader's notes and not one setting (no `Toggle`, no `@AppStorage`, no
///          `SettingsKeys` reference in its 464 lines; its one real setting, research-session
///          logging, had already left for `.researchSessions`). The list now lives in the Research
///          tab beside the reader's other research objects, as `AllNotesScreen`. The tree is
///          symmetric except for iCloud Sync.
///   1.7 — 2026-12-31 (row L207; the owner's answer 1061): `.highlightColors`, where the reader names the highlight colors
enum SettingsPane: String, Identifiable, Hashable, CaseIterable, Sendable {

    // Library
    case volumesStorage
    // Research
    case projects, tags, highlightColors, scopes, workingCorpora, summarization, wordCloud, researchSessions
    // Reading & Search
    case display, search
    // System
    case sync, connections, dataRecovery, about

    var id: String { rawValue }

    // MARK: Presentation

    /// The row title. One wording on both platforms — divergence here is the drift S-1 exists to end.
    var label: String {
        switch self {
        case .volumesStorage:  return String(localized: "settings.pane.volumesStorage", defaultValue: "Volumes & Storage")
        case .projects:        return String(localized: "settings.pane.projects", defaultValue: "Projects")
        case .tags:            return String(localized: "settings.pane.tags", defaultValue: "Tags")
        case .highlightColors: return String(localized: "settings.pane.highlightColors", defaultValue: "Highlight Colors")
        case .scopes:          return String(localized: "settings.pane.scopes", defaultValue: "Volume Scopes")
        case .workingCorpora:  return String(localized: "settings.pane.workingCorpora", defaultValue: "Working Corpora")
        case .summarization:   return String(localized: "settings.pane.summarization", defaultValue: "Summarization")
        case .wordCloud:       return String(localized: "settings.pane.wordCloud", defaultValue: "Word Cloud")
        case .researchSessions: return String(localized: "settings.pane.researchSessions",
                                              defaultValue: "Research Sessions")
        case .display:         return String(localized: "settings.pane.display", defaultValue: "Display")
        case .search:          return String(localized: "settings.pane.search", defaultValue: "Search")
        case .sync:            return String(localized: "settings.pane.sync", defaultValue: "iCloud Sync")
        case .connections:     return String(localized: "settings.pane.connections", defaultValue: "Connections")
        case .dataRecovery:    return String(localized: "settings.pane.dataRecovery", defaultValue: "Data & Recovery")
        case .about:           return String(localized: "settings.pane.about", defaultValue: "About")
        }
    }

    /// SF Symbol for the row.
    var icon: String {
        switch self {
        case .volumesStorage:  return "internaldrive"
        case .projects:        return "folder"
        case .tags:            return "tag"
        case .highlightColors: return "highlighter"
        case .scopes:          return "square.stack.3d.up"
        case .workingCorpora:  return "tray.full"
        case .summarization:   return "sparkles"
        case .wordCloud:       return "text.word.spacing"
        case .researchSessions: return "clock.arrow.circlepath"
        case .display:         return "textformat.size"
        case .search:          return "magnifyingglass"
        case .sync:            return "icloud"
        case .connections:     return "link"
        case .dataRecovery:    return "square.and.arrow.up"
        case .about:           return "info.circle"
        }
    }

    // MARK: Placement

    /// Which of the four `1c` groups this pane belongs to.
    var group: SettingsGroup {
        switch self {
        case .volumesStorage:
            return .library
        case .projects, .tags, .highlightColors, .scopes, .workingCorpora, .summarization, .wordCloud, .researchSessions:
            return .research
        case .display, .search:
            return .readingAndSearch
        case .sync, .connections, .dataRecovery, .about:
            return .system
        }
    }

    /// Which renderers show this pane. See `SettingsPlatform` for why the two differ today.
    ///
    /// After S-2c the Library group holds exactly one pane on both platforms, and since the iOS
    /// Notes pane came back the only asymmetry left is `.sync`, in System.
    var platforms: Set<SettingsPlatform> {
        switch self {
        // iOS presents iCloud sync as an inline toggle section, not a pushed destination.
        case .sync:          return [.macOS]
        default:             return [.iOS, .macOS]
        }
    }

    // MARK: Search

    /// Extra terms that should match this pane in the iOS Settings search field, beyond its label.
    ///
    /// These are the words a researcher actually types when hunting a setting — the feature name
    /// ("stop words"), the thing being changed ("font"), or the old label they remember.
    var keywords: [String] {
        switch self {
        case .volumesStorage:  return ["index", "reindex", "disk", "space", "free up", "rebuild",
                                       "spotlight", "download", "github", "volumes", "corpus",
                                       "fetch", "sideload", "xml", "import", "tei", "local file",
                                       "updates", "corrections", "storage",
                                       // Search sends a reader to its match files by their buttons' names (L174). "Vectors"
                                       // and "semantic" are what 1.1 called them.
                                       "match files", "vectors", "semantic", "meaning",
                                       "download missing match files",
                                       "download match files for every volume"]
        case .projects:        return ["project", "research question", "active project", "reorder", "order"]
        case .tags:            return ["user tags", "labels", "merge", "rename", "reorder", "order"]
        // Each color by its own name too, for a reader who wants to name that one.
        case .highlightColors: return ["highlighter", "highlights", "highlighting", "names", "rename"]
                                       + HighlightColor.allCases.map(\.displayName)
        case .scopes:          return ["volume scope", "custom scope", "my volume scopes", "subset"]
        // Searchable by what it does, so "working corpus" and "document set" both find it — the
        // pane search is how a researcher who half-remembers the feature gets back to it.
        case .workingCorpora:  return ["working corpus", "document set", "sub-corpus", "fixed set", "corpus scope"]
        case .summarization:   return ["ai", "apple intelligence", "prompts", "summaries", "batch", "background"]
        case .wordCloud:       return ["stop words", "stopwords", "hidden words", "lens", "density", "typeface", "font"]
        // "reading history" / "search history" / "recents" joined the list in Wave R-1, when the
        // switch in this pane became the control for those stores as well as the session log. A
        // reader looking for where their reading history is governed must land here.
        case .researchSessions: return ["log research sessions", "logging", "session log",
                                        "history", "privacy", "recording", "trail", "activity",
                                        "delete history", "clear history", "what is recorded",
                                        "reading history", "search history", "recents"]
        case .display:         return ["text size", "font", "citations", "reading mode", "chart colors", "appearance",
                                       // #597: "Show Tips Again" lives here, and nobody looking
                                       // for it would guess "Display".
                                       "tips", "hints", "discovery"]
        case .search:          return ["scope", "snippet", "editorial notes", "defaults", "filters"]
        case .sync:            return ["icloud", "cloudkit", "devices"]
        case .connections:     return ["national archives", "catalog", "api key", "source explorer",
                                       "nara", "zotero", "citations", "library", "integration",
                                       "bibliography", "connect", "account"]
        case .dataRecovery:    return ["export", "json", "markdown", "obsidian", "backup",
                                       "broken cross-references", "report", "icloud", "log",
                                       "troubleshoot", "errors", "sync diagnostics", "erase",
                                       "delete", "start over", "clear", "reset", "recovery"]
        case .about:           return ["version", "build", "license", "credits", "acknowledgements",
                                       "help", "guide", "education", "how to", "learn", "legal",
                                       "notices", "disclaimer", "model", "gemma", "embeddinggemma",
                                       "terms of use", "on-device model", "llama",
                                       "natural-language search"]
        }
    }

    /// Whether this pane matches `query` in the iOS Settings search field.
    ///
    /// Case- and diacritic-insensitive over the label, the group name, and `keywords`, so "stop
    /// words" finds Word Cloud and "icloud" finds both sync panes. An empty query matches
    /// everything, which is what a cleared search field should show.
    func matches(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return true }
        let haystack = ([label, group.label] + keywords).joined(separator: "\n")
        return haystack.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    // MARK: Queries

    /// The panes in `group` that this platform renders, in declaration order.
    ///
    /// Declaration order is the render order: `allCases` follows the source order of the cases,
    /// which is grouped and sequenced deliberately above. That removes the five hand-maintained
    /// section arrays the macOS sidebar used to carry — and with them the failure mode where a
    /// new case compiled cleanly but shipped unreachable because nobody added it to an array.
    static func panes(in group: SettingsGroup,
                      on platform: SettingsPlatform = .current) -> [SettingsPane] {
        allCases.filter { $0.group == group && $0.platforms.contains(platform) }
    }

    /// Every pane this platform renders, grouped, skipping groups with no panes.
    static func groupedPanes(on platform: SettingsPlatform = .current) -> [(group: SettingsGroup, panes: [SettingsPane])] {
        SettingsGroup.allCases.compactMap { group in
            let panes = panes(in: group, on: platform)
            return panes.isEmpty ? nil : (group, panes)
        }
    }

    /// Fails a debug build if any pane would never render on a platform that claims it.
    ///
    /// The old macOS sidebar needed this because its sections were hand-listed; the grouped query
    /// above makes an orphan impossible by construction. It stays as a guard on the weaker
    /// remaining invariant — that no pane declares an empty platform set and silently disappears
    /// from both renderers.
    static func assertCoverage() {
        #if DEBUG
        let orphaned = allCases.filter { $0.platforms.isEmpty }
        assert(orphaned.isEmpty,
               "SettingsPane case(s) render on no platform: \(orphaned.map(\.rawValue))")
        for platform in [SettingsPlatform.iOS, .macOS] {
            let rendered = Set(groupedPanes(on: platform).flatMap(\.panes))
            let claimed = Set(allCases.filter { $0.platforms.contains(platform) })
            assert(rendered == claimed,
                   "SettingsPane grouping drops \(claimed.subtracting(rendered).map(\.rawValue)) on \(platform)")
        }
        #endif
    }
}
