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

import Foundation
import CoreGraphics

// MARK: - SemanticMapFrameSequence

/// The frame-sequence harness (W-3 / #1007, design §6 Phase 3): a deterministic sequence of
/// offscreen map frames stepping the corpus chronologically, one volume per frame.
///
/// ## What a sequence is
/// `renderOffscreen` plus the existing scope machinery is already an animation renderer:
/// frame *N* scopes the map to the first *N* volumes in coverage order — the reader watches
/// the published record accumulate across the semantic plane — and a closing frame lifts the
/// scope entirely. Deterministic because scope and camera are explicit state, not a clock:
/// the same artifact renders the same bytes, frame for frame.
///
/// ## One definition, throughout
/// The mask is `SemanticMapColouring.scopeMask` through `SemanticMapModel.setScope` — the
/// same pass the on-screen chip runs — and the frame is `renderOffscreen`, the same path the
/// figure export uses. This harness owns ONLY the ordering, the loop, and the sidecar files;
/// a sequence produced by private variants of any of those would be an animation of a nearby
/// program.
///
/// ## The honesty requirement travels with the frames
/// A scope is a set of **volumes**: each frame lights every document in the volumes covered
/// so far, never the documents *about* anything — on a chart that distinction hides inside a
/// bar, and on the map the reader watches those documents land in regions the subject never
/// touched. ``animationGrainSentence`` states it, ``provenanceText`` leads with it, and the
/// generator test writes it beside the frames — a video assembled from the directory has the
/// sentence sitting next to its sources.
///
/// ## Cost, measured rather than assumed
/// The design flags `setScopeFlags` — a CPU loop writing one byte per document — as the cost
/// to know before driving it per frame. Each ``FrameRecord`` carries **two** measured wall-clock
/// figures, so the answer ships with every run instead of going stale in a comment:
/// `scopeMilliseconds` (the mask rebuild and flag write — the half an on-screen accumulation would
/// pay) and `renderMilliseconds` (that plus the offscreen render, the readback, **and the caller's
/// PNG encode and disk write**).
///
/// The split was added at A-3. Before it there was one scalar, this comment said the span covered
/// "mask + upload + render + readback", and `render` had always called `writeFrame` inside the
/// timed region — so the split was unrecoverable from any existing artifact, `frames.csv`
/// included, and the one published figure silently overstated what a screen would pay.
///
/// ## Hosting
/// Driven by `SemanticMapFrameSequenceTests` in the app test target — the harness needs the
/// bundled artifacts and a `@MainActor` Metal renderer, which is the same reason the design
/// gives for the word-cloud harness ("this cannot be a plain `swift run` SPM generator").
/// The full-corpus render is gated behind `RENDER_MAP_FRAMES_DIR`; the suite's ordinary runs
/// cover ordering, determinism, and the sidecars over a handful of volumes.
///
/// Version history:
///   1.0 — W-3 (#1007) §6 Phase 3: initial implementation
/// Why a sequence run stopped.
///
/// Version history:
///   1.0 — visual-marketing step 4: a failed frame refuses rather than corrupting the sequence
enum FrameSequenceError: Error, Equatable {
    /// A frame did not render. Carries which one, because the answer is almost always the volume.
    case frameFailed(index: Int, volumeID: String)
}

@MainActor
enum SemanticMapFrameSequence {

    /// One frame's facts, for the `frames.csv` sidecar — everything a subtitle or a caption
    /// needs, in frame order.
    struct FrameRecord: Equatable {
        /// Zero-based frame index; also the frame filename stem.
        let index: Int
        /// The volume this frame adds, or `""` for the closing unscoped frame.
        let volumeID: String
        /// The volume's title, or the closing frame's label.
        let volumeTitle: String
        /// The volume's publication date — **the key the sequence is ordered by** — or `""`.
        let published: String
        /// The volume's coverage start (`dateRange.earliest`), or `""`. Reported beside the
        /// publication date because the two diverge by decades and a caption needs both.
        let coverageStart: String
        /// Volumes in scope after this frame.
        let cumulativeVolumes: Int
        /// Documents lit after this frame (the mask's own count; the whole corpus for the
        /// closing frame).
        let cumulativeDocuments: Int
        /// Measured wall-clock cost of the SCOPE STEP alone — `setScope`, i.e. the whole-corpus
        /// mask rebuild plus the strided flag write.
        ///
        /// **This is the half an on-screen accumulation would pay** (plan-of-record A-3, VM §3.2
        /// M-6), and until it was split out the repo's only figure was `renderMilliseconds`, which
        /// bundles it with three stages the screen never pays.
        let scopeMilliseconds: Double
        /// Measured wall-clock cost of the whole frame — the scope step above, plus the offscreen
        /// render and readback, **plus the caller's `writeFrame`: PNG encode and disk write**.
        ///
        /// The last clause is not a detail. This field's own description used to stop at
        /// "readback", as did the type's header, while `render` has always called `writeFrame`
        /// inside the timed span — so every figure quoted from it (103.8 ms, 100.8 ms, 104.9 ms)
        /// includes an encode and a disk write nobody accounted for.
        let renderMilliseconds: Double
    }

    /// The scope-grain sentence any published sequence must carry (design §6 Phase 3). Both of its
    /// claims are the requirement: a frame is the volumes published so far, and it lights them whole,
    /// whatever each document is about. The wording is the owner's (2026-09-30): it replaced "never
    /// the documents about any particular subject", since some volumes ARE about one subject. Pinned
    /// by `SemanticMapFrameSequenceTests.grainSentenceCarriesTheCaveat`.
    static let animationGrainSentence = String(localized: "semanticMap.frames.grain",
        defaultValue: "Each frame lights every mapped document in the volumes published so far — whole volumes, whatever each document is about.")

    // MARK: - Ordering

    /// The frame order: covered volumes ascending by **publication date**, volume id as the total
    /// tiebreak — a deterministic order, testable without a GPU.
    ///
    /// ## Publication, not coverage, and the old order was telling a different story
    ///
    /// This sorted by `dateRange.earliest` until 2026-09-01. Two reasons it is wrong for a film.
    ///
    /// The first is that the sequence's own grain sentence already said otherwise — *"every
    /// document in the volumes **published** so far"* — so the prose and the sort disagreed, and the
    /// prose was right. A frame here means *this much of the record had been released*; coverage
    /// order answers a different question, *this much of the past had been lived through*, and the
    /// map cannot show that because a volume's documents land where their language puts them, not
    /// where their date does.
    ///
    /// The second was measured. Under coverage order the first six frames spanned **1620 to 1811**
    /// and every one of them was an 1870s–1900s volume: FRUS prints historical enclosures in
    /// arbitration papers, so `frus1872p2v5` reaches back to 1620-11-03 and sorted first. A viewer
    /// reads that opening as *the record begins in 1620*, which is false — the series begins in
    /// 1861, and under publication order frame 0 is `frus1861`, which is exactly right.
    ///
    /// Every one of the 553 bundled volumes carries a `publicationDate`, so the `"9999"` fallback
    /// is defensive rather than load-bearing; a volume without one sorts last rather than first,
    /// which is the safe direction for a sequence about release.
    ///
    /// - Parameters:
    ///   - entries: The manifest entries (the published series).
    ///   - isCovered: Whether the map artifact carries rows for a volume; an uncovered
    ///     volume would add a frame identical to its predecessor.
    /// - Returns: The entries that will each get a frame, in order.
    nonisolated static func byPublication(_ entries: [VolumeManifestEntry],
                                          isCovered: (String) -> Bool) -> [VolumeManifestEntry] {
        entries
            .filter { isCovered($0.volumeId) }
            .sorted {
                let l = $0.publicationDate ?? "9999"
                let r = $1.publicationDate ?? "9999"
                if l != r { return l < r }
                return $0.volumeId < $1.volumeId
            }
    }

    // MARK: - Rendering

    /// Renders the sequence: one cumulative-scope frame per ordered volume, then one closing
    /// unscoped frame. The model must already be `prepare(...)`d.
    ///
    /// - Parameters:
    ///   - model: The map model owning the renderer — the harness drives `setScope`, so the
    ///     model is left UNSCOPED afterwards (the closing frame's state).
    ///   - ordered: The volumes in frame order (from ``chronological(_:isCovered:)``).
    ///   - pixelSize: Each frame's final pixel size.
    ///   - supersample: The oversampling factor handed to `renderOffscreen`.
    ///   - writeFrame: Called once per frame, in order, with the frame index and image.
    /// - Returns: One record per frame, in order — empty when the renderer is missing.
    static func render(model: SemanticMapModel,
                       ordered: [VolumeManifestEntry],
                       pixelSize: CGSize,
                       supersample: Int = 2,
                       writeFrame: (Int, CGImage) throws -> Void) throws -> [FrameRecord] {
        guard let renderer = model.renderer else { return [] }
        var records: [FrameRecord] = []
        var cumulative = Set<String>()

        for (index, entry) in ordered.enumerated() {
            let started = Date()
            cumulative.insert(entry.volumeId)
            model.setScope(volumeIDs: cumulative)
            // A-3: the scope step ends here. Everything after it — render, readback, PNG encode,
            // disk write — is the offline path's alone.
            let scoped = Date()
            // **REFUSE, do not skip.** This used to `continue`, and the consequence was not a
            // missing frame — it was a corrupted sequence that looked complete. `writeFrame` takes
            // the LOOP index while the closing frame below takes `records.count`, so one skipped
            // render leaves a hole in the numbering *and* makes the closing frame overwrite a real
            // one: 553 files where 554 are expected, a gap that stops `ffmpeg` at the hole, and a
            // frame silently replaced. The plan's remedy was a manual pre-flight — `ls | wc -l`
            // against `records.count` — before assembling. A throw makes the ritual unnecessary,
            // which is this repo's posture everywhere else a generator can produce a plausible
            // wrong artifact.
            guard let image = renderer.renderOffscreen(pixelSize: pixelSize,
                                                       supersample: supersample) else {
                throw FrameSequenceError.frameFailed(index: index, volumeID: entry.volumeId)
            }
            try writeFrame(index, image)
            records.append(FrameRecord(
                index: index,
                volumeID: entry.volumeId,
                volumeTitle: entry.displayTitle,
                published: entry.publicationDate ?? "",
                coverageStart: entry.dateRange.earliest ?? "",
                cumulativeVolumes: model.scope?.volumeCount ?? cumulative.count,
                cumulativeDocuments: model.scope?.documentCount ?? 0,
                scopeMilliseconds: scoped.timeIntervalSince(started) * 1000,
                renderMilliseconds: Date().timeIntervalSince(started) * 1000))
        }

        // The closing frame: the scope lifted, every document in its lens colour — the
        // sequence ends on the map the reader knows.
        let started = Date()
        model.setScope(volumeIDs: nil)
        // A-3: same split as the loop. Lifting the scope is the cheapest step of all — `scopeMask`
        // returns nil for a nil id set without touching the corpus — so this row is the floor.
        let scoped = Date()
        if let image = renderer.renderOffscreen(pixelSize: pixelSize, supersample: supersample) {
            let index = records.count
            try writeFrame(index, image)
            records.append(FrameRecord(
                index: index,
                volumeID: "",
                volumeTitle: String(localized: "semanticMap.frames.closing",
                                    defaultValue: "Complete series"),
                published: "",
                coverageStart: "",
                cumulativeVolumes: ordered.count,
                cumulativeDocuments: renderer.uploadedPointCount,
                scopeMilliseconds: scoped.timeIntervalSince(started) * 1000,
                renderMilliseconds: Date().timeIntervalSince(started) * 1000))
        }
        return records
    }

    // MARK: - Sidecars

    /// The `provenance.txt` written beside the frames: the map's own methods block — the
    /// same `AnalyticsProvenance` the CSV and the figure carry — led by the animation's
    /// grain sentence and the frame spec.
    static func provenanceText(index: SemanticMapArtifacts.MapIndex,
                               lens: SemanticMapLens,
                               frameCount: Int,
                               indexedVolumeCount: Int?) -> String {
        let provenance = SemanticMapExport.provenance(
            index: index, scopeLabel: nil, scopedDocumentCount: nil,
            lens: lens, indexedVolumeCount: indexedVolumeCount,
            figureTitle: String(localized: "semanticMap.frames.title",
                                defaultValue: "Semantic map frame sequence"))
        var lines: [String] = []
        lines.append("# \(animationGrainSentence)")
        lines.append("# " + String(localized: "semanticMap.frames.spec",
            defaultValue: "\(frameCount.formatted()) frames: one volume added per frame in PUBLICATION order — the record as it was released, not as it was lived — plus a closing unscoped frame. Out-of-scope documents are ghosted, never removed."))
        lines.append("#")
        // A text file, not a CSV, so each line is whole after its mark and not a field of its own (#2216).
        lines.append(contentsOf: provenance.methodText(for: .app).components(separatedBy: "\n").map {
            $0.isEmpty ? "#" : "# \($0)"
        })
        return lines.joined(separator: "\n") + "\n"
    }

    /// The `frames.csv` sidecar — RFC-4180, quoted fields, one row per frame.
    nonisolated static func framesCSV(_ records: [FrameRecord]) -> String {
        func quote(_ field: String) -> String {
            "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var rows = ["frame,volume_id,volume_title,published,coverage_start,cumulative_volumes,cumulative_documents,scope_ms,render_ms"]
        for r in records {
            rows.append([String(r.index), quote(r.volumeID), quote(r.volumeTitle),
                         quote(r.published), quote(r.coverageStart),
                         String(r.cumulativeVolumes),
                         String(r.cumulativeDocuments),
                         String(format: "%.3f", r.scopeMilliseconds),
                         String(format: "%.1f", r.renderMilliseconds)].joined(separator: ","))
        }
        return rows.joined(separator: "\n") + "\n"
    }
}
