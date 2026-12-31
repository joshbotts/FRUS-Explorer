// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - PersonIndexEntry

/// A person record bundled with a cross-volume mention count, used by `PersonIndexView`.
///
/// `rollupId` is set when the entry comes from the materialised cross-corpus rollup
/// (`person_rollup`); `mentionCount` is then the correct, `(volume_id, ref)`-scoped count and
/// `entry.ref` is empty. When the entry is built from a single volume's front matter,
/// `rollupId` is `nil`, `sourceVolumeId`/`entry.ref` identify the per-volume person, and the
/// detail sheet resolves the rollup to show the cross-corpus count.
public struct PersonIndexEntry: Sendable, Identifiable {
    public let entry: PersonEntry
    /// Count of distinct documents (across all indexed volumes) that mention this person.
    public let mentionCount: Int
    /// Rollup id when this entry came from the cross-corpus rollup; `nil` for a per-volume entry.
    public let rollupId: Int?
    /// Volume this entry was built from (per-volume front-matter case), used to resolve the rollup.
    public let sourceVolumeId: String?
    /// Number of distinct volumes this cluster spans (Phase 4), for the "N volumes" subtitle. 0 for
    /// a per-volume front-matter entry.
    public let volumeCount: Int
    /// Canonical id from the OOH authority crosswalk (Phase 5) when this identity is authoritative;
    /// `nil` for a heuristically-clustered identity.
    public let authorityId: Int?
    /// VIAF id (Phase 5) when reconciled, for a "View on VIAF" link.
    public let viafId: String?

    public var id: String { rollupId.map { "r\($0)" } ?? entry.id }

    public init(entry: PersonEntry, mentionCount: Int, rollupId: Int? = nil,
                sourceVolumeId: String? = nil, volumeCount: Int = 0,
                authorityId: Int? = nil, viafId: String? = nil) {
        self.entry = entry
        self.mentionCount = mentionCount
        self.rollupId = rollupId
        self.sourceVolumeId = sourceVolumeId
        self.volumeCount = volumeCount
        self.authorityId = authorityId
        self.viafId = viafId
    }
}

// MARK: - PersonNameMatch

/// One person offered for a name, as Search's Person filter lists them (#2210), or found again for a search that
/// keeps one.
///
/// The person is the roll-up's, which is who the People window lists, and not one volume's entry: 16,421 ids name
/// the 63,661 entries of the volumes' persons lists (the kept index of 2026-12-12), and 4,309 of those ids stand for
/// different people in different volumes.
public struct PersonNameMatch: Sendable, Identifiable {
    /// The person as the People window lists them: name, role, years, documents and volumes.
    public let person: PersonIndexEntry
    /// One of the person's own entries, by which they are found again after the roll-up is rebuilt and
    /// `PersonIndexEntry.rollupId` has gone to someone else: their main one, which most documents name them by, and the
    /// first in order of volume among equals.
    ///
    /// Until #2429 it was the first of all, which is often a minor one, where a wrong one is easy to miss. *Separate*, in
    /// People, takes such an entry out of the person, and a search that kept it went with it: it has the person's name as
    /// well, and the entry decides between people of one name. Over the whole series, 8,540 people have more than one
    /// entry. For 5,451 of them the first isn't the main one, and for 1,470 no document names them by it.
    public let anchor: PersonRollupAnchor
    /// The spelling a volume prints that matched, where the person's own name does not hold what was typed: *Chou
    /// En-lai* for *Zhou Enlai*. `nil` where the name itself matched.
    public let printedSpelling: String?

    /// The person's id in a list of people.
    public var id: String { person.id }

    /// Creates a match.
    public init(person: PersonIndexEntry, anchor: PersonRollupAnchor, printedSpelling: String? = nil) {
        self.person = person
        self.anchor = anchor
        self.printedSpelling = printedSpelling
    }
}

// MARK: - PersonNameMatches

/// The people a typed name finds: the ones to offer, and how many there are (#2210).
public struct PersonNameMatches: Sendable {
    /// The people to offer, in the order to offer them.
    public let people: [PersonNameMatch]
    /// How many people the name finds in all, the ones past the limit included.
    public let total: Int

    /// No one, which is what an empty field finds.
    public static let none = PersonNameMatches(people: [], total: 0)

    /// Whether the name finds more people than ``people`` holds.
    public var isCut: Bool { total > people.count }

    /// Creates a list of matches.
    public init(people: [PersonNameMatch], total: Int) {
        self.people = people
        self.total = total
    }
}

// MARK: - PersonNameFilter

/// Which of a list's people a typed name finds (#2350): everyone while nothing is typed, and then those with a name that has
/// the words.
enum PersonNameFilter: Sendable, Equatable {
    /// Nothing is typed, so no one is left out.
    case everyone
    /// The people found, by number, each with the spelling a volume prints that has the words, or `nil` where their own name
    /// has them.
    case found([Int: String?])

    /// Whether the list shows `person`.
    func includes(_ person: PersonIndexEntry) -> Bool {
        switch self {
        case .everyone: true
        case .found(let people): person.rollupId.map(people.keys.contains) ?? false
        }
    }

    /// The spelling that found `person`, where their own name hasn't the words.
    func printedSpelling(of person: PersonIndexEntry) -> String? {
        guard case .found(let people) = self, let number = person.rollupId else { return nil }
        return people[number] ?? nil
    }
}

// MARK: - PersonSpellings

/// Every name the volumes print for the people of an index, for a list that holds everyone and looks through them as its
/// reader types (#2350): People, and the list a person is merged from.
///
/// It finds whom ``PersonMentionStore/peopleMatchingName(_:limit:)`` finds, by the same spelling. That one asks the index,
/// which over the whole series takes about 50 ms for a name and 700 for a single letter. A list with a field above it
/// answers every letter at once, so this reads the names once, in 0.1 s, and looks through them in 17 ms (measured on a
/// Mac, 2026-12-28).
struct PersonSpellings: Sendable {

    /// One name of one person.
    struct Name: Sendable {
        /// The person's number.
        let person: Int
        /// The name in plain letters, as a typed one is compared with it.
        let plain: String
        /// The name as the volumes print it, or `nil` for the person's own, which the list shows anyway.
        let printed: String?
        /// How many volumes print it.
        let volumes: Int

        /// A name, `printed` where it's another than the person's own.
        init(person: Int, name: String, printed: String?, volumes: Int) {
            self.person = person
            // As SQLite's `LIKE` compares it with a typed name: a name of plain characters alone keeps every one of them.
            plain = name.utf8.allSatisfy { $0 < 0x80 } ? name.lowercased() : PersonMentionStore.plainName(name)
            self.printed = printed
            self.volumes = volumes
        }
    }

    /// The names, in no order that matters.
    private let names: [Name]

    /// The names given, or none, as before a list is read.
    init(_ names: [Name] = []) { self.names = names }

    /// The names in `people`'s rows alone, for a list whose volumes' names can't be read.
    init(of people: [PersonIndexEntry]) {
        names = people.compactMap { person in
            person.rollupId.map { Name(person: $0, name: person.entry.name, printed: nil, volumes: 0) }
        }
    }

    /// Whom `text` finds: those with a name that has every word of it, in any order, without regard to letter case or accents.
    ///
    /// Of several spellings that have the words, the one given begins with the text, if one does, and then is the one that
    /// most volumes print.
    func matching(_ text: String) -> PersonNameFilter {
        let typed = PersonMentionStore.TypedName(text)
        guard !typed.words.isEmpty else { return .everyone }
        var own: Set<Int> = []
        var spelled: [Int: Name] = [:]
        for name in names where typed.words.allSatisfy({ name.plain.contains($0) }) {
            if name.printed == nil {
                own.insert(name.person)
            } else if spelled[name.person].map({ Self.isBetter(name, than: $0, for: typed) }) ?? true {
                spelled[name.person] = name
            }
        }
        var found = spelled.mapValues(\.printed)
        for person in own { found[person] = .some(nil) }
        return .found(found)
    }

    /// Whether `a` says better than `b` why a typed name found their person: it begins with the text and `b` doesn't, or
    /// else more volumes print it. The alphabet decides between equals.
    private static func isBetter(_ a: Name, than b: Name, for typed: PersonMentionStore.TypedName) -> Bool {
        let (aBegins, bBegins) = (a.plain.hasPrefix(typed.beginning), b.plain.hasPrefix(typed.beginning))
        if aBegins != bBegins { return aBegins }
        if a.volumes != b.volumes { return a.volumes > b.volumes }
        return (a.printed ?? "") < (b.printed ?? "")
    }
}

// MARK: - PersonRollupMember

/// A single per-volume record (`(volumeId, ref)` + its `persons` row) belonging to a person rollup,
/// used by the Phase 4 detail-sheet member drill-in and its "Separate" action.
public struct PersonRollupMember: Sendable, Identifiable {
    /// The volume this record comes from.
    public let volumeId: String
    /// The per-volume person entry (carries `ref`, name, role, era).
    public let entry: PersonEntry

    public var id: String { "\(volumeId)|\(entry.ref)" }

    public init(volumeId: String, entry: PersonEntry) {
        self.volumeId = volumeId
        self.entry = entry
    }
}

// MARK: - PersonRollupMention

/// One (rollup identity × mentioning document) pair, returned by
/// `PersonMentionStore.rollupMentions(forDocuments:)` for the collections Persons Index
/// block (Authoring Phase 6). Carries the rollup's display fields so callers never need
/// a second lookup per identity, and, from `rollupMentionsWithRefs(forDocuments:)`, the
/// editors' id the document names the person by (L52).
public struct PersonRollupMention: Sendable {
    /// The rollup id — pairs with the same id are the same person.
    public let rollupId: Int
    /// The rollup's canonical display name.
    public let canonicalName: String
    /// The rollup's description (front-matter role text), when available.
    public let description: String?
    /// The rollup's role classification, when available.
    public let role: String?
    /// The mentioning document's volume.
    public let volumeId: String
    /// The mentioning document's id.
    public let documentId: String
    /// The editors' id the document names the person by (`person_mentions.person_ref`, bare), or `nil` from a read
    /// that does not select it (L52).
    public let personRef: String?

    /// Creates a rollup-mention pair.
    public init(rollupId: Int, canonicalName: String, description: String?, role: String?,
                volumeId: String, documentId: String, personRef: String? = nil) {
        self.rollupId = rollupId
        self.canonicalName = canonicalName
        self.description = description
        self.role = role
        self.volumeId = volumeId
        self.documentId = documentId
        self.personRef = personRef
    }
}

// MARK: - PersonMentionRanking

/// One most-mentioned-person row for the Person Analytics "by era" ranking (CA-5).
///
/// `mentionCount` is the number of **dated** documents (a `document_dates` row) inside the
/// selected year range that name any member of this rollup, each counted once however often
/// it names them — documents with no date cannot be placed on the year axis and are
/// excluded (and disclosed) rather than silently dropped.
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — 2026-12-23 (L176, the owner's answer 838): documents, each once, where two entries of one person in a
///          document counted it twice
public struct PersonMentionRanking: Sendable, Identifiable {
    /// The rollup identity (pairs with the People browser's `rollup_id`).
    public let rollupId: Int
    /// The rollup's canonical display name.
    public let canonicalName: String
    /// The dated documents within the selected year range that name the person.
    public let mentionCount: Int

    public var id: Int { rollupId }

    /// Creates a most-mentioned-person ranking row.
    public init(rollupId: Int, canonicalName: String, mentionCount: Int) {
        self.rollupId = rollupId
        self.canonicalName = canonicalName
        self.mentionCount = mentionCount
    }
}

// MARK: - PersonMentionStore

/// Queries the `person_mentions` table to support person-filtered search
/// and cross-volume person navigation.
///
/// Opens a read-only SQLite connection to the shared database file.
/// All query methods are synchronous (non-async) because they run on the
/// actor's executor and use a dedicated read-only connection — they never
/// block a writer.
///
/// Version history:
///   1.0 — Session 39: initial implementation
///   1.1 — Session 41: persons/terms table queries; name autocomplete support
///   1.2 — Session 87: allPersonsSortedByName() with cross-volume mention counts
///   1.3 — Authoring Phase 6 (blocks): rollupMentions(forDocuments:) — mentions in a
///          document set resolved through the materialised rollup, for the collections
///          Persons Index block (reuses the People-browser identity path; clustering is
///          never reimplemented by callers)
///   1.4 — Authoring Phase 6 review fix: rollupMentions uses an index-usable row-value
///          IN predicate instead of the concatenated-key form, which forced a full
///          person_mentions scan per Persons-block resolve (on every debounced preview
///          refresh)
///   1.5 — CA-5 (analytics CA-track): person analytics read path —
///          `mentionTrajectories(rollupIds:)` (rollup → year → mention count over the
///          dated core join), `topPeopleByMentions(inYearRange:limit:)` (most-mentioned
///          rollups in a coverage window), `rollupsMatchingName(_:limit:)` (the picker
///          search, gone since 1.12), and `datedDocumentTotalsByYear()` (the dated-only `% of documents`
///          denominator, gone since 1.13). All read-only over the existing tables — no schema change.
///   1.6 — CA-8 (analytics CA-track): person co-mention read path —
///          `topCoMentionedPeople(forRollupId:limit:)` (the ego partners, bounded to the
///          focus person's document set + a disclosed top-N cap),
///          `coMentionEdges(amongRollupIds:)` (partner-partner edges within the bounded
///          ego, self-join constrained to the given ids, unordered pairs a<b), and
///          `coMentionTimeline(rollupA:rollupB:)` (two-person shared-document counts per
///          dated year, for relationship dynamics). All read-only, distinct-document
///          counted — no schema change.
///   1.7 — Session 4 / #243: `personName(volumeId:ref:)` — tolerant name lookup for a
///          stored correction anchor (the corrections manager renders overrides by name;
///          `nil` when the anchor's volume is no longer indexed). Read-only.
///   1.8 — Session 2026-10-06 (FRUS Explorer Light, S9b): `init(readingDatabaseAt:)` opens an
///          index read-only and immutable (`isImmutable`), for a host that reads an index another
///          program built. `init(databaseURL:)` opens as before
///   1.9 — 2026-11-26 (decisions 172 and 188, index version 76): `termsLinked(inDocument:volumeId:)`
///          — the terms of its volume's list that a document links, from the new `term_mentions`
///          table, each with the parts of the document that link it (`LinkedTerm`,
///          `TermMentionParts`), for a collection's *Abbreviations & Terms* block. Read-only
///   1.10 — L52: `termsLinked(inDocuments:)`, the same read for many documents at once, which the block reads, and
///          `rollupMentionsWithRefs(forDocuments:)`, the Persons Index's read with the editors' id each document names
///          a person by (`PersonRollupMention.personRef`), which a name's link on a collection's web page leads to its
///          row by (decision 202). `rollupMentions(forDocuments:)` reads what it read. Read-only
///   1.11 — 2026-12-12: L124 (#2210) — `peopleMatchingName(_:limit:)`, the people Search's Person filter offers,
///          found by any spelling a volume prints, with or without its accents (`frus_plain_name`, registered on the
///          connection); `person(rollupId:name:anchor:)`, the person a stored search's filter names, as the index
///          numbers people now; and `people(withEntry:in:named:)`, the people one volume's id could stand for.
///          `personsMatchingName(_:limit:)`, the volumes' own entries for a name, went with the filter that offered
///          them. Read-only
///   1.12 — 2026-12-28: L183 — a person is kept by their main entry, which most documents name them by, where it was the
///          first in order of volume (#2429); ``spellings()``, every name the volumes print, which People and the list a
///          person is merged from look through (#2350); and Person Analytics' fields ask ``peopleMatchingName(_:limit:)``,
///          so `rollupsMatchingName(_:limit:)`, which looked at people's main names alone, is gone. Read-only
///   1.13 — 2026-12-29: L206 (the owner's answer 954) — ``datedDocumentsInTaggedVolumesByYear(volumeIds:)``, what a
///          person's share is of, and the years their line is drawn through. It takes the place of
///          `datedDocumentTotalsByYear`, which counted every dated document, and `datedYearsInTaggedVolumes`. Read-only
///   1.14 — 2026-12-30: L194 (the owner's answer 1022) — ``mainEntries(of:)``. Read-only
///   1.15 — 2026-12-30: L210 — a read that fails throws, whatever it reads, where all but the newest gave the people they
///          had read by then, or no one
public actor PersonMentionStore {

    // nonisolated(unsafe): deinit is nonisolated and must close the handle.
    // Safe because the actor serialises all access and the handle is never
    // read from outside the actor while it is live.
    nonisolated(unsafe) private var db: OpaquePointer?
    private let databaseURL: URL

    /// Whether the file was opened immutable (`init(readingDatabaseAt:)`), so SQLite takes no lock
    /// on it and makes no journal or shared-memory file beside it. Either open is read-only.
    nonisolated public let isImmutable: Bool

    // MARK: - Initialisation

    /// Opens a read-only SQLite connection to the shared database file.
    ///
    /// - Parameter databaseURL: The shared database used by `IndexingPipeline`.
    /// - Throws: `PersonMentionError.databaseOpenFailed` if the file cannot be opened.
    public init(databaseURL: URL) throws {
        try self.init(databaseURL: databaseURL, immutable: false)
    }

    /// Opens the index at `databaseURL` read-only and immutable, to read an index another program
    /// built: FRUS Explorer Light's server opens the Mac's exported index this way. The app never
    /// calls it.
    ///
    /// The file is opened with `?mode=ro&immutable=1` (`FTS5Store.immutableURI(for:)`), so SQLite
    /// takes no lock, writes nothing beside the file and refuses every write. Nothing may write the
    /// file while it is open. Only the busy timeout is set, as `init(databaseURL:)` sets it.
    ///
    /// - Parameter databaseURL: File URL of an existing index.
    /// - Throws: `PersonMentionError.databaseOpenFailed` if the file cannot be opened, a missing file
    ///   included, which it does not create.
    public init(readingDatabaseAt databaseURL: URL) throws {
        try self.init(databaseURL: databaseURL, immutable: true)
    }

    /// The initialisers' shared body: the file opened read-only, at its path or, immutable, at its
    /// immutable URI.
    private init(databaseURL: URL, immutable: Bool) throws {
        self.databaseURL = databaseURL
        self.isImmutable = immutable
        var handle: OpaquePointer?
        let rc = immutable
            ? sqlite3_open_v2(FTS5Store.immutableURI(for: databaseURL), &handle,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_FULLMUTEX, nil)
            : sqlite3_open_v2(
                databaseURL.path, &handle,
                SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX,
                nil
            )
        guard rc == SQLITE_OK, let h = handle else {
            let msg = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            sqlite3_close(handle)
            throw PersonMentionError.databaseOpenFailed(message: msg)
        }
        db = h

        // Wait up to 5 s instead of failing instantly with SQLITE_BUSY when a WAL
        // checkpoint or recovery briefly locks the file.
        sqlite3_busy_timeout(h, 5000)
        Self.registerPlainName(h)

        #if DEBUG
        print("[PersonMentionStore] Opened read-only \(immutable ? "immutable " : "")connection to \(databaseURL.lastPathComponent)")
        #endif
    }

    deinit {
        if let db { sqlite3_close_v2(db) }
    }

    // MARK: - Public API

    /// Returns the (volumeId, documentId) pairs in one volume that mention the given per-volume ref.
    ///
    /// The TEI `ref` (xml:id) is only meaningful within its own volume — the same string is reused
    /// for unrelated people across volumes — so this is always scoped by `(volume_id, ref)`. Use
    /// `documentKeys(forRollupId:)` for cross-corpus identity. Results are ordered by document_id.
    public func documents(volumeId: String, ref: String) throws -> [(volumeId: String, documentId: String)] {
        let sql = """
            SELECT volume_id, document_id FROM person_mentions
            WHERE volume_id = ? AND person_ref = ?
            ORDER BY document_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        var results: [(volumeId: String, documentId: String)] = []
        while try step(stmt) {
            let vid = columnString(stmt, 0) ?? ""
            let did = columnString(stmt, 1) ?? ""
            results.append((volumeId: vid, documentId: did))
        }
        return results
    }

    /// Returns all unique person refs mentioned in the given document.
    ///
    /// Results are returned in alphabetical order.
    public func personRefs(forDocumentId documentId: String, volumeId: String) throws -> [String] {
        let sql = """
            SELECT person_ref FROM person_mentions
            WHERE volume_id = ? AND document_id = ?
            ORDER BY person_ref
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, documentId)
        var refs: [String] = []
        while try step(stmt) {
            if let ref = columnString(stmt, 0) { refs.append(ref) }
        }
        return refs
    }

    /// Returns the count of documents in one volume that mention the given per-volume ref.
    ///
    /// Scoped by `(volume_id, ref)` — the TEI `ref` collides across volumes, so an unscoped count
    /// conflates unrelated people. For a cross-corpus count, resolve the rollup with
    /// `rollupEntry(forVolumeId:ref:)` (its `mentionCount` is the materialised cross-corpus count).
    public func documentCount(volumeId: String, ref: String) throws -> Int {
        let sql = "SELECT COUNT(*) FROM person_mentions WHERE volume_id = ? AND person_ref = ?"
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        guard try step(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    // MARK: - Person Rollup Queries (Phase 0)

    /// Resolves the materialised cross-corpus rollup for a single per-volume person, or `nil` if the
    /// rollup hasn't been built or has no row for `(volumeId, ref)`. The returned entry's
    /// `mentionCount` is the correct cross-corpus count and `rollupId` drives drill-in/search.
    public func rollupEntry(forVolumeId volumeId: String, ref: String) throws -> PersonIndexEntry? {
        let sql = """
            SELECT r.rollup_id, r.canonical_name, r.description, r.mention_count,
                   r.role, r.start_year, r.end_year, r.volume_count, r.authority_id, r.viaf_id
            FROM person_rollup_member m
            JOIN person_rollup r ON r.rollup_id = m.rollup_id
            WHERE m.volume_id = ? AND m.ref = ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        guard try step(stmt) else { return nil }
        let rid  = Int(sqlite3_column_int64(stmt, 0))
        let name = columnString(stmt, 1) ?? ""
        let desc = columnString(stmt, 2)
        let cnt  = Int(sqlite3_column_int64(stmt, 3))
        let entry = PersonEntry(ref: "", name: name, description: desc,
                                role: columnString(stmt, 4),
                                startYear: columnIntOptional(stmt, 5),
                                endYear: columnIntOptional(stmt, 6))
        return PersonIndexEntry(entry: entry, mentionCount: cnt, rollupId: rid,
                                volumeCount: Int(sqlite3_column_int64(stmt, 7)),
                                authorityId: columnIntOptional(stmt, 8),
                                viafId: columnString(stmt, 9))
    }

    /// The (volumeId, documentId) pairs across the whole corpus that mention any member of a rollup.
    public func documentKeys(forRollupId rollupId: Int) throws -> [(volumeId: String, documentId: String)] {
        let sql = """
            SELECT DISTINCT pm.volume_id, pm.document_id
            FROM person_rollup_member m
            JOIN person_mentions pm ON pm.volume_id = m.volume_id AND pm.person_ref = m.ref
            WHERE m.rollup_id = ?
            ORDER BY pm.volume_id, pm.document_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, Int64(rollupId))
        var results: [(volumeId: String, documentId: String)] = []
        while try step(stmt) {
            results.append((volumeId: columnString(stmt, 0) ?? "", documentId: columnString(stmt, 1) ?? ""))
        }
        return results
    }

    /// Per-volume distinct-document mention counts for a rollup, heaviest volume first (#264).
    ///
    /// One `GROUP BY volume_id` over the rollup-member join — O(#volumes) result rows, not the
    /// per-document tuple materialization `documentKeys(forRollupId:)` performs (thousands of
    /// rows for a prolific figure). This is the primitive the person↔subject affinity join
    /// needs, and the shape the #258 review recommends for any "volumes for a person" lookup.
    public func volumeMentionCounts(forRollupId rollupId: Int) throws -> [(volumeId: String, documentCount: Int)] {
        let sql = """
            SELECT pm.volume_id, COUNT(DISTINCT pm.document_id) AS doc_count
            FROM person_rollup_member m
            JOIN person_mentions pm ON pm.volume_id = m.volume_id AND pm.person_ref = m.ref
            WHERE m.rollup_id = ?
            GROUP BY pm.volume_id
            ORDER BY doc_count DESC, pm.volume_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, Int64(rollupId))
        var results: [(volumeId: String, documentCount: Int)] = []
        while try step(stmt) {
            results.append((volumeId: columnString(stmt, 0) ?? "",
                            documentCount: Int(sqlite3_column_int64(stmt, 1))))
        }
        return results
    }

    /// Person mentions within a document set, resolved through the materialised
    /// People-browser rollup (Authoring Phase 6 — the collections Persons Index block).
    ///
    /// Joins `person_mentions` in the given documents to `person_rollup_member` /
    /// `person_rollup`, so identities are exactly the People browser's — the clusterer's
    /// output is reused, never reimplemented. Returns one element per distinct
    /// (rollup × mentioning document) pair. Empty when the rollup hasn't been built
    /// (consolidation not yet run), matching the People browser's behavior.
    ///
    /// Queries are issued in chunks of 499 documents (998 bound variables — two per
    /// pair) to stay within SQLite's 999-variable cap. The predicate uses row-value
    /// syntax — `(pm.volume_id, pm.document_id) IN (VALUES (?, ?), …)` — which SQLite
    /// can satisfy from `idx_person_mentions_doc`; the concatenated-key form
    /// (`volume_id || '/' || document_id IN (…)`) defeats every index and full-scans
    /// `person_mentions`, the app's largest per-mention table, on every resolve.
    ///
    /// - Parameter docs: `(volumeId, documentId)` pairs restricting the mention scope.
    /// - Returns: Distinct rollup × document pairs, unordered (callers group and sort).
    public func rollupMentions(
        forDocuments docs: [(volumeId: String, documentId: String)]
    ) throws -> [PersonRollupMention] {
        try rollupMentions(forDocuments: docs, withRefs: false)
    }

    /// `rollupMentions(forDocuments:)` with the editors' id each document names the person by (L52;
    /// decision 202): one element per distinct (rollup × id × document), so a person a document names
    /// by two ids of its volume's list is two. A collection's Persons Index carries the ids, which a
    /// name's link on the web page leads to its row by. Read in the same chunks, from the same index.
    ///
    /// - Parameter docs: `(volumeId, documentId)` pairs restricting the mention scope.
    /// - Returns: Distinct rollup × id × document triples, each with its `personRef`, unordered.
    public func rollupMentionsWithRefs(
        forDocuments docs: [(volumeId: String, documentId: String)]
    ) throws -> [PersonRollupMention] {
        try rollupMentions(forDocuments: docs, withRefs: true)
    }

    /// The two reads above: `withRefs` selects `person_mentions.person_ref` too.
    private func rollupMentions(
        forDocuments docs: [(volumeId: String, documentId: String)], withRefs: Bool
    ) throws -> [PersonRollupMention] {
        guard !docs.isEmpty else { return [] }
        let chunkSize = 499
        var results: [PersonRollupMention] = []
        for start in stride(from: 0, to: docs.count, by: chunkSize) {
            let chunk = Array(docs[start..<min(start + chunkSize, docs.count)])
            let placeholders = chunk.map { _ in "(?, ?)" }.joined(separator: ", ")
            let sql = """
                SELECT DISTINCT r.rollup_id, r.canonical_name, r.description, r.role,
                                pm.volume_id, pm.document_id\(withRefs ? ", pm.person_ref" : "")
                FROM person_mentions pm
                JOIN person_rollup_member m
                  ON m.volume_id = pm.volume_id AND m.ref = pm.person_ref
                JOIN person_rollup r ON r.rollup_id = m.rollup_id
                WHERE (pm.volume_id, pm.document_id) IN (VALUES \(placeholders))
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, doc) in chunk.enumerated() {
                bind(stmt, Int32(i * 2 + 1), doc.volumeId)
                bind(stmt, Int32(i * 2 + 2), doc.documentId)
            }
            while try step(stmt) {
                results.append(PersonRollupMention(
                    rollupId: Int(sqlite3_column_int64(stmt, 0)),
                    canonicalName: columnString(stmt, 1) ?? "",
                    description: columnString(stmt, 2),
                    role: columnString(stmt, 3),
                    volumeId: columnString(stmt, 4) ?? "",
                    documentId: columnString(stmt, 5) ?? "",
                    personRef: withRefs ? columnString(stmt, 6) : nil))
            }
        }
        return results
    }

    /// Sub-threshold "possibly the same person" suggestions for a rollup (Phase 2).
    ///
    /// Returns the *other* rollup's id, canonical name, and the reason the clusterer declined to
    /// auto-merge the pair, looking at both orientations of the unordered `person_cluster_candidate`
    /// pair. Drives the "possibly same — Merge?" affordance (Phase 3/4). Ordered by the other name.
    public func candidates(forRollupId rollupId: Int) throws -> [(rollupId: Int, name: String, reason: String?)] {
        let sql = """
            SELECT c.rollup_id_b, r.canonical_name, c.reason
            FROM person_cluster_candidate c JOIN person_rollup r ON r.rollup_id = c.rollup_id_b
            WHERE c.rollup_id_a = ?
            UNION ALL
            SELECT c.rollup_id_a, r.canonical_name, c.reason
            FROM person_cluster_candidate c JOIN person_rollup r ON r.rollup_id = c.rollup_id_a
            WHERE c.rollup_id_b = ?
            ORDER BY 2
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, Int64(rollupId))
        sqlite3_bind_int64(stmt, 2, Int64(rollupId))
        var results: [(rollupId: Int, name: String, reason: String?)] = []
        while try step(stmt) {
            results.append((Int(sqlite3_column_int64(stmt, 0)),
                            columnString(stmt, 1) ?? "",
                            columnString(stmt, 2)))
        }
        return results
    }

    /// The per-volume member records of a rollup (Phase 4 drill-in), joined to their `persons` rows
    /// for the per-volume name/role/era. Ordered by name then volume.
    public func members(forRollupId rollupId: Int) throws -> [PersonRollupMember] {
        let sql = """
            SELECT m.volume_id, p.ref, p.name, p.description, p.role, p.start_year, p.end_year
            FROM person_rollup_member m
            JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref
            WHERE m.rollup_id = ?
            ORDER BY p.name, m.volume_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, Int64(rollupId))
        var results: [PersonRollupMember] = []
        while try step(stmt) {
            let entry = PersonEntry(ref: columnString(stmt, 1) ?? "",
                                    name: columnString(stmt, 2) ?? "",
                                    description: columnString(stmt, 3),
                                    role: columnString(stmt, 4),
                                    startYear: columnIntOptional(stmt, 5),
                                    endYear: columnIntOptional(stmt, 6))
            results.append(PersonRollupMember(volumeId: columnString(stmt, 0) ?? "", entry: entry))
        }
        return results
    }

    /// The set of rollup ids that have at least one pending "possibly the same" candidate (Phase 4
    /// row hint). Loaded once for the whole People list rather than per row.
    public func rollupIdsWithCandidates() throws -> Set<Int> {
        let sql = """
            SELECT rollup_id_a FROM person_cluster_candidate
            UNION SELECT rollup_id_b FROM person_cluster_candidate
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var ids = Set<Int>()
        while try step(stmt) { ids.insert(Int(sqlite3_column_int64(stmt, 0))) }
        return ids
    }

    /// A representative `(volumeId, ref)` member of a rollup, by which FRUS Explorer Light anchors a user correction
    /// to stable TEI keys, as the app did until row L218: it takes ``mainEntries(of:)`` now. Returns the member with
    /// the smallest `(volume_id, ref)` for determinism, or `nil` when the rollup has no members.
    public func representativeMember(forRollupId rollupId: Int) throws -> (volumeId: String, ref: String)? {
        let sql = """
            SELECT volume_id, ref FROM person_rollup_member
            WHERE rollup_id = ? ORDER BY volume_id, ref LIMIT 1
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, Int64(rollupId))
        guard try step(stmt) else { return nil }
        return (columnString(stmt, 0) ?? "", columnString(stmt, 1) ?? "")
    }

    // MARK: - Person Analytics Queries (CA-5)

    // MARK: - Volume-scope helpers (Person Analytics slicing, #189-B)

    /// Normalises an optional volume-scope list: `nil`/empty → `nil` (whole corpus), otherwise
    /// the deduplicated ids. A `nil` scope emits no SQL filter, so the analytics queries keep
    /// their original whole-corpus behaviour byte-for-byte.
    static func normalizedScope(_ volumeIds: [String]?) -> [String]? {
        guard let ids = volumeIds, !ids.isEmpty else { return nil }
        return Array(Set(ids))
    }

    /// An `AND <alias>.volume_id IN (?, …)` fragment for a normalised volume scope, or `""`
    /// when the scope is `nil`. Bind the same ids (in order) with `bindVolumeScope` at the
    /// placeholder run that lands where this fragment sits in the statement.
    static func volumeScopeClause(_ scope: [String]?, alias: String = "pm") -> String {
        guard let scope, !scope.isEmpty else { return "" }
        let ph = scope.map { _ in "?" }.joined(separator: ", ")
        return "AND \(alias).volume_id IN (\(ph))"
    }

    /// Binds a normalised volume scope's ids as text starting at column `from`, returning the
    /// next free column index. A `nil` scope binds nothing and returns `from` unchanged.
    static func bindVolumeScope(_ scope: [String]?, to stmt: OpaquePointer?, from: Int32) -> Int32 {
        guard let scope, !scope.isEmpty else { return from }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        var col = from
        for vid in scope {
            sqlite3_bind_text(stmt, col, vid, -1, transient)
            col += 1
        }
        return col
    }

    /// The most-mentioned rollups within a coverage year range (CA-5 "by era").
    ///
    /// Counts the documents that name each rollup, each once (`COUNT(DISTINCT document)`), where
    /// the document is **dated** (a `document_dates` row) with a `date_iso` year inside `range`,
    /// joins `person_rollup` for the canonical name, and ranks descending. Uses the same dated
    /// core join as `mentioningDocumentTrajectories` — undated documents are excluded consistently.
    /// When `volumeIds` is non-empty, only documents in those volumes are counted (the scope
    /// picker); `nil` counts the whole corpus.
    ///
    /// Until row L176 it counted `person_mentions` rows, one for each of a document's entries of the
    /// person: 693 documents in the series tag two entries of one person, and counted twice. On an
    /// index of the whole series (version 78, on the M5 MacBook Air) the distinct count takes 1.9 s,
    /// and the rows took 1.5.
    ///
    /// - Parameters:
    ///   - range: Inclusive coverage-year window (from the year-range bar).
    ///   - limit: Maximum rows (top-N).
    /// - Returns: Ranked `PersonMentionRanking` rows, most-mentioned first.
    public func topPeopleByMentions(inYearRange range: ClosedRange<Int>,
                                    limit: Int,
                                    volumeIds: [String]? = nil) throws -> [PersonMentionRanking] {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT m.rollup_id, r.canonical_name,
                   COUNT(DISTINCT pm.volume_id || '/' || pm.document_id) AS cnt
            FROM person_mentions pm
            JOIN person_rollup_member m
              ON m.volume_id = pm.volume_id AND m.ref = pm.person_ref
            JOIN document_dates dd
              ON dd.volume_id = pm.volume_id AND dd.document_id = pm.document_id
            JOIN person_rollup r ON r.rollup_id = m.rollup_id
            WHERE dd.date_iso IS NOT NULL AND length(dd.date_iso) >= 4
              AND CAST(substr(dd.date_iso, 1, 4) AS INTEGER) BETWEEN ? AND ?
              \(Self.volumeScopeClause(scope))
            GROUP BY m.rollup_id
            ORDER BY cnt DESC, r.canonical_name ASC
            LIMIT ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        sqlite3_bind_int64(stmt, col, Int64(range.lowerBound)); col += 1
        sqlite3_bind_int64(stmt, col, Int64(range.upperBound)); col += 1
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        sqlite3_bind_int64(stmt, col, Int64(limit))
        var results: [PersonMentionRanking] = []
        while try step(stmt) {
            results.append(PersonMentionRanking(
                rollupId: Int(sqlite3_column_int64(stmt, 0)),
                canonicalName: columnString(stmt, 1) ?? "",
                mentionCount: Int(sqlite3_column_int64(stmt, 2))))
        }
        return results
    }

    /// The main entry of each of `people` in the volumes' lists: the one that most documents name them by, and the first in
    /// order of volume among equals (``PersonNameMatch/anchor``).
    ///
    /// - Parameter people: The people, by the numbers the index gives them now.
    /// - Returns: Their entries by number. Someone the index doesn't have is left out.
    public func mainEntries(of people: [Int]) throws -> [Int: PersonRollupAnchor] {
        let stmt = try prepare("""
            SELECT (SELECT m.volume_id \(Self.mainEntryOfPerson)), (SELECT m.ref \(Self.mainEntryOfPerson))
            FROM person_rollup r WHERE r.rollup_id = ?
            """)
        defer { sqlite3_finalize(stmt) }
        var entries: [Int: PersonRollupAnchor] = [:]
        for person in Set(people) {
            sqlite3_reset(stmt)
            sqlite3_bind_int64(stmt, 1, Int64(person))
            guard try step(stmt), let volumeId = columnString(stmt, 0), let ref = columnString(stmt, 1) else { continue }
            entries[person] = PersonRollupAnchor(volumeId: volumeId, ref: ref)
        }
        return entries
    }

    // MARK: - People by name (#2210, #2350)

    /// The people a typed name finds, the best match first: for Search's Person filter, and the two fields of Person
    /// Analytics. A list that holds everyone looks through ``spellings()`` instead, and finds the same people.
    ///
    /// Each word typed must appear in the person's own name, or in one spelling a volume prints for them, in any
    /// order: *Kennedy, J*, *John Kennedy* and *Chou En-lai* each find their person. Letter case, accents and the shape
    /// of an apostrophe or a hyphen make no difference (``plainName(_:)``), so *Schroder* finds *Schröder*. People with
    /// a name that begins with what was typed come first, then the most mentioned.
    ///
    /// - Parameters:
    ///   - query: What was typed. Blank, or commas alone, finds no one.
    ///   - limit: How many people to return.
    /// - Returns: The first `limit` people, and how many there are.
    /// - Throws: ``PersonMentionError/noPeople`` where the volumes list people the index has yet to gather, so that a
    ///   name that finds no one is not taken for a name they do not list. It gathers them once it has finished indexing.
    public func peopleMatchingName(_ query: String, limit: Int = 20) throws -> PersonNameMatches {
        let typed = TypedName(query)
        guard !typed.words.isEmpty else { return .none }
        // ?1 is the text a name may begin with, ?2 on the words, and the last the limit.
        let binds = [Self.likeLiteral(typed.beginning) + "%"] + typed.words.map { "%" + Self.likeLiteral($0) + "%" }
        func holdsEveryWord(_ column: String) -> String {
            (2...binds.count).map { "\(Self.plainNameFunction)(\(column)) LIKE ?\($0) ESCAPE '\\'" }
                .joined(separator: " AND ")
        }
        let sql = """
            WITH hit(rollup_id, name, printed) AS (
                SELECT r.rollup_id, r.canonical_name, 0 FROM person_rollup r
                WHERE \(holdsEveryWord("r.canonical_name"))
                UNION ALL
                SELECT m.rollup_id, p.name, 1 FROM persons p
                JOIN person_rollup_member m ON m.volume_id = p.volume_id AND m.ref = p.ref
                WHERE \(holdsEveryWord("p.name"))
            ), found AS (
                SELECT r.rollup_id AS rollup_id, MIN(h.printed) AS printed_only,
                       MAX(\(Self.plainNameFunction)(h.name) LIKE ?1 ESCAPE '\\') AS begins, COUNT(*) OVER () AS total
                FROM hit h JOIN person_rollup r ON r.rollup_id = h.rollup_id
                GROUP BY r.rollup_id
                ORDER BY begins DESC, r.mention_count DESC, r.canonical_name, r.rollup_id
                LIMIT ?\(binds.count + 1)
            )
            SELECT \(Self.personColumns), found.total,
                   CASE WHEN found.printed_only THEN (
                       SELECT p.name FROM person_rollup_member m
                       JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref
                       WHERE m.rollup_id = r.rollup_id AND \(holdsEveryWord("p.name"))
                       GROUP BY p.name
                       ORDER BY \(Self.plainNameFunction)(p.name) LIKE ?1 ESCAPE '\\' DESC, COUNT(*) DESC, p.name
                       LIMIT 1) END
            FROM found JOIN person_rollup r ON r.rollup_id = found.rollup_id
            ORDER BY found.begins DESC, r.mention_count DESC, r.canonical_name, r.rollup_id
            """
        var total = 0
        let offered = try people(sql) { stmt in
            for (index, value) in binds.enumerated() { self.bind(stmt, Int32(index + 1), value) }
            sqlite3_bind_int64(stmt, Int32(binds.count + 1), Int64(limit))
        } reading: { stmt, person, ownEntry in
            total = Int(sqlite3_column_int64(stmt, Self.personColumnCount))
            return PersonNameMatch(person: person, anchor: ownEntry,
                                   printedSpelling: self.columnString(stmt, Self.personColumnCount + 1))
        }
        if offered.isEmpty, try !holdsPeople(), try listsPeople() { throw PersonMentionError.noPeople }
        return PersonNameMatches(people: offered, total: total)
    }

    /// Every name the volumes print for the people of this index, for a list that holds everyone (#2350).
    ///
    /// - Returns: The names.
    /// - Throws: `PersonMentionError` where the index can't be read.
    func spellings() throws -> PersonSpellings {
        let stmt = try prepare("""
            SELECT rollup_id, canonical_name, NULL, 0 FROM person_rollup
            UNION ALL
            SELECT m.rollup_id, p.name, p.name, COUNT(*) FROM person_rollup_member m
            JOIN person_rollup r ON r.rollup_id = m.rollup_id
            JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref
            WHERE p.name <> r.canonical_name
            GROUP BY m.rollup_id, p.name
            """)
        defer { sqlite3_finalize(stmt) }
        var names: [PersonSpellings.Name] = []
        while try step(stmt) {
            names.append(.init(person: Int(sqlite3_column_int64(stmt, 0)), name: columnString(stmt, 1) ?? "",
                               printed: columnString(stmt, 2), volumes: Int(sqlite3_column_int64(stmt, 3))))
        }
        return PersonSpellings(names)
    }

    /// The person a search's filter names, as this index numbers people now.
    ///
    /// The roll-up is numbered afresh each time it is rebuilt, so the number a saved search keeps comes to stand for
    /// someone else: one volume added or removed renumbers a median of 5,989 of the series' 18,019 people. The filter
    /// is therefore read by what does not move:
    ///
    /// 1. by `name`, the person's own or a spelling a volume prints. Where more than one person has it (82 of the
    ///    series' 28,509 names), the one `anchor` is an entry of; else the one who holds `rollupId` now; else one whose
    ///    own name it is; else the one numbered nearest to it. A person's number is the place of their first entry
    ///    among everyone's, so it moves by few places when a volume comes or goes: for the 22 people who share their own
    ///    name with another, the nearest is the right one in 12,672 of 12,684 such changes (L124);
    /// 2. where no one has the name, by `anchor` alone: the name can come from a volume that is not in this index;
    /// 3. by `rollupId` alone only where the filter keeps neither, which nothing the app has written since #1092 does.
    ///
    /// The name comes first because FRUS Explorer 1.0 and 1.1 could keep the wrong entry under the right name: they
    /// took a filter's entry from whoever held its number after the people had been numbered afresh.
    ///
    /// - Parameters:
    ///   - rollupId: The number the filter keeps.
    ///   - name: The name the filter shows.
    ///   - anchor: The entry the filter keeps.
    /// - Returns: The person, with `anchor` as the match's own where it is one of their entries; `nil` where no volume
    ///   in this index names them.
    /// - Throws: `PersonMentionError` where the index cannot say: a read that fails, or an index that holds no people
    ///   (``PersonMentionError/noPeople``). Neither means that the person is gone.
    public func person(rollupId: Int, name: String?, anchor: PersonRollupAnchor?) throws -> PersonNameMatch? {
        let name = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let found = try people("""
            WITH by_entry(rollup_id) AS (
                SELECT rollup_id FROM person_rollup_member WHERE volume_id = ?1 AND ref = ?2
            ), by_name(rollup_id) AS (
                SELECT rollup_id FROM person_rollup WHERE canonical_name = ?3
                UNION
                SELECT m.rollup_id FROM persons p
                JOIN person_rollup_member m ON m.volume_id = p.volume_id AND m.ref = p.ref
                WHERE p.name = ?3
            )
            SELECT \(Self.personColumns), r.rollup_id IN (SELECT rollup_id FROM by_entry) AS has_entry
            FROM person_rollup r
            WHERE r.rollup_id IN (SELECT rollup_id FROM by_name UNION SELECT rollup_id FROM by_entry)
               OR (?1 IS NULL AND ?3 IS NULL AND r.rollup_id = ?4)
            ORDER BY r.rollup_id IN (SELECT rollup_id FROM by_name) DESC, has_entry DESC, r.rollup_id = ?4 DESC,
                     r.canonical_name = ?3 DESC, ABS(r.rollup_id - ?4), r.rollup_id
            LIMIT 1
            """) { stmt in
            // A parameter left unbound is NULL, which equals nothing.
            if let anchor {
                self.bind(stmt, 1, anchor.volumeId)
                self.bind(stmt, 2, anchor.ref)
            }
            if !name.isEmpty { self.bind(stmt, 3, name) }
            sqlite3_bind_int64(stmt, 4, Int64(rollupId))
        } reading: { stmt, person, ownEntry in
            let hasEntry = sqlite3_column_int64(stmt, Self.personColumnCount) != 0
            return PersonNameMatch(person: person, anchor: hasEntry ? anchor ?? ownEntry : ownEntry)
        }
        if found.isEmpty, try !holdsPeople() { throw PersonMentionError.noPeople }
        return found.first
    }

    /// The people with an entry under `ref`, the most mentioned first: whom a search could be for that holds one
    /// volume's id in place of a person, as one saved by FRUS Explorer 1.0 or 1.1 can (#2210).
    ///
    /// Two volumes can give one id to two people. Of the series' 16,421 ids, 4,309 stand for several, up to 30.
    ///
    /// - Parameters:
    ///   - ref: The id.
    ///   - volumeId: The volume the id is from, where the search says. The person is then the one that volume lists.
    ///   - name: The name the search shows, if it keeps one. Where some of the people have it, only they are returned.
    /// - Returns: The people, or none where no volume in this index lists anyone under the id.
    public func people(withEntry ref: String, in volumeId: String? = nil,
                       named name: String? = nil) throws -> [PersonNameMatch] {
        try people("""
            WITH entry(rollup_id, named) AS (
                SELECT m.rollup_id, COALESCE(MAX(p.name = ?3 OR r.canonical_name = ?3), 0)
                FROM person_rollup_member m
                JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref
                JOIN person_rollup r ON r.rollup_id = m.rollup_id
                WHERE m.ref = ?1 AND (?2 IS NULL OR m.volume_id = ?2)
                GROUP BY m.rollup_id
            )
            SELECT \(Self.personColumns)
            FROM entry JOIN person_rollup r ON r.rollup_id = entry.rollup_id
            WHERE entry.named = (SELECT MAX(named) FROM entry)
            ORDER BY r.mention_count DESC, r.canonical_name, r.rollup_id
            """) { stmt in
            // A parameter left unbound is NULL.
            self.bind(stmt, 1, ref)
            if let volumeId { self.bind(stmt, 2, volumeId) }
            if let name { self.bind(stmt, 3, name) }
        } reading: { _, person, ownEntry in
            PersonNameMatch(person: person, anchor: ownEntry)
        }
    }

    /// Whether the index holds any people. It holds none until it has finished indexing its first volumes, and until then
    /// a person's number finds no documents, whoever they are.
    func holdsPeople() throws -> Bool { try hasRow(in: "person_rollup") }

    /// Whether the index's volumes list any people, gathered or not.
    private func listsPeople() throws -> Bool { try hasRow(in: "persons") }

    /// Whether `table` has a row.
    private func hasRow(in table: String) throws -> Bool {
        let stmt = try prepare("SELECT 1 FROM \(table) LIMIT 1")
        defer { sqlite3_finalize(stmt) }
        return try step(stmt)
    }

    /// A typed name as the names in an index are compared with it, for ``peopleMatchingName(_:limit:)`` and
    /// ``PersonSpellings`` alike, in plain letters (``plainName(_:)``).
    struct TypedName {
        /// The words a name must have, in any order: at most eight, and the rest are ignored. None for blank text or commas.
        let words: [String]
        /// The whole text, its spaces single, which the best matches begin with.
        let beginning: String

        /// What was typed.
        init(_ text: String) {
            words = text.split { $0.isWhitespace || $0 == "," }.prefix(8).map { PersonMentionStore.plainName(String($0)) }
            beginning = PersonMentionStore.plainName(text.split(whereSeparator: \.isWhitespace).joined(separator: " "))
        }
    }

    /// What ``people(_:binding:reading:)`` reads of the person `r`: the People window's columns, then the two halves of
    /// their main entry (``PersonNameMatch/anchor``).
    private static let personColumns = """
        r.rollup_id, r.canonical_name, r.description, r.mention_count, r.role, r.start_year, r.end_year,
        r.volume_count, r.authority_id, r.viaf_id,
        (SELECT m.volume_id \(mainEntryOfPerson)),
        (SELECT m.ref \(mainEntryOfPerson))
        """

    /// The person `r`'s entries `m`, their main one alone: the one with the most documents, then the first in order of
    /// volume. A saved search keeps its person by it, and a merge in People names its two people by it (row L218).
    private static let mainEntryOfPerson = """
        FROM person_rollup_member m WHERE m.rollup_id = r.rollup_id
        ORDER BY (SELECT COUNT(*) FROM person_mentions pm WHERE pm.volume_id = m.volume_id AND pm.person_ref = m.ref) DESC,
                 m.volume_id, m.ref LIMIT 1
        """

    /// How many columns ``personColumns`` names, which is where a statement's own columns begin.
    private static let personColumnCount: Int32 = 12

    /// The people a statement whose columns begin with ``personColumns`` finds, in its order.
    ///
    /// - Parameters:
    ///   - sql: The statement.
    ///   - binding: Binds its parameters.
    ///   - reading: Makes the match of a row, from its person and their main entry.
    private func people(_ sql: String, binding: (OpaquePointer) -> Void,
                        reading: (OpaquePointer, PersonIndexEntry, PersonRollupAnchor) -> PersonNameMatch)
        throws -> [PersonNameMatch] {
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        binding(stmt)
        var people: [PersonNameMatch] = []
        while try step(stmt) {
            let entry = PersonEntry(ref: "", name: columnString(stmt, 1) ?? "", description: columnString(stmt, 2),
                                    role: columnString(stmt, 4), startYear: columnIntOptional(stmt, 5),
                                    endYear: columnIntOptional(stmt, 6))
            let person = PersonIndexEntry(entry: entry, mentionCount: Int(sqlite3_column_int64(stmt, 3)),
                                          rollupId: Int(sqlite3_column_int64(stmt, 0)),
                                          volumeCount: Int(sqlite3_column_int64(stmt, 7)),
                                          authorityId: columnIntOptional(stmt, 8), viafId: columnString(stmt, 9))
            let ownEntry = PersonRollupAnchor(volumeId: columnString(stmt, 10) ?? "", ref: columnString(stmt, 11) ?? "")
            people.append(reading(stmt, person, ownEntry))
        }
        return people
    }

    /// `text` as a `LIKE` pattern's literal, under `ESCAPE '\'`: its own `%`, `_` and `\` stand for themselves.
    private static func likeLiteral(_ text: String) -> String {
        text.reduce(into: "") { pattern, character in
            if character == "%" || character == "_" || character == "\\" { pattern += "\\" }
            pattern.append(character)
        }
    }

    /// `name` in plain letters, to match what a reader types: small letters without accents, and one apostrophe and one
    /// hyphen for the several the volumes print.
    ///
    /// `folding(options:locale:)` takes the accent off a letter that has one. It leaves the letters that are not made of
    /// a letter and an accent, of which the series' names use three.
    static func plainName(_ name: String) -> String {
        String(name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).map { character in
            switch character {
            case "\u{2018}", "\u{2019}", "\u{02BB}", "\u{02BC}", "\u{2032}", "`": "'"
            case "\u{2013}": "-"
            case "\u{0142}": "l"
            case "\u{00F8}": "o"
            case "\u{0131}": "i"
            default: character
            }
        })
    }

    /// The SQL name of ``plainName(_:)``.
    private static let plainNameFunction = "frus_plain_name"

    /// Registers ``plainName(_:)`` on `handle` as `frus_plain_name(name)`.
    ///
    /// `LIKE` ignores case for the 26 plain letters alone, and no accent. A name made of nothing but plain characters is
    /// given back as it is, so only the others are folded: 3,789 of the 81,680 names in an index of the whole series.
    nonisolated private static func registerPlainName(_ handle: OpaquePointer) {
        sqlite3_create_function_v2(
            handle, plainNameFunction, 1, SQLITE_UTF8 | SQLITE_DETERMINISTIC, nil,
            { context, _, values in
                guard let value = values?[0], let text = sqlite3_value_text(value) else {
                    sqlite3_result_null(context)
                    return
                }
                let bytes = UnsafeBufferPointer(start: text, count: Int(sqlite3_value_bytes(value)))
                guard bytes.contains(where: { $0 >= 0x80 }) else {
                    sqlite3_result_value(context, value)
                    return
                }
                sqlite3_result_text(context, PersonMentionStore.plainName(String(decoding: bytes, as: UTF8.self)), -1,
                                    unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            }, nil, nil, nil)
    }

    /// How many dated documents each year has in the volumes whose editors tagged people: what a person's share is of
    /// (row L206, the owner's answer 954), and the years a person's line is drawn through (`ChartLine`, row L176).
    ///
    /// The app can name a person only where a volume's editors tagged them, which 288 of the series' 553 volumes do. Until
    /// row L206 a share was of every dated document of its year, so Stalin stood at 2.1% of 1943, where 622 of that year's
    /// 8,202 documents are in a volume that could have named him, and 175 of them do: 28.1%.
    ///
    /// Few volumes for the years before 1952 tag people. 18,019 documents are dated from 1940 to 1942, and none of them is
    /// in a volume that does, so none of those years is here, and none can say that no document names someone.
    ///
    /// Only documents with a date of their own count, as in ``mentioningDocumentTrajectories(rollupIds:volumeIds:)``, so a
    /// share never passes 100%. `CorpusAnalyticsService.documentTotalsByYear` can't take its place: it counts a document
    /// with no date in the first year its volume covers.
    ///
    /// - Parameter volumeIds: The scope's volumes, or `nil` for every one indexed.
    /// - Returns: The documents, by year. A year with none is left out.
    public func datedDocumentsInTaggedVolumesByYear(volumeIds: [String]? = nil) throws -> [Int: Int] {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT CAST(substr(date_iso, 1, 4) AS INTEGER) AS yr, COUNT(*)
            FROM document_dates
            WHERE date_iso IS NOT NULL AND length(date_iso) >= 4
              AND volume_id IN (SELECT DISTINCT volume_id FROM person_mentions)
              \(Self.volumeScopeClause(scope, alias: "document_dates"))
            GROUP BY yr
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        _ = Self.bindVolumeScope(scope, to: stmt, from: 1)
        var documents: [Int: Int] = [:]
        while try step(stmt) {
            let year = Int(sqlite3_column_int64(stmt, 0))
            guard year > 0 else { continue }
            documents[year] = Int(sqlite3_column_int64(stmt, 1))
        }
        return documents
    }

    /// Count of **dated** documents that mention any member of each rollup, per year — what the
    /// trajectory chart draws (CA-5), and the `% of documents` numerator.
    ///
    /// A person may be mentioned by several refs in one document; this counts each
    /// `(rollup × dated document × year)` at most once (`COUNT(DISTINCT document)`), so the
    /// numerator is a *document* share directly comparable to ``datedDocumentsInTaggedVolumesByYear(volumeIds:)`` —
    /// both dated-only, share ≤ 100%. Documents with no `document_dates` row cannot be placed on
    /// the year axis; the inner join drops them, and the view says so.
    ///
    /// Core join: `person_mentions pm → person_rollup_member m (m.volume_id = pm.volume_id
    /// AND m.ref = pm.person_ref) → document_dates dd (dd.volume_id = pm.volume_id AND
    /// dd.document_id = pm.document_id)`, grouped by `rollup_id, year`.
    ///
    /// - Parameter rollupIds: The rollups to chart. Empty → empty result.
    /// - Returns: `rollupId → (year → distinct-dated-document count)`.
    public func mentioningDocumentTrajectories(rollupIds: [Int], volumeIds: [String]? = nil) throws -> [Int: [Int: Int]] {
        guard !rollupIds.isEmpty else { return [:] }
        let ids = Array(Set(rollupIds))
        let placeholders = ids.map { _ in "?" }.joined(separator: ", ")
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT m.rollup_id,
                   CAST(substr(dd.date_iso, 1, 4) AS INTEGER) AS yr,
                   COUNT(DISTINCT pm.volume_id || '/' || pm.document_id)
            FROM person_mentions pm
            JOIN person_rollup_member m
              ON m.volume_id = pm.volume_id AND m.ref = pm.person_ref
            JOIN document_dates dd
              ON dd.volume_id = pm.volume_id AND dd.document_id = pm.document_id
            WHERE m.rollup_id IN (\(placeholders))
              AND dd.date_iso IS NOT NULL AND length(dd.date_iso) >= 4
              \(Self.volumeScopeClause(scope))
            GROUP BY m.rollup_id, yr
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        for rid in ids { sqlite3_bind_int64(stmt, col, Int64(rid)); col += 1 }
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        var result: [Int: [Int: Int]] = [:]
        while try step(stmt) {
            let rid = Int(sqlite3_column_int64(stmt, 0))
            let year = Int(sqlite3_column_int64(stmt, 1))
            let count = Int(sqlite3_column_int64(stmt, 2))
            guard year > 0 else { continue }
            result[rid, default: [:]][year] = count
        }
        return result
    }

    // MARK: - Person Co-Mention Queries (CA-8)

    /// The focus person's top co-mentioned partners (CA-8 ego network).
    ///
    /// Two DIFFERENT rollups co-occur when a member ref of each is mentioned in the SAME
    /// `(volume_id, document_id)`. This first restricts to the documents that mention the
    /// focus rollup (via `documentKeys(forRollupId:)`'s join), then counts, for every OTHER
    /// rollup, the number of DISTINCT shared documents. The focus rollup itself is excluded
    /// (`m2.rollup_id <> ?`), so a person is never their own partner.
    ///
    /// The self-join is bounded to the focus person's own document set (the inner
    /// `focus_docs` CTE), so it never fans out over the whole corpus — the query cost scales
    /// with the focus person's mention count, not the corpus size. Results are ordered by
    /// shared-document count descending (ties broken by canonical name) and capped at
    /// `limit` — the DISCLOSED top-N bound (decision CA-8-1); there is no silent truncation,
    /// the caller shows the cap.
    ///
    /// - Parameters:
    ///   - rollupId: The focus person's rollup id.
    ///   - limit: Top-N partner cap (the disclosed bound).
    /// - Returns: `(rollupId, canonicalName, sharedDocuments)` partners, most-shared first.
    public func topCoMentionedPeople(forRollupId rollupId: Int,
                                     limit: Int,
                                     volumeIds: [String]? = nil) throws -> [(rollupId: Int, canonicalName: String, sharedDocuments: Int)] {
        // focus_docs: the DISTINCT documents mentioning any member of the focus rollup.
        // Then join every OTHER rollup mentioned in those same documents and count DISTINCT
        // shared documents. COUNT(DISTINCT …) collapses the case where a partner is mentioned
        // by several refs in one document. Scoping `focus_docs` to the volume selection is
        // sufficient — partners are counted only within those same documents (#189-B).
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            WITH focus_docs AS (
                SELECT DISTINCT pm.volume_id, pm.document_id
                FROM person_rollup_member m
                JOIN person_mentions pm
                  ON pm.volume_id = m.volume_id AND pm.person_ref = m.ref
                WHERE m.rollup_id = ?
                  \(Self.volumeScopeClause(scope))
            )
            SELECT m2.rollup_id, r2.canonical_name,
                   COUNT(DISTINCT pm2.volume_id || '/' || pm2.document_id) AS shared
            FROM focus_docs fd
            JOIN person_mentions pm2
              ON pm2.volume_id = fd.volume_id AND pm2.document_id = fd.document_id
            JOIN person_rollup_member m2
              ON m2.volume_id = pm2.volume_id AND m2.ref = pm2.person_ref
            JOIN person_rollup r2 ON r2.rollup_id = m2.rollup_id
            WHERE m2.rollup_id <> ?
            GROUP BY m2.rollup_id
            ORDER BY shared DESC, r2.canonical_name ASC
            LIMIT ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        sqlite3_bind_int64(stmt, col, Int64(rollupId)); col += 1
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        sqlite3_bind_int64(stmt, col, Int64(rollupId)); col += 1
        sqlite3_bind_int64(stmt, col, Int64(limit))
        var results: [(rollupId: Int, canonicalName: String, sharedDocuments: Int)] = []
        while try step(stmt) {
            results.append((rollupId: Int(sqlite3_column_int64(stmt, 0)),
                            canonicalName: columnString(stmt, 1) ?? "",
                            sharedDocuments: Int(sqlite3_column_int64(stmt, 2))))
        }
        return results
    }

    /// Pairwise co-mention counts WITHIN a bounded rollup set (CA-8 partner-partner edges).
    ///
    /// For every unordered pair `(a, b)` with `a < b` drawn from `rollupIds`, counts the
    /// DISTINCT documents that mention BOTH — the partner-partner edges of the ego network.
    /// The self-join is constrained to the given ids on BOTH sides (`m1.rollup_id IN (…)
    /// AND m2.rollup_id IN (…) AND m1.rollup_id < m2.rollup_id`), so it never produces a
    /// full-corpus cartesian product; with the ego bounded to `focus + top-N` (≈ 30 rollups)
    /// this stays small and fast.
    ///
    /// The `m1.rollup_id < m2.rollup_id` predicate emits each unordered pair exactly once
    /// (a < b), so callers never de-duplicate. Pairs sharing no document are absent (no
    /// zero-weight edges).
    ///
    /// - Parameter rollupIds: The bounded rollup set (the ego: focus + partners). Fewer
    ///   than two ids → empty result.
    /// - Returns: `(a, b, sharedDocuments)` with `a < b`, one row per co-occurring pair.
    public func coMentionEdges(amongRollupIds rollupIds: [Int], volumeIds: [String]? = nil) throws -> [(a: Int, b: Int, sharedDocuments: Int)] {
        let ids = Array(Set(rollupIds))
        guard ids.count >= 2 else { return [] }
        let placeholders = ids.map { _ in "?" }.joined(separator: ", ")
        let scope = Self.normalizedScope(volumeIds)
        // Both members joined to person_mentions in the SAME document; the id-set filter on
        // both sides bounds the join to the ego, and rollup_id < rollup_id dedupes to a<b.
        // A shared document lives in one volume (pm2 joins pm1's volume), so filtering pm1 by
        // the volume scope restricts the edges to that scope (#189-B).
        let sql = """
            SELECT m1.rollup_id AS a, m2.rollup_id AS b,
                   COUNT(DISTINCT pm1.volume_id || '/' || pm1.document_id) AS shared
            FROM person_mentions pm1
            JOIN person_mentions pm2
              ON pm2.volume_id = pm1.volume_id AND pm2.document_id = pm1.document_id
            JOIN person_rollup_member m1
              ON m1.volume_id = pm1.volume_id AND m1.ref = pm1.person_ref
            JOIN person_rollup_member m2
              ON m2.volume_id = pm2.volume_id AND m2.ref = pm2.person_ref
            WHERE m1.rollup_id IN (\(placeholders))
              AND m2.rollup_id IN (\(placeholders))
              AND m1.rollup_id < m2.rollup_id
              \(Self.volumeScopeClause(scope, alias: "pm1"))
            GROUP BY m1.rollup_id, m2.rollup_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        for rid in ids { sqlite3_bind_int64(stmt, col, Int64(rid)); col += 1 }
        for rid in ids { sqlite3_bind_int64(stmt, col, Int64(rid)); col += 1 }
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        var results: [(a: Int, b: Int, sharedDocuments: Int)] = []
        while try step(stmt) {
            results.append((a: Int(sqlite3_column_int64(stmt, 0)),
                            b: Int(sqlite3_column_int64(stmt, 1)),
                            sharedDocuments: Int(sqlite3_column_int64(stmt, 2))))
        }
        return results
    }

    /// The two-person co-mention timeline (CA-8 relationship dynamics): the number of
    /// DISTINCT DATED documents mentioning BOTH rollups, bucketed by document year.
    ///
    /// Joins each rollup's members to `person_mentions` in the SAME `(volume, document)`,
    /// then to `document_dates` for the year (first four chars of `date_iso`). Undated
    /// documents (no `document_dates` row, or a short/NULL `date_iso`) cannot be placed on
    /// the year axis and are excluded (disclosed as "co-occurrences in dated documents").
    /// `COUNT(DISTINCT document)` collapses multiple refs of either person in one document,
    /// so each shared document counts once per year.
    ///
    /// - Parameters:
    ///   - rollupA: First rollup id.
    ///   - rollupB: Second rollup id. Equal to `rollupA` → empty (a person is not their own
    ///     relationship).
    /// - Returns: `year → shared-dated-document count`.
    public func coMentionTimeline(rollupA: Int, rollupB: Int, volumeIds: [String]? = nil) throws -> [Int: Int] {
        guard rollupA != rollupB else { return [:] }
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT CAST(substr(dd.date_iso, 1, 4) AS INTEGER) AS yr,
                   COUNT(DISTINCT pm1.volume_id || '/' || pm1.document_id) AS shared
            FROM person_mentions pm1
            JOIN person_mentions pm2
              ON pm2.volume_id = pm1.volume_id AND pm2.document_id = pm1.document_id
            JOIN person_rollup_member m1
              ON m1.volume_id = pm1.volume_id AND m1.ref = pm1.person_ref
            JOIN person_rollup_member m2
              ON m2.volume_id = pm2.volume_id AND m2.ref = pm2.person_ref
            JOIN document_dates dd
              ON dd.volume_id = pm1.volume_id AND dd.document_id = pm1.document_id
            WHERE m1.rollup_id = ? AND m2.rollup_id = ?
              AND dd.date_iso IS NOT NULL AND length(dd.date_iso) >= 4
              \(Self.volumeScopeClause(scope, alias: "pm1"))
            GROUP BY yr
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        sqlite3_bind_int64(stmt, col, Int64(rollupA)); col += 1
        sqlite3_bind_int64(stmt, col, Int64(rollupB)); col += 1
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        var result: [Int: Int] = [:]
        while try step(stmt) {
            let year = Int(sqlite3_column_int64(stmt, 0))
            guard year > 0 else { continue }
            result[year] = Int(sqlite3_column_int64(stmt, 1))
        }
        return result
    }

    // MARK: - Persons Table Queries (Session 41)

    /// Human-readable name for a stored `(volumeId, ref)` correction anchor.
    ///
    /// The corrections manager renders each override by name; the anchor may no longer
    /// resolve (the volume was removed from the index, or a rebuild dropped that person),
    /// in which case this returns `nil` and the caller shows the raw `volumeId/ref`.
    ///
    /// - Parameters:
    ///   - volumeId: The anchor's volume.
    ///   - ref: The anchor's per-volume TEI `ref`.
    /// - Returns: The person's name, or `nil` when the anchor no longer resolves.
    public func personName(volumeId: String, ref: String) throws -> String? {
        let stmt = try prepare("SELECT name FROM persons WHERE volume_id = ? AND ref = ?")
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        guard try step(stmt) else { return nil }
        return columnString(stmt, 0)
    }

    /// Looks up a single person entry by volume and ref.
    ///
    /// Returns `nil` if the persons table has no row for this volume/ref pair
    /// (e.g. the volume has not been indexed yet).
    public func person(forRef ref: String, volumeId: String) throws -> PersonEntry? {
        let sql = """
            SELECT ref, name, description, role, start_year, end_year FROM persons
            WHERE volume_id = ? AND ref = ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        guard try step(stmt) else { return nil }
        let r    = columnString(stmt, 0) ?? ref
        let name = columnString(stmt, 1) ?? ""
        let desc = columnString(stmt, 2)
        return PersonEntry(ref: r, name: name, description: desc,
                           role: columnString(stmt, 3),
                           startYear: columnIntOptional(stmt, 4),
                           endYear: columnIntOptional(stmt, 5))
    }

    /// All person entries for a volume, sorted by name.
    ///
    /// Returns an empty array if the volume has not been indexed or has no persons list.
    public func allPersons(forVolumeId volumeId: String) throws -> [PersonEntry] {
        let sql = """
            SELECT ref, name, description, role, start_year, end_year FROM persons
            WHERE volume_id = ?
            ORDER BY name
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        var results: [PersonEntry] = []
        while try step(stmt) {
            let ref  = columnString(stmt, 0) ?? ""
            let name = columnString(stmt, 1) ?? ""
            let desc = columnString(stmt, 2)
            results.append(PersonEntry(ref: ref, name: name, description: desc,
                                       role: columnString(stmt, 3),
                                       startYear: columnIntOptional(stmt, 4),
                                       endYear: columnIntOptional(stmt, 5)))
        }
        return results
    }

    /// All cross-corpus persons sorted by name, from the materialised `person_rollup` table.
    ///
    /// Reads the precomputed rollup (built by `IndexingPipeline.consolidatePersonRollup`) rather than
    /// grouping live — a cross-corpus rollup over `person_mentions` is too slow for an interactive
    /// load. Phase 0 keys rollups by normalised name with `(volume_id, ref)`-scoped counts (so the
    /// per-volume TEI `ref` can no longer conflate unrelated people); Phase 2 upgrades the builder to
    /// true clustering without changing this read path. Returns an empty array when the rollup hasn't
    /// been built (no indexed volumes, or consolidation hasn't run yet).
    public func allPersonsSortedByName() throws -> [PersonIndexEntry] {
        let sql = """
            SELECT rollup_id, canonical_name, description, mention_count, role, start_year, end_year,
                   volume_count, authority_id, viaf_id
            FROM person_rollup
            ORDER BY canonical_name ASC
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var results: [PersonIndexEntry] = []
        while try step(stmt) {
            let rid   = Int(sqlite3_column_int64(stmt, 0))
            let name  = columnString(stmt, 1) ?? ""
            let desc  = columnString(stmt, 2)
            let count = Int(sqlite3_column_int64(stmt, 3))
            let entry = PersonEntry(ref: "", name: name, description: desc,
                                    role: columnString(stmt, 4),
                                    startYear: columnIntOptional(stmt, 5),
                                    endYear: columnIntOptional(stmt, 6))
            results.append(PersonIndexEntry(entry: entry, mentionCount: count, rollupId: rid,
                                            volumeCount: Int(sqlite3_column_int64(stmt, 7)),
                                            authorityId: columnIntOptional(stmt, 8),
                                            viafId: columnString(stmt, 9)))
        }
        return results
    }

    // MARK: - Terms Table Queries (Session 41)

    /// All glossary term entries for a volume, sorted by term.
    ///
    /// Returns an empty array if the volume has not been indexed or has no terms list.
    public func allTerms(forVolumeId volumeId: String) throws -> [GlossEntry] {
        let sql = """
            SELECT ref, term, definition FROM terms
            WHERE volume_id = ?
            ORDER BY term
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        var results: [GlossEntry] = []
        while try step(stmt) {
            let ref  = columnString(stmt, 0) ?? ""
            let term = columnString(stmt, 1) ?? ""
            let def  = columnString(stmt, 2)
            results.append(GlossEntry(ref: ref, term: term, definition: def))
        }
        return results
    }

    /// Looks up a single glossary term by volume and ref.
    ///
    /// Returns `nil` if not found.
    public func term(forRef ref: String, volumeId: String) throws -> GlossEntry? {
        let sql = """
            SELECT ref, term, definition FROM terms
            WHERE volume_id = ? AND ref = ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, ref)
        guard try step(stmt) else { return nil }
        let r    = columnString(stmt, 0) ?? ref
        let term = columnString(stmt, 1) ?? ""
        let def  = columnString(stmt, 2)
        return GlossEntry(ref: r, term: term, definition: def)
    }

    /// The terms of its volume's list that one document links, each with the volume's definition
    /// and the parts of the document that link it, sorted by term (decisions 172 and 188, index
    /// version 76).
    ///
    /// Read from `term_mentions`, which the index writes from each document's `<gloss>` links and,
    /// for `frus1981-88v16`, the terms its documents name on `@ana`, joined to `terms` for the
    /// definition. A link whose target the volume's list does not hold is stored and not returned.
    /// Empty for a document that links none, and for every document of a volume indexed before
    /// version 76 until its re-index.
    ///
    /// A block that lists the terms a page prints keeps a term whose ``LinkedTerm/parts`` meet the
    /// parts the page prints: a quarter of the document–term pairs are linked only in notes.
    ///
    /// - Parameters:
    ///   - documentId: The document's `xml:id`.
    ///   - volumeId: Its volume.
    /// - Returns: The linked terms, sorted by term.
    public func termsLinked(inDocument documentId: String, volumeId: String) throws -> [LinkedTerm] {
        let sql = """
            SELECT t.ref, t.term, t.definition, m.parts
            FROM term_mentions m
            JOIN terms t ON t.volume_id = m.volume_id AND t.ref = m.term_ref
            WHERE m.volume_id = ? AND m.document_id = ?
            ORDER BY t.term, t.ref
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        bind(stmt, 1, volumeId)
        bind(stmt, 2, documentId)
        var results: [LinkedTerm] = []
        while try step(stmt) {
            let entry = GlossEntry(ref: columnString(stmt, 0) ?? "",
                                   term: columnString(stmt, 1) ?? "",
                                   definition: columnString(stmt, 2))
            let parts = TermMentionParts(rawValue: Int(sqlite3_column_int64(stmt, 3)))
            results.append(LinkedTerm(entry: entry, parts: parts))
        }
        return results
    }

    /// The terms of their volumes' lists that the documents link, keyed `"volumeId/documentId"`, each document's sorted
    /// by term (L52): ``termsLinked(inDocument:volumeId:)`` for many documents in one read, as a collection's
    /// *Abbreviations & Terms* reads them, in chunks of 499 documents, as ``rollupMentions(forDocuments:)`` reads the
    /// people's, by `term_mentions`' primary key. A document that links none is absent.
    ///
    /// - Parameter docs: The documents, as `(volumeId, documentId)` pairs.
    /// - Returns: Each document's linked terms.
    public func termsLinked(
        inDocuments docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: [LinkedTerm]] {
        guard !docs.isEmpty else { return [:] }
        let chunkSize = 499
        var results: [String: [LinkedTerm]] = [:]
        for start in stride(from: 0, to: docs.count, by: chunkSize) {
            let chunk = Array(docs[start..<min(start + chunkSize, docs.count)])
            let placeholders = chunk.map { _ in "(?, ?)" }.joined(separator: ", ")
            let sql = """
                SELECT m.volume_id, m.document_id, t.ref, t.term, t.definition, m.parts
                FROM term_mentions m
                JOIN terms t ON t.volume_id = m.volume_id AND t.ref = m.term_ref
                WHERE (m.volume_id, m.document_id) IN (VALUES \(placeholders))
                ORDER BY t.term, t.ref
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, doc) in chunk.enumerated() {
                bind(stmt, Int32(i * 2 + 1), doc.volumeId)
                bind(stmt, Int32(i * 2 + 2), doc.documentId)
            }
            while try step(stmt) {
                let key = "\(columnString(stmt, 0) ?? "")/\(columnString(stmt, 1) ?? "")"
                let entry = GlossEntry(ref: columnString(stmt, 2) ?? "",
                                       term: columnString(stmt, 3) ?? "",
                                       definition: columnString(stmt, 4))
                let parts = TermMentionParts(rawValue: Int(sqlite3_column_int64(stmt, 5)))
                results[key, default: []].append(LinkedTerm(entry: entry, parts: parts))
            }
        }
        return results
    }

    // MARK: - SQLite Helpers

    /// SQLite's result code for `sql` run on this store's connection, so a test can show that the
    /// connection refuses a write (`SQLITE_READONLY`): the store has no method that writes.
    func resultCode(executing sql: String) -> Int32 {
        sqlite3_exec(db, sql, nil, nil, nil)
    }

    private let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private func prepare(_ sql: String) throws -> OpaquePointer {
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = db.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw PersonMentionError.sqliteError(code: rc, message: msg)
        }
        return s
    }

    /// Steps `stmt` once: `true` for a row, and `false` once there are no more.
    ///
    /// Every read of the store steps here. A step that fails throws. Until row L210 all but the newest reads took it for the
    /// end of the rows, and so for no one: People said that no volume had been indexed, and Person Analytics that two
    /// people are never mentioned together.
    private func step(_ stmt: OpaquePointer) throws -> Bool {
        switch sqlite3_step(stmt) {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        case let code:
            throw PersonMentionError.sqliteError(
                code: code, message: db.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown")
        }
    }

    private func bind(_ stmt: OpaquePointer, _ col: Int32, _ value: String) {
        sqlite3_bind_text(stmt, col, value, -1, TRANSIENT)
    }

    private func columnString(_ stmt: OpaquePointer, _ col: Int32) -> String? {
        guard let ptr = sqlite3_column_text(stmt, col) else { return nil }
        return String(cString: ptr)
    }

    private func columnIntOptional(_ stmt: OpaquePointer, _ col: Int32) -> Int? {
        guard sqlite3_column_type(stmt, col) != SQLITE_NULL else { return nil }
        return Int(sqlite3_column_int64(stmt, col))
    }
}

// MARK: - PersonMentionError

/// Errors thrown by `PersonMentionStore`.
///
/// Version history:
///   1.0 — initial implementation
///   1.1 — 2026-12-23 (row L176, the owner's answer 838): `errorDescription`, the reader's words, which the network of
///         people shows. Foundation's own printed the type's name and the case's number
public enum PersonMentionError: Error, Sendable, ReadableError, CustomStringConvertible {
    case databaseOpenFailed(message: String)
    case sqliteError(code: Int32, message: String)
    /// The index holds no people: none of its volumes lists any, or the people have not been gathered yet (#2210).
    case noPeople

    /// What a reader is shown, as `CrossReferenceError` says it of the cross-references: that the app couldn't read the
    /// people, and what to do about it.
    public var errorDescription: String? {
        String(localized: "personMention.error.read",
               defaultValue: "The app couldn’t read the people in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
    }

    /// The store's own words and SQLite's message, for a log.
    public var description: String {
        switch self {
        case .databaseOpenFailed(let message): "PersonMentionStore: database open failed — \(message)"
        case .sqliteError(let code, let message): "PersonMentionStore: SQLite error \(code) — \(message)"
        case .noPeople: "PersonMentionStore: the index holds no people"
        }
    }
}

// MARK: - Linked terms

/// The parts of a document that link a term, OR'd over the document: `term_mentions.parts`
/// (decision 188, index version 76).
///
/// A `<gloss>` link takes the part of the nearest element that has one: the document's text, its
/// heading, a footnote, or its source note, which holds everything inside it, a note within it
/// included. A note on the heading is the note's part, not the heading's, since from 1955 the
/// source note is a footnote on the heading. An editorial note's own text is the document's text.
/// A term `frus1981-88v16` names on a document's `@ana` is ``annotation``, beside any part that
/// links it. The raw values are the column's, so a reader of the index can test one in SQL
/// (`parts & 8` for the source note).
public struct TermMentionParts: OptionSet, Sendable, Hashable {
    /// The column's value.
    public let rawValue: Int

    /// Makes a set from the column's value.
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// The document's text: everything outside its heading and its notes.
    public static let text = TermMentionParts(rawValue: 1)
    /// The document's heading, outside a note on it.
    public static let heading = TermMentionParts(rawValue: 2)
    /// A note other than the source note, outside it.
    public static let footnote = TermMentionParts(rawValue: 4)
    /// The source note, and everything inside it.
    public static let sourceNote = TermMentionParts(rawValue: 8)
    /// Named on the document's `@ana`, which prints nothing (`frus1981-88v16`).
    public static let annotation = TermMentionParts(rawValue: 16)

    /// Every part a document prints in full, its footnotes with it: all but ``annotation``, which no export prints
    /// (L52). What *Abbreviations & Terms* takes a document to print where it is told nothing of its settings.
    public static let printedInFull: TermMentionParts = [.text, .heading, .footnote, .sourceNote]
}

/// A term one document links: its volume's entry for it, and the parts of the document that link
/// it (decision 188), as ``PersonMentionStore/termsLinked(inDocument:volumeId:)`` reads them.
public struct LinkedTerm: Sendable {
    /// The term and its volume's definition.
    public let entry: GlossEntry
    /// The parts of the document that link it.
    public let parts: TermMentionParts

    /// Makes a linked term from its entry and its parts.
    public init(entry: GlossEntry, parts: TermMentionParts) {
        self.entry = entry
        self.parts = parts
    }
}
