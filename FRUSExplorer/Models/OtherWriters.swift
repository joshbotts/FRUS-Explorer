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
}

extension Collection: TellsObservers {}
extension CollectionEntry: TellsObservers {}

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
/// It reads the store's history for what others changed since it last looked: just before each save of the screens' context, and a
/// moment after any other save. Then, for each model that the context holds:
/// - **with nothing unsaved,** the model is fetched again, and whoever watches the properties that changed is told;
/// - **with something unsaved,** each property that the other writer changed is copied in, and the rest is left as it is here.
///
/// **Words the reader has typed and not saved stay** (``typed(_:in:)``). Theirs is then the later save, as it would be in iCloud.
///
/// **A row added or deleted elsewhere comes in too,** by the collection it belongs to: the history says that the collection's list
/// of entries changed. A save here never put such a list back, since a relation is written only where it changed here (measured).
/// With something unsaved in the collection, its list is the store's after the save, and whoever watches it is told then.
/// The other end of a relation is one of the model's own values, though: an entry with something unsaved that another writer moves to
/// another collection in that same moment is moved back by the save here.
///
/// It writes nothing in answer to another's save, so two devices left open can't answer each other forever.
///
/// ## Who the other writers are
/// iCloud, whose import writes to the store by a way of its own, and the app itself: an import of a research file, a summary and
/// the passes over tags each save from a context of their own.
///
/// ## What it costs
/// About a millisecond for one of an import's saves, of 400 rows, and less with nothing new. For 20,000 rows that come in at once,
/// 30 ms, and 70 where they're changes and 300 of them are held here (an M5 MacBook Air, L212).
///
/// Version history:
///   1.0 — L212: initial implementation, for collections and their entries
@MainActor
final class OtherWriters {

    /// The app's own, over the context of its screens.
    static let shared = OtherWriters()

    /// Names the screens' own saves in the store's history, so that they aren't taken for another's.
    static let author = "FRUS Explorer's screens"

    /// The kinds of model it looks after.
    static let models: [any TellsObservers.Type] = [Collection.self, CollectionEntry.self]

    /// How long it waits after another's save, so that an import's many saves are read together.
    private static let pause: Duration = .milliseconds(100)

    /// The screens' context, while it looks after one.
    private var context: ModelContext?
    /// The notifications it follows.
    private var observers: [NSObjectProtocol] = []
    /// The last entry of the history it has read, or `nil` before the first.
    private var token: DefaultHistoryToken?
    /// Where a look begins that can't go by ``token``: before the last one.
    private var since = Date.now
    /// The look that waits after another's save.
    private var waiting: Task<Void, Never>?
    /// What the reader has typed since the last save, by model.
    private var typed: [PersistentIdentifier: Set<AnyKeyPath>] = [:]
    /// What it tells once the save now due is done: a list that another writer changed in a model with something unsaved.
    private var afterSave: [() -> Void] = []
    /// Whether it's reading now. A fetch of its own must not start it again.
    private var isTakingIn = false

    /// Creates one that looks after nothing yet. A test makes its own; the app has ``shared``.
    init() {}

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
        observers = [
            center.addObserver(forName: ModelContext.willSave, object: context, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.takeIn() }
            },
            center.addObserver(forName: ModelContext.didSave, object: context, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.saved() }
            },
            // Posted for every save to the store, whoever makes it. The history says whose each was.
            center.addObserver(forName: .NSPersistentStoreRemoteChange, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.takeInSoon() }
            },
        ]
    }

    /// Stops. A test calls it, so that its context is let go.
    func stop() {
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers = []
        waiting?.cancel()
        waiting = nil
        context = nil
        token = nil
        typed = [:]
        afterSave = []
    }

    /// After a save of the screens' context: nothing the reader has typed is unsaved now, and a list left alone until now is the
    /// store's.
    private func saved() {
        typed = [:]
        let due = afterSave
        afterSave = []
        for tell in due { tell() }
    }

    /// Says that the reader has just typed in `fields` of `model`. Until the next save they're the reader's own, and a change to
    /// them from elsewhere isn't taken.
    func typed<Model: PersistentModel>(_ fields: PartialKeyPath<Model>..., in model: Model) {
        guard context != nil else { return }
        typed[model.persistentModelID, default: []].formUnion(fields.map { $0 as AnyKeyPath })
    }

    /// Looks a moment after a save, once for all that come in that moment.
    private func takeInSoon() {
        guard waiting == nil, context != nil else { return }
        waiting = Task { [weak self] in
            try? await Task.sleep(for: Self.pause)
            guard !Task.isCancelled else { return }
            self?.waiting = nil
            self?.takeIn()
        }
    }

    /// Takes in what others have saved since the last look.
    func takeIn() {
        guard let context, !isTakingIn else { return }
        isTakingIn = true
        defer { isTakingIn = false }
        let reader = ModelContext(context.container)
        reader.autosaveEnabled = false
        let now = Date.now
        let found = history(reader)
        since = now
        guard let last = found.last else { return }
        token = last.token
        let others = found.filter { $0.author != Self.author }
        guard !others.isEmpty else { return }
        for model in Self.models { take(model, from: others, reader: reader) }
    }

    /// Every save since the last look, whoever made it. By date for the first look, and where the store has cut its history short
    /// since the last one and no longer has the entry that look ended on.
    private func history(_ reader: ModelContext) -> [DefaultHistoryTransaction] {
        typealias Saves = HistoryDescriptor<DefaultHistoryTransaction>
        if let token, let found = try? reader.fetchHistory(Saves(predicate: #Predicate { $0.token > token })) { return found }
        let start = since
        do {
            return try reader.fetchHistory(Saves(predicate: #Predicate { $0.timestamp > start }))
        } catch {
            #if DEBUG
            print("[OtherWriters] The store's history couldn't be read: \(error)")
            #endif
            return []
        }
    }

    /// Takes in what `others` changed in the models of one kind that the context holds.
    private func take<Model: TellsObservers>(_ type: Model.Type, from others: [DefaultHistoryTransaction], reader: ModelContext) {
        guard let context else { return }
        var changed: [PersistentIdentifier: Set<PartialKeyPath<Model>>] = [:]
        for change in others.lazy.flatMap(\.changes) {
            guard case .update(let update) = change, let update = update as? DefaultHistoryUpdate<Model> else { continue }
            changed[update.changedPersistentIdentifier, default: []].formUnion(update.updatedAttributes)
        }
        var unchangedHere: [PersistentIdentifier] = []
        for (id, fields) in changed {
            guard let held: Model = context.registeredModel(for: id), !held.isDeleted else { continue }
            if held.hasChanges {
                merge(fields, into: held, reader: reader)
            } else {
                unchangedHere.append(id)
            }
        }
        guard !unchangedHere.isEmpty else { return }
        _ = try? context.fetch(FetchDescriptor<Model>(predicate: #Predicate { unchangedHere.contains($0.persistentModelID) }))
        for id in unchangedHere {
            guard let held: Model = context.registeredModel(for: id), let fields = changed[id] else { continue }
            for field in fields { tellObservers(of: field, in: held) }
        }
    }

    /// Copies `fields`, as another writer left them, into `held`, which has something unsaved. What the reader has typed stays.
    private func merge<Model: TellsObservers>(_ fields: Set<PartialKeyPath<Model>>, into held: Model, reader: ModelContext) {
        let id = held.persistentModelID
        guard let theirs = try? reader.fetch(FetchDescriptor<Model>(predicate: #Predicate { $0.persistentModelID == id })).first
        else { return }
        let mine = typed[id] ?? []
        for field in fields where !mine.contains(field) { copy(field, from: theirs, to: held) }
        // The two together are later than either, and an import keeps whichever copy has the later date.
        (held as? any LastModifiedStamping)?.lastModified = .now
    }

    /// Copies one property. A relation is left as it is, since a model of another context can't be put into this one, and whoever
    /// watches it is told after the save, when a list is the store's.
    private func copy<Model: TellsObservers>(_ field: PartialKeyPath<Model>, from theirs: Model, to held: Model) {
        func copy<Value>(_ type: Value.Type) {
            guard type is any Encodable.Type, let writable = field as? ReferenceWritableKeyPath<Model, Value> else {
                afterSave.append { [weak self] in self?.tellObservers(of: field, in: held) }
                return
            }
            held[keyPath: writable] = theirs[keyPath: writable]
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
