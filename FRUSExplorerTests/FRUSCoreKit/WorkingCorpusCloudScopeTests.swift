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

import Testing
import Foundation
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// The kit's half of L65 (plan of record of 2026-11-25, decisions 263 and 266): a working corpus as a scope of the
// word cloud, named by its record's id, as a collection, a tag, a saved search and a volume scope are. A host names a
// scope by its signature, so the signature is read in both directions.
//
// Version history:
//   1.0 — 2026-11-29 (L65): initial implementation, the gap first (decision 183)

// MARK: - The gap, shown first

/// What a working corpus was to the word cloud before L65: no scope at all. The cloud had ten kinds of scope, and
/// a corpus was none of them (`WordCloudScope`), so no signature named one.
@Suite("L65 — a working corpus as a scope of the word cloud: the gap, shown first")
struct WorkingCorpusCloudScopeGapTests {

    @Test("A working corpus's signature names a scope of the word cloud, and reads back as itself")
    func signatureNamesAScope() throws {
        let signature = "workingcorpus:\(UUID().uuidString)"
        let scope = try #require(WordCloudScope(signature: signature),
                                 "no scope of the word cloud is a working corpus")
        #expect(scope.signature == signature)
    }
}

// MARK: - The scope

/// `.workingCorpus(id:)` and its signature, in both directions.
@Suite("L65 — a working corpus as a scope of the word cloud")
struct WorkingCorpusCloudScopeTests {

    @Test("The signature names the record's id, and reads back as the same scope")
    func signatureNamesTheRecord() {
        let id = UUID()
        let scope = WordCloudScope.workingCorpus(id: id)
        #expect(scope.signature == "workingcorpus:\(id.uuidString)")
        #expect(WordCloudScope(signature: scope.signature) == scope)
        #expect(scope.id == scope.signature, "a sheet and a window are keyed by the signature")
    }

    @Test("The whole series keeps `corpus`, and a working corpus never reads as it")
    func wholeSeriesKeepsItsSignature() {
        let scope = WordCloudScope.workingCorpus(id: UUID())
        #expect(WordCloudScope.corpus.signature == "corpus")
        #expect(scope.signature != WordCloudScope.corpus.signature)
        #expect(!scope.signature.hasPrefix("corpus"), "a host that reads the prefix alone would take it for the series")
        #expect(WordCloudScope(signature: "corpus") == .corpus)
    }

    @Test("A malformed working corpus's signature is no scope")
    func malformedSignaturesAreRefused() {
        #expect(WordCloudScope(signature: "workingcorpus:") == nil)
        #expect(WordCloudScope(signature: "workingcorpus:not-a-uuid") == nil)
        #expect(WordCloudScope(signature: "workingcorpus") == nil)
        // The other record-named scopes keep their own prefixes: the same id under each is a different scope.
        let id = UUID()
        let named: [WordCloudScope] = [.collection(id: id), .userTag(id: id), .savedSearch(id: id),
                                       .customScope(id: id), .workingCorpus(id: id)]
        #expect(Set(named.map(\.signature)).count == named.count)
    }

    @Test("The scope is coded as itself, so an iPad's window of a corpus's cloud is restored as that cloud")
    func codableRoundTrip() throws {
        let scope = WordCloudScope.workingCorpus(id: UUID())
        let data = try JSONEncoder().encode(scope)
        #expect(try JSONDecoder().decode(WordCloudScope.self, from: data) == scope)
        // A scope 1.0 wrote is read as 1.0 wrote it: the new case adds a key and changes none.
        let collection = WordCloudScope.collection(id: UUID())
        let old = try JSONEncoder().encode(collection)
        #expect(try JSONDecoder().decode(WordCloudScope.self, from: old) == collection)
    }
}
