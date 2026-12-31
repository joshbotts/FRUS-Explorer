// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SearchFilterField

/// A filter the macOS Search window's token row can show (UI review M-4, design option 3a).
///
/// Seven fields, in the order they are offered and displayed. The order is **fixed**, not
/// most-recently-used: a seven-item menu that rearranges itself under the reader's hand costs
/// them the position they just learned, and a token row whose tokens move when a value changes is
/// harder to read than one where Date is always first. (The design brief asks for
/// recently-used-first; this is the one place it is not followed, and it is a one-line change if
/// the owner disagrees.)
enum SearchFilterField: String, CaseIterable, Identifiable, Sendable {
    case date
    case years
    case volume
    case person
    case tags
    case type
    case frontMatter
    case subject
    /// ONE subject, from the Subject Explorer (#1023) — finer than `subject`, which is a
    /// `(category, subcategory)` area holding ~4.6 of them; so this token reads *Subject* and that
    /// one *Subject area* (#1905), the names the index's area chip uses.
    /// A sibling case rather than a second meaning for `subject`, because the two filters coexist:
    /// a reader can narrow to an area from the results facet and to a subject from the explorer,
    /// and a single two-valued token would show one of them while the other filtered silently. That
    /// is the failure this whole row exists to prevent.
    case topic

    var id: String { rawValue }

    /// The field name shown at the head of a token and in the + Filter menu.
    var displayName: String {
        switch self {
        case .date:        return String(localized: "search.token.field.date", defaultValue: "Date")
        case .years:       return String(localized: "search.token.field.years", defaultValue: "Years")
        case .volume:      return String(localized: "search.token.field.volume", defaultValue: "Volume")
        case .person:      return String(localized: "search.token.field.person", defaultValue: "Person")
        case .tags:        return String(localized: "search.token.field.tags", defaultValue: "Tags")
        case .type:        return String(localized: "search.token.field.type", defaultValue: "Type")
        case .frontMatter: return String(localized: "search.token.field.frontMatter",
                                         defaultValue: "Front matter")
        case .subject:     return String(localized: "search.token.field.subject",
                                         defaultValue: "Subject area")
        case .topic:       return String(localized: "search.token.field.topic",
                                         defaultValue: "Subject")
        }
    }

    /// Where this field is actually edited in this codebase.
    ///
    /// **This distinction is a finding, not a detail.** The design says every token "reopens that
    /// same editor", which reads as though all seven have one. Measured against
    /// `SearchFilterView.swift`, they do not: four are sections of the Advanced popover
    /// (`dateRangeSection:381`, `customScopeSection:718` + the volume picker, `personSection:447`,
    /// `userTagsSection:546`), two become inline menus once their duplicate popover controls are
    /// removed, and **Years has no editor anywhere** — `facetYearKeys` is written only by the facet
    /// panel and by `syncToFilterVM`. A Years token drawn with an edit chevron would be a control
    /// that promises an editor the app does not have, which is the defect class this whole review
    /// keeps finding. So it points at the facet panel, which is where a year set comes from.
    var editor: Editor {
        switch self {
        case .type, .frontMatter: return .inlineMenu
        // Subjects joins Years as facet-panel-only: the Advanced popover has no subject control,
        // and #308 deliberately did not add one — the bucket is chosen from a breakdown of THIS
        // result set, which a standing filter list cannot show.
        case .years, .subject:    return .facetPanel
        // The explorer is the only place a topic filter comes from, and it is a browse surface
        // rather than a control on this query — so the token clears rather than reopens, which is
        // what `.none` means here.
        case .topic:              return .elsewhere
        case .date, .volume, .person, .tags: return .advancedPopover
        }
    }

    /// How a token's value is changed.
    enum Editor: Sendable {
        /// A menu on the token itself — the field has few enough values to list.
        case inlineMenu
        /// The Advanced popover, which holds this field's only editor.
        case advancedPopover
        /// The facet panel, the only producer of this field's value.
        case facetPanel
        /// No editor anywhere in the app: the value's only producer is a separate browse surface,
        /// so the token can say what is filtering and clear it, but has nowhere to reopen.
        ///
        /// Deliberately explicit rather than reusing `facetPanel` and pointing somewhere the value
        /// does not come from — the doc above records that "a token that promises an editor the app
        /// does not have" is the defect class this review kept finding, and quietly mislabelling
        /// this one would be that defect with a different label.
        case elsewhere
    }
}

// MARK: - SearchFilterToken

/// One active filter, as the token row draws it.
struct SearchFilterToken: Identifiable, Equatable, Sendable {
    /// Which filter this is.
    let field: SearchFilterField
    /// The value, already localized and short enough for a capsule.
    let value: String

    var id: String { field.rawValue }
}

// MARK: - SearchFilterTokens

/// The token row's contents, derived from search state rather than stored beside it.
///
/// ## Why this is a projection and not a model
/// Every filter producer in the app — the facet panel's narrowing, the Advanced popover's live
/// edits, a `pendingSearch` hand-off, a recalled saved search, an applied working corpus — already
/// writes `SearchParameters`. A parallel token model would be a second place for the same fact,
/// and the two would eventually disagree; the disagreement would look like a filter that is in
/// force with nothing on screen saying so, which is #775 exactly.
///
/// ## The honesty problem this type exists to make impossible
/// The design's at-rest caption states the whole default in words — *"no filters — all types,
/// front matter included, everything indexed"* — and that sentence is what licenses removing the
/// always-visible Type chips. **It is also a claim that can be false,** in two ways. It's a keyword
/// search's default and no other search's, so the caption is told what the search covers
/// (``Coverage``, #2385). And `SearchParameters` carries narrowings that none of the seven tokens
/// represent:
///
/// - `documentIds` — an applied working corpus, a project History gate, or both intersected
/// - `phrase`, `excludedTerms`, `prefixWildcard` — set in the Advanced popover
///
/// With any of those in force the corpus is emphatically not "everything indexed". So the caption
/// is not a constant: ``residualNarrowings(parameters:)`` names what the tokens cannot, and the
/// row says *that* instead. `MacSearchViewModel.activeFilterSummary` already enumerates the same
/// set for the Advanced button's tint — it covers everything here **except** `documentTypeFilter`
/// and `includeFrontMatter`, which today have their own always-visible row and, after this change,
/// have tokens.
///
/// Version history:
///   1.0 — M-4 / design option 3a
///   1.1 — 2026-12-22 (row L170, the owner's answer 832): the Type token takes its value's name from Search
///   1.2 — 2026-12-28 (row L184, #2385): the caption says what the search on screen covers (``Coverage``). It had a keyword
///          search's sentence over every search, so over a Meaning search it said "front matter included, everything
///          indexed", which such a search never finds and isn't limited to
///   1.3 — 2026-12-30 (row L196, the owner's answer 1035): **+ Filter** leaves *Front matter* out for a question to the whole
///          series, and its help says what it offers
enum SearchFilterTokens {

    /// The label strings the view model already computes, passed in so this stays a pure function.
    ///
    /// Each is `nil` exactly when its filter is inactive, which is the same predicate the shipped
    /// `filterRow` used for `isActive` — so a token appears under precisely the conditions a chip
    /// showed a value before.
    struct Labels: Equatable, Sendable {
        var date: String?
        var years: String?
        var volume: String?
        var person: String?
        var tags: String?

        init(date: String? = nil, years: String? = nil, volume: String? = nil,
             person: String? = nil, tags: String? = nil) {
            self.date = date
            self.years = years
            self.volume = volume
            self.person = person
            self.tags = tags
        }
    }

    /// Every filter currently narrowing the search, as tokens.
    ///
    /// - Parameters:
    ///   - parameters: The executed search parameters.
    ///   - labels: The view model's computed labels.
    /// - Returns: Tokens in `SearchFilterField.allCases` order — stable, so a token does not move
    ///   when a different one's value changes.
    static func tokens(parameters: SearchParameters, labels: Labels) -> [SearchFilterToken] {
        SearchFilterField.allCases.compactMap { field in
            value(for: field, parameters: parameters, labels: labels)
                .map { SearchFilterToken(field: field, value: $0) }
        }
    }

    /// The fields with no token, which are what the + Filter menu can still add.
    ///
    /// - Parameters:
    ///   - parameters: The executed search parameters.
    ///   - labels: The view model's computed labels.
    ///   - coverage: What the search covers. A question to the whole series never finds front matter, so there that filter would
    ///     do nothing, and isn't offered (row L196, the owner's answer 1035). Over a held list it counts: the list may hold front
    ///     matter.
    /// - Returns: The fields, in `SearchFilterField.allCases` order.
    static func addableFields(parameters: SearchParameters, labels: Labels, over coverage: Coverage) -> [SearchFilterField] {
        let active = Set(tokens(parameters: parameters, labels: labels).map(\.field))
        return SearchFilterField.allCases.filter { field in
            if field == .frontMatter, coverage == .meaning { return false }
            // A field with no editor cannot be ADDED from here, only removed once something else
            // set it. Listing it would put a permanently disabled row in the + Filter menu, which
            // is the "promises an editor the app does not have" defect this file already names —
            // the same defect, wearing a disabled state instead of a broken one.
            return field.editor != .elsewhere && !active.contains(field)
        }
    }

    /// The displayed value for one field, or `nil` when that field is at its default.
    ///
    /// **A default is an absence, uniformly.** Type shows a token only away from `.all`, and front
    /// matter only when excluded — the same rule every other field already followed, which is what
    /// makes "no token means the default" true rather than true-except-for-two.
    ///
    /// ## Why "default" here means `.all` and not the user's Settings preference
    /// `MacSearchViewModel.init` seeds `documentTypeFilter` from `SearchDefaults`, so a reader who
    /// has set "Editorial notes only" in Settings opens a **fresh** Search window already carrying
    /// a Type token they did not create. That looks wrong for a row whose premise is "these are the
    /// filters you applied", and the obvious repair — show the token only when the value differs
    /// from `SearchDefaults.documentTypeFilter` — is worse, in two ways that this file's own
    /// invariants make plain:
    ///
    /// - The search **is** narrowed. Hiding the token would put an in-force filter on screen
    ///   nowhere, for exactly the readers who set the preference, while
    ///   ``atRestCaption(parameters:)`` went on saying "all types". That is #775 with a new coat.
    /// - The remove button would stop removing. `×` resets Type to `.all`; if the token's
    ///   visibility keyed on the Settings default, a reader whose default is "Editorial notes only"
    ///   would press `×` and watch the token stay — a control that moves and changes nothing.
    ///
    /// So the token is telling the truth, and the surprise is the preference, not the row.
    static func value(for field: SearchFilterField,
                      parameters: SearchParameters,
                      labels: Labels) -> String? {
        switch field {
        case .date:   return labels.date
        case .years:  return labels.years
        case .volume: return labels.volume
        case .person: return labels.person
        case .tags:   return labels.tags
        case .type:
            guard parameters.documentTypeFilter != .all else { return nil }
            return parameters.documentTypeFilter.searchName
        case .frontMatter:
            guard !parameters.includeFrontMatter else { return nil }
            return String(localized: "search.token.frontMatter.excluded", defaultValue: "excluded")
        case .subject:
            // The durable key wins: after a data drop the stored position may name a different
            // subject, and a token is a claim about what is filtering right now.
            let live = parameters.subjectBucketKey
                .flatMap { DocumentSubjectStore.shared?.bucketVocabulary.id(forKey: $0) }
            guard let bucket = live ?? parameters.subjectBucket else { return nil }
            // A bucket the vocabulary cannot name still produces a token. The whole point of this
            // row is that no filter is in force without something on screen saying so, and an
            // unnameable bucket is the case where that matters most.
            return DocumentSubjectStore.shared?.bucketVocabulary.label(at: bucket)
                ?? String(localized: "search.token.subject.unknown", defaultValue: "filtered")
        case .topic:
            guard parameters.subjectRef != nil else { return nil }
            // The STORED name, not a re-resolution. After an upstream re-mint the ref no longer
            // resolves, and a token that disappeared at exactly that moment would leave a filter
            // in force with nothing on screen naming it.
            return parameters.subjectName
                ?? String(localized: "search.token.topic.unknown", defaultValue: "filtered")
        }
    }

    /// What the + Filter menu offers, at the pointer and for VoiceOver: the fields ``addableFields(parameters:labels:over:)`` has
    /// for a search that no filter narrows yet.
    ///
    /// - Parameter coverage: What the search covers.
    static func addHelp(over coverage: Coverage) -> String {
        coverage == .meaning
            ? String(localized: "search.token.add.help.meaning",
                     defaultValue: "Add a filter: date, years, volume, person, tags, type, or subject area")
            : String(localized: "search.token.add.help.v2",
                     defaultValue: "Add a filter: date, years, volume, person, tags, type, front matter, or subject area")
    }

    // MARK: - Honesty

    /// A narrowing that is in force and that no token can show.
    enum Residual: String, CaseIterable, Sendable {
        /// An applied working corpus and/or a project gate — `parameters.documentIds`.
        case documentScope
        /// Project Focus "only new" — `parameters.excludeDocumentIds`, a `NOT IN` over every
        /// document the reader has already engaged with. Named by **nothing** in the window before
        /// this: it is not a filter anyone set from here, it produces no token, and the volume
        /// token that always accompanies it describes a different narrowing entirely.
        case projectExclusion
        /// An exact-phrase constraint.
        case phrase
        /// Excluded terms.
        case excludedTerms
        /// A prefix wildcard.
        case prefixWildcard

        /// How the at-rest line names it.
        var displayName: String {
            switch self {
            case .documentScope:
                return String(localized: "search.token.residual.scope",
                              defaultValue: "a document scope")
            case .projectExclusion:
                return String(localized: "search.token.residual.exclusion",
                              defaultValue: "documents you have already read")
            case .phrase:
                return String(localized: "search.token.residual.phrase", defaultValue: "a phrase")
            case .excludedTerms:
                return String(localized: "search.token.residual.excluded",
                              defaultValue: "excluded terms")
            case .prefixWildcard:
                return String(localized: "search.token.residual.prefix",
                              defaultValue: "a prefix wildcard")
            }
        }
    }

    /// Narrowings in force that the seven tokens cannot represent.
    ///
    /// These all live in the Advanced popover, which is why the row's answer is to name them and
    /// point there rather than to grow four more tokens: a token whose editor is a popover section
    /// the reader must scroll to find is not obviously better than a sentence saying so.
    static func residualNarrowings(parameters: SearchParameters) -> [Residual] {
        var found: [Residual] = []
        if parameters.documentIds != nil            { found.append(.documentScope) }
        // **Non-empty, not non-nil**, and the asymmetry is the pipeline's own: "an empty
        // *exclusion* is a no-op, not 'match nothing'" (`IndexingPipeline.swift:3176-3179`),
        // whereas an empty `documentIds` above really does match nothing and so is a narrowing at
        // any size. Testing `!= nil` here would announce a filter on every Focus search that
        // excludes zero documents.
        if let excluded = parameters.excludeDocumentIds, !excluded.isEmpty {
            found.append(.projectExclusion)
        }
        if parameters.phrase != nil                 { found.append(.phrase) }
        if !parameters.excludedTerms.isEmpty        { found.append(.excludedTerms) }
        if parameters.prefixWildcard != nil         { found.append(.prefixWildcard) }
        return found
    }

    /// What a search covers while no filter narrows it, which is what the sentence with no filters says (#2385).
    enum Coverage: Equatable, Sendable, CaseIterable {
        /// Words looked for in the library: documents, editorial notes and front matter, in every volume indexed.
        case library
        /// A question asked of the series: documents and editorial notes, in volumes that aren't on this Mac too. Front
        /// matter has no match data, so such a search never finds it. The Meaning strip under this row says both.
        case meaning
        /// Words or a question inside a held list. The row above names the list, and it may hold front matter, which a
        /// question over a keyword list keeps and lists last. So the sentence says no more than that nothing narrows it.
        case heldList
    }

    /// The sentence for a search that no filter narrows, by what it covers.
    ///
    /// - Parameter coverage: What the search covers.
    /// - Returns: The sentence.
    private static func atRest(over coverage: Coverage) -> String {
        switch coverage {
        case .library:
            return String(localized: "search.token.atRest.none",
                          defaultValue: "no filters — all types, front matter included, everything indexed")
        case .meaning:
            return String(localized: "search.token.atRest.none.meaning",
                          defaultValue: "no filters — documents and editorial notes")
        case .heldList:
            return String(localized: "search.token.atRest.none.held", defaultValue: "no filters")
        }
    }

    /// The sentence the row shows beside its tokens, or `nil` when the tokens say everything.
    ///
    /// Three cases, and the middle one is the one a naive "at-rest caption" misses:
    ///
    /// - **No tokens, nothing residual** — state the whole default for what the search covers, which is
    ///   what licenses having removed the always-visible Type chips.
    /// - **Residual in force** — name it, *whether or not tokens are present*. A Date token beside
    ///   an applied working corpus otherwise leaves the stronger narrowing unstated.
    /// - **Tokens, nothing residual** — say nothing; the tokens are the whole truth.
    ///
    /// - Parameters:
    ///   - parameters: The executed search parameters.
    ///   - hasTokens: Whether any token is on screen.
    ///   - coverage: What the search covers. A document set that a question ranks inside is a residual narrowing, and named.
    static func caption(parameters: SearchParameters, hasTokens: Bool, over coverage: Coverage) -> String? {
        let residual = residualNarrowings(parameters: parameters)
        if residual.isEmpty { return hasTokens ? nil : atRest(over: coverage) }
        let named = residual.map(\.displayName)
            .formatted(.list(type: .and, width: .standard))
        return String(
            format: String(localized: "search.token.caption.residual %@",
                           defaultValue: "also narrowed by %@ — see Advanced"),
            named)
    }

    /// The no-token line, kept as the name the design uses for it.
    ///
    /// - Parameters:
    ///   - parameters: The executed search parameters.
    ///   - coverage: What the search covers.
    /// - Returns: The full-default sentence when nothing at all narrows the search, and otherwise
    ///   a sentence naming what does. **Never the default sentence while something is in force** —
    ///   that is the whole point of computing it rather than writing it into the view.
    static func atRestCaption(parameters: SearchParameters, over coverage: Coverage = .library) -> String {
        caption(parameters: parameters, hasTokens: false, over: coverage) ?? ""
    }
}
