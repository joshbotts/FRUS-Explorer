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
import SwiftData
import Testing

@testable import FRUSExplorer

// The app's half of L66 (plan of record of 2026-11-25, decision 265): a record read into the kit's values, and the
// record a corpus made from others is saved as. Nothing new is stored: the new corpus is a `WorkingCorpus` as 1.0
// knows it, its two truncation fields saying what its sources say of themselves.
//
// Version history:
//   1.0 — 2026-11-29 (L66): initial implementation

@Suite("L66 — a corpus made from others, saved as a record 1.0 reads")
@MainActor
struct WorkingCorpusDerivationAppTests {

    /// What a corpus is, as text, to see that nothing changed it.
    private static func fixedFields(_ corpus: WorkingCorpus) -> String {
        [corpus.name, corpus.documentKeys.joined(separator: ","), corpus.sourceDescription ?? "-",
         corpus.sourceQuery ?? "-", "\(corpus.lastModified?.timeIntervalSinceReferenceDate ?? -1)",
         "\(corpus.wasTruncatedAtCapture.map(String.init) ?? "-")"].joined(separator: "|")
    }

    private func container() throws -> ModelContainer {
        try ModelContainer(for: WorkingCorpus.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    @Test("A record is read as the kit's source: its fields, its truncation, and an unnamed one's placeholder")
    func recordAsSource() {
        let cut = WorkingCorpus(name: "Berlin", documentKeys: ["v1/d2", "v1/d1"], sourceQuery: "berlin wall",
                                sourceDescription: "Search results — the highest-scoring 2 of 40 matches",
                                indexedVolumeCountAtCapture: 12, wasTruncatedAtCapture: true,
                                totalMatchCountAtCapture: 40)
        let source = WorkingCorpusSource(cut)
        #expect(source.id == cut.id)
        #expect(source.name == "Berlin")
        #expect(source.documentKeys == ["v1/d1", "v1/d2"])
        #expect(source.capturedAt == cut.capturedAt)
        #expect(source.sourceQuery == "berlin wall")
        #expect(source.sourceDescription == cut.sourceDescription)
        #expect(source.truncation == .truncated(total: 40))
        let unnamed = WorkingCorpus(name: "", documentKeys: ["v1/d1"])
        #expect(WorkingCorpusSource(unnamed).name == CorporaAxis.displayName(unnamed))
        #expect(WorkingCorpusSource(unnamed).truncation == .unrecorded,
                "a record that recorded nothing is read as recording nothing, never as whole")
    }

    @Test("Combined and saved: the record names its sources, records no query, and is cut short as a source was")
    func combinedAndSaved() throws {
        let container = try container()
        let context = container.mainContext
        let cut = WorkingCorpus(name: "Berlin", documentKeys: ["v1/d1", "v1/d2"], sourceQuery: "berlin",
                                sourceDescription: "Search results", wasTruncatedAtCapture: true,
                                totalMatchCountAtCapture: 40)
        let whole = WorkingCorpus(name: "Cuba", documentKeys: ["v1/d2", "v2/d3"], sourceDescription: "Chronology",
                                  wasTruncatedAtCapture: false, totalMatchCountAtCapture: 2)
        context.insert(cut)
        context.insert(whole)
        try context.save()
        let before = [cut, whole].map(Self.fixedFields)

        let outcome = WorkingCorpusDerivation.combine([WorkingCorpusSource(cut), WorkingCorpusSource(whole)],
                                                      stamp: "Nov 29, 2026 at 10:15 AM")
        let capture = try #require(outcome.capture)
        let saved = try capture.save(in: context, indexedVolumeCount: 7, name: "  Berlin and Cuba  ")

        #expect(saved.name == "Berlin and Cuba", "the name the reader gave, trimmed")
        #expect(saved.documentKeys == ["v1/d1", "v1/d2", "v2/d3"])
        #expect(saved.sourceQuery == nil, "no words produced the set")
        #expect(saved.sourceDescription == capture.sourceDescription)
        #expect(saved.indexedVolumeCountAtCapture == 7)
        #expect(saved.wasTruncatedAtCapture == true, "a source was cut short at its capture")
        #expect(saved.totalMatchCountAtCapture == nil, "no whole count exists for the set")
        #expect(saved.truncationAtCapture == .truncated(total: nil))
        #expect(!saved.isMeaningCapture)

        #expect([cut, whole].map(Self.fixedFields) == before, "every source stays as it was")
        let count = try context.fetchCount(FetchDescriptor<WorkingCorpus>())
        #expect(count == 3)
    }

    @Test("A name left empty saves under the name by rule, which carries the stamp")
    func emptyNameSavesTheRulesName() throws {
        let container = try container()
        let first = WorkingCorpus(name: "A", documentKeys: ["v1/d1"], wasTruncatedAtCapture: false)
        let second = WorkingCorpus(name: "B", documentKeys: ["v1/d2"], wasTruncatedAtCapture: false)
        let capture = try #require(WorkingCorpusDerivation.combine(
            [WorkingCorpusSource(first), WorkingCorpusSource(second)], stamp: "Nov 29, 2026 at 10:15 AM").capture)
        let saved = try capture.save(in: container.mainContext, indexedVolumeCount: 1, name: "   ")
        #expect(saved.name == capture.name)
        #expect(saved.name.hasSuffix(" — Nov 29, 2026 at 10:15 AM"))
        #expect(saved.wasTruncatedAtCapture == false, "every source was whole")
        #expect(saved.totalMatchCountAtCapture == 2)
    }

    @Test("A screen's capture is saved with the fields it was saved with before L66")
    func screenCaptureUnchanged() throws {
        let container = try container()
        let whole = WorkingCorpusCapture(name: "Graph", keys: ["v1/d1", "v1/d2"], sourceDescription: "Cross-reference graph")
        let savedWhole = try whole.save(in: container.mainContext, indexedVolumeCount: 3)
        #expect(savedWhole.name == "Graph")
        #expect(savedWhole.wasTruncatedAtCapture == false)
        #expect(savedWhole.totalMatchCountAtCapture == 2)
        let budget = SemanticMapPicking.corpusCaptureLimit
        let over = WorkingCorpusCapture(name: "Lasso", keys: (1...budget + 1).map { "v1/d\($0)" },
                                        sourceDescription: "Semantic map selection")
        let savedOver = try over.save(in: container.mainContext, indexedVolumeCount: 3)
        #expect(savedOver.documentKeys.count == budget)
        #expect(savedOver.wasTruncatedAtCapture == true)
        #expect(savedOver.totalMatchCountAtCapture == budget + 1)
    }
}
