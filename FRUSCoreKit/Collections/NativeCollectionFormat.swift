// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - FRUSCollectionFile

/// The portable, round-trippable representation of a `Collection` — the on-disk shape of a
/// native `.fruscollection` file (Collections rework Phase 4, D9).
///
/// Unlike the PDF/HTML/DOCX/RIS/BibTeX exporters, which render a *product*, this format
/// serializes the collection's **source**: its composition settings, ordered structural
/// entries (documents / headings / prose), and — opt-in — the researcher's inline notes.
/// Documents are carried as portable `volumeId` + `documentId` references (universal FRUS
/// identifiers), so a collection authored on one device reconstructs on another once the
/// referenced volumes are downloaded; nothing device-local (SwiftData ids, timestamps,
/// `projectIds`) is serialized.
///
/// It is a plain `Codable` struct, decoupled from the SwiftData `@Model` types, so the file
/// schema can evolve independently of the persistence layer. Prose rich text (`Entry.richText`)
/// is RTF `Data`, which `JSONEncoder` emits as base64.
///
/// Version history:
///   1.0 — Collections rework Phase 4 (D9): initial implementation
///   1.1 — Authoring Phase 1: `UTType.fruscollection` added; serializer omits
///          `.unrecognized` entries; importer skips unknown entry kinds instead of
///          misdecoding them as documents (mixed-version guard)
///   2.0 — Authoring Phase 4 (the program's one format bump): `minimumReaderVersion`
///          (defaulted 1 on decode when absent), front-matter block (`subtitle`,
///          `authorLine`, `introductionText`/`introductionRichText`, `includeColophon`),
///          and `Entry.level` — all optional keys, absent from write-minimum v1 files
///   2.1 — Authoring Phase 5 (rides formatVersion 2 under the tolerant reader — no new
///          bump, `minimumReaderVersion` stays 1): `Composition.includeFootnotes` +
///          `Composition.includeSourceNote` (the Bool pair; the legacy `footnoteStyle`
///          keeps being written) and `Entry.includeHeadnote` + `Entry.headnoteSummaryId`
///          — all optional keys, absent from write-minimum files
///   2.2 — Authoring Phase 5 (excerpts; still formatVersion 2, floor stays 1): the
///          `"excerpt"` entry kind — `text` (the frozen passage) + `documentId`/`volumeId`
///          (provenance) + optional `excerptStart`/`excerptEnd`/`excerptRenderingVersion`/
///          `excerptColorTag` anchors. **Content + colour + provenance + anchors only —
///          never device-local highlight UUIDs.** A pre-excerpt reader skips the unknown
///          kind (degraded, not corrupted); any excerpt forces the file to v2, so v1
///          readers never see one
///   2.3 — Authoring Phase 5 (overrides; still formatVersion 2, floor stays 1): the
///          per-entry override keys `applyHighlightsOverride`/`includeNotesOverride`/
///          `includeSourceNoteOverride`/`includeFootnotesOverride`/
///          `summaryPromptIdOverride`/`includeRelatedDocuments` on document AND heading
///          entries (heading = section defaults). A reader ignoring them degrades to
///          collection-level composition — never corrupts, so the floor stays 1.
///          `selectedHighlightIds` is **deliberately NOT serialized**: those are
///          device-local `DocumentHighlight` UUIDs, and the referenced highlights don't
///          travel in the file — a recipient's export falls back to
///          all-their-highlights semantics (the field's documented empty-set meaning)
///   2.4 — Authoring Phase 6 (generated apparatus; still formatVersion 2, floor stays
///          1): the `"generated"` entry kind + its `generatedBlockType` key. **Only the
///          block TYPE serializes — never resolved rows**: blocks re-resolve against
///          the recipient's own data on import. Any generated entry forces the file to
///          v2 (`usesV2Features`), so v1-only readers never see the kind; a v2-aware
///          reader that doesn't know a future `generatedBlockType` STRING imports the
///          entry as an inert generated block (placement preserved, skipped at
///          resolve/render, re-exported intact) — degraded, never corrupted
///   2.5 — Collections Manager M3 (still formatVersion 2, floor stays 1): `Entry.titleOverride`
///          on document entries — a per-document plain-text override of the ToC label +
///          export heading (D4). **Portable content** (no device-local UUIDs), so unlike
///          `selectedHighlightIds`/`selectedNoteIds` it DOES travel; write-minimum omits
///          the key when empty (byte-identical to pre-M3), a non-empty value forces v2
///          (`usesV2Features`), and a reader ignoring it degrades to the derived title —
///          floor stays 1
///   2.6 — 2026-10-27 (FRUS Explorer Light, S18b): moved into FRUSCoreKit, public with its initialisers, so a
///          host outside the app reads and writes the same files; no schema or format change
///   2.7 — L58 (still formatVersion 2, floor stays 1; the Collections design's §7.4): a collection's own facts as
///          optional keys, each written only where it is set — `citationStyle`, `opening`, `labels` and the
///          collection's `includeRelatedDocuments` (See also); a document's `dateLine` and its `headnote`, the headnote
///          as its text with its format, its authorship and its writer's name (decisions 166 and 194; #1999); a
///          heading's `headnoteDefault`. **No key 1.0 reads changes type** (1.0 refuses a whole file whose known key
///          does, the file run of 2026-11-27); 1.0 drops every new key, and keeps an explicit `includeHeadnote: false`,
///          which the writer now writes (Off travels as Off, decision 193; the third review's J6), and
///          `noteOnTheText`, the Note on the Text's block type, as an inert block. `headnoteSummaryId` is read and no
///          longer written: a headnote travels as its text, not as an id of the author's library
///   2.8 — L48 (still formatVersion 2, floor stays 1): the page's two choices a collection keeps, as optional keys
///          written only where set — `documentBreak` (`newPage`, `runOn`) and `pageNumbersInWord`. The paper size is the
///          device's and never travels: a recipient prints on their own. 1.0 drops both keys and prints as it did
///   2.9 — L46 (still formatVersion 2, floor stays 1): a document's `passages`, written where it prints in selected
///          passages: each passage as its text, with the offsets, the rendering version and the colour of the highlight it
///          came from (`CollectionSelectedPassages.Passage`), since highlights do not travel. An import keeps them on the
///          entry, which prints them until the recipient chooses highlights (the owner's answer 8). The depth itself is a
///          new value of `bodyDepthOverride` and `defaultBodyDepth`, strings 1.0 reads, so no key changes type: 1.0 drops
///          `passages` and prints the document whole, as it reads any depth it does not know
///   2.10 — L191 (still formatVersion 2, floor stays 1; the owner's answer 935): an import leaves out an entry's
///          `summaryPromptIdOverride` that names no prompt of the host's; the file is written as it was
///   2.11 — L193 (still formatVersion 2, floor stays 1): `numbersDocuments`, whether the collection numbers its documents
///          itself, an optional key written only where it does, so that a colleague's export has the same numbers. An older
///          app drops the key and prints the collection without them; the two words before a number are among `labels`,
///          whose names an older app keeps
///   2.12 — L212 (still formatVersion 2, floor stays 1): `summaryPromptName`, the name of the summary prompt that the
///          collection, a document or a section uses where it's one of the app's own, *Standard Summary* and its like, an
///          optional key. Every device has those by name and none by another's ids, so an import finds its own. A prompt that
///          the compiler wrote has no name in the file and is left out as before (the owner's answer 935). An older app
///          drops the key
public struct FRUSCollectionFile: Codable, Sendable, Equatable {

    /// Format discriminator; always `NativeCollectionSerializer.formatIdentifier`. Checked on
    /// decode so an unrelated JSON file is rejected rather than silently imported as empty.
    public var format: String
    /// Monotonic schema version — what the *writer* understood. Readers gate on
    /// `minimumReaderVersion` (falling back to this when absent), so a v2-aware reader
    /// accepts any newer file whose features are merely degradable (tolerant-reader rule).
    public var formatVersion: Int
    /// The oldest reader version that can open this file without corrupting meaning.
    /// Carried by v2+ files. When absent the gate falls back to **`formatVersion`**, not to 1 —
    /// so a `formatVersion 3` file with no floor is *rejected* by a v2 reader, while the same
    /// file declaring `minimumReaderVersion: 1` is accepted. (An earlier version of this comment
    /// said "defaults to 1 on decode", which is true only because a v1 file's `formatVersion`
    /// is 1; `decode` is the authority and `nativeV2MinimumReaderVersion` pins both cases.)
    /// Writers raise it
    /// only when *ignoring* a field would corrupt meaning, never for degradable features
    /// (ignored `level` → flat headings and ignored front matter are degraded, not raised).
    public var minimumReaderVersion: Int?
    /// The collection title.
    public var name: String
    /// The optional collection-level note/description (the one-line title-page description).
    public var note: String?
    /// Optional title-page subtitle (v2 front matter; absent in write-minimum files).
    public var subtitle: String?
    /// Optional title-page author/byline (v2 front matter; absent in write-minimum files).
    public var authorLine: String?
    /// Optional introduction, plain-text projection (v2 front matter).
    public var introductionText: String?
    /// Optional introduction rich text, RTF `Data` (base64 in JSON; v2 front matter).
    public var introductionRichText: Data?
    /// Whether exports append a colophon. Emitted only when `true`; `nil` means `false`.
    public var includeColophon: Bool?
    /// Whether exports stamp the active project's provenance on the title page (#377 Phase 4).
    /// Emitted only when `true`; `nil` means `false`.
    public var includeProjectProvenance: Bool?
    /// Whether exports append the M-2 method appendix — the project's query log. Emitted only
    /// when `true`; `nil` means `false`, so a file written before M-2 round-trips to "off".
    public var includeMethodAppendix: Bool?
    /// The collection's citation style, a `CitationStyle` raw value (`"historyAtState"`, `"chicago"`, `"turabian"`), as
    /// `Collection.citationStyle` stores it (L58; L43's fact). Written only where it is set; absent reads as History at
    /// State, as a collection made before L43 does, and so does a value this build does not know.
    public var citationStyle: String?
    /// Which line leads a document with no title of the compiler's, a `CollectionDocumentPlan.Opening` raw value
    /// (`"citation"`, `"volumeHeading"`), as `Collection.opening` stores it (L58). Written only where it is set; absent
    /// reads as the citation leading.
    public var opening: String?
    /// The collection's own words for its labels, a map from a label's name to its text (`CollectionWording`), as
    /// `Collection.labelsJSON` stores it, with every name it holds, a later build's among them (L58; the design's
    /// §7.3). Written only where it holds a word.
    public var labels: [String: String]?
    /// See also for the collection (L58; L43's `Collection.defaultIncludeRelatedDocuments`): whether a document that does
    /// not set its *See also* line, in a section that does not, prints it. Emitted only when `true`. A document's and
    /// a heading's own `includeRelatedDocuments` are 1.0's keys, on entries.
    public var includeRelatedDocuments: Bool?
    /// Where the collection's exports break the page between documents, a `CollectionDocumentBreak` raw value
    /// (`"newPage"`, `"runOn"`), as `Collection.documentBreak` stores it (L48). Written only where it is set; absent reads
    /// as each format's own, as 1.0 prints, and so does a value this build does not know.
    public var documentBreak: String?
    /// Whether the collection's Word file numbers its pages (L48; `Collection.pageNumbersInWord`). Emitted only when
    /// `true`; `nil` means `false`.
    public var pageNumbersInWord: Bool?
    /// Whether the collection's exports number its documents themselves, *Item 1*, *Item 2* and so on (L193;
    /// `Collection.numbersDocuments`). Emitted only when `true`; `nil` means `false`.
    public var numbersDocuments: Bool?
    /// The persisted composition settings (what an export of this collection contains).
    public var composition: Composition
    /// The ordered structural entries. Array order *is* the collection order.
    public var entries: [Entry]

    /// Creates a file; every optional key defaults to absent, as a write-minimum file leaves it.
    public init(format: String, formatVersion: Int, minimumReaderVersion: Int? = nil, name: String,
                note: String? = nil, subtitle: String? = nil, authorLine: String? = nil,
                introductionText: String? = nil, introductionRichText: Data? = nil,
                includeColophon: Bool? = nil, includeProjectProvenance: Bool? = nil,
                includeMethodAppendix: Bool? = nil, citationStyle: String? = nil, opening: String? = nil,
                labels: [String: String]? = nil, includeRelatedDocuments: Bool? = nil,
                documentBreak: String? = nil, pageNumbersInWord: Bool? = nil, numbersDocuments: Bool? = nil,
                composition: Composition, entries: [Entry]) {
        self.format = format
        self.formatVersion = formatVersion
        self.minimumReaderVersion = minimumReaderVersion
        self.name = name
        self.note = note
        self.subtitle = subtitle
        self.authorLine = authorLine
        self.introductionText = introductionText
        self.introductionRichText = introductionRichText
        self.includeColophon = includeColophon
        self.includeProjectProvenance = includeProjectProvenance
        self.includeMethodAppendix = includeMethodAppendix
        self.citationStyle = citationStyle
        self.opening = opening
        self.labels = labels
        self.includeRelatedDocuments = includeRelatedDocuments
        self.documentBreak = documentBreak
        self.pageNumbersInWord = pageNumbersInWord
        self.numbersDocuments = numbersDocuments
        self.composition = composition
        self.entries = entries
    }

    // MARK: - Headnote

    /// A document's headnote as its text (L58; decision 166; #1999): what an export prints under *Headnote*, with the
    /// format it was written in and who wrote it, so that a recipient's export prints the sender's headnote, named as
    /// the sender's (decision 194), and no id of the sender's library is in the file.
    ///
    /// **Every key is optional to the decoder**, so a hand-written file is not refused for one it leaves out. An import
    /// makes a draft of its own from a headnote whose `text` has words and whose `authorship` is one of the three; it
    /// takes no headnote from one that is not, since it would have to guess whether Apple Intelligence wrote it.
    public struct Headnote: Codable, Sendable, Equatable {
        /// The headnote's text, as stored: plain text, or for a structured headnote the JSON object of its fields.
        public var text: String?
        /// `"general"` for plain text (absent reads so), `"structured"` for a JSON object of fields.
        public var format: String?
        /// A structured headnote's field names, in the order its fields print. Absent on plain text.
        public var fields: [String]?
        /// Who wrote it, a `SummaryAuthorship` raw value: `"aiGenerated"` (Apple Intelligence, unedited),
        /// `"aiEdited"` (Apple Intelligence's draft, edited by a person) or `"userWritten"` (a person's).
        public var authorship: String?
        /// The person's name, as the export prints it (``CollectionHeadnoteWriter``): the name the headnote was stamped
        /// with, else the collection's author line. Absent on Apple Intelligence's headnote, and where neither names
        /// one; empty where the file it came from named nobody. An import of a person's headnote with no such key takes
        /// the file's `authorLine`, which serves as the compiler's name (decision 234).
        public var writerName: String?

        /// The `format` of plain text.
        public static let generalFormat = "general"
        /// The `format` of a structured headnote.
        public static let structuredFormat = "structured"

        /// Creates a headnote; every key defaults to absent.
        public init(text: String? = nil, format: String? = nil, fields: [String]? = nil, authorship: String? = nil,
                    writerName: String? = nil) {
            self.text = text
            self.format = format
            self.fields = fields
            self.authorship = authorship
            self.writerName = writerName
        }

        /// A stored headnote as a file carries it: its text, format and authorship, and for a person's headnote the
        /// name its export prints. `nil` for a summary with no text.
        ///
        /// - Parameters:
        ///   - summary: The summary the headnote prints.
        ///   - authorLine: The collection's author line, which names a person's headnote stamped with no name.
        public init?(summary: GeneratedSummaryExport, authorLine: String?) {
            guard !summary.responseText.isEmpty else { return nil }
            let authorship = summary.authorship ?? .aiGenerated
            text = summary.responseText
            switch summary.responseFormat {
            case .general:
                format = Self.generalFormat
                fields = nil
            case .structured(let schema):
                format = Self.structuredFormat
                fields = schema.fields.map(\.name)
            }
            self.authorship = authorship.rawValue
            switch authorship {
            case .aiGenerated:
                writerName = nil
            case .aiEdited, .userWritten:
                // A name nobody gave stays nobody's: it travels as such, and takes no author line at the recipient's.
                writerName = summary.writerName == CollectionHeadnoteWriter.unnamed ? CollectionHeadnoteWriter.unnamed
                    : CollectionHeadnoteWriter.name(storedName: summary.writerName, authorLine: authorLine)
            }
        }

        /// The format the headnote's text was written in: structured, with its field names, where `format` says so;
        /// plain text otherwise.
        public var responseFormat: ResponseFormat {
            guard format == Self.structuredFormat else { return .general }
            return .structured(schema: StructuredSummarySchema(
                fields: (fields ?? []).map { StructuredSummarySchema.Field(name: $0, description: "") }))
        }

        /// The headnote's authorship, or `nil` where the file gives none this build knows.
        public var summaryAuthorship: SummaryAuthorship? {
            authorship.flatMap(SummaryAuthorship.init(rawValue:))
        }
    }

    // MARK: - Composition

    /// The persisted export-content settings carried with the collection (mirrors the
    /// `Collection` composition fields). Enum-backed values are raw strings, matching the model.
    /// Device-local `summaryPromptId` is intentionally omitted — a `.summaryOnly` collection
    /// regenerates summaries with the recipient's own prompt, or with the app's own prompt that ``summaryPromptName`` names.
    public struct Composition: Codable, Sendable, Equatable {
        /// `CollectionBodyDepth` raw value (`"full"` / `"summaryOnly"` / `"index"`).
        public var defaultBodyDepth: String
        /// `CollectionFootnoteStyle` raw value (`"none"` / `"sourceNoteOnly"` / `"all"`).
        /// Legacy tri-state, always written — v1 readers and untouched collections keep
        /// composing from it; the Phase 5 Bool pair below supersedes it when present.
        public var footnoteStyle: String
        /// Phase 5 footnote pair: whether footnotes render (v2 optional key; `nil` in
        /// write-minimum files and files from pre-Phase-5 writers = derive from
        /// `footnoteStyle`).
        public var includeFootnotes: Bool?
        /// Phase 5 footnote pair: whether the archival source note renders (v2 optional
        /// key; `nil` = derive from `footnoteStyle`).
        public var includeSourceNote: Bool?
        /// `CollectionToCStyle` raw value (`"citation"` / `"headerAndDateline"`).
        public var tocStyle: String
        /// Whether user highlights annotate exported bodies.
        public var applyHighlights: Bool
        /// Whether attached research notes appear in exports.
        public var includeNotes: Bool
        /// Whether a word-cloud overview is prepended to PDF, HTML and Word exports.
        public var includeWordCloud: Bool
        /// The collection-level headnote default (Composer redesign; v2 optional key). `nil` (its
        /// default `false`) is omitted so collections without a headnote default stay byte-identical.
        public var defaultIncludeHeadnote: Bool?
        /// The name of the collection's summary prompt where it's one of the app's own (L212; v2 optional key).
        public var summaryPromptName: String?

        /// Creates a composition block; the Phase 5 pair, the headnote default and the prompt's name default to absent.
        public init(defaultBodyDepth: String, footnoteStyle: String, includeFootnotes: Bool? = nil,
                    includeSourceNote: Bool? = nil, tocStyle: String, applyHighlights: Bool,
                    includeNotes: Bool, includeWordCloud: Bool, defaultIncludeHeadnote: Bool? = nil,
                    summaryPromptName: String? = nil) {
            self.defaultBodyDepth = defaultBodyDepth
            self.footnoteStyle = footnoteStyle
            self.includeFootnotes = includeFootnotes
            self.includeSourceNote = includeSourceNote
            self.tocStyle = tocStyle
            self.applyHighlights = applyHighlights
            self.includeNotes = includeNotes
            self.includeWordCloud = includeWordCloud
            self.defaultIncludeHeadnote = defaultIncludeHeadnote
            self.summaryPromptName = summaryPromptName
        }
    }

    // MARK: - Entry

    /// One structural entry. `kind` selects which fields apply: `document` uses
    /// `documentId`/`volumeId` (+ optional `bodyDepthOverride` and inline `notes`);
    /// `heading` uses `text` (+ optional `bodyDepthOverride` as the section depth);
    /// `prose` uses `text` and optional `richText` (RTF); `excerpt` uses `text` (the
    /// frozen passage) + `documentId`/`volumeId` (provenance) + the `excerpt*` anchors;
    /// `generated` uses only `generatedBlockType`. L58 adds a document's `dateLine` and `headnote` and a heading's
    /// `headnoteDefault`; L46 a document's `passages`.
    public struct Entry: Codable, Sendable, Equatable {
        /// `CollectionEntryKind` raw value (`"document"` / `"heading"` / `"prose"` /
        /// `"excerpt"` / `"generated"`).
        public var kind: String
        /// FRUS document id (document entries only).
        public var documentId: String?
        /// FRUS volume id (document entries only).
        public var volumeId: String?
        /// `CollectionBodyDepth` raw value overriding the collection default — per-document
        /// (document entries) or per-section (heading entries). `nil` = use the default.
        public var bodyDepthOverride: String?
        /// Per-document title override (M3, D4; document entries only; v2 optional key).
        /// Plain text replacing the derived ToC label + export heading. **This is portable
        /// content** — unlike `selectedHighlightIds`/`selectedNoteIds` it carries no
        /// device-local UUIDs, so it travels with the file. Emitted only when non-empty; a
        /// non-empty value makes the file `formatVersion 2` (`usesV2Features`). A v1 reader
        /// ignoring the key degrades to the derived title (no `minimumReaderVersion` bump).
        public var titleOverride: String?
        /// Heading nesting level (heading entries only; v2). `nil` = 1. Written as the
        /// outline-resolved level, so files never carry orphan jumps; readers clamp
        /// defensively anyway. Absent from write-minimum files (all headings level 1).
        public var level: Int?
        /// Section title (heading) or plain-text body (prose).
        public var text: String?
        /// RTF rich-text prose body (prose entries only); base64 in JSON.
        public var richText: Data?
        /// This document entry's headnote setting (Phase 5; v2 optional key): `true` On, `false` Off, absent Default,
        /// which follows its section and then the collection. Since L58 Off is written as Off (decision 193; the third
        /// review's J6): until then the writer left it out, and the reader took Off for Default, which a collection with
        /// headnotes on turns On. 1.0 reads an explicit `false` on a document as Off.
        public var includeHeadnote: Bool?
        /// The chosen `GeneratedSummary.id` for the headnote (Phase 5; v2 optional key), as files before L58 carry it.
        /// **Read, and no longer written** (L58; decision 166): a headnote travels as its text (``headnote``). Summary
        /// ids are meaningful across the author's own CloudKit-synced devices; on another user's device the id simply
        /// won't resolve and the resolver falls back to any stored summary (or the placeholder). Where it names a
        /// headnote draft on the importing account, the app's import gives the new entry a copy of that draft, so the
        /// file's collection and its original share none (#1999).
        public var headnoteSummaryId: UUID?
        /// The headnote this document prints, as its text (L58; decision 166; document entries only), written where
        /// the headnote prints and never where it is off (decision 193). An import makes a draft of its own from it.
        public var headnote: Headnote?
        /// The compiler's date line under the document's title (L58; L43's `CollectionEntry.dateLine`; document
        /// entries only), written where it is set.
        public var dateLine: String?
        /// A heading's headnote default for its section (L58; L43's `CollectionEntry.headnoteDefault`, the third
        /// review's J24; heading entries only): `true` or `false`, written where it is set. A heading's own
        /// `includeHeadnote` is never written, and never read as its section's default.
        public var headnoteDefault: Bool?
        /// The passages this document prints from (L46; document entries only), written where its depth is selected
        /// passages: the highlights chosen for it, else those an earlier file brought, else all of its highlights, each as
        /// its words with where they were (`CollectionSelectedPassages.Passage`). **Never a highlight's id.** An import
        /// keeps them on the entry (`CollectionSelectedPassages.entryText(keeping:)`), and each is found in the
        /// recipient's text and put to the excerpt check before it prints.
        public var passages: [CollectionSelectedPassages.Passage]?
        /// Excerpt anchor: UTF-16 start offset in the source document's flat
        /// text (excerpt entries only; v2 optional key). Anchors travel so precision
        /// rendering (A9) stays possible on the recipient's device; the frozen `text`
        /// remains the rendering source of truth. **Never a highlight UUID.**
        public var excerptStart: Int?
        /// Excerpt anchor: UTF-16 end offset (exclusive) — see `excerptStart`.
        public var excerptEnd: Int?
        /// Excerpt anchor: the source document's `renderingVersion` at excerpt creation
        /// (excerpt entries only; v2 optional key).
        public var excerptRenderingVersion: String?
        /// The source highlight's colour raw value, one of `HighlightColor`'s (excerpt entries only;
        /// v2 optional key) — the quote's accent colour. A version that doesn't know the word keeps it.
        public var excerptColorTag: String?
        /// Per-entry highlight override (Phase 5 overrides; v2 optional key; document
        /// and heading entries — a heading's is its section default). `nil` = inherit.
        public var applyHighlightsOverride: Bool?
        /// Per-entry research-notes override (Phase 5 overrides; v2 optional key).
        public var includeNotesOverride: Bool?
        /// Per-entry source-note override (Phase 5 overrides; v2 optional key).
        public var includeSourceNoteOverride: Bool?
        /// Per-entry footnote override (Phase 5 overrides; v2 optional key).
        public var includeFootnotesOverride: Bool?
        /// Per-entry summary-prompt override (Phase 5 overrides; v2 optional key).
        /// Like `headnoteSummaryId`, prompt ids are meaningful across the author's own
        /// CloudKit-synced devices. Another user's device has no prompt with the id, the
        /// standard prompts included, since each device makes its own ids, so an import finds one
        /// of the app's own by ``summaryPromptName`` and leaves any other out there, and the document
        /// or the section follows the collection's prompt
        /// (`NativeCollectionSerializer.importedValues(from:makeId:holdsPrompt:standardPrompt:)`; the owner's
        /// answer 935, L191). Until then it was kept: the settings read *Prompt not found*,
        /// and an export with a summary to write under it stopped.
        public var summaryPromptIdOverride: UUID?
        /// The name of the prompt that ``summaryPromptIdOverride`` is, where it's one of the app's own (L212; v2 optional
        /// key). `nil` for a prompt the compiler wrote.
        public var summaryPromptName: String?
        /// Per-entry related-documents opt-in (A10; v2 optional key). `nil` = inherit
        /// (ultimately off). NOTE: `selectedHighlightIds` has **no** key here by design
        /// — device-local highlight UUIDs never serialize (see the 2.3 version note).
        public var includeRelatedDocuments: Bool?
        /// The apparatus block type raw value (generated entries only; v2 optional key,
        /// Phase 6). The block's rows are **never** serialized — they re-resolve from
        /// the recipient's data. An unknown raw value imports as an inert generated
        /// entry (see the 2.4 version note).
        public var generatedBlockType: String?
        /// Inline research-note texts for this document (opt-in — populated only when the
        /// exporter's "include my research notes" toggle is on, and only for a document whose
        /// notes print: its own setting, else its section's, else the collection's, #2000).
        /// `nil`/absent otherwise.
        /// These are the *resolved* note texts the entry's `selectedNoteIds` filter chose
        /// (empty = all of the document's notes, D5); the device-local `selectedNoteIds`
        /// ids themselves are **never** serialized — like `selectedHighlightIds` they
        /// reference records the recipient lacks (see the 2.7 version note).
        public var notes: [String]?

        /// Creates an entry; every key but `kind` defaults to absent.
        public init(kind: String, documentId: String? = nil, volumeId: String? = nil,
                    bodyDepthOverride: String? = nil, titleOverride: String? = nil, level: Int? = nil,
                    text: String? = nil, richText: Data? = nil, includeHeadnote: Bool? = nil,
                    headnoteSummaryId: UUID? = nil, excerptStart: Int? = nil, excerptEnd: Int? = nil,
                    excerptRenderingVersion: String? = nil, excerptColorTag: String? = nil,
                    applyHighlightsOverride: Bool? = nil, includeNotesOverride: Bool? = nil,
                    includeSourceNoteOverride: Bool? = nil, includeFootnotesOverride: Bool? = nil,
                    summaryPromptIdOverride: UUID? = nil, includeRelatedDocuments: Bool? = nil,
                    generatedBlockType: String? = nil, notes: [String]? = nil, headnote: Headnote? = nil,
                    dateLine: String? = nil, headnoteDefault: Bool? = nil,
                    passages: [CollectionSelectedPassages.Passage]? = nil, summaryPromptName: String? = nil) {
            self.kind = kind
            self.documentId = documentId
            self.volumeId = volumeId
            self.bodyDepthOverride = bodyDepthOverride
            self.titleOverride = titleOverride
            self.level = level
            self.text = text
            self.richText = richText
            self.includeHeadnote = includeHeadnote
            self.headnoteSummaryId = headnoteSummaryId
            self.excerptStart = excerptStart
            self.excerptEnd = excerptEnd
            self.excerptRenderingVersion = excerptRenderingVersion
            self.excerptColorTag = excerptColorTag
            self.applyHighlightsOverride = applyHighlightsOverride
            self.includeNotesOverride = includeNotesOverride
            self.includeSourceNoteOverride = includeSourceNoteOverride
            self.includeFootnotesOverride = includeFootnotesOverride
            self.summaryPromptIdOverride = summaryPromptIdOverride
            self.includeRelatedDocuments = includeRelatedDocuments
            self.generatedBlockType = generatedBlockType
            self.notes = notes
            self.headnote = headnote
            self.dateLine = dateLine
            self.headnoteDefault = headnoteDefault
            self.passages = passages
            self.summaryPromptName = summaryPromptName
        }
    }
}

// MARK: - NativeCollectionError

/// Errors surfaced when decoding or importing a `.fruscollection` file.
public enum NativeCollectionError: Error, ReadableError {
    /// The file is valid JSON but not a FRUS collection file (wrong `format`).
    case notACollectionFile
    /// The file's `formatVersion` is newer than this app understands.
    case unsupportedVersion(Int)

    public var errorDescription: String? {
        switch self {
        case .notACollectionFile:
            return String(localized: "collection.import.error.notACollection",
                          defaultValue: "This file isn’t a FRUS Explorer collection.")
        case .unsupportedVersion(let version):
            return String(localized: "collection.import.error.version",
                          defaultValue: "This collection was made with a newer version of FRUS Explorer (format \(version)). Update the app to open it.")
        }
    }
}

// MARK: - NativeCollectionSerializer

/// Encodes a `Collection` to a `.fruscollection` file and reconstructs one on import.
///
/// The serializer is the sibling of the `CollectionExporter` family: those turn *resolved,
/// rendered* content into a shareable artifact, whereas this reads the `Collection` model
/// directly to serialize its *source* (references + composition + structure) with no content
/// resolution and no downloaded volume required at export.
///
/// Version history:
///   1.0 — Collections rework Phase 4 (D9): initial implementation
///   1.1 — Session 2026-07-02 data-loss fix: `makeFile` heals a legacy Phase 3b JSON
///          `richText` blob to RTF before emitting a prose entry, so shared files honour
///          the schema's "richText is RTF" promise instead of propagating the old encoding
///   1.2 — Authoring Phase 4 (format v2): `currentVersion` = 2; decode gates on
///          `minimumReaderVersion ?? formatVersion` (tolerant-reader rule); `makeFile`
///          computes `usesV2Features` from content and **writes minimum** — a collection
///          using no v2 feature emits a byte-identical v1 file so already-fielded readers
///          keep opening it; v2 files carry `minimumReaderVersion: 1` (levels and front
///          matter are degradable, never meaning-corrupting); `apply` reconstructs the
///          front-matter fields and clamped heading levels
///   1.3 — Authoring Phase 5: the footnote Bool pair and headnote keys ride v2 as
///          optional keys (no bump; `minimumReaderVersion` stays 1 — a reader ignoring
///          them degrades to the legacy footnoteStyle / no headnote, never corrupts);
///          `usesV2Features` extended so untouched collections keep emitting v1 files
///   1.4 — Authoring Phase 5 (excerpts): `.excerpt` entries serialize as kind
///          `"excerpt"` with passage + provenance + anchors (never highlight UUIDs);
///          any excerpt forces v2 (`usesV2Features`), and a reader that doesn't know
///          the kind skips it under the Phase 1 skip-with-warning rule; `apply`
///          reconstructs excerpt entries with their anchors
///   1.5 — Authoring Phase 5 (overrides): the six per-entry override keys ride v2 on
///          document and heading entries (no bump, floor stays 1 — ignored overrides
///          degrade to collection composition); `usesV2Features` extended so untouched
///          collections keep emitting byte-identical v1 files; `apply` reconstructs
///          them. `selectedHighlightIds` is intentionally omitted from files — the
///          device-local highlights it references don't travel, so a recipient's
///          export uses all-their-highlights semantics
///   1.6 — Authoring Phase 6 (generated apparatus): `.generated` entries serialize as
///          kind `"generated"` with `generatedBlockType` only — resolved rows never
///          serialize (they re-resolve on the recipient's data). Any generated entry
///          forces v2 (`usesV2Features`); `apply` reconstructs the entry, importing an
///          unknown block-type STRING as an inert generated entry (placement preserved,
///          skipped at resolve — the CloudKit path delivers the same string to old
///          builds anyway, so inert-entry is the one coherent decision; only an unknown
///          entry KIND is skipped on import, per the Phase 1 rule)
///   1.7 — Collections Manager M2 (D5, notes default = all): no schema/format change.
///          `selectedNoteIds` now means empty = all of the document's notes (mirroring
///          `selectedHighlightIds`), so the exporter resolves *which* note texts travel
///          in the existing `notes: [String]?` field; the ids themselves stay device-local
///          and are still **never** serialized. Import unchanged — recreated notes are
///          pinned via `selectedNoteIds`, and an entry with no `notes` keeps the empty
///          set (= all of the recipient's notes when notes apply)
///   1.8 — Collections Manager M3 (D4, per-entry title override): `Entry.titleOverride`
///          rides v2 as an optional key on document entries (no bump, floor stays 1 — a
///          reader ignoring it degrades to the derived title). **Unlike the id-set
///          overrides it IS serialized** — it is portable plain text, so it travels with
///          the file. Write-minimum omits an empty override (byte-identical to pre-M3);
///          `usesV2Features` extended so a non-empty override forces v2; `apply`
///          reconstructs it in the `.document` branch
///   1.9 — #1463: `writeTemporaryFile(_:)`, the export sheet's write, names the file through
///          `CollectionExportNaming` — `Untitled Collection.fruscollection` for an unnamed
///          collection, never a hidden file; no schema or format change
///   1.10 — #1497: `apply` trims the name it imports; #1498: a file name too long for the file system
///          is cut; and `indexImportedNotes`, which all three import paths call, puts an import's notes
///          into the search index at once (the 2026-09-28 audit). No schema or format change
///   1.11 — 2026-10-27 (FRUS Explorer Light, S18b): the writer and the importer work on values in FRUSCoreKit —
///          `makeFile(from:includeNotes:resolveNoteTexts:)` over a `CollectionExport`, `importedValues(from:)` into a
///          `NativeCollectionImport` — with `encode` and `decode`, so a host outside the app reads and writes the same
///          files. What reads or writes SwiftData, the file system or the index stays in the app
///          (`NativeCollectionFormat+App.swift`): `makeFile(from:)` over a `Collection`, which heals a legacy prose
///          blob first, `apply(_:into:)`, which inserts the values, `importCollection(from:into:)`,
///          `writeTemporaryFile(_:)` and `indexImportedNotes`, with `UTType.fruscollection`. No schema or format change
///   1.12 — L29 (#2000): `makeFile` writes a document's notes only where they print — its own setting, else its
///          section's, else the collection's, the rule the web page, the PDF and Word print them by — where the
///          export sheet's switch alone had decided, so a note turned off for a document or a section went to the
///          recipient. No schema or format change
///   1.13 — L58 (#1999's file half; decisions 166, 193 and 194; the design's §7.4): `makeFile` writes a collection's
///          own facts (`citationStyle`, `opening`, `labels`, See also), a document's date line, a heading's headnote
///          default, Off as Off, and the headnote a document prints as its text with its writer
///          (`resolveHeadnote`), and no longer a headnote's id; `importedValues` reads them, and makes a headnote draft
///          of the import's own from each headnote a file carries (`NativeCollectionImport.headnoteDrafts`). Still
///          format version 2 with floor 1: 1.0 opens every file the writer writes
///   1.14 — L48: `makeFile` writes the page's two choices a collection keeps, `documentBreak` and
///          `pageNumbersInWord`, each where it is set, and `importedValues` reads them. Still format version 2 with
///          floor 1
///   1.15 — L46: `makeFile` writes the passages a document prints from where its depth is selected passages
///          (`resolvePassages`, by the depth's cascade), and `importedValues` keeps them on the entry's `text`. Still
///          format version 2 with floor 1
///   1.16 — L191 (the owner's answer 935): `importedValues` leaves out a document's or a section's summary prompt that
///          the host doesn't hold (`holdsPrompt`), which its caller says. No schema or format change
///   1.17 — L193: `makeFile` writes whether the collection numbers its documents, where it does, and `importedValues` reads
///          it. Still format version 2 with floor 1
///   1.18 — L212: `makeFile` writes the name of a summary prompt that is the app's own (`standardPromptName`), the collection's
///          and each document's and section's, and `importedValues` finds the host's by it (`standardPrompt`). Still format
///          version 2 with floor 1
public enum NativeCollectionSerializer {

    /// The `FRUSCollectionFile.format` discriminator.
    public static let formatIdentifier = "fruscollection"
    /// The newest schema version this build understands. `makeFile` emits the *minimum*
    /// version the content needs (v1 when no v2 feature is used), never this constant
    /// unconditionally.
    public static let currentVersion = 2
    /// The file extension for exported collection files.
    public static let fileExtension = "fruscollection"

    // MARK: - Encode / Decode

    /// Encodes a file DTO to pretty-printed, key-sorted JSON `Data` (stable and diff-friendly).
    public static func encode(_ file: FRUSCollectionFile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(file)
    }

    /// Decodes and validates a `.fruscollection` file under the tolerant-reader rule:
    /// the gate is `minimumReaderVersion` (defaulted 1 when absent, i.e. every v1 file),
    /// **not** `formatVersion` — a newer file whose features merely degrade here (e.g. a
    /// v3 writer that kept `minimumReaderVersion: 1`) still opens; unknown JSON keys are
    /// ignored by decoding and unknown entry kinds are skipped-with-warning on import.
    ///
    /// - Throws: `NativeCollectionError.notACollectionFile` if `format` doesn't match, or
    ///   `.unsupportedVersion` if the file *requires* a newer reader than this build; a
    ///   `DecodingError` if the data isn't the expected JSON shape.
    public static func decode(_ data: Data) throws -> FRUSCollectionFile {
        let file = try JSONDecoder().decode(FRUSCollectionFile.self, from: data)
        guard file.format == formatIdentifier else {
            throw NativeCollectionError.notACollectionFile
        }
        let requiredReader = file.minimumReaderVersion ?? file.formatVersion
        guard requiredReader <= currentVersion else {
            throw NativeCollectionError.unsupportedVersion(requiredReader)
        }
        return file
    }

    // MARK: - Build the DTO from a collection's values

    /// Builds the portable file DTO from a collection's values, **writing the minimum
    /// version the content needs**: when the collection uses no v2 feature (no front
    /// matter, no colophon, every heading at level 1), the DTO is `formatVersion: 1`
    /// with no v2 keys — byte-identical to a pre-Phase-4 file, so already-fielded
    /// readers keep opening it. Otherwise it is `formatVersion: 2` with
    /// `minimumReaderVersion: 1`, because every v2 feature is *degradable* on a v1
    /// reader (levels flatten, front matter is ignored) — never meaning-corrupting.
    ///
    /// Heading levels are emitted as `CollectionOutline`-resolved depths (single-
    /// linearizer discipline), so files never carry clamp violations or orphan jumps.
    ///
    /// A field the values leave out (a research data export before format version 7) is written at
    /// the model's default. A prose entry's `richText` is written as given: the file schema promises
    /// RTF, so a host heals a legacy Phase 3b blob before it builds the values (the app's
    /// `makeFile(from:includeNotes:resolveNoteTexts:)` over a `Collection` does).
    ///
    /// **A headnote travels as its text, always, where it prints** (L58; decisions 166 and 193): the file carries
    /// the headnote a document's export prints, the one `resolveHeadnote` answers, whatever the research-notes switch
    /// says, and nothing for a document whose headnote is off, by its own setting, its section's or the collection's.
    /// Its draft's id is never written. A document's setting is written as it is set, Off as Off.
    ///
    /// - Parameters:
    ///   - collection: The collection's values, `entries` every one of its entries; they are emitted
    ///     in `sortOrder`.
    ///   - includeNotes: When `true`, each document entry whose notes print — its own setting, else its
    ///     section's, else the collection's, as the web page, the PDF and Word read them (#2000) — carries
    ///     the inline note texts from `resolveNoteTexts`; when `false` (the D9a default), notes are omitted
    ///     entirely.
    ///   - resolveNoteTexts: Supplies the research-note bodies for a document entry (the caller
    ///     resolves `selectedNoteIds`/`researchNoteId` against its store). Only invoked when
    ///     `includeNotes` is `true`, once for each document entry whose notes print, in order.
    ///   - resolveHeadnote: Supplies the headnote a document entry prints, as the export resolves it: its chosen
    ///     summary, else its newest stored summary under `preferredPromptId` (its prompt, its section's, else the
    ///     collection's), else its newest; `nil` where none is stored. Invoked once for each document entry whose
    ///     headnote is on, in order. The default supplies none, as a host without a store has none.
    ///   - resolvePassages: Supplies the passages a document entry prints from (L46), as the export chooses them
    ///     (`CollectionSelectedPassages.candidates(highlights:selectedHighlightIds:imported:)`). Invoked once for each
    ///     document entry whose depth is selected passages, by the cascade the assembly resolves it by, in order. The
    ///     default supplies those an earlier file brought, which the entry keeps, as a host without highlights has no other.
    ///   - standardPromptName: The name of the summary prompt with an id where it's one of the app's own, or `nil` for one that
    ///     the compiler wrote (L212). The default names none.
    public static func makeFile(
        from collection: CollectionExport,
        includeNotes: Bool,
        resolveNoteTexts: (CollectionEntryExport) -> [String],
        resolveHeadnote: (_ entry: CollectionEntryExport, _ preferredPromptId: UUID?)
            -> FRUSCollectionFile.Headnote? = { _, _ in nil },
        resolvePassages: (CollectionEntryExport) -> [CollectionSelectedPassages.Passage] = {
            CollectionSelectedPassages.importedPassages(inEntryText: $0.text) ?? []
        },
        standardPromptName: (UUID) -> String? = { _ in nil }
    ) -> FRUSCollectionFile {
        let composition = FRUSCollectionFile.Composition(
            defaultBodyDepth: collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue,
            footnoteStyle: collection.footnoteStyle ?? CollectionFootnoteStyle.all.rawValue,
            // Phase 5 pair: carried verbatim — a nil pair stays nil so untouched
            // collections keep emitting the byte-identical legacy composition block.
            includeFootnotes: collection.includeFootnotes,
            includeSourceNote: collection.includeSourceNote,
            tocStyle: collection.tocStyle ?? CollectionToCStyle.citation.rawValue,
            applyHighlights: collection.applyHighlights ?? false,
            includeNotes: collection.includeNotes ?? true,
            includeWordCloud: collection.includeWordCloud ?? false,
            // Only a set (true) headnote default serializes; false omits, keeping byte-compat.
            defaultIncludeHeadnote: collection.defaultIncludeHeadnote == true ? true : nil,
            summaryPromptName: collection.summaryPromptId.flatMap(standardPromptName)
        )

        // The outline's linearization over values: entries in `sortOrder`, each heading at its
        // resolved depth (`CollectionOutline.resolvedDepths`).
        let sorted = collection.entries.sorted { $0.sortOrder < $1.sortOrder }
        let refs = sorted.map {
            CollectionOutline.StructuralRef(isHeading: $0.entryKind == .heading, level: $0.level ?? 1,
                                            bodyDepthOverride: $0.bodyDepthOverride)
        }
        let depths = CollectionOutline.resolvedDepths(refs)
        // #2000: a document's notes travel where they print, by the cascade the assembly resolves them by — the
        // document's setting, else its nearest ancestor heading's, else the collection's.
        let sectionNotes = CollectionOutline.sectionOverrideValues(
            refs, headingValues: sorted.map { $0.entryKind == .heading ? $0.includeNotesOverride : nil })
        let collectionNotes = collection.includeNotes ?? true
        // L58: a document's headnote travels where it prints, by the cascade the assembly resolves it by — the
        // document's setting, else its section's default (the heading's own `headnoteDefault`, J24), else the
        // collection's — and under the prompt the assembly prefers for it.
        let sectionHeadnotes = CollectionOutline.sectionOverrideValues(
            refs, headingValues: sorted.map { $0.entryKind == .heading ? $0.headnoteDefault : nil })
        let sectionPrompts = CollectionOutline.sectionOverrideValues(
            refs, headingValues: sorted.map { $0.entryKind == .heading ? $0.summaryPromptIdOverride : nil })
        let collectionHeadnotes = collection.defaultIncludeHeadnote ?? false
        // L46: a document's passages travel where it prints in them, by the depth's cascade: its own, its section's,
        // else the collection's.
        let sectionDepths = CollectionOutline.sectionBodyDepthOverrides(refs)
        let collectionDepth = collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue
        let entries: [FRUSCollectionFile.Entry] = sorted.indices
            .compactMap { index in
                let entry = sorted[index], depth = depths[index]
                switch entry.entryKind {
                case .document:
                    let notesPrint = entry.includeNotesOverride ?? sectionNotes[index] ?? collectionNotes
                    let notes = includeNotes && notesPrint
                        ? resolveNoteTexts(entry).filter { !$0.isEmpty }
                        : []
                    let headnotePrints = entry.includeHeadnote ?? sectionHeadnotes[index] ?? collectionHeadnotes
                    let headnote = headnotePrints
                        ? resolveHeadnote(entry, entry.summaryPromptIdOverride ?? sectionPrompts[index]
                                            ?? collection.summaryPromptId)
                        : nil
                    let inPassages = CollectionBodyDepth.resolve(entryOverride: entry.bodyDepthOverride,
                                                                 sectionOverride: sectionDepths[index],
                                                                 collectionDefault: collectionDepth) == .selectedPassages
                    let passages = inPassages ? resolvePassages(entry) : []
                    return FRUSCollectionFile.Entry(
                        kind: CollectionEntryKind.document.rawValue,
                        documentId: entry.documentId,
                        volumeId: entry.volumeId,
                        bodyDepthOverride: entry.bodyDepthOverride,
                        // M3 title override — portable plain text (document entries only).
                        // Write-minimum: an empty/nil override omits the key, keeping the
                        // file byte-identical to pre-M3.
                        titleOverride: entry.titleOverride.flatMap { $0.isEmpty ? nil : $0 },
                        text: nil,
                        richText: nil,
                        // The document's own setting as it is set (L58; decision 193; J6): Default (nil) omits the
                        // key, so a headnote-free entry stays byte-identical, and Off is written as Off, where it
                        // was left out and read back as Default. The draft's id is not written (decision 166).
                        includeHeadnote: entry.includeHeadnote,
                        // Phase 5 override keys — nil (every untouched entry) emits
                        // nothing. selectedHighlightIds NEVER serializes (device-local
                        // highlight UUIDs; the highlights don't travel with the file).
                        applyHighlightsOverride: entry.applyHighlightsOverride,
                        includeNotesOverride: entry.includeNotesOverride,
                        includeSourceNoteOverride: entry.includeSourceNoteOverride,
                        includeFootnotesOverride: entry.includeFootnotesOverride,
                        summaryPromptIdOverride: entry.summaryPromptIdOverride,
                        includeRelatedDocuments: entry.includeRelatedDocuments,
                        notes: notes.isEmpty ? nil : notes,
                        // L58: the headnote the document prints, as its text with its writer (decision 166).
                        headnote: headnote,
                        // L58: the compiler's date line, written where it is set, as the title is.
                        dateLine: entry.dateLine.flatMap { $0.isEmpty ? nil : $0 },
                        // L46: the passages the document prints from, as their text, where it prints in them.
                        passages: passages.isEmpty ? nil : passages,
                        summaryPromptName: entry.summaryPromptIdOverride.flatMap(standardPromptName)
                    )
                case .heading:
                    return FRUSCollectionFile.Entry(
                        kind: CollectionEntryKind.heading.rawValue,
                        documentId: nil,
                        volumeId: nil,
                        bodyDepthOverride: entry.bodyDepthOverride,
                        // The outline-resolved level; the default (1) is omitted so a
                        // flat collection's entries carry no v2 key at all.
                        level: depth == 1 ? nil : depth,
                        text: entry.text,
                        richText: nil,
                        // Phase 5 override keys — a heading's are its section defaults.
                        applyHighlightsOverride: entry.applyHighlightsOverride,
                        includeNotesOverride: entry.includeNotesOverride,
                        includeSourceNoteOverride: entry.includeSourceNoteOverride,
                        includeFootnotesOverride: entry.includeFootnotesOverride,
                        summaryPromptIdOverride: entry.summaryPromptIdOverride,
                        includeRelatedDocuments: entry.includeRelatedDocuments,
                        notes: nil,
                        // L58: the section's headnote default, On or Off as it is set (J24; decision 193).
                        headnoteDefault: entry.headnoteDefault,
                        summaryPromptName: entry.summaryPromptIdOverride.flatMap(standardPromptName)
                    )
                case .prose:
                    // The file schema promises RTF; the host healed a pre-RTF (Phase 3b) blob
                    // before it built the values, so shared files never propagate the legacy encoding.
                    return FRUSCollectionFile.Entry(
                        kind: CollectionEntryKind.prose.rawValue,
                        documentId: nil,
                        volumeId: nil,
                        bodyDepthOverride: nil,
                        text: entry.text,
                        richText: entry.richText,
                        notes: nil
                    )
                case .excerpt:
                    // Passage + provenance + anchors — content only, NEVER the
                    // device-local highlight UUID the excerpt may have come from.
                    return FRUSCollectionFile.Entry(
                        kind: CollectionEntryKind.excerpt.rawValue,
                        documentId: entry.documentId.isEmpty ? nil : entry.documentId,
                        volumeId: entry.volumeId.isEmpty ? nil : entry.volumeId,
                        bodyDepthOverride: nil,
                        text: entry.text,
                        richText: nil,
                        excerptStart: entry.excerptStart,
                        excerptEnd: entry.excerptEnd,
                        excerptRenderingVersion: entry.excerptRenderingVersion,
                        excerptColorTag: entry.excerptColorTag,
                        notes: nil
                    )
                case .generated:
                    // Only the block TYPE travels (Phase 6): rows are resolve-time
                    // output, recomputed from the recipient's own data.
                    return FRUSCollectionFile.Entry(
                        kind: CollectionEntryKind.generated.rawValue,
                        documentId: nil,
                        volumeId: nil,
                        bodyDepthOverride: nil,
                        text: nil,
                        richText: nil,
                        generatedBlockType: entry.generatedBlockType,
                        notes: nil
                    )
                case .unrecognized:
                    // A kind written by a newer app version: this build cannot represent
                    // it faithfully, so it is omitted from the file rather than exported
                    // as a mislabeled entry (Authoring Phase 1 guard).
                    return nil
                }
            }

        // Empty strings count as "not set": the editor treats a cleared field and a
        // never-set field identically, and neither should force a v2 file.
        let subtitle = collection.subtitle.flatMap { $0.isEmpty ? nil : $0 }
        let authorLine = collection.authorLine.flatMap { $0.isEmpty ? nil : $0 }
        let introductionText = collection.introductionText.flatMap { $0.isEmpty ? nil : $0 }
        let introductionRichText = collection.introductionRichText
            .flatMap { $0.isEmpty ? nil : $0 }
        // L58: the collection's own facts, each where it is set; the words as the stored map holds them.
        let citationStyle = collection.citationStyle.flatMap { $0.isEmpty ? nil : $0 }
        let opening = collection.opening.flatMap { $0.isEmpty ? nil : $0 }
        let labels = CollectionWording(json: collection.labelsJSON).storedWords
        let seeAlso = collection.defaultIncludeRelatedDocuments == true ? true : nil
        // L48: the page's two choices the collection keeps, each where it is set. Its paper is the device's.
        let documentBreak = collection.documentBreak.flatMap { $0.isEmpty ? nil : $0 }
        let pageNumbersInWord = collection.pageNumbersInWord == true ? true : nil
        // L193: the collection's own numbers for its documents, where it has them.
        let numbersDocuments = collection.numbersDocuments == true ? true : nil

        // Write-minimum: computed from content, never hardcoded. Any front-matter field
        // set, a colophon opt-in, any heading deeper than level 1, any member of the
        // Phase 5 footnote Bool pair, any headnote request/pick, any excerpt or
        // generated entry (so a v1-only reader can never see either kind), or any
        // per-entry override requires v2.
        let usesV2Features = subtitle != nil
            || authorLine != nil
            || introductionText != nil
            || introductionRichText != nil
            || collection.includeColophon == true
            || collection.includeProjectProvenance == true
            || collection.includeMethodAppendix == true
            || entries.contains { $0.level != nil }
            || composition.includeFootnotes != nil
            || composition.includeSourceNote != nil
            || composition.defaultIncludeHeadnote != nil
            || composition.summaryPromptName != nil
            || entries.contains { $0.includeHeadnote != nil || $0.headnoteSummaryId != nil || $0.headnote != nil }
            || entries.contains { $0.kind == CollectionEntryKind.excerpt.rawValue }
            || entries.contains { $0.kind == CollectionEntryKind.generated.rawValue }
            // M3: any non-empty per-entry title override is a v2 feature (the DTO already
            // holds nil for an empty override, so this is a pure presence check).
            || entries.contains { $0.titleOverride != nil }
            || entries.contains {
                $0.applyHighlightsOverride != nil
                    || $0.includeNotesOverride != nil
                    || $0.includeSourceNoteOverride != nil
                    || $0.includeFootnotesOverride != nil
                    || $0.summaryPromptIdOverride != nil
                    || $0.includeRelatedDocuments != nil
            }
            // L46: a document's passages.
            || entries.contains { $0.passages != nil }
            // L58: a collection's own facts, a document's date line and a section's headnote default.
            || citationStyle != nil
            || opening != nil
            || !labels.isEmpty
            || seeAlso != nil
            || entries.contains { $0.dateLine != nil || $0.headnoteDefault != nil }
            // L48: the page's two choices.
            || documentBreak != nil
            || pageNumbersInWord != nil
            // L193: the collection's own numbers.
            || numbersDocuments != nil

        guard usesV2Features else {
            // No v2 feature: a pure v1 file, byte-identical to a pre-Phase-4 export
            // (every v2 key nil, so the sorted-keys encoder omits them all).
            return FRUSCollectionFile(
                format: formatIdentifier,
                formatVersion: 1,
                name: collection.name,
                note: collection.note,
                composition: composition,
                entries: entries
            )
        }

        return FRUSCollectionFile(
            format: formatIdentifier,
            formatVersion: 2,
            // Levels and front matter degrade on a v1 reader (flat headings, ignored
            // title page) — degradation never raises the floor (Migration rule 3).
            minimumReaderVersion: 1,
            name: collection.name,
            note: collection.note,
            subtitle: subtitle,
            authorLine: authorLine,
            introductionText: introductionText,
            introductionRichText: introductionRichText,
            includeColophon: collection.includeColophon == true ? true : nil,
            includeProjectProvenance: collection.includeProjectProvenance == true ? true : nil,
            includeMethodAppendix: collection.includeMethodAppendix == true ? true : nil,
            citationStyle: citationStyle,
            opening: opening,
            labels: labels.isEmpty ? nil : labels,
            includeRelatedDocuments: seeAlso,
            documentBreak: documentBreak,
            pageNumbersInWord: pageNumbersInWord,
            numbersDocuments: numbersDocuments,
            composition: composition,
            entries: entries
        )
    }

    // MARK: - Read the DTO into values (import)

    /// The values a decoded file imports as: a new collection, its entries and any inline notes, for a
    /// host to insert (the app's `apply(_:into:)`).
    ///
    /// The imported collection gets fresh identity: new ids from `makeId` (the collection's, then for
    /// each entry its notes', its own and its headnote draft's, in file order), no timestamps (the host
    /// stamps them), no `projectIds` (device-local), no saved search, and entry order
    /// normalized to the file's positions. Inline notes are recreated as new research notes and linked via
    /// `selectedNoteIds`.
    ///
    /// **The passages a document's entry carries are kept on the new entry** (L46; the owner's answer 8): its `text`,
    /// which a document entry leaves empty by rule, holds them (`CollectionSelectedPassages.entryText(keeping:)`), and they
    /// print until the recipient chooses highlights for the document.
    ///
    /// **A headnote the file carries as its text becomes a draft of the import's own** (L58; decision 166; #1999),
    /// with its text, format and authorship, which the entry's `headnoteSummaryId` names: every import makes its own,
    /// so two imports of one file, or an import beside its original, share none. A person's headnote keeps the name
    /// the file gives its writer, else the file's `authorLine`, the sender's compiler name (decision 234), else
    /// ``CollectionHeadnoteWriter/unnamed``, so the recipient's own author line never names it (decision 194). A file
    /// before L58 carries an id instead, which is kept, as before, for the host to copy where it resolves.
    ///
    /// **A summary prompt is kept only where the host holds it** (L191; the owner's answer 935). Each device makes its
    /// prompts' ids, the standard prompts' too, so the recipient of someone else's file holds none of them by its id. One of
    /// the app's own is found by its name, which the file gives (L212). Any other is left out there, and the document or the
    /// section follows the collection's own prompt, as one that chose none does. Until L191 its id was kept, and an export with
    /// a summary to write under it stopped and said that the prompt can't be found. The maker's own file, opened again on a
    /// device that has the prompt, loses nothing but the collection's own prompt where the compiler wrote it, which no file
    /// carries.
    ///
    /// Skip-with-warning, never misdecode: an entry kind this build doesn't know (a file from a newer
    /// app version) is omitted rather than imported as a junk document entry (Authoring Phase 1
    /// guard), and `sortOrder` keeps the file's position, so relative order of the imported entries
    /// is preserved.
    ///
    /// - Parameters:
    ///   - file: The decoded file (`decode(_:)`).
    ///   - makeId: Makes each new id; a random one by default.
    ///   - holdsPrompt: Whether the host's store holds the summary prompt with an id. A host that says nothing keeps every
    ///     id a file names, as every host did before L191.
    ///   - standardPrompt: The id that the host's store has the app's own prompt of a name under, or `nil` where it has none
    ///     (L212). Asked where the host doesn't hold the file's id. The default has none.
    public static func importedValues(from file: FRUSCollectionFile,
                                      makeId: () -> UUID = { UUID() },
                                      holdsPrompt: (UUID) -> Bool = { _ in true },
                                      standardPrompt: (String) -> UUID? = { _ in nil }) -> NativeCollectionImport {
        let collectionId = makeId()
        var entries: [CollectionEntryExport] = []
        var notes: [ResearchNoteExport] = []
        var headnoteDrafts: [GeneratedSummaryExport] = []
        for (index, dto) in file.entries.enumerated() {
            guard let kind = CollectionEntryKind(rawValue: dto.kind), kind != .unrecognized else {
                #if DEBUG
                print("[NativeCollectionSerializer] Skipping entry with unrecognized kind '\(dto.kind)'")
                #endif
                continue
            }
            var noteIds: [UUID] = []
            if kind == .document, let noteTexts = dto.notes {
                for body in noteTexts where !body.isEmpty {
                    let note = ResearchNoteExport(
                        id: makeId(), documentId: dto.documentId ?? "", volumeId: dto.volumeId ?? "",
                        bodyText: body, projectIds: [], userTagIds: [], selectedSummaryIds: [],
                        linkedHighlightIds: [])
                    notes.append(note)
                    noteIds.append(note.id)
                }
            }
            let isDocument = kind == .document
            // Phase 5 override keys travel on document and heading entries (a heading's are its
            // section defaults); absent → nil, i.e. inherit. selectedHighlightIds has no file key:
            // the imported entry keeps the empty set, which means "all of the recipient's highlights"
            // when highlights apply.
            let takesOverrides = kind == .document || kind == .heading
            let entryId = makeId()
            // L58: a headnote the file carries as its text is a draft of this import's own, which the entry names.
            let draft = isDocument
                ? dto.headnote.flatMap { headnoteDraft($0, volumeId: dto.volumeId ?? "",
                                                         documentId: dto.documentId ?? "",
                                                         fileAuthorLine: file.authorLine, makeId: makeId) }
                : nil
            if let draft { headnoteDrafts.append(draft) }
            entries.append(CollectionEntryExport(
                id: entryId,
                documentId: dto.documentId ?? "",
                volumeId: dto.volumeId ?? "",
                sortOrder: index,
                selectedNoteIds: noteIds,
                kind: kind.rawValue,
                // Defensive clamp on import: a level outside 1...maxLevel (a hand-edited
                // or future-writer file) degrades to the nearest valid depth, never
                // corrupts. Non-heading levels are ignored (tolerant reader).
                level: kind == .heading ? min(max(dto.level ?? 1, 1), CollectionOutline.maxLevel) : 1,
                // L46: a document entry keeps in its `text` the passages the file brought (the owner's answer 8), the
                // field every entry has, which a document's leaves empty by rule; nothing else of a document's is text.
                text: isDocument ? CollectionSelectedPassages.entryText(keeping: dto.passages ?? []) : dto.text,
                richText: dto.richText,
                // Phase 5 excerpt anchors (content + provenance travel on the shared
                // fields above; anchors keep precision rendering possible per A9).
                excerptStart: kind == .excerpt ? dto.excerptStart : nil,
                excerptEnd: kind == .excerpt ? dto.excerptEnd : nil,
                excerptRenderingVersion: kind == .excerpt ? dto.excerptRenderingVersion : nil,
                excerptColorTag: kind == .excerpt ? dto.excerptColorTag : nil,
                // Phase 6: the block TYPE reconstructs verbatim — including a raw
                // value this build doesn't know (a newer writer's vocabulary), which
                // stays an inert generated entry: placement preserved, skipped at
                // resolve/render, re-exported intact. Rows never travel; they
                // re-resolve from the recipient's own data.
                generatedBlockType: kind == .generated ? dto.generatedBlockType : nil,
                // M3 title override (absent in pre-M3 files → nil → derived title).
                titleOverride: isDocument ? dto.titleOverride : nil,
                bodyDepthOverride: dto.bodyDepthOverride,
                applyHighlightsOverride: takesOverrides ? dto.applyHighlightsOverride : nil,
                includeNotesOverride: takesOverrides ? dto.includeNotesOverride : nil,
                includeSourceNoteOverride: takesOverrides ? dto.includeSourceNoteOverride : nil,
                includeFootnotesOverride: takesOverrides ? dto.includeFootnotesOverride : nil,
                // L191 (the owner's answer 935): a prompt of the sender's that the host doesn't hold is left out, but one of
                // the app's own, which the host has under its name (L212).
                summaryPromptIdOverride: takesOverrides
                    ? dto.summaryPromptIdOverride.flatMap { holdsPrompt($0) ? $0 : nil } ?? dto.summaryPromptName.flatMap(standardPrompt)
                    : nil,
                selectedHighlightIds: [],
                includeRelatedDocuments: takesOverrides ? dto.includeRelatedDocuments : nil,
                // Phase 5 headnote keys (absent in older files → nil = Default, which resolves to
                // the collection default — false for imported collections, so unchanged behavior). Off is
                // Off (L58; decision 193). The draft made from the file's text wins over an id it names.
                includeHeadnote: isDocument ? dto.includeHeadnote : nil,
                headnoteSummaryId: isDocument ? (draft?.id ?? dto.headnoteSummaryId) : nil,
                // L58: the compiler's date line, and a section's headnote default, each on its own kind.
                dateLine: isDocument ? dto.dateLine : nil,
                headnoteDefault: kind == .heading ? dto.headnoteDefault : nil
            ))
        }
        let collection = CollectionExport(
            id: collectionId,
            // Trimmed, as both editors save a name (#1497): a file names its collection as it was, and a name of
            // spaces, or one padded with them, came in verbatim.
            name: file.name.trimmingCharacters(in: .whitespacesAndNewlines),
            note: file.note,
            projectIds: [],
            entries: entries,
            // v2 front matter (all absent in v1 files → the model defaults, i.e. today's behavior).
            subtitle: file.subtitle,
            authorLine: file.authorLine,
            introductionText: file.introductionText,
            introductionRichText: file.introductionRichText,
            includeColophon: file.includeColophon ?? false,
            includeProjectProvenance: file.includeProjectProvenance ?? false,
            includeMethodAppendix: file.includeMethodAppendix ?? false,
            defaultBodyDepth: file.composition.defaultBodyDepth,
            footnoteStyle: file.composition.footnoteStyle,
            // Phase 5 pair (absent in v1 / pre-Phase-5 files → nil, i.e. derive from the
            // legacy footnoteStyle just applied above).
            includeFootnotes: file.composition.includeFootnotes,
            includeSourceNote: file.composition.includeSourceNote,
            tocStyle: file.composition.tocStyle,
            applyHighlights: file.composition.applyHighlights,
            includeNotes: file.composition.includeNotes,
            includeWordCloud: file.composition.includeWordCloud,
            // Absent (older files / no headnote default) → false, unchanged behavior.
            defaultIncludeHeadnote: file.composition.defaultIncludeHeadnote ?? false,
            // L212: the app's own prompt the file names, as this host has it; absent → the host's own choice.
            summaryPromptId: file.composition.summaryPromptName.flatMap(standardPrompt),
            // L58: the collection's own facts; absent → nil (or See also off), which reads as 1.0 prints.
            citationStyle: file.citationStyle,
            opening: file.opening,
            labelsJSON: labelsJSON(file.labels),
            defaultIncludeRelatedDocuments: file.includeRelatedDocuments ?? false,
            // L48: the page's two choices; absent → nil (or no page numbers), which reads as each format's own break.
            documentBreak: file.documentBreak,
            pageNumbersInWord: file.pageNumbersInWord ?? false,
            // L193: absent → no numbers of its own.
            numbersDocuments: file.numbersDocuments ?? false
        )
        return NativeCollectionImport(collection: collection, notes: notes, headnoteDrafts: headnoteDrafts)
    }

    /// The draft an import makes of a headnote a file carries (L58): its text, format and authorship, and a person's
    /// name — the file's, else its author line's, else ``CollectionHeadnoteWriter/unnamed``. `nil` for a headnote with
    /// no words or with an authorship this build does not know, which the import leaves out rather than guess whether
    /// Apple Intelligence wrote it.
    private static func headnoteDraft(_ headnote: FRUSCollectionFile.Headnote, volumeId: String, documentId: String,
                                      fileAuthorLine: String?, makeId: () -> UUID) -> GeneratedSummaryExport? {
        guard let text = headnote.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let authorship = headnote.summaryAuthorship else { return nil }
        let writerName: String?
        switch authorship {
        case .aiGenerated:
            writerName = nil
        case .aiEdited, .userWritten:
            if let given = headnote.writerName {
                let name = given.trimmingCharacters(in: .whitespacesAndNewlines)
                writerName = name.isEmpty ? CollectionHeadnoteWriter.unnamed : name
            } else {
                writerName = CollectionHeadnoteWriter.name(storedName: nil, authorLine: fileAuthorLine)
                    ?? CollectionHeadnoteWriter.unnamed
            }
        }
        return GeneratedSummaryExport(
            id: makeId(), documentId: documentId, volumeId: volumeId,
            promptId: GeneratedSummaryExport.headnoteDraftPromptId, responseText: text,
            responseFormat: headnote.responseFormat, wasChunked: false,
            authorship: authorship, isHeadnoteDraft: true, writerName: writerName)
    }

    /// A file's `labels` as the collection stores them (`Collection.labelsJSON`): the map as JSON with its keys sorted,
    /// every name kept; `nil` for none.
    private static func labelsJSON(_ labels: [String: String]?) -> String? {
        guard let labels, !labels.isEmpty else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(labels)).flatMap { String(data: $0, encoding: .utf8) }
    }
}

// MARK: - NativeCollectionImport

/// What a `.fruscollection` file imports as (`NativeCollectionSerializer.importedValues(from:)`): a new
/// collection's values, the research notes its document entries carry and the headnote drafts made from their
/// headnotes, for a host to insert.
///
/// Version history:
///   1.0 — 2026-10-27 (FRUS Explorer Light, S18b): initial implementation, the values the app's
///          `apply(_:into:)` inserted directly before
///   1.1 — L58: `headnoteDrafts`, a draft of the import's own for each headnote the file carries as its text
public struct NativeCollectionImport: Sendable {
    /// The new collection: its composition, front matter and settings, and every entry the file carried
    /// that this build knows, each at the file's position and pinned to the notes it brought.
    public var collection: CollectionExport
    /// The research notes the file's document entries carried, recreated, in file order.
    public var notes: [ResearchNoteExport]
    /// The headnote drafts made from the headnotes the file's document entries carried as their text (L58), in file
    /// order, each named by its entry's `headnoteSummaryId` and marked `isHeadnoteDraft`.
    public var headnoteDrafts: [GeneratedSummaryExport]

    /// Creates an import's values.
    public init(collection: CollectionExport, notes: [ResearchNoteExport], headnoteDrafts: [GeneratedSummaryExport] = []) {
        self.collection = collection
        self.notes = notes
        self.headnoteDrafts = headnoteDrafts
    }
}
