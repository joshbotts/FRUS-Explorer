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
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - OnboardingCopyTests

/// The first run's Ready step: which of its three sentences a finish is told (#2240).
///
/// Version history:
///   1.0 — L135 (#2240): initial implementation, with the third sentence, for a device that already holds volumes
@Suite("The first run's Ready sentence")
struct OnboardingCopyTests {

    /// A finish: what the device holds, what the finish queued, and the sentence it is told.
    typealias Finish = (hasVolumes: Bool, hasQueuedDownloads: Bool, expected: String)

    /// Every finish. A queue wins: volumes queued will download, whatever the device already holds. With nothing
    /// queued, the device's own volumes decide between the sentence that says they're there to search and the one
    /// that says nothing is there yet.
    static let finishes: [Finish] = [
        (hasVolumes: false, hasQueuedDownloads: true, expected: OnboardingCopy.readyBody),
        (hasVolumes: true, hasQueuedDownloads: true, expected: OnboardingCopy.readyBody),
        (hasVolumes: true, hasQueuedDownloads: false, expected: OnboardingCopy.readyBodyHeld),
        (hasVolumes: false, hasQueuedDownloads: false, expected: OnboardingCopy.readyBodyEmpty),
    ]

    /// Each finish is told its own sentence.
    @Test("Queued volumes are told they'll download; with nothing queued, the device's volumes choose",
          arguments: finishes)
    func readySentence(_ finish: Finish) {
        #expect(OnboardingCopy.readyBody(hasVolumes: finish.hasVolumes, hasQueuedDownloads: finish.hasQueuedDownloads)
                    == finish.expected)
    }

    /// The case #2240 found: a Skip on a device that holds volumes was told its volumes would download and that it could
    /// start searching in minutes. Its sentence promises neither, and doesn't tell the reader to add volumes they have.
    @Test("A Skip on a device that holds volumes isn't told they'll download")
    func heldVolumesAreNotPromisedADownload() {
        let sentence = OnboardingCopy.readyBody(hasVolumes: true, hasQueuedDownloads: false)
        #expect(sentence != OnboardingCopy.readyBody)
        #expect(sentence != OnboardingCopy.readyBodyEmpty)
        #expect(!sentence.contains("will download"))
        #expect(!sentence.contains("in minutes"))
        #expect(sentence.contains("already on this device"))
    }

    /// The three sentences are three texts: each case reads its own.
    @Test("The three Ready sentences differ")
    func theSentencesDiffer() {
        let sentences: [String] = [OnboardingCopy.readyBody, OnboardingCopy.readyBodyHeld, OnboardingCopy.readyBodyEmpty]
        #expect(Set(sentences).count == 3)
    }
}
