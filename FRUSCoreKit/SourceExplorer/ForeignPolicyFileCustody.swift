// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - ForeignPolicyFileCustody

/// Who holds a document of the Department of State's Central Foreign Policy File: the National Archives, or still the
/// Department itself.
///
/// ## Where the rule comes from
/// The National Archives' page on the file of 1973–1979 says that "Central file records dating from January 1, 1980 and later
/// remain in the custody of the Department of State." Its questions and answers about the file send a request for film shot from
/// 1980 on to the Department too, whatever the document's date. Both were read on 2026-12-22.
///
/// ## How many
/// At index version 81, 3,657 documents cite the file: 1,009 are from 1980 to 1991, 645 are earlier and give only film shot
/// from 1980 on, and the National Archives holds the other 2,003. Source Explorer told a reader to ask the Archives for all of
/// them, and an Archives Visit put all of them on its list for College Park, until row L175 (the owner's answers 807 and 816).
///
/// Version history:
///   1.0 — 2026-12-23: row L175, for Source Explorer and for Archives Visits
public enum ForeignPolicyFileCustody: Sendable, Equatable {

    /// The National Archives holds it, at College Park.
    case nationalArchives
    /// The Department of State holds it, because it is dated from January 1, 1980 on.
    case stateDepartmentByDate
    /// The Department of State holds it, because it was filmed from 1980 on, though it is dated earlier.
    case stateDepartmentByFilm

    /// The custody of the document a source note belongs to.
    ///
    /// The date comes first: a document of 1980 or later is the Department's whatever film it gives, or if it gives none.
    ///
    /// - Parameters:
    ///   - note: The source note, whose own citation gives the film (`SourceNoteParser.citesOnlyFilmFrom1980(_:)`).
    ///   - year: The document's year, or `nil` where it isn't known, when the film alone decides.
    public init(note: String, year: Int?) {
        if let year, year >= 1980 {
            self = .stateDepartmentByDate
        } else if SourceNoteParser.citesOnlyFilmFrom1980(note) {
            self = .stateDepartmentByFilm
        } else {
            self = .nationalArchives
        }
    }

    /// Whether the Department of State still holds the document.
    public var isStateDepartment: Bool { self != .nationalArchives }
}
