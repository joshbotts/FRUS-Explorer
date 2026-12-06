// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ArchivalAllUnitsSheet

/// Every archival unit an era reaches, not just the twelve the chart draws (#825c).
///
/// ## Why this exists as its own screen
/// The Collections ranking has always capped at twelve rows, and its caption has always counted
/// the units reached in the hundreds — 214 collections in a scoped era, 1,800-odd in the widest.
/// The rows past the cap were reachable nowhere: the table inspector and the CSV export both
/// carried the *capped* twelve, so the full list could not be obtained inside the app or taken
/// out of it. A reader who saw "draw on 214 collections" and wanted the other 202 had no move.
///
/// ## What it does not do
/// It does not re-rank, re-weight or re-filter. It is the same derivation the chart above it
/// used, with the row cap lifted, so the two can never tell different stories — the era, the
/// unit lens, the weight and the umbrella chip all arrive as parameters rather than being
/// re-decided here.
///
/// Rows that cannot open (a collection id the authority does not carry) render without a
/// chevron rather than as a control that does nothing.
///
/// Version history:
///   1.0 — Session 2026-08-10: #825(c)
///   1.1 — 2026-09-25: #1374 review, round 1 — the CSV's "(and 1 other)" through
///         `ArchivalCounts.exportReading`, where it wrote "(and 1 others)"; the header's unit
///         count through `CountCopy.phrase`"
///   1.2 — 2026-09-25: #1461 — a macOS body that is a plain `VStack`: a header row with the title
///         and the Export menu, the list, and a bottom bar with a default-button Done. The Mac drew
///         the one `NavigationStack`'s Done and never its Export menu at `.primaryAction`, so the
///         uncapped CSV was unreachable there. iOS keeps the `NavigationStack` and its toolbar
///   1.3 — 2026-12-06 (row L118): no count of the device's, since the ranking's export states the whole
///         published series
///   1.4 — 2026-12-06 (row L118, the owner's answer 260): the export names the count and the day of the file the
///         ranking was read from (`ArchivalRanking.seriesCount`)
struct ArchivalAllUnitsSheet: View {

    /// The era the rows describe.
    let band: ArchivalEraBand
    /// Named collections or central-file classes.
    let lens: ArchivalUnitLens
    /// Documents or volumes.
    let weight: ArchivalWeight
    /// Whether the `Central Files` umbrella is withheld, exactly as the chart had it.
    let hidingUmbrella: Bool
    /// The derivation the chart used.
    let data: ArchivalCollectionsData
    /// The active volume scope's label, so this list's CSV names the same population the chart's
    /// does (#827).
    var scopeLabel: String?
    /// Opens one row, delegated to the host so the destination logic lives in one place.
    let onOpen: (ArchivalRankingRow) -> Void
    /// Whether a row has a destination at all.
    let canOpen: (ArchivalRankingRow) -> Bool

    @Environment(\.dismiss) private var dismiss
    /// Delivery for this table's own CSV — the uncapped one.
    @State private var exportBox = SeriesExportBox()

    /// The uncapped ranking. `limit:` is the row cap the chart applies; `.max` lifts it.
    private var ranking: ArchivalRanking {
        data.ranking(band: band, lens: lens, weight: weight,
                     hidingUmbrella: hidingUmbrella, limit: .max)
    }

    var body: some View {
        #if os(macOS)
        // #1461, the #1377 class: given this sheet's one NavigationStack, the Mac sheet drew Done
        // and did not draw the Export menu, a `Menu` at `.primaryAction`, so on the Mac the uncapped
        // list could not be exported at all. Every control is placed here instead: the Export menu
        // at the right of the title row, Done in the bottom bar.
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                exportControl
                    .fixedSize()
            }
            .padding(20)
            Divider()
            unitList
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            HStack {
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .seriesExportPresentation(exportBox)
        .frame(minWidth: 520, minHeight: 520)
        #else
        NavigationStack {
            unitList
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) { exportControl }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    }
                }
        }
        .seriesExportPresentation(exportBox)
        #endif
    }

    /// The sheet's title, for both platforms' chrome.
    private var title: String {
        String(localized: "archival.allUnits.title", defaultValue: "Every Unit")
    }

    /// Every unit the era reaches, under the header that counts them and the footer that says what
    /// they are ranked by. Both platforms' chrome wrap this one list.
    private var unitList: some View {
        List {
            WrappingFooterSection {
                ForEach(Array(ranking.rows.enumerated()), id: \.element.id) { index, row in
                    rowView(index: index, row: row)
                }
            } header: {
                Text(header)
            } footer: {
                Text(footer)
            }
        }.measuresLastRows()
    }

    /// The Export menu, writing the whole list — the uncapped table the screen draws — as CSV. One
    /// declaration for both platforms' chrome, so the Mac's export and the iOS one cannot drift.
    private var exportControl: some View {
        AnalyticsSectionExportControl(
            isEnabled: !ranking.rows.isEmpty,
            exportCSV: { exportBox.deliver(table, provenance) })
    }

    @ViewBuilder
    private func rowView(index: Int, row: ArchivalRankingRow) -> some View {
        let opens = canOpen(row)
        Button {
            guard opens else { return }
            onOpen(row)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(index + 1).")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
                // `label`, not `name`: `disambiguate` appends the repository (and, failing that,
                // the authority id) to names carried by more than one record. Drawing `name`
                // here would print `White House Central Files` six times over in one band —
                // six identical rows, each opening a different collection.
                VStack(alignment: .leading, spacing: 1) {
                    Text(row.label)
                        .font(.callout)
                    // #828: the key stays, because the key is what a pull slip needs; the gloss
                    // sits under it so a reader who does not already know `793.94` can read it.
                    if let gloss = row.gloss {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(gloss)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            // #1257: the code names other places too, and the name alone would
                            // assert otherwise.
                            GlossAlternatesLink(alternates: row.glossAlternates, key: row.label)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(row.value, format: .number)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                if opens {
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            // A greedy frame first, then the shape: without both, only the glyphs are tappable.
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!opens)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(opens ? .isButton : [])
    }

    /// "3,665 units · 1948–1960" — grouped and singular at one (#1374 review, round 1), where it
    /// read "3665 units" beneath a button that read the same number.
    private var header: String {
        String(format: String(localized: "archival.allUnits.header %@ %@",
                              defaultValue: "%1$@ · %2$@"),
               CountCopy.phrase(ranking.rows.count,
                                one: String(localized: "archival.allUnits.header.units.one",
                                            defaultValue: "%@ unit"),
                                many: String(localized: "archival.allUnits.header.units.many",
                                             defaultValue: "%@ units")),
               band.title)
    }

    private var footer: String {
        String(format: String(
            localized: "archival.allUnits.footer %@ %@",
            defaultValue: "Ranked by %1$@, same as the chart. %2$@"),
            weight.title.lowercased(),
            hidingUmbrella && lens == .namedCollections
                ? String(localized: "archival.allUnits.footer.umbrella",
                         defaultValue: "The Central Files umbrella record is withheld here too, so this list and the chart above count the same population.")
                : String(localized: "archival.allUnits.footer.everything",
                         defaultValue: "Nothing is withheld."))
    }

    /// The whole list as a table — the value the CSV writes, so the export and the screen cannot
    /// disagree about which rows are in it.
    private var table: ChartInspectorData {
        ChartInspectorData(
            id: "archival.allUnits",
            title: String(format: String(localized: "archival.allUnits.export.title %@ %@",
                                         defaultValue: "%1$@ — every unit, %2$@"),
                          lens.title, band.title),
            columns: [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                weight.title,
            ],
            rowCells: ranking.rows.map { row in
                // The gloss travels into the CSV too: a spreadsheet of bare decimal numbers is
                // the same problem one layer out.
                //
                // #1257: a spreadsheet cannot pop over, and a bare name would assert the code
                // means one place. The COUNT travels instead of the list — twenty-one cay names
                // in one cell is not a readable export, and the reader who needs them has the
                // key and the app.
                let reading = row.gloss.map { gloss -> String in
                    ArchivalCounts.exportReading(gloss: gloss,
                                                 alternates: row.glossAlternates.count)
                }
                return [[row.label, reading].compactMap { $0 }.joined(separator: " — "),
                        row.category.displayName, "\(row.value)"]
            })
    }

    private var provenance: AnalyticsProvenance {
        ArchivalAnalyticsExport.ranking(
            band: band, lens: lens, weight: weight,
            hiddenUmbrella: ranking.hiddenUmbrellaValue, unitsReached: ranking.unitsReached,
            bandVolumeCount: ranking.bandVolumeCount,
            noteCount: ranking.bandNoteCount, shownValue: ranking.shownValue,
            rowCapApplied: false, scopeLabel: scopeLabel,
            // PV-1: the table above writes each class's gloss, read from the State Department's schedule.
            glossesWritten: ranking.rows.contains { $0.gloss != nil },
            counted: ranking.seriesCount)
    }
}
