// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumeSubjectsChips

/// The "Top subjects" content for a volume: the volume's most characteristic subjects
/// (from `VolumeSubjectProfilesStore`) as category-grouped chips. Tapping a chip lists
/// the other volumes that share the subject.
///
/// Presentation-agnostic (a plain `VStack`) so both the iOS `VolumeView` List (wrapped in
/// a `Section`) and the macOS `CorpusVolumeDetailView` (in its detail column) can host it.
/// It renders from the bundled aggregate, so it works for volumes the user has not
/// downloaded or indexed.
///
/// Call sites gate on `VolumeSubjectsChips.hasContent(forVolumeId:)`, which is true for a volume
/// the aggregate covers **and** for one it does not — the second renders a line saying so rather
/// than hiding the section. Silence would be indistinguishable from a volume that genuinely has no
/// characteristic subjects, and it is not the same fact.
///
/// Version history:
///   1.0 — Session 9: initial implementation
///   1.1 — Session 9 review: chip-row scroll indicators stay visible on macOS
///         (an indicator-less overflowing row gave no cue that more chips exist)
///   1.2 — Session 2026-09-10: a volume the bundled aggregate does not cover says so. Measured, it
///         is exactly one of 553 — `frus1981-88v16`, ingested ahead of the Office of the Historian's
///         subject export — so this branch is narrow by construction, not a general empty state.
///   1.3 — 2026-11-15: #1905 (L15) — the subject data's caption under the chips; the empty state's shortened account
struct VolumeSubjectsChips: View {

    /// The volume whose profile is shown.
    let volume: VolumeManifestEntry

    /// Whether the subject data's caption is drawn under the chips (#1905). The Mac's
    /// `BoundedSubjectsBlock` turns it off and draws the caption below its height-capped scroll
    /// view, where a long profile cannot scroll it out of sight.
    var showsCaption = true

    /// #338 step 4: this window's scene, injected into the cross-volume sheet so its volume-open
    /// hand-off targets THIS window.
    @Environment(\.sceneID) private var sceneID

    /// The subject whose cross-volume sheet is open, or `nil`.
    @State private var selectedSubject: VolumeSubjectProfiles.ResolvedSubject?

    /// `true` when the section should be shown at all — subjects to list, or a reason there are none.
    ///
    /// The store answers `nil` for a volume it has never heard of and an empty array for one it
    /// covers with nothing above the floor. Both reach the reader as the same sentence, because the
    /// distinction is ours and not theirs; what matters is that neither is silence.
    ///
    /// - Parameter volumeId: The manifest volume id.
    /// - Returns: Always `true` — kept as the call sites' gate so the decision stays in one place,
    ///   and so a future reason to hide the section has somewhere to live.
    static func hasContent(forVolumeId volumeId: String) -> Bool {
        _ = volumeId
        return true
    }

    /// Whether the aggregate carries any subject for this volume.
    ///
    /// - Parameter volumeId: The manifest volume id.
    /// - Returns: `true` when there is at least one subject to draw.
    static func hasSubjects(forVolumeId volumeId: String) -> Bool {
        !(VolumeSubjectProfilesStore.shared?.topSubjects(forVolumeId: volumeId)?.isEmpty ?? true)
    }

    private var groups: [(category: String, subjects: [VolumeSubjectProfiles.ResolvedSubject])] {
        VolumeSubjectProfilesStore.shared?.groupedTopSubjects(forVolumeId: volume.volumeId) ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if groups.isEmpty {
                Text(String(localized: "browser.volume.subjects.none",
                            defaultValue: "No subjects for this volume yet. The Office of the Historian’s experimental subject data, not published on history.state.gov, does not cover it."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(groups, id: \.category) { group in
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.category)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .accessibilityAddTraits(.isHeader)
                    // Indicators stay visible on macOS: without them an overflowing
                    // chip row gives no cue that more chips exist (no touch affordance
                    // there); on iOS the platform swipe convention carries it.
                    #if os(macOS)
                    let showsIndicators = true
                    #else
                    let showsIndicators = false
                    #endif
                    ScrollView(.horizontal, showsIndicators: showsIndicators) {
                        HStack(spacing: 6) {
                            ForEach(group.subjects) { subject in
                                chip(subject)
                            }
                        }
                        .padding(.vertical, 1)
                    }
                }
            }
            if showsCaption && !groups.isEmpty {
                // The one caption, under the subjects it describes (#1905): the section showed them
                // with no account of where they come from, and the owner asked for the caption
                // wherever they show.
                Text(SubjectDataCaption.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheet(item: $selectedSubject) { subject in
            VolumeSubjectVolumesSheet(subject: subject, currentVolumeId: volume.volumeId)
                .environment(\.sceneID, sceneID)
        }
    }

    @ViewBuilder
    private func chip(_ subject: VolumeSubjectProfiles.ResolvedSubject) -> some View {
        Button {
            selectedSubject = subject
        } label: {
            Text(subject.name)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.accentColor.opacity(0.12))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(subject.name)
        .accessibilityValue(subject.category)
        .accessibilityHint(String(localized: "browser.volume.subjectChip.hint",
                                  defaultValue: "Shows other volumes covering this subject"))
        .help(String(localized: "browser.volume.subjectChip.help",
                     defaultValue: "Show other FRUS volumes that cover this subject"))
    }
}

// MARK: - VolumeSubjectVolumesSheet

/// Lists the other FRUS volumes containing a subject — the cross-volume
/// pivot from a "Top subjects" chip. Each row opens its volume in the browser via the
/// same `AppState.pendingBrowseVolume` hand-off the cross-volume provenance list uses.
///
/// Works across the whole 552-volume corpus, including volumes the user has not
/// downloaded (the profiles are a bundled aggregate).
///
/// Version history:
///   1.0 — Session 9: initial implementation
///   1.1 — Session 9 review: singular/plural header forms; the zero-volume case is
///         owned entirely by the ContentUnavailableView (no "0 other volumes" header
///         behind the overlay)
///   1.2 — Session 2026-08-11: #833, the topic door — the covering volumes open as an
///         archival profile
///   1.3 — Session 2026-08-21: #1027, one membership resolver behind the row list and the
///         archival-profile button — the list was the top-15 profiles while the button was
///         complete membership, so the sheet stated two counts for one subject
///   1.4 — 2026-11-15: #1905 (L15) — the archival footer ends with the caption; *Browse this subject in the index*
///   1.5 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668)
struct VolumeSubjectVolumesSheet: View {

    /// The subject being pivoted on.
    let subject: VolumeSubjectProfiles.ResolvedSubject
    /// The volume currently being viewed (excluded from the list), or `""` when the pivot
    /// comes from a non-volume context (the #264 person affinity chips) and nothing is
    /// excluded — the header wording adapts.
    let currentVolumeId: String
    /// Invoked after a row-tap navigation, so a presenting sheet ABOVE this one (the person
    /// detail sheet, #264) can dismiss itself too — otherwise it would keep covering the browse
    /// surface that just navigated. `nil` (the volume-detail context) dismisses only this sheet.
    var onNavigate: (() -> Void)? = nil

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    /// #338 step 4: the scene this sheet renders in, so a volume-row tap's hand-off addresses the
    /// presenting window. Injected by each presenter (incl. the nested PersonIndex path); nil on macOS.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    /// Every volume whose documents carry this subject, minus `excluded` — pass `""` to exclude
    /// nothing. Sorted by volume id.
    ///
    /// **One resolver behind both of this sheet's volume sets, which is the whole point of it
    /// (#1027).** They used to have two. The row list resolved through the volume PROFILES,
    /// whose reach is each volume's top-15 subjects, while the archival-profile button below it
    /// resolved through complete membership — so one sheet reported two counts for one subject,
    /// and the smaller one wore the header "N other volumes cover this subject", which is the
    /// claim only the larger set can answer. Measured over the shipped artifacts, the profile
    /// route reaches 10.8% of (subject, volume) memberships: a chip for *Agriculture* listed 51
    /// volumes where 526 contain it.
    ///
    /// Complete membership comes from the bundled document-subject index, which is
    /// corpus-complete — including volumes the reader has not downloaded, like the profiles
    /// before it. `VolumeSubjectProfilesStore` remains the fallback for a build whose document
    /// index is absent, and it is the top-15 grain by construction; the empty-state and header
    /// wording is written to stay true either way.
    /// Internal rather than private **so its test can drive this resolver instead of a copy of
    /// it** — a mirrored membership rule in a test file passes while the sheet reads whatever it
    /// likes, which is precisely the failure #1027 records.
    func coveringVolumes(excluding excluded: String) -> [String] {
        if let index = DocumentSubjectStore.shared {
            return index.volumeIds(forSubjectRef: subject.ref)
                .filter { $0 != excluded }
                .sorted()
        }
        guard let profiles = VolumeSubjectProfilesStore.shared else { return [] }
        return profiles.otherVolumes(forSubjectRef: subject.ref, excluding: excluded).sorted()
    }

    /// The volumes listed as rows: complete membership, the volume being viewed excluded.
    ///
    /// `currentVolumeId` is `""` in the person-affinity context (#264), where nothing is excluded
    /// and the header says so.
    var otherVolumeIds: [String] { coveringVolumes(excluding: currentVolumeId) }

    /// Every volume carrying the subject, the volume being viewed INCLUDED.
    ///
    /// Deliberately not `otherVolumeIds`: the list above answers "where else can I read about
    /// this", so excluding the volume in hand is right, while the archival profile answers "which
    /// archives do volumes on this subject draw on", and dropping one of them would quietly
    /// under-count. The button's own count says which set it means.
    var coveringVolumeIds: [String] { coveringVolumes(excluding: "") }

    /// The pluralized section header. Two keys per context rather than a format inflection so
    /// translators see every form. "Other" is only truthful when a current volume is excluded;
    /// the person-affinity pivot (`currentVolumeId == ""`) lists ALL covering volumes.
    private var countHeader: String {
        if currentVolumeId.isEmpty {
            return CountCopy.phrase(otherVolumeIds.count,
                                    one: String(localized: "browser.volume.subjectVolumes.header.all.one",
                                                defaultValue: "1 volume covers this subject"),
                                    many: String(localized: "browser.volume.subjectVolumes.header.all.many",
                                                 defaultValue: "%@ volumes cover this subject"))
        }
        return CountCopy.phrase(otherVolumeIds.count,
                                one: String(localized: "browser.volume.subjectVolumes.header.one",
                                            defaultValue: "1 other volume covers this subject"),
                                many: String(localized: "browser.volume.subjectVolumes.header.many",
                                             defaultValue: "%@ other volumes cover this subject"))
    }

    var body: some View {
        NavigationStack {
            List {
                // The Section renders only when there are rows: the zero-volume case is
                // fully owned by the ContentUnavailableView overlay (a "0 other volumes"
                // header peeking out from behind it read as a glitch).
                if !otherVolumeIds.isEmpty {
                    WrappingFooterSection {
                        ForEach(otherVolumeIds, id: \.self) { volumeId in
                            Button {
                                open(volumeId)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId)
                                        .font(.callout)
                                    Text(volumeId)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(String(localized: "browser.volume.subjectVolumes.row.hint",
                                                      defaultValue: "Opens this volume in the browser"))
                        }
                    } header: {
                        Text(countHeader)
                    } footer: {
                        Text(subject.name)
                            .font(.caption)
                            // No gray of its own: the list grays a footer, and iOS would halve it (`HeadingGraySourceTests`).
                    }
                }
                archivalProfileSection
                subjectExplorerSection
            }.measuresLastRows()
            .navigationTitle(subject.name)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                }
            }
            .overlay {
                if otherVolumeIds.isEmpty {
                    // The message names MEMBERSHIP, not ranking. Its predecessor said "No other
                    // volume's top subjects include this one" — true of the top-15 route this
                    // sheet used to take, and false of the set it lists now, where an empty list
                    // means no other volume carries the subject at all. New keys rather than new
                    // default values, so the claim a translator already rendered is not silently
                    // replaced by a different one (#1027).
                    ContentUnavailableView(
                        currentVolumeId.isEmpty
                            ? String(localized: "browser.volume.subjectVolumes.empty.title.none",
                                     defaultValue: "No volumes")
                            : String(localized: "browser.volume.subjectVolumes.empty.title",
                                     defaultValue: "Only this volume"),
                        systemImage: "books.vertical",
                        description: Text(currentVolumeId.isEmpty
                            ? String(localized: "browser.volume.subjectVolumes.empty.message.none",
                                     defaultValue: "No volume in the series carries documents on this subject.")
                            : String(localized: "browser.volume.subjectVolumes.empty.message.membership",
                                     defaultValue: "No other volume in the series carries documents on this subject."))
                    )
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 420)
        #endif
    }

    /// The topic door (#833): the archival profile of every volume covering this subject.
    ///
    /// Withheld below two volumes. A one-volume "profile of volumes on this subject" is that
    /// volume's own profile wearing a topic's name, which is exactly the misreading the caption
    /// below guards against.
    @ViewBuilder
    private var archivalProfileSection: some View {
        if coveringVolumeIds.count > 1 {
            WrappingFooterSection {
                Button {
                    openArchivalProfile()
                } label: {
                    Label(String(localized: "browser.volume.subjectVolumes.archival.button",
                                 defaultValue: "Archival profile of these volumes"),
                          systemImage: "archivebox")
                }
            } footer: {
                // The load-bearing sentence. The scope is WHOLE VOLUMES containing this subject
                // (complete membership since #1027, a ranked top-15 before it), so the profile
                // describes the archives those volumes draw on — not the archives behind the
                // documents about this subject, which is what a reader will assume unless told
                // otherwise. Widening the membership made the caveat matter MORE, not less: the
                // scope is now every volume that mentions the subject at all.
                // The caption stands last, where the old account did (#1905): it is the clause #833
                // requires this door to inherit, that the subjects are not editorial headings.
                Text(SubjectDataCaption.trailing(CountCopy.phrase(coveringVolumeIds.count,
                                                                  one: String(localized: "browser.volume.subjectVolumes.archival.footer.one",
                                                                              defaultValue: "Ranks the collections and file series the %@ volume covering this subject draws on. The scope is whole volumes, not the documents about this subject inside them."),
                                                                  many: String(localized: "browser.volume.subjectVolumes.archival.footer.many",
                                                                               defaultValue: "Ranks the collections and file series the %@ volumes covering this subject draw on. The scope is whole volumes, not the documents about this subject inside them."))))
            }
        }
    }

    /// The door into the Subject Explorer, at SUBJECT grain (#1023).
    ///
    /// Unconditional, unlike the archival-profile button above it: that one is withheld below two
    /// volumes because a one-volume "profile of volumes on this subject" is that volume's own
    /// profile wearing a topic's name. This surface has no such failure mode — a subject reaching
    /// one volume is exactly the kind the index is worth opening for.
    @ViewBuilder
    private var subjectExplorerSection: some View {
        WrappingFooterSection {
            Button {
                openSubjectExplorer()
            } label: {
                Label(String(localized: "browser.volume.subjectVolumes.explore.button",
                             defaultValue: "Browse this subject in the index"),
                      systemImage: "tag")
            }
        } footer: {
            Text(String(localized: "browser.volume.subjectVolumes.explore.footer",
                        defaultValue: "Shows this subject’s reach across the whole series, and finds the documents on it that you have indexed."))
        }
    }

    /// Opens the Subject Explorer at this subject, mirroring the #833 archival door exactly —
    /// including the iOS dismiss-then-hand-off ordering, which is not stylistic: dismissing one
    /// sheet while presenting another in the same state change drops the second.
    private func openSubjectExplorer() {
        let request = SubjectExplorerRequest.subject(ref: subject.ref, name: subject.name)
        #if os(macOS)
        appState.openSubjectExplorer(request, from: sceneID)
        openWindow.fronting(id: "frus.subjects")
        dismiss()
        onNavigate?()
        #else
        dismiss()
        onNavigate?()
        let appState = appState
        let sceneID = sceneID
        Task { @MainActor in appState.openSubjectExplorer(request, from: sceneID) }
        #endif
    }

    /// Hands the covering volumes to Archival Analytics and closes up behind itself.
    ///
    /// **iOS dismisses first and hands off on the next turn.** The destination is a sheet
    /// presented by the tab shell, and dismissing one sheet while presenting another in the same
    /// state change drops the second — the surface would simply never appear. macOS has no such
    /// conflict: the destination is a window, so the hand-off and the dismissal can be one step.
    private func openArchivalProfile() {
        let request = ArchivalScopeRequest(
            volumeIds: coveringVolumeIds,
            label: String(format: String(
                localized: "browser.volume.subjectVolumes.archival.scopeLabel %@",
                defaultValue: "Volumes on %@"), subject.name))
        #if os(macOS)
        // Every explicit launcher of a tool window clears its provenance, or a buried earlier
        // origin keeps capturing opens. `nil`, not a host: a subject sheet is not a document
        // window, so there is nothing to inherit.
        appState.bindTool(.archivalAnalytics, to: nil)
        appState.openArchivalScope(request, from: sceneID)
        openWindow.fronting(id: "frus.archivalAnalytics")
        dismiss()
        onNavigate?()
        #else
        dismiss()
        onNavigate?()
        let appState = appState
        let sceneID = sceneID
        Task { @MainActor in appState.openArchivalScope(request, from: sceneID) }
        #endif
    }

    /// Navigates to the tapped volume (Browse tab on iOS; the Corpus Browser window on
    /// macOS), mirroring `CrossVolumeProvenanceContent.open`, then lets any presenting
    /// context dismiss itself via `onNavigate`.
    private func open(_ volumeId: String) {
        appState.openBrowseVolume(volumeId, from: sceneID)
        #if os(macOS)
        openWindow.fronting(id: "frus.corpusBrowser")
        #else
        appState.openTab(.browse, from: sceneID)
        #endif
        dismiss()
        onNavigate?()
    }
}
