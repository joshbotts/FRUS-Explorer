// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - DateRangePanel

/// Two days, the first and the last of a range, each in a picker of its own, and what they hold: what *Dates* opens for the three maps (row
/// L179, the owner's answer 757) and for the timeline of a document's cross-references (row L217, answer 1127). It is a popover on a Mac and
/// an iPad, and a sheet on an iPhone.
///
/// **A change applies at once**, so what stands behind the panel answers while the reader moves a day.
///
/// **Neither picker is bounded by the other's day.** Each runs over all the days there are, and a day moved past the other takes the other
/// along, for as long as it has to (`SemanticMapDateChoice`). On the Mac a picker bounded by its partner's day draws a day clamped to the
/// partner's old one when both move in one update (L73, `MacDatePickerScanTests`), and nothing writes that day back.
///
/// **It is one size from the moment it opens**, with room for the longest words that can stand under the pickers, and *Clear Dates* dimmed
/// until there is a range, because **an iPad closes the calendar over a popover whose size changes** (iPadOS 27.2, measured in a test app:
/// moving the popover doesn't). The wheels of the month and the year each set a day as they stop, so without this the calendar closed at the
/// month, before a reader reached the year.
///
/// **The days are counted from January 1, 1970**, and the pickers are drawn in UTC on the Gregorian calendar the counts are made on, so the
/// day picked is the day applied wherever the reader is, and is the day the words name.
///
/// Version history:
///   1.0 — 2026-12-31 (row L217): from `SemanticMapDatesPicker` 1.1, whose panel it was, for a second host
struct DateRangePanel<Waiting: View>: View {

    /// The first day a picker offers and the last, or `nil` while they aren't known.
    let days: ClosedRange<Int32>?
    /// The range the reader has chosen, or `nil`.
    let range: SemanticMapDateRange?
    /// The two days the pickers show with no range.
    let opening: SemanticMapDateRange
    /// What stands under the pickers: before a choice what the days will do, and after it what they hold.
    let words: String
    /// The longest things that can stand there, for which there is room from the start.
    let longestWords: [String]
    /// Whether it is a sheet, which then has a title and a button that closes it.
    let isSheet: Bool
    /// What the identifiers of the pickers and the button begin with, by which the UI tests find them.
    let identifiers: String
    /// Applies a range.
    let choose: (SemanticMapDateRange) -> Void
    /// Leaves the range.
    let clear: () -> Void
    /// What stands in the pickers' place while the days aren't known.
    let waiting: Waiting

    @Environment(\.dismiss) private var dismiss
    /// The reader's text size: at the largest, a picker's name stands over its day.
    @Environment(\.dynamicTypeSize) private var textSize
    #if os(iOS)
    /// The content's height, which the sheet and the popover take: no taller than they need, so that what's behind shows. At the largest
    /// text sizes the content is taller than there is room for, and scrolls.
    @State private var contentHeight: CGFloat = 260
    #endif

    /// The panel of a host that may still be reading its days.
    init(days: ClosedRange<Int32>?, range: SemanticMapDateRange?, opening: SemanticMapDateRange, words: String, longestWords: [String],
         isSheet: Bool, identifiers: String, choose: @escaping (SemanticMapDateRange) -> Void, clear: @escaping () -> Void,
         @ViewBuilder waiting: () -> Waiting) {
        self.days = days
        self.range = range
        self.opening = opening
        self.words = words
        self.longestWords = longestWords
        self.isSheet = isSheet
        self.identifiers = identifiers
        self.choose = choose
        self.clear = clear
        self.waiting = waiting()
    }

    var body: some View {
        #if os(iOS)
        let scrolling = ScrollView {
            content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        // On a solid ground that the panel draws itself. Over the map, the system's glass let the documents' colors through,
        // and in dark appearance on iPadOS 27.2 the panel's small words fell to 3.0:1 on it, where the captions around the
        // panel have 6.3:1. The presentation's own background can't be relied on for a popover: it wasn't solid in dark
        // appearance there, and wasn't drawn at all on 26.5 (R14, 2026-12-25). An iPhone's sheet has both, and they are one.
        .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
        .presentationBackground(.background)
        if isSheet {
            scrolling
                .presentationDetents([.height(contentHeight)])
                .presentationDragIndicator(.visible)
        } else {
            scrolling
                .frame(idealWidth: textSize.isAccessibilitySize ? 480 : 340, maxWidth: 480, idealHeight: contentHeight)
        }
        #else
        content.frame(width: 320)
        #endif
    }

    /// The title an iPhone's sheet has, the pickers, what the days hold or will do, and the way back to all of them.
    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isSheet {
                HStack(alignment: .firstTextBaseline) {
                    Text(String(localized: "semanticMap.scope.dates", defaultValue: "Dates")).font(.headline)
                    Spacer(minLength: 12)
                    Button(String(localized: "semanticAnalytics.done", defaultValue: "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            if let days {
                DateRangePickers(days: days, range: range, opening: opening, identifiers: identifiers, choose: choose, clear: clear)
                ZStack(alignment: .topLeading) {
                    ForEach(longestWords, id: \.self) { Text(verbatim: $0).hidden() }
                    Text(verbatim: words)
                }
                .font(.footnote)
                .foregroundStyle(DateRangePanelGray.style)
                .fixedSize(horizontal: false, vertical: true)
            } else {
                waiting
                    .font(.footnote)
                    .foregroundStyle(DateRangePanelGray.style)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension DateRangePanel where Waiting == EmptyView {
    /// The panel of a host that knows its days from the start.
    init(days: ClosedRange<Int32>, range: SemanticMapDateRange?, words: String, longestWords: [String], isSheet: Bool, identifiers: String,
         choose: @escaping (SemanticMapDateRange) -> Void, clear: @escaping () -> Void) {
        self.init(days: days, range: range, opening: SemanticMapDateRange(days.lowerBound, days.upperBound), words: words,
                  longestWords: longestWords, isSheet: isSheet, identifiers: identifiers, choose: choose, clear: clear) { EmptyView() }
    }
}

/// The gray of the panel's small words. On iPhone and iPad it is the system's label gray, as a caption's is under Increase Contrast
/// (``CaptionStyle``): 3.4:1 on the light ground, as the captions under the map, and 5.9:1 on the dark one, or 6.0:1 and 7.1:1 with Increase
/// Contrast, on 26.5 and 27.2 alike. SwiftUI's own secondary gray, the level and the color alike, is drawn paler in a popover, 2.9:1 on the
/// same light ground (R14, 2026-12-25). The Mac draws a caption's gray, which was as dark either way.
private enum DateRangePanelGray {
    static var style: some ShapeStyle {
        #if os(iOS)
        Color(uiColor: .secondaryLabel)
        #else
        HierarchicalShapeStyle.secondary
        #endif
    }
}

// MARK: - DateRangePickers

/// The panel's two pickers and *Clear Dates*, made once the days are known, with the day the reader chose in each.
private struct DateRangePickers: View {

    let days: ClosedRange<Int32>
    let range: SemanticMapDateRange?
    let opening: SemanticMapDateRange
    let identifiers: String
    let choose: (SemanticMapDateRange) -> Void
    let clear: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    /// The two days shown, with the day the reader chose in each picker.
    @State private var chosen: SemanticMapDateChoice

    init(days: ClosedRange<Int32>, range: SemanticMapDateRange?, opening: SemanticMapDateRange, identifiers: String,
         choose: @escaping (SemanticMapDateRange) -> Void, clear: @escaping () -> Void) {
        self.days = days
        self.range = range
        self.opening = opening
        self.identifiers = identifiers
        self.choose = choose
        self.clear = clear
        _chosen = State(initialValue: SemanticMapDateChoice(range ?? opening))
    }

    var body: some View {
        Group {
            pickers(over: Self.date(days.lowerBound)...Self.date(days.upperBound))
            Button(String(localized: "semanticMap.dates.clear", defaultValue: "Clear Dates")) {
                chosen = SemanticMapDateChoice(opening)
                clear()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(range == nil)
            .accessibilityIdentifier(identifiers + ".clear")
            .frame(maxWidth: .infinity, alignment: .trailing)
            // A range that came from elsewhere while this was open, as from another device; its own comes back as it was sent.
            .onChange(of: range) { _, range in
                if let range, range != chosen.range { chosen = SemanticMapDateChoice(range) }
            }
        }
    }

    /// The two pickers, each over all the days.
    ///
    /// - Parameter dates: The first day a picker offers, and the last.
    private func pickers(over dates: ClosedRange<Date>) -> some View {
        let from = picker(String(localized: "semanticMap.dates.from", defaultValue: "From"), day: firstDay, over: dates,
                          identifier: identifiers + ".first")
        let to = picker(String(localized: "semanticMap.dates.to", defaultValue: "To"), day: lastDay, over: dates,
                        identifier: identifiers + ".last")
        return Group {
            #if os(macOS)
            // The Mac draws a day right beside its name, so the two days are put on one edge.
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 10) {
                GridRow { from }
                GridRow { to }
            }
            #else
            from
            to
            #endif
        }
        .datePickerStyle(.compact)
        .environment(\.timeZone, Self.utc.timeZone)
        .environment(\.calendar, Self.utc)
    }

    /// One picker: its name beside its day, or, at the accessibility text sizes, over it. Beside it there, a day left so
    /// little room on an iPhone 17 that *From* broke into three lines and *To* into two. On the Mac, the two cells of a row.
    @ViewBuilder
    private func picker(_ name: String, day: Binding<Date>, over dates: ClosedRange<Date>, identifier: String) -> some View {
        #if os(macOS)
        // The picker says its own name to VoiceOver, hidden or not.
        Text(verbatim: name).accessibilityHidden(true)
        DatePicker(name, selection: day, in: dates, displayedComponents: .date)
            .labelsHidden()
            .accessibilityIdentifier(identifier)
        #else
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                // The picker says its own name to VoiceOver.
                Text(verbatim: name).accessibilityHidden(true)
                DatePicker(name, selection: day, in: dates, displayedComponents: .date)
                    .labelsHidden()
                    .accessibilityIdentifier(identifier)
            }
        } else {
            DatePicker(name, selection: day, in: dates, displayedComponents: .date)
                .accessibilityIdentifier(identifier)
        }
        #endif
    }

    /// The first day's picker, which applies the range at each day it sets.
    private var firstDay: Binding<Date> {
        Binding(get: { Self.date(chosen.range.firstDay) }, set: { day in
            chosen.setFirst(Self.day(day))
            choose(chosen.range)
        })
    }

    /// The last day's.
    private var lastDay: Binding<Date> {
        Binding(get: { Self.date(chosen.range.lastDay) }, set: { day in
            chosen.setLast(Self.day(day))
            choose(chosen.range)
        })
    }

    // MARK: Days

    /// The Gregorian calendar in UTC, on which the days are counted.
    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// A day as a picker holds it: its first moment in UTC.
    private static func date(_ day: Int32) -> Date { Date(timeIntervalSince1970: TimeInterval(day) * 86_400) }

    /// The day a picker's date falls on in UTC.
    private static func day(_ date: Date) -> Int32 { Int32((date.timeIntervalSince1970 / 86_400).rounded(.down)) }
}
