// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - SearchScopeSignature

/// A canonical, locale-free key for the scope a search ran under.
///
/// ## Why a key and not a sentence
/// M-2 needs the scope for two jobs that pull in opposite directions. The appendix must *show* it,
/// which argues for prose; the trail must *compare* it, which prose cannot do — a sentence drifts
/// with locale, so a French iPad and an English Mac would disagree about whether two searches had
/// the same scope, in one synced trail.
///
/// So this emits a key. The appendix renders it through a decoder, and prints it verbatim if
/// decoding ever fails — failing closed to showing exactly what was recorded rather than to a
/// confident mis-description.
///
/// ## Three properties it must have
/// - **Deterministic.** Fixed key order, sorted id lists, no dictionary iteration.
/// - **Locale-free.** No `String(localized:)`, no `.formatted()`, no date formatter honouring a
///   calendar. ISO dates and raw integers only.
/// - **Injective on the volume list.** The list is recorded as a stable hash, never as a count:
///   two different twelve-volume scopes must not collapse into the same signature, or the trail
///   would treat a re-run under a *different* scope as a duplicate — which is precisely the hole
///   M-2 exists to close.
///
/// The hash is truncated SHA-256 over the sorted, newline-joined ids. Truncation is safe here
/// because the consequence of a collision is one de-duplicated trail row, not a wrong answer.
///
/// Version history:
///   1.0 — M-2: initial implementation
///   1.1 — M-2 commit 3: `describe(_:)` — the decoder this type's overview promised, so the
///          method appendix can print a scope as prose without the trail comparing prose
///   1.2 — #1577 lane 1: `semanticSignature(for:)` — a Meaning search inside a document set signs
///          the set, and `describe(_:)` says so
///   1.3 — #1577 lane 4: `layered(_:parameters:base:)` — a layer's signature carries its base as a
///          `base=` part, and `describe(_:)` names the base
///   1.4 — #1577 lane 6: `semanticSignature(rankingInside:)` — a ranking of a list's whole match signs the
///          documents it ranked inside, which no parameter value holds
///   1.5 — plan of record §6g, found in A8: `describe(_:)` quotes a base found by one phrase once, as the row
///          that named it does (`PinnedResultBase.quotable(_:)`); the `base=` part still records it as typed
///   1.6 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public, for the web
///          edition's history and method appendix. Two reads became parameters: `describe(_:resources:locale:)`
///          names a subject from the host's `IndexingResources` where it read the app's subject store, and
///          formats for `locale`; `layered(_:parameters:basePart:)` takes the held base's `base=` part,
///          which the app's `layered(_:parameters:base:)` passes. The quoting rule is ``QueryQuoting``
///   1.7 — 2026-12-13: L124 (#2210) — `describe(_:)` says both faults of a filter by one volume's code for a person,
///          where it called the code a spelling of the name
///   1.8 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.9 — 2026-12-22 (row L170, the owner's answers 822 and 832): a *Documents only* search records that it left out
///          front matter the volumes' editors wrote (`edfront=0`), and `describe(_:)` says what each such search left out;
///          the reader's notes are "research notes"
///   2.0 — 2026-12-22 (row L170, the owner's answer 833): every filter is recorded and named. A Meaning key has a part
///          for each filter that is set, how many of the closest matches they were applied to, and `filters=set` or
///          `filters=none`, which tells it from a row 1.0 or 1.1 wrote; `describe(_:)` says of such a row that its filters
///          were not recorded. A search for one subject records it (`topic=`), and a subject area is named as one
///   2.1 — 2026-12-28 (row L184, the owner's answer 940): ``listsClosestMatches(_:)``, which tells a question's row from
///          one that ranked a held list
///   2.2 — 2026-12-30 (row L194): ``narrowingPhrases(of:resources:locale:)``, for the chart of a search
///   2.3 — 2026-12-31 (row L195, the owner's answer 1042): a search kept to one year says "year 1948", where it said
///          "years 1948"
public enum SearchScopeSignature {

    /// The beginning of every Meaning signature, and the whole of one that 1.0 or 1.1 recorded for a search across the
    /// series (V-5 hybrid page). Deliberately carries NO `mode=`
    /// key: `describe` handles it explicitly below, and any OTHER decoder that only knows the
    /// keyword grammar fails closed and prints it verbatim rather than paraphrasing a semantic
    /// run as a keyword scope.
    public static let semanticRouteSignature = "route=semantic;engine=on-device"

    /// Whether `signature` records a Meaning-route search: one that begins `route=semantic`, as
    /// every signature a Meaning search or a ranking by a question has written does, in this build
    /// and in every earlier one. The method appendix reads its Meaning rows by it
    /// (`QueryMethodAppendix.isSemanticRow`), and a trail row's count by it (#1688,
    /// `SearchHistoryEntry.recordedCount`).
    ///
    /// - Parameter signature: A trail row's `scopeSignature`, or `nil` for one with none.
    /// - Returns: `true` for a Meaning-route signature.
    public static func isMeaningRoute(_ signature: String?) -> Bool {
        signature?.hasPrefix("route=semantic") == true
    }

    /// Whether `signature` records a question whose list is its closest matches: a Meaning-route row with no `base=` part.
    ///
    /// A question that ranked a held list records that part (``layered(_:parameters:basePart:)``). It lists the documents
    /// the list held, so Search's header counts them as results, and a row of the log does too
    /// (``RecordedSearch/countLine(_:scopeSignature:locale:)``). A question asked inside a working corpus has no such part:
    /// its list is the corpus's closest matches.
    ///
    /// - Parameter signature: A trail row's `scopeSignature`, or `nil` for one with none.
    /// - Returns: `true` for a question's own list, in a row of this build or of an earlier one.
    public static func listsClosestMatches(_ signature: String?) -> Bool {
        guard let signature, isMeaningRoute(signature) else { return false }
        return !signature.split(separator: ";").contains { $0.hasPrefix("base=") }
    }

    /// The signature a Meaning search, or a ranking of a held list by a question, records (#1577 lane 1).
    ///
    /// It begins with ``semanticRouteSignature``. Inside a set — an applied working corpus, a project's History scope, a
    /// held list — it adds the set as `docs=`, in the keyword grammar's own form (`<count>/<digest>`, or `empty`): two
    /// Meaning searches of one question inside different sets ranked different documents, and must not sign alike. Then
    /// come the filters (the owner's answer 833), which until 1.1.1 no Meaning row recorded: `filters=none`, or
    /// `filters=set` and a part for each filter that is set (``filterParts(of:route:askedOf:)``).
    ///
    /// Every row has the `filters` part, so a row without it was written by 1.0 or 1.1, on this device or on another that
    /// syncs with it, and ``describe(_:)`` says that its filters were not recorded.
    ///
    /// The beginning is what `QueryMethodAppendix` and ``describe(_:)`` read, in this build and in every earlier one. An
    /// earlier build therefore prints such a row as a Meaning search and passes over the parts it does not know, which is
    /// true as far as it goes; it never reads the row as a keyword search, whose zero would mean a term is absent.
    ///
    /// - Parameters:
    ///   - parameters: The executed search's parameters.
    ///   - route: The route that produced the rows: a search by meaning, or a ranking of a held list.
    ///   - askedOf: How many of the closest matches the filters were applied to, where the ranking held more
    ///     (`SemanticSearchBackend.Disclosure.filtersAskedOf`), or `nil` where they were applied to all of it.
    /// - Returns: The signature.
    public static func semanticSignature(for parameters: SearchParameters, route: ExecutedSearchRoute,
                                         askedOf: Int?) -> String {
        let set = parameters.documentIds.map { ["docs=\(idComponent($0))"] } ?? []
        return ([semanticRouteSignature] + set + filterParts(of: parameters, route: route, askedOf: askedOf))
            .joined(separator: ";")
    }

    /// The signature a ranking of a held list's whole match records (#1577 lane 6): the Meaning route, the documents it
    /// ranked inside as `docs=`, in the form ``semanticSignature(for:route:askedOf:)`` gives a set, and the filters, in its
    /// form too. The filters narrowed the match before it was ranked, so there is no count of matches they were asked of.
    ///
    /// The set is the list's whole match, which no parameter value holds: the gate a search runs with holds the
    /// list's rows, and a whole match of some 200,000 keys there would be read and intersected at every glance at
    /// the parameters. So the ranking signs the set it ranked, once, off the main actor, since the digest sorts the
    /// keys.
    ///
    /// - Parameters:
    ///   - keys: The documents the ranking ranked inside.
    ///   - parameters: The parameters whose filters narrowed the match. Their own document set is not read.
    /// - Returns: The signature.
    public static func semanticSignature(rankingInside keys: [String], filteredBy parameters: SearchParameters) -> String {
        ([semanticRouteSignature, "docs=\(idComponent(keys))"]
            + filterParts(of: parameters, route: .rankedByMeaning(unranked: 0), askedOf: nil))
            .joined(separator: ";")
    }

    /// The parts a Meaning key records its filters by (the owner's answer 833): `filters=none`, or `filters=set`, a part for
    /// each filter that is set, in the keyword key's own form, and `top=` where the filters met only the closest matches.
    ///
    /// **Only what can narrow such a list.** A Meaning search reads neither the fields a keyword search looks in nor its
    /// phrase, prefix and excluded words, and it finds no front matter, which has no vector, so none of those is recorded.
    /// A ranking of a held list is told apart here: it keeps the list's front matter, last, so what became of that is
    /// recorded as it is for a keyword search. Nor is a filter that narrows nothing: an empty exclusion, an empty set of
    /// volumes, or the retired subject tags. A set of documents is what was ranked, not a filter, and is recorded apart.
    ///
    /// **`top=` says how far the filters reached.** The engine ranks first, and the filters are applied to the matches it
    /// lists, so "year 1973" beside a count of 3 means three of the closest hundred, not that three documents of 1973 are
    /// close. The number is the run's own, so a row stays true should the length of the list ever change.
    ///
    /// - Parameters:
    ///   - parameters: The parameters whose filters ran.
    ///   - route: The route that produced the rows.
    ///   - askedOf: How many of the closest matches the filters were applied to, or `nil` where they were applied to every
    ///     document ranked.
    /// - Returns: The parts, in the order they are written.
    private static func filterParts(of parameters: SearchParameters, route: ExecutedSearchRoute,
                                    askedOf: Int?) -> [String] {
        var parts: [String] = []
        if parameters.dateRange != nil { parts.append("dates=\(dateComponent(parameters.dateRange))") }
        if parameters.yearKeys != nil { parts.append("years=\(yearComponent(parameters.yearKeys))") }
        if parameters.volumeIds?.isEmpty == false { parts.append("vols=\(idComponent(parameters.volumeIds))") }
        if parameters.excludeDocumentIds?.isEmpty == false {
            parts.append("exdocs=\(idComponent(parameters.excludeDocumentIds))")
        }
        let area = subjectAreaComponent(parameters)
        if area != "any" { parts.append("subj=\(area)") }
        if let topic = topicPart(parameters) { parts.append(topic) }
        if !parameters.userTagIds.isEmpty { parts.append("utags=\(idComponent(parameters.userTagIds))") }
        if parameters.documentTypeFilter != .all { parts.append("type=\(parameters.documentTypeFilter.signatureToken)") }
        let person = personComponent(parameters)
        if person != "none" { parts.append("person=\(person)") }
        if case .rankedByMeaning = route {
            if !parameters.includeFrontMatter { parts.append("front=0") }
            if leavesOutEditorsFrontMatter(parameters) { parts.append(editorsFrontMatterPart) }
        }
        guard !parts.isEmpty else { return ["filters=none"] }
        if let askedOf { parts.append("top=\(askedOf)") }
        return ["filters=set"] + parts
    }

    /// The signature a search inside a held base records (#1577 lane 4), or `signature` itself
    /// outside one.
    ///
    /// A layer signs as the engine it ran through signs, its `docs=` part describing the gate it ran
    /// inside, the base among it; and it adds `base=`, the base's kind, size and words
    /// (`PinnedResultBase.signaturePart`). Two searches for the same words inside different bases
    /// ranked or found different documents, so they must not sign alike, and the appendix's prose
    /// names the base from this part, which is the only record a browse's base has.
    ///
    /// The part comes last, so a Meaning layer's signature still begins `route=semantic`, which is how
    /// the appendix and every earlier build know a Meaning row; an earlier build passes over the part,
    /// as this one passes over a part it does not know.
    ///
    /// - Parameters:
    ///   - signature: The route's own signature (a Meaning run's), or `nil` for a keyword run, which
    ///     signs ``signature(for:)``.
    ///   - parameters: The executed parameters.
    ///   - basePart: The held base's `base=` part (`PinnedResultBase.signaturePart`), or `nil` outside
    ///     one.
    /// - Returns: The signature to record, or `nil` to let the writer derive the keyword one.
    public static func layered(_ signature: String?, parameters: SearchParameters,
                               basePart: String?) -> String? {
        guard let basePart else { return signature }
        return (signature ?? self.signature(for: parameters)) + ";" + basePart
    }

    /// The signature for `parameters`.
    ///
    /// - Parameter parameters: the executed search's parameters — not the live filter state, which
    ///   may have moved since.
    /// - Returns: a key such as
    ///   `"mode=and;dates=1949-01-01..1952-12-31;years=any;vols=none;docs=none;…"`.
    public static func signature(for parameters: SearchParameters) -> String {
        // Fixed order, written out rather than derived, so a reordering is a visible diff.
        var parts: [String] = []
        parts.append("mode=\(parameters.booleanMode == .or ? "or" : "and")")
        parts.append("dates=\(dateComponent(parameters.dateRange))")
        // #775: the Years facet's set. Two searches differing only in their years must sign
        // differently, or the trail records one row for both and the exported methods appendix
        // describes a scope the numbers did not come from. `nil` and `[]` are distinct: no filter
        // versus a filter that matches nothing.
        parts.append("years=\(yearComponent(parameters.yearKeys))")
        parts.append("vols=\(idComponent(parameters.volumeIds))")
        parts.append("docs=\(idComponent(parameters.documentIds))")
        parts.append("exdocs=\(idComponent(parameters.excludeDocumentIds))")
        // #308: the subject results facet's bucket. Same reason as `years=` above — two searches
        // differing only in their subject scope must sign differently.
        // Signed by the DURABLE key where there is one. Signing the position would make two
        // identical scopes sign differently either side of a data drop, and — worse — two
        // different scopes sign the SAME across one.
        parts.append("subj=\(subjectAreaComponent(parameters))")
        // One subject, which *Find Documents on This Subject* sets. No key recorded it until 1.1.1 (the owner's answer 833).
        // Written only when it is set, so every other search signs as it did.
        if let topic = topicPart(parameters) { parts.append(topic) }
        parts.append("stags=\(idComponent(parameters.subjectTagIds))")
        parts.append("utags=\(idComponent(parameters.userTagIds))")
        parts.append("type=\(parameters.documentTypeFilter.signatureToken)")
        parts.append("person=\(personComponent(parameters))")
        parts.append("phrase=\(parameters.phrase?.isEmpty == false ? "1" : "0")")
        parts.append("prefix=\(parameters.prefixWildcard?.isEmpty == false ? "1" : "0")")
        parts.append("excl=\(parameters.excludedTerms.isEmpty ? "0" : "1")")
        parts.append("text=\(parameters.includeDocumentText ? "1" : "0")")
        parts.append("summ=\(parameters.includeSummaries ? "1" : "0")")
        parts.append("notes=\(parameters.includeNotes ? "1" : "0")")
        parts.append("front=\(parameters.includeFrontMatter ? "1" : "0")")
        // The owner's answer 822: from 1.1.1 *Documents only* leaves out front matter that the volumes' editors wrote. The
        // key says so, because a row is worded when it is printed, and one that 1.0 or 1.1 recorded left out editorial
        // notes alone. Only such a search has the part, so every other search signs as it did; an earlier build passes over
        // it, as it passes over any part it doesn't know. With front matter excluded, `front=0` has said it already.
        if leavesOutEditorsFrontMatter(parameters) { parts.append(editorsFrontMatterPart) }
        parts.append("proj=\(parameters.projectId?.uuidString ?? "none")")
        return parts.joined(separator: ";")
    }

    // MARK: - Components

    /// `nil` and `[]` are DIFFERENT scopes and must not share a token: `IndexingPipeline` reads an
    /// empty `documentIds` as "match nothing" and `nil` as "no constraint".
    private static func idComponent(_ ids: [String]?) -> String {
        guard let ids else { return "none" }
        if ids.isEmpty { return "empty" }
        return "\(ids.count)/\(digest(of: ids))"
    }

    private static func idComponent(_ ids: [String]) -> String {
        ids.isEmpty ? "empty" : "\(ids.count)/\(digest(of: ids))"
    }

    /// The Years facet's set, sorted: `any` with no year chosen, and `none` for a set that holds none, which matches nothing.
    private static func yearComponent(_ years: [String]?) -> String {
        years.map { $0.isEmpty ? "none" : $0.sorted().joined(separator: ",") } ?? "any"
    }

    /// The subject area, by its durable key where it has one, or `any`.
    private static func subjectAreaComponent(_ parameters: SearchParameters) -> String {
        parameters.subjectBucketKey ?? parameters.subjectBucket.map(String.init) ?? "any"
    }

    /// The part that records one subject: `topic=<ref>:<name>`, or `nil` with none. Both halves, because the search finds it
    /// by the ref and then by the name (`SearchService.makeFilters`), and because the name is what the log prints. They are
    /// percent-encoded, as a base's words are, so that nothing in them reads as the key's own punctuation.
    private static func topicPart(_ parameters: SearchParameters) -> String? {
        parameters.subjectRef.map {
            "topic=\(PinnedResultBase.percentEncoded($0)):\(PinnedResultBase.percentEncoded(parameters.subjectName ?? ""))"
        }
    }

    /// Whether a search leaves out the front matter that the volumes' editors wrote and keeps the historical texts:
    /// *Documents only*, with **Include front matter** on.
    private static func leavesOutEditorsFrontMatter(_ parameters: SearchParameters) -> Bool {
        parameters.documentTypeFilter == .documentsOnly && parameters.includeFrontMatter
    }

    /// The part such a search records.
    private static let editorsFrontMatterPart = "edfront=0"

    /// ISO strings straight from the model — never a `DateFormatter`, which honours the locale's
    /// calendar and would give two devices different keys for one range.
    private static func dateComponent(_ range: DateRange?) -> String {
        guard let range else { return "none" }
        return "\(range.earliest ?? "")..\(range.latest ?? "")"
    }

    /// A person filter has two forms and they are not interchangeable: a rollup is the person in every volume, and a
    /// raw ref is one volume's code for them, which the search looks for in every volume. It misses the person where
    /// another volume has another code for them, and finds whoever else has this one (#2210).
    ///
    /// The rollup form keys on the durable `(volumeId, ref)` **anchor** rather than `rollup_id`
    /// (#747 / audit L-38). `rollup_id` is a slot number reassigned from 1 on every rollup rebuild,
    /// so signing with it made this key mean two incompatible things at once: two genuinely
    /// different scopes recorded either side of a merge could sign identically (the same slot,
    /// different people — a false match that silently reuses one result set for the other), while
    /// one unchanged scope re-signed after a rebuild would look like a new scope. The anchor is a
    /// TEI key and does not move, so the signature says what it claims to say.
    ///
    /// A rollup filter with no anchor yet falls back to the id — a first-run capture has not
    /// happened, and an unsigned person filter would be worse than an imprecise one.
    private static func personComponent(_ parameters: SearchParameters) -> String {
        if let anchor = parameters.personAnchor, parameters.personRollupId != nil {
            return "rollup:\(digest(of: [anchor.signatureKey]))"
        }
        if let rollup = parameters.personRollupId { return "rollup:slot:\(rollup)" }
        if let ref = parameters.personRef, !ref.isEmpty { return "ref:\(digest(of: [ref]))" }
        return "none"
    }

    /// Truncated SHA-256 over the sorted, newline-joined ids. Sorted so that member ORDER — which
    /// carries no scope meaning — cannot change the key.
    private static func digest(of ids: [String]) -> String {
        let joined = ids.sorted().joined(separator: "\n")
        let hash = SHA256.hash(data: Data(joined.utf8))
        return hash.compactMap { String(format: "%02x", $0) }.joined().prefix(12).description
    }

    // MARK: - Decoding

    /// Renders a recorded signature as readable prose for the method appendix.
    ///
    /// The inverse direction of the trade-off in this type's overview: the key exists so the trail
    /// can *compare* scopes, and this exists so the appendix can *show* one. It is deliberately
    /// lossy — the volume digest names a count, never the twelve volume ids — because the appendix
    /// states the method, and the signature itself is printed beside it for anyone who needs to
    /// check that two rows really did run under the same scope.
    ///
    /// - Parameters:
    ///   - signature: a string produced by ``signature(for:)``.
    ///   - resources: the host's data files, whose subject vocabulary names a `subj=` part; the app
    ///     passes its bundled ones (`IndexingResources.bundled`). With none, the part is printed as
    ///     recorded.
    ///   - locale: the locale that formats the counts and the list of fields.
    /// - Returns: the phrases describing the scope, or `nil` if `signature` does not parse. `nil`
    ///   is the caller's cue to print the raw key: an appendix that guessed would be describing a
    ///   scope the search did not run under, which is worse than an ugly line.
    public static func describe(_ signature: String, resources: IndexingResources,
                                locale: Locale) -> [String]? {
        if signature.hasPrefix("route=semantic") {
            return meaningPhrases(signature, resources: resources, locale: locale)
        }
        var pairs: [String: String] = [:]
        for part in signature.split(separator: ";") {
            guard let split = part.firstIndex(of: "=") else { return nil }
            pairs[String(part[part.startIndex..<split])] = String(part[part.index(after: split)...])
        }
        // Every signature this type writes carries `mode`. Its absence means the string came from
        // somewhere else — or from a future version — and must not be paraphrased.
        guard pairs["mode"] != nil else { return nil }

        var phrases: [String] = []

        // Fields searched: stated always, because *which* text was searched is method, not a
        // narrowing. A reader cannot infer it from the query.
        let fields = [
            (pairs["text"], String(localized: "appendix.scope.field.text", defaultValue: "document text")),
            (pairs["summ"], String(localized: "appendix.scope.field.summaries", defaultValue: "summaries")),
            // The name Filters has for the notes a reader writes. "Notes" beside "editorial notes only" read as FRUS's own.
            (pairs["notes"], String(localized: "appendix.scope.field.researchNotes", defaultValue: "research notes")),
            (pairs["front"], String(localized: "appendix.scope.field.frontMatter", defaultValue: "front matter"))
        ].compactMap { $0.0 == "1" ? $0.1 : nil }
        if fields.isEmpty {
            phrases.append(String(localized: "appendix.scope.fields.none",
                                  defaultValue: "no fields searched"))
        } else {
            phrases.append(String(localized: "appendix.scope.fields %@",
                                  defaultValue: "searched \(fields.formatted(.list(type: .and).locale(locale)))"))
        }

        if pairs["mode"] == "or" {
            phrases.append(String(localized: "appendix.scope.mode.or", defaultValue: "any term matches"))
        }
        phrases += filterPhrases(pairs, resources: resources, locale: locale)
        if pairs["phrase"] == "1" {
            phrases.append(String(localized: "appendix.scope.phrase", defaultValue: "phrase search"))
        }
        if pairs["prefix"] == "1" {
            phrases.append(String(localized: "appendix.scope.prefix", defaultValue: "words matched by their beginnings"))
        }
        if pairs["excl"] == "1" {
            phrases.append(String(localized: "appendix.scope.excluded", defaultValue: "with excluded terms"))
        }
        if pairs["proj"] != nil, pairs["proj"] != "none" {
            // A search's project limits which of the reader's tags its tag filter offers, and nothing else.
            phrases.append(String(localized: "appendix.scope.project", defaultValue: "your tags limited to one project"))
        }
        // #1577 lane 4: the held list words were found in.
        if let base = pairs["base"], let phrase = basePhrase(base, locale: locale) {
            phrases.append(phrase)
        }
        return phrases
    }

    /// What a Meaning key says: the method, the set it ranked inside, each filter, how far the filters reached, and the held
    /// list it ranked.
    ///
    /// The method comes first, stated rather than decoded as a keyword scope: what the reader must know is that this was not
    /// a term search, so a zero is no term's absence. A part this decoder does not know is passed over, as an earlier build
    /// passes over the ones added since it. A row with no `filters` part was written by 1.0 or 1.1, whenever it was made: it
    /// says that its filters were not recorded, because its silence would read as a search that had none.
    ///
    /// - Parameters:
    ///   - signature: The key.
    ///   - resources: The host's data files.
    ///   - locale: The locale that formats the counts.
    /// - Returns: The phrases, in that order.
    private static func meaningPhrases(_ signature: String, resources: IndexingResources, locale: Locale) -> [String] {
        var pairs: [String: String] = [:]
        for part in signature.split(separator: ";") {
            guard let split = part.firstIndex(of: "=") else { continue }
            pairs[String(part[part.startIndex..<split])] = String(part[part.index(after: split)...])
        }
        var phrases = [String(localized: "appendix.scope.semantic",
                              defaultValue: "ranked by meaning, not by keywords; the search’s words did not have to appear")]
        // #1577 lane 1: the set a Meaning search ranked inside.
        phrases += countPhrase(pairs["docs"],
                               some: { Self.rankedInsidePhrase(documents: $0, locale: locale) },
                               empty: String(localized: "appendix.scope.semantic.within.empty",
                                             defaultValue: "ranked inside a set that held no documents"))
        if pairs["filters"] == nil {
            phrases.append(String(localized: "appendix.scope.semantic.filters.unrecorded",
                                  defaultValue: "its filters, if any, were not recorded"))
        } else {
            let filters = meaningFilterPhrases(pairs, resources: resources, locale: locale)
            phrases += filters
            if !filters.isEmpty, let askedOf = pairs["top"].flatMap(Int.init) {
                phrases.append(askedOfPhrase(askedOf, locale: locale))
            }
        }
        // #1577 lane 4: the held list a ranking ran inside.
        if let base = pairs["base"], let phrase = basePhrase(base, locale: locale) { phrases.append(phrase) }
        return phrases
    }

    /// The filters of a Meaning list, in the keyword row's own words. The log says a row's by this, and a working corpus
    /// saved from the list says them by it too (`ResultSetScope.narrowing`), so that the two describe one search alike.
    ///
    /// - Parameters:
    ///   - pairs: The key's parts. The set it ranked inside is not read: each caller has its own words for that.
    ///   - resources: The host's data files.
    ///   - locale: The locale that formats the counts.
    /// - Returns: The phrases; none when no filter was set.
    static func meaningFilterPhrases(_ pairs: [String: String], resources: IndexingResources,
                                     locale: Locale) -> [String] {
        var filters = pairs
        filters["docs"] = nil
        var phrases = filterPhrases(filters, resources: resources, locale: locale)
        // Only a ranking of a held list records this. *Documents only* has said it already.
        if pairs["front"] == "0", pairs["type"] != DocumentTypeFilter.documentsOnly.signatureToken {
            phrases.append(String(localized: "appendix.scope.semantic.noFrontMatter",
                                  defaultValue: "leaving out all front matter"))
        }
        return phrases
    }

    /// What narrowed which documents a search looked in, each filter in the log's own words and order. The saved files of a
    /// chart that counts those documents say so by it (`CorpusAnalyticsExport.CountedSet`, row L194).
    ///
    /// The search's words aren't among them, nor where in a document it looked for them. Nor is the set of documents it ran
    /// inside, which the caller names.
    ///
    /// - Parameters:
    ///   - parameters: The search.
    ///   - resources: The host's data files, which name a subject area.
    ///   - locale: The locale that formats the days and the counts.
    /// - Returns: The phrases; none for a search that nothing narrowed.
    public static func narrowingPhrases(of parameters: SearchParameters, resources: IndexingResources,
                                        locale: Locale) -> [String] {
        var pairs: [String: String] = [:]
        for part in signature(for: parameters).split(separator: ";") {
            guard let split = part.firstIndex(of: "=") else { continue }
            pairs[String(part[..<split])] = String(part[part.index(after: split)...])
        }
        return meaningFilterPhrases(pairs, resources: resources, locale: locale)
    }

    /// "filters applied only to the 100 closest matches" (the owner's answer 833), which ends the filters of a Meaning search
    /// that ranked more than it listed.
    ///
    /// - Parameters:
    ///   - count: How many of the closest matches the filters were applied to.
    ///   - locale: The locale that groups the count.
    /// - Returns: The phrase.
    static func askedOfPhrase(_ count: Int, locale: Locale) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "appendix.scope.semantic.filters.askedOf.one",
                        defaultValue: "filters applied only to the closest match"),
            many: String(localized: "appendix.scope.semantic.filters.askedOf.many",
                         defaultValue: "filters applied only to the %@ closest matches"),
            locale: locale)
    }

    /// Each filter of a key, in the log's words and order: a keyword row's, and since 1.1.1 a Meaning row's (the owner's
    /// answer 833), which has a part only for a filter that is set.
    ///
    /// - Parameters:
    ///   - pairs: The key's parts.
    ///   - resources: The host's data files, which name a subject area.
    ///   - locale: The locale that formats the days and the counts.
    /// - Returns: The phrases; none when no filter was set.
    private static func filterPhrases(_ pairs: [String: String], resources: IndexingResources,
                                      locale: Locale) -> [String] {
        var phrases: [String] = []
        if let dates = pairs["dates"], dates != "none" {
            phrases.append(datesPhrase(dates, locale: locale))
        }
        // #775: the year set, named rather than counted — which years were kept is the finding,
        // and an appendix reading "2 years" would leave a reader unable to reproduce the search.
        if let years = pairs["years"], years != "any" {
            if years == "none" {
                phrases.append(String(localized: "appendix.scope.years.none",
                                      defaultValue: "no years selected"))
            } else if !years.contains(",") {
                // One year read "years 1948" (row L195, the owner's answer 1042).
                phrases.append(String(localized: "appendix.scope.years.one %@", defaultValue: "year \(years)"))
            } else {
                phrases.append(String(localized: "appendix.scope.years %@",
                                      defaultValue: "years \(years.replacingOccurrences(of: ",", with: ", "))"))
            }
        }
        // #308: the subject narrowing, NAMED rather than numbered. The signature stores a bucket
        // id because that is what makes two scopes comparable, but an appendix exists to let
        // someone REPRODUCE the search, and a positional index into an artifact they do not have
        // is not reproducible. Falls back to the id only when the vocabulary cannot name it.
        // A subject AREA, and named as one since 1.1.1, because 45 of the 106 areas have the name of a subject in them, and
        // the log names one subject too.
        if let area = pairs["subj"], area != "any" {
            let vocabulary = resources.documentSubjects()?.bucketVocabulary
            // The component is a durable pair key on anything recent, and a bare position only on
            // a signature written before this shipped.
            let named = (vocabulary?.id(forKey: area) ?? Int(area))
                .flatMap { vocabulary?.label(at: $0) }
            phrases.append(String(localized: "appendix.scope.subjectArea %@",
                                  defaultValue: "subject area \(named ?? area)"))
        }
        if let topic = pairs["topic"] {
            phrases.append(String(localized: "appendix.scope.oneSubject %@",
                                  defaultValue: "subject \(topicName(topic, resources: resources))"))
        }
        phrases += countPhrase(pairs["vols"],
                               some: { CountCopy.phrase($0,
                                                         one: String(localized: "appendix.scope.volumes.one",
                                                                     defaultValue: "%@ volume"),
                                                         many: String(localized: "appendix.scope.volumes.many",
                                                                      defaultValue: "%@ volumes"),
                                                         locale: locale) },
                               empty: String(localized: "appendix.scope.volumes.empty",
                                             defaultValue: "no volumes selected"))
        phrases += countPhrase(pairs["docs"],
                               some: { CountCopy.phrase($0,
                                                         one: String(localized: "appendix.scope.documents.one",
                                                                     defaultValue: "%@ document"),
                                                         many: String(localized: "appendix.scope.documents.many",
                                                                      defaultValue: "%@ documents"),
                                                         locale: locale) },
                               empty: String(localized: "appendix.scope.documents.empty",
                                             defaultValue: "no documents selected"))
        phrases += countPhrase(pairs["exdocs"],
                               some: { CountCopy.phrase($0,
                                                         one: String(localized: "appendix.scope.excludedDocuments.one",
                                                                     defaultValue: "%@ document excluded"),
                                                         many: String(localized: "appendix.scope.excludedDocuments.many",
                                                                      defaultValue: "%@ documents excluded"),
                                                         locale: locale) },
                               empty: nil)
        phrases += countPhrase(pairs["stags"],
                               some: { CountCopy.phrase($0,
                                                         one: String(localized: "appendix.scope.subjectTags.one",
                                                                     defaultValue: "%@ subject tag"),
                                                         many: String(localized: "appendix.scope.subjectTags.many",
                                                                      defaultValue: "%@ subject tags"),
                                                         locale: locale) },
                               empty: nil)
        phrases += countPhrase(pairs["utags"],
                               some: { String(localized: "appendix.scope.userTags %lld",
                                              defaultValue: "\($0) of your tags", locale: locale) },
                               empty: nil)

        if let type = typePhrase(pairs) { phrases.append(type) }
        if let person = pairs["person"], person != "none" {
            phrases.append(person.hasPrefix("rollup:")
                           ? String(localized: "appendix.scope.person.rollup",
                                    defaultValue: "filtered to one person")
                           : String(localized: "appendix.scope.person.ref",
                                    defaultValue: "filtered by one volume’s code for a person, which can miss that person in other volumes and include other people"))
        }
        return phrases
    }

    /// The name of the one subject a `topic` part records: the name it was searched by, or for a part without one, the name
    /// the host's vocabulary has for its ref, or the ref.
    private static func topicName(_ component: String, resources: IndexingResources) -> String {
        let halves = component.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
            .map { String($0).removingPercentEncoding ?? String($0) }
        if halves.count == 2, !halves[1].isEmpty { return halves[1] }
        let ref = halves.first ?? component
        return resources.documentSubjects()?.subjectVocabulary.first { $0.ref == ref }?.name ?? ref
    }

    /// What a filter by document type kept, from the signature's `type` part and the two that say what became of front
    /// matter; `nil` with no such filter.
    ///
    /// *Documents only* says what it left out, because that differs from one version to the next (the owner's answers 822
    /// and 832): editorial notes alone in 1.0 and 1.1, which record no `edfront`, and the editors' own front matter as well
    /// since. The text a reader meets a year later has to be true of the search that ran.
    private static func typePhrase(_ pairs: [String: String]) -> String? {
        switch pairs["type"] {
        case "documents" where pairs["front"] == "0":
            return String(localized: "appendix.scope.type.documents.noFrontMatter",
                          defaultValue: "documents only, leaving out editorial notes and all front matter")
        case "documents" where pairs["edfront"] == "0":
            return String(localized: "appendix.scope.type.documents.noEditorsFrontMatter",
                          defaultValue: "documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote")
        case "documents":
            return String(localized: "appendix.scope.type.documents.noEditorialNotes",
                          defaultValue: "documents only, leaving out editorial notes")
        case "editorial":
            return String(localized: "appendix.scope.type.editorial", defaultValue: "editorial notes only")
        default:
            return nil
        }
    }

    /// The date filter's days, written out ("dated June 1, 1948, to May 31, 1949", the owner's wording in row *1.1's
    /// copy pass*, answer 376), from the signature's `yyyy-MM-dd..yyyy-MM-dd`, which the CSV's `scope_signature` column
    /// keeps as stored. Each day is written as `locale` writes a long date; one written with a comma before its year
    /// takes another after it when the phrase goes on, as American usage pairs them. A part with a missing or unreadable
    /// day is printed as recorded (`appendix.scope.dates %@`), since a search's filter always holds both days.
    ///
    /// - Parameters:
    ///   - component: The signature's `dates` part.
    ///   - locale: The locale that writes the days.
    /// - Returns: The phrase.
    static func datesPhrase(_ component: String, locale: Locale) -> String {
        let ends = component.components(separatedBy: "..")
        guard ends.count == 2, let start = longDay(ends[0], locale: locale), let end = longDay(ends[1], locale: locale)
        else {
            return String(localized: "appendix.scope.dates %@", defaultValue: "dated \(component)")
        }
        if ends[0] == ends[1] {
            return String(localized: "appendix.scope.dates.day %@", defaultValue: "dated \(start)")
        }
        let opening = start.hasSuffix(", \(Self.year(ofDay: ends[0], locale: locale))") ? start + "," : start
        return String(localized: "appendix.scope.dates.range %@ %@", defaultValue: "dated \(opening) to \(end)")
    }

    /// A `yyyy-MM-dd` day as `locale` writes a long date ("June 1, 1948"), read in UTC so that no zone moves it; `nil`
    /// for a string that names no day.
    private static func longDay(_ day: String, locale: Locale) -> String? {
        let utc = TimeZone(secondsFromGMT: 0)!
        guard let date = DateRange.firstMoment(ofDay: day, in: utc) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return date.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: calendar,
                                               timeZone: utc))
    }

    /// The year of a `yyyy-MM-dd` day as `locale` writes a year alone ("1948").
    private static func year(ofDay day: String, locale: Locale) -> String {
        Int(day.prefix(4))?.formatted(.number.grouping(.never).locale(locale)) ?? String(day.prefix(4))
    }

    /// "inside the closest matches of a Meaning search for “how did the embassy…” (100 documents)":
    /// what the appendix says of a layer's base, from its `base=` part (#1577 lane 4), or `nil` for a
    /// part it cannot read, which an appendix would rather leave out than guess at. The words or the
    /// question are quoted as the row that named the base quotes them (`PinnedResultBase.quotable(_:)`),
    /// so a part recorded `%22offset%20agreement%22` reads “offset agreement”, in a row recorded before
    /// that rule as in one recorded since.
    ///
    /// - Parameters:
    ///   - component: The part's value: kind, size and percent-encoded words, `:`-separated.
    ///   - locale: The locale that groups the size.
    /// - Returns: The phrase, or `nil`.
    private static func basePhrase(_ component: String, locale: Locale) -> String? {
        let fields = component.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard fields.count == 3, let count = Int(fields[1]) else { return nil }
        let text = String(fields[2]).removingPercentEncoding ?? String(fields[2])
        let documents = CountCopy.documents(count, locale: locale)
        switch fields[0] {
        case "meaning":
            return String(format: String(localized: "appendix.scope.base.meaning %@ %@",
                                         defaultValue: "inside the closest matches of a Meaning search for “%2$@” (%1$@)"),
                          documents, QueryQuoting.quotable(text))
        case "keywords":
            return String(format: String(localized: "appendix.scope.base.keywords %@ %@",
                                         defaultValue: "inside the results of a keyword search for “%2$@” (%1$@)"),
                          documents, QueryQuoting.quotable(text))
        case "browse":
            guard !text.isEmpty else {
                return String(format: String(localized: "appendix.scope.base.browse.unnamed %@",
                                             defaultValue: "inside the results of a browse (%@)"),
                              documents)
            }
            return String(format: String(localized: "appendix.scope.base.browse %@ %@",
                                         defaultValue: "inside the results of a browse of %2$@ (%1$@)"),
                          documents, text)
        default:
            return nil
        }
    }

    /// "ranked inside a set of 212 documents, not across the whole series" — what the appendix
    /// says of a Meaning search that ran inside a document set.
    ///
    /// - Parameters:
    ///   - documents: The set's size as the signature recorded it.
    ///   - locale: The locale that groups the size.
    /// - Returns: The phrase.
    private static func rankedInsidePhrase(documents: Int, locale: Locale) -> String {
        String(format: String(localized: "appendix.scope.semantic.within %@",
                              defaultValue: "ranked inside a set of %@, not across the whole series"),
               CountCopy.documents(documents, locale: locale))
    }

    /// Renders a `count/digest`, `empty` or `none` component. `none` is no constraint and yields
    /// nothing; `empty` is a real — and pathological — scope, so it gets a phrase where one is
    /// supplied. A malformed count yields nothing rather than a `0`, which would read as a fact.
    private static func countPhrase(_ component: String?,
                                    some: (Int) -> String,
                                    empty: String?) -> [String] {
        guard let component, component != "none" else { return [] }
        if component == "empty" { return empty.map { [$0] } ?? [] }
        guard let slash = component.firstIndex(of: "/"),
              let count = Int(component[component.startIndex..<slash]) else { return [] }
        return [some(count)]
    }
}

// MARK: - DocumentTypeFilter + signature

extension DocumentTypeFilter {

    /// A stable, non-localized token. The raw value is not used directly so that renaming a case
    /// for display cannot silently change every recorded signature.
    public var signatureToken: String {
        switch self {
        case .all: "all"
        case .documentsOnly: "documents"
        case .editorialNotesOnly: "editorial"
        }
    }
}

// MARK: - QueryQuoting

/// How the record's prose quotes the words a search was found by.
///
/// Version history:
///   1.0 — #1577 lane 4, plan of record §6g and #1761: initial implementation, as
///          `PinnedResultBase.quotable(_:)` in the app's `Search/SearchLayering.swift`
///   1.1 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public, unchanged, with
///          the method appendix that quotes by it; `PinnedResultBase.quotable(_:)` forwards here
public enum QueryQuoting {

    /// The words to print between the quotation marks for `query`: a query that is one phrase, between
    /// two double quotation marks (`FTS5InlineQueryParser.isDoubleQuotationMark(_:)`): straight, curly,
    /// low-9, fullwidth or a guillemet, at either end, is quoted once, without its own marks. Any other
    /// query keeps its marks, since they say what ran: a phrase beside a word or a prefix
    /// (`"wheat" embarg*`), two phrases, a mark left open, or an empty pair. A single mark is none, as
    /// the grammar gives it no meaning.
    ///
    /// The app's `PinnedResultBase.quotable(_:)` says where the rule is used.
    ///
    /// - Parameter query: The words or question as typed, trimmed, as a submitted query is.
    /// - Returns: The words to print between the quotation marks.
    public static func quotable(_ query: String) -> String {
        let isMark = FTS5InlineQueryParser.isDoubleQuotationMark
        guard let first = query.first, let last = query.last, isMark(first), isMark(last) else { return query }
        let phrase = query.dropFirst().dropLast()
        let words = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty, !phrase.contains(where: isMark) else { return query }
        return words
    }
}
