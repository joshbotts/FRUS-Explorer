// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreData
import Foundation
import Observation
import os
import SwiftData
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// L212 (L192's finding 11): what another device, or an import, changes in a collection that stands open here. The store is a
// real file in each of these, since the other writer needs a way of its own to it.

// MARK: - TwoWriters

/// A store with one collection, the screens' context over it, and another writer.
@MainActor
struct TwoWriters {

    /// Who else saves.
    enum Writer: String, CaseIterable, Sendable {
        /// A container of its own over the same file, as iCloud's import has a way of its own to it.
        case anotherContainer
        /// A second context of the same container, as an import of a research file has.
        case anotherContext
    }

    /// The store's file.
    let url: URL
    /// The screens' container.
    let container: ModelContainer
    /// The collection, as the screens hold it.
    let collection: Collection
    /// Its entries, as the screens hold them, in order.
    let entries: [CollectionEntry]

    /// The screens' context.
    var screens: ModelContext { container.mainContext }

    /// Makes a store whose collection has an entry of each of `kinds`, each with a text, and reads them all.
    init(_ kinds: [CollectionEntryKind] = [.document, .document, .document]) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("two-writers-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("library.store")
        container = try Self.open(url)
        let context = container.mainContext
        context.autosaveEnabled = false
        let made = Collection(name: "Vienna")
        context.insert(made)
        entries = kinds.enumerated().map { place, kind in
            let entry = CollectionEntry(collectionId: made.id, documentId: kind == .document ? "d\(place + 1)" : "",
                                        volumeId: kind == .document ? "frus1961-63v06" : "", sortOrder: place)
            entry.entryKind = kind
            entry.text = "older \(place)"
            if kind == .prose { entry.richText = Self.rtf("older \(place)") }
            context.insert(entry)
            entry.collection = made
            return entry
        }
        collection = made
        try context.save()
        for entry in entries { _ = (entry.text, entry.richText, entry.titleOverride, entry.includeFootnotesOverride) }
    }

    /// A container over the file at `url`.
    nonisolated static func open(_ url: URL) throws -> ModelContainer {
        let schema = Schema(ModelContainer.frusModelTypes)
        return try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none),
        ])
    }

    /// `text` as a note block stores it.
    static func rtf(_ text: String) -> Data? {
        let words = NSAttributedString(string: text)
        return try? words.data(from: NSRange(location: 0, length: words.length),
                               documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }

    /// Saves `change` as `writer`, who is given the collection and its entries in order, as it reads them.
    func elsewhere(_ writer: Writer, _ change: (ModelContext, Collection, [CollectionEntry]) throws -> Void) throws {
        let context = writer == .anotherContext ? ModelContext(container) : ModelContext(try Self.open(url))
        context.autosaveEnabled = false
        let theirs = try #require(try context.fetch(FetchDescriptor<Collection>()).first)
        try change(context, theirs, (theirs.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder })
        try context.save()
    }

    /// The entries as the file has them now, in the order they were made in.
    func stored() throws -> [CollectionEntry] {
        let context = ModelContext(try Self.open(url))
        let all = try context.fetch(FetchDescriptor<CollectionEntry>())
        return entries.compactMap { mine in all.first { $0.id == mine.id } }
    }

    /// The documents that the file has in the collection now, in order, and any that it has in none.
    func storedDocuments() throws -> (listed: [String], inNone: [String]) {
        let context = ModelContext(try Self.open(url))
        let all = try context.fetch(FetchDescriptor<CollectionEntry>(sortBy: [SortDescriptor(\.sortOrder)]))
        return (all.filter { $0.collection?.id == collection.id }.map(\.documentId),
                all.filter { $0.collection == nil }.map(\.documentId))
    }

    /// How many collections and entries the file has now.
    func rowsLeft() throws -> Int {
        let context = ModelContext(try Self.open(url))
        return try context.fetchCount(FetchDescriptor<Collection>()) + context.fetchCount(FetchDescriptor<CollectionEntry>())
    }

    /// The documents of the collection as the screens hold it, in order.
    var documents: [String] { CollectionEntryOrdering.modelOrder(of: collection).map(\.documentId) }

    /// Waits until `condition` holds, or 20 s, and reports whether it does.
    static func settle(until condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock(), deadline = clock.now.advanced(by: .seconds(20))
        while !condition(), clock.now < deadline { try? await Task.sleep(for: .milliseconds(10)) }
        return condition()
    }

    /// Waits until the pass of the main run loop that changed something here is over, as it is before another device's save
    /// follows a key or a tap.
    static func endOfPass() async { try? await Task.sleep(for: .milliseconds(20)) }

    /// Goes on in the next pass of the main run loop, or soon after.
    static func nextPass() async {
        await withCheckedContinuation { next in DispatchQueue.main.async { next.resume() } }
    }
}

// MARK: - OtherWritersTests

/// What another writer saves comes into the models the screens hold, and no save of theirs undoes it (``OtherWriters``).
///
/// The first test is of SwiftData and not of the app: it says what goes wrong without this, and fails if a later release mends
/// it, which is the word that ``OtherWriters`` can go.
///
/// Version history:
///   1.0 — L212: initial implementation
@Suite("L212: what another device changes comes in, and no save here undoes it", .serialized)
@MainActor
struct OtherWritersTests {

    @Test("Without it, a setting saved here puts back a note that another writer has changed", arguments: TwoWriters.Writer.allCases)
    func whatGoesWrong(writer: TwoWriters.Writer) async throws {
        let two = try TwoWriters()
        try two.elsewhere(writer) { _, _, theirs in theirs[1].text = "newer" }
        try await Task.sleep(for: .milliseconds(300))
        #expect(two.entries[1].text == "older 1", "a context is told of another's save now")
        two.entries[1].includeFootnotesOverride = true
        try two.screens.save()
        #expect(try two.stored()[1].text == "older 1", "a save writes only what changed now, so OtherWriters may not be needed")
    }

    @Test("What another writer changed is here a moment later, whoever watches it is told, and there is nothing to save",
          arguments: TwoWriters.Writer.allCases)
    func comesIn(writer: TwoWriters.Writer) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        let told = Told()
        withObservationTracking { _ = two.entries[1].text } onChange: { told.times += 1 }
        try two.elsewhere(writer) { _, collection, theirs in
            theirs[1].text = "newer"
            theirs[2].titleOverride = "The meeting"
            collection.numbersDocuments = true
        }
        #expect(await TwoWriters.settle { two.entries[1].text == "newer" }, "the note reads \(two.entries[1].text ?? "nothing")")
        #expect(two.entries[2].titleOverride == "The meeting" && two.collection.numbersDocuments)
        #expect(told.times == 1, "a screen that shows the note was told \(told.times) times")
        #expect(!two.screens.hasChanges, "bringing it in left something to save")
    }

    /// As in an app left open on a desk. iCloud saves on a thread of its own, and nothing here wakes the main run loop but that save.
    @Test("What another device changed comes in while nothing at all happens here")
    func comesInToAQuietApp() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        await TwoWriters.endOfPass()
        let clock = ContinuousClock(), came = OSAllocatedUnfairLock<ContinuousClock.Instant?>(initialState: nil)
        withObservationTracking { _ = two.entries[1].text } onChange: { came.withLock { $0 = clock.now } }
        let url = two.url
        let theirs = Task.detached {
            try await Task.sleep(for: .milliseconds(200))
            let context = ModelContext(try TwoWriters.open(url))
            try #require(try context.fetch(FetchDescriptor<CollectionEntry>(predicate: #Predicate { $0.documentId == "d2" })).first).text = "newer"
            try context.save()
            return clock.now
        }
        // One long wait, and not the short ones of `settle`, each of which wakes the loop.
        try await Task.sleep(for: .milliseconds(1_200))
        let saved = try await theirs.value, seen = came.withLock { $0 }
        #expect(two.entries[1].text == "newer", "the entry holds \(two.entries[1].text ?? "nothing")")
        #expect(seen.map { $0 - saved < .milliseconds(500) } == true, "it came in \(seen.map { "\($0 - saved)" } ?? "never")")
    }

    /// How a Core Data stack writes.
    enum CoreDataWrite: String, CaseIterable, Sendable {
        /// A context saves what it changed.
        case save
        /// The store is told to change its rows, past any context, and only the store tells of it.
        case batch
    }

    /// iCloud writes to the store by a Core Data stack of its own.
    @Test("What a Core Data stack of its own writes is here a moment later, whichever way it writes", arguments: CoreDataWrite.allCases)
    func aCoreDataStack(write: CoreDataWrite) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        let model = try #require(NSManagedObjectModel.makeManagedObjectModel(for: ModelContainer.frusModelTypes))
        let stack = NSPersistentContainer(name: "another", managedObjectModel: model), store = NSPersistentStoreDescription(url: two.url)
        for option in [NSPersistentHistoryTrackingKey, NSPersistentStoreRemoteChangeNotificationPostOptionKey] {
            store.setOption(true as NSNumber, forKey: option)
        }
        // Were its model not the store's own, it would say so and not change the file under the screens.
        store.shouldMigrateStoreAutomatically = false
        stack.persistentStoreDescriptions = [store]
        var failure: (any Error)?
        stack.loadPersistentStores { failure = $1 }
        if let failure { throw failure }
        let context = stack.newBackgroundContext()
        try context.performAndWait {
            switch write {
            case .save:
                let second = NSFetchRequest<NSManagedObject>(entityName: "CollectionEntry")
                second.predicate = NSPredicate(format: "documentId == %@", "d2")
                try #require(try context.fetch(second).first).setValue("newer", forKey: "text")
                try context.save()
            case .batch:
                let update = NSBatchUpdateRequest(entityName: "CollectionEntry")
                update.predicate = NSPredicate(format: "documentId == %@", "d2")
                update.propertiesToUpdate = ["text": "newer"]
                try context.execute(update)
            }
        }
        #expect(await TwoWriters.settle { two.entries[1].text == "newer" }, "the entry holds \(two.entries[1].text ?? "nothing")")
    }

    /// When a setting is changed here, beside another writer's save.
    enum Moment: String, CaseIterable, Sendable {
        /// Before it, and not yet saved.
        case before
        /// In the pass that comes after it.
        case rightAfter
        /// Once it has come in.
        case later
    }

    @Test("A setting saved here leaves the note that another writer changed, before it, right after it or later",
          arguments: TwoWriters.Writer.allCases, Moment.allCases)
    func aSettingLeavesTheNote(writer: TwoWriters.Writer, moment: Moment) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        if moment == .before {
            two.entries[1].includeFootnotesOverride = true
            await TwoWriters.endOfPass()
        }
        try two.elsewhere(writer) { _, _, theirs in theirs[1].text = "newer" }
        switch moment {
        case .before: break
        case .rightAfter:
            await TwoWriters.nextPass()
            #expect(two.entries[1].text == "newer", "another's save wasn't here as the next pass began")
        case .later: #expect(await TwoWriters.settle { two.entries[1].text == "newer" })
        }
        if moment != .before {
            two.entries[1].includeFootnotesOverride = true
            await TwoWriters.endOfPass()
        }
        try two.screens.save()
        let stored = try two.stored()[1]
        #expect(stored.text == "newer" && stored.includeFootnotesOverride == true,
                "stored: \(stored.text ?? "nothing"), footnotes \(String(describing: stored.includeFootnotesOverride))")
    }

    @Test("Rows moved here keep what another writer changes in them, just before they're moved or just after, and a row that stays has it too",
          arguments: [false, true])
    func movedRowsKeepTheirNotes(movedFirst: Bool) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        func move() async {
            CollectionEntryOrdering.renumber([two.entries[2], two.entries[1], two.entries[0]], in: two.collection)
            await TwoWriters.endOfPass()
        }
        if movedFirst { await move() }
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[0].text = "newer 0"
            theirs[1].text = "newer 1"
            theirs[2].titleOverride = "The meeting"
        }
        await TwoWriters.nextPass()
        if !movedFirst { await move() }
        try two.screens.save()
        #expect(two.entries.map(\.text) == ["newer 0", "newer 1", "older 2"], "the screens hold \(two.entries.map(\.text))")
        let stored = try two.stored()
        #expect(stored.map(\.sortOrder) == [2, 1, 0])
        #expect(stored.map(\.text) == ["newer 0", "newer 1", "older 2"] && stored[2].titleOverride == "The meeting")
    }

    // The rows of a list. Under iOS 26.3 to 27.0 a save of a collection that has changed puts its whole list back as it was last read
    // here, and a row added since is left in no collection. There these fail without the mend. Under iOS 27.2 and macOS 27.3 they'd
    // pass without it, since those write a list only where it changed here. So the run that guards it is one under iOS 27.0 or earlier.

    @Test("A row that another writer adds is in the collection a moment later, one it deletes is out, and a change saved here leaves it so",
          arguments: [false, true])
    func rowsComeAndGo(besideAChange: Bool) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        if besideAChange {
            two.collection.numbersDocuments = true
            await TwoWriters.endOfPass()
        }
        let told = Told()
        withObservationTracking { _ = two.collection.documentEntries } onChange: { told.times += 1 }
        try two.elsewhere(.anotherContainer) { context, collection, theirs in
            let added = CollectionEntry(collectionId: collection.id, documentId: "d9", volumeId: "frus1961-63v06", sortOrder: 3)
            context.insert(added)
            added.collection = collection
            context.delete(theirs[1])
            collection.subtitle = "June 1961"
        }
        let expected = ["d1", "d3", "d9"]
        #expect(await TwoWriters.settle { two.documents == expected && two.collection.subtitle == "June 1961" },
                "the collection holds \(two.documents)")
        #expect(told.times == 1 && two.screens.hasChanges == besideAChange, "told \(told.times) times")
        two.collection.numbersDocuments = true
        try two.screens.save()
        let stored = try two.storedDocuments()
        #expect(stored.listed == expected && stored.inNone.isEmpty && two.documents == expected,
                "the store has \(stored.listed), and \(stored.inNone) in no collection")
        let context = ModelContext(try TwoWriters.open(two.url))
        let collection = try #require(try context.fetch(FetchDescriptor<Collection>()).first)
        #expect(collection.numbersDocuments && collection.subtitle == "June 1961")
    }

    @Test("Rows added here and elsewhere in the same moment are all in the collection, and those deleted in either place are out",
          arguments: TwoWriters.Writer.allCases, [false, true])
    func rowsFromBothPlaces(writer: TwoWriters.Writer, afterALook: Bool) async throws {
        let two = try TwoWriters([.document, .document, .document, .document]), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        let mine = CollectionEntry(collectionId: two.collection.id, documentId: "d8", volumeId: "frus1961-63v06", sortOrder: 4)
        two.screens.insert(mine)
        mine.collection = two.collection
        two.screens.delete(two.entries[2])
        try two.elsewhere(writer) { context, collection, theirs in
            let added = CollectionEntry(collectionId: collection.id, documentId: "d9", volumeId: "frus1961-63v06", sortOrder: 5)
            context.insert(added)
            added.collection = collection
            context.delete(theirs[1])
        }
        let expected = ["d1", "d4", "d8", "d9"]
        if afterALook { #expect(await TwoWriters.settle { two.documents == expected }, "the collection holds \(two.documents)") }
        try two.screens.save()
        let stored = try two.storedDocuments()
        #expect(stored.listed == expected && stored.inNone.isEmpty && two.documents == expected,
                "the store has \(stored.listed), and \(stored.inNone) in no collection; the screens have \(two.documents)")
        #expect(try two.rowsLeft() == 5)
    }

    /// What has something unsaved here as another writer moves a row from one collection to another.
    enum Unsaved: String, CaseIterable, Sendable {
        /// The collection that the row leaves.
        case left
        /// The one it goes to.
        case entered
        /// The row.
        case moved
    }

    @Test("A row that another writer moves to another collection is never left in neither", arguments: Unsaved.allCases)
    func aRowMovedElsewhere(unsaved: Unsaved) async throws {
        let two = try TwoWriters(), others = OtherWriters(), here = two.screens
        let paris = Collection(name: "Paris")
        here.insert(paris)
        try here.save()
        _ = (paris.documentEntries?.count, two.entries[1].collection?.name)
        others.start(observing: here)
        defer { others.stop() }
        switch unsaved {
        case .left: two.collection.numbersDocuments = true
        case .entered: paris.numbersDocuments = true
        case .moved: two.entries[1].includeFootnotesOverride = true
        }
        try two.elsewhere(.anotherContainer) { context, _, _ in
            let row = try #require(try context.fetch(FetchDescriptor<CollectionEntry>(predicate: #Predicate { $0.documentId == "d2" })).first)
            row.collection = try context.fetch(FetchDescriptor<Collection>(predicate: #Predicate { $0.name == "Paris" })).first
        }
        if unsaved == .entered { #expect(await TwoWriters.settle { paris.documentEntries?.count == 1 }) }
        try here.save()
        let context = ModelContext(try TwoWriters.open(two.url))
        let names = try context.fetch(FetchDescriptor<CollectionEntry>(sortBy: [SortDescriptor(\.documentId)])).map { $0.collection?.name }
        #expect(!names.contains(nil), "the store has the rows in \(names)")
        if unsaved == .entered { #expect(names == ["Vienna", "Paris", "Vienna"]) }
    }

    /// As the pass that merges duplicate collections moves its rows, before it saves.
    @Test("A row moved here stays moved, though another writer adds one to the collection it left")
    func aRowMovedHere() throws {
        let two = try TwoWriters(), others = OtherWriters(), here = two.screens
        let paris = Collection(name: "Paris")
        here.insert(paris)
        try here.save()
        others.start(observing: here)
        defer { others.stop() }
        // The first look reads the saves that made the store, before the screens' saves had a name.
        others.takeIn()
        two.entries[1].collection = paris
        try two.elsewhere(.anotherContainer) { context, _, _ in
            let vienna = try #require(try context.fetch(FetchDescriptor<Collection>(predicate: #Predicate { $0.name == "Vienna" })).first)
            let added = CollectionEntry(collectionId: vienna.id, documentId: "d9", volumeId: "frus1961-63v06", sortOrder: 3)
            context.insert(added)
            added.collection = vienna
        }
        try here.save()
        let context = ModelContext(try TwoWriters.open(two.url))
        let names = try context.fetch(FetchDescriptor<CollectionEntry>(sortBy: [SortDescriptor(\.documentId)])).map { $0.collection?.name }
        #expect(names == ["Vienna", "Paris", "Vienna", "Vienna"], "the store has the rows in \(names)")
    }

    @Test("Nothing is saved in answer to another's save, so two devices left open can't answer each other")
    func nothingIsWrittenInAnswer() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        two.screens.autosaveEnabled = true
        others.start(observing: two.screens)
        defer { others.stop() }
        try two.elsewhere(.anotherContainer) { _, collection, theirs in
            for entry in theirs { entry.text = "newer" }
            collection.subtitle = "June 1961"
        }
        #expect(await TwoWriters.settle { two.entries.allSatisfy { $0.text == "newer" } && two.collection.subtitle == "June 1961" })
        try two.screens.save()
        let reader = ModelContext(two.container), ours = OtherWriters.author
        let saves = try reader.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.author == ours }))
        #expect(saves.isEmpty, "\(saves.count) saves of the screens' own")
    }

    @Test("Words typed here and not yet saved stay, the rest of the entry comes in, and a later change to them does too")
    func typedWordsStay() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].text = "typed here"
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer"
            theirs[1].titleOverride = "The meeting"
        }
        #expect(await TwoWriters.settle { two.entries[1].titleOverride == "The meeting" })
        #expect(two.entries[1].text == "typed here")
        try two.screens.save()
        #expect(try two.stored()[1].text == "typed here", "the later save is the reader's")

        // Once saved they're no longer held back from a later change, with something else unsaved or without.
        for (words, footnotes) in [("newer still", nil), ("newest", true)] as [(String, Bool?)] {
            two.entries[1].includeFootnotesOverride = footnotes
            await TwoWriters.endOfPass()
            try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[1].text = words }
            #expect(await TwoWriters.settle { two.entries[1].text == words }, "the entry holds \(two.entries[1].text ?? "nothing")")
        }
    }

    /// There's no copy yet to say what was typed, so the whole entry stays as it is here. Until L212's second look at this, theirs was
    /// taken, and a reader could have lost what they had typed or pasted.
    @Test("Words typed in the very pass in which another writer changes the same ones stay, and are saved last", arguments: [true, false], [true, false])
    func typedInTheSamePass(typedFirst: Bool, savedInIt: Bool) async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        if typedFirst { two.entries[1].text = "typed here" }
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer 1"
            theirs[2].text = "newer 2"
        }
        if !typedFirst { two.entries[1].text = "typed here" }
        if savedInIt { try two.screens.save() }
        #expect(await TwoWriters.settle { two.entries[2].text == "newer 2" }, "nothing came in")
        #expect(two.entries[1].text == "typed here", "the entry holds \(two.entries[1].text ?? "nothing")")
        try two.screens.save()
        #expect(try two.stored().map(\.text) == ["older 0", "typed here", "newer 2"])
    }

    /// As while the page beside an outline loads, on an iPad: the loop goes from pass to pass and never waits. What was typed was noted
    /// only before a wait, and another device's save took its place (`3-app`, L212).
    @Test("Words typed while the main run loop never rests stay")
    func typedWhileTheLoopIsBusy() async throws {
        let two = try TwoWriters(), others = OtherWriters(), busy = BusyLoop()
        others.start(observing: two.screens)
        defer { others.stop() }
        await TwoWriters.endOfPass()
        busy.start()
        defer { busy.stop() }
        two.entries[1].text = "typed here"
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer"
            theirs[1].titleOverride = "The meeting"
        }
        #expect(await TwoWriters.settle { two.entries[1].titleOverride == "The meeting" }, "nothing came in")
        #expect(two.entries[1].text == "typed here", "the entry holds \(two.entries[1].text ?? "nothing")")
        #expect(busy.passes > 1, "the loop wasn't busy")
    }

    @Test("A setting chosen here and not yet saved stays, though another device changed the same one, and the rest comes in")
    func aChoiceStays() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].includeFootnotesOverride = false
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].includeFootnotesOverride = true
            theirs[1].text = "newer"
        }
        #expect(await TwoWriters.settle { two.entries[1].text == "newer" })
        #expect(two.entries[1].includeFootnotesOverride == false, "the reader's choice was turned back")
        try two.screens.save()
        #expect(try two.stored()[1].includeFootnotesOverride == false)
    }

    @Test("Bold given to a note here keeps the note's words too, since the two are one thing")
    func wordsAndTheirFormattingGoTogether() async throws {
        let two = try TwoWriters([.document, .prose]), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        let bold = Data("the same words, in bold".utf8)
        two.entries[1].richText = bold
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer"
            theirs[1].richText = TwoWriters.rtf("newer")
            theirs[1].titleOverride = "The meeting"
        }
        #expect(await TwoWriters.settle { two.entries[1].titleOverride == "The meeting" })
        #expect(two.entries[1].richText == bold && two.entries[1].text == "older 1", """
            an export would print one note, and Contents show another: \(two.entries[1].text ?? "nothing")
            """)
    }

    @Test("With a setting unsaved here, a note that another device changes twice is the second one")
    func changedTwiceElsewhere() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].includeFootnotesOverride = true
        await TwoWriters.endOfPass()
        for words in ["newer", "newer still"] {
            try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[1].text = words }
            #expect(await TwoWriters.settle { two.entries[1].text == words }, "the entry holds \(two.entries[1].text ?? "nothing")")
        }
        #expect(two.entries[1].includeFootnotesOverride == true)
    }

    @Test("A change taken back here before it was saved keeps nothing back later")
    func aChangeTakenBack() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].text = "typed here"
        await TwoWriters.endOfPass()
        two.screens.rollback()
        try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[1].text = "newer" }
        #expect(await TwoWriters.settle { two.entries[1].text == "newer" }, "the entry holds \(two.entries[1].text ?? "nothing")")
        two.entries[1].includeFootnotesOverride = true
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[1].text = "newer still" }
        #expect(await TwoWriters.settle { two.entries[1].text == "newer still" }, "the entry holds \(two.entries[1].text ?? "nothing")")
    }

    @Test("A setting changed again right after a save stays as the reader left it")
    func itsOwnSaves() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].includeFootnotesOverride = true
        try two.screens.save()
        two.entries[1].includeFootnotesOverride = false
        try await Task.sleep(for: .milliseconds(400))
        #expect(two.entries[1].includeFootnotesOverride == false, "the screens' own save was taken in as another's")
    }

    @Test("An entry changed in both places is dated by the later of the two")
    func theDateIsTheLater() throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].includeFootnotesOverride = true
        let theirDate = Date.now.addingTimeInterval(-60)
        try two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer"
            theirs[1].lastModified = theirDate
        }
        try two.screens.save()
        let date = try #require(try two.stored()[1].lastModified)
        #expect(date > theirDate.addingTimeInterval(30), "an import would take an older copy over it")
    }

    @Test("An entry that another writer deleted takes a change here with it, and nothing fails")
    func deletedElsewhere() async throws {
        let two = try TwoWriters(), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        try two.elsewhere(.anotherContainer) { context, _, theirs in context.delete(theirs[1]) }
        try await Task.sleep(for: .milliseconds(300))
        two.entries[1].includeFootnotesOverride = true
        two.entries[0].includeFootnotesOverride = true
        try two.screens.save()
        let stored = try two.stored()
        #expect(stored.map(\.text) == ["older 0", "older 2"] && stored[0].includeFootnotesOverride == true)
    }

    // MARK: It stands before every save in the app

    @Test("It looks after every kind of model that the app stores")
    func everyKind() {
        #expect(Set(OtherWriters.models.map { ObjectIdentifier($0) }) == Set(ModelContainer.frusModelTypes.map { ObjectIdentifier($0) }), """
            A model that OtherWriters doesn't know goes back to what a screen held at the next save here, whatever another device \
            has made of it since. Add it to `OtherWriters.models`, and what is one thing to the reader to its `together`.
            """)
    }

    @Test("With nothing changed elsewhere, a save here reads none of the app's own saves, and takes no time that anyone could feel")
    func aSaveCostsNothing() async throws {
        let two = try TwoWriters(Array(repeating: .document, count: 400)), looks = Looks(), others = OtherWriters(reading: looks.read)
        others.start(observing: two.screens)
        defer { others.stop() }
        // The first look reads the save that made the store, before the screens' saves had a name.
        others.takeIn()
        looks.saves = 0
        // A save of every row, whose changes the next look would have to read to know that they're the app's own.
        for entry in two.entries { entry.sortOrder += 1 }
        try two.screens.save()
        var took: [Duration] = []
        for turn in 0..<21 {
            two.entries[7].titleOverride = "The meeting, \(turn)"
            await TwoWriters.endOfPass()
            took.append(ContinuousClock().measure { others.takeIn() })
            try two.screens.save()
        }
        #expect(looks.times > 21 && looks.saves == 0, "\(looks.times) looks read \(looks.saves) saves")
        // One picture of a screen that draws sixty a second. The middle one of 21, since the Mac may be busy with something else.
        let middle = took.sorted()[took.count / 2]
        #expect(middle < .milliseconds(16), "the look before a save takes \(middle)")
    }

    /// How everything goes.
    enum Erase: String, CaseIterable, Sendable {
        /// Each row by itself, as iCloud's import deletes it.
        case rowByRow
        /// Each kind at once, as *Erase Everything* deletes it.
        case byKind
    }

    @Test("What is erased elsewhere stays erased, with a row and its collection still changed here",
          arguments: TwoWriters.Writer.allCases, Erase.allCases)
    func erasedElsewhere(writer: TwoWriters.Writer, erase: Erase) async throws {
        let two = try TwoWriters([.document, .prose]), log = Log(), others = OtherWriters(saying: log.say)
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].text = "typed here"
        two.collection.name = "Vienna, June 1961"
        await TwoWriters.endOfPass()
        try two.elsewhere(writer) { context, collection, theirs in
            switch erase {
            case .rowByRow:
                for entry in theirs { context.delete(entry) }
                context.delete(collection)
            case .byKind:
                for kind in ResetInventory.erased { try context.delete(model: kind) }
            }
        }
        try await Task.sleep(for: .milliseconds(300))
        two.entries[0].includeFootnotesOverride = true
        await TwoWriters.endOfPass()
        try two.screens.save()
        #expect(try two.rowsLeft() == 0, "a save here brought back what was erased")
        #expect(log.lines.isEmpty, "\(log.lines)")
    }

    @Test("Erase Everything stays, though a row that a screen still holds is changed after it")
    func erasedHere() async throws {
        let two = try TwoWriters([.document, .prose]), others = OtherWriters()
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].text = "typed here"
        await TwoWriters.endOfPass()
        // As Settings erases (`EraseEverythingView`).
        ResetInventory.settle(two.screens)
        for kind in ResetInventory.erased {
            try two.screens.delete(model: kind)
            #expect(try ResetInventory.isGone(kind, from: two.screens))
        }
        two.entries[0].includeFootnotesOverride = true
        two.collection.name = "Vienna, June 1961"
        await TwoWriters.endOfPass()
        try two.screens.save()
        try await Task.sleep(for: .milliseconds(300))
        #expect(try two.rowsLeft() == 0, "a save here brought back what was erased")
    }

    @Test("Where the history was cut short since the last look, what another device changed comes in all the same, and the log says so once",
          arguments: [true, false])
    func aHistoryCutShort(looksFirst: Bool) async throws {
        let two = try TwoWriters(), log = Log(), others = OtherWriters(saying: log.say)
        others.start(observing: two.screens)
        defer { others.stop() }
        try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[0].text = "newer 0" }
        #expect(await TwoWriters.settle { two.entries[0].text == "newer 0" })
        try ModelContext(TwoWriters.open(two.url)).deleteHistory(OtherWriters.Saves())
        if looksFirst {
            // Two looks that find nothing new: the first gives up its place in the history, and the second has nothing to say.
            others.takeIn()
            others.takeIn()
        }
        for place in 1...2 {
            try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[place].text = "newer \(place)" }
            #expect(await TwoWriters.settle { two.entries[place].text == "newer \(place)" }, "the entry holds \(two.entries[place].text ?? "nothing")")
        }
        #expect(log.lines == ["Reading what others have saved since the last look"])
    }

    @Test("Where the history can't be read, a save here is as it was before, and the log says why")
    func aHistoryThatCannotBeRead() async throws {
        struct Unreadable: Error {}
        let two = try TwoWriters(), log = Log(), others = OtherWriters(reading: { _, _ in throw Unreadable() }, saying: log.say)
        others.start(observing: two.screens)
        defer { others.stop() }
        two.entries[1].includeFootnotesOverride = true
        await TwoWriters.endOfPass()
        try two.elsewhere(.anotherContainer) { _, _, theirs in theirs[0].text = "newer 0" }
        try two.screens.save()
        let stored = try two.stored()
        #expect(stored[1].includeFootnotesOverride == true && stored[0].text == "newer 0")
        #expect(!log.lines.isEmpty && log.lines.allSatisfy { $0 == "Reading what others have saved lately" }, "\(log.lines)")
    }

    @Test("Numbering the rows changes only those that move")
    func numberingChangesWhatMoves() throws {
        let two = try TwoWriters([.document, .document, .document, .document])
        let rows = two.entries
        CollectionEntryOrdering.renumber(rows, in: two.collection)
        #expect(!two.screens.hasChanges, "an outline in its own order was written again")
        CollectionEntryOrdering.renumber([rows[0], rows[2], rows[1], rows[3]], in: two.collection)
        #expect(Set(two.screens.changedModelsArray.compactMap { ($0 as? CollectionEntry)?.documentId }) == ["d2", "d3"])
    }

    /// Keeps the main run loop from waiting: a source that has something for it again in each pass.
    private final class BusyLoop {
        /// The source.
        private var source: CFRunLoopSource?
        /// In how many passes it had something.
        private(set) var passes = 0

        /// Gives the loop something to do, over and over.
        func start() {
            var context = CFRunLoopSourceContext()
            context.info = Unmanaged.passUnretained(self).toOpaque()
            context.perform = { info in
                guard let info else { return }
                let busy = Unmanaged<BusyLoop>.fromOpaque(info).takeUnretainedValue()
                busy.passes += 1
                busy.signal()
            }
            source = CFRunLoopSourceCreate(nil, 0, &context)
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            signal()
        }

        /// Lets it wait again.
        func stop() {
            if let source { CFRunLoopSourceInvalidate(source) }
            source = nil
        }

        /// Says that there's something to do.
        private func signal() {
            guard let source else { return }
            CFRunLoopSourceSignal(source)
            CFRunLoopWakeUp(CFRunLoopGetMain())
        }
    }

    /// Reads the history as the app does, and counts.
    private final class Looks {
        /// How often it was read, and how many saves that gave in all.
        var times = 0, saves = 0

        func read(_ context: ModelContext, _ question: OtherWriters.Saves) throws -> [DefaultHistoryTransaction] {
            let found = try context.fetchHistory(question)
            times += 1
            saves += found.count
            return found
        }
    }

    /// Listens to what goes in the log.
    private final class Log {
        /// What was said to have failed, in order.
        var lines: [String] = []

        func say(_ error: any Error, _ what: StaticString) { lines.append(String(describing: what)) }
    }

    /// Counts what an observer was told.
    private final class Told: @unchecked Sendable {
        /// How often.
        var times = 0
    }
}

// MARK: - RichTextShownWordsTests

/// When an editor loads its words again (``RichTextShownWords``).
///
/// Version history:
///   1.0 — L212: initial implementation
@Suite("L212: an editor loads words that changed elsewhere, and never the reader's own")
@MainActor
struct RichTextShownWordsTests {

    private typealias Words = RichTextShownWords.Words

    /// Words with `bold` or no formatting.
    private static func words(_ text: String, bold: Bool = false) -> Words { Words(rich: Data([bold ? 1 : 0]), plain: text) }

    @Test("The words an editor opens with aren't loaded twice, and others are, once")
    func others() {
        let shown = RichTextShownWords()
        #expect(!shown.mustLoad(Self.words("older")))
        #expect(!shown.mustLoad(Self.words("older")))
        #expect(shown.mustLoad(Self.words("newer")))
        #expect(!shown.mustLoad(Self.words("newer")), "it would load the same words at each drawing")
        #expect(shown.mustLoad(Self.words("newer", bold: true)), "bold given elsewhere isn't shown")
    }

    @Test("What the reader types comes back as it was stored, and isn't loaded")
    func own() {
        let shown = RichTextShownWords()
        #expect(!shown.mustLoad(Self.words("")))
        // A space alone, which a caller stores as no words at all.
        shown.reported(Self.words(" "))
        #expect(!shown.mustLoad(Words(rich: nil, plain: "")))
        // A plain-text field, which stores no formatting and trims what it stores.
        shown.reported(Self.words("Vienna "))
        #expect(!shown.mustLoad(Words(rich: nil, plain: "Vienna")))
        shown.reported(Self.words("Vienna, June"))
        #expect(!shown.mustLoad(Self.words("Vienna, June")))
        #expect(shown.mustLoad(Self.words("Geneva")))
    }

    @Test("A text view that takes the place of one with the keyboard takes the keyboard, and no other does")
    func theKeyboard() {
        let shown = RichTextShownWords()
        _ = shown.mustLoad(Self.words("older"))
        _ = shown.mustLoad(Self.words("newer"))
        #expect(!shown.keepsKeyboard)
        shown.opened(true)
        #expect(shown.mustLoad(Self.words("newer still")) && shown.keepsKeyboard)
        // The one replaced gives the keyboard up, and the new one takes it.
        shown.opened(false)
        #expect(!shown.keepsKeyboard)
        shown.opened(true)
        shown.opened(false)
        #expect(shown.mustLoad(Self.words("newest")) && !shown.keepsKeyboard)
    }
}

#if os(iOS)
// MARK: - HostedScreen

/// One of the app's own screens, in a window of the test host's scene, over a store that another writer can reach.
@MainActor
private final class HostedScreen {
    /// The store, and the other writer.
    let two: TwoWriters
    /// The window.
    private let window: UIWindow

    /// Shows what `screen` makes of `two`, and looks after its context as the app does.
    init(over two: TwoWriters, _ screen: some View) throws {
        self.two = two
        OtherWriters.shared.start(observing: two.screens)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "The test host has no window scene to host the screen in")
        window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: screen.environment(AppState()).modelContainer(two.container))
        window.isHidden = false
        window.layoutIfNeeded()
    }

    /// The text view that holds a note's words.
    var note: UITextView? {
        Self.all(UITextView.self, in: window).first { $0.isEditable && ($0.text ?? "").contains(where: \.isLetter) }
    }

    /// The texts of the fields on the screen.
    var fields: [String] { Self.all(UITextField.self, in: window).compactMap(\.text) }

    /// Waits until the note's text view shows `text`.
    func shows(_ text: String) async -> Bool { await TwoWriters.settle { self.note?.text == text } }

    /// Types `text` at the end of the note, as the keyboard does. Returns whether the note took the keyboard.
    func type(_ text: String) -> Bool {
        guard let note, note.isFirstResponder || note.becomeFirstResponder() else { return false }
        note.selectedRange = NSRange(location: (note.text as NSString).length, length: 0)
        note.insertText(text)
        return true
    }

    /// Puts the keyboard away.
    func leave() { window.endEditing(true) }

    /// Takes the window down.
    func close() {
        window.endEditing(true)
        window.isHidden = true
        window.rootViewController = nil
        OtherWriters.shared.stop()
    }

    /// Every view of `type` under `view` that's drawn. A list keeps the cell of a row that has gone, hidden, for a row to come.
    private static func all<Found: UIView>(_ type: Found.Type, in view: UIView) -> [Found] {
        guard !view.isHidden, view.alpha > 0 else { return [] }
        return ((view as? Found).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) }
    }
}

// MARK: - AnOpenFormTests

/// A note's editor and a project's form stand open while another device changes what they were opened on.
///
/// Version history:
///   1.0 — L212: initial implementation
@Suite("L212: a form that stands open follows what another device changes, where nobody has changed it here", .serialized)
@MainActor
struct AnOpenFormTests {

    @Test("An open note shows the words that another device gave it, and a letter typed then joins them")
    func aNote() async throws {
        let two = try TwoWriters([]), note = ResearchNote(documentId: "d1", volumeId: "frus1961-63v06", bodyText: "older")
        two.screens.insert(note)
        try two.screens.save()
        let host = try HostedScreen(over: two, ResearchNoteEditorView(documentId: "d1", volumeId: "frus1961-63v06",
                                                                      activeProjectId: nil, noteToEdit: note))
        defer { host.close() }
        try #require(await host.shows("older"), "the editor opened without its words")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<ResearchNote>()).first).bodyText = "newer"
        }
        #expect(await host.shows("newer"), "the editor shows \(host.note?.text ?? "nothing")")
        try #require(host.type("!"), "the editor took no focus")
        #expect(await host.shows("newer!"))
    }

    @Test("An open project's form shows the name that another device gave it")
    func aProject() async throws {
        let two = try TwoWriters([]), project = Project(name: "Berlin", researchQuestion: "Why in August?")
        two.screens.insert(project)
        try two.screens.save()
        let host = try HostedScreen(over: two, ProjectEditorView(projectToEdit: project))
        defer { host.close() }
        try #require(await TwoWriters.settle { host.fields.contains("Berlin") }, "the form opened without its name: \(host.fields)")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<Project>()).first).name = "Berlin and Vienna"
        }
        #expect(await TwoWriters.settle { host.fields.contains("Berlin and Vienna") }, "the form's fields hold \(host.fields)")
    }

    @Test("An open summary prompt and an open scope show the names that another device gave them")
    func aPromptAndAScope() async throws {
        let two = try TwoWriters([]), prompt = SummarizationPrompt(name: "Trade", promptText: "Name the topic.")
        let scope = CustomVolumeScope(name: "Berlin", volumeIds: ["frus1961-63v14"])
        two.screens.insert(prompt)
        two.screens.insert(scope)
        try two.screens.save()
        var host = try HostedScreen(over: two, PromptEditorView(promptToEdit: prompt))
        #expect(await TwoWriters.settle { host.fields.contains("Trade") }, "the form opened without its name: \(host.fields)")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<SummarizationPrompt>()).first).name = "Trade and aid"
        }
        #expect(await TwoWriters.settle { host.fields.contains("Trade and aid") }, "the prompt's fields hold \(host.fields)")
        host.close()

        host = try HostedScreen(over: two, CustomScopeEditorView(scope: scope, isDraft: false))
        defer { host.close() }
        #expect(await TwoWriters.settle { host.fields.contains("Berlin") }, "the form opened without its name: \(host.fields)")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<CustomVolumeScope>()).first).name = "Berlin and Vienna"
        }
        #expect(await TwoWriters.settle { host.fields.contains("Berlin and Vienna") }, "the scope's fields hold \(host.fields)")
    }

    @Test("An open visit and an open tag show the names that another device gave them")
    func aVisitAndATag() async throws {
        let two = try TwoWriters([]), plan = ArchiveVisitPlan(name: "Berlin blockade"), tag = UserTag(name: "Airlift")
        two.screens.insert(plan)
        two.screens.insert(tag)
        try two.screens.save()
        var host = try HostedScreen(over: two, NavigationStack { ArchiveVisitEditorView(plan: plan) })
        #expect(await TwoWriters.settle { host.fields.contains("Berlin blockade") }, "the visit opened without its name: \(host.fields)")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<ArchiveVisitPlan>()).first).name = "Berlin, 1948"
        }
        #expect(await TwoWriters.settle { host.fields.contains("Berlin, 1948") }, "the visit's fields hold \(host.fields)")
        host.close()

        host = try HostedScreen(over: two, TagEditorView(tag: tag))
        defer { host.close() }
        #expect(await TwoWriters.settle { host.fields.contains("Airlift") }, "the form opened without its name: \(host.fields)")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<UserTag>()).first).name = "Berlin airlift"
        }
        #expect(await TwoWriters.settle { host.fields.contains("Berlin airlift") }, "the tag's fields hold \(host.fields)")
    }

    @Test("Project Home shows the question that another device gave the project, and a letter typed then joins it")
    func aProjectsPage() async throws {
        let two = try TwoWriters([]), project = Project(name: "Berlin", researchQuestion: "Why in August?")
        two.screens.insert(project)
        try two.screens.save()
        let host = try HostedScreen(over: two, ProjectHomeView(projectId: project.id))
        defer { host.close() }
        try #require(await host.shows("Why in August?"), "the page opened without its question: \(host.note?.text ?? "nothing")")
        try two.elsewhere(.anotherContainer) { context, _, _ in
            try #require(try context.fetch(FetchDescriptor<Project>()).first).researchQuestion = "Why then"
        }
        #expect(await host.shows("Why then"), "the page shows \(host.note?.text ?? "nothing")")
        try #require(host.type("?"), "the question took no focus")
        #expect(await TwoWriters.settle { project.researchQuestion == "Why then?" }, "the project has \(project.researchQuestion ?? "none")")
    }
}

// MARK: - AnOpenCollectionTests

/// The app's own editor stands open while another device changes the collection.
///
/// The Mac's window has the same row for a note (``CollectionProseRow``) and the same field for a heading, and no test target
/// runs there, so the hidden copy's walk is its check.
///
/// Version history:
///   1.0 — L212: initial implementation
@Suite("L212: a collection that stands open shows what another device changes, and keeps it", .serialized)
@MainActor
struct AnOpenCollectionTests {

    /// The editor over a collection of a heading, a note and a document.
    private static func editor() throws -> HostedScreen {
        let two = try TwoWriters([.heading, .prose, .document])
        return try HostedScreen(over: two, CollectionEditorView(collection: two.collection))
    }

    @Test("A heading and a note that another device changed are on the screen, and a letter typed there is added to the new note")
    func showsAndKeeps() async throws {
        let host = try Self.editor()
        defer { host.close() }
        try #require(await host.shows("older 1"), "the editor opened without its note")
        try host.two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[0].text = "After Vienna"
            theirs[1].text = "newer"
            theirs[1].richText = TwoWriters.rtf("newer")
        }
        #expect(await host.shows("newer"), "the note shows \(host.note?.text ?? "nothing")")
        #expect(await TwoWriters.settle { host.fields.contains("After Vienna") }, "the fields hold \(host.fields)")

        try #require(host.type("!"), "the note took no focus")
        #expect(await TwoWriters.settle { host.two.entries[1].text == "newer!" }, "the entry holds \(host.two.entries[1].text ?? "nothing")")
        try host.two.screens.save()
        #expect(try host.two.stored()[1].text == "newer!")
        #expect(try host.two.stored()[0].text == "After Vienna")
    }

    @Test("Words typed in the note and not yet saved stay, with the keyboard, and are saved last")
    func typedWordsAreSavedLast() async throws {
        let host = try Self.editor()
        defer { host.close() }
        try #require(await host.shows("older 1"), "the editor opened without its note")
        try #require(host.type(", typed"), "the note took no focus")
        await TwoWriters.endOfPass()
        try host.two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[0].text = "After Vienna"
            theirs[1].text = "newer"
            theirs[1].richText = TwoWriters.rtf("newer")
        }
        #expect(await TwoWriters.settle { host.two.entries[0].text == "After Vienna" }, "nothing came in")
        #expect(host.two.entries[1].text == "older 1, typed", "the entry holds \(host.two.entries[1].text ?? "nothing")")
        #expect(host.note?.text == "older 1, typed" && host.note?.isFirstResponder == true, "the block lost its words or the keyboard")
        try #require(host.type("."))
        try host.two.screens.save()
        #expect(try host.two.stored()[1].text == "older 1, typed.")

        // Once the reader has left the block, what comes in is shown.
        host.leave()
        try host.two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer still"
            theirs[1].richText = TwoWriters.rtf("newer still")
        }
        #expect(await host.shows("newer still"), "the note shows \(host.note?.text ?? "nothing")")
        #expect(host.note?.isFirstResponder == false, "a note that another device changed took the keyboard")
    }

    @Test("A note left open, with nothing in it to save, shows what came in and keeps the keyboard", arguments: [true, false])
    func anOpenedNoteKeepsTheKeyboard(typedAndSaved: Bool) async throws {
        let host = try Self.editor()
        defer { host.close() }
        try #require(await host.shows("older 1"), "the editor opened without its note")
        try #require(typedAndSaved ? host.type("!") : host.note?.becomeFirstResponder() == true, "the note took no focus")
        try host.two.screens.save()
        try host.two.elsewhere(.anotherContainer) { _, _, theirs in
            theirs[1].text = "newer"
            theirs[1].richText = TwoWriters.rtf("newer")
        }
        #expect(await host.shows("newer"), "the note shows \(host.note?.text ?? "nothing")")
        #expect(await TwoWriters.settle { host.note?.isFirstResponder == true }, "the reader has to tap the note again")
    }

    @Test("A row that another device adds comes on the screen, and one it deletes goes, with something unsaved beside them or not",
          arguments: [false, true])
    func rowsComeAndGo(besideAChange: Bool) async throws {
        let host = try Self.editor()
        defer { host.close() }
        try #require(await host.shows("older 1"), "the editor opened without its note")
        if besideAChange { host.two.collection.numbersDocuments = true }
        try host.two.elsewhere(.anotherContainer) { context, collection, theirs in
            let added = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 0)
            added.entryKind = .heading
            added.text = "Geneva"
            context.insert(added)
            added.collection = collection
            context.delete(theirs[0])
        }
        #expect(await TwoWriters.settle { host.fields.contains("Geneva") && !host.fields.contains("older 0") },
                "the fields hold \(host.fields)")
        #expect(host.two.screens.hasChanges == besideAChange, "the row waited for a save")
    }

    /// A row reads its entry by its place in the outline, and once the last entry has gone that place is past the outline's end.
    /// Where the reader had deleted it, the app ended (row L200, which has each row fall back on the entry it was drawn for). An
    /// entry that another device deletes leaves the outline too, and the list hasn't asked for it.
    @Test("The last row goes when another device deletes it, then the note that's being typed in, then the only row left, and the app stays open")
    func theLastRowsGo() async throws {
        let host = try Self.editor()
        defer { host.close() }
        try #require(await host.shows("older 1"), "the editor opened without its note")
        for left in [2, 1, 0] {
            if left == 1 {
                try #require(host.type(", typed"), "the note took no focus")
                await TwoWriters.endOfPass()
            }
            try host.two.elsewhere(.anotherContainer) { context, _, theirs in context.delete(theirs[left]) }
            #expect(await TwoWriters.settle {
                host.two.collection.documentEntries?.count == left && (host.note == nil) == (left < 2)
                    && host.fields.contains("older 0") == (left > 0)
            }, "with \(left) left the fields hold \(host.fields), and the note \(host.note?.text ?? "is gone")")
        }
        // The words typed in a note that's gone are stored nowhere, and bring no row back.
        try host.two.screens.save()
        #expect(try host.two.rowsLeft() == 1, "more than the collection is left")
    }
}
#endif
