// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Security

/// Stores the user's Zotero Web API credentials.
///
/// The **API key** is a secret and lives in the Keychain (synchronizable across the
/// user's devices via iCloud Keychain, never in SwiftData/CloudKit). The resolved
/// numeric **userID** and **username** are non-secret and live in `UserDefaults`.
///
/// Mirrors `NARAAPIKeyStore`: a synchronous `@MainActor` facade over the Security
/// framework, callable from Settings UI without `await`.
///
/// Version history:
///   1.0 — Zotero Web API integration (Phase 2)
///   1.1 — L64 of the plan of record from 2026-11-25 (#1923): `disconnect()` drops this device's stopped
///          sends (`ZoteroSendProgressStore`)
///   1.2 — L174 (the owner's answer 823): a key that the keychain refuses, or won't give up, is thrown for the screen to
///          say. Until then what the keychain answered was dropped: the account was recorded with no key behind it, and a
///          disconnect that failed undid itself at the next launch, when the key still there was resolved again
@MainActor
public final class ZoteroAccountStore {

    /// Shared instance.
    public static let shared = ZoteroAccountStore()

    private let service = "bottsywattsy.FRUS-Explorer"
    private let account = "ZoteroAPIKey"
    private let userIDKey = "ZoteroUserID"
    private let usernameKey = "ZoteroUsername"

    /// The Security framework's calls that change the keychain, so that a test can answer them.
    struct KeychainCalls {
        var update: (CFDictionary, CFDictionary) -> OSStatus = { SecItemUpdate($0, $1) }
        var add: (CFDictionary) -> OSStatus = { SecItemAdd($0, nil) }
        var delete: (CFDictionary) -> OSStatus = { SecItemDelete($0) }
    }

    private let calls: KeychainCalls
    private let defaults: UserDefaults

    /// - Parameters:
    ///   - calls: How the keychain is changed; a test passes its own.
    ///   - defaults: Where the account's identity is kept; a test passes its own.
    init(calls: KeychainCalls = KeychainCalls(), defaults: UserDefaults = .standard) {
        self.calls = calls
        self.defaults = defaults
    }

    // MARK: - API Key (Keychain)

    /// The stored Zotero API key, or `nil` if none has been saved.
    public func retrieveKey() -> String? {
        var query = baseQuery()
        query[kSecReturnData as String] = kCFBooleanTrue as Any
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else { return nil }
        return string
    }

    /// Stores (or replaces) the Zotero API key in the Keychain.
    ///
    /// - Throws: `KeychainError.securityError` when the keychain refuses it, and nothing is stored.
    public func storeKey(_ key: String) throws {
        guard let data = key.data(using: .utf8) else { throw KeychainError.decodingError }
        let query = baseQuery()
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrSynchronizable as String: kCFBooleanTrue as Any,
        ]
        var status = calls.update(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = baseQuery()
            addQuery[kSecAttrSynchronizable as String] = kCFBooleanTrue as Any
            addQuery[kSecValueData as String] = data
            status = calls.add(addQuery as CFDictionary)
        }
        guard status == errSecSuccess else { throw KeychainError.securityError(status) }
    }

    /// Removes the Zotero API key from the Keychain. No key to remove is no error.
    ///
    /// - Throws: `KeychainError.securityError` when the keychain keeps it.
    public func deleteKey() throws {
        let status = calls.delete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.securityError(status)
        }
    }

    /// `true` when an API key is present.
    public var hasKey: Bool { retrieveKey() != nil }

    // MARK: - Account (UserDefaults, non-secret)

    /// The resolved Zotero numeric user ID, or `nil` if not connected.
    public var userID: Int? {
        let value = defaults.integer(forKey: userIDKey)
        return value == 0 ? nil : value
    }

    /// The resolved Zotero username, if known.
    public var username: String? { defaults.string(forKey: usernameKey) }

    /// Records the resolved account identity alongside the stored key.
    public func setAccount(userID: Int, username: String?) {
        defaults.set(userID, forKey: userIDKey)
        defaults.set(username, forKey: usernameKey)
    }

    /// Stores a key that Zotero has checked, and records whose it is. The key goes first: an account with no key behind it
    /// is no connection, and until L174 one was recorded when the keychain refused the key.
    ///
    /// - Throws: `KeychainError` when the keychain refuses the key, and then no account is recorded.
    public func connect(key: String, userID: Int, username: String?) throws {
        try storeKey(key)
        setAccount(userID: userID, username: username)
    }

    /// `true` when both a key and a resolved user ID are present.
    public var isConnected: Bool { hasKey && userID != nil }

    /// Resolves and stores the account identity when an API key is present but the
    /// numeric user ID is not.
    ///
    /// The API key syncs across devices via iCloud Keychain, but the resolved
    /// `userID` / `username` live in (non-synced) `UserDefaults`. So on a second
    /// device the key arrives without the identity and `isConnected` reads `false`.
    /// Calling this at launch and on foreground re-resolves the identity from the
    /// synced key, so connecting Zotero on one device connects it on all of them.
    public func resolveAccountIfNeeded() async {
        guard hasKey, userID == nil, let key = retrieveKey() else { return }
        guard let info = try? await ZoteroAPIClient().resolveAccount(key: key) else { return }
        setAccount(userID: info.userID, username: info.username)
    }

    /// Clears all stored Zotero credentials, and this device's stopped sends, which only the account they
    /// went to could finish (#1923).
    ///
    /// - Parameter sends: Where the stopped sends are kept; a test passes its own.
    /// - Throws: `KeychainError.securityError` when the keychain keeps the key, and then nothing is cleared:
    ///   `resolveAccountIfNeeded()` would connect the account again from a key left behind.
    func disconnect(sendsIn sends: URL = ZoteroSendProgressStore.defaultDirectory) throws {
        try deleteKey()
        defaults.removeObject(forKey: userIDKey)
        defaults.removeObject(forKey: usernameKey)
        ZoteroSendProgressStore.removeAll(in: sends)
    }

    // MARK: - Private

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: kSecAttrSynchronizableAny,
        ]
    }
}
