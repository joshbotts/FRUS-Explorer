// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// What a form of the app's keeps of the record that it was opened on, until Save (L212). `OtherWriters` brings what another
// device changes into the record itself. A form holds copies, and so has to ask which of them its reader has changed.

// MARK: - FormText

/// A text that a form holds until Save, with what it was when the form took it (L212).
///
/// Save writes it only where the reader has changed it. A form that wrote all its texts put back a project's name that another
/// device had changed while the form stood open, when only the question was edited here.
///
/// Version history:
///   1.0 — L212: initial implementation
struct FormText: Equatable {

    /// The text as it is in the form.
    var text: String
    /// What it was when the form took it.
    private(set) var opening: String

    /// Takes `text` from what is stored.
    init(_ text: String) {
        self.text = text
        opening = text
    }

    /// Takes what another device has made of it since, where the reader hasn't changed it here.
    mutating func follow(_ stored: String) {
        if !isChanged { text = stored }
        opening = stored
    }

    /// Whether the reader has changed it here.
    var isChanged: Bool { trimmed != opening.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The text as it's stored: without spaces or empty lines at either end.
    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}

// MARK: - FormList

/// A list that a form holds until Save, saved as what was added to it and taken away (L212).
///
/// A form that wrote its whole list took away what another device had added to the record's while the form stood open: a tag, or a
/// volume of a scope.
///
/// Version history:
///   1.0 — L212: initial implementation
enum FormList {

    /// `stored`, a record's list as it is now, with what the reader has added to it since `opening` and without what they've taken
    /// away.
    ///
    /// - Parameters:
    ///   - list: The list as the form holds it.
    ///   - opening: What it was when the form took it from the record.
    ///   - stored: The record's own, which another device may have changed since.
    static func applying<Member: Hashable>(_ list: some Sequence<Member>, since opening: Set<Member>, to stored: [Member]) -> [Member] {
        let held = Set(list), kept = Set(stored)
        return stored.filter { !opening.contains($0) || held.contains($0) } + list.filter { !opening.contains($0) && !kept.contains($0) }
    }
}

// MARK: - A record that may be gone

extension PersistentModel {

    /// This record while its values may be read, or `nil` once it's deleted here or belongs to no context.
    ///
    /// SwiftData ends the app that reads a deleted record's values (L19), and a form is drawn once more while its sheet closes, or
    /// stands open in one window while another deletes what it was opened on. So a form that follows its record reads it by this.
    var whileReadable: Self? { isDeleted || modelContext == nil ? nil : self }

    /// The record that a form opened on this one saves onto: this one while it's stored, the copy that's left of it where duplicates
    /// have been made one since, or `nil` once it's deleted, on another device or in another window here.
    ///
    /// It asks the store. SwiftData goes on holding a record that another device deleted, takes what Save writes onto it, and stores
    /// nothing (measured, L212).
    ///
    /// - Parameter copies: Finds what's stored under this record's id.
    func stillStored(among copies: FetchDescriptor<Self>, in context: ModelContext) throws -> Self? {
        let found = try context.fetch(copies)
        return found.first { $0 === self } ?? found.first
    }
}
