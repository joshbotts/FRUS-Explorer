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

/// The (c) word cloud, as the indexing banners' own background.
///
/// ## Why the banner and not a sheet
/// O-3 put this behind `IndexingEducationView`, reachable only from a "Learn about FRUS
/// while you wait" link — which exists **only** in the multi-volume queue banner, so a
/// single-volume download could never reach it. The cloud was effectively invisible.
/// Owner decision 2026-07-27: it belongs on the banner strip, where it is present for the
/// whole wait without a tap.
///
/// ## Legibility comes first
/// The strip is short and carries live progress text, so the cloud sits **over** the bar
/// material at a low opacity rather than replacing it. The text is above both. A backdrop
/// that makes a progress read harder has failed at being a backdrop.
///
/// So a reader who has turned on Increase Contrast or Reduce Transparency gets no cloud, and the strip is then as short as
/// its lines, as it is whenever the arbiter gives the cloud to another surface (the owner's answer 828, on 2026-12-22).
/// With Increase Contrast on, the blue *Learn about FRUS while you wait* read about 3.1:1 over the cloud in light
/// appearance and 4.2:1 on the bar alone; in dark, 6.8:1 and 8.4:1 (measured on iOS 27.0, L164).
///
/// macOS is unaffected: the banners are `MainTabView` only, and the Mac surfaces indexing
/// inside the Volumes & Storage pane. See the plan for why (c) is deliberately iOS-shaped.
///
/// Version history:
///   1.0 — O-3b: initial implementation
///   1.1 — declares itself a BAND rather than leaving `bandHeight` to guess. On iPad
///         `IndexingBannerView` mounts `IndexingContextCard`, which pushes the banner past 160 pt,
///         so the strip silently took field treatment — bleed and up to fifty words — behind four
///         lines of prose, with words clipped at the frame edge. See
///         ``WordCloudBackdropView/Composition``.
///   1.2 — L164: no cloud when Increase Contrast or Reduce Transparency is on
struct IndexingCloudStrip: ViewModifier {

    /// The scope currently landing.
    let scope: BundledCloudVectors.Scope

    /// Whether the arbiter says this surface is live.
    let isActive: Bool

    /// Minimum strip height, so the cloud has room to read as one.
    ///
    /// The banner was ~40 pt of padding-driven height, in which a 25-word cloud placed two
    /// or three words and looked like noise. This gives it a band.
    static let minimumHeight: CGFloat = 96

    /// The reader's contrast: `.increased` with Increase Contrast on.
    @Environment(\.colorSchemeContrast) private var contrast

    /// Whether the reader asked for plain grounds in place of see-through ones.
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// Whether the strip draws its cloud: when the arbiter says this surface is live, and the reader has asked for neither
    /// more contrast nor plain grounds.
    static func drawsCloud(isActive: Bool, contrast: ColorSchemeContrast, reduceTransparency: Bool) -> Bool {
        isActive && contrast != .increased && !reduceTransparency
    }

    func body(content: Content) -> some View {
        let drawsCloud = Self.drawsCloud(isActive: isActive, contrast: contrast, reduceTransparency: reduceTransparency)
        content
            .frame(minHeight: drawsCloud ? Self.minimumHeight : nil, alignment: .top)
            .background {
                ZStack {
                    Rectangle().fill(.bar)
                    if drawsCloud {
                        WordCloudBackdropView(
                            scope: scope,
                            dim: FRUSTheme.cloudDimIndexingStrip,
                            showsChip: false,
                            // This surface knows what it is. Left to `bandHeight` the answer is
                            // right on iPhone and wrong on iPad, where the context card grows the
                            // banner past the threshold.
                            composition: .band,
                            drift: true
                        )
                        .allowsHitTesting(false)
                        .clipped()
                        .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.35), value: drawsCloud)
            }
    }
}

extension View {

    /// Backs an indexing banner with the word cloud for the volumes currently landing.
    func indexingCloudStrip(scope: BundledCloudVectors.Scope, isActive: Bool) -> some View {
        modifier(IndexingCloudStrip(scope: scope, isActive: isActive))
    }
}
