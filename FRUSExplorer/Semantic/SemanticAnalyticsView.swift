// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import SwiftUI

/// *Series Maps*: the series drawn whole, three ways — its language, as a model reads it (the semantic map, its
/// lenses and its axis slices), its documents on the days they are dated, and their cross-references (row L93, the
/// owner's answer 146; the window was *Semantic Analytics* until then, the name of the one map a model draws).
///
/// A sibling of Corpus, Person, Cross-Reference and Archival Analytics, reached from the same
/// Analytics menu, and the home the map earned by becoming usable: it began as a `#if DEBUG`
/// diagnostics row in Settings ▸ Data & Recovery, where it sat because it was a *measurement* —
/// could one draw call hold 314,616 points — and stayed there through labels, tap-to-open, lasso
/// capture and slices, long after it had stopped being one.
///
/// ## What it is honest about
///
/// Every other analytics surface measures something the corpus states: who is named, what cites
/// what, where a document came from. The *Language* map measures **how the language sits**, which is a model's
/// opinion rather than an editorial fact — so its header says so, plainly, and the map carries
/// its own caveat about what its plane does and does not preserve. The design asked for exactly this
/// posture and named the reason: a projection onto a stated axis looks like a measurement, and the
/// layout behind it is not one. The *Chronology* and *Cross-References* maps draw what the editors printed, and
/// their headers say so instead (`SeriesMapsHeader`).
///
/// The vectors also ship **experimental** by an owner decision that traded a blind quality panel for
/// tester judgement, and pre-1900 quality is a declared unknown rather than a measured pass. A
/// reader meeting this window for the first time should learn that here, not from a release note.
///
/// Version history:
///   1.0 — V-4: promoted out of Settings ▸ Data & Recovery into its own analytics surface
///   1.1 — V-4: the header collapses to its experimental warning rather than disappearing. The
///         dismiss was a one-way door — `@AppStorage` remembers it and nothing restored it — so one
///         tap on first open retired the caveat permanently on that device.
///   1.2 — #1274: `onNavigate`, so the map's scope-bar Topic-index door closes the sheet it
///         navigates out of — and only the sheet; every window still passes nil
///   1.3 — #1368: Done closes through `AuxWindowClose`, so on iPad it brings a main window forward
///         instead of leaving the reader on the Home Screen
///   1.4 — row L79: `handOff(_:)`, which the map's doors to Browse and to Chronology leave through on
///         iOS: a sheet closes first, a window after, and Browse shows the hand-off
///   1.5 — row L93 (2026-12-03, the owner's answers 145 and 146): the header is the shown map's
///         (`SeriesMapsHeader`), drawn by the map's view, which alone knows which of the three is shown
///   1.6 — row L100 (2026-12-05, the owner's question): the bar's title inline on iOS, so the bar keeps no large
///         title's band, empty, over the header
struct SemanticAnalyticsView: View {

    /// The app state the map's lenses and open actions need.
    let appState: AppState

    /// The window this view is in, which an iOS hand-off from a sheet addresses.
    @Environment(\.sceneID) private var sceneID

    /// The toolbar Done's close: the sheet's dismissal, or — at the root of the iPad map window —
    /// the window's close, which brings a main window forward first (#1368). Unused on macOS,
    /// where this view is a window scene with a close button.
    @AuxWindowClose private var closeWindow

    /// The scope and lens a Handoff continuation arrived with (UI review F-28), or `nil` for a map
    /// the reader opened here. Passed straight through to the map, which applies it once.
    var continued: SemanticMapRequest?

    /// Invoked after a door inside the map hands off and leaves — **the sheet passes a closure that
    /// closes it; every window passes `nil`** (#1274).
    ///
    /// Not `closeWindow` above: that property is read by the Done button, which closing a window is
    /// the right answer for, and this is a navigation, which closing a window is not. The shape
    /// `CrossReferenceAnalyticsView.onNavigate` established, for the reason it records.
    var onNavigate: (() -> Void)? = nil

    var body: some View {
        // **A NavigationStack of its own, exactly as `PersonAnalyticsView` and
        // `CrossReferenceAnalyticsView` do**, and it is load-bearing rather than decorative. The map
        // puts its Lasso toggle in a `.toolbar` and registers a `navigationDestination(item:)` to
        // push an opened document; both need a stack to render into. Presented from an iOS sheet
        // without one, the toggle has nowhere to go and the destination has no stack — the lasso
        // becomes unreachable and Open Document silently does nothing. This surface has now shipped
        // several controls that drew correctly and did nothing — the Open button twice, the lasso
        // toggle twice, and an axis slice with no way out — so the mechanism is stated rather than
        // left to be rediscovered.
        NavigationStack {
            // The header is the map's view's since L93: it alone knows which of the three maps is shown.
            SemanticMapSpikeView(appState: appState, continued: continued,
                                 onNavigateAway: onNavigate,
                                 onHandOff: { send in handOff(send) })
            // Done button — iOS only; on macOS this view is a Window scene and the close button is
            // the exit. Where it is a sheet it closes the sheet. On an iPad it is a WINDOW's root, and
            // there Done closes the window: `closeWindow` brings a main window forward first, where
            // a bare `dismiss()` left the reader on the Home Screen (#1368).
            // **This sheet was the worst of the three that shipped without one**, and for a reason
            // particular to it: the interactive swipe-down needs a drag the sheet can claim, and
            // `SemanticMapSpikeView` puts a `DragGesture(minimumDistance: 1)` on the canvas for
            // panning. The canvas is most of the sheet, so a drag begun there pans the map instead
            // of dismissing it, leaving only the thin about-strip and the toolbar as places the
            // gesture works at all.
            #if os(iOS)
            // The bar's title inline (row L100, the owner's question of 2026-12-05). A stack's default, large titles,
            // keeps a large title's band, 52 points, under a bar whose principal item is set, and the map gives no
            // title, so the band stood empty over the map's header: on every iPhone once the picker's menu took the
            // bar's principal place, and in the iPad's map window since its segments did (decision 368).
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "semanticAnalytics.done", defaultValue: "Done")) {
                        closeWindow()
                    }
                }
            }
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 520)
        #endif
    }

    /// Leaves the map for Browse with a hand-off, on iOS (row L79): the map's *Show Cluster in Browse*
    /// and the day card's *Open in Chronology*, which Browse presents.
    ///
    /// - **A sheet** (the host passed ``onNavigate``) closes first, so its dismissal does not race the
    ///   push it makes way for (#1274), and the hand-off goes to this window, which shows Browse.
    /// - **A window** — the iPad's map, which borrows its launcher's identity — sends the hand-off to the
    ///   window that comes forward when it closes, shows Browse there and closes, as the word cloud's
    ///   *View in Chronology* does: only a closing window brings another forward (#1368), and a door
    ///   that switched the launcher's tab behind this window would change a window the reader cannot
    ///   see (#752).
    ///
    /// - Parameter send: Makes the hand-off, to the scene it is given.
    private func handOff(_ send: (SceneID?) -> Void) {
        #if os(iOS)
        if let onNavigate {
            onNavigate()
            send(sceneID)
            appState.openTab(.browse, from: sceneID)
        } else {
            let target = closeWindow.handOffTarget(from: sceneID)
            send(target)
            appState.openTab(.browse, from: target)
            closeWindow(frontingHandOffTo: target)
        }
        #endif
    }
}

/// The header of the map *Series Maps* shows (row L93, the owner's answer 146): the map's title and the line saying
/// what it is drawn from, and on *Language* alone the model's warning, which collapses to its own line.
///
/// **A header a map, because one said of all three what was true of one.** Until L93 the window had one header, *How
/// the corpus's language sits*: "Every document in the corpus placed by an AI model's scoring of the meaning of its
/// language, not by citations or archival provenance", above the cross-reference graph too, which the editors'
/// citations draw. Each map now says what it is drawn from — a model's reading, the day the editors dated a document,
/// the citations they printed (`SeriesMapsExport.chronologySource`, `graphSource`). The counts are in the lines under the
/// two maps since row L176 (the owner's answer 831), which gives every one of them. The scope chips, *Color by* and
/// *Export* stay the three maps' together, below and in the toolbar.
///
/// ## The warning stays where it is true
///
/// **The dismiss used to be a one-way door.** `@AppStorage` remembers it forever and nothing restored it, so a reader
/// who tapped the ✕ once — plausibly on first open, to see the map — never saw the experimental caveat again on that
/// device, on either platform. The caveat is the part that cannot be optional: the *Language* map is a model's reading
/// of the language, unmeasured before 1900, sitting beside four analytics windows that report facts the corpus states.
/// So its header collapses to its warning rather than disappearing, and the warning is the button that brings the rest
/// back. The other two headers are a title and a line, and do not collapse: they have no caveat to keep, and nothing
/// to dismiss that would earn the map its room.
///
/// ## At the largest text sizes, one line on each map
///
/// Whole, the introduction left the map no room from the first of the five accessibility sizes, and at the three largest it
/// was taller than an iPhone's screen. From the second its ✕ stood above the screen, where nothing scrolls, so a reader
/// there could never put it away; on an iPhone SE that began at XXXL, the largest ordinary size (R14, 2026-12-25). So at the
/// sizes at which Search's Meaning strip is one line (``SemanticModeStrip/drawsRow(at:onPhone:)``) each header is one too,
/// whatever ``showsAbout`` holds: the model's warning on *Language*, which stays in view, and the title on the other two. A
/// touch opens what the header says in a sheet, which scrolls and has *Done*. A Mac has no such text sizes.
///
/// Version history:
///   1.0 — 2026-12-03 (row L93): initial implementation, from `SemanticAnalyticsView`'s header
///   1.1 — 2026-12-23 (row L176): the two editorial lines say what is drawn and give no count, so the header takes no
///          index
///   1.2 — 2026-12-25 (R14, the owner's answer 901): at the largest text sizes each header is one line, which opens the rest in a
///          sheet
struct SeriesMapsHeader: View {
    /// The map shown.
    let kind: SeriesViewsModel.Kind

    /// The reader's text size. At the largest the header is one line (``isOneLine``).
    @Environment(\.dynamicTypeSize) private var textSize
    /// Whether the sheet that says the rest is open, at those sizes.
    @State private var showsWhole = false

    /// Whether *Language*'s header shows whole, or collapsed to its warning, at the other text sizes.
    ///
    /// Defaults to **shown**, and is remembered: the first thing a reader needs is what this map is measuring, and the
    /// second thing they need is for it to get out of the way. The key is the window's from before L93, so a reader's
    /// choice survives the rename.
    @AppStorage("semanticAnalytics.showsAbout") private var showsAbout = true

    /// The header's identifier, which the UI tests find it by, with the map's kind after it.
    static let identifierPrefix = "seriesMaps.header."

    var body: some View {
        Group {
            if isOneLine {
                line
            } else if kind != .map {
                editorialHeader
            } else if showsAbout {
                language
            } else {
                collapsedLanguage { showsAbout = true }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifierPrefix + kind.rawValue)
        #if os(iOS)
        .sheet(isPresented: $showsWhole) { whole }
        #endif
    }

    /// Whether each map's header is its one line, at the text sizes at which Search's Meaning strip is one.
    private var isOneLine: Bool {
        #if os(iOS)
        SemanticModeStrip.drawsRow(at: textSize, onPhone: UIDevice.current.userInterfaceIdiom == .phone)
        #else
        false
        #endif
    }

    /// The map's title.
    private var title: String {
        switch kind {
        case .map:
            String(localized: "seriesMaps.header.language.title", defaultValue: "A model’s reading of the series")
        case .chronology:
            String(localized: "seriesMaps.header.chronology.title", defaultValue: "A timeline of the entire series")
        case .crossReferences:
            String(localized: "seriesMaps.header.graph.title", defaultValue: "The entire series’ cross-references")
        }
    }

    /// The symbol before the title.
    private var systemImage: String {
        switch kind {
        case .map: SemanticGlyph.feature
        case .chronology: "calendar"
        case .crossReferences: "point.3.connected.trianglepath.dotted"
        }
    }

    // MARK: At the largest text sizes

    /// The header's one line, and the way to the rest: *Language*'s warning, or the title of the other two.
    @ViewBuilder
    private var line: some View {
        if kind == .map {
            collapsedLanguage { showsWhole = true }
        } else {
            HeaderLine(words: title, systemImage: systemImage) { showsWhole = true }
                .font(.headline)
        }
    }

    #if os(iOS)
    /// What the header says, whole, in a sheet that scrolls.
    private var whole: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Label(title, systemImage: systemImage).font(.headline)
                    if kind == .map { languageSource; languageWarning } else { editorialSource }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { showsWhole = false }
                }
            }
        }
    }
    #endif

    // MARK: *Language*

    /// *Language*'s one line that survives dismissal, and the way back to the rest.
    ///
    /// - Parameter restore: Shows the rest.
    private func collapsedLanguage(restore: @escaping () -> Void) -> some View {
        HeaderLine(words: String(localized: "semanticAnalytics.about.collapsed",
                                 defaultValue: "Experimental — a model’s reading of the language"),
                   systemImage: "exclamationmark.triangle.fill", open: restore)
        .font(.caption)
        .foregroundStyle(FRUSTheme.warningText)
        .accessibilityLabel(String(localized: "seriesMaps.header.language.restore",
                                   defaultValue: "Experimental. Show what this map measures"))
    }

    /// What *Language* measures, and what that is worth.
    private var language: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                Spacer(minLength: 12)
                Button {
                    showsAbout = false
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "semanticAnalytics.about.dismiss",
                                           defaultValue: "Hide this explanation"))
            }
            languageSource
            languageWarning
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bar)
    }

    /// The line saying what *Language* is drawn from.
    private var languageSource: some View {
        // **"Not by … dates" was true of the map and false of a slice.** Picking two poles makes up and down each
        // document's own date (its volume's middle year until row L179) — the map's own caveat says so, in smaller
        // type below the map — so the line states the rule for the base map and names the one thing a slice changes,
        // true in both modes without reading the model's state from up here. L93 dropped "not by citations or
        // archival provenance", which the window's other two maps are drawn by.
        Text(String(
            localized: "seriesMaps.header.language.source",
            defaultValue: """
                Every document placed by an AI model’s measurement of its meaning. Regions are named by the \
                vocabulary that distinguishes them. Select a document to open it, draw a lasso to keep a set, \
                or pick two poles to see the series along an axis you set.
                """))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The model's warning.
    private var languageWarning: some View {
        Label {
            Text(String(
                localized: "seriesMaps.header.language.experimental",
                defaultValue: "Experimental: a model’s reading, not an editorial fact; editorial annotations sufficient to corroborate similarity measurements absent before 1900."))
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
        }
        .font(.caption)
        .foregroundStyle(FRUSTheme.warningText)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: The other two

    /// The chronology's or the cross-references' header: its title, and the line saying what the editors printed that
    /// it draws.
    private var editorialHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            editorialSource
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bar)
    }

    /// What the editors printed that the chronology or the cross-references draw.
    private var editorialSource: some View {
        Text(verbatim: kind == .chronology ? SeriesMapsExport.chronologySource : SeriesMapsExport.graphSource)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A header's one line: a symbol, the words, and the ⓘ that says there's more.
///
/// At an accessibility text size the words take two lines at most, and are smaller where two don't hold them. The symbols are
/// small ones there: at the largest size they took a third of the row, and the words lost their end.
private struct HeaderLine: View {
    /// The words.
    let words: String
    /// The symbol before them.
    let systemImage: String
    /// Shows the rest.
    let open: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button(action: open) {
            HStack(spacing: 6) {
                Image(systemName: systemImage).accessibilityHidden(true)
                Text(verbatim: words)
                    .lineLimit(textSize.isAccessibilitySize ? 2 : nil)
                    .minimumScaleFactor(textSize.isAccessibilitySize ? 0.45 : 1)
                Spacer(minLength: 8)
                Image(systemName: "info.circle").accessibilityHidden(true)
            }
            .imageScale(textSize.isAccessibilitySize ? .small : .medium)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(.bar)
    }
}
