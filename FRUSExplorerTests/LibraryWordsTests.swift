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

// MARK: - LibraryWordsTests (L174)

/// Texts of Settings → Library that state a figure, or depend on what the app knows, so that a change to either is seen
/// (the owner's answers 801 and 803).
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("Library's texts hold what they say (L174)")
struct LibraryWordsTests {

    private func source(_ path: String) throws -> String { try DebugStoreSeparationTests.appSource(path) }

    /// VoiceOver's hint for **Allow Cellular Downloads** gives a match file's size, a mean over the published files. A new
    /// set of files whose mean reads otherwise fails here.
    @Test("Match files are about 294 KB each, as the cellular switch says")
    func matchFileSize() throws {
        let sizes = try #require(SemanticShardFetcher.bundledExpectations()).values.map(\.bytes)
        let mean = Int64(sizes.reduce(0, +) / sizes.count)
        #expect(ByteCountFormatter.string(fromByteCount: mean, countStyle: .file) == "294 KB")
        #expect(try source("FRUSExplorer/Settings/VolumesStorageHubView.swift").contains("Match files, about 294 KB each,"))
    }

    /// The same provenance covers a volume the reader added from a file and one the Office has withdrawn since they
    /// downloaded it. Only the first was added by them.
    @Test("A citation's note says that the reader added the volume only where the app has a record of it")
    func citationNote() throws {
        let rest = " The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it."
        #expect(DocumentViewModel.provenanceNote(readerAddedIt: true)
                == "You added this volume from a file; it wasn’t downloaded from the published catalog." + rest)
        #expect(DocumentViewModel.provenanceNote(readerAddedIt: false) == "The app’s catalog doesn’t list this volume." + rest)

        let suite = "frus.tests.sideloadRecord.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        #expect(!DownloadManager.recordsSideload(of: "frus1969-76v19p1", in: defaults))
        defaults.set(["frus1969-76v19p1"], forKey: "frus.sideloadedVolumeIds")
        #expect(DownloadManager.recordsSideload(of: "frus1969-76v19p1", in: defaults))
        #expect(!DownloadManager.recordsSideload(of: "frus1969-76v20", in: defaults))
    }

    @Test("A file the app can't add says why in plain words")
    func sideloadErrors() {
        #expect(SideloadError.notFRUSVolume(reason: "unexpected root element html").errorDescription
                == "This file doesn’t appear to be a FRUS volume.", "the first element's name is for a log")
        #expect(SideloadError.duplicateVolume(volumeId: "frus1969-76v19p1").errorDescription
                == "You already have frus1969-76v19p1. To replace it, remove it first.")
        #expect(SideloadError.copyFailed(underlying: CocoaError(.fileWriteOutOfSpace)).errorDescription
                == "The app couldn’t copy the file. Make sure this device has free space, then add it again.")
    }

    @Test("The search model's download says how far it got, and the server's error")
    @MainActor
    func modelErrors() {
        #expect(AppState.describeModelError(.wrongLength(expected: 309_855_456, found: 121_634_816))
                == "The download stopped early, at 121.6 MB of 309.9 MB. Try again.")
        #expect(AppState.describeModelError(.httpStatus(404)) == "The server refused the download (error 404).")
    }

    /// The index's status had its format version under it, and called every pass a rebuild.
    @Test("The index's status names no format version")
    func indexStatus() throws {
        let view = try source("FRUSExplorer/Settings/IndexHealthView.swift")
        #expect(view.contains("An earlier version of the app built this index. The app updates it by itself."))
        #expect(!view.contains("ormat version %"))
        #expect(!view.contains("Rebuilding to"))
    }
}

#if os(iOS)

// MARK: - IndexHealthRowTests (L174)

/// The index's status and its two buttons, under Advanced in Volumes & Storage (the owner's answer 852).
///
/// ## The defect it stops
/// All three stood on one line at any width. An iPhone's row has room for two at most, so each button was squeezed into a
/// tall capsule and its words broke every two or three letters: "Ch / ec / k / In- / teg / rity".
///
/// ## What it measures
/// The row in a form, as both hubs have it: a list draws a button's label in a way of its own, and the first mend stood whole
/// alone and was crushed in the form. On an iPhone's width it reads the picture: how many things stand one below the other,
/// and how tall each is. A width beyond the screen has no picture, and there it reads the row's height.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("The index's two buttons stand whole (L174)")
@MainActor
struct IndexHealthRowTests {

    /// The row in a form `width` points wide: its height, and, where all of it is on the screen, how tall each thing in it is
    /// drawn, from the top.
    private func row(in width: CGFloat, at size: DynamicTypeSize = .large, of appState: AppState = AppState()) async throws
        -> (height: CGFloat, drawn: [CGFloat]) {
        let (picture, frame) = try await drawn(IndexHealthView().environment(appState), in: width, at: size)
        return (frame.height, try frame.minX < 0 ? [] : picture.bands(in: frame, on: 0xFFFFFF).map { $0.upperBound - $0.lowerBound })
    }

    /// A form `width` points wide with `row` in it, drawn, and the row's frame.
    private func drawn(_ row: some View, in width: CGFloat, at size: DynamicTypeSize) async throws -> (picture: DrawnView, frame: CGRect) {
        let frames = SampleFrames()
        let form = Form { Section { row.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["row"] = $0 } } }
            .frame(width: width).dynamicTypeSize(size)
        let picture = try await DrawnView(form, in: .init(style: .light, contrast: .normal))
        return (picture, try #require(frames.frames["row"], "the form drew no row"))
    }

    /// 402 points is an iPhone 17's screen.
    @Test("On an iPhone the status keeps a line, and each button has one of its own")
    func onAnIPhone() async throws {
        let drawn = try await row(in: 402).drawn
        #expect(drawn.count == 3, "not three things, one below the other: \(drawn)")
        #expect(drawn.allSatisfy { $0 < 50 }, "a button's words break: \(drawn)")
    }

    /// 375 points is an iPhone SE's screen, the narrowest the app runs on.
    @Test("So it is on the narrowest iPhone")
    func onTheNarrowestIPhone() async throws {
        let drawn = try await row(in: 375).drawn
        #expect(drawn.count == 3 && drawn.allSatisfy { $0 < 50 }, "\(drawn)")
    }

    /// An iPad's screen, upright, and a window as narrow as all three have room in: they take about 640 points, and the form's
    /// margins 64 more.
    @Test("Where there's room, all three share a line", arguments: [1_032, 760] as [CGFloat])
    func withRoom(_ width: CGFloat) async throws {
        #expect(try await row(in: width).height < 50)
    }

    @Test("A narrow window and a large text size have no room either")
    func withoutRoom() async throws {
        #expect(try await row(in: 500).height > 100, "half an iPad's screen, upright")
        #expect(try await row(in: 688).height > 100, "half an iPad's screen, on its side")
        #expect(try await row(in: 1_032, at: .accessibility5).height > 200, "an iPad at the largest text size")
    }

    /// The word at the end of a button's first line against the same word alone, by its ink. A letter that is cut off is narrower
    /// than it is whole: "Check" lost about a third of its "k" in a list's own `Label`, at the two largest sizes.
    @Test("At the largest text sizes on an iPhone no letter of a button is cut off",
          arguments: [.accessibility4, .accessibility5] as [DynamicTypeSize], [(place: 1, word: "Check"), (place: 2, word: "Copy")])
    func noLetterIsCutOff(_ size: DynamicTypeSize, _ button: (place: Int, word: String)) async throws {
        let (alone, itsFrame) = try await drawn(Text(button.word).font(.callout), in: 402, at: size)
        let letters = try alone.inkRuns(along: .horizontal, in: itsFrame, on: 0xFFFFFF)
        let whole = try #require(letters.last).upperBound - #require(letters.first).lowerBound

        let (picture, frame) = try await drawn(IndexHealthView().environment(AppState()), in: 402, at: size)
        let bands = try picture.bands(in: frame, on: 0xFFFFFF)
        try #require(bands.count == 3, "precondition: three things, one below the other: \(bands)")
        let band = bands[button.place], height = band.upperBound - band.lowerBound
        let capsule = CGRect(x: frame.minX, y: band.lowerBound, width: frame.width, height: height)
        let fill = try picture.color(at: CGPoint(x: frame.minX + 8, y: band.lowerBound + height / 2))
        let line = try #require(picture.inkRuns(along: .vertical, in: capsule, on: fill).first)
        let runs = try picture.inkRuns(along: .horizontal, in: CGRect(x: capsule.minX, y: line.lowerBound, width: capsule.width,
                                                                      height: line.upperBound - line.lowerBound), on: fill)
        // The icon stands a space before the word, which is more than there is between any two of its letters.
        let gaps = zip(runs, runs.dropFirst()).map { (after: $1.lowerBound, width: $1.lowerBound - $0.upperBound) }
        let start = try #require(gaps.max { $0.width < $1.width }).after, end = try #require(runs.last).upperBound
        #expect(abs(end - start - whole) <= 1, "\(button.word) takes \(end - start) points in its button and \(whole) alone")
    }

    /// Against the same three views in a stack of the system's own.
    @Test("At the largest text size on an iPhone the row is drawn as a stack of the three would be")
    func asAStackWouldBe() async throws {
        let byHand = VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal").foregroundStyle(.green)
                Text("Index up to date").font(.callout)
            }
            // With no index open there's nothing to check, and the button is dimmed.
            Button { } label: { Text("\(Image(systemName: "stethoscope")) Check Integrity").font(.callout) }
                .buttonStyle(.bordered).rowIconDims().disabled(true)
            Button { } label: { Text("\(Image(systemName: "doc.on.clipboard")) Copy Research-State Record").font(.callout) }
                .buttonStyle(.bordered)
        }
        let row = try await drawn(IndexHealthView().environment(AppState()), in: 402, at: .accessibility5).picture
        #expect(try await row.isSame(as: drawn(byHand, in: 402, at: .accessibility5).picture))
    }

    /// An index that an earlier version built has a sentence under its status, longer than the row's other words together.
    @Test("The sentence under the status wraps, and doesn't send the buttons under it where there's room")
    func aPendingUpdate() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("IndexHealthRow-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        let suite = "IndexHealthRowTests.\(UUID().uuidString)", defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: folder)
        }
        let database = folder.appendingPathComponent("frus.db")
        let appState = AppState()
        appState.indexingPipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                                         volumesDirectory: folder.appendingPathComponent("volumes"),
                                                         concurrencyLimit: 1, defaults: defaults)
        try #require(appState.indexingPipeline?.needsDateReindex == true, "precondition: the update is pending")
        #expect(try await row(in: 800, of: appState).height < 80, "the buttons went under it")
        #expect(try await row(in: 402, of: appState).height > 100, "an iPhone still has no room")
    }
}

// MARK: - LineOrColumnTests (L170)

/// Where `LineOrColumn` stands its views, at the width where they stop fitting and one point under it.
///
/// `IndexHealthRowTests` reads its first use, a status and two buttons, in the app's own row. These read the two that came with
/// the owner's answer 860: one view after another, for a headnote's buttons, and each in its share of the line, for All Notes'
/// filters, whose places an `HStack` of flexible frames gives here beside it.
///
/// Version history:
///   1.0 — L170: initial implementation
@Suite("A row stands on one line where all of it fits, and one below the other where it doesn't (L170)")
@MainActor
struct LineOrColumnTests {

    /// Where each of `row`'s blocks stands in a row `width` points wide, from the row's own corner, by their numbers.
    private func corners(of row: some View, blocks: Int, in width: CGFloat) async throws -> [CGPoint] {
        let frames = SampleFrames()
        let host = try HostedView(row.frame(width: width, alignment: .topLeading).coordinateSpace(.named("row"))
            .environment(\.blockFrames, frames), in: .init(style: .light, contrast: .normal))
        defer { host.close() }
        for _ in 0..<100 where frames.frames.count < blocks {
            host.window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(20))
        }
        return try (0..<blocks).map { try #require(frames.frames["\($0)"], "block \($0) wasn't laid out").origin }
    }

    /// Whether `row`'s blocks stand at `places` in a row `width` points wide. The window centers the row, so in an odd width all
    /// of it stands half a point off, and each block at the pixel nearest its place.
    private func expect(_ row: some View, in width: CGFloat, at places: [CGPoint],
                        sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let corners = try await corners(of: row, blocks: places.count, in: width)
        #expect(zip(corners, places).allSatisfy { abs($0.x - $1.x) < 0.5 && abs($0.y - $1.y) < 0.5 },
                "in \(width) points they stand at \(corners), and not at \(places)", sourceLocation: sourceLocation)
    }

    @Test("One after another, 14 points apart, down to the width they take; and 8 points under each other in less")
    func fromTheStart() async throws {
        let row = LineOrColumn(line: .fromTheStart, spacing: 14, rowSpacing: 8) {
            Block(number: 0, width: 60); Block(number: 1, width: 80); Block(number: 2, width: 90, height: 30)
        }
        let line = [CGPoint(x: 0, y: 5), CGPoint(x: 74, y: 5), CGPoint(x: 168, y: 0)]
        try await expect(row, in: 258, at: line)
        try await expect(row, in: 400, at: line)
        try await expect(row, in: 257, at: [CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 28), CGPoint(x: 0, y: 56)])
    }

    @Test("In shares, each stands where an HStack of flexible frames has it", arguments: [250, 370, 423, 432, 700] as [CGFloat])
    func inShares(_ width: CGFloat) async throws {
        let row = LineOrColumn(line: .shares(upTo: [220, 200]), spacing: 12, rowSpacing: 10) {
            Block(number: 0, width: 110); Block(number: 1, width: 80)
        }
        let stack = HStack(spacing: 12) {
            Block(number: 0, width: 110).frame(maxWidth: 220); Block(number: 1, width: 80).frame(maxWidth: 200)
        }.frame(maxWidth: .infinity)
        let (here, there) = (try await corners(of: row, blocks: 2, in: width), try await corners(of: stack, blocks: 2, in: width))
        for (mine, its) in zip(here, there) { #expect(abs(mine.x - its.x) < 1 && abs(mine.y - its.y) < 1, "\(here) and \(there)") }
    }

    @Test("In shares, one that is wider than its share sends the other under it")
    func aShareTooNarrow() async throws {
        let row = LineOrColumn(line: .shares(upTo: [220, 200]), spacing: 12, rowSpacing: 10) {
            Block(number: 0, width: 180); Block(number: 1, width: 80)
        }
        // A share is 180 points in the first, and 179 in the second.
        try await expect(row, in: 372, at: [CGPoint(x: 0, y: 0), CGPoint(x: 242, y: 0)])
        try await expect(row, in: 370, at: [CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 30)])
    }

    /// A block of one size that says where it stands in the row.
    private struct Block: View {
        let number: Int
        let width: CGFloat
        var height: CGFloat = 20
        @Environment(\.blockFrames) private var frames

        var body: some View {
            Color.clear.frame(width: width, height: height)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("row")) } action: { frames?.frames["\(number)"] = $0 }
        }
    }
}

private extension EnvironmentValues {
    /// Where `LineOrColumnTests`' blocks say they stand.
    @Entry var blockFrames: SampleFrames?
}

/// How tall `row` is in a form `width` points wide, at `size`.
@MainActor
private func rowHeight(of row: some View, at size: DynamicTypeSize, in width: CGFloat) async throws -> CGFloat {
    let frames = SampleFrames()
    let form = Form {
        Section { row.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["row"] = $0 } }
    }
    .frame(width: width).dynamicTypeSize(size)
    _ = try await DrawnView(form, in: .init(style: .light, contrast: .normal))
    return try #require(frames.frames["row"], "the form drew no row").height
}

// MARK: - SettingsRowValueTests (L174)

/// A Settings row's value stands under its title at the accessibility text sizes, and at its side at every other
/// (`SettingsNavRow`; the owner's answer 854).
///
/// ## The defect it stops
/// The value kept its place beside the title however large the text was. On an iPhone at the largest size the title had half
/// the row or less, and its words broke: "Bro- / ken / Cros / s- / Ref- / er- / ence / s" beside "CSV · / JSO / N".
///
/// ## What it measures
/// The row's height in a form as wide as an iPhone 17's screen, against the same three texts laid out by hand: one under the
/// other, each with the whole width, or the value at the side as the row had it.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("A settings row's value goes under its title at the largest text sizes (L174)")
@MainActor
struct SettingsRowValueTests {

    /// The three rows whose words broke on an iPhone, as the app has them.
    private static let rows: [SettingsNavRow] = [
        SettingsNavRow(label: "Broken Cross-References", detail: "For the Office of the Historian", value: "CSV · JSON"),
        SettingsNavRow(label: "Language Analysis", detail: "Dictionary forms, parts of speech, and names all work on this device.",
                       value: "Working"),
        SettingsNavRow(label: "Downloaded", detail: "Zero KB of 162.4 MB on this device.", value: "0 of 553"),
    ]

    /// How tall `row` is in a form as wide as an iPhone 17's screen, at `size`.
    private func height(of row: some View, at size: DynamicTypeSize) async throws -> CGFloat {
        try await rowHeight(of: row, at: size, in: 402)
    }

    /// The title, the detail line and the value of `row`, each as the row draws it.
    @ViewBuilder
    private func title(_ row: SettingsNavRow) -> some View { Text(row.label) }
    @ViewBuilder
    private func detail(_ row: SettingsNavRow) -> some View {
        Text(row.detail ?? "").font(.caption).fixedSize(horizontal: false, vertical: true)
    }
    @ViewBuilder
    private func value(_ row: SettingsNavRow) -> some View { Text(row.value ?? "").monospacedDigit() }

    @Test("At the accessibility sizes a row is as tall as its three texts, one under the other",
          arguments: [.accessibility1, .accessibility3, .accessibility5] as [DynamicTypeSize])
    func theValueIsUnderTheTitle(_ size: DynamicTypeSize) async throws {
        for row in Self.rows {
            let byHand = VStack(alignment: .leading, spacing: 2) { title(row); value(row); detail(row) }
                .frame(maxWidth: .infinity, alignment: .leading)
            #expect(try await height(of: row, at: size) == height(of: byHand, at: size), "\(row.label)")
        }
    }

    @Test("At every other size the value stands at the title's side", arguments: [.xSmall, .large, .xxxLarge] as [DynamicTypeSize])
    func theValueIsAtTheSide(_ size: DynamicTypeSize) async throws {
        for row in Self.rows {
            let byHand = HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) { title(row); detail(row) }
                Spacer(minLength: 8)
                value(row)
            }
            #expect(try await height(of: row, at: size) == height(of: byHand, at: size), "\(row.label)")
        }
    }

    /// VoiceOver read the value last while it stood at the side, and still does.
    @Test("VoiceOver reads the title, the line and the value, in that order")
    func whatVoiceOverReads() {
        #expect(Self.rows[2].spoken == "Downloaded, Zero KB of 162.4 MB on this device., 0 of 553")
        #expect(SettingsNavRow(label: "Generated so far", value: "4").spoken == "Generated so far, 4")
    }
}

// MARK: - SettingsRowControlTests (L186)

/// A row's button, or the word for where an update stands, is under the row's words at the accessibility text sizes, and at
/// their side at every other (`SettingsStatusRow`, `KeepingCurrentRow`), as a row's value is (the owner's answer 854).
///
/// ## The defect it stops
/// On an iPhone SE at the largest size, *Updates changed documents* read "Up- / date / s / cha / nge / d" beside its button's
/// "Ma / rk / Re / vie / we / d", and in Keeping Current *Updated* left its volume's title room for "For- / eign".
///
/// ## What it measures
/// What `SettingsRowValueTests` does, in a form as wide as an iPhone SE's screen: the row's height, against the same parts laid
/// out by hand.
///
/// Version history:
///   1.0 — L186: initial implementation
@Suite("A settings row's button goes under its words at the largest text sizes (L186)")
@MainActor
struct SettingsRowControlTests {

    /// The narrowest iPhone's screen.
    private static let width: CGFloat = 375
    private static let words = (label: "Updates changed documents",
                                detail: "1 document changed in 1 updated volume. It doesn’t carry your research.")

    private var button: some View { Button("Mark Reviewed") {}.buttonStyle(.bordered).controlSize(.small) }

    /// A status row as After an Update has it, the same with no button, as most of the app's have it, and the parts of
    /// each by hand.
    private var status: some View {
        SettingsStatusRow(label: Self.words.label, detail: Self.words.detail) { button }
    }
    private var statusAlone: some View { SettingsStatusRow(label: Self.words.label, detail: Self.words.detail) }
    private func statusByHand(isUnder: Bool, hasButton: Bool = true) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.words.label)
                Text(Self.words.detail).font(.caption).fixedSize(horizontal: false, vertical: true)
                if hasButton, isUnder { button.padding(.top, 8) }
            }
            Spacer(minLength: 8)
            if hasButton, !isUnder { button }
        }
    }

    /// Keeping Current's row for an update that is done, or waits to be asked for, and its parts by hand. A spinner's row
    /// can't be drawn here, since it never comes to rest.
    private func update(_ status: KeepingCurrentModel.Status) throws -> KeepingCurrentRow {
        let entry = try #require(ManifestStore().entry(forVolumeId: "frus1952-54v09p1"))
        return KeepingCurrentRow(row: .init(entry: entry, isSideloaded: false, status: status)) {}
    }
    @ViewBuilder
    private func updateByHand(_ row: KeepingCurrentModel.Row, isUnder: Bool) -> some View {
        let words = VStack(alignment: .leading, spacing: 2) {
            Text(row.entry.displayTitle).fixedSize(horizontal: false, vertical: true)
            Text(row.entry.volumeId).font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        let control = Group {
            if row.status == .updated {
                HStack(spacing: 6) { Image(systemName: "checkmark.circle.fill"); Text("Updated") }
            } else {
                Button("Update") {}.buttonStyle(.borderless)
            }
        }
        if isUnder {
            VStack(alignment: .leading, spacing: 10) { words; control }
        } else {
            HStack(alignment: .center, spacing: 10) { words; control.fixedSize() }
        }
    }

    @Test("Under the words at the accessibility sizes, and at their side at every other",
          arguments: [.xSmall, .large, .xxxLarge, .accessibility1, .accessibility3, .accessibility5] as [DynamicTypeSize])
    func whereTheControlStands(_ size: DynamicTypeSize) async throws {
        let isUnder = size.isAccessibilitySize
        #expect(try await rowHeight(of: status, at: size, in: Self.width)
                == rowHeight(of: statusByHand(isUnder: isUnder), at: size, in: Self.width), "a status row")
        #expect(try await rowHeight(of: statusAlone, at: size, in: Self.width)
                == rowHeight(of: statusByHand(isUnder: isUnder, hasButton: false), at: size, in: Self.width),
                "a status row with no button keeps no room for one")
        for status in [KeepingCurrentModel.Status.available, .updated] {
            let row = try update(status)
            #expect(try await rowHeight(of: row, at: size, in: Self.width)
                    == rowHeight(of: updateByHand(row.row, isUnder: isUnder), at: size, in: Self.width), "Keeping Current: \(status)")
        }
    }
}

// MARK: - RowTouchTests (L174)

/// One touch in a list's row presses one button at most (`buttonsAnswerAlone()`; the owner's answer 855).
///
/// ## The defect it stops
/// On an iPhone and an iPad a button with no style of its own answers for its whole row. In Settings ▸ Connections a touch on
/// **Cancel** pressed **Save** beside it too, so what was typed took the place of the NARA key that was there, and in
/// Volumes & Storage a touch on any word of the storage card ran **Compact Database**.
///
/// ## What it measures
/// It makes the calls UIKit makes for a tap on a row, as L173's test of a collection's line does, on Settings' two shapes: two
/// buttons side by side, and a button among words. The same two with nothing added are the control, and the tap presses them.
/// `SettingsRowTouchTests` touches the key's two buttons themselves, in the app.
///
/// Version history:
///   1.0 — L174: initial implementation
///   1.1 — 2026-12-23 (row L175): a long label's lines start at the left
@Suite("One touch in a row of Settings presses one button at most (L174)")
@MainActor
struct RowTouchTests {

    /// Save and Cancel as Connections has them, and Compact Database as the storage card has it.
    private struct Rows: View {
        /// Whether the rows have what Settings gives them.
        let hasStyle: Bool
        /// Told of each button that is pressed.
        let press: (String) -> Void

        var body: some View {
            let kind = hasStyle ? "" : ", with no style"
            let saveAndCancel = HStack {
                Button("Save") { press("Save\(kind)") }
                Spacer()
                Button("Cancel") { press("Cancel\(kind)") }
            }
            let compact = HStack { Button("Compact Database") { press("Compact Database\(kind)") } }
            if hasStyle {
                saveAndCancel.buttonsAnswerAlone()
                VStack { Text("Words over it").takesItsOwnTouches(); compact.buttonsAnswerAlone(); Text("Words under it").takesItsOwnTouches() }
            } else {
                saveAndCancel
                VStack { Text("Words over it"); compact; Text("Words under it") }
            }
        }
    }

    @Test("A tap on a row presses none of its buttons")
    func aTapOnTheRow() async throws {
        var pressed: [String] = []
        let host = try HostedView(List { Rows(hasStyle: true) { pressed.append($0) }; Rows(hasStyle: false) { pressed.append($0) } },
                                  in: .init(style: .light, contrast: .normal))
        defer { host.close() }
        func list() -> UICollectionView? {
            var views: [UIView] = [host.window]
            while let view = views.popLast() {
                if let list = view as? UICollectionView { return list }
                views += view.subviews
            }
            return nil
        }
        let rows = (0..<4).map { IndexPath(item: $0, section: 0) }
        for _ in 0..<200 where rows.contains(where: { list()?.cellForItem(at: $0) == nil }) {
            host.window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
        let drawn = try #require(list(), "the list was not drawn")
        for row in rows {
            if drawn.delegate?.collectionView?(drawn, shouldSelectItemAt: row) ?? true {
                drawn.selectItem(at: row, animated: false, scrollPosition: [])
                drawn.delegate?.collectionView?(drawn, didSelectItemAt: row)
            }
            drawn.delegate?.collectionView?(drawn, performPrimaryActionForItemAt: row)
        }
        #expect(Set(pressed) == ["Save, with no style", "Cancel, with no style", "Compact Database, with no style"],
                "the taps on the four rows pressed \(pressed)")
    }

    /// iOS's borderless style centers a label's lines, so every film under a letter in Source Explorer had its title centered beside
    /// its icon (row L175). The middle line here is two letters long, and one that is centered stands far from the left. The control is
    /// that style with nothing added.
    @Test("A label of several lines starts each at the left, as in a row with no style")
    func aLongLabelStartsAtTheLeft() async throws {
        let frames = SampleFrames()
        func button(_ kind: String) -> some View {
            Button {} label: {
                Text(verbatim: "UNITED STATES MINISTERS\nTO\nHONDURAS")
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames[kind] = $0 }
            }
        }
        let picture = try await DrawnView(List {
            VStack(alignment: .leading) { button("ours") }.buttonsAnswerAlone()
            VStack(alignment: .leading) { button("no style") }
            VStack(alignment: .leading) { button("borderless") }.buttonStyle(.borderless)
        }, in: .init(style: .light, contrast: .normal))
        /// How far from the label's left edge each line's first letter stands, in points.
        func starts(_ kind: String) throws -> [CGFloat] {
            let frame = try #require(frames.frames[kind], "\(kind) was not drawn")
            return try picture.inkRuns(along: .vertical, in: frame, on: 0xFFFFFF).map { line in
                let row = CGRect(x: frame.minX, y: line.lowerBound, width: frame.width, height: line.upperBound - line.lowerBound)
                return try #require(picture.inkRuns(along: .horizontal, in: row, on: 0xFFFFFF).first).lowerBound - frame.minX
            }
        }
        for kind in ["ours", "no style"] {
            let lines = try starts(kind)
            #expect(lines.count == 3 && lines.allSatisfy { $0 < 4 }, "\(kind): the lines start at \(lines)")
        }
        let centered = try starts("borderless")
        #expect(centered.count == 3 && centered[1] > 40, "the style alone keeps them at the left here, so this test is vacuous: \(centered)")
    }

    /// The rows themselves are private to their screens, so this reads the source for what they're given.
    @Test("Settings' three rows have the style, and the words round Compact Database take their own touches")
    func theRowsHaveIt() throws {
        func times(_ words: String, in file: String) throws -> Int {
            try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/\(file)").components(separatedBy: words).count - 1
        }
        #expect(try times(".buttonsAnswerAlone()", in: "ConnectionsView.swift") == 2, "Save and Cancel, and Zotero's Connect")
        #expect(try times(".buttonsAnswerAlone()", in: "VolumesStorageHubView.swift") == 1)
        #expect(try times(".takesItsOwnTouches()", in: "VolumesStorageHubView.swift") == 2)
    }
}
#endif
