// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - GlossAlternatesLink

/// The line under a central file's name that says which other places its country's number is (#1257): "61 also names Russia", or
/// "11F also names 4 other places", whose names a tap opens.
///
/// ## What it is for
/// The Department filed a territory under the number of the power that held it, and its manuals list a country's other names there
/// too. So one number can stand for several places: `44e` is the Bahamas *and twenty-one of its cays*, `11f` the
/// Panama Canal Zone *and four islands in it*. The label table can vend one name, and measured
/// over the shipped corpus **a quarter of the documents a schedule can gloss sit on a code with
/// more than one claimant**. A single name is therefore an assertion the table cannot support,
/// and this is the disclosure that makes it honest.
///
/// It is a DISCLOSURE and not a picker: nothing here changes the row, the count, or the drill.
/// The vended name stays the reading; this says the number names other places too.
///
/// Version history:
///   1.0 — #1257: initial implementation
///   1.1 — 2026-09-25: #1374 review, round 1 — the link and its VoiceOver label through
///         `ArchivalCounts`, so a code with one other claimant reads "and 1 other", not "and 1 others"
///   1.2 — 2026-12-31 (row L214, the owner's answer 1102): a line of its own under the name, that says whose number it is and names the
///         other place where there is one. After a name with a subject, "and 1 other" read as another subject
struct GlossAlternatesLink: View {

    /// The other places, alphabetically. The line isn't there where there are none.
    let alternates: [String]
    /// The country's number that they are filed under, as the file's prints it, or the file's own.
    let number: String

    @State private var showing = false

    var body: some View {
        if !alternates.isEmpty {
            Button {
                showing = true
            } label: {
                Text(ArchivalCounts.alsoNames(number: number, places: alternates))
                    .font(.caption2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .popover(isPresented: $showing) {
                alternatesList
                    // The app's own pattern for this: without it a popover becomes a sheet in
                    // compact width, which for a five-line list is the wrong weight entirely.
                    .presentationCompactAdaptation(.popover)
            }
        }
    }

    @ViewBuilder
    private var alternatesList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(format: String(localized: "archival.gloss.alsoNames %@",
                                       defaultValue: "%@ also names"), number))
            .font(.caption.weight(.semibold))
            // The list can run to twenty-one names — `44e` is the Bahamas and its cays — so it
            // scrolls rather than growing a popover taller than the window.
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(alternates, id: \.self) { name in
                        Text(name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 220)
            Text(String(localized: "archival.gloss.alsoNames.why",
                        defaultValue: "One number can stand for several places. The Department filed a territory under the number of the power that held it, and its manuals list a country’s other names there too."))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(width: 260)
    }
}
