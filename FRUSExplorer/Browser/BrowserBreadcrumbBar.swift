// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - BrowserBreadcrumbBar

/// A horizontally scrollable breadcrumb trail showing the current navigation depth
/// within the Browser view.
///
/// Each crumb is a tappable button that pops `navigationPath` back to that level.
/// The rightmost (current) crumb is styled as primary text and is not interactive.
/// A fixed root crumb labelled "FRUS" always appears first; tapping it clears the
/// path entirely and returns to `CorpusView` in the detail pane.
///
/// ## Platform behaviour
/// The bar is added via `.safeAreaInset(edge: .top)` in `BrowserView.levelView` so
/// it floats below the navigation bar and scrolls content insets correctly on both
/// `NavigationSplitView` (iPad/macOS) and `NavigationStack` (iPhone) layouts.
///
/// ## Document-level suppression
/// `BrowserView.levelView` does **not** inject this bar when the current level is
/// `.document`. A full corpus-to-document path wraps to 2–3 rows on a narrow screen,
/// occupying ~100 pt and blocking the document header. The navigation bar title and
/// back button are sufficient once inside a document.
///
/// Version history:
///   1.0 — Session 32: initial implementation
///   1.1 — Session 50: replaced horizontal ScrollView with BreadcrumbFlowLayout so long
///          paths wrap to multiple lines instead of scrolling off-screen
///   1.2 — Session 56: expand interactive crumb tap targets to 44 pt minimum vertical
///          height (HIG requirement for touch targets on iOS)
///   1.3 — Session 121: bar is suppressed at the document level in BrowserView.levelView
///          to prevent the wrapped multi-row path from blocking document content
///   1.4 — Session 1 / #237: individual crumbs are width-capped (tail-truncated) so a
///          paragraph-length volume title can't blow up the flow layout; the full label
///          stays available to VoiceOver
///   1.5 — #1491 review round 1: a document crumb names a document the volume prints without a
///          number "Unnumbered (d710a-1)" (`CitableDocumentNumber.unnumberedLabel`), where it
///          printed "Doc. [Unnumbered document following …]"
///   1.6 — 2026-11-06: the editors' annotations design, lane C — crumbs for the Editors’
///          Annotations axis and a layer's page, by the layer's name
///   1.7 — 2026-11-15: #1905 (L15) — the subject index's crumb reads *Subjects*
///   1.8 — L150 (the owner's answer 649): a volume's crumb draws the volume's title without the series' name, as
///          its page's bar does (`breadcrumbDrawnLabel`); VoiceOver still reads the whole title
struct BrowserBreadcrumbBar: View {

    let path: [BrowserViewModel.BrowserLevel]
    /// Called with the index to pop to (0-based into `path`), or `nil` to clear.
    let onNavigate: (Int?) -> Void

    var body: some View {
        BreadcrumbFlowLayout(horizontalSpacing: 4, verticalSpacing: 4) {
            // Root crumb — always present, no separator
            crumbButton(label: String(localized: "browser.breadcrumb.root",
                                     defaultValue: "FRUS"),
                        isCurrent: path.isEmpty) {
                onNavigate(nil)
            }

            // Each subsequent crumb is a "separator + button" pair laid out as one unit
            // so the separator and its crumb never split across rows.
            ForEach(Array(path.enumerated()), id: \.offset) { index, level in
                HStack(spacing: 2) {
                    separator
                    crumbButton(label: level.breadcrumbLabel,
                                drawn: level.breadcrumbDrawnLabel,
                                isCurrent: index == path.count - 1) {
                        onNavigate(index)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.bar)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    // MARK: - Private

    private var separator: some View {
        Image(systemName: "chevron.right")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }

    /// The widest a single crumb may render before its label tail-truncates. A volume
    /// crumb carries the volume's title, which for older volumes can run hundreds of
    /// characters — uncapped, one crumb becomes an enormous block that blows up the wrapping
    /// flow layout. The full string stays available to VoiceOver via `accessibilityLabel`.
    /// (#237) At 12 points the series' name alone, *Foreign Relations of the United States,*
    /// and a space, takes 221 points, so a crumb drawn with it showed none of the volume's own
    /// words; a volume's crumb draws them first (`breadcrumbDrawnLabel`, L150).
    private static let maxCrumbWidth: CGFloat = 220

    /// A crumb: `drawn`, or `label` where it's `nil`, drawn in one line within `maxCrumbWidth`, and `label` read by
    /// VoiceOver. The current level's crumb is text; every other is a button that calls `action`.
    @ViewBuilder
    private func crumbButton(label: String, drawn: String? = nil, isCurrent: Bool,
                             action: @escaping () -> Void) -> some View {
        if isCurrent {
            Text(drawn ?? label)
                .font(.caption)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: Self.maxCrumbWidth, alignment: .leading)
                .accessibilityLabel(label)
                // Non-interactive current crumb: match the padding of interactive crumbs
                // so the bar height stays consistent as the user navigates.
                .padding(.vertical, 12)
        } else {
            Button(action: action) {
                Text(drawn ?? label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: Self.maxCrumbWidth, alignment: .leading)
                    .accessibilityLabel(label)
                    // Vertical padding expands the rendered hit area to ≥ 44 pt
                    // (caption text ≈ 12 pt + 12 pt top + 12 pt bottom = 36 pt visual,
                    //  but .contentShape expands the tap zone to the full padded frame).
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
        }
    }
}

// MARK: - BreadcrumbFlowLayout

/// A custom SwiftUI `Layout` that wraps breadcrumb chips to new rows when they
/// overflow the available width — analogous to CSS `flex-wrap: wrap`.
///
/// ## Testability
/// `computeRowAssignments(itemWidths:containerWidth:horizontalSpacing:)` is a
/// `static` method so unit tests can verify wrapping behaviour without a render pass.
///
/// Version history:
///   1.0 — Session 50: initial implementation
struct BreadcrumbFlowLayout: Layout {

    /// Horizontal gap between items on the same row.
    var horizontalSpacing: CGFloat = 4

    /// Vertical gap between rows.
    var verticalSpacing: CGFloat = 4

    // MARK: - Row Assignment (static for testability)

    /// Assigns each item to a row, greedily packing items left-to-right and wrapping
    /// when the next item would exceed `containerWidth`.
    ///
    /// - Parameters:
    ///   - itemWidths: Measured width of each item, in layout order.
    ///   - containerWidth: Available width from the parent proposal.
    ///   - horizontalSpacing: Gap inserted between consecutive items on the same row.
    /// - Returns: An array whose element at index `i` is the 0-based row number
    ///   assigned to item `i`.
    static func computeRowAssignments(
        itemWidths: [CGFloat],
        containerWidth: CGFloat,
        horizontalSpacing: CGFloat
    ) -> [Int] {
        var assignments: [Int] = []
        var currentRow = 0
        var rowWidth: CGFloat = 0

        for (i, width) in itemWidths.enumerated() {
            if i == 0 {
                rowWidth = width
                assignments.append(0)
            } else {
                let needed = rowWidth + horizontalSpacing + width
                if needed <= containerWidth {
                    rowWidth = needed
                    assignments.append(currentRow)
                } else {
                    currentRow += 1
                    rowWidth = width
                    assignments.append(currentRow)
                }
            }
        }
        return assignments
    }

    // MARK: - Layout Protocol

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let containerWidth = proposal.width ?? .infinity
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let assignments = Self.computeRowAssignments(
            itemWidths: sizes.map(\.width),
            containerWidth: containerWidth,
            horizontalSpacing: horizontalSpacing
        )
        let rowCount = (assignments.max() ?? 0) + 1
        var maxHeightPerRow = [CGFloat](repeating: 0, count: rowCount)
        for (i, row) in assignments.enumerated() {
            maxHeightPerRow[row] = max(maxHeightPerRow[row], sizes[i].height)
        }
        let totalHeight = maxHeightPerRow.reduce(0, +)
            + CGFloat(rowCount - 1) * verticalSpacing
        return CGSize(width: containerWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let containerWidth = bounds.width
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let assignments = Self.computeRowAssignments(
            itemWidths: sizes.map(\.width),
            containerWidth: containerWidth,
            horizontalSpacing: horizontalSpacing
        )
        let rowCount = (assignments.max() ?? 0) + 1

        // Row heights
        var maxHeightPerRow = [CGFloat](repeating: 0, count: rowCount)
        for (i, row) in assignments.enumerated() {
            maxHeightPerRow[row] = max(maxHeightPerRow[row], sizes[i].height)
        }

        // Row top y-offsets
        var rowY = [CGFloat](repeating: 0, count: rowCount)
        var y = bounds.minY
        for row in 0..<rowCount {
            rowY[row] = y
            y += maxHeightPerRow[row] + verticalSpacing
        }

        // Place subviews left-to-right within each row
        var rowX = [CGFloat](repeating: bounds.minX, count: rowCount)
        for (i, subview) in subviews.enumerated() {
            let row = assignments[i]
            subview.place(
                at: CGPoint(x: rowX[row], y: rowY[row]),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: sizes[i].width, height: maxHeightPerRow[row])
            )
            rowX[row] += sizes[i].width + horizontalSpacing
        }
    }
}

// MARK: - BrowserLevel breadcrumb label

extension BrowserViewModel.BrowserLevel {

    /// Short display label for use in the breadcrumb bar.
    var breadcrumbLabel: String {
        switch self {
        case .corpus:
            return String(localized: "browser.breadcrumb.corpus", defaultValue: "Corpus")
        case .subseries(let group):
            return group.subseries
        case .volume(let entry):
            return entry.displayTitle
        case .compilation(_, let section):
            return section.title
        case .document(let entry):
            if let num = entry.documentNumber {
                // A document the volume prints without a number: "Unnumbered (d710a-1)", never its
                // bracketed description (#1491).
                if CitableDocumentNumber.isUnnumbered(printed: num) {
                    return CitableDocumentNumber.unnumberedLabel(documentId: entry.documentId)
                }
                return String(localized: "browser.breadcrumb.doc",
                              defaultValue: "Doc. \(num)")
            }
            return String(entry.header.prefix(40))
        case .people:
            return String(localized: "browser.breadcrumb.people", defaultValue: "People")
        case .subjects:
            return String(localized: "browser.breadcrumb.subjects", defaultValue: "Subjects")
        case .subseriesIndex:
            return String(localized: "browser.breadcrumb.subseriesIndex", defaultValue: "Subseries")
        case .catalogue:
            return String(localized: "browser.breadcrumb.catalogue", defaultValue: "All Volumes")
        case .volumeList(let spec):
            return spec.title
        case .administrations:
            return String(localized: "browser.breadcrumb.administrations",
                          defaultValue: "Administrations")
        case .editors:
            return String(localized: "browser.breadcrumb.editors", defaultValue: "Editors")
        case .scopes:
            return String(localized: "browser.breadcrumb.scopes", defaultValue: "My Scopes")
        case .scopeEditor:
            return String(localized: "browser.breadcrumb.scopeEditor", defaultValue: "Edit Scope")
        case .corpora:
            return String(localized: "browser.breadcrumb.corpora", defaultValue: "Working Corpora")
        case .corpusDocuments(_, let name):
            return name
        case .archives:
            return String(localized: "browser.breadcrumb.archives", defaultValue: "Archives")
        case .archivalCollection(_, let name):
            return name
        case .clusters:
            return String(localized: "browser.breadcrumb.clusters", defaultValue: "Clusters")
        case .clusterDocuments(_, let label):
            return label
        case .annotations:
            return VolumeAnnotationsPresentation.title
        case .annotationCategory(let id, _):
            return AnnotationLayer(rawValue: id)?.label ?? id
        }
    }

    /// The words the breadcrumb draws for this level, where `breadcrumbLabel` is what VoiceOver reads. A volume's crumb
    /// draws its title without the series' name, as its page's bar does (`VolumeBarTitle`; L150, the owner's answer
    /// 649), and every other crumb draws its label.
    var breadcrumbDrawnLabel: String {
        if case .volume(let entry) = self {
            return VolumeBarTitle.drawnTitle(for: entry.displayTitle)
        }
        return breadcrumbLabel
    }
}

// MARK: - BrowsePageName

/// Where a Browse page names itself in its own content: on an iPad at a regular width, and nowhere else.
/// Row L98 of the plan of record from 2026-11-25 drew it on a cluster's page (#2158), row L101 on four
/// more, and row L103 on the lists an editors' annotation layer opens.
///
/// Each of these pages is titled by the label Browse draws for the row that opened it, the label its
/// breadcrumb gives it too (`breadcrumbLabel`, above), and on an iPhone or the Mac that title names the
/// page: the bar draws it, and an iPhone's breadcrumb as well. On an iPad at a regular width nothing is
/// sure to: Browse draws no breadcrumb there (`BrowserView.breadcrumbBarIfAppropriate`, #238), and with
/// the floating tab bar showing iPadOS draws no inline title on the window's bar (#1430). The gate is the
/// breadcrumb's, by the same two values and for its reasons: a Plus or Max iPhone held wide reports a
/// regular width and keeps its bottom tab bar, whose bar draws the title, and an iPad at a compact width
/// (Slide Over, a narrow Split View or window) has that bar and the breadcrumb besides.
///
/// It does not ask how the tab view is shown (SwiftUI's `tabBarPlacement`). With the sidebar the bar draws
/// the title too, so the page is named twice, on the bar and at the top of the page, as a volume's page
/// names its volume; asked, the name would come and go as the reader opened and closed the sidebar over
/// the page.
///
/// The pages that read it, each through ``BrowsePageNameRow`` as the first row of its own first card: a
/// cluster's (`ClusterDocumentsView`), a subseries's (`SubseriesView`), a custom scope's volumes from My
/// Scopes and every list an editors' annotation layer opens (`VolumeListView`, for a spec that asks,
/// ``VolumeListSpec/namesItselfInPage``), a working corpus's documents (`CorpusDocumentsView`) and an
/// editors' annotation layer's page (`AnnotationCategoryView`). Which of Browse's pages need it, and how
/// the others name themselves, is row L101's record in that plan, and row L103's for the layer's lists.
///
/// A rule over values, which the unit target reads off the main actor (`ClusterPageNameRuleTests`).
///
/// Version history:
///   1.0 — row L98 (#2158): initial implementation, as `ClusterPageName` in `ClustersBrowseView.swift`
///   1.1 — row L101: named for Browse and moved here, beside the breadcrumb whose gate it is, for the four
///          pages that read it through ``BrowsePageNameRow`` with the cluster's
enum BrowsePageName {

    /// Whether a page draws its name as its first row.
    /// - Parameters:
    ///   - isPad: whether the device's idiom is the iPad's.
    ///   - isRegularWidth: whether the page is drawn at a regular horizontal size class.
    static func isDrawnInPage(isPad: Bool, isRegularWidth: Bool) -> Bool {
        isPad && isRegularWidth
    }
}

// MARK: - BrowsePageNameRow

/// A Browse page's name, as the first row of its own first card where ``BrowsePageName`` says, and
/// nothing elsewhere: on an iPhone, a compact iPad and the Mac it adds no row, so their lists are as
/// they were.
///
/// Drawn as a volume's page draws its title (`VolumeMetadataView`): in the headline type, wrapping to as
/// many lines as it needs, selectable, and a heading in VoiceOver's rotor. The identifier is the page's
/// own, by which a UI test finds the row without knowing the name.
///
/// Version history:
///   1.0 — row L101: initial implementation, the row that row L98 drew on a cluster's page (#2158), for
///          every page that names itself
struct BrowsePageNameRow: View {

    /// The page's name: the label Browse draws for the row that opened it, which is the page's title.
    let name: String

    /// The row's accessibility identifier, which the UI tests read.
    let identifier: String

    #if os(iOS)
    /// With the idiom, whether the row is drawn (``BrowsePageName``).
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        if isDrawn {
            Text(name)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(identifier)
        }
    }

    /// Whether the page names itself here: on an iPad at a regular width. Never on the Mac, whose windows
    /// show the title.
    private var isDrawn: Bool {
        #if os(iOS)
        BrowsePageName.isDrawnInPage(isPad: UIDevice.current.userInterfaceIdiom == .pad,
                                     isRegularWidth: horizontalSizeClass == .regular)
        #else
        false
        #endif
    }
}
