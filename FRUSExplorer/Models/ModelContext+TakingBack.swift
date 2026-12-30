// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - A save that adds all of something, or nothing

extension ModelContext {

    /// The save failed, and what was inserted for it is out of the context again: what stopped it.
    struct TakenBack: Error {
        /// The save's own error, for a log's code.
        let underlying: any Error
    }

    /// Makes something of the reader's and saves it. Where the save fails, everything that `make` inserted is taken out
    /// again, and `TakenBack` is thrown.
    ///
    /// A save that fails leaves what it couldn't save in the context, on screen, and the next save that works stores it. So
    /// a reader told that nothing was added would find it added, and twice once they had tried again (row L198). Adding
    /// documents to a collection has done the same since #1576 (`CollectionDocumentDiscovery.appendDocuments`).
    ///
    /// - Parameters:
    ///   - make: Inserts what is to be saved. What it throws is thrown on, as it is.
    ///   - save: Saves the context. A closure, so that each import path saves in its own function, where
    ///     `NoteTextPerDocumentTests` looks for it, and so that a test can pass one that fails.
    /// - Returns: What `make` returned.
    func addingAllOrNothing<Made>(_ make: () throws -> Made, save: () throws -> Void) throws -> Made {
        let before = Set(insertedModelsArray.map { ObjectIdentifier($0) })
        let made = try make()
        let inserted = insertedModelsArray.filter { !before.contains(ObjectIdentifier($0)) }
        do {
            try save()
        } catch {
            for model in inserted {
                // Unlinked first: a collection goes on listing a deleted entry until the context processes the deletion.
                (model as? CollectionEntry)?.collection = nil
                delete(model)
            }
            throw TakenBack(underlying: error)
        }
        return made
    }
}
