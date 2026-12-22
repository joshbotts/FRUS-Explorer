// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

/// The principal title's parent line (UI review F-17).
///
/// ## What is worth testing here
/// Not the layout — that is `ViewThatFits`-adjacent geometry a unit test cannot see. What a test
/// can hold is **the string a VoiceOver reader hears**, which is the entire benefit of the parent
/// line for them and which is assembled by a `static` function precisely so it is reachable.
///
/// The sighted defect F-17 describes (a compilation screen that never names its volume) has an
/// exact non-sighted counterpart: two `Text`s inside a principal `VStack` are announced as two
/// unrelated labels unless the container claims them. `TwoLineNavTitleView` sets
/// `.accessibilityElement(children: .ignore)` and supplies one combined label, and these tests
/// pin the combination rather than trusting the modifier order.
///
/// Version history:
///   1.0 — CW-10 (UI review F-17)
@Suite("Nav title parent line")
struct NavTitleParentTests {

    @Test("with no parent the label is the bare title")
    @MainActor
    func noParent() {
        #expect(TwoLineNavTitleView.accessibilityLabel(
            title: "Foreign Relations of the United States, 1969–1976, Volume XX",
            parent: nil) == "Foreign Relations of the United States, 1969–1976, Volume XX")
    }

    @Test("an empty parent is treated as absent, not spoken as a dangling 'in'")
    @MainActor
    func emptyParent() {
        // `distilledVolumeLabel` cannot return empty for a real manifest row, but the property
        // feeding this is optional-chained off a manifest lookup that can miss — and ", in " with
        // nothing after it is worse than no parent at all.
        #expect(TwoLineNavTitleView.accessibilityLabel(title: "Chapter 3", parent: "")
                == "Chapter 3")
    }

    @Test("with a parent the ancestor is spoken after the title")
    @MainActor
    func withParent() {
        #expect(TwoLineNavTitleView.accessibilityLabel(
            title: "Arab-Israeli Dispute",
            parent: "Soviet Union · 1969-76 v20") == "Arab-Israeli Dispute, in Soviet Union · 1969-76 v20")
    }

    @Test("the title leads, because it is what the screen is")
    @MainActor
    func orderPutsTitleFirst() {
        let label = TwoLineNavTitleView.accessibilityLabel(title: "TITLE", parent: "PARENT")
        let titleIndex = label.range(of: "TITLE")
        let parentIndex = label.range(of: "PARENT")
        #expect(titleIndex != nil && parentIndex != nil)
        // A reader swiping through a bar wants the screen's own identity first; the ancestor is
        // context. Reversing these would make every compilation announce its volume first and
        // sound identical for a whole volume's worth of screens.
        #expect(titleIndex!.lowerBound < parentIndex!.lowerBound)
    }

    @Test("the short volume form is what rides the parent line, not the TEI title")
    func parentUsesDistilledForm() {
        // The regression this guards: passing `volume.title` would put the same
        // "Foreign Relations of the United States, …" boilerplate on the parent line that #237
        // built the two-line title to see past — so the ancestor line would be pure boilerplate
        // and name nothing.
        let distilled = ChronologyViewModel.distilledVolumeLabel(
            volumeId: "frus1969-76v20",
            subseries: "1969-76",
            title: "Foreign Relations of the United States, 1969–1976, Volume XX, Southeast Asia")
        #expect(!distilled.contains("Foreign Relations"))
        #expect(distilled.contains("1969-76"))
        #expect(distilled.contains("v20"))
    }
}

/// The words a volume's page draws in its bar (L150, the owner's answers 614, 634 and 636): the volume's title
/// without the series' name. `VolumeBarTitleTests` reads the bar itself on an iPhone and an iPad (answer 635), and
/// the whole title VoiceOver reads there. Its crumb in Browse's breadcrumb bar draws the same words (answer 649).
///
/// Version history:
///   1.0 — L150 (answers 614, 634, 635 and 636)
///   1.1 — L150 (answer 649): the crumb, and no two volumes given the same words
///   1.2 — L165 (#2318, answer 733): how many lines the bar gives them
@Suite("A volume's bar title")
struct VolumeBarTitleRuleTests {
    /// The series' name since 1932.
    private static let name = "Foreign Relations of the United States, "

    /// The series' name of 1870 to 1931.
    private static let olderName = "Papers Relating to the Foreign Relations of the United States, "

    @Test("each name is left off where a year or a topic follows it, and the words after it are drawn")
    func namesLeftOff() {
        let cases = [
            // Answer 614: a year, and a topic.
            (Self.name + "1961–1963, Volume VI, Kennedy-Khrushchev Exchanges",
             "1961–1963, Volume VI, Kennedy-Khrushchev Exchanges"),
            (Self.name + "The Soviet Union, 1933–1939", "The Soviet Union, 1933–1939"),
            // Answer 634: *Diplomatic Papers* goes with the name, 1932 to 1945.
            (Self.name + "Diplomatic Papers, 1932, General, Volume I", "1932, General, Volume I"),
            (Self.name + "Diplomatic Papers, Conferences at Malta and Yalta, 1945",
             "Conferences at Malta and Yalta, 1945"),
            // Answer 636: the older name, before a year or a topic.
            (Self.olderName + "1914, Supplement, The World War", "1914, Supplement, The World War"),
            (Self.olderName + "The Paris Peace Conference, 1919, Volume I",
             "The Paris Peace Conference, 1919, Volume I"),
            (Self.olderName + "The Lansing Papers, 1914–1920, Volume I", "The Lansing Papers, 1914–1920, Volume I"),
            (Self.olderName + "Japan, 1931–1941, Volume I", "Japan, 1931–1941, Volume I"),
        ]
        for (title, drawn) in cases {
            #expect(VolumeBarTitle.drawnTitle(for: title) == drawn, "\(title)")
        }
    }

    @Test("the older name keeps its words where they go on to say how the papers reached Congress")
    func olderNameKept() {
        for title in [
            Self.olderName + "Transmitted to Congress with the Annual Message of the President, December 5, 1870",
            Self.olderName + "With the Address of the President to Congress December 2, 1913",
            Self.olderName
                + "For the Year 1887, Transmitted to Congress, With a Message of the President, June 26, 1888",
        ] {
            #expect(VolumeBarTitle.drawnTitle(for: title) == title)
        }
    }

    @Test("a title under no name the bar knows is drawn whole")
    func otherNamesWhole() {
        for title in [
            "Message of the President of the United States to the Two Houses of Congress, at the Commencement of the "
                + "Second Session of the Thirty-seventh Congress",
            "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the Third Session "
                + "Thirty-seventh Congress",
            "Kennedy-Khrushchev Exchanges",
        ] {
            #expect(VolumeBarTitle.drawnTitle(for: title) == title)
        }
    }

    @Test("the name alone, or the name before a lower-case word, is drawn whole")
    func nothingToDrawInItsPlace() {
        // No catalogue title is either; a title the Office publishes later might be, and the bar would then draw
        // nothing, or begin mid-sentence.
        for title in [Self.name, Self.name + "supplement"] {
            #expect(VolumeBarTitle.drawnTitle(for: title) == title)
        }
    }

    @Test("up to three lines in an iPad window at a compact width, and two everywhere else (#2318, answer 733)")
    func linesInTheBar() {
        #expect(VolumeBarTitle.titleLines(isPad: true, isRegularWidth: false) == 3)
        #expect(VolumeBarTitle.titleLines(isPad: true, isRegularWidth: true) == 2)
        // An iPhone keeps two, upright and on its side, where the largest iPhones are at a regular width.
        #expect(VolumeBarTitle.titleLines(isPad: false, isRegularWidth: false) == 2)
        #expect(VolumeBarTitle.titleLines(isPad: false, isRegularWidth: true) == 2)
    }

    @Test("the catalogue: 474 titles lose a name, and 79 keep their words")
    func theCatalogue() throws {
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        var leftOff: [String: Int] = [:]
        var whole = 0
        for title in entries.map(\.displayTitle) {
            let drawn = VolumeBarTitle.drawnTitle(for: title)
            guard drawn != title else {
                whole += 1
                continue
            }
            // What's drawn is the title's own words, from where the name it leaves off ends.
            let name = VolumeBarTitle.openings.map(\.text).first { title == $0 + drawn }
            #expect(name != nil, "\(title) is drawn as \(drawn)")
            leftOff[name ?? drawn, default: 0] += 1
        }
        // Counted by L150 over the 553 titles of the bundled manifest (2026-12-17), as the owner was shown them; a
        // manifest with new volumes moves them.
        #expect(leftOff == [Self.name: 325, Self.name + "Diplomatic Papers, ": 85, Self.olderName: 64], "\(leftOff)")
        #expect(whole == 79)
        // No two volumes are given the same words to draw (answer 649). The bar and the crumb draw them, each cut
        // where its room runs out, and the page's heading and VoiceOver give the whole title.
        let drawn = entries.map { VolumeBarTitle.drawnTitle(for: $0.displayTitle) }
        #expect(Set(drawn).count == entries.count,
                "\(entries.count - Set(drawn).count) volumes are given words another volume is given")
        // The two the owner was shown as reading oddly, and kept (answer 636).
        let year1918 = try #require(entries.first { $0.volumeId == "frus1918" }?.displayTitle)
        #expect(VolumeBarTitle.drawnTitle(for: year1918) == "1918")
        let year1894 = try #require(entries.first { $0.volumeId == "frus1894" }?.displayTitle)
        #expect(VolumeBarTitle.drawnTitle(for: year1894)
                == "1894, With the Annual Message of the President, Transmitted to Congress, December 3, 1894")
    }

    @MainActor
    @Test("a volume's crumb draws the words its bar draws, VoiceOver reads the whole title, and other crumbs draw theirs")
    func theCrumbDrawsTheBarsWords() throws {
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let entry = try #require(entries.first { $0.volumeId == "frus1961-63v06" })
        let crumb = BrowserViewModel.BrowserLevel.volume(entry)
        #expect(crumb.breadcrumbDrawnLabel == "1961–1963, Volume VI, Kennedy-Khrushchev Exchanges")
        #expect(crumb.breadcrumbLabel == entry.displayTitle)
        let corpus = BrowserViewModel.BrowserLevel.corpus
        #expect(corpus.breadcrumbDrawnLabel == corpus.breadcrumbLabel)
    }
}
