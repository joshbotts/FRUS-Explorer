// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import FRUSExplorer

// MARK: - KeychainStoreTests

/// Tests for `KeychainStore` NARA API key storage.
///
/// These tests use a test-specific keychain service identifier ("frus-test-keychain")
/// to avoid contaminating production keychain items. All items are deleted after
/// each test.
///
/// ## Running Environment
/// Keychain operations require a signed host process. These tests pass when run on
/// a physical device or iOS/macOS simulator with a valid signing identity. They may
/// fail in unsigned CI environments — in that case the tests are expected to throw
/// `KeychainError.securityError(-34018)` (errSecMissingEntitlement).
struct KeychainStoreTests {

    // Use a distinct service name to isolate test items from production.
    private func makeStore() -> KeychainStore {
        KeychainStore(service: "frus-test-keychain", accessGroup: nil)
    }

    @Test("Set and get NARA API key returns stored value")
    func setAndGet() async throws {
        let store = makeStore()
        // Clean up any leftover item from a prior run.
        try? await store.deleteNARACatalogAPIKey()

        try await store.setNARACatalogAPIKey("test-key-abc123")
        let retrieved = try await store.getNARACatalogAPIKey()

        #expect(retrieved == "test-key-abc123")

        // Cleanup.
        try? await store.deleteNARACatalogAPIKey()
    }

    @Test("Get before set returns nil")
    func getBeforeSet() async throws {
        let store = makeStore()
        try? await store.deleteNARACatalogAPIKey()

        let result = try await store.getNARACatalogAPIKey()
        #expect(result == nil)
    }

    @Test("Updating the key replaces the previous value")
    func updateKey() async throws {
        let store = makeStore()
        try? await store.deleteNARACatalogAPIKey()

        try await store.setNARACatalogAPIKey("first-key")
        try await store.setNARACatalogAPIKey("second-key")
        let result = try await store.getNARACatalogAPIKey()

        #expect(result == "second-key")

        try? await store.deleteNARACatalogAPIKey()
    }

    @Test("Deleting the key results in nil on subsequent get")
    func deleteKey() async throws {
        let store = makeStore()
        try? await store.deleteNARACatalogAPIKey()

        try await store.setNARACatalogAPIKey("ephemeral-key")
        try await store.deleteNARACatalogAPIKey()
        let result = try await store.getNARACatalogAPIKey()

        #expect(result == nil)
    }

    @Test("Deleting a non-existent key does not throw")
    func deleteNonExistent() async throws {
        let store = makeStore()
        try? await store.deleteNARACatalogAPIKey()

        // Should succeed silently when there is nothing to delete.
        try await store.deleteNARACatalogAPIKey()
    }
}

// MARK: - ZoteroAccountStoreTests (L174, the owner's answer 823)

/// What becomes of the Zotero account when the keychain refuses its key, or won't give it up. The keychain's answers are
/// the test's own, so nothing here reaches the host's keychain, its settings, or its stopped sends.
///
/// Version history:
///   1.0 — L174: initial implementation
@MainActor
@Suite("Zotero's key and account stand or fall together (L174)")
struct ZoteroAccountStoreTests {

    /// A store whose keychain answers `update`, `add` and `delete`, with settings of its own.
    private struct Harness {
        let store: ZoteroAccountStore
        let defaults: UserDefaults
        let sends: URL
        private let suite = "frus.tests.zoteroAccount.\(UUID().uuidString)"

        @MainActor
        init(update: OSStatus = errSecSuccess, add: OSStatus = errSecSuccess, delete: OSStatus = errSecSuccess) throws {
            defaults = try #require(UserDefaults(suiteName: suite))
            sends = FileManager.default.temporaryDirectory.appendingPathComponent(suite, isDirectory: true)
            try FileManager.default.createDirectory(at: sends, withIntermediateDirectories: true)
            var calls = ZoteroAccountStore.KeychainCalls()
            calls.update = { _, _ in update }
            calls.add = { _ in add }
            calls.delete = { _ in delete }
            store = ZoteroAccountStore(calls: calls, defaults: defaults)
        }

        func destroy() {
            UserDefaults.standard.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: sends)
        }
    }

    /// Until L174 the screen recorded the account and cleared the field all the same.
    @Test("A key the keychain refuses records no account", arguments: [
        (errSecInteractionNotAllowed, errSecSuccess),          // the update is refused
        (errSecItemNotFound, errSecInteractionNotAllowed),     // no key yet, and the new one is refused
    ])
    func aRefusedKeyConnectsNothing(update: OSStatus, add: OSStatus) throws {
        let harness = try Harness(update: update, add: add)
        defer { harness.destroy() }
        #expect(throws: KeychainError.self) {
            try harness.store.connect(key: "k", userID: 7, username: "jsmith")
        }
        #expect(harness.store.userID == nil && harness.store.username == nil)
    }

    @Test("A key the keychain takes records its account", arguments: [errSecSuccess, errSecItemNotFound])
    func aStoredKeyConnects(update: OSStatus) throws {
        let harness = try Harness(update: update)
        defer { harness.destroy() }
        try harness.store.connect(key: "k", userID: 7, username: "jsmith")
        #expect(harness.store.userID == 7 && harness.store.username == "jsmith")
    }

    /// A key left behind would connect the account again at the next launch, so nothing is forgotten.
    @Test("A disconnect the keychain refuses keeps the account and its stopped sends")
    func aRefusedDisconnectKeepsTheAccount() throws {
        let harness = try Harness(delete: errSecInteractionNotAllowed)
        defer { harness.destroy() }
        harness.store.setAccount(userID: 7, username: "jsmith")
        #expect(throws: KeychainError.self) { try harness.store.disconnect(sendsIn: harness.sends) }
        #expect(harness.store.userID == 7 && harness.store.username == "jsmith")
        #expect(FileManager.default.fileExists(atPath: harness.sends.path))
    }

    @Test("A disconnect forgets the account, whether or not a key was there", arguments: [errSecSuccess, errSecItemNotFound])
    func aDisconnectForgetsTheAccount(delete: OSStatus) throws {
        let harness = try Harness(delete: delete)
        defer { harness.destroy() }
        harness.store.setAccount(userID: 7, username: "jsmith")
        try harness.store.disconnect(sendsIn: harness.sends)
        #expect(harness.store.userID == nil && harness.store.username == nil)
        #expect(!FileManager.default.fileExists(atPath: harness.sends.path))
    }

    /// The screens' half, read from source: each says one of the two sentences, and prints no error of the keychain's.
    @Test("Both connections' screens say what the keychain refused")
    func theScreensSaySo() throws {
        #expect(ConnectionKeychainCopy.notSaved == "The app couldn’t save the key in your keychain. Try again.")
        #expect(ConnectionKeychainCopy.notRemoved == "The app couldn’t remove the key from your keychain. Try again.")
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(
            try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/ConnectionsView.swift")), as: UTF8.self)
        #expect(code.components(separatedBy: "ConnectionKeychainCopy.notSaved").count == 3)
        #expect(code.components(separatedBy: "ConnectionKeychainCopy.notRemoved").count == 3)
        #expect(code.components(separatedBy: "error.localizedDescription").count == 2,
                "only Zotero's own answers may print an error's description here")
    }
}
