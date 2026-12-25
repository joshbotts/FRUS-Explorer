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
@testable import FRUSExplorer

/// User-facing sentences that make a factual claim about the vector artifacts must be true of the
/// artifacts actually bundled.
///
/// ## The bug this exists for
/// The semantic slice's caveat read "from 256-bit signatures". #933 doubled the shipping width to
/// 512 and shipped, the build stayed green, every test stayed green, and the app told every reader a
/// false thing about its own arithmetic for a whole generation. Nothing could have caught it: the
/// number was a literal in a localized string, and no test read that string.
///
/// The lesson generalises past this one sentence. **A number about the artifact, written by hand
/// into copy, is a claim with no owner.** So there are two tests: one that the slice caveat agrees
/// with the bundled provenance whatever it says, and one that forbids the pattern outright, so the
/// next person to write "512-bit" into a string is told to derive it instead.
///
/// Version history:
///   1.0 — build 42: after the 256/512 drift was found during release prep
///   1.1 — FRUSCoreKit, part 1: the width scan reads `FRUSCoreKit/` as well as `FRUSExplorer/`,
///          through `AppSourceTree`
///   1.2 — 2026-12-23 (row L176, the owner's answer 831): the slice's caveat gives no width, so there is none to agree
///          with the artifact's; it is held to the figure's own sentences instead
@Suite("Semantic copy states the artifact's real numbers")
struct SemanticCopyAccuracyTests {

    // MARK: - The slice caveat agrees with the artifact

    /// The number of bits told a reader nothing, and went wrong once. What stands under a slice now is what its figure
    /// says of left to right and of how far to trust it, and then the rule for up and down: each document's own date since
    /// row L179 (the owner's answer 758), or, where the dates can't be read, the middle year of its volume.
    @Test("The caveat under a slice is the figure's own two sentences and the rule for up and down, with no width")
    func sliceCaveatIsTheFiguresOwn() {
        let across = "Left to right is how far each document leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. "
        let byDate = SemanticMapSlice.caveat(from: "FRUS, 1961–1963, vol. V", to: "vol. XIV", height: .documentDates(0...1))
        #expect(byDate == across + "That distance is approximate, so a small gap means little. Up and down is each document’s "
            + "date, with later dates higher. One dated to a span sits at the middle of its span.")
        let byVolume = SemanticMapSlice.caveat(from: "FRUS, 1961–1963, vol. V", to: "vol. XIV", height: .volumeYears)
        #expect(byVolume == across + "Positions are approximate, so a small gap means little. Up and down is the middle year each "
            + "document’s volume covers, with later years higher, not the document’s own date.")
        #expect(!byDate.contains("bit") && !byVolume.contains("bit"))
    }

    // MARK: - What stands under the two pickers of Dates (row L179)

    /// The rule before a choice and the range's own line after it, and, where a range leaves documents out, why there are so
    /// many: a two-week range left out 694 and held 304.
    @Test("Under the pickers of Dates: the rule, then the range's line, each with why a short range leaves editorial notes out")
    func datesPickerWords() {
        let notes = "Most editorial notes carry the dates of their whole volume, so a short range leaves them out."
        #expect(SemanticMapDatesPicker.words(line: nil, leavesSomeOut: false)
            == "The three maps will color only the documents dated from the first day to the last. A document dated to a span is "
            + "colored only when its whole span falls inside those days. " + notes)
        #expect(SemanticMapDatesPicker.words(line: "The line.", leavesSomeOut: true) == "The line. " + notes)
        #expect(SemanticMapDatesPicker.words(line: "The line.", leavesSomeOut: false) == "The line.")
    }

    // MARK: - No hand-written widths anywhere in user-facing copy

    @Test("No localized string hardcodes a bit or dimension width")
    func noHardcodedWidthsInCopy() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        // `FRUSExplorer/` and `FRUSCoreKit/`: the kit's strings are the app's too.
        let files = AppSourceTree.swiftFiles(in: repoRoot)

        // Only `defaultValue:` payloads — the strings a reader sees. Doc comments may name a width
        // when they are describing a specific historical measurement, and often must.
        let payload = try Regex(#"defaultValue:\s*"((?:[^"\\]|\\.)*)""#)
        let multiline = try Regex(#"(?s)defaultValue:\s*"""(.*?)""""#)
        let width = try Regex(#"\b(\d{2,4})[- ](bit|bits|dimension|dimensions|dimensional)\b"#)

        var offenders: [String] = []
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: payload) + text.matches(of: multiline) {
                let body = String(match.output[1].substring ?? "")
                if let hit = body.firstMatch(of: width) {
                    offenders.append("\(file.lastPathComponent): “\(hit.output[0].substring ?? "")”"
                                     + " in “\(body.prefix(90))…”")
                }
            }
        }
        #expect(offenders.isEmpty, """
            \(offenders.count) user-facing string(s) hardcode a width:

            \(offenders.joined(separator: "\n"))

            A width typed into copy is a claim nothing owns — it was "256-bit signatures" that \
            survived the move to 512 and told every reader something false. Read the number from \
            BundledSemanticVectors.index?.provenance instead, as the slice caveat now does.
            """)
    }
}
