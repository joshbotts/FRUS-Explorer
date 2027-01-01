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

// MARK: - TellsObservers

/// What `@Model` writes into every stored model, named so that ``OtherWriters`` can use it on any of them.
///
/// A fetch puts another writer's values into a model that a context holds already, and tells nobody (measured on macOS 27.3,
/// L212): a view that has read the old value goes on showing it. A mutation with nothing in it tells whoever watches the
/// property, and changes nothing that would have to be saved.
///
/// Version history:
///   1.0 — L212: initial implementation
protocol TellsObservers: PersistentModel {
    /// Runs `mutation`, telling whoever watches the property at `keyPath`.
    func withMutation<Member, MutationResult>(keyPath: KeyPath<Self, Member>,
                                              _ mutation: () throws -> MutationResult) rethrows -> MutationResult
    /// The properties that are one thing to the reader, and so are taken from another writer together or not at all: a note's
    /// words with their formatting, and the same words without it.
    static var together: [Set<PartialKeyPath<Self>>] { get }
}

extension TellsObservers {
    /// Each property by itself.
    static var together: [Set<PartialKeyPath<Self>>] { [] }
}

// Every kind that the app stores (`ModelContainer.frusModelTypes`), as `OtherWritersTests` holds.

extension AnnotationReview: TellsObservers {
    static var together: [Set<PartialKeyPath<AnnotationReview>>] { [[\.contentHash, \.changeKind, \.reviewedAt]] }
}
extension ArchiveVisitPlan: TellsObservers {}
extension ArchiveVisitDocument: TellsObservers {}
extension ArchiveVisitTarget: TellsObservers {}
extension Collection: TellsObservers {
    static var together: [Set<PartialKeyPath<Collection>>] { [[\.introductionText, \.introductionRichText]] }
}
extension CollectionEntry: TellsObservers {
    // A note's words, or an excerpt's with where they stand.
    static var together: [Set<PartialKeyPath<CollectionEntry>>] {
        [[\.text, \.richText, \.excerptStart, \.excerptEnd, \.excerptRenderingVersion]]
    }
}
extension CollectionTemplate: TellsObservers {
    static var together: [Set<PartialKeyPath<CollectionTemplate>>] {
        [[\.opening, \.bodyDepth, \.includeFootnotes, \.includeSourceNote, \.includeNotes, \.applyHighlights, \.includeHeadnotes]]
    }
}
extension CustomVolumeScope: TellsObservers {}
extension DocumentClassificationOverride: TellsObservers {
    static var together: [Set<PartialKeyPath<DocumentClassificationOverride>>] { [[\.isEditorialNote, \.parsedIsEditorialNote]] }
}
extension DocumentHighlight: TellsObservers {
    // The words, and where they stand in the text of one version of the volume.
    static var together: [Set<PartialKeyPath<DocumentHighlight>>] {
        [[\.startOffset, \.endOffset, \.selectedText, \.renderingVersion]]
    }
}
extension DocumentTagAssignment: TellsObservers {}
extension ExportHistoryEntry: TellsObservers {}
extension GeneratedSummary: TellsObservers {
    // A summary's words, with who wrote them and what they were made from.
    static var together: [Set<PartialKeyPath<GeneratedSummary>>] {
        [[\.responseText, \.responseFormat, \.wasChunked, \.authorship, \.writerName, \.sourceContentHash]]
    }
}
extension PersonClusterOverride: TellsObservers {}
extension Project: TellsObservers {
    static var together: [Set<PartialKeyPath<Project>>] { [[\.defaultDateRangeStart, \.defaultDateRangeEnd]] }
}
extension ProjectLeadEntry: TellsObservers {}
extension ReadingHistoryEntry: TellsObservers {}
extension ResearchNote: TellsObservers {
    static var together: [Set<PartialKeyPath<ResearchNote>>] { [[\.bodyText, \.richText]] }
}
extension SavedSearch: TellsObservers {
    // What is searched for, which an older version of the app reads from the columns and this one from the data.
    static var together: [Set<PartialKeyPath<SavedSearch>>] {
        [[\.queryText, \.phraseText, \.prefixWildcard, \.booleanModeRaw, \.excludedTermsCSV, \.scopeFlags, \.dateRangeStart,
          \.dateRangeEnd, \.subjectTagIdsCSV, \.documentTypeFilterRaw, \.personRef, \.sortOrder, \.parametersData]]
    }
}
extension SearchHistoryEntry: TellsObservers {}
extension SummarizationPrompt: TellsObservers {
    static var together: [Set<PartialKeyPath<SummarizationPrompt>>] { [[\.promptText, \.responseFormat, \.schema]] }
}
extension SyncedPreferences: TellsObservers {}
extension UserTag: TellsObservers {}
extension WorkingCorpus: TellsObservers {
    // The documents, and how they were captured.
    static var together: [Set<PartialKeyPath<WorkingCorpus>>] {
        [[\.documentKeys, \.capturedAt, \.sourceQuery, \.sourceDescription, \.indexedVolumeCountAtCapture, \.wasTruncatedAtCapture,
          \.totalMatchCountAtCapture]]
    }
}

// MARK: - OtherWriters

/// Brings what other writers save into the models the screens hold, so that a screen shows it and no save here undoes it
/// (L212; L192's finding 11).
///
/// ## The defect
/// **A save writes every property of a model that changed, and not only the ones that did.** SwiftData's context keeps the
/// whole model as it last read it. Another device writes a note; here the reader turns on that document's footnotes; the save
/// puts the old note back over the new one. Moving a row did it to every row of the outline, since each was numbered again.
/// Nothing on the screen said so, because a context isn't told of what others save: only what a view's own `@Query` fetches is
/// read again, and a collection's entries are reached through the collection. Measured on macOS 27.3, with the other writer a
/// second context and then a second container over the same file, as iCloud's import is.
///
/// ## What it does
/// It reads the store's history for what others changed since it last looked: just before each save of the screens' context, and
/// after any other save as the main run loop's next pass begins, before whatever the reader does in it. Then, for each model that
/// the context holds:
/// - **with nothing unsaved,** the model is fetched again, and whoever watches the properties that changed is told;
/// - **with something unsaved,** each property that the other writer changed is copied in, unless the reader has changed it here
///   too.
///
/// **What the reader has typed or chosen and not saved stays.** Theirs is then the later save, as it would be in iCloud. SwiftData
/// doesn't say which properties of a model changed here. So after each pass of the main run loop, what the store has of every model
/// that the pass was the first to change is read into a context of its own, where a copy keeps its values whatever the store takes
/// later (measured). What differs from that copy was changed here. No screen has to say what its controls change, and a field that
/// a later screen adds is covered.
///
/// Where another's save lands in the very pass that first changes a model here, before there's a copy, nothing says which of its
/// properties were changed. So all of them stay as they are here, and the save here puts the others back, as every save did before
/// this. Words that the reader has typed are never given up for it.
///
/// **A row added or deleted elsewhere comes in too,** by the collection it belongs to: the history says that the collection's list
/// of entries changed. With something unsaved in the collection, the row is put into the list here, or taken out of it. A save under
/// iOS 26.3, 26.4, 26.5 or 27.0 would otherwise put the whole list back as it was last read here, and the row that another device
/// added would be in no collection, on every device (measured). Under iOS 27.2 and macOS 27.3 a list is written only where it changed
/// here. Apple's release notes don't say so, and no other version was at hand.
///
/// A row that another writer *moves* to another collection is put into that one's list and left in this one's. To take it out here
/// would clear the row's own end, and it would be in neither (measured on them all). So with something unsaved in the row or in
/// the collection it leaves, in that same moment, the save here can move it back. Only the pass that merges duplicate collections
/// moves a row.
///
/// It writes nothing in answer to another's save, so two devices left open can't answer each other forever.
///
/// ## Who the other writers are
/// iCloud, whose import writes to the store by a way of its own, and the app itself: an import of a research file, a summary and
/// the passes over tags each save from a context of their own.
///
/// ## What an erase meets
/// Nothing here makes a row. What's erased here or elsewhere stays erased, with a row of it still changed on the screen (measured).
///
/// ## Where the history can't be read
/// The app saves as it did before, and the log says so. Where it has been cut short since the last look, that look's place in it is
/// gone, and the next goes by date.
///
/// ## What it costs
/// A look with nothing new takes a tenth of a millisecond, however much the app itself has saved since the last, and a save of the
/// app's pays for two or three. One of an import's saves, of 400 rows, takes 0.7 ms, or 7 where the screens hold all 400; 20,000 rows
/// that they hold take a third of a second. Rows added to a collection with something unsaved take 30 ms where it has a thousand, and
/// most of a second where it has 20,000. The pass that first changes a model takes 0.3 ms more, and one that changes a thousand 16 ms.
/// Every other pass asks whether anything more has changed: nothing to speak of with a few models unsaved, and half a millisecond, two
/// or three times a pass, while a thousand are (an M5 MacBook Air, L212).
///
/// Version history:
///   1.0 — L212: initial implementation
@MainActor
final class OtherWriters {

    /// The app's own, over the context of its screens.
    static let shared = OtherWriters()

    /// Names the screens' own saves in the store's history, so that they aren't taken for another's.
    static let author = "FRUS Explorer's screens"

    /// The kinds of model it looks after: all that the app stores.
    static let models: [any TellsObservers.Type] = [
        AnnotationReview.self, ArchiveVisitPlan.self, ArchiveVisitDocument.self, ArchiveVisitTarget.self, Collection.self,
        CollectionEntry.self, CollectionTemplate.self, CustomVolumeScope.self, DocumentClassificationOverride.self,
        DocumentHighlight.self, DocumentTagAssignment.self, ExportHistoryEntry.self, GeneratedSummary.self,
        PersonClusterOverride.self, Project.self, ProjectLeadEntry.self, ReadingHistoryEntry.self, ResearchNote.self,
        SavedSearch.self, SearchHistoryEntry.self, SummarizationPrompt.self, SyncedPreferences.self, UserTag.self,
        WorkingCorpus.self,
    ]

    /// A question to the store's history.
    typealias Saves = HistoryDescriptor<DefaultHistoryTransaction>

    /// How much further back a look by date goes than the last one. A save is dated when it starts and can be read when it ends, so
    /// a long one may be dated before a look that couldn't see it.
    private static let longestSave: TimeInterval = 10

    /// Reads the history.
    private let read: (ModelContext, Saves) throws -> [DefaultHistoryTransaction]
    /// Says in the log what couldn't be read.
    private let say: (any Error, StaticString) -> Void

    /// The screens' context, while it looks after one.
    private var context: ModelContext?
    /// The notifications it follows.
    private var observers: [NSObjectProtocol] = []
    /// The last of others' saves it has read, or `nil` before the first.
    private var token: DefaultHistoryToken?
    /// When the last look was, for one that can't go by ``token``.
    private var since = Date.now
    /// Whether the store has taken a save since the last pass of the main run loop. The saver says so, on a thread of its own.
    private let heard = OSAllocatedUnfairLock(initialState: false)
    /// What the store had of each model with something unsaved here, read when it was first changed, and again as another's change
    /// to it came in.
    private var stored: [PersistentIdentifier: any PersistentModel] = [:]
    /// The models whose copies have been asked for since the last save, whether or not the store still had them.
    private var noted: Set<PersistentIdentifier> = []
    /// Calls ``betweenPasses()``.
    private var passes: CFRunLoopObserver?
    /// Whether it's reading now. A fetch of its own must not start it again.
    private var isTakingIn = false

    /// The rows that one look finds in others' saves.
    private struct Rows {
        /// All of them.
        var saved: Set<PersistentIdentifier> = []
        /// Those that were deleted.
        var deleted: Set<PersistentIdentifier> = []
    }

    /// Creates one that looks after nothing yet. The app has ``shared``. A test makes its own, and can give it a `read` that counts
    /// or fails, and a `say` that listens.
    init(reading read: @escaping (ModelContext, Saves) throws -> [DefaultHistoryTransaction] = { try $0.fetchHistory($1) },
         saying say: @escaping (any Error, StaticString) -> Void = { FailureWords.note($0, $1) }) {
        self.read = read
        self.say = say
    }

    /// Starts looking after `context`: once, at launch, for the screens' own.
    ///
    /// - Parameters:
    ///   - context: The context. Its saves are named from here on.
    ///   - since: How far back the first look goes: far enough for what was saved while the app was starting.
    func start(observing context: ModelContext, since: Date = .now.addingTimeInterval(-300)) {
        stop()
        context.author = Self.author
        self.context = context
        self.since = since
        let center = NotificationCenter.default
        let hear: @Sendable (Notification) -> Void = { [heard] _ in
            heard.withLock { $0 = true }
            CFRunLoopWakeUp(CFRunLoopGetMain())
        }
        observers = [
            center.addObserver(forName: ModelContext.willSave, object: context, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.takeIn() }
            },
            center.addObserver(forName: ModelContext.didSave, object: context, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.saved() }
            },
            // Core Data tells of every save in the app, whoever makes it, on the saver's own thread and before the save returns. The
            // history has the save by then, and says whose it was.
            center.addObserver(forName: NSManagedObjectContext.didSaveObjectIDsNotification, object: nil, queue: nil, using: hear),
            // The store tells of it too, from another thread and at no set time: under iOS 26.5 on a busy Mac, after the next pass had
            // begun. It alone tells of what's written past any context. Which of the two tells of an iCloud import hasn't been seen.
            center.addObserver(forName: .NSPersistentStoreRemoteChange, object: nil, queue: nil, using: hear),
        ]
        // Every pass begins with the first of these. A pass waits only where it found nothing to do, so the loop can go on for long
        // without a wait, as it does while a web page loads, and what was typed then went unnoted when this asked for the waits alone.
        // Before a wait this comes last, after SwiftUI has drawn, since what a view does as it's drawn can change a model too.
        let between: CFRunLoopActivity = [.beforeTimers, .beforeWaiting, .afterWaiting]
        passes = CFRunLoopObserverCreateWithHandler(nil, between.rawValue, true, .max) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.betweenPasses() }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), passes, .commonModes)
    }

    /// Stops. A test calls it, so that its context is let go.
    func stop() {
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers = []
        if let passes { CFRunLoopObserverInvalidate(passes) }
        passes = nil
        heard.withLock { $0 = false }
        context = nil
        token = nil
        stored = [:]
        noted = []
    }

    /// After a save of the screens' context: nothing the reader has changed is unsaved now.
    private func saved() {
        stored = [:]
        noted = []
    }

    /// After one pass of the main run loop and before the next: notes what the reader changed in the one, and takes in what others have
    /// saved before the reader changes anything in the other.
    private func betweenPasses() {
        noteChanges()
        let isNew = heard.withLock { heard in
            defer { heard = false }
            return heard
        }
        if isNew { takeIn() }
    }

    /// Reads what the store has of each model that the last pass was the first to change.
    private func noteChanges() {
        guard let context, context.hasChanges else { return }
        let changed = context.changedModelsArray.filter { !noted.contains($0.persistentModelID) }
        guard !changed.isEmpty else { return }
        noted.formUnion(changed.map(\.persistentModelID))
        let reader = Self.reader(of: context)
        let ids = Dictionary(grouping: changed.map(\.persistentModelID), by: \.entityName)
        for model in Self.models { if let ids = ids[Schema.entityName(for: model)] { keepCopies(of: model, ids, reader: reader) } }
    }

    /// Keeps the store's copy of each model of one kind among `ids`.
    private func keepCopies<Model: TellsObservers>(of type: Model.Type, _ ids: [PersistentIdentifier], reader: ModelContext) {
        for copy in fetched(type, Set(ids), in: reader) { stored[copy.persistentModelID] = copy }
    }

    /// The models of one kind among `ids` as the store has them, read into `context`.
    private func fetched<Model: PersistentModel>(_ type: Model.Type, _ ids: Set<PersistentIdentifier>,
                                                 in context: ModelContext) -> [Model] {
        do {
            return try context.fetch(FetchDescriptor<Model>(predicate: #Predicate { ids.contains($0.persistentModelID) }))
        } catch {
            say(error, "Reading what another device changed")
            return []
        }
    }

    /// A context of its own over the store that `context` is of.
    private static func reader(of context: ModelContext) -> ModelContext {
        let reader = ModelContext(context.container)
        reader.autosaveEnabled = false
        return reader
    }

    /// Takes in what others have saved since the last look.
    func takeIn() {
        guard let context, !isTakingIn else { return }
        isTakingIn = true
        defer { isTakingIn = false }
        let reader = Self.reader(of: context)
        let now = Date.now
        let others = othersSaves(reader)
        since = now
        guard let last = others.last else { return }
        token = last.token
        // Sorted once by kind: an import's save has hundreds of changes, and there are two dozen kinds.
        var updates: [String: [any HistoryUpdate]] = [:], rows = Rows()
        for change in others.lazy.flatMap(\.changes) {
            let id = change.changedPersistentIdentifier
            rows.saved.insert(id)
            switch change {
            case .update(let update): updates[id.entityName, default: []].append(update)
            case .delete: rows.deleted.insert(id)
            default: break
            }
        }
        for model in Self.models {
            if let updates = updates[Schema.entityName(for: model)] { take(model, updates, among: rows, reader: reader) }
        }
    }

    /// What others have saved since the last look, in the order they saved it. The screens' own saves aren't read: after one of
    /// 20,000 rows that took 45 ms. By date until the first of others' saves, and where the store has cut its history short since
    /// the last look and no longer has the save that look ended on.
    private func othersSaves(_ reader: ModelContext) -> [DefaultHistoryTransaction] {
        // A save that nobody signed is another's too: the store leaves those out of what "isn't ours" unless they're asked for.
        let ours: String? = Self.author
        if let token {
            do {
                return try read(reader, Saves(predicate: #Predicate { $0.token > token && ($0.author == nil || $0.author != ours) }))
            } catch {
                self.token = nil
                say(error, "Reading what others have saved since the last look")
            }
        }
        let start = since.addingTimeInterval(-Self.longestSave)
        do {
            return try read(reader, Saves(predicate: #Predicate { $0.timestamp > start && ($0.author == nil || $0.author != ours) }))
        } catch {
            say(error, "Reading what others have saved lately")
            return []
        }
    }

    /// Takes in what `updates` changed in the models of one kind that the context holds. `rows` are all that this look found.
    private func take<Model: TellsObservers>(_ type: Model.Type, _ updates: [any HistoryUpdate], among rows: Rows,
                                             reader: ModelContext) {
        guard let context else { return }
        var changed: [PersistentIdentifier: Set<PartialKeyPath<Model>>] = [:]
        for update in updates.lazy.compactMap({ $0 as? DefaultHistoryUpdate<Model> }) {
            changed[update.changedPersistentIdentifier, default: []].formUnion(update.updatedAttributes)
        }
        var unchangedHere: Set<PersistentIdentifier> = []
        for (id, fields) in changed {
            guard let held: Model = context.registeredModel(for: id), !held.isDeleted else { continue }
            if held.hasChanges {
                merge(fields, into: held, among: rows, reader: reader)
            } else {
                unchangedHere.insert(id)
                // A copy from before a change that was taken back and never saved.
                stored[id] = nil
                noted.remove(id)
            }
        }
        guard !unchangedHere.isEmpty else { return }
        // A model that has been erased since isn't among them, and nobody is told to read it again.
        for held in fetched(type, unchangedHere, in: context) {
            for field in changed[held.persistentModelID] ?? [] { tellObservers(of: field, in: held) }
        }
    }

    /// Copies `fields`, as another writer left them, into `held`, which has something unsaved. What the reader has changed here stays.
    private func merge<Model: TellsObservers>(_ fields: Set<PartialKeyPath<Model>>, into held: Model, among rows: Rows,
                                              reader: ModelContext) {
        let id = held.persistentModelID
        guard let theirs = fetched(Model.self, [id], in: reader).first else { return }
        for field in fields.subtracting(changedHere(among: fields, of: held)) { copy(field, from: theirs, to: held, among: rows) }
        stored[id] = theirs
        // The two together are later than either, and an import keeps whichever copy has the later date.
        (held as? any LastModifiedStamping)?.lastModified = .now
    }

    /// Those of `fields` that the reader has changed in `held` since the last save, with what goes together with them. Where `held`
    /// was first changed in this very pass there's no copy yet to tell them by, and it's all of them.
    private func changedHere<Model: TellsObservers>(among fields: Set<PartialKeyPath<Model>>,
                                                    of held: Model) -> Set<PartialKeyPath<Model>> {
        let before = stored[held.persistentModelID] as? Model
        /// Whether `held` and the store's copy have different values. A relation isn't compared: a list is followed row by row.
        func differs(_ field: PartialKeyPath<Model>) -> Bool {
            guard Swift.type(of: field).valueType is any Encodable.Type else { return false }
            guard let before else { return true }
            guard let ours = held[keyPath: field] as? any Equatable else { return false }
            return !ours.isSame(as: before[keyPath: field])
        }
        return Model.together.filter { $0.contains(where: differs) }.reduce(into: fields.filter(differs)) { $0.formUnion($1) }
    }

    /// Copies one property. A list of rows is brought up to theirs, row by row, since a model of another context can't be put into
    /// this one. A row's own end of the relation is left as it is.
    private func copy<Model: TellsObservers>(_ field: PartialKeyPath<Model>, from theirs: Model, to held: Model, among rows: Rows) {
        /// Puts in the rows that others have added to the list or moved into it, and takes out those they've deleted.
        func follow<Relation: RowList>(_ type: Relation.Type) {
            guard let context, let list = field as? ReferenceWritableKeyPath<Model, Relation> else { return }
            let here = held[keyPath: list].rows
            let staying = here.filter { !rows.deleted.contains($0.persistentModelID) }
            let new = Set(theirs[keyPath: list].rows.map(\.persistentModelID)).intersection(rows.saved)
                .subtracting(here.map(\.persistentModelID))
            // A row that the reader has deleted here isn't among what's fetched, and so doesn't come back.
            let coming = new.isEmpty ? [] : fetched(Relation.Row.self, new, in: context)
            if !coming.isEmpty || staying.count < here.count { held[keyPath: list] = Relation(rows: staying + coming) }
        }
        func copy<Value>(_ type: Value.Type) {
            if let list = type as? any RowList.Type {
                follow(list)
            } else if type is any Encodable.Type, let writable = field as? ReferenceWritableKeyPath<Model, Value> {
                held[keyPath: writable] = theirs[keyPath: writable]
            }
        }
        _openExistential(Swift.type(of: field).valueType, do: copy)
    }

    /// Tells whoever watches `field` of `held` that it has changed.
    private func tellObservers<Model: TellsObservers>(of field: PartialKeyPath<Model>, in held: Model) {
        func tell<Value>(_ type: Value.Type) {
            guard let readable = field as? KeyPath<Model, Value> else { return }
            held.withMutation(keyPath: readable) {}
        }
        _openExistential(Swift.type(of: field).valueType, do: tell)
    }
}

/// The rows that belong to a model, as it stores them: an optional array, since iCloud asks that a relation be optional.
private protocol RowList {
    associatedtype Row: PersistentModel
    /// The rows, or none where there's no list.
    var rows: [Row] { get }
    /// A list of `rows`.
    init(rows: [Row])
}

extension Optional: RowList where Wrapped: RangeReplaceableCollection, Wrapped.Element: PersistentModel {
    fileprivate var rows: [Wrapped.Element] { if let self { Array(self) } else { [] } }
    fileprivate init(rows: [Wrapped.Element]) { self = Wrapped(rows) }
}

private extension Equatable {
    /// Whether `other` is of this type and equal.
    func isSame(as other: Any) -> Bool { (other as? Self).map { $0 == self } ?? false }
}
