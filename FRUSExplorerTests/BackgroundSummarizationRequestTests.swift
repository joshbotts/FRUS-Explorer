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

// MARK: - SummarizationScope Codable

struct SummarizationScopeCodableTests {

    private func roundTrip(_ scope: SummarizationScope) throws -> SummarizationScope {
        let data = try JSONEncoder().encode(scope)
        return try JSONDecoder().decode(SummarizationScope.self, from: data)
    }

    @Test("SummarizationScope round-trips through Codable for every case")
    func allCasesRoundTrip() throws {
        let cases: [SummarizationScope] = [
            .volume(volumeId: "frus1969-76v01"),
            .subseries(subseries: "1969-76"),
            .userTag(documentKeys: ["frus1969-76v01/d1", "frus1969-76v01/d2"]),
            .savedSearch(documentKeys: ["frus1952-54v02/d9"]),
            .dateRange(earliest: "1961-01-01", latest: "1963-12-31"),
            .customScope(volumeIds: ["frus1969-76v01", "frus1952-54v02"]),
            .workingCorpus(documentKeys: ["frus1961-63v14/d1", "frus1961-63v15/d9"])
        ]
        for scope in cases {
            #expect(try roundTrip(scope) == scope)
        }
    }

    /// L65: a working corpus's run carries its keys as a tag's does, so the background task reads them back with no
    /// record, and the keys name the documents the run is held to (`memberKeys`), which a volume-grain scope has none of.
    @Test("A working corpus's scope is written and read back with its keys, and holds a run to them")
    func workingCorpusScope() throws {
        let keys: Set<String> = ["frus1961-63v14/d1", "frus1961-63v14/d7", "frus1961-63v15/d9"]
        let scope = SummarizationScope.workingCorpus(documentKeys: keys)
        let data = try JSONEncoder().encode(scope)
        #expect(try JSONDecoder().decode(SummarizationScope.self, from: data) == scope)
        #expect(scope.memberKeys == keys)
        #expect(SummarizationScope.userTag(documentKeys: keys).memberKeys == keys)
        #expect(SummarizationScope.savedSearch(documentKeys: keys).memberKeys == keys)
        #expect(SummarizationScope.volume(volumeId: "frus1961-63v14").memberKeys == nil)
        #expect(SummarizationScope.subseries(subseries: "1961-63").memberKeys == nil)
        #expect(SummarizationScope.dateRange(earliest: "1961", latest: "1963").memberKeys == nil)
        #expect(SummarizationScope.customScope(volumeIds: ["frus1961-63v14"]).memberKeys == nil)
    }
}

// MARK: - Request store

struct BackgroundSummarizationRequestStoreTests {

    private let promptId = UUID()

    private func cleanUp() {
        BackgroundSummarizationRequestStore.setEnabled(false) // also clears the request
    }

    @Test("Store: save/load/clear round-trip when enabled")
    func saveLoadClear() {
        cleanUp()
        BackgroundSummarizationRequestStore.setEnabled(true)
        defer { cleanUp() }

        let request = BackgroundSummarizationRequest(
            scope: .volume(volumeId: "frus1969-76v01"), promptId: promptId)
        BackgroundSummarizationRequestStore.save(request)

        let loaded = BackgroundSummarizationRequestStore.load()
        #expect(loaded == request)
        #expect(BackgroundSummarizationRequestStore.hasPending)

        BackgroundSummarizationRequestStore.clear()
        #expect(BackgroundSummarizationRequestStore.load() == nil)
        #expect(!BackgroundSummarizationRequestStore.hasPending)
    }

    /// L65: a run over a working corpus is saved for the background task with the corpus's keys, and read back whole.
    @Test("Store: a run over a working corpus is saved with its keys and read back")
    func saveLoadWorkingCorpus() {
        cleanUp()
        BackgroundSummarizationRequestStore.setEnabled(true)
        defer { cleanUp() }

        let budget = SemanticMapPicking.corpusCaptureLimit
        let keys = Set((1...budget).map { "frus1961-63v\($0 % 25)/d\($0)" })
        let request = BackgroundSummarizationRequest(scope: .workingCorpus(documentKeys: keys), promptId: promptId)
        BackgroundSummarizationRequestStore.save(request)
        #expect(BackgroundSummarizationRequestStore.hasPending)
        let loaded = BackgroundSummarizationRequestStore.load()
        #expect(loaded == request)
        #expect(loaded?.scope.memberKeys?.count == budget, "as many keys as a corpus holds, kept whole")
    }

    @Test("Store: save is a no-op while background continuation is disabled")
    func saveNoOpWhenDisabled() {
        cleanUp()
        defer { cleanUp() }

        #expect(!BackgroundSummarizationRequestStore.isEnabled)
        BackgroundSummarizationRequestStore.save(
            BackgroundSummarizationRequest(scope: .subseries(subseries: "1969-76"), promptId: promptId))
        #expect(BackgroundSummarizationRequestStore.load() == nil)
        #expect(!BackgroundSummarizationRequestStore.hasPending)
    }

    @Test("Store: disabling clears a pending request")
    func disablingClears() {
        cleanUp()
        BackgroundSummarizationRequestStore.setEnabled(true)
        BackgroundSummarizationRequestStore.save(
            BackgroundSummarizationRequest(scope: .volume(volumeId: "v1"), promptId: promptId))
        #expect(BackgroundSummarizationRequestStore.load() != nil)

        BackgroundSummarizationRequestStore.setEnabled(false)
        #expect(BackgroundSummarizationRequestStore.load() == nil)
    }
}
