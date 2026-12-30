// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if os(macOS)
import Security
#endif

// MARK: - UserManual

/// Which edition of its user manual this copy of the app opens, from About and from Help (row L196, the owner's answer 1040).
///
/// The manuals are read on GitHub. Until this row the link named the repository's default branch, so a reader of 1.1.1 was shown
/// the manual of a version that wasn't out yet, with things in it that their app doesn't have. A copy from the App Store now
/// opens the manual as its own version was released, under the tag that the owner gives each release (`1.1.1-release`). **So the
/// tag has to be there before a version goes on sale.**
///
/// Every other copy opens the branch's manual, as all of them did: a TestFlight build, whose version has no tag yet, a disk
/// image's, and one that Xcode made. Which this copy is, it tells once and from itself, and asks nothing of the network
/// (``isFromTheAppStore``). Where it can't tell, it says that it isn't, so a wrong answer shows a manual that is too new and
/// never a page that isn't there.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
enum UserManual {

    /// The iPhone and iPad manual's file, in `Docs/`.
    static let iOSFile = "iOS-User-Manual.md"

    /// The Mac manual's file, in `Docs/`.
    static let macFile = "macOS-User-Manual.md"

    /// The address this copy opens for a manual.
    ///
    /// - Parameter file: The manual's file, ``iOSFile`` or ``macFile``.
    static func address(of file: String) -> String {
        address(of: file, version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
                isReleased: isFromTheAppStore)
    }

    /// The rule ``address(of:)`` applies, for a test to run.
    ///
    /// - Parameters:
    ///   - file: The manual's file.
    ///   - version: The version of the copy, such as `1.1.1`.
    ///   - isReleased: Whether the copy came from the App Store.
    /// - Returns: The manual under the version's own tag for a released copy, and the branch's for any other, or for a version
    ///   that isn't digits and periods.
    static func address(of file: String, version: String?, isReleased: Bool) -> String {
        var edition = "HEAD"
        if isReleased, let version, version.wholeMatch(of: /[0-9]+(\.[0-9]+)*/) != nil { edition = "\(version)-release" }
        return "https://github.com/joshbotts/FRUS-Explorer/blob/\(edition)/Docs/\(file)"
    }

    #if os(macOS)
    /// Whether this copy came from the Mac App Store: whether the certificate that signed it carries the mark Apple gives the
    /// App Store's own (`1.2.840.113635.100.6.1.9`). TestFlight's has another, and so has a developer's.
    ///
    /// Read from the running app's signature and not from its receipt, which every Mac copy that was ever refused one lacks.
    /// Measured with `codesign` on 2026-12-29: Xcode, which comes from the App Store, meets the requirement, and an app signed
    /// by its developer and one of the system's don't. With this call on 2026-12-30: five more from the App Store meet it, and
    /// TestFlight's copy of this app doesn't. It takes one to four milliseconds, once.
    static let isFromTheAppStore: Bool = {
        var code: SecCode?
        var requirement: SecRequirement?
        let mark = "anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.9]" as CFString
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(mark, [], &requirement) == errSecSuccess, let requirement else { return false }
        return SecCodeCheckValidity(code, .noNetworkAccess, requirement) == errSecSuccess
    }()
    #elseif targetEnvironment(simulator)
    /// Whether this copy came from the App Store: none in a simulator did.
    static let isFromTheAppStore = false
    #else
    /// Whether this copy came from the App Store: whether its receipt is the App Store's, `receipt`, where TestFlight's and
    /// Xcode's is `sandboxReceipt`, and it holds no provisioning profile, which the App Store takes out.
    ///
    /// `Bundle.appStoreReceiptURL` is deprecated for Swift since iOS 18, for StoreKit's `AppTransaction`. That asks the App Store
    /// and can ask the reader to sign in, which a link to a manual mustn't. So the property is read by its name.
    static let isFromTheAppStore: Bool = {
        let receipt = Bundle.main.value(forKey: "appStoreReceiptURL") as? URL
        return receipt?.lastPathComponent == "receipt"
            && Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") == nil
    }()
    #endif
}
