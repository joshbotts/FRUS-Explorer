// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SourceNoteKit

extension DocumentNoteExtractor {

    /// Extracts every document's source note from a volume's TEI XML, or nothing where the volume prints none: one of
    /// 1906 or earlier (`SourceNoteParser.volumeCanHaveSourceNotes(_:)`, the owner's answer 795). A note that is only a mark
    /// of the book's own is none in any volume (`SourceNoteParser.isPrintedMark(_:)`). The app's index asks both.
    ///
    /// In a file of its own because `DocumentNoteExtractor.swift` imports nothing but Foundation: Xcode compiles that
    /// file into the unit target, which has no SourceNoteKit module.
    ///
    /// - Parameters:
    ///   - data: The raw TEI XML bytes.
    ///   - volumeId: The volume's id, the name of its file.
    /// - Returns: The notes, in document order.
    public static func extract(fromXML data: Data, volumeId: String) -> [DocumentNote] {
        guard SourceNoteParser.volumeCanHaveSourceNotes(volumeId) else { return [] }
        return extract(fromXML: data).filter { !SourceNoteParser.isPrintedMark($0.note) }
    }
}
