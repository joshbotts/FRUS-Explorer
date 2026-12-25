// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumeAnnotationsSection

/// A volume page's "Editors’ Annotations": what editorial annotation the volume carries, in three
/// groups, and the standard layers it lacks behind a collapsed disclosure
/// (`Planning/Editors-Annotations-Design-2026-11-06.md`, §5).
///
/// One view, mounted by both volume pages, as `SemanticStorageSection` is by both storage hubs:
/// the two pages are hand-maintained twins, and a section written twice is two places to drift.
/// - **`.list`:** a `Section` in iPhone and iPad's `VolumeView`, right after the metadata header,
///   folded under its header until the reader opens it, as the page's Tags and Top subjects are
///   (L78, #2121). The header is Browse's collapsible one (`ArchivesSectionHeader`), with how many
///   layers the volume carries.
/// - **`.column`:** a block in the Mac's `CorpusVolumeDetailView`, below Top subjects. That column
///   does not scroll, and within the window's least height, 440 pt, it holds a title of up to 120 pt
///   and Top subjects, so here the section is a disclosure, collapsed until the reader opens it.
///   Open, its rows share the room left below Top subjects with the volume's structure
///   (`BoundedVolumeAnnotationsBlock`).
///
/// On both, the section stays as the reader left it, for the next volume, on the device
/// (``VolumeSectionFolds``). It renders for every volume the bundled file holds, downloaded or not,
/// and nothing for one it does not. Each row is one accessibility element; the group headings are
/// headers. Given `onOpen`, a row, and an absent row too, opens its layer's page on the Editors’
/// Annotations axis (§5.4).
///
/// Version history:
///   1.0 — 2026-11-06: the editors' annotations design, lane B
///   1.1 — 2026-11-08: sixteen rows; `text.badge.minus` (21 pt at 17) is narrower than `person.3`
///   1.1 — 2026-11-06: lane C — `onOpen`: each row opens its layer's page on the axis
///   1.2 — L78 (#2121): on iPhone and iPad the section folds from its header and starts folded; both
///          hosts read one remembered state, and both headers say how many layers the volume carries
struct VolumeAnnotationsSection: View {

    /// Where the section is mounted.
    enum Host {
        /// A `Section` of a `List`.
        case list
        /// A height-bounded block in a column that does not scroll. `room` is the column's height
        /// below the blocks above this one, which the block shares with what follows it.
        case column(room: CGFloat)
    }

    /// The volume whose annotations are shown.
    let volumeId: String
    /// Where the section is mounted.
    let host: Host
    /// Opens a layer's page on the axis; `nil` leaves the rows still.
    var onOpen: (@MainActor (AnnotationLayer) -> Void)? = nil

    /// Whether the reader has opened the section: folded until they do, then as they left it, for
    /// the next volume too, on this device (L78, #2121).
    @AppStorage(VolumeSectionFolds.annotationsKey) private var isExpanded = false

    var body: some View {
        if let presentation = VolumeAnnotationsPresentation(volumeId: volumeId) {
            switch host {
            case .list:
                Section {
                    if isExpanded {
                        VolumeAnnotationsRows(presentation: presentation, onOpen: onOpen)
                    }
                } header: {
                    ArchivesSectionHeader(
                        title: VolumeAnnotationsPresentation.title,
                        detail: VolumeSectionFolds.layers(presentation.layerCount),
                        isExpanded: isExpanded,
                        onToggle: { withAnimation { isExpanded.toggle() } })
                        .accessibilityIdentifier("volume.annotations.header")
                }
                .volumeDescriptionSpacing()
            case .column(let room):
                BoundedVolumeAnnotationsBlock(presentation: presentation, room: room,
                                              isExpanded: $isExpanded, onOpen: onOpen)
            }
        }
    }
}

// MARK: - VolumeSectionFolds

/// What a volume's page keeps of the sections that describe the volume, *Editors’ Annotations*, *Tags*
/// and *Top subjects*, on iPhone and iPad and in the Mac's Corpus Browser (L78, #2121). Each folds from
/// its header and starts folded, so that the page opens on the volume's own contents; each then stays as
/// the reader left it, for the next volume.
///
/// The owner asked for the three "collapsible, and collapsed by default" (#2121), since this
/// description of the volume pushed its contents down the page. What is kept is the device's own:
/// three `UserDefaults` keys, read through `@AppStorage`, and no field of `SyncedPreferences`, which
/// would be a CloudKit identifier. The Mac's *Editors’ Annotations* has kept its key since the
/// editors' annotations design (2026-11-06), and iPhone and iPad read the same one.
///
/// A header says what opening it gives, as a count: how many layers, tags or subjects. The counts go
/// through `CountCopy`, singular at one.
///
/// Version history:
///   1.0 — L78 (#2121): initial implementation
///   1.1 — L180: the Mac's page has *Tags* too
enum VolumeSectionFolds {

    /// Whether *Editors’ Annotations* is open, on every platform.
    static let annotationsKey = "frus.browser.volumeAnnotations.expanded"
    /// Whether *Tags* is open, on every platform.
    static let tagsKey = "frus.browser.volumeTags.expanded"
    /// Whether *Top subjects* is open, on every platform.
    static let subjectsKey = "frus.browser.volumeSubjects.expanded"

    /// The three keys.
    static let keys = [annotationsKey, tagsKey, subjectsKey]

    /// Forgets every fold at a UI test's launch, so that each launch opens on the folded page a new
    /// reader sees, whatever an earlier test opened. A launch argument cannot pin them: the argument
    /// domain outranks the app's own, so a section a test opened would still read as folded. Nothing
    /// happens outside a UI test (`FRUS_UI_TEST_MODE`).
    ///
    /// - Parameters:
    ///   - environment: The process's environment.
    ///   - defaults: Where the folds are kept.
    static func forgetForUITest(environment: [String: String], defaults: UserDefaults = .standard) {
        guard environment["FRUS_UI_TEST_MODE"] == "1" else { return }
        for key in keys { defaults.removeObject(forKey: key) }
    }

    /// "1 layer" / "13 layers": how many layers of annotation the volume carries.
    ///
    /// - Parameter count: How many layers.
    /// - Returns: The phrase.
    static func layers(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "browser.volume.fold.layers.one", defaultValue: "%@ layer"),
                         many: String(localized: "browser.volume.fold.layers.many", defaultValue: "%@ layers"))
    }

    /// The heading of a volume's tags, on every platform.
    static var tagsTitle: String {
        String(localized: "browser.volume.tags.header", defaultValue: "Tags")
    }

    /// "1 tag" / "30 tags": how many tags the volume carries.
    ///
    /// - Parameter count: How many tags.
    /// - Returns: The phrase.
    static func tags(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "browser.volume.fold.tags.one", defaultValue: "%@ tag"),
                         many: String(localized: "browser.volume.fold.tags.many", defaultValue: "%@ tags"))
    }

    /// "1 subject" / "15 subjects": how many top subjects the volume has.
    ///
    /// - Parameter count: How many subjects.
    /// - Returns: The phrase.
    static func subjects(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "browser.volume.fold.subjects.one", defaultValue: "%@ subject"),
                         many: String(localized: "browser.volume.fold.subjects.many", defaultValue: "%@ subjects"))
    }

    /// How many subjects `VolumeSubjectsChips` draws for `volumeId`: its top subjects in the bundled
    /// aggregate, or none for the one volume the aggregate does not cover.
    ///
    /// - Parameter volumeId: The manifest volume id.
    /// - Returns: The count.
    static func subjectCount(forVolumeId volumeId: String) -> Int {
        VolumeSubjectProfilesStore.shared?.topSubjects(forVolumeId: volumeId)?.count ?? 0
    }
}

extension View {
    /// The spacing after a section of an iPhone or iPad volume page that describes the volume: its
    /// details, and Editors’ Annotations, Tags and Top subjects (L78, #2121). The list's compact
    /// spacing, so that, folded, the four stand together above the volume's contents. At the default
    /// spacing each folded header took 58 pt on an iPhone 17 under iOS 27.0, and the first row of
    /// the contents ran 21 pt under the tab shell's banner (`VolumeAnnotationsSectionTests`,
    /// 2026-11-30). The Mac's `List` sets no section spacing, and the Mac draws no `VolumeView`.
    ///
    /// - Returns: The section, spaced compactly on iOS.
    @ViewBuilder
    func volumeDescriptionSpacing() -> some View {
        #if os(iOS)
        listSectionSpacing(.compact)
        #else
        self
        #endif
    }
}

// MARK: - VolumeColumnFoldTitle

/// The title of a disclosure in the Mac's volume column: the section's name as a heading, and how
/// much it holds, so a collapsed block still says what opening it gives (L78, #2121). *Tags*, *Top
/// subjects* and *Editors’ Annotations* each draw one. A click anywhere on it opens and closes its block
/// (`togglesDisclosure(_:)`, which the caller applies).
///
/// Version history:
///   1.0 — L78 (#2121): initial implementation
struct VolumeColumnFoldTitle: View {
    /// The section's name.
    let title: String
    /// How much it holds — `15 subjects`.
    let detail: String
    /// The heading's accessibility identifier.
    let identifier: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(identifier)
            Spacer(minLength: 8)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}

// MARK: - VolumeAnnotationsRows

/// The section's rows: each group's heading and rows, then the disclosure of the standard layers
/// the volume lacks. Shared by both hosts.
struct VolumeAnnotationsRows: View {
    /// What the rows say.
    let presentation: VolumeAnnotationsPresentation
    /// Opens a layer's page on the axis; `nil` leaves the rows still.
    var onOpen: (@MainActor (AnnotationLayer) -> Void)? = nil

    /// Whether the disclosure is open; collapsed by default (§5.2).
    @State private var showsAbsent = false

    var body: some View {
        ForEach(presentation.groups) { group in
            Text(group.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("volume.annotations.group.\(group.id.rawValue)")
            ForEach(group.rows) { row in
                opening(row.layer, label: row.accessibilityLabel,
                        identifier: "volume.annotations.\(row.id)") {
                    VolumeAnnotationsRowView(row: row, opens: onOpen != nil)
                }
            }
        }
        if !presentation.absent.isEmpty {
            DisclosureGroup(isExpanded: $showsAbsent) {
                ForEach(presentation.absent) { row in
                    opening(row.layer, label: row.accessibilityLabel,
                            identifier: "volume.annotations.absent.\(row.id)") {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.label)
                                if !row.note.isEmpty {
                                    Text(row.note)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            if onOpen != nil { VolumeAnnotationsRowView.chevron }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } label: {
                Text(presentation.absentTitle)
                    .togglesDisclosure($showsAbsent)
            }
            .accessibilityIdentifier("volume.annotations.absent")
        }
    }

    /// A row as one accessibility element: a button that opens `layer`'s page when the host passed
    /// `onOpen`, and a still row otherwise.
    @ViewBuilder
    private func opening<Content: View>(_ layer: AnnotationLayer, label: String, identifier: String,
                                        @ViewBuilder content: () -> Content) -> some View {
        if let onOpen {
            Button {
                onOpen(layer)
                #if DEBUG
                print("[VolumeAnnotationsRows] Open → \(layer.rawValue)")
                #endif
            } label: {
                content()
                    // Both modifiers, in this order — the #312 full-row tap-target idiom.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .accessibilityHint(String(localized: "browser.volume.annotations.row.hint",
                                      defaultValue: "Opens what the editors did, and the volumes that carry it."))
            .accessibilityIdentifier(identifier)
        } else {
            content()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
                .accessibilityIdentifier(identifier)
        }
    }
}

// MARK: - VolumeAnnotationsRowView

/// One layer: its symbol, its name and its counts, and, when the row opens the layer's page, a
/// chevron. The text wraps at any size and is never truncated. What VoiceOver reads is set by the
/// row's container (`VolumeAnnotationsRows`), as one sentence.
struct VolumeAnnotationsRowView: View {
    /// The layer.
    let row: VolumeAnnotationsPresentation.Row
    /// `true` when the row opens the layer's page.
    var opens: Bool = false

    /// The trailing mark of a row that opens a page, as Browse's rows draw it.
    static var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }

    // The symbols' column, as wide as the widest of the sixteen, `person.3`, at the body size, so
    // every row's text starts at the same place: 28 pt at the Mac's 13 pt body and 36 at iOS's
    // 17 (measured with AppKit, 2026-11-06). A floor of 22 let five symbols push their text right
    // on iOS, by up to 14 pt, and `person.3` on the Mac. It scales with the text, as the symbols do.
    #if os(macOS)
    @ScaledMetric(relativeTo: .body) private var symbolWidth: CGFloat = 28
    #else
    @ScaledMetric(relativeTo: .body) private var symbolWidth: CGFloat = 36
    #endif

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: row.symbol)
                .foregroundStyle(.secondary)
                .frame(width: symbolWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.label)
                Text(row.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if opens {
                Spacer(minLength: 8)
                Self.chevron
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - BoundedVolumeAnnotationsBlock

/// The section in a column that does not scroll: a disclosure headed "Editors’ Annotations" and how
/// many layers the volume carries, collapsed until the reader opens it and as they left it after
/// (``VolumeSectionFolds``), whose rows can never crowd the volume's structure out of the Mac's
/// `CorpusVolumeDetailView`.
///
/// Open, the rows hug a short section and scroll inside a tall one, as `BoundedSubjectsBlock`'s
/// chips do, but their cap is not fixed: they take at most half the room the column has below Top
/// subjects, less the block's own title and padding, so the structure keeps the other half; never
/// more than 200 pt, and never less than about two rows. The host measures that room and passes it
/// in. A fixed cap of 200 left the structure no room at the window's least height, 440 pt: in the
/// check copy on 2026-11-06, Front Matter and Contents fell below the window's edge. Nor could the
/// column's `VStack` share the room by itself: given a flexible height, the rows still took their
/// full 200 inside the Mac's `DisclosureGroup`, which lays its content out at its ideal size.
///
/// Version history:
///   1.0 — 2026-11-06: the editors' annotations design, lane B
///   1.1 — L78 (#2121): the open state is `VolumeAnnotationsSection`'s, which iPhone and iPad read too,
///          and the title says how many layers the volume carries (`VolumeColumnFoldTitle`)
struct BoundedVolumeAnnotationsBlock: View {
    /// What the rows say.
    let presentation: VolumeAnnotationsPresentation

    /// The column's height below the blocks above this one, shared with the volume's structure.
    let room: CGFloat

    /// Whether the reader has opened the section, kept by `VolumeAnnotationsSection` under
    /// ``VolumeSectionFolds/annotationsKey``: it stays as they left it for the next volume.
    @Binding var isExpanded: Bool

    /// Opens a layer's page on the axis; `nil` leaves the rows still.
    var onOpen: (@MainActor (AnnotationLayer) -> Void)? = nil

    /// The tallest the open rows may grow before they scroll internally.
    @ScaledMetric(relativeTo: .body) private var maxHeight: CGFloat = 200

    /// The least the open rows are given when the column is short: about two rows, so the block still
    /// shows what it holds and scrolls to the rest.
    static let leastRowsHeight: CGFloat = 64
    @ScaledMetric(relativeTo: .body) private var minHeight: CGFloat = Self.leastRowsHeight

    /// The block's own title, the disclosure's spacing and the padding, which the room pays for too.
    @ScaledMetric(relativeTo: .headline) private var chromeHeight: CGFloat = 40

    /// The rows' natural height at the current column width, measured live.
    @State private var naturalHeight: CGFloat = 0

    /// The most the open rows may take: half the room, less the block's chrome, within the floor and
    /// the cap.
    private var rowsCap: CGFloat {
        min(maxHeight, max(minHeight, room / 2 - chromeHeight))
    }

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 6) {
                    VolumeAnnotationsRows(presentation: presentation, onOpen: onOpen)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { naturalHeight = $0 }
            }
            // Hug a short section (height == natural), cap a tall one (scrolls internally). Starts at
            // 0 before the first measurement, as `BoundedSubjectsBlock` does.
            .frame(height: min(naturalHeight, rowsCap))
            .scrollDisabled(naturalHeight <= rowsCap)
        } label: {
            VolumeColumnFoldTitle(title: VolumeAnnotationsPresentation.title,
                                  detail: VolumeSectionFolds.layers(presentation.layerCount),
                                  identifier: "volume.annotations.header")
                .togglesDisclosure($isExpanded)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - VolumeColumnRoom

/// How tall an open block of chips, *Tags* or *Top subjects*, may be in the Mac's volume column (L180).
///
/// The column doesn't scroll, and three blocks that fold stand between the volume's title and its contents. So an open one
/// takes no more than an equal share with the other open ones and the contents: however many the reader opens, the contents
/// keep as much room as any one of them. Each block also has a cap of its own, which decides in all but a short window. Near
/// the window's least height the contents and *Editors’ Annotations* have their floors first.
///
/// It goes by what the blocks don't change, the column's height and what stands in it whatever they hold, so that no cap
/// depends on the block it caps.
///
/// Version history:
///   1.0 — L180: initial implementation
enum VolumeColumnRoom {

    /// The most an open block of chips may take.
    ///
    /// - Parameters:
    ///   - room: The column's height, less the volume's title, the blocks' own title rows and the caption under open subjects.
    ///   - openChips: How many blocks of chips are open.
    ///   - annotationsFloor: The least *Editors’ Annotations* is given, or `nil` while it is folded.
    ///   - contentsFloor: The least the volume's contents are given.
    ///   - least: The least an open block shows: one heading and its first line of chips.
    /// - Returns: The height, never under `least`.
    static func chipsCap(room: CGFloat, openChips: Int, annotationsFloor: CGFloat?, contentsFloor: CGFloat,
                         least: CGFloat) -> CGFloat {
        guard openChips > 0 else { return least }
        let equalShare = room / CGFloat(openChips + (annotationsFloor == nil ? 0 : 1) + 1)
        let overTheFloors = (room - contentsFloor - (annotationsFloor ?? 0)) / CGFloat(openChips)
        return max(least, min(equalShare, overTheFloors))
    }
}

// MARK: - Disclosure titles

extension View {
    /// On the Mac, a click on a disclosure's title opens and closes it, as one on its triangle does.
    /// A Mac `DisclosureGroup` toggles from the triangle alone, a target a few points wide, and the
    /// walk of the check copy on 2026-11-06 clicked "Editors’ Annotations" first, to no effect.
    /// iOS toggles from the whole row already, so there this changes nothing. The Mac's Top subjects
    /// block uses it too, since L78 (#2121).
    ///
    /// - Parameter isExpanded: The disclosure's open state.
    /// - Returns: The title, which a click opens and closes on the Mac.
    func togglesDisclosure(_ isExpanded: Binding<Bool>) -> some View {
        #if os(macOS)
        contentShape(Rectangle())
            .onTapGesture { withAnimation { isExpanded.wrappedValue.toggle() } }
        #else
        self
        #endif
    }
}
