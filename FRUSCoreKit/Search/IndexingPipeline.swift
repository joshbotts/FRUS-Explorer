// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation
#if canImport(OSLog)
import OSLog
#endif
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

private let SQLITE_TRANSIENT_IP = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

// MARK: - IndexingPipeline

/// Processes downloaded FRUS volume XML files into the FTS5 search index and
/// auxiliary SQLite tables (`cross_references`, `page_ranges`, `document_cache`,
/// `document_dates`).
///
/// ## Architecture
/// `IndexingPipeline` is an actor. It owns:
/// - A reference to `FTS5Store` for all FTS5 virtual-table operations.
/// - A raw SQLite connection to the same database file for four auxiliary tables.
///
/// Both connections share the same WAL-mode SQLite file; SQLite serialises writers
/// automatically so concurrent access is safe.
///
/// ## Concurrency
/// `indexAllVolumes()` uses `withThrowingTaskGroup` with a sliding-window pattern
/// to run up to `concurrencyLimit` XML parsers concurrently. XML parsing runs via
/// `nonisolated parseAndExtract`, which leaves the actor's executor free. Storage
/// into SQLite is serialised through the actor.
///
/// ## Auxiliary Tables
/// | Table | Purpose |
/// |---|---|
/// | `cross_references` | Directed edges from `<ref>` elements |
/// | `page_ranges` | One row per `<pb>` inside a document, plus one per document for the page it begins on (`is_start`, #1503) |
/// | `document_cache` | Un-stemmed field text enabling incremental summary/note updates |
/// | `document_dates` | Structured ISO 8601 dates for `SearchService` date filtering |
/// | `person_mentions` | One row per unique person ref per document (Session 39) |
///
/// ## section_id and is_start in page_ranges
/// `section_id` equals the document's own `xml:id` on every row, so it groups nothing: each
/// document is its own "section", and no reader groups by it (#1503 corrected the claim this note
/// made until then, that it distinguished pagination restarts between compilation sections). A
/// break is recorded against the document whose div contains it; a break between documents is
/// recorded only as the next document's START row (`is_start = 1`), the page it begins on — the
/// last `<pb>` before its first printed text (`FRUSDocumentAST.startPage`), written for a document
/// or an editorial note, never for a prose section promoted to a quasi-document (#1503 review
/// round 1). `PageSpanResolver` reads both, for Citation Lookup, the reader's page links and
/// `resolvePageBasedCrossReferences`.
///
/// Version history:
///   1.0 — Session 09: initial implementation
///   1.1 — Session 36: structured date extraction via `<date @when/@from/@to>` AST nodes;
///          `extractStructuredDate(from:)` replaces `parseDateISO` as primary call site;
///          `dateIndexVersion` UserDefaults key added for migration detection
///   1.2 — Session 37: `extractCrossReferences` now populates `context` with the plain
///          text of the enclosing `<note>` or `<div type="editorialNote">` (≤500 chars,
///          truncated at word boundary); `<ref>` in bare paragraphs still gets nil context
///   1.3 — Session 38: `is_editorial_note` column added to `document_cache` and `frus_documents`;
///          `DocumentBrowserEntry.isEditorialNote` populated from the new column
///   1.4 — Session 39: `person_mentions` table added; `extractPersonRefs` populates it
///          during indexing; `PersonMentionRow` private struct added
///   1.5 — Session 41: `persons` and `terms` tables added; glossaries persisted during indexing
///   1.6 — Session 48: FTS5 schema version tracking added; `needsFTSRebuildReindex` / `markFTSRebuildReindexComplete()`
///   1.7 — Session 51: iOS batch-size throttle; memory-warning observer; `Task.yield()` between
///          FTS5 batches; `progressStream: AsyncStream<IndexingProgressUpdate>` for inline capsule
///   1.8 — Session 54: `effectiveConcurrencyLimit` caps `indexAllVolumes` to 1 on iOS;
///          `storeIndexData` co-batches FTS5 and `document_cache` writes to reduce peak RSS
///   1.9 — Session 73: `fetchDocumentBodyText(volumeId:documentId:)` made public; used by
///          collection export's SQLite fast-path before falling back to XML parsing
///   2.0 — Session 75: `indexAllVolumes` switched from `withThrowingTaskGroup` to a
///          non-throwing `withTaskGroup` with per-volume error handling; failed volumes
///          emit `.failed` progress events and the remaining batch continues; duplicate
///          rows in `cross_references`/`person_mentions` on re-index fixed by deleting
///          existing volume rows before inserting; `extractStructuredDate.collectDateNodes`
///          now skips `.footnote` descendants (fixes date corruption from footnote <date>
///          references); `currentDateIndexVersion` bumped to 4
///   2.1 — Session 76: `document_dates` gains `date_iso_max` column; date filtering uses
///          interval overlap (`date_iso <= rangeEnd AND COALESCE(date_iso_max, date_iso)
///   2.2 — Session 88: `datesByDocumentKey(_:)` for timeline year grouping
///          >= rangeStart`) instead of point comparison; `extractDateRange` replaces
///          single-value extraction, using `frus:doc-dateTime-min`/`max` from the AST
///          when present and falling back to per-attribute priority logic; `collectDateNodes`
///          extracted to a shared private helper; `currentDateIndexVersion` bumped to 5
///   2.2 — Session 78: `.attachment` added to the exhaustive `plainText` and `children`
///          computed-property switch sites so attachment body text is included in the
///          full-text search index
///   2.3 — Session 118: `optimize()` moved from `FTS5Store.insertBatch` to a single
///          post-batch call in `indexAllVolumes` and `indexVolume`; eliminates O(n²)
///          performance regression that caused 60+ min corpus indexing; `#if DEBUG`
///          prints replaced with `os.Logger` (always-on, viewable in Console.app)
///   2.4 — Session 118 (follow-up): fix `page_ranges` duplicate rows on re-index (plain
///          INSERT with no pre-delete); fix `docsPerSecond` always 0 during `indexAllVolumes`
///          (`volumeIndexingStartTime` never set); fix `metadataStream` dark during bulk
///          indexing (`emitMetadata` never called); add per-volume `.reading` update in
///          `indexAllVolumes`; carry `volumeId` through parse-failure events (was "unknown")
///   2.5 — Session 119: `allDocumentDates()` — full-table scan returning every indexed
///          document's `date_iso`; used by `CorpusAnalyticsService` to bucket analytics
///          results by actual document date rather than volume start year
///   2.6 — Session 123: emit `.optimizing` + `.complete` IndexingProgressUpdate events
///          around the post-batch `fts5Store.optimize()` call so the bulk-reindex UI
///          doesn't appear to stall during the 30–60 s optimise phase. Previously the
///          only completion signal was on the legacy `progressContinuation` stream,
///          which `AppState.connectIndexingProgress` does not observe.
///   2.7 — Session 123: search performance pass:
///          • `documentDates` + `documentBodyTexts` use CTE VALUES joins instead of
///            `volume_id || '/' || document_id IN (…)` — composite PK index now used
///            instead of a full table scan (83k-row scan → 400-row index lookup per chunk).
///          • `documentBodyTextsAndDates` combined function fetches both values in one
///            SQL statement, halving actor round-trips during search post-processing.
///          • `PRAGMA temp_store=MEMORY` added to keep CTE materializations in RAM.
///   2.8 — Session 129: `documentBodyTextsAndDates` extended to also return `header` and
///          `dateline` from `document_cache`. `SearchService` now substitutes these
///          unstemmed values for the FTS5-indexed (Porter-stemmed) ones so search result
///          rows display the original document text rather than stemmed tokens.
///   2.9 — Session 129: `datesByDocumentKey` silent 500-pair cap replaced with chunked
///          queries (499 strings/chunk, matches 999-variable limit); `currentDateIndexVersion`
///          bumped to 6 to trigger a full clean reindex on devices that accumulated FTS5
///          duplicate rows before the Session 118 `deleteVolume()` fix.
///   3.0 — Current session: `resolvePageBasedCrossReferences(volumeId:)` post-indexes
///          TEI `<ref target="#p{N}">` / `<ref target="#pg{N}">` page references to their
///          containing document IDs via the `page_ranges` table; called in `storeIndexData`
///          after both tables are populated.
///   3.1 — Session 2026-06-08: large-corpus indexing stability:
///          • `PRAGMA wal_checkpoint(PASSIVE)` after each volume in `indexAllVolumes` to
///            prevent the WAL file from growing unboundedly (~50 MB peak vs 1 GB+ before).
///          • `autoreleasepool` added to `FRUSDocumentParser.parseVolumeFull` around the
///            `XMLParser.parse()` call to drain ObjC autorelease pools between volumes,
///            reducing peak RSS spikes that could trigger iOS jetsam kills mid-batch.
///   3.2 — Session 2026-06-08: Volume Front Matter feature:
///          • `VolumeStructureParserDelegate.structuralTypes` extended with `"prefatoryNote"`,
///            `"sources"`, `"persons"`, `"terms"` so front-matter sections are captured.
///          • `volumeSources(forVolumeId:)` public query added to surface front-matter archival
///            sources for `VolumeSourcesView`.
///   3.3 — Session 2026-06-08: `documentBodyTextsAndDates` extended to also return
///          `frontMatterKeys: Set<String>` — the set of `"volumeId/documentId"` composite
///          keys for rows where `is_front_matter = 1`. `SearchService` uses this to populate
///          `SearchResult.isFrontMatter` so the search UI can badge front-matter results.
///   4.0 — Session 2026-06-09: external-content FTS5 redesign.
///          • `frus_documents` and the new `user_content` table are external-content
///            FTS5 tables over `document_cache`, maintained by SQL triggers created in
///            `setupDatabase`. `document_cache` is the single write path for document
///            text; the FTS5 tables store only the inverted index (porter unicode61).
///          • Re-indexing UPSERTs cache rows in place — preserving rowids (the FTS5
///            key) and user fields (`summary_text`, `note_text`, `user_tag_ids`),
///            which `INSERT OR REPLACE` previously wiped on every re-index.
///          • Summary/note/tag updates are single-row `document_cache` UPDATEs; the
///            `AFTER UPDATE OF` triggers re-tokenize only the affected FTS5 table.
///          • `searchDocuments`/`searchDocumentsCount` run the combined corpus +
///            user-content search with all structured filters in SQL — exact
///            pagination, no overscan, one round-trip per search.
///          • `rebuildSearchIndexFromCache()` rebuilds both FTS5 tables from
///            `document_cache` via the FTS5 `rebuild` command (migration fast path —
///            no XML re-parse).
///          • Removed: `frontMatterDocumentKeys`, `documentBodyTexts(AndDates)`
///            (subsumed by `searchDocuments`), per-document FTS5 delete loops.
///   4.1 — Session 154: `checkIndexIntegrity()` runs `PRAGMA quick_check` plus an
///          `integrity-check` (rank=1) on both `frus_documents` and `user_content`,
///          returning a list of problem descriptions for the Storage settings pane.
///          `rebuildSpotlightIndex()` clears and re-submits the Spotlight index from
///          `document_cache` without re-parsing XML; `submitSpotlightItems(for:)` and
///          the new method now share a `makeSearchableItem` helper.
///   4.2 — Session 2026-07-03 (people-eval audit): person-mention `ref` normalisation
///          strips a `volumeId#` prefix (split-set volumes point part 2's body at part 1's
///          persons list — `currentDateIndexVersion` → 13); person rollup v8: junk-name
///          purge hardening, clusterer cannot-link/suffix/Mrs guardrails, and the cluster
///          authority id picked by majority-of-mentions (`majorityAuthorityId`) instead of
///          input order (`currentPersonRollupVersion` → 8).
///   Rollup v9 (#736) — the bundled crosswalk grew by 6,765 anchors across 56 volumes, lifting
///   coverage of the person index from 78.5% to 89.3%. Measured against the shipped artifact,
///   6,454 of the newly-covered records land in a cluster ALREADY carrying that canonical id
///   (pure confirmation), 786 in a cluster that had none, and 90 in a cluster carrying a
///   different one — those 90 are pulled out, which is a de-conflation in the same direction v8
///   was arguing. No clusterer logic changed; only its input did, which is exactly what a version
///   bump is for.
///   4.3 — Source Explorer Phase 1 (Session 2026-07-03): `extractSourceNote` ports the
///          frus-sources locator chain — head/note/p/seg[@type="source"] →
///          head/note[@type="source"] → top-level inline note — fixing the dominant
///          audit bug: only top-level notes were scanned, so ~77k documents in 1955–1991
///          volumes (which nest the note in `<head>`) had no stored source note (<1%
///          coverage vs 90–95% pre-1955). `[Source: …]` wrappers normalise to
///          `Source: …` so both encodings store one shape and structured
///          (`citation_era='structured'`) rows now exist. `extractHeader` excludes
///          footnote children of `<head>` (cleaner titles — the nested note previously
///          leaked into `document_cache.header`). `document_sources` gains a
///          `classification` column (S1: sentence 2 of the note when it matches the
///          classification-marking vocabulary; store-only).
///          `currentDateIndexVersion` → 14.
///   4.4 — Source Explorer Phase 1 adversarial-review fixes (Session 2026-07-03):
///          `extractSourceNote` gates the pattern-2 whole-note fallback — a head-nested
///          `<note type="source">` whose text lacks a `Source:`/`[Source:` prefix is an
///          editorial remark in the 29 dual-encoding documents, so it now defers to the
///          top-level note (restoring the real decimal/lot citation in 25 pre-1955 docs)
///          and is used only when no top-level note yields text (~1,991 docs with no
///          alternative). `extractHeader` excludes `.footnote` *descendants* of `<head>`
///          via `plainTextExcludingFootnotes` (68 titles nested the note inside
///          `<hi>`/`<persName>`/`<p>` markup). `currentDateIndexVersion` → 15.
///   4.5 — Source Explorer Phase 3 step 1 (Session 2026-07-03): `volume_sources` gains
///          normalized match-key columns `lot_file_norm` (canonical compact lot key,
///          matching `document_sources.lot_file_norm`) and `decimal_class`
///          (subject-numeric / decimal class-leaf location), populated from the
///          reworked `SourcesParserDelegate` (shared lot grammar, outline inheritance,
///          series validity gate, `kind='bibliography'` for listofworks rows).
///          Drop-and-recreate migration keyed on the missing `lot_file_norm` column;
///          `currentDateIndexVersion` → 18.
///   4.6 — Source Explorer Phase 3 step 2 (Session 2026-07-03): matcher rework — no
///          parse-output change, so no index-version bump. `relatedByLotFile` is a
///          single indexed `lot_file_norm` equality (the 4-variant `IN` retired; both
///          sides write the canonical compact key at parse time, so coverage is
///          structural). `relatedByCollection` becomes a normalized comma-boundary
///          prefix match (doc side appends ", Box N") tolerant of both stored
///          record-group forms ("84" / "RG-84"). New volume-level match paths:
///          `relatedByDecimalClass` (front-matter class leaves vs decimal/CFPF rows,
///          S3 lean — prefix match, no period segmenting) and the presidential-library
///          path (`archivalNeighbors(forLotFile:…)` gains `repository`/`decimalClass`
///          and routes library repositories through `relatedByPresidentialLibrary`).
///          LIKE inputs are wildcard-escaped; basis strings localized.
///   4.7 — Source Explorer Phase 3 verification fixes (Session 2026-07-03): the class
///          path made real end-to-end. `document_sources` gains an indexed
///          `decimal_class` column — the canonical class location
///          (`SourceNoteParser.decimalClassKey`: collapsed whitespace, Unicode
///          dashes → ASCII hyphen) extracted from central-files-shaped citations
///          (`.centralFiles`, `.cfpfFile`, and `.naraCollection` rows naming the
///          central files, whose subject-numeric leaf was previously unstored).
///          `relatedByDecimalClass` becomes an indexed equality/prefix lookup on that
///          column (the era-gated `series_name` LIKE fan-out retired — it starved:
///          structured rows were invisible to it and narrative decimal rows often
///          stored no location). `currentDateIndexVersion` → 19.
///   4.8 — Source Explorer Phase 3 adversarial-review fixes (Session 2026-07-03):
///          real bibliography detection (`Published Sources` pseudo-heading subtrees
///          and section heads — the Version-18 `listofworks` trigger matched zero
///          corpus volumes), class-gate hardening (run-together `RG59`/`NYFRC`,
///          numbered issuances, PRC accessions rejected; citation class scan bounded
///          to the citation sentence), plural/spaced-suffix lot grammar, and
///          matcher doc-comment corrections (`relatedByDecimalClass` is a covering-
///          index scan, not a seek — SQLite's LIKE prefix optimization cannot engage
///          on the BINARY-collated column). `currentDateIndexVersion` → 20.
///   4.9 — Source Explorer Phase 4 step 2 (Session 2026-07-03): collection-authority
///          app wiring — no parse-output change, so no index-version bump.
///          `localCollectionStats` computes the S5 local counts for a bundled
///          authority record (indexed documents citing it + their distinct volumes)
///          from the normalized-key columns; `archivalNeighbors(forLotFile:…)` gains
///          a display-time **alias fallback** (`CollectionAliasFallback`, built from
///          the bundled authority record): when every direct key path returns zero,
///          the authority's lot key and then its merged alias forms are retried
///          through the same match paths, bridging the Phase-3 grain mismatches
///          (library sub-collections, heading-level series names).
///  4.10 — Source Explorer Phase 4 adversarial review (Session 2026-07-04): no
///          parse-output change, so no index-version bump. `collectionNeighbors`
///          lists a whole authority record's neighbors through the **same** OR-union
///          clause `localCollectionStats` counts with (`collectionMatchClause` —
///          one clause, one truth; the Collection detail sheet total now always
///          equals the S5 count), and the form window widens 8 → 13
///          (`collectionMatchFormCap`: canonical name + the artifact's 12-alias cap,
///          which one record has exceeded since #1468 — see the constant).
///  4.11 — Source Explorer Phase 5 step 1 (Session 2026-07-04): no parse-output
///          change, so no index-version bump. Batched three-state neighbor counts:
///          `neighborCountKey(forLotFile:…)` is the single path-selection truth
///          (`directArchivalNeighbors` now dispatches on it) and
///          `archivalNeighborCounts(forKeys:)` resolves a whole volume's keyed
///          source entries in one round-trip per key family (lot IN + GROUP BY;
///          UNION ALL of per-key COUNT branches reusing the per-tap WHERE builders
///          `classLeafPatterns` / `libraryMatchClause` / `rgSeriesClause`). The
///          Phase-4 alias fallback is deliberately excluded from counts (a zero
///          badge stays tappable and the sheet may exceed it — documented there).
///  4.12 — CA-4 review fix (Session 2026-07-04): no parse-output change, so no
///          index-version bump. `allDocumentKeysWithDates()` enumerates every indexed
///          document (`document_cache`) LEFT JOINed to its optional `date_iso`, so
///          `CorpusAnalyticsService`'s normalization denominator can count undated
///          documents via the volume-start-year fallback — the same population the
///          term-frequency numerator counts — instead of only the dated subset.
///  4.13 — Page-reference resolution fix (Session 2026-07-05): `currentDateIndexVersion`
///          → 21 (parse-output change forces a one-time re-index). FRUS TEI marks each
///          printed page `<pb n="427" xml:id="pg_427"/>` and references it with
///          `<ref target="#pg_427">` — the raw fragment stored is `pg_427` (underscore).
///          `resolvePageBasedCrossReferences` previously matched only the no-underscore
///          `p{N}`/`pg{N}` GLOB and stripped with `dropFirst(2)`, so it resolved zero
///          of the ~2M `pg_{N}` page references — they persisted as phantom `pg_N`
///          targets in every `cross_references`-based feature (CA-6 analytics, the
///          cross-reference graph, the volume connection matrix). Now matches the real
///          `pg_[0-9]*` form, strips `pg_` (`dropFirst(3)`), and resolves via the shared
///          `PageSpanResolver.documentContaining(page:in:)` — the same span-containing
///          algorithm the reader (`PageRangeStore`) uses — so the graph agrees with the
///          footnote links. Roman/front-matter anchors (`pg_III`) and cross-volume page
///          refs stay unresolved (no containing document).
///   Session 09: document-level subject tags retired — `subject_tag_ids` is written
///         NULL (column kept for schema stability; no `currentDateIndexVersion`
///         bump — an emptied derived column, not a parse-semantics change) and the
///         subject-tag WHERE filter is neutralized; `subjectTagStore` dependency
///         removed from the initializer.
///   Session 4 / #243: the person-rollup staleness gate compares a deterministic
///         content fingerprint of the override set (`overrideFingerprint`) instead of
///         its count — a remove-plus-add that nets the same count (routine once the
///         corrections manager's undo exists) now correctly reconsolidates; the old
///         `personRollupOverrideCount` UserDefaults value is cleaned up on first stamp.
///   Session 7 / #240B: `cross_references.is_broken` column + per-volume
///         `markBrokenCrossReferences` (runs before page resolution) + the gated
///         `applyBrokenRefsIndexIfNeeded` backfill keyed to the bundled index's
///         `generated` stamp. Review fix: `resolvePageBasedCrossReferences` enforces
///         its same-volume-only contract (`target_volume_id IS NULL`) —
///         `currentDateIndexVersion` → 22 (see the v22 note above).
///  4.14 — 2026-09-13: `sourceExplorerFacts(volumeId:documentId:)` (header, dateline and
///         serial in one seek, stepped through `auxStep`) replaces `despatchSerial(volumeId:documentId:)`;
///         `cachedVolumeStructure` steps through `auxStep` too, so a read fault throws rather than
///         reading as no structure
///  4.15 — 2026-09-23 (#1375, #1372): stored titles and datelines join their pieces the way the
///         page prints them (`FRUSASTNode.joinPrinted`) instead of with a space at every markup
///         boundary, and `extractHeader` reads an editorial note's head through its wrapper.
///         `currentDateIndexVersion` → 55 (see the v55 note there).
///  4.16 — 2026-09-23 (#1389): `currentDateIndexVersion` → 56 — a section's stored structure
///         title is its own first `<head>`, without other headings inside it or the footnote
///         inside that head (see the v56 note).
///  4.17 — 2026-09-23 (#1369): `currentDateIndexVersion` → 57 — `n="0"` is no printed label,
///         which moves `external_citations.note_label` for four notes (see the v57 note).
///  4.18 — 2026-09-23 (#1370): `currentDateIndexVersion` → 58 and `currentPersonRollupVersion` → 10.
///         The persons list keeps a role whole and reads its years by their cue words (see the v58
///         note); the rollup stops writing the authority's birth and death years into
///         `start_year`/`end_year`, and the mention-era query skips front matter (see the v10
///         note). The rollup gate also rebuilds when the installed date-index version differs from
///         the one the rollup was built against, and `indexAllVolumes` drops the cluster-input cache
///         after each volume it stores.
///  4.19 — 2026-09-24 (#1390): both `external_citations` readers select `citation_index`, and
///         `ExternalCitation.id` includes it, so two citations of one unit in one note no longer
///         share an id. Read-side only: the column has been stored since #784, so no index bump.
///  4.20 — 2026-09-24 (#1421): `currentDateIndexVersion` → 59 and `currentSpotlightSchemaVersion` →
///         4. `body_text`, the stored footnote text and the source note are joined the way the page
///         prints them, through `PrintedText` — the rule #1375 gave the titles and datelines, with a
///         block's edge kept spaced (see the v59 note). Review round 1: `installedDateIndexVersion`,
///         which the word cloud stamps its persisted results with, and
///         `foreignArchiveSeriesLength`, the cut an Archive Visit key relies on.
///  4.21 — 2026-09-25 (#1460, #1466, #1469): `currentDateIndexVersion` → 60 — a narrative source
///         note's file number comes from its citation sentence and is never a date, a
///         Subject-Numeric designator keeps a neighbour route (review round 1), and the
///         Sources parser skips a nested persons or abbreviations list and carries a childless
///         repository heading to the items after it (see the v60 note).
///  4.22 — 2026-09-26 (#1503): `currentDateIndexVersion` → 61 — `page_ranges` records the page
///         each document begins on (`is_start`, a new column), a page printed as `[31]` is page
///         31, and `resolvePageBasedCrossReferences` stores a page reference against the document
///         that begins on the page (see the v61 note). Review round 1, still v61: a start row for
///         a document or editorial note only, never a promoted prose section, and `[31]` is page
///         31 only when its break's id names that page, `pg_31` (`PageNumber.unnumbered`).
///  4.23 — 2026-09-26 (#1489): `currentDateIndexVersion` → 62 — a central-file note's stored file
///         is the one it cites, never a segment ahead of it (the series' era, a record group, a
///         withheld-pages count), a volume number, prose or a URL, and a note led by a U.N. document
///         symbol is a publication (see the v62 note). Review round 1 corrected that note's example
///         and its count of moved `series_name` rows.
///  4.24 — 2026-09-26 (#1522): `isIndexingUnfinished(_:)` — whether a volume's indexing started and
///         has not finished, from the interrupted-indexing sentinel, so the citation lookup never
///         reports a document absent from a volume whose rows may not all be written yet. Read-side
///         only, so no index bump. Review round 1: `indexVolume` awaits `volumeStoredTestHook` too,
///         after it stores its volume and before the sentinel marks it completed (`nil` in the app).
///  4.25 — 2026-10-01 (#1509, #1510, #1511): `currentDateIndexVersion` → 63 — a page reference's
///         edge goes to the document its footnote names among several on the cited page
///         (`CrossReferenceRow.citing`, `PageSpanResolver.citedDocument`; the resolution now runs
///         after `document_dates` is written, since it reads each document's day), a heading-only
///         container is no longer indexed and the breaks it leaves are written for the section after
///         them (`FRUSDocumentAST.carriedPages`), a `pg-seq` digit break is stored as
///         `other-pagination`, and a persons-list "until <event> in/on" year is an end (see the v63
///         note). Review round 1: a document a whole-index pass stops emitting, or that leaves a
///         row a different parse version wrote, is marked `vanished` with no change stamped
///         (`auxMarkVanishedRevisions` takes the pass's `RevisionRecording`), and
///         `vanishedDocumentKeys` returns stamped rows only. Review round 2:
///         `DocumentRevision.recordsRemoval` names that stamped fact, and the review sheet reads it.
///  4.26 — 2026-10-01 (#1514, #1515): `currentDateIndexVersion` → 64 — a Department of State series
///         that is not the central files is a named series, the FOIA reading room and the
///         Department's press releases are publications, and a central-file note stores a
///         Subject-Numeric designator with no number, the handbooks' spelling of a title-case one,
///         no run-on classification, and the stop of `U.S.` (see the v64 note); a Sources row under a
///         full-name library heading takes that library. Numbered after lane PAGE's 4.25 and v63,
///         which land first.
///  4.27 — 2026-10-02 (#1543): `currentDateIndexVersion` → 65 — a central-files citation is stored
///         by its form. `citation_era` gains `subject_numeric`, written for a Subject-Numeric file
///         designation or its block of years in either wording, and a decimal number cited through
///         the National Archives is stored `decimal` (see the v65 note). `relatedByDecimal` reads
///         both forms.
///  4.28 — 2026-10-02 (#1543, landing round 2): the collection authority's alias fallback no
///         longer fills the neighbour list of a document that cites the central files
///         (`aliasFallbackServes`). A query rule: nothing stored changes, so no index version.
///  4.29 — FRUSCoreKit, part 1: the printed-text walk (`FRUSASTNode`'s `plainText`, `printedText`,
///         `joinPrinted`, `isPrintedBlock` and `children`, and `PrintedText`) and
///         `normalizedWhitespace` moved, unchanged, to FRUSCoreKit's
///         `FRUSASTNode+PrintedText.swift`, and `normalizeSourceNoteWrapper` forwards to
///         `StoredSourceNote.normalizeWrapper`. Nothing stored changes, so no index version
///  4.30 — FRUSCoreKit, part 2: the pipeline moved, unchanged, into FRUSCoreKit. Its host now
///         passes the bundled data files (`IndexingResources`), the stamp store
///         (`IndexingStampStore`, which `UserDefaults` satisfies; the FTS-schema and broken-refs
///         stamps now go there too, where they went to `.standard` before) and an optional donor
///         (`IndexedDocumentDonor`). Spotlight, `updateSummary(_:)` and the app's delegating
///         initialiser are in the app's `IndexingPipeline+App.swift`; `runPostIndexPasses` runs the
///         passes after indexing in the app's order. Nothing stored changes, so no index version
///  4.31 — Session 2026-10-05 (FRUS Explorer Light, S8a): `init(readingIndexAt:fts5Store:resources:
///         volumesDirectory:)` opens an index read-only and immutable, for a host that searches and
///         browses an index another program built (`isReadOnly`). The public initialiser every caller
///         uses delegates to a private one, which runs its statements as before and in the same order
///  4.32 — 2026-10-09 (#1566): a volume's `volume_structures` row is the record that its last store
///         pass finished. `storeIndexData` withdraws it before it writes a row and writes it last,
///         for a volume with no structure too (an empty one). `volumesWithUnfinishedStore()` and
///         `isStoreUnfinished(_:)` read it, `isIndexingUnfinished(_:)` answers from it as well as
///         from the sentinel, and `volumesAwaitingIndex(excluding:)` and `finishIndexing(of:)` are the launch
///         pass that finishes a volume cut short with no sentinel left. Nothing a parse emits changes, so
///         no index version
///  4.33 — 2026-10-09 (#1582, #1591): `glossaryLookup` counts the volumes that define a term, where
///         it gave the widest wording's count, and folds the TEI source's line breaks in a term and
///         a definition as it reads them; `documentsWithUserTagIds()` and the partial index
///         `idx_document_cache_user_tag_ids`, for the app's tag-column reconcile. Nothing a parse
///         emits or the index stores changes, so no index version
///  4.34 — 2026-10-11 (#1613): `currentDateIndexVersion` → 66 — a cross-reference to a footnote is
///         stored as an edge to the note's document and one to a whole volume as a
///         volume-to-volume row, both settled after the broken-reference pass
///         (`settleCrossReferenceTargets`); a web or mail address is not collected
///         (`crossReferenceRow`); and the terms, the video figures' text and one persons-list
///         date form are stored without their noise (see the v66 note).
///  4.35 — 2026-10-11 (#1599): `currentDateIndexVersion` → 67 — a document's `@ana` pointers into
///         its volume's persons list are stored as person mentions (`annotatedPersonRefs`), which
///         is how 1981–88 vol. XVI names the people its documents mention (see the v67 note).
///  4.36 — 2026-10-11 (#1536): `currentDateIndexVersion` → 68 — a section that holds documents and
///         prints text of its own has a row for that text, which the parser now emits (see the v68
///         note). `mergeReadingSequence` puts a section's own row first in the section, above the
///         documents and sections it holds, where it was appended after the volume's last row.
///  4.37 — 2026-10-11 (pull request D): `currentDateIndexVersion` → 69 — `decimal_class` is what
///         `CollectionKeying.centralFilesClass(parsed:note:)` returns, the one definition, and
///         `relatedDocuments(for:)` matches a citation on the class it gives before anything else
///         (`CollectionKeying.matchesOnClass`), in either wording
///  4.38 — 2026-10-15 (#1680): `searchDocuments` and `searchDocumentsCount` throw `CancellationError`
///         when the calling task is cancelled before they return: a statement under way stops through
///         one progress handler on `auxDb` that stops only a statement they arm (`SearchStatementStop`),
///         and one that ends first has its answer dropped. No index version: nothing stored changes
///  4.39 — 2026-10-16 (#1658, #1657): `currentPersonRollupVersion` → 11 — `loadPersonClusterInputs`
///         reads `persons` ordered by `volume_id, ref`, so two libraries of the same volumes roll
///         their people up alike whatever order they indexed them in, and the bundled authority
///         index no longer files Jeane Kirkpatrick under Helen P. Kirkpatrick or Ahmad Khomeini
///         under his father (see the v11 note). No index version
///  4.40 — 2026-10-17 (A4c, plan of record §6g): `currentPersonRollupVersion` → 12 — the bundled
///         authority index holds apart eighty more of the overlay's wrong merges, Richard V. Allen's
///         1981–1988 entries from Richard F. Allen's among them (see the v12 note). No index version
///  4.41 — 2026-10-17 (#1577 lane 4, plan of record decision 53): a document gate (`documentIds`) is
///         a set of `document_cache` rowids, found through the table's primary key and tested against
///         the match's own rowid, where it was a test of each matched row's key and so one row lookup
///         for every row the words match. A search, a count or a facet match set with no other filter
///         drops its joins (`FilterClause.readsRowColumns`). The same rows in the same order; measured
///         on a full index through `SearchService`, a common word inside 327 documents fell from 6.8 s
///         to 0.6 s cold, and its count with it from 7.2 s to 0.8 s. No index version
///  4.42 — 2026-10-18 (#1577 lane 6): `documentKeysMatching(corpusMatch:userContentMatch:filters:)`,
///         the key of every document a search matches, for `SearchService.matchKeys(parameters:)`: one
///         `SELECT` over the search's own match and filter builders, which reads the keys from an index
///         of `document_cache` and not from each matched row, unless a tag or an exact word is among the
///         filters (`FilterClause.readsUnindexedColumns`; `FilterClause.conditions` is the clause without
///         its `WHERE`). No other statement changes; no index version
///  4.43 — 2026-10-20 (#1695): `indexVolume(_:)` and `rebuildSearchIndexFromCache()` send
///         `IndexingStage.failed` on `progressStream` when they throw after their first update, so
///         the app's banner and Live Activity end with the pass. Nothing stored changes; no index
///         version
///  4.44 — 2026-10-20 (A16, #1691's first line): `classLeafPatterns` matches a Subject-Numeric
///         file with a country as itself and the same file at a post, so `POL 27 VIET` no longer
///         reaches `POL 27 VIET S`. An index-read change; nothing stored moves, no index version
///  4.45 — 2026-10-21 (A18b, plan of record decision 80): `currentDateIndexVersion` → 71 — a
///         reference to a printed page of another volume is stored against the document on that
///         page under rule C (`resolveCrossVolumePageReferences`), from the bundled page map
///         (`IndexingResources.citedPages`, `CitedPageMap`) and the printed form `collectDocumentRefs`
///         classifies from the reference's siblings (`PageReferenceForm`, carried as `CrossReferenceRow.pageForm`);
///         a page written with its own volume's prefix is the same-volume pass's (see the v71 note)
///  4.46 — 2026-10-23 (FRUS Explorer Light S13b): `frus_exact_word` reads each text as SQLite holds it, as
///         UTF-8 bytes, through `ExactWordMatcher.contains(_:inUTF8:)`, and folds its word once a statement,
///         kept with it by `sqlite3_set_auxdata` (`ExactWordArgument`). The same answers: over the full index,
///         `=Soviet`'s count and its page each fell from 23–28 s to 0.2–0.3 s on Linux and on a Mac. No index
///         version
///  4.47 — 2026-10-25 (FRUS Explorer Light S17a): a search's user half, the notes and summaries its words
///         match, the tags its filter, its rows and its tag counts read, and the texts its exact-word filter
///         reads among them, comes from the index's own `user_content` and `document_cache` columns, as
///         before, or from one user's rows of a store the host attaches (`SearchUserSource`, which
///         `SearchSQLFilters.userSource` carries), joined to the index's rows on `(volume_id, document_id)`.
///         `init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)` attaches the store
///         read-only (`attachedUserStoreSchema`). With the index as the source every statement is the same
///         text as before. No index version
///  4.48 — 2026-10-25 (FRUS Explorer Light S18a): `documentBodyTextsByKey(forKeys:)` is public, with
///         `WordCloudDocumentKey`, for a host's check of a collection's quotations before an export. A read
///         that only an export runs; nothing it indexes or stores changes. No index version
///  4.49 — 2026-10-28 (FRUS Explorer Light S17f): `documentSnippets(forKeys:maxLength:)` is public, for a
///         host's Project Home, which shows the line it returns under each lead in Suggested Next, and so
///         is `extractHeader(from:)`, for the title a host gives a visit to a document its index does not
///         hold. Access and docs alone: what the indexer stores and what either returns are unchanged. No
///         index version
///  4.50 — 2026-10-29 (#1767): `currentPersonRollupVersion` → 13 — `loadPersonClusterInputs` reads the
///         bundled authority index's `apart` list into `PersonClusterInput.standsApart`, and the clusterer
///         never joins a member standing apart to a reconciled person; one whose name fits two reconciled
///         people in its block joins the one its exact name fits, or neither (see the v13 note). The
///         loader is internal, for the suites. No index version
///  4.51 — 2026-10-29 (#1767 lane B): `currentPersonRollupVersion` → 14 — the bundled authority index
///         takes the overlay's VIAF ids where an identifier rule corroborates them, and the rebuild
///         writes each rollup's `viaf_id` from it; no member moves (see the v14 note). No index version
///  4.52 — 2026-11-01 (#1767's follow-up): `currentPersonRollupVersion` → 15 — the bundled authority
///         index lists one more anchor as `apart` and takes three VIAF ids off records not theirs; one
///         member moves (see the v15 note). No index version
///  4.53 — 2026-11-06: `currentDateIndexVersion` → 72 — `document_sources.classification` holds the
///         marking a document prints in its opener (`extractOpenerClassification(from:)`) where its
///         source note prints none (see the v72 note); a search row carries the stored value
///         (`IndexedSearchRow.classification`), and `storedClassification(volumeId:documentId:)` reads
///         it for one document, for Source Explorer
///  4.54 — 2026-11-06 (#1856): `currentDateIndexVersion` → 73 — `document_sources.classification`
///         holds the marking a source note prints past its sentence 2, behind a stop inside the
///         citation or before a remark that opens with a digit (`SourceNoteParser.classificationMarking(fromSourceNote:)`,
///         see the v73 note)
///  4.55 — 2026-11-06: `currentDateIndexVersion` → 74 — a `<list type="index">` inside a persons
///         section stores no `persons` row, and its division is an `index` in `volume_structures`:
///         `frus1941-43`'s Index of Persons (see the v74 note)
///  4.56 — 2026-11-08 (FRUS Explorer Light S21a): `consolidatePersonRollup(overrides:forceReload:)` is
///         public, as a live merge needs, for a host's corrections; `setStopsBetweenBatchesWhenCancelled(_:)`
///         has `indexVolume` stop after a batch of a volume's documents, and `finishIndexing` before its
///         next volume, when its task is cancelled, for a host that asks; the app does not, so its passes
///         run as before
///  4.57 — 2026-11-11 (FRUS Explorer Light S22c): `classificationMarking(sourceNote:stored:)` is public,
///         unchanged, since both Source Explorer views read it while they draw the source note's chip, for
///         a host that draws it; nothing the indexer stores or reads changes
///  4.58 — 2026-11-11 (FRUS Explorer Light S21d): `init(readingLiveIndexAt:fts5Store:resources:
///         volumesDirectory:userStore:)` opens an index read-only but not immutable, for a host that
///         searches the index it writes on another connection; the immutable and read-write opens run
///         as before, and nothing the indexer stores or reads changes
///  4.59 — 2026-11-12 (FRUS Explorer Light S24b): `documentsInDateRange(_:scopeVolumeIds:ascending:limit:)`
///         and `dateBucketVolumeCounts(_:bucket:scopeVolumeIds:)` are public, unchanged, since the Chronology
///         browser loads its rows and its capped chart's counts with them, for a host that does the same;
///         nothing the indexer stores or reads changes
///  4.60 — 2026-11-12 (FRUS Explorer Light, S25c's follow-up): `extractDocumentNumber(from:)` is public,
///         unchanged, for the number a host titles a document by, as the reader does; and
///         `documentSnippets(forKeys:maxLength:userSource:)` reads a document's summary from one user's
///         row of an attached store's `user_search`, for a host that keeps each reader's writing apart
///         from the index it serves. From the index, the default and the app's call, it runs the same
///         statement as before; nothing the indexer stores or reads changes
///  4.61 — 2026-11-14 (FRUS Explorer Light, S22d's follow-up): `contentHash(header:dateline:sourceNote:bodyText:)`
///         and `bodyHash(for:)` are public, unchanged, with three of the four strings the first hashes as
///         `document_cache` stores them, `extractDateline(from:)`, `extractSourceNote(from:)` and
///         `extractBodyText(from:)` (`extractHeader(from:)` already was), for a host that compares a TEI file
///         with the revisions an export carries, and so is `isLibraryRepository(_:)`, for a host that draws a
///         volume's Sources outline; nothing the indexer stores or reads changes
///  4.62 — 2026-11-17 (#1909, plan of record decision 131): `currentDateIndexVersion` → 75 — a volume's
///         `volume_structures` row records the file the volume was indexed from, the git blob SHA-1 of the
///         bytes its store pass parsed and their length (`file_blob_sha1`, `file_size_bytes`), which the
///         pass reads once, hashes and parses (``IndexedVolumeFile``, ``indexedVolumeFiles()``,
///         ``indexedVolumeFile(forVolumeId:)``; see the v75 note)
///  4.63 — 2026-11-17 (#1929): `volumeSources(forVolumeId:)` reads `job_number` and `job_number_norm`,
///         written since #733, so a Sources row naming a CIA job reads back with its job and gets its
///         Archival Neighbors target; nothing the indexer stores changes, so no index version
///  4.64 — 2026-11-22 (FRUS Explorer Light, #1927): `documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:)`
///         reads a row's summary from one user's rows of an attached store's `user_search`, for a host that
///         keeps each reader's writing apart from the index it serves, as `documentSnippets(forKeys:maxLength:userSource:)`
///         reads a line's. From the index, the default and the app's call, it runs the same statement as
///         before; nothing the indexer stores or reads changes
///  4.65 — 2026-11-23 (FRUS Explorer Light S26a): `candidateRecords(forKeys:)` is public, unchanged, since
///         the semantic axis's generation, which moved into the kit, fences its candidates with it, for a
///         host that does the same; nothing the indexer stores or reads changes
///  4.66 — 2026-11-24 (FRUS Explorer Light, S29b): `documentBodyTexts(forKeys:)`, `documentCacheCount()` and
///         `allDocumentKeys()` are public, unchanged, since the word cloud's count, which moved into the kit
///         (`WordCloudCount`), reads a scope's text with the first, for a host that counts a scope, the
///         corpus included, as the app does; nothing the indexer stores or reads changes
///  4.67 — 2026-11-26 (plan of record row L26): `currentDateIndexVersion` → 76 — a document's place in
///         its volume, `document_cache.document_order`, written by every store pass, by which a volume
///         lists, then rowid (#1978); an editorial note's own source note, dateline and marking, read
///         under its wrapper where it prints a source note of its own (`ownFieldNodes(of:)`, #1854); each
///         document's linked terms, `term_mentions` (decision 172), with the parts of the document
///         that link each, `parts` (decision 188); a `terms` row for each spelling of a term-list item
///         (decision 189); on an edge resolved from a page, the page and how, `cited_page_id` and
///         `page_resolution` (decision 190); the footnote grammar's post-1963 central files, a
///         Subject-Numeric file's class row and the Central Foreign Policy File's, with each document's walk
///         seeded from its source note and the packet's channel one list, `ExternalCitation.anchorsOutsideThePacket`
///         (decision 191); and the page each division begins
///         on, `division_start_pages`, read by `divisions(startingOn:inVolume:)` (F7, decision 178).
///         See the v76 note
///  4.68 — 2026-11-26 (#1976, plan of record row L31): `sourceExplorerFacts(volumeId:documentId:)` reads the
///         document's own first and last day from `document_dates` beside its header, dateline and serial,
///         for Source Explorer's year where the dateline gives none; `extractDateRange(from:dateTimeMin:dateTimeMax:)`
///         is read by `SourceExplorerDocumentContext.year(of:)` for the Source Explorer export; nothing the
///         indexer stores changes
///  4.69 — 2026-11-26 (plan of record row L30): `document(forDocumentNumber:inVolume:)` matches the
///         number as written, then ignoring case, for Citation Lookup's printed numbers (#1977:
///         `1190B` finds `1190b`); nothing the indexer stores changes
///  4.70 — 2026-11-27 (plan of record row L39, F7): `divisions(startingOn:inVolume:)` runs
///         `PageSpanResolver.divisionsStartingOnPageSQL`, the query the reader's `PageRangeStore` runs for
///         a page link no document holds, and `SettledCrossReferenceTarget` keeps a page in Roman numerals
///         (`.romanPage`) as collected, as it keeps `.unresolved`; nothing the indexer stores changes
///  4.71 — 2026-11-27 (plan of record row L56): `documentDatesInDateRange(_:)`, every document of a range of
///         dates as its key and its two dates, in date order and with no limit, for Chronology's save of a
///         range; its conditions are the Chronology list's, one builder (`chronologyRangeConditions`) for both,
///         and the list's statement is unchanged; nothing the indexer stores changes, so no index version
///  4.72 — 2026-11-28 (plan of record row L63, decision 235): `ExternalCitation.anchorsOutsideThePacket`
///         names the Central Foreign Policy File alone, so the Archives Visit packet's pointed-at channel,
///         its counts and `externalCitationSparsity()` take a footnote's central-file class; nothing the
///         indexer stores changes
///  4.73 — 2026-11-29 (plan of record row L72, #2079 and #2075): `currentDateIndexVersion` → 77 — the
///         class of five forms of a decimal file number the citation scan refused, a misprinted page
///         break stored as the page the editors' bracket names (`PageNumber.misnumbered`), and
///         `page_break_holders`, what holds each break the page index cannot name by its number, read by
///         `divisions(printing:inVolume:)` and `holder(ofPageBreak:inVolume:)`; a page break named by its
///         id (`CrossRefDestination.pageAnchor`) is stored as collected. See the v77 note
///  4.74 — 2026-11-29 (plan of record row L72, #2046, the owner's answer "Add it to v77"):
///         `parseDateISO(from:)`, the legacy dateline read, reads in GMT, so a device whose clocks skip a
///         dateline's midnight stores that day, where it stored the year 1 (`0001-01-01`)
///  4.75 — 2026-12-03 (plan of record row L91, #2118, the owner's answer "Add B and D"): a volume's
///         parse does less for the same rows. Each document's source note is parsed once, decision 191's
///         seed's parse serving `document_sources`; the date rule reads the `<date>`'s value before the
///         corpus's instant, and reads both through two formatters the process keeps
///         (`ISOInstantReader`), where it built one for each value. `ParseWorkTally` counts that work
///         for a test. Nothing stored changes, so no index version
///  4.76 — 2026-12-05 (plan of record row L105, #2071, the owner's answers 210 and 212):
///         `currentDateIndexVersion` → 78 — `document_cache.dateline_apparent_typo`, whether the Office marks the
///         dateline's date as an apparent typo (`extractDatelineApparentTypo(from:)`), read into
///         `SourceExplorerFacts.datelineApparentTypo`; and `extractDateRange` dates a document to one day where the
///         corpus's two values name one moment. See the v78 note
///  4.77 — 2026-12-05 (plan of record row L117): docs only — `documentCacheCount()` says it is half of
///         the word cloud's disk fingerprint, which names the volumes' files too, and `allDocumentKeys()`
///         has its own doc comment again, which had stood above the count's; nothing stored or read changes
///  4.78 — 2026-12-17 (plan of record row L148, decision 938): `dateBucketVolumeCounts(_:bucket:scopeVolumeIds:)`
///         counts the documents Chronology's list keeps: the list's own conditions (`chronologyRangeConditions`),
///         a span measured from the days `ChronologyRow.spanDays` reads, and both ends inside the range, as
///         `ChronologyGrouping.splitOverflow` keeps them. It had counted every document whose dates overlapped
///         the range, so over the list's cap the headline, the bars and the card also counted the documents the
///         chip says extend beyond it; nothing stored changes
///  4.79 — 2026-12-17 (plan of record row L148, the owner's answer 623): `documentsInDateRange` takes a `kind`
///         (`ChronologyRangeKind`), `nil` by default, which keeps one of the three kinds Chronology's screen divides a
///         range's documents into, by the list's own rules written in SQL (`chronologyKindConditions`, which
///         `dateBucketVolumeCounts` now narrows by too). Over the list's cap Chronology reads its two sections by it,
///         each whole. With no kind the statement is the text it was; nothing stored changes
///  4.80 — 2026-12-17 (plan of record row L137, #2239, the owner's answer 655): `numberedPageKeys(among:)` says
///         which of a word cloud's pages the index numbers and doesn't mark as front matter, the pages a volume the
///         series' list doesn't name counts as its documents for Distinctive. A statement of its own; nothing stored
///         changes
public actor IndexingPipeline {

    // MARK: - Configuration

    /// Maximum number of volume XML parsers running concurrently. Default 4.
    public let concurrencyLimit: Int

    /// Where the date-index, FTS-schema, person-rollup and broken-refs stamps are kept
    /// (`dateIndexVersionKey`, `ftsSchemaVersionKey`, `personRollupVersionKey`,
    /// `personRollupOverrideFingerprintKey`, `personRollupDateIndexVersionKey`,
    /// `brokenRefsIndexAppliedKey`). `UserDefaults.standard` in the app. A test passes a suite or an
    /// `InMemoryIndexingStampStore` of its own, because the gate compares stamps that every parallel
    /// test would otherwise share.
    ///
    /// `nonisolated` because `needsDateReindex` and `needsFTSRebuildReindex` read it off the actor;
    /// a stamp store is `Sendable`, and the reference itself never changes.
    nonisolated public let defaults: any IndexingStampStore

    /// The bundled data files the pipeline and `SearchService` read (`IndexingResources`), passed by
    /// the host. `nonisolated` so the nonisolated parse step and the search service read it directly.
    nonisolated public let resources: IndexingResources

    /// Whether the index was opened read-only, immutable (`init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)`)
    /// or not (`init(readingLiveIndexAt:fts5Store:resources:volumesDirectory:userStore:)`), where every
    /// write fails with `SQLITE_READONLY`.
    nonisolated public let isReadOnly: Bool

    /// The name a store of users' notes, summaries and tags is attached under, read-only, by
    /// `init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)`, and which a search whose
    /// `SearchSQLFilters.userSource` is `SearchUserSource.attachedStore(userId:)` reads.
    public static let attachedUserStoreSchema = "user_store"

    /// What indexing tells a system search index, or `nil`: the app's Spotlight donor.
    ///
    /// Readable inside the module, and `nonisolated` as `defaults` and `resources` are, so a test
    /// can ask which donor a host's initialiser passed (#1604): a host that passed none indexes as
    /// before and tells no search index anything, and no other test would say so.
    nonisolated let donor: (any IndexedDocumentDonor)?

    /// Effective concurrency cap used by `indexAllVolumes`.
    ///
    /// On iOS, parallel XML parsing of multiple large volumes simultaneously can
    /// exhaust the process memory budget even when each individual volume is processed
    /// in small FTS5 write batches. Capping to 1 on iOS ensures only one volume's
    /// parsed data is in memory at a time during bulk re-index operations.
    private var effectiveConcurrencyLimit: Int {
        #if os(iOS)
        return 1
        #else
        return concurrencyLimit
        #endif
    }

    // MARK: - Batch-size throttle (Session 51)

    /// Default FTS5 insertion batch size per platform.
    ///
    /// On iOS the batch is capped at 50 documents to keep peak RSS below the
    /// system's memory-pressure threshold. On macOS the entire volume is written
    /// in a single transaction (effectively unlimited).
    public static let platformDefaultBatchSize: Int = {
        #if os(iOS)
        return 50
        #else
        return Int.max
        #endif
    }()

    /// Override set by the memory-warning observer or by `setTestBatchSize(_:)`.
    /// When `nil`, `effectiveBatchSize` falls back to `platformDefaultBatchSize`.
    private var _dynamicBatchSize: Int?

    /// The batch size currently in effect for FTS5 insertions.
    var effectiveBatchSize: Int { _dynamicBatchSize ?? Self.platformDefaultBatchSize }

    /// Reduces the effective batch size to 20 when the system reports memory pressure.
    /// Called on the actor from the notification observer.
    private func reduceForMemoryPressure() {
        _dynamicBatchSize = 20
        logger.warning("Memory warning received — batch size reduced to 20")
    }

    /// Test hook: overrides the effective batch size.
    func setTestBatchSize(_ size: Int) { _dynamicBatchSize = size }

    // MARK: - Stopping between batches (FRUS Explorer Light, S21a)

    /// Whether `indexVolume(_:)` stops after a batch of a volume's documents when its task is
    /// cancelled: off unless a host turns it on (`setStopsBetweenBatchesWhenCancelled(_:)`), and the
    /// app never does.
    private(set) var stopsBetweenBatchesWhenCancelled = false

    /// Has `indexVolume(_:)` check for cancellation after each batch of a volume's documents it
    /// writes, and throw `CancellationError` there when its task has been cancelled. A host whose
    /// indexing job can be cancelled turns it on, so the job stops within a volume and not only
    /// between volumes.
    ///
    /// The pass stops as a pass cut short does (#1566): the batches before the stop are committed and
    /// nothing after them is written, so the volume's structure row stays withdrawn,
    /// `volumesWithUnfinishedStore()` names the volume and `finishIndexing(of:)` completes it, and the
    /// stream sends `.failed`. A pass whose task is not cancelled runs to its end as before. Off, a
    /// cancelled pass runs to its end too, as the app's always have: the app cancels one, the
    /// background indexing task iOS expires, whose pass goes on until the app is suspended.
    ///
    /// A batch is `effectiveBatchSize` documents: 50 on iOS (20 after a memory warning), and a whole
    /// volume on the Mac and on Linux, where the check comes once, after the volume's documents and
    /// before its other tables.
    /// `finishIndexing(of:)`, which runs `indexVolume(_:)` over a list, also stops before its next
    /// volume; the whole-library pass, `indexAllVolumes()`, never stops for it.
    ///
    /// - Parameter stops: Whether `indexVolume(_:)` stops.
    public func setStopsBetweenBatchesWhenCancelled(_ stops: Bool) {
        stopsBetweenBatchesWhenCancelled = stops
    }

    /// Test hook: exposes `effectiveConcurrencyLimit` for platform-specific assertions.
    func testEffectiveConcurrencyLimit() -> Int { effectiveConcurrencyLimit }

    // MARK: - FTS5 Schema Migration (Session 48)

    /// Current FTS5 virtual table schema version.
    ///
    /// Increment this value when the FTS5 schema changes in a way that requires
    /// the index contents to be rebuilt.
    ///
    /// - Version 3: `is_editorial_note UNINDEXED` column added (Session 38/48).
    /// - Version 4: external-content redesign (Session 2026-06-09). `frus_documents`
    ///   reads content from `document_cache` and uses the built-in `porter unicode61`
    ///   tokenizer; summaries/notes moved to the `user_content` table. The rebuild is
    ///   satisfied by `rebuildSearchIndexFromCache()` (no XML re-parse): the content
    ///   table already holds original unstemmed text. This also restores any rows
    ///   previously lost to the unscoped-`document_id` FTS5 delete bug, because
    ///   `document_cache` was never affected by those deletes.
    public static let currentFTSSchemaVersion: Int = 4

    /// UserDefaults key tracking whether the post-FTS5-rebuild re-index is complete.
    public static let ftsSchemaVersionKey = "frusExplorer.ftsSchemaVersion"

    /// Returns `true` if a FTS5 schema rebuild occurred this launch and volumes need
    /// re-indexing so that `is_editorial_note` is correctly populated in the index.
    public nonisolated var needsFTSRebuildReindex: Bool {
        defaults.integer(forKey: Self.ftsSchemaVersionKey) < Self.currentFTSSchemaVersion
    }

    /// Records that the post–FTS5-rebuild re-index is complete.
    /// Call this after `indexAllVolumes()` completes following a schema rebuild.
    public func markFTSRebuildReindexComplete() {
        defaults.set(Self.currentFTSSchemaVersion, forKey: Self.ftsSchemaVersionKey)
        logger.info("FTS5 schema re-index marked at version \(Self.currentFTSSchemaVersion, privacy: .public)")
    }

    // MARK: - Date Index Migration

    /// Current date-index schema version.
    ///
    /// Increment this value whenever `extractStructuredDate` or the `document_dates`
    /// schema changes in a way that requires previously-indexed volumes to be re-indexed.
    ///
    /// - Version 1: plain-text heuristic only (`parseDateISO`)
    /// - Version 2: structured `<date @when/@from/@to>` extraction (Session 36)
    /// - Version 3: all partial dates normalized to full yyyy-MM-dd precision
    /// - Version 4: footnote nodes excluded from date search (Session 75); prevents
    ///   cross-reference dates inside footnotes from corrupting documents' date index
    /// - Version 5: `date_iso_max` column added; interval overlap filtering; `@to` and
    ///   `@notAfter` now captured as range end; `frus:doc-dateTime-min`/`max` used when
    ///   present as authoritative editorial date bounds (Session 76)
    /// - Version 6: FTS5 duplicate-row migration (Session 129) — devices that indexed
    ///   before Session 118 accumulated duplicate rows in `frus_documents` because the
    ///   `deleteVolume()` call before reindex was not yet present; bumping this version
    ///   triggers a full clean reindex via `needsDateReindex` on affected devices
    ///
    /// (The Session 2026-06-09 unscoped-FTS5-delete fix did **not** bump this version:
    /// rows lost to that bug are restored by the FTS schema-version-4 migration's
    /// `rebuildSearchIndexFromCache()`, which rebuilds from the unaffected
    /// `document_cache` without the full XML re-parse a date-version bump would force.)
    ///
    /// - Version 7: real-corpus TEI vocabulary fix (Session 2026-06-10). Editorial
    ///   notes are detected via `subtype="editorial-note"` (the `type="editorialNote"`
    ///   encoding never occurs in the published corpus), front/back-matter sections
    ///   (`type="section"` + `subtype`) are promoted to searchable quasi-documents
    ///   with `is_front_matter` set, archival sources extraction recognises the real
    ///   sources section, and `volume_structures` rows gain the full front/back
    ///   hierarchy. All of these live in parse output, so a full XML re-parse is
    ///   required to repopulate them.
    /// - Version 8: terms-list definitions fix (Session 162 link audit). The terms
    ///   parser split item text on ":" but FRUS separates term and definition with
    ///   a comma after the nested `<term>` element, so every glossary definition in
    ///   the corpus was stored as NULL. A full re-parse repopulates the `terms`
    ///   table's `definition` column so tapped term links show real definitions.
    /// - Version 9: date precision/certainty (Session 163). `document_dates` gains
    ///   `date_precision` (day/month/year — the original TEI granularity before the
    ///   `date_iso` value is padded to a full day) and `date_certainty`
    ///   (exact/range/approximate/textOnly). Both are computed during the XML parse by
    ///   `extractDateMetadata`, so a full re-parse is required to populate them. Lets
    ///   date features render year-only documents honestly instead of as January 1.
    /// - Version 10: canonical document numbers (Session 163). `document_number` is now
    ///   taken from the document div's `@n` (the history.state.gov document number, present
    ///   for every document including early-volume ones unnumbered in print) rather than
    ///   parsed from the `<head>` leading text, which yielded nothing for unnumbered heads
    ///   and left those citations without a number. A re-parse repopulates
    ///   `document_cache.document_number` corpus-wide so citations resolve to HSG.
    /// - Version 11: person role/era metadata (person rollup Phase 1). The persons list carries
    ///   role text (and sometimes an active-year range) after each name; the parser previously
    ///   discarded the trailing text. A re-parse repopulates `persons.role`/`start_year`/`end_year`
    ///   so the People browser can show a `role · era` subtitle.
    /// - Version 12: front-matter sources outline + structure-title whitespace (Session
    ///   2026-07-02). The Session 170 `volume_sources` rewrite (prose + collection-outline
    ///   model: `kind`/`depth`/`is_heading`, PK → `(volume_id, sort_order)`) migrates by
    ///   dropping any pre-170 table, so already-indexed devices show an empty Sources
    ///   section until a re-parse repopulates it — the rewrite session omitted this bump,
    ///   so first launch never auto-reindexed. Additionally, `VolumeStructureParserDelegate`
    ///   now collapses interior whitespace in section titles at parse time (hard-wrapped
    ///   TEI `<head>` text previously carried embedded newlines into `structureJSON` and
    ///   the corpus browser's chapter/compilation rows), which only takes effect on re-parse.
    /// - Version 13: split-set person-ref normalisation (Session 2026-07-03, people-eval
    ///   finding E). `extractPersonRefs`/`collectDocumentRefs` previously stripped only a
    ///   *leading* `#` from `persName/@ref`, so split-set volumes whose body points at the
    ///   sibling part's persons list (`ref="frus1918Supp01v01#p_LR1"` inside
    ///   frus1918Supp01v02) stored the whole prefixed string in
    ///   `person_mentions.person_ref` — 6,486 mention rows across 9 volumes joined neither
    ///   `persons` nor `person_rollup_member` and were invisible to every rollup count and
    ///   "Find all mentions" result. Refs are now normalised to the bare fragment at parse
    ///   time (each part carries its own copy of the set's persons list, so the fragment
    ///   joins the mentioning volume's row). Same pass: Format B (colon-delimited) persons
    ///   list names collapse interior whitespace at parse time, matching Format A, so the
    ///   hardened `PersonListHeuristics` newline rejection can never discard a real person
    ///   whose name was hard-wrapped in the TEI source.
    /// - Version 14: head-nested source-note extraction (Source Explorer Phase 1,
    ///   Session 2026-07-03). `extractSourceNote` previously scanned top-level AST nodes
    ///   only, but every volume from 1955 on nests `<note type="source">` inside `<head>`,
    ///   so ~77,000 documents (1955–1991) stored no source note at all — coverage was
    ///   <1% for 1955+ vs 90–95% pre-1955, and zero `citation_era='structured'` rows
    ///   existed corpus-wide. The extractor now ports the frus-sources locator chain
    ///   (head/note/p/seg[@type="source"] → head/note[@type="source"] → top-level inline
    ///   note) and normalises the `[Source: …]` wrapper to `Source: …`. Same pass:
    ///   `extractHeader` excludes footnote children of `<head>` (headers no longer embed
    ///   the full source-note or head-footnote text), and `document_sources` gains a
    ///   `classification` column (sentence 2 of the note when it is classification
    ///   markings). A re-parse repopulates `document_cache.source_note`/`header` and
    ///   rebuilds `document_sources` corpus-wide.
    /// - Version 15: dual-encoding gate + recursive header cleanup (Source Explorer
    ///   Phase 1 review fixes, Session 2026-07-03). The version-14 head-first priority
    ///   dropped the real archival citation in 25 pre-1955 documents where a head-nested
    ///   editorial remark ("Source text indicates …") co-occurs with a top-level
    ///   decimal/lot citation (frus1949v01, frus1952-54v01p2/v03/v05p1) — the remark won,
    ///   `citation_era` degraded to `unrecognized`, and the lot/decimal archival-neighbor
    ///   keys were lost. `extractSourceNote` now defers a non-`Source:`-prefixed
    ///   whole-note head candidate until top-level notes have been consulted. Same pass:
    ///   `extractHeader` strips `.footnote` *descendants* (not just direct children), so
    ///   the 68 titles with a footnote nested inside `<hi>`/`<persName>`/`<p>` markup
    ///   (frus1914Supp, frus1952-54v13p1, …) no longer embed footnote text. A re-parse
    ///   repopulates `document_cache.source_note`/`header` and `document_sources` for the
    ///   affected documents.
    /// - Version 16: era-aware SourceNoteParser v2 + `lot_file_norm` (Source Explorer
    ///   Phase 2, Session 2026-07-03). The parser grammar now recognizes decimal refs
    ///   with word/office infixes (`893.51 Manchuria/49`, `740.00112 European War
    ///   1939/6363`, `396.1 GE/7–854`), Paris Peace Conference decimals (RG 256),
    ///   `File No.` punctuation variants, loose lot styles (lowercase/comma, en/em-dash,
    ///   lot-leading), presidential-library and manuscript-repository lead notes
    ///   without the `Source:` prefix, named file series (new `.namedFileSeries` case →
    ///   `citation_era='named_series'`), 1961–1963 abstract notes with trailing
    ///   citations, and Public Papers print citations — corpus-wide unrecognized rate
    ///   drops 24.3% → 2.8% on the citations.csv eval corpus. `document_sources` gains
    ///   a `lot_file_norm` column (canonical compact lot key, e.g. "64D199") written at
    ///   parse time. A reindex rebuilds `document_sources` with the v2 classifications
    ///   and normalized lot keys.
    /// - Version 17: SourceNoteParser v2 adversarial-review fixes (Source Explorer
    ///   Phase 2, Session 2026-07-03). Colon-styled inline lots cut at the first `:`
    ///   (and trailing `)` stripped) so `lot_file`/`lot_file_norm` store the compact
    ///   key (`M88`) instead of the colon chain (1,024 corpus rows); abstract notes
    ///   whose summary fits the named-series shape now route to the concrete CIA/NARA
    ///   citation in their tail; FRC-derived record groups no longer read parenthetical
    ///   secondary-copy remarks, and "Nixon Presidential Materials" notes classify as
    ///   their own presidential-library identity instead of `citation_era='foreign'`
    ///   junk (~7k rows); bare `File <number>` citations keep dotted decimals intact.
    ///   A reindex rebuilds `document_sources` with the corrected keys.
    /// - Version 18: front-matter keying, inheritance, and normalized keys (Source
    ///   Explorer Phase 3 step 1, Session 2026-07-03). 85.6% of front-matter source
    ///   items carried no usable match key. `SourcesParserDelegate` now (1) extracts
    ///   lots with the corpus-wide grammar shared with the document side
    ///   (`SourceNoteParser.firstLotReference` — F/W/M designators, en/em-dash and
    ///   run-together forms, `Lot File(s)` infix; the old D-only regex missed 507
    ///   items containing "Lot" and keyed junk like `"Files 74 D 131"`); (2) inherits
    ///   record group / repository from ancestor outline headings down the tree;
    ///   (3) writes normalized keys — `volume_sources.lot_file_norm` (same compact
    ///   form as `document_sources.lot_file_norm`) and `volume_sources.decimal_class`
    ///   (subject-numeric / decimal class-leaf location, doc-side verbatim form);
    ///   (4) gates the junk-prone series-name heuristic (bad captures store nil);
    ///   (5) introduces `kind='bibliography'` for `listofworks` rows — an encoding
    ///   later found unused by the corpus (see Version 20, which detects the real
    ///   published-works encodings). The table is
    ///   dropped and recreated when the new columns are missing; a reindex repopulates
    ///   `volume_sources` corpus-wide with the new keys. The shared lot grammar also
    ///   lets loose document notes match `Lot File 57 D 577` styles, refining some
    ///   `document_sources` classifications on re-parse.
    /// - Version 19: decimal / subject-numeric class keys, end-to-end (Source Explorer
    ///   Phase 3 verification, Session 2026-07-03). The 13-volume real-TEI
    ///   verification sample keyed **zero** class leaves and the doc side had nothing
    ///   to match them against: (1) front-matter `classLeafKey` only tried the
    ///   after-final-colon segment, but the dominant real shapes lead with the class
    ///   (`POL 3 UAR: Arab unity`) or list several (`611.80; 611.86; …: subject`) —
    ///   both now keyed via the shared `SourceNoteParser.decimalClassKey` gate;
    ///   (2) `document_sources` gains a `decimal_class` column (indexed) storing the
    ///   canonical class location for central-files-shaped citations — narrative
    ///   decimal rows (`Central Files, 788.5/9–1361` → `788.5`), subject-numeric
    ///   `structured` rows (`RG 59, Central Files 1967–69, POL 27 ARAB-ISR` →
    ///   `POL 27 ARAB-ISR`, previously dropped entirely), and CFPF rows;
    ///   (3) both sides canonicalize Unicode dashes to the ASCII hyphen — TEI front
    ///   matter writes `POL 27 ARAB–ISR` (en-dash) while document notes carry
    ///   `POL 27 ARAB-ISR` (hyphen), so the step-1 "verbatim" storage could never
    ///   match. Both tables drop and recreate on the missing column; a reindex
    ///   repopulates them corpus-wide.
    /// - Version 20: Source Explorer Phase 3 adversarial-review fixes
    ///   (Session 2026-07-03). (1) The bibliography exclusion is detected from the
    ///   encodings the corpus actually uses — the Version-18 `listofworks` trigger
    ///   matched **zero** of the 694 mirrored volumes, so the audit's ~2,600
    ///   masquerading published-works rows were still keyed `item`:
    ///   `SourcesParserDelegate` now recognizes `Published Sources` pseudo-heading
    ///   paragraphs inside ordinary sources divs (~3,000 items across ~160 volumes,
    ///   plus p-encoded periodical citations) and published-sources section heads
    ///   (frus1969-76v34/v36), marking their rows `kind='bibliography'`.
    ///   (2) The shared class gate rejects run-together record-group /
    ///   records-center / numbered-issuance identifiers (`RG59`, `NYFRC 84-84-002`,
    ///   `NSDM 93`, `PL 480`, PRC accessions) that previously stored junk
    ///   `decimal_class` keys — on the doc side `RG59` also masked the row's
    ///   genuine class. (3) The doc-side class scan is bounded to the citation
    ///   sentence — the first sentence naming the central files (which keeps the
    ///   1961–1963 abstract notes' tail citations), else sentence 1 — so remark
    ///   sentences (`… For the full text of NSDM 91, see …`, ibid. secondary
    ///   references) can never contribute a class key. (4) The shared lot grammar accepts
    ///   plural `Lots …` leads (83 front-matter rows) and the spaced letter suffix
    ///   `Lot 61 D 282 A` (norm parity with the legacy doc-side captures).
    ///   Parse output changes on both tables; a reindex repopulates them.
    ///
    ///   v22 — Session 7 review / #240B: `resolvePageBasedCrossReferences` now enforces its
    ///   documented same-volume-only contract (`target_volume_id IS NULL`). v21 and earlier
    ///   resolved CROSS-volume page refs against the SOURCE volume's pagination, fabricating
    ///   up to ~44K wrong document-level edges corpus-wide (target volume kept, target
    ///   document replaced with a source-volume doc id) — polluting ego graphs, the heat
    ///   matrix, in-degree/PageRank, and defeating the #240B `is_broken` matching for the
    ///   13 broken cross-volume page records whose page number exists in the source volume.
    ///   The bump forces the reindex that rebuilds `cross_references` cleanly; the broken-ref
    ///   marking then re-applies via `markBrokenCrossReferences` during the reindex.
    /// - v23 — #353 / N-1a: three anchored rules in `decimalClassLocation(inCitation:)` give a
    ///   `decimal_class` to **59,669 of the 71,644** decimal rows that had none — the `File No.`
    ///   label the early volumes use, a class followed by prose inside one segment, and the
    ///   dash-alpha suffix (`751G.5-MSP`, `396.1-GE`). `decimal_class` feeds
    ///   `relatedByDecimalClass`, so those documents were absent from the Archival Neighbors
    ///   axis entirely. Verified additive: over all 122,033 rows that already had a class, the
    ///   new parser returns the identical value for every one — 0 changed, 0 lost.
    /// - v24 — #353 / N-1a follow-up: the decimal file writes a class suffix with a space as
    ///   readily as with a dash (`751G.5 MSP` vs `751G.5–MSP`), and the space form is the more
    ///   common — 4,851 notes to 2,029. v23's leading-token rule stored those as the *bare*
    ///   class, merging them with the unrelated unsuffixed file. **5,204 documents** are keyed
    ///   correctly by the fix. Symmetry costs a little more: the dash form absorbed a suffix
///   even when a qualifier followed (`740.00119–EW (39)`) while the space form dropped it, so
///   teaching the space form to match takes the total to **7,419 documents**. Measured against
///   the v23 index: 7,419 corrected, 0 changed otherwise, 0 lost.
    /// - v25 — #353 / N-1b: three residual citation families, **2,996 documents** across 328
    ///   classes. The decimal file's dotless top-level classes (`032`, `320`, `330` — 1,565
    ///   documents over 46 codes, accepted only where a class belongs so the Numerical File's
    ///   `File No. 3767/5` case numbers stay refused); a space after the class dot
    ///   (`501. BC` → `501.BC`, joining the established `501.BB` family); and a dash *and* a
    ///   space (`751G.5– MSP`), the third spelling of the suffix #688 unified. Measured
    ///   against the v24 index: 3,333 newly classed, 1 corrected (840.50. UNRRA joins the 145
///   notes spelling the same class 840.50 UNRRA), 0 lost.
    /// - v26 — #353 / §3.5: a lot number named *outside* the note's own citation clause was
    ///   flipping the whole note onto the lot route. FRUS routinely names a second archive
    ///   later in a note — where another copy lives, or where a document the remark cites
    ///   lives — and three strategies (`tryInlineLotFile`, `tryNarrativeLotFile`,
    ///   `tryLooseLotFile`) each scanned the entire note and took the first `Lot` they found.
    ///   `SourceNoteParser.lotClaimScope(_:)` now narrows the search to the leading sentence
    ///   **when that sentence has already named a competing repository** — a presidential
    ///   library, a manuscript repository, or the central files. Measured against the v25
    ///   index: **581 corrected** (261 → centralFiles, 209 → presidentialLibrary, 78 →
    ///   naraCollection, 28 → cfpfFile, 5 → ciaCollection), **0 lost** — every one moved to a
    ///   *more* specific repository and none fell to `unrecognized`. The scope stays the whole
    ///   note otherwise, because the 1961–1963 abstract notes are genuinely lot files and put
    ///   their citation in the tail; a blanket "sentence 1 only" rule would have broken 1,006
    ///   correct classifications.
    /// - v27 — #353 §3.2/§3.3: the library strategy matched a repository keyword anywhere in a
    ///   note, so a *secondary copy* named in a parenthetical or a remark captured the whole
    ///   citation, and the extracted repository name swallowed everything before the keyword.
    ///   `tryPresidentialLibrary` now searches a body with parentheticals and secondary-copy
    ///   sentences removed, and takes the repository from the keyword's own segment. Measured
    ///   against the v26 index: **382 reclassified** (364 → centralFiles, 8 → namedFileSeries,
    ///   10 → unrecognized) and **457 repository names repaired** — from up to 150 characters
    ///   of abstract prose down to the name, which matters because that value is the archival
    ///   neighbour key and the catalogue query string. The `"Copy obtained from the … Library"`
    ///   idiom is deliberately kept: it asserts provenance rather than a duplicate.
    /// - v28 — #353: agency-held file series. FRUS cites `Agency, Series, Box N, Folder`
    ///   ("National Security Council, Carter Intelligence Files, Box 20, SCC Meetings"), and
    ///   `tryNarrativeNamedSeries` could not reach them: its patterns are anchored to the start
    ///   of the note and require the leading segment to END in Files/Papers/Records/Collection,
    ///   which an agency name does not. `tryAgencyFileSeries` runs LAST in the narrative
    ///   dispatch, so it claims only notes every other strategy declined. Measured against the
    ///   v27 index: **592 recovered** (504 NSC), all from `unrecognized`, **0 lost** — the
    ///   dispatch position guarantees the second number rather than merely reporting it.
    /// - v29 — #353: publication leads. The bare-note path recognised exactly one publication
    ///   (a one-off `hasPrefix("Treaty Series")`) while the `Source:` path recognised six, and
    ///   most publication notes are bare — measured, 331 of 527. Both paths now read one
    ///   `previouslyPublishedLeads` list, extended with `Reprinted from`, `Executive Agreement
    ///   Series`, `Documents on Disarmament`, `The Official Bulletin` and `Issued by the White
    ///   House as a press release`. Measured against the v28 index: **346 recovered** from
    ///   `unrecognized`, **0 lost**. `Unperfected Treaty No. A-10` is deliberately NOT a lead:
    ///   those are archival (NARA RG 11), not printed.
    /// - v30 — #353: the `obtained from the … Library` provenance idiom. The library lead gate
    ///   admits a prefix of at most 40 comma-free characters, and the WWII-era volumes write
    ///   `"Copy of telegram obtained from the Franklin D. Roosevelt Library."` — 47 characters,
    ///   every one of them asserting where the document came from. `assertsProvenance(_:)`
    ///   admits a longer prefix only when `obtained from` stands within 30 characters of the
    ///   repository name, which is what tells it apart from `a copy is in the … Library` (a
    ///   duplicate, refused since #713).
    /// - v31 — #353: the doubled `File No. No. 195.2/1176` label. A compositor's repetition
    ///   running through frus1918Supp02; the capture after the label requires a digit, and the
    ///   second `No.` is not one, so **146 documents** never reached the decimal grammars at
    ///   all. The label group now admits one or two repetitions.
    /// - v32 — #353: the decimal file's post-name subdivision, and a document-type tail other
    ///   than `Telegram`. `102.8951 Rio de Janeiro: Airgram` is a class plus the post it
    ///   subdivides by, with no `/item` at all; `decimalNoItemRegex` required the note to end
    ///   at the class and admitted only `: Telegram` after it. **101 documents**, 0 lost. The
    ///   `$` anchor is what keeps the widening safe: the whole note must be the citation.
    /// - v33 — #353: old-style digits-only lot numbers (`Lot 122`, `Lot 110`). The shared lot
    ///   grammar required a letter designator (`64 D 563`), so the 1940s numeric lots matched
    ///   nothing. **60 documents** — 43 from `unrecognized`, 17 from `namedFileSeries`, where a
    ///   lot citation had been keyed by its series name instead. The digits-only branch is LAST
    ///   in the alternation so a lettered lot still keys whole, and carries a negative
    ///   lookahead so neither `Lot 122A` nor the compound `Lot 52-242` is cut to its first
    ///   digits — the second was caught by a test after the first measurement, and was worth 29
    ///   documents that would have merged with unrelated files.
    /// - v34 — #668: the front-matter Sources list encoded as paragraphs. The early-1950s
    ///   volumes alternate a `<p rend="flushleft">` collection heading with an ordinary
    ///   description paragraph and use no `<list>`/`<item>` at all, so every row became
    ///   `.prose` and the volume produced **zero** collection rows — `frus1951v05` appeared
    ///   0 times in `volume-sources-index.json`. Flushleft paragraphs are now promoted to
    ///   collection rows in a section that emitted no item row, which leaves the 240
    ///   already-working volumes untouched by construction rather than by measurement.
    ///   Measured with the real extractor over all 552 manifest volumes: **14 volumes,
    ///   +526 collection rows, 0 volumes losing a row.** Published-works runs are excluded
    ///   (frus1950v07's 39 flushleft rows are Acheson and Allison memoirs, and stay prose),
    ///   as are the series' six boilerplate `Sources for …` section titles.
        /// - v35 — #668 follow-up, on the owner's report against the shipped v34. Two defects,
    ///   both measured in the live index: (1) a **flushleft paragraph could close the
    ///   published-works subtree** — `S. L. A. Marshall, The River and the Gauntlet …` is 208
    ///   characters, eight over the narrative-exit threshold, so frus1950v07's **16 remaining
    ///   books were promoted to archival collections** and frus1952-54Guat lost its last
    ///   published row the same way at 207. A list entry can never be the narrative that ends
    ///   the list, so flushleft now blocks the exit. (2) `VolumeSourceEntry.note` carries the
    ///   description paragraph that belongs to a promoted collection, instead of leaving it a
    ///   separate `.prose` row the browser files under a different heading.
        /// - v36 — #668 follow-up 2: a flat paragraph list's **repository heading**. A promoted
    ///   row naming a repository and no lot is the heading for the rows after it — measured,
    ///   **541 keyless rows across 8 volumes** sat under one with no repository of their own,
    ///   which is why frus1952-54Guat's `John Foster Dulles Papers` could not resolve against
    ///   the presidential-library catalogue. The heading now takes depth 0 and its children
    ///   depth 1, inheriting through `makeItemEntry`'s existing `ancestorTexts` channel.
    /// - v37 — the collection-outline repository heading (#668 follow-up 2, above).
    /// - v38 — #784: the `external_citations` table, and with it a new **parse output** —
    ///   `collectBodyFootnoteTexts` walks each document's body footnotes and
    ///   `FootnoteCitationScanner` reads the archival units they point at. The table is created
    ///   empty on an existing index and stays empty until the volume is re-parsed, so the bump is
    ///   what makes an already-downloaded corpus gain the rows rather than only newly-downloaded
    ///   volumes.
    /// - v39 — #733: `volume_sources.job_number` / `job_number_norm`. A CIA Job number is now a
    ///   front-matter key, so `SourcesParserDelegate.makeItemEntry` emits two new fields and the
    ///   columns are empty on an existing index until each volume is re-parsed. Measured on the
    ///   owner's index the bump moves 619 `item` rows across 119 volumes from keyless to keyed.
    /// - v40 — REPAIR for the v39 bump. #733 added `volume_sources.job_number` to the CREATE
    ///   without adding it to the drop-and-recreate guard above it, so on an existing database the
    ///   table kept its old columns, every insert threw against the two it did not have, and the
    ///   delete-then-insert emptied it: 33,764 rows across 258 volumes → 0. The guard is fixed;
    ///   this bump is what makes the repair actually repopulate, because a device that already ran
    ///   the v39 reindex has `installed == 39` and would otherwise never reindex again.
    /// - v41 — the #353 source-note recovery wave (PRs #966–#970): five parser rules recovered
    ///   **502 notes** corpus-wide (eval residue 5,974 → 5,472) — vulgar-fraction decimal
    ///   classes, OCR-corrupted `Files` keywords folded before parsing, the suffix-bearing
    ///   decimal forms (269), FRC accession series (158), and published-source leads (41). Every
    ///   rule shipped behind a positional per-note diff over all 267,663 eval notes showing
    ///   **zero steals**. Parse outputs changed, so `document_sources` rows on an existing index
    ///   describe the OLD grammar until re-parse; this bump is what carries the recoveries to
    ///   already-downloaded corpora (owner-approved reindex, 2026-08-18).
    /// - v42 — #353's accuracy half: 29 misclassified notes repaired (21 central-files
    ///   citations reclaimed from library remarks, 2 library-led notes reclaimed from riding
    ///   lot numbers, 4 mangled-RG notes now naraCollection, 2 NSC institutional files to
    ///   their documented class). Classification changes, so stored rows are wrong until
    ///   re-parse. Ships in the same reindex as v41 for any device still at ≤40.
    /// - v42→43 — #808: `document_sources.job_number_norm`, populated for `.ciaCollection`
    ///   rows via `SourceNoteParser.jobNumberNorm` (the column the CIA neighbour join lands
    ///   on — `lot_file` holds the raw spelling, and one job is spelled up to four dash-split
    ///   ways). Column added to the CREATE **and** the drop-and-recreate guard together, the
    ///   v40 REPAIR lesson. Rides the same ≤40 combined reindex.
    /// - v43→44 — #960 item 6: `extractBoxOrFileString` is word-anchored. A substring
    ///   "Folder" matched the letters inside "[unfoldered material]", so six notes stored a
    ///   mangled series/file fragment (`foldered material]`) that reached the Sources &
    ///   Archives block of every export format. Field-only: zero classification moves by
    ///   positional diff; the stored `series_name`/file fragments for those six change.
    /// - v44→45 — #965: `document_cache.despatch_serial`, the pre-1906 despatch/instruction
    ///   serial a post gave its own outgoing correspondence, read from the
    ///   `<seg rendition="#left">No. 74.]</seg>` FRUS prints above the text. Additive: the column
    ///   is `ALTER TABLE ADD COLUMN` (not the drop-and-recreate `volume_sources` uses — this table
    ///   holds USER content in `summary_text`/`note_text`, which a drop would destroy), and no
    ///   existing column's value changes. Populated for **3,838 of 38,363 pre-1906 documents**,
    ///   which is 10.0% of that era and 1.2% of the corpus; every one of them displays no archival
    ///   attribution at all today. Empty on an existing index until each volume is re-parsed.
    /// - v45→46 — #834 commit 3: `external_citations.decimal_class`, the central-file class a
    ///   footnote points at (`763.72`). Until now this table read only lot files and presidential
    ///   libraries, so a document whose editors cited by decimal number showed NO archival
    ///   footnotes in the cross-reference graph or Source Explorer however many it carried — and
    ///   citing by number is the usual practice before 1946 and still the majority channel through
    ///   the 1950s. The bundled artifact gained this channel in commit 2 (28,721 references over
    ///   440 volumes, against 19,800 lot/library ones); this brings the per-document surfaces into
    ///   line with it.
    ///
    ///   Additive: `ALTER TABLE ADD COLUMN`, and it HAS to be — `CREATE TABLE IF NOT EXISTS` is a
    ///   no-op on an existing database, so an insert naming a column the table lacks would throw,
    ///   and `storeIndexData` DELETEs a volume's rows before inserting, so the table would EMPTY.
    ///   That is the v40 defect exactly (33,764 rows across 258 volumes lost while the build
    ///   exited 0). Viable only because the PRIMARY KEY is unchanged: a class citation takes the
    ///   next `citation_index` within its note.
    ///
    ///   The admission rule is the artifact's, not a second one — serial-carrying, composing under
    ///   the 1910-49 schedule via the shared `DecimalScheduleComposition`, in the shared class
    ///   vocabulary, subject-numeric excluded. A table admitting what the artifact refused would
    ///   make Archival Analytics and the graph disagree about the same footnote.
    ///
    ///   Empty on an existing index until each volume is re-parsed.
    /// - v46→47 — #1014 (W-1b): a bare `Ibid.` inherits the central-file class a preceding
    ///   footnote named, within `ibidReach`, through `FootnoteIbidGapWalker` — the instrument
    ///   W-1 built and validated against the corpus before the rule shipped (1,169 references,
    ///   4.1% of the decimal channel; parity with the direct pass EXACT at 28,703 + 18 =
    ///   28,721). Rows carry `inherited = 1`, the same disclosure the lot/library rows have
    ///   carried since v38, and the verdict chain is the SHARED
    ///   `FootnoteIbidGapWalker.shippedAdmissionVerdict` — one definition for this table, the
    ///   bundled artifact, and the measurement. `ibidStandsAlone` is unchanged: the explicit
    ///   `Ibid., Central Files, X` form was already harvested, because the class is in the
    ///   clause. No schema change (the columns all exist); rows appear on re-parse.
    /// - v47→48 — #1206: `document_sources.lot_file` answers where the printed document CAME
    ///   FROM, and for two documents it was answering where another copy IS. `frus1969-76v02`
    ///   d1 and d11 both carried `75 D 229`, named 1,247 and 340 characters into their notes as
    ///   the home of related drafts, inflating that lot's document count from three to five.
    ///   `lotClaimScope` already bounded the span a `Lot` token speaks for, but only when the
    ///   leading sentence names a competing repository — and that test read `libraryKeywords`,
    ///   which carries "Nixon Presidential Library" and not "Nixon Presidential Materials". The
    ///   phrase went into a NEW list rather than into `libraryKeywords`, because that list is
    ///   also read by `tryPresidentialLibrary` to decide what the note IS, and widening it there
    ///   would have reclassified notes as a side-effect. Measured over 268,750 notes: 13,287
    ///   name a lot, 1,927 name one only outside the leading sentence, and 63 of those lead with
    ///   "Presidential Materials". The other 1,864 are deliberately untouched — the 1961–63
    ///   abstract notes legitimately put their lot in the tail, and refusing every out-of-lead
    ///   lot would break 1,006 correct classifications.
    /// - v48→49 — #1206 again: the v47→48 fix did NOT fix the two reported documents.
    ///   `lotClaimScope` bounds three lot strategies and `tryNARACollection` is a FOURTH — it
    ///   read the whole body, and it runs BEFORE both presidential-library arms, so a
    ///   Nixon-materials note naming `RG 59` anywhere (including inside the very secondary
    ///   clause that caused the bug) arrived there with a non-nil record group and re-imported
    ///   the same lot. The column cannot tell the two apart: a `.naraCollection` lot is written
    ///   into `lot_file`/`lot_file_norm` through the same call as a `.lotFile` one, and
    ///   `relatedByLotFile` keys on `lot_file_norm` with no era predicate.
    /// - v49→50 — #1239: `document_sources.record_group` was written in TWO spellings, so
    ///   `GROUP BY record_group` split one record group across two rows and an equality join
    ///   dropped whichever form the caller did not guess. Measured on a full 552-volume index:
    ///   `RG-59` 206,766 rows against a bare `59` 11,907, `RG-84` 487 against `84` 148. The
    ///   split is exactly by producer, with zero exceptions by `citation_era`: `.centralFiles`
    ///   and `.lotFile` carry hardcoded `RG-` literals in `SourceNoteParser` while
    ///   `.naraCollection` takes its bare number from the note's own text. Re-parsing writes the
    ///   single spelling; an idempotent healing UPDATE strips the prefix from rows already
    ///   stored, so an index that is not re-parsed is corrected in place too.
    /// - v50→51 — two person lists the index never joined, both found by reading the live index for
    ///   the #234 N-2 assessment (`Planning/234-Early-Era-People-Feasibility-Assessment-2026-09-12.md`
    ///   §4.0). (1) `frus1873p1v2` keeps its 57-entry list under `xml:id="correspondence"`. #740
    ///   added only `correspondents`, the `frus1873p1v1` spelling, so this part still listed no one
    ///   and its 454 mention rows joined no `persons` row. (2) v13's premise that "each part carries
    ///   its own copy of the set's persons list" is false for three second parts — `frus1932v04`,
    ///   `frus1918Supp01v02`, `frus1917Supp02v02` — which carry no list and held 5,530 mention rows
    ///   against 0 `persons` rows. Re-parsing records each such part in the new `person_list_sources`
    ///   table and copies the entries it mentions from its sibling (`resolveBorrowedPersonLists`).
    ///   No `currentPersonRollupVersion` bump: both fixes only ADD `persons` rows, and the rollup's
    ///   members-versus-persons drift check rebuilds on the first launch that sees them.
    /// - v51→52 — #1321: a persons list GROUPED BY INITIAL LETTER parsed to zero entries. #741 fixed
    ///   the person depth at a literal `<item>` depth of 1, which is right for a back-of-book index
    ///   (the depth-1 item names a person and nests their page references) and wrong for a letter
    ///   group, where the depth-1 item is the letter and the people are one level in. Every group
    ///   opened as the "person", its first nested `<list>` stopped text capture, and the empty name
    ///   was dropped — so the whole list yielded nothing. Measured over the 553 manifest volumes:
    ///   **37 volumes affected, 9,127 entries, of which the shipped parser finds 78** (35 lists are
    ///   strictly grouped and parse to 0; `frus1977-80v11p1` mixes 78 flat items with 25 groups and
    ///   keeps only the flat ones). Person depth is now relative to where the last person opened,
    ///   and an `<item>` that reaches its first nested list without saying anything is demoted to a
    ///   group. Emulated over the whole corpus, the new rule reproduces the pre-#741 parse for all
    ///   37 and leaves the other 516 volumes byte-identical, `frus1941-43`'s index included.
    ///   THE REGRESSION IS ALREADY ON DEVICES: the `build-47` tag carries v51 and the R-1a scrub,
    ///   so any device that re-indexed has already emptied these lists and shows "No Persons
    ///   Listed". No `currentPersonRollupVersion` bump — the fix only ADDS `persons` rows, and the
    ///   rollup's members-versus-persons drift check rebuilds on the first launch that sees them.
    /// - v52→53 — #1322: `external_citations.note_label`, the number the VOLUME printed for the
    ///   citing footnote. The table stored only `note_ordinal`, a reading position among the notes
    ///   `collectBodyFootnotes` keeps — and that walk deliberately drops the document's own source
    ///   note, which post-1945 volumes print as note 1. A trip packet rebuilt the printed number as
    ///   `note_ordinal + 1`, which is reliably one low in those volumes and arbitrarily wrong
    ///   elsewhere: measured over the corpus, the arithmetic matches for 92,275 of 469,188 body
    ///   notes, 386 volumes number chapter-continuously or restart inside attachments, 11,125 notes
    ///   carry a symbol rather than a digit and 55 carry nothing at all. A pull slip naming the
    ///   wrong footnote sends a reader to the wrong page, so the label is now harvested beside the
    ///   ordinal, in the SAME walk over the SAME parse, and normalised through the rule the reader
    ///   draws (`ASTToRenderNodeConverter.printedLabel(from:)`). Additive `ALTER` beside the
    ///   `decimal_class` one, for the same v40 reason. NULL means either that the volume printed no
    ///   number or that the row predates this version; both surfaces word it so neither is claimed.
    /// - v53→54 — #1326: `frus:doc-dateTime-min`/`-max` is an INSTANT, which the corpus's own
    ///   `update-frus-doc-dates.xsl` normalises to −05:00 through `adjust-dateTime-to-timezone` —
    ///   a function that preserves the moment and rewrites the local fields. The pipeline read its
    ///   first ten characters as the calendar day, so any document whose own offset is east of
    ///   −05:00 and whose local time falls before 05:00 was indexed a day early. That includes
    ///   Washington for half the year, because the stylesheet uses EST all year round: the
    ///   telegram the 1962 volume prints as *Washington, October 22, 1962, 12:17 a.m.*, filed by
    ///   the Department under `737.00/10-2262`, was stored as 21 October — and marked
    ///   `precision: day, certainty: exact`, because those come from the `<date>` the value was
    ///   not taken from. Measured with this code over the 553 manifest volumes: **11,847 documents
    ///   move, every one by exactly a day** (11,726 forward, 121 back), across 480 volumes; 10,371
    ///   of them had an interval that did not contain their own day at all, so a date filter for
    ///   that day did not return them. Document 1 of the 1935 volume was stored in 1934. The rule
    ///   is `sameInstantDay`: where the editors' own `<date>` names the same instant, its local
    ///   rendering is the day they meant. Where it names a different instant the attribute still
    ///   wins — 50 of those 51 rows are the app and the stylesheet choosing different `<date>`
    ///   NODES, a separate and smaller divergence this deliberately does not touch.
    /// - v54→55 — #1375 and #1372, two defects in the one function every list reads a title
    ///   from. (1) `extractHeader` and `extractDateline` joined a node's children with a space.
    ///   The parser already keeps the one space the XML had at a text/element boundary and drops
    ///   whitespace-only runs, so the join was redundant wherever the XML had a space and invented
    ///   one wherever it had none — inside parentheses and before punctuation, which is how the
    ///   corpus writes a name (`(<persName>Kennan</persName>)`) and a closing stop. Measured over
    ///   the 553 manifest volumes on a full index: **214,223 of 306,097 stored titles (70.0%) and
    ///   290,968 of 300,758 stored datelines (96.7%)** differed from the XML, every one only in
    ///   whitespace ("…Union ( Kennan ) to the Secretary", "Washington , October 1, 1962 .").
    ///   `FRUSASTNode.joinPrinted` concatenates where either piece carries its own boundary space,
    ///   after an opening bracket or quote, and before closing punctuation, and inserts one space
    ///   otherwise — which a plain concatenation cannot do, because a pretty-printed head
    ///   (`frus1915Supp` d1120) has no other separator and would read "TheLake Torpedo Boat
    ///   Companyto the…" (1,419 titles in 187 volumes). Replicated over the whole corpus, the rule
    ///   makes **199,368 more titles and 215,945 more datelines** identical to the XML's own
    ///   character data, and leaves 727 and 4,903 differing from the parser's normalisation of it —
    ///   the issue's figures, many of them the XML's own spacing. Every output differs from the old
    ///   one only by removed spaces. `plainText`, which builds `body_text`, is untouched, so the body column of the
    ///   search index and the snippets drawn from it keep their spacing; the header and dateline
    ///   columns change with the stored strings.
    ///   (2) The parser wraps an editorial note's children in one `.editorialNote` node, and
    ///   `extractHeader` looked for `.head` only at the top level, so **all 8,467 editorial notes
    ///   were stored with an empty header** although every one prints a head — 825 of them a real
    ///   title (*Memorandum by Prime Minister Churchill*). It now reads through the wrapper, the
    ///   same unwrapping `isEditorialNote` does. After this version 7 documents are headerless,
    ///   not 8,474. `content_hash` moves for most rows; the re-run is a `.rebaseline` pass, so no
    ///   document is reported as corrected.
    /// - v55→56 — #1389: `volume_structures` stored a section's title built from EVERY `<head>`
    ///   inside it, not only its own. `<frus:attachment>` and `<list>` push no structural frame,
    ///   so their headings were captured into the enclosing section's title and joined with no
    ///   separator: frus1946v06's preface row read "PrefacePrinciples for the Compilation and
    ///   Editing of “Foreign Relations”", and a frus1952-54v05p1 meeting "…Eden’s Residence,
    ///   London Present United States United Kingdom". Measured by the issue over the 553
    ///   manifest volumes: **176 sections in 88 volumes** carried a second heading, 23 of them run
    ///   together. `VolumeStructureParserDelegate` now captures only the innermost section's first
    ///   `<head>`; in every one of the 176 that is a direct child of the section's div, and no
    ///   section has a second direct-child head. The same capture also took the text of a
    ///   footnote inside the section's own head — "The Greene Mission to the Baltic
    ///   ProvincesAdditional information regarding…" — which document titles already exclude;
    ///   it now skips a `<note>` unless the note is inline text, the document parser's rule.
    ///   Replayed over all 25,113 sections: **4,091 titles in 309 volumes change** (176 from the
    ///   first-head rule, 3,918 from the footnotes, 3 from both), no head consists only of a
    ///   note, and no title falls back to its generic name. Both Browse paths read the stored
    ///   structure before parsing, so without this bump an installed index would keep serving
    ///   the joined titles.
    /// - v56→57 — #1369: `ASTToRenderNodeConverter.printedLabel(from:)` treats `n="0"` as no
    ///   printed number, the encoding 34 volumes use for a document's unnumbered source note
    ///   (9,985 notes). The reader is not index-dependent, but the rule is shared with the #1322
    ///   harvest, which stores each citing footnote's printed label: four untyped body notes in
    ///   `frus1961-63v24` (`d240fn3`, `d313fn3`, `d378fn2`, `d459fn7`) carry `n="0"`, and two of them
    ///   cite archival sources, so `external_citations.note_label` moves from "0" to NULL and a trip
    ///   packet stops citing "footnote 0".
    /// - v57→58 — #1370: the `persons` table's `role`, `start_year` and `end_year` were wrong for most
    ///   entries that name a year, because `FRUSDocumentParser.extractRoleAndYears` took the first bare
    ///   year as a START wherever it sat and deleted it from the middle of the sentence, and
    ///   `cleanTrailingText` then trimmed separators — parentheses included — from the two ends only.
    ///   Measured by re-parsing every manifest volume's persons list with the old and new code, each
    ///   fed the text as the parser hands it over — the volume's line breaks and indentation included
    ///   (63,037 entries in 287 volumes; the three borrowed lists copy these): all **34,410 entries
    ///   naming a year** had it cut out of the role, and **23,320 roles in 284 volumes** came out with
    ///   debris their description did not have — 10,597 orphaned ", ;" / " ;" / ", –" / ", -" / ", —", 6,573 ending
    ///   on a month, 4,391 on a day (any trailing one- or two-digit number), 1,738 on a bare
    ///   preposition, 22 with an unbalanced parenthesis ("…until June 5, ; thereafter Consul General
    ///   at Barcelona", "Representative (R–Minnesota"). The new rule removes a year span from the role
    ///   only when it is a trailing ", 1943–1963" / ", 1922–24, 1926–27" run or a " (1961–1966)"
    ///   clause, and never after a date that has lost its year — a month ("until January 3, 1979") or
    ///   a day ("July 5–15, 1914", "from April 21 until 28, 1975") — so **1,864 roles** differ from
    ///   their description (1,834 comma runs, 29 parenthesised, one whose volume prints an unmatched
    ///   parenthesis) and, by the same detector, **none** carries debris its description lacks. The
    ///   years are read by the words before them, in the description with its line breaks collapsed,
    ///   and **24,616 entries in 282 volumes** change them: **8,129** single years move from start to
    ///   END ("until", "to", "through", "till", "before", "prior to", "until summer", "until the end
    ///   of", "until his death on", "until his assassination on" — the year Abourezk LEFT the Senate is
    ///   no longer the year he began), so 8,130 entries in 270 volumes now name only an end, which
    ///   `PersonEntry.eraText` prints as "until 1953"; **14,226** single-year entries become ranges —
    ///   4,517 dated or numeric ranges the digits-only pattern missed ("January 31, 1956–June 11,
    ///   1957"), 6,517 "from 1916 until 1921" in one clause, 3,192 across two or more clauses;
    ///   **1,751** carry one year as both ends ("from January 31 until August 25, 1961", or two posts
    ///   that changed in one year); 420 existing ranges move; **75** lose their only year because the
    ///   list gives it as a death ("(died 1896)"), and 15 gain a year. A span runs from the earliest to
    ///   the latest year the description names as a post, so no entry's span runs backwards, before or
    ///   after, and none ends before a later post it names. `cleanTrailingText` now strips a bracket
    ///   only when it is unpaired, which restores a parenthesis or bracket to **1,889 descriptions**.
    ///   The persons list is re-parsed only on a re-index, so without this bump an installed index
    ///   would keep every one of them; the rollup built from it moves to v10 in the same change (see
    ///   `currentPersonRollupVersion`).
    /// - v58→59 — #1421: the body text, the stored footnote text and the source note are joined the
    ///   way the page prints them, as v55 made the titles and datelines. Every one of them was built by
    ///   joining each child's `plainText` with a space — `FRUSASTNode.plainText` itself included — so
    ///   they carried a space inside brackets and quotes and before a stop: "( Kennan )", "“ NSC Record
    ///   of Actions”", "Moscow , January 20, 1961 .". v55 printed the TITLE while the body kept the
    ///   old spacing, which is why `ProseSnippet` — stripping a Meaning-search row's own header,
    ///   source note and dateline from the front of `body_text` — found its header in only 98,234 of
    ///   316,923 bodies. They now go through one walk, `PrintedText`, which is #1375's rule inside a
    ///   block and keeps a block's edge spaced (a paragraph, a cell, a list item; a footnote's opening
    ///   but not its closing — unless the note ends in a block of its own, whose closing edge stays:
    ///   161 notes followed by a closing mark, in 65 volumes). Measured over the 553 manifest volumes with a replica of the parser,
    ///   validated against rows this code stored: **313,949 of 316,930 bodies, 46,049 of 264,575
    ///   source notes and 213,847 of 469,250 body footnotes change**, and every changed string is the
    ///   old one with spaces removed (2,974,820 from the bodies); no title and no dateline moves. The
    ///   header strip now succeeds for 307,233 bodies. Of the reader's 4,495,073 rendered blocks of
    ///   twelve characters or more (counted with the replica's copy of `buildFlatTextBlocks`),
    ///   4,093,406 are now found verbatim in `body_text` by the excerpt verifier's comparison,
    ///   against 2,794,074 before, and none that was found is lost.
    ///   **The grammars read the new text, so some parse outcomes move** (every changed note run
    ///   through SourceNoteKit both ways). Of the 46,049 changed source notes, 228 change a stored
    ///   `document_sources` value beyond spacing: 13 gain the classification their second sentence
    ///   prints ("Secret; Immediate; Exdis (Handle as Nodis)"), 24 gain a subject-numeric
    ///   `decimal_class` ("AID (US) 15-8 PAK"), `frus1964-68v02` d268 becomes the Washington National
    ///   Records Center RG 330 citation it is instead of a central-files note keyed "330" (which
    ///   moves five of its columns, `series_name` among them), and 190 more change `series_name` —
    ///   the parser's file-identifier capture now reaching a note's tail, as it already did for
    ///   notes without markup. 26 despatch-serial segments read differently: 11
    ///   now read at all ("No . 645.]" yields 645) and 15 lose a stray space or stop ("bis." →
    ///   "bis"). In `external_citations`, the documents whose footnotes changed held 41,852 rows and
    ///   now hold 40,885. The 962 inherited rows that go were `Ibid.`s the invented space had split
    ///   off their own clause: 683 where the `Ibid.` names a unit of its own ("Ibid. , S/AE Files: Lot
    ///   65 D 478" re-cited the previous lot and then this one), 106 where it is a publication
    ///   reference ("see ibid. , p. 20 ."), and 173 whose tail `FootnoteCitationScanner.ibidStandsAlone`
    ///   refuses — mostly another file or series ("Ibid., 993.72/2–155"), a few a finer part of the
    ///   same file ("ibid., seventh meeting", five rows in `frus1945v06` d94, a real loss). Two direct
    ///   class rows go too ("is ibid., 690D.91/5–2658" is now one clause, which the class channel
    ///   does not read), three were duplicates, and six library rows are the same collection
    ///   re-spelled ("Tom Johnson’s Notes of Meetings"). `content_hash` moves for nearly every row
    ///   and the re-run is a `.rebaseline` pass. `body_hash` does not move: the highlight coordinate
    ///   space is the render converter's flat text, whose characters never come from `plainText`
    ///   (the converter's one read of it, an `<abbr>` glossary lookup, only decides a link, and the
    ///   corpus has no `<abbr>`).
    ///   **Two stores keyed on the old text would not have followed it** (#1421 review). A
    ///   persisted word cloud's disk key counts `document_cache` rows, which the re-index keeps, so
    ///   each result now carries `installedDateIndexVersion` and is counted again once the re-index
    ///   completes. And an Archive Visit target key is built from note text — the re-join
    ///   re-spells 5,243 source notes' keys and 6 footnote citations' — so
    ///   `ArchiveVisitTargetKeys` joins a row to the target it was minted for without rewriting it.
    /// - v59→60 — #1460, #1466, #1469: what a source note's file number is, and which Sources rows
    ///   are sources. Measured over the 553 manifest volumes, each half before and after through the
    ///   code that ships it (the parser through `SourceExplorerExportGenerator`'s 264,552 document
    ///   source notes; the Sources rows through `FrontMatterSourcesExtractor`, the generator's port of
    ///   `SourcesParserDelegate`, which now calls the same `CollectionKeying` rules).
    ///   **`document_sources` (#1460).** The narrative rule split the WHOLE note on commas, so a
    ///   designator's segment ran through the remarks, failed the sixty-character gate, and the first
    ///   later segment with a digit was stored as `series_name`: a reprint's year ("file 1978" in an
    ///   Archives Visit packet), a remark's "August 29". It now reads only the citation sentence
    ///   (`citationSentence(of:)`, after `collapsingClassPunctuation`, the bound
    ///   `decimalClassLocation` already had); stops, with no identifier, at a date (`isDateOnly`: a
    ///   year, a month, or a span of them — the INR/IL files print `1967–1968`, or an open `1964
    ///   Thru`, where a number would sit) or at a class the sentence split stranded (`790.`); rejoins
    ///   a class letter printed apart from its class (`756. D.00` → `756D.00`); and drops the
    ///   sentence's stop. Of the 194,833 central-files notes, 17 leave the case and 18,579 of the
    ///   194,816 that stay change identifier. Bucketed with the rules' own patterns (review round 1 —
    ///   the first cut's "month-and-day" bucket was any capitalised word and a number, `Box 1` and
    ///   `Def 12 NATO` among them), before (all 194,833) → after (the 194,816): bare years 91 in 40
    ///   volumes → 1 (`frus1908` d5's `File No. 1636`, a Numerical File case number `tryFileNo`
    ///   reads); other dates 495 → 0; no identifier 9,555 → 988; digit-led designators 180,921 →
    ///   188,764; Subject-Numeric designators 1,054 → 3,170; everything else 2,717 → 1,893 (the Paris
    ///   Peace Conference's own numbers, `RG 59`, `Box 1`, title-case slips like `Def 12 NATO`). 690
    ///   more identifiers than before are not verbatim in their note, because the collapse is the
    ///   class's own spelling (`751H.5– MSP /2–1455` stores `751H.5 MSP /2–1455`). And 70 notes that
    ///   stored none on v59 now store a value with no dot, no slash and no Subject-Numeric lead; 47 of
    ///   them are a folder or date title (`Chile Chronology 1970`, `Santiago 1963–79`), which an
    ///   Archives Visit packet prints as "— file …" (review round 2; a designator-shape gate would
    ///   refuse them, and none is applied). Dropping the stop left every Subject-Numeric designator
    ///   with no dot, so `relatedDocuments(for:)` gained an arm for it
    ///   (`subjectNumericFileLocation(of:)`), the route the stop's `.` used to supply. Neighbour
    ///   routes, replayed over the corpus export: 186,921 central-files notes have an archival
    ///   neighbour against 177,019 on v59, and 65 that had one have none — 64 had grouped on a date, a
    ///   date fragment, a folder name, a volume reference, a remark, a UN document number or a
    ///   neighbour's wrong identifier, and one on a real file number the capitals-only Subject-Numeric
    ///   lead refuses (`frus1961-63v13` d79's title-case `Pol 7 US`, 21 neighbours on v59). And
    ///   "Department of State" now makes a central-files note only in the citation sentence, so 17
    ///   leave `.centralFiles` — 13 to `.namedFileSeries`, 2 `.previouslyPublished`, 1
    ///   `.foreignGovernmentArchive` (`frus1961-63v06` d93, the Russian ministry), 1 `.unrecognized` —
    ///   each a citation naming an agency (NSC, NSA, JCS, USUN, Defense, the records center) or a
    ///   speech, with the Department only in a remark.
    ///   **`volume_sources` (#1469, #1466).** A persons or abbreviations list
    ///   nested inside the Sources division is skipped: 980 rows go, 535 in `frus1955-57v13` (532
    ///   list entries drawn as bold collection headings, 3 paragraphs) and 445 bibliography rows in
    ///   `frus1964-68v06`. A childless repository heading printed as a heading scopes the items after
    ///   it: 836 rows gain a repository and 21 change one, in 31 volumes, and 197 gain a record
    ///   group (34,197 → 33,217 rows). Without the bump an installed index keeps every one of them,
    ///   and the rows #1466 attributes would look up a repository-less authority record the
    ///   regenerated `collection-authority.json` no longer ships.
    /// - v60→61 — #1503: the page a document begins on. `page_ranges` held a row only for a `<pb>`
    ///   inside a document, so a page-only citation went to the document owning the last break at
    ///   or before the page. It now also holds, per document, a start row (`is_start = 1`, a new
    ///   column): the page of the last `<pb>` before the document's first printed text, which is
    ///   often a break between documents that no document holds (`FRUSDocumentAST.startPage`) —
    ///   for a document or an editorial note only, never for a prose section the parser promotes
    ///   to a quasi-document (#1503 review round 1: a referral stub beginning at the foot of a page
    ///   was that page's answer). And a break written `[31]`, a page printed without its number, is
    ///   stored as the arabic page 31 when its `xml:id` is `pg_31` (`PageNumber.unnumbered`), not as
    ///   unparseable; one of another pagination (`pg-seq-3`) stays unparseable. Measured over the
    ///   553 manifest volumes at corpus `550a8c5c5` with a SAX replica of the parser (the scripts
    ///   are in `tools/page-citations/`, whose README names the figures each one reproduces):
    ///   311,245 document divs outside the five microfiche supplements, 310,695 of which begin on a
    ///   digit page, 358 on a bracketed `pg_N` one and 6 on another pagination's. Under the old rule
    ///   the page a document begins on resolved to itself for 3 of them. **`cross_references`
    ///   moves too**, because the page resolver is shared: of the 55,007 same-volume arabic `pg_N`
    ///   references inside documents in the 533 printed volumes, 29,760 move to another document,
    ///   16,897 left as `pg_N` now resolve, 8,206 stay and 144 resolve under neither rule, over the
    ///   rows the index holds, promoted sections' own breaks included (the evidence for the rule is
    ///   at `resolvePageBasedCrossReferences`). No bundled artifact moves: no
    ///   generator resolves a page to a document (`ResolvedEdgeIndexGenerator` and
    ///   `ProvenanceFlowIndexGenerator` keep only `.document` destinations, and
    ///   `CrossRefValidationGenerator` checks a `pg_N` id's existence), and none of them compiles
    ///   `PageSpanResolver`. Without the bump an installed index keeps no start rows, and every
    ///   page lookup falls back to the documents' own breaks.
    /// - v61→62 — #1489: a central-file note's stored file is the one it cites. The narrative rule
    ///   stored the first citation segment holding a digit, so a segment ahead of the file won: the
    ///   series' era (`Central Files 1967–69, POL 27 VIET S` stored the era), the record group
    ///   (`NARA, RG 59, Central Files, 711.5/5-858` stored `RG 59`), a count of withheld pages
    ///   (`Central Files. 3 pages not declassified`), a volume number (`Vol. 4`), prose and a URL.
    ///   And a note led by a U.N. document symbol (`U.N. document S/1511`) was filed as RG 59 by
    ///   the bare decimal-file rule. Measured over the 553 manifest volumes' 264,552 document
    ///   source notes (`SourceExplorerExportGenerator`'s parse on v60 — #1503's v61 left it
    ///   unchanged — then the new parser over the same notes), 161 notes change. 13 become
    ///   `.previouslyPublished`: the 4 from `.unrecognized` move `citation_era` only, and the 9
    ///   from `.centralFiles` move `citation_era` and lose the `series_name` (the symbol),
    ///   `repository` and `record_group` a central file stores. 148 notes that stay central files
    ///   change `series_name` — 115 to the file the note cites, 6 to a folder title with its second
    ///   year (`Guyana 1969, 1970`), 27 to none — so `series_name` moves on 157 rows in all. No
    ///   digit-led designator changed. Over the same notes' `archivalNeighborKey`, 108 gain a
    ///   neighbour and 21 lose one, every one of the 21 grouped on a non-file string (`U.N.
    ///   document S`, a withheld count, `Vol. 4`, `http:`).
    /// - v62→63 — #1509, #1510, #1511, and #1370's left-open persons-list years. Measured over the
    ///   553 manifest volumes at corpus `550a8c5c5` (unchanged in `volumes/` through `8e5da08c1`) with
    ///   `tools/page-citations/v63.py`, which reads the parser's emission through `replica.py` under
    ///   both rules; the persons half was measured through the app's own parser by a harness that was
    ///   not committed (DEVELOPMENT-PLAN, session 2026-10-01), so it cannot be re-run from a clone.
    ///   **`cross_references` (#1509).** Of several documents a cited page names, the stored edge is
    ///   the one the reference's footnote names — by a number it gives a document ("Doc. No. 497"),
    ///   else by a day ("July 7", "Oct. 9, 1909") — and the first only when it names neither
    ///   (`PageSpanResolver.citedDocument`, which the reader's page link calls too). Of the 55,007
    ///   same-volume arabic `pg_N` references inside documents in the 533 printed volumes, the edge
    ///   moves for 2,218 (2,210 by the day, 8 by the number), and every other edge is unmoved: 2,216
    ///   of the 12,749 that cite a page several documents begin on, and 2 of the 12 that cite a page
    ///   no document begins on and several are printed on (`frus1949v06` d175's telegram of May 19,
    ///   p. 322, is d161, not d159). v62 stored the first, and of those 12,749 the note named only a
    ///   later one's day 1,825 times by the full-month measure #1509 counted. Beyond those, 10
    ///   references made inside `frus1919Parisv13`'s sections, which v62 stored against a container
    ///   #1510 leaves out, are stored against the section the page now names (`v63.py` prints all
    ///   ten). The same uncommitted harness ran the app's own parser and resolver over all 553
    ///   volumes and found them agreeing with the replica on every AST, every carried break and every
    ///   one of these edges; that check, too, cannot be re-run from a clone.
    ///   **`document_cache` and `page_ranges` (#1510, owner decision D1).** A compilation, chapter or
    ///   subchapter holding a section the parser promotes and nothing of its own but a heading is no
    ///   longer indexed: 162 in 75 volumes (93 compilations, 61 chapters, 8 subchapters; 17 in
    ///   `frus1919Parisv13`), which leave search, document totals and page answers. The seven
    ///   heading-only appendix and historical-document containers keep v62's treatment. The 15
    ///   containers with text of their own that hold breaks after it (all `frus1919Parisv13`) give up
    ///   those 19 breaks, so they claim only their own pages, and the 41 breaks the two kinds leave
    ///   go to the 37 sections that begin after them (`FRUSDocumentAST.carriedPages`; none was
    ///   followed by a document or by nothing). `frus1919Parisv13`'s 740 pages that named several
    ///   sections at once now name one, and the 20 printed pages a left-out container alone answered
    ///   are answered by the section its break went to (p. 57: the Preamble, which begins there), so
    ///   #1510 takes no page's answer away. Each left-out container's `document_revisions` row is
    ///   marked `vanished` with no change stamped (`auxMarkVanishedRevisions`, review round 1): the
    ///   re-index follows no file change, so the container is still in its volume and opens by id,
    ///   and no update review, Research row or banner reports it removed.
    ///   **`page_ranges` (#1511).** A digit break whose `xml:id` is a `pg-seq` id is another
    ///   pagination (`PageNumber.otherPagination`), stored as `other-pagination` and read by no page
    ///   lookup: the page answer changes on 102 printed pages — `frus1871` 84, `frus1862` 9,
    ///   `frus1865p1` 9 — 99 of which named the President's message or one of `frus1871`'s d1–d6
    ///   beside the document printed on the volume's page, and 3 (`frus1871` pp. 20–22, its table of
    ///   contents) named the message's d1 alone and now name nothing.
    ///   **`persons` (#1370's left-open item).** A year after "until" or "till" and another event
    ///   ("until his resignation on April 22, 1959", "until country renamed in October 1964") is an
    ///   end. Measured through the app's own persons parser, by the uncommitted harness, over all
    ///   62,896 list entries: 19 in 14 volumes change, every one from a start year to an end year
    ///   (Dulles in `frus1958-60v03` reads "until 1959", not "1959"); 8 more print the shape beside
    ///   an earlier year, so their spans were already right; no other entry moves.
    ///   `currentPersonRollupVersion` is not bumped: the rollup's code is unchanged, and a rollup
    ///   built against v62 is rebuilt once this re-index completes (`personRollupDateIndexVersionKey`,
    ///   pinned by `rollupBuiltMidReindexIsRebuiltAfter`), where a version bump would add a rebuild
    ///   over the un-re-parsed table at the first launch. No bundled artifact moves: no generator
    ///   runs this parser, the page rule or the persons-list year rule.
    /// - v63→64 — #1514, #1515: a Department of State series that is not the central files is not
    ///   filed as one. `matchesCentralFiles` took every citation naming the Department in its first
    ///   sentence, so the INR/IL and INR–NIE files, the Bundy, Har-Van, USUN, IO and Executive
    ///   Secretariat files were stored as RG 59 central files; they are now
    ///   `citation_era = 'named_series'` with `series_name` `Department of State, <series>` and no
    ///   repository or record group (`SourceNoteParser.tryDepartmentSeries`). The State FOIA reading
    ///   room and the Department's press releases are publications, a note led by the Nixon
    ///   Presidential Materials is that collection, and `OAS Files: 60 D 665` is a lot. Among the
    ///   notes that stay central files, a Subject-Numeric designator with no number is stored
    ///   (`POL CHICOM -US`), a title-case or hyphenated one is spelled as the handbooks spell it
    ///   (`Def 12 NATO` → `DEF 12 NATO`), a classification run on without a stop is cut off, the
    ///   stop of `U.S.` is kept, and `Department of State. Central Files. ORG 7 S.` stores `ORG 7 S`.
    ///   Measured over the 553 manifest volumes' 264,552 document source notes (corpus
    ///   `550a8c5c5`; `SourceExplorerExportGenerator`'s parse on v62, then the new parser over the
    ///   same notes), 1,175 notes change: 601 leave `.centralFiles` (567 to `.namedFileSeries`, 31
    ///   to `.previouslyPublished`, 2 to `.presidentialLibrary`, 1 to `.lotFile`), 6 `.unrecognized`
    ///   and 4 CFPF or CIA notes move too, and 564 central files change `series_name`. Over the
    ///   same notes' `archivalNeighborKey`, 445 gain a neighbour and 21 lose one, every one of the
    ///   21 grouped on a folder title or a fragment (`5412 Special Group`, `S.G. 2`, the `US` of
    ///   `US/A/M(SR)/1`). Without the bump an installed index keeps every one of them as RG 59.
    ///   The front matter moves too: `SourcesParserDelegate` takes a heading's repository from its
    ///   full name when it names no keyword (`CollectionKeying.bridgedRepository(ofHeading:)`), so
    ///   the `volume_sources` rows under a library or university heading that a volume nests in
    ///   another holder's list — frus1981-88v41's `Reagan Presidential Library` inside the
    ///   Department's — take that library, not the outer holder. The generator's port, which keys
    ///   `collection-authority.json`, moves rows in 12 volumes.
    ///   A device still on v62 re-indexes once, for v63's changes and these together.
    /// - v64→65 — #1543: a central-files citation is stored by its FORM. NARA names five eras of
    ///   the Department's central files, and the name does not separate them (its catalog lists
    ///   "Central Foreign Policy File" as another title of the Subject-Numeric series), so
    ///   `baseDocumentSourceRow` asks `CollectionKeying.centralFilesForm(parsed:note:)` what the
    ///   citation gives. `citation_era` gains the value `subject_numeric`: a Subject-Numeric file
    ///   designation (`POL 27 VIET S`) or its block of years (`Central Files 1964–66`), whether
    ///   the note is worded through the Department (stored `decimal` until now), through the
    ///   National Archives (`structured`, repository `National Archives`) or under the Central
    ///   Foreign Policy File's name (`cfpf`). A decimal file number worded through the National
    ///   Archives (`RG 59, Central Files 1960–63, 399.731/7–2561`) is stored `decimal`, where it
    ///   was `structured`. Only `citation_era` moves: repository, record group, `series_name` and
    ///   `decimal_class` are written as before, so a `subject_numeric` or `decimal` row may carry
    ///   the repository `National Archives` and a series name where a file number would be.
    ///   Measured over the 553 manifest volumes' 264,552 document source notes (corpus
    ///   `8e5da08c1`), 9,799 rows change form: 9,443 become `subject_numeric` (3,844 from
    ///   `decimal`, 5,577 from `structured`, 22 from `cfpf`) and 356 go from `structured` to
    ///   `decimal`. Without the bump an installed index keeps the old forms, and Your Library, the
    ///   Archival provenance facet and the Archives Visit packet would disagree with the bundled
    ///   `source-provenance-index.json` and `collection-usage-index.json`, which were regenerated
    ///   by the same rule. No collection identity moves, so no other artifact does.
    ///   A device still on v62 re-indexes once, for v63's and v64's changes and these together.
    /// - v65→66 — #1613 and three stored values that carried noise. (1) A cross-reference to a
    ///   footnote is stored as an edge to the document that holds the note, and one to a whole
    ///   volume as a volume-to-volume row with an empty `target_document_id`
    ///   (``SettledCrossReferenceTarget``); a web or mail address is not stored. (2) A glossary
    ///   term and its definition are stored with the source's line breaks folded
    ///   (`TermsParserDelegate`). (3) `body_text` of a section whose figure holds a video player
    ///   leaves out the player's hidden text and script (`FRUSASTNode.printedFigureChildren`).
    ///   (4) A persons-list entry that prints a comma between a month and its year ("until
    ///   January, 1953") stores that year as the end it is (`PersonsParserDelegate`). Without the
    ///   bump an installed index keeps every one of the old rows. The first of the four pull
    ///   requests of `Planning/Index-Bump-Brief-2026-10-11.md`: build 50 carries all four, so a
    ///   reader re-indexes once.
    /// - v66→67 — #1599: a document's `@ana` names people. `frus1981-88v16` lists the people and
    ///   terms each of its 88 documents mentions on the document div's `ana` attribute and marks
    ///   none inline, so `person_mentions` held no row for the volume. A pointer whose id the
    ///   volume's persons list holds is now a mention, beside any inline one
    ///   (``annotatedPersonRefs(_:persons:)``): 622 rows, for 117 people. Nothing else a parse
    ///   stores changes, and no other volume carries the attribute, so the re-index rebuilds
    ///   every other volume as it was. Without the bump an installed index keeps vol. XVI's
    ///   people at no mentions. The reader's two lists below such a document need no index: they
    ///   are resolved from the parse (`ASTToRenderNodeConverter`). The second of the four pull
    ///   requests of `Planning/Index-Bump-Brief-2026-10-11.md`.
    /// - v67→68 — #1536: text printed at a section's own level has a row. A division that holds
    ///   documents and prints text of its own — the list of those present above a meeting's
    ///   minutes, a treaty's signature and ratification dates under its title, the statement of a
    ///   case above the documents filed with it — passed that text up to the root, where it was
    ///   dropped. The parser now gives the division a row under its own `xml:id`, holding its
    ///   heading and what is written directly inside it and none of what its documents hold
    ///   (`TEIParserDelegate.sectionDecision`). By two full indexes of the 553 catalogue volumes
    ///   at corpus `99d851c79`, built at 67 and at 68 and compared: 1,337 rows in 139 volumes,
    ///   1,421,459 characters of stored text, and every other row as it was and in the order it
    ///   was. The row is stored as a promoted section's is: no start page, the page breaks its
    ///   own text follows (106 rows have one), its cross-references (1,789), the people it names
    ///   (4,461 mentions) and its source note collected, and `is_front_matter` by its kind (14
    ///   rows, `frus1902app1`'s). Without the bump an installed index holds none of the rows, and
    ///   Search, the graph, a person's mentions and a page lookup reach none of the text. The
    ///   reading order needs no index: ``mergeReadingSequence(structure:cached:volumeId:)`` puts
    ///   the row first in its section. The third of the four pull requests of
    ///   `Planning/Index-Bump-Brief-2026-10-11.md`.
    /// - v68→69 — pull request D: a Subject-Numeric file stores its class key. `decimal_class`
    ///   comes from one definition now, `CollectionKeying.centralFilesClass(parsed:note:)`, which
    ///   this file's own copy of the gate had parted from, and which reads what the class grammar
    ///   used to refuse. Of the 9,443 documents that cite a Subject-Numeric file, 6,830 stored a
    ///   class at version 68 and 9,381 store one at 69 (a full index of the 553 catalogue volumes
    ///   at corpus `99d851c79`, every stored note read again through `SourceNoteKit`):
    ///   - 285 whose class the form rule already read (a parsed series that is the record group's
    ///     own name, a classification run on after the designation);
    ///   - 768 that print a subject number in a spelling the strict shape refuses: a space beside
    ///     a dash, a country word longer than six letters, a post in parentheses, stops, or a
    ///     country element not in capitals;
    ///   - 1,498 filed under the primary subject alone, which print no number (`POL US-USSR`) and
    ///     stored no class at all.
    ///   178 keys change spelling: a dash that a space follows is kept between two countries
    ///   (`POL 27 INDIA PAK` is `POL 27 INDIA-PAK`), where a rule for decimal suffixes took it.
    ///   40 decimal numbers cited through the National Archives gain a class the same way, and 2
    ///   notes whose second sentence cites a file (`Another copy is … Central Files 1970–73, POL
    ///   27–CYP`). No class is lost and no row changes its form. `series_name` moves for the 77
    ///   Department-worded notes that printed such a dash. A volume's own list of sources
    ///   (`volume_sources`) gains 172 classes in 46 volumes, each a designation printed in
    ///   capitals that the strict shape refused. The archival-neighbour route reads the same definition
    ///   (`CollectionKeying.matchesOnClass`), so a Subject-Numeric file has one list in either
    ///   wording. Without the bump an installed index keeps 2,613 of these documents with no
    ///   class, out of Browse's Archives lists and with no neighbours. The fourth of the four
    ///   pull requests of `Planning/Index-Bump-Brief-2026-10-11.md`.
    /// - v69→70 — A18, build 51's index bump (plan of record decisions 60 and 77, and the owner's
    ///   answers of 2026-10-20 to its eight questions). What a re-index stores more:
    ///   - **Rows for the prose the index left out** (`TEIParserDelegate.promotableQuasiDocumentKinds`):
    ///     the Notes on U.S. Covert Actions, the Presidents' annual messages, `frus1945-50Intel`'s
    ///     chapter introductions and the other `editorial-note` sections, two reports, the editorial
    ///     policy statements and six small pieces, and none of the corpus's lists. An
    ///     `editorial-note` section is stored under the `.editorialNote` wrapper and flagged front
    ///     matter where it is printed in `<front>`; the other new kinds are front matter by kind.
    ///   - **A row for a heading's footnote** (`TEIParserDelegate.headingHoldsNote`): a chapter,
    ///     subchapter or compilation whose only text of its own is a note on its heading, "For
    ///     previous documentation, see…", has a row of the heading and the note, with the note's
    ///     references, people and citations.
    ///   - **A section row's date** (``datingSectionRows(_:sections:)``): a row whose own text
    ///     prints no date is dated by the span of the documents its section holds.
    ///   - **The outline** (`VolumeSection.leadsWithSubsections`): whether a section's first
    ///     subsection opens before its first document, which the reading order follows.
    ///   - **A volume's list of sources** (`SourceNoteParser.frontMatterClassKey`): a row naming a
    ///     Subject-Numeric file with no subject number, or with a continuation after a slash, stores
    ///     the file's class, as a document's citation of the same file does.
    ///   - **The class grammar** (`SourceNoteParser.SubjectNumericDesignation`): nine words, eight
    ///     countries' names the corpus prints in title case, join the area words; a person's name after the
    ///     country of a visits or case file, with a space or in parentheses, is dropped as the
    ///     slash forms' already were, so `POL 7 US Connally` stores `POL 7 US`; `POL 2 DOM` is
    ///     `POL 2 DOM REP`; and four slips of punctuation are read through.
    ///   The figures, before and after on two full indexes of the 553 catalogue volumes at corpus
    ///   `6170e4b32`, are in the pull request and the session entry. Without the bump an installed
    ///   index holds none of the rows and none of the dates. A18b follows with version 71.
    /// - v70→71 — A18b, a printed page of another volume counted as a citation of the document on
    ///   it (plan of record decision 80; `Planning/Cross-Volume-Page-Citations-Assessment-2026-10-20.md`
    ///   §7). Until 71 a reference to `frus1955-57v17#pg_313` was stored as it was collected,
    ///   `(frus1955-57v17, pg_313)`, which no citing list, graph node, Analytics count or Related
    ///   query reads as a document: 48,577 live rows in a full index at version 70, 96.6% of them
    ///   from the volumes covering 1960 and earlier, which cite another volume by its page. Three
    ///   things a re-index stores differently:
    ///   - **Rule C's rows name the document on the page** (``resolveCrossVolumePageReferences``):
    ///     a single page, and a range whose two end pages name the same one document, through the
    ///     bundled page map (`cited-page-map.json`, ``CitedPageMap``, `IndexingResources.citedPages`)
    ///     and the one tie-break the same-volume pass and the reader's tap use (#1509). A page cited
    ///     with "ff." and a range across documents keep `pg_N`. The map is the generator's reading
    ///     of a full index of the catalogue, so the row does not depend on whether the target is on
    ///     the device, and every device stores the same row. Measured on two full indexes of the
    ///     553 catalogue volumes at corpus `6170e4b32`, at 70 and at 71: of 48,577 live rows,
    ///     29,391 resolve (21,076 single pages naming one document, 6,361 naming several — 2,142
    ///     settled by the note's day, 3 by a number, 4,216 taking the first — and 1,954 ends of
    ///     977 ranges within one document) and 19,186 stay (10,633 "ff.", 8,326 ends of ranges
    ///     across documents, 227 single pages naming nothing); the bundled citing pairs go from
    ///     9,027 to 35,901 and the documents cited from another volume from 5,818 to 20,273 (33
    ///     of them sections printed on a cited page), and the Atlantic Charter (`frus1941v01`
    ///     d372) from 6 rows citing it to 162.
    ///   - **The printed form is classified at parse time** (``PageReferenceForm``,
    ///     `collectDocumentRefs`), from the reference's siblings, and carried to the store pass with
    ///     the hint; neither is stored. (From 76 the outcome is: the page cited and how the document
    ///     was chosen, decision 190.)
    ///   - **A page written with its own volume's prefix** (`frus1950v06#pg_N` inside
    ///     `frus1950v06`) is resolved by the same-volume pass, which required a `NULL`
    ///     `target_volume_id`: 46 rows at version 70, all 46 resolving.
    ///   Without the bump an installed index keeps every one of the 48,577 rows on the volume.
    ///   A library still re-indexes once at build 51, for 70 and 71 together.
    /// - v71→72 — the classification marking printed in the opener. The volumes covering 1932–1954
    ///   print a document's marking above its dateline (`<opener><seg><hi rend="smallcaps">secret
    ///   </hi></seg><dateline>…`), where later volumes put it in the source note's second sentence,
    ///   the only place the index read it. A re-index stores the opener's marking in
    ///   `document_sources.classification` where the note prints none
    ///   (``extractOpenerClassification(from:)``, `SourceNoteParser.classificationMarking(fromOpenerLines:)`);
    ///   no value stored before moves, since no document prints one in both places. Measured on two
    ///   full indexes of the 553 catalogue volumes at corpus `6170e4b32`, at 71 and at 72: 43,171
    ///   rows go from `NULL` to a marking, in 90 volumes, and nothing else in the table moves; the
    ///   volumes covering 1932–1954 go from 1,422 of their 140,869 documents with a stored marking
    ///   to 44,585, those before 1932 from 443 to 451, and the later ones not at all. 135 documents
    ///   print a marking with no source row to hold it: 107 the TEI calls editorial notes, whose
    ///   notes the index does not read as a source note, and 28 with no note it reads as theirs.
    ///   Search rows and Source Explorer show the stored value where the note prints none. Without
    ///   the bump an installed index keeps the 1932–1954 documents unmarked.
    /// - v72→73 — the marking a source note prints past its sentence 2 (#1856). The note's marking
    ///   was read from its sentence 2 alone, as `[.!?]\s+(?=[A-Z\[“"])` splits it, and that split
    ///   has no abbreviation model: a stop inside the citation (an abbreviation, an initial, `U.S.`,
    ///   a citation ending on `Vol. I.`) moved the marking to a later sentence, and a remark that
    ///   opens with a digit joined the marking's sentence ("Eyes Only. 1 page of source text not
    ///   declassified."), which the no-digit gate refused. A re-index stores the first sentence
    ///   after the first that passes the same gates, each offered as far as its first stop before a
    ///   digit (`SourceNoteParser.classificationMarking(fromSourceNote:)`); the split itself, which
    ///   also keys `collection-authority.json` through `citationSentence(of:)`, is unchanged. No
    ///   value stored before moves: sentence 2 is offered first, and no note newly read belongs to
    ///   a document whose opener's marking 72 stored. Measured on two full indexes of the 553
    ///   catalogue volumes at corpus `6170e4b32`, at 72 and at 73: 8,865 rows go from `NULL` to a
    ///   marking, in 218 volumes, and nothing else in the table moves; 105,265 rows carry one at
    ///   72 and 114,130 at 73. The volumes from 1955 on gain the most: those covering 1955–1968 go
    ///   from 34,558 to 39,200, those from 1969 on from 25,671 to 29,648, and the three microfiche
    ///   supplements whose abstracts print "Secret. 2 pp." (`frus1958-60v03mSupp`,
    ///   `frus1961-63v07-09mSupp`, `frus1961-63v10-12mSupp`) from 62 to 1,674. The chips follow the
    ///   reading at once, since every surface that shows one re-parses the note
    ///   (``classificationMarking(sourceNote:stored:)``); the stored column, which the research
    ///   database export carries, follows only with the bump, so without it an installed index
    ///   keeps `NULL` for these documents.
    /// - v73→74 — a back-of-book index of persons is not a list of persons. `frus1941-43` prints
    ///   an "Index of Persons" whose division the TEI gives a List of Persons' `xml:id`
    ///   (`persons`): 350 entries with page references and no id. The persons parser keyed an entry
    ///   with no id by its text and stored the six that passed `PersonListHeuristics` as people
    ///   ("Meetings:", "Views on:", "Gauss, Clarence E., Ambassador in China, 807n"), which the
    ///   volume's persons view and the People browser listed, with no mention each, and
    ///   `volume-annotations-index.json` counted as a List of Persons no document links to. A
    ///   `<list type="index">` now opens no person (`PersonsParserDelegate`), and the outline gives
    ///   the division the kind `index` (`VolumeStructureParserDelegate`), so Browse opens it as the
    ///   printed text it is. It is the only such list in a persons section of the 553 catalogue
    ///   volumes at corpus `6170e4b32`.
    ///   Measured on two full indexes of the 553 catalogue volumes at that corpus, at 73 and at 74:
    ///   the six `persons` rows and that volume's outline are all that move, besides the stamp.
    ///   Without the bump an installed index keeps the six rows, and both views their six people.
    /// - v74→75 — the file each volume was indexed from (#1909, plan of record decisions 130 and 131).
    ///   A volume's `volume_structures` row, the record that its last store pass finished (#1566),
    ///   also holds the git blob SHA-1 of the bytes the pass parsed and their length
    ///   (`file_blob_sha1`, `file_size_bytes`; ``IndexedVolumeFile``). The pass reads the file once,
    ///   hashes those bytes with `VolumeUpdateChecker.gitBlobSHA1(for:)`, the corrections check's own
    ///   function, and parses the same bytes through a stream over them
    ///   (`FRUSDocumentParser.parseVolumeFull(volumeData:named:)`), so the record names the file
    ///   parsed, and the parse gives what a parse of the file gives. Export Research Database…'s copy
    ///   carries the record, so an export names the files it was made from, and FRUS Explorer Light's
    ///   import re-parses only the volumes whose file is not the one indexed. Measured at corpus
    ///   `6170e4b32` on a full index of the 553 catalogue volumes at 75: each holds a record, and every
    ///   record equals the blob SHA-1 and size git holds for its file at that commit. Against a full
    ///   index at 74, every table the parse fills holds the same rows (321,749 documents with the same
    ///   revision hashes, their dates, pages, people, terms and sources, and each volume's outline).
    ///   Without the bump only the volumes indexed after the update would have a record, and an export
    ///   could not name the rest.
    /// - v75→76 — version 1.1's index (plan of record of 2026-11-25, row L26). What a re-index stores
    ///   more:
    ///   - **A document's place in its volume** (#1978): `document_cache.document_order`, the row's
    ///     position in the parse's list, which every store pass writes and the upsert sets. A row keeps
    ///     its rowid across passes, since the FTS5 tables key on it, so rowid order was the order rows
    ///     were first written, and a document a later version or a corrected file added listed last:
    ///     in the owner's Mac library, upgraded in place, 361 of the 553 volumes listed in another
    ///     order than a fresh index of the same files at corpus `6170e4b32`. `documents(forVolume:)`,
    ///     `document(forDocumentNumber:inVolume:)` and `documentRevisions(forVolumeId:)` read it, then
    ///     rowid; an index from before 76 opened read-only lists by rowid, as before. On a full index
    ///     of the 553 catalogue volumes at 76, each volume's `document_order` runs 0 to n−1 in that
    ///     fresh index's rowid order. Without the bump an upgraded library keeps every such volume out
    ///     of its file's order.
    ///   - **An editorial note's own source note, dateline and marking** (#1854): the TEI tags
    ///     8,468 documents in the 553 catalogue volumes `editorial-note`, and the parser wraps each in
    ///     one `.editorialNote` node, under which the extractors never looked. 138 of them are printed
    ///     documents with a `<note type="source">` of their own (memoranda, telegrams, letters and
    ///     minutes, 132 in the volumes covering 1932–1954). The extractors now read under the wrapper
    ///     where it holds a source note of its own (``ownFieldNodes(of:)``), and the generators'
    ///     mirror, `DocumentNoteExtractor`, does the same. Measured on two full indexes of the 553
    ///     catalogue volumes at corpus `6170e4b32`, at 75 and at 76: `source_note` is stored for the
    ///     138 (in 47 volumes), `dateline` for 131 of them, and each has a `document_sources` row
    ///     (52 by lot, 48 by decimal file, 29 a named series), 114 with a marking; their content hashes
    ///     move with them, which the bump rebaselines rather than stamps. The **Editorial Note** badge
    ///     stays. Without the bump an installed index keeps the 138 with no note, dateline or row.
    ///   - **Each document's linked terms** (decision 172): `term_mentions`, one row per document and
    ///     term, from each `<gloss>` link's target (``normalizeTermRef(_:)``) and, for
    ///     `frus1981-88v16`, the terms a document names on `@ana` (``annotatedTermRefs(_:terms:)``), as
    ///     `person_mentions` holds the people; read by `PersonMentionStore.termsLinked(inDocument:volumeId:)`
    ///     for a collection's *Abbreviations & Terms* block. On the full index at 76: 498,757 rows for
    ///     113,714 documents in 312 volumes (`frus1981-88v16`: 419 rows for its 88 documents), every
    ///     one naming a term its volume's list holds once decision 189 gives each spelling its row
    ///     (809 named none before it).
    ///   - **Each spelling of a term-list item its own `terms` row** (decision 189, CR's DATA-2): an
    ///     item that lists two spellings or more, `HAD or HD, Henry A. Dunlap`, gave one row, under
    ///     its last id with its first word, so a link to another spelling found no definition and the
    ///     reader asked for a re-index that could not supply one. The parse now gives each spelling a
    ///     row under its own id, its word as printed, with the definition printed after the last
    ///     (`TermsParserDelegate`). On the full index: 66,203 rows → 66,426, 223 added and the 200
    ///     items' last spellings re-worded, in 31 volumes, every other row as it was; the 809
    ///     `term_mentions` rows that named no row all name one. `volume-annotations-index.json`
    ///     counts each volume's terms, so it moves in those 31 volumes (and 14 documents gain
    ///     `abbreviations`, in 6); the page map and the edge index do not.
    ///   - **How a page reference was resolved** (decision 190, CR's EDI-2): the two page passes
    ///     store, beside the document, the page cited (`cross_references.cited_page_id`) and how the
    ///     document was chosen (`page_resolution`, ``PageSpanResolver/PageResolution``: `one`,
    ///     `range`, `number`, `day`, `first`), from ``PageSpanResolver/citedDocumentResolution(among:facts:citing:)``
    ///     and its rule-C twin, which each `citedDocument` now forwards to; a row left on its page
    ///     has neither. So a collection's *Documents cited, not included* can tell the editors'
    ///     citations from the index's choices. On a full index built as the app builds it: of the
    ///     same volume's page references, 57,531 resolve (43,947 one, 11 number, 5,262 day, 8,311
    ///     first) and 170 stay; of another volume's, 29,391 resolve (21,076 one, 1,954 range ends,
    ///     3 number, 2,177 day, 4,181 first) and 19,213 stay. Every row is the one the app's own
    ///     census index of 2026-11-26, built without the columns, holds, in every column they share.
    ///   - **Where each term is linked** (decision 188, CR's reading of the block): `parts`, the parts
    ///     of the document that link the term OR'd together (``TermMentionParts``: text 1, heading 2,
    ///     footnote 4, source note 8, `@ana` 16), which the walk carries down
    ///     (``collectDocumentRefs(from:volumeId:documentId:parentReferenceType:enclosingText:citingNote:crossRefs:personRefs:personListVolumes:pageRanges:termParts:part:)``),
    ///     so the block can list only the terms a page prints. On the full index: 124,616 rows
    ///     (25.0%) are linked only in notes, 72,777 in the source note alone; 326,903 in the text
    ///     alone. Read pair by pair against CR's own walk of the TEI, all 497,026 pairs it finds
    ///     carry the same flags; the 1,731 rows it does not find are in the 669 divisions the index
    ///     stores as documents and it does not (prefaces, term lists, prose sections). The rows
    ///     are the ones the table held without the column, and no bundled file reads it.
    ///   - **The page each division begins on** (F7, decision 178): `division_start_pages`, the start
    ///     page the parse settles for every division with an `xml:id` (`VolumeFullParseResult.divisionStartPages`)
    ///     and dropped for all but a document and an editorial note, in a table of its own so that no
    ///     page citation, page map or document's page list reads a division as a document
    ///     (``divisions(startingOn:inVolume:)``). A full index at 75 held no row for any of the seven
    ///     front- and back-matter lines of `frus1961-63v06`'s Contents (`#pg_III` … `#pg_315`); at 76
    ///     each names its division (the Preface, the Introduction, the list of the administration's
    ///     volumes, the Sources, the Abbreviations, the Persons, the Index): 24,009 rows in 552
    ///     volumes. `page_ranges` is unchanged, row for row.
    ///   - **The post-1963 central files in the footnote grammar** (decision 191, CR's C2-5; the owner's
    ///     "Every reader now" and both `Ibid.` readings). The class channel refused every Subject-Numeric
    ///     designator; it now admits one whose clause names the Central Files, not the White House's
    ///     nor the Central Foreign Policy File alone, under a lead the source notes read
    ///     (`FootnoteIbidGapWalker.subjectNumericVerdict`), and an `Ibid.` that names a file of its own
    ///     takes its referent's Central Files within three notes or, first in the document, the
    ///     source note's (`inheritsRepository`). The Central Foreign Policy File, which had no anchor, is
    ///     `centralForeignPolicyFile`: `repository` the Department, no collection, its film number in
    ///     `file_id`, by `Ibid.` too. Each document's walk is seeded from its parsed source note, as
    ///     `ExternalCitationIndexRunner` seeds it. On a full index built as the app builds it:
    ///     `external_citations` 50,173 rows → 65,549, 7,075 subject-numeric (3,052 by `Ibid.`, 1,631
    ///     keys, 93 volumes) and 8,313 of the file (426 by `Ibid.`, 62 volumes), each the count
    ///     `external-citation-index.json` regenerated with it gives; every other row as it was but 12 bare
    ///     `Ibid.`s whose last citation is now the file, which had taken a library or a lot before it.
    ///   Every other table holds the same rows at 75 and 76, read table by table with the id columns
    ///   set aside.
    /// - v76→77 — a second index in version 1.1 (plan of record of 2026-11-25, row L72, the owner's
    ///   answer of 2026-11-29). What a re-index stores more:
    ///   - **The class of five forms of a decimal file number** (#2079): a qualifier glued to the
    ///     class (`811.20200(D)/2–546`, `frus1946v06` d470), a colon after it (`711.91: Telegram`), a
    ///     bare *File* label (*File 838.77/109.*), a doubled *No.* (*File No. No. 763.72112/9430*) and
    ///     a class spaced after its dot (*795B. 5/4–651*), which `SourceNoteParser.decimalClassLocation(inCitation:)`
    ///     refused, each now read as the spelling beside it is. Replayed over the 264,793 source notes of a
    ///     full index at 76 (the kit before the change reproduced every stored class): 828 notes store a
    ///     class they did not (824 of the 7,149 decimal notes that stored none, and 4 spaced classes
    ///     worded through the National Archives, which move from `structured` to `decimal`), one
    ///     Numerical File case number stops storing the class `352` that a comma after its label let the
    ///     scan read (`frus1908` d724, *File No, 352/8.*), and no class changes. The Numerical File's
    ///     case numbers keep none, by design.
    ///   - **The pages a link names that the page index could not** (#2075): a break whose `@n` is a
    ///     misprint and the editors' bracketed reading (`254 [524]`) is the page the bracket and its id
    ///     name (`PageNumber.misnumbered`), so its `page_ranges` rows are arabic; and `page_break_holders`
    ///     records what holds each break no document holds on a page no `page_ranges` row names — the
    ///     innermost division with an `xml:id` — and each plate's break inside a document, which
    ///     `PageLink` reads after the page index and the divisions that begin on a page
    ///     (`divisions(printing:inVolume:)`, `holder(ofPageBreak:inVolume:)`).
    /// - v77→78 — the one index of version 1.1's row L105 (plan of record of 2026-12-05, #2071, the owner's answers
    ///   210 and 212). What a re-index stores more:
    ///   - **The Office's mark on a dateline's date** (#2071): `document_cache.dateline_apparent_typo`, `1` where a
    ///     `<date>` in the document's own dateline carries one of the Office's `#date_apparent-typo-…` pointers
    ///     (`extractDatelineApparentTypo(from:)`). Source Explorer reads a marked document's year and its rolls'
    ///     days by the Office's date, as it reads one whose dateline prints a year ten or more years outside its
    ///     volume's where the Office's is inside them
    ///     (`SourceExplorerDocumentContext.year(dateline:indexDateISO:volumeId:datelineApparentTypo:)`):
    ///     `frus1910` d91 prints *February 5, 1914*. The mark is stored because hydration reads the index and not
    ///     the file: without it, History, a restored window and the Mac rail would give the 21 of the rule's 42
    ///     documents that the mark alone moves another year than the reader. Additive, `ALTER TABLE ADD COLUMN`, as `despatch_serial` was; a
    ///     read-only open of an index from before 78 reads every dateline as unmarked.
    ///   - **One day for a document the corpus dates to one moment** (the owner's answer 212): where
    ///     `frus:doc-dateTime-min` and `-max` are one value with a time, the end is the start's day.
    ///     `frus1981-88v13` d322 was stored 1982-06-04 to 1982-06-03, the start from the Paris dateline's `<date>`
    ///     naming that moment and the end from a later dateline's `@notAfter` at −05:00, so no date filter could
    ///     match it; it is the only row this moves.
    public static let currentDateIndexVersion: Int = 78

    /// UserDefaults key under which the installed date-index version is persisted.
    public static let dateIndexVersionKey = "frusExplorer.dateIndexVersion"

    /// UserDefaults key holding the `generated` stamp of the broken-refs index last applied to the
    /// on-disk `cross_references.is_broken` flags. Gates the one-shot retroactive backfill so it
    /// re-runs only when the bundled index is refreshed. (Session 7 / #240B deliberately substitutes
    /// this idempotent UPDATE pass for a `currentDateIndexVersion` bump: the rows are unchanged — only
    /// a derived flag is set — so re-indexing the multi-GB corpus for a flag would be disproportionate.)
    public static let brokenRefsIndexAppliedKey = "frusExplorer.brokenRefsIndexApplied"

    /// Returns `true` if the on-disk date index was built with an older extraction
    /// strategy and volumes should be re-indexed to improve date accuracy.
    public nonisolated var needsDateReindex: Bool {
        let installed = defaults.integer(forKey: Self.dateIndexVersionKey)
        // `integer(forKey:)` returns 0 when the key is absent, which is < 2.
        return installed < Self.currentDateIndexVersion
    }

    /// The date-index version the installed index was built at: `dateIndexVersionKey`'s value,
    /// which `markDateReindexComplete` raises only after a re-index's last volume, and `0` before
    /// any index was recorded.
    ///
    /// What a result counted from `document_cache` stamps itself with (#1421 review), the rule
    /// `personRollupDateIndexVersionKey` already follows: `currentDateIndexVersion` is the code's
    /// and moves the moment a build installs, while this moves when the stored text has.
    public nonisolated var installedDateIndexVersion: Int {
        defaults.integer(forKey: Self.dateIndexVersionKey)
    }

    /// Records that the date index has been rebuilt at the current schema version.
    /// Call this after a successful background re-index triggered by `needsDateReindex`.
    public func markDateReindexComplete() {
        defaults.set(Self.currentDateIndexVersion, forKey: Self.dateIndexVersionKey)
        logger.info("Date index marked at version \(Self.currentDateIndexVersion, privacy: .public)")
    }

    // MARK: - Person Rollup (Phase 0)

    /// Version of the materialised person rollup. Bump to force a rebuild on next consolidation.
    /// v2 (Phase 1): rollup carries role/start_year/end_year.
    /// v3 (Phase 2): membership comes from `PersonClusterer` (blocking + variant folding + era/role
    /// guardrails) and sub-threshold pairs land in `person_cluster_candidate`.
    /// v4 (Phase 3): user `PersonClusterOverride`s are applied as must-link/detach constraints.
    /// v5 (Phase 4): rollup carries `volume_count` (distinct volumes the cluster spans).
    /// v6 (Phase 5): clustering is keyed on the bundled OOH authority crosswalk where covered;
    /// rollup carries `authority_id`/`viaf_id` and the canonical name + birth/death years.
    /// v7 (audit fix): non-person artifacts (leading-bracket parenthetical fragments lifted out of
    /// the List-of-Persons prose, e.g. "(together with … advisers).") are purged from `persons`
    /// before consolidation, so already-indexed databases drop them from the rollup without a
    /// full reindex. New indexes never store them (`PersonListHeuristics` filters at parse time).
    /// v8 (people-eval audit, findings A–D — rollup rebuild only, no reindex):
    /// (A) differing authority ids are a cannot-link union-find constraint in `PersonClusterer`,
    ///     so an uncovered member can no longer transitively bridge two reconciled identities
    ///     (67 conflated rollups incl. Winston-Churchill-as-Clementine, Fidel-as-Raúl Castro);
    /// (B) `PersonClusterer.normalize` stops folding "Mrs." (wife ≠ husband) and captures
    ///     generational suffixes (jr/sr/ii/iii) as distinguishing fields (FDR ≠ FDR Jr.,
    ///     Herter Sr. ≠ Herter Jr.);
    /// (C) the cluster's canonical authority id/name is picked by majority-of-mentions with a
    ///     deterministic tiebreak (`majorityAuthorityId`) instead of `.first` input order;
    /// (D) the purge heuristic (`PersonListHeuristics.isLikelyPersonName`) also rejects
    ///     back-of-book index artifacts — names with standalone page-number runs
    ///     ("Churchill, 532", "Eden, 815–817"), embedded newlines, or >80 characters — the
    ///     671 digit-name frus1941-43 rows (746 rows, all 0 mentions) mis-parsed as persons.
    /// v9 (#736, 2026-08-07): the authority index at schema v2 — the #260 crosswalk expansion, 49,345
    /// → 56,110 anchors — changed the clustering of 90 of 62,818 records, all de-conflations.
    /// v10 (#1370 — the People list's `role · era` subtitle and the sheet's **Active** row): three
    /// faults in the span the rollup stores, each measured by the issue over a full 553-volume index
    /// (17,955 rollups, 12,834 authority-covered):
    /// (A) the authority's birth and death years were written into `start_year`/`end_year` for every
    ///     covered cluster — **1,257** rollups opened on a birth year (for 1,253 of them 13 or more
    ///     years before the first documentary year, median 43) and **874** closed on a death year.
    ///     They are no longer written at all; the person sheet reads life years at display time
    ///     (`PersonLifespan`), so no column is added;
    /// (B) the mention era read front matter, so a 2015 preface ended Kissinger's active years in
    ///     2015 (1988 without it) and **26** rollups took their end year from front matter alone;
    ///     `loadPersonClusterInputs` now skips documents `document_cache` flags `is_front_matter`;
    /// (C) a member's span took its start from the list and its end from the documents, so a list
    ///     year later than every mention inverted it — **235** reversed rollups, Abourezk 1979–1977
    ///     and Abdullah 1982–1981 among them. `PersonClusterInput.effectiveStartYear`/`EndYear` are now
    ///     the minimum and maximum of every year the member carries, so no span can invert.
    /// The clusterer's era guardrail does NOT read that span: it reads the list's years when the list
    /// names any and the mention years only without them (`eraStartYear`), each end over the same
    /// years. Reading the union there merged Tsar Alexander II ("1855–1881", mentioned in a 1945
    /// document) into King Alexander of the Hellenes (mentioned in 1917). **Clustering churn**, the
    /// v9 clusterer against v10 re-run in a verified port over one full 553-volume index and the
    /// final v58 parse (62,931 records; the port reproduces 17,960 of its 17,961 stored v9 rollups):
    /// **0 records change
    /// cluster** and the 165 candidate pairs are identical, where the union moved 2 records — that
    /// one false merge.
    /// The v58 re-parse of `persons` feeds all three (8,129 list years become end years). Because it
    /// re-parses in place — the version is the code's and the member count holds — the rollup also
    /// stamps the date-index version it was built against (`personRollupDateIndexVersionKey`), so a
    /// consolidation that runs between two volumes of the re-index is rebuilt after it. The
    /// bundled `person-authority-index.json` was regenerated beside this for #1370's role-text cut,
    /// which changes only `r` — not a field the rollup reads.
    /// v11 (#1658): `loadPersonClusterInputs` reads `persons` in key order, `volume_id` then `ref`,
    /// where it read rowid order, the order the volumes happened to be indexed in. A member with no
    /// authority id between two components carrying different ids joins the first one its block
    /// reaches, so the same 553 files rolled up one member differently in a library upgraded from
    /// build 49 and in a fresh index (build 50's census: vol. XVI's Kirkpatrick entry, 4 mentions).
    /// The same bump carries #1657: the bundled `person-authority-index.json` was regenerated with
    /// two overlay entries held apart (`PersonAuthorityIndexGenerator`'s corrections), so nine
    /// crosswalk anchors no longer send Jeane Kirkpatrick's 1981–1988 entries to Helen P.
    /// Kirkpatrick's id (1981–1988 vol. I's goes to Jeane Kirkpatrick's own) or Ahmad Khomeini's
    /// to his father's, and neither record wears the other person's Wikidata or VIAF id.
    /// Measured over a full library (553 volumes at index v69, 63,667 members, 2026-10-16): the
    /// regenerated authority moves those 10 members and no other; the key order moves none in
    /// that library, where the old loader, given the same rows in two other orders, put 6 members
    /// with a different person (Chip Carter's 1977–1980 entry with Jimmy Carter, for one).
    /// A rollup rebuild only; no index version.
    /// v12 (A4c, plan of record §6g): the bundled `person-authority-index.json` was regenerated with
    /// eighty more overlay entries held apart, read one by one against each anchor's volume, the
    /// registry and wikidata.org: entries keyed to one person that carry another's anchors (Richard F.
    /// Allen of the 1951 mission to Yugoslavia with thirteen of Richard V. Allen's; Ernesto
    /// Betancourt with Romulo Betancourt's; eight of the Tehran hostages with older namesakes), and
    /// entries carrying several people-ids whose anchors went to the wrong one. 108 crosswalk anchors
    /// move: 35 to the right person's registry record, 73 to none, for the clusterer to place; 54
    /// Wikidata ids, 45 VIAF ids and 24 role texts leave records that are not theirs. Measured over a
    /// full library (553 volumes at index v69, 63,667 members, 2026-10-17): 104 members change person
    /// and the rollups go from 17,956 to 18,009. 35 join the right person's registry record through
    /// the crosswalk, 60 a person of their own, and 9 move by name in the clusterer: 8 to the right
    /// person (two of Richard V. Allen's "Dick" entries among them) and one, Myles Greene of the
    /// Office of Iranian Affairs, from James F. Greene to Colonel M.J.L. Greene of 1962, neither his.
    /// Nine held-apart members still rejoin the person they were held apart from, by name, where the
    /// other person has no record in the bundle (Hamilton Fish III and IV under the Secretary of
    /// State, for two). A rollup rebuild only; no index version.
    /// v13 (#1767): two rules keep a member out of a reconciled person's rollup. The bundled
    /// `person-authority-index.json` lists as `apart` the 69 anchors its corrections hold apart that
    /// no source, join or assignment answers, people no record could be shown to be, and such a member
    /// never joins a covered component, where v12 rejoined nine of them by name to the person they
    /// were held apart from. And a member with no authority id whose own merges in its name block
    /// reach two reconciled people joins the one its exact name fits, when only one does, and neither
    /// otherwise (#1658's tie, which the order of `persons` decided; the owner chose the rule from
    /// this census). Either refusal is a candidate pair. The same file joins five corrections' anchors
    /// to their own records (three of them records with no FRUS anchor, which the bundle now keeps:
    /// John Hughes, Richard T. McCormack, William G. Miller) and assigns seven uncovered anchors:
    /// Sir Oliver Wright's two, Donald G. MacDonald's, and four of House Speaker Jim Wright's, which
    /// the rollup had joined by name to Sir Oliver ("James" fits his "J.", and the role check counted
    /// "from" as a word their roles share). Measured over a full library (553 volumes at index v71,
    /// 63,667 members, S1's, 2026-10-29): 22 members change person and the rollups go from 18,009 to
    /// 18,024, with 171 candidate pairs where there were 164. Seventeen move by the file: the nine
    /// stand apart (Hamilton Fish III and IV's three entries, Adlai E. Stevenson III and Charlie
    /// Wilson among them), John Hughes and William G. Miller join their own records, Speaker Jim
    /// Wright's four entries leave Sir Oliver Wright for his, Sir Oliver's 1981–1988 vol. XLIV Part 1
    /// entry leaves Jerauld Wright for his, and Donald S. MacDonald of INR stands apart from the
    /// Korea desk officer of 1962. Five move by the tie rule, each fitting two reconciled people by
    /// name: the two "Dick" Allen entries, George E. Brown, Leslie Rowan and Tran Buu Kiem. Jeane
    /// Kirkpatrick's seven 1981–1988 entries reach her through the crosswalk where v12 reached her by
    /// name, and her rollup is unchanged. A rebuild took 13.7 s in a debug package test, against
    /// 13.1 s for v12's. A rollup rebuild only; no index version.
    /// v14 (#1767 lane B): the bundled `person-authority-index.json` takes the overlay's Wikidata and
    /// VIAF ids where an identifier rule corroborates them (`PersonAuthorityIndexGenerator`'s
    /// `PersonIdentifierRule`, over a committed Wikidata snapshot), where since decision 55 it took
    /// none: 1,468 VIAF ids beside the register's 142, and 1,859 Wikidata ids. The rollup stores
    /// `viaf_id` and nothing else of these, so the rebuild is what puts the new VIAF links on the
    /// person sheet; the Wikidata link and the role line are read from the bundle and need none. No
    /// member moves: the crosswalk and `apart` are unchanged, and the clusterer reads no identifier.
    /// The same file takes 33 role texts off records whose remarks do not hold them, which reach no
    /// rollup, since the rollup stores none. Measured over a full library (553 volumes at index v71,
    /// 63,667 members, S1's, 2026-10-29), rebuilt with lane A's file and with this one: every member is
    /// in the same rollup under the same id, authority id, name and mention count, the 171 candidate
    /// pairs are the same, and 1,468 rollups gain a `viaf_id` (142 → 1,610) while none loses or
    /// changes one; the members in a rollup with one go from 1,650 to 17,095. A rebuild took 12.9 s,
    /// against 13.0 s. Its own bump, though lane A's v13 had not shipped, so that a library a
    /// development build already rebuilt at v13 takes the VIAF ids too (the owner's choice,
    /// 2026-10-29). A rollup rebuild only; no index version.
    /// v15 (#1767's follow-up): the bundled `person-authority-index.json` lists Public Diplomacy vol.
    /// VI's E. Romney Wheeler of USIA as `apart`, whom the rollup had joined by name to General Earle G.
    /// Wheeler; his overlay entry carries no people-id and no record holds his name. It takes three VIAF
    /// ids off records not theirs, which the rollup stores: Sir William Luce's and Warren E. Thompson's,
    /// each a namesake's, and General MacArthur's, his nephew's. The Wikidata ids it gives and takes (Luigi
    /// R. Einaudi's and the General's own items in, five out, Truman's nephew's among them) reach no rollup.
    /// Measured over a full library (553 volumes at index v71, 63,667 members, S1's, 2026-11-01),
    /// rebuilt with lane B's file and with this one: one member changes person, E. Romney Wheeler, from
    /// the General's 61-member rollup to one of his own; the rollups go from 18,024 to 18,025, and the
    /// candidate pairs from 171 to 172, the new one the two Wheelers; 1,607 rollups carry a `viaf_id`
    /// where 1,610 did. A rebuild took 13.0 s, against 13.2 s. A rollup rebuild only; no index version.
    public static let currentPersonRollupVersion: Int = 15
    /// UserDefaults key under which the installed person-rollup version is persisted.
    public static let personRollupVersionKey = "frusExplorer.personRollupVersion"
    /// UserDefaults key holding the fingerprint of the override set the rollup was last built with,
    /// so a launch after corrections sync in from another device re-consolidates even when the
    /// version is unchanged. A content fingerprint (not a count) so a remove-plus-add that nets the
    /// same count — routine once undo exists — still triggers reconsolidation. (Supersedes the old
    /// `frusExplorer.personRollupOverrideCount` key; its absence on first launch forces one free
    /// reconsolidation that re-stamps this one.)
    public static let personRollupOverrideFingerprintKey = "frusExplorer.personRollupOverrideFingerprint"
    /// UserDefaults key holding the date-index version (`dateIndexVersionKey`) installed when the
    /// rollup was last built — the parse of `persons` it was built from (#1370 review).
    ///
    /// Neither of the other two stamps moves when a re-index re-parses `persons` in place: the
    /// version is the code's, and a re-parse keeps the member count. So a consolidation that ran
    /// DURING the v58 re-index — a correction, or a storage action, between two volumes — stamped
    /// v10 over a half re-parsed table, and the post-reindex `consolidatePersonRollupIfNeeded` then
    /// found nothing stale. This stamp records the installed date-index version, which the re-index
    /// raises only in `markDateReindexComplete` after its last volume, so such a build carries the
    /// old number and the next gated call rebuilds.
    public static let personRollupDateIndexVersionKey = "frusExplorer.personRollupDateIndexVersion"

    /// An order-independent, cross-device-stable fingerprint of the applied override set.
    ///
    /// Each override becomes a canonical string (a `merge` sorts its symmetric endpoint pair so the
    /// anchor order can't affect the hash); the strings are sorted and SHA-256-hashed. Deterministic
    /// regardless of SwiftData fetch order or CloudKit merge nondeterminism — two devices with the
    /// same logical corrections produce the same fingerprint and don't thrash reconsolidation.
    /// `Swift.Hasher` is deliberately NOT used (its per-process random seed would differ every launch).
    ///
    /// - Parameter overrides: The current override snapshots.
    /// - Returns: A 64-character lowercase hex digest (a fixed constant for the empty set).
    static func overrideFingerprint(_ overrides: [PersonClusterOverrideData]) -> String {
        let u = "\u{1F}"   // unit separator — cannot occur in a volumeId or TEI ref
        let canonical: [String] = overrides.map { o in
            switch o.kind {
            case .split:
                return "split\(u)\(o.volumeIdA)\(u)\(o.refA)"
            case .merge:
                let a = "\(o.volumeIdA)\(u)\(o.refA)"
                let b = "\(o.volumeIdB ?? "")\(u)\(o.refB ?? "")"
                let pair = [a, b].sorted()
                return "merge\(u)\(pair[0])\(u)\(pair[1])"
            }
        }
        let joined = canonical.sorted().joined(separator: "\n")
        return SHA256.hash(data: Data(joined.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Rebuilds the materialised `person_rollup` / `person_rollup_member` tables if they are stale —
    /// the version was bumped, the rollup was never built, the member set has drifted from the
    /// `persons` table (a volume was added or removed), the override set changed, or the rollup was
    /// built against a different date-index version than the one now installed (a re-index
    /// re-parsed `persons` after it was built; see `personRollupDateIndexVersionKey`). The People
    /// browser reads the rollup directly because a live cross-corpus rollup over `person_mentions`
    /// is too slow on the full corpus. Cheap when up to date (two `COUNT(*)`s + four stamps).
    ///
    /// - Returns: `true` if the rollup was rebuilt (and therefore **renumbered** — every
    ///   `rollup_id` a caller is holding may now name a different person, #747); `false` when it
    ///   was already up to date and nothing moved.
    @discardableResult
    public func consolidatePersonRollupIfNeeded(overrides: [PersonClusterOverrideData] = []) async throws -> Bool {
        let installedVersion = defaults.integer(forKey: Self.personRollupVersionKey)
        let members = (try? auxScalarInt("SELECT COUNT(*) FROM person_rollup_member")) ?? -1
        let persons = (try? auxScalarInt("SELECT COUNT(*) FROM persons")) ?? 0
        let lastFingerprint = defaults.string(forKey: Self.personRollupOverrideFingerprintKey) ?? ""
        let builtAgainst = defaults.integer(forKey: Self.personRollupDateIndexVersionKey)
        let installedDateIndex = defaults.integer(forKey: Self.dateIndexVersionKey)
        guard installedVersion < Self.currentPersonRollupVersion
            || members != persons
            || lastFingerprint != Self.overrideFingerprint(overrides)
            || builtAgainst != installedDateIndex else { return false }
        try consolidatePersonRollup(overrides: overrides)
        logger.info("Person rollup consolidated (\(persons, privacy: .public) member entries, \(overrides.count, privacy: .public) overrides).")
        return true
    }

    /// Rebuilds the person rollup from `persons` + `person_mentions` + `document_dates` using the
    /// `PersonClusterer` (Phase 2), applying the user's `PersonClusterOverride`s as constraints
    /// (Phase 3): `merge` → must-link, `split` → detach. The clusterer heals fragmentation (the same
    /// person under varying name strings across volumes) and prevents conflation (different people who
    /// share an exact name but are separated in time), honouring the under-merge bias: uncertain pairs
    /// stay split and are recorded in `person_cluster_candidate` as "possibly the same" suggestions.
    /// Mention counts are scoped by `(volume_id, ref)`. The table shape is unchanged from Phase 0/1.
    ///
    /// - Parameters:
    ///   - overrides: User corrections to apply on top of the algorithmic clustering.
    ///   - forceReload: When `false`, reuses the in-memory snapshot of cluster inputs from the last
    ///     load so a single correction re-applies fast (the expensive `persons`/mention-era load is
    ///     skipped). The gated launch/post-index path passes `true`.
    ///
    /// Public since FRUS Explorer Light's S21a, for a host's live merge and split: the app's
    /// `PersonClusterOverrideStore` calls it, with `forceReload: false`, as the People screen's
    /// corrections are made.
    public func consolidatePersonRollup(overrides: [PersonClusterOverrideData] = [], forceReload: Bool = true) throws {
        let inputs: [PersonClusterInput]
        if !forceReload, let cached = cachedClusterInputs {
            inputs = cached
        } else {
            // Drop pre-filter non-person artifacts from the derived `persons` table first, so the
            // rebuilt rollup excludes them and the `members == persons` drift invariant still holds
            // (every surviving `persons` row maps to exactly one rollup member). New indexes never
            // reach here with such rows — `PersonListHeuristics` filters them at parse time.
            let purged = try purgeNonPersonRows()
            if purged > 0 {
                logger.info("Purged \(purged, privacy: .public) non-person rows from persons before consolidation.")
            }
            inputs = try loadPersonClusterInputs()
            cachedClusterInputs = inputs
        }
        let (mustLink, detach) = Self.clusterConstraints(from: overrides)
        let output = PersonClusterer.cluster(inputs, mustLink: mustLink, detach: detach)

        try inTransaction {
            try auxExec("DELETE FROM person_rollup")
            try auxExec("DELETE FROM person_rollup_member")
            try auxExec("DELETE FROM person_cluster_candidate")

            // One rollup per cluster (rollup_id = clusterIndex + 1) with aggregated metadata + members.
            let rollupStmt = try auxPrepare("""
                INSERT INTO person_rollup
                    (rollup_id, namekey, canonical_name, description, role, start_year, end_year,
                     volume_count, authority_id, viaf_id, mention_count)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)
                """)
            let authIndex = authorityIndex()
            defer { sqlite3_finalize(rollupStmt) }
            let memberStmt = try auxPrepare(
                "INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES (?, ?, ?)")
            defer { sqlite3_finalize(memberStmt) }

            for (clusterIndex, memberIndices) in output.clusters.enumerated() {
                let rollupId = Int64(clusterIndex + 1)
                let members = memberIndices.map { inputs[$0] }
                let agg = Self.aggregateRollup(members)

                // Authority override (Phase 5): a covered cluster shares one canonical id (the
                // clusterer's v8 cannot-link makes a mixed cluster impossible except via a user
                // must-link override). Prefer the authoritative preferred name, and carry the VIAF
                // id, over the heuristic aggregate. v8 (C): the id is picked by majority-of-mentions
                // with a deterministic tiebreak — never `.first`, which let input order decide whose
                // name/VIAF a mixed cluster wore.
                //
                // v10 (#1370): the authority's birth and death years are NOT written here. They
                // were, from Phase 5 on, into `start_year`/`end_year` — the columns the People
                // list prints beside the role and the detail sheet labels **Active** — so 1,257
                // covered rollups opened on a birth year (Kissinger "1923–2015") and 874 closed on
                // a death year. Life years are read on the person sheet at display time
                // (`PersonLifespan`); the active span is the volumes' own — `agg`, the members'
                // list years and dated body mentions.
                let distinctIds = Set(members.compactMap(\.authorityId))
                if distinctIds.count > 1 {
                    logger.warning("Person rollup \(rollupId, privacy: .public) mixes \(distinctIds.count, privacy: .public) authority ids (user must-link?); picking majority-by-mentions.")
                }
                let authorityId = Self.majorityAuthorityId(for: members)
                let auth = authorityId.flatMap { authIndex?.entry(for: $0) }
                let canonicalName = (auth?.n).flatMap { $0.isEmpty ? nil : $0 } ?? agg.canonicalName

                sqlite3_bind_int64(rollupStmt, 1, rollupId)
                sqlite3_bind_text(rollupStmt, 2, canonicalName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines), -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(rollupStmt, 3, canonicalName, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(rollupStmt, 4, agg.description)
                auxBindOptional(rollupStmt, 5, agg.role)
                auxBindOptionalInt(rollupStmt, 6, agg.startYear)
                auxBindOptionalInt(rollupStmt, 7, agg.endYear)
                sqlite3_bind_int64(rollupStmt, 8, Int64(agg.volumeCount))
                auxBindOptionalInt(rollupStmt, 9, authorityId)
                auxBindOptional(rollupStmt, 10, auth?.v)
                try auxStep(rollupStmt)
                sqlite3_reset(rollupStmt)

                for m in members {
                    sqlite3_bind_text(memberStmt, 1, m.volumeId, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(memberStmt, 2, m.ref, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_int64(memberStmt, 3, rollupId)
                    try auxStep(memberStmt)
                    sqlite3_reset(memberStmt)
                }
            }

            // Candidate suggestions (cluster index → rollup_id is +1).
            if !output.candidates.isEmpty {
                let candStmt = try auxPrepare("""
                    INSERT OR IGNORE INTO person_cluster_candidate (rollup_id_a, rollup_id_b, reason)
                    VALUES (?, ?, ?)
                    """)
                defer { sqlite3_finalize(candStmt) }
                for c in output.candidates {
                    sqlite3_bind_int64(candStmt, 1, Int64(c.clusterA + 1))
                    sqlite3_bind_int64(candStmt, 2, Int64(c.clusterB + 1))
                    sqlite3_bind_text(candStmt, 3, c.reason, -1, SQLITE_TRANSIENT_IP)
                    try auxStep(candStmt)
                    sqlite3_reset(candStmt)
                }
            }

            // Mention counts: aggregate once into a keyed temp table, then update by PK lookup.
            try auxExec("CREATE TEMP TABLE IF NOT EXISTS _rollup_counts (rid INTEGER PRIMARY KEY, cnt INTEGER)")
            try auxExec("DELETE FROM _rollup_counts")
            try auxExec("""
                INSERT INTO _rollup_counts (rid, cnt)
                SELECT m.rollup_id, COUNT(DISTINCT pm.volume_id || '||' || pm.document_id)
                FROM person_rollup_member m
                JOIN person_mentions pm ON pm.volume_id = m.volume_id AND pm.person_ref = m.ref
                GROUP BY m.rollup_id
                """)
            try auxExec("""
                UPDATE person_rollup SET mention_count =
                    COALESCE((SELECT cnt FROM _rollup_counts WHERE rid = person_rollup.rollup_id), 0)
                """)
            try auxExec("DELETE FROM _rollup_counts")
        }

        // Record what this build reflects so the gated launch path knows when it is stale.
        defaults.set(Self.currentPersonRollupVersion, forKey: Self.personRollupVersionKey)
        defaults.set(Self.overrideFingerprint(overrides), forKey: Self.personRollupOverrideFingerprintKey)
        // The INSTALLED date-index version, not the code's: mid-re-index it is still the old one.
        defaults.set(defaults.integer(forKey: Self.dateIndexVersionKey),
                     forKey: Self.personRollupDateIndexVersionKey)
        // One-time hygiene: drop the superseded count marker so it doesn't sit orphaned
        // in every upgraded install's defaults ("frusExplorer.personRollupOverrideCount").
        defaults.removeObject(forKey: "frusExplorer.personRollupOverrideCount")
    }

    /// Translates user `PersonClusterOverride` snapshots into clusterer constraints.
    ///
    /// An override whose anchor `(volumeId, ref)` is not among the loaded cluster inputs
    /// (its volume was removed from the index) is a **silent no-op**: the constraint is
    /// passed through and simply matches nothing. The override record itself is kept, so
    /// the correction reactivates automatically if that volume is indexed again (#243).
    private static func clusterConstraints(from overrides: [PersonClusterOverrideData])
        -> (mustLink: [(PersonClusterer.MemberKey, PersonClusterer.MemberKey)], detach: [PersonClusterer.MemberKey]) {
        var mustLink: [(PersonClusterer.MemberKey, PersonClusterer.MemberKey)] = []
        var detach: [PersonClusterer.MemberKey] = []
        for o in overrides {
            switch o.kind {
            case .merge:
                if let vb = o.volumeIdB, let rb = o.refB {
                    mustLink.append((PersonClusterer.MemberKey(volumeId: o.volumeIdA, ref: o.refA),
                                     PersonClusterer.MemberKey(volumeId: vb, ref: rb)))
                }
            case .split:
                detach.append(PersonClusterer.MemberKey(volumeId: o.volumeIdA, ref: o.refA))
            }
        }
        return (mustLink, detach)
    }

    /// Deletes List-of-Persons artifacts that are not biographical records (leading-bracket
    /// parenthetical fragments, letterless strings, "See …" redirects) from the derived `persons`
    /// table, identified by `PersonListHeuristics.isLikelyPersonName`. Returns the number removed.
    ///
    /// Rows indexed after the parser gained the filter never match, so this is a one-time cleanup of
    /// databases built before it; deleting from the rebuildable `persons` index keeps the per-volume
    /// persons list and the cross-corpus rollup consistent and preserves the consolidation's
    /// `members == persons` drift invariant. Deletes by `rowid` so each match is removed precisely.
    private func purgeNonPersonRows() throws -> Int {
        var doomed: [Int64] = []
        let stmt = try auxPrepare("SELECT rowid, name FROM persons")
        defer { sqlite3_finalize(stmt) }
        while try auxStep(stmt) {
            let name = auxColumnString(stmt, 1) ?? ""
            if !PersonListHeuristics.isLikelyPersonName(name) {
                doomed.append(sqlite3_column_int64(stmt, 0))
            }
        }
        guard !doomed.isEmpty else { return 0 }
        let del = try auxPrepare("DELETE FROM persons WHERE rowid = ?")
        defer { sqlite3_finalize(del) }
        for rid in doomed {
            sqlite3_bind_int64(del, 1, rid)
            try auxStep(del)
            sqlite3_reset(del)
        }
        return doomed.count
    }

    /// Loads every `persons` row as a `PersonClusterInput`, joined to a per-`(volume_id, ref)`
    /// mention-era (min/max document year from `document_dates`). The mention era gives the clusterer
    /// an era signal even for the common case where the persons list carries no explicit years.
    ///
    /// **Front matter is not a mention era** (#1370). A preface, a press release or a summary is
    /// dated when the volume was prepared, not when anything in it happened: five prefaces signed in
    /// 2015 thank Kissinger, so his active years ended in 2015 (1988 without them), Carter's in 2024
    /// and Bush's in 2023 — 26 rollups whose end year came only from front matter. The era query
    /// therefore reads only documents `document_cache` does not flag `is_front_matter`. A mention
    /// with no `document_cache` row is kept, as it always was: the flag is what excludes, not the
    /// join.
    ///
    /// **The rows come in the table's key order, `volume_id` then `ref`** (#1658). The clusterer
    /// compares a name block's members in input order, so a member with no authority id that would
    /// join two components carrying different ids joins the first one a pair reaches, and the
    /// cannot-link guardrail keeps it out of the other. Read with no `ORDER BY`, the rows came in
    /// the order their volumes happened to be indexed, several at a time: build 50's re-index census
    /// found 1981–1988 vol. XVI's "Kirkpatrick, Jeane J." under Helen P. Kirkpatrick in a library
    /// upgraded from build 49 and under Jeane Jordan Kirkpatrick in a fresh index of the same files.
    /// Which component such a member joins is still the order's choice, and now every library
    /// makes the same one.
    ///
    /// **A member the bundled index lists as belonging to no reconciled person stands apart**
    /// (`PersonClusterInput.standsApart`, rollup v13), and a borrowed row stands apart when its
    /// source's entry does, as it takes the source's authority id.
    func loadPersonClusterInputs() throws -> [PersonClusterInput] {
        // Mention-derived era per (volume_id, ref). GLOB guards against malformed date strings.
        var mentionEra: [String: (Int, Int)] = [:]
        let eraStmt = try auxPrepare("""
            SELECT pm.volume_id, pm.person_ref,
                   MIN(CAST(substr(dd.date_iso, 1, 4) AS INTEGER)),
                   MAX(CAST(substr(CASE WHEN substr(dd.date_iso_max, 1, 4) GLOB '[12][0-9][0-9][0-9]'
                                        THEN dd.date_iso_max ELSE dd.date_iso END, 1, 4) AS INTEGER))
            FROM person_mentions pm
            JOIN document_dates dd ON dd.volume_id = pm.volume_id AND dd.document_id = pm.document_id
            LEFT JOIN document_cache dc ON dc.volume_id = pm.volume_id AND dc.document_id = pm.document_id
            WHERE substr(dd.date_iso, 1, 4) GLOB '[12][0-9][0-9][0-9]'
              AND COALESCE(dc.is_front_matter, 0) = 0
            GROUP BY pm.volume_id, pm.person_ref
            """)
        defer { sqlite3_finalize(eraStmt) }
        while try auxStep(eraStmt) {
            let vol = auxColumnString(eraStmt, 0) ?? ""
            let ref = auxColumnString(eraStmt, 1) ?? ""
            if let lo = auxColumnIntOptional(eraStmt, 2) {
                mentionEra["\(vol)||\(ref)"] = (lo, auxColumnIntOptional(eraStmt, 3) ?? lo)
            }
        }

        // Per-(volume_id, ref) document-mention counts, used by the v8 majority-of-mentions
        // authority pick (not a clustering signal). Separate from the era query above because
        // that one excludes undated mentions via its document_dates join.
        var mentionCounts: [String: Int] = [:]
        let cntStmt = try auxPrepare(
            "SELECT volume_id, person_ref, COUNT(*) FROM person_mentions GROUP BY volume_id, person_ref")
        defer { sqlite3_finalize(cntStmt) }
        while try auxStep(cntStmt) {
            let vol = auxColumnString(cntStmt, 0) ?? ""
            let ref = auxColumnString(cntStmt, 1) ?? ""
            mentionCounts["\(vol)||\(ref)"] = Int(sqlite3_column_int64(cntStmt, 2))
        }

        // A borrowed row (`resolveBorrowedPersonLists`) IS its source list's entry, so when the
        // crosswalk has no id for the borrower's own `(volume, ref)` it takes the source row's.
        // Without this the copy is authority-uncovered beside a covered original: their join falls
        // to the name × era heuristic, and an uncovered row is exactly what that heuristic may
        // bridge toward a different covered cluster.
        var listSources: [String: [String]] = [:]
        let sourceStmt = try auxPrepare(
            "SELECT volume_id, source_volume_id FROM person_list_sources ORDER BY volume_id, source_volume_id")
        defer { sqlite3_finalize(sourceStmt) }
        while try auxStep(sourceStmt) {
            guard let borrower = auxColumnString(sourceStmt, 0),
                  let source = auxColumnString(sourceStmt, 1) else { continue }
            listSources[borrower, default: []].append(source)
        }

        let authIndex = authorityIndex()
        var inputs: [PersonClusterInput] = []
        let pStmt = try auxPrepare("""
            SELECT volume_id, ref, name, description, role, start_year, end_year FROM persons
            ORDER BY volume_id, ref
            """)
        defer { sqlite3_finalize(pStmt) }
        while try auxStep(pStmt) {
            let vol = auxColumnString(pStmt, 0) ?? ""
            let ref = auxColumnString(pStmt, 1) ?? ""
            let name = auxColumnString(pStmt, 2) ?? ""
            guard !name.isEmpty else { continue }
            let era = mentionEra["\(vol)||\(ref)"]
            let sources = listSources[vol] ?? []
            inputs.append(PersonClusterInput(
                volumeId: vol, ref: ref, name: name,
                description: auxColumnString(pStmt, 3),
                role: auxColumnString(pStmt, 4),
                listStartYear: auxColumnIntOptional(pStmt, 5),
                listEndYear: auxColumnIntOptional(pStmt, 6),
                mentionStartYear: era?.0,
                mentionEndYear: era?.1,
                authorityId: authIndex?.canonicalId(volumeId: vol, ref: ref)
                    ?? sources.compactMap { authIndex?.canonicalId(volumeId: $0, ref: ref) }.first,
                mentionCount: mentionCounts["\(vol)||\(ref)"] ?? 0,
                standsApart: authIndex.map { index in
                    ([vol] + sources).contains { index.standsApart(volumeId: $0, ref: ref) }
                } ?? false
            ))
        }
        return inputs
    }

    /// The canonical authority id a cluster should wear: the id whose covered members carry the
    /// most document mentions (majority-by-mentions), ties broken by the smaller id for
    /// determinism (rollup v8, people-eval finding C). Returns `nil` for a fully uncovered
    /// cluster. Mixed clusters are illegal after the v8 cannot-link constraint, but remain
    /// reachable through a user must-link override — this pick is the defensive path so input
    /// order can never decide whose name/VIAF the whole cluster displays.
    static func majorityAuthorityId(for members: [PersonClusterInput]) -> Int? {
        var mentionWeight: [Int: Int] = [:]
        for m in members {
            guard let id = m.authorityId else { continue }
            mentionWeight[id, default: 0] += m.mentionCount
        }
        return mentionWeight.min { a, b in
            if a.value != b.value { return a.value > b.value }
            return a.key < b.key
        }?.key
    }

    /// Aggregated rollup metadata for a cluster's members: the most complete name, the first
    /// available description/role, and the widest active span (min start … max end of effective years).
    private static func aggregateRollup(_ members: [PersonClusterInput]) -> RollupAggregate {
        // Canonical name: the most complete (longest); ties broken lexicographically for stability.
        let names: [String] = members.map(\.name)
        let canonical: String = names.min { (a: String, b: String) -> Bool in
            if a.count != b.count { return a.count > b.count }
            return a < b
        } ?? ""
        let description: String? = members.compactMap { (m: PersonClusterInput) -> String? in
            guard let d = m.description, !d.isEmpty else { return nil }
            return d
        }.min()
        let role: String? = members.compactMap { (m: PersonClusterInput) -> String? in
            guard let r = m.role, !r.isEmpty else { return nil }
            return r
        }.min()
        let starts: [Int] = members.compactMap(\.effectiveStartYear)
        let ends: [Int] = members.compactMap(\.effectiveEndYear)
        let namekey = canonical.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let volumeCount = Set(members.map(\.volumeId)).count
        return RollupAggregate(
            canonicalName: canonical,
            namekey: namekey,
            description: description,
            role: role,
            startYear: starts.min(),
            endYear: ends.max(),
            volumeCount: volumeCount
        )
    }

    // MARK: - Logger

    private let logger = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "IndexingPipeline")

    // MARK: - Dependencies (let — accessible from nonisolated methods)

    private let fts5Store: FTS5Store
    private let volumesDirectory: URL
    private let stateTracker: IndexingStateTracker?

    // MARK: - Person rollup cache (Phase 3)

    /// In-memory snapshot of the last-loaded cluster inputs, so a user correction can re-apply the
    /// clusterer (with the new constraints) without repeating the expensive `persons`/mention-era
    /// load. Invalidated whenever a volume is indexed or removed — by `indexAllVolumes` too, after
    /// each volume it stores (#1370 review: a correction between two volumes of a re-index would
    /// otherwise cache a half re-parsed table for every correction after it).
    private var cachedClusterInputs: [PersonClusterInput]?

    /// Test hook: awaited by `indexAllVolumes` after each volume it stores — after that volume's
    /// cluster-input cache drop — and by `indexVolume` after it stores its volume, with the volume's
    /// id; in both, before the interrupted-indexing sentinel marks the volume completed. `nil` in
    /// the app.
    ///
    /// It exists so a test can run a consolidation BETWEEN two volumes of a batch, the one moment
    /// the per-volume cache drop is for: the batch is suspended here, so a consolidation the hook
    /// awaits runs on this actor before the next volume is stored, deterministically. Nothing else
    /// can place a call there — a progress-stream consumer races the next volume's store. #1522
    /// review round 1 added `indexVolume`'s call, so a citation lookup can be made while either
    /// pass has stored a volume's rows and not yet marked it completed — the moment the lookup's
    /// "not yet indexed" answer (`isIndexingUnfinished(_:)`) is for.
    private var volumeStoredTestHook: (@Sendable (String) async -> Void)?

    /// Test hook: installs `volumeStoredTestHook`.
    func setVolumeStoredTestHook(_ hook: (@Sendable (String) async -> Void)?) {
        volumeStoredTestHook = hook
    }

    /// Test hook: awaited by `storeIndexData` after each batch of a volume's documents is written,
    /// with the volume's id and the batch's number from 1. A hook that throws ends the pass there,
    /// with the batches before it committed and nothing after them written, which is the state a
    /// power loss leaves (#1566). `nil` in the app.
    private var documentBatchStoredTestHook: (@Sendable (String, Int) async throws -> Void)?

    /// Test hook: installs `documentBatchStoredTestHook`.
    func setDocumentBatchStoredTestHook(_ hook: (@Sendable (String, Int) async throws -> Void)?) {
        documentBatchStoredTestHook = hook
    }

    /// Test hook: called by `searchDocuments` and `searchDocumentsCount`, inside the arming (#1680), and by
    /// `documentKeysMatching` (#1577 lane 6), once their statement is prepared and bound, before its first
    /// step (`.prepared`), and again if it runs to its end (`.ranToItsEnd`), before the check after it.
    /// `nil` in the app.
    ///
    /// The first moment is the one after the cancellation check at the statement's start and before
    /// SQLite runs it: a hook that cancels the running task there leaves only the progress handler
    /// (`SearchStatementStop`) to stop the statement, and one that waits there holds a search under way,
    /// deterministically, for as long as a test needs it held. The second says whether the handler
    /// stopped the statement or it ended on its own, which the error alone cannot: either way the
    /// caller gets `CancellationError`.
    private var searchStatementTestHook: (@Sendable (SearchStatementMoment) -> Void)?

    /// Test hook: installs `searchStatementTestHook`.
    func setSearchStatementTestHook(_ hook: (@Sendable (SearchStatementMoment) -> Void)?) {
        searchStatementTestHook = hook
    }

    /// Test hook: what records the statements this pipeline prepares and runs while it is set (S17a),
    /// `setStatementTraceForTesting(_:)`'s. `nil` in the app.
    private var statementTrace: StatementTraceForTesting?

    /// Test hook: records every statement the pipeline prepares (`auxPrepare`) and then runs on its
    /// connection, as SQLite expands it with its bound values, into `trace`, in the order they begin,
    /// until it is called with `nil` (S17a). A test pins the text and binds of the app's statements by it,
    /// and the same test, run against an earlier tree with this hook copied in, gives what they were. Only
    /// the pipeline's own statements are recorded, not those FTS5 runs inside them, whose text is SQLite's.
    func setStatementTraceForTesting(_ trace: StatementTraceForTesting?) {
        // The callback holds its trace unretained, so it is removed before the property lets the trace
        // go: a nonisolated read can step a statement on this connection at any moment. SQLite takes the
        // connection's mutex for both, so no callback runs once this returns.
        sqlite3_trace_v2(auxDb, 0, nil, nil)
        statementTrace = trace
        guard let trace else { return }
        sqlite3_trace_v2(auxDb, UInt32(SQLITE_TRACE_STMT), { _, context, statement, text in
            guard let context, let statement, let text else { return 0 }
            // A trigger's subprogram is reported with a comment for its text, and is not a statement.
            guard !String(cString: text.assumingMemoryBound(to: CChar.self)).hasPrefix("--"),
                  let sql = sqlite3_sql(OpaquePointer(statement)) else { return 0 }
            let expanded = sqlite3_expanded_sql(OpaquePointer(statement))
            defer { sqlite3_free(expanded) }
            Unmanaged<StatementTraceForTesting>.fromOpaque(context).takeUnretainedValue()
                .began(String(cString: sql), expanded: expanded.map { String(cString: $0) } ?? String(cString: sql))
            return 0
        }, Unmanaged.passUnretained(trace).toOpaque())
    }

    /// Test hook: whether the store `init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)`
    /// attached is read-only on this connection, `sqlite3_db_readonly`'s answer: 1 when it is, 0 when it
    /// is writable, -1 when no store is attached (S17a).
    nonisolated func attachedUserStoreAccessForTesting() -> Int32 {
        sqlite3_db_readonly(auxDb, Self.attachedUserStoreSchema)
    }

    /// The bundled person-authority crosswalk (Phase 5), loaded lazily on first consolidation. The
    /// double optional distinguishes "not yet loaded" (`nil`) from "loaded, absent" (`.some(nil)`),
    /// so a missing bundle resource is only looked up once. Injectable for tests.
    private var loadedAuthorityIndex: PersonAuthorityIndex??

    /// The authority index, asking the host's resources for it on first use (cached).
    func authorityIndex() -> PersonAuthorityIndex? {
        if let cached = loadedAuthorityIndex { return cached }
        // Through the host's provider: in the app, the shared store, so the 2.4 MB index is decoded
        // once for the whole app — the person detail sheet reads the same copy for its schema-v2
        // fields (#736).
        let loaded = resources.personAuthority()
        loadedAuthorityIndex = .some(loaded)
        return loaded
    }

    /// Injects an authority index for tests (the unit-test bundle has no bundled JSON).
    /// Invalidates the cluster-input cache so the next consolidation re-resolves canonical ids.
    func setAuthorityIndexForTesting(_ index: PersonAuthorityIndex?) {
        loadedAuthorityIndex = .some(index)
        cachedClusterInputs = nil
    }

    // MARK: - Auxiliary SQLite connection

    nonisolated(unsafe) private var auxDb: OpaquePointer?

    /// Pre-prepared INSERT statement for `document_cache` — the hottest write
    /// path (called once per document in the co-batch loop). Prepared once after
    /// schema setup and reused across all volumes, avoiding `sqlite3_prepare_v2`
    /// overhead on every `storeIndexData` call (#7).
    nonisolated(unsafe) private var preparedCacheInsert: OpaquePointer? = nil
    private let databaseURL: URL

    // MARK: - Progress stream (volume-level; no app-side subscriber, only the tests)

    private let progressContinuation: AsyncStream<IndexingProgress>.Continuation
    private let _progress: AsyncStream<IndexingProgress>

    /// Yields `IndexingProgress` events during and after indexing operations.
    public nonisolated var progress: AsyncStream<IndexingProgress> { _progress }

    // MARK: - Fine-grained progress stream (per-document, consumed by IndexingCapsule on iOS)

    private let progressUpdateContinuation: AsyncStream<IndexingProgressUpdate>.Continuation
    private let _progressStream: AsyncStream<IndexingProgressUpdate>

    /// Yields `IndexingProgressUpdate` events at each batch boundary and stage transition.
    ///
    /// Consumers receive per-document throughput and stage information suitable for
    /// an inline progress capsule. The stream uses `.bufferingNewest(100)` so that fast
    /// macOS indexing runs do not drop intermediate updates before the MainActor consumer
    /// is scheduled. AppState applies a 100 ms clock-based throttle on the consumer side
    /// to limit SwiftUI re-render frequency.
    public nonisolated var progressStream: AsyncStream<IndexingProgressUpdate> { _progressStream }

    // MARK: - Metadata discovery stream (one event per volume, after parse completes)

    private let metadataContinuation: AsyncStream<VolumeMetadataDiscovered>.Continuation
    private let _metadataStream: AsyncStream<VolumeMetadataDiscovered>

    /// Yields one `VolumeMetadataDiscovered` event per indexed volume, emitted immediately
    /// after the XML parse phase completes and before any storage batches begin.
    ///
    /// Consumers can use the aggregate counts (persons, dates, cross-references) to enrich
    /// progress displays without waiting for the full write phase to finish.
    public nonisolated var metadataStream: AsyncStream<VolumeMetadataDiscovered> { _metadataStream }

    // MARK: - Per-volume throughput tracking

    private var volumeIndexingStartTime: Date?
    private var volumeDocumentsProcessed: Int = 0

    // MARK: - Initialisation

    /// Creates an `IndexingPipeline`.
    ///
    /// Opens a SQLite connection to `databaseURL` for the auxiliary tables (which share
    /// the same database file as `FTS5Store`). Creates all auxiliary tables if absent.
    ///
    /// - Parameters:
    ///   - fts5Store: The shared FTS5 store. Must use the same `databaseURL`.
    ///   - databaseURL: Path to the shared SQLite database file.
    ///   - volumesDirectory: Directory containing downloaded volume XML files.
    ///   - stateTracker: Optional tracker for interrupted-indexing sentinel persistence.
    ///   - concurrencyLimit: Maximum simultaneous XML parsers. Default 4.
    ///   - defaults: Where the pipeline's stamps are kept. Required, so no host builds a pipeline
    ///     whose stamps silently go nowhere; the app's initialiser in `IndexingPipeline+App.swift`
    ///     passes `UserDefaults.standard` by default.
    ///   - resources: The bundled data files (`IndexingResources`). Required for the same reason.
    ///   - donor: What indexing tells a system search index, or `nil`.
    public init(
        fts5Store: FTS5Store,
        databaseURL: URL,
        volumesDirectory: URL,
        resources: IndexingResources,
        stateTracker: IndexingStateTracker? = nil,
        concurrencyLimit: Int = 4,
        defaults: any IndexingStampStore,
        donor: (any IndexedDocumentDonor)? = nil
    ) throws {
        try self.init(fts5Store: fts5Store, databaseURL: databaseURL, volumesDirectory: volumesDirectory,
                      resources: resources, stateTracker: stateTracker, concurrencyLimit: concurrencyLimit,
                      defaults: defaults, donor: donor, readOnly: false, immutable: false, userStore: nil)
    }

    /// Opens an index another program built, read-only and immutable, to search and browse it:
    /// FRUS Explorer Light's server opens the Mac's exported index this way. The app never calls it.
    ///
    /// The connection is opened with `?mode=ro&immutable=1` (`FTS5Store.immutableURI(for:)`), so
    /// SQLite takes no lock, writes nothing beside the file and refuses every write with
    /// `SQLITE_READONLY`. A writing method that throws reports it as `IndexingError.sqliteError`;
    /// `indexAllVolumes()` reports each volume it could not write as a `.failed` progress event, and
    /// `checkIndexIntegrity()` lists the checks SQLite refused as problems. Nothing may write the file
    /// while it is open. The schema set-up, its migrations and the journal-mode
    /// switch are skipped, so the file is read as it stands: it must be an index of this build's
    /// generation, as the host checks before opening it. The `frus_exact_word` function that `=exact`
    /// queries call is registered as for any connection. The stamps are kept in memory.
    /// `volumesDirectory` is read by `unindexedDownloadedVolumeIds()`, and by the indexing methods,
    /// which find and parse a volume's file before its first write is refused.
    ///
    /// A host that keeps its users' notes, summaries and tags in a store of its own passes the store's
    /// file as `userStore`, and the connection attaches it read-only, as `attachedUserStoreSchema`: with
    /// `mode=ro` and never `immutable`, since the host writes to it while the index is served, so each
    /// statement reads the store as it was last committed. A search reads one user's rows of it when its
    /// filters say so (`SearchUserSource.attachedStore(userId:)`), and a write through the attachment is
    /// refused as a write to the index is.
    ///
    /// - Parameters:
    ///   - databaseURL: The index file, which must exist.
    ///   - fts5Store: A store over the same file, opened with `FTS5Store(readingDatabaseAt:)`.
    ///   - resources: The bundled data files, which subject filters read (`IndexingResources`).
    ///   - volumesDirectory: The folder of volume files, or `nil` for the index's own folder.
    ///   - userStore: The host's store of users' notes, summaries and tags, which must exist and hold the
    ///     tables `SearchUserSource.attachedStore(userId:)` names, or `nil` for none.
    public init(
        readingIndexAt databaseURL: URL,
        fts5Store: FTS5Store,
        resources: IndexingResources,
        volumesDirectory: URL? = nil,
        userStore: URL? = nil
    ) throws {
        try self.init(fts5Store: fts5Store, databaseURL: databaseURL,
                      volumesDirectory: volumesDirectory ?? databaseURL.deletingLastPathComponent(),
                      resources: resources, stateTracker: nil, concurrencyLimit: 1,
                      defaults: InMemoryIndexingStampStore(), donor: nil, readOnly: true, immutable: true,
                      userStore: userStore)
    }

    /// Opens an index read-only but not immutable, to search and browse it while its host writes it
    /// on another connection: FRUS Explorer Light's Standalone server opens the index its own
    /// indexing job writes this way, beside the job's read-write pipeline. The app never calls it.
    ///
    /// It is `init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)` but for one thing:
    /// the connection is opened with `?mode=ro` (`FTS5Store.readOnlyURI(for:)`), not immutable, so
    /// SQLite takes a reader's locks and reads the write-ahead log, and each statement reads the index
    /// as the writer last committed it. A volume another connection's `indexVolume(_:)` is storing
    /// appears as each of its transactions commits: its documents first, its other tables after them
    /// and its `volume_structures` row last, so `isStoreUnfinished(_:)` names it until its pass has
    /// finished (#1566). Every write is refused with `SQLITE_READONLY`, as on the immutable open; the
    /// schema set-up, its migrations and the journal-mode switch are skipped, so the file must be an
    /// index of this build's generation, and it keeps the journal mode its writer gave it. The stamps
    /// are kept in memory, `volumesDirectory` is read as on the immutable open, and `userStore`, when
    /// given, is attached read-only and never immutable, as it is there.
    ///
    /// - Parameters:
    ///   - databaseURL: The index file, which must exist.
    ///   - fts5Store: A store over the same file, opened with `FTS5Store(readingLiveDatabaseAt:)`.
    ///   - resources: The bundled data files, which subject filters read (`IndexingResources`).
    ///   - volumesDirectory: The folder of volume files, or `nil` for the index's own folder.
    ///   - userStore: The host's store of users' notes, summaries and tags, which must exist and hold the
    ///     tables `SearchUserSource.attachedStore(userId:)` names, or `nil` for none.
    public init(
        readingLiveIndexAt databaseURL: URL,
        fts5Store: FTS5Store,
        resources: IndexingResources,
        volumesDirectory: URL? = nil,
        userStore: URL? = nil
    ) throws {
        try self.init(fts5Store: fts5Store, databaseURL: databaseURL,
                      volumesDirectory: volumesDirectory ?? databaseURL.deletingLastPathComponent(),
                      resources: resources, stateTracker: nil, concurrencyLimit: 1,
                      defaults: InMemoryIndexingStampStore(), donor: nil, readOnly: true, immutable: false,
                      userStore: userStore)
    }

    /// The initialisers' shared body. Read-write, it opens or creates the file and sets up the schema;
    /// read-only, it opens the file immutable or not, as `immutable` says, changes nothing in it, and
    /// attaches `userStore`, if any. `immutable` is read only for a read-only open.
    private init(
        fts5Store: FTS5Store,
        databaseURL: URL,
        volumesDirectory: URL,
        resources: IndexingResources,
        stateTracker: IndexingStateTracker?,
        concurrencyLimit: Int,
        defaults: any IndexingStampStore,
        donor: (any IndexedDocumentDonor)?,
        readOnly: Bool,
        immutable: Bool,
        userStore: URL?
    ) throws {
        self.isReadOnly = readOnly
        self.fts5Store = fts5Store
        self.databaseURL = databaseURL
        self.volumesDirectory = volumesDirectory
        self.resources = resources
        self.stateTracker = stateTracker
        self.concurrencyLimit = concurrencyLimit
        self.defaults = defaults
        self.donor = donor

        let (stream, continuation) = AsyncStream.makeStream(of: IndexingProgress.self)
        _progress = stream
        progressContinuation = continuation

        let (updateStream, updateContinuation) = AsyncStream.makeStream(
            of: IndexingProgressUpdate.self,
            bufferingPolicy: .bufferingNewest(100)
        )
        _progressStream = updateStream
        progressUpdateContinuation = updateContinuation

        let (metaStream, metaContinuation) = AsyncStream.makeStream(
            of: VolumeMetadataDiscovered.self,
            bufferingPolicy: .bufferingNewest(10)
        )
        _metadataStream = metaStream
        metadataContinuation = metaContinuation

        var handle: OpaquePointer?
        let rc = readOnly
            ? sqlite3_open_v2(immutable ? FTS5Store.immutableURI(for: databaseURL) : FTS5Store.readOnlyURI(for: databaseURL),
                              &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_FULLMUTEX, nil)
            : sqlite3_open_v2(
                databaseURL.path,
                &handle,
                SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
                nil
            )
        guard rc == SQLITE_OK, let h = handle else {
            let msg = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            sqlite3_close(handle)
            throw IndexingError.databaseOpenFailed(message: msg)
        }
        if readOnly {
            // Only the pragmas that shape reading: the facets' temporary table is kept in memory,
            // as setupDatabase's `temp_store` keeps it for the app.
            for pragma in ["PRAGMA busy_timeout = 5000", "PRAGMA temp_store = MEMORY"]
            where sqlite3_exec(h, pragma, nil, nil, nil) != SQLITE_OK {
                let msg = String(cString: sqlite3_errmsg(h))
                sqlite3_close(h)
                throw IndexingError.databaseOpenFailed(message: msg)
            }
            if let userStore, let message = Self.attachUserStore(userStore, to: h) {
                sqlite3_close(h)
                throw IndexingError.databaseOpenFailed(message: message)
            }
        } else {
            try Self.setupDatabase(h)
        }
        Self.registerExactWordFunction(h)
        SearchStatementStop.install(on: h)
        auxDb = h

        // Pre-prepare the document_cache UPSERT once after schema setup so every
        // call to auxInsertDocumentCache reuses the compiled statement (#7).
        var cacheStmt: OpaquePointer?
        if !readOnly, sqlite3_prepare_v2(h, Self.documentCacheUpsertSQL, -1, &cacheStmt, nil) == SQLITE_OK {
            preparedCacheInsert = cacheStmt
        }

        // Register for iOS memory-pressure notifications so we can reduce batch size
        // before the OS terminates the process. The observer fires on the main thread;
        // we hop to the actor via an unstructured Task so isolation is maintained.
        // Named by its string, which is `UIApplication.didReceiveMemoryWarningNotification`'s raw
        // value (pinned by a test), because the kit does not import UIKit.
        #if canImport(UIKit)
        if !readOnly {
            NotificationCenter.default.addObserver(
                forName: Notification.Name("UIApplicationDidReceiveMemoryWarningNotification"),
                object: nil,
                queue: .main
            ) { [weak self] _ in
                guard let self else { return }
                Task { await self.reduceForMemoryPressure() }
            }
        }
        #endif

        if readOnly, immutable {
            logger.info("Initialised read-only. volumesDir=\(volumesDirectory.path, privacy: .public)")
        } else if readOnly {
            logger.info("Initialised read-only, not immutable. volumesDir=\(volumesDirectory.path, privacy: .public)")
        } else {
            logger.info("Initialised. volumesDir=\(volumesDirectory.path, privacy: .public)")
        }
    }

    deinit {
        progressContinuation.finish()
        progressUpdateContinuation.finish()
        metadataContinuation.finish()
        if let stmt = preparedCacheInsert { sqlite3_finalize(stmt) }
        if let db = auxDb { sqlite3_close_v2(db) }
    }

    /// Attaches the store at `url` to `handle` as `attachedUserStoreSchema`, read-only: its
    /// percent-encoded `file:` URL with `?mode=ro`, bound rather than spliced into the statement, so any
    /// path attaches. Not `immutable`: the host writes to the store while it is attached.
    ///
    /// - Returns: SQLite's message when the store could not be attached, or `nil`.
    private static func attachUserStore(_ url: URL, to handle: OpaquePointer) -> String? {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "ATTACH DATABASE ? AS \(attachedUserStoreSchema)", -1, &stmt, nil) == SQLITE_OK,
              let stmt else {
            return String(cString: sqlite3_errmsg(handle))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, "\(url.standardizedFileURL.absoluteString)?mode=ro", -1, SQLITE_TRANSIENT_IP)
        return sqlite3_step(stmt) == SQLITE_DONE ? nil : String(cString: sqlite3_errmsg(handle))
    }

    // MARK: - Public API

    /// Indexes a single downloaded volume by ID.
    ///
    /// Parses the volume XML, inserts FTS5 documents, populates all auxiliary tables,
    /// and runs `optimize()` once to merge FTS5 b-tree segments.
    ///
    /// A pass that throws once its first progress update has gone out sends `.failed` on
    /// `progressStream` before it rethrows (#1695), so a consumer showing the volume as under way
    /// can stop. The launch's pass over waiting volumes (`finishIndexing(of:)`) passes a failure
    /// over without a word, and before this the stream said nothing either.
    ///
    /// - Throws: `IndexingError.volumeNotFound` if the XML file is absent.
    public func indexVolume(_ volumeId: String) async throws {
        cachedClusterInputs = nil   // persons/mentions about to change — drop the rollup input cache
        let url = volumesDirectory.appendingPathComponent("\(volumeId).xml")
        guard FileManager.default.fileExists(atPath: url.path) else {
            logger.error("indexVolume: file not found for \(volumeId, privacy: .public)")
            throw IndexingError.volumeNotFound(volumeId: volumeId)
        }
        await stateTracker?.markStarted(volumeId: volumeId)
        emit(.indexing(volumeId: volumeId, current: 0, total: 1))
        volumeIndexingStartTime = Date()
        volumeDocumentsProcessed = 0

        logger.info("indexVolume: starting \(volumeId, privacy: .public)")
        let parseStart = Date()

        emitUpdate(IndexingProgressUpdate(
            volumeId: volumeId, stage: .reading,
            completedDocuments: 0, totalDocuments: 0, docsPerSecond: 0
        ))
        // From here a throw is reported on the stream (#1695): `finished` is set just before
        // `.complete`, and nothing after that throws.
        var finished = false
        var documentTotal = 0
        defer {
            if !finished {
                emitUpdate(IndexingProgressUpdate(
                    volumeId: volumeId, stage: .failed,
                    completedDocuments: volumeDocumentsProcessed, totalDocuments: documentTotal,
                    docsPerSecond: 0
                ))
            }
        }
        let data = try await parseAndExtract(volumeId: volumeId, url: url)
        documentTotal = data.documentCache.count
        let parseElapsed = Date().timeIntervalSince(parseStart)
        logger.info("indexVolume: \(volumeId, privacy: .public) parsed \(data.documentCache.count, privacy: .public) docs in \(String(format: "%.1f", parseElapsed), privacy: .public)s")

        // Emit a second .reading update now that the total document count is known.
        // This lets progress bars render a determinate state before storage begins.
        emitUpdate(IndexingProgressUpdate(
            volumeId: volumeId, stage: .reading,
            completedDocuments: 0, totalDocuments: data.documentCache.count, docsPerSecond: 0
        ))
        emitMetadata(buildMetadata(from: data))

        let storeStart = Date()
        try await storeIndexData(data, stopsBetweenBatches: stopsBetweenBatchesWhenCancelled)
        if let hook = volumeStoredTestHook { await hook(volumeId) }
        let storeElapsed = Date().timeIntervalSince(storeStart)
        logger.info("indexVolume: \(volumeId, privacy: .public) stored in \(String(format: "%.1f", storeElapsed), privacy: .public)s")

        // Bounded incremental merge after a single-volume index. A full optimize()
        // here is O(total index size) — on a near-complete corpus every additional
        // downloaded volume would trigger a multi-gigabyte segment merge. The FTS5
        // 'merge' command with a positive page quota performs a fixed amount of
        // b-tree consolidation and stops; automerge handles the rest over time.
        // Full optimize() still runs once at the end of indexAllVolumes.
        let optStart = Date()
        try incrementalMergeFTS()
        let optElapsed = Date().timeIntervalSince(optStart)
        logger.info("indexVolume: \(volumeId, privacy: .public) incremental merge in \(String(format: "%.1f", optElapsed), privacy: .public)s")

        if let donor {
            donor.donate(volumeId: data.volumeId, documents: data.documentCache.map { doc in
                DonatedDocument(volumeId: data.volumeId, documentId: doc.documentId,
                                header: doc.header, bodyText: doc.bodyText,
                                documentNumber: doc.documentNumber, isEditorialNote: doc.isEditorialNote)
            })
        }
        await stateTracker?.markCompleted(volumeId: volumeId)
        emit(.completed(volumeCount: 1, documentCount: data.documentCache.count))
        // #279 / W-4: re-assert this volume's classification overrides. The upsert just
        // restored the parsed TEI values (deliberately — upstream fixes must propagate for
        // every non-overridden document), so the user's corrections replay on top.
        try? applyClassificationOverrides(classificationOverrides, volumeId: volumeId)

        finished = true
        emitUpdate(IndexingProgressUpdate(
            volumeId: volumeId, stage: .complete,
            completedDocuments: data.documentCache.count,
            totalDocuments: data.documentCache.count,
            docsPerSecond: currentDocsPerSecond(forTotal: data.documentCache.count)
        ))
        let totalElapsed = Date().timeIntervalSince(volumeIndexingStartTime ?? Date())
        logger.info("indexVolume: \(volumeId, privacy: .public) complete — \(data.documentCache.count, privacy: .public) docs, total \(String(format: "%.1f", totalElapsed), privacy: .public)s")
        volumeIndexingStartTime = nil
        volumeDocumentsProcessed = 0
    }

    /// Indexes all downloaded volumes concurrently.
    ///
    /// Uses a sliding-window `TaskGroup` limited to `concurrencyLimit` concurrent
    /// XML parsers. Storage is serialised through the actor after each parse completes.
    ///
    /// Per-volume errors are caught and emitted as `.failed` progress events so that
    /// a single corrupt or unreadable XML file does not abort the entire batch. All
    /// remaining volumes continue to be indexed regardless of individual failures.
    ///
    /// `optimize()` is called exactly **once** after all volumes are stored, not after
    /// each volume. This is essential for performance: calling optimize after every
    /// volume is O(n²) on total index size and would take hours on the full corpus.
    public func indexAllVolumes() async throws {
        cachedClusterInputs = nil   // persons/mentions about to change — drop the rollup input cache
        let files = Self.findDownloadedVolumes(in: volumesDirectory)
        guard !files.isEmpty else {
            emit(.completed(volumeCount: 0, documentCount: 0))
            return
        }

        let total = files.count
        var completedVolumes = 0
        var failedVolumes = 0
        var totalDocuments = 0
        let batchStart = Date()

        logger.info("indexAllVolumes: starting \(total, privacy: .public) volumes (concurrency=\(self.effectiveConcurrencyLimit, privacy: .public))")
        emit(.indexing(volumeId: files[0].volumeId, current: 0, total: total))

        // Use a non-throwing task group so that a single volume failure does not
        // cancel the entire batch. Each task returns a (volumeId, Result) tuple so
        // that the volumeId is available even when parseAndExtract throws (the prior
        // approach tried to recover it from the error type, which was always "unknown"
        // because parseAndExtract never throws IndexingError.volumeNotFound).
        await withTaskGroup(of: (String, Result<VolumeIndexData, Error>).self) { group in
            var iterator = files.makeIterator()

            // Seed the initial window.
            // On iOS effectiveConcurrencyLimit == 1, keeping only one volume's parsed
            // data in memory at a time; on macOS the caller-supplied concurrencyLimit
            // is used for throughput.
            for _ in 0..<min(effectiveConcurrencyLimit, total) {
                if let file = iterator.next() {
                    await stateTracker?.markStarted(volumeId: file.volumeId)
                    group.addTask { [self] in
                        do {
                            let data = try await self.parseAndExtract(volumeId: file.volumeId, url: file.url)
                            return (file.volumeId, .success(data))
                        } catch {
                            return (file.volumeId, .failure(error))
                        }
                    }
                }
            }

            // Process results and slide the window forward.
            for await (taskVolumeId, result) in group {
                switch result {
                case .success(let data):
                    // Emit a .reading update now that the total document count is known.
                    // This lets progress bars render a determinate state before storage
                    // begins and matches the behaviour of indexVolume().
                    emitUpdate(IndexingProgressUpdate(
                        volumeId: data.volumeId, stage: .reading,
                        completedDocuments: 0, totalDocuments: data.documentCache.count,
                        docsPerSecond: 0
                    ))
                    // Emit metadata so AppState.lastDiscoveredMetadata is populated and
                    // the status-bar completion summary shows real counts after indexing.
                    emitMetadata(buildMetadata(from: data))
                    // Reset per-volume throughput tracking. Without this, currentDocsPerSecond()
                    // always returns 0 during bulk indexing (volumeIndexingStartTime was never
                    // set), which meant docsPerSecond was always 0 in every progress update and
                    // the ETA shown in the queue panel was permanently nil.
                    volumeIndexingStartTime = Date()
                    volumeDocumentsProcessed = 0

                    let storeStart = Date()
                    do {
                        // R-5 P3: a whole-index pass follows no file change — write the hashes, stamp nothing.
                        try await storeIndexData(data, revisions: .rebaseline)
                        // This volume's persons rows just changed; a consolidation that ran while
                        // the batch was suspended may have cached the table as it was. The drop at
                        // the start of the run cannot cover that: such a consolidation runs AFTER it,
                        // between two volumes (#1370 review; pinned by
                        // `indexAllVolumesDropsACacheBuiltMidBatch`).
                        cachedClusterInputs = nil
                        if let hook = volumeStoredTestHook { await hook(data.volumeId) }
                        let storeElapsed = Date().timeIntervalSince(storeStart)
                        volumeIndexingStartTime = nil
                        volumeDocumentsProcessed = 0
                        await stateTracker?.markCompleted(volumeId: data.volumeId)
                        completedVolumes += 1
                        totalDocuments += data.documentCache.count
                        // Snapshot mutable counters before use in emit/log to satisfy Swift 6
                        // strict-concurrency: OSLog interpolation creates an autoclosure that
                        // would otherwise capture the mutable vars across an actor hop.
                        let progressNow = completedVolumes + failedVolumes
                        emit(.indexing(volumeId: data.volumeId, current: progressNow, total: total))
                        logger.info("indexAllVolumes: [\(progressNow, privacy: .public)/\(total, privacy: .public)] stored \(data.volumeId, privacy: .public) — \(data.documentCache.count, privacy: .public) docs in \(String(format: "%.1f", storeElapsed), privacy: .public)s")
                        // Checkpoint the WAL after each volume to prevent it growing
                        // unboundedly during a large batch (e.g. 553-volume full corpus).
                        // PASSIVE mode: flushes WAL pages to the main DB file without
                        // blocking active readers. Keeps frus.db's WAL file bounded
                        // (~50 MB peak instead of potential 1+ GB), reducing both peak
                        // disk usage and the cost of the final checkpoint at batch end.
                        try? auxExec("PRAGMA wal_checkpoint(PASSIVE)")
                    } catch {
                        volumeIndexingStartTime = nil
                        volumeDocumentsProcessed = 0
                        failedVolumes += 1
                        let failMsg = error.localizedDescription
                        emit(.failed(volumeId: data.volumeId, error: failMsg))
                        logger.error("indexAllVolumes: storeIndexData failed for \(data.volumeId, privacy: .public) — \(failMsg, privacy: .public)")
                    }
                case .failure(let error):
                    failedVolumes += 1
                    emit(.failed(volumeId: taskVolumeId, error: error.localizedDescription))
                    logger.error("indexAllVolumes: parseAndExtract failed for \(taskVolumeId, privacy: .public) — \(error.localizedDescription, privacy: .public)")
                }

                if let file = iterator.next() {
                    await stateTracker?.markStarted(volumeId: file.volumeId)
                    group.addTask { [self] in
                        do {
                            let data = try await self.parseAndExtract(volumeId: file.volumeId, url: file.url)
                            return (file.volumeId, .success(data))
                        } catch {
                            return (file.volumeId, .failure(error))
                        }
                    }
                }
            }
        }

        // Run FTS5 optimize() ONCE for the whole batch. This merges all b-tree segments
        // written during the indexing run. With 553 volumes, this takes ~30–60s — but
        // calling it after each volume (the old behaviour) scaled to O(n²) overall and
        // was the root cause of 60+ minute indexing runs.
        //
        // IMPORTANT: emit `.optimizing` on progressStream BEFORE calling optimize() so the
        // UI can swap to a "Finalizing index…" indeterminate spinner instead of appearing
        // to stall on the last volume's final `.storingBatch` event for 30–60 s.
        emitUpdate(IndexingProgressUpdate(
            volumeId: "",
            stage: .optimizing,
            completedDocuments: totalDocuments,
            totalDocuments: totalDocuments,
            docsPerSecond: 0
        ))
        let optStart = Date()
        logger.info("indexAllVolumes: running optimize() after \(completedVolumes, privacy: .public) volumes")
        do {
            try await fts5Store.optimize()
            let optElapsed = Date().timeIntervalSince(optStart)
            logger.info("indexAllVolumes: optimize() complete in \(String(format: "%.1f", optElapsed), privacy: .public)s")
        } catch {
            logger.error("indexAllVolumes: optimize() failed — \(error.localizedDescription, privacy: .public)")
        }

        // Emit `.complete` on progressStream so AppState.connectIndexingProgress clears
        // currentIndexingProgress (and therefore indexingQueuePosition). Without this the
        // queue panel/banner remain pinned on the .optimizing state forever.
        emitUpdate(IndexingProgressUpdate(
            volumeId: "",
            stage: .complete,
            completedDocuments: totalDocuments,
            totalDocuments: totalDocuments,
            docsPerSecond: 0
        ))

        emit(.completed(volumeCount: completedVolumes, documentCount: totalDocuments))

        let totalElapsed = Date().timeIntervalSince(batchStart)
        logger.info("indexAllVolumes: complete — \(completedVolumes, privacy: .public) indexed, \(failedVolumes, privacy: .public) failed, \(totalDocuments, privacy: .public) docs, \(String(format: "%.0f", totalElapsed), privacy: .public)s elapsed")
    }

    /// Removes all index data for a volume from FTS5 and all auxiliary tables.
    ///
    /// Deleting the volume's `document_cache` rows fires the external-content sync
    /// triggers, which remove the matching rows from both `frus_documents` and
    /// `user_content` — scoped to exactly this volume's rowids. (The previous
    /// per-document FTS5 delete loop matched by `document_id` alone, which removed
    /// rows like `"d1"` from **every** indexed volume.)
    public func removeVolume(_ volumeId: String) async throws {
        cachedClusterInputs = nil   // persons/mentions about to change — drop the rollup input cache
        try auxDeleteVolume(volumeId)
        // A volume that borrowed from this one loses what it borrowed, so its people exist exactly
        // while the list they point into is indexed — what a fresh index of the library would hold.
        try resolveBorrowedPersonLists(touching: volumeId)
        await donor?.withdraw(volumeId: volumeId)

        logger.info("removeVolume: removed FTS5 and auxiliary rows for \(volumeId, privacy: .public)")
    }

    /// Removes all indexed data for every volume in a single bulk operation.
    ///
    /// Issues one `DELETE` statement per table rather than iterating manifest entries,
    /// making it suitable for the app-reset path where iterating 500+ entries would
    /// cause the UI to hang for tens of seconds.
    ///
    /// The FTS5 sync triggers are dropped for the duration: per-row trigger
    /// maintenance across ~80k rows would take minutes, whereas the FTS5
    /// `delete-all` command plus an untriggered table delete is near-instant. The
    /// triggers are recreated before returning (also on failure).
    public func removeAllVolumesFromIndex() async throws {
        for sql in FTS5Schema.frusDocuments.dropTriggerSQL() { try auxExec(sql) }
        for sql in FTS5Schema.userContent.dropTriggerSQL() { try auxExec(sql) }
        defer {
            // Always restore the sync triggers, even if a delete failed mid-way.
            for sql in FTS5Schema.frusDocuments.externalContentTriggerSQL() { try? auxExec(sql) }
            for sql in FTS5Schema.userContent.externalContentTriggerSQL() { try? auxExec(sql) }
        }

        try auxExec("INSERT INTO frus_documents(frus_documents) VALUES('delete-all')")
        try auxExec("INSERT INTO user_content(user_content) VALUES('delete-all')")
        // `document_subject_volumes` is in this list and it MUST be: it holds per-volume
        // done-markers, so wiping the rows without wiping the markers would leave every volume
        // recorded as populated against an empty table, and the Subjects facet would read zero
        // for the rest of the install (#308).
        for table in ["cross_references", "page_ranges", "document_dates",
                      "document_cache", "person_mentions", "persons", "person_list_sources", "terms",
                      "term_mentions", "division_start_pages", "page_break_holders",
                      "document_sources", "external_citations", "volume_sources",
                      "volume_structures", "document_subjects", "document_subject_refs",
                      "document_subject_volumes"] {
            let stmt = try auxPrepare("DELETE FROM \(table)")
            defer { sqlite3_finalize(stmt) }
            try auxStep(stmt)
        }
        logger.info("removeAllVolumesFromIndex: complete")
    }

    /// Performs a bounded amount of FTS5 segment merging on both tables.
    ///
    /// `INSERT INTO t(t, rank) VALUES('merge', N)` with a positive N merges b-tree
    /// segments until roughly N pages have been written, then stops — unlike
    /// `optimize`, whose cost grows with total index size. Called after each
    /// single-volume index so segment counts stay low without ever blocking an
    /// interactive download on a whole-corpus merge.
    private func incrementalMergeFTS() throws {
        try auxExec("INSERT INTO frus_documents(frus_documents, rank) VALUES('merge', 64)")
        try auxExec("INSERT INTO user_content(user_content, rank) VALUES('merge', 64)")
    }

    /// Rebuilds both FTS5 tables from the populated `document_cache` content table.
    ///
    /// This is the fast migration path after an FTS5 schema rebuild: the content
    /// table already holds every indexed volume's original text, so the FTS5
    /// `rebuild` command re-derives the inverted index without re-parsing any XML.
    /// On a full corpus this takes tens of seconds versus the better part of an
    /// hour for `indexAllVolumes()`. The resulting index is fully merged, so no
    /// separate `optimize()` pass is needed.
    ///
    /// A rebuild that throws sends `.failed` on `progressStream` before it rethrows (#1695), as
    /// `indexVolume(_:)` does.
    public func rebuildSearchIndexFromCache() async throws {
        emitUpdate(IndexingProgressUpdate(
            volumeId: "", stage: .optimizing,
            completedDocuments: 0, totalDocuments: 0, docsPerSecond: 0
        ))
        var finished = false
        defer {
            if !finished {
                emitUpdate(IndexingProgressUpdate(
                    volumeId: "", stage: .failed,
                    completedDocuments: 0, totalDocuments: 0, docsPerSecond: 0
                ))
            }
        }
        let start = Date()
        try auxExec("INSERT INTO frus_documents(frus_documents) VALUES('rebuild')")
        try auxExec("INSERT INTO user_content(user_content) VALUES('rebuild')")
        let elapsed = Date().timeIntervalSince(start)
        logger.info("rebuildSearchIndexFromCache: complete in \(String(format: "%.1f", elapsed), privacy: .public)s")
        finished = true
        emitUpdate(IndexingProgressUpdate(
            volumeId: "", stage: .complete,
            completedDocuments: 0, totalDocuments: 0, docsPerSecond: 0
        ))
    }

    /// How much of the index file is live data and how much is reclaimable free space.
    ///
    /// SQLite never returns pages to the filesystem on its own: deleted rows go on an internal
    /// freelist and are reused by later inserts, so the file never shrinks. `auto_vacuum` is off
    /// (the default), which is the right choice here — it would add a page-move cost to every
    /// delete — but it means the file size reported by the filesystem is not the size of the data.
    ///
    /// The gap is not small in practice. Reindexing deletes and reinserts every row for a volume,
    /// and nothing on that path compacts afterwards; a store that has been reindexed a few times
    /// can be more than half freelist. Measured on the author's 552-volume store, 2026-08-02:
    /// 6.29 GiB on disk, 2.75 GiB live, **3.53 GiB (56.2%) reclaimable**.
    ///
    /// - Returns: `nil` when the pragmas cannot be read; otherwise the three figures, where
    ///   `fileBytes == liveBytes + reclaimableBytes`.
    public func indexPageStatistics() throws -> IndexPageStatistics? {
        guard let pageSize = try? scalar("PRAGMA page_size"),
              let pageCount = try? scalar("PRAGMA page_count"),
              let freeCount = try? scalar("PRAGMA freelist_count"),
              pageSize > 0, pageCount > 0
        else { return nil }
        return IndexPageStatistics(
            fileBytes: pageCount * pageSize,
            reclaimableBytes: max(0, min(freeCount, pageCount)) * pageSize)
    }

    /// Runs `VACUUM` on the auxiliary SQLite database to reclaim pages freed by
    /// `removeVolume()` calls and shrink the `frus.db` file on disk.
    ///
    /// This is intentionally **not** called automatically after each `removeVolume()`.
    /// VACUUM requires a brief exclusive write lock and can take several seconds on a
    /// large database. Call it once after all desired removals are complete.
    ///
    /// The FTS5 store (`frus.db`) stores both the FTS5 tables and the auxiliary tables
    /// (cross_references, page_ranges, etc.) in the same file. A single VACUUM call
    /// on `auxDb` covers the entire file.
    ///
    /// ## Two things a caller must handle
    /// **Free space.** VACUUM writes a fully-packed copy of the database *before* replacing the
    /// original, so it transiently needs free space of roughly the live size — 2.75 GiB on a
    /// full-corpus store. Check before offering it; failing part-way is a worse experience than
    /// declining up front.
    ///
    /// **Open read-only connections.** VACUUM replaces the file underneath them, so the
    /// boot-once cross-reference / person-mention / page-range stores must be recreated
    /// afterwards (`AppState.refreshReadOnlyStores`) or they read empty for the rest of the
    /// session — the #275 trap. The bulk-removal path already does this; any new caller must too.
    ///
    /// Cost, measured on an FTS5 database of the same page size: **0.38 GiB of live data per
    /// second** on an M-series Mac, so about 7 s for a full-corpus store. Slower on device.
    public func vacuumIndex() async throws {
        let stmt = try auxPrepare("VACUUM")
        defer { sqlite3_finalize(stmt) }
        try auxStep(stmt)
        logger.info("vacuumIndex: complete")
    }

    /// Runs SQLite and FTS5 integrity diagnostics on `frus.db` (Session 154).
    ///
    /// Combines two checks:
    /// - `PRAGMA quick_check`, which scans the whole database file for
    ///   structural corruption (b-tree pages, schema, freelist).
    /// - `INSERT INTO <table>(<table>, rank) VALUES('integrity-check', 1)` on
    ///   both `frus_documents` and `user_content` — the `rank = 1` form of
    ///   FTS5's `integrity-check` command cross-checks each external-content
    ///   index against its `document_cache` content rows.
    ///
    /// - Returns: An empty array if no problems were found, or one descriptive
    ///   string per problem. The Storage settings pane shows an empty result as
    ///   "No problems found" and a non-empty result as an error list with a
    ///   suggestion to run "Delete Index & Rebuild".
    public func checkIndexIntegrity() async throws -> [String] {
        var problems: [String] = []

        let quickCheckStmt = try auxPrepare("PRAGMA quick_check")
        defer { sqlite3_finalize(quickCheckStmt) }
        while try auxStep(quickCheckStmt) {
            if let result = auxColumnString(quickCheckStmt, 0), result != "ok" {
                problems.append(result)
            }
        }

        for table in [FTS5Schema.frusDocuments.tableName, FTS5Schema.userContent.tableName] {
            do {
                try auxExec("INSERT INTO \(table)(\(table), rank) VALUES('integrity-check', 1)")
            } catch let IndexingError.sqliteError(_, message) {
                problems.append("\(table): \(message)")
            }
        }

        logger.info("checkIndexIntegrity: \(problems.count, privacy: .public) problem(s) found")
        return problems
    }

    /// Updates the summary text for a document in `document_cache`.
    ///
    /// The `user_content` FTS5 sync trigger re-indexes the row's user text in the
    /// same statement; the corpus index is untouched. Use this overload when the
    /// `GeneratedSummary` SwiftData model cannot safely cross actor boundaries
    /// (e.g. boot-time sync from a background `ModelContext`).
    func updateSummaryText(volumeId: String, documentId: String, responseText: String) async throws {
        try updateCacheColumns(
            volumeId: volumeId, documentId: documentId, label: "updateSummaryText",
            assignments: [("summary_text", responseText)]
        )
    }

    /// Clears the one-per-document `summary_text` column (R-5 P3b-1, design Q-8 g).
    ///
    /// The push loops used to write every summary, drafts included; the selection that now skips
    /// a document whose only summaries are drafts would otherwise leave the draft's words in the
    /// search column forever. `updateCacheColumns` binds `nil` as SQL NULL and is value-guarded,
    /// so a column already NULL costs a zero-row UPDATE.
    func clearSummaryText(volumeId: String, documentId: String) async throws {
        try updateCacheColumns(
            volumeId: volumeId, documentId: documentId, label: "clearSummaryText",
            assignments: [("summary_text", nil)]
        )
    }

    /// Updates a document's note text and **nothing else**.
    ///
    /// The `user_content` FTS5 sync trigger re-indexes the note text. This is the only
    /// `updateNoteText`. Until lane HYG (2026-10-01) there was a second overload taking
    /// `userTagIds:`, which set `user_tag_ids` to whatever it was passed, so passing `nil`
    /// *erased* the document's tags — and `user_tag_ids` is per **document**, not per note, so a
    /// note that carried no tags of its own wiped tags contributed by another note on the same
    /// document (#1275's defect). No app code had called it since #1280; it was deleted rather
    /// than left for the next caller to pick by mistake. ``updateUserTagIds`` writes that column.
    func updateNoteText(
        volumeId: String,
        documentId: String,
        bodyText: String
    ) async throws {
        try updateCacheColumns(
            volumeId: volumeId, documentId: documentId, label: "updateNoteText(textOnly)",
            assignments: [("note_text", bodyText)]
        )
    }

    /// Updates user-tag assignments for a document without touching the note or
    /// summary text.
    ///
    /// `user_tag_ids` is `UNINDEXED` in both FTS5 tables, so this is a plain row
    /// update with no index maintenance at all. Pass `nil` to remove all tags.
    ///
    /// - Parameters:
    ///   - volumeId:   Volume identifier (e.g. `"frus1969-76v10"`).
    ///   - documentId: Document identifier within the volume.
    ///   - userTagIds: Space-separated UUID strings, or `nil` to clear all tags.
    public func updateUserTagIds(
        volumeId: String,
        documentId: String,
        userTagIds: String?
    ) async throws {
        try updateCacheColumns(
            volumeId: volumeId, documentId: documentId, label: "updateUserTagIds",
            assignments: [("user_tag_ids", userTagIds)]
        )
    }

    /// Replaces the whole `user_tags` name mirror in one transaction.
    ///
    /// Wholesale replacement rather than upsert, deliberately: a rename must not leave the old name
    /// behind, and a deleted tag must not keep resolving. `UserTag` is the authority; this table is
    /// a read-only projection for anything querying the index directly — see the guide's §4.6.
    ///
    /// Pass every tag, including ones assigned to no document: the first useful question an outside
    /// reader asks of this table is "what vocabulary does this researcher use", which unused tags
    /// answer. Passing an empty array is therefore meaningful — it clears the mirror, which is what
    /// `ResetService` wants on Erase Everything.
    ///
    /// - Parameter tags: `(id, name)` pairs; `id` is `UUID.uuidString`, matching how both producers
    ///   write into `document_cache.user_tag_ids` so the two join without normalisation.
    public func replaceUserTagNames(_ tags: [(id: String, name: String)]) async throws {
        try auxExec("BEGIN IMMEDIATE")
        do {
            try auxExec("DELETE FROM user_tags")
            if !tags.isEmpty {
                let stmt = try auxPrepare("INSERT INTO user_tags (tag_id, name) VALUES (?, ?)")
                defer { sqlite3_finalize(stmt) }
                for tag in tags {
                    sqlite3_reset(stmt)
                    sqlite3_clear_bindings(stmt)
                    sqlite3_bind_text(stmt, 1, tag.id, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(stmt, 2, tag.name, -1, SQLITE_TRANSIENT_IP)
                    try auxStep(stmt)
                }
            }
            try auxExec("COMMIT")
        } catch {
            try? auxExec("ROLLBACK")
            throw error
        }
    }

    /// Returns the current user-tag IDs stored for a document as an array of UUID strings.
    ///
    /// Reads `document_cache`. Returns an empty array if the document is not indexed
    /// or has no tag associations. The returned strings are `UUID.uuidString` values.
    ///
    /// Marked `async` so callers outside the actor (e.g. SwiftUI `.task` closures)
    /// can use `await` to hop onto the actor's executor without a warning.
    ///
    /// From an attached store (S17a), the user's assignments of the document, as a search row reads
    /// them (`rowTagsColumn(_:)`): each tag once, in uppercase and sorted, and none for a document the
    /// index does not hold.
    ///
    /// - Parameters:
    ///   - volumeId:   Volume identifier.
    ///   - documentId: Document identifier within the volume.
    ///   - userSource: Where the tags are read: the index's column, as the app reads them, or one
    ///     user's assignments in an attached store.
    public func currentUserTagIds(
        volumeId: String, documentId: String, userSource: SearchUserSource = .index
    ) async throws -> [String] {
        guard case .attachedStore = userSource else {
            guard let cached = try fetchCache(volumeId: volumeId, documentId: documentId),
                  let raw = cached.userTagIds, !raw.isEmpty else { return [] }
            return raw.split(separator: " ").map(String.init)
        }
        let rowTags = Self.rowTagsColumn(userSource)
        let stmt = try auxPrepare("SELECT \(rowTags.sql) FROM document_cache dc WHERE dc.volume_id = ? AND dc.document_id = ?")
        defer { sqlite3_finalize(stmt) }
        for (index, value) in (rowTags.binds + [volumeId, documentId]).enumerated() {
            sqlite3_bind_text(stmt, Int32(index + 1), value, -1, SQLITE_TRANSIENT_IP)
        }
        guard try auxStep(stmt), let raw = auxColumnString(stmt, 0), !raw.isEmpty else { return [] }
        return raw.split(separator: " ").map(String.init)
    }

    /// Clears a document's note text (#1280) — the twin of ``clearSummaryText(volumeId:documentId:)``.
    ///
    /// Needed because `note_text` holds ONE text per document while a document may have many notes:
    /// a writer that only ever pushes the notes that exist can never empty the column for a document
    /// whose last note was deleted, and nothing else clears it. Until this existed, deleting a note
    /// left its words searchable indefinitely.
    func clearNoteText(volumeId: String, documentId: String) async throws {
        try updateCacheColumns(
            volumeId: volumeId, documentId: documentId, label: "clearNoteText",
            assignments: [("note_text", nil)]
        )
    }

    /// Every document whose `note_text` is not NULL.
    ///
    /// The reconciliation half of #1280. A replay can write the text of every note that EXISTS, but
    /// it visits only documents that still have one — so a column left behind by a note deleted
    /// before this shipped, or deleted on another device, is invisible to it. This is the set to
    /// subtract the live notes from; `ResearchNote.noteTextPlan(for:carrying:inVolume:)` does the
    /// subtracting, and refuses the readings of an empty note set that would clear the lot.
    ///
    /// **NOT NULL rather than "holds words", deliberately.** A pre-#1280 writer pushed a note's
    /// `bodyText` straight through, so a reader who emptied a note's body left `''` in the column —
    /// non-NULL, indexing nothing, and counted by `COUNT(note_text)` as an annotated document.
    /// Reporting those rows is what lets one sweep normalise them to NULL; they then drop out of
    /// this set and stay out, because `updateCacheColumns` skips a row already at the value asked
    /// for. Filtering them out here instead would freeze them for the life of the install.
    ///
    /// Reads the cache table rather than the FTS5 index: `document_cache` is the authority the
    /// triggers mirror, and it is where the column lives.
    ///
    /// - Returns: The keyed documents, sorted, so a caller's subsequent writes are deterministic.
    ///
    /// nonisolated: reads `auxDb` directly, as `isVolumeIndexed` does — a read-only query.
    public nonisolated func documentsWithNoteText() throws -> [(volumeId: String, documentId: String)] {
        // `idx_document_cache_note_text` is PARTIAL on exactly this predicate, so the planner walks
        // an index holding one entry per ANNOTATED document rather than a table whose rows average
        // 5.7 KB — the trap `allDocumentRowidKeys` records at `idx_document_cache_facet`. Pinned by
        // `EXPLAIN QUERY PLAN` in `NoteTextPerDocumentTests`, against what SQLite actually says for
        // a partial index: `SCAN … USING INDEX`, not `USING COVERING INDEX`.
        let sql = """
            SELECT volume_id, document_id FROM document_cache
            WHERE note_text IS NOT NULL
            ORDER BY volume_id, document_id
            """
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let handle = stmt else {
            let message = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: message)
        }
        defer { sqlite3_finalize(handle) }
        var rows: [(volumeId: String, documentId: String)] = []
        while sqlite3_step(handle) == SQLITE_ROW {
            guard let volume = sqlite3_column_text(handle, 0),
                  let document = sqlite3_column_text(handle, 1) else { continue }
            rows.append((volumeId: String(cString: volume), documentId: String(cString: document)))
        }
        return rows
    }

    /// Every document whose `user_tag_ids` is not NULL, with the column as it is stored (#1591).
    ///
    /// The tag column's twin of ``documentsWithNoteText()``. A replay can write the tags of every
    /// document that still HAS a tag assignment, but it visits only those, so a row left behind
    /// when a document's last tag went away (removed on another device, or deleted with its tag in
    /// Settings) is invisible to it. This is the set to subtract the live assignments from;
    /// `DocumentTagAssignment.tagColumnPlan(for:carrying:sweepingStaleRows:)` does the subtracting.
    ///
    /// The stored string comes back too, so the plan can leave alone a row that already names the
    /// document's tags in another order: the column's writers do not agree on one.
    ///
    /// NOT NULL rather than "holds an id", as the note read is and for its reason: a row holding
    /// `''` is reported, cleared to NULL by one sweep, and then stays out of this set.
    ///
    /// - Returns: The keyed documents, sorted.
    ///
    /// nonisolated: reads `auxDb` directly, as `documentsWithNoteText()` does — a read-only query.
    nonisolated func documentsWithUserTagIds() throws
        -> [(volumeId: String, documentId: String, userTagIds: String)] {
        // `idx_document_cache_user_tag_ids` is PARTIAL on exactly this predicate; the row is then
        // read for the column, once per TAGGED document. Pinned by `EXPLAIN QUERY PLAN` in
        // `TagColumnReconcileTests`.
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, Self.documentsWithUserTagIdsSQL, -1, &stmt, nil)
        guard rc == SQLITE_OK, let handle = stmt else {
            let message = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: message)
        }
        defer { sqlite3_finalize(handle) }
        var rows: [(volumeId: String, documentId: String, userTagIds: String)] = []
        while sqlite3_step(handle) == SQLITE_ROW {
            guard let volume = sqlite3_column_text(handle, 0),
                  let document = sqlite3_column_text(handle, 1) else { continue }
            let stored = sqlite3_column_text(handle, 2).map { String(cString: $0) } ?? ""
            rows.append((volumeId: String(cString: volume), documentId: String(cString: document),
                         userTagIds: stored))
        }
        return rows
    }

    /// ``documentsWithUserTagIds()``'s query, named so a test can ask SQLite for its plan.
    nonisolated static let documentsWithUserTagIdsSQL = """
        SELECT volume_id, document_id, user_tag_ids FROM document_cache
        WHERE user_tag_ids IS NOT NULL
        ORDER BY volume_id, document_id
        """

    // MARK: - Indexed documents, for a donor

    /// One page of `document_cache`, in rowid order after `afterRowId`, as donated documents: what
    /// the app's Spotlight rebuild (`IndexingPipeline+App.swift`) re-donates without re-parsing any
    /// volume. The statement is fully stepped and finalized before this returns, so a caller may
    /// suspend between pages: the actor is reentrant, and a statement held across an `await` could
    /// observe (or block) another call mutating the database. Keyset pagination keeps each read
    /// O(`limit`) whatever the corpus size.
    ///
    /// - Returns: The page, and the rowid to pass as `afterRowId` for the next one; an empty page
    ///   when there is no more.
    func donatedDocuments(afterRowId: Int64, limit: Int) throws -> (documents: [DonatedDocument], lastRowId: Int64) {
        let sql = """
            SELECT rowid, volume_id, document_id, header, body_text,
                   document_number, is_editorial_note
            FROM document_cache WHERE rowid > ? ORDER BY rowid LIMIT ?
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, afterRowId)
        sqlite3_bind_int64(stmt, 2, Int64(limit))
        var documents: [DonatedDocument] = []
        var lastRowId = afterRowId
        while try auxStep(stmt) {
            lastRowId = sqlite3_column_int64(stmt, 0)
            documents.append(DonatedDocument(
                volumeId: auxColumnString(stmt, 1) ?? "",
                documentId: auxColumnString(stmt, 2) ?? "",
                header: auxColumnString(stmt, 3) ?? "",
                bodyText: auxColumnString(stmt, 4) ?? "",
                documentNumber: auxColumnString(stmt, 5),
                isEditorialNote: sqlite3_column_int(stmt, 6) != 0
            ))
        }
        return (documents, lastRowId)
    }

    // MARK: - Browser Query (used by BrowserViewModel)

    /// Whether this index's `document_cache` has `document_order` (#1978, index version 76), read
    /// once: one a read-write open of a build at 76 or later wrote or migrated does; one from
    /// before 76 opened read-only does not (`init(readingIndexAt:fts5Store:resources:volumesDirectory:)`,
    /// which runs no migration), and its volumes list in rowid order, as they always did.
    private var documentOrderColumn: Bool?

    /// Whether this index's `document_cache` has `dateline_apparent_typo` (#2071, index version 78), read once,
    /// as ``documentOrderColumn`` is: an index from before 78 opened read-only has none, and reads every dateline
    /// as unmarked rather than failing Source Explorer's read (``sourceExplorerFacts(volumeId:documentId:)``).
    private var datelineApparentTypoColumn: Bool?

    /// The expression ``sourceExplorerFacts(volumeId:documentId:)`` reads the dateline's typo mark by:
    /// the column, or `0` on an index without it (``datelineApparentTypoColumn``).
    private var datelineApparentTypoExpression: String {
        if datelineApparentTypoColumn == nil {
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            var found = false
            if sqlite3_prepare_v2(auxDb, "PRAGMA table_info(document_cache)", -1, &stmt, nil) == SQLITE_OK {
                while sqlite3_step(stmt) == SQLITE_ROW {
                    if let name = sqlite3_column_text(stmt, 1), String(cString: name) == "dateline_apparent_typo" {
                        found = true
                        break
                    }
                }
            }
            datelineApparentTypoColumn = found
        }
        return datelineApparentTypoColumn == true ? "dc.dateline_apparent_typo" : "0"
    }

    /// The `ORDER BY` a volume's `document_cache` rows are read in: `document_order, rowid`, or
    /// `rowid` on an index with no `document_order` (``documentOrderColumn``).
    private var volumeOrder: String {
        if documentOrderColumn == nil {
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            var found = false
            if sqlite3_prepare_v2(auxDb, "PRAGMA table_info(document_cache)", -1, &stmt, nil) == SQLITE_OK {
                while sqlite3_step(stmt) == SQLITE_ROW {
                    if let name = sqlite3_column_text(stmt, 1), String(cString: name) == "document_order" {
                        found = true
                        break
                    }
                }
            }
            documentOrderColumn = found
        }
        return documentOrderColumn == true ? "document_order, rowid" : "rowid"
    }

    /// Returns all documents for a volume in its file's order.
    ///
    /// Reads `document_cache` which is populated by `indexVolume`. Returns an empty
    /// array if the volume has not been indexed.
    ///
    /// **The order is `document_order`, then rowid (#1978, index version 76).** It was rowid alone,
    /// documented as insertion order. But the store pass's upsert keeps a row's rowid, which the
    /// FTS5 tables key on, so rowid order is the order the rows were first written: a document a
    /// later index version began to hold, or a corrected file added, listed last. In the owner's
    /// Mac library, upgraded in place, 361 of the 553 volumes listed in another order than a fresh
    /// index of the same files, `frus1969-76ve09p1`'s Notes on U.S. Covert Actions last where the
    /// file has them third. Every pass writes `document_order`, so the volumes list in their files'
    /// order from the version's re-index on; before it the column is `NULL` and rowid decides.
    ///
    /// - Parameter volumeId: The volume to query.
    /// - Returns: `DocumentBrowserEntry` values in the volume's order.
    public func documents(forVolume volumeId: String) throws -> [DocumentBrowserEntry] {
        let sql = """
            SELECT document_id, document_number, header, dateline, source_note, is_editorial_note
            FROM document_cache WHERE volume_id = ?
            ORDER BY \(volumeOrder)
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)

        var entries: [DocumentBrowserEntry] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            entries.append(DocumentBrowserEntry(
                documentId:     auxColumnString(stmt, 0) ?? "",
                volumeId:       volumeId,
                documentNumber: auxColumnString(stmt, 1),
                header:         auxColumnString(stmt, 2) ?? "",
                dateline:       auxColumnString(stmt, 3),
                sourceNote:     auxColumnString(stmt, 4),
                isEditorialNote: sqlite3_column_int(stmt, 5) != 0
            ))
        }
        return entries
    }

    /// The divisions of a volume that begin on `page`, outermost first: the `xml:id` of each
    /// division with one that is neither a document nor an editorial note, whose start pages are
    /// `page_ranges` rows (F7, decision 178, index version 76).
    ///
    /// The answer a page link needs when no document holds its page: `frus1961-63v06`'s Contents
    /// links its Preface as `#pg_III` and its Index as `#pg_315`, the break before each division,
    /// which no row of `page_ranges` holds, so the link opened nothing. Empty for a page no
    /// division begins on, and for every volume indexed before version 76 until its re-index.
    ///
    /// The reader's tap asks `PageRangeStore.divisions(startingOn:inVolume:)` (L39), which runs the
    /// same query for a numbered page (``PageSpanResolver/divisionsStartingOnPageSQL``) on its own
    /// read-only connection, so a tap never waits on this actor while it indexes.
    ///
    /// - Parameters:
    ///   - page: The page, as `PageNumber.parse(_:xmlId:)` reads a break's `@n`.
    ///   - volumeId: The volume.
    /// - Returns: The divisions' ids, in the order they open in the volume.
    public func divisions(startingOn page: PageNumber, inVolume volumeId: String) throws -> [String] {
        let key = Self.pageRangeRow(volumeId: volumeId, documentId: "", pageNumber: page)
        let byNumber = key.pageNumberInt != nil
        let stmt = try auxPrepare(byNumber ? PageSpanResolver.divisionsStartingOnPageSQL : """
            SELECT division_id FROM division_start_pages
             WHERE volume_id = ? AND page_number_type = ? AND page_number_raw = ?
             ORDER BY division_order
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, key.pageNumberType, -1, SQLITE_TRANSIENT_IP)
        if let number = key.pageNumberInt {
            sqlite3_bind_int64(stmt, 3, Int64(number))
        } else {
            sqlite3_bind_text(stmt, 3, key.pageNumberRaw, -1, SQLITE_TRANSIENT_IP)
        }
        var ids: [String] = []
        while try auxStep(stmt) {
            if let id = auxColumnString(stmt, 0) { ids.append(id) }
        }
        return ids
    }

    /// The divisions of a volume that print `page` where no document does: the `xml:id` of the
    /// innermost division with one around each break the volume prints with that number outside
    /// every document and editorial note, on a page no `page_ranges` row names, in the order the
    /// volume prints them (#2075, index version 77).
    ///
    /// The answer a page link needs when no document holds its page and no division begins on it:
    /// `frus1951v04p1`'s Contents links the Index of part 2 as `#pg_1875`, the Index's second page,
    /// whose heading is on [1874]. Empty for a page no such break prints, for a page with no number,
    /// and for every volume indexed before version 77 until its re-index.
    ///
    /// The reader's tap asks `PageRangeStore.divisions(printing:inVolume:)`, which runs the same query
    /// (``PageSpanResolver/divisionsPrintingPageSQL``) on its own read-only connection.
    ///
    /// - Parameters:
    ///   - page: The page, as `PageNumber.parse(_:xmlId:)` reads a break's `@n`.
    ///   - volumeId: The volume.
    /// - Returns: The divisions' ids, one for each break, in the order the volume prints the breaks.
    public func divisions(printing page: PageNumber, inVolume volumeId: String) throws -> [String] {
        let key = Self.pageRangeRow(volumeId: volumeId, documentId: "", pageNumber: page)
        guard let number = key.pageNumberInt else { return [] }
        let stmt = try auxPrepare(PageSpanResolver.divisionsPrintingPageSQL)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, key.pageNumberType, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_int64(stmt, 3, Int64(number))
        var ids: [String] = []
        while try auxStep(stmt) {
            if let id = auxColumnString(stmt, 0) { ids.append(id) }
        }
        return ids
    }

    /// What holds the page break whose `xml:id` is `pageId` in a volume, or `nil` when the index
    /// records none (#2075, index version 77): the document a plate's break is printed in
    /// (`frus1943CairoTehran`'s `pg-seq-299-chart-1`, in d225), or the innermost division with an
    /// `xml:id` around a break no document holds. A break a document holds by its number is a
    /// `page_ranges` row, named by its number and not recorded here.
    ///
    /// The reader's tap asks `PageRangeStore.holder(ofPageBreak:inVolume:)`, which runs the same query
    /// (``PageSpanResolver/pageBreakHolderSQL``).
    public func holder(ofPageBreak pageId: String, inVolume volumeId: String) throws -> String? {
        let stmt = try auxPrepare(PageSpanResolver.pageBreakHolderSQL)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, pageId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt) else { return nil }
        return auxColumnString(stmt, 0)
    }

    /// Returns the document carrying the given canonical printed number in a volume, or
    /// `nil` when the volume is not indexed or has no such document.
    ///
    /// This is a **deterministic** `document_cache` lookup by `document_number` — the
    /// resolution path citation matching requires. A full-text keyword search for a bare
    /// number is NOT a substitute: BM25 ranks every document whose body merely mentions
    /// the digits (dates, telegram numbers, page references) and the result cap starves
    /// out the actual document row in any realistically-sized volume.
    ///
    /// Where two documents carry the same number, the first in the volume's order answers
    /// (`document_order`, then rowid, as ``documents(forVolume:)`` lists them; #1978).
    ///
    /// The number is matched as written first and then ignoring case (#1977), as
    /// ``document(forDocumentId:inVolume:)`` matches an id: a citation may print `1190B` for
    /// `frus1898`'s `1190b`, or `550a` for `frus1955-57v03mSupp`'s `550A`, and SQLite's `=` is
    /// case-sensitive. Measured over the index at version 76, no volume prints two numbers that
    /// differ only in case, so the fallback cannot pick the wrong one.
    ///
    /// - Parameters:
    ///   - documentNumber: The canonical printed number as stored (e.g. `"15"`, `"1190b"`, `"GT–6"`).
    ///   - volumeId: The volume to query.
    /// - Returns: The matching entry, or `nil`.
    public func document(
        forDocumentNumber documentNumber: String,
        inVolume volumeId: String
    ) throws -> DocumentBrowserEntry? {
        let sql = """
            SELECT document_id, document_number, header, dateline, source_note, is_editorial_note
            FROM document_cache WHERE volume_id = ? AND document_number = ? COLLATE NOCASE
            ORDER BY document_number = ? DESC, \(volumeOrder)
            LIMIT 1
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentNumber, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 3, documentNumber, -1, SQLITE_TRANSIENT_IP)

        // auxStep (not a raw sqlite3_step) so a step-level error (I/O, corruption)
        // throws instead of masquerading as "no such document" — a silent false
        // negative here is exactly the user-visible symptom this lookup exists to fix.
        guard try auxStep(stmt) else { return nil }
        return DocumentBrowserEntry(
            documentId:     auxColumnString(stmt, 0) ?? "",
            volumeId:       volumeId,
            documentNumber: auxColumnString(stmt, 1),
            header:         auxColumnString(stmt, 2) ?? "",
            dateline:       auxColumnString(stmt, 3),
            sourceNote:     auxColumnString(stmt, 4),
            isEditorialNote: sqlite3_column_int(stmt, 5) != 0
        )
    }

    /// Returns the indexed document with the given TEI id in a volume, or `nil` when the volume
    /// is not indexed or has no document with that id.
    ///
    /// The lookup a history.state.gov link needs (#1474): the link's path names the document by
    /// id, and an id such as `d373a` has no number `document(forDocumentNumber:inVolume:)` could
    /// find it by. Same deterministic `document_cache` read, keyed on the id instead.
    ///
    /// The id is matched as written first and then ignoring case (#1474 review round 1): a
    /// retyped link may lower-case `frus1955-57v03mSupp`'s `d550A`, and SQLite's `=` is
    /// case-sensitive. No volume in the corpus has two div ids that differ only in case, so the
    /// fallback cannot pick the wrong one.
    ///
    /// - Parameters:
    ///   - documentId: The document's `xml:id`, e.g. `"d84"`.
    ///   - volumeId: The volume to query.
    /// - Returns: The matching entry, or `nil`.
    public func document(
        forDocumentId documentId: String,
        inVolume volumeId: String
    ) throws -> DocumentBrowserEntry? {
        let sql = """
            SELECT document_id, document_number, header, dateline, source_note, is_editorial_note
            FROM document_cache WHERE volume_id = ? AND document_id = ? COLLATE NOCASE
            ORDER BY document_id = ? DESC
            LIMIT 1
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 3, documentId, -1, SQLITE_TRANSIENT_IP)

        // auxStep, as in the by-number lookup: an I/O error must not read as "no such document".
        guard try auxStep(stmt) else { return nil }
        return DocumentBrowserEntry(
            documentId:     auxColumnString(stmt, 0) ?? "",
            volumeId:       volumeId,
            documentNumber: auxColumnString(stmt, 1),
            header:         auxColumnString(stmt, 2) ?? "",
            dateline:       auxColumnString(stmt, 3),
            sourceNote:     auxColumnString(stmt, 4),
            isEditorialNote: sqlite3_column_int(stmt, 5) != 0
        )
    }

    /// Returns the complete, in-order reading sequence for a volume: every front- and
    /// back-matter section plus every numbered document, in source order.
    ///
    /// `documents(forVolume:)` reads only `document_cache`, which deliberately omits the
    /// structured / navigation sections kept out of the search index — Persons, Sources,
    /// Table of Contents, and Index. Prev/Next navigation built on that list therefore
    /// skips exactly those sections. This method instead walks the persisted
    /// `VolumeStructure`, enriching body documents with their cached metadata and
    /// synthesising entries for sections absent from `document_cache` so they open as
    /// quasi-documents by `xml:id`.
    ///
    /// Falls back to `documents(forVolume:)` order when no structure is cached. Body
    /// documents the structure walk doesn't reach are appended so the sequence never
    /// loses a document relative to `document_cache`.
    ///
    /// - Parameter volumeId: The volume to build the sequence for.
    /// - Returns: Reading-ordered `DocumentBrowserEntry` values spanning front matter,
    ///   body, and back matter.
    public func readingSequence(forVolume volumeId: String) throws -> [DocumentBrowserEntry] {
        let cached = try documents(forVolume: volumeId)
        guard let structure = try cachedVolumeStructure(forVolumeId: volumeId),
              !structure.isEmpty else {
            return cached
        }
        return Self.mergeReadingSequence(structure: structure, cached: cached, volumeId: volumeId)
    }

    /// Merges a `VolumeStructure` with the volume's `document_cache` rows into a single
    /// reading-ordered list. Pure (no I/O) so it is unit-testable without a database.
    ///
    /// Walks `structure.sections` depth-first in source order. Container sections
    /// (compilations, chapters, the `<front>`/`<back>` wrappers) contribute the row the index
    /// holds for their own text, when it holds one (#1510, #1536), then their direct documents
    /// and then their subsections; leaf sections contribute themselves. Each id is enriched
    /// from `cached` when present, otherwise synthesised from the section's title. Sections
    /// without an explicit `xml:id` are skipped — they can't be reopened by id. Any cached
    /// document the walk doesn't reach is appended last so the result never loses a document
    /// relative to `cached`.
    ///
    /// A container's own row was not reached by the walk until index version 68, so the safety
    /// net put it after everything the walk had reached, at the end of the volume.
    nonisolated static func mergeReadingSequence(
        structure: VolumeStructure,
        cached: [DocumentBrowserEntry],
        volumeId: String
    ) -> [DocumentBrowserEntry] {
        let byId = Dictionary(cached.map { ($0.documentId, $0) }) { first, _ in first }
        var result: [DocumentBrowserEntry] = []
        var seen = Set<String>()

        func append(id: String, fallbackTitle: String) {
            guard !id.isEmpty, !seen.contains(id) else { return }
            seen.insert(id)
            result.append(byId[id] ?? DocumentBrowserEntry(
                documentId: id, volumeId: volumeId, header: fallbackTitle))
        }

        func walk(_ sections: [VolumeSection]) {
            for section in sections {
                if !section.documentIds.isEmpty || !section.subsections.isEmpty {
                    // Container: its own text first, when the index holds a row for it — never
                    // synthesised, since a container that prints nothing of its own has no page
                    // to open — then its direct documents, then its nested subsections.
                    if let own = section.ownTextRowId, byId[own] != nil {
                        append(id: own, fallbackTitle: section.title)
                    }
                    // A section whose first subsection opens before its first document reads its
                    // subsections first (index version 70): `frus1945-50Intel`'s chapters open
                    // with an editorial-note introduction, which Browse lists above the documents.
                    if section.leadsWithSubsections {
                        walk(section.subsections)
                        for docId in section.documentIds { append(id: docId, fallbackTitle: "") }
                    } else {
                        for docId in section.documentIds { append(id: docId, fallbackTitle: "") }
                        walk(section.subsections)
                    }
                } else if section.hasExplicitSectionId {
                    // Leaf section: prose front/back matter, or a structured / navigation
                    // section (Persons, Sources, TOC, Index) opened as a quasi-document.
                    append(id: section.sectionId, fallbackTitle: section.title)
                }
            }
        }
        walk(structure.sections)

        // Safety net: include any cached document the walk didn't reach so Prev/Next
        // never loses a body document even if the persisted structure is incomplete.
        for entry in cached where !seen.contains(entry.documentId) {
            seen.insert(entry.documentId)
            result.append(entry)
        }
        return result
    }

    /// Returns `true` if `document_cache` has at least one row for the given volume.
    ///
    /// Used by `BrowserViewModel` to distinguish indexed from unindexed volumes.
    /// nonisolated: accesses `auxDb` (nonisolated(unsafe)) directly — safe as a read-only query.
    public nonisolated func isVolumeIndexed(_ volumeId: String) throws -> Bool {
        let sql = "SELECT 1 FROM document_cache WHERE volume_id = ? LIMIT 1"
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        sqlite3_bind_text(s, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        return sqlite3_step(s) == SQLITE_ROW
    }

    /// Whether `volumeId`'s indexing started and has not finished — it is running now, or it was
    /// cut short by a quit or a failed pass — as the interrupted-indexing sentinel records it
    /// (`IndexingStateTracker`: `indexVolume` and `indexAllVolumes` mark a volume started before
    /// they parse it and completed only once its rows are stored) or as the index itself does
    /// (below). A pipeline built without a tracker, as most test pipelines are
    /// (`makeTestPipeline`), answers from the index alone (#1522, #1566).
    ///
    /// Such a volume can hold some of its rows and not others: a first pass writes its documents
    /// in batches, and one cut short keeps what it wrote. So `isVolumeIndexed(_:)` alone cannot
    /// say that a document missing from the index is missing from the volume, and the citation
    /// lookup reads this beside it (`SearchService.hasFinishedIndexing(_:)`). A volume being
    /// re-indexed is unfinished too, for the moments its pass runs, though its earlier rows stand.
    ///
    /// The index's own record answers first (#1566): a volume that holds documents and no
    /// `volume_structures` row is unfinished whatever the sentinel says, since a power loss can
    /// take the sentinel's last writes with it (`isStoreUnfinished(_:)`). A read that fails counts
    /// as no evidence, and the sentinel decides.
    ///
    /// nonisolated: `stateTracker` is a `let` holding an actor of its own, so the question needs no
    /// hop onto this one.
    public nonisolated func isIndexingUnfinished(_ volumeId: String) async -> Bool {
        if (try? isStoreUnfinished(volumeId)) == true { return true }
        guard let stateTracker else { return false }
        return await stateTracker.interruptedVolumeIds().contains(volumeId)
    }

    /// Whether `volumeId` holds documents and no record that its last store pass finished (#1566).
    ///
    /// The record is the volume's `volume_structures` row: `storeIndexData` removes it before it
    /// writes anything and writes it last. So this is `true` while a pass is storing the volume,
    /// and afterwards for a pass that was cut short, by a quit, a failure, or a power loss that
    /// left no sentinel. `false` for a volume with no documents in the index.
    ///
    /// nonisolated: reads `auxDb` directly, as `isVolumeIndexed` does — a read-only query.
    public nonisolated func isStoreUnfinished(_ volumeId: String) throws -> Bool {
        let sql = """
            SELECT 1 FROM document_cache
             WHERE volume_id = ?1
               AND NOT EXISTS (SELECT 1 FROM volume_structures WHERE volume_id = ?1)
             LIMIT 1
            """
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        sqlite3_bind_text(s, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        return sqlite3_step(s) == SQLITE_ROW
    }

    /// Every volume that holds documents and no record that its last store pass finished (#1566):
    /// `isStoreUnfinished(_:)` over the whole index, in one query.
    ///
    /// nonisolated: reads `auxDb` directly — safe as a read-only query.
    public nonisolated func volumesWithUnfinishedStore() throws -> Set<String> {
        let sql = """
            SELECT DISTINCT volume_id FROM document_cache
             WHERE volume_id NOT IN (SELECT volume_id FROM volume_structures)
            """
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        var ids = Set<String>()
        while sqlite3_step(s) == SQLITE_ROW {
            if let cStr = sqlite3_column_text(s, 0) {
                ids.insert(String(cString: cStr))
            }
        }
        return ids
    }

    /// The file each volume was indexed from (#1909), in volume-id order: one record for each volume
    /// whose last store pass finished at index version 75 or later.
    ///
    /// A volume with no record is left out: one whose pass has not finished, or did not finish
    /// (`volumesWithUnfinishedStore()`), and every volume of an index from before version 75, whose
    /// rows a version-75 re-index has not written again. An index from before 75 opened read-only,
    /// which no migration runs on, has no such columns, and answers with none, as an index with no
    /// record does. A host compares each volume it has no record of as one whose file differs.
    ///
    /// nonisolated: reads `auxDb` directly, as `allIndexedVolumeIds()` does — a read-only query, so
    /// it answers through the read-only opens (`init(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)`,
    /// `init(readingLiveIndexAt:fts5Store:resources:volumesDirectory:userStore:)`) as through the
    /// read-write one.
    public nonisolated func indexedVolumeFiles() throws -> [IndexedVolumeFile] {
        try readIndexedVolumeFiles(volumeId: nil)
    }

    /// The file `volumeId` was indexed from (#1909), or `nil` when the index holds no record of it:
    /// `indexedVolumeFiles()` for one volume.
    ///
    /// nonisolated: reads `auxDb` directly — a read-only query.
    public nonisolated func indexedVolumeFile(forVolumeId volumeId: String) throws -> IndexedVolumeFile? {
        try readIndexedVolumeFiles(volumeId: volumeId).first
    }

    /// The records `indexedVolumeFiles()` reads, of every volume or of `volumeId` alone.
    private nonisolated func readIndexedVolumeFiles(volumeId: String?) throws -> [IndexedVolumeFile] {
        guard try recordsIndexedVolumeFiles() else { return [] }
        let sql = """
            SELECT volume_id, file_blob_sha1, file_size_bytes FROM volume_structures
             WHERE file_blob_sha1 IS NOT NULL AND file_size_bytes IS NOT NULL
            \(volumeId == nil ? "" : "AND volume_id = ?1")
             ORDER BY volume_id
            """
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        if let volumeId { sqlite3_bind_text(s, 1, volumeId, -1, SQLITE_TRANSIENT_IP) }
        var files: [IndexedVolumeFile] = []
        while sqlite3_step(s) == SQLITE_ROW {
            guard let volume = sqlite3_column_text(s, 0), let sha = sqlite3_column_text(s, 1) else { continue }
            files.append(IndexedVolumeFile(volumeId: String(cString: volume), blobSHA1: String(cString: sha),
                                           sizeBytes: Int(sqlite3_column_int64(s, 2))))
        }
        return files
    }

    /// Whether this index's `volume_structures` has the columns of the file record (#1909): one
    /// written at version 75 or later does, and so does one from before that a read-write open
    /// migrated; one from before 75 opened read-only does not.
    private nonisolated func recordsIndexedVolumeFiles() throws -> Bool {
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, "PRAGMA table_info(volume_structures)", -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        var columns = Set<String>()
        while sqlite3_step(s) == SQLITE_ROW {
            if let name = sqlite3_column_text(s, 1) { columns.insert(String(cString: name)) }
        }
        return columns.isSuperset(of: ["file_blob_sha1", "file_size_bytes"])
    }

    /// The downloaded volumes a launch indexes without being asked, in id order (#1566): each one
    /// with no document in the index, and each one whose last store pass did not finish
    /// (`volumesWithUnfinishedStore()`), less those `interrupted` names.
    ///
    /// `interrupted` is the sentinel's list (`IndexingStateTracker.interruptedVolumeIds()`). A
    /// volume on it is the reader's to re-index, from its amber badge: its pass ended with the app
    /// running or killed, and a pass that brings the app down would do so at every launch if a
    /// launch retried it. A volume cut short with no sentinel left is what a power loss or a forced
    /// restart leaves, and nothing would ever name it, so a launch finishes it.
    ///
    /// **Read it before this process starts a pass**, as the app does, once, on its boot path. A
    /// volume a pass is storing at that moment has no record yet either, and would be listed.
    /// `unindexedDownloadedVolumeIds()`, which the indexing banner and the background task read at
    /// any time, leaves unfinished stores out for that reason.
    ///
    /// nonisolated: reads the volumes directory and `auxDb`, and writes nothing.
    public nonisolated func volumesAwaitingIndex(excluding interrupted: Set<String>) throws -> [String] {
        let indexed = try allIndexedVolumeIds()
        let unfinished = try volumesWithUnfinishedStore()
        return Self.findDownloadedVolumes(in: volumesDirectory)
            .map(\.volumeId)
            .filter { (!indexed.contains($0) || unfinished.contains($0)) && !interrupted.contains($0) }
    }

    /// Indexes each of `volumeIds` that still awaits it, one at a time and in the order given: the
    /// launch pass over `volumesAwaitingIndex(excluding:)`, for downloads that finished with the
    /// app closed, volumes whose indexing failed, and volumes cut short with no sentinel left
    /// (#1566).
    ///
    /// A volume another pass has finished since the list was read is passed over, and so is one
    /// whose pass fails; the rest go on. For a host that turned on
    /// `setStopsBetweenBatchesWhenCancelled(_:)`, a cancelled task stops the pass before its next
    /// volume, as it stops the volume under way; the app's passes go on as before.
    ///
    /// - Returns: The ids it indexed, in order.
    @discardableResult
    public func finishIndexing(of volumeIds: [String]) async -> [String] {
        var indexed: [String] = []
        for volumeId in volumeIds {
            if stopsBetweenBatchesWhenCancelled, Task.isCancelled { break }
            if (try? isVolumeIndexed(volumeId)) == true, (try? isStoreUnfinished(volumeId)) == false { continue }
            do {
                try await indexVolume(volumeId)
                indexed.append(volumeId)
            } catch {
                logger.error("finishIndexing: \(volumeId, privacy: .public) failed — \(error.localizedDescription, privacy: .public)")
            }
        }
        return indexed
    }

    /// The distinct subject-vocabulary digests the indexed rows were written against.
    ///
    /// The guide's §13 reproducibility record asks for this, and until now it needed a SQL client:
    /// the column is written per volume and read only by an internal freshness probe, so nothing
    /// exposed it. Returned SORTED and as an ARRAY rather than a scalar, because more than one is
    /// a real state — volumes indexed either side of a vocabulary change carry different stamps,
    /// and collapsing that to "the digest" would hide exactly the drift the record exists to catch.
    /// An empty array means no volume carries a subject stamp, not that they agree.
    ///
    /// nonisolated: accesses `auxDb` directly — safe as a read-only query.
    public nonisolated func documentSubjectDigests() throws -> [String] {
        let sql = "SELECT DISTINCT digest FROM document_subject_volumes ORDER BY 1"
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        var digests: [String] = []
        while sqlite3_step(s) == SQLITE_ROW {
            if let cStr = sqlite3_column_text(s, 0) {
                digests.append(String(cString: cStr))
            }
        }
        return digests
    }

    /// Returns the set of all volume IDs that have at least one row in `document_cache`.
    ///
    /// Used by `AppState` to seed `indexedVolumeIds` at boot so subsequent per-volume
    /// checks can use an O(1) Set lookup rather than a per-call SQLite query.
    /// nonisolated: accesses `auxDb` directly — safe as a read-only query.
    public nonisolated func allIndexedVolumeIds() throws -> Set<String> {
        let sql = "SELECT DISTINCT volume_id FROM document_cache"
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        defer { sqlite3_finalize(s) }
        var ids = Set<String>()
        while sqlite3_step(s) == SQLITE_ROW {
            if let cStr = sqlite3_column_text(s, 0) {
                ids.insert(String(cString: cStr))
            }
        }
        return ids
    }

    /// Volume IDs that are downloaded on disk but absent from the index.
    ///
    /// Returns only genuinely missing volumes, so a healthy, fully-indexed corpus
    /// yields an empty array. Used by the background task (which cannot reach the
    /// actor-private `volumesDirectory` directly) so a backgrounding with only
    /// word-cloud precompute work pending no longer triggers a wholesale reindex.
    /// Interrupted volumes are not excluded here — callers tracking interruptions
    /// filter them separately. A volume whose store pass did not finish is not included: it has
    /// rows, and it is `volumesAwaitingIndex(excluding:)` that lists it, at launch (#1566).
    public func unindexedDownloadedVolumeIds() throws -> [String] {
        let indexed = try allIndexedVolumeIds()
        return Self.findDownloadedVolumes(in: volumesDirectory)
            .map(\.volumeId)
            .filter { !indexed.contains($0) }
            .sorted()
    }

    // MARK: - Volume Structure Cache (used by BrowserViewModel)

    /// What Source Explorer reads about one document from the index: the printed header, the
    /// dateline, and the pre-1906 serial (#965).
    ///
    /// Source Explorer needs the header and dateline to place a pre-1906 document, and several of the
    /// routes that open it — History, a related-document tap, a restored window — pass the xml:id as
    /// the header and no dateline at all. The index already holds both, so the view fills the gap
    /// from here rather than every host having to.
    public struct SourceExplorerFacts: Sendable, Equatable {
        /// The document's printed header (`Mr. Seward to Mr. Dayton.`), as stored; empty when none.
        public let header: String
        /// The dateline, or `nil` when the index stores none or only whitespace.
        public let dateline: String?
        /// The despatch or instruction serial FRUS prints above the document, or `nil`.
        ///
        /// **Not an archival identifier.** A serial resolves to no NAID and no catalog record; it
        /// locates a document *within* a series. Everything that renders it has to say so. `nil` for
        /// the overwhelming majority of the corpus, and on an index built before v45.
        public let despatchSerial: String?
        /// The document's own first day as `document_dates` stores it (`yyyy-MM-dd`), or `nil` when the
        /// index dates it not at all (#1976): what Source Explorer's year falls back to where the dateline
        /// gives none, and what the pre-1906 section looks rolls up by where the dateline prints no date.
        public let dateISO: String?
        /// The document's last day as `document_dates` stores it, or `nil`: the same as ``dateISO`` for a
        /// document of one day, later for one the editors date across a range or only approximately.
        public let dateISOMax: String?
        /// Whether the Office of the Historian marks the dateline's date as an apparent typo
        /// (`document_cache.dateline_apparent_typo`, ``IndexingPipeline/extractDatelineApparentTypo(from:)``),
        /// so Source Explorer reads the document's year and its rolls' days by ``dateISO`` (#2071). `false` on an
        /// index built before version 78.
        public let datelineApparentTypo: Bool

        /// The facts as read; the dates default to none, as for an index row with no `document_dates` row, and the
        /// dateline to unmarked.
        init(header: String, dateline: String?, despatchSerial: String?,
             dateISO: String? = nil, dateISOMax: String? = nil, datelineApparentTypo: Bool = false) {
            self.header = header
            self.dateline = dateline
            self.despatchSerial = despatchSerial
            self.dateISO = dateISO
            self.dateISOMax = dateISOMax
            self.datelineApparentTypo = datelineApparentTypo
        }
    }

    /// The header, dateline, serial, date and the dateline's typo mark stored for one document, or `nil` when it is
    /// not indexed.
    ///
    /// One PRIMARY KEY seek on `document_cache`, joined to the document's `document_dates` row by its
    /// key (#1976). Stepped through `auxStep`, so an I/O or corruption fault throws rather than reading
    /// as "not indexed" — Source Explorer tells those two apart on screen. A dateline that is empty or
    /// only whitespace is returned as `nil`.
    ///
    /// Replaces `despatchSerial(volumeId:documentId:)`, whose only callers were the two Source
    /// Explorer views and which read the serial alone through a raw `sqlite3_step`.
    public func sourceExplorerFacts(volumeId: String, documentId: String) throws -> SourceExplorerFacts? {
        let stmt = try auxPrepare("""
            SELECT dc.header, dc.dateline, dc.despatch_serial, dd.date_iso, dd.date_iso_max,
                   \(datelineApparentTypoExpression)
            FROM document_cache dc
            LEFT JOIN document_dates dd ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            WHERE dc.volume_id = ? AND dc.document_id = ?
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt) else { return nil }
        let dateline = auxColumnString(stmt, 1)
        let blank = dateline?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true
        return SourceExplorerFacts(
            header: auxColumnString(stmt, 0) ?? "",
            dateline: blank ? nil : dateline,
            despatchSerial: auxColumnString(stmt, 2),
            dateISO: auxColumnString(stmt, 3),
            dateISOMax: auxColumnString(stmt, 4),
            datelineApparentTypo: sqlite3_column_int(stmt, 5) != 0)
    }

    /// Returns the Browser structure persisted for a volume at index time, or `nil`
    /// if the volume has not been indexed (or was indexed before the
    /// `volume_structures` table existed — the Browser then falls back to parsing
    /// the volume XML on demand, exactly as before).
    ///
    /// Stepped through `auxStep`, so an I/O or corruption fault throws rather than reading as "no
    /// structure" — Source Explorer tells those two apart on screen. A stored structure that no longer
    /// decodes still reads as `nil`, which sends the Browser to the XML.
    public func cachedVolumeStructure(forVolumeId volumeId: String) throws -> VolumeStructure? {
        let stmt = try auxPrepare(
            "SELECT structure_json FROM volume_structures WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt),
              let json = auxColumnString(stmt, 0),
              let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(VolumeStructure.self, from: data)
    }

    // MARK: - Volume Sources Query (used by VolumeSourcesView)

    /// Returns all archival source entries for a volume from the `volume_sources` table.
    ///
    /// Results are ordered by `sort_order` (insertion order from the TEI source list).
    /// Returns an empty array if the volume has not been indexed or has no sources list.
    ///
    /// Used by `VolumeSourcesView` to display the front-matter sources section. Each entry carries
    /// every key the store pass wrote, the CIA job's among them (#1929): the outline makes a row's
    /// Archival Neighbors target from them, and a job read back as `nil` left a row whose only key
    /// is its job with no button.
    public func volumeSources(forVolumeId volumeId: String) throws -> [VolumeSourceEntry] {
        let sql = """
            SELECT repository, record_group, lot_file, series_name, entry_text, kind, depth, is_heading,
                   lot_file_norm, decimal_class, note, job_number, job_number_norm
            FROM volume_sources
            WHERE volume_id = ?
            ORDER BY sort_order
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        var entries: [VolumeSourceEntry] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            entries.append(VolumeSourceEntry(
                kind:         VolumeSourceKind(rawValue: auxColumnString(stmt, 5) ?? "item") ?? .item,
                depth:        auxColumnIntOptional(stmt, 6) ?? 0,
                isHeading:    (auxColumnIntOptional(stmt, 7) ?? 0) != 0,
                repository:   auxColumnString(stmt, 0),
                recordGroup:  auxColumnString(stmt, 1),
                lotFile:      auxColumnString(stmt, 2),
                lotFileNorm:  auxColumnString(stmt, 8),
                seriesName:   auxColumnString(stmt, 3),
                decimalClass: auxColumnString(stmt, 9),
                jobNumber:    auxColumnString(stmt, 11),
                jobNumberNorm: auxColumnString(stmt, 12),
                rawText:      auxColumnString(stmt, 4) ?? "",
                note:         auxColumnString(stmt, 10)
            ))
        }
        return entries
    }

    // MARK: - Combined Search Query (used by SearchService)

    /// Executes the combined corpus + user-content full-text search with all
    /// structured filters applied inside SQL.
    ///
    /// The query merges matches from `frus_documents` (corpus text) and
    /// `user_content` (summaries/notes) by `document_cache` rowid — the shared
    /// external-content key — taking the better (lower) BM25 score when a document
    /// matches in both. Display fields, body text, the ISO date, and the
    /// front-matter flag are joined from `document_cache` / `document_dates` in the
    /// same statement, so a search is a single SQL round-trip.
    ///
    /// Filters (volume, date range, front matter, person, tags, document type) are
    /// `WHERE` conditions evaluated **before** `LIMIT`/`OFFSET`, which makes
    /// pagination exact — the previous design post-filtered an overscanned FTS5
    /// page in Swift, so page boundaries drifted whenever a filter dropped rows.
    ///
    /// - Parameters:
    ///   - corpusMatch: FTS5 MATCH expression for `frus_documents`, or `nil` to skip
    ///     corpus text (e.g. when the user scopes search to summaries only).
    ///   - userContentMatch: FTS5 MATCH expression for `user_content`, or `nil` to
    ///     skip summaries/notes.
    ///   - filters: Structured filters applied in the `WHERE` clause.
    ///   - limit: Maximum rows returned.
    ///   - offset: Rows to skip (exact, because filtering precedes pagination).
    /// - Throws: `FTS5Error.emptyQuery` when both match expressions are `nil`, and
    ///   `CancellationError` when the calling task is cancelled before this returns (#1680). A
    ///   statement under way stops at the progress handler's next call, usually within a millisecond.
    public func searchDocuments(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        limit: Int,
        offset: Int,
        singlePhaseForParity: Bool = false,
        gateByKeyForParity: Bool = false
    ) throws -> [IndexedSearchRow] {
        guard let (sql, binds) = try Self.searchDocumentsStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            limit: limit, offset: offset, singlePhaseForParity: singlePhaseForParity,
            gateByKeyForParity: gateByKeyForParity)
        else { return [] }
        // Stops when the calling task is cancelled, so a search a later one replaced does not hold up
        // the one that replaced it on this actor (#1680).
        return try stoppingWhenCancelled {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, bind) in binds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
            }
            searchStatementTestHook?(.prepared)

            var rows: [IndexedSearchRow] = []
            while try auxStep(stmt) {
                rows.append(IndexedSearchRow(
                    documentId: auxColumnString(stmt, 0) ?? "",
                    volumeId: auxColumnString(stmt, 1) ?? "",
                    documentNumber: auxColumnString(stmt, 2),
                    header: auxColumnString(stmt, 3) ?? "",
                    dateline: auxColumnString(stmt, 4),
                    sourceNote: auxColumnString(stmt, 5),
                    bodyText: auxColumnString(stmt, 6) ?? "",
                    subjectTagIds: auxColumnString(stmt, 7),
                    userTagIds: auxColumnString(stmt, 8),
                    isEditorialNote: sqlite3_column_int(stmt, 9) != 0,
                    isFrontMatter: sqlite3_column_int(stmt, 10) != 0,
                    dateISO: auxColumnString(stmt, 11),
                    score: sqlite3_column_double(stmt, 12),
                    dateISOMax: auxColumnString(stmt, 13),
                    datePrecision: auxColumnString(stmt, 14),
                    classification: auxColumnString(stmt, 15)
                ))
            }
            searchStatementTestHook?(.ranToItsEnd)
            return rows
        }
    }

    /// The statement `searchDocuments` runs and its bind values, or `nil` for a search with no words
    /// and no filter, which runs nothing. Split out so a test can explain the real statement rather
    /// than a copy of it (#1577 lane 4), as `materializeMatchSetSQL` is.
    ///
    /// - Parameters:
    ///   - corpusMatch: The MATCH expression for `frus_documents`, or `nil`.
    ///   - userContentMatch: The MATCH expression for `user_content`, or `nil`.
    ///   - filters: The filters.
    ///   - limit: The window's size.
    ///   - offset: The window's start.
    ///   - singlePhaseForParity: The pre-R-3a shape, for its parity tests alone.
    ///   - gateByKeyForParity: The document gate as the key test it was before decision 53, for its
    ///     parity tests alone.
    /// - Returns: The statement and its binds.
    private static func searchDocumentsStatement(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        limit: Int,
        offset: Int,
        singlePhaseForParity: Bool,
        gateByKeyForParity: Bool
    ) throws -> (sql: String, binds: [String])? {
        let sql: String
        let binds: [String]
        // A row's tags: the index's column, or the user's assignments in an attached store (S17a). Its
        // binds go where its text falls in each shape's statement.
        let rowTags = Self.rowTagsColumn(filters.userSource)
        if corpusMatch == nil, userContentMatch == nil {
            // Filter-only query (the People browser's "Find all mentions", or a subject filter with
            // no FTS terms since #1022). No MATCH/BM25; the WHERE clause — which carries whatever
            // standalone filter admitted the query, person or subject — does the work, ordered by
            // volume + document for a stable browse. Guard against an unbounded dump if somehow no
            // filter is present.
            let clause = Self.filterConditions(filters, gateByKeyForParity: gateByKeyForParity)
            guard !clause.whereClause.isEmpty else { return nil }
            // `body_text` IS DELIBERATELY NOT SELECTED HERE, and the empty literal keeps the column
            // arity so the row decode below is shared with every other shape.
            //
            // A filter-only query has no MATCH, so it has no query terms, so
            // `SearchService.search` cannot build a context snippet from the body — its guard is
            // `!stemmedQueryTerms.isEmpty` and it falls through to the header/dateline snippet.
            // `IndexedSearchRow.bodyText` has exactly one reader in the app, and on this path that
            // reader provably never runs. Selecting it was loading prose to throw away.
            //
            // It is not a small saving. Measured over 4,311 real documents the mean body is 7,416
            // characters, so a 1,000-row window carried ~7 MB and a 7,500-row one ~56 MB. And it is
            // more than allocation: `body_text` lives on SQLite OVERFLOW PAGES, which the engine
            // follows only for columns a statement actually selects — the same property the R-3a
            // two-phase fetch below exists to exploit. That rewrite never reached this branch,
            // because a filter-only query has no ranking phase to split.
            sql = """
                SELECT dc.document_id, dc.volume_id, dc.document_number, dc.header, dc.dateline,
                       dc.source_note, '' AS body_text, dc.subject_tag_ids, \(rowTags.sql),
                       dc.is_editorial_note, dc.is_front_matter, dd.date_iso, 0.0 AS score,
                       dd.date_iso_max, dd.date_precision, ds.classification
                FROM document_cache dc
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                LEFT JOIN document_sources ds
                    ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                \(clause.whereClause)
                ORDER BY dc.volume_id, dc.document_id
                LIMIT \(limit) OFFSET \(offset)
                """
            binds = rowTags.binds + clause.binds
        } else if singlePhaseForParity {
            // The pre-R-3a shape, retained ONLY so `searchDocumentsSinglePhaseForTesting` can assert
            // the two-phase rewrite against it in-process. Never taken in the app.
            let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                           userSource: filters.userSource)
            let clause = Self.filterConditions(filters, gateRowid: "m.docrowid",
                                               gateByKeyForParity: gateByKeyForParity)
            sql = """
                \(matchCTE)
                SELECT dc.document_id, dc.volume_id, dc.document_number, dc.header, dc.dateline,
                       dc.source_note, dc.body_text, dc.subject_tag_ids, \(rowTags.sql),
                       dc.is_editorial_note, dc.is_front_matter, dd.date_iso, m.score,
                       dd.date_iso_max, dd.date_precision, ds.classification
                FROM merged m
                JOIN document_cache dc ON dc.rowid = m.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                LEFT JOIN document_sources ds
                    ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                \(clause.whereClause)
                ORDER BY m.score
                LIMIT \(limit) OFFSET \(offset)
                """
            binds = matchBinds + rowTags.binds + clause.binds
        } else {
            // TWO-PHASE FETCH (R-3a). Rank narrow, then hydrate only the window that survives.
            //
            // The single-phase shape above joins `document_cache` and then sorts, so every matched
            // row is materialised before the sorter runs — 195,519 rows for a common term, at ~5 KB
            // of `body_text` each (mean 5,355 bytes; 1.05 GB in total for `"government"`). `body_text` lives on overflow pages, and SQLite follows those
            // chains only for columns a statement actually selects; phase one selects none of them,
            // so the ranking pass reads b-tree pages instead of megabytes of prose.
            //
            // Measured on the real 6.3 GB store, `"government"`, byte-identical output either way.
            // The honest statement is about SHAPE, not a ratio: the ranking pass still has to score
            // and sort every matched row and costs a few tenths of a second whatever happens
            // (0.32–0.43 s measured, 195,519 rows); what became free is hydrating the window. A
            // single before/after ratio would be a claim about the page cache rather than about the
            // query — the same statement measured 4.70 s cold and 0.25 s warm on this machine.
            //
            // **The speed-up does not hold for `=exact`.** `SearchService.exactColumns(for:)`
            // includes `body_text` whenever `includeDocumentText` is true, which is the default, so
            // an `=exact` query emits `frus_exact_word(dc.body_text, ?)` into the phase-one WHERE
            // clause and forces the ranking pass to read the very column this split exists to
            // avoid. No ratio is quoted for that either: three measurements of the same effect gave
            // 15x, 2.2x and 2.0x purely on cache state.
            //
            // Phase one keeps the SAME joins and the SAME `whereClause`. That is not redundancy —
            // filters reference `dc.` (volume scope, front-matter, editorial-note, user tags,
            // `frus_exact_word`, and the person-mention EXISTS subqueries) and `dd.date_iso`, so
            // they must narrow the set BEFORE the window is drawn. Applying them after `LIMIT`
            // would page through the wrong set and silently return too few rows.
            //
            // `ordinal` is insurance, and honestly labelled as such. Phase two re-reads the window
            // and must reproduce phase one's order; ordering it by `score` alone would leave rows
            // with EQUAL bm25 scores free to come back in a different order than the ranking pass
            // chose. SQLite does not GUARANTEE a stable order for equal sort keys.
            //
            // In practice it currently gives one: a mutation replacing `ORDER BY r.ordinal` with
            // `ORDER BY r.score` passes the parity suite even against a fixture of 40 byte-identical
            // documents that provably share a single bm25 score. So no test in this repo can
            // falsify the ordinal, and it is kept because it makes phase two's order phase one's
            // order BY CONSTRUCTION rather than by an observed coincidence of the current planner.
            // Its cost is not "a window function over an already-LIMITed set" — SQL evaluates window
            // functions before the same query block's ORDER BY and LIMIT, so that model is
            // backwards. The ordinal reuses the sort the ORDER BY already needs, which is why the
            // A/B measured no difference.
            let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                           userSource: filters.userSource)
            // The gate is tested against the match's own rowid (decision 53): see `filterConditions`.
            let clause = Self.filterConditions(filters, gateRowid: "m.docrowid",
                                               gateByKeyForParity: gateByKeyForParity)
            // The joins in phase one are CONDITIONAL, and that is the whole optimisation.
            //
            // They exist only to let the filters see `dc.`/`dd.` columns. With no filters they are
            // pure cost: one rowid lookup into a 6.3 GB table per matched row, 195,519 of them for a
            // common term. Measured — an unfiltered first page for `govern` is **10.74 s** with the
            // joins and **0.376 s** without. I wrote them in unconditionally first, and only caught
            // it by measuring the finished statement instead of trusting the number I had taken
            // earlier from a shape that did not have them.
            //
            // Since #1577 lane 4 a document gate alone does not need them either: it reads the
            // match's rowid, and the clause says so (`readsRowColumns`). Joined, a gate of 327
            // documents cost a common word 6.8 s cold on a full index, against 0.85 s for the same
            // word unfiltered.
            let rankingJoins = !clause.readsRowColumns ? "" : """
                    JOIN document_cache dc ON dc.rowid = m.docrowid
                    LEFT JOIN document_dates dd
                        ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                """
            // Phase two reads the stored classification marking (index version 72) with one PRIMARY
            // KEY seek into `document_sources` per row of the window. No filter reads it, so phase
            // one never joins it.
            sql = """
                \(matchCTE),
                ranked AS (
                    SELECT m.docrowid AS docrowid,
                           m.score AS score,
                           ROW_NUMBER() OVER (ORDER BY m.score) AS ordinal
                    FROM merged m
                    \(rankingJoins)
                    \(clause.whereClause)
                    ORDER BY m.score
                    LIMIT \(limit) OFFSET \(offset)
                )
                SELECT dc.document_id, dc.volume_id, dc.document_number, dc.header, dc.dateline,
                       dc.source_note, dc.body_text, dc.subject_tag_ids, \(rowTags.sql),
                       dc.is_editorial_note, dc.is_front_matter, dd.date_iso, r.score,
                       dd.date_iso_max, dd.date_precision, ds.classification
                FROM ranked r
                JOIN document_cache dc ON dc.rowid = r.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                LEFT JOIN document_sources ds
                    ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                ORDER BY r.ordinal
                """
            binds = matchBinds + clause.binds + rowTags.binds
        }
        return (sql, binds)
    }

    /// How many documents of the index hold each of `terms`, read from the corpus table's vocabulary
    /// (`frus_documents_vocab`): what a keyword row's snippet is anchored by, the rarest term first
    /// (`SearchService.keywordAnchorTiers(_:)`, #1760).
    ///
    /// Here, on this actor and its connection, rather than through `FTS5Store`, whose connection
    /// the index's `optimize()` holds for 30 to 60 seconds after a whole library is indexed: a search
    /// asks this between its rows and its snippets, and must not wait for that.
    ///
    /// - Parameter terms: Index terms, as the vocabulary keys them. A search passes the Porter stems
    ///   its snippets are matched by, which are SQLite's own for nearly every word.
    /// - Returns: Each term the vocabulary holds, with its document count; a term it does not hold is
    ///   absent.
    func documentFrequencies(ofIndexTerms terms: [String]) throws -> [String: Int] {
        let stmt = try auxPrepare("SELECT doc FROM \(FTS5Schema.frusDocuments.vocabTableName) WHERE term = ?")
        defer { sqlite3_finalize(stmt) }
        var frequencies: [String: Int] = [:]
        for term in Set(terms) where !term.isEmpty {
            sqlite3_reset(stmt)
            sqlite3_bind_text(stmt, 1, term, -1, SQLITE_TRANSIENT_IP)
            if try auxStep(stmt) {
                frequencies[term] = Int(sqlite3_column_int64(stmt, 0))
            }
        }
        return frequencies
    }

    /// Returns the exact number of documents matching the search and all filters.
    ///
    /// Runs the same match CTE and `WHERE` clause as `searchDocuments` with a
    /// `COUNT(*)`, so the count agrees with paginated results — unlike the previous
    /// FTS5-only count, which ignored post-processing filters and could overstate.
    ///
    /// Throws `CancellationError` when the calling task is cancelled before this returns, as
    /// `searchDocuments` does (#1680).
    public func searchDocumentsCount(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        gateByKeyForParity: Bool = false
    ) throws -> Int {
        guard let (sql, binds) = try Self.searchDocumentsCountStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            gateByKeyForParity: gateByKeyForParity)
        else { return 0 }
        // Stops when the calling task is cancelled, as `searchDocuments` does (#1680).
        return try stoppingWhenCancelled {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, bind) in binds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
            }
            searchStatementTestHook?(.prepared)
            let counted = try auxStep(stmt) ? Int(sqlite3_column_int64(stmt, 0)) : 0
            searchStatementTestHook?(.ranToItsEnd)
            return counted
        }
    }

    /// The statement `searchDocumentsCount` runs and its bind values, or `nil` for a count with no
    /// words and no filter, which counts nothing. Split out so a test can explain the real statement
    /// (#1577 lane 4).
    ///
    /// - Parameters:
    ///   - corpusMatch: The MATCH expression for `frus_documents`, or `nil`.
    ///   - userContentMatch: The MATCH expression for `user_content`, or `nil`.
    ///   - filters: The filters.
    ///   - gateByKeyForParity: The document gate as the key test it was before decision 53, for its
    ///     parity tests alone.
    /// - Returns: The statement and its binds.
    private static func searchDocumentsCountStatement(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        gateByKeyForParity: Bool
    ) throws -> (sql: String, binds: [String])? {
        let sql: String
        let binds: [String]
        if corpusMatch == nil, userContentMatch == nil {
            // Filter-only count (mirrors searchDocuments' filter-only path).
            let clause = Self.filterConditions(filters, gateByKeyForParity: gateByKeyForParity)
            guard !clause.whereClause.isEmpty else { return nil }
            sql = """
                SELECT COUNT(*)
                FROM document_cache dc
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(clause.whereClause)
                """
            binds = clause.binds
            return (sql, binds)
        }
        let clause = Self.filterConditions(filters, gateRowid: "m.docrowid",
                                           gateByKeyForParity: gateByKeyForParity)
        if clause.whereClause.isEmpty {
            // No filters: the joins cannot change the answer, so do not pay for them.
            //
            // This is the DEFAULT case, not an edge case — `includeFrontMatter` defaults
            // true and `.all` document type emits no condition, so an ordinary unfiltered
            // search took this path and joined a 1.8 GB table once per matched row to
            // answer a question that needs only the match set's cardinality.
            //
            // Measured against the real 6.3 GB store, `"government"` (195,519 matches),
            // identical answers:
            //
            //     with the joins ....... 2.55 s cold / 0.237 s warm
            //     without .............. 0.011 s cold / 0.003 s warm
            //
            // The join is safe to drop rather than merely unnecessary: both FTS tables are
            // `content='document_cache', content_rowid='rowid'` with the full trigger set,
            // and each `_docsize` shadow holds exactly as many rows as `document_cache`, so
            // an FTS rowid with no content row cannot exist. `countMatchesTheJoinedShape`
            // pins that rather than trusting it.
            let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                           userSource: filters.userSource)
            sql = """
                \(matchCTE)
                SELECT COUNT(*) FROM merged m
                """
            binds = matchBinds
        } else if !clause.readsRowColumns {
            // A document gate alone (#1577 lane 4, decision 53): it reads the match's rowid, so the
            // count needs no join either, and does not look up every row the words match. Measured
            // on a full index, the statement alone for a common word inside 327 documents fell from
            // 6.7 s to 0.5 s cold, and from 145,350 page reads to 2,182.
            // `searchDocumentsCountGateByKeyForTesting` keeps the joined key test it replaced.
            let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                           userSource: filters.userSource)
            sql = """
                \(matchCTE)
                SELECT COUNT(*) FROM merged m
                \(clause.whereClause)
                """
            binds = matchBinds + clause.binds
        } else {
            let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                           userSource: filters.userSource)
            sql = """
                \(matchCTE)
                SELECT COUNT(*)
                FROM merged m
                JOIN document_cache dc ON dc.rowid = m.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(clause.whereClause)
                """
            binds = matchBinds + clause.binds
        }
        return (sql, binds)
    }

    // MARK: - The Whole Match (used by SearchService, #1577 lane 6)

    /// The key of every document the search's words and filters match, `"volumeId/documentId"`, each
    /// once and in no particular order: the whole match, of which `searchDocuments` returns a window
    /// (#1577 lane 6).
    ///
    /// The match and the filters are `searchDocuments`' and `searchDocumentsCount`'s, from the same
    /// builders, so the keys are the documents the count counts and the search pages through. It is
    /// one `SELECT`, which writes nothing, not even a temporary table, so it runs on an index opened
    /// read-only too.
    ///
    /// ## The keys are read from an index, not from each matched row
    ///
    /// A key is two columns of `document_cache`, the index's largest table, and looking each matched
    /// row up there is the cost the count is written to avoid. Measured on a full index (553 volumes,
    /// 318,104 documents) in the `sqlite3` shell, cold on a fresh copy of the file, the keys of
    /// `government`'s 195,778 matches took 6.37 s read row by row, and 0.23 s read from an index of
    /// the table that holds both columns and the rowid (0.15 s and 0.05 s warm). So the statement scans
    /// that index and keeps the entries whose rowid the match holds: the `+` before `dc.rowid` stops
    /// SQLite from looking each matched rowid up in the table instead. The gate is tested inside the
    /// `IN`, against the match's own rowid, as the search tests it (decision 53).
    ///
    /// The other filters are tested on the index's entries, since `document_cache`'s indexes hold every
    /// column they read but two (``FilterClause/readsUnindexedColumns``): the front-matter and
    /// editorial-note flags and the key, beside which a date is read from `document_dates` and a
    /// person or a subject from the tables keyed by the key. Through `SearchService`, cold and then
    /// warm: `government` 0.73 s and 0.33 s; with documents only 0.68 s and 0.34 s, where the count of
    /// the same search, which joins the table, took 6.47 s; with a person, a subject area or two years
    /// 1.0 to 1.1 s and about 0.4 s. A tag and an exact word read columns no index holds, so with
    /// either each matched row is joined, as the count joins it (`government` with a tag 6.6 s and
    /// 0.42 s; `=government`, which reads every matched document's text, 72 s and 58 s, where its
    /// count took 59 s). From an attached store (S17a) a tag, and an exact word in notes and summaries
    /// alone, are read by the row's key, so they are tested on the index's entries as the others are.
    ///
    /// - Parameters:
    ///   - corpusMatch: The MATCH expression for `frus_documents`, or `nil`.
    ///   - userContentMatch: The MATCH expression for `user_content`, or `nil`.
    ///   - filters: The filters.
    /// - Returns: The keys. None for a search with no words and no filter, which runs nothing, as
    ///   `searchDocuments` runs nothing for it.
    /// - Throws: `CancellationError` when the calling task is cancelled before this returns, as the
    ///   search's statements do (#1680), and `IndexingError.sqliteError` when the statement fails.
    func documentKeysMatching(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters
    ) throws -> [String] {
        guard let (sql, binds) = try Self.documentKeysMatchingStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters)
        else { return [] }
        return try stoppingWhenCancelled {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, bind) in binds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
            }
            searchStatementTestHook?(.prepared)
            var keys: [String] = []
            while try auxStep(stmt) {
                if let key = auxColumnString(stmt, 0) { keys.append(key) }
            }
            searchStatementTestHook?(.ranToItsEnd)
            return keys
        }
    }

    /// The statement `documentKeysMatching` runs and its bind values, or `nil` for a search with no
    /// words and no filter, which runs nothing. Split out so that a test can explain the real
    /// statement (#1577 lane 6).
    ///
    /// - Parameters:
    ///   - corpusMatch: The MATCH expression for `frus_documents`, or `nil`.
    ///   - userContentMatch: The MATCH expression for `user_content`, or `nil`.
    ///   - filters: The filters.
    /// - Returns: The statement and its binds.
    private static func documentKeysMatchingStatement(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters
    ) throws -> (sql: String, binds: [String])? {
        if corpusMatch == nil, userContentMatch == nil {
            // A browse with no words: the filters alone, as `searchDocuments`' filter-only path runs them.
            let clause = Self.filterConditions(filters)
            guard !clause.whereClause.isEmpty else { return nil }
            let sql = """
                SELECT dc.volume_id || '/' || dc.document_id
                FROM document_cache dc
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(clause.whereClause)
                """
            return (sql, clause.binds)
        }
        let (matchCTE, matchBinds) = try Self.matchCTE(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                                       userSource: filters.userSource)
        // The gate is tested against the match's own rowid, as in the search and the count (decision 53).
        let clause = Self.filterConditions(filters, gateRowid: "m.docrowid")
        if clause.readsUnindexedColumns {
            // A tag or an exact word reads a column no index holds: each matched row is joined, as the
            // count's statement joins it. (From an attached store, only an exact word in the corpus does.)
            let sql = """
                \(matchCTE)
                SELECT dc.volume_id || '/' || dc.document_id
                FROM merged m
                JOIN document_cache dc ON dc.rowid = m.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(clause.whereClause)
                """
            return (sql, matchBinds + clause.binds)
        }
        // Every other filter: the match's rowids, gated as the search gates them, and the keys read from
        // an index of `document_cache` that holds them and the columns the other filters test, rather than
        // from each matched row (see `documentKeysMatching`). The binds follow the text's `?`s: the match's,
        // the gate's inside the `IN`, then the other filters'.
        let gate = Self.filterConditions(SearchSQLFilters(documentIds: filters.documentIds), gateRowid: "m.docrowid")
        var others = filters
        others.documentIds = nil
        let rows = Self.filterConditions(others)
        let dates = rows.conditions.isEmpty ? "" : """
            LEFT JOIN document_dates dd
                ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            """
        let sql = """
            \(matchCTE)
            SELECT dc.volume_id || '/' || dc.document_id
            FROM document_cache dc
            \(dates)
            WHERE +dc.rowid IN (SELECT m.docrowid FROM merged m \(gate.whereClause))
            \(rows.conditions.isEmpty ? "" : "AND (\(rows.conditions))")
            """
        return (sql, matchBinds + gate.binds + rows.binds)
    }

    /// Builds the `WITH merged(docrowid, score)` CTE for the requested match scopes.
    ///
    /// One scope yields a single MATCH subquery; both scopes yield a `UNION ALL`
    /// grouped by rowid taking the better (minimum) BM25 score.
    ///
    /// The user half is `userSource`'s (S17a). The index's `user_content` is keyed by `document_cache`'s
    /// rowid, as the corpus table is. An attached store's `user_search` holds a user's text by key, so its
    /// matches are the user's rows, each joined to its `document_cache` row on `(volume_id, document_id)`
    /// for the rowid, which drops a row of a document the index does not hold. A store keeps one row of
    /// a user's text for a document (`SearchUserSource.attachedStore(userId:)`), as `user_content` keeps
    /// one for each, and then the same documents match; nothing in its schema says so, so that half is
    /// grouped by rowid when it runs alone, as the two halves are together, and a document comes once
    /// even if a store breaks it. Its score is BM25 over `user_search`, whose statistics (its rows, their
    /// lengths, how many hold a term) are every user's rows, where `user_content`'s are every document of
    /// the index, most of them empty, so a note's or a summary's score, and its place among the other
    /// matches, is not the app's.
    private static func matchCTE(
        corpusMatch: String?,
        userContentMatch: String?,
        userSource: SearchUserSource
    ) throws -> (sql: String, binds: [String]) {
        let corpusSelect = "SELECT rowid AS docrowid, bm25(frus_documents) AS score FROM frus_documents WHERE frus_documents MATCH ?"
        let userSelect: String
        // The user half's binds after its MATCH expression's.
        let userBinds: [String]
        switch userSource {
        case .index:
            userSelect = "SELECT rowid AS docrowid, bm25(user_content) AS score FROM user_content WHERE user_content MATCH ?"
            userBinds = []
        case .attachedStore(let userId):
            userSelect = """
                SELECT dc.rowid AS docrowid, bm25(us.user_search) AS score \
                FROM \(attachedUserStoreSchema).user_search us \
                JOIN document_cache dc ON dc.volume_id = us.volume_id AND dc.document_id = us.document_id \
                WHERE us.user_search MATCH ? AND us.user_id = ?
                """
            userBinds = [userId]
        }
        switch (corpusMatch, userContentMatch) {
        case (nil, nil):
            throw FTS5Error.emptyQuery
        case (let corpus?, nil):
            return ("WITH merged(docrowid, score) AS (\(corpusSelect))", [corpus])
        case (nil, let user?) where userSource == .index:
            return ("WITH merged(docrowid, score) AS (\(userSelect))", [user])
        case (nil, let user?):
            // Materialized, so that `bm25` is computed where its table is matched: SQLite would
            // otherwise flatten the select into the grouping, and FTS5 refuses `bm25` inside an
            // aggregate ("unable to use function bm25 in the requested context"). The two halves'
            // `UNION ALL` below is never flattened so.
            return ("""
                WITH user_matches AS MATERIALIZED (\(userSelect)),
                merged(docrowid, score) AS (SELECT docrowid, MIN(score) FROM user_matches GROUP BY docrowid)
                """, [user] + userBinds)
        case (let corpus?, let user?):
            let sql = """
                WITH merged(docrowid, score) AS (
                  SELECT docrowid, MIN(score) FROM (
                    \(corpusSelect)
                    UNION ALL
                    \(userSelect)
                  ) GROUP BY docrowid
                )
                """
            return (sql, [corpus, user] + userBinds)
        }
    }

    /// The select-list expression a row's tags are read by, and its binds (S17a).
    ///
    /// From the index, `document_cache.user_tag_ids`, as the column holds them. From an attached store,
    /// the user's assignments of the row's document, each tag once, its id in uppercase, sorted and
    /// joined by a space, or NULL for none: the column's value as `DocumentTagAssignment`'s reconcile
    /// writes it from the same assignments.
    private static func rowTagsColumn(_ userSource: SearchUserSource) -> (sql: String, binds: [String]) {
        switch userSource {
        case .index:
            return ("dc.user_tag_ids", [])
        case .attachedStore(let userId):
            return ("""
                (SELECT group_concat(id, ' ') FROM (\
                SELECT DISTINCT upper(ta.tag_id) AS id FROM \(attachedUserStoreSchema).tag_assignments ta \
                WHERE ta.user_id = ? AND ta.volume_id = dc.volume_id AND ta.document_id = dc.document_id \
                ORDER BY id)) AS user_tag_ids
                """, [userId])
        }
    }

    /// The key set an attached store's assignments of one tag make, for a condition on a `document_cache`
    /// row: `(dc.volume_id, dc.document_id) IN (…)`, whose binds are the user and the tag (S17a).
    ///
    /// A tag matches an assignment whatever the case of either id's ASCII letters, as the index's
    /// condition, a `LIKE`, matches its column. The subquery reads nothing of the row, so SQLite runs it
    /// once a statement and tests each row's key against its answer.
    private static let attachedTagKeysCondition = """
        (dc.volume_id, dc.document_id) IN (\
        SELECT ta.volume_id, ta.document_id FROM \(attachedUserStoreSchema).tag_assignments ta \
        WHERE ta.user_id = ? AND ta.tag_id = ? COLLATE NOCASE)
        """

    /// The exact-word filter's columns that hold a researcher's text, `SearchService.exactColumns(for:)`'s
    /// two besides the corpus's four: `document_cache`'s in the index, and `user_search`'s, of the same
    /// names, in an attached store.
    private static let userTextColumns: Set<String> = ["summary_text", "note_text"]

    // MARK: - Facet Aggregation (R-1a)

    /// Breaks the current match down by year, volume, person, document type and archival
    /// provenance — entirely in SQL, over the whole match (R-1).
    ///
    /// ## The one rule that makes this affordable
    /// The match set is materialised **once** into a TEMP table with an
    /// `INTEGER PRIMARY KEY`, and every aggregate is driven `FROM` that table outward, with
    /// `CROSS JOIN` pinning the order.
    ///
    /// Measured against the real 6.3 GB store, and stated precisely because the temptation
    /// to overclaim here is strong:
    ///
    /// - Driving from the match set is what matters. `SCAN ms / SEARCH dc USING INTEGER
    ///   PRIMARY KEY` over a 350-match query costs **0.001 s**. Written the other way —
    ///   `FROM document_cache dc WHERE dc.rowid IN (…)` — the planner picks `SCAN dc`, reads
    ///   the whole 1.8 GB table, and the same 350 matches cost **11.07 s**.
    /// - `CROSS JOIN` is **not** what rescues that. Given `FROM temp.facet_mset ms JOIN
    ///   document_cache dc`, SQLite already picks the right order on the real store at 350
    ///   matches — verified. What `CROSS JOIN` buys is that the choice stops depending on
    ///   table statistics: on a twelve-document test fixture the planner picks the *reverse*
    ///   order (`SCAN dc / SEARCH ms`), correctly, because at that size scanning dc's
    ///   covering index is cheaper. A facet panel's cost should not vary with how the
    ///   planner currently feels about row counts, so the order is pinned.
    ///
    /// `EXPLAIN QUERY PLAN` is the acceptance criterion rather than a stopwatch: on a small
    /// fixture both shapes are instant, and only the plan says which was chosen. Note that
    /// the plan names *aliases* — `SCAN dc`, not `SCAN document_cache` — which is what made
    /// an earlier version of the test vacuous.
    ///
    /// ## Whole match, not the page
    /// Decision R-1-2. The result list is capped (1,000 iOS / 7,500 macOS); these counts are
    /// not. Callers must say so rather than let the two numbers be read as one.
    ///
    /// - Parameters:
    ///   - request: which sections to compute, and the per-section row limit. Sections are
    ///     computed lazily per decision R-1-1, so a caller asks for what it is about to show.
    /// - Returns: the breakdown, with every truncation and coverage gap stated.
    func resultSetFacets(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        request: FacetRequest,
        joinedMaterializationForParity: Bool = false,
        documentKeys: [(volumeId: String, documentId: String)]? = nil
    ) throws -> ResultSetFacets {
        // **The whole semantic-facet feature is this one branch** (#1193 follow-up). Every section
        // below aggregates `temp.facet_mset`, a table of document rowids — nothing downstream knows
        // or cares how those rowids were chosen. So a meaning search, which has no FTS match to
        // materialise, supplies its ranked result keys instead and gets facets computed by the
        // SAME emitter: identical joins, identical grouping, identical bounds. A second
        // implementation for "facets over a key set" would have been a second thing to drift.
        let matchCount = try documentKeys.map { try materializeKeySet($0) }
            ?? materializeMatchSet(
                corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
                joinedMaterializationForParity: joinedMaterializationForParity)
        defer { try? auxExec("DROP TABLE IF EXISTS temp.facet_mset") }
        guard matchCount > 0 else { return .empty() }

        var bounds: [FacetSection: FacetBound] = [:]
        let limit = max(1, request.limitPerSection)

        func section(
            _ kind: FacetSection, sql: String, distinctSQL: String,
            label: (String) -> String = { $0 }
        ) throws -> [FacetBucket] {
            guard request.sections.contains(kind) else { return [] }
            let buckets = try facetBuckets(sql: sql, limit: limit, label: label)
            let distinct = try scalar(distinctSQL)
            bounds[kind] = FacetBound(shown: buckets.count, total: distinct)
            return buckets
        }

        // Years. `substr(date_iso, 1, 4)` rather than a date function so the index on
        // `date_iso` stays usable and undated rows stay excludable.
        let years = try section(
            .years,
            sql: """
                SELECT substr(dd.date_iso, 1, 4) AS k, COUNT(*) AS c
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                WHERE dd.date_iso IS NOT NULL AND dd.date_iso <> ''
                GROUP BY k ORDER BY k DESC
                """,
            distinctSQL: """
                SELECT COUNT(DISTINCT substr(dd.date_iso, 1, 4))
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                WHERE dd.date_iso IS NOT NULL AND dd.date_iso <> ''
                """)

        // Undated documents appear in no year bucket, so a histogram whose bars sum to less
        // than the match would otherwise be unexplained.
        let undated = request.sections.contains(.years)
            ? try scalar("""
                SELECT COUNT(*)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                WHERE dd.date_iso IS NULL OR dd.date_iso = ''
                """)
            : 0

        let volumes = try section(
            .volumes,
            sql: """
                SELECT dc.volume_id AS k, COUNT(*) AS c
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                GROUP BY k ORDER BY c DESC, k ASC
                """,
            distinctSQL: """
                SELECT COUNT(DISTINCT dc.volume_id)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                """)

        // People resolve through the cross-corpus rollup so one person is not split across
        // name variants. `COUNT(DISTINCT …)` because a document may mention several refs
        // that roll up to the same person.
        let people = try section(
            .people,
            sql: """
                SELECT CAST(prm.rollup_id AS TEXT) AS k,
                       COUNT(DISTINCT dc.rowid) AS c,
                       COALESCE(pr.canonical_name, '') AS lbl
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN person_mentions pm
                    ON pm.volume_id = dc.volume_id AND pm.document_id = dc.document_id
                CROSS JOIN person_rollup_member prm
                    ON prm.volume_id = pm.volume_id AND prm.ref = pm.person_ref
                LEFT JOIN person_rollup pr ON pr.rollup_id = prm.rollup_id
                GROUP BY k ORDER BY c DESC, lbl ASC
                """,
            distinctSQL: """
                SELECT COUNT(DISTINCT prm.rollup_id)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN person_mentions pm
                    ON pm.volume_id = dc.volume_id AND pm.document_id = dc.document_id
                CROSS JOIN person_rollup_member prm
                    ON prm.volume_id = pm.volume_id AND prm.ref = pm.person_ref
                """)

        let documentTypes = try section(
            .documentType,
            sql: """
                SELECT CAST(dc.is_editorial_note AS TEXT) AS k, COUNT(*) AS c
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                GROUP BY k ORDER BY c DESC
                """,
            distinctSQL: """
                SELECT COUNT(DISTINCT dc.is_editorial_note)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                """)

        // Archival provenance (#2224): the categories Browse ▸ Archives names, each a stored citation form read with its
        // repository, since the one form `structured` is a presidential library, the CIA or the National Archives.
        // Until #2224 this grouped the form alone and printed it, so the panel listed `decimal` and `lot_file`.
        let provenance: [FacetBucket]
        if request.sections.contains(.provenance) {
            let all = try provenanceFacetBuckets()
            provenance = Array(all.prefix(limit))
            bounds[.provenance] = FacetBound(shown: provenance.count, total: all.count)
        } else {
            provenance = []
        }

        // Two coverage denominators, not one — see `ProvenanceCoverage`.
        var coverage = ProvenanceCoverage(parsed: 0, withRecordGroup: 0, matchCount: matchCount)
        if request.sections.contains(.provenance) {
            coverage = ProvenanceCoverage(
                parsed: try scalar("""
                    SELECT COUNT(DISTINCT dc.rowid)
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    CROSS JOIN document_sources ds
                        ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                    """),
                withRecordGroup: try scalar("""
                    SELECT COUNT(DISTINCT dc.rowid)
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    CROSS JOIN document_sources ds
                        ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                    WHERE ds.record_group IS NOT NULL AND ds.record_group <> ''
                    """),
                matchCount: matchCount)
        }

        // Subjects (#308). `document_subjects` already holds one row per (document, bucket) — the
        // de-duplication happens at population — so `COUNT(*)` counts DOCUMENTS here, the same unit
        // every other section counts. Joined on (volume_id, document_id) rather than the rowid for
        // the reason the schema comment gives: VACUUM renumbers `document_cache.rowid`.
        // Touched only when the section was asked for: the subject index forces a 6 MB JSON decode
        // on first access, and a facet computation for Years must not pay it.
        let subjectVocabulary = request.sections.contains(.subjects)
            ? resources.documentSubjects()?.bucketVocabulary : nil
        let subjects = try section(
            .subjects,
            sql: """
                SELECT CAST(dsu.bucket AS TEXT) AS k, COUNT(*) AS c
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN document_subjects dsu
                    ON dsu.volume_id = dc.volume_id AND dsu.document_id = dc.document_id
                GROUP BY k ORDER BY c DESC, dsu.bucket ASC
                """,
            distinctSQL: """
                SELECT COUNT(DISTINCT dsu.bucket)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN document_subjects dsu
                    ON dsu.volume_id = dc.volume_id AND dsu.document_id = dc.document_id
                """,
            // Degrades to the bare id rather than dropping the row: a bucket the vocabulary cannot
            // name is a digest mismatch, which is a thing to SEE, not to hide.
            label: { key in
                guard let id = Int(key), let label = subjectVocabulary?.label(at: id) else { return key }
                return label
            })
        // "Has the table been written at all", asked separately from "how many matches carry a
        // subject" — a zero coverage means one thing when the table is populated and something
        // completely different when it is not.
        let subjectsPrepared = try !request.sections.contains(.subjects)
            || scalar("SELECT COUNT(*) FROM document_subject_volumes LIMIT 1") > 0
        let subjectCoverage = request.sections.contains(.subjects)
            ? try scalar("""
                SELECT COUNT(DISTINCT dc.rowid)
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                CROSS JOIN document_subjects dsu
                    ON dsu.volume_id = dc.volume_id AND dsu.document_id = dc.document_id
                """)
            : 0

        return ResultSetFacets(
            matchCount: matchCount, years: years, undatedCount: undated,
            volumes: volumes, people: people, documentTypes: documentTypes,
            provenance: provenance, provenanceCoverage: coverage,
            subjects: subjects, subjectCoverage: subjectCoverage,
            subjectsPrepared: subjectsPrepared, bounds: bounds)
    }

    /// Counts how many documents in the current match carry each of `tagIds`.
    ///
    /// Deliberately **not** a `FacetSection`. The facet panel exists to triage dimensions too
    /// long to read — 552 volumes, 14,615 person rollups — and user tags are the opposite
    /// problem: measured on the real store, 67 of 316,839 documents carry a tag (0.021%), so a
    /// permanent seventh section would render "Nothing to break down here" for almost every
    /// query and teach the researcher the dimension is broken. These counts belong on the
    /// filter sheet's existing My Tags toggles, which appear only when opened and already
    /// perform the narrowing.
    ///
    /// ## Two rules, both settled by measurement rather than reasoning
    /// **The empty-string guard is what makes it affordable.** Because 99.98% of rows have no
    /// tags, `WHERE user_tag_ids <> ''` removes all string work for almost every seek. With
    /// it, cost is 0.18 s over a 195,519-document match — parity with the shipped Volumes
    /// aggregate's 0.19 s — and **flat in tag count** (500 tags measured at the same 0.18 s).
    /// Without it, 100 tags cost 1.74 s.
    ///
    /// **`COUNT(DISTINCT)` is not optional.** 14 of the 67 tagged rows on the real store repeat
    /// an id inside one string, so `COUNT(*)` reported 25 for a tag the shipped filter matches
    /// on 22 documents. `people` and `provenance` already count distinct for the same reason.
    ///
    /// Keys come from the caller's live `UserTag` list, not from the column, so a stale id
    /// left in `user_tag_ids` can never produce a phantom row.
    ///
    /// The tags are read where `filters.userSource` says (S17a), on either route, the result keys' too,
    /// which applies none of the other filters: the index's column, or the user's assignments in an
    /// attached store (`userTagCountsStatement(tagCount:userSource:)`).
    ///
    /// - Returns: counts keyed by tag-id string. Tags matching nothing are omitted.
    func userTagCounts(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        tagIds: [String],
        joinedMaterializationForParity: Bool = false,
        documentKeys: [(volumeId: String, documentId: String)]? = nil
    ) throws -> [String: Int] {
        guard !tagIds.isEmpty else { return [:] }
        // #1310, the same one branch `resultSetFacets` took at #1193: the counting below reads
        // `temp.facet_mset`, a table of rowids, and does not care how they were chosen. A meaning
        // search has no FTS match to materialise, so it supplies its ranked result keys and is
        // counted by the SAME emitter. Before this, the loader rebuilt a keyword AND from the
        // typed question and counted tags over it — a third set, neither the results on screen
        // nor the corpus, under a caption that said "documents in your current results".
        //
        // The keys arrive ALREADY FILTERED: the semantic backend intersects its top hits with
        // `filterKeySet` before they become results, so `filters` is deliberately not applied
        // again on this path.
        let matchCount = try documentKeys.map { try materializeKeySet($0) }
            ?? materializeMatchSet(
                corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
                joinedMaterializationForParity: joinedMaterializationForParity)
        defer { try? auxExec("DROP TABLE IF EXISTS temp.facet_mset") }
        guard matchCount > 0 else { return [:] }

        let (sql, sourceBinds) = Self.userTagCountsStatement(tagCount: tagIds.count, userSource: filters.userSource)
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (index, value) in (tagIds + sourceBinds).enumerated() {
            sqlite3_bind_text(stmt, Int32(index + 1), value, -1, SQLITE_TRANSIENT_IP)
        }
        var counts: [String: Int] = [:]
        while try auxStep(stmt) {
            guard let key = auxColumnString(stmt, 0) else { continue }
            counts[key] = Int(sqlite3_column_int64(stmt, 1))
        }
        return counts
    }

    /// The tag-count aggregate over `temp.facet_mset` for `tagCount` tags, whose ids are its first binds,
    /// and the binds that follow them (S17a).
    ///
    /// From the index, each matched row's `user_tag_ids`, driven from the match. From an attached store,
    /// the user's assignments of the tags, driven from them, each joined to its document's row and then
    /// to the match: a user's assignments are a few, where a match can be most of the index. An
    /// assignment counts for a tag whatever the case of either id's ASCII letters, as the column's
    /// `LIKE` counts it, and `COUNT(DISTINCT)` counts a document once however many of its assignments
    /// name the tag.
    private static func userTagCountsStatement(
        tagCount: Int, userSource: SearchUserSource
    ) -> (sql: String, binds: [String]) {
        let values = (0..<tagCount).map { _ in "(?)" }.joined(separator: ",")
        switch userSource {
        case .index:
            return ("""
                WITH tv(id) AS (VALUES \(values))
                SELECT tv.id AS k, COUNT(DISTINCT ms.docrowid) AS c
                FROM temp.facet_mset ms
                CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                JOIN tv ON (' ' || dc.user_tag_ids || ' ') LIKE ('% ' || tv.id || ' %')
                WHERE dc.user_tag_ids IS NOT NULL AND dc.user_tag_ids <> ''
                GROUP BY k
                """, [])
        case .attachedStore(let userId):
            return ("""
                WITH tv(id) AS (VALUES \(values))
                SELECT tv.id AS k, COUNT(DISTINCT ms.docrowid) AS c
                FROM \(attachedUserStoreSchema).tag_assignments ta
                JOIN tv ON ta.tag_id = tv.id COLLATE NOCASE
                CROSS JOIN document_cache dc ON dc.volume_id = ta.volume_id AND dc.document_id = ta.document_id
                CROSS JOIN temp.facet_mset ms ON ms.docrowid = dc.rowid
                WHERE ta.user_id = ?
                GROUP BY k
                """, [userId])
        }
    }

    /// `EXPLAIN QUERY PLAN` for the tag-count aggregate, so a test can assert its drive order
    /// against the same three rules the facet sections are held to.
    func userTagCountPlanForTesting(tagIds: [String], userSource: SearchUserSource = .index) throws -> String {
        // The plan does not depend on the bound values, so a scratch match set is enough.
        try auxExec("DROP TABLE IF EXISTS temp.facet_mset")
        try auxExec("CREATE TEMP TABLE facet_mset (docrowid INTEGER PRIMARY KEY)")
        defer { try? auxExec("DROP TABLE IF EXISTS temp.facet_mset") }
        return try queryPlanForTesting(Self.userTagCountsStatement(tagCount: tagIds.count, userSource: userSource).sql)
    }

    /// Materialises an explicit set of document keys into `temp.facet_mset`, for a result set that
    /// was not produced by an FTS match at all.
    ///
    /// **A meaning search ranks by embedding similarity and has no MATCH**, so before this existed
    /// the facet panel aggregated the *keyword* interpretation of the query text — 471 documents
    /// counted beside a list of 100 (#1193). It now hands over the keys it actually returned.
    ///
    /// Each key is a rowid seek: `document_cache` is `PRIMARY KEY (volume_id, document_id)`, which
    /// SQLite backs with an automatic unique index, so a hundred keys are a hundred index lookups
    /// rather than a scan of 316,839 rows. `INSERT OR IGNORE` because the count must be of distinct
    /// documents even if a caller repeats one.
    ///
    /// **No filters are applied here, and that is not an omission.** The keys arrive already
    /// filtered — `SemanticSearchBackend.run` intersects its hits with `filterKeySet(parameters:)`
    /// before returning — so re-applying them would be a second pass over a set that has already
    /// had it. This is also why a facet count predicts what narrowing yields: the backend takes the
    /// global top-N and *then* filters, so narrowing to a bucket returns exactly that bucket's
    /// documents rather than re-ranking into a different set.
    private func materializeKeySet(
        _ keys: [(volumeId: String, documentId: String)]
    ) throws -> Int {
        try auxExec("DROP TABLE IF EXISTS temp.facet_mset")
        try auxExec("CREATE TEMP TABLE facet_mset (docrowid INTEGER PRIMARY KEY)")
        guard !keys.isEmpty else { return 0 }

        let stmt = try auxPrepare("""
            INSERT OR IGNORE INTO temp.facet_mset(docrowid)
            SELECT rowid FROM document_cache WHERE volume_id = ? AND document_id = ?
            """)
        defer { sqlite3_finalize(stmt) }
        for key in keys {
            sqlite3_reset(stmt)
            sqlite3_bind_text(stmt, 1, key.volumeId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(stmt, 2, key.documentId, -1, SQLITE_TRANSIENT_IP)
            _ = try auxStep(stmt)
        }
        // Counted from the table, not from `keys.count`: a key the index does not hold — a volume
        // removed since the search ran — must not be counted as a document the facets describe.
        return try scalar("SELECT COUNT(*) FROM temp.facet_mset")
    }

    /// Materialises the current match into `temp.facet_mset(docrowid INTEGER PRIMARY KEY)`
    /// and returns its size.
    ///
    /// `INTEGER PRIMARY KEY` makes `docrowid` the table's rowid, so every aggregate's join
    /// back to `document_cache` is a rowid seek. `temp_store=MEMORY` is already set
    /// (`setupDatabase`), so this never touches disk.
    private func materializeMatchSet(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters,
        joinedMaterializationForParity: Bool = false
    ) throws -> Int {
        try auxExec("DROP TABLE IF EXISTS temp.facet_mset")
        try auxExec("CREATE TEMP TABLE facet_mset (docrowid INTEGER PRIMARY KEY)")

        guard let (sql, binds) = try Self.materializeMatchSetSQL(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            joinedMaterializationForParity: joinedMaterializationForParity)
        else { return 0 }

        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, bind) in binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
        }
        guard try auxStep(stmt) || true else { return 0 }
        return try scalar("SELECT COUNT(*) FROM temp.facet_mset")
    }

    /// The statement `materializeMatchSet` runs, split out so a test can explain the real one
    /// rather than a hand-written approximation of it.
    ///
    /// Returns `nil` for the one case that runs no statement at all: a filter-only search with no
    /// filters, which would be the whole corpus rather than a result set.
    private static func materializeMatchSetSQL(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters,
        joinedMaterializationForParity: Bool
    ) throws -> (sql: String, binds: [String])? {
        let sql: String
        let binds: [String]
        if corpusMatch == nil, userContentMatch == nil {
            // Filter-only search (a person or subject filter with no terms). Mirrors
            // `searchDocuments`' filter-only path; an unfiltered filter-only query would be
            // the whole corpus, which is not a result set.
            let clause = Self.filterConditions(filters, gateByKeyForParity: joinedMaterializationForParity)
            guard !clause.whereClause.isEmpty else { return nil }
            sql = """
                INSERT INTO temp.facet_mset(docrowid)
                SELECT dc.rowid
                FROM document_cache dc
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(clause.whereClause)
                """
            binds = clause.binds
            return (sql, binds)
        }
        // The gate reads the match's rowid (#1577 lane 4, decision 53), as in `searchDocuments`. The
        // parity shape keeps the key test it replaced, so that it is the shape before both changes.
        let clause = Self.filterConditions(filters, gateRowid: "m.docrowid",
                                           gateByKeyForParity: joinedMaterializationForParity)
        let whereClause = clause.whereClause
        let filterBinds = clause.binds
        if !clause.readsRowColumns, !joinedMaterializationForParity {
            // UNFILTERED MATCH, OR A DOCUMENT GATE ALONE — the joins are pure cost, so drop them.
            //
            // `dc.rowid` in the joined shape below is `m.docrowid` by construction, and with no
            // WHERE clause neither join can influence which rows land in the match set. Both joins
            // therefore contribute nothing but work:
            //
            //  - The INNER JOIN cannot drop a row. Both FTS tables are `content='document_cache',
            //    content_rowid='rowid'` with the full trigger set, so an FTS rowid with no content
            //    row cannot exist. Measured on the owner's index: document_cache 316,839,
            //    frus_documents_docsize 316,839, and zero FTS rowids without a content row.
            //  - The LEFT JOIN cannot fan out. `document_dates` is `PRIMARY KEY (volume_id,
            //    document_id)` with zero duplicate keys measured — and dropping it removes the
            //    possibility entirely rather than relying on it.
            //
            // The cost is stated as a property rather than a ratio, because a ratio here is a
            // statement about the page cache rather than about the query: the joined shape performs
            // one rowid seek into a 6.3 GB table for every matched row, so it is cache-dependent and
            // unbounded — measured on the same machine and statement at 4.70 s cold and 0.25 s warm
            // for 195,519 rows. The joinless shape reads only the FTS postings and measured 0.05 s
            // every round, of which ~0.03 s is process start. This matters most where the cache is
            // least likely to hold those pages, which is iOS.
            //
            // This is the DEFAULT path, not a corner: an unfiltered search over the whole corpus is
            // what the facet panel and the tag counts see before the researcher narrows anything.
            //
            // A document gate alone joins nothing either (#1577 lane 4): it reads `m.docrowid`, so a
            // facet over a keyword search inside a working corpus is not one row lookup for each row
            // the words match across the corpus.
            let (matchCTE, matchBinds) = try Self.matchCTE(
                corpusMatch: corpusMatch, userContentMatch: userContentMatch, userSource: filters.userSource)
            sql = """
                \(matchCTE)
                INSERT INTO temp.facet_mset(docrowid)
                SELECT m.docrowid FROM merged m
                \(whereClause)
                """
            binds = matchBinds + filterBinds
        } else {
            let (matchCTE, matchBinds) = try Self.matchCTE(
                corpusMatch: corpusMatch, userContentMatch: userContentMatch, userSource: filters.userSource)
            // The filters live here, in phase one, exactly as in `searchDocuments` — a facet
            // must describe the set the researcher is actually looking at.
            //
            // Every condition `filterConditions` can emit but the document gate references `dc.` or
            // `dd.` (the gate reads `m.docrowid` since #1577 lane 4), and every one changes which
            // rows match, so none may be deferred to a later pass.
            // A filter applied after the match set is built would describe a different set than the
            // researcher is looking at, silently.
            sql = """
                \(matchCTE)
                INSERT INTO temp.facet_mset(docrowid)
                SELECT dc.rowid
                FROM merged m
                JOIN document_cache dc ON dc.rowid = m.docrowid
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                \(whereClause)
                """
            binds = matchBinds + filterBinds
        }
        return (sql, binds)
    }

    /// Runs a facet aggregate, returning at most `limit` buckets.
    ///
    /// The statement must select `(key, count)` and may select a third label column.
    private func facetBuckets(
        sql: String, limit: Int, label: (String) -> String
    ) throws -> [FacetBucket] {
        let stmt = try auxPrepare("\(sql) LIMIT \(limit)")
        defer { sqlite3_finalize(stmt) }
        var buckets: [FacetBucket] = []
        while try auxStep(stmt) {
            guard let key = auxColumnString(stmt, 0) else { continue }
            let count = Int(sqlite3_column_int64(stmt, 1))
            let explicit = sqlite3_column_count(stmt) > 2 ? auxColumnString(stmt, 2) : nil
            let text = (explicit?.isEmpty == false) ? explicit! : label(key)
            buckets.append(FacetBucket(key: key, label: text, count: count))
        }
        return buckets
    }

    /// The match's source notes by stored citation form and repository, the pairs Archival provenance's rows are folded
    /// from (#2224). Driven from the match set, as every facet aggregate is.
    ///
    /// A document has one `document_sources` row, its primary key being the document, so a pair counts documents and a
    /// category's count is the sum of its pairs'.
    static let provenanceFacetSQL = """
        SELECT ds.citation_era AS era, ds.repository AS repo, COUNT(DISTINCT dc.rowid) AS c
        FROM temp.facet_mset ms
        CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
        CROSS JOIN document_sources ds
            ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
        GROUP BY era, repo
        """

    /// Archival provenance's rows (#2224): the match's documents by `SourceProvenanceCategory`, each keyed by the
    /// category's raw value and labelled by its ``SourceProvenanceCategory/displayName``, the name Browse ▸ Archives
    /// gives it. Most documents first, and a tie in the order the series' charts list the categories
    /// (``SourceProvenanceCategory/ordered``).
    ///
    /// Folded here by ``SourceProvenanceCategory/from(citationEra:repository:)``, the rule Your Library's cards and the
    /// Archives Visit packet read, rather than spelt a second time in SQL. A form the rule doesn't know is
    /// ``SourceProvenanceCategory/unrecognized``, as it is there, so no note drops out of the count.
    ///
    /// - Returns: Every category the match's notes fall in.
    private func provenanceFacetBuckets() throws -> [FacetBucket] {
        let stmt = try auxPrepare(Self.provenanceFacetSQL)
        defer { sqlite3_finalize(stmt) }
        var counts: [SourceProvenanceCategory: Int] = [:]
        while try auxStep(stmt) {
            guard let era = auxColumnString(stmt, 0) else { continue }
            let category = SourceProvenanceCategory.from(citationEra: era, repository: auxColumnString(stmt, 1))
            counts[category, default: 0] += Int(sqlite3_column_int64(stmt, 2))
        }
        let order = SourceProvenanceCategory.ordered
        return counts
            .sorted { $0.value != $1.value
                ? $0.value > $1.value
                : (order.firstIndex(of: $0.key) ?? order.count) < (order.firstIndex(of: $1.key) ?? order.count) }
            .map { FacetBucket(key: $0.key.rawValue, label: $0.key.displayName, count: $0.value) }
    }

    /// A single-value `SELECT`, for counts and cardinalities.
    private func scalar(_ sql: String) throws -> Int {
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        guard try auxStep(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    /// `EXPLAIN QUERY PLAN` for every facet aggregate, so a test can assert the drive order
    /// rather than time it.
    ///
    /// Exposed because the acceptance criterion for this work is the plan: a fixture small
    /// enough to run in a test suite cannot distinguish a rowid seek from a 1.8 GB scan.
    func facetQueryPlansForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters
    ) throws -> [FacetSection: String] {
        _ = try materializeMatchSet(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters)
        defer { try? auxExec("DROP TABLE IF EXISTS temp.facet_mset") }

        var plans: [FacetSection: String] = [:]
        for kind in FacetSection.allCases {
            // Re-derive each section's SQL by asking for it alone and capturing the plan of
            // its bucket statement. Kept deliberately close to `resultSetFacets`' own text.
            let sql: String
            switch kind {
            case .years:
                sql = """
                    SELECT substr(dd.date_iso, 1, 4) AS k, COUNT(*) AS c
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    CROSS JOIN document_dates dd
                        ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                    WHERE dd.date_iso IS NOT NULL AND dd.date_iso <> ''
                    GROUP BY k ORDER BY k DESC
                    """
            case .volumes:
                sql = """
                    SELECT dc.volume_id AS k, COUNT(*) AS c
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    GROUP BY k ORDER BY c DESC, k ASC
                    """
            case .people:
                sql = """
                    SELECT CAST(prm.rollup_id AS TEXT) AS k, COUNT(DISTINCT dc.rowid) AS c
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    CROSS JOIN person_mentions pm
                        ON pm.volume_id = dc.volume_id AND pm.document_id = dc.document_id
                    CROSS JOIN person_rollup_member prm
                        ON prm.volume_id = pm.volume_id AND prm.ref = pm.person_ref
                    GROUP BY k ORDER BY c DESC
                    """
            case .documentType:
                sql = """
                    SELECT CAST(dc.is_editorial_note AS TEXT) AS k, COUNT(*) AS c
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    GROUP BY k ORDER BY c DESC
                    """
            case .provenance:
                // The statement itself (#2224): its rows are folded in Swift, so there is no copy of it to keep close.
                sql = Self.provenanceFacetSQL
            case .subjects:
                sql = """
                    SELECT CAST(dsu.bucket AS TEXT) AS k, COUNT(*) AS c
                    FROM temp.facet_mset ms
                    CROSS JOIN document_cache dc ON dc.rowid = ms.docrowid
                    CROSS JOIN document_subjects dsu
                        ON dsu.volume_id = dc.volume_id AND dsu.document_id = dc.document_id
                    GROUP BY k ORDER BY c DESC, dsu.bucket ASC
                    """
            }
            plans[kind] = try queryPlanForTesting(sql)
        }
        return plans
    }

    // MARK: - Test Hooks (Q-M2)

    /// Runs `searchDocuments` in its pre-R-3a single-phase shape, so a test can assert the
    /// two-phase rewrite returns byte-identical rows in identical order.
    ///
    /// Not used by the app. Output parity is R-3a's acceptance criterion, and "the rows are the
    /// same" is a claim about SQLite's join and ordering behaviour that deserves an equivalence
    /// test rather than a reviewer's eye — particularly for ties, where the two shapes could
    /// legitimately disagree if the rewrite did not carry an explicit ordinal.
    /// The query plan of the statement `materializeMatchSet` really runs.
    ///
    /// Not used by the app. Output parity cannot detect the dropped joins being re-added — the
    /// answer is identical either way — so the plan is the only mechanical guard on the
    /// optimisation itself.
    func materializeMatchSetPlanForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters,
        joinedMaterializationForParity: Bool = false
    ) throws -> String {
        guard let (sql, _) = try Self.materializeMatchSetSQL(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            joinedMaterializationForParity: joinedMaterializationForParity)
        else { return "" }
        // The statement is an INSERT into the temp table, so the table has to exist for SQLite to
        // parse it — creating it here keeps the explained SQL byte-identical to the one that runs.
        try auxExec("DROP TABLE IF EXISTS temp.facet_mset")
        try auxExec("CREATE TEMP TABLE facet_mset (docrowid INTEGER PRIMARY KEY)")
        defer { try? auxExec("DROP TABLE IF EXISTS temp.facet_mset") }
        return try queryPlanForTesting(sql)
    }

    /// The pre-optimisation facet materialisation, kept solely so a test can assert the optimised
    /// one produces identical facets.
    ///
    /// Not used by the app. "Dropping these joins cannot change the answer" is a claim about
    /// SQLite's external-content invariants, and a claim like that is worth asserting against the
    /// real emitter rather than against a reviewer's reading. Do not delete as dead code. Since
    /// #1577 lane 4 it also renders a document gate as the key test it was, so it is the shape from
    /// before both changes.
    func resultSetFacetsJoinedMaterializationForTesting(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        request: FacetRequest
    ) throws -> ResultSetFacets {
        try resultSetFacets(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                            filters: filters, request: request,
                            joinedMaterializationForParity: true)
    }

    /// The pre-optimisation shape behind the filter sheet's My Tags counts. See
    /// ``resultSetFacetsJoinedMaterializationForTesting(corpusMatch:userContentMatch:filters:request:)``
    /// — this is the second production caller of the same materialisation, and it is here so the
    /// optimisation is not half-tested.
    func userTagCountsJoinedMaterializationForTesting(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        tagIds: [String]
    ) throws -> [String: Int] {
        try userTagCounts(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                          filters: filters, tagIds: tagIds,
                          joinedMaterializationForParity: true)
    }

    func searchDocumentsSinglePhaseForTesting(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        limit: Int,
        offset: Int
    ) throws -> [IndexedSearchRow] {
        try searchDocuments(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                            filters: filters, limit: limit, offset: offset,
                            singlePhaseForParity: true)
    }

    /// `searchDocuments` with the document gate rendered as the key test it replaced, joined for every
    /// matched row (#1577 lane 4, decision 53), kept solely so a test can assert that the rowid gate
    /// returns the same rows in the same order. Not used by the app.
    func searchDocumentsGateByKeyForTesting(
        corpusMatch: String?,
        userContentMatch: String?,
        filters: SearchSQLFilters,
        limit: Int,
        offset: Int
    ) throws -> [IndexedSearchRow] {
        try searchDocuments(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                            filters: filters, limit: limit, offset: offset,
                            gateByKeyForParity: true)
    }

    /// `searchDocumentsCount` with the document gate as the key test it replaced, for the same parity
    /// tests (#1577 lane 4). Not used by the app.
    func searchDocumentsCountGateByKeyForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters
    ) throws -> Int {
        try searchDocumentsCount(corpusMatch: corpusMatch, userContentMatch: userContentMatch,
                                 filters: filters, gateByKeyForParity: true)
    }

    /// The query plan of the statement `searchDocuments` really runs, or `""` for one that runs
    /// nothing (#1577 lane 4).
    ///
    /// Not used by the app. Output parity cannot see a join put back into the ranking phase: the rows
    /// are the same either way, and only the plan says each matched row is looked up again.
    func searchDocumentsPlanForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters,
        limit: Int, offset: Int, gateByKeyForParity: Bool = false
    ) throws -> String {
        guard let (sql, _) = try Self.searchDocumentsStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            limit: limit, offset: offset, singlePhaseForParity: false,
            gateByKeyForParity: gateByKeyForParity)
        else { return "" }
        return try queryPlanForTesting(sql)
    }

    /// The query plan of the statement `documentKeysMatching` really runs, or `""` for one that runs
    /// nothing (#1577 lane 6).
    ///
    /// Not used by the app. The keys are the same whichever way SQLite reads them, so only the plan
    /// can say that a match with no filter is not looked up row by row in `document_cache`.
    func documentKeysMatchingPlanForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters
    ) throws -> String {
        guard let (sql, _) = try Self.documentKeysMatchingStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters)
        else { return "" }
        return try queryPlanForTesting(sql)
    }

    /// The query plan of the statement `searchDocumentsCount` really runs, or `""` for one that runs
    /// nothing (#1577 lane 4). Not used by the app.
    func searchDocumentsCountPlanForTesting(
        corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters,
        gateByKeyForParity: Bool = false
    ) throws -> String {
        guard let (sql, _) = try Self.searchDocumentsCountStatement(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters,
            gateByKeyForParity: gateByKeyForParity)
        else { return "" }
        return try queryPlanForTesting(sql)
    }

    /// The pre-optimisation count shape, kept solely so a test can assert the optimised one
    /// returns the same number.
    ///
    /// Not used by the app. It exists because "dropping this join cannot change the answer"
    /// is a claim about SQLite's external-content invariants, and a claim like that should
    /// be pinned by an equivalence test rather than by a comment.
    func searchDocumentsCountJoinedForTesting(
        corpusMatch: String?, userContentMatch: String?
    ) throws -> Int {
        let (matchCTE, matchBinds) = try Self.matchCTE(
            corpusMatch: corpusMatch, userContentMatch: userContentMatch, userSource: .index)
        let sql = """
            \(matchCTE)
            SELECT COUNT(*)
            FROM merged m
            JOIN document_cache dc ON dc.rowid = m.docrowid
            LEFT JOIN document_dates dd
                ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, bind) in matchBinds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
        }
        guard try auxStep(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    /// The raw `user_tag_ids` value for a document, so a test can assert the column was or
    /// was not disturbed.
    func userTagIdsForTesting(volumeId: String, documentId: String) throws -> String? {
        let stmt = try auxPrepare("""
            SELECT user_tag_ids FROM document_cache
            WHERE volume_id = ? AND document_id = ?
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt) else { return nil }
        return auxColumnString(stmt, 0)
    }

    /// The names of every index on `table`, for tests that assert an index exists.
    func indexNamesForTesting(onTable table: String) throws -> [String] {
        let stmt = try auxPrepare(
            "SELECT name FROM sqlite_master WHERE type='index' AND tbl_name = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, table, -1, SQLITE_TRANSIENT_IP)
        var names: [String] = []
        while try auxStep(stmt) {
            if let raw = sqlite3_column_text(stmt, 0) { names.append(String(cString: raw)) }
        }
        return names
    }

    /// `EXPLAIN QUERY PLAN` output for `sql`, joined into one string.
    ///
    /// The facet work's acceptance criterion is the plan, not a stopwatch: a test fixture
    /// small enough to run fast cannot distinguish a covering index from a full scan, but
    /// the plan says which one SQLite chose.
    func queryPlanForTesting(_ sql: String) throws -> String {
        let stmt = try auxPrepare("EXPLAIN QUERY PLAN \(sql)")
        defer { sqlite3_finalize(stmt) }
        var lines: [String] = []
        while try auxStep(stmt) {
            if let raw = sqlite3_column_text(stmt, 3) { lines.append(String(cString: raw)) }
        }
        return lines.joined(separator: " | ")
    }

    /// What `frus_exact_word` answers on this connection for each of `rows`, in one statement and in their order:
    /// with `wordBound`, every row's word is the statement's one bound value, which the function keeps with the
    /// statement, so each row's must be the first's; without, each row carries its own. Texts are bound with their
    /// whole length, so one may hold a NUL, as no stored text does.
    func exactWordFunctionForTesting(_ rows: [(text: String?, word: String?)], wordBound: Bool) throws -> [Int32] {
        precondition(!rows.isEmpty && (!wordBound || rows.allSatisfy { $0.word == rows[0].word }))
        let values = rows.indices.map { wordBound ? "(\($0), ?)" : "(\($0), ?, ?)" }.joined(separator: ", ")
        let sql = wordBound
            ? "WITH r(i, t) AS (VALUES \(values)) SELECT frus_exact_word(t, :word) FROM r ORDER BY i"
            : "WITH r(i, t, w) AS (VALUES \(values)) SELECT frus_exact_word(t, w) FROM r ORDER BY i"
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var parameter: Int32 = 1
        func bind(_ value: String?) {
            defer { parameter += 1 }
            guard let value else {
                sqlite3_bind_null(stmt, parameter)
                return
            }
            let bytes = Array(value.utf8)
            guard !bytes.isEmpty else {
                sqlite3_bind_text(stmt, parameter, "", 0, SQLITE_TRANSIENT_IP)
                return
            }
            bytes.withUnsafeBytes { raw in
                _ = sqlite3_bind_text(stmt, parameter, raw.baseAddress?.assumingMemoryBound(to: CChar.self),
                                      Int32(raw.count), SQLITE_TRANSIENT_IP)
            }
        }
        for row in rows {
            bind(row.text)
            if !wordBound { bind(row.word) }
        }
        if wordBound { bind(rows[0].word) }
        var answers: [Int32] = []
        while try auxStep(stmt) { answers.append(sqlite3_column_int(stmt, 0)) }
        return answers
    }

    /// Registers `frus_exact_word(text, word)` on `handle`, returning 1 when `text`
    /// contains `word` as a whole token on `unicode61`'s boundaries (Q-3b).
    ///
    /// ## Why a SQL function rather than a Swift filter
    /// The exact-word post-filter has to run inside `searchDocumentsCount`'s `COUNT(*)`,
    /// not just over fetched rows. Filtering in Swift would leave the count reporting the
    /// stemmed superset — a number strictly larger than the result list, shown to a
    /// researcher who is about to publish it. It also keeps `LIMIT`/`OFFSET` pagination
    /// exact, which the whole search path depends on.
    ///
    /// ## Cost
    /// The function only ever runs on rows FTS5 has already matched, so its input is the
    /// stemmed candidate set rather than the corpus. It is declared `SQLITE_DETERMINISTIC`
    /// so SQLite may cache and reorder it, and it short-circuits on empty text.
    ///
    /// The candidate set of a common stem is most of the corpus, so the function reads each
    /// text where SQLite holds it, as UTF-8 bytes up to the first NUL, as `String(cString:)`
    /// read it, and copies none (`ExactWordMatcher.contains(_:inUTF8:)`). The word is a
    /// statement's bound value, the same for every row it reads: it is folded once, into an
    /// `ExactWordMatcher.Word` that SQLite keeps with the statement (`sqlite3_set_auxdata`)
    /// while that argument stays the same, and folded again for a row where it does not.
    /// Over FRUS Explorer 1.0's full index, `=Soviet`'s count and its page, each a pass over
    /// the 58,679 rows its stem matches, took 23 to 28 seconds each on Linux and on a Mac, and
    /// take 0.2 to 0.3 seconds, with the same answers.
    ///
    /// A failure to register is not fatal here — it surfaces as a clear "no such
    /// function" error on the first exact query rather than a silently wrong answer,
    /// which is the right failure direction.
    nonisolated private static func registerExactWordFunction(_ handle: OpaquePointer) {
        let flags = SQLITE_UTF8 | SQLITE_DETERMINISTIC
        sqlite3_create_function_v2(
            handle, "frus_exact_word", 2, flags, nil,
            { context, argc, argv in
                guard argc == 2, let argv else {
                    sqlite3_result_int(context, 0)
                    return
                }
                guard let textPtr = sqlite3_value_text(argv[0]),
                      let wordPtr = sqlite3_value_text(argv[1]) else {
                    // A NULL column (dateline, source_note and the user-text columns are
                    // all nullable) simply does not contain the word.
                    sqlite3_result_int(context, 0)
                    return
                }
                let word: ExactWordMatcher.Word?
                if let kept = sqlite3_get_auxdata(context, 1) {
                    word = Unmanaged<ExactWordArgument>.fromOpaque(kept).takeUnretainedValue().word
                } else {
                    let argument = ExactWordArgument(ExactWordMatcher.Word(String(cString: wordPtr)))
                    // SQLite releases it when it lets it go, which may be at once; `argument` holds it here.
                    sqlite3_set_auxdata(context, 1, Unmanaged.passRetained(argument).toOpaque()) { kept in
                        if let kept { Unmanaged<ExactWordArgument>.fromOpaque(kept).release() }
                    }
                    word = argument.word
                }
                guard let word else {
                    sqlite3_result_int(context, 0)
                    return
                }
                let text = UnsafeBufferPointer(
                    start: textPtr, count: strlen(UnsafeRawPointer(textPtr).assumingMemoryBound(to: CChar.self)))
                sqlite3_result_int(context, ExactWordMatcher.contains(word, inUTF8: text) ? 1 : 0)
            },
            nil, nil, nil
        )
    }

    /// The word `frus_exact_word` looks for, made ready once and kept with a statement by SQLite: nil when the word is
    /// not exactly one token, which no text contains.
    private final class ExactWordArgument {
        let word: ExactWordMatcher.Word?

        init(_ word: ExactWordMatcher.Word?) {
            self.word = word
        }
    }

    /// Runs `statement`, which prepares and steps one search statement on `auxDb`, so that it stops
    /// when the calling task is cancelled (#1680).
    ///
    /// A statement of a task already cancelled is not prepared at all, and one whose task is
    /// cancelled while it runs is stopped by ``SearchStatementStop``'s handler, which the arming
    /// bound here lets act on it, at the handler's next call. A statement that ends before that call
    /// has its answer dropped by the check after it, so a task cancelled at any point before this
    /// returns gets no answer. Each way this throws `CancellationError`, the error a cancelled caller
    /// already expects, never the `SQLITE_INTERRUPT` that stopped the statement.
    private func stoppingWhenCancelled<T>(_ statement: () throws -> T) throws -> T {
        try Task.checkCancellation()
        let answer: T
        do {
            answer = try SearchStatementStop.$isArmed.withValue(true, operation: statement)
        } catch IndexingError.sqliteError(code: SQLITE_INTERRUPT, message: _) where Task.isCancelled {
            throw CancellationError()
        }
        try Task.checkCancellation()
        return answer
    }

    /// A rendered `WHERE` clause, its bind values, and whether it reads the candidate row's own
    /// columns (#1577 lane 4, decision 53).
    struct FilterClause {
        /// The conditions joined by `AND`, or empty when nothing constrains.
        let conditions: String
        /// `WHERE …`, or empty when nothing constrains.
        var whereClause: String { conditions.isEmpty ? "" : "WHERE " + conditions }
        /// The values for the clause's `?`s, in order.
        let binds: [String]
        /// Whether a condition reads `document_cache` (`dc.`) or `document_dates` (`dd.`), so that a
        /// statement driven by the match must join them for each matched row.
        ///
        /// `false` for an empty clause and for one that holds only a document gate: the gate is tested
        /// against the match's own rowid (`filterConditions(_:gateRowid:gateByKeyForParity:)`), so a
        /// search, a count or a facet match set inside a set of documents need not look up every row
        /// the words match, which is what made a common word inside a working corpus take seconds.
        let readsRowColumns: Bool
        /// Whether a condition reads a column of `document_cache` that none of the table's indexes holds
        /// (#1577 lane 6): a user tag's `user_tag_ids`, and the text columns of the exact-word filter.
        /// From an attached store (S17a), a tag and a note's or a summary's text are read by the row's
        /// key, so only the corpus's text columns do.
        ///
        /// Every other condition reads the row's key, its front-matter or editorial-note flag, its date
        /// in `document_dates`, or a table keyed by the row's key, and an index of `document_cache`
        /// holds the first three (`idx_document_cache_facet` and the primary key's). So a statement can
        /// scan those indexes rather than the table and still test them; `documentKeysMatching` does,
        /// where no condition sets this.
        let readsUnindexedColumns: Bool
    }

    /// Renders `filters` to a `WHERE` clause and its bind values.
    ///
    /// Tag conditions wrap the space-separated tag-ID columns in spaces and use
    /// `LIKE '% <id> %'` so each ID matches as a whole token; multiple IDs are
    /// ANDed, mirroring the previous Swift-side `allSatisfy` semantics.
    ///
    /// ## The user half's source (S17a)
    ///
    /// A tag, and a note's or a summary's text under the exact-word filter, are read where
    /// `filters.userSource` says: the index's `document_cache` columns, the text above, or one user's rows
    /// of an attached store, whose key sets the row's key is tested against
    /// (`(dc.volume_id, dc.document_id) IN (…)`): the documents the user's assignments of the tag are on
    /// (`attachedTagKeysCondition`), and the documents whose row of `user_search` holds the word. Each
    /// subquery reads nothing of the row, so SQLite runs it once a statement: the tags' through
    /// `tag_assignments`' rows of the user, the words' over every row of `user_search`, whose `user_id`,
    /// like each unindexed column of an FTS5 table, no index holds, testing the word only in the user's.
    /// A condition tied to each row would scan `user_search` once a row. The corpus's columns are read
    /// as before.
    ///
    /// ## The document gate is a set of rowids (#1577 lane 4, decision 53)
    ///
    /// `documentIds` was rendered as `(dc.volume_id || '/' || dc.document_id) IN (…)`, a test of each
    /// candidate row's key. In a statement driven by the match, that needs `document_cache` joined for
    /// every row the words match, before the gate can discard it: one rowid seek into the index's
    /// largest table for each of a common word's matches across the whole corpus, whatever the size of
    /// the set. Measured on a full index (553 volumes, 318,104 documents, `government` matching 195,778
    /// of them) through `SearchService`, a search inside 327 documents took 6.8 s cold where the same
    /// word across the whole corpus took 0.85 s; on TestFlight build 50 the owner's iPhone took 7.5 s.
    ///
    /// The gate is now the rowids of its members, found through `document_cache`'s primary key (one
    /// index seek a member), and the condition tests `gateRowid`, the expression that names the
    /// candidate's rowid in the statement: `m.docrowid` where the match drives it, `dc.rowid` where
    /// `document_cache` does. Where the gate is the only condition the clause does not read the row
    /// (``FilterClause/readsRowColumns``), and a statement driven by the match drops its joins. Where
    /// other filters need them, SQLite tests the gate at the match's own loop, before the joins.
    ///
    /// A key is split at its first `/`, as `SemanticQuerySearcher` splits one: a volume id holds none,
    /// so a row's key equals a member exactly when its volume and document ids equal the member's two
    /// halves, which is what the old test compared. A member the index does not hold has no rowid and
    /// matches nothing, as before; an empty gate still matches nothing (`1 = 0`).
    ///
    /// - Parameters:
    ///   - filters: The filters to render.
    ///   - gateRowid: The SQL expression for the candidate's `document_cache` rowid.
    ///   - gateByKeyForParity: Renders the gate as the key test it replaced, for the parity tests
    ///     alone (`searchDocumentsGateByKeyForTesting`). Never set in the app.
    /// - Returns: The clause.
    private static func filterConditions(
        _ filters: SearchSQLFilters,
        gateRowid: String = "dc.rowid",
        gateByKeyForParity: Bool = false
    ) -> FilterClause {
        var conditions: [String] = []
        var binds: [String] = []
        // Conditions that read no column of the candidate row: the document gate, and its empty form.
        var rowFreeConditions = 0

        if let vids = filters.volumeIds, !vids.isEmpty {
            let placeholders = vids.map { _ in "?" }.joined(separator: ", ")
            conditions.append("dc.volume_id IN (\(placeholders))")
            binds.append(contentsOf: vids)
        }

        // Chunks a large `"volumeId/documentId"` key set into ≤499-bind `IN`/`NOT IN` groups
        // (SQLite caps bound variables at ~999) and appends the combined condition. `IN` groups
        // OR (match any chunk); `NOT IN` groups AND (excluded from every chunk). Mirrors the
        // chunking the rest of this file uses for unbounded `IN` lists. (#377 Phase 2)
        func appendChunkedKeyCondition(_ ids: [String], op: String, chunkJoin: String) {
            let parts = stride(from: 0, to: ids.count, by: 499).map { start -> String in
                let chunk = Array(ids[start..<min(start + 499, ids.count)])
                let placeholders = chunk.map { _ in "?" }.joined(separator: ", ")
                binds.append(contentsOf: chunk)
                return "(dc.volume_id || '/' || dc.document_id) \(op) (\(placeholders))"
            }
            conditions.append("(" + parts.joined(separator: chunkJoin) + ")")
        }

        // Project History scope (#377 Phase 2): restrict to an explicit `"volumeId/documentId"` set.
        // Contract: `nil` = no document gate (the default). A non-nil array gates to exactly
        // that set — so an *empty* array (a History scope whose project has engaged no documents
        // yet) matches nothing, rather than silently degrading to "search the whole corpus".
        //
        // The members are rowids since #1577 lane 4 (decision 53): see this function's notes. One
        // bind a member, as the key test had, inside a `VALUES` list, which needs no chunking.
        if let docIds = filters.documentIds {
            if docIds.isEmpty {
                conditions.append("1 = 0")
                rowFreeConditions += 1
            } else if gateByKeyForParity {
                appendChunkedKeyCondition(docIds, op: "IN", chunkJoin: " OR ")
            } else {
                let members = docIds.map { _ in "(?)" }.joined(separator: ", ")
                binds.append(contentsOf: docIds)
                conditions.append("""
                    \(gateRowid) IN (
                        SELECT gate.rowid
                        FROM (VALUES \(members)) AS gate_key
                        JOIN document_cache gate
                            ON gate.volume_id = substr(gate_key.column1, 1, instr(gate_key.column1, '/') - 1)
                           AND gate.document_id = substr(gate_key.column1, instr(gate_key.column1, '/') + 1))
                    """)
                rowFreeConditions += 1
            }
        }

        // Project Focus "only new" exclusion (#377 Phase 2b): drop already-engaged documents.
        // Contract: `nil`/empty = exclude nothing (unlike `documentIds`, an empty *exclusion*
        // is a no-op, not "match nothing").
        if let excludeIds = filters.excludeDocumentIds, !excludeIds.isEmpty {
            appendChunkedKeyCondition(excludeIds, op: "NOT IN", chunkJoin: " AND ")
        }

        // #308 subject results facet. Interpolated rather than bound because `binds` is a
        // `[String]` and this is an Int from our own bucket vocabulary, never user text.
        if let bucket = filters.subjectBucket {
            conditions.append("""
                EXISTS (SELECT 1 FROM document_subjects dsu
                        WHERE dsu.volume_id = dc.volume_id
                          AND dsu.document_id = dc.document_id
                          AND dsu.bucket = \(bucket))
                """)
        }

        // #1022 subject-grain narrowing. Same shape as the bucket predicate above and against the
        // parallel table: an EXISTS correlated to `document_cache`, so the PK serves it and no
        // secondary index is wanted. Interpolated for the same reason — an Int from our own
        // vocabulary, never user text.
        if let subject = filters.subjectRef {
            conditions.append("""
                EXISTS (SELECT 1 FROM document_subject_refs dsr
                        WHERE dsr.volume_id = dc.volume_id
                          AND dsr.document_id = dc.document_id
                          AND dsr.subject = \(subject))
                """)
        }

        // #775: a set of start years, from the Years facet. Deliberately NOT the interval-overlap
        // rule `dateRange` uses below — this predicate is `substr(date_iso, 1, 4)`, which is
        // exactly what the Years facet aggregate buckets on (see `resultSetFacets`), so a row
        // reading "1948 · 7,392" delivers 7,392 documents. Under the old behaviour a 1948 tap
        // applied a `dateRange` and returned 7,892, because 7,562 dated rows span a year boundary.
        //
        // Contract: `nil` = no year gate; an **empty array matches nothing**, following
        // `documentIds` above rather than `volumeIds`. An empty set is what "include three years,
        // then exclude all three" resolves to, and widening that to the whole corpus would invert
        // the user's request. Negation never reaches here: include-minus-exclude is resolved in
        // Swift over the 203-value domain, which also avoids `substr(NULL,1,4) NOT IN (…)` — NULL,
        // which SQLite drops, silently deleting every undated document.
        if let years = filters.yearKeys {
            if years.isEmpty {
                conditions.append("1 = 0")
            } else {
                let placeholders = years.map { _ in "?" }.joined(separator: ", ")
                conditions.append("substr(dd.date_iso, 1, 4) IN (\(placeholders))")
                binds.append(contentsOf: years)
            }
        }

        if let range = filters.dateRange {
            // Interval overlap, matching documentKeysInDateRange: the document's
            // [date_iso, COALESCE(date_iso_max, date_iso)] range must intersect the
            // query bounds; undated documents are excluded when a range is active.
            conditions.append("dd.date_iso IS NOT NULL")
            if let earliest = range.earliest {
                conditions.append("COALESCE(dd.date_iso_max, dd.date_iso) >= ?")
                binds.append(earliest)
            }
            if let latest = range.latest {
                conditions.append("dd.date_iso <= ?")
                binds.append(latest)
            }
        }

        if !filters.includeFrontMatter {
            conditions.append("dc.is_front_matter = 0")
        }

        if let personRef = filters.personRef {
            conditions.append("""
                EXISTS (SELECT 1 FROM person_mentions pm
                        WHERE pm.volume_id = dc.volume_id
                          AND pm.document_id = dc.document_id
                          AND pm.person_ref = ?)
                """)
            binds.append(personRef)
        }

        if let rollupId = filters.personRollupId {
            // Cross-corpus person identity: any mention whose (volume_id, ref) belongs to the rollup.
            conditions.append("""
                EXISTS (SELECT 1 FROM person_mentions pm
                        JOIN person_rollup_member m ON m.volume_id = pm.volume_id AND m.ref = pm.person_ref
                        WHERE pm.volume_id = dc.volume_id
                          AND pm.document_id = dc.document_id
                          AND m.rollup_id = ?)
                """)
            binds.append(String(rollupId))
        }

        // Subject-tag filtering is retired (Session 9): the document-level subject
        // taxonomy was dropped for low signal-to-noise. `filters.subjectTagIds` is
        // retained on the persisted/CloudKit surfaces (SavedSearch, SearchParameters,
        // Project defaults) for schema stability but no longer contributes a WHERE
        // condition — otherwise a persisted saved search carrying now-retired subject
        // ids would silently filter every result out against the (now-empty) column.
        // Conditions that read a column no index of `document_cache` holds: a tag, and the exact word.
        var unindexedConditions = 0
        for tagId in filters.userTagIds {
            switch filters.userSource {
            case .index:
                conditions.append("(' ' || COALESCE(dc.user_tag_ids, '') || ' ') LIKE ('% ' || ? || ' %')")
                binds.append(tagId)
                unindexedConditions += 1
            case .attachedStore(let userId):
                conditions.append(attachedTagKeysCondition)
                binds.append(contentsOf: [userId, tagId])
            }
        }

        switch filters.documentTypeFilter {
        case .documentsOnly:
            conditions.append("dc.is_editorial_note = 0")
        case .editorialNotesOnly:
            conditions.append("dc.is_editorial_note = 1")
        case .all:
            break
        }

        // Exact-word post-filter (Q-3b). Each `=` term must appear as a whole token in at
        // least one column the query actually searched, so the columns are ORed and the
        // terms ANDed.
        //
        // This lives in the WHERE clause rather than in Swift for one reason that matters
        // more than tidiness: `searchDocumentsCount` runs the same clause. Filtering rows
        // in Swift would leave the count reporting the stemmed superset — a number
        // strictly larger than the results, presented to a researcher writing a method
        // appendix. The plan calls that a silent lie and it is right.
        //
        // Terms with no in-scope column to check are skipped rather than rendered as an
        // empty `OR ()`, which is a syntax error; `exactColumns` is empty only on the
        // filter-only path, where there is no MATCH and therefore nothing to refine.
        if !filters.exactTerms.isEmpty, !filters.exactColumns.isEmpty {
            for term in filters.exactTerms {
                switch filters.userSource {
                case .index:
                    let checks = filters.exactColumns.map { "frus_exact_word(dc.\($0), ?) = 1" }
                    conditions.append("(" + checks.joined(separator: " OR ") + ")")
                    binds.append(contentsOf: Array(repeating: term, count: filters.exactColumns.count))
                    unindexedConditions += 1
                case .attachedStore(let userId):
                    // The corpus's columns on the row, then the user's texts in the store, by the row's key.
                    let corpus = filters.exactColumns.filter { !Self.userTextColumns.contains($0) }
                    let user = filters.exactColumns.filter { Self.userTextColumns.contains($0) }
                    var checks = corpus.map { "frus_exact_word(dc.\($0), ?) = 1" }
                    binds.append(contentsOf: Array(repeating: term, count: corpus.count))
                    if !user.isEmpty {
                        let userChecks = user.map { "frus_exact_word(us.\($0), ?) = 1" }.joined(separator: " OR ")
                        checks.append("""
                            (dc.volume_id, dc.document_id) IN (\
                            SELECT us.volume_id, us.document_id FROM \(attachedUserStoreSchema).user_search us \
                            WHERE us.user_id = ? AND (\(userChecks)))
                            """)
                        binds.append(userId)
                        binds.append(contentsOf: Array(repeating: term, count: user.count))
                    }
                    conditions.append("(" + checks.joined(separator: " OR ") + ")")
                    if !corpus.isEmpty { unindexedConditions += 1 }
                }
            }
        }

        return FilterClause(conditions: conditions.joined(separator: " AND "), binds: binds,
                            readsRowColumns: conditions.count > rowFreeConditions,
                            readsUnindexedColumns: unindexedConditions > 0)
    }

    // MARK: - Date Range Query

    /// Returns a set of `"volumeId/documentId"` composite keys for documents whose
    /// date range overlaps `range`.
    ///
    /// **Nothing in the app calls it; its callers are tests.** It said `SearchService` used it for
    /// date filtering, which nothing does (L56, folded into that row on the owner's word of
    /// 2026-11-28): Search's date filter is its own condition in `filterConditions(_:gateRowid:gateByKeyForParity:)`,
    /// by the same overlap rule, and Chronology's reads are `documentsInDateRange` and
    /// ``documentDatesInDateRange(_:)``, which join `document_cache` where this does not.
    ///
    /// Uses interval overlap semantics rather than point containment:
    ///   - `date_iso` (range start) must be ≤ the query's latest bound
    ///   - `COALESCE(date_iso_max, date_iso)` (range end, falling back to start for
    ///     legacy rows) must be ≥ the query's earliest bound
    ///
    /// This correctly handles multi-day documents (`@from`/`@to`), imprecise year-only
    /// documents ("1969-01-01" to "1969-12-31"), and undated documents with
    /// `@notBefore`/`@notAfter` bounds — all of which would be excluded by a
    /// point-comparison query outside their encoded range.
    ///
    /// Documents without any parseable date (`date_iso IS NULL`) are always excluded
    /// when a range filter is active.
    func documentKeysInDateRange(_ range: DateRange, limitToVolumeIds volumeIds: [String]?) throws -> Set<String> {
        var parts: [String] = ["date_iso IS NOT NULL"]
        var args: [String] = []

        // Interval overlap: document_min <= queryEnd AND document_max >= queryStart.
        // COALESCE handles pre-version-5 rows where date_iso_max is NULL by treating
        // the single point date as both the min and max of the document's range.
        if let e = range.earliest {
            parts.append("COALESCE(date_iso_max, date_iso) >= ?")
            args.append(e)
        }
        if let l = range.latest {
            parts.append("date_iso <= ?")
            args.append(l)
        }

        if let vids = volumeIds, !vids.isEmpty {
            let placeholders = vids.map { _ in "?" }.joined(separator: ", ")
            parts.append("volume_id IN (\(placeholders))")
            args.append(contentsOf: vids)
        }

        let sql = "SELECT volume_id, document_id FROM document_dates WHERE " + parts.joined(separator: " AND ")
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, arg) in args.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), arg, -1, SQLITE_TRANSIENT_IP)
        }

        var keys = Set<String>()
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let vid = auxColumnString(stmt, 0), let did = auxColumnString(stmt, 1) {
                keys.insert("\(vid)/\(did)")
            }
        }
        return keys
    }

    // MARK: - Chronology Queries (used by ChronologyView)

    /// Returns the documents whose date interval overlaps `range`, ordered by date,
    /// joined with `document_cache` for display fields — the corpus-wide date browser's
    /// primary query.
    ///
    /// Uses the same interval-overlap semantics as `documentKeysInDateRange` (so multi-day
    /// and imprecise documents are included), but returns hydrated rows ordered by
    /// `date_iso` and capped at `limit`. The date range bounds the working set; callers
    /// should always pass a bounded `range`.
    ///
    /// A row's `summary` is this index's own `summary_text`, which the app keeps level with its
    /// reader's summaries, unless the host names where its reader's summaries are (`userSource`,
    /// since FRUS-Explorer#1927): a copy exported without the reader's writing, or stripped of it by
    /// `ResearchDatabaseStrip`, holds none.
    ///
    /// - Parameters:
    ///   - range: Inclusive ISO date window. Either bound may be `nil` (open-ended).
    ///   - scopeVolumeIds: Optional volume restriction (e.g. a subseries expansion); `nil`
    ///     searches the whole corpus.
    ///   - ascending: Sort oldest-first when `true`, newest-first when `false`.
    ///   - limit: Hard cap on rows returned.
    ///   - userSource: Where a row's summary is read: the index's own `summary_text`, as the app
    ///     reads it (the default), or one user's rows of `user_search` in a store attached to the
    ///     index (`SearchUserSource.attachedStore(userId:)`), as a host that keeps each reader's
    ///     writing apart from the index it serves reads it, and as
    ///     `documentSnippets(forKeys:maxLength:userSource:)` reads it for a line. Every other field,
    ///     and which rows are returned in which order, is the index's either way.
    ///   - kind: One of the three kinds Chronology's screen divides a range's documents into
    ///     (``ChronologyRangeKind``), by the list's own rules (`ChronologyGrouping.kind`), or `nil`, the default,
    ///     for all of them, by the statement this function has always run. Over the list's cap Chronology reads
    ///     the two kinds its chips count this way, each whole (L148, answer 623); a kind's rows come in the
    ///     list's order.
    /// - Throws: `IndexingError` when the statement cannot be prepared, as when an attached store is
    ///   asked for and the index has none attached: a reader's summaries are then refused, not read
    ///   from the index. As before, a step that fails while the rows are read ends them there, from
    ///   either source, without an error.
    public func documentsInDateRange(
        _ range: DateRange,
        scopeVolumeIds: [String]?,
        ascending: Bool,
        limit: Int,
        userSource: SearchUserSource = .index,
        kind: ChronologyRangeKind? = nil
    ) throws -> [ChronologyRow] {
        let statement = Self.documentsInDateRangeStatement(range, scopeVolumeIds: scopeVolumeIds,
                                                           ascending: ascending, limit: limit,
                                                           userSource: userSource, kind: kind)
        let stmt = try auxPrepare(statement.sql)
        defer { sqlite3_finalize(stmt) }
        for (i, arg) in statement.binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), arg, -1, SQLITE_TRANSIENT_IP)
        }

        var rows: [ChronologyRow] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let vid = auxColumnString(stmt, 0),
                  let did = auxColumnString(stmt, 1),
                  let iso = auxColumnString(stmt, 5)
            else { continue }
            rows.append(ChronologyRow(
                volumeId: vid,
                documentId: did,
                header: auxColumnString(stmt, 2) ?? "",
                dateline: auxColumnString(stmt, 3),
                summary: auxColumnString(stmt, 4),
                dateISO: iso,
                dateISOMax: auxColumnString(stmt, 6),
                precision: DatePrecision(rawValue: auxColumnString(stmt, 7) ?? ""),
                certainty: DateCertainty(storageValue: auxColumnString(stmt, 8)),
                isEditorialNote: sqlite3_column_int(stmt, 9) != 0,
                isFrontMatter: sqlite3_column_int(stmt, 10) != 0,
                documentNumber: auxColumnString(stmt, 11)
            ))
        }
        return rows
    }

    /// The statement ``documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:kind:)`` runs, and
    /// its binds in order (FRUS-Explorer#1927).
    ///
    /// From the index, the statement the function has always run, byte for byte. From an attached store,
    /// the same statement, but for each row's summary, which is the user's row of `user_search` for the
    /// document: the user's summaries are gathered once a statement, in one scan of the table, since FTS5
    /// indexes none of its unindexed columns, `user_id`, `volume_id` and `document_id` among them, so a
    /// lookup by document would scan every user's rows for each row returned. They join the index's rows
    /// as a `LEFT JOIN` after the index's two tables, so the rows, and their order, are the index's. A
    /// store keeps one row of a user's text for each document (`SearchUserSource.attachedStore(userId:)`);
    /// should one hold two, the row reads the greater of their summaries, as
    /// `documentSnippets(forKeys:maxLength:userSource:)` does, so that it is the same at every call. The
    /// user's bind comes first, as its `?` comes first in the text. With a `kind` (L148, answer 623), the
    /// conditions that keep it (`chronologyKindConditions`) follow the range's, and so do their binds.
    private static func documentsInDateRangeStatement(
        _ range: DateRange,
        scopeVolumeIds: [String]?,
        ascending: Bool,
        limit: Int,
        userSource: SearchUserSource,
        kind: ChronologyRangeKind? = nil
    ) -> (sql: String, binds: [String]) {
        var (parts, args) = chronologyRangeConditions(range, scopeVolumeIds: scopeVolumeIds)
        if let kind {
            let narrowing = chronologyKindConditions(kind, in: range)
            parts += narrowing.parts
            args += narrowing.binds
        }

        let order = ascending ? "ASC" : "DESC"
        switch userSource {
        case .index:
            let sql = """
                SELECT dd.volume_id, dd.document_id, dc.header, dc.dateline, dc.summary_text,
                       dd.date_iso, dd.date_iso_max, dd.date_precision, dd.date_certainty,
                       dc.is_editorial_note, dc.is_front_matter, dc.document_number
                FROM document_dates dd
                JOIN document_cache dc
                  ON dc.volume_id = dd.volume_id AND dc.document_id = dd.document_id
                WHERE \(parts.joined(separator: " AND "))
                ORDER BY dd.date_iso \(order), dc.document_number IS NULL, dd.document_id ASC
                LIMIT \(limit)
                """
            return (sql, args)
        case .attachedStore(let userId):
            let sql = """
                WITH summaries(v, d, s) AS MATERIALIZED (
                    SELECT us.volume_id, us.document_id, max(us.summary_text)
                    FROM \(attachedUserStoreSchema).user_search us
                    WHERE us.user_id = ?
                    GROUP BY us.volume_id, us.document_id)
                SELECT dd.volume_id, dd.document_id, dc.header, dc.dateline, summaries.s,
                       dd.date_iso, dd.date_iso_max, dd.date_precision, dd.date_certainty,
                       dc.is_editorial_note, dc.is_front_matter, dc.document_number
                FROM document_dates dd
                JOIN document_cache dc
                  ON dc.volume_id = dd.volume_id AND dc.document_id = dd.document_id
                LEFT JOIN summaries ON summaries.v = dd.volume_id AND summaries.d = dd.document_id
                WHERE \(parts.joined(separator: " AND "))
                ORDER BY dd.date_iso \(order), dc.document_number IS NULL, dd.document_id ASC
                LIMIT \(limit)
                """
            return (sql, [userId] + args)
        }
    }

    /// The conditions all three of Chronology's reads of a range run on `document_dates` as `dd`, with their binds in
    /// order: a document is in the range when its dates overlap it (``documentKeysInDateRange(_:limitToVolumeIds:)``
    /// says why), one with no date is in none, and a scope, when one is given, keeps its volumes. One builder, so the
    /// save's read (``documentDatesInDateRange(_:)``, L56) takes exactly the documents the list's does, and the capped
    /// chart's counts (``dateBucketVolumeCounts(_:bucket:scopeVolumeIds:)``, L148) and a read of one kind (answer 623)
    /// begin from them before narrowing them as the list does in Swift (`chronologyKindConditions`); the list's
    /// statement is the text it was, which `ChronologyUserSourceTests`' pin holds.
    private static func chronologyRangeConditions(
        _ range: DateRange,
        scopeVolumeIds: [String]?
    ) -> (parts: [String], binds: [String]) {
        var parts: [String] = ["dd.date_iso IS NOT NULL"]
        var args: [String] = []
        if let e = range.earliest {
            parts.append("COALESCE(dd.date_iso_max, dd.date_iso) >= ?")
            args.append(e)
        }
        if let l = range.latest {
            parts.append("dd.date_iso <= ?")
            args.append(l)
        }
        if let vids = scopeVolumeIds, !vids.isEmpty {
            let placeholders = vids.map { _ in "?" }.joined(separator: ", ")
            parts.append("dd.volume_id IN (\(placeholders))")
            args.append(contentsOf: vids)
        }
        return (parts, args)
    }

    /// The days a document's dates span, as `ChronologyRow.spanDays` measures them: the days between the first ten
    /// characters of its two dates, which an index stores as ten characters each (L148).
    private static let chronologySpanDays =
        "julianday(substr(COALESCE(dd.date_iso_max, dd.date_iso), 1, 10)) - julianday(substr(dd.date_iso, 1, 10))"

    /// The conditions that keep one of the three kinds of a range's documents (``ChronologyRangeKind``) among those
    /// ``chronologyRangeConditions(_:scopeVolumeIds:)`` takes, with their binds in order (L148): the rules
    /// `ChronologyGrouping.kind` runs in Swift, written over the same ten characters of each date. A document whose
    /// dates span more than `ChronologyGrouping.maxSpanDaysForPlacement` days is of the third kind wherever its ends
    /// fall (`partition`); one that spans less extends beyond the range when either of its ends falls outside it
    /// (`splitOverflow`), and is dated inside it otherwise. An open end of the range has nothing beyond it.
    ///
    /// - Parameters:
    ///   - kind: The kind to keep.
    ///   - range: The range read, whose two days a document's ends are compared with.
    /// - Returns: The conditions on `document_dates` as `dd`, joined with `AND` after the range's, and their binds.
    private static func chronologyKindConditions(
        _ kind: ChronologyRangeKind,
        in range: DateRange
    ) -> (parts: [String], binds: [String]) {
        let placed = "\(chronologySpanDays) <= \(ChronologyGrouping.maxSpanDaysForPlacement)"
        let firstDay = "substr(dd.date_iso, 1, 10)"
        let lastDay = "substr(COALESCE(dd.date_iso_max, dd.date_iso), 1, 10)"
        var inside = [placed], beyond: [String] = [], binds: [String] = []
        if let earliest = range.earliest {
            inside.append("\(firstDay) >= ?")
            beyond.append("\(firstDay) < ?")
            binds.append(earliest)
        }
        if let latest = range.latest {
            inside.append("\(lastDay) <= ?")
            beyond.append("\(lastDay) > ?")
            binds.append(latest)
        }
        switch kind {
        case .datedInside:
            return (inside, binds)
        case .extendsBeyond:
            return ([placed, beyond.isEmpty ? "0" : "(\(beyond.joined(separator: " OR ")))"], binds)
        case .spansMoreThanAYear:
            return (["\(chronologySpanDays) > \(ChronologyGrouping.maxSpanDaysForPlacement)"], [])
        }
    }

    /// Every document whose dates overlap `range`, as its key and its two dates, in date order (L56): the documents
    /// the Chronology list's query takes, by its own conditions (`chronologyRangeConditions`) and its join to
    /// `document_cache`, with none of its display fields and no limit. Chronology's save of a range reads it
    /// (`ChronologyRangeSave`), since the list stops at `ChronologyGrouping.loadLimit` rows and a working corpus keeps
    /// up to 7,500.
    ///
    /// Not ``documentKeysInDateRange(_:limitToVolumeIds:)``, the keys-only read above: it is unordered and does not
    /// join `document_cache`, so it takes a dated row whose document the index does not hold, which the list never
    /// shows. A full index at version 76 holds none (319,676 dated rows, each with its document, measured on
    /// 2026-11-27), but nothing in a store pass rules one out.
    ///
    /// **Ordered by first day alone**, which the index on `date_iso` gives with no sort, and the join then reads
    /// `document_cache` by its key's own index. Ordered as the list orders a day's, the read of the whole series
    /// (319,164 documents) took 8.6 s on that index, its sort spilling to disk, where by first day alone it took 0.7 s;
    /// 1945 took 0.12 s. The save needs no more: its rule reads first days, in any order.
    ///
    /// - Parameter range: The inclusive days; either end may be `nil`, open.
    /// - Returns: The documents by first day, a day's in the index's order.
    /// - Throws: `IndexingError` when the statement cannot be prepared.
    public func documentDatesInDateRange(_ range: DateRange) throws -> [ChronologyRangeEntry] {
        let (parts, binds) = Self.chronologyRangeConditions(range, scopeVolumeIds: nil)
        let sql = """
            SELECT dd.volume_id, dd.document_id, dd.date_iso, dd.date_iso_max
            FROM document_dates dd
            JOIN document_cache dc
              ON dc.volume_id = dd.volume_id AND dc.document_id = dd.document_id
            WHERE \(parts.joined(separator: " AND "))
            ORDER BY dd.date_iso ASC
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, arg) in binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), arg, -1, SQLITE_TRANSIENT_IP)
        }

        var entries: [ChronologyRangeEntry] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let vid = auxColumnString(stmt, 0),
                  let did = auxColumnString(stmt, 1),
                  let iso = auxColumnString(stmt, 2)
            else { continue }
            entries.append(ChronologyRangeEntry(volumeId: vid, documentId: did, dateISO: iso,
                                                dateISOMax: auxColumnString(stmt, 3)))
        }
        return entries
    }

    /// `EXPLAIN QUERY PLAN` for the statement
    /// ``documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:kind:)`` runs with no kind, so a test
    /// can hold how often it reads an attached store's rows and which indexes it reads the index's rows by.
    func documentsInDateRangePlanForTesting(
        _ range: DateRange, scopeVolumeIds: [String]?, ascending: Bool, limit: Int, userSource: SearchUserSource
    ) throws -> String {
        try queryPlanForTesting(Self.documentsInDateRangeStatement(range, scopeVolumeIds: scopeVolumeIds,
                                                                   ascending: ascending, limit: limit,
                                                                   userSource: userSource).sql)
    }

    /// Returns `(bucketKey, count)` pairs for documents overlapping `range`, grouped by a
    /// truncated `date_iso` prefix — `yyyy` (year), `yyyy-MM` (month), or `yyyy-MM-dd` (day).
    ///
    /// A cheap `GROUP BY` that powers section count badges, the auto-coarsening decision,
    /// and the optional density chart without materializing every row. Counts bucket each
    /// document at its `date_iso` (start) bucket.
    func dateBucketCounts(
        _ range: DateRange,
        bucket: DateBucket,
        scopeVolumeIds: [String]?
    ) throws -> [(key: String, count: Int)] {
        var parts: [String] = ["date_iso IS NOT NULL"]
        var args: [String] = []
        if let e = range.earliest {
            parts.append("COALESCE(date_iso_max, date_iso) >= ?")
            args.append(e)
        }
        if let l = range.latest {
            parts.append("date_iso <= ?")
            args.append(l)
        }
        if let vids = scopeVolumeIds, !vids.isEmpty {
            let placeholders = vids.map { _ in "?" }.joined(separator: ", ")
            parts.append("volume_id IN (\(placeholders))")
            args.append(contentsOf: vids)
        }

        let sql = """
            SELECT substr(date_iso, 1, \(bucket.prefixLength)) AS bucket, COUNT(*)
            FROM document_dates
            WHERE \(parts.joined(separator: " AND "))
            GROUP BY bucket
            ORDER BY bucket ASC
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, arg) in args.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), arg, -1, SQLITE_TRANSIENT_IP)
        }

        var result: [(key: String, count: Int)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let key = auxColumnString(stmt, 0) {
                result.append((key: key, count: Int(sqlite3_column_int(stmt, 1))))
            }
        }
        return result
    }

    /// Like `dateBucketCounts`, but additionally grouped by `volume_id` so the chronology
    /// distribution chart can build its stacked, per-volume series for an arbitrarily large
    /// range without materialising rows. It counts the documents Chronology's list keeps (L148):
    /// the ones `documentsInDateRange` loads, by the same conditions (`chronologyRangeConditions`)
    /// and the same join to `document_cache`, less the two kinds the list sets apart in Swift — a
    /// document whose dates span more than `ChronologyGrouping.maxSpanDaysForPlacement` days
    /// (`ChronologyGrouping.partition`), and one whose dates reach past either end of the range
    /// (`ChronologyGrouping.splitOverflow`). Until L148 it kept the second kind, so over the list's
    /// cap the headline also counted the documents the chip says extend beyond the range.
    ///
    /// - Returns: `(bucketKey, volumeId, count)` tuples; the sum of counts is the bucketed
    ///   total used as the chart's headline count when the list is capped.
    public func dateBucketVolumeCounts(
        _ range: DateRange,
        bucket: DateBucket,
        scopeVolumeIds: [String]?
    ) throws -> [(bucketKey: String, volumeId: String, count: Int)] {
        var (parts, args) = Self.chronologyRangeConditions(range, scopeVolumeIds: scopeVolumeIds)
        // The documents the list dates inside the range: `partition`'s span, and both of `splitOverflow`'s ends.
        let inside = Self.chronologyKindConditions(.datedInside, in: range)
        parts += inside.parts
        args += inside.binds

        let sql = """
            SELECT substr(dd.date_iso, 1, \(bucket.prefixLength)) AS bucket, dd.volume_id, COUNT(*)
            FROM document_dates dd
            JOIN document_cache dc
              ON dc.volume_id = dd.volume_id AND dc.document_id = dd.document_id
            WHERE \(parts.joined(separator: " AND "))
            GROUP BY bucket, dd.volume_id
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, arg) in args.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), arg, -1, SQLITE_TRANSIENT_IP)
        }

        var result: [(bucketKey: String, volumeId: String, count: Int)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let key = auxColumnString(stmt, 0), let vid = auxColumnString(stmt, 1) {
                result.append((bucketKey: key, volumeId: vid, count: Int(sqlite3_column_int(stmt, 2))))
            }
        }
        return result
    }

    // MARK: - Date Lookup (used by DocumentTimelineView)

    /// Returns ISO date strings keyed by `"volumeId/documentId"` for the given document pairs.
    ///
    /// Only pairs with a parseable `date_iso` value in `document_dates` are included.
    /// Unindexed or genuinely undated documents are absent from the result dictionary.
    ///
    /// Queries are issued in chunks of 499 to stay within SQLite's 999-variable limit.
    /// All pairs are queried; none are silently dropped.
    ///
    /// - Parameter docs: `(volumeId, documentId)` pairs to query.
    /// - Returns: Dictionary mapping composite key → `date_iso` string (e.g. `"1969-02-15"`).
    public func datesByDocumentKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: String] {
        guard !docs.isEmpty else { return [:] }
        // 499 key strings × 1 param/key = 499 — safely under the SQLite 999-variable cap.
        let chunkSize = 499
        let allKeys = docs.map { "\($0.volumeId)/\($0.documentId)" }
        var result: [String: String] = [:]
        for chunk in stride(from: 0, to: allKeys.count, by: chunkSize)
                .map({ Array(allKeys[$0..<min($0 + chunkSize, allKeys.count)]) }) {
            let placeholders = chunk.map { _ in "?" }.joined(separator: ", ")
            let sql = """
                SELECT volume_id || '/' || document_id, date_iso
                FROM document_dates
                WHERE volume_id || '/' || document_id IN (\(placeholders))
                AND date_iso IS NOT NULL
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, key) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), key, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let k = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                    result[k] = d
                }
            }
        }
        return result
    }

    /// Returns full date metadata (interval + precision + certainty) keyed by
    /// `"volumeId/documentId"` for the given document pairs.
    ///
    /// Like `datesByDocumentKey` but also carries `date_iso_max`, `date_precision`, and
    /// `date_certainty` so callers can render dates at their true granularity (e.g. show
    /// "1969" for a year-only document rather than the padded "1969-01-01"). Rows with a
    /// `NULL` `date_iso` are excluded. `precision`/`certainty` are `nil` for rows indexed
    /// before version 9.
    public func dateMetadataByDocumentKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: DocumentDateMetadata] {
        guard !docs.isEmpty else { return [:] }
        let chunkSize = 499
        let allKeys = docs.map { "\($0.volumeId)/\($0.documentId)" }
        var result: [String: DocumentDateMetadata] = [:]
        for chunk in stride(from: 0, to: allKeys.count, by: chunkSize)
                .map({ Array(allKeys[$0..<min($0 + chunkSize, allKeys.count)]) }) {
            let placeholders = chunk.map { _ in "?" }.joined(separator: ", ")
            let sql = """
                SELECT volume_id || '/' || document_id, date_iso, date_iso_max,
                       date_precision, date_certainty
                FROM document_dates
                WHERE volume_id || '/' || document_id IN (\(placeholders))
                AND date_iso IS NOT NULL
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, key) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), key, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let k = auxColumnString(stmt, 0), let iso = auxColumnString(stmt, 1) else { continue }
                result[k] = DocumentDateMetadata(
                    dateISO: iso,
                    dateISOMax: auxColumnString(stmt, 2),
                    precision: DatePrecision(rawValue: auxColumnString(stmt, 3) ?? ""),
                    certainty: DateCertainty(storageValue: auxColumnString(stmt, 4))
                )
            }
        }
        return result
    }

    /// Returns structured `document_sources` rows keyed by `"volumeId/documentId"` for
    /// the given document pairs (Authoring Phase 6 — the collections Sources & Archives
    /// block). Documents whose source note was never indexed, or that have no source
    /// note, are absent from the result. One row per document (the table's primary key).
    ///
    /// Queries are issued in chunks of 499 to stay within SQLite's 999-variable limit,
    /// mirroring `datesByDocumentKey`.
    ///
    /// Since L54 it reads the central file's class each row stores (`decimal_class`, which the store pass writes from
    /// `CollectionKeying.centralFilesClass`), which Sources & Archives groups a central file by. A column is read that
    /// was always written, and nothing is stored differently, so no index version.
    ///
    /// - Parameter docs: `(volumeId, documentId)` pairs to query.
    /// - Returns: Dictionary mapping composite key → the parsed source-note fields.
    public func documentSourcesByKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: DocumentArchivalSource] {
        guard !docs.isEmpty else { return [:] }
        let chunkSize = 499
        let allKeys = docs.map { "\($0.volumeId)/\($0.documentId)" }
        var result: [String: DocumentArchivalSource] = [:]
        for chunk in stride(from: 0, to: allKeys.count, by: chunkSize)
                .map({ Array(allKeys[$0..<min($0 + chunkSize, allKeys.count)]) }) {
            let placeholders = chunk.map { _ in "?" }.joined(separator: ", ")
            let sql = """
                SELECT volume_id || '/' || document_id, volume_id, document_id,
                       repository, record_group, lot_file, series_name, raw_text, citation_era, decimal_class
                FROM document_sources
                WHERE volume_id || '/' || document_id IN (\(placeholders))
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, key) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), key, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let k = auxColumnString(stmt, 0) else { continue }
                result[k] = DocumentArchivalSource(
                    volumeId: auxColumnString(stmt, 1) ?? "",
                    documentId: auxColumnString(stmt, 2) ?? "",
                    repository: auxColumnString(stmt, 3),
                    recordGroup: auxColumnString(stmt, 4),
                    lotFile: auxColumnString(stmt, 5),
                    seriesName: auxColumnString(stmt, 6),
                    rawText: auxColumnString(stmt, 7) ?? "",
                    citationEra: auxColumnString(stmt, 8),
                    decimalClass: auxColumnString(stmt, 9))
            }
        }
        return result
    }

    /// Returns every indexed document date as a single dictionary.
    ///
    /// Performs one full sequential scan of `document_dates` and returns a
    /// `[compositeKey: dateISO]` dictionary where the key is
    /// `"volumeId/documentId"` and the value is the `date_iso` string
    /// (e.g. `"1969-02-15"`). Rows with a `NULL` `date_iso` are excluded.
    ///
    /// The result is intended for analytics workloads that need per-document
    /// dates for the entire indexed corpus. At 316,839 rows (measured 2026-07-30) the
    /// dictionary fits comfortably in memory (< 15 MB). Callers should cache
    /// the result and invalidate it when the index changes.
    public func allDocumentDates() throws -> [String: String] {
        let sql = """
            SELECT volume_id || '/' || document_id, date_iso
            FROM document_dates
            WHERE date_iso IS NOT NULL
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var result: [String: String] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let k = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                result[k] = d
            }
        }
        return result
    }

    /// Returns **every** indexed document — including undated ones — as a
    /// `(volumeId, documentId, dateISO?)` triple.
    ///
    /// Unlike `allDocumentDates()`, which omits documents whose `date_iso` is
    /// `NULL` (or absent from `document_dates`), this enumerates the canonical set of
    /// indexed documents (`document_cache`) and LEFT JOINs their stored `date_iso`.
    /// Undated documents appear with a `nil` `dateISO`, letting analytics apply the
    /// same volume-start-year fallback the term-frequency numerator uses so the
    /// normalization denominator counts exactly the same document population as the
    /// numerator.
    ///
    /// The result is intended for the same analytics workloads as
    /// `allDocumentDates()` (316,839 rows, measured 2026-07-30), and callers should cache it and
    /// invalidate on index change.
    ///
    /// - Returns: One `(volumeId, documentId, dateISO)` triple per indexed document,
    ///   with `dateISO == nil` for undated documents.
    /// Returns every indexed document's `rowid` alongside its `(volumeId, documentId)` key.
    ///
    /// The map that lets an occurrence count be dated without joining `document_cache`.
    /// `FTS5Store.termOccurrencesByDocument(stem:)` returns rowids because joining them to their
    /// keys in SQL costs 40–90× more than the vocabulary scan itself — one page fault per matched
    /// document, on a table whose rows average 5.7 KB. Resolving them against this map instead moves
    /// the work to one sequential pass.
    ///
    /// **That pass is nearly free, and by accident.** `idx_document_cache_facet` — created for R-1's
    /// result-set facets, on `(is_front_matter, is_editorial_note, volume_id, document_id)` — is a
    /// *covering* index for this query, because every SQLite index entry carries the rowid. So all
    /// 316,839 rows come back in **0.114 s** without the fat table being touched. Confirm with
    /// `EXPLAIN QUERY PLAN`, which should say `SCAN document_cache USING COVERING INDEX
    /// idx_document_cache_facet`; if that index is ever dropped this becomes a 6.3 GB table scan.
    ///
    /// Cache it and invalidate on index change, like `allDocumentKeysWithDates()`.
    public func allDocumentRowidKeys() throws -> [(rowid: Int64, volumeId: String, documentId: String)] {
        let sql = "SELECT rowid, volume_id, document_id FROM document_cache"
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var result: [(rowid: Int64, volumeId: String, documentId: String)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let v = auxColumnString(stmt, 1), let d = auxColumnString(stmt, 2) {
                result.append((rowid: sqlite3_column_int64(stmt, 0), volumeId: v, documentId: d))
            }
        }
        return result
    }

    public func allDocumentKeysWithDates() throws -> [(volumeId: String, documentId: String, dateISO: String?)] {
        let sql = """
            SELECT dc.volume_id, dc.document_id, dd.date_iso
            FROM document_cache dc
            LEFT JOIN document_dates dd
              ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var result: [(volumeId: String, documentId: String, dateISO: String?)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let v = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                result.append((volumeId: v, documentId: d, dateISO: auxColumnString(stmt, 2)))
            }
        }
        return result
    }

    // MARK: - Parsing (nonisolated — runs off the actor's executor for concurrency)

    nonisolated private func parseAndExtract(volumeId: String, url: URL) async throws -> VolumeIndexData {
        // Single-pass parse: documents, persons, and terms extracted in one XML read.
        // Replaces three sequential XMLParser(contentsOf:) calls (passes 1-3) that
        // previously each read the entire volume file from disk.
        let (fullResult, file) = try await Self.readAndParseVolume(volumeId: volumeId, url: url)
        let astDocs = fullResult.documents

        var crossRefs: [CrossReferenceRow] = []
        var pageRangeRows: [PageRangeRow] = []
        var dateRows: [DocumentDateRow] = []
        var cacheRows: [DocumentCacheRow] = []
        var revisionRows: [DocumentRevisionRow] = []
        var personMentionRows: [PersonMentionRow] = []
        // Decision 172, index version 76: which of its volume's terms each document links.
        var termMentionRows: [TermMentionRow] = []
        // Index version 72: the classification marking each document prints in its opener, by
        // document id, which its source row stores where the note prints none.
        var openerClassifications: [String: String] = [:]
        // Every volume a person ref in this volume names (`personRefListVolume`), across all documents.
        var personListVolumes: Set<String> = []
        // #1599: the ids of the volume's own persons list, which say which of a document's `@ana`
        // pointers name a person.
        let listedPersonIds = Set(fullResult.persons.map(\.ref))
        // Decision 172: the ids of the volume's own terms list, which say which `@ana` pointers name a term.
        let listedTermIds = Set(fullResult.terms.map(\.ref))
        var externalCitationRows: [ExternalCitationRow] = []
        // Hoisted once per volume: the host's provider may decode on first use, and this scan runs
        // over every body footnote in the volume. Nil (the artifact missing from the host's
        // resources) means no class citations are indexed — the same degradation #828 chose for
        // labels, and the condition below reads `?? false` so absence refuses rather than admits.
        let classSchedule = resources.decimalClassLabels()

        // #784: the document-ordered footnote pass. One scanner for the whole volume, reset at
        // each document, because `Ibid.` inherits from a preceding footnote and a per-note pass
        // could not see it. Front matter is skipped: a volume's Sources section is a list of
        // archives, not an editor pointing at unprinted material, and harvesting it would drown
        // the real signal in the volume's own bibliography.
        var footnoteScanner = FootnoteCitationScanner()
        // #1014 W-1b: the bare-`Ibid.` class inheritance, through the same walker the artifact's
        // generator runs, with the same shared verdict chain — a row in this table and a
        // reference in `external-citation-index.json` are the same walk over the same clauses.
        // The schedule guard degrades exactly as the direct pass above does: a missing labels
        // artifact refuses rather than admits.
        let admissionVerdict = FootnoteIbidGapWalker.shippedAdmissionVerdict { [classSchedule] in
            classSchedule?.composes($0) ?? false
        }
        var ibidWalker = FootnoteIbidGapWalker(admissionVerdict: admissionVerdict)
        // L91 (#2118): each document's source note as decision 191's seed parsed it, by the document's
        // place in `cacheRows`, nil where the seed parsed none (front matter, and a document with no
        // note). `document_sources` takes the seed's parse of a note rather than parsing it again: from
        // index version 76 every document's note was parsed twice, 20% of a volume's parse.
        var seededParses: [ParsedSourceNote?] = []

        // #1978: `position` is the row's place in its volume, the order a fresh index writes them in.
        for (position, astDoc) in astDocs.enumerated() {
            let did = astDoc.documentId
            let header     = Self.extractHeader(from: astDoc.nodes)
            let dateline   = Self.extractDateline(from: astDoc.nodes)
            let sourceNote = Self.extractSourceNote(from: astDoc.nodes)
            if let marking = Self.extractOpenerClassification(from: astDoc.nodes) {
                openerClassifications[did] = marking
            }
            // #965: pre-1906 only in practice — the serial is a pre-decimal-file convention, so
            // this returns nil for the overwhelming majority of the corpus at the cost of one
            // traversal that stops at the first accepted segment.
            let despatchSerial = Self.extractDespatchSerial(from: astDoc.nodes)
            let bodyText   = Self.extractBodyText(from: astDoc.nodes)
            // Prefer the canonical history.state.gov document number — the div's `@n`,
            // present for every document including early-volume ones unnumbered in print —
            // so citations resolve to the HSG source. Fall back to the `<head>` leading
            // number only if `@n` is somehow absent.
            let docNumber  = astDoc.printedNumber ?? Self.extractDocumentNumber(from: astDoc.nodes)

            let isEditorialNote: Bool = {
                guard let first = astDoc.nodes.first, case .editorialNote = first else { return false }
                return true
            }()

            // Single recursive walk collects cross-refs, person refs, and page ranges
            // simultaneously (#4 — replaces 3 separate full-tree traversals per doc).
            var docCrossRefs: [CrossReferenceRow] = []
            var docPersonRefs: Set<String> = []
            var docPageRanges: [PageRangeRow] = []
            var docTermParts: [String: TermMentionParts] = [:]
            Self.collectDocumentRefs(
                from: astDoc.nodes,
                volumeId: volumeId, documentId: did,
                crossRefs: &docCrossRefs,
                personRefs: &docPersonRefs,
                personListVolumes: &personListVolumes,
                pageRanges: &docPageRanges,
                termParts: &docTermParts
            )
            crossRefs.append(contentsOf: docCrossRefs)
            // #1599: the people the document names on its `@ana`, beside those its text marks.
            docPersonRefs.formUnion(Self.annotatedPersonRefs(astDoc.annotatedReferences,
                                                             persons: listedPersonIds))
            // Decision 172: and the terms it names there, beside those its text links, as a part
            // of their own that prints nothing (decision 188).
            for ref in Self.annotatedTermRefs(astDoc.annotatedReferences, terms: listedTermIds) {
                docTermParts[ref, default: []].insert(.annotation)
            }
            // Sorted, so two indexes of one file hold their rows in one order.
            for (ref, parts) in docTermParts.sorted(by: { $0.key < $1.key }) {
                termMentionRows.append(TermMentionRow(volumeId: volumeId, documentId: did,
                                                      termRef: ref, parts: parts))
            }
            // #1503: the page the document begins on, ahead of the breaks inside it — often a
            // break between documents, which no document's nodes hold. The parser gives one to a
            // document or an editorial note only, never a promoted prose section (review round 1).
            if let startPage = astDoc.startPage {
                pageRangeRows.append(Self.pageRangeRow(volumeId: volumeId, documentId: did,
                                                       pageNumber: startPage, isStart: true))
            }
            // #1510: the breaks a container left out of the index (or narrowed to its own text) gave
            // this section, which sit ahead of its own.
            for page in astDoc.carriedPages {
                pageRangeRows.append(Self.pageRangeRow(volumeId: volumeId, documentId: did,
                                                       pageNumber: page))
            }
            pageRangeRows.append(contentsOf: docPageRanges)

            var seededParse: ParsedSourceNote?
            if !astDoc.isFrontMatter {
                // Decision 191: the document's own source note seeds an `Ibid.` that names a file
                // of its own first in the document. Every note is parsed for it, as
                // `ExternalCitationIndexRunner` parses every one, so the table and the artifact
                // seed the same documents; a word test ahead of the parse would be a second rule.
                let seed = sourceNote.map { note in (parsed: Self.parseSourceNote(note), note: note) }
                seededParse = seed?.parsed
                footnoteScanner.beginDocument(sourceNote: seed?.parsed)
                ibidWalker.beginDocument(sourceNote: seed?.parsed, note: seed?.note)
                for (ordinal, footnote) in Self.collectBodyFootnotes(from: astDoc.nodes)
                    .enumerated() {
                    // `ordinal` is a reading POSITION among the notes this walk keeps; `label` is
                    // what the volume printed. Every citation in the note carries both, because no
                    // arithmetic converts one into the other (#1322).
                    let note = footnote.text
                    let noteLabel = footnote.label
                    var position = 0
                    for citation in footnoteScanner.scan(note: note) {
                        externalCitationRows.append(Self.externalCitationRow(
                            volumeId: volumeId, documentId: did, noteOrdinal: ordinal,
                            noteLabel: noteLabel,
                            citationIndex: position, citation: citation))
                        position += 1
                    }
                    // #834: central-file classes, continuing the same `citation_index` sequence so
                    // the primary key still separates every citation in the note. The rule is the
                    // one `ExternalCitationIndexRunner` ships — the shared verdict chain itself:
                    // serial-carrying and composing under the schedule for a decimal class, and,
                    // from version 76, the Central Files named and a lead the source notes read for a
                    // subject-numeric one (decision 191) — because a table admitting what the
                    // artifact refused would make the graph and Archival Analytics disagree about
                    // the same footnote.
                    for candidate in FootnoteCitationScanner.classCandidates(inNote: note)
                    where admissionVerdict(candidate) == nil {
                        externalCitationRows.append(ExternalCitationRow(
                            volumeId: volumeId, documentId: did, noteOrdinal: ordinal,
                            noteLabel: noteLabel,
                            citationIndex: position,
                            anchor: "centralFileClass",
                            repository: "Department of State",
                            collection: nil, lotFile: nil, lotFileNorm: nil, fileId: nil,
                            inherited: false, rawText: candidate.clause,
                            decimalClass: candidate.classKey))
                        position += 1
                    }
                    // #1014 W-1b: a bare `Ibid.` whose referent is a class the rule above would
                    // admit inherits it — `inherited: true`, the same disclosure the lot/library
                    // rows carry, and the same `citation_index` sequence. The walker sees EVERY
                    // note (its cross-footnote state is the point), and only the admitted-class
                    // observations become rows.
                    // Decision 191: and an `Ibid.` naming a subject-numeric file of its own under
                    // its referent's repository, inherited in the same sense.
                    for observation in ibidWalker.scan(note: note).observations {
                        let key: String
                        switch observation.outcome {
                        case let .inheritsAdmittedClass(admitted, _, _): key = admitted
                        case let .inheritsRepository(named, _): key = named
                        default: continue
                        }
                        externalCitationRows.append(ExternalCitationRow(
                            volumeId: volumeId, documentId: did, noteOrdinal: ordinal,
                            noteLabel: noteLabel,
                            citationIndex: position,
                            anchor: "centralFileClass",
                            repository: "Department of State",
                            collection: nil, lotFile: nil, lotFileNorm: nil, fileId: nil,
                            inherited: true, rawText: observation.ibidClause,
                            decimalClass: key))
                        position += 1
                    }
                }
            }

            for ref in docPersonRefs {
                personMentionRows.append(PersonMentionRow(
                    volumeId: volumeId, documentId: did, personRef: ref))
            }

            let dateMeta = Self.extractDateMetadata(
                from: astDoc.nodes,
                dateTimeMin: astDoc.dateTimeMin,
                dateTimeMax: astDoc.dateTimeMax
            )
            dateRows.append(DocumentDateRow(
                volumeId: volumeId, documentId: did,
                dateISOMin: dateMeta.min, dateISOMax: dateMeta.max,
                precision: dateMeta.precision?.rawValue,
                certainty: dateMeta.certainty?.storageValue
            ))
            // R-5 P1: both hashes, computed here because this is the only pass that holds the
            // AST. The render conversion is a fresh converter per document — it carries footnote
            // state — and it is cheap: measured over the largest post-1960 volume (11 MB, 751
            // documents), converting and versioning every document costs 0.05 s against a 0.50 s
            // parse (Q-1, 2026-09-03), so `bodyHash` is eager rather than the design's lazy fallback.
            revisionRows.append(DocumentRevisionRow(
                volumeId: volumeId, documentId: did,
                contentHash: Self.contentHash(header: header, dateline: dateline,
                                              sourceNote: sourceNote, bodyText: bodyText),
                bodyHash: Self.bodyHash(for: astDoc)))
            cacheRows.append(DocumentCacheRow(
                volumeId: volumeId, documentId: did, documentNumber: docNumber,
                header: header, dateline: dateline, sourceNote: sourceNote,
                // subject_tag_ids is retired (Session 9): the document-level subject
                // taxonomy was dropped for low signal-to-noise. The column is kept for
                // schema stability but written NULL — new and re-indexed rows carry no
                // subject ids. No `currentDateIndexVersion` bump (an empty derived column,
                // not a parse-semantics change).
                bodyText: bodyText, subjectTagIds: nil,
                userTagIds: nil, summaryText: nil, noteText: nil,
                isEditorialNote: isEditorialNote,
                isFrontMatter: astDoc.isFrontMatter,
                despatchSerial: despatchSerial,
                documentOrder: position,
                datelineApparentTypo: Self.extractDatelineApparentTypo(from: astDoc.nodes)
            ))
            seededParses.append(seededParse)
        }

        // Index version 70 (A18): a section's row is dated by the span of the documents it holds
        // where its own text prints no date. The rows the index holds for sections are the
        // outline's sections with a row under their id; a prose section holds no document and
        // keeps its own text's date, or none.
        dateRows = Self.datingSectionRows(dateRows, sections: fullResult.structureSections)

        // Persons and terms were extracted in the same single-pass parse above.
        let personRows = fullResult.persons.map { p in
            PersonRow(volumeId: volumeId, ref: p.ref, name: p.name, description: p.description,
                      role: p.role, startYear: p.startYear, endYear: p.endYear)
        }
        let termRows = fullResult.terms.map { t in
            TermRow(volumeId: volumeId, ref: t.ref, term: t.term, definition: t.definition)
        }
        // F7 (decision 178, index version 76): the page each division begins on, in the order the
        // divisions open, numbered as `page_ranges` numbers a page.
        let divisionStartRows = fullResult.divisionStartPages.enumerated().map { order, start in
            DivisionStartPageRow(volumeId: volumeId, divisionId: start.divisionId, order: order,
                                 page: Self.pageRangeRow(volumeId: volumeId, documentId: start.divisionId,
                                                         pageNumber: start.page))
        }
        // #2075 (index version 77): what holds each page break the page index cannot name by its
        // number, in the order the volume prints the breaks, numbered as `page_ranges` numbers a page.
        // A volume's page that a `page_ranges` row names is the page index's, which a link asks first,
        // so no row is kept for it: on a full index at 77 that is 91,524 of 115,599 breaks, most of
        // them between two documents of a chapter, and none of the 332 links a division answers
        // names one. A break whose number names no page of the volume is always kept.
        let pagesTheIndexNames = Set(pageRangeRows.compactMap { row in
            row.pageNumberInt.map { "\(row.pageNumberType) \($0)" }
        })
        let pageBreakHolderRows = fullResult.pageBreakHolders.enumerated().compactMap { order, holder -> PageBreakHolderRow? in
            let page = Self.pageRangeRow(volumeId: volumeId, documentId: holder.holderId, pageNumber: holder.page)
            if let number = page.pageNumberInt, page.pageNumberType == "arabic" || page.pageNumberType == "roman",
               pagesTheIndexNames.contains("\(page.pageNumberType) \(number)") {
                return nil
            }
            return PageBreakHolderRow(volumeId: volumeId, pageId: holder.pageId, holderId: holder.holderId,
                                      order: order, page: page)
        }
        // A volume that parsed NO persons list, but whose refs name another volume's, borrows the
        // entries it mentions once both are stored (`resolveBorrowedPersonLists`). Two refusals:
        // - never for a volume with a list of its own — `frus1951v04p2` holds 365 entries and spells
        //   ONE ref `frus1951v04p1#…`, and that single spelling must not make it a borrower;
        // - never when the refs name MORE than one other volume. All three borrowers in the corpus
        //   name exactly one. Two named lists would need a rule for which owns a shared ref, and the
        //   row copy and the authority fallback would each answer it their own way.
        let foreignListVolumes = personListVolumes.subtracting([volumeId])
        let personListSources = personRows.isEmpty && foreignListVolumes.count == 1
            ? Array(foreignListVolumes)
            : []
        #if DEBUG
        if personRows.isEmpty && foreignListVolumes.count > 1 {
            print("[IndexingPipeline] \(volumeId): person refs name \(foreignListVolumes.count) other volumes' lists; borrowing from none.")
        }
        #endif

        // Parse source notes into structured archival citation fields.
        // This is pure string processing — no I/O — so it adds negligible overhead
        // to the indexing pass but enables NARA Catalog queries and archive-browse
        // features without any API calls.
        // L91 (#2118): a note's parse is the seed's where it made one, which read this very string
        // (the row's `sourceNote` is the `sourceNote` the seed was given), and the note's own only for
        // front matter, which seeds nothing.
        let documentSourceRows: [DocumentSourceRow] = zip(cacheRows, seededParses).compactMap { row, seeded in
            guard let raw = row.sourceNote, !raw.isEmpty else { return nil }
            let parsed = seeded ?? Self.parseSourceNote(raw)
            var sourceRow = Self.documentSourceRow(
                volumeId: volumeId, documentId: row.documentId,
                parsed: parsed, rawText: raw
            )
            // S1 (Source Explorer Phase 1): sentence 2 of the note is classification
            // markings when it matches the marking vocabulary; conservative — nil
            // rather than junk. Index version 73 (#1856): or the first later sentence that passes
            // the same gates, where a stop inside the citation or a digit-led remark kept the
            // marking out of sentence 2. Index version 72: where the note prints none, the marking
            // the document prints in its opener, which is where the volumes covering 1932–1954
            // print it. No document prints one in both places, at 72 or at 73 (measured over the
            // 553 manifest volumes at corpus `6170e4b32`); the note's comes first, so no value
            // stored before 72 moves.
            // A document with no source note has no row, and its opener's marking is not stored:
            // a row here counts as provenance.
            sourceRow.classification = SourceNoteParser.classificationMarking(fromSourceNote: raw)
                ?? openerClassifications[row.documentId]
            return sourceRow
        }

        // NOTE (2026-08-08): editorial-note body citations are deliberately NOT written here
        // any more. They used to land in `document_sources` with `citation_era = "footnote"`,
        // and every provenance query over that table counts rows without filtering the era —
        // `localCollectionStats`, the archival-neighbour clauses, the search facet's provenance
        // section. So "N documents in M of your indexed volumes cite this collection" was
        // blending two different claims: documents *drawn from* an archive, and documents whose
        // editor *mentioned* one in a footnote. The table cannot hold both, for a structural
        // reason as well as a semantic one: its primary key is (volume_id, document_id), one row
        // per document, while a footnote may cite several archives — the old code kept
        // `citations.first` and dropped the rest (measured: 1,182 of 3,208 discarded).
        //
        // The capability is wanted; the storage was wrong. It returns in its own table, keyed to
        // allow many citations per document and never counted as provenance. See
        // `Planning/Archival-Analytics-Feasibility.md` §7.9.

        // Volume-level sources from front-matter (parsed by SourcesParserDelegate).
        let volumeSourceRows: [VolumeSourceRow] = fullResult.volumeSources
            .enumerated().map { i, entry in
                VolumeSourceRow(
                    volumeId: volumeId,
                    repository: entry.repository,
                    recordGroup: entry.recordGroup,
                    lotFile: entry.lotFile,
                    lotFileNorm: entry.lotFileNorm,
                    seriesName: entry.seriesName,
                    decimalClass: entry.decimalClass,
                    jobNumber: entry.jobNumber,
                    jobNumberNorm: entry.jobNumberNorm,
                    entryText: entry.rawText,
                    kind: entry.kind.rawValue,
                    depth: entry.depth,
                    isHeading: entry.isHeading,
                    sortOrder: i,
                    note: entry.note
                )
            }

        // JSON-encode the Browser structure captured during the same parse pass.
        // Failure is non-fatal: the Browser falls back to parsing the XML on demand.
        let structure = VolumeStructure(volumeId: volumeId, sections: fullResult.structureSections)
        let structureJSON = (try? JSONEncoder().encode(structure))
            .flatMap { String(data: $0, encoding: .utf8) }

        return VolumeIndexData(
            volumeId: volumeId, crossReferences: crossRefs,
            pageRanges: pageRangeRows, documentDates: dateRows, documentCache: cacheRows,
            documentRevisions: revisionRows,
            personMentions: personMentionRows,
            termMentions: termMentionRows,
            divisionStartPages: divisionStartRows,
            pageBreakHolders: pageBreakHolderRows,
            persons: personRows,
            personListSources: personListSources,
            terms: termRows,
            documentSources: documentSourceRows,
            externalCitations: externalCitationRows,
            volumeSources: volumeSourceRows,
            structureJSON: structureJSON,
            file: file
        )
    }

    /// Reads a volume's file once, records which file it was, and parses those bytes (#1909).
    ///
    /// The record is `VolumeUpdateChecker.gitBlobSHA1(for:)` of the bytes read, the function the
    /// corrections check hashes a file on disk with, so the two agree for the same file; and their
    /// count. The parse reads the same bytes (`FRUSDocumentParser.parseVolumeFull(volumeData:named:)`),
    /// not the file a second time, so a volume replaced between the parse and the hash can never be
    /// recorded as the file it was not. The bytes are held for this call alone: at most 13.1 MB, the
    /// largest catalogue volume (`frus1958-60v03mSupp`, by the bundled manifest), beside a parse
    /// that holds far more.
    ///
    /// - Throws: `FRUSParserError.fileUnreadable` when the file cannot be read, as the parse of a
    ///   file threw before; `FRUSParserError.xmlError` when its XML is malformed.
    nonisolated private static func readAndParseVolume(
        volumeId: String, url: URL
    ) async throws -> (VolumeFullParseResult, IndexedVolumeFile) {
        let bytes: Data
        do { bytes = try Data(contentsOf: url) } catch { throw FRUSParserError.fileUnreadable(url) }
        let file = IndexedVolumeFile(volumeId: volumeId,
                                     blobSHA1: VolumeUpdateChecker.gitBlobSHA1(for: bytes),
                                     sizeBytes: bytes.count)
        let result = try await FRUSDocumentParser().parseVolumeFull(volumeData: bytes,
                                                                    named: url.lastPathComponent)
        return (result, file)
    }

    /// Flattens one harvested footnote citation into its storage row.
    ///
    /// The parsed value is the same `ParsedSourceNote` shape a source note produces, which is what
    /// lets `CollectionAuthorityIndex.record(forParsed:note:)` resolve both ends of an archival
    /// flow with one lookup. Only the two anchors #784 admits reach here; anything else is a
    /// programming error rather than a data condition, and stores nothing.
    nonisolated private static func externalCitationRow(
        volumeId: String, documentId: String, noteOrdinal: Int, noteLabel: String?,
        citationIndex: Int, citation: FootnoteArchivalCitation
    ) -> ExternalCitationRow {
        var repository: String?
        var collection: String?
        var lotFile: String?
        var fileId: String?
        switch citation.parsed {
        case .lotFile(_, let lot, let identifier):
            // Lots are State Department records wherever NARA files them — the same repository
            // `CollectionKeying.identity` attributes them to, so the two tables agree.
            repository = "Department of State"
            lotFile = lot
            fileId = identifier
        case .presidentialLibrary(let library, let name, let identifier):
            repository = library
            collection = name
            fileId = identifier
        case .cfpfFile(let film):
            // Decision 191: the Department's file from 1973, under the repository a lot's is, its
            // film number where the footnote gives one. No collection name: the authority holds no
            // record for the file, and lot 12D215, whose aliases name it, would claim it by name.
            repository = "Department of State"
            fileId = film
        default:
            break
        }
        return ExternalCitationRow(
            volumeId: volumeId, documentId: documentId,
            noteOrdinal: noteOrdinal, noteLabel: noteLabel, citationIndex: citationIndex,
            anchor: citation.anchor.rawValue,
            repository: repository, collection: collection,
            lotFile: lotFile,
            lotFileNorm: lotFile.map { SourceNoteParser.lotFileNorm($0) },
            fileId: fileId, inherited: citation.inherited,
            rawText: citation.citation, decimalClass: nil)
    }

    // MARK: - Storage

    private func storeIndexData(_ data: VolumeIndexData,
                                revisions: RevisionRecording = .stamp,
                                stopsBetweenBatches: Bool = false) async throws {
        guard !data.documentCache.isEmpty else { return }

        // --- document_cache insertion, batched for the iOS memory throttle ---
        //
        // document_cache is the single write path for document text: the sync
        // triggers created in setupDatabase() maintain the frus_documents and
        // user_content FTS5 tables from each row write, inside the same
        // transaction. On iOS, batchSize == 50 (or 20 under memory pressure); on
        // macOS it is effectively unlimited. Clamp to totalDocs so ceiling-division
        // and chunk-end arithmetic are overflow-safe even when effectiveBatchSize
        // == Int.max (the macOS sentinel meaning "process everything in one pass").
        let totalDocs = data.documentCache.count
        let batchSize = min(effectiveBatchSize, max(totalDocs, 1))
        let totalBatches = (totalDocs + batchSize - 1) / batchSize
        var processed = 0
        var batchNumber = 0

        // #1566: withdraw the record that this volume's last pass finished, before this pass
        // writes anything. The row comes back as the pass's last write (below), so a pass cut
        // short at any point, a first one or a re-index, leaves a volume with documents and no
        // such row: `volumesWithUnfinishedStore()`. The index is in WAL mode, which keeps commits
        // in order through a power loss, so if any later write survives one, this delete has.
        // Until the row is back the Browser reads the structure from the file, as it does for a
        // volume not indexed.
        try auxDeleteVolumeStructure(forVolumeId: data.volumeId)

        // Remove cache rows for documents that no longer exist in this volume's
        // TEI (upstream revisions occasionally renumber or drop documents). The
        // UPSERT below updates surviving rows in place — preserving their rowid
        // (the FTS5 external-content key) and their user fields — so only genuinely
        // vanished documents need deleting. The DELETE trigger cleans both FTS5
        // tables for each removed row.
        // R-5 P1: record which documents are about to vanish BEFORE the rows go. This is the
        // design's smallest change and its worst case — an annotation whose anchor no longer
        // exists — and until now the delete below computed exactly this set and said nothing.
        try auxMarkVanishedRevisions(volumeId: data.volumeId,
                                     survivingDocumentIds: data.documentCache.map(\.documentId),
                                     mode: revisions)
        try auxDeleteVanishedCacheRows(
            volumeId: data.volumeId,
            survivingDocumentIds: data.documentCache.map(\.documentId)
        )

        for chunkStart in stride(from: 0, to: totalDocs, by: batchSize) {
            batchNumber += 1
            let chunkEnd = min(chunkStart + batchSize, totalDocs)
            let cacheChunk = Array(data.documentCache[chunkStart..<chunkEnd])

            emitUpdate(IndexingProgressUpdate(
                volumeId: data.volumeId,
                stage: .storingBatch(current: batchNumber, total: totalBatches),
                completedDocuments: processed,
                totalDocuments: totalDocs,
                docsPerSecond: currentDocsPerSecond(forTotal: max(processed, 1))
            ))

            try auxInsertDocumentCache(cacheChunk)
            try auxUpsertDocumentRevisions(data.documentRevisions.filter { row in
                cacheChunk.contains { $0.documentId == row.documentId }
            }, mode: revisions)
            if let hook = documentBatchStoredTestHook { try await hook(data.volumeId, batchNumber) }

            processed += cacheChunk.count
            volumeDocumentsProcessed = processed
            // Yield between batches so the OS can reclaim per-batch allocations.
            await Task.yield()
            // A host that asked for it (`setStopsBetweenBatchesWhenCancelled(_:)`) stops here when its
            // task is cancelled, with this batch and those before it committed: the state a pass cut
            // short leaves (#1566), which `finishIndexing(of:)` completes. Only `indexVolume` asks.
            if stopsBetweenBatches { try Task.checkCancellation() }
        }

        // --- Remaining auxiliary tables — separate transactions per operation ---
        //
        // IMPORTANT: do NOT combine these into a single monolithic transaction.
        //
        // `inTransaction` is entirely synchronous: it holds the IndexingPipeline
        // actor's executor thread with zero `await` points from BEGIN through COMMIT.
        // For a large compilation volume with thousands of cross-references, person
        // mentions, and page ranges the combined transaction can hold the actor for
        // 30–60+ seconds. During that window:
        //   - Concurrent parse tasks (up to 4 on macOS) complete their work but
        //     cannot deliver results; they queue on the actor and appear as
        //     "blocked events" in Instruments.
        //   - The SQLite write lock is held continuously, preventing WAL checkpoints
        //     and blocking any other connection that needs to write.
        //   - resolvePageBasedCrossReferences runs O(n) SELECT+UPDATE pairs inside
        //     the long-running transaction, further extending the block.
        //
        // The separate-transaction approach releases the write lock between each
        // operation, allowing the cooperative scheduler to interleave work and
        // keeping each individual lock window short (< 1 second per operation).
        //
        // The withTransactionIfNeeded helpers and inExternalTransaction parameters
        // are retained on each auxInsert* in case a future caller needs to compose
        // operations — just don't use them here.

        try auxDeleteCrossReferences(forVolumeId: data.volumeId)
        try auxDeletePersonMentions(forVolumeId: data.volumeId)
        try auxDeleteTermMentions(forVolumeId: data.volumeId)
        try auxDeletePageRanges(forVolumeId: data.volumeId)

        let insertedReferences = try auxInsertCrossReferences(data.crossReferences)
        try auxInsertPageRanges(data.pageRanges)

        // Flag this volume's dead cross-references (#240B) BEFORE page resolution rewrites
        // target_document_id — broken refs keep their raw `pg_N` anchor at this point.
        try inTransaction {
            try markBrokenCrossReferences(volumeId: data.volumeId)
        }

        // R-1a: scrub before inserting, for the four per-volume tables whose inserts are plain
        // `INSERT OR REPLACE`.
        //
        // **A corrected volume is the case this exists for, and without it "Update" and
        // "delete then re-download" leave different index states.** `REPLACE` overwrites a row
        // with the same key and does nothing about a key that stopped being produced, so a
        // correction that REMOVES a person, a glossary term, a dated document or a source note
        // strands that row forever. `auxDeleteVolume` scrubs all four (`:7707`), which is what
        // makes the removal path clean and this one not — the asymmetry, not the deletion, is the
        // defect.
        //
        // The removal matters most for `persons`: the rollup drift check is a COUNT
        // (`PersonMentionStore` compares `members` against `persons`), so a removal leaves the
        // count unchanged and the materialised rollup never rebuilds — not even at next launch.
        //
        // Not folded into `auxDeleteVanishedCacheRows`: that deletes from `document_cache` alone
        // and is about documents, where this is about four independently-keyed tables.
        try auxDeletePerVolumeRows(forVolumeId: data.volumeId)
        try auxInsertDocumentDates(data.documentDates)

        // Wrap the page-reference UPDATE loop in its own transaction (#2 fix retained).
        // The original code fired each UPDATE as an implicit autocommit — this keeps
        // correctness (atomic resolution) without holding a long combined transaction.
        // After the dates (#1509): which of several documents on a page a reference means reads
        // each one's stored day, as the reader's page link does.
        // #1613: and the rows that name a footnote or a whole volume, which the broken-reference
        // pass above has now read raw.
        // A18b: and the rows that name a page of another volume, from the bundled page map, which
        // the broken-reference pass above has read raw too.
        try inTransaction {
            try resolvePageBasedCrossReferences(volumeId: data.volumeId,
                                                citing: insertedReferences.citing)
            try resolveCrossVolumePageReferences(volumeId: data.volumeId,
                                                 forms: insertedReferences.forms,
                                                 citing: insertedReferences.citing)
            try settleCrossReferenceTargets(insertedReferences.settled)
        }
        try auxInsertPersonMentions(data.personMentions)
        try auxInsertPersons(data.persons)
        // After BOTH this volume's mentions and its persons rows exist: a borrower needs its own
        // mentions, and a source's dependents need its fresh rows.
        try auxReplacePersonListSources(volumeId: data.volumeId, sources: data.personListSources)
        try resolveBorrowedPersonLists(touching: data.volumeId)
        try auxInsertTerms(data.terms)
        try auxInsertTermMentions(data.termMentions)
        try auxReplaceDivisionStartPages(volumeId: data.volumeId, rows: data.divisionStartPages)
        try auxReplacePageBreakHolders(volumeId: data.volumeId, rows: data.pageBreakHolders)
        try auxInsertDocumentSources(data.documentSources)
        // #784: same delete-then-insert shape as `volume_sources` below, and for the same reason —
        // the key includes the note ordinal, so a re-index yielding fewer citations would strand
        // the surplus as phantom rows.
        try auxDeleteExternalCitations(forVolumeId: data.volumeId)
        try auxInsertExternalCitations(data.externalCitations)
        // Clear this volume's prior source rows before re-inserting: INSERT OR REPLACE keys
        // on (volume_id, sort_order), so a re-index that yields *fewer* rows would otherwise
        // leave stale trailing rows (sort_order ≥ new count) behind as phantom entries.
        try auxDeleteVolumeSources(forVolumeId: data.volumeId)
        try auxInsertVolumeSources(data.volumeSources)
        // The pass's last write, and the record that it finished (#1566; see the delete above), with
        // the file the pass parsed (#1909).
        try auxInsertVolumeStructure(volumeId: data.volumeId, structureJSON: data.structureJSON,
                                     file: data.file)
        // #308: this volume's subject rows, now that its `document_cache` rows exist. Placed HERE
        // rather than in `indexVolume` because there are two store paths — the single-volume index
        // and the batch `TaskGroup` one — and a hook added to one of them is the twin-drift this
        // file keeps warning about. Non-fatal: a missing breakdown must never fail an index.
        do { try refreshDocumentSubjects(forVolume: data.volumeId) }
        catch {
            logger.error("storeIndexData: subject rows failed for \(data.volumeId, privacy: .public): \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: - Progress

    private func emit(_ state: IndexingProgress.State) {
        progressContinuation.yield(IndexingProgress(state: state))
    }

    private func emitUpdate(_ update: IndexingProgressUpdate) {
        progressUpdateContinuation.yield(update)
    }

    private func emitMetadata(_ meta: VolumeMetadataDiscovered) {
        metadataContinuation.yield(meta)
    }

    private func buildMetadata(from data: VolumeIndexData) -> VolumeMetadataDiscovered {
        let isoDateStrings = data.documentDates.compactMap { $0.dateISOMin }
        let isoDateMaxStrings = data.documentDates.compactMap { $0.dateISOMax ?? $0.dateISOMin }
        let personNames = data.persons.sorted { $0.name < $1.name }.prefix(12).map { $0.name }
        return VolumeMetadataDiscovered(
            volumeId: data.volumeId,
            totalDocuments: data.documentCache.count,
            editorialNoteCount: data.documentCache.filter { $0.isEditorialNote }.count,
            uniquePersonCount: Set(data.personMentions.map { $0.personRef }).count,
            crossReferenceCount: data.crossReferences.count,
            datedDocumentCount: isoDateStrings.count,
            dateRangeMin: isoDateStrings.min(),
            dateRangeMax: isoDateMaxStrings.max(),
            glossaryPersonCount: data.persons.count,
            glossaryTermCount: data.terms.count,
            glossaryPersonNames: Array(personNames)
        )
    }

    /// Rolling throughput estimate: documents processed ÷ elapsed seconds.
    private func currentDocsPerSecond(forTotal total: Int) -> Double {
        guard let start = volumeIndexingStartTime, total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(start)
        guard elapsed > 0 else { return 0 }
        return Double(total) / elapsed
    }

    // MARK: - Static Text Extraction Helpers

    /// Returns the document title from the first `.head` node, **excluding** any
    /// `.footnote` descendants.
    ///
    /// Every volume from 1955 on nests `<note type="source">` (and often regular
    /// numbered footnotes) inside `<head>`; including footnote text meant a 1955+
    /// document's stored header carried the entire source note (and pre-1955 headers
    /// carried head-level editorial footnotes). The exclusion is *recursive* — 68 corpus
    /// documents (frus1914Supp, frus1952-54v13p1, …) nest the head footnote one level
    /// deeper, inside `<hi>`/`<persName>`/`<p>` markup, so filtering only direct children
    /// still leaked those notes into the title. Excluding all footnote descendants yields
    /// the clean printed title everywhere `document_cache.header` surfaces (search
    /// results, browser rows, citations). Deliberate side effect of the Source Explorer
    /// Phase 1 extraction fix; repopulated by the version-15 reindex.
    ///
    /// **The pieces are joined as the page prints them** (`FRUSASTNode.joinPrinted`, #1375), not
    /// with a space at every markup boundary — that separator put a space inside the parentheses
    /// of 167,215 stored titles.
    ///
    /// **An editorial note's head is read through its wrapper** (#1372). The parser hands an
    /// editorial note back as one `.editorialNote` node holding the note's children, so a
    /// top-level-only search found no `.head` and stored every one of the 8,467 notes with an
    /// empty title, although all of them print one. The unwrap is the same test
    /// `isEditorialNote` makes: the wrapper is the document's first node.
    /// `rows` with every undated section row dated by the span of the documents its section holds
    /// (index version 70, plan of record decision 60 and the owner's answer of 2026-10-20).
    ///
    /// A section's row — a division's own text (#1536), a container's (#1510), a heading's
    /// footnote (70) — prints a date of its own only where its text does: on the v69 library 109 of
    /// the 1,336 own-text rows were dated, and seven of the Joint Chiefs' meetings at Potsdam were
    /// titled "Meeting of the Joint Chiefs of Staff, 10 a.m." with the day in the heading of the
    /// chapter around them (#1690's fourth line). The rule the owner chose: the earliest `date_iso`
    /// and the latest `date_iso_max` among the dated documents under the section in the volume's
    /// outline, at any depth. On the v69 library that dates every one of the 1,227: 484 to a single
    /// day, 78 within a month, 385 within a year, 280 longer. The corpus's own
    /// `frus:doc-dateTime-min/-max` on the section's div agrees for 962 of them and differs for
    /// 265, by the −05:00 shift #1326 corrected for documents among other things, so it is not read.
    ///
    /// The row's precision is the coarser of the two end documents' (a span of year-only documents
    /// reads as its years), and its certainty `.range`, or `.exact` where the span is one day. A
    /// row whose own text prints a date keeps it, and a section holding no dated document stays
    /// undated. The outline is the one Browse draws, so the documents a section holds here are the
    /// ones Browse lists under it.
    nonisolated fileprivate static func datingSectionRows(_ rows: [DocumentDateRow],
                                                          sections: [VolumeSection]) -> [DocumentDateRow] {
        var indexById: [String: Int] = [:]
        for (index, row) in rows.enumerated() { indexById[row.documentId] = index }
        var dated = rows

        func walk(_ section: VolumeSection) {
            defer { section.subsections.forEach(walk) }
            guard let index = indexById[section.sectionId], dated[index].dateISOMin == nil else { return }
            let held = section.allDocumentIds.compactMap { indexById[$0] }.map { rows[$0] }
                .filter { $0.dateISOMin != nil }
            guard let earliest = held.min(by: { ($0.dateISOMin ?? "") < ($1.dateISOMin ?? "") }),
                  let latest = held.max(by: {
                      ($0.dateISOMax ?? $0.dateISOMin ?? "") < ($1.dateISOMax ?? $1.dateISOMin ?? "")
                  }),
                  let first = earliest.dateISOMin else { return }
            let last = latest.dateISOMax ?? latest.dateISOMin ?? first
            let precision = [earliest.precision, latest.precision]
                .compactMap { $0.flatMap(DatePrecision.init(rawValue:)) }.min()?.rawValue
            dated[index] = DocumentDateRow(
                volumeId: rows[index].volumeId, documentId: rows[index].documentId,
                dateISOMin: first, dateISOMax: last, precision: precision,
                certainty: (first == last ? DateCertainty.exact : .range).storageValue)
        }
        sections.forEach(walk)
        return dated
    }

    /// A document's head, as `document_cache.header` stores it and the reader titles the document:
    /// the printed text of its first `<head>`, its footnotes left out and its whitespace folded,
    /// read through an editorial note's wrapper; empty when it has none.
    ///
    /// Public since FRUS Explorer Light's S17f: a host titles a visit to a document its index does not
    /// hold as the app's `DocumentViewModel.load` titles one, from the head of the parsed TEI.
    public nonisolated static func extractHeader(from nodes: [FRUSASTNode]) -> String {
        if case .editorialNote(let children)? = nodes.first {
            return extractHeader(from: children)
        }
        for node in nodes {
            if case .head = node {
                return node.printedText(excludingFootnotes: true).normalizedWhitespace
            }
        }
        return ""
    }

    /// `content_hash`: over the exact strings `document_cache` stores, so it moves for any change
    /// a reader can see — a corrected footnote, a revised source note, a re-headed document — and
    /// is unmoved by the whitespace-only re-serialisations `normalizedWhitespace` already folds.
    ///
    /// Public since FRUS Explorer Light's S22d follow-up, as are ``bodyHash(for:)`` and the strings this hashes,
    /// so a host hashes a parsed document as `indexVolume` stamps it, with no index: pass it
    /// ``extractHeader(from:)``, ``extractDateline(from:)``, ``extractSourceNote(from:)`` and
    /// ``extractBodyText(from:)`` of each document's nodes, as `FRUSDocumentParser.parseVolumeFull(volumeURL:)`
    /// parses them. A stored row compares only when its `index_version` is ``currentDateIndexVersion``: a new
    /// version can move a document's hashes with no change to its file, and the indexer stamps no hash change
    /// across one.
    public nonisolated static func contentHash(header: String, dateline: String?,
                                               sourceNote: String?, bodyText: String) -> String {
        let joined = [header, dateline ?? "", sourceNote ?? "", bodyText].joined(separator: "\u{1F}")
        return SHA256.hash(data: Data(joined.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// `body_hash`: the highlight coordinate space, and nothing else.
    ///
    /// Deliberately the very function `DocumentView` uses to decide whether a stored highlight is
    /// stale, run over the same conversion — so the answer "your offsets moved" here and the
    /// amber highlight there cannot disagree. A hash over the AST instead would move for a
    /// footnote correction that shifts no offset, and would disagree with every highlight.
    public nonisolated static func bodyHash(for document: FRUSDocumentAST) -> String {
        var converter = ASTToRenderNodeConverter()
        return ASTToRenderNodeConverter.renderingVersion(for: converter.convert(document))
    }

    /// The nodes a document's own source note, dateline and opener's marking are read from: its
    /// nodes, or, for a document the TEI tags as an editorial note and that prints a source note of
    /// its own, the nodes inside the `.editorialNote` wrapper (#1854, index version 76).
    ///
    /// The parser wraps a `subtype="editorial-note"` document, and a legacy `type="editorialNote"`
    /// division, in one `.editorialNote` node, and the three extractors read only a document's top
    /// level, so until 76 the index stored no source note, dateline or source row for any of them.
    /// For a real editorial note that is right: it prints none. But 138 of the 8,468 documents so
    /// tagged in the 553 catalogue volumes carry a `<note type="source">` of their own, 119 of them
    /// under an opener with a dateline: memoranda, telegrams, letters and minutes, 132 of them in
    /// the volumes covering 1932–1954 (`frus1941-43` d291, *Memorandum by Prime Minister
    /// Churchill*, prints *Department of Defense Files*, *SECRET* and *[London,] June 15, 1942*).
    ///
    /// The wrapper's own source note decides, so a real editorial note keeps reading as it did:
    /// one that prints no note of its own gives none of the three, as before, whatever its text
    /// quotes. The **Editorial Note** badge stays, since the TEI tags the document so. Public
    /// callers read through it unchanged, so a host hashing a parsed document as the index stamps
    /// it (``contentHash(header:dateline:sourceNote:bodyText:)``) reads the same strings.
    ///
    /// - Parameter nodes: A document's nodes, as the parse gives them.
    /// - Returns: The wrapper's children where the document is one wrapped editorial note holding a
    ///   source note of its own; otherwise `nodes`.
    nonisolated static func ownFieldNodes(of nodes: [FRUSASTNode]) -> [FRUSASTNode] {
        guard nodes.count == 1, case .editorialNote(let children) = nodes[0],
              locateSourceNote(in: children) != nil else { return nodes }
        return children
    }

    /// The document's printed dateline — the first `<dateline>`, at the top level or inside an
    /// `<opener>` — or nil when it prints none.
    ///
    /// Joined as the page prints it (#1375): a dateline is encoded
    /// `<placeName>Washington</placeName>, <date>October 1, 1962</date>.`, and the space join this
    /// replaced stored it as "Washington , October 1, 1962 ." for 96.7% of the corpus's datelines.
    /// Footnotes stay in, as they always have; only the separator changed.
    ///
    /// Read from ``ownFieldNodes(of:)``, so an editorial note that prints a source note of its own
    /// gives its dateline too (#1854, index version 76).
    public nonisolated static func extractDateline(from nodes: [FRUSASTNode]) -> String? {
        datelineAtOwnLevel(ownFieldNodes(of: nodes))
    }

    /// The first `<dateline>` among `nodes`, or inside an `<opener>` among them.
    private nonisolated static func datelineAtOwnLevel(_ nodes: [FRUSASTNode]) -> String? {
        for node in nodes {
            switch node {
            case .dateline:
                let t = node.printedText(excludingFootnotes: false).normalizedWhitespace
                return t.isEmpty ? nil : t
            case .opener(let c):
                if let dl = datelineAtOwnLevel(c) { return dl }
            default: break
            }
        }
        return nil
    }

    /// Whether the Office of the Historian marks the date in the document's printed dateline — the one
    /// ``extractDateline(from:)`` reads — as an apparent typo (#2071, index version 78): `frus1910` d91 prints
    /// *Bucharest, February 5, 1914*, encoded `<date when="1910-02-05"
    /// ana="#date_apparent-typo-based-on-document-content">`. Stored as `document_cache.dateline_apparent_typo`,
    /// so Source Explorer reads it where it opens without the reader's parse (History, a restored window).
    ///
    /// The editors mark 80 dates in 79 documents this way at corpus `216cdb764` and at `e971439bc`, by three
    /// pointers: `#date_apparent-typo-based-on-sibling-dates`, `…-on-document-content` and `…-on-document-scan`.
    /// Measured over a full index at version 78 at `e971439bc`, 63 of the documents carry the mark in the dateline
    /// this reads. Of the other 16, 13 carry it in an enclosure's or a postscript's dateline, which dates the
    /// enclosure and not the document (`frus1909` d498's enclosure, *March 10, 1990*), and 3 in the document's
    /// closer, whose dateline the index does not read, so Source Explorer's year for each is the Office's already.
    /// A footnote inside the dateline is passed over, as the date rule passes it over.
    ///
    /// - Parameter nodes: A document's nodes, as the parse gives them.
    /// - Returns: `true` when a `<date>` in that dateline carries the mark; `false` otherwise, and when the
    ///   document prints no dateline.
    public nonisolated static func extractDatelineApparentTypo(from nodes: [FRUSASTNode]) -> Bool {
        datelineApparentTypoAtOwnLevel(ownFieldNodes(of: nodes)) ?? false
    }

    /// ``datelineAtOwnLevel(_:)``'s walk, answering for the dateline it reads: whether that dateline marks
    /// its date as an apparent typo, or `nil` where it reads none.
    private nonisolated static func datelineApparentTypoAtOwnLevel(_ nodes: [FRUSASTNode]) -> Bool? {
        for node in nodes {
            switch node {
            case .dateline:
                let t = node.printedText(excludingFootnotes: false).normalizedWhitespace
                return t.isEmpty ? nil : marksApparentTypo(node.children)
            case .opener(let c):
                if let marked = datelineApparentTypoAtOwnLevel(c) { return marked }
            default: break
            }
        }
        return nil
    }

    /// Whether a `<date>` among `nodes`, outside a footnote, carries one of the Office's
    /// `#date_apparent-typo-…` pointers.
    private nonisolated static func marksApparentTypo(_ nodes: [FRUSASTNode]) -> Bool {
        nodes.contains { node in
            switch node {
            case .footnote:
                return false
            case .date(_, _, _, _, _, let ana, let children):
                let pointers = (ana ?? "").split(whereSeparator: \.isWhitespace)
                return pointers.contains { $0.hasPrefix("#date_apparent-typo") } || marksApparentTypo(children)
            default:
                return marksApparentTypo(node.children)
            }
        }
    }

    /// The classification marking a document prints in its own opener, above the dateline, as the
    /// volumes covering 1932–1954 do (index version 72): `SECRET` beside `Saigon, February 1, 1952`
    /// in `frus1952-54v13p1` d12, encoded `<opener><seg rendition="#left"><hi rend="smallcaps">secret
    /// </hi></seg><dateline …>`.
    ///
    /// Reads only the `<seg>`s that are children of the document's own `<opener>`: never the
    /// dateline, whose place names are printed in small capitals too (`<placeName><hi
    /// rend="smallcaps">Saigon</hi></placeName>`), and never an enclosure's opener, which marks the
    /// enclosure rather than the document. The first seg that reads as a marking
    /// (`SourceNoteParser.classificationMarking(fromOpenerLines:)`) gives it; measured over the 553
    /// manifest volumes at corpus `6170e4b32`, no opener holds two.
    ///
    /// Read from ``ownFieldNodes(of:)``, so an editorial note that prints a source note of its own
    /// gives its opener's marking too (#1854, index version 76): 107 of the 138 print one.
    ///
    /// - Parameter nodes: The document's nodes, as the parse gives them.
    /// - Returns: The marking ("Secret; Priority"), or `nil` when the opener prints none.
    nonisolated static func extractOpenerClassification(from nodes: [FRUSASTNode]) -> String? {
        for node in ownFieldNodes(of: nodes) {
            guard case .opener(let openerChildren) = node else { continue }
            for child in openerChildren {
                guard case .unknown(let name, _, let segChildren) = child, name == "seg" else { continue }
                if let marking = SourceNoteParser.classificationMarking(fromOpenerLines: openerSegLines(segChildren)) {
                    return marking
                }
            }
        }
        return nil
    }

    /// A seg's printed lines: its text split at every `<lb/>`, at any depth, since the volumes put one
    /// inside a `<hi>` as well as between two (`<hi rend="smallcaps">confidential
    /// personal<lb/>official–informal</hi>`, `frus1952-54v11p1` d95). Each line is joined by the
    /// printed rule (``PrintedText``) and has its whitespace collapsed; a footnote's text is in no
    /// line, and an empty line is dropped.
    nonisolated static func openerSegLines(_ nodes: [FRUSASTNode]) -> [String] {
        var lines = [PrintedText()]
        func walk(_ nodes: [FRUSASTNode]) {
            for node in nodes {
                switch node {
                case .lineBreak:
                    lines.append(PrintedText())
                case .footnote:
                    continue
                case .text(let text), .formula(let text):
                    lines[lines.count - 1].append(text)
                default:
                    walk(node.children)
                }
            }
        }
        walk(nodes)
        return lines.map(\.string.normalizedWhitespace).filter { !$0.isEmpty }
    }

    /// One enclosure's own opener — the head and dateline printed above its text.
    ///
    /// **An enclosure has a different archival home from the document that encloses it**, and this
    /// is the pair that finds it. The June 2026 pre-1910 research (Finding 4) traced one printed
    /// text to two places: the enclosure itself is filmed in its ORIGINATING series, derived from
    /// its own dateline, while the covering despatch or instruction lives in another series where
    /// the enclosure is only referenced. `frus1895p2/d464` is the type case — the parent is
    /// datelined *Department of State, Washington* (Instructions, Spain) and its enclosure
    /// *Consulate-General of the United States, Havana* (Consular Despatches, Havana).
    ///
    /// Both fields are carried because the classifier reads both: the dateline decides the series
    /// and the geography, and the head decides whether an addressee is a consul or a domestic
    /// office. Passing the parent's head with the enclosure's dateline would mix two documents'
    /// cues and produce a confident wrong answer.
    ///
    /// Version history:
    ///   1.0 — B-5 (W-8 residue), Finding 4: initial implementation
    struct EnclosureOpener: Sendable, Equatable {
        /// The `n` attribute on `<frus:attachment>`, when the TEI carries one.
        let label: String?
        /// The enclosure's own head, or `""` when it prints none.
        let header: String
        /// The enclosure's own dateline. Never empty — an opener without one is not returned.
        let dateline: String
    }

    /// Every enclosure opener in a parsed document, in printed order.
    ///
    /// Returns only enclosures that print a dateline of their own, because a dateline is the
    /// classifier's whole input for a series: an enclosure without one cannot be placed, and
    /// emitting it would invite a caller to classify it against the parent's dateline, which is
    /// exactly the conflation this exists to avoid.
    ///
    /// Recurses, because an enclosure can itself enclose one. Measured over the corpus at the
    /// shipped pre-1906 gate: 12,293 documents carry at least one attachment and 19,243
    /// attachments print a dateline that differs from their parent's, so this is a common shape
    /// rather than a curiosity.
    ///
    /// - Parameter nodes: a document AST's top-level nodes.
    /// - Returns: the openers, oldest-first in document order.
    nonisolated static func extractEnclosureOpeners(from nodes: [FRUSASTNode]) -> [EnclosureOpener] {
        var found: [EnclosureOpener] = []
        func walk(_ nodes: [FRUSASTNode]) {
            for node in nodes {
                guard case .attachment(let n, let children) = node else { continue }
                if let dateline = extractDateline(from: children), !dateline.isEmpty {
                    found.append(EnclosureOpener(label: extractAttachmentLabel(from: children) ?? n,
                                                 header: extractAttachmentHead(from: children),
                                                 dateline: dateline))
                }
                walk(children)
            }
        }
        walk(nodes)
        return found
    }

    /// The enclosure's printed number, read from the label it actually prints.
    ///
    /// **`n=` is not in this corpus.** Measured over the 76 volume files covering pre-1906:
    /// 28,983 `<frus:attachment>` elements and **not one** carries the attribute — and the parser
    /// reads it straight through (`FRUSDocumentParser.swift`, `attributes["n"]`) rather than
    /// numbering them itself, so a label taken from it is `nil` every time and every row reads a
    /// bare "Enclosure". The number the reader sees is display text in the attachment's own
    /// opener — `[Inclosure 1 in No. 363.]` — which 13,967 of the 23,296 dateline-bearing
    /// attachments print.
    ///
    /// Both spellings are matched: FRUS prints *Inclosure* through the 19th century and
    /// *Enclosure* later, and a matcher for one silently halves the coverage.
    ///
    /// - Parameter nodes: an attachment's own children.
    /// - Returns: the printed number, or `nil` when the enclosure prints no label.
    nonisolated static func extractAttachmentLabel(from nodes: [FRUSASTNode]) -> String? {
        for node in nodes {
            guard case .opener(let children) = node else { continue }
            let text = FRUSASTNode.printedText(of: children).normalizedWhitespace
            guard let match = text.range(of: "\\[\\s*[IE]nclosure\\s+[^\\s,\\].]+",
                                         options: [.regularExpression, .caseInsensitive])
            else { continue }
            let parts = text[match].dropFirst().split(separator: " ")
            guard parts.count >= 2 else { continue }
            let number = parts[1].trimmingCharacters(in: .punctuationCharacters)
            if !number.isEmpty { return number }
        }
        return nil
    }

    /// The first `<head>` among an attachment's own children, flattened.
    ///
    /// Deliberately NOT recursive past the attachment's own level: a nested enclosure's head
    /// belongs to that enclosure, and borrowing it would attribute the wrong correspondents to
    /// the outer one.
    nonisolated static func extractAttachmentHead(from nodes: [FRUSASTNode]) -> String {
        for node in nodes {
            if case .head(let c) = node {
                return FRUSASTNode.printedText(of: c).normalizedWhitespace
            }
        }
        return ""
    }

    /// Locates a document's provenance note, porting the Office of the Historian
    /// frus-sources locator chain (`import/import.xq`). Priority order:
    ///
    /// 1. **`<head>`-nested note containing `<seg type="source">`** — Nixon–Ford era
    ///    electronic volumes pair a `<seg type="summary">` with a `<seg type="source">`
    ///    inside the head footnote; only the source segment is the provenance note.
    /// 2. **`<head>`-nested `<note type="source">`** — the encoding used by every volume
    ///    from 1955 on. When the note holds multiple `<p>` children, the first paragraph
    ///    beginning `Source:` / `[Source:` is taken; otherwise the whole note.
    ///    **Gate:** a whole-note candidate that does *not* begin `Source:` / `[Source:`
    ///    is an editorial remark, not necessarily a citation (pre-1955 volumes nest
    ///    remarks like "Source text indicates this memorandum was dictated Nov. 13."
    ///    in `<head>`), so it is *deferred*: patterns 3/4 are consulted first and the
    ///    deferred text is used only when no top-level note yields anything. 29 corpus
    ///    documents carry both encodings (frus1949v01, frus1952-54v01p2/v03/v05p1/v07p1/
    ///    v14p1, frus1969-76ve10); in 25 of them the top-level note holds the real
    ///    decimal/lot citation and the head note is a remark. ~1,991 docs (mostly
    ///    frus1961-63 microfiche supplements and 1931–48 volumes) have a non-prefixed
    ///    head note and NO top-level alternative — the deferred fallback serves those.
    /// 3. **Top-level `<note type="source">`** — the 1861–1954 inline encoding (and
    ///    withheld-document `rend="inline"` provenance notes). Unchanged behaviour.
    /// 4. **Top-level untyped note containing `<seg type="source">`** — top-level
    ///    variant of pattern 1.
    ///
    /// Before this chain existed only pattern 3 was scanned, so ~77,000 documents in
    /// 1955–1991 volumes (which all use pattern 1/2) stored no source note at all.
    ///
    /// All returned text is passed through `normalizeSourceNoteWrapper` so the
    /// `[Source: …]` bracket wrapper collapses to `Source: …` — one stored shape across
    /// both encodings, and the `Source:` prefix is preserved so `SourceNoteParser`'s
    /// narrative branch (→ `citation_era='structured'` rows) fires.
    ///
    /// The chain runs over ``ownFieldNodes(of:)``: for a document the TEI tags as an editorial
    /// note, over the nodes inside its wrapper, where the note is (#1854, index version 76). The
    /// generators' mirror, `DocumentNoteExtractor`, reads such a document the same way.
    public nonisolated static func extractSourceNote(from nodes: [FRUSASTNode]) -> String? {
        locateSourceNote(in: ownFieldNodes(of: nodes))
    }

    /// The locator chain itself, over the nodes it is given: ``extractSourceNote(from:)``'s
    /// patterns 1 to 4 and the deferred fallback.
    private nonisolated static func locateSourceNote(in nodes: [FRUSASTNode]) -> String? {
        // Patterns 1 + 2: <head>-nested notes (1955+ encodings). A whole-note candidate
        // without a `Source:` prefix is deferred (see the pattern-2 gate in the doc
        // comment): when a top-level note also exists, the top-level text is the real
        // citation and the head note is an editorial remark.
        var deferredHeadNote: String?
        for node in nodes {
            guard case .head(let headChildren) = node else { continue }
            for child in headChildren {
                guard case .footnote(_, let type, _, let noteChildren) = child,
                      type == .source || type == .unclassified else { continue }
                if let seg = segSourceText(in: noteChildren) {
                    return normalizeSourceNoteWrapper(seg)
                }
                if type == .source, let body = sourceNoteBody(fromNoteChildren: noteChildren) {
                    if body.hasPrefix("Source:") || body.hasPrefix("[Source:") {
                        return normalizeSourceNoteWrapper(body)
                    }
                    if deferredHeadNote == nil { deferredHeadNote = body }
                }
            }
        }
        // Patterns 3 + 4: top-level notes (pre-1955 inline encoding).
        for node in nodes {
            guard case .footnote(_, let type, _, let noteChildren) = node else { continue }
            if type == .source {
                let t = FRUSASTNode.printedText(of: noteChildren).normalizedWhitespace
                if !t.isEmpty { return normalizeSourceNoteWrapper(t) }
            } else if type == .unclassified, let seg = segSourceText(in: noteChildren) {
                return normalizeSourceNoteWrapper(seg)
            }
        }
        // Deferred pattern-2 fallback: a non-`Source:`-prefixed head note with no
        // top-level alternative (~1,991 docs, e.g. frus1961-63 microfiche supplements).
        if let deferred = deferredHeadNote {
            return normalizeSourceNoteWrapper(deferred)
        }
        return nil
    }

    // MARK: - Body footnotes (#784)

    /// Every **body** footnote of one document, in reading order — the input the external-citation
    /// harvest runs over.
    ///
    /// "Body" excludes the two kinds of note that describe *this* document's provenance rather than
    /// pointing outside it:
    /// - `<note type="source">` and any note carrying a `<seg type="source">`, which are the source
    ///   note itself (patterns 3 and 4 of ``extractSourceNote(from:)``'s locator chain);
    /// - a note that is a **direct child of the document's direct-child `<head>`**, which in the
    ///   pre-1950 encoding is a second provenance statement beside the decimal file number —
    ///   `frus1937v01/d29` footnote 1 is, in full, *"Photostatic copy obtained from the Franklin D.
    ///   Roosevelt Library, Hyde Park, N. Y."* Harvesting that would report the editors pointing
    ///   outside the printed record when they were describing the printed record itself. Measured
    ///   over the shippable corpus: 533 head-nested notes carry an anchor.
    ///
    /// Two structural details exist for **parity with `DocumentFootnoteExtractor`**, the generator's
    /// XML twin, which `RealTEIFootnoteParityTests` pins over real volumes:
    /// 1. A single `.editorialNote` wrapper is unwrapped first. The app wraps an editorial note's
    ///    whole content in one node; the generator sees the same children as direct children of the
    ///    `<div>`, so without the unwrap "direct child of the head" would mean different things on
    ///    the two sides.
    /// 2. A note nested inside another note is never captured separately — the outer note's
    ///    `plainText` already contains it, and capturing both would count one citation twice.
    /// 3. A citation inside a NESTED note is filed under the OUTER note's label, because the
    ///    inner note is never captured separately (detail 2 above). Measured: 3 outer notes carry
    ///    a nested one corpus-wide, and in `frus1950v01/d1` the outer note has no `@n` while the
    ///    inner prints "2" — so that citation stores a nil label where the reader shows 2. Named
    ///    here because it is the one case where the packet and the page can legitimately differ.
    nonisolated static func collectBodyFootnotes(from nodes: [FRUSASTNode]) -> [BodyFootnote] {
        var top = nodes
        if top.count == 1, case .editorialNote(let inner) = top[0] { top = inner }
        var notes: [BodyFootnote] = []
        for node in top {
            if case .head(let headChildren) = node {
                for child in headChildren {
                    if case .footnote = child { continue }
                    collectBodyFootnotes(from: child, into: &notes)
                }
                continue
            }
            collectBodyFootnotes(from: node, into: &notes)
        }
        return notes
    }

    /// One harvested body footnote: its text, and the label the volume PRINTED for it.
    ///
    /// The two travel together because they are read in one walk over one parse (#1322). The
    /// ordinal a caller derives by enumerating this array is a reading POSITION among the notes
    /// this walk keeps; `label` is what the page shows. They are different numbering systems and
    /// no arithmetic converts one into the other — measured over the corpus, `ordinal + 1` equals
    /// the printed label for 92,275 of 469,188 body notes, because numbering runs chapter-
    /// continuously in pre-1950 volumes, restarts inside attachments, and is sometimes a symbol.
    nonisolated struct BodyFootnote: Sendable {
        /// The note's normalised plain text — unchanged by #1322, joined as printed since #1421.
        let text: String
        /// The trimmed printed `@n`, or `nil` when the volume printed none. Normalised through
        /// `ASTToRenderNodeConverter.printedLabel(from:)`, the same rule the reader draws.
        let label: String?
    }

    /// Depth-first half of ``collectBodyFootnotes(from:)``.
    nonisolated private static func collectBodyFootnotes(from node: FRUSASTNode,
                                                         into notes: inout [BodyFootnote]) {
        if case .footnote(_, let type, let printedNumber, let children) = node {
            guard type != .source, segSourceText(inAnyDescendantOf: children) == nil else { return }
            let text = FRUSASTNode.printedText(of: children).normalizedWhitespace
            if !text.isEmpty {
                notes.append(BodyFootnote(
                    text: text,
                    label: ASTToRenderNodeConverter.printedLabel(from: printedNumber)))
            }
            return
        }
        for child in node.children { collectBodyFootnotes(from: child, into: &notes) }
    }

    /// The text of the first `<seg type="source">` anywhere beneath `nodes`, or `nil`.
    ///
    /// Unlike ``segSourceText(in:)``, which recurses only through `.paragraph` because that is
    /// where the *source-note* chain looks, this searches the whole subtree: a note carrying a
    /// source segment at any depth is provenance, not an editorial annotation, and the generator's
    /// XML pass sees it wherever it sits.
    /// The document's own pre-1906 despatch/instruction serial, or `nil` (#965).
    ///
    /// FRUS prints it in a `<seg rendition="#left">No. 74.]</seg>` above the text — the number the
    /// sending post gave its outgoing correspondence. **No TEI parser change was needed**: `<seg>`
    /// is already preserved as `.unknown("seg", …)`, the same route `segSourceText` takes, so this
    /// mirrors that traversal rather than adding a typed case.
    ///
    /// Takes the FIRST segment the grammar accepts, in document order, because the printed serial
    /// sits above the body while a document's enclosures carry their own markers further down.
    /// Those markers are refused by `DespatchSerialGrammar` rather than by position — 17,078 of
    /// them corpus-wide name a serial belonging to the despatch the enclosure travelled in, and
    /// attributing one to the carrying document would be wrong every time.
    nonisolated static func extractDespatchSerial(from nodes: [FRUSASTNode]) -> String? {
        for node in nodes {
            if case .unknown(let name, _, let children) = node, name == "seg" {
                let text = FRUSASTNode.printedText(of: children).normalizedWhitespace
                if let serial = DespatchSerialGrammar.serial(inSegment: text) {
                    // Stored as the reader would quote it: the number with its half-step and
                    // letter, and the series qualifier when the post kept more than one sequence
                    // (a bare "4" is ambiguous across a Greek and a Diplomatic series).
                    if let qualifier = serial.qualifier {
                        return "\(serial.displayNumber) (\(qualifier))"
                    }
                    return serial.displayNumber
                }
            }
            if let found = extractDespatchSerial(from: node.children) { return found }
        }
        return nil
    }

    nonisolated static func segSourceText(inAnyDescendantOf nodes: [FRUSASTNode]) -> String? {
        for node in nodes {
            if case .unknown(let name, let attrs, let children) = node,
               name == "seg", attrs["type"] == "source" {
                let t = FRUSASTNode.printedText(of: children).normalizedWhitespace
                if !t.isEmpty { return t }
            }
            if let t = segSourceText(inAnyDescendantOf: node.children) { return t }
        }
        return nil
    }

    /// Returns the plain text of the first `<seg type="source">` in `nodes`, recursing
    /// into `.paragraph` wrappers (some volumes wrap each seg in a `<p>`). `<seg>` is not
    /// a first-class AST node — the parser preserves it as `.unknown("seg", …)`.
    /// Returns `nil` when no non-empty source segment exists.
    nonisolated static func segSourceText(in nodes: [FRUSASTNode]) -> String? {
        for node in nodes {
            switch node {
            case .unknown(let name, let attrs, let children)
                    where name == "seg" && attrs["type"] == "source":
                let t = FRUSASTNode.printedText(of: children).normalizedWhitespace
                if !t.isEmpty { return t }
            case .paragraph(let children):
                if let t = segSourceText(in: children) { return t }
            default:
                break
            }
        }
        return nil
    }

    /// Selects the provenance text from the children of a `<head>`-nested
    /// `<note type="source">`: when the note holds `<p>` children, the first paragraph
    /// whose text begins `Source:` / `[Source:` wins (some volumes put a summary
    /// paragraph first); otherwise the whole note's plain text. Returns `nil` for an
    /// empty note.
    nonisolated static func sourceNoteBody(fromNoteChildren noteChildren: [FRUSASTNode]) -> String? {
        for child in noteChildren {
            guard case .paragraph(let pChildren) = child else { continue }
            let t = FRUSASTNode.printedText(of: pChildren).normalizedWhitespace
            if t.hasPrefix("Source:") || t.hasPrefix("[Source:") { return t }
        }
        let whole = FRUSASTNode.printedText(of: noteChildren).normalizedWhitespace
        return whole.isEmpty ? nil : whole
    }

    /// Collapses the `[Source: …]` bracket wrapper (used for withheld-document
    /// provenance notes) to the unbracketed `Source: …` shape, so both TEI encodings
    /// store one consistent form. Text not wrapped in brackets is returned unchanged —
    /// in particular the bare pre-1955 decimal-file notes (`711.00/11–552`) and plain
    /// `Source: …` narratives keep their stored shape exactly.
    nonisolated static func normalizeSourceNoteWrapper(_ text: String) -> String {
        StoredSourceNote.normalizeWrapper(text)
    }

    /// `body_text`: every node's text, footnotes included, joined as the page prints it (#1421) and
    /// whitespace-collapsed.
    ///
    /// It is searched (FTS5 tokenises it; brackets and stops are separators there, so the printed
    /// join changes no token), and it is SHOWN: keyword and Meaning-search snippets, Related
    /// Documents and Project Home rows, the concordance, Spotlight's description, exports, and the
    /// excerpt verifier's haystack. A block the reader sets apart keeps a space from its neighbours
    /// here; the reader's own flat text runs blocks together, which is the one place the two differ
    /// by design besides the footnotes this string inlines.
    public nonisolated static func extractBodyText(from nodes: [FRUSASTNode]) -> String {
        FRUSASTNode.printedText(of: nodes).normalizedWhitespace
    }

    /// Fallback document-number extractor that reads the leading number of the `<head>`
    /// text (e.g. "17. Editorial Note" → "17"), returning `nil` when the head does not begin
    /// with a number.
    ///
    /// Used only when the authoritative `@n` (`FRUSDocumentAST.printedNumber`, the canonical
    /// history.state.gov document number) is absent. Callers should prefer `@n`.
    ///
    /// Reads an editorial note's head through its wrapper, as `extractHeader` does (#1372) — its
    /// own example above is a note's head. Every shipped document carries `@n`, so this changes
    /// no stored value; it keeps the two extractors from disagreeing about the same wrapper.
    ///
    /// Public since FRUS Explorer Light's S25c follow-up: a host numbers a document it opens as the
    /// app's `DocumentViewModel.load` does, `printedNumber ?? extractDocumentNumber(from:)` over the
    /// parsed TEI, for the title it gives the document beside ``extractHeader(from:)``'s head.
    public nonisolated static func extractDocumentNumber(from nodes: [FRUSASTNode]) -> String? {
        if case .editorialNote(let children)? = nodes.first {
            return extractDocumentNumber(from: children)
        }
        for node in nodes {
            if case .head(let c) = node {
                let text = FRUSASTNode.printedText(of: c).trimmingCharacters(in: .whitespaces)
                let parts = text.split(separator: ".", maxSplits: 1)
                if let first = parts.first?.trimmingCharacters(in: .whitespaces), Int(first) != nil {
                    return first
                }
            }
        }
        return nil
    }

    // MARK: - Unified 3-way AST traversal (#4)

    /// Collects cross-references, person-name refs, and page ranges in a single
    /// recursive AST walk, replacing the three separate full-tree traversals that
    /// `extractCrossReferences`, `extractPersonRefs`, and `extractPageRanges` each
    /// performed independently.
    ///
    /// The existing `extract*` functions are kept for external callers (tests etc.);
    /// `parseAndExtract` uses this unified variant for indexing throughput.
    ///
    /// `personListVolumes` receives every volume a person ref NAMES (`personRefListVolume`), which
    /// `personRefs` cannot carry because its refs are already normalised to the bare fragment.
    ///
    /// The walk without the terms: ``collectDocumentRefs(from:volumeId:documentId:parentReferenceType:enclosingText:citingNote:crossRefs:personRefs:personListVolumes:pageRanges:termParts:part:)``
    /// with the terms it collects dropped, for a caller that reads the other four.
    nonisolated static func collectDocumentRefs(
        from nodes: [FRUSASTNode],
        volumeId: String,
        documentId: String,
        parentReferenceType: String? = nil,
        enclosingText: String? = nil,
        citingNote: [FRUSASTNode]? = nil,
        crossRefs: inout [CrossReferenceRow],
        personRefs: inout Set<String>,
        personListVolumes: inout Set<String>,
        pageRanges: inout [PageRangeRow]
    ) {
        var termParts: [String: TermMentionParts] = [:]
        collectDocumentRefs(from: nodes, volumeId: volumeId, documentId: documentId,
                            parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                            citingNote: citingNote, crossRefs: &crossRefs, personRefs: &personRefs,
                            personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                            termParts: &termParts)
    }

    /// The walk, with the terms its `<gloss>` links name (decisions 172 and 188, index version 76):
    /// `termParts` receives each link's target normalised to its bare id (``normalizeTermRef(_:)``),
    /// once a document however often it is linked, as `personRefs` receives the people, with the
    /// parts of the document that link it OR'd together (``TermMentionParts``).
    ///
    /// `part` is the part `nodes` sit in, which the walk carries down to each link: a heading in
    /// the document's text is `.heading`; a source note, and everything inside it, `.sourceNote`;
    /// any other note `.footnote`. A note on the heading is therefore the note's part, which is how
    /// the source note is printed from 1955, and an editorial note's own text is the part it sits
    /// in, the document's text.
    nonisolated static func collectDocumentRefs(
        from nodes: [FRUSASTNode],
        volumeId: String,
        documentId: String,
        parentReferenceType: String? = nil,
        enclosingText: String? = nil,
        citingNote: [FRUSASTNode]? = nil,
        crossRefs: inout [CrossReferenceRow],
        personRefs: inout Set<String>,
        personListVolumes: inout Set<String>,
        pageRanges: inout [PageRangeRow],
        termParts: inout [String: TermMentionParts],
        part: TermMentionParts = .text
    ) {
        for (index, node) in nodes.enumerated() {
            switch node {

            // ── Cross-references ───────────────────────────────────────────────
            case .crossReference(let target, let targetVolumeId, let children):
                if var row = crossReferenceRow(
                    target: target, targetVolumeId: targetVolumeId,
                    sourceVolumeId: volumeId, sourceDocumentId: documentId,
                    referenceType: parentReferenceType, context: enclosingText) {
                    if case .page(let pageVolumeId, _) = FRUSURLScheme.resolveCrossRefTarget(target, volumeId: targetVolumeId) {
                        // #1509: a reference to a page carries what its footnote names, which decides
                        // among several documents the page names — built from the footnote's
                        // AST as the reader's link builds it (`ASTToRenderNodeConverter`).
                        if let citingNote { row.citing = PageCitationHint(noteChildren: citingNote) }
                        // A18b: a page of ANOTHER volume carries its printed form, read from the
                        // reference's siblings, which rule C reads at store time
                        // (`resolveCrossVolumePageReferences`). A page of this volume — a bare
                        // anchor, or one written with its own volume's prefix — needs none: the
                        // same-volume pass resolves every form against the volume's own pages.
                        if let pageVolumeId, pageVolumeId != volumeId {
                            row.pageForm = PageReferenceForm.form(ofPageReferenceAt: index, in: nodes)
                        }
                    }
                    crossRefs.append(row)
                }
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                    citingNote: citingNote,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part)

            // ── Term links (decision 172) ──────────────────────────────────────
            case .gloss(let ref, let children):
                if let ref, let normalised = normalizeTermRef(ref) {
                    termParts[normalised, default: []].insert(part)
                }
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                    citingNote: citingNote,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part)

            // ── Person-name links ──────────────────────────────────────────────
            case .persName(let ref, let children):
                if let ref, let normalised = normalizePersonRef(ref) {
                    personRefs.insert(normalised)
                    if let listVolume = personRefListVolume(ref) { personListVolumes.insert(listVolume) }
                }
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                    citingNote: citingNote,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part)

            // ── Page breaks ────────────────────────────────────────────────────
            case .pageBreak(let pageNumber):
                pageRanges.append(pageRangeRow(volumeId: volumeId, documentId: documentId,
                                               pageNumber: pageNumber))

            // ── Footnote — captures enclosing text for cross-ref context ───────
            case .footnote(_, let type, _, let children):
                let refType: String
                switch type {
                case .editorial: refType = "editorialNote"
                default:         refType = "footnote"
                }
                let noteText = truncateContext(
                    FRUSASTNode.printedText(of: children).normalizedWhitespace
                )
                // Decision 188: a source note, and everything inside it, is the source note's part;
                // any other note is a footnote's.
                let notePart: TermMentionParts =
                    type == .source || part == .sourceNote ? .sourceNote : .footnote
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: refType,
                    enclosingText: noteText.isEmpty ? nil : noteText,
                    citingNote: children,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: notePart)

            // ── Editorial notes — captures enclosing text ──────────────────────
            case .editorialNote(let children):
                let editorialText = truncateContext(
                    FRUSASTNode.printedText(of: children).normalizedWhitespace
                )
                // A reference in an editorial note's own text is in no footnote: no hint (#1509).
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: "editorialNote",
                    enclosingText: editorialText.isEmpty ? nil : editorialText,
                    citingNote: nil,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part)

            // ── The heading (decision 188) ─────────────────────────────────────
            // Its words are the heading's part where it sits in the document's text. A note on it
            // takes the note's part, above: from 1955 the source note is a footnote on the heading.
            case .head(let children):
                collectDocumentRefs(from: children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                    citingNote: citingNote,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part == .text ? .heading : part)

            // ── All other nodes — recurse into children ────────────────────────
            default:
                collectDocumentRefs(from: node.children, volumeId: volumeId, documentId: documentId,
                    parentReferenceType: parentReferenceType, enclosingText: enclosingText,
                    citingNote: citingNote,
                    crossRefs: &crossRefs, personRefs: &personRefs, personListVolumes: &personListVolumes, pageRanges: &pageRanges,
                    termParts: &termParts, part: part)
            }
        }
    }

    /// The row one `<ref>` is collected as, or `nil` for a `<ref>` that is no cross-reference: one
    /// with an empty target, and (#1613) a web or mail address, which until index version 66 was
    /// stored as a document named after the address (80 rows beginning `http` and 46 that were
    /// `mailto:history@state.gov`, in a full index at version 65).
    ///
    /// The row holds the target as written: `target_document_id` is the text after the `#`, or
    /// the whole target when it has none. A target that names a footnote or a whole volume also
    /// carries what it settles as (``SettledCrossReferenceTarget``), applied by
    /// `settleCrossReferenceTargets` once the broken-reference pass has read the raw row. Both
    /// walks build their rows here, so they cannot disagree about a target.
    nonisolated static func crossReferenceRow(
        target: String,
        targetVolumeId: String?,
        sourceVolumeId: String,
        sourceDocumentId: String,
        referenceType: String?,
        context: String?
    ) -> CrossReferenceRow? {
        let targetDocId = target.hasPrefix("#")
            ? String(target.dropFirst())
            : (target.components(separatedBy: "#").last ?? target)
        guard !targetDocId.isEmpty else { return nil }
        let destination = FRUSURLScheme.resolveCrossRefTarget(target, volumeId: targetVolumeId)
        if case .external = destination { return nil }
        return CrossReferenceRow(
            sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
            targetVolumeId: targetVolumeId, targetDocumentId: targetDocId,
            referenceType: referenceType ?? "footnote",
            context: context,
            settled: SettledCrossReferenceTarget(destination)
        )
    }

    /// Recursively extracts `<ref>` cross-references from an AST node array.
    ///
    /// When a `<ref>` element appears inside a `<note>` or `<div type="editorialNote">`,
    /// the surrounding note's plain text is captured and stored in `context` (truncated
    /// to 500 characters at the nearest word boundary). This allows the cross-reference
    /// graph view to display the surrounding passage as an edge label.
    ///
    /// `<ref>` elements that appear directly in a paragraph (not inside a note) receive
    /// `context: nil` because there is no meaningful enclosing text to surface.
    ///
    /// - Parameters:
    ///   - nodes: The AST nodes to search.
    ///   - sourceVolumeId: Volume ID of the document containing the `<ref>`.
    ///   - sourceDocumentId: Document ID of the document containing the `<ref>`.
    ///   - parentReferenceType: Reference type inherited from the enclosing note.
    ///   - enclosingText: Plain text of the immediately enclosing `<note>` or
    ///     `<div type="editorialNote">`, truncated to 500 characters. `nil` when
    ///     the `<ref>` is not inside any note element.
    nonisolated static func extractCrossReferences(
        from nodes: [FRUSASTNode],
        sourceVolumeId: String,
        sourceDocumentId: String,
        parentReferenceType: String? = nil,
        enclosingText: String? = nil
    ) -> [CrossReferenceRow] {
        var result: [CrossReferenceRow] = []
        for node in nodes {
            switch node {
            case .crossReference(let target, let targetVolumeId, let children):
                if let row = crossReferenceRow(
                    target: target, targetVolumeId: targetVolumeId,
                    sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
                    referenceType: parentReferenceType, context: enclosingText) {
                    result.append(row)
                }
                result.append(contentsOf: extractCrossReferences(
                    from: children,
                    sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
                    parentReferenceType: parentReferenceType,
                    enclosingText: enclosingText
                ))
            case .footnote(_, let type, _, let children):
                let refType: String
                switch type {
                case .editorial: refType = "editorialNote"
                default:         refType = "footnote"
                }
                // Compute plain text of this note to pass as context for any <ref> inside it.
                let noteText = truncateContext(
                    FRUSASTNode.printedText(of: children).normalizedWhitespace
                )
                result.append(contentsOf: extractCrossReferences(
                    from: children,
                    sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
                    parentReferenceType: refType,
                    enclosingText: noteText.isEmpty ? nil : noteText
                ))
            case .editorialNote(let children):
                let editorialText = truncateContext(
                    FRUSASTNode.printedText(of: children).normalizedWhitespace
                )
                result.append(contentsOf: extractCrossReferences(
                    from: children,
                    sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
                    parentReferenceType: "editorialNote",
                    enclosingText: editorialText.isEmpty ? nil : editorialText
                ))
            default:
                result.append(contentsOf: extractCrossReferences(
                    from: node.children,
                    sourceVolumeId: sourceVolumeId, sourceDocumentId: sourceDocumentId,
                    parentReferenceType: parentReferenceType,
                    enclosingText: enclosingText
                ))
            }
        }
        return result
    }

    /// Truncates `text` to `maxLength` characters at the last word boundary within
    /// that limit, appending `"…"` when truncation occurs.
    ///
    /// Preserves the full text when it is ≤ `maxLength` characters.
    nonisolated private static func truncateContext(_ text: String, maxLength: Int = 500) -> String {
        guard text.count > maxLength else { return text }
        let prefix = text.prefix(maxLength)
        if let lastSpace = prefix.lastIndex(of: " ") {
            return String(prefix[..<lastSpace]) + "…"
        }
        // No word boundary found — hard truncate.
        return String(prefix) + "…"
    }

    /// The persons a document names on its `@ana` (#1599, index version 67): the id of each
    /// pointer that the volume's own persons list holds, which is the form `person_mentions`
    /// keys a mention by.
    ///
    /// `frus1981-88v16` names the people each document mentions this way and marks none in its
    /// text, so until 67 the index held no mention for any of its 88 documents: 622 pointers to
    /// 117 of the 120 people its list holds. A pointer to a term, to nothing in the list, or into
    /// another file leaves no mention: what a pointer names is known only from the list that
    /// holds its target, which is also how `ASTToRenderNodeConverter` sorts them for the reader.
    ///
    /// - Parameters:
    ///   - pointers: `FRUSDocumentAST.annotatedReferences`.
    ///   - persons: The `ref` of every entry of the volume's persons list.
    nonisolated static func annotatedPersonRefs(_ pointers: [String], persons: Set<String>) -> Set<String> {
        Set(pointers.compactMap(FRUSDocumentAST.annotatedId).filter(persons.contains))
    }

    /// Normalises a TEI `persName/@ref` to the bare per-volume person id used as the
    /// `persons`/`person_mentions` join key (people-eval finding E, date-index v13).
    ///
    /// Handles all three ref shapes found in the corpus:
    /// - `"p_AH1"` — already bare (returned as-is);
    /// - `"#p_AH1"` — same-volume fragment with the usual leading `#`;
    /// - `"frus1918Supp01v01#p_LR1"` — a split-set volume pointing its body at the sibling
    ///   part's persons list. Each part of a split set carries its own copy of the set's
    ///   persons list, so recording the mention under the bare fragment joins the mentioning
    ///   volume's own `persons` row (and its rollup membership) — storing the prefixed string
    ///   joined nothing and lost 6,486 mentions across 9 volumes.
    ///
    /// Returns `nil` for an empty ref or an empty fragment (`"vol#"`), which must produce no
    /// `person_mentions` row.
    nonisolated static func normalizePersonRef(_ ref: String) -> String? {
        guard let hash = ref.lastIndex(of: "#") else { return ref.isEmpty ? nil : ref }
        let fragment = String(ref[ref.index(after: hash)...])
        return fragment.isEmpty ? nil : fragment
    }

    /// Normalises a `<gloss>` link's target to the bare id of the term it names, the key of the
    /// volume's `terms` rows (decision 172, index version 76): `"#t_NSC1"` → `"t_NSC1"`, by the
    /// rule ``normalizePersonRef(_:)`` gives a person's ref. Measured over the 553 catalogue volumes
    /// at corpus `216cdb764`: 1,351,198 of the links that carry a target name a term of their own
    /// volume (`#t_…`), and one names none (`frus1977-80v26`'s `_#…`). A gloss with no target, the
    /// sender's and recipient's markup in a heading (`<gloss type="from">`), names no term.
    ///
    /// - Returns: The id, or `nil` for an empty target or fragment.
    nonisolated static func normalizeTermRef(_ ref: String) -> String? {
        normalizePersonRef(ref)
    }

    /// The terms of `terms` (the volume's own list) that a document's `@ana` pointers name: how
    /// `frus1981-88v16` names the terms its documents use, as it names their people (#1599). 419 of
    /// its pointers name a term (corpus `216cdb764`).
    nonisolated static func annotatedTermRefs(_ pointers: [String], terms: Set<String>) -> Set<String> {
        Set(pointers.compactMap(FRUSDocumentAST.annotatedId).filter(terms.contains))
    }

    /// The volume whose persons list a `persName` ref points into, when the ref names one:
    /// `"frus1932v03#p_JNT1"` → `"frus1932v03"`. `nil` for a bare or `#`-leading ref.
    ///
    /// This is exactly the prefix `normalizePersonRef` discards. The index keeps it for a volume
    /// with no persons list of its own, whose refs all point into a sibling's list
    /// (`person_list_sources`, `resolveBorrowedPersonLists`). Whether the named volume is a
    /// DIFFERENT volume is the caller's test.
    nonisolated static func personRefListVolume(_ ref: String) -> String? {
        guard let hash = ref.lastIndex(of: "#") else { return nil }
        let prefix = String(ref[..<hash])
        return prefix.isEmpty ? nil : prefix
    }

    /// Recursively collects all `ref` attribute values from `.persName` nodes.
    ///
    /// Returns a `Set<String>` so each `person_ref` appears at most once per document,
    /// regardless of how many times the name is mentioned. This matches the
    /// `person_mentions` table design: one row per unique person per document.
    ///
    /// Refs are normalised by `normalizePersonRef` (leading `#` and split-set `volumeId#`
    /// prefixes are stripped); `.persName` nodes with a nil/empty ref are excluded.
    nonisolated static func extractPersonRefs(from nodes: [FRUSASTNode]) -> Set<String> {
        var result = Set<String>()
        for node in nodes {
            if case .persName(let ref, let children) = node {
                if let ref, let normalised = normalizePersonRef(ref) {
                    result.insert(normalised)
                }
                result.formUnion(extractPersonRefs(from: children))
            } else {
                result.formUnion(extractPersonRefs(from: node.children))
            }
        }
        return result
    }

    /// The `page_ranges` row for one page number of `documentId` — a `<pb>` inside it, or with
    /// `isStart` the page it begins on (#1503).
    ///
    /// `section_id` is the document's own id, as it always was. A page printed without its number,
    /// which the nineteenth-century volumes write `<pb n="[31]" xml:id="pg_31"/>` (a section's
    /// first page, a page of plates), is the arabic page 31 (#1503); the parser reads it as
    /// `PageNumber.unnumbered`, which the reader shows with its brackets, and a citation of page 31
    /// means it. A bracketed break of another pagination, `pg-seq-3`, is not the volume's page and
    /// stays unparseable (#1503 review round 1). Measured at `550a8c5c5` over the 548 volumes that
    /// are not microfiche supplements (`tools/page-citations/brackets.py`): 14 `pg_N` breaks inside
    /// documents, 358 document starts, and 6 starts on another pagination's (`frus1871` d1–d6).
    ///
    /// A digit break of another pagination (`PageNumber.otherPagination`, #1511) is stored with its
    /// number under its own type, `other-pagination`, which no page lookup reads (they read
    /// `arabic` rows only): the President's message's own page 20 is not the volume's page 20.
    ///
    /// A break that prints a misprint and the editors' reading of it, `<pb n="254 [524]" xml:id="pg_524"/>`
    /// (`PageNumber.misnumbered`, #2075, index version 77), is the arabic page the bracket and the id
    /// name, 524, with its `@n` as written: the four such breaks in the 553 catalogue volumes were
    /// unparseable rows until 77, so 42 page links to them opened nothing.
    nonisolated static func pageRangeRow(volumeId: String, documentId: String,
                                         pageNumber: PageNumber, isStart: Bool = false) -> PageRangeRow {
        let type: String; let intVal: Int?; let raw: String
        switch pageNumber {
        case .arabic(let n):      (type, intVal, raw) = ("arabic", n, "\(n)")
        case .roman(let n):       (type, intVal, raw) = ("roman", n, "\(n)")
        case .prefixed(let s):    (type, intVal, raw) = ("prefixed", nil, s)
        case .unparseable(let s): (type, intVal, raw) = ("unparseable", nil, s)
        case .unnumbered(let n):  (type, intVal, raw) = ("arabic", n, "[\(n)]")
        case .otherPagination(let n): (type, intVal, raw) = ("other-pagination", n, "\(n)")
        // A misprint is the page the editors' bracket and the break's id name (#2075, index version 77).
        case .misnumbered(let printed, let n): (type, intVal, raw) = ("arabic", n, "\(printed) [\(n)]")
        }
        return PageRangeRow(volumeId: volumeId, documentId: documentId, sectionId: documentId,
                            pageNumberType: type, pageNumberInt: intVal, pageNumberRaw: raw,
                            isStart: isStart)
    }

    nonisolated static func extractPageRanges(
        from nodes: [FRUSASTNode],
        volumeId: String,
        documentId: String
    ) -> [PageRangeRow] {
        var result: [PageRangeRow] = []
        for node in nodes {
            if case .pageBreak(let pageNumber) = node {
                result.append(pageRangeRow(volumeId: volumeId, documentId: documentId,
                                           pageNumber: pageNumber))
            } else {
                result.append(contentsOf: extractPageRanges(
                    from: node.children, volumeId: volumeId, documentId: documentId
                ))
            }
        }
        return result
    }

    // MARK: - Date Extraction

    /// Holds the date attributes from a single `<date>` AST node plus its context.
    private struct DateNodeInfo {
        let when: String?
        let from: String?
        let to: String?
        let notBefore: String?
        let notAfter: String?
        let inDateline: Bool
    }

    /// Recursively collects all `.date` AST nodes, tagging each with whether it appears
    /// inside a `.dateline`. Descends into `.opener` (datelines often live there) but
    /// does **not** descend into `.footnote` — footnote dates reference other documents
    /// and must not corrupt the enclosing document's own date index.
    nonisolated private static func collectDateNodes(
        _ nodes: [FRUSASTNode],
        inDateline: Bool
    ) -> [DateNodeInfo] {
        var results: [DateNodeInfo] = []
        for node in nodes {
            switch node {
            case .date(let when, let from, let to, let notBefore, let notAfter, _, let children):
                results.append(DateNodeInfo(when: when, from: from, to: to,
                                            notBefore: notBefore, notAfter: notAfter,
                                            inDateline: inDateline))
                results.append(contentsOf: collectDateNodes(children, inDateline: inDateline))
            case .dateline(let children):
                results.append(contentsOf: collectDateNodes(children, inDateline: true))
            case .opener(let children):
                results.append(contentsOf: collectDateNodes(children, inDateline: inDateline))
            case .footnote:
                break
            default:
                results.append(contentsOf: collectDateNodes(node.children, inDateline: inDateline))
            }
        }
        return results
    }

    /// Extracts the best available ISO 8601 date string from the document's AST nodes.
    ///
    /// Priority order:
    ///   1. `@when` on a `.date` node inside a `.dateline` — exact day-level date.
    ///   2. `@from` on a `.date` node inside a `.dateline` — range start.
    ///   3. `@notBefore` on a `.date` node inside a `.dateline` — approximate start.
    ///   4. `@when` on a `.date` node anywhere in the document body.
    ///   5. Plain-text heuristic (`parseDateISO`) applied to the dateline string — legacy fallback.
    ///
    /// Returns `nil` only when no date information of any kind can be extracted.
    nonisolated static func extractStructuredDate(from nodes: [FRUSASTNode]) -> String? {
        let dateNodes = collectDateNodes(nodes, inDateline: false)

        if let node = dateNodes.first(where: { $0.inDateline && $0.when != nil }),
           let value = node.when { return normalizeToFullDate(value) }
        if let node = dateNodes.first(where: { $0.inDateline && $0.from != nil }),
           let value = node.from { return normalizeToFullDate(value) }
        if let node = dateNodes.first(where: { $0.inDateline && $0.notBefore != nil }),
           let value = node.notBefore { return normalizeToFullDate(value) }
        if let node = dateNodes.first(where: { $0.when != nil }),
           let value = node.when { return normalizeToFullDate(value) }

        // Step 5: Plain-text heuristic on the dateline string (legacy fallback).
        if let datelineText = extractDateline(from: nodes) {
            return parseDateISO(from: datelineText)
        }
        return nil
    }

    /// Extracts the latest ISO 8601 date string representing the end of the document's
    /// date range. Used as `date_iso_max` when `frus:doc-dateTime-max` is absent.
    ///
    /// Priority:
    ///   1. `@to` on a `.date` inside a `.dateline` — explicit range end.
    ///   2. `@notAfter` on a `.date` inside a `.dateline` — uncertainty upper bound.
    ///   3. `@when` on a `.date` inside a `.dateline`, expanded to end-of-period.
    ///   4. `@when` on a `.date` anywhere in the document, expanded to end-of-period.
    nonisolated private static func extractStructuredDateMax(from nodes: [FRUSASTNode]) -> String? {
        let dateNodes = collectDateNodes(nodes, inDateline: false)

        if let node = dateNodes.first(where: { $0.inDateline && $0.to != nil }),
           let value = node.to { return normalizeToEndDate(value) }
        if let node = dateNodes.first(where: { $0.inDateline && $0.notAfter != nil }),
           let value = node.notAfter { return normalizeToEndDate(value) }
        if let node = dateNodes.first(where: { $0.inDateline && $0.when != nil }),
           let value = node.when { return normalizeToEndDate(value) }
        if let node = dateNodes.first(where: { $0.when != nil }),
           let value = node.when { return normalizeToEndDate(value) }
        return nil
    }

    /// Extracts the full date range (min, max) for a document.
    ///
    /// Uses the authoritative `frus:doc-dateTime-min`/`max` attributes from the document
    /// div when present — these are set by the HistoryAtState `update-frus-doc-dates.xsl`
    /// pipeline and represent the editors' curated date assessment. Falls back to
    /// deriving min from `extractStructuredDate` and max from `extractStructuredDateMax`
    /// for volumes not yet processed by that pipeline.
    ///
    /// The min date is normalized via `normalizeToFullDate` (earliest point in period);
    /// the max via `normalizeToEndDate` (latest point). For exact single-day documents,
    /// min and max are equal. For imprecise year-only documents, min = Jan 1 and
    /// max = Dec 31. This enables interval overlap filtering rather than point comparison.
    nonisolated static func extractDateRange(
        from nodes: [FRUSASTNode],
        dateTimeMin: String? = nil,
        dateTimeMax: String? = nil
    ) -> (min: String?, max: String?) {
        // #1326: `frus:doc-dateTime-*` is an INSTANT, which the corpus's own build normalises to
        // -05:00, so its first ten characters are not the day the document is dated. When the
        // editors' own `<date>` names the SAME INSTANT, its local rendering is the day they meant
        // and this takes it instead. Nothing else changes: a `<date>` naming a different instant,
        // or none at all, leaves the attribute's own day exactly where it was.
        let dateNodes = collectDateNodes(nodes, inDateline: false)

        let min: String?
        if let dtMin = dateTimeMin {
            min = sameInstantDay(instant: dtMin,
                                 attribute: winningMinDateAttribute(from: dateNodes)?.raw)
                ?? normalizeToFullDate(dtMin)
        } else {
            min = extractStructuredDate(from: nodes)
        }

        var max: String?
        if let dtMax = dateTimeMax {
            max = sameInstantDay(instant: dtMax,
                                 attribute: winningMaxDateAttribute(from: dateNodes))
                ?? normalizeToEndDate(dtMax)
            // The owner's answer 212 (#2071, index version 78): where the corpus's two values are one moment, the
            // document is dated to one day, the start's. #1326 reads each end from its own `<date>`, and in
            // `frus1981-88v13` d322 the two are different `<date>`s: the start is the Paris dateline's
            // `1982-06-04T00:00:00+01:00`, the moment both values name, and the end a later dateline's
            // `@notAfter`, which names another, so the end fell back to the value's −05:00 day, 3 June, before
            // the start. Of 314,616 documents with both values at corpus `216cdb764`, it is the only one this
            // moves. The values compare as written, since the corpus's build writes both at −05:00, so no
            // instant is read for it; a value with no time (`1982`, the whole year) names no moment and keeps
            // its end.
            if let dtMin = dateTimeMin, dtMin == dtMax, dtMax.contains("T"), let min {
                max = min
            }
        } else {
            // Derive max from the date nodes, then fall back to expanding min to end-of-period
            // so that a year-only min of "1969-01-01" also produces a max of "1969-12-31".
            max = extractStructuredDateMax(from: nodes) ?? min.map { normalizeToEndDate($0) }
        }

        return (min: min, max: max)
    }

    /// Extracts the document's date interval **and** its original precision/certainty.
    ///
    /// `min`/`max` are identical to `extractDateRange` (the normalized full `yyyy-MM-dd`
    /// interval stored in `date_iso`/`date_iso_max`). `precision`/`certainty` are the new
    /// metadata: they describe the *original* TEI encoding before normalization, so the UI
    /// can render a year-only document as "1969" rather than the false "January 1, 1969"
    /// that the padded `date_iso` implies.
    ///
    /// - `precision` is derived from the component count of the raw `<date>` attribute that
    ///   wins the MIN selection (the same priority as `extractStructuredDate`). When the
    ///   value comes only from the authoritative `frus:doc-dateTime-*` attributes (no
    ///   `<date>` node), precision is `.day`. When it comes from the plain-text heuristic,
    ///   precision is `nil`.
    /// - `certainty` reflects which attribute drove the date: `.exact` (`@when`), `.range`
    ///   (`@from`/`@to`, or differing `doc-dateTime` bounds), `.approximate`
    ///   (`@notBefore`/`@notAfter`), or `.textOnly` (heuristic fallback).
    nonisolated static func extractDateMetadata(
        from nodes: [FRUSASTNode],
        dateTimeMin: String? = nil,
        dateTimeMax: String? = nil
    ) -> (min: String?, max: String?, precision: DatePrecision?, certainty: DateCertainty?) {
        let (minISO, maxISO) = extractDateRange(from: nodes, dateTimeMin: dateTimeMin, dateTimeMax: dateTimeMax)

        // Prefer the granularity of an explicit <date> attribute — it carries the editors'
        // original precision, which the resolved doc-dateTime bounds do not.
        let dateNodes = collectDateNodes(nodes, inDateline: false)
        if let win = winningMinDateAttribute(from: dateNodes) {
            return (minISO, maxISO, precisionOf(win.raw), win.certainty)
        }
        // Authoritative editorial bounds with no <date> attribute: day-precise; a range
        // when the two bounds resolve to different days.
        if let dtMin = dateTimeMin {
            let minDay = normalizeToFullDate(dtMin)
            let maxDay = dateTimeMax.map(normalizeToFullDate) ?? minDay
            return (minISO, maxISO, .day, minDay == maxDay ? .exact : .range)
        }
        // Date (if any) came from the plain-text heuristic on the dateline string.
        if minISO != nil {
            return (minISO, maxISO, nil, .textOnly)
        }
        return (nil, nil, nil, nil)
    }

    /// Returns the raw (un-normalized) date string and certainty that drive the document's
    /// MIN date, following the same priority order as `extractStructuredDate`.
    nonisolated private static func winningMinDateAttribute(
        from dateNodes: [DateNodeInfo]
    ) -> (raw: String, certainty: DateCertainty)? {
        if let n = dateNodes.first(where: { $0.inDateline && $0.when != nil }), let v = n.when {
            return (v, .exact)
        }
        if let n = dateNodes.first(where: { $0.inDateline && $0.from != nil }), let v = n.from {
            return (v, .range)
        }
        if let n = dateNodes.first(where: { $0.inDateline && $0.notBefore != nil }), let v = n.notBefore {
            return (v, .approximate)
        }
        if let n = dateNodes.first(where: { $0.when != nil }), let v = n.when {
            return (v, .exact)
        }
        return nil
    }

    /// The `<date>` attribute that decides the document's END day, in the same priority
    /// `extractStructuredDateMax` uses (#1326).
    ///
    /// Its min-side twin `winningMinDateAttribute` has existed since the precision work; the max
    /// side only ever had `extractStructuredDateMax`, which normalises as it selects, so the raw
    /// attribute was unavailable to compare against `frus:doc-dateTime-max`.
    nonisolated private static func winningMaxDateAttribute(
        from dateNodes: [DateNodeInfo]
    ) -> String? {
        if let n = dateNodes.first(where: { $0.inDateline && $0.to != nil }), let v = n.to {
            return v
        }
        if let n = dateNodes.first(where: { $0.inDateline && $0.notAfter != nil }),
           let v = n.notAfter { return v }
        if let n = dateNodes.first(where: { $0.inDateline && $0.when != nil }), let v = n.when {
            return v
        }
        if let n = dateNodes.first(where: { $0.when != nil }), let v = n.when { return v }
        return nil
    }

    /// The day an editors' `<date>` states, when it denotes the SAME INSTANT as the corpus's
    /// `frus:doc-dateTime-*` attribute — otherwise `nil`, leaving the caller's own rule alone
    /// (#1326).
    ///
    /// `update-frus-doc-dates.xsl` writes the attribute through `adjust-dateTime-to-timezone` at
    /// `-PT5H`, which PRESERVES the instant and rewrites the local fields. It is therefore "this
    /// moment, expressed at -05:00", and was never meant to be read as a calendar day. Reading its
    /// first ten characters put 11,888 documents on the wrong day — 11,757 of them a day early —
    /// across 482 of 553 volumes: any document whose own offset is east of -05:00 and whose local
    /// time falls before 05:00 moves back a day, which includes Washington itself for half the
    /// year, because the stylesheet uses EST all year round. `frus1961-63v11/d39`, a telegram the
    /// volume prints as *Washington, October 22, 1962, 12:17 a.m.* and the Department filed under
    /// `737.00/10-2262`, was indexed as 21 October 1962.
    ///
    /// The equality is the whole guard. Where the two name the same moment, the `<date>`'s own
    /// rendering is the editors' day and the attribute's is an artifact of the normalisation; where
    /// they name different moments the corpus is asserting something the dateline does not, and
    /// this returns `nil` rather than choosing between them. Measured over the 553 manifest
    /// volumes, that moves 11,846 rows and leaves 93 — including 50 where the app and the
    /// stylesheet pick different `<date>` NODES, a separate and smaller divergence.
    ///
    /// The `<date>`'s value is read first (L91, #2118): one that names a day and no time is no
    /// instant, so the corpus's own value is then not read at all. Both reads are pure, so the order
    /// changes the work and never the answer.
    nonisolated static func sameInstantDay(instant: String?, attribute: String?) -> String? {
        guard let instant, let attribute,
              let attributeMoment = isoInstant(attribute),
              let instantMoment = isoInstant(instant),
              instantMoment == attributeMoment else { return nil }
        // The attribute's own local day, which is what the volume prints.
        return normalizeToFullDate(attribute)
    }

    /// Parses an `xs:dateTime` carrying an explicit offset into an absolute instant, or `nil`.
    ///
    /// Deliberately strict (#1326): a value with no offset, or one that is only a date, has no
    /// instant to compare and must NOT be guessed at — a missing offset read as UTC would make
    /// two different moments compare equal and move a day that should not move.
    ///
    /// Read through the two formatters the process keeps (`ISOInstantReader`, L91), with the options
    /// this rule always used: a value with whole seconds, else one with fractional seconds.
    nonisolated private static func isoInstant(_ raw: String) -> Date? {
        guard raw.contains("T") else { return nil }
        ParseWorkTally.current?.countInstantRead()
        return ISOInstantReader.shared.instant(raw)
    }

    /// Derives `DatePrecision` from the component count of a raw ISO date string
    /// (`"1969"` → `.year`, `"1969-02"` → `.month`, `"1969-02-15"` → `.day`). Any
    /// `xs:dateTime` time portion is stripped first.
    nonisolated private static func precisionOf(_ raw: String) -> DatePrecision {
        let dateOnly = raw.contains("T") ? String(raw.prefix(10)) : raw
        switch dateOnly.split(separator: "-", omittingEmptySubsequences: false).count {
        case 1:  return .year
        case 2:  return .month
        default: return .day
        }
    }

    /// Pads a partial ISO 8601 date string to full `yyyy-MM-dd` precision.
    ///
    /// TEI `@when`/`@from`/`@to` attributes may contain year-only ("1982") or
    /// year-month ("1982-04") values. Storing these as-is breaks the string-comparison
    /// date filter because "1982" < "1982-01-01" lexicographically, causing year-only
    /// documents to be excluded from ranges that include that year.
    ///
    /// Also handles xs:dateTime strings (containing "T") as produced by the
    /// `frus:doc-dateTime-min` attribute — the time portion is stripped before padding.
    ///
    /// Partial dates are treated as the earliest possible date in their period:
    ///   "1982"                         → "1982-01-01"
    ///   "1982-04"                      → "1982-04-01"
    ///   "1982-04-20"                   → "1982-04-20" (unchanged)
    ///   "1982-04-20T00:00:00-05:00"    → "1982-04-20" (time stripped, date unchanged)
    nonisolated static func normalizeToFullDate(_ iso: String) -> String {
        // xs:dateTime strings contain 'T'; extract the date-only portion.
        let dateOnly = iso.contains("T") ? String(iso.prefix(10)) : iso
        let parts = dateOnly.split(separator: "-", omittingEmptySubsequences: false)
        switch parts.count {
        case 1: return "\(dateOnly)-01-01"
        case 2: return "\(dateOnly)-01"
        default: return dateOnly
        }
    }

    /// Pads a partial ISO 8601 date string to its latest possible full `yyyy-MM-dd`.
    ///
    /// Counterpart to `normalizeToFullDate`. Used to compute the `date_iso_max` bound
    /// so that interval overlap filtering includes documents whose stated date range
    /// (e.g. a year-only `@when`) overlaps the query even when the query is mid-year.
    ///
    ///   "1982"                         → "1982-12-31"
    ///   "1982-04"                      → "1982-04-30"
    ///   "1982-04-20"                   → "1982-04-20" (unchanged)
    ///   "1982-04-20T23:59:59-05:00"    → "1982-04-20" (time stripped, date unchanged)
    nonisolated static func normalizeToEndDate(_ iso: String) -> String {
        let dateOnly = iso.contains("T") ? String(iso.prefix(10)) : iso
        let parts = dateOnly.split(separator: "-", omittingEmptySubsequences: false)
        switch parts.count {
        case 1:
            return "\(dateOnly)-12-31"
        case 2:
            let year  = Int(parts[0]) ?? 2000
            let month = Int(parts[1]) ?? 12
            let last  = Self.lastDayOfMonth(year: year, month: month)
            return String(format: "%@-%02d", dateOnly, last)
        default:
            return dateOnly
        }
    }

    /// Gregorian calendar instance shared across all `lastDayOfMonth` calls.
    /// Using a static constant avoids allocating one Calendar per document (316,839) during
    /// a full-corpus re-index (#8).
    nonisolated private static let gregorianCalendar = Calendar(identifier: .gregorian)

    /// Returns the last calendar day of `month` in `year` (Gregorian).
    nonisolated private static func lastDayOfMonth(year: Int, month: Int) -> Int {
        var comps = DateComponents()
        comps.year  = year
        comps.month = month + 1
        comps.day   = 0  // Day 0 of the following month = last day of this month.
        guard let date = gregorianCalendar.date(from: comps) else { return 30 }
        return gregorianCalendar.component(.day, from: date)
    }

    /// Best-effort ISO 8601 date extraction from a dateline string.
    ///
    /// **Legacy fallback only.** Prefer `extractStructuredDate(from:)` which reads
    /// machine-readable `@when`/`@from`/`@to` attributes directly from the AST.
    /// This method is retained only for documents whose `<dateline>` lacks a `<date>`
    /// child element with machine-readable attributes (common in older FRUS volumes
    /// and volumes not yet tagged with `<date when="...">` elements).
    ///
    /// Returns `nil` if no recognizable date pattern is found. Documents without a
    /// parseable date are excluded from date-range–filtered search results.
    ///
    /// **Read in GMT, never the device's zone** (#2046, index version 77). The read keeps no
    /// moment, only the day's string, and a strict formatter in a zone whose clocks skip a day's
    /// midnight reads that day as no date: its day forms failed, and its month-and-year form then
    /// read the dateline's "January 1" as January of the year 1, so `Washington, January 1, 1914.`
    /// stored `0001-01-01` on a device in São Paulo's zone and `1914-01-01` in New York's. GMT
    /// skips no midnight, so every device stores the same day.
    nonisolated static func parseDateISO(from dateline: String) -> String? {
        // Strip trailing periods and city prefixes
        let cleaned = dateline
            .trimmingCharacters(in: .punctuationCharacters)
            .trimmingCharacters(in: .whitespaces)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")

        // Try sliding window over comma-separated segments
        let segments = cleaned.components(separatedBy: ", ")
        let formats: [(String, String)] = [
            ("MMMM d yyyy",  "yyyy-MM-dd"),
            ("MMMM dd yyyy", "yyyy-MM-dd"),
            // Month-year: output as yyyy-MM, then normalizeToFullDate pads to yyyy-MM-01.
            ("MMMM yyyy",    "yyyy-MM"),
        ]
        for (inFmt, outFmt) in formats {
            formatter.dateFormat = inFmt
            for start in 0..<segments.count {
                for length in stride(from: segments.count - start, through: 1, by: -1) {
                    let candidate = segments[start..<(start + length)]
                        .joined(separator: " ")
                        .replacingOccurrences(of: ",", with: "")
                    if let date = formatter.date(from: candidate) {
                        formatter.dateFormat = outFmt
                        return normalizeToFullDate(formatter.string(from: date))
                    }
                }
            }
        }

        // Last resort: 4-digit year — normalize to yyyy-01-01 so string comparisons work.
        if let range = cleaned.range(of: #"\b(1[89]\d\d|20[012]\d)\b"#, options: .regularExpression) {
            return normalizeToFullDate(String(cleaned[range]))
        }
        return nil
    }

    // MARK: - File Discovery

    nonisolated static func findDownloadedVolumes(in directory: URL) -> [(volumeId: String, url: URL)] {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: .skipsHiddenFiles
        ) else { return [] }
        return contents
            .filter { $0.pathExtension == "xml" }
            .map { (volumeId: $0.deletingPathExtension().lastPathComponent, url: $0) }
            .sorted { $0.volumeId < $1.volumeId }
    }

    // MARK: - Auxiliary Table DDL

    /// Called from `init` (nonisolated context) to configure WAL mode and create tables.
    private static func setupDatabase(_ db: OpaquePointer) throws {
        func exec(_ sql: String) throws {
            var errmsg: UnsafeMutablePointer<CChar>?
            let rc = sqlite3_exec(db, sql, nil, nil, &errmsg)
            guard rc == SQLITE_OK else {
                let msg = errmsg.map { String(cString: $0) } ?? "unknown"
                sqlite3_free(errmsg)
                throw IndexingError.sqliteError(code: rc, message: msg)
            }
        }
        // Schema-introspection helpers for idempotent migrations. `name`/`table` are always
        // hardcoded literals here, so string interpolation is safe (no user input).
        func tableExists(_ name: String) -> Bool {
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            let sql = "SELECT 1 FROM sqlite_master WHERE type='table' AND name='\(name)' LIMIT 1"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
            return sqlite3_step(stmt) == SQLITE_ROW
        }
        func columnExists(_ column: String, inTable table: String) -> Bool {
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, "PRAGMA table_info(\(table))", -1, &stmt, nil) == SQLITE_OK
            else { return false }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let c = sqlite3_column_text(stmt, 1), String(cString: c) == column { return true }
            }
            return false
        }
        try exec("PRAGMA journal_mode=WAL")
        try exec("PRAGMA synchronous=NORMAL")
        // Wait up to 5 s for a competing writer instead of failing immediately with
        // SQLITE_BUSY. The FTS5Store connection writes to the same file from a
        // different actor (e.g. background summarization updating summary_text while
        // a volume is being indexed here); without a busy timeout those collisions
        // surface as instant errors that `try?` callers silently swallow.
        try exec("PRAGMA busy_timeout = 5000")
        // Keep temporary structures (sort buffers, CTE materializations) in RAM.
        try exec("PRAGMA temp_store=MEMORY")
        try exec("""
            CREATE TABLE IF NOT EXISTS cross_references (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                source_volume_id TEXT NOT NULL,
                source_document_id TEXT NOT NULL,
                target_volume_id TEXT,
                target_document_id TEXT NOT NULL,
                is_broken INTEGER NOT NULL DEFAULT 0
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_crossref_source ON cross_references(source_volume_id, source_document_id)")
        try exec("CREATE INDEX IF NOT EXISTS idx_crossref_target ON cross_references(target_document_id)")
        // Migrate existing databases that predate Session 17. ALTER TABLE ignores
        // "duplicate column" errors so re-running on an up-to-date DB is safe.
        try? exec("ALTER TABLE cross_references ADD COLUMN reference_type TEXT")
        try? exec("ALTER TABLE cross_references ADD COLUMN context TEXT")
        // Idempotent migration (Session 7 / #240B): flags refs the corpus validation dataset
        // marks unresolvable, so the graph/analytics exclude them and the reading view degrades
        // them. NOT NULL + DEFAULT 0 is legal in ADD COLUMN because a default is supplied.
        try? exec("ALTER TABLE cross_references ADD COLUMN is_broken INTEGER NOT NULL DEFAULT 0")
        // Decision 190, index version 76: on an edge a page pass resolved to one document, the page
        // it cited (`pg_N`, in `target_volume_id` where that is set, else the source volume) and how
        // the document was chosen (`PageSpanResolver.PageResolution`: `one`, `range`, `number`,
        // `day`, `first`). Both NULL on every other row, a page the passes left among them. Nothing
        // that reads the table before 76 selects them.
        try? exec("ALTER TABLE cross_references ADD COLUMN cited_page_id TEXT")
        try? exec("ALTER TABLE cross_references ADD COLUMN page_resolution TEXT")
        try exec("""
            CREATE TABLE IF NOT EXISTS page_ranges (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                volume_id TEXT NOT NULL,
                document_id TEXT NOT NULL,
                section_id TEXT NOT NULL,
                page_number_type TEXT NOT NULL,
                page_number_int INTEGER,
                page_number_raw TEXT NOT NULL,
                is_start INTEGER NOT NULL DEFAULT 0
            )
            """)
        // Idempotent migration (#1503): the row for the page a document begins on. An index built
        // before it has none, which the page lookup reads as "no start recorded" until the
        // `currentDateIndexVersion` 61 re-index writes them.
        try? exec("ALTER TABLE page_ranges ADD COLUMN is_start INTEGER NOT NULL DEFAULT 0")
        try exec("CREATE INDEX IF NOT EXISTS idx_page_ranges_volume ON page_ranges(volume_id, page_number_type, page_number_int)")
        try exec("CREATE INDEX IF NOT EXISTS idx_page_ranges_document ON page_ranges(volume_id, document_id)")
        try exec("""
            CREATE TABLE IF NOT EXISTS document_dates (
                volume_id TEXT NOT NULL,
                document_id TEXT NOT NULL,
                date_iso TEXT,
                date_iso_max TEXT,
                date_precision TEXT,
                date_certainty TEXT,
                PRIMARY KEY (volume_id, document_id)
            )
            """)
        // Idempotent migration for databases that predate Session 76.
        try? exec("ALTER TABLE document_dates ADD COLUMN date_iso_max TEXT")
        // Idempotent migration for databases that predate Session 163 (precision/certainty).
        try? exec("ALTER TABLE document_dates ADD COLUMN date_precision TEXT")
        try? exec("ALTER TABLE document_dates ADD COLUMN date_certainty TEXT")
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_dates ON document_dates(date_iso)")
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_dates_max ON document_dates(date_iso_max)")
        try exec("""
            CREATE TABLE IF NOT EXISTS document_cache (
                volume_id TEXT NOT NULL,
                document_id TEXT NOT NULL,
                document_number TEXT,
                header TEXT NOT NULL,
                dateline TEXT,
                source_note TEXT,
                body_text TEXT NOT NULL,
                subject_tag_ids TEXT,
                user_tag_ids TEXT,
                summary_text TEXT,
                note_text TEXT,
                is_editorial_note INTEGER NOT NULL DEFAULT 0,
                is_front_matter   INTEGER NOT NULL DEFAULT 0,
                despatch_serial   TEXT,
                document_order    INTEGER,
                dateline_apparent_typo INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY (volume_id, document_id)
            )
            """)
        // Resolves `document_cache.user_tag_ids`, which holds opaque SwiftData UUIDs, into the
        // names the researcher actually chose (W-19 row L-3). The names live in the CloudKit-synced
        // `UserTag` model and were invisible to anything reading this database — so "documents I
        // tagged *escalation-rhetoric*" needed a bridge the researcher kept in their head.
        //
        // Mirror only: `UserTag` is the authority and nothing here writes back. Replaced wholesale
        // at each launch by `replaceUserTagNames`, which is why a rename made in this session reads
        // under its old name until the next one — the same deferral `UserTagAdmin` documents for the
        // assignment mirror beside it.
        try exec("""
            CREATE TABLE IF NOT EXISTS document_revisions (
                volume_id     TEXT NOT NULL,
                document_id   TEXT NOT NULL,
                content_hash  TEXT NOT NULL,
                body_hash     TEXT NOT NULL,
                changed_at    TEXT,
                change_kind   TEXT,
                reviewed_at   TEXT,
                index_version INTEGER,
                PRIMARY KEY (volume_id, document_id)
            );
            CREATE INDEX IF NOT EXISTS idx_document_revisions_changed
                ON document_revisions(volume_id, changed_at);
            CREATE TABLE IF NOT EXISTS user_tags (
                tag_id TEXT PRIMARY KEY,
                name TEXT NOT NULL
            )
            """)
        // Idempotent migration for databases that predate Session 38.
        try? exec("ALTER TABLE document_cache ADD COLUMN is_editorial_note INTEGER NOT NULL DEFAULT 0")
        // Idempotent migration for databases that predate Session 2026-06-08 (front matter scope).
        try? exec("ALTER TABLE document_cache ADD COLUMN is_front_matter INTEGER NOT NULL DEFAULT 0")
        // #965: the pre-1906 despatch serial. `ADD COLUMN` and NOT the drop-and-recreate guard
        // `volume_sources` uses — this table is keyed (volume_id, document_id) and needs no key
        // change, so the additive migration works on an existing database. It is also the safer
        // shape here: `document_cache` rows carry USER content (summary_text, note_text) that a
        // drop would destroy, which is why this table never took that pattern.
        try? exec("ALTER TABLE document_cache ADD COLUMN despatch_serial TEXT")
        // #1978, index version 76: a document's place in its volume, which every store pass writes.
        // A row keeps its rowid across passes (the upsert below, since the FTS5 tables key on it),
        // so rowid order is the order the rows were FIRST written, and a document a later version
        // or a corrected file added listed last. `NULL` until the volume's next pass, which the
        // version's re-index runs; `documents(forVolume:)` then falls back to rowid order.
        try? exec("ALTER TABLE document_cache ADD COLUMN document_order INTEGER")
        // #2071, index version 78: whether the Office marks the dateline's date as an apparent typo, which
        // Source Explorer reads where it opens without the reader's parse. Additive, as `despatch_serial` is:
        // `0` until the volume's next pass, which the version's re-index runs.
        try? exec("ALTER TABLE document_cache ADD COLUMN dateline_apparent_typo INTEGER NOT NULL DEFAULT 0")
        // R-5 §8.2 Q-9: which parse version wrote a revision row, so a volume removed and
        // re-downloaded across a parse change is REBASELINED rather than stamped as changed.
        // `CREATE TABLE IF NOT EXISTS` is a no-op on an existing table, so without this the column
        // never reaches a shipped install — the additive rule this file states beside
        // `currentDateIndexVersion`.
        try? exec("ALTER TABLE document_revisions ADD COLUMN index_version INTEGER")
        // BACKFILL, and it is not cosmetic. Without it every pre-migration row reads as a version
        // mismatch on its first stamp, so the first re-index of every volume on every existing
        // install would rebaseline — swallowing any real correction the Office of the Historian
        // published in that window. Claiming the CURRENT version instead preserves today's
        // behaviour exactly and starts protecting at the NEXT bump, which is the whole point.
        // Safe as a guess: these hashes were written by whatever parser last ran, and a shipped
        // install is at the current version by construction.
        try? exec("UPDATE document_revisions SET index_version = \(Self.currentDateIndexVersion) "
                + "WHERE index_version IS NULL")
        try exec("""
            CREATE TABLE IF NOT EXISTS person_mentions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                volume_id TEXT NOT NULL,
                document_id TEXT NOT NULL,
                person_ref TEXT NOT NULL,
                UNIQUE(volume_id, document_id, person_ref) ON CONFLICT REPLACE
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_person_mentions_ref ON person_mentions(person_ref)")
        try exec("CREATE INDEX IF NOT EXISTS idx_person_mentions_doc ON person_mentions(volume_id, document_id)")
        // The facet-panel covering index (Q-M2 prerequisite, before R-1).
        //
        // `document_cache` had exactly one index — its PK autoindex — and the two flag
        // columns sit after `body_text` in the row, so any aggregate touching them read the
        // whole 1.8 GB table. Measured against the real 6.3 GB store, `"government"`
        // (195,519 matches):
        //
        //     document-type aggregate ... 11.6-14.4 s  ->  0.038 s
        //     volumes aggregate,
        //       front matter EXCLUDED ...      13.0 s  ->  0.043 s
        //
        // That second row is why this is not just about one two-row chart: with front
        // matter off — a user setting — the *whole* panel paid the scan. 8.47 MB, and the
        // planner picks it unprompted as `USING COVERING INDEX`.
        //
        // Column order is deliberate: the two filter flags first so they can be seeked,
        // then the identity pair so volume aggregation stays inside the index.
        //
        // No `currentDateIndexVersion` bump — an index is derived, not parse output.
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_document_cache_facet
            ON document_cache(is_front_matter, is_editorial_note, volume_id, document_id)
            """)
        // #1280: `documentsWithNoteText()` runs on every reconciliation pass, and without this it
        // is the 6.3 GB table scan the comment above warns about. PARTIAL, on that query's own
        // predicate, so it holds one entry per ANNOTATED document — a few KB for a heavy annotator,
        // nothing for everyone else — with the ORDER BY inside the index.
        //
        // It costs one scan of the existing table to BUILD, on the first launch after it ships, in
        // `setupDatabase` off the main thread. Same one-time cost `idx_document_cache_facet` paid;
        // worth naming, because the paragraph above argues the index purely by the scans it saves.
        //
        // No `currentDateIndexVersion` bump — an index is derived, not parse output.
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_document_cache_note_text
            ON document_cache(volume_id, document_id) WHERE note_text IS NOT NULL
            """)
        // #1591: the same index for the tag column, for the same reason. `documentsWithUserTagIds()`
        // runs on every tag reconciliation pass, and nothing indexed `user_tag_ids`: finding the
        // tagged rows read the whole table, 7.1 s cold over a full library on a Mac's simulator
        // (316,768 rows, 2.87 GB). PARTIAL on that query's predicate, so it holds one entry per
        // TAGGED document. Built once, by one scan of the table, on the first launch after it
        // ships.
        //
        // No `currentDateIndexVersion` bump — an index is derived, not parse output.
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_document_cache_user_tag_ids
            ON document_cache(volume_id, document_id) WHERE user_tag_ids IS NOT NULL
            """)
        try exec("""
            CREATE TABLE IF NOT EXISTS persons (
                volume_id    TEXT NOT NULL,
                ref          TEXT NOT NULL,
                name         TEXT NOT NULL,
                description  TEXT,
                PRIMARY KEY (volume_id, ref)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_persons_name ON persons(name)")
        // Role/era metadata (person rollup Phase 1). Idempotent — the persons list carries role text
        // and sometimes an active-year range after each name; these were previously discarded.
        // A reindex (currentDateIndexVersion bump) repopulates them on existing databases.
        try? exec("ALTER TABLE persons ADD COLUMN role TEXT")
        try? exec("ALTER TABLE persons ADD COLUMN start_year INTEGER")
        try? exec("ALTER TABLE persons ADD COLUMN end_year INTEGER")
        // A split-set part with no persons list of its own, and the volume whose list its refs name
        // (`resolveBorrowedPersonLists`). One row per (borrower, source); written at store time.
        try exec("""
            CREATE TABLE IF NOT EXISTS person_list_sources (
                volume_id        TEXT NOT NULL,
                source_volume_id TEXT NOT NULL,
                PRIMARY KEY (volume_id, source_volume_id)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_person_list_sources_source ON person_list_sources(source_volume_id)")

        // Person rollup (Phase 0): a materialised cross-volume person index read by the People
        // browser. The per-volume `ref` is the TEI xml:id and is only meaningful within its volume
        // (it both collides across volumes and drifts for the same person), so the cross-corpus
        // identity must be precomputed — a live rollup over `person_mentions` is too slow on the
        // full corpus. `consolidatePersonRollup()` rebuilds these from `persons` + `person_mentions`;
        // they are rebuildable from the index (not user data). Phase 0 keys rollups by normalised
        // name; Phase 2 upgrades the builder to true clustering without changing this shape.
        // The composite index makes the scoped `(volume_id, ref)` mention join fast; the expression
        // index speeds normalised-name grouping. Both build on existing data at open (no reindex).
        try exec("CREATE INDEX IF NOT EXISTS idx_person_mentions_volref ON person_mentions(volume_id, person_ref)")
        try exec("CREATE INDEX IF NOT EXISTS idx_persons_namekey ON persons(lower(trim(name)))")
        try exec("""
            CREATE TABLE IF NOT EXISTS person_rollup (
                rollup_id      INTEGER PRIMARY KEY,
                namekey        TEXT NOT NULL,
                canonical_name TEXT NOT NULL,
                description    TEXT,
                mention_count  INTEGER NOT NULL DEFAULT 0
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_person_rollup_name ON person_rollup(canonical_name)")
        try exec("""
            CREATE TABLE IF NOT EXISTS person_rollup_member (
                volume_id TEXT NOT NULL,
                ref       TEXT NOT NULL,
                rollup_id INTEGER NOT NULL,
                PRIMARY KEY (volume_id, ref)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_person_rollup_member_rollup ON person_rollup_member(rollup_id)")
        // Role/era carried onto the rollup (Phase 1) so the People browser can show a `role · era`
        // subtitle without a per-row persons lookup. Idempotent; repopulated by consolidation.
        try? exec("ALTER TABLE person_rollup ADD COLUMN role TEXT")
        try? exec("ALTER TABLE person_rollup ADD COLUMN start_year INTEGER")
        try? exec("ALTER TABLE person_rollup ADD COLUMN end_year INTEGER")
        // Distinct volumes a cluster spans (Phase 4), for the "N volumes" row subtitle.
        try? exec("ALTER TABLE person_rollup ADD COLUMN volume_count INTEGER NOT NULL DEFAULT 0")
        // Authoritative identity from the bundled OOH crosswalk (Phase 5): the canonical person id
        // and an optional VIAF id. Present only for clusters keyed to the authority index.
        try? exec("ALTER TABLE person_rollup ADD COLUMN authority_id INTEGER")
        try? exec("ALTER TABLE person_rollup ADD COLUMN viaf_id TEXT")

        // Sub-threshold "possibly the same person" suggestions (Phase 2). The clusterer records pairs
        // of rollups it declined to auto-merge (under-merge bias) for later user confirmation; never
        // applied automatically. `rollup_id_a < rollup_id_b` by convention. Rebuilt by consolidation.
        try exec("""
            CREATE TABLE IF NOT EXISTS person_cluster_candidate (
                rollup_id_a INTEGER NOT NULL,
                rollup_id_b INTEGER NOT NULL,
                reason      TEXT,
                PRIMARY KEY (rollup_id_a, rollup_id_b)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_person_cluster_candidate_b ON person_cluster_candidate(rollup_id_b)")

        try exec("""
            CREATE TABLE IF NOT EXISTS terms (
                volume_id   TEXT NOT NULL,
                ref         TEXT NOT NULL,
                term        TEXT NOT NULL,
                definition  TEXT,
                PRIMARY KEY (volume_id, ref)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_terms_term ON terms(term)")
        // Decision 172, index version 76: which document links which of its volume's terms, written
        // as `person_mentions` is, from the `<gloss>` links in each document's parse and, for
        // `frus1981-88v16`, the terms its documents name on `@ana`. One row a document and term,
        // however often the term is linked, with the parts of the document that link it OR'd
        // together (`parts`, decision 188: text 1, heading 2, footnote 4, source note 8, `@ana` 16;
        // `TermMentionParts`). Read by a collection's *Abbreviations & Terms* block (the
        // Collections design's A2), which joins it to `terms` for each term's definition and keeps
        // a term where a part that links it prints. No id column: the key is the row, so two
        // indexes of one file hold the same rows. Filled by the version's re-index; empty until
        // each volume's next pass.
        try exec("""
            CREATE TABLE IF NOT EXISTS term_mentions (
                volume_id   TEXT NOT NULL,
                document_id TEXT NOT NULL,
                term_ref    TEXT NOT NULL,
                parts       INTEGER NOT NULL,
                PRIMARY KEY (volume_id, document_id, term_ref)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_term_mentions_ref ON term_mentions(volume_id, term_ref)")
        // F7 (decision 178), index version 76: the page each division of a volume begins on, other
        // than a document's and an editorial note's, whose start pages are `page_ranges` rows
        // (#1503). The parse settled it already and dropped it, so a Contents line that links a
        // front-matter page (`frus1961-63v06`'s Preface, `#pg_III`) or the Index (`#pg_315`) named
        // no page any table held: none of the Contents' seven front- and back-matter lines did, in
        // a full index at version 75. A table of its own, and not `page_ranges` rows, so that no page
        // citation, page map or document's page list reads a division as a document. Numbered as
        // `page_ranges` numbers a page; `division_order` is the order the divisions open in.
        try exec("""
            CREATE TABLE IF NOT EXISTS division_start_pages (
                volume_id        TEXT NOT NULL,
                division_id      TEXT NOT NULL,
                division_order   INTEGER NOT NULL,
                page_number_type TEXT NOT NULL,
                page_number_int  INTEGER,
                page_number_raw  TEXT NOT NULL,
                PRIMARY KEY (volume_id, division_id)
            )
            """)
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_division_start_pages_page
            ON division_start_pages(volume_id, page_number_type, page_number_int)
            """)
        // #2075, index version 77: what holds each page break the page index cannot name by its
        // number — a break inside a division with an `xml:id` and outside every document and
        // editorial note whose page prints something (the Index's second page, a list of sources past
        // its first), held by the innermost such division; and a plate's break inside a document
        // (`[Chart 1]`), held by the document. A full index at version 76 named neither, so 332 page
        // links into such a division and 8 to `frus1943CairoTehran`'s two charts opened nothing. A
        // page a `page_ranges` row names is the page index's, and has no row here. A table of its own,
        // as `division_start_pages` is, so no page citation, page map or document's page list reads
        // a division as a document; numbered as `page_ranges` numbers a page, with the break's id
        // for a link that names it so, and `break_order` the order the volume prints the breaks.
        try exec("""
            CREATE TABLE IF NOT EXISTS page_break_holders (
                volume_id        TEXT NOT NULL,
                break_order      INTEGER NOT NULL,
                page_id          TEXT NOT NULL,
                holder_id        TEXT NOT NULL,
                page_number_type TEXT NOT NULL,
                page_number_int  INTEGER,
                page_number_raw  TEXT NOT NULL,
                PRIMARY KEY (volume_id, break_order)
            )
            """)
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_page_break_holders_page
            ON page_break_holders(volume_id, page_number_type, page_number_int)
            """)
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_page_break_holders_id
            ON page_break_holders(volume_id, page_id)
            """)

        // Session 130: archival citation tables.
        // Source Explorer Phase 1 (2026-07-03): `classification` column added (sentence 2
        // of the source note when it is classification markings, e.g. "Secret; Nodis").
        // Source Explorer Phase 2 (2026-07-03): `lot_file_norm` column added — the
        // canonical compact lot key (`SourceNoteParser.lotFileNorm`, e.g. "64D199")
        // stored alongside the raw `lot_file` so the Phase 3 matcher can use a single
        // indexed equality instead of a formatting-variant fan-out.
        // Source Explorer Phase 3 verification (2026-07-03): `decimal_class` column
        // added — the canonical decimal / subject-numeric class location
        // (`SourceNoteParser.decimalClassKey`, e.g. "POL 27 ARAB-ISR", "788.5"; dashes
        // hyphen-canonical) written for central-files-shaped citations so front-matter
        // class leaves resolve neighbors with a single indexed lookup. Before this,
        // the class location was unstored: structured rows kept only "Central Files
        // 1967–69" in series_name and narrative decimal rows often stored nothing.
        // The table is fully derived from the TEI, so an old-shape table (detected by
        // the absent newest column) is dropped and recreated — the established
        // volume_sources migration pattern; the version-19 reindex repopulates it.
        if tableExists("document_sources") && (!columnExists("lot_file_norm", inTable: "document_sources")
                                               || !columnExists("decimal_class", inTable: "document_sources")
                                               || !columnExists("job_number_norm", inTable: "document_sources")) {
            try? exec("DROP TABLE document_sources")
        }
        try exec("""
            CREATE TABLE IF NOT EXISTS document_sources (
                volume_id      TEXT NOT NULL,
                document_id    TEXT NOT NULL,
                repository     TEXT,
                record_group   TEXT,
                lot_file       TEXT,
                lot_file_norm  TEXT,
                series_name    TEXT,
                citation_era   TEXT NOT NULL DEFAULT 'unrecognized',
                raw_text       TEXT NOT NULL,
                classification TEXT,
                decimal_class  TEXT,
                job_number_norm TEXT,
                PRIMARY KEY (volume_id, document_id)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_rg ON document_sources(record_group)")
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_repo ON document_sources(repository)")
        // Session 152: indexes for same-collection discovery queries
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_lot ON document_sources(lot_file)")
        // #808: the CIA neighbour join — an indexed equality on the normalised Job number.
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_job ON document_sources(job_number_norm)")
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_era_series ON document_sources(citation_era, series_name)")
        // Source Explorer Phase 2: normalized-lot equality lookups (Phase 3 matcher)
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_lot_norm ON document_sources(lot_file_norm)")
        // Source Explorer Phase 3 verification: class-leaf equality/prefix lookups
        try exec("CREATE INDEX IF NOT EXISTS idx_doc_src_class ON document_sources(decimal_class)")

        // One-shot cleanup for indexes built before 2026-08-08, when editorial-note body
        // citations were written here as `citation_era = 'footnote'`. Every provenance query
        // over this table counts rows without filtering the era, so those rows inflated
        // "N documents cite this collection" with documents that merely *mention* an archive in
        // a footnote. Deleting them here rather than filtering at twelve call sites means an
        // existing index is corrected on the next open, with no reindex and no query to miss.
        // Cheap and idempotent: the rows are gone after the first run, and none are written now.
        try exec("DELETE FROM document_sources WHERE citation_era = 'footnote'")

        // R-5 P3b-1 (design Q-11 f): a source row with no cache row is a ghost — the document
        // vanished in an update indexed before the vanished-row delete reached this table, and a
        // live archive-visit plan kept deriving a target from it. Every legitimate source row has a
        // cache row (both come from the same parse; `auxDeleteVolume` removes both), so the
        // anti-join is exact, idempotent, and a cleanup rather than a parse change — no
        // index-version bump, because a bump would re-index 553 volumes to delete rows a
        // millisecond statement removes.
        try exec("""
            DELETE FROM document_sources
             WHERE NOT EXISTS (SELECT 1 FROM document_cache dc
                                WHERE dc.volume_id = document_sources.volume_id
                                  AND dc.document_id = document_sources.document_id)
            """)

        // #784: where the editorial *footnotes* point, in their own table.
        //
        // This is the table #783's removal note promised, and its shape is the reason that
        // removal was necessary rather than a filter: `document_sources` is keyed
        // (volume_id, document_id) — one row per document — while one document's footnotes may
        // point at a dozen archival units. Keyed here on the note ordinal as well, so every
        // citation is kept rather than `citations.first` (the old code discarded 1,182 of 3,208).
        //
        // **Never joined into a provenance count.** A row here says an editor *mentioned* an
        // archive; a `document_sources` row says a document *came from* one. Blending them is
        // exactly the defect #783 removed, and the separate table is what makes the blend
        // impossible rather than merely discouraged.
        try exec("""
            CREATE TABLE IF NOT EXISTS external_citations (
                volume_id     TEXT NOT NULL,
                document_id   TEXT NOT NULL,
                note_ordinal  INTEGER NOT NULL,
                note_label    TEXT,
                citation_index INTEGER NOT NULL,
                anchor        TEXT NOT NULL,
                repository    TEXT,
                collection    TEXT,
                lot_file      TEXT,
                lot_file_norm TEXT,
                file_id       TEXT,
                inherited     INTEGER NOT NULL DEFAULT 0,
                raw_text      TEXT NOT NULL,
                decimal_class TEXT,
                PRIMARY KEY (volume_id, document_id, note_ordinal, citation_index)
            )
            """)
        // #834 commit 3. **Additive, and it has to be**: `CREATE TABLE IF NOT EXISTS` above is a
        // no-op on every database that already has this table, so without this line the inserts
        // below would name a column the table lacks, every one would throw — and because
        // `storeIndexData` DELETEs a volume's rows before inserting, the table would EMPTY. That
        // is the v40 defect verbatim (33,764 rows across 258 volumes lost while the build stayed
        // green), and it is why the column is added rather than the table recreated.
        //
        // `ALTER TABLE ADD COLUMN` is viable because the PRIMARY KEY is unchanged: a class
        // citation is another citation within its note, so it takes the next `citation_index` and
        // needs no new key column. SQLite cannot alter a primary key; a design admitting several
        // class keys per (note_ordinal, citation_index) would have forced the drop-and-recreate
        // guard instead.
        try? exec("ALTER TABLE external_citations ADD COLUMN decimal_class TEXT")
        // #1322, and the same argument applies word for word: the CREATE above is a no-op on an
        // existing database, so without this ALTER every insert would name a column the table
        // lacks and `storeIndexData`'s delete-then-insert would EMPTY the table. `note_label` is
        // additive and outside the primary key — it describes the citing note, it does not
        // identify it — so ADD COLUMN is viable here too. NULL in an existing row means the row
        // was written before v53 and will be filled by the automatic re-parse; NULL in a fresh row
        // means the volume printed no `@n`. `ExternalCitationsMigrationTests` pins that a legacy
        // 13-column table gains the column and still stores rows.
        try? exec("ALTER TABLE external_citations ADD COLUMN note_label TEXT")
        // "Which documents point at this central-file class?" — the class-axis twin of the lot and
        // repository indexes below.
        try exec("CREATE INDEX IF NOT EXISTS idx_ext_cit_class ON external_citations(decimal_class)")
        // The document's own footnote citations — the per-document read.
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_ext_cit_doc
            ON external_citations(volume_id, document_id)
            """)
        // "Which documents point at this lot?" — the same normal form `document_sources` and
        // `volume_sources` store, so the three tables answer on one key.
        try exec("CREATE INDEX IF NOT EXISTS idx_ext_cit_lot_norm ON external_citations(lot_file_norm)")
        // "Which documents point at this library collection?"
        try exec("""
            CREATE INDEX IF NOT EXISTS idx_ext_cit_repo_collection
            ON external_citations(repository, collection)
            """)

        // Session 170: volume_sources rewritten to a prose + collection-outline model
        // (kind / depth / is_heading), and the primary key changed from
        // (volume_id, entry_text) to (volume_id, sort_order) so repeated collection headings
        // no longer silently de-duplicate. SQLite can't ALTER a primary key, so a pre-170
        // table (detected by the absent `kind` column) is dropped and recreated below. The
        // table is derived from the TEI, so it repopulates on the next (re)index.
        //
        // Source Explorer Phase 3 (2026-07-03): normalized match keys written at parse
        // time — `lot_file_norm` (canonical compact lot key, `SourceNoteParser.lotFileNorm`,
        // e.g. "64D199", the same normal form `document_sources.lot_file_norm` stores) and
        // `decimal_class` (decimal / subject-numeric class-leaf location in the shared
        // `SourceNoteParser.decimalClassKey` canonical form, e.g. "POL 27 ARAB-ISR" —
        // the same form `document_sources.decimal_class` stores). Same
        // drop-and-recreate migration pattern, keyed on the absent newest column; the
        // version-18/19 reindexes repopulate.
        // #668 adds `note` — the description paragraph belonging to a collection whose
        // encoding separates name from description. Same drop-and-recreate, keyed on the
        // absent newest column; the version-34 reindex repopulates.
        // #308 subject results facet: which `(category, subcategory)` buckets each document falls
        // in. 744,054 rows for the full corpus.
        //
        // **Keyed on (volume_id, document_id), not on `document_cache.rowid`.** The facet sections
        // all join `document_cache dc ON dc.rowid = ms.docrowid`, so keying on the rowid would make
        // this table's join one integer compare instead of two string compares — but the rowid is
        // not stable. `document_cache` declares `PRIMARY KEY (volume_id, document_id)`, so it is not
        // an INTEGER PRIMARY KEY alias, and VACUUM renumbers it; `MacVolumesStorageHub` runs VACUUM
        // after a bulk volume removal. Every row here would then point at a different document, at
        // plausible counts, with nothing to notice it. This is the same key `document_dates` uses.
        try exec("""
            CREATE TABLE IF NOT EXISTS document_subjects (
                volume_id   TEXT    NOT NULL,
                document_id TEXT    NOT NULL,
                bucket      INTEGER NOT NULL,
                PRIMARY KEY (volume_id, document_id, bucket)
            ) WITHOUT ROWID
            """)
        // `WITHOUT ROWID` because the primary key IS the row: with an implicit rowid, SQLite keeps
        // the table AND a full duplicate of it in the PK's index. Measured over the whole corpus's
        // 744,054 rows: 53.2 MB with a rowid against 41.4 MB without, identical insert and probe
        // times. Nothing joins `document_subjects` by rowid, which is what makes it safe.
        //
        // **There is deliberately NO index on `bucket`.** The obvious reading is that the narrowing
        // predicate looks up by bucket and the PK cannot serve it — that reading is wrong, and
        // measurably so. The predicate constrains `volume_id` and `document_id` as well (it is an
        // EXISTS correlated to `document_cache`), so `EXPLAIN QUERY PLAN` reports
        // `SEARCH dsu USING PRIMARY KEY (volume_id=? AND document_id=? AND bucket=?)`; the
        // aggregate likewise joins on the PK's first two columns. Neither query ever chose the
        // index, and it cost **20.5 MB — half the table again — and nearly doubled the backfill**
        // (1.5 s against 0.8 s). Whole table with the index: 41.4 MB. Without: 20.9 MB.
        try? exec("DROP INDEX IF EXISTS idx_document_subjects_bucket")

        // #1022: the SUBJECT-grain companion. `document_subjects` folds a document's subjects to
        // their `(category, subcategory)` buckets — 106 of them — which is the right grain for a
        // results facet and cannot answer "which documents carry THIS subject", the question a
        // subject browse asks. 877,817 rows for the full corpus against the bucket table's 744,054.
        //
        // A PARALLEL table rather than replacing the bucket one. Replacing it and deriving buckets
        // through a 106-row join at query time would save ~3.8 MB net and one source of truth, at
        // the cost of rewriting every #1018 facet query and invalidating the measurements above
        // (744,054 rows / 20.9 MB / the EXPLAIN plans that justify having no bucket index). The two
        // are populated in ONE pass from ONE closure and share a done-marker, so the drift a second
        // table usually invites is structurally excluded — see `applyDocumentSubjects`.
        //
        // `subject` is a POSITION in the artifact's vocabulary, not a ref string. The ref would be
        // ~17 characters × 877,817 rows ≈ +15 MB, and it would not even buy durability: the
        // 21 of the 491 refs are name-derived and re-mint when the name changes. Durability lives where it
        // belongs instead — `SearchParameters.subjectRef` carries the ref (plus a name fallback)
        // and `SearchService.makeFilters` re-resolves it against the live vocabulary on every
        // query, exactly as `subjectBucketKey` does for buckets.
        //
        // Same key, same `WITHOUT ROWID`, same deliberate absence of a secondary index as the
        // bucket table, and for the same reasons — the narrowing predicate is an EXISTS correlated
        // to `document_cache`, so it constrains `volume_id` and `document_id` too and is served by
        // the primary key.
        try exec("""
            CREATE TABLE IF NOT EXISTS document_subject_refs (
                volume_id   TEXT    NOT NULL,
                document_id TEXT    NOT NULL,
                subject     INTEGER NOT NULL,
                PRIMARY KEY (volume_id, document_id, subject)
            ) WITHOUT ROWID
            """)
        // Per-volume done-markers for the backfill. A table rather than one UserDefaults stamp
        // (the `applyBrokenRefsIndexIfNeeded` pattern) because population is per-volume and
        // open-ended: volumes arrive by download long after the first run, and a volume whose
        // documents carry NO subjects must be recorded as done or it is rescanned every launch.
        // `digest` is the bucket vocabulary's fingerprint — see `SubjectBucketVocabulary`.
        try exec("""
            CREATE TABLE IF NOT EXISTS document_subject_volumes (
                volume_id TEXT PRIMARY KEY,
                digest    TEXT NOT NULL
            )
            """)

        // #733 adds `job_number` / `job_number_norm`. THIS GUARD IS THE MIGRATION — adding columns
        // to the CREATE below without adding them here does nothing to an existing database, and
        // it is not a silent no-op: `auxInsertVolumeSources` then names columns the table does not
        // have, every insert throws, and because the indexer deletes a volume's rows before
        // reinserting them, the whole table empties. Measured on the owner's index after #807
        // shipped without this line: 33,764 rows across 258 volumes → 0, and every volume's
        // Sources tab read "No Sources Listed".
        if tableExists("volume_sources") && (!columnExists("kind", inTable: "volume_sources")
                                             || !columnExists("lot_file_norm", inTable: "volume_sources")
                                             || !columnExists("note", inTable: "volume_sources")
                                             || !columnExists("job_number", inTable: "volume_sources")) {
            try? exec("DROP TABLE volume_sources")
        }
        try exec("""
            CREATE TABLE IF NOT EXISTS volume_sources (
                volume_id     TEXT NOT NULL,
                repository    TEXT,
                record_group  TEXT,
                lot_file      TEXT,
                lot_file_norm TEXT,
                series_name   TEXT,
                decimal_class TEXT,
                job_number    TEXT,
                job_number_norm TEXT,
                entry_text    TEXT NOT NULL,
                kind          TEXT NOT NULL DEFAULT 'item',
                depth         INTEGER NOT NULL DEFAULT 0,
                is_heading    INTEGER NOT NULL DEFAULT 0,
                sort_order    INTEGER NOT NULL DEFAULT 0,
                note          TEXT,
                PRIMARY KEY (volume_id, sort_order)
            )
            """)
        try exec("CREATE INDEX IF NOT EXISTS idx_vol_src_rg ON volume_sources(volume_id, record_group)")
        // Source Explorer Phase 3: normalized-lot lookups from the cross-volume /
        // collection-authority side (which volumes cite lot X?).
        try exec("CREATE INDEX IF NOT EXISTS idx_vol_src_lot_norm ON volume_sources(lot_file_norm)")

        // #1239: heal the dual-spelled record group on an EXISTING index, at open.
        //
        // Placed HERE, after both tables and their record-group indexes exist, because that is the
        // constraint an earlier placement got wrong: run beside the `document_sources` deletes
        // above and `volume_sources` has not been created yet, which throws
        // `no such table: volume_sources` on a fresh database and takes the whole schema pass with
        // it. The tests below catch exactly that.
        //
        // The write side is normalised at the bind, and `currentDateIndexVersion` is bumped so a
        // re-parse rewrites every row — but that re-parse takes minutes over 553 volumes, and
        // until it finishes every `GROUP BY record_group` still splits RG 59 in two. This
        // idempotent UPDATE corrects the column on the next open instead: the same trade the
        // footnote-row delete makes, for the same reason.
        //
        // Deliberately unanchored to a version key. It is a no-op once the rows are bare (the
        // WHERE matches nothing), so it cannot run twice to any effect.
        try exec("""
            UPDATE document_sources
               SET record_group = LTRIM(SUBSTR(record_group, 4))
             WHERE record_group LIKE 'RG-%'
            """)
        try exec("""
            UPDATE volume_sources
               SET record_group = LTRIM(SUBSTR(record_group, 4))
             WHERE record_group LIKE 'RG-%'
            """)

        // Session 2026-06-09: Browser structure cache. One JSON-encoded
        // `VolumeStructure` per indexed volume so browsing never re-parses XML.
        try exec("""
            CREATE TABLE IF NOT EXISTS volume_structures (
                volume_id       TEXT PRIMARY KEY,
                structure_json  TEXT NOT NULL,
                file_blob_sha1  TEXT,
                file_size_bytes INTEGER
            )
            """)
        // #1909 (index version 75): the file each volume was indexed from (`IndexedVolumeFile`), on
        // the row that records its pass finished. Additive, as every column this file adds after its
        // table: `CREATE TABLE IF NOT EXISTS` is a no-op on an index from before 75, which gains
        // the two columns empty here, and fills them as the version's re-index writes each row.
        try? exec("ALTER TABLE volume_structures ADD COLUMN file_blob_sha1 TEXT")
        try? exec("ALTER TABLE volume_structures ADD COLUMN file_size_bytes INTEGER")

        // --- External-content FTS5 sync (Session 2026-06-09) ---
        //
        // `frus_documents` is created (and migrated) by `FTS5Store`, which is always
        // constructed before this pipeline (it is an init parameter). `user_content`
        // and the sync triggers are created here because they reference
        // `document_cache`, whose DDL lives above. All statements are idempotent.
        //
        // The triggers keep both FTS5 tables synchronised with `document_cache`:
        // INSERT/DELETE maintain both; the UPDATE OF triggers fire only when the
        // statement's SET list names one of that table's *indexed* columns, so a
        // summary/note update re-tokenizes only `user_content` and a re-index
        // UPSERT re-tokenizes only `frus_documents`.
        //
        // NOTE for future migrations: DROP the triggers before dropping either FTS5
        // table — orphaned triggers would make every document_cache write fail with
        // "no such table".
        try exec(FTS5Schema.userContent.createTableSQL(ifNotExists: true))
        for sql in FTS5Schema.frusDocuments.externalContentTriggerSQL() {
            try exec(sql)
        }
        for sql in FTS5Schema.userContent.externalContentTriggerSQL() {
            try exec(sql)
        }
    }

    // MARK: - Auxiliary Table DML

    /// What `auxInsertCrossReferences` hands the passes that follow it in the same store pass, each
    /// keyed by the `rowid` a row was given.
    struct InsertedCrossReferences {
        /// What the footnote of a page reference names (`CrossReferenceRow.citing`, #1509), for
        /// `resolvePageBasedCrossReferences` and `resolveCrossVolumePageReferences`.
        var citing: [Int64: PageCitationHint] = [:]
        /// What a row that names a footnote or a whole volume settles as
        /// (`CrossReferenceRow.settled`, #1613), for `settleCrossReferenceTargets`.
        var settled: [Int64: SettledCrossReferenceTarget] = [:]
        /// The printed form of a reference to a page of another volume
        /// (`CrossReferenceRow.pageForm`, A18b), for `resolveCrossVolumePageReferences`.
        var forms: [Int64: PageReferenceForm] = [:]
    }

    /// Inserts a volume's cross-references as collected, and returns what two later passes of the
    /// same store pass need for some of them (``InsertedCrossReferences``).
    @discardableResult
    private func auxInsertCrossReferences(_ rows: [CrossReferenceRow],
                                          inExternalTransaction: Bool = false) throws -> InsertedCrossReferences {
        guard !rows.isEmpty else { return InsertedCrossReferences() }
        let sql = """
            INSERT INTO cross_references
            (source_volume_id, source_document_id, target_volume_id, target_document_id,
             reference_type, context)
            VALUES (?, ?, ?, ?, ?, ?)
            """
        var inserted = InsertedCrossReferences()
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.sourceVolumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.sourceDocumentId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 3, row.targetVolumeId)
                sqlite3_bind_text(stmt, 4, row.targetDocumentId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 5, row.referenceType)
                auxBindOptional(stmt, 6, row.context)
                try auxStep(stmt)
                if let hint = row.citing { inserted.citing[sqlite3_last_insert_rowid(auxDb)] = hint }
                if let settled = row.settled { inserted.settled[sqlite3_last_insert_rowid(auxDb)] = settled }
                if let form = row.pageForm { inserted.forms[sqlite3_last_insert_rowid(auxDb)] = form }
                sqlite3_reset(stmt)
            }
        }
        return inserted
    }

    /// Rewrites each row that names a footnote or a whole volume to what it settles as (#1613):
    /// the document that holds the note, or the volume with no document.
    ///
    /// Called in `storeIndexData` after `markBrokenCrossReferences`, which matches a row by its
    /// raw target, and beside page resolution, which rewrites its own rows for the same reason. A
    /// row the broken-reference pass marked is left raw, so the library-wide re-marking
    /// (`applyBrokenRefsIndex`), which clears every mark and matches raw targets again, still
    /// finds it. The bundled index names no footnote and no whole volume (0 of its 142 records,
    /// generated 2026-10-10), so today the condition leaves no row.
    private func settleCrossReferenceTargets(_ settled: [Int64: SettledCrossReferenceTarget]) throws {
        guard !settled.isEmpty else { return }
        let toDocument = try auxPrepare(
            "UPDATE cross_references SET target_document_id = ? WHERE rowid = ? AND is_broken = 0")
        defer { sqlite3_finalize(toDocument) }
        let toVolume = try auxPrepare(
            "UPDATE cross_references SET target_volume_id = ?, target_document_id = '' "
                + "WHERE rowid = ? AND is_broken = 0")
        defer { sqlite3_finalize(toVolume) }
        for (rowid, target) in settled {
            let stmt: OpaquePointer
            switch target {
            case .document(let documentId):
                stmt = toDocument
                sqlite3_reset(stmt)
                sqlite3_bind_text(stmt, 1, documentId, -1, SQLITE_TRANSIENT_IP)
            case .volume(let volumeId):
                stmt = toVolume
                sqlite3_reset(stmt)
                sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            }
            sqlite3_bind_int64(stmt, 2, rowid)
            try auxStep(stmt)
        }
    }

    private func auxInsertPageRanges(_ rows: [PageRangeRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = "INSERT INTO page_ranges (volume_id, document_id, section_id, page_number_type, page_number_int, page_number_raw, is_start) VALUES (?, ?, ?, ?, ?, ?, ?)"
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.sectionId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 4, row.pageNumberType, -1, SQLITE_TRANSIENT_IP)
                if let n = row.pageNumberInt { sqlite3_bind_int64(stmt, 5, Int64(n)) }
                else { sqlite3_bind_null(stmt, 5) }
                sqlite3_bind_text(stmt, 6, row.pageNumberRaw, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int(stmt, 7, row.isStart ? 1 : 0)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
    }

    private func auxInsertDocumentDates(_ rows: [DocumentDateRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO document_dates
            (volume_id, document_id, date_iso, date_iso_max, date_precision, date_certainty)
            VALUES (?, ?, ?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 3, row.dateISOMin)
                auxBindOptional(stmt, 4, row.dateISOMax)
                auxBindOptional(stmt, 5, row.precision)
                auxBindOptional(stmt, 6, row.certainty)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
    }

    /// UPSERT for `document_cache` rows produced by the indexing parse.
    ///
    /// On conflict (re-index of an existing volume) the corpus fields are replaced
    /// but `user_tag_ids`, `summary_text`, and `note_text` are deliberately left
    /// untouched — those columns belong to user data synced from SwiftData, and the
    /// parse always produces `nil` for them. (The previous `INSERT OR REPLACE`
    /// silently wiped them on every re-index, leaving notes/summaries unsearchable
    /// until the next boot-time sync.) Keeping the same row also preserves its
    /// rowid, which the external-content FTS5 tables use as their key.
    ///
    /// The `DO UPDATE SET` list names the corpus columns, so only the
    /// `frus_documents` sync trigger (`AFTER UPDATE OF header, dateline,
    /// source_note, body_text`) fires — `user_content` is untouched.
    ///
    /// Because the row keeps its rowid, rowid order is the order rows were first written, not
    /// the volume's: `document_order` is the place this pass gives the row, and the listing reads
    /// it (#1978, index version 76).
    private static let documentCacheUpsertSQL = """
        INSERT INTO document_cache
        (volume_id, document_id, document_number, header, dateline, source_note, body_text,
         subject_tag_ids, user_tag_ids, summary_text, note_text, is_editorial_note,
         is_front_matter, despatch_serial, document_order, dateline_apparent_typo)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(volume_id, document_id) DO UPDATE SET
          document_number   = excluded.document_number,
          header            = excluded.header,
          dateline          = excluded.dateline,
          source_note       = excluded.source_note,
          body_text         = excluded.body_text,
          subject_tag_ids   = excluded.subject_tag_ids,
          is_editorial_note = excluded.is_editorial_note,
          is_front_matter   = excluded.is_front_matter,
          despatch_serial   = excluded.despatch_serial,
          document_order    = excluded.document_order,
          dateline_apparent_typo = excluded.dateline_apparent_typo
        """

    private func auxInsertDocumentCache(_ rows: [DocumentCacheRow]) throws {
        guard !rows.isEmpty else { return }
        // Use the pre-prepared statement when available (#7); fall back to
        // re-preparing if it was never initialised (e.g. in tests).
        let stmt: OpaquePointer
        var localStmt: OpaquePointer? = nil
        if let prepared = preparedCacheInsert {
            stmt = prepared
        } else {
            localStmt = try auxPrepare(Self.documentCacheUpsertSQL)
            stmt = localStmt!
        }
        defer { if let s = localStmt { sqlite3_finalize(s) } }

        // Defensive reset: if a previous call left the shared statement in a
        // stepped-but-not-reset state due to an error, clear it before use.
        // Without this, sqlite3_bind_* returns SQLITE_MISUSE, the bind values
        // are silently discarded, and auxStep fails with MISUSE too — triggering
        // a cascade where every subsequent volume fails the same way.
        sqlite3_reset(stmt)

        try inTransaction {
            for row in rows {
                defer { sqlite3_reset(stmt) }   // always reset, even when auxStep throws
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 3, row.documentNumber)
                sqlite3_bind_text(stmt, 4, row.header, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 5, row.dateline)
                auxBindOptional(stmt, 6, row.sourceNote)
                sqlite3_bind_text(stmt, 7, row.bodyText, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 8, row.subjectTagIds)
                auxBindOptional(stmt, 9, row.userTagIds)
                auxBindOptional(stmt, 10, row.summaryText)
                auxBindOptional(stmt, 11, row.noteText)
                sqlite3_bind_int(stmt, 12, row.isEditorialNote ? 1 : 0)
                sqlite3_bind_int(stmt, 13, row.isFrontMatter  ? 1 : 0)
                auxBindOptional(stmt, 14, row.despatchSerial)
                if let order = row.documentOrder {
                    sqlite3_bind_int64(stmt, 15, Int64(order))
                } else {
                    sqlite3_bind_null(stmt, 15)
                }
                sqlite3_bind_int(stmt, 16, row.datelineApparentTypo ? 1 : 0)
                try auxStep(stmt)
            }
        }
    }

    /// Stores (or replaces) the JSON-encoded Browser structure for a volume.
    ///
    /// The row is also the record that the volume's store pass finished (#1566), so one is written
    /// for a `nil` payload too (encoding failed during parse), with an empty string that
    /// `cachedVolumeStructure(forVolumeId:)` reads as no structure, as it read the missing row. It
    /// records the file the pass parsed (#1909), which `REPLACE` writes over the last pass's.
    private func auxInsertVolumeStructure(volumeId: String, structureJSON: String?,
                                          file: IndexedVolumeFile) throws {
        let stmt = try auxPrepare("""
            INSERT OR REPLACE INTO volume_structures
                (volume_id, structure_json, file_blob_sha1, file_size_bytes) VALUES (?, ?, ?, ?)
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, structureJSON ?? "", -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 3, file.blobSHA1, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_int64(stmt, 4, Int64(file.sizeBytes))
        try auxStep(stmt)
    }

    /// Removes a volume's `volume_structures` row: the first write of a store pass (#1566).
    private func auxDeleteVolumeStructure(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM volume_structures WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Deletes `document_cache` rows for documents that disappeared from a volume's
    /// TEI between indexing runs.
    ///
    /// The surviving IDs are staged in a temp table (kept in memory by
    /// `temp_store=MEMORY`) so the `NOT IN` comparison is unbounded — chunking a
    /// `NOT IN` parameter list would change its semantics, and large compilation
    /// volumes exceed SQLite's 999-bind-variable limit.
    /// Marks `'vanished'` on the revision rows of documents the new parse no longer emits — run
    /// BEFORE `auxDeleteVanishedCacheRows`, which computes the same set and deletes it (R-5 P1).
    ///
    /// The row itself is kept, hashes and all: it is the only record that the document ever
    /// existed on this device. A document that later reappears under the same id is handled by the
    /// upsert, which resets the kind from its hashes.
    ///
    /// ## The mark in both modes — checked at R-1e, 2026-09-07
    /// This runs on a `.rebaseline` pass too, so a **parser** change that stops emitting a document
    /// marks it `'vanished'` even though no file changed. That was reported as data loss. It is not,
    /// and dropping the mark would be a regression — three facts settle it:
    ///
    /// 1. **The cache row is deleted in both modes.** `auxDeleteVanishedCacheRows` runs
    ///    unconditionally on the same surviving-id set, immediately after this call. So the document
    ///    really is gone from this device's index, whatever caused it, and the mark is the only thing
    ///    that says so: `ExcerptVerifier` upgrades a `documentNotIndexed` miss to `documentVanished`
    ///    only when the kind is exactly `"vanished"`. Without it, an export report would advise the
    ///    reader to download a volume they already have. Of a container index v63 leaves out (#1510),
    ///    which its unchanged file still holds and which opens by id, the report's "no longer in its
    ///    volume" is true of the index and not of the file — the nearer of the two sentences, and
    ///    rare, since such a container prints nothing but its heading to quote.
    /// 2. **Nothing is destroyed.** The row and its hashes are kept.
    /// 3. **A parse regression cannot mass-stamp.** `storeIndexData` opens with
    ///    `guard !data.documentCache.isEmpty else { return }`, so a volume that parses to nothing
    ///    stamps nothing, and a volume that fails to parse never reaches storage.
    ///
    /// ## The stamp only on `.stamp` (#1510 review round 1)
    /// What the mode decides is whether the disappearance is recorded as a CHANGE — `changed_at`
    /// set and `reviewed_at` nulled, which is what puts a row in front of the reader:
    /// `unreviewedDocumentRevisions` (the storage hubs' "Updates changed documents" and Research's
    /// "Changed by an update"), `vanishedDocumentKeys` (Research's routing to the review sheet) and
    /// `DocumentChangeBanner` all read only stamped rows.
    ///
    /// - `.stamp`, a volume update: the update removed the document from the file, every
    ///   annotation anchored to it is now an orphan the reader has to be shown, and `reviewed_at`
    ///   is nulled deliberately — a review of the document is not a review of its disappearance,
    ///   which `AnnotationReviewTests` pins. Except for a row a different parse version wrote — a
    ///   volume removed before a parse change and downloaded again after it (Q-9) — which is marked
    ///   and not stamped, as the upsert rebaselines that row's hashes rather than stamp them
    ///   (`vanishingAcrossAParseVersionStampsNoChange`).
    /// - `.rebaseline`, a whole-index pass: it follows no file change, as the upsert's own
    ///   `.rebaseline` arm assumes, so the document is still in its volume's file and still opens by
    ///   id (`FRUSDocumentParser.parseDocument(documentId:volumeURL:)` finds any div by its
    ///   `xml:id`). It left the index, not the volume, and its annotations are not orphans. The row
    ///   is marked, and `changed_at` and `reviewed_at` are set NULL, the state a first index leaves:
    ///   no change recorded, nothing to review. Index v63 is the case that found it (#1510): it
    ///   leaves 162 heading-only containers in 75 volumes out of unchanged files, and stamping them
    ///   made both hubs say "Updates changed documents … in N updated volumes" on every device
    ///   holding those volumes, and an opened container say "This document is no longer in the
    ///   volume." over its own text.
    ///
    /// A row already marked is left alone in both modes, so a later whole-index pass never
    /// un-stamps a document an update removed (`reParseLeavingADocumentOutStampsNoChange`).
    ///
    /// R-1f (2026-09-10) fixed the copy that remained wrong when the stamp was mode-blind: four
    /// strings read "after an update" about a row this function also stamped when OUR OWN parser
    /// stopped emitting a document. They now say only "no longer in the volume", which is the whole
    /// of what two hashes prove.
    private func auxMarkVanishedRevisions(volumeId: String, survivingDocumentIds: [String],
                                          mode: RevisionRecording) throws {
        try auxExec("CREATE TEMP TABLE IF NOT EXISTS surviving_doc_ids (d TEXT PRIMARY KEY)")
        try auxExec("DELETE FROM surviving_doc_ids")
        defer { try? auxExec("DELETE FROM surviving_doc_ids") }
        let insert = try auxPrepare("INSERT OR IGNORE INTO surviving_doc_ids (d) VALUES (?)")
        defer { sqlite3_finalize(insert) }
        try inTransaction {
            for id in survivingDocumentIds {
                sqlite3_bind_text(insert, 1, id, -1, SQLITE_TRANSIENT_IP)
                try auxStep(insert)
                sqlite3_reset(insert)
            }
        }
        // Marked, not stamped (see above): `changed_at` stays NULL on a `.rebaseline` pass, where `?2`
        // is bound NULL, and for a row a different parse version wrote, as the upsert's Q-9 guard.
        let mark = try auxPrepare("""
            UPDATE document_revisions
               SET change_kind = 'vanished',
                   changed_at = CASE WHEN index_version IS ?1 THEN ?2 END,
                   reviewed_at = NULL
             WHERE volume_id = ?3
               AND document_id NOT IN (SELECT d FROM surviving_doc_ids)
               AND change_kind IS NOT 'vanished'
            """)
        defer { sqlite3_finalize(mark) }
        sqlite3_bind_int(mark, 1, Int32(Self.currentDateIndexVersion))
        switch mode {
        case .stamp:      sqlite3_bind_text(mark, 2, Self.isoNow(), -1, SQLITE_TRANSIENT_IP)
        case .rebaseline: sqlite3_bind_null(mark, 2)
        }
        sqlite3_bind_text(mark, 3, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(mark)
    }

    /// Writes each document's hashes, stamping a change only when a hash actually moved (R-5 P1).
    ///
    /// **One statement, no prior read.** The `ON CONFLICT` clause compares the incoming hashes to
    /// the stored ones in SQL: an identical document keeps its `changed_at`, `change_kind` and
    /// `reviewed_at` untouched, so a re-index that changed nothing leaves no trace and a reader's
    /// disposition survives it. A first index inserts with `changed_at` NULL — a document cannot
    /// have changed before the reader had it. `change_kind` is `'body'` when the highlight space
    /// moved and `'apparatus'` when only the content did (a footnote, a source note, a header),
    /// which is the distinction §3 of the design exists to draw.
    ///
    /// **The `'body'` arm escalates (R-5 P3).** Two updates over one baseline — a body change the
    /// reader has not looked at, then an apparatus-only correction — used to re-stamp the row
    /// `'apparatus'`, and the copy would then say "the text did not change" about a document whose
    /// highlight space HAD moved since the reader last looked. The second arm keeps `'body'` while
    /// the earlier body stamp is unreviewed; once reviewed, an apparatus change reads as apparatus.
    /// `DocumentChangeBanner` still keeps its own highlight-staleness input, because a highlight
    /// made before the table existed has no row to agree with.
    ///
    /// **`.rebaseline` writes the hashes and stamps nothing.** A whole-index re-run
    /// (`indexAllVolumes`) never follows a file change — it follows a version bump or the hub's
    /// re-index — so hashes that move there moved because the PARSE changed, not the volume. Stamping
    /// them would tell every reader their annotated documents changed in an update that never
    /// happened. Existing stamps and dispositions are left exactly as they were.
    private func auxUpsertDocumentRevisions(_ rows: [DocumentRevisionRow],
                                            mode: RevisionRecording = .stamp) throws {
        guard !rows.isEmpty else { return }
        let sql: String
        switch mode {
        case .stamp:
            sql = """
            INSERT INTO document_revisions
                (volume_id, document_id, content_hash, body_hash, changed_at, change_kind, reviewed_at,
                 index_version)
            VALUES (?, ?, ?, ?, NULL, NULL, NULL, ?)
            ON CONFLICT(volume_id, document_id) DO UPDATE SET
                changed_at  = CASE
                                WHEN document_revisions.change_kind = 'vanished' THEN ?
                                WHEN document_revisions.index_version IS NOT excluded.index_version
                                THEN document_revisions.changed_at
                                WHEN excluded.content_hash != document_revisions.content_hash
                                THEN ? ELSE document_revisions.changed_at END,
                change_kind = CASE
                                WHEN document_revisions.change_kind = 'vanished' THEN 'apparatus'
                                WHEN document_revisions.index_version IS NOT excluded.index_version
                                THEN document_revisions.change_kind
                                WHEN excluded.body_hash != document_revisions.body_hash THEN 'body'
                                WHEN excluded.content_hash != document_revisions.content_hash
                                 AND document_revisions.change_kind = 'body'
                                 AND document_revisions.reviewed_at IS NULL THEN 'body'
                                WHEN excluded.content_hash != document_revisions.content_hash THEN 'apparatus'
                                ELSE document_revisions.change_kind END,
                reviewed_at = CASE
                                WHEN document_revisions.change_kind = 'vanished' THEN NULL
                                WHEN document_revisions.index_version IS NOT excluded.index_version
                                THEN document_revisions.reviewed_at
                                WHEN excluded.content_hash != document_revisions.content_hash
                                THEN NULL ELSE document_revisions.reviewed_at END,
                content_hash  = excluded.content_hash,
                body_hash     = excluded.body_hash,
                index_version = excluded.index_version
            """
        case .rebaseline:
            sql = """
            INSERT INTO document_revisions
                (volume_id, document_id, content_hash, body_hash, changed_at, change_kind, reviewed_at,
                 index_version)
            VALUES (?, ?, ?, ?, NULL, NULL, NULL, ?)
            ON CONFLICT(volume_id, document_id) DO UPDATE SET
                content_hash  = excluded.content_hash,
                body_hash     = excluded.body_hash,
                index_version = excluded.index_version
            """
        }
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        let now = Self.isoNow()
        // One transaction per chunk (R-5 P3): the loop used to run in autocommit, one journal
        // commit per row, and a crash mid-chunk left cache and revision rows disagreeing.
        try inTransaction {
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.contentHash, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 4, row.bodyHash, -1, SQLITE_TRANSIENT_IP)
                // Bound in BOTH arms (Q-9): a rebaseline that left the column stale would re-arm
                // the very bug this fixes on the next stamp.
                sqlite3_bind_int(stmt, 5, Int32(Self.currentDateIndexVersion))
                if mode == .stamp {
                    // `now` twice: the `changed_at` CASE tests 'vanished' BEFORE the version
                    // guard, so it carries two `?` — a returning document is stamped whatever
                    // parse version wrote its row, because presence is a fact and not a hash claim.
                    sqlite3_bind_text(stmt, 6, now, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(stmt, 7, now, -1, SQLITE_TRANSIENT_IP)
                }
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
    }

    /// How a store pass treats `document_revisions` (R-5 P3).
    public enum RevisionRecording: Sendable, Equatable {
        /// Stamp a change when a hash moved — the volume-update path.
        case stamp
        /// Write the hashes, stamp nothing — a re-index that followed no file change.
        case rebaseline
    }

    /// Stamps one document's unreviewed change as reviewed (R-5 P3).
    ///
    /// Writes `reviewed_at` and nothing else: `change_kind` and the hashes stay, so the next real
    /// change is still detected against them and the upsert's `CASE` re-opens the row by itself.
    /// Returns `false` when there was nothing to stamp — no row, no change recorded, or already
    /// reviewed — so a caller can tell a no-op from a disposition.
    @discardableResult
    public func markDocumentRevisionReviewed(volumeId: String, documentId: String) throws -> Bool {
        let stmt = try auxPrepare("""
            UPDATE document_revisions SET reviewed_at = ?
             WHERE volume_id = ? AND document_id = ?
               AND changed_at IS NOT NULL AND reviewed_at IS NULL
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, Self.isoNow(), -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 3, documentId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
        return sqlite3_changes(auxDb) > 0
    }

    /// Stamps every unreviewed change in a volume as reviewed — the storage hub's grain (R-5 P3).
    /// Returns how many rows were stamped. Same write as the per-document form, over the volume.
    @discardableResult
    public func markVolumeRevisionsReviewed(volumeId: String) throws -> Int {
        let stmt = try auxPrepare("""
            UPDATE document_revisions SET reviewed_at = ?
             WHERE volume_id = ?
               AND changed_at IS NOT NULL AND reviewed_at IS NULL
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, Self.isoNow(), -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
        return Int(sqlite3_changes(auxDb))
    }

    /// Every document an update removed from a volume that is on this device — reviewed or not
    /// (R-5 P3b-1, design Q-11 h).
    ///
    /// Vanished-ness is a fact about the volume; review state is not. The Research row's routing
    /// used to key on the UNREVIEWED set, so the moment a reader (or the hub's per-volume stamp)
    /// marked a vanished row reviewed, its only route to the sheet was lost and a tap landed on
    /// "Failed to Load". Same volume-grain guard as `unreviewedDocumentRevisions()`.
    ///
    /// **Stamped rows only (#1510 review round 1).** A document a whole-index pass stopped
    /// emitting is marked `'vanished'` with no `changed_at` (`auxMarkVanishedRevisions`): no file
    /// changed, so it is still in the volume and opens by id, and routing it to the review sheet as
    /// removed would hide a document the reader can read.
    /// Returns `"volumeId/documentId"` keys, sorted.
    public func vanishedDocumentKeys() throws -> [String] {
        let stmt = try auxPrepare("""
            SELECT volume_id, document_id
              FROM document_revisions
             WHERE change_kind = 'vanished' AND changed_at IS NOT NULL
               AND EXISTS (SELECT 1 FROM document_cache dc WHERE dc.volume_id = document_revisions.volume_id)
             ORDER BY volume_id, document_id
            """)
        defer { sqlite3_finalize(stmt) }
        var out: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append("\(auxColumnString(stmt, 0) ?? "")/\(auxColumnString(stmt, 1) ?? "")")
        }
        return out
    }

    /// Stamps this device's revision rows from the synced review ledger (R-5 P3b-2, design Q-3/Q-6).
    ///
    /// **A row must match the text AND the change.** The hash carries most of the weight: a
    /// correction moves `content_hash` in the same statement that NULLs `reviewed_at`, so the
    /// instant a stamp is cleared the local hash differs from every ledger row that could have
    /// caused it. Neither `markDocumentRevisionReviewed` nor `markVolumeRevisionsReviewed` can
    /// serve here, because neither reads a hash at all.
    ///
    /// **But the hash alone is NOT sufficient, and a restoration is the proof.** The upsert's
    /// `reviewed_at` CASE has a second arm — `OR change_kind = 'vanished'` — which clears the
    /// stamp at an UNCHANGED hash, because `auxMarkVanishedRevisions` keeps the hash ("the row
    /// itself is kept, hashes and all"). So a document that vanishes and is then restored
    /// unchanged is re-opened at the very hash a reader already reviewed, and matching on the hash
    /// alone would silently stamp the restoration as seen — the reader would never learn their
    /// document came back. `change_kind IS ?` closes it: the ledger records WHICH change was
    /// dispositioned, and a restoration (`'apparatus'`) is not the change that was reviewed. The
    /// same term lets a vanished document's own disposition cross devices, which a blanket refusal
    /// of vanished rows could not — an orphan the reader has explicitly looked at stops being
    /// raised everywhere, while one they have not is still raised on every device.
    ///
    /// The stamp records when THIS device learned of the review, which is what the column means
    /// everywhere else (it is bound from the local clock). When the reader reviewed is carried by
    /// the ledger row.
    ///
    /// - Returns: how many rows were stamped.
    @discardableResult
    public func applyAnnotationReviews(_ reviews: [AnnotationReviewData]) throws -> Int {
        guard !reviews.isEmpty else { return 0 }
        let stmt = try auxPrepare("""
            UPDATE document_revisions SET reviewed_at = ?
             WHERE volume_id = ? AND document_id = ? AND content_hash = ? AND change_kind IS ?
               AND changed_at IS NOT NULL AND reviewed_at IS NULL
            """)
        defer { sqlite3_finalize(stmt) }
        let now = Self.isoNow()
        var stamped = 0
        try inTransaction {
            for review in reviews {
                sqlite3_reset(stmt)
                sqlite3_clear_bindings(stmt)
                sqlite3_bind_text(stmt, 1, now, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, review.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, review.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 4, review.contentHash, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 5, review.changeKind)
                try auxStep(stmt)
                stamped += Int(sqlite3_changes(auxDb))
            }
        }
        return stamped
    }

    /// Every REVIEWED change on a volume this device holds (R-5 P3b-2).
    ///
    /// The mirror of `unreviewedDocumentRevisions()`, and the backfill's input: every stamp made
    /// since P3a shipped is device-local with no ledger row, and without this read those reviews
    /// would stay local for ever. Same volume-grain guard, for the same reason.
    public func reviewedDocumentRevisions() throws -> [DocumentRevision] {
        let stmt = try auxPrepare("""
            SELECT volume_id, document_id, content_hash, body_hash, changed_at, change_kind, reviewed_at
              FROM document_revisions
             WHERE reviewed_at IS NOT NULL
               AND EXISTS (SELECT 1 FROM document_cache dc WHERE dc.volume_id = document_revisions.volume_id)
             ORDER BY volume_id, document_id
            """)
        defer { sqlite3_finalize(stmt) }
        var out: [DocumentRevision] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append(DocumentRevision(
                volumeId: auxColumnString(stmt, 0) ?? "",
                documentId: auxColumnString(stmt, 1) ?? "",
                contentHash: auxColumnString(stmt, 2) ?? "",
                bodyHash: auxColumnString(stmt, 3) ?? "",
                changedAt: auxColumnString(stmt, 4),
                changeKind: auxColumnString(stmt, 5),
                reviewedAt: auxColumnString(stmt, 6)))
        }
        return out
    }

    /// Forgets every change record — for **Erase Everything only** (R-5 P3b-1, design Q-9 rider).
    ///
    /// Deliberately NOT part of `removeAllVolumesFromIndex`: that call is also the Rebuild Index
    /// wipe, after which `indexAllVolumes` rebaselines precisely to keep stamps and dispositions.
    /// And deliberately not in `ResetService.resetLocalData`, which "Reset This Device" also calls
    /// while promising the reader their annotations return — a clear there would lose every
    /// baseline while every annotation survived. Erase Everything erases the annotations too, so a
    /// change record with nothing to describe is the one case where forgetting is honest.
    public func clearDocumentRevisions() throws {
        try auxExec("DELETE FROM document_revisions")
    }

    /// ISO-8601 UTC, to the second — what `changed_at` and `reviewed_at` carry.
    nonisolated static func isoNow(_ date: Date = Date()) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }

    /// One document's revision row as stored (R-5 P1).
    public struct DocumentRevision: Sendable, Equatable {
        public let volumeId: String
        public let documentId: String
        public let contentHash: String
        public let bodyHash: String
        public let changedAt: String?
        public let changeKind: String?
        public let reviewedAt: String?

        /// Whether the row records that an update removed the document: `'vanished'` with a change
        /// stamped, reviewed or not — the rows `vanishedDocumentKeys()` returns. A row marked with no
        /// change stamped (`auxMarkVanishedRevisions` on a whole-index pass, #1510 review round 1) is
        /// a document that left the index and not its volume's file, and opens by id, so
        /// `DocumentChangeReviewSheet` reads its text and judges its highlights as it does any other
        /// document's rather than as orphans (#1510 review round 2).
        public var recordsRemoval: Bool { changeKind == "vanished" && changedAt != nil }
    }

    /// Every revision row for a volume, in document order (R-5 P1). The read API P2's surfaces and
    /// the tests use; a caller that wants "what changed" filters on `changedAt != nil`.
    ///
    /// Document order is the volume's, as ``documents(forVolume:)`` lists it (#1978): a revision row
    /// keeps its rowid across passes as a cache row does, so rowid order put a document a later
    /// pass added last. A row whose document has left the index (`'vanished'`) has no place, and
    /// follows the rest in rowid order.
    public func documentRevisions(forVolumeId volumeId: String) throws -> [DocumentRevision] {
        let order = volumeOrder == "rowid" ? "r.rowid"
            : "c.document_order IS NULL, c.document_order, r.rowid"
        let stmt = try auxPrepare("""
            SELECT r.document_id, r.content_hash, r.body_hash, r.changed_at, r.change_kind,
                   r.reviewed_at
              FROM document_revisions r
              LEFT JOIN document_cache c
                ON c.volume_id = r.volume_id AND c.document_id = r.document_id
             WHERE r.volume_id = ?
             ORDER BY \(order)
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        var out: [DocumentRevision] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append(DocumentRevision(
                volumeId: volumeId,
                documentId: auxColumnString(stmt, 0) ?? "",
                contentHash: auxColumnString(stmt, 1) ?? "",
                bodyHash: auxColumnString(stmt, 2) ?? "",
                changedAt: auxColumnString(stmt, 3),
                changeKind: auxColumnString(stmt, 4),
                reviewedAt: auxColumnString(stmt, 5)))
        }
        return out
    }

    /// Every changed-and-unreviewed revision row across all indexed volumes (R-5 P2).
    ///
    /// The set the Research filter and the storage-hub summary are built from: `changed_at`
    /// stamped by a re-index and `reviewed_at` still NULL. Ordered newest change first so a
    /// summary can say which update this was. A first index stamps nothing, so a fresh library
    /// returns nothing — the only honest answer before any correction has landed.
    ///
    /// **Only volumes on this device (R-5 P3b-1, design Q-9 decision c).** A removed volume's rows
    /// are kept — they are the only record of what changed while it was gone for the five
    /// annotation types that carry no version of their own — but they must not count while the
    /// volume is absent. The predicate is at VOLUME grain, the same fact `isVolumeIndexed` and
    /// `AppState.indexedVolumeIds` read, never at document grain: a `'vanished'` document has no
    /// `document_cache` row by design, and a document-grain join would drop the design's worst
    /// case from the list. On re-download the rows return intact, pending reviews included.
    public func unreviewedDocumentRevisions() throws -> [DocumentRevision] {
        let stmt = try auxPrepare("""
            SELECT volume_id, document_id, content_hash, body_hash, changed_at, change_kind, reviewed_at
              FROM document_revisions
             WHERE changed_at IS NOT NULL AND reviewed_at IS NULL
               AND EXISTS (SELECT 1 FROM document_cache dc WHERE dc.volume_id = document_revisions.volume_id)
             ORDER BY changed_at DESC, volume_id, rowid
            """)
        defer { sqlite3_finalize(stmt) }
        var out: [DocumentRevision] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append(DocumentRevision(
                volumeId: auxColumnString(stmt, 0) ?? "",
                documentId: auxColumnString(stmt, 1) ?? "",
                contentHash: auxColumnString(stmt, 2) ?? "",
                bodyHash: auxColumnString(stmt, 3) ?? "",
                changedAt: auxColumnString(stmt, 4),
                changeKind: auxColumnString(stmt, 5),
                reviewedAt: auxColumnString(stmt, 6)))
        }
        return out
    }

    /// One document's revision row, or `nil` when it was never indexed on this device (R-5 P2).
    /// `DocumentView` reads it to say whether a change moved the highlight space or only the
    /// apparatus around it.
    public func documentRevision(volumeId: String, documentId: String) throws -> DocumentRevision? {
        let stmt = try auxPrepare("""
            SELECT content_hash, body_hash, changed_at, change_kind, reviewed_at
              FROM document_revisions WHERE volume_id = ? AND document_id = ?
            """)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return DocumentRevision(
            volumeId: volumeId, documentId: documentId,
            contentHash: auxColumnString(stmt, 0) ?? "",
            bodyHash: auxColumnString(stmt, 1) ?? "",
            changedAt: auxColumnString(stmt, 2),
            changeKind: auxColumnString(stmt, 3),
            reviewedAt: auxColumnString(stmt, 4))
    }

    private func auxDeleteVanishedCacheRows(volumeId: String, survivingDocumentIds: [String]) throws {
        try auxExec("CREATE TEMP TABLE IF NOT EXISTS surviving_doc_ids (d TEXT PRIMARY KEY)")
        try auxExec("DELETE FROM surviving_doc_ids")
        defer { try? auxExec("DELETE FROM surviving_doc_ids") }

        let insert = try auxPrepare("INSERT OR IGNORE INTO surviving_doc_ids (d) VALUES (?)")
        defer { sqlite3_finalize(insert) }
        try inTransaction {
            for id in survivingDocumentIds {
                sqlite3_bind_text(insert, 1, id, -1, SQLITE_TRANSIENT_IP)
                try auxStep(insert)
                sqlite3_reset(insert)
            }
        }

        let delete = try auxPrepare("""
            DELETE FROM document_cache
            WHERE volume_id = ?
              AND document_id NOT IN (SELECT d FROM surviving_doc_ids)
            """)
        defer { sqlite3_finalize(delete) }
        sqlite3_bind_text(delete, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(delete)

        // R-5 P3b-1 (design Q-11 f): the source row goes with the cache row. `document_sources`
        // is INSERT OR REPLACE per surviving document and had no per-volume clear, so a vanished
        // document's row survived — and a live archive-visit plan kept deriving a target from a
        // document that no longer existed.
        let deleteSources = try auxPrepare("""
            DELETE FROM document_sources
            WHERE volume_id = ?
              AND document_id NOT IN (SELECT d FROM surviving_doc_ids)
            """)
        defer { sqlite3_finalize(deleteSources) }
        sqlite3_bind_text(deleteSources, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(deleteSources)
    }

    private func auxInsertPersonMentions(_ rows: [PersonMentionRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = "INSERT OR REPLACE INTO person_mentions (volume_id, document_id, person_ref) VALUES (?, ?, ?)"
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.personRef,  -1, SQLITE_TRANSIENT_IP)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
    }

    private func auxInsertPersons(_ rows: [PersonRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO persons (volume_id, ref, name, description, role, start_year, end_year)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,    -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.ref,         -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.name,        -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 4, row.description)
                auxBindOptional(stmt, 5, row.role)
                auxBindOptionalInt(stmt, 6, row.startYear)
                auxBindOptionalInt(stmt, 7, row.endYear)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }

        logger.debug("Inserted \(rows.count, privacy: .public) persons for \(rows.first?.volumeId ?? "?", privacy: .public)")
    }

    private func auxInsertTerms(_ rows: [TermRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO terms (volume_id, ref, term, definition)
            VALUES (?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,  -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.ref,       -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.term,      -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 4, row.definition)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }

        logger.debug("Inserted \(rows.count, privacy: .public) terms for \(rows.first?.volumeId ?? "?", privacy: .public)")
    }

    private func auxInsertDocumentSources(_ rows: [DocumentSourceRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO document_sources
            (volume_id, document_id, repository, record_group, lot_file, lot_file_norm, series_name, citation_era, raw_text, classification, decimal_class, job_number_norm)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 3, row.repository)
                // #1239: the record group is normalised to its BARE form at the write, because
                // the parser emits two spellings and nothing downstream wants both. Measured on a
                // full 552-volume index before this fix: `RG-59` 206,766 rows against a bare `59`
                // 11,907, and `RG-84` 487 against `84` 148 — so `GROUP BY record_group` split RG 59
                // in half and an equality join dropped whichever form the caller did not guess.
                // The split is exactly by producer: `.centralFiles` and `.lotFile` carry hardcoded
                // `"RG-59"`/`"RG-84"`/`"RG-256"` literals, while `.naraCollection` (bare, from the
                // note's own text) and `.cfpfFile` (a bare `"59"` literal) do not — verified by
                // citation_era with zero exceptions (prefixed = decimal 194,836 + lot_file 13,964;
                // bare = structured 10,514 + cfpf 4,058).
                //
                // BARE is canonical, on four independent witnesses rather than on row counts:
                // `SourceNoteParser`'s own doc comments say bare (`// e.g. "59", "330", "306"`),
                // `volume_sources.record_group` is 100% bare so a join between the two tables on
                // the raw spelling silently dropped all 206,766 prefixed rows,
                // `central-files-index.json` stores `recordGroup: "59"`, and `NARACatalogClient`
                // already passes bare into `LotResolutionAcceptance`.
                //
                // Normalised HERE and not in `SourceNoteKit`: the parser's in-memory spelling is
                // read by the offline generators that build the bundled artifacts, so changing it
                // is an artifact-regeneration change, not an indexing one. `CollectionKeying.bareRG`
                // is reused rather than reimplemented — it already existed for this exact prefix.
                auxBindOptional(stmt, 4, CollectionKeying.bareRG(row.recordGroup))
                auxBindOptional(stmt, 5, row.lotFile)
                auxBindOptional(stmt, 6, row.lotFileNorm)
                auxBindOptional(stmt, 7, row.seriesName)
                sqlite3_bind_text(stmt, 8, row.citationEra, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 9, row.rawText,     -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 10, row.classification)
                auxBindOptional(stmt, 11, row.decimalClass)
                auxBindOptional(stmt, 12, row.jobNumberNorm)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
        logger.debug("Inserted \(rows.count, privacy: .public) document_sources for \(rows.first?.volumeId ?? "?", privacy: .public)")
    }

    /// Writes one volume's footnote citations (#784).
    ///
    /// Preceded by a delete of the volume's rows in ``storeIndexData(_:)`` for the same reason
    /// `volume_sources` is: `INSERT OR REPLACE` keys on the note ordinal, so a re-index that finds
    /// *fewer* citations in a note would leave the surplus behind as phantom rows.
    private func auxInsertExternalCitations(_ rows: [ExternalCitationRow],
                                            inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO external_citations
            (volume_id, document_id, note_ordinal, note_label, citation_index, anchor, repository,
             collection, lot_file, lot_file_norm, file_id, inherited, raw_text, decimal_class)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int(stmt, 3, Int32(row.noteOrdinal))
                auxBindOptional(stmt, 4, row.noteLabel)
                sqlite3_bind_int(stmt, 5, Int32(row.citationIndex))
                sqlite3_bind_text(stmt, 6, row.anchor, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 7, row.repository)
                auxBindOptional(stmt, 8, row.collection)
                auxBindOptional(stmt, 9, row.lotFile)
                auxBindOptional(stmt, 10, row.lotFileNorm)
                auxBindOptional(stmt, 11, row.fileId)
                sqlite3_bind_int(stmt, 12, row.inherited ? 1 : 0)
                sqlite3_bind_text(stmt, 13, row.rawText, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 14, row.decimalClass)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
        logger.debug("Inserted \(rows.count, privacy: .public) external_citations for \(rows.first?.volumeId ?? "?", privacy: .public)")
    }

    /// Clears one volume's footnote citations before re-inserting.
    private func auxDeleteExternalCitations(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM external_citations WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Every archival unit this document's footnotes point at, in reading order (#784).
    ///
    /// Reading order, not frequency order: these are annotations on a text, and the second one is
    /// the second one the reader meets.
    ///
    /// Selects `citation_index` (#1390), the half of the primary key that separates two citations
    /// in one note — without it two citations of one lot in one footnote came back identical in
    /// every field `ExternalCitation.id` keyed on.
    public func externalCitations(volumeId: String,
                                  documentId: String) throws -> [ExternalCitation] {
        let sql = """
            SELECT anchor, repository, collection, lot_file, lot_file_norm, file_id,
                   inherited, raw_text, note_ordinal, decimal_class, note_label, citation_index
            FROM external_citations
            WHERE volume_id = ? AND document_id = ?
            ORDER BY note_ordinal, citation_index
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId,   -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        var results: [ExternalCitation] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let anchor = auxColumnString(stmt, 0),
                  let rawText = auxColumnString(stmt, 7) else { continue }
            results.append(ExternalCitation(
                anchor: anchor,
                repository: auxColumnString(stmt, 1),
                collection: auxColumnString(stmt, 2),
                lotFile: auxColumnString(stmt, 3),
                lotFileNorm: auxColumnString(stmt, 4),
                fileId: auxColumnString(stmt, 5),
                inherited: sqlite3_column_int(stmt, 6) != 0,
                rawText: rawText,
                noteOrdinal: Int(sqlite3_column_int(stmt, 8)),
                decimalClass: auxColumnString(stmt, 9),
                noteLabel: auxColumnString(stmt, 10),
                citationIndex: Int(sqlite3_column_int(stmt, 11))))
        }
        return results
    }

    /// Every external citation for a reading list, keyed `"volumeId/documentId"` — the batched
    /// sibling of ``externalCitations(volumeId:documentId:)``, mirroring
    /// ``documentSourcesByKey(_:)``'s chunked IN-clause so a 2,000-document packet is a handful
    /// of statements rather than 2,000 (Archive Visits Phase 1; the query shape W-18 named).
    ///
    /// Rows keep the per-document ORDER BY (`note_ordinal, citation_index`) — the reading order
    /// the Unprinted Material section renders and the packet's verbatim contexts quote — and
    /// select `citation_index` too (#1390), so a citation read here has the same id as the same
    /// citation read by the single-document reader.
    public func externalCitationsByKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: [ExternalCitation]] {
        guard !docs.isEmpty else { return [:] }
        let chunkSize = 499
        let allKeys = docs.map { "\($0.volumeId)/\($0.documentId)" }
        var result: [String: [ExternalCitation]] = [:]
        for chunk in stride(from: 0, to: allKeys.count, by: chunkSize)
                .map({ Array(allKeys[$0..<min($0 + chunkSize, allKeys.count)]) }) {
            let placeholders = chunk.map { _ in "?" }.joined(separator: ", ")
            let sql = """
                SELECT volume_id || '/' || document_id,
                       anchor, repository, collection, lot_file, lot_file_norm, file_id,
                       inherited, raw_text, note_ordinal, decimal_class, note_label, citation_index
                FROM external_citations
                WHERE volume_id || '/' || document_id IN (\(placeholders))
                ORDER BY volume_id, document_id, note_ordinal, citation_index
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, key) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), key, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let key = auxColumnString(stmt, 0),
                      let anchor = auxColumnString(stmt, 1),
                      let rawText = auxColumnString(stmt, 8) else { continue }
                result[key, default: []].append(ExternalCitation(
                    anchor: anchor,
                    repository: auxColumnString(stmt, 2),
                    collection: auxColumnString(stmt, 3),
                    lotFile: auxColumnString(stmt, 4),
                    lotFileNorm: auxColumnString(stmt, 5),
                    fileId: auxColumnString(stmt, 6),
                    inherited: sqlite3_column_int(stmt, 7) != 0,
                    rawText: rawText,
                    noteOrdinal: Int(sqlite3_column_int(stmt, 9)),
                    decimalClass: auxColumnString(stmt, 10),
                    noteLabel: auxColumnString(stmt, 11),
                    citationIndex: Int(sqlite3_column_int(stmt, 12))))
            }
        }
        return result
    }

    /// How many documents in the indexed corpus point at one archival unit through a footnote,
    /// and how many volumes they sit in (#784).
    ///
    /// Deliberately **separate** from `localCollectionStats`, which counts documents *drawn from* a
    /// collection. Two different claims that must never be added together — that addition is the
    /// defect #783 removed, and keeping the counts in different methods over different tables is
    /// what stops it coming back.
    public func externalCitationStats(lotFileNorm: String?, repository: String?,
                                      collection: String?) throws -> (documents: Int, volumes: Int) {
        let clause: String
        let bindings: [String]
        if let lotFileNorm, !lotFileNorm.isEmpty {
            clause = "lot_file_norm = ?"
            bindings = [lotFileNorm]
        } else if let repository, let collection, !repository.isEmpty, !collection.isEmpty {
            clause = "repository = ? AND collection = ?"
            bindings = [repository, collection]
        } else {
            return (0, 0)
        }
        let sql = """
            SELECT COUNT(DISTINCT volume_id || '/' || document_id), COUNT(DISTINCT volume_id)
            FROM external_citations WHERE \(clause)
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, value) in bindings.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), value, -1, SQLITE_TRANSIENT_IP)
        }
        guard sqlite3_step(stmt) == SQLITE_ROW else { return (0, 0) }
        return (Int(sqlite3_column_int(stmt, 0)), Int(sqlite3_column_int(stmt, 1)))
    }

    /// The live index's pointed-at sparsity (Archive Visits Phase 4): how many indexed
    /// documents carry at least one lot, library or central-file class footnote citation, over
    /// every indexed document.
    ///
    /// The corpus-wide figure (35,749 of 321,749 documents on a full index at version 76 since L63
    /// took in the class; 13,781 at the lot+library scope before it) is a claim about the WHOLE series; this is
    /// the same measurement over the index this device actually holds, so a sparsity caption
    /// can state a measured local fact instead of asserting the corpus. The filter matches
    /// the packet's own channel rule exactly — the anchors `ExternalCitation.anchorsOutsideThePacket`
    /// names are excluded, as `TripPacketBuilder`'s refs loop excludes them — so the number
    /// describes the channel the captions caption. The list is constants, so the statement is
    /// built from it rather than bound.
    ///
    /// - Returns: `(documentsWithReferences, indexedDocuments)` — both numbers, always, per
    ///   the house coverage grammar. `(0, 0)` on an empty index.
    public func externalCitationSparsity() throws -> (documentsWithReferences: Int,
                                                      indexedDocuments: Int) {
        let excluded = ExternalCitation.anchorsOutsideThePacket
            .map { "'\($0)'" }.joined(separator: ", ")
        let refsSQL = """
            SELECT COUNT(DISTINCT volume_id || '/' || document_id)
            FROM external_citations WHERE anchor NOT IN (\(excluded))
            """
        let stmt = try auxPrepare(refsSQL)
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_step(stmt) == SQLITE_ROW else { return (0, 0) }
        let withReferences = Int(sqlite3_column_int(stmt, 0))
        return (withReferences, try documentCacheCount())
    }

    private func auxInsertVolumeSources(_ rows: [VolumeSourceRow], inExternalTransaction: Bool = false) throws {
        guard !rows.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO volume_sources
            (volume_id, repository, record_group, lot_file, lot_file_norm, series_name,
             decimal_class, job_number, job_number_norm, entry_text, kind, depth,
             is_heading, sort_order, note)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
        try withTransactionIfNeeded(inExternalTransaction) {
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                auxBindOptional(stmt, 2, row.repository)
                // #1239: normalised for the same reason as the document_sources bind above. This
                // table is already 100% bare in a full index — front matter never printed the
                // prefix — so this changes no row today and keeps it true if a prefixed producer
                // ever reaches here.
                auxBindOptional(stmt, 3, CollectionKeying.bareRG(row.recordGroup))
                auxBindOptional(stmt, 4, row.lotFile)
                auxBindOptional(stmt, 5, row.lotFileNorm)
                auxBindOptional(stmt, 6, row.seriesName)
                auxBindOptional(stmt, 7, row.decimalClass)
                auxBindOptional(stmt, 8, row.jobNumber)
                auxBindOptional(stmt, 9, row.jobNumberNorm)
                sqlite3_bind_text(stmt, 10, row.entryText, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 11, row.kind, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int64(stmt, 12, Int64(row.depth))
                sqlite3_bind_int64(stmt, 13, row.isHeading ? 1 : 0)
                sqlite3_bind_int64(stmt, 14, Int64(row.sortOrder))
                auxBindOptional(stmt, 15, row.note)
                try auxStep(stmt)
                sqlite3_reset(stmt)
            }
        }
        logger.debug("Inserted \(rows.count, privacy: .public) volume_sources for \(rows.first?.volumeId ?? "?", privacy: .public)")
    }

    /// How much of a foreign-archive citation `document_sources.series_name` keeps, in characters.
    ///
    /// Named because a reader depends on the cut (#1421 review): the Archive Visit key of such a
    /// note is `coll||<series_name>`, and when a re-index removes spaces from the note the cut
    /// takes more of the printed text, so the two keys agree only up to the shorter one
    /// (`ArchiveVisitTargetKeys.sameTarget(stored:derived:)`).
    static let foreignArchiveSeriesLength = 80

    /// A document's source note, parsed for the index (L91, #2118), and counted for a test
    /// (`ParseWorkTally`). `SourceNoteParser` keeps nothing from one note to the next, so a parse of a
    /// note is the same wherever it is made.
    nonisolated private static func parseSourceNote(_ note: String) -> ParsedSourceNote {
        ParseWorkTally.current?.countSourceNoteParsed()
        return SourceNoteParser().parse(note)
    }

    /// Converts a `ParsedSourceNote` into a `DocumentSourceRow` for storage.
    ///
    /// Central-files-shaped citations (`.centralFiles`, `.cfpfFile`, and
    /// `.naraCollection` whose series names the central files) additionally store the
    /// canonical class location in `decimal_class` (`decimalClassColumn(parsed:rawText:)`).
    nonisolated private static func documentSourceRow(
        volumeId: String, documentId: String,
        parsed: ParsedSourceNote, rawText: String
    ) -> DocumentSourceRow {
        var row = baseDocumentSourceRow(volumeId: volumeId, documentId: documentId,
                                        parsed: parsed, rawText: rawText)
        row.decimalClass = decimalClassColumn(parsed: parsed, rawText: rawText,
                                              volumeYear: SourceNoteParser.volumeYear(ofVolumeId: volumeId))
        return row
    }

    /// The `decimal_class` value for a document-source row: the canonical class key of a
    /// central-files citation, else `nil`.
    ///
    /// `CollectionKeying.centralFilesClass(parsed:note:)` is the one definition, shared with the
    /// archival-neighbour route and with the generators (index version 69). Until then this
    /// function scanned the citation itself, and only for `.centralFiles` and `.cfpfFile` rows
    /// and `.naraCollection` rows whose parsed series names the central files; the kit's copy of
    /// that gate had parted from it, and neither read the class the form rule finds.
    ///
    /// Gated by classification so identifiers in other repositories' citations (CIA job numbers,
    /// council-document series, presidential-library box strings) can never masquerade as a class.
    ///
    /// Since index version 77 the volume's year is passed, by which a labelled three-digit number is read as its class
    /// from the volumes of 1912 (the owner's answer of 2026-11-29, "Take L72's picks", E) and a number's other
    /// respellings are left alone in a volume before 1910.
    nonisolated private static func decimalClassColumn(
        parsed: ParsedSourceNote, rawText: String, volumeYear: Int?
    ) -> String? {
        CollectionKeying.centralFilesClass(parsed: parsed, note: rawText, volumeYear: volumeYear)
    }

    /// The era/columns mapping for each `ParsedSourceNote` case (everything except the
    /// cross-case `decimal_class` column, which `documentSourceRow` fills).
    ///
    /// The three central-file arms store the citation's FORM, which
    /// `CollectionKeying.centralFilesForm(parsed:note:)` reads from the parse and the note text
    /// (#1543, index v65): `subject_numeric` for a Subject-Numeric file designation or its block of
    /// years in any of the three parse cases, and `decimal` for a decimal number the note words
    /// through the National Archives. A note that gives no readable form keeps the form its parse
    /// case always had. Nothing but `citation_era` depends on the form.
    nonisolated private static func baseDocumentSourceRow(
        volumeId: String, documentId: String,
        parsed: ParsedSourceNote, rawText: String
    ) -> DocumentSourceRow {
        let form = CollectionKeying.centralFilesForm(parsed: parsed, note: rawText)
        switch parsed {
        case .centralFiles(let rg, let fid):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: "Department of State", recordGroup: rg,
                lotFile: nil, seriesName: fid,
                citationEra: form == .subjectNumeric ? "subject_numeric" : "decimal", rawText: rawText)
        case .lotFile(let rg, let lot, let fid):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: "Department of State", recordGroup: rg,
                lotFile: lot, seriesName: fid, citationEra: "lot_file", rawText: rawText,
                lotFileNorm: SourceNoteParser.lotFileNorm(lot))
        case .naraCollection(let rg, let series, let lot, let box):
            let sid = [series, box.map { "Box \($0)" }].compactMap { $0 }.joined(separator: ", ")
            let era: String
            switch form {
            case .subjectNumeric: era = "subject_numeric"
            case .decimal: era = "decimal"
            case nil: era = "structured"
            }
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: "National Archives", recordGroup: rg,
                lotFile: lot, seriesName: sid.isEmpty ? nil : sid, citationEra: era, rawText: rawText,
                lotFileNorm: lot.map { SourceNoteParser.lotFileNorm($0) })
        case .presidentialLibrary(let lib, let coll, _):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: lib, recordGroup: nil,
                lotFile: nil, seriesName: coll.isEmpty ? nil : coll, citationEra: "structured", rawText: rawText)
        case .ciaCollection(let job, _, _):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: "Central Intelligence Agency", recordGroup: nil,
                lotFile: job, seriesName: nil, citationEra: "structured", rawText: rawText,
                jobNumberNorm: job.map { SourceNoteParser.jobNumberNorm($0) })
        case .foreignGovernmentArchive(let desc):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: nil, recordGroup: nil,
                lotFile: nil, seriesName: desc.prefix(Self.foreignArchiveSeriesLength).description,
                citationEra: "foreign", rawText: rawText)
        case .previouslyPublished:
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: nil, recordGroup: nil,
                lotFile: nil, seriesName: nil, citationEra: "published", rawText: rawText)
        case .cfpfFile(let fid):
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: "Department of State", recordGroup: "59",
                lotFile: nil, seriesName: fid.map { "CFPF \($0)" } ?? "CFPF",
                citationEra: form == .subjectNumeric ? "subject_numeric" : "cfpf", rawText: rawText)
        case .namedFileSeries(let series, _):
            // No repository asserted at parse time: the series name is the match key
            // the Phase 3/4 collection-authority work resolves.
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: nil, recordGroup: nil,
                lotFile: nil, seriesName: series, citationEra: "named_series", rawText: rawText)
        case .unrecognized:
            return DocumentSourceRow(volumeId: volumeId, documentId: documentId,
                repository: nil, recordGroup: nil,
                lotFile: nil, seriesName: nil, citationEra: "unrecognized", rawText: rawText)
        }
    }

    /// Deletes all `cross_references` rows where `source_volume_id` matches.
    ///
    /// Called by `storeIndexData` before re-inserting so that re-indexing a volume
    /// does not accumulate duplicate edge rows.
    private func auxDeleteCrossReferences(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM cross_references WHERE source_volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Deletes all `person_mentions` rows for a volume before re-inserting.
    private func auxDeletePersonMentions(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM person_mentions WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Deletes all `term_mentions` rows for a volume before re-inserting (decision 172), so a
    /// correction that drops a term's last link leaves no row behind.
    private func auxDeleteTermMentions(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM term_mentions WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Replaces a volume's `division_start_pages` rows in one transaction (F7, index version 76):
    /// delete then insert, so a division a correction removes leaves no row.
    private func auxReplaceDivisionStartPages(volumeId: String, rows: [DivisionStartPageRow]) throws {
        try inTransaction {
            let delete = try auxPrepare("DELETE FROM division_start_pages WHERE volume_id = ?")
            defer { sqlite3_finalize(delete) }
            sqlite3_bind_text(delete, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            try auxStep(delete)
            guard !rows.isEmpty else { return }
            let stmt = try auxPrepare("""
                INSERT OR REPLACE INTO division_start_pages
                    (volume_id, division_id, division_order, page_number_type, page_number_int, page_number_raw)
                VALUES (?, ?, ?, ?, ?, ?)
                """)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                defer { sqlite3_reset(stmt) }
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.divisionId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int64(stmt, 3, Int64(row.order))
                sqlite3_bind_text(stmt, 4, row.page.pageNumberType, -1, SQLITE_TRANSIENT_IP)
                if let n = row.page.pageNumberInt {
                    sqlite3_bind_int64(stmt, 5, Int64(n))
                } else {
                    sqlite3_bind_null(stmt, 5)
                }
                sqlite3_bind_text(stmt, 6, row.page.pageNumberRaw, -1, SQLITE_TRANSIENT_IP)
                try auxStep(stmt)
            }
        }
    }

    /// Replaces a volume's `page_break_holders` rows in one transaction (#2075, index version 77):
    /// delete then insert, so a break a correction removes leaves no row.
    private func auxReplacePageBreakHolders(volumeId: String, rows: [PageBreakHolderRow]) throws {
        try inTransaction {
            let delete = try auxPrepare("DELETE FROM page_break_holders WHERE volume_id = ?")
            defer { sqlite3_finalize(delete) }
            sqlite3_bind_text(delete, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            try auxStep(delete)
            guard !rows.isEmpty else { return }
            let stmt = try auxPrepare("""
                INSERT OR REPLACE INTO page_break_holders
                    (volume_id, break_order, page_id, holder_id, page_number_type, page_number_int, page_number_raw)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                defer { sqlite3_reset(stmt) }
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int64(stmt, 2, Int64(row.order))
                sqlite3_bind_text(stmt, 3, row.pageId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 4, row.holderId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 5, row.page.pageNumberType, -1, SQLITE_TRANSIENT_IP)
                if let n = row.page.pageNumberInt {
                    sqlite3_bind_int64(stmt, 6, Int64(n))
                } else {
                    sqlite3_bind_null(stmt, 6)
                }
                sqlite3_bind_text(stmt, 7, row.page.pageNumberRaw, -1, SQLITE_TRANSIENT_IP)
                try auxStep(stmt)
            }
        }
    }

    /// Writes a volume's `term_mentions` rows in one transaction (decisions 172 and 188). A second
    /// row for one document and term, which only a volume that repeats a document's id gives, ORs
    /// its parts into the first rather than being dropped.
    private func auxInsertTermMentions(_ rows: [TermMentionRow]) throws {
        guard !rows.isEmpty else { return }
        try inTransaction {
            let stmt = try auxPrepare("""
                INSERT INTO term_mentions (volume_id, document_id, term_ref, parts) VALUES (?, ?, ?, ?)
                ON CONFLICT (volume_id, document_id, term_ref) DO UPDATE SET parts = parts | excluded.parts
                """)
            defer { sqlite3_finalize(stmt) }
            for row in rows {
                defer { sqlite3_reset(stmt) }
                sqlite3_bind_text(stmt, 1, row.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, 3, row.termRef, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_int64(stmt, 4, Int64(row.parts.rawValue))
                try auxStep(stmt)
            }
        }
    }

    /// Replaces a volume's recorded borrowed-list sources in `person_list_sources`.
    ///
    /// Delete-then-insert, so a re-index that finds the volume now carries a list of its own (and
    /// therefore records no sources) stops it being a borrower.
    private func auxReplacePersonListSources(volumeId: String, sources: [String]) throws {
        let del = try auxPrepare("DELETE FROM person_list_sources WHERE volume_id = ?")
        defer { sqlite3_finalize(del) }
        sqlite3_bind_text(del, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(del)
        guard !sources.isEmpty else { return }
        let ins = try auxPrepare(
            "INSERT OR IGNORE INTO person_list_sources (volume_id, source_volume_id) VALUES (?, ?)")
        defer { sqlite3_finalize(ins) }
        for source in sources {
            sqlite3_bind_text(ins, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(ins, 2, source, -1, SQLITE_TRANSIENT_IP)
            try auxStep(ins)
            sqlite3_reset(ins)
        }
    }

    /// Gives a split-set part with no persons list of its own the entries it mentions from the
    /// list its refs point into.
    ///
    /// ## The defect this closes
    /// Index v13 normalised `frus1918Supp01v01#p_LR1` to `p_LR1` on the premise that "each part
    /// carries its own copy of the set's persons list". Three parts carry none. `frus1932v04`,
    /// `frus1918Supp01v02` and `frus1917Supp02v02` define no `persName xml:id` and point 5,743,
    /// 3,395 and 1,478 refs into `frus1932v03`, `frus1918Supp01v01` and `frus1917Supp02v01`, where
    /// all 435, 120 and 114 distinct fragments resolve. With no `persons` row to join, a v50 index
    /// held 5,530 of their mention rows that no person surface could show (measured 2026-09-12).
    ///
    /// ## What it writes
    /// Each target's `persons` rows are replaced by copies of the source rows that its own
    /// `person_mentions` name. The targets are `volumeId` if it borrows, and every volume that
    /// borrows FROM `volumeId`. A copy makes the part look exactly like the split sets that do
    /// carry their own list, so every reader keyed on `persons(volume_id, ref)` — the per-volume
    /// list, the inline `persName` link, the rollup — works unchanged. Only MENTIONED entries are
    /// copied, because a whole-list copy would list people the part never names.
    ///
    /// ## Why both the store and the removal path run it
    /// Download order is the reader's. Storing the borrower before its source copies nothing, and
    /// storing the source afterwards fills the borrower; removing the source empties it again.
    ///
    /// The `DELETE` is safe because a volume is recorded as a borrower only when its own parse
    /// produced no persons list, so every `persons` row a borrower holds is a copy.
    private func resolveBorrowedPersonLists(touching volumeId: String) throws {
        var targets: [String] = []
        let find = try auxPrepare("""
            SELECT DISTINCT volume_id FROM person_list_sources
            WHERE volume_id = ?1 OR source_volume_id = ?1
            ORDER BY volume_id
            """)
        defer { sqlite3_finalize(find) }
        sqlite3_bind_text(find, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        while try auxStep(find) {
            if let target = auxColumnString(find, 0) { targets.append(target) }
        }
        guard !targets.isEmpty else { return }

        try inTransaction {
            let clear = try auxPrepare("DELETE FROM persons WHERE volume_id = ?1")
            defer { sqlite3_finalize(clear) }
            // Never copies FROM a volume that is itself a borrower: its rows are copies, and this
            // loop may visit a target before that source has been refilled. No borrower in the
            // corpus names another borrower. `WHERE s.volume_id = ?1` is load-bearing, not
            // tidiness: ref fragments collide across sets — 31 of `frus1932v04`'s also exist in
            // `frus1918Supp01v01`'s list, which sorts before its own source. `INSERT OR IGNORE` is
            // defensive only, since a borrower records exactly one source.
            let copy = try auxPrepare("""
                INSERT OR IGNORE INTO persons (volume_id, ref, name, description, role, start_year, end_year)
                SELECT ?1, p.ref, p.name, p.description, p.role, p.start_year, p.end_year
                FROM person_list_sources s
                JOIN persons p ON p.volume_id = s.source_volume_id
                WHERE s.volume_id = ?1
                  AND NOT EXISTS (SELECT 1 FROM person_list_sources chained
                                  WHERE chained.volume_id = s.source_volume_id)
                  AND EXISTS (SELECT 1 FROM person_mentions pm
                              WHERE pm.volume_id = ?1 AND pm.person_ref = p.ref)
                ORDER BY s.source_volume_id, p.ref
                """)
            defer { sqlite3_finalize(copy) }
            for target in targets {
                sqlite3_reset(clear)
                sqlite3_bind_text(clear, 1, target, -1, SQLITE_TRANSIENT_IP)
                try auxStep(clear)
                sqlite3_reset(copy)
                sqlite3_bind_text(copy, 1, target, -1, SQLITE_TRANSIENT_IP)
                try auxStep(copy)
            }
        }
    }

    /// Deletes all `page_ranges` rows for a volume before re-inserting.
    ///
    /// `page_ranges` uses plain `INSERT` with no UNIQUE constraint, so without this
    /// call every re-index of a volume doubles its page-range rows. The citation-lookup
    /// query joins on page ranges and would return duplicate entries silently.
    private func auxDeletePageRanges(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM page_ranges WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    private func auxDeleteVolumeSources(forVolumeId volumeId: String) throws {
        let stmt = try auxPrepare("DELETE FROM volume_sources WHERE volume_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(stmt)
    }

    /// Resolves cross-references whose `target_document_id` is a printed-page anchor
    /// (`pg_{N}` where N is an arabic page number) to the document that begins on that page —
    /// or, when none does, the document printed on it — according to the `page_ranges` table.
    ///
    /// FRUS TEI marks each printed page with `<pb n="427" xml:id="pg_427"/>` and points a
    /// reference at a page with `<ref target="#pg_427">`. The `#` is stripped at parse
    /// time (`collectDocumentRefs`), so the raw fragment `pg_427` is stored as
    /// `target_document_id`. This resolver rewrites those fragments to the containing
    /// document ID after indexing.
    ///
    /// ## Target format
    /// The real corpus uses the underscored, arabic form `pg_{digits}` (≈2M references).
    /// Roman / front-matter anchors (`pg_III`, `pg_XIX`, `pg_iii`, `pg_fm12`) point at
    /// front matter that has no `<div type="document">`, so they cannot be resolved and
    /// are deliberately left as unresolved `pg_*` fragments. Historic no-underscore forms
    /// (`p42` / `pg42`) appear essentially nowhere in the corpus and are no longer matched.
    ///
    /// ## Algorithm
    /// Uses the shared ``PageSpanResolver/documents(onPage:in:)`` — the *same* rule the reader's
    /// page links and Citation Lookup read (`PageRangeStore`) — and, of the documents it returns,
    /// stores the one ``PageSpanResolver/citedDocument(among:facts:citing:)`` picks (#1509): the one
    /// the reference's footnote names by its number or its day (`citing`, by the `rowid`
    /// `auxInsertCrossReferences` gave the row), else the first in source order, the one at the top
    /// of the page. The reader's page link calls the same function with the same footnote's
    /// `PageCitationHint`, so it opens the document this stores.
    ///
    /// **Why the document that begins on the page (#1503).** Until #1503 a page went to the
    /// document owning the last break at or before it, which for a page a document begins on
    /// part-way down is the document before it, and for a page whose break sits between documents
    /// is none. Measured over the 55,007 same-volume arabic `pg_N` references inside documents in
    /// the 533 printed volumes at corpus `550a8c5c5`, with a SAX replica of the parser over the
    /// rows the index holds — promoted prose sections' own breaks included, their starts not
    /// (#1503 review round 1): 8,206 edges stay, 29,760 move to another document and 16,897 that
    /// were left as phantom `pg_N` targets now resolve; 144 resolve under neither rule, and none
    /// that resolved stops resolving. 35 are stored against a promoted section: a page among its
    /// own breaks that no document begins on. Where the two rules pick different documents and
    /// the note beside the reference names the date of only one of them, it names the new rule's
    /// 6,061 times and the old rule's 455: editors cite a document by the page it begins on —
    /// `frus1888p1` d273's "see Document No. 131, ante, p. 178" is d131, which begins on 178, where
    /// the old rule stored d130 (`tools/page-citations/xrefs_f.py` reproduces each figure). The
    /// first-of-several choice was weaker: of the 12,749 references to a page several documents
    /// begin on, the note names the date of the first 2,502 times and of only a later one 1,825
    /// times (none of theirs, 8,422), so roughly two in five of the edges it could be checked on
    /// pointed at a neighbour of the document meant. Since v63 the footnote decides whenever the
    /// page names several documents (#1509): 2,216 of those 12,749 edges move, and 2 more on pages
    /// no document begins on and several are printed on — 2,210 of the 2,218 by the day the note
    /// names (the abbreviated months — "Oct. 9" — among them) and 8 by a document number
    /// (`frus1888p1` d230's "printed as Doc. No. 497 post, page 683" is d497, where the first was
    /// d496); `tools/page-citations/v63.py` reproduces each figure.
    ///
    /// Called in `storeIndexData` after `auxInsertCrossReferences`, `auxInsertPageRanges` and
    /// `auxInsertDocumentDates` are complete for the volume, so all page data and each document's
    /// day are available.
    /// Same-volume resolution only: a page of this volume, whether its anchor is bare (`#pg_427`)
    /// or written with the volume's own prefix (`frus1950v06#pg_427` inside `frus1950v06`, 46 rows
    /// in a full index at version 70, which until 71 kept `pg_N` for want of this clause). A page
    /// of another volume is `resolveCrossVolumePageReferences`'s (A18b).
    private func resolvePageBasedCrossReferences(volumeId: String,
                                                 citing: [Int64: PageCitationHint] = [:]) throws {
        // Find cross-reference rows for this volume whose target is an arabic page anchor.
        // GLOB 'pg_[0-9]*' matches "pg_" followed by a digit (e.g. "pg_427"); roman
        // fragments like "pg_III" do not match and stay unresolved.
        //
        // The volume condition enforces the same-volume-only contract documented above. Without
        // it (index v21 and earlier), CROSS-volume page refs matched too and were resolved
        // against the SOURCE volume's pagination — rewriting (frus1907p1, pg_773) into
        // (frus1907p1, <some frus1910 doc id>): a fabricated edge in every graph/analytics query,
        // and a row the #240B broken-ref marking can no longer match. currentDateIndexVersion 22
        // forced the reindex that healed those rows. A target that names this volume by its own
        // prefix is this volume's page (A18b, version 71).
        let findSQL = """
            SELECT rowid, target_document_id
            FROM cross_references
            WHERE source_volume_id = ?
              AND (target_volume_id IS NULL OR target_volume_id = source_volume_id)
              AND target_document_id GLOB 'pg_[0-9]*'
            """
        let findStmt = try auxPrepare(findSQL)
        defer { sqlite3_finalize(findStmt) }
        sqlite3_bind_text(findStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)

        var toResolve: [(rowid: Int64, pageId: String, pageNum: Int)] = []
        while sqlite3_step(findStmt) == SQLITE_ROW {
            let rowid = sqlite3_column_int64(findStmt, 0)
            guard let pageId = auxColumnString(findStmt, 1) else { continue }
            // Strip the "pg_" prefix to extract the arabic page number.
            guard let pageNum = Int(pageId.dropFirst(3)), pageNum > 0 else { continue }
            toResolve.append((rowid: rowid, pageId: pageId, pageNum: pageNum))
        }
        guard !toResolve.isEmpty else { return }

        #if DEBUG
        print("[IndexingPipeline] resolvePageBasedCrossReferences: found \(toResolve.count) candidates in \(volumeId)")
        #endif

        // Every arabic page row of this volume, in the order the index stored them — source
        // order, each document's start row first. The same query the reader's store runs
        // (`PageSpanResolver.arabicPageRowsSQL`), so both feed the shared resolver identical inputs.
        var rows: [(documentId: String, isStart: Bool, pageInt: Int)] = []
        let rowsStmt = try auxPrepare(PageSpanResolver.arabicPageRowsSQL)
        defer { sqlite3_finalize(rowsStmt) }
        sqlite3_bind_text(rowsStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        while sqlite3_step(rowsStmt) == SQLITE_ROW {
            guard let docId = auxColumnString(rowsStmt, 0) else { continue }
            rows.append((documentId: docId, isStart: sqlite3_column_int(rowsStmt, 1) != 0,
                         pageInt: Int(sqlite3_column_int64(rowsStmt, 2))))
        }
        let documents = PageSpanResolver.documentPages(fromRows: rows)
        guard !documents.isEmpty else { return }

        // #1509: each document's printed number and day, which decide among several documents on
        // a page — the query and the facts the reader's page link reads too.
        var facts: [String: CitedDocumentFacts] = [:]
        let factsStmt = try auxPrepare(PageSpanResolver.citedDocumentFactsSQL)
        defer { sqlite3_finalize(factsStmt) }
        sqlite3_bind_text(factsStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        while sqlite3_step(factsStmt) == SQLITE_ROW {
            guard let docId = auxColumnString(factsStmt, 0) else { continue }
            facts[docId] = CitedDocumentFacts(printedNumber: auxColumnString(factsStmt, 1),
                                              dateISO: auxColumnString(factsStmt, 2),
                                              precision: auxColumnString(factsStmt, 3))
        }

        // Decision 190: the page it cited and how the document was chosen go with the document.
        let updateSQL = """
            UPDATE cross_references SET target_document_id = ?, cited_page_id = ?, page_resolution = ?
            WHERE rowid = ?
            """
        let updateStmt = try auxPrepare(updateSQL)
        defer { sqlite3_finalize(updateStmt) }

        var resolvedCount = 0
        // One lookup per distinct page: a volume's references cite the same pages again and again.
        // Which of the page's documents a reference means is its own (#1509).
        var claims: [Int: PageSpanResolver.PageClaimants?] = [:]
        for (rowid, pageId, pageNum) in toResolve {
            let claimants: PageSpanResolver.PageClaimants?
            if let known = claims[pageNum] {
                claimants = known
            } else {
                claimants = PageSpanResolver.documents(onPage: pageNum, in: documents)
                claims[pageNum] = claimants
            }
            guard let claimants else { continue }
            let (docId, resolution) = PageSpanResolver.citedDocumentResolution(
                among: claimants, facts: facts, citing: citing[rowid])

            sqlite3_reset(updateStmt)
            sqlite3_bind_text(updateStmt, 1, docId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(updateStmt, 2, pageId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(updateStmt, 3, resolution.rawValue, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_int64(updateStmt, 4, rowid)
            sqlite3_step(updateStmt)
            resolvedCount += 1
        }

        #if DEBUG
        if resolvedCount > 0 {
            print("[IndexingPipeline] resolvePageBasedCrossReferences: resolved \(resolvedCount)/\(toResolve.count) page refs in \(volumeId)")
        }
        #endif
    }

    /// Resolves this volume's references to a printed page of ANOTHER volume to the document on
    /// that page, under rule C and from the bundled page map (A18b, index version 71, plan of record
    /// decision 80): ``PageSpanResolver/citedDocument(inVolume:page:form:citing:map:)``, the one
    /// function `ResolvedEdgeIndexGenerator` calls to write the bundled citing pairs, over the
    /// form the parse classified (`CrossReferenceRow.pageForm`) and the hint its footnote gave
    /// (`citing`), both keyed by the `rowid` `auxInsertCrossReferences` gave the row.
    ///
    /// A reference the rule leaves — "ff.", a range across documents, a page naming nothing, a
    /// volume outside the map — keeps `pg_N` with its `target_volume_id`, which the volume-level
    /// surfaces count as before. A row the broken-reference pass marked is left raw, as
    /// `settleCrossReferenceTargets` leaves its rows, so the library-wide re-marking still finds
    /// it. With no map (a host that passed none) nothing is resolved.
    ///
    /// Runs once, against this volume only, and reaches every page it cites, downloaded or not:
    /// the map is the generator's reading of a full index of the catalogue, so the result does not
    /// depend on which volumes the device holds or the order they were indexed in, and a device
    /// resolves from the map alone even where it holds the target (plan of record §0, A18b).
    /// Measured on a full index at version 71 against one at 70, 29,391 of 48,577 such rows resolve
    /// and 19,186 stay (10,633 "ff.", 8,326 ends of ranges across documents, 227 single pages
    /// naming nothing).
    private func resolveCrossVolumePageReferences(volumeId: String,
                                                  forms: [Int64: PageReferenceForm],
                                                  citing: [Int64: PageCitationHint]) throws {
        guard !forms.isEmpty, let map = resources.citedPages() else { return }
        let findSQL = """
            SELECT rowid, target_volume_id, target_document_id
            FROM cross_references
            WHERE source_volume_id = ?
              AND target_volume_id IS NOT NULL
              AND target_volume_id <> source_volume_id
              AND target_document_id GLOB 'pg_[0-9]*'
              AND is_broken = 0
            """
        let findStmt = try auxPrepare(findSQL)
        defer { sqlite3_finalize(findStmt) }
        sqlite3_bind_text(findStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)

        var toResolve: [(rowid: Int64, targetVolumeId: String, pageId: String, pageNum: Int)] = []
        while sqlite3_step(findStmt) == SQLITE_ROW {
            let rowid = sqlite3_column_int64(findStmt, 0)
            guard let targetVolumeId = auxColumnString(findStmt, 1),
                  let pageId = auxColumnString(findStmt, 2),
                  let pageNum = Int(pageId.dropFirst(3)), pageNum > 0 else { continue }
            toResolve.append((rowid: rowid, targetVolumeId: targetVolumeId, pageId: pageId, pageNum: pageNum))
        }
        guard !toResolve.isEmpty else { return }

        // Decision 190: the page it cited and how the document was chosen go with the document.
        let updateSQL = """
            UPDATE cross_references SET target_document_id = ?, cited_page_id = ?, page_resolution = ?
            WHERE rowid = ?
            """
        let updateStmt = try auxPrepare(updateSQL)
        defer { sqlite3_finalize(updateStmt) }

        var resolvedCount = 0
        for (rowid, targetVolumeId, pageId, pageNum) in toResolve {
            // A row with no form was collected by a walk that classified none; it stays a page.
            guard let form = forms[rowid],
                  let (docId, resolution) = PageSpanResolver.citedDocumentResolution(
                      inVolume: targetVolumeId, page: pageNum, form: form, citing: citing[rowid], map: map)
            else { continue }
            sqlite3_reset(updateStmt)
            sqlite3_bind_text(updateStmt, 1, docId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(updateStmt, 2, pageId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(updateStmt, 3, resolution.rawValue, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_int64(updateStmt, 4, rowid)
            try auxStep(updateStmt)
            resolvedCount += 1
        }

        #if DEBUG
        print("[IndexingPipeline] resolveCrossVolumePageReferences: resolved \(resolvedCount)/\(toResolve.count) page refs into other volumes from \(volumeId)")
        #endif
    }

    // MARK: - Broken cross-reference marking (#240B)

    /// Reconstructs the stored `(target_volume_id, target_document_id)` columns from a verbatim
    /// `<ref target>` value the way the indexer did (`collectDocumentRefs` splits the anchor;
    /// the volume prefix is the substring before the first `#`), so a broken-refs record can be
    /// matched back to its cross_references rows. Internal for direct test coverage.
    static func targetColumns(forRawTarget raw: String) -> (volumeId: String?, documentId: String) {
        let documentId = raw.hasPrefix("#")
            ? String(raw.dropFirst())
            : (raw.components(separatedBy: "#").last ?? raw)
        let volumeId: String?
        if raw.hasPrefix("#") || raw.hasPrefix("http") {
            volumeId = nil
        } else if let hash = raw.firstIndex(of: "#") {
            let prefix = String(raw[raw.startIndex..<hash])
            volumeId = prefix.isEmpty ? nil : prefix
        } else {
            volumeId = nil
        }
        return (volumeId, documentId)
    }

    /// Marks `cross_references.is_broken = 1` for a single volume's dead cross-references, matching
    /// the bundled broken-refs index (issue #240B).
    ///
    /// Volume-scoped: brokenness is a pure function of `(sourceVolume, rawTarget)` — a target that
    /// resolves nowhere in the target volume is broken in *every* source document — so this ignores
    /// `source_document_id`, which is both simpler and (unlike the bundle's `sd` key) able to reach
    /// the front/back-matter refs the reading view can't otherwise mark.
    ///
    /// MUST run before `resolvePageBasedCrossReferences` rewrites `target_document_id` for resolvable
    /// page refs — broken refs are precisely the page refs that pass never rewrites, so they keep
    /// their raw `pg_N` anchor here.
    private func markBrokenCrossReferences(volumeId: String) throws {
        guard let index = resources.brokenRefs() else { return }
        let targets = index.degradableTargets.filter { $0.sourceVolume == volumeId }
            .map { (sourceVolume: $0.sourceVolume, rawTarget: $0.rawTarget) }
        try markBrokenCrossReferences(volumeId: volumeId, brokenTargets: targets)
    }

    /// The store-independent core of the per-volume marking (internal so tests can inject
    /// synthetic targets without a bundled index).
    ///
    /// - Parameters:
    ///   - volumeId: The source volume whose rows are marked.
    ///   - brokenTargets: `(sourceVolume, rawTarget)` pairs; entries for other volumes are ignored.
    func markBrokenCrossReferences(volumeId: String,
                                   brokenTargets: [(sourceVolume: String, rawTarget: String)]) throws {
        let targets = brokenTargets.filter { $0.sourceVolume == volumeId }
        guard !targets.isEmpty else { return }

        let sameVolSQL = "UPDATE cross_references SET is_broken = 1 " +
            "WHERE source_volume_id = ? AND target_volume_id IS NULL AND target_document_id = ?"
        let crossVolSQL = "UPDATE cross_references SET is_broken = 1 " +
            "WHERE source_volume_id = ? AND target_volume_id = ? AND target_document_id = ?"
        let sameStmt = try auxPrepare(sameVolSQL)
        defer { sqlite3_finalize(sameStmt) }
        let crossStmt = try auxPrepare(crossVolSQL)
        defer { sqlite3_finalize(crossStmt) }

        var marked = 0
        for target in targets {
            let cols = Self.targetColumns(forRawTarget: target.rawTarget)
            guard !cols.documentId.isEmpty else { continue }
            if let tvol = cols.volumeId {
                sqlite3_reset(crossStmt)
                sqlite3_bind_text(crossStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(crossStmt, 2, tvol, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(crossStmt, 3, cols.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_step(crossStmt)
            } else {
                sqlite3_reset(sameStmt)
                sqlite3_bind_text(sameStmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(sameStmt, 2, cols.documentId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_step(sameStmt)
            }
            marked += Int(sqlite3_changes(auxDb))
        }

        #if DEBUG
        if marked > 0 {
            print("[IndexingPipeline] markBrokenCrossReferences: flagged \(marked) rows in \(volumeId)")
        }
        #endif
    }

    /// One-shot, idempotent retroactive backfill of `cross_references.is_broken` for a corpus indexed
    /// before this feature shipped (or before the bundled index was last refreshed). Gated on the
    /// applied `generated` stamp so it re-runs when the index changes and is a no-op otherwise;
    /// resets every flag first so a *shrinking* index (a ref the editors have since fixed) un-marks.
    ///
    /// Volumes indexed after the marker is current are covered by the per-volume `markBrokenCrossReferences`
    /// on their next (re)index; this covers everything already on disk.
    /// Populates `document_subjects` for every indexed volume that does not already have it
    /// (#308 subject results facet). Idempotent, incremental, and safe to call on every launch.
    ///
    /// ## Why this is not a one-shot migration
    /// Volumes arrive by download indefinitely, so "backfill once" would leave every volume added
    /// after the first run absent from the facet — present in the results, missing from the
    /// breakdown, which reads as a wrong count rather than as missing data. The per-volume marker
    /// table makes the pass incremental: it does the work for volumes that need it and nothing for
    /// the rest.
    ///
    /// ## The digest gate
    /// Bucket ids are positions in ``SubjectBucketVocabulary``. If the artifact is regenerated with
    /// a new subcategory, every stored id shifts by one from that point on and the facet mislabels
    /// silently. So a digest mismatch triggers a **full rebuild**, not a merge.
    /// The done-marker stamp for the subject tables — ONE definition, because both the launch
    /// backfill and the per-volume refresh write it and a test asserts against it.
    ///
    /// Three parts, each load-bearing:
    /// - `v2:` — THE MIGRATION. `document_subject_refs` is new and empty, but the done-markers it
    ///   shares with `document_subjects` already say every volume is populated, so without a
    ///   version change the backfill would skip all of them and the subject table would stay empty
    ///   forever, on every device that has ever launched the app. Bumping it makes the existing
    ///   markers stale, which the digest gate already knows how to handle: wipe both tables and
    ///   repopulate. Costs one rebuild per device, needs no reindex, and is deliberately not
    ///   `currentDateIndexVersion` — these tables derive from a bundled artifact, not from parsing.
    /// - the vocabulary digest — bucket ids are positions, so a re-ordered vocabulary invalidates
    ///   every stored id.
    /// - the artifact's generation date — a re-drop that adds no subcategory keeps the same 106
    ///   buckets in the same order while every document's tags may have changed.
    static func documentSubjectsStamp(for index: DocumentSubjectIndex) -> String {
        "v2:\(index.bucketVocabulary.digest)@\(index.generated)"
    }

    public func applyDocumentSubjectsIfNeeded() throws {
        guard let index = resources.documentSubjects() else { return }
        // Rows are produced PER VOLUME, on demand. Materialising every volume's rows up front
        // costs 744,054 tuples on a launch where nothing needs populating — which is every launch
        // after the first.
        // The stamp pairs the vocabulary's ORDER with the artifact's own generation date. The
        // order alone is not enough: a re-dropped artifact that adds no subcategory keeps the same
        // 106 buckets in the same order while every document's tags may have changed, and a
        // digest that did not move would leave the table describing the previous drop forever.
        // THE `v2:` PREFIX IS THE MIGRATION. `document_subject_refs` is new and empty, but the
        // done-markers it shares with `document_subjects` already say every volume is populated —
        // so without a stamp change the backfill would skip all of them and the subject table would
        // stay empty forever, on every device that has ever launched the app. Bumping the version
        // makes the existing markers stale, which the digest gate below already knows how to
        // handle: it wipes both tables and repopulates. Costs one rebuild per device (measured 0.8 s
        // for the bucket table alone), needs no reindex, and is not `currentDateIndexVersion` —
        // these tables are derived from a bundled artifact, not from parsing TEI.
        let stamp = Self.documentSubjectsStamp(for: index)
        let populated = try applyDocumentSubjects(
            rows: { index.subjectRows(forVolume: $0) }, digest: stamp,
            volumeIds: try allIndexedVolumeIds())
        #if DEBUG
        if populated > 0 {
            print("[IndexingPipeline] applyDocumentSubjectsIfNeeded: populated \(populated) volumes "
                  + "at stamp \(stamp)")
        }
        #endif
    }

    /// Brings ONE volume's `document_subjects` rows up to date, immediately after it is stored
    /// (#308).
    ///
    /// ## Why the launch backfill is not enough
    /// Without this the table is only ever written at app launch, so a volume downloaded during a
    /// session is searchable but absent from the Subjects breakdown — the section under-counts it
    /// and a subject row narrows to a set that excludes it. Both are silent: the numbers look
    /// entirely plausible, they are just describing a smaller library than the one being searched.
    ///
    /// The done-marker is cleared first, because the shared populator deliberately skips anything
    /// already marked and a RE-indexed volume may carry different document ids.
    func refreshDocumentSubjects(forVolume volumeId: String) throws {
        guard let index = resources.documentSubjects() else { return }
        let clear = try auxPrepare("DELETE FROM document_subject_volumes WHERE volume_id = ?")
        defer { sqlite3_finalize(clear) }
        sqlite3_bind_text(clear, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        try auxStep(clear)
        try applyDocumentSubjects(
            rows: { index.subjectRows(forVolume: $0) },
            digest: Self.documentSubjectsStamp(for: index),
            volumeIds: [volumeId])
    }

    /// The store-independent core (internal so tests can drive it over synthetic rows).
    ///
    /// - Parameters:
    ///   - rows: called once per volume that needs populating, for the
    ///     `(documentId, buckets, subjects)` rows the artifact asserts. A closure rather than a
    ///     prepared dictionary so a launch with nothing to do does no work at all. ONE closure for
    ///     both grains, so the two tables cannot describe different sets of documents (#1022).
    ///   - digest: the stamp — vocabulary fingerprint, artifact date, and a schema version.
    ///   - volumeIds: the volumes actually present in `document_cache`.
    /// - Returns: how many volumes were populated this call.
    @discardableResult
    func applyDocumentSubjects(
        rows: (String) -> [(documentId: String, buckets: [Int], subjects: [Int])],
        digest: String, volumeIds: Set<String>) throws -> Int {
        // A digest change invalidates every stored id, so rebuild rather than merge.
        var staleDigest = false
        let probe = try auxPrepare("SELECT digest FROM document_subject_volumes LIMIT 1")
        if sqlite3_step(probe) == SQLITE_ROW, let raw = sqlite3_column_text(probe, 0) {
            staleDigest = String(cString: raw) != digest
        }
        sqlite3_finalize(probe)
        if staleDigest {
            // BOTH tables, or the surviving one describes a vocabulary the markers no longer match.
            try auxExec("DELETE FROM document_subjects")
            try auxExec("DELETE FROM document_subject_refs")
            try auxExec("DELETE FROM document_subject_volumes")
        }

        var done = Set<String>()
        let marked = try auxPrepare("SELECT volume_id FROM document_subject_volumes")
        while sqlite3_step(marked) == SQLITE_ROW {
            if let raw = sqlite3_column_text(marked, 0) { done.insert(String(cString: raw)) }
        }
        sqlite3_finalize(marked)

        // Only volumes that are actually indexed: the artifact covers all 552, and inserting rows
        // for a volume the reader has never downloaded would put documents in the facet that no
        // search can return.
        let wanted = volumeIds.subtracting(done).sorted()
        guard !wanted.isEmpty else { return 0 }

        let insert = try auxPrepare("""
            INSERT OR IGNORE INTO document_subjects (volume_id, document_id, bucket) VALUES (?, ?, ?)
            """)
        defer { sqlite3_finalize(insert) }
        let insertRef = try auxPrepare("""
            INSERT OR IGNORE INTO document_subject_refs (volume_id, document_id, subject)
            VALUES (?, ?, ?)
            """)
        defer { sqlite3_finalize(insertRef) }
        let mark = try auxPrepare("""
            INSERT OR REPLACE INTO document_subject_volumes (volume_id, digest) VALUES (?, ?)
            """)
        defer { sqlite3_finalize(mark) }
        let purge = try auxPrepare("DELETE FROM document_subjects WHERE volume_id = ?")
        defer { sqlite3_finalize(purge) }
        let purgeRef = try auxPrepare("DELETE FROM document_subject_refs WHERE volume_id = ?")
        defer { sqlite3_finalize(purgeRef) }

        try inTransaction {
            for volumeId in wanted {
                // Purge first: a volume re-indexed after a partial run would otherwise keep rows
                // for documents the new index no longer has.
                sqlite3_reset(purge)
                sqlite3_bind_text(purge, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                try auxStep(purge)
                sqlite3_reset(purgeRef)
                sqlite3_bind_text(purgeRef, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                try auxStep(purgeRef)

                for row in rows(volumeId) {
                    for bucket in row.buckets {
                        sqlite3_reset(insert)
                        sqlite3_bind_text(insert, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                        sqlite3_bind_text(insert, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                        sqlite3_bind_int(insert, 3, Int32(bucket))
                        try auxStep(insert)
                    }
                    for subject in row.subjects {
                        sqlite3_reset(insertRef)
                        sqlite3_bind_text(insertRef, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                        sqlite3_bind_text(insertRef, 2, row.documentId, -1, SQLITE_TRANSIENT_IP)
                        sqlite3_bind_int(insertRef, 3, Int32(subject))
                        try auxStep(insertRef)
                    }
                }
                // Marked even when the volume contributed no rows — see the schema comment.
                sqlite3_reset(mark)
                sqlite3_bind_text(mark, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(mark, 2, digest, -1, SQLITE_TRANSIENT_IP)
                try auxStep(mark)
            }
        }
        return wanted.count
    }

    public func applyBrokenRefsIndexIfNeeded() throws {
        guard let index = resources.brokenRefs() else { return }
        let applied = defaults.string(forKey: Self.brokenRefsIndexAppliedKey)
        guard applied != index.generated else { return }

        let targets = index.degradableTargets.map { (sourceVolume: $0.sourceVolume, rawTarget: $0.rawTarget) }
        let marked = try applyBrokenRefsIndex(targets: targets)

        #if DEBUG
        print("[IndexingPipeline] applyBrokenRefsIndexIfNeeded: flagged \(marked) rows for index \(index.generated)")
        #endif

        defaults.set(index.generated, forKey: Self.brokenRefsIndexAppliedKey)
    }

    /// The store/marker-independent core of the backfill (internal so tests can inject synthetic
    /// targets): resets every `is_broken` flag, then re-marks from `targets` in one transaction —
    /// so a *shrinking* index un-marks refs the editors have since fixed.
    ///
    /// - Parameter targets: `(sourceVolume, rawTarget)` pairs to mark corpus-wide.
    /// - Returns: The number of rows flagged.
    @discardableResult
    func applyBrokenRefsIndex(targets: [(sourceVolume: String, rawTarget: String)]) throws -> Int {
        var marked = 0
        try inTransaction {
            try auxExec("UPDATE cross_references SET is_broken = 0")

            let sameVolSQL = "UPDATE cross_references SET is_broken = 1 " +
                "WHERE source_volume_id = ? AND target_volume_id IS NULL AND target_document_id = ?"
            let crossVolSQL = "UPDATE cross_references SET is_broken = 1 " +
                "WHERE source_volume_id = ? AND target_volume_id = ? AND target_document_id = ?"
            let sameStmt = try auxPrepare(sameVolSQL)
            defer { sqlite3_finalize(sameStmt) }
            let crossStmt = try auxPrepare(crossVolSQL)
            defer { sqlite3_finalize(crossStmt) }

            for target in targets {
                let cols = Self.targetColumns(forRawTarget: target.rawTarget)
                guard !cols.documentId.isEmpty else { continue }
                if let tvol = cols.volumeId {
                    sqlite3_reset(crossStmt)
                    sqlite3_bind_text(crossStmt, 1, target.sourceVolume, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(crossStmt, 2, tvol, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(crossStmt, 3, cols.documentId, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_step(crossStmt)
                } else {
                    sqlite3_reset(sameStmt)
                    sqlite3_bind_text(sameStmt, 1, target.sourceVolume, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_bind_text(sameStmt, 2, cols.documentId, -1, SQLITE_TRANSIENT_IP)
                    sqlite3_step(sameStmt)
                }
                marked += Int(sqlite3_changes(auxDb))
            }
        }
        return marked
    }

    /// Clears the per-volume tables whose re-index inserts are plain `INSERT OR REPLACE`.
    ///
    /// These four are keyed on `(volume_id, …)` and are rewritten wholesale by every re-index, so
    /// a row the new parse does not produce has nothing to overwrite it. Every other per-volume
    /// table in ``auxDeleteVolume`` already has its own delete-then-insert in `storeIndexData`
    /// (`cross_references`, `person_mentions`, `page_ranges`, `external_citations`,
    /// `volume_sources`) or is handled per document (`document_cache`, via
    /// ``auxDeleteVanishedCacheRows``) — these were the residue.
    ///
    /// - Parameter volumeId: the volume being re-indexed.
    private func auxDeletePerVolumeRows(forVolumeId volumeId: String) throws {
        for table in ["document_dates", "persons", "terms", "document_sources"] {
            let stmt = try auxPrepare("DELETE FROM \(table) WHERE volume_id = ?")
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            try auxStep(stmt)
        }
    }

    private func auxDeleteVolume(_ volumeId: String) throws {
        for (table, col) in [
            ("cross_references",  "source_volume_id"),
            ("page_ranges",       "volume_id"),
            ("document_dates",    "volume_id"),
            ("document_cache",    "volume_id"),
            ("person_mentions",   "volume_id"),
            ("persons",           "volume_id"),
            ("person_list_sources", "volume_id"),
            ("terms",             "volume_id"),
            ("term_mentions",     "volume_id"),
            ("division_start_pages", "volume_id"),
            ("page_break_holders", "volume_id"),
            ("document_sources",  "volume_id"),
            ("external_citations", "volume_id"),
            ("volume_sources",    "volume_id"),
            ("volume_structures", "volume_id"),
            // #308. BOTH tables, and the marker is the one that matters: drop the rows and keep
            // the marker and the volume is permanently absent from the Subjects facet, because the
            // backfill would see it as already done. Re-adding the volume would not repair it.
            ("document_subjects", "volume_id"),
            ("document_subject_refs", "volume_id"),
            ("document_subject_volumes", "volume_id"),
        ] {
            let stmt = try auxPrepare("DELETE FROM \(table) WHERE \(col) = ?")
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            try auxStep(stmt)
        }
    }

    /// Returns the indexed body text for a single document, or `nil` if not yet indexed.
    public func fetchDocumentBodyText(volumeId: String, documentId: String) throws -> String? {
        try fetchCache(volumeId: volumeId, documentId: documentId)?.bodyText
    }

    // MARK: - Word Cloud Support

    /// Returns the body text of every document whose key is in `keys`, in
    /// arbitrary order. Missing or unindexed keys are silently skipped.
    ///
    /// Used by the word-cloud pipeline to gather the text of a bounded scope
    /// (volume, subseries, collection, user tag, saved search). Keys are queried
    /// in chunks via a `WITH wanted(v, d) AS (VALUES …)` CTE joined against the
    /// `document_cache` composite primary key, so SQLite performs index
    /// point-lookups rather than a full scan. Each chunk of 400 pairs binds 800
    /// parameters (within the 999-parameter limit).
    ///
    /// - Parameter keys: The document keys to fetch text for.
    /// - Returns: The non-empty body texts of the matched documents.
    public func documentBodyTexts(forKeys keys: [WordCloudDocumentKey]) throws -> [String] {
        guard !keys.isEmpty else { return [] }
        var result: [String] = []
        result.reserveCapacity(keys.count)
        let chunkSize = 400
        var index = 0
        while index < keys.count {
            let chunk = Array(keys[index..<min(index + chunkSize, keys.count)])
            index += chunkSize
            let values = Array(repeating: "(?,?)", count: chunk.count).joined(separator: ",")
            let sql = """
                WITH wanted(v, d) AS (VALUES \(values))
                SELECT dc.body_text
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var bind: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, bind, key.volumeId, -1, SQLITE_TRANSIENT_IP); bind += 1
                sqlite3_bind_text(stmt, bind, key.documentId, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let text = auxColumnString(stmt, 0), !text.isEmpty { result.append(text) }
            }
        }
        return result
    }

    /// Which of `keys` the index numbers and doesn't mark as front matter: the pages a volume the series' list doesn't
    /// name, such as one the Office publishes after this build, counts as its documents for the word cloud's
    /// Distinctive (row L137, #2239, the owner's answer 655).
    ///
    /// Measured 2026-12-17 on a full index (553 volumes, 321,749 pages): the rule picks 314,646 pages, every one of
    /// the 314,616 documents the bundled list names and 30 chapters the index numbers by their chapter, 21 of them in
    /// Paris Peace Conference vol. XIII. It leaves out the 1,103 pages of front matter and 6,000 unnumbered chapters.
    ///
    /// Queried in chunks of 400 keys, as ``documentBodyTexts(forKeys:)`` is. A key with no `document_cache` row
    /// doesn't come back.
    ///
    /// - Parameter keys: The pages to read.
    /// - Returns: Those the index numbers and doesn't mark as front matter.
    /// - Throws: What preparing the statement throws.
    public func numberedPageKeys(among keys: [WordCloudDocumentKey]) throws -> Set<WordCloudDocumentKey> {
        guard !keys.isEmpty else { return [] }
        var result: Set<WordCloudDocumentKey> = []
        let chunkSize = 400
        var index = 0
        while index < keys.count {
            let chunk = Array(keys[index..<min(index + chunkSize, keys.count)])
            index += chunkSize
            let values = Array(repeating: "(?,?)", count: chunk.count).joined(separator: ",")
            let sql = """
                WITH wanted(v, d) AS (VALUES \(values))
                SELECT dc.volume_id, dc.document_id
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                WHERE COALESCE(dc.document_number, '') <> '' AND dc.is_front_matter = 0
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var bind: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, bind, key.volumeId, -1, SQLITE_TRANSIENT_IP); bind += 1
                sqlite3_bind_text(stmt, bind, key.documentId, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let volumeId = auxColumnString(stmt, 0), let documentId = auxColumnString(stmt, 1) {
                    result.insert(WordCloudDocumentKey(volumeId: volumeId, documentId: documentId))
                }
            }
        }
        return result
    }

    /// Body text for the given documents, **keyed** by `"volumeId/documentId"`.
    ///
    /// Display rows for a set of documents, keyed — the fence itself, as a query.
    ///
    /// A key with no `document_cache` row simply does not come back. That is not an error path: it is
    /// how the display fence is enforced for a generator whose candidates come from somewhere other
    /// than SQL. The semantic axis produces candidates from a bundled vector block that covers the
    /// whole corpus including volumes this device has never downloaded, so filtering through this
    /// query is what keeps it from offering a document the reader cannot open.
    ///
    /// Chunked at 500 keys per statement to stay under SQLite's variable limit; the caller's pool is
    /// bounded well below that today, and the chunking is here so a future wider pool cannot make
    /// this the thing that breaks.
    ///
    /// - Parameter keys: The documents to look up.
    /// - Returns: A record per key that exists in the cache.
    /// - Throws: `IndexingError.sqliteError` on a statement failure.
    public func candidateRecords(
        forKeys keys: [DocumentKey]
    ) async throws -> [DocumentKey: CandidateRecord] {
        guard !keys.isEmpty else { return [:] }
        var results: [DocumentKey: CandidateRecord] = [:]
        for chunk in stride(from: 0, to: keys.count, by: 500).map({
            Array(keys[$0..<min($0 + 500, keys.count)])
        }) {
            let placeholders = Array(repeating: "(?, ?)", count: chunk.count).joined(separator: ", ")
            let sql = """
                SELECT volume_id, document_id, header, dateline, document_number, is_editorial_note
                FROM document_cache
                WHERE (volume_id, document_id) IN (\(placeholders))
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var position: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, position, key.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, position + 1, key.documentId, -1, SQLITE_TRANSIENT_IP)
                position += 2
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                let key = DocumentKey(
                    volumeId: auxColumnString(stmt, 0) ?? "",
                    documentId: auxColumnString(stmt, 1) ?? "")
                results[key] = CandidateRecord(
                    header: auxColumnString(stmt, 2) ?? "",
                    dateline: auxColumnString(stmt, 3),
                    documentNumber: auxColumnString(stmt, 4),
                    isEditorialNote: sqlite3_column_int(stmt, 5) != 0)
            }
        }
        return results
    }

    /// The sibling ``documentBodyTexts(forKeys:)`` returns a bare `[String]`, which is right for the
    /// word cloud — it tokenises the lot and never asks which document a word came from. A
    /// concordance does ask: every line names its source document, so the body has to arrive
    /// attached to its key. The join does not preserve the order of the `VALUES` list and silently
    /// omits documents that are not in the cache, so zipping the array against the input keys would
    /// mis-attribute quotations to the wrong documents — the worst possible failure for a tool whose
    /// output is quoted evidence.
    ///
    /// Chunked like its sibling to stay under SQLite's variable limit.
    ///
    /// Public since FRUS Explorer Light's S18a: the check of a collection's quotations before an export
    /// (`ExcerptVerifier.verify(_:bodyTexts:)`) reads the bodies in the shape this returns.
    public func documentBodyTextsByKey(forKeys keys: [WordCloudDocumentKey]) throws -> [String: String] {
        guard !keys.isEmpty else { return [:] }
        var result: [String: String] = [:]
        let chunkSize = 400
        var index = 0
        while index < keys.count {
            let chunk = Array(keys[index..<min(index + chunkSize, keys.count)])
            index += chunkSize
            let values = Array(repeating: "(?,?)", count: chunk.count).joined(separator: ",")
            let sql = """
                WITH wanted(v, d) AS (VALUES \(values))
                SELECT dc.volume_id, dc.document_id, dc.body_text
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var bind: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, bind, key.volumeId, -1, SQLITE_TRANSIENT_IP); bind += 1
                sqlite3_bind_text(stmt, bind, key.documentId, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let volumeId = auxColumnString(stmt, 0),
                      let documentId = auxColumnString(stmt, 1),
                      let text = auxColumnString(stmt, 2), !text.isEmpty else { continue }
                result["\(volumeId)/\(documentId)"] = text
            }
        }
        return result
    }

    /// Returns a short context snippet per document, keyed by `"volumeId/documentId"` — the
    /// leading text a find-related row shows so a researcher can judge relevance (#362).
    ///
    /// Prefers the on-device summary (`summary_text`) when present, else a leading excerpt of the
    /// body text; both are whitespace-collapsed and truncated at a word boundary to `maxLength`.
    /// A document with neither (or an unindexed one) is simply absent from the result. Keys are
    /// point-looked-up through the composite primary key in 400-pair chunks, so this is bounded to
    /// the (small) set of shown rows — never a scan of the index. A summary read from an attached
    /// store (`userSource`) costs one scan of its `user_search`, every user's rows, for each chunk,
    /// since FTS5 indexes none of that table's unindexed columns: a host's cost grows with its store.
    ///
    /// Public since FRUS Explorer Light's S17f: a host's Project Home calls it as the app's
    /// `ProjectHomeView.loadLeadSnippets()` does, for the line under each lead in Suggested Next. The
    /// summary it prefers is this index's own `summary_text`, which a copy exported without the
    /// reader's writing, or stripped of it by `ResearchDatabaseStrip`, does not hold: over such a copy
    /// every line is the document's opening text, unless the host names where its reader's summaries
    /// are (`userSource`, since S25c's follow-up).
    ///
    /// - Parameters:
    ///   - keys: The document keys to fetch snippets for.
    ///   - maxLength: Maximum snippet length in characters.
    ///   - userSource: Where a document's summary is read: the index's own `summary_text`, as the app
    ///     reads it (the default), or one user's row of `user_search` in a store attached to the
    ///     index (`SearchUserSource.attachedStore(userId:)`), as a host that keeps each reader's
    ///     writing apart from the index it serves reads it. The text a line falls back to is always
    ///     the index's.
    /// - Returns: `"volumeId/documentId" → snippet` for the documents that have text.
    public func documentSnippets(forKeys keys: [(volumeId: String, documentId: String)],
                                 maxLength: Int = 240,
                                 userSource: SearchUserSource = .index) throws -> [String: String] {
        guard !keys.isEmpty else { return [:] }
        var result: [String: String] = [:]
        let chunkSize = 400
        var index = 0
        while index < keys.count {
            let chunk = Array(keys[index..<min(index + chunkSize, keys.count)])
            index += chunkSize
            let statement = Self.documentSnippetsStatement(keyCount: chunk.count, userSource: userSource)
            let stmt = try auxPrepare(statement.sql)
            defer { sqlite3_finalize(stmt) }
            var bind: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, bind, key.volumeId, -1, SQLITE_TRANSIENT_IP); bind += 1
                sqlite3_bind_text(stmt, bind, key.documentId, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            // The user's bind follows the keys', as its text follows theirs.
            for value in statement.binds {
                sqlite3_bind_text(stmt, bind, value, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let volumeId = auxColumnString(stmt, 0),
                      let documentId = auxColumnString(stmt, 1) else { continue }
                let summary = auxColumnString(stmt, 2)
                let body = auxColumnString(stmt, 3)
                let source = (summary?.isEmpty == false ? summary : body) ?? ""
                let snippet = Self.snippet(from: source, maxLength: maxLength)
                if !snippet.isEmpty { result["\(volumeId)/\(documentId)"] = snippet }
            }
        }
        return result
    }

    /// The statement ``documentSnippets(forKeys:maxLength:userSource:)`` reads `keyCount` keys with, and
    /// the binds that follow the keys' (S25c's follow-up).
    ///
    /// From the index, each document's `summary_text` and `body_text`, by the statement the function
    /// has always run. From an attached store, the summary is the user's row of `user_search` for the
    /// document, and the text the index's. Its rows are read once a statement, not once a document:
    /// FTS5 indexes none of the table's unindexed columns, `user_id`, `volume_id` and `document_id`
    /// among them, so finding one document's row scans every user's rows, and the user's rows among
    /// the keys are gathered in that one scan. A store keeps one row of a user's text for each
    /// document (`SearchUserSource.attachedStore(userId:)`); should one hold two, the line reads the
    /// greater of their summaries, so that it is the same at every call.
    private static func documentSnippetsStatement(keyCount: Int,
                                                  userSource: SearchUserSource) -> (sql: String, binds: [String]) {
        let values = Array(repeating: "(?,?)", count: keyCount).joined(separator: ",")
        switch userSource {
        case .index:
            return ("""
                WITH wanted(v, d) AS (VALUES \(values))
                SELECT dc.volume_id, dc.document_id, dc.summary_text, dc.body_text
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                """, [])
        case .attachedStore(let userId):
            return ("""
                WITH wanted(v, d) AS (VALUES \(values)),
                summaries(v, d, s) AS MATERIALIZED (
                    SELECT us.volume_id, us.document_id, max(us.summary_text)
                    FROM \(attachedUserStoreSchema).user_search us
                    WHERE us.user_id = ? AND (us.volume_id, us.document_id) IN (SELECT v, d FROM wanted)
                    GROUP BY us.volume_id, us.document_id)
                SELECT dc.volume_id, dc.document_id, summaries.s, dc.body_text
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                LEFT JOIN summaries ON summaries.v = dc.volume_id AND summaries.d = dc.document_id
                """, [userId])
        }
    }

    /// `EXPLAIN QUERY PLAN` for the statement ``documentSnippets(forKeys:maxLength:userSource:)`` runs
    /// for `keyCount` keys, so a test can hold how often it reads an attached store's rows.
    func documentSnippetsPlanForTesting(keyCount: Int, userSource: SearchUserSource) throws -> String {
        try queryPlanForTesting(Self.documentSnippetsStatement(keyCount: keyCount, userSource: userSource).sql)
    }

    /// Display rows for the Meaning search mode (V-5 hybrid page): the same fields the FTS path's
    /// `IndexedSearchRow` carries, point-looked-up by key, with TWO deliberate differences.
    ///
    /// `bodyText` is a bounded PREFIX (`substr(body_text, 1, 3000)`) rather than the full body:
    /// the FTS path reads whole bodies because its snippet must find a term anywhere in a mean
    /// 7,416-character document, while the semantic snippet is prose-first from the FRONT
    /// (`ProseSnippet` strips the document's own boilerplate and shows what follows), so 3,000
    /// characters — ten times the snippet budget — is already generous. And `score` is 0: the
    /// semantic score arrives from the vector funnel, not from SQL, and a zero here is never read.
    ///
    /// - Parameters:
    ///   - keys: The hits to resolve; a key with no `document_cache` row is absent from the result
    ///     (the caller renders those as beyond-library rows from the manifest).
    ///   - userSource: Where a row's tags are read (S17a): the index's column, as the app reads them,
    ///     or the user's assignments in an attached store.
    /// - Returns: `"volumeId/documentId"` → row.
    func semanticResultRows(
        forKeys keys: [(volumeId: String, documentId: String)],
        userSource: SearchUserSource = .index
    ) throws -> [String: IndexedSearchRow] {
        guard !keys.isEmpty else { return [:] }
        var result: [String: IndexedSearchRow] = [:]
        let chunkSize = 400
        var index = 0
        let rowTags = Self.rowTagsColumn(userSource)
        while index < keys.count {
            let chunk = Array(keys[index..<min(index + chunkSize, keys.count)])
            index += chunkSize
            let values = Array(repeating: "(?,?)", count: chunk.count).joined(separator: ",")
            let sql = """
                WITH wanted(v, d) AS (VALUES \(values))
                SELECT dc.document_id, dc.volume_id, dc.document_number, dc.header,
                       dc.dateline, dc.source_note, substr(dc.body_text, 1, 3000),
                       dc.subject_tag_ids, \(rowTags.sql),
                       dc.is_editorial_note, dc.is_front_matter, dd.date_iso,
                       dd.date_iso_max, dd.date_precision, ds.classification
                FROM document_cache dc
                JOIN wanted ON wanted.v = dc.volume_id AND wanted.d = dc.document_id
                LEFT JOIN document_dates dd
                    ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
                LEFT JOIN document_sources ds
                    ON ds.volume_id = dc.volume_id AND ds.document_id = dc.document_id
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var bind: Int32 = 1
            for key in chunk {
                sqlite3_bind_text(stmt, bind, key.volumeId, -1, SQLITE_TRANSIENT_IP); bind += 1
                sqlite3_bind_text(stmt, bind, key.documentId, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            // The row's tags' binds follow the keys', as its text follows theirs.
            for value in rowTags.binds {
                sqlite3_bind_text(stmt, bind, value, -1, SQLITE_TRANSIENT_IP); bind += 1
            }
            while try auxStep(stmt) {
                let row = IndexedSearchRow(
                    documentId: auxColumnString(stmt, 0) ?? "",
                    volumeId: auxColumnString(stmt, 1) ?? "",
                    documentNumber: auxColumnString(stmt, 2),
                    header: auxColumnString(stmt, 3) ?? "",
                    dateline: auxColumnString(stmt, 4),
                    sourceNote: auxColumnString(stmt, 5),
                    bodyText: auxColumnString(stmt, 6) ?? "",
                    subjectTagIds: auxColumnString(stmt, 7),
                    userTagIds: auxColumnString(stmt, 8),
                    isEditorialNote: sqlite3_column_int(stmt, 9) != 0,
                    isFrontMatter: sqlite3_column_int(stmt, 10) != 0,
                    dateISO: auxColumnString(stmt, 11),
                    score: 0,
                    dateISOMax: auxColumnString(stmt, 12),
                    datePrecision: auxColumnString(stmt, 13),
                    classification: auxColumnString(stmt, 14))
                result["\(row.volumeId)/\(row.documentId)"] = row
            }
        }
        return result
    }

    /// The full key set matching the current FILTERS, with no text match — the Meaning mode's
    /// filter intersection (the assessment's `materializeMatchSet` wiring, as keys instead of a
    /// temp table of rowids).
    ///
    /// UNCAPPED on purpose, the facet materialisation's own precedent: an intersection against a
    /// truncated set silently un-filters everything past the cap. Returns `nil` — filters do not
    /// constrain — when the parameters emit no SQL conditions, mirroring the facet path's refusal
    /// to materialise the whole corpus as a "match".
    ///
    /// - Parameter filters: The SQL filters, from `SearchService.makeFilters`.
    /// - Returns: Matching `"volumeId/documentId"` keys, or `nil` for an unfiltered request.
    func documentKeysMatchingFilters(_ filters: SearchSQLFilters) throws -> Set<String>? {
        let clause = Self.filterConditions(filters)
        let whereClause = clause.whereClause
        let binds = clause.binds
        guard !whereClause.isEmpty else { return nil }
        // The LEFT JOIN must stay whenever dates might be referenced: yearKeys and dateRange
        // filter on `dd.` columns, and `document_dates`' composite primary key means the join
        // cannot fan rows out (the facet materialisation's own documented reasoning).
        let sql = """
            SELECT dc.volume_id, dc.document_id
            FROM document_cache dc
            LEFT JOIN document_dates dd
                ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            \(whereClause)
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, bind) in binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), bind, -1, SQLITE_TRANSIENT_IP)
        }
        var keys: Set<String> = []
        while try auxStep(stmt) {
            guard let volumeId = auxColumnString(stmt, 0),
                  let documentId = auxColumnString(stmt, 1) else { continue }
            keys.insert("\(volumeId)/\(documentId)")
        }
        return keys
    }

    /// Whitespace-collapses `text` and truncates it to `maxLength` at the nearest preceding word
    /// boundary, appending an ellipsis when cut. Returns "" for empty input.
    nonisolated static func snippet(from text: String, maxLength: Int) -> String {
        let collapsed = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard collapsed.count > maxLength else { return collapsed }
        let cut = collapsed.prefix(maxLength)
        let trimmed = cut.lastIndex(of: " ").map { String(cut[..<$0]) } ?? String(cut)
        return trimmed + "…"
    }

    /// The number of documents the index holds: the `document_cache` row count.
    ///
    /// Half of the app's word-cloud disk fingerprint (`WordCloudDiskCache.fingerprint(of:)`): a
    /// persisted corpus or subseries cloud is keyed on it and on the file each volume was indexed
    /// from (`indexedVolumeFiles()`), so it is counted again after the index changes and reused
    /// across launches while it has not. The count alone does not name the index (L117): a volume
    /// removed and another of as many documents indexed, or a corrected volume indexed again with
    /// as many documents, leaves it as it was.
    ///
    /// A re-index that rewrites the stored text from the same files changes neither — v59 re-joined
    /// 313,949 bodies and kept every row — so `WordFrequencyService` also compares the result's own
    /// `indexVersion` stamp with `installedDateIndexVersion` (#1421 review).
    ///
    /// - Returns: The number of cached documents.
    public func documentCacheCount() throws -> Int {
        let stmt = try auxPrepare("SELECT COUNT(*) FROM document_cache")
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_step(stmt) == SQLITE_ROW else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    /// Returns the `(volumeId, documentId)` key of every indexed document.
    ///
    /// Used to enumerate the corpus scope for a corpus-wide word cloud. The
    /// caller chunks the result through `documentBodyTexts(forKeys:)` so document
    /// text is never all held in memory at once.
    ///
    /// - Returns: All indexed document keys.
    public func allDocumentKeys() throws -> [WordCloudDocumentKey] {
        let stmt = try auxPrepare("SELECT volume_id, document_id FROM document_cache")
        defer { sqlite3_finalize(stmt) }
        var keys: [WordCloudDocumentKey] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let v = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                keys.append(WordCloudDocumentKey(volumeId: v, documentId: d))
            }
        }
        return keys
    }

    /// Returns the keys of every document tagged with the given user-tag UUID.
    ///
    /// `document_cache.user_tag_ids` stores space-separated UUID strings; the
    /// space-delimited `LIKE` mirrors the user-tag filter used by search so a tag
    /// resolves to exactly the documents the rest of the app considers tagged.
    ///
    /// From an attached store (S17a), the documents of the index that the user's assignments of the
    /// tag are on, by the condition the search's tag filter tests (`attachedTagKeysCondition`).
    ///
    /// - Parameters:
    ///   - tagId: The user-tag UUID string.
    ///   - userSource: Where the tags are read: the index's column, as the app reads them, or one
    ///     user's assignments in an attached store.
    /// - Returns: The keys of documents carrying that tag.
    func documentKeys(forUserTagId tagId: String,
                      userSource: SearchUserSource = .index) throws -> [WordCloudDocumentKey] {
        let sql: String
        let binds: [String]
        switch userSource {
        case .index:
            sql = """
                SELECT volume_id, document_id FROM document_cache
                WHERE (' ' || COALESCE(user_tag_ids, '') || ' ') LIKE ('% ' || ? || ' %')
                """
            binds = [tagId]
        case .attachedStore(let userId):
            sql = "SELECT dc.volume_id, dc.document_id FROM document_cache dc WHERE \(Self.attachedTagKeysCondition)"
            binds = [userId, tagId]
        }
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (index, value) in binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(index + 1), value, -1, SQLITE_TRANSIENT_IP)
        }
        var keys: [WordCloudDocumentKey] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let v = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                keys.append(WordCloudDocumentKey(volumeId: v, documentId: d))
            }
        }
        return keys
    }

    /// Returns the structured `date_iso` value for each of the given document keys.
    ///
    /// Sources `document_dates.date_iso` — the canonical ISO 8601 date string
    /// (typically `yyyy-MM-dd`, occasionally just `yyyy` for partial-precision
    /// dates). Used by `SearchService` to attach a sortable date to each
    /// `SearchResult` so the macOS search window's date-asc / date-desc sort
    /// orders results chronologically instead of by the free-text dateline.
    ///
    /// Uses a `WITH keys(v, d) AS (VALUES …)` CTE joined against the
    /// `document_dates` composite primary key so SQLite performs index point-lookups
    /// instead of a full table scan. Each chunk of 400 pairs binds 800 parameters
    /// (well within the 999-parameter limit).
    // MARK: - Same-Collection Discovery (Session 152)

    /// Lightweight description of an indexed FRUS document returned by
    /// `relatedDocuments(for:limit:)`.
    public struct RelatedDocument: Sendable {
        /// FRUS volume identifier (e.g. `"frus1964-68v27"`).
        public let volumeId: String
        /// Document identifier within the volume (e.g. `"d42"`).
        public let documentId: String
        /// Document header / title from the indexed cache.
        public let header: String
        /// Dateline (location + date) if available.
        public let dateline: String?
        /// Document number string (e.g. `"42"`) if available.
        public let documentNumber: String?
        /// True when this is an editorial note rather than a primary document.
        public let isEditorialNote: Bool

        /// Corpus-unique `"volumeId/documentId"` key. Use this (never `documentId`
        /// alone) to identify a related document in `ForEach`/dictionaries: neighbor
        /// results span volumes and document ids are only unique within one volume.
        public var compositeKey: String { "\(volumeId)/\(documentId)" }
    }

    /// Returns documents from the same archival collection as `parsed`.
    ///
    /// ## Matching strategy
    ///
    /// | ParsedSourceNote case | Match key | Index used |
    /// |---|---|---|
    /// | `.lotFile` | Canonical compact lot key (`lot_file_norm`) | `idx_doc_src_lot_norm` |
    /// | `.naraCollection` with lot | Same as `.lotFile` | `idx_doc_src_lot_norm` |
    /// | `.naraCollection` non-RG-59 | RG + comma-boundary series prefix | `idx_doc_src_rg` |
    /// | `.centralFiles` with decimal ID | Base number before `/` | `idx_doc_src_era_series` |
    /// | `.centralFiles`, dotless or Subject-Numeric | Location before `/` | `idx_doc_src_era_series` |
    /// | `.presidentialLibrary` | Library keyword + collection prefix | `idx_doc_src_repo` |
    /// | All other cases | Returns empty result | — |
    ///
    /// Only documents from already-indexed volumes appear. The result is ordered
    /// by volume identifier, then by document number (``relatedDocumentOrderSQL``, #1643). Under
    /// `.stratified`, a result that is cut at its limit is instead one document from each volume
    /// in turn, each volume's lowest-numbered first (``stratifyByVolume(_:limit:)``).
    ///
    /// - Parameters:
    ///   - parsed: The parsed source note driving the query.
    ///   - limit: Maximum results to return. Default 30.
    /// - Returns: A tuple of matched documents (≤ `limit`) and the total count of
    ///   all matches in the index (may be larger than the returned slice).
    public func relatedDocuments(
        for parsed: ParsedSourceNote,
        limit: Int = 30,
        documentYear: Int? = nil,
        excludingVolumeId: String? = nil,
        excludingDocumentId: String? = nil,
        scopeVolumeIds: Set<String>? = nil,
        rawCitation: String? = nil,
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        let exclude = (excludingVolumeId, excludingDocumentId)
        // With a volume / subseries scope active, fetch the whole match set (not the
        // display slice) so `applyScope` can count and re-slice the in-scope rows (#217).
        let fetchLimit = scopeVolumeIds == nil ? limit : Self.scopedFetchCeiling
        let raw: (documents: [RelatedDocument], totalCount: Int)
        // The class this note is matched on, where it is matched on one (index version 69). `nil`
        // without the raw note: the class is read from the citation and not from the parse.
        let classMatch = rawCitation.flatMap { CollectionKeying.matchesOnClass(parsed: parsed, note: $0) }
        switch parsed {

        case .lotFile(_, let lotNumber, _):
            raw = try relatedByLotFile(lotNumber, limit: fetchLimit, excluding: exclude, ordering: ordering)

        case .naraCollection(_, _, let lot?, _):
            raw = try relatedByLotFile(lot, limit: fetchLimit, excluding: exclude, ordering: ordering)

        // A citation matched on its central-files CLASS (`CollectionKeying.matchesOnClass`), the
        // first reading for these three parses (index version 69).
        //
        // A no-lot collection worded through the National Archives: the class is the cohort,
        // whatever the parse took for the series. The class lives in the raw citation, not the
        // parse — measured 2026-08-27: 4,409 of 5,892 rows whose series names the central files
        // carry a stored `decimal_class`, and all of them routed to nothing. And the series need
        // not name them: `RG 59, Records of the Department of State, Central Files 1964–66, POL
        // 15-1 IRAQ` parses with the record group's own name as its series, and until version 69
        // its neighbours were every note that words the record group that way.
        //
        // A Subject-Numeric file worded through the Department (`Department of State, Central
        // Files, POL 27 ARAB-ISR`), or parsed as the Central Foreign Policy File: matched on its
        // class as the same file is in the other wording. Until version 69 this wording matched
        // the stored file number, which finds the documents that print the designation the same
        // way and none that cite it through the National Archives: 271 files are cited both ways,
        // by 2,180 documents in this wording and 2,499 in the other (a full index at version 69).
        // One list for one file is #1543's own rule, that the
        // form decides and the wording does not. A file under the primary subject alone has a
        // class now, so a designation the parse stored nothing for (`AID (US) S VIET`, 184 notes)
        // has neighbours at last.
        case .naraCollection(_, _, nil, _) where classMatch != nil,
             .centralFiles where classMatch != nil,
             .cfpfFile where classMatch != nil:
            raw = try relatedByDecimalClass(classMatch ?? "", limit: fetchLimit,
                                            excluding: exclude, ordering: ordering)

        // A no-lot collection with a real series name: same (RG, series). RG 59 was
        // excluded here wholesale until W-17 session 1; the honest boundary is the
        // SERIES NAME, not the record group — "Central Files 1967–69" is a container of
        // most of the era's corpus and the class arm above serves it at meaningful
        // grain, but "RG 59, Conference Files: FRC 83–0068" is as real a series cohort
        // as any RG 84 post file (measured 2026-08-27: 1,002 RG-59 rows carry a
        // non-central-files series and routed to nothing).
        case .naraCollection(let rg, let series?, nil, _)
            where !ParsedSourceNote.seriesNamesCentralFiles(series):
            raw = try relatedByCollection(recordGroup: rg, series: series,
                                          limit: fetchLimit, excluding: exclude,
                                          ordering: ordering)

        // A central-files-NAMED collection row with no class ("RG 59, Central Files 1967–69"
        // and nothing the class grammar reads): the series is not a cohort.
        case .naraCollection(_, _?, nil, _):
            raw = ([], 0)

        case .centralFiles(_, let fileId?) where fileId.contains("."):
            // The dotted decimal form ("862S.01/10-1646").
            raw = try relatedByDecimal(ref: fileId, currentYear: documentYear,
                                       limit: fetchLimit, excluding: exclude,
                                       ordering: ordering)

        // The dotless file numbers the dot requirement excluded: the pre-1910 Numerical
        // File ("File No. 6775/5" — case 6775 → 99 documents) and dotless class
        // citations ("320/10512" — class 320 → 717). Same pre-slash location rule as
        // the dotted arm; the shape gate keeps the measured OCR junk unrouted.
        case .centralFiles(_, let fileId?)
            where ParsedSourceNote.dotlessFileLocation(of: fileId) != nil:
            raw = try relatedByDecimal(ref: fileId, currentYear: documentYear,
                                       limit: fetchLimit, excluding: exclude,
                                       ordering: ordering)

        // A Subject-Numeric designator ("POL 15 HOND", "DEF 18–3 USSR (MO)"). It reached the
        // dotted arm above until #1460 only because the narrative rule kept the sentence's stop
        // ("POL 15 HOND."); with the stop dropped it is dotless and letter-led, and routed
        // nowhere. Same query, location-only — `DecimalFileSegment.segment(for:)` refuses a
        // letter-led ref, as it always did for these. Measured over the corpus export (review
        // round 1, 2026-09-25): 3,145 identifiers route here, at 787 locations, and 2,674 of them
        // find a neighbour. Of the 382 documents that had a neighbour on index v59 and none under
        // #1460's first cut, which lacked this arm, 317 have one again.
        case .centralFiles(_, let fileId?)
            where ParsedSourceNote.subjectNumericFileLocation(of: fileId) != nil:
            raw = try relatedByDecimal(ref: fileId, currentYear: documentYear,
                                       limit: fetchLimit, excluding: exclude,
                                       ordering: ordering)

        // A CFPF citation's film segment ("P820123–1320" → film P820123) — the only
        // cohort key the 1973–79 electronic-era notes carry. Measured 2026-08-27:
        // P-reel segments cluster genuinely (P820123 → 41 documents) while
        // whole-identifier equality almost never repeats (largest: 3).
        case .cfpfFile(let fileId?)
            where ParsedSourceNote.cfpfFilmPrefix(of: fileId) != nil:
            raw = try relatedByCFPFFilm(
                prefix: ParsedSourceNote.cfpfFilmPrefix(of: fileId)!,
                limit: fetchLimit, excluding: exclude, ordering: ordering)

        case .presidentialLibrary(let library, let collection, _):
            // Excludes the anchor uniformly (#217): a presidential-library document
            // previously listed itself among its own neighbors.
            raw = try relatedByPresidentialLibrary(library: library,
                                                   collection: collection,
                                                   limit: fetchLimit, excluding: exclude,
                                                   ordering: ordering)

        // #808: both sides of the CIA gap. A `.ciaCollection` document note now reaches its
        // job-keyed siblings; before this, it fell to the default and the issue's measured
        // position was that BOTH sides were unserved — one feature to build, not an
        // asymmetry to correct.
        case .ciaCollection(let job?, _, _):
            raw = try relatedByJobNumber(job, limit: fetchLimit, excluding: exclude,
                                         ordering: ordering)

        default:
            raw = ([], 0)
        }
        return Self.applyScope(raw, scopeVolumeIds: scopeVolumeIds, limit: limit)
    }

    /// Returns archival neighbors for an already-indexed document, keyed by its
    /// `volumeId`/`documentId` rather than a pre-parsed source note.
    ///
    /// Fetches the document's stored source-note `raw_text` from `document_sources`,
    /// re-parses it with `SourceNoteParser` (lossless — the structured columns drop the
    /// decimal file id and presidential-library collection the matcher needs), and runs
    /// `relatedDocuments(for:)`. Returns an empty result when the document has no stored
    /// source note (unindexed, or a note with no recognized archival key).
    ///
    /// This is the shared entry point for surfaces that have only a document key
    /// (the cross-reference graph, browser document lists), as opposed to the Source
    /// Explorer which already holds a parsed note.
    ///
    /// - Parameters:
    ///   - volumeId: The source document's volume.
    ///   - documentId: The source document's id within the volume.
    ///   - documentYear: The document's year, for decimal-file chronological segmenting
    ///     (`relatedByDecimal`); pass the year parsed from the document's date when known.
    ///   - limit: Maximum neighbors to return. Default 30.
    /// - Returns: Matched neighbor documents (≤ `limit`), the total match count, and the
    ///   human-readable archival `basis` (e.g. "Lot 64 D 199"), or `basis == nil` when the
    ///   note has no recognized archival key.
    public func archivalNeighbors(
        forVolumeId volumeId: String,
        documentId: String,
        documentYear: Int? = nil,
        limit: Int = 30,
        scopeVolumeIds: Set<String>? = nil
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        let full = try archivalNeighborsWithCohort(
            forVolumeId: volumeId, documentId: documentId, documentYear: documentYear,
            limit: limit, scopeVolumeIds: scopeVolumeIds)
        return (full.documents, full.totalCount, full.basis)
    }

    /// As ``archivalNeighbors(forVolumeId:documentId:documentYear:limit:scopeVolumeIds:)``, plus the
    /// **cohort size** — how many documents share this anchor's archival container in the whole
    /// index (#644).
    ///
    /// The similarity axis needs this and nothing else does, which is why it is a second entry
    /// point rather than a wider tuple on the first: seventeen call sites destructure the three-tuple
    /// and none of them wants a fourth element.
    ///
    /// Two properties the number has to have, both easy to get wrong:
    ///  - It is taken **before** `applyScope`. The scoped total is what the finding-aid surfaces
    ///    want, but a cohort that shrank under a volume scope would make the same pair read
    ///    "1 of 12" here and "1 of 7,056" there, which is exactly the confusion the chip exists to
    ///    remove.
    ///  - It **includes the anchor**. Every match path excludes the anchor from its own count, so
    ///    the cohort is `totalCount + 1` — "1 of 1,063" means a container of 1,063, not 1,064.
    public func archivalNeighborsWithCohort(
        forVolumeId volumeId: String,
        documentId: String,
        documentYear: Int? = nil,
        limit: Int = 30,
        scopeVolumeIds: Set<String>? = nil
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?, cohortCount: Int) {
        let sql = "SELECT raw_text FROM document_sources WHERE volume_id = ? AND document_id = ? LIMIT 1"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil) == SQLITE_OK, let s = stmt else {
            return ([], 0, nil, 0)
        }
        defer { sqlite3_finalize(s) }
        sqlite3_bind_text(s, 1, volumeId,   -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(s, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(s) == SQLITE_ROW, let cStr = sqlite3_column_text(s, 0) else {
            return ([], 0, nil, 0)
        }
        let raw = String(cString: cStr)
        guard !raw.isEmpty else { return ([], 0, nil, 0) }
        let parsed = SourceNoteParser().parse(raw)
        let exclude: (String?, String?) = (volumeId, documentId)
        // Fetch the whole match set when scoped so `applyScope` (below) can filter and
        // re-slice; the widening decision keys on the unscoped total, so scope is
        // applied once, last (#217).
        let fetchLimit = scopeVolumeIds == nil ? limit : Self.scopedFetchCeiling
        // THE ANCHORED PATH ASKS FOR A STRATIFIED POOL (#645) — here and, below, on the alias
        // fallback, which is the same anchor reaching the same axis by another route. The pool
        // exists so the scorers can promote a candidate the generator ranked low, and an
        // alphabetical cut makes most of the container unreachable to them. Every caller of
        // `relatedDocuments(for:)` and of the per-container helpers OUTSIDE this function is a
        // finding aid with no anchor, and keeps the default.
        var result = try relatedDocuments(
            for: parsed, limit: fetchLimit, documentYear: documentYear,
            excludingVolumeId: volumeId, excludingDocumentId: documentId,
            rawCitation: raw,
            ordering: .stratified
        )
        // W-17 session 1: a no-lot collection row whose citation gives a central-files CLASS
        // matches on that class, which only the raw note carries — so the basis is read where the
        // raw text lives (`CollectionKeying.archivalNeighborBasis`). The class replaces a
        // parse-level key as well as a missing one (index version 69): a note worded `RG 59,
        // Records of the Department of State, Central Files …` has the record group's name for a
        // series key, and is matched on its class all the same. A class that matched nothing
        // names no basis in that wording, as before; a Department-worded note keeps its parse key.
        var basis = parsed.archivalNeighborKey
        if let classKey = CollectionKeying.matchesOnClass(parsed: parsed, note: raw) {
            if result.totalCount > 0 {
                basis = classKey
            } else if case .naraCollection = parsed {
                basis = nil
            }
        }
        // #217 reconciliation — widen the document path to the same Phase-4 collection-
        // authority alias fallback the volume-source path runs, so the same collection
        // returns the same OTHER documents whichever surface opened it. Fires only when
        // every direct path returned zero; the authority record resolves 100% offline
        // from the bundled index; the anchor stays excluded throughout.
        //
        // Never for a citation to the central files (#1543): see `aliasFallbackServes`.
        if result.totalCount == 0,
           Self.aliasFallbackServes(parsed, note: raw),
           let fallback = resources.collectionAliasFallback(parsed, raw) {
            let keys = Self.directKeys(for: parsed)
            // `.stratified` for the same reason the direct paths above are (#645): this is
            // still the anchored axis. The fallback fires precisely when the direct keys all
            // missed, so it is the ONLY pool these anchors ever see — leaving it alphabetical
            // reproduced the whole defect for them.
            if let viaAuthority = try aliasNeighbors(
                fallback: fallback,
                directLotFile: keys.lotFile, recordGroup: keys.recordGroup,
                series: keys.series, repository: keys.repository,
                limit: fetchLimit, ordering: .stratified, excluding: exclude) {
                result = (viaAuthority.documents, viaAuthority.totalCount)
                basis = viaAuthority.basis
            }
        }
        // Captured BEFORE applyScope, and +1 for the anchor every match path excludes from its
        // own count. See the doc comment: a cohort that changed under a volume scope would make
        // the chip mean something different on two screens showing the same pair.
        let cohortCount = result.totalCount > 0 ? result.totalCount + 1 : 0
        // `.stratified` here for the reason the two fetches above are (#645). This is the cut
        // that actually binds under a scope: the fetch ceiling is 100,000, so the query-side
        // stratification never fires, and a plain `prefix` would hand "This subseries" the
        // alphabetically-first volumes and nothing from the rest.
        let scoped = Self.applyScope(result, scopeVolumeIds: scopeVolumeIds, limit: limit,
                                     ordering: .stratified)
        return (scoped.documents, scoped.totalCount, basis, cohortCount)
    }

    /// Whether the collection authority's alias fallback may fill an anchored document's empty
    /// neighbour list (#1543, landing round 2). It may not for a citation to the State Department's
    /// central files: a decimal file number, or a Subject-Numeric file designation or its block of
    /// years, in any wording.
    ///
    /// The neighbours of such a citation are the documents in the same FILE, and the direct routes
    /// match on it (`relatedByDecimal`, `relatedByDecimalClass`). The authority record the
    /// citation resolves to is the filing system — "Central Files", cited by 157 volumes, or one
    /// of its blocks of years — and the fallback matches a record's names against `series_name`
    /// with no test of the file. So a document alone in its file listed every indexed document
    /// whose note words the central files with a comma after the name
    /// (`National Archives, RG 59, Central Files, 1970–73, POL 23 Oman`, stored series
    /// `Central Files`). On a five-volume index `frus1964-68v01/d359`, the only document in
    /// `POL 13 VIET S`, showed two documents of 1961–62 and four of 1973, and a decimal document
    /// showed the same six under "Same decimal file".
    ///
    /// Measured over the corpus's 264,552 document notes with this rule and the bundled authority:
    /// 17,543 Department-led documents resolve to the "Central Files" record, at least 998 of them
    /// alone in their file (no other document stores the number before the slash), and 71
    /// documents in 23 volumes store a series that record's name matches. Another 11
    /// Department-led documents resolve to a block's record (`Central Files 1967–69`), whose name
    /// matches every National-Archives-led document of the block.
    ///
    /// The test is the anchor's, not the record's. A `.centralFiles` parse is a file-number
    /// citation by construction. `CollectionKeying.centralFilesReading(parsed:note:)` reads the
    /// other wordings: a National-Archives-led RG 59 note, and a note parsed as the Central Foreign
    /// Policy File that gives a Subject-Numeric designation. A note it does not read keeps the
    /// fallback as it was: a lot file, a library collection, a named series, a record-group
    /// series, and a library-led note the parser read as the Central Foreign Policy File from a
    /// remark.
    ///
    /// `nonisolated static` so `AliasFallbackCentralFilesTests` asks the rule the query asks.
    nonisolated static func aliasFallbackServes(_ parsed: ParsedSourceNote, note: String) -> Bool {
        if case .centralFiles = parsed { return false }
        return CollectionKeying.centralFilesReading(parsed: parsed, note: note) == nil
    }

    /// Returns archival neighbors for a **volume-level source entry** (a row in a
    /// volume's front-matter sources list), which has no document key of its own.
    ///
    /// Match paths, most-specific first:
    /// 1. **Lot file** — normalized `lot_file_norm` equality.
    /// 2. **Decimal / subject-numeric class leaf** — `relatedByDecimalClass` against
    ///    the indexed `document_sources.decimal_class` column (canonical class
    ///    location for central-files-shaped citations of any era).
    /// 3. **Presidential library** — when `repository` names a library
    ///    (`isLibraryRepository`), the library keyword plus a collection-name prefix
    ///    against document-side presidential-library rows.
    /// 4. **Record group + series** — normalized comma-boundary series prefix.
    ///
    /// Entries with no key on any path return empty with `basis == nil`.
    ///
    /// ## Alias fallback (Source Explorer Phase 4 — display-time only)
    ///
    /// When **every direct path returns zero matches** and an `aliasFallback` (built
    /// from the bundled collection-authority record the entry resolved to) is
    /// provided, the lookup continues in this documented order:
    ///
    /// 1. The authority's **canonical lot key** (`lotFileNorm`) — the record may be
    ///    lot-keyed even when the entry's own row carries no lot (a heading-level
    ///    series name whose lot lives on a sibling citation).
    /// 2. Each of the authority's **merged name/alias forms**, in order, retried
    ///    through the same series-scoped path the entry would use (presidential
    ///    library → record group + series → bare series name); the first form with
    ///    matches wins and is named in the returned `basis`.
    ///
    /// The fallback never runs when a direct path matched (most-specific-first), and
    /// nothing is persisted — the schema is unchanged.
    ///
    /// - Parameters:
    ///   - lotFile: The entry's lot file (e.g. `"64 D 199"`), if any.
    ///   - recordGroup: The entry's record group (e.g. `"59"`), if any.
    ///   - series: The entry's series / collection name, if any (for a library entry
    ///     this is the collection compared against document `series_name`).
    ///   - repository: The entry's holding repository, if any; only library
    ///     repositories participate in matching (path 3).
    ///   - decimalClass: The entry's decimal / subject-numeric class key, if any.
    ///   - aliasFallback: The bundled authority record's keys and alias forms, tried
    ///     only after every direct path returns zero (see above). Default `nil`.
    ///   - limit: Maximum neighbors to return. Default 30.
    /// - Returns: Matched documents (≤ `limit`), the total match count, and the
    ///   human-readable archival `basis`, or `basis == nil` when nothing matched.
    public func archivalNeighbors(
        forLotFile lotFile: String?,
        recordGroup: String?,
        series: String?,
        repository: String? = nil,
        decimalClass: String? = nil,
        jobNumber: String? = nil,
        aliasFallback: CollectionAliasFallback? = nil,
        limit: Int = 30,
        scopeVolumeIds: Set<String>? = nil
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        // Fetch the whole match set when scoped; the alias-fallback decision keys on the
        // unscoped total (a direct hit anywhere in the index short-circuits it), so the
        // volume / subseries scope is applied once, last (#217).
        let fetchLimit = scopeVolumeIds == nil ? limit : Self.scopedFetchCeiling
        func scoped(_ r: (documents: [RelatedDocument], totalCount: Int, basis: String?))
            -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
            let s = Self.applyScope((r.documents, r.totalCount),
                                    scopeVolumeIds: scopeVolumeIds, limit: limit)
            return (s.documents, s.totalCount, r.basis)
        }
        let direct = try directArchivalNeighbors(
            forLotFile: lotFile, recordGroup: recordGroup, series: series,
            repository: repository, decimalClass: decimalClass, jobNumber: jobNumber,
            limit: fetchLimit)
        if direct.totalCount > 0 { return scoped(direct) }
        guard let aliasFallback else { return scoped(direct) }
        // `.alphabetical`, stated rather than defaulted: this entry point is keyed on a
        // container, not anchored on a document. The list IS the collection, so there is
        // nothing for it to be relevant to and an alphabetical cut is the honest one.
        if let viaAuthority = try aliasNeighbors(
            fallback: aliasFallback, directLotFile: lotFile, recordGroup: recordGroup,
            series: series, repository: repository, limit: fetchLimit,
            ordering: .alphabetical) {
            return scoped(viaAuthority)
        }
        return scoped(direct)
    }

    /// The direct (pre-Phase-4) key paths of `archivalNeighbors(forLotFile:…)`,
    /// most-specific first: lot → class leaf → presidential library → RG + series.
    ///
    /// Path selection is delegated to `neighborCountKey(forLotFile:…)` — the same
    /// derivation the batched three-state counts use — so the per-tap result and the
    /// row's count badge agree on which key family a source entry resolves through
    /// (Source Explorer Phase 5). The queries and `basis` strings are unchanged.
    private func directArchivalNeighbors(
        forLotFile lotFile: String?,
        recordGroup: String?,
        series: String?,
        repository: String?,
        decimalClass: String?,
        jobNumber: String? = nil,
        limit: Int
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        guard let key = Self.neighborCountKey(
            forLotFile: lotFile, recordGroup: recordGroup, series: series,
            repository: repository, decimalClass: decimalClass, jobNumber: jobNumber) else {
            return ([], 0, nil)
        }
        switch key {
        case .jobNumber:
            let job = (jobNumber ?? "").trimmingCharacters(in: .whitespaces)
            let r = try relatedByJobNumber(job, limit: limit)
            // The basis names the job and nothing else: no catalog affordance may ride
            // this path — CIA records are not described in the NARA catalog.
            return (r.documents, r.totalCount,
                    String(localized: "archivalNeighbors.basis.ciaJob",
                           defaultValue: "CIA Job \(job)"))
        case .lotFile:
            // Raw (untrimmed-of-designators) lot for the basis string; key selection
            // guarantees the field is present and non-empty.
            let lot = (lotFile ?? "").trimmingCharacters(in: .whitespaces)
            let r = try relatedByLotFile(lot, limit: limit)
            return (r.documents, r.totalCount,
                    String(localized: "archivalNeighbors.basis.lot",
                           defaultValue: "Lot \(lot)"))
        case .decimalClass:
            let cls = (decimalClass ?? "").trimmingCharacters(in: .whitespaces)
            let r = try relatedByDecimalClass(cls, limit: limit)
            return (r.documents, r.totalCount,
                    String(localized: "archivalNeighbors.basis.decimalClass",
                           defaultValue: "Central files \(cls)"))
        case .presidentialLibrary(let repo, let s):
            let r = try relatedByPresidentialLibrary(library: repo, collection: s, limit: limit)
            return (r.documents, r.totalCount,
                    String(localized: "archivalNeighbors.basis.library",
                           defaultValue: "\(repo): \(s)"))
        case .collection(let rg, let s):
            let r = try relatedByCollection(recordGroup: rg, series: s, limit: limit)
            return (r.documents, r.totalCount,
                    String(localized: "archivalNeighbors.basis.collection",
                           defaultValue: "RG \(rg): \(s)"))
        }
    }

    /// The Phase-4 alias-fallback pass (see `archivalNeighbors(forLotFile:…)` for the
    /// documented order): the authority's lot key first, then each merged name/alias
    /// form through the entry's series-scoped path. Returns `nil` when no fallback
    /// form matched anything.
    ///
    /// ## Why `ordering` has no default (#645)
    /// This is the one helper on the archival path reachable from **both** kinds of caller —
    /// the anchored document-to-document axis and the anchorless key lookup a finding aid
    /// runs — and it takes no parameter that distinguishes them. When `ordering` defaulted,
    /// the anchored caller silently inherited `.alphabetical`, so a document whose direct
    /// keys all missed and which reached its neighbours through the collection authority got
    /// the alphabetical head of the container after all: the exact defect #645 reports,
    /// surviving inside the fix for it. Requiring every caller to state its ordering makes
    /// that class of omission a compile error rather than a silent wrong answer.
    private func aliasNeighbors(
        fallback: CollectionAliasFallback,
        directLotFile: String?,
        recordGroup: String?,
        series: String?,
        repository: String?,
        limit: Int,
        ordering: RelatedPoolOrdering,
        excluding: (String?, String?) = (nil, nil)
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?)? {
        // 1. The authority's canonical lot key (unless the direct path already was it).
        if let lotNorm = fallback.lotFileNorm, !lotNorm.isEmpty {
            let directNorm = directLotFile.map { SourceNoteParser.lotFileNorm($0) }
            if directNorm != lotNorm {
                let r = try relatedByLotFile(lotNorm, limit: limit, excluding: excluding,
                                             ordering: ordering)
                if r.totalCount > 0 {
                    return (r.documents, r.totalCount,
                            String(localized: "archivalNeighbors.basis.lot",
                                   defaultValue: "Lot \(lotNorm)"))
                }
            }
        }
        // 2. Each merged name/alias form through the entry's series-scoped path.
        let directSeries = series?.trimmingCharacters(in: .whitespaces)
        let libraryRepo: String? = repository
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .flatMap { Self.isLibraryRepository($0) ? $0 : nil }
        let bareRG = recordGroup?.trimmingCharacters(in: .whitespaces)
        for form in fallback.names {
            let name = form.trimmingCharacters(in: .whitespaces)
            guard name.count >= 4, name != directSeries else { continue }
            let r: (documents: [RelatedDocument], totalCount: Int)
            if let libraryRepo {
                r = try relatedByPresidentialLibrary(library: libraryRepo,
                                                     collection: name, limit: limit,
                                                     excluding: excluding, ordering: ordering)
            } else if let rg = bareRG, !rg.isEmpty {
                r = try relatedByCollection(recordGroup: rg, series: name, limit: limit,
                                            excluding: excluding, ordering: ordering)
            } else {
                r = try relatedBySeriesName(name, limit: limit, excluding: excluding,
                                            ordering: ordering)
            }
            if r.totalCount > 0 {
                return (r.documents, r.totalCount,
                        String(localized: "archivalNeighbors.basis.alias",
                               defaultValue: "\(name) (collection authority)"))
            }
        }
        return nil
    }

    // MARK: - Batched Neighbor Counts (Source Explorer Phase 5)

    /// The normalized match key a volume-source entry resolves through, used both to
    /// select the direct per-tap path (`directArchivalNeighbors`) and as the dictionary
    /// key of the batched three-state counts (`archivalNeighborCounts(forKeys:)`) —
    /// one derivation, so the badge and the opened sheet agree by construction.
    public enum ArchivalNeighborCountKey: Sendable, Hashable {
        /// Lot-file path: the canonical compact lot key (`SourceNoteParser.lotFileNorm`,
        /// e.g. `"64D199"`); empty when the raw lot normalizes to nothing (count 0).
        case lotFile(norm: String)
        /// Decimal / subject-numeric class-leaf path: the canonical class location
        /// (`SourceNoteParser.decimalClassKey`); empty when canonicalization fails.
        case decimalClass(key: String)
        /// Presidential-library path: trimmed repository + collection name.
        case presidentialLibrary(repository: String, collection: String)
        /// Record group + series path: trimmed RG (either stored form) + series name.
        case collection(recordGroup: String, series: String)
        /// CIA Job path (#808): the canonical job key (`SourceNoteParser.jobNumberNorm`).
        /// No catalog affordance ever attaches to this key — CIA records are not described
        /// in the NARA catalog, and the surface must not imply a lookup exists.
        case jobNumber(norm: String)
    }

    /// Derives the `ArchivalNeighborCountKey` for a volume-source entry's match keys,
    /// or `nil` when no path applies — **the single source of truth for path
    /// selection**, mirrored exactly by `directArchivalNeighbors` (which dispatches on
    /// this key). Most-specific first: lot → class leaf → presidential library →
    /// RG + series.
    ///
    /// Pure and `nonisolated static` so display surfaces can derive a row's key
    /// without an actor hop, and tests can pin the selection order.
    nonisolated public static func neighborCountKey(
        forLotFile lotFile: String?,
        recordGroup: String?,
        series: String?,
        repository: String? = nil,
        decimalClass: String? = nil,
        jobNumber: String? = nil
    ) -> ArchivalNeighborCountKey? {
        func trimmed(_ s: String?) -> String? {
            guard let t = s?.trimmingCharacters(in: .whitespaces), !t.isEmpty else { return nil }
            return t
        }
        // #808: the job path first — a job-keyed entry carries no lot, and nothing else in
        // the derivation can claim it.
        if let job = trimmed(jobNumber) {
            return .jobNumber(norm: SourceNoteParser.jobNumberNorm(job))
        }
        if let lot = trimmed(lotFile) {
            // Accept a "Lot "-prefixed form from any caller (as `relatedByLotFile` does).
            let bare = lot.replacingOccurrences(
                of: "Lot ", with: "", options: [.caseInsensitive, .anchored])
            return .lotFile(norm: SourceNoteParser.lotFileNorm(bare))
        }
        if let cls = trimmed(decimalClass) {
            return .decimalClass(key: SourceNoteParser.decimalClassKey(cls)
                                 ?? Self.fallbackClassKey(cls) ?? "")
        }
        if let repo = trimmed(repository), isLibraryRepository(repo),
           let s = trimmed(series) {
            return .presidentialLibrary(repository: repo, collection: s)
        }
        if let rg = trimmed(recordGroup), let s = trimmed(series) {
            return .collection(recordGroup: rg, series: s)
        }
        return nil
    }

    /// Resolves neighbor **counts** for a whole volume's keyed source entries in a
    /// fixed number of SQL round-trips — the batched query behind the three-state
    /// affordance in `VolumeSourcesView` (no key / keyed-zero / keyed-N), replacing
    /// what would otherwise be one `archivalNeighbors` query per row.
    ///
    /// ## Batching design
    /// Keys are grouped by family and each family resolves in one statement shape:
    /// - **Lot** — all lot norms in a single `WHERE lot_file_norm IN (…) GROUP BY
    ///   lot_file_norm` (index seeks on `idx_doc_src_lot_norm`).
    /// - **Class leaf / presidential library / RG + series** — one `UNION ALL` of
    ///   per-key `SELECT branch, COUNT(*)` subqueries, each branch reusing the *exact*
    ///   `WHERE` clause of its per-tap helper (`classLeafPatterns` /
    ///   `libraryMatchClause` / `rgSeriesClause`), so counts equal the sheet's
    ///   `totalCount` by construction.
    ///
    /// Statements are chunked defensively (≤ 100 branches / ≤ 400 IN values) to stay
    /// far below SQLite's bound-parameter and compound-select limits; a volume's
    /// sources list never approaches the chunk size in practice, so this is one
    /// round-trip per key family.
    ///
    /// ## Alias fallback is deliberately excluded (decision, Phase 5)
    /// The Phase-4 collection-authority alias fallback is **not** folded into the
    /// counts: it fires only after every direct path returns zero and fans out into
    /// up to 13 name-form `LIKE` scans *per record* — not one more indexed lookup,
    /// but an order-of-magnitude cost multiplier applied exactly to the rows that
    /// matched nothing. A row whose badge shows 0 therefore stays tappable, and the
    /// opened sheet may exceed the badge (including 0 → N) when the alias fallback
    /// rescues the query.
    ///
    /// - Parameter keys: The derived keys (`neighborCountKey`) of the volume's keyed
    ///   entries; duplicates collapse.
    /// - Returns: A count for **every** input key (0 when nothing in the user's index
    ///   matches), so callers can distinguish "loaded, zero" from "not yet loaded".
    public func archivalNeighborCounts(
        forKeys keys: [ArchivalNeighborCountKey]
    ) throws -> [ArchivalNeighborCountKey: Int] {
        var counts: [ArchivalNeighborCountKey: Int] = [:]
        for key in keys { counts[key] = 0 }
        guard !counts.isEmpty else { return counts }
        // Snapshot: `counts` is mutated below, and Swift dictionaries must not be
        // written through while a `keys` view is being iterated.
        let uniqueKeys = Array(counts.keys)

        // ── Family 0 (#808): job norms — same grouped IN-seek shape as the lot family. ──
        let jobNorms = uniqueKeys.compactMap { key -> String? in
            guard case .jobNumber(let norm) = key, !norm.isEmpty else { return nil }
            return norm
        }
        if !jobNorms.isEmpty {
            var jobCounts: [String: Int] = [:]
            for chunk in Self.chunked(jobNorms, size: 400) {
                let placeholders = Array(repeating: "?", count: chunk.count).joined(separator: ",")
                let sql = """
                    SELECT job_number_norm, COUNT(*)
                    FROM document_sources
                    WHERE job_number_norm IN (\(placeholders))
                    GROUP BY job_number_norm
                    """
                let stmt = try auxPrepare(sql)
                defer { sqlite3_finalize(stmt) }
                for (i, norm) in chunk.enumerated() {
                    sqlite3_bind_text(stmt, Int32(i + 1), norm, -1, SQLITE_TRANSIENT_IP)
                }
                while sqlite3_step(stmt) == SQLITE_ROW {
                    if let c = sqlite3_column_text(stmt, 0) {
                        jobCounts[String(cString: c)] = Int(sqlite3_column_int(stmt, 1))
                    }
                }
            }
            for key in uniqueKeys {
                if case .jobNumber(let norm) = key { counts[key] = jobCounts[norm] ?? 0 }
            }
        }

        // ── Family 1: lot norms — one grouped IN-seek per ≤400-key chunk. ──
        let lotNorms = uniqueKeys.compactMap { key -> String? in
            guard case .lotFile(let norm) = key, !norm.isEmpty else { return nil }
            return norm
        }
        var lotCounts: [String: Int] = [:]
        for chunk in Self.chunked(lotNorms, size: 400) {
            let placeholders = Array(repeating: "?", count: chunk.count).joined(separator: ",")
            let sql = """
                SELECT lot_file_norm, COUNT(*)
                FROM document_sources
                WHERE lot_file_norm IN (\(placeholders))
                GROUP BY lot_file_norm
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, norm) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 1), norm, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let norm = auxColumnString(stmt, 0) {
                    lotCounts[norm] = Int(sqlite3_column_int64(stmt, 1))
                }
            }
        }
        for key in uniqueKeys {
            if case .lotFile(let norm) = key { counts[key] = lotCounts[norm] ?? 0 }
        }

        // ── Families 2–4: one labeled COUNT branch per key, UNION ALL per chunk. ──
        // Each branch's WHERE is built by the same helper its per-tap query uses.
        var branches: [(key: ArchivalNeighborCountKey, clause: String, params: [String])] = []
        for key in uniqueKeys {
            switch key {
            case .lotFile, .jobNumber:
                continue
            case .decimalClass(let canonical):
                guard let family = Self.classFamilyClause(forCanonicalKey: canonical) else { continue }
                branches.append((key, "(\(family.clause))", family.params))
            case .presidentialLibrary(let repo, let collection):
                guard let m = Self.libraryMatchClause(library: repo, collection: collection) else { continue }
                branches.append((key, m.clause, m.params))
            case .collection(let rg, let series):
                guard let m = Self.rgSeriesClause(recordGroup: rg, series: series) else { continue }
                branches.append((key, m.clause, m.params))
            }
        }
        for chunk in Self.chunked(branches, size: 100) {
            let sql = chunk.enumerated().map { i, branch in
                "SELECT \(i) AS branch, COUNT(*) FROM document_sources ds WHERE \(branch.clause)"
            }.joined(separator: " UNION ALL ")
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var bind = 1
            for branch in chunk {
                for p in branch.params {
                    sqlite3_bind_text(stmt, Int32(bind), p, -1, SQLITE_TRANSIENT_IP)
                    bind += 1
                }
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                let idx = Int(sqlite3_column_int64(stmt, 0))
                guard chunk.indices.contains(idx) else { continue }
                counts[chunk[idx].key] = Int(sqlite3_column_int64(stmt, 1))
            }
        }
        return counts
    }

    /// Splits `items` into consecutive slices of at most `size` elements.
    nonisolated private static func chunked<T>(_ items: [T], size: Int) -> [[T]] {
        guard !items.isEmpty else { return [] }
        return stride(from: 0, to: items.count, by: size).map {
            Array(items[$0..<min($0 + size, items.count)])
        }
    }

    // MARK: - Related Document Helpers

    /// SQL fragment + params that exclude the document being viewed from its own neighbors.
    private func exclusion(_ exclude: (String?, String?)) -> (clause: String, params: [String]) {
        guard let v = exclude.0, let d = exclude.1 else { return ("", []) }
        return (" AND NOT (ds.volume_id = ? AND ds.document_id = ?)", [v, d])
    }

    // MARK: - Neighbor Scope (#217)

    /// The synthetic fetch ceiling used when a volume / subseries scope is active
    /// (`scopeVolumeIds != nil`): the underlying neighbor query must return its **whole**
    /// match set — not the display `limit` — so the post-query scope filter can both
    /// recompute the total and re-slice correctly. A neighbor match set is structurally
    /// bounded (one lot / collection / class), so this is effectively unbounded while
    /// staying `Int32`-safe for the SQLite `LIMIT` binding.
    private static let scopedFetchCeiling = 100_000

    /// Restricts a neighbor result to a set of volume ids — the "This volume" / "This
    /// subseries" scopes (#217) — recomputing the total from the filtered rows and
    /// re-slicing to the display `limit`. A `nil` scope means "All indexed volumes" and
    /// returns the result untouched. The scope filter is applied **uniformly in the
    /// public entry points**, so the same archival key returns the same in-scope set on
    /// every trigger surface (the #217 parity guarantee).
    ///
    /// ## The re-cut has to stratify too (#645)
    /// This is the second alphabetical cut #645 reported, one grain down, and it survived the
    /// first fix. With a scope active the underlying query fetches `scopedFetchCeiling` rows, so
    /// `stratifyByVolume`'s `documents.count > limit` guard is **false for every real container**
    /// — the largest is 7,056 against a ceiling of 100,000 — and it hands the list back untouched.
    /// The cut that actually binds is the one here.
    ///
    /// For "This volume" that was harmless: one volume has nothing to interleave. For **"This
    /// subseries"**, which the picker offers and which expands to every member volume, a
    /// `prefix(limit)` returns the alphabetically-first volumes' heads and nothing from the rest —
    /// exactly the defect, against a scope chosen precisely because it spans volumes.
    /// ## Why the default is `.alphabetical`, and why a test calls this without an argument
    /// Most callers are finding aids keyed on a container — the list **is** the collection, so an
    /// alphabetical cut is the honest presentation. Only the anchored axis asks for stratification,
    /// and it asks explicitly. Flipping this default would silently reorder every other caller
    /// **without adding a `.stratified` call site anywhere**, which is precisely what the
    /// allowlist in `ArchivalPoolOrderingTests` cannot see: it counts requests, and a default is
    /// not a request. A mutation sweep flipped it and the whole suite stayed green. Hence
    /// `internal` rather than `private` — so `defaultOrderingIsAlphabetical` can exercise the
    /// default instead of reading the declaration for a literal.
    nonisolated static func applyScope(
        _ result: (documents: [RelatedDocument], totalCount: Int),
        scopeVolumeIds: Set<String>?,
        limit: Int,
        ordering: RelatedPoolOrdering = .alphabetical
    ) -> (documents: [RelatedDocument], totalCount: Int) {
        guard let scopeVolumeIds else { return result }
        let filtered = result.documents.filter { scopeVolumeIds.contains($0.volumeId) }
        let cut = ordering == .stratified
            ? stratifyByVolume(filtered, limit: limit)
            : Array(filtered.prefix(limit))
        return (cut, filtered.count)
    }

    /// The direct match keys a parsed document source note routes through — the
    /// document-path equivalent of a front-matter entry's lot / RG / series / repository
    /// fields, so the widened alias fallback (#217) can skip the direct path it already
    /// tried and name its winning form. `nil` on every field for cases with no archival key.
    nonisolated private static func directKeys(
        for parsed: ParsedSourceNote
    ) -> (lotFile: String?, recordGroup: String?, series: String?, repository: String?) {
        switch parsed {
        case .lotFile(_, let lot, _):
            return (lot, nil, nil, nil)
        case .naraCollection(let rg, let series, let lot, _):
            return (lot, rg, series, nil)
        case .presidentialLibrary(let library, let collection, _):
            return (nil, nil, collection, library)
        default:
            return (nil, nil, nil, nil)
        }
    }

    /// Returns documents indexed with the same canonical compact lot key.
    ///
    /// A single indexed equality on `document_sources.lot_file_norm`
    /// (`SourceNoteParser.lotFileNorm`, e.g. `"64D199"`): the query lot is normalized
    /// here, so every spacing and hyphen/en-dash/em-dash variant matches in both
    /// directions. This replaces the former 4-variant `IN` over raw `lot_file`, which
    /// dash variants defeated (audit §2.4).
    ///
    /// **No raw-variant fallback is kept** — norm coverage is structural for every
    /// row this path can match: wherever a `.lotFile` / `.naraCollection` lot is
    /// stored, the same insert writes `lot_file_norm` (`documentSourceRow` for the
    /// doc side, `SourcesParserDelegate.makeItemEntry` for the front-matter side),
    /// and the index-version bumps that introduced the columns (16 and 18) force a
    /// reindex. (`.ciaCollection` rows reuse the `lot_file` column for CIA job
    /// numbers and deliberately carry no norm — job numbers are not lot keys and
    /// never route through this path.)
    /// #808: the CIA neighbour query — `relatedByLotFile`'s mirror over `job_number_norm`.
    /// The join key is the NORMALISED job (`SourceNoteParser.jobNumberNorm`): one job is
    /// spelled up to four dash-split ways in the corpus, so a raw-spelling join returns a
    /// fraction of each collection.
    /// Returns documents from the same CFPF film segment (W-17 session 1).
    ///
    /// The indexer stores a CFPF row's series as `"CFPF <identifier>"`
    /// (`baseDocumentSourceRow`), so the segment match is a prefix over that stored
    /// form: exact (`CFPF P820123`) or dash-continued (`CFPF P820123–1320`). Both the
    /// en dash the corpus prints and a plain hyphen are matched. The identifier is
    /// fixed-width (P/D + six digits), so the prefix cannot swallow a longer segment.
    private func relatedByCFPFFilm(
        prefix: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        let stored = "CFPF " + prefix
        let esc = Self.likeEscaped(stored)
        let ex = exclusion(excluding)
        let whereClause = """
            ds.citation_era = 'cfpf'
            AND (ds.series_name = ? OR ds.series_name LIKE ? ESCAPE '\\' OR ds.series_name LIKE ? ESCAPE '\\')\(ex.clause)
            """
        let params = [stored, esc + "–%", esc + "-%"] + ex.params
        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering)
    }

    private func relatedByJobNumber(
        _ rawJob: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        let norm = SourceNoteParser.jobNumberNorm(rawJob)
        guard !norm.isEmpty else { return ([], 0) }
        let ex = exclusion(excluding)
        let whereClause = "ds.job_number_norm = ?\(ex.clause)"
        let params = [norm] + ex.params
        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering)
    }

    private func relatedByLotFile(
        _ rawLot: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        // Defensive: volume-source entries store the bare number, but accept a
        // "Lot "-prefixed form from any caller (the retired variant helper did too).
        let bare = rawLot.replacingOccurrences(
            of: "Lot ", with: "", options: [.caseInsensitive, .anchored])
        let norm = SourceNoteParser.lotFileNorm(bare)
        guard !norm.isEmpty else { return ([], 0) }

        let ex = exclusion(excluding)
        let whereClause = "ds.lot_file_norm = ?\(ex.clause)"
        let params = [norm] + ex.params

        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering
        )
    }

    /// Returns documents from the same archival collection — record group plus a
    /// **normalized prefix match** on series name.
    ///
    /// ## Normalization (deliberate, per audit §2.4)
    /// - **Case**: both comparisons use `LIKE`, which is ASCII-case-insensitive.
    /// - **Whitespace**: collapsed to single spaces at write time on *both* sides
    ///   (`SourceNoteParser` for `document_sources`, `SourcesParserDelegate` for
    ///   `volume_sources`), so no runtime mapping is needed.
    /// - **Dashes**: stored verbatim on both sides — series names come from the same
    ///   TEI vocabulary (en-dash in year ranges on both sides), unlike lot keys where
    ///   the corpus genuinely mixes forms (those go through `lot_file_norm`).
    /// - **Record group**: tolerant of both stored forms — `extractRG` rows store the
    ///   bare number ("84") while lot/decimal-derived rows store "RG-84".
    ///
    /// ## Prefix direction and over-broad guard
    /// The *query* series (a front-matter entry's cleaned name, or a parsed note's
    /// series component) is the prefix; the *stored* `series_name` may append
    /// locator tails (`documentSourceRow` writes `"series, Box N"`). Exact equality
    /// was therefore the wrong grain (81/539 resolved). The prefix only extends
    /// across a **comma boundary** (`series + ",…"`), so `"Moscow Embassy"` never
    /// matches `"Moscow Embassy Files, Box 12"` mid-word, and a ≥4-character minimum
    /// keeps degenerate prefixes from matching broadly.
    private func relatedByCollection(
        recordGroup: String,
        series: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        guard let match = Self.rgSeriesClause(recordGroup: recordGroup, series: series) else {
            return ([], 0)
        }
        let ex = exclusion(excluding)
        let whereClause = "\(match.clause)\(ex.clause)"
        let params = match.params + ex.params

        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering
        )
    }

    /// Returns documents from the same decimal-file **location and chronological segment**.
    ///
    /// Reads the two forms whose `series_name` is a file number as the note prints it: `decimal`
    /// and, since #1543 (v65), `subject_numeric` — a Department-led Subject-Numeric designator
    /// (`POL 15 HOND`) routes here and was stored `decimal` until then. A central-file row worded
    /// through the National Archives stores its block's name in `series_name`, so it never matches
    /// a location; its route is `relatedByDecimalClass`.
    ///
    /// Same location = the decimal classification before `/`. Same segment = the same
    /// filing period, derived from each candidate's suffix year (1940+ date form) or, for
    /// pre-1940 sequential refs, its own indexed document year. When the viewed document's
    /// segment can't be determined, falls back to location-only matching.
    ///
    /// Both sides check a date-form year against their own stored day and fall back to their
    /// document year when the item misprints it (`DecimalFileSegment.fileYear(from:documentDay:)`,
    /// #1407 review): a candidate's day comes from its `document_dates` row, and the anchor's from
    /// the row of the document `excluding` names — every caller that excludes a document excludes
    /// the anchor (#217). A note queried without a document key has no day, so its own year is
    /// read as printed.
    ///
    /// Candidates are fetched (capped) and segment-filtered in Swift, since the period
    /// derivation isn't expressible in SQL.
    ///
    /// The SQL row cap is a **candidate** cap, not the display slice: it floors at 1000
    /// (the historical ceiling for unscoped display) but honors a larger passed `limit`,
    /// so a scoped call (`limit == scopedFetchCeiling`) fetches the whole location match
    /// set before the entry point's `applyScope` filters and re-slices it (#217). Binding
    /// the passed `limit` verbatim would instead cap candidates at the display 30 and
    /// starve the segment filter.
    private func relatedByDecimal(
        ref: String,
        currentYear: Int?,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        let location = DecimalFileSegment.location(from: ref)
        guard !location.isEmpty else { return ([], 0) }
        let anchorDay: DecimalFileSegment.DocumentDay?
        if let volumeId = excluding.0, let documentId = excluding.1 {
            anchorDay = try documentDay(volumeId: volumeId, documentId: documentId)
        } else {
            anchorDay = nil
        }
        let currentSegment = DecimalFileSegment.segment(for: ref, fallbackYear: currentYear,
                                                        documentDay: anchorDay)
        // Two prefixes, because `location(from:)` trims the whitespace a citation may leave
        // before the item slash while `series_name` keeps it. A note reading
        // `751G.5 MSP /10–553` is stored with that space, so the trimmed `751G.5 MSP/%` matched
        // none of its 41 siblings (reported on frus1952-54v13p1/d416).
        //
        // The strict and infix rules store the number as printed (`501. BC Indonesia/12–248`);
        // since #1460 (v60) the narrative rule stores its citation's `collapsingClassPunctuation`
        // spelling, which keeps that space and adds some (`751G.5– MSP /…` → `751G.5 MSP /…`).
        // Measured over the corpus export (2026-09-25): 2,514 identifiers carry it (2,232 on v59),
        // and no neighbour list lost a member to the two spellings. Matching here rather than
        // normalising `series_name` cannot corrupt a file number that means something.
        let likePrefix = location + "/%"
        let spacedPrefix = location + " /%"
        let ex = exclusion(excluding)

        let sql = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note,
                   ds.series_name, dd.date_iso, dd.date_precision
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            LEFT JOIN document_dates dd
                ON dd.volume_id = ds.volume_id AND dd.document_id = ds.document_id
            WHERE ds.citation_era IN ('decimal', 'subject_numeric')
                AND (ds.series_name = ? OR ds.series_name LIKE ? OR ds.series_name LIKE ?)\(ex.clause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        let params = [location, likePrefix, spacedPrefix] + ex.params
        for (i, p) in params.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), p, -1, SQLITE_TRANSIENT_IP)
        }
        // NO PRE-CUT. The segment filter below runs in Swift, on the rows this statement returns,
        // so any LIMIT here truncates the set the filter is allowed to see — and it truncates it
        // by `volume_id`, which sorts chronologically, while a decimal segment IS chronological.
        // The old `max(1000, limit)` therefore kept the EARLIEST volumes and then discarded them
        // all for any later-era anchor. Measured on the owner's index: `893.00` spans 55 volumes
        // and the first 1,000 rows reach 18 of them; `861.00` spans 31 and reaches 5; `812.00`
        // spans 24 and reaches 4. Four thousand anchors got an empty list while the index held
        // their neighbours.
        //
        // The whole match set is bounded and small — the largest decimal location is 4,482 rows —
        // and `runRelatedQuery`'s own COUNT(*) already scans it, so this is not a new class of
        // work. Measured cost of reading it all rather than 120 rows: +19 ms warm, worst case.
        sqlite3_bind_int64(stmt, Int32(params.count + 1), Int64(Int32.max))

        var matched: [RelatedDocument] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let vid = auxColumnString(stmt, 0) ?? ""
            let did = auxColumnString(stmt, 1) ?? ""
            guard !vid.isEmpty, !did.isEmpty else { continue }
            // Segment-filter: keep when the viewed segment is unknown (location-only) or
            // the candidate's segment equals it.
            if let currentSegment {
                let candRef = auxColumnString(stmt, 6) ?? ""
                let candDateISO = auxColumnString(stmt, 7)
                let candDateYear = (candDateISO?.prefix(4)).flatMap { Int($0) }
                let candDay = DecimalFileSegment.DocumentDay(
                    iso: candDateISO,
                    precision: auxColumnString(stmt, 8).flatMap(DatePrecision.init(rawValue:)))
                let candSegment = DecimalFileSegment.segment(for: candRef, fallbackYear: candDateYear,
                                                             documentDay: candDay)
                guard candSegment == currentSegment else { continue }
            }
            matched.append(RelatedDocument(
                volumeId: vid, documentId: did,
                header: auxColumnString(stmt, 2) ?? did,
                dateline: auxColumnString(stmt, 3),
                documentNumber: auxColumnString(stmt, 4),
                isEditorialNote: sqlite3_column_int(stmt, 5) != 0
            ))
        }
        // This path has its own step loop rather than `runRelatedQuery`, so it stratifies here.
        let cut = ordering == .stratified
            ? Self.stratifyByVolume(matched, limit: limit)
            : Array(matched.prefix(limit))
        return (cut, matched.count)
    }

    /// Returns documents citing a decimal / subject-numeric **class** from a
    /// volume-level front-matter leaf (`"POL 27 ARAB–ISR"`, `"DEF 6 MLF"`, `"711.11"`).
    ///
    /// Matches the `document_sources.decimal_class` column, which stores the
    /// canonical class location (`SourceNoteParser.decimalClassKey` — whitespace
    /// collapsed, Unicode dashes → ASCII hyphen, item suffix and sentence tail cut)
    /// for every central-files-shaped citation regardless of era — the narrative
    /// decimal rows (`"…Central Files, 788.5/9–1361"`), the subject-numeric
    /// `structured` rows (`"…RG 59, Central Files 1967–69, POL 27 ARAB-ISR"`), and
    /// CFPF rows. The query key is canonicalized the same way, so the en-dash the TEI
    /// front matter carries matches the hyphen document notes use.
    ///
    /// **Cost: a covering-index scan, not a seek.** The four LIKE patterns walk
    /// `idx_doc_src_class` end to end — SQLite's LIKE prefix optimization requires
    /// a NOCASE-collated (or `PRAGMA case_sensitive_like`) column, and
    /// `decimal_class` is BINARY-collated. The covering index keeps the walk in
    /// index pages only (~126k keyed rows corpus-wide), which is well within budget
    /// for a per-tap query; revisit with a `COLLATE NOCASE` declaration (a schema
    /// change riding the drop-and-recreate migration) if the corpus grows.
    ///
    /// The key matches at the boundaries `classLeafPatterns` gives it — exact,
    /// `class + " …"` (a subject/country token boundary, so `"POL 27"` finds
    /// `"POL 27 ARAB-ISR"`), `class + "-…"` (a decimal subdivision), and `class + ".…"`
    /// (a dotted-decimal subdivision) — which keep `"711.1"` from matching
    /// `"711.11"` mid-token; a Subject-Numeric file with a country matches itself and
    /// the same file at a post, and no other country's file (A16).
    ///
    /// **S3 resolved to its lean — location prefix only, no `DecimalFileSegment`
    /// period filtering.** Porting the doc-side segmenter did not turn out cheap:
    /// (1) a front-matter leaf has no `/item` suffix to derive a filing-period year
    /// from, and the volume's coverage years live in era-dependent prose
    /// (`"Central Files 1967–69: …"`) that would need its own parser; (2) the
    /// subject-numeric leaves that dominate the unkeyed bucket (1963–1973) post-date
    /// the decimal segment table (segments end 1963), so a period filter could never
    /// apply to them; (3) a front-matter entry names the class as used across the
    /// volume's whole span, so *all* indexed citations of the class are the honest
    /// neighbor set for it.
    private func relatedByDecimalClass(
        _ classKey: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        guard let key = SourceNoteParser.decimalClassKey(classKey)
                ?? Self.fallbackClassKey(classKey),
              let family = Self.classFamilyClause(forCanonicalKey: key) else { return ([], 0) }
        let ex = exclusion(excluding)
        let whereClause = "(\(family.clause))\(ex.clause)"
        let params = family.params + ex.params

        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering
        )
    }

    /// Defensive canonicalization for a class key that fails the shared shape gate.
    /// Stored front-matter keys always pass `SourceNoteParser.decimalClassKey`, so this
    /// only covers direct `archivalNeighbors` callers: whitespace collapsed, Unicode
    /// dashes → ASCII hyphen; `nil` under 3 characters (too short to be a class).
    nonisolated private static func fallbackClassKey(_ raw: String) -> String? {
        let s = raw.replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        // A primary-subject file's head is a key in its own right since version 69, and two of
        // the handbooks' categories are shorter than three letters (`E`, `FT`).
        if !s.isEmpty, CollectionKeying.subjectNumericParts(of: s)?.group == s { return s }
        return s.count >= 3 ? s : nil
    }

    // MARK: - Shared match-clause builders (per-tap queries + batched counts)

    /// The boundary-gated LIKE patterns for a decimal / subject-numeric class leaf — shared
    /// verbatim by `relatedByDecimalClass` and the batched `archivalNeighborCounts` so the badge
    /// and the opened sheet count the same rows. `nil` for an empty key.
    ///
    /// ## Why the hyphen branch is decimal-only (#841)
    /// A **subject-numeric** key is folded for display by
    /// `CollectionKeying.subjectNumericGroup`, whose regex is greedy over the hyphenated number:
    /// `POL 27-14 VIET` folds to `POL 27-14`, a family of its own. The `key + "-%"` pattern here
    /// disagreed with that — the SQL family for `POL 27` swallowed `POL 27-14 VIET`, so a row
    /// labelled 1,090 documents opened a document set drawn from a strictly wider population.
    /// Measured before the fix: 38 of the 102 class rows the ranking draws, with `POL 15`
    /// sweeping 73 keys the fold assigns elsewhere, and `POL 27-14` alone worth 220 documents in
    /// one band.
    ///
    /// The owner's decision is that the **fold** is the definition and the query follows it, so
    /// a subject-numeric key no longer matches its hyphenated sub-numbers. Nothing is lost: those
    /// sub-numbers are their own rows, reachable in their own right.
    ///
    /// A **decimal** file number keeps the hyphen branch. It is not folded, so no second
    /// definition exists to disagree with, and the corpus writes `611.51-A` style subdivisions
    /// that a reader asking for `611.51` means to include.
    ///
    /// ## The residue is gone, and it was never a limit of prefix matching
    /// #841 recorded two leaks it could not remove: `E 1` reached `E 1 JAPAN-US` and `E 1 US`.
    /// The cause was upstream, in the fold — its regex required two-to-six category letters, so
    /// the shipped vocabulary's single-letter `E` keys could not be parsed and `?? key` made each
    /// its own group, whereupon the space branch that finds `POL 27 VIET S` under `POL 27` quite
    /// correctly matched across what were really one family's members. Widening the fold's floor
    /// to one letter puts all three in one family and the leaks disappear with them.
    /// `ClassFamilyDefinitionTests` pins the leak set as an exact set, now empty, so a new leak
    /// from either definition fails a test rather than going unnoticed.
    ///
    /// The reverse obligation binds too: the fold must return a **literal prefix** of its leaves,
    /// never a normalised rebuild. These patterns are SQL `LIKE`, which cannot express "any run
    /// of whitespace", so a fold that keyed `DEF1-1` under `DEF 1-1` would name a family whose
    /// query finds none of its members. `CollectionKeying.subjectNumericGroup` says so at length.
    /// Internal rather than private so the family definition can be driven directly: it is the
    /// half of #841 that a source scan cannot check, since the defect was which *rows* matched.
    ///
    /// ## A primary-subject file (index version 69)
    /// A Subject-Numeric key with no number is a file under the primary subject alone, arranged
    /// by country, and its family is its head (`CollectionKeying.subjectNumericParts(of:)`, which
    /// has the handbook's instruction). Two shapes reach here:
    /// - **a head alone** (`POL`, `AID (US)`, `INCO-WOOL`), which is the family: the key and its
    ///   space branch, with `classFamilyExclusion` taking out what the prefix also reaches;
    /// - **a head and an area** (`POL US-USSR`), which is one file: the key alone. Its space
    ///   branch could only reach another area's file, as `POL GER` reaches `POL GER W-US` (57
    ///   documents on a full index at version 69).
    ///
    /// ## A numbered file with an area (A16, #1691's first line)
    /// `POL 27 VIET` is Viet-Nam's file and `POL 27 VIET S` South Vietnam's: the 1963 handbook's
    /// appendix of country abbreviations prints `VIET`, `N VIET` and `S VIET` as three codes, as
    /// it prints `KOR` beside `S KOR` and `EUR` beside `W EUR`, and the volumes' own lists of
    /// sources gloss the pairs apart. The space branch that lets `POL 27` find its countries let
    /// the first reach the second: 17 numbered keys of the usage index at version 69 began
    /// another at a space, and `POL 27 VIET` alone took in South Vietnam's 477 documents. So a
    /// numbered key with an area matches the keys with its category, number and area and no
    /// other: itself, and the same file at a post (`NATO 3 LUX (LU)`), which the division reads
    /// as not part of the area and the volumes gloss as the file itself. A document citing the
    /// file at a post is matched on the file, so the two are one list from either side. The
    /// owner's decision of 2026-10-20 (plan of record, A16): the six continuations that are a
    /// folder or a short form rather than another country (`POL 7 US CONNALLY`, `POL 2 DOM` for
    /// `DOM REP`, `POL 33-1 JORDAN RIVER`) are two files under this rule, 18 documents in all,
    /// and reading a folder's name as the slash forms are read (`POL 7 US/ NIXON` stores
    /// `POL 7 US`) is the grammar's, an index change. No dot branch: no Subject-Numeric key of
    /// the corpus continues with one.
    nonisolated static func classLeafPatterns(forCanonicalKey key: String) -> [String]? {
        guard !key.isEmpty else { return nil }
        let esc = likeEscaped(key)
        if let parts = CollectionKeying.subjectNumericParts(of: key) {
            if parts.number == nil {
                return parts.group == key ? [esc, esc + " %"] : [esc]
            }
            if !parts.area.isEmpty {
                // The post is what the division read off the key's end, so the key ends with it
                // in parentheses; the file is what stands before.
                var file = key
                if let post = parts.post, key.hasSuffix("(\(post))") {
                    file = String(key.dropLast(post.count + 2)).trimmingCharacters(in: .whitespaces)
                }
                let escapedFile = likeEscaped(file)
                return [escapedFile, escapedFile + " (%"]
            }
        }
        var patterns = [esc, esc + " %", esc + ".%"]
        if !CollectionKeying.isSubjectNumericClass(key) {
            patterns.append(esc + "-%")
        }
        return patterns
    }

    /// The `GLOB` a bare head's family must NOT match, or `nil` for every other key (index
    /// version 69).
    ///
    /// A bare head is a literal prefix of more than its family: `POL %` reaches `POL 27 VIET
    /// S`, and `AID %` reaches `AID (US) INDIA`, whose head is `AID (US)`. Both continue with a
    /// digit or an opening parenthesis where a primary-subject file continues with its area, and
    /// `LIKE` cannot say so. Measured on a full index at version 69, the `POL` family is 1,242
    /// documents and the prefix alone reaches all 6,352 that cite a POL file.
    nonisolated static func classFamilyExclusion(forCanonicalKey key: String) -> String? {
        guard let parts = CollectionKeying.subjectNumericParts(of: key),
              parts.number == nil, parts.group == key else { return nil }
        var escaped = ""
        for character in key {
            switch character {
            case "[": escaped += "[[]"
            case "*": escaped += "[*]"
            case "?": escaped += "[?]"
            default: escaped.append(character)
            }
        }
        return escaped + " [0-9(]*"
    }

    /// The class family's `WHERE` over `document_sources ds` and the values it binds: the
    /// patterns of `classLeafPatterns`, less what `classFamilyExclusion` names. Shared verbatim
    /// by `relatedByDecimalClass` and the batched `archivalNeighborCounts`.
    nonisolated static func classFamilyClause(
        forCanonicalKey key: String
    ) -> (clause: String, params: [String])? {
        guard let patterns = classLeafPatterns(forCanonicalKey: key) else { return nil }
        let likes = patterns.map { _ in "ds.decimal_class LIKE ? ESCAPE '\\'" }
            .joined(separator: " OR ")
        guard let excluded = classFamilyExclusion(forCanonicalKey: key) else {
            return (likes, patterns)
        }
        return ("(\(likes)) AND ds.decimal_class NOT GLOB ?", patterns + [excluded])
    }

    /// The presidential-library `WHERE` over `document_sources ds` — library keyword
    /// LIKE on `repository` plus a ≤50-char collection prefix on `series_name` —
    /// shared verbatim by `relatedByPresidentialLibrary` and the batched
    /// `archivalNeighborCounts`. `nil` when the library name yields no keyword.
    nonisolated private static func libraryMatchClause(
        library: String,
        collection: String
    ) -> (clause: String, params: [String])? {
        let keyword = libraryKeyword(from: library)
        guard !keyword.isEmpty else { return nil }
        let repoLike = "%\(likeEscaped(keyword))%"
        let collectionPrefix = likeEscaped(String(collection.prefix(50)))
        let collectionLike = collectionPrefix.isEmpty ? "%" : collectionPrefix + "%"
        let clause = """
            UPPER(ds.repository) LIKE UPPER(?) ESCAPE '\\'
            AND UPPER(ds.series_name) LIKE UPPER(?) ESCAPE '\\'
            """
        return (clause, [repoLike, collectionLike])
    }

    /// The record-group + comma-boundary series-prefix `WHERE` over
    /// `document_sources ds` (both stored RG forms; over-broad guard: series ≥ 4
    /// chars) — shared verbatim by `relatedByCollection` and the batched
    /// `archivalNeighborCounts`. `nil` when a guard refuses the key.
    nonisolated private static func rgSeriesClause(
        recordGroup: String,
        series: String
    ) -> (clause: String, params: [String])? {
        let s = series.trimmingCharacters(in: .whitespaces)
        guard s.count >= 4 else { return nil }
        // Normalise the CALLER's form. Since #1239 the column stores the bare form only, but a
        // caller may still hand us `"RG-59"`, so both are passed and the second now matches
        // nothing on a healed index — kept because it costs one bound parameter and a database
        // that has not yet been opened by a build carrying the #1239 migration still holds both.
        let bareRG = recordGroup
            .replacingOccurrences(of: #"^RG[\s\-]*"#, with: "",
                                  options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespaces)
        guard !bareRG.isEmpty else { return nil }
        let esc = likeEscaped(s)
        let clause = """
            ds.record_group IN (?, ?)
            AND (ds.series_name LIKE ? ESCAPE '\\' OR ds.series_name LIKE ? ESCAPE '\\')
            """
        return (clause, [bareRG, "RG-\(bareRG)", esc, esc + ",%"])
    }

    /// Returns documents from the same presidential library collection.
    ///
    /// Uses a LIKE match on `repository` (e.g. `%KENNEDY%`) and a prefix match on
    /// `series_name` (first 50 characters of the collection name, wildcard-escaped).
    private func relatedByPresidentialLibrary(
        library: String,
        collection: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        guard let match = Self.libraryMatchClause(library: library, collection: collection) else {
            return ([], 0)
        }
        let ex = exclusion(excluding)
        let whereClause = "\(match.clause)\(ex.clause)"
        let params = match.params + ex.params
        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params,
            selectParams: params,
            limit: limit, ordering: ordering
        )
    }

    /// Returns documents citing a **bare series name** (no record group, no repository
    /// scope) — the unattributed named-series grain (`citation_era = 'named_series'`
    /// rows and heading-level series the corpus never attributes). Same comma-boundary
    /// prefix rules as `relatedByCollection` (exact, or `name + ",…"` for locator
    /// tails), with the same ≥4-character guard. Used only by the Phase-4 alias
    /// fallback and the S5 local-stats query — direct entry paths always carry a
    /// stronger key.
    private func relatedBySeriesName(
        _ series: String,
        limit: Int,
        excluding: (String?, String?) = (nil, nil),
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        let s = series.trimmingCharacters(in: .whitespaces)
        guard s.count >= 4 else { return ([], 0) }
        let esc = Self.likeEscaped(s)
        let ex = exclusion(excluding)
        let whereClause = "(ds.series_name LIKE ? ESCAPE '\\' OR ds.series_name LIKE ? ESCAPE '\\')\(ex.clause)"
        let params = [esc, esc + ",%"] + ex.params

        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(whereClause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(whereClause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        return try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: params, selectParams: params,
            limit: limit, ordering: ordering
        )
    }

    // MARK: - Collection Authority Fallback (Source Explorer Phase 4)

    /// The bundled collection-authority record's match keys, passed by display
    /// surfaces into `archivalNeighbors(forLotFile:…)` for the display-time alias
    /// fallback. Carrying the values (rather than consulting the bundle inside the
    /// matcher) keeps the matcher deterministic and fixture-testable.
    public struct CollectionAliasFallback: Sendable, Equatable {
        /// The authority record's canonical compact lot key, when lot-keyed.
        public let lotFileNorm: String?
        /// The record's canonical name followed by its merged alias forms, in the
        /// artifact's order.
        public let names: [String]
        /// Memberwise initializer.
        public init(lotFileNorm: String?, names: [String]) {
            self.lotFileNorm = lotFileNorm
            self.names = names
        }
    }

    // MARK: - Collection Authority Local Stats (Source Explorer Phase 4, S5)

    /// Local per-user statistics for one bundled collection-authority record: how much
    /// of the user's **own index** cites the collection. Owner decision **S5**: the
    /// artifact never ships document counts — these are always recomputed here.
    public struct CollectionLocalStats: Sendable, Equatable {
        /// Indexed documents whose source note cites the collection.
        public let documentCount: Int
        /// Distinct indexed volumes those documents span.
        public let volumeCount: Int
        /// Memberwise initializer.
        public init(documentCount: Int, volumeCount: Int) {
            self.documentCount = documentCount
            self.volumeCount = volumeCount
        }
    }

    /// Maximum distinct name/alias forms folded into the record-level OR-union match
    /// clause: a record's canonical name plus the artifact's 12-alias cap. The S5 counts
    /// and the record-level neighbors query share this clause, so they never window the
    /// alias list differently. Since #1468 one record exceeds the cap: Indexed Central
    /// Files keeps the 2,150-character paragraph it was named by as a 13th alias, and
    /// as the alphabetically last of its 14 forms that paragraph falls outside this
    /// window. No source note's series begins with it, so neither count moves.
    private static let collectionMatchFormCap = 13

    /// Builds the record-level OR-union `WHERE` clause over `document_sources ds` for
    /// one bundled collection-authority record — **the single source of truth** shared
    /// by `localCollectionStats` (the S5 counts) and `collectionNeighbors` (the
    /// record-level Archival Neighbors sheet), so the two surfaces agree by
    /// construction:
    ///
    /// - the record's canonical lot key → `lot_file_norm` equality (indexed seek);
    /// - each name/alias form (≥4 chars, capped at `collectionMatchFormCap`) →
    ///   - presidential-library records: repository keyword + collection prefix
    ///     (`relatedByPresidentialLibrary` shape),
    ///   - record-group records: RG (both stored forms) + comma-boundary series prefix
    ///     (`relatedByCollection` shape),
    ///   - unattributed records: bare comma-boundary series prefix
    ///     (`relatedBySeriesName` shape).
    ///
    /// Returns `nil` when the record yields no usable branch.
    private func collectionMatchClause(
        lotFileNorm: String?,
        repository: String?,
        recordGroup: String?,
        names: [String]
    ) -> (clause: String, params: [String])? {
        var branches: [String] = []
        var params: [String] = []

        if let lot = lotFileNorm?.trimmingCharacters(in: .whitespaces), !lot.isEmpty {
            branches.append("ds.lot_file_norm = ?")
            params.append(lot)
        }

        let repo = repository?.trimmingCharacters(in: .whitespaces)
        let isLibrary = repo.map(Self.isLibraryRepository) ?? false
        let bareRG = recordGroup.map {
            $0.replacingOccurrences(of: #"^RG[\s\-]*"#, with: "",
                                    options: [.regularExpression, .caseInsensitive])
                .trimmingCharacters(in: .whitespaces)
        }.flatMap { $0.isEmpty ? nil : $0 }

        var seenNames: Set<String> = []
        for form in names {
            let name = form.trimmingCharacters(in: .whitespaces)
            guard name.count >= 4, seenNames.insert(name.lowercased()).inserted,
                  seenNames.count <= Self.collectionMatchFormCap else { continue }
            let esc = Self.likeEscaped(name)
            if isLibrary, let repo {
                let keyword = Self.libraryKeyword(from: repo)
                guard !keyword.isEmpty else { continue }
                branches.append("""
                    (UPPER(ds.repository) LIKE UPPER(?) ESCAPE '\\' \
                    AND UPPER(ds.series_name) LIKE UPPER(?) ESCAPE '\\')
                    """)
                params.append("%\(Self.likeEscaped(keyword))%")
                params.append(Self.likeEscaped(String(name.prefix(50))) + "%")
            } else if let bareRG {
                branches.append("""
                    (ds.record_group IN (?, ?) \
                    AND (ds.series_name LIKE ? ESCAPE '\\' OR ds.series_name LIKE ? ESCAPE '\\'))
                    """)
                params.append(contentsOf: [bareRG, "RG-\(bareRG)", esc, esc + ",%"])
            } else {
                branches.append("""
                    (ds.series_name LIKE ? ESCAPE '\\' OR ds.series_name LIKE ? ESCAPE '\\')
                    """)
                params.append(contentsOf: [esc, esc + ",%"])
            }
        }
        guard !branches.isEmpty else { return nil }
        return (branches.joined(separator: " OR "), params)
    }

    /// Computes the S5 local stats for an authority record — indexed documents citing
    /// it plus their distinct volumes — in **one** SQL round-trip over the
    /// normalized-key columns.
    ///
    /// The `WHERE` clause is `collectionMatchClause` — the exact clause
    /// `collectionNeighbors` runs — so these counts always agree with the record-level
    /// Archival Neighbors sheet. (The *entry-level* neighbors path,
    /// `archivalNeighbors(forLotFile:…)`, is intentionally different: it resolves one
    /// citation row by its most specific key, not a whole authority record.)
    ///
    /// Class-keyed sub-series are **not** folded in: their citing documents are their
    /// own `decimal_class` queries (the class child's Archival Neighbors action), and
    /// folding them into the parent would count the whole central-files corpus.
    ///
    /// - Parameters:
    ///   - lotFileNorm: The record's canonical compact lot key, if lot-keyed.
    ///   - repository: The record's canonical repository keyword, if any.
    ///   - recordGroup: The record's record-group number, if any.
    ///   - names: The record's canonical name followed by its alias forms.
    /// - Returns: The local document / distinct-volume counts (zero when the user's
    ///   index cites nothing from the collection).
    public func localCollectionStats(
        lotFileNorm: String?,
        repository: String?,
        recordGroup: String?,
        names: [String]
    ) throws -> CollectionLocalStats {
        guard let match = collectionMatchClause(
            lotFileNorm: lotFileNorm, repository: repository,
            recordGroup: recordGroup, names: names) else {
            return CollectionLocalStats(documentCount: 0, volumeCount: 0)
        }
        let sql = """
            SELECT COUNT(*), COUNT(DISTINCT ds.volume_id)
            FROM document_sources ds
            WHERE \(match.clause)
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, p) in match.params.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), p, -1, SQLITE_TRANSIENT_IP)
        }
        guard sqlite3_step(stmt) == SQLITE_ROW else {
            return CollectionLocalStats(documentCount: 0, volumeCount: 0)
        }
        return CollectionLocalStats(
            documentCount: Int(sqlite3_column_int64(stmt, 0)),
            volumeCount: Int(sqlite3_column_int64(stmt, 1))
        )
    }

    // MARK: - Whole-library archival profile (#765 rider E)

    /// One `(volume, citation form, repository)` group and its document count — the grain the
    /// Your Library mode's first two cards are both folded from.
    public struct ArchivalLibraryGroup: Sendable, Equatable {
        /// The volume the documents sit in.
        public let volumeId: String
        /// The stored `citation_era` — the citation *form*, not a date.
        public let citationEra: String
        /// The stored repository keyword, or `nil` where the citation asserts none.
        public let repository: String?
        /// Documents in the group.
        public let documentCount: Int

        /// Creates a group (tests and previews).
        public init(volumeId: String, citationEra: String, repository: String?,
                    documentCount: Int) {
            self.volumeId = volumeId
            self.citationEra = citationEra
            self.repository = repository
            self.documentCount = documentCount
        }
    }

    /// One collection-shaped citation group, ready for authority resolution.
    public struct ArchivalLibraryCollectionGroup: Sendable, Equatable {
        /// Canonical compact lot key, when the citation carried one.
        public let lotFileNorm: String?
        /// Repository keyword, when the citation asserted one.
        public let repository: String?
        /// The stored series name — the citation's leading collection segment.
        public let seriesName: String?
        /// Documents in the group.
        public let documentCount: Int

        /// Creates a group (tests and previews).
        public init(lotFileNorm: String?, repository: String?, seriesName: String?,
                    documentCount: Int) {
            self.lotFileNorm = lotFileNorm
            self.repository = repository
            self.seriesName = seriesName
            self.documentCount = documentCount
        }
    }

    /// Every source note in the user's index, grouped by volume, citation form, and repository.
    ///
    /// One row per document that carried a non-empty source note, so `COUNT(*)` over this is the
    /// library's own note total — the numerator the Your Library intro line states. Documents
    /// with no source note contribute no row, which is why that total is smaller than the
    /// indexed document count and must never be described as one.
    ///
    /// Grouped rather than returned per row because the grain is bounded — volumes × nine
    /// citation forms × repositories — while the underlying table runs to a quarter of a million
    /// rows on a full index.
    ///
    /// `citation_era` is a **citation form**, not a date, and it is not the provenance category
    /// either: `structured` covers NARA collections, presidential libraries, and CIA
    /// records alike, which is why `repository` comes back beside it.
    ///
    /// - Returns: Groups in no guaranteed order; callers fold them.
    public func archivalLibraryGroups() throws -> [ArchivalLibraryGroup] {
        let sql = """
            SELECT volume_id, citation_era, repository, COUNT(*)
            FROM document_sources
            GROUP BY volume_id, citation_era, repository
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var groups: [ArchivalLibraryGroup] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let volume = sqlite3_column_text(stmt, 0),
                  let era = sqlite3_column_text(stmt, 1) else { continue }
            let repository = sqlite3_column_text(stmt, 2).map { String(cString: $0) }
            groups.append(ArchivalLibraryGroup(
                volumeId: String(cString: volume),
                citationEra: String(cString: era),
                repository: repository,
                documentCount: Int(sqlite3_column_int64(stmt, 3))))
        }
        return groups
    }

    /// The user's source notes whose citation names a **collection**, grouped by the keys the
    /// bundled authority resolves on.
    ///
    /// Restricted to the three citation forms whose `series_name` is a collection name —
    /// `lot_file`, `structured`, `named_series`. The three central-file forms (`decimal`,
    /// `subject_numeric`, `cfpf`) are deliberately excluded: a Department-led row's `series_name`
    /// holds a file identifier such as `763.72/1-2354` or `POL 27 VIET S`, so grouping on it
    /// would produce thousands of one-document groups that resolve to nothing, and the count they
    /// belong to is the central-file total the composition card already reports.
    ///
    /// A central-file row worded through the National Archives falls outside it too (#1543). Its
    /// `series_name` is the block the note prints — `Central Files 1970–73` — which was listed
    /// here as a collection while those rows were stored `structured`; the block is a segment of
    /// the Subject-Numeric File, not a collection, and its notes are counted with that file.
    ///
    /// - Returns: Groups in no guaranteed order; the caller resolves each against
    ///   `CollectionAuthorityIndex` and sums by record.
    public func archivalLibraryCollectionGroups() throws -> [ArchivalLibraryCollectionGroup] {
        let sql = """
            SELECT lot_file_norm, repository, series_name, COUNT(*)
            FROM document_sources
            WHERE citation_era IN ('lot_file', 'structured', 'named_series')
            GROUP BY lot_file_norm, repository, series_name
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var groups: [ArchivalLibraryCollectionGroup] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            groups.append(ArchivalLibraryCollectionGroup(
                lotFileNorm: sqlite3_column_text(stmt, 0).map { String(cString: $0) },
                repository: sqlite3_column_text(stmt, 1).map { String(cString: $0) },
                seriesName: sqlite3_column_text(stmt, 2).map { String(cString: $0) },
                documentCount: Int(sqlite3_column_int64(stmt, 3))))
        }
        return groups
    }

    /// Returns archival neighbors for a **whole authority record** (the Collection
    /// detail surface): the union of every match shape the record carries, via the
    /// same `collectionMatchClause` that `localCollectionStats` counts with — one
    /// clause, one truth, so the sheet's total always equals the S5 count
    /// (adversarial review 2026-07-04, finding 3; the previous record-level path
    /// short-circuited on the lot branch and could list fewer documents than the
    /// count shown beside the button).
    ///
    /// - Parameters:
    ///   - lotFileNorm: The record's canonical compact lot key, if lot-keyed.
    ///   - repository: The record's canonical repository keyword, if any.
    ///   - recordGroup: The record's record-group number, if any.
    ///   - names: The record's canonical name followed by its alias forms.
    ///   - limit: Maximum neighbors to return. Default 30.
    /// - Returns: Matched documents (≤ `limit`), the total match count, and the
    ///   human-readable `basis` (the record's canonical name), or `basis == nil`
    ///   when the record yields no usable match shape.
    public func collectionNeighbors(
        lotFileNorm: String?,
        repository: String?,
        recordGroup: String?,
        names: [String],
        limit: Int = 30,
        scopeVolumeIds: Set<String>? = nil
    ) throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        guard let match = collectionMatchClause(
            lotFileNorm: lotFileNorm, repository: repository,
            recordGroup: recordGroup, names: names) else {
            return ([], 0, nil)
        }
        // Fetch the whole match set when scoped so `applyScope` can filter + re-slice (#217).
        let fetchLimit = scopeVolumeIds == nil ? limit : Self.scopedFetchCeiling
        let countSQL = "SELECT COUNT(*) FROM document_sources ds WHERE \(match.clause)"
        let selectSQL = """
            SELECT ds.volume_id, ds.document_id,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM document_sources ds
            JOIN document_cache dc
                ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE \(match.clause)
            ORDER BY \(Self.relatedDocumentOrderSQL)
            LIMIT ?
            """
        let r = try runRelatedQuery(
            countSQL: countSQL, selectSQL: selectSQL,
            countParams: match.params, selectParams: match.params,
            limit: fetchLimit
        )
        let scoped = Self.applyScope(r, scopeVolumeIds: scopeVolumeIds, limit: limit)
        let basis = names.first?.trimmingCharacters(in: .whitespaces)
            ?? lotFileNorm.map {
                String(localized: "archivalNeighbors.basis.lot", defaultValue: "Lot \($0)")
            }
        return (scoped.documents, scoped.totalCount, basis)
    }

    /// The order every archival neighbour query returns its rows in: by volume, and inside a
    /// volume by document NUMBER, `d73` before `d292` (#1643).
    ///
    /// ## Why it is not `ds.document_id`
    /// A document id is text, and text order puts `d292` before `d73`: "Archival Neighbors –
    /// Central files POL" listed 1961–1963, vol. III as 126, 196, 198, 199, 218, 219, 233, 235,
    /// 292, 73, 86. Each of these queries also cuts its rows with a `LIMIT`, so the text order
    /// chose which documents a long list showed as well: a volume's `d1`, `d10`, `d100`, `d101`.
    /// Sorting the list where it is drawn would have put that selection in order and left it the
    /// same selection. So the order is here, where the cut is made, and every surface that lists
    /// these rows has it.
    ///
    /// ## What it reads
    /// An id is letters, a number, and sometimes more letters and a second number: `d73`,
    /// `d522a`, `d710a-103`, `bl_d19`, `appendix-11`. The terms, in order: the letters before the
    /// first number, as text; that number, as a number; the letters after it, as text; the
    /// second number; and the id itself, which settles whatever the first four leave equal.
    /// Measured over a full index built 2026-10-08 (553 volumes, 316,768 ids in
    /// `document_cache`): every id is made of ASCII letters, digits, `_` and `-`, none starts with
    /// a digit, and none has a third number.
    ///
    /// It is number order, and not the order the volume prints its documents in, which no column
    /// holds (`readingSequence(forVolume:)` walks the volume's stored structure, and a row's
    /// `rowid` is its place among the rows this device happened to write). Over that index's
    /// 264,575 source-note rows the two agree for every `d`-numbered document: 263,999 rows in
    /// 501 volumes, none out of place, where text order had 262,210 of them out of place in 483
    /// volumes. The other 576 rows, in twelve volumes, stand where text order put them beside
    /// the documents. An appendix (`appendix-1`, `appA`; 39 rows in ten volumes) sorts before the
    /// documents and one front-matter message after them, each by its letters; and a microfiche
    /// supplement whose ids all carry a country prefix (`bl_d1`, `eta_d1`; 536 rows) lists its
    /// sections in the order of the prefixes, each section now by number.
    ///
    /// ## What #645's stratified cut draws
    /// ``RelatedPoolOrdering/stratified`` reads its whole container whatever the order, and takes
    /// one document from each volume in turn, so it reaches the volumes it reached and takes as
    /// many from each. Which of a volume's documents it takes follows this order: the
    /// lowest-numbered first, where it took the first in text order.
    ///
    /// ## What it costs
    /// A query whose rows came off the table's key in this order could stop at its limit; it now
    /// reads every match and sorts. Timed with the `sqlite3` shell on the same index, on the M5
    /// MacBook, after the `COUNT(*)` each query runs first: the capped list for Nixon's NSC Files
    /// (7,069 rows, the largest container) takes 49 ms where it took 3; the Johnson National
    /// Security File (3,911) 40 where it took 31; the `POL` class family (4,556) 41 where it took
    /// 32; decimal file 893.00 (4,470, always read whole) 27 where it took 16; and lot 54 D 270
    /// (1,063), which sorted before, 3 where it took under 1.
    ///
    /// `nonisolated static`, so `ArchivalNeighbourOrderTests` can sort ids by the text the
    /// queries run.
    nonisolated static let relatedDocumentOrderSQL: String = {
        let id = "ds.document_id"
        let letters = "'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-'"
        // What is left of the id after its leading letters, after its first number, and after
        // the letters that follow that number: "73", "", "" for `d73`; "710a-103", "a-103" and
        // "103" for `d710a-103`.
        let fromFirstNumber = "LTRIM(\(id), \(letters))"
        let afterFirstNumber = "LTRIM(\(fromFirstNumber), '0123456789')"
        let fromSecondNumber = "LTRIM(\(afterFirstNumber), \(letters))"
        /// The part of `whole` that comes before `rest`, its tail.
        func head(of whole: String, before rest: String) -> String {
            "SUBSTR(\(whole), 1, LENGTH(\(whole)) - LENGTH(\(rest)))"
        }
        return [
            "ds.volume_id",
            head(of: id, before: fromFirstNumber),
            "CAST(\(fromFirstNumber) AS INTEGER)",
            head(of: afterFirstNumber, before: fromSecondNumber),
            "CAST(\(fromSecondNumber) AS INTEGER)",
            id,
        ].joined(separator: ", ")
    }()

    /// Re-cuts a fetched pool to `limit` by taking one document from each volume in turn.
    ///
    /// Order within a volume is preserved, so the result is deterministic — the queries already
    /// sort by volume and document number (``relatedDocumentOrderSQL``) and this only interleaves
    /// them, so each volume gives its lowest-numbered documents first. A container that spans one
    /// volume comes back unchanged.
    ///
    /// Done in Swift rather than as a SQL window function on purpose. Measured on the owner's
    /// index for #645, full-fetch-plus-Swift versus `ROW_NUMBER()`: decimal 893.00 **25.4 ms vs
    /// 258.3 ms** cold, lot 54D270 1.9 vs 3.3, NSC Files 52.6 vs 52.5 — equal or better
    /// everywhere. A second reason held then and does not now: `relatedByPresidentialLibrary`
    /// planned as a bare index scan with no sort step, and a window function would have added a
    /// co-routine and a temp b-tree. Since #1643 every one of these queries sorts its rows by
    /// document number (``relatedDocumentOrderSQL`` has what that costs), and the comparison with
    /// a window function was not measured again.
    static func stratifyByVolume(_ documents: [RelatedDocument], limit: Int) -> [RelatedDocument] {
        guard limit > 0, documents.count > limit else { return Array(documents.prefix(max(0, limit))) }
        var byVolume: [String: [RelatedDocument]] = [:]
        var volumeOrder: [String] = []
        for document in documents {
            if byVolume[document.volumeId] == nil { volumeOrder.append(document.volumeId) }
            byVolume[document.volumeId, default: []].append(document)
        }
        var result: [RelatedDocument] = []
        result.reserveCapacity(limit)
        var round = 0
        while result.count < limit {
            var placedAny = false
            for volume in volumeOrder where result.count < limit {
                guard let rows = byVolume[volume], round < rows.count else { continue }
                result.append(rows[round])
                placedAny = true
            }
            guard placedAny else { break }
            round += 1
        }
        return result
    }

    /// Shared executor for COUNT + SELECT related-document queries.
    private func runRelatedQuery(
        countSQL: String,
        selectSQL: String,
        countParams: [String],
        selectParams: [String],
        limit: Int,
        ordering: RelatedPoolOrdering = .alphabetical
    ) throws -> (documents: [RelatedDocument], totalCount: Int) {
        // 1. Count
        let totalCount: Int
        let countStmt = try auxPrepare(countSQL)
        defer { sqlite3_finalize(countStmt) }
        for (i, p) in countParams.enumerated() {
            sqlite3_bind_text(countStmt, Int32(i + 1), p, -1, SQLITE_TRANSIENT_IP)
        }
        if sqlite3_step(countStmt) == SQLITE_ROW {
            totalCount = Int(sqlite3_column_int64(countStmt, 0))
        } else {
            totalCount = 0
        }
        guard totalCount > 0 else { return ([], 0) }

        // 2. Fetch
        var docs: [RelatedDocument] = []
        let selectStmt = try auxPrepare(selectSQL)
        defer { sqlite3_finalize(selectStmt) }
        for (i, p) in selectParams.enumerated() {
            sqlite3_bind_text(selectStmt, Int32(i + 1), p, -1, SQLITE_TRANSIENT_IP)
        }
        // A stratified cut has to see the whole container before it can sample it. The set is
        // bounded (the largest is 7,056 rows) and the COUNT(*) above already scanned it.
        let fetchLimit = ordering == .stratified ? Int(Int32.max) : limit
        sqlite3_bind_int64(selectStmt, Int32(selectParams.count + 1), Int64(fetchLimit))
        while sqlite3_step(selectStmt) == SQLITE_ROW {
            let vid   = auxColumnString(selectStmt, 0) ?? ""
            let did   = auxColumnString(selectStmt, 1) ?? ""
            let head  = auxColumnString(selectStmt, 2) ?? did
            let date  = auxColumnString(selectStmt, 3)
            let docNo = auxColumnString(selectStmt, 4)
            let isEd  = sqlite3_column_int(selectStmt, 5) != 0
            guard !vid.isEmpty, !did.isEmpty else { continue }
            docs.append(RelatedDocument(
                volumeId: vid, documentId: did,
                header: head, dateline: date,
                documentNumber: docNo, isEditorialNote: isEd
            ))
        }
        if ordering == .stratified { docs = Self.stratifyByVolume(docs, limit: limit) }
        return (docs, totalCount)
    }

    /// Escapes SQL `LIKE` wildcards (`%`, `_`) and the escape character itself so
    /// corpus text can be embedded in a `LIKE` pattern with `ESCAPE '\'`.
    private static func likeEscaped(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
    }

    /// Whether a volume-source repository string names a presidential library (or an
    /// equivalent manuscript repository) — the gate that routes a volume-level source
    /// entry through the presidential-library match path instead of the record-group
    /// one. Mirrors `SourcesParserDelegate.repoKeywords`' library entries: the
    /// "…Library" names, the Nixon Presidential Materials, and the Hoover Institution.
    public static func isLibraryRepository(_ repository: String) -> Bool {
        let r = repository.lowercased()
        return r.contains("library") || r.contains("nixon") || r.contains("hoover institution")
    }

    /// Extracts a short keyword from a presidential library name for LIKE queries.
    ///
    /// Example: `"Kennedy Library"` → `"Kennedy"`, `"LBJ Library"` → `"LBJ"`
    private static func libraryKeyword(from name: String) -> String {
        let parts = name.components(separatedBy: " ")
        // Skip "Library", "Presidential", "Institution" suffixes
        let skip: Set<String> = ["Library", "Presidential", "Institution", "The"]
        let meaningful = parts.filter { !skip.contains($0) && $0.count > 2 }
        return meaningful.first ?? (parts.first ?? "")
    }

    /// Returns the raw source-note text for a single document from `document_cache`.
    ///
    /// Used by `CollectionEntryInspector` and `CollectionContentResolver` (documented as
    /// `CollectionEditorView` until 2026-08-15, which no longer references it) when the export footnote style is `.sourceNoteOnly`
    /// so the exporter can append the archival provenance note without emitting all
    /// editorial/explanatory footnotes.
    ///
    /// - Returns: The source note string, or `nil` if the document is not indexed or has no note.
    public func fetchDocumentSourceNote(volumeId: String, documentId: String) throws -> String? {
        let sql = """
            SELECT source_note FROM document_cache
            WHERE volume_id = ? AND document_id = ?
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId,   -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return auxColumnString(stmt, 0)
    }

    ///
    /// Documents not present in `document_dates` (e.g. genuinely undated, or
    /// volumes not yet indexed) are absent from the returned dictionary —
    /// callers should treat that as a missing date and sort accordingly.
    ///
    /// - Parameter keys: `(volumeId, documentId)` pairs to look up.
    /// - Returns: Dictionary mapping `"volumeId/documentId"` → date_iso string.
    public func documentDates(
        for keys: [(volumeId: String, documentId: String)]
    ) throws -> [String: String] {
        guard !keys.isEmpty else { return [:] }
        var out: [String: String] = [:]
        // 400 pairs × 2 params/pair = 800 — safely under the SQLite 999-variable cap.
        let chunkSize = 400
        for chunk in stride(from: 0, to: keys.count, by: chunkSize)
                .map({ Array(keys[$0..<min($0 + chunkSize, keys.count)]) }) {
            let valuePlaceholders = chunk.map { _ in "(?, ?)" }.joined(separator: ", ")
            let sql = """
                WITH keys(v, d) AS (VALUES \(valuePlaceholders))
                SELECT dc.volume_id || '/' || dc.document_id, dc.date_iso
                FROM document_dates dc
                JOIN keys ON dc.volume_id = keys.v AND dc.document_id = keys.d
                WHERE dc.date_iso IS NOT NULL
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            for (i, pair) in chunk.enumerated() {
                sqlite3_bind_text(stmt, Int32(2 * i + 1), pair.volumeId,   -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, Int32(2 * i + 2), pair.documentId, -1, SQLITE_TRANSIENT_IP)
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let k = auxColumnString(stmt, 0), let d = auxColumnString(stmt, 1) {
                    out[k] = d
                }
            }
        }
        return out
    }

    private func fetchCache(volumeId: String, documentId: String) throws -> DocumentCacheRow? {
        let sql = """
            SELECT document_number, header, dateline, source_note, body_text,
                   subject_tag_ids, user_tag_ids, summary_text, note_text,
                   is_editorial_note, is_front_matter, despatch_serial
            FROM document_cache WHERE volume_id = ? AND document_id = ?
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return DocumentCacheRow(
            volumeId: volumeId, documentId: documentId,
            documentNumber: auxColumnString(stmt, 0),
            header: auxColumnString(stmt, 1) ?? "",
            dateline: auxColumnString(stmt, 2),
            sourceNote: auxColumnString(stmt, 3),
            bodyText: auxColumnString(stmt, 4) ?? "",
            subjectTagIds: auxColumnString(stmt, 5),
            userTagIds: auxColumnString(stmt, 6),
            summaryText: auxColumnString(stmt, 7),
            noteText: auxColumnString(stmt, 8),
            isEditorialNote: sqlite3_column_int(stmt, 9) != 0,
            isFrontMatter:   sqlite3_column_int(stmt, 10) != 0,
            despatchSerial:  auxColumnString(stmt, 11)
        )
    }

    /// Returns the authoritative printed document number for a single document from the
    /// index (`document_cache.document_number`), or `nil` if the document is unindexed or
    /// genuinely numberless.
    ///
    /// Used by citation surfaces that hold only a `(volumeId, documentId)` — e.g. the macOS
    /// citation popover — so a citation always carries the document number regardless of how
    /// the document was navigated to (a cross-reference tap, say, builds a
    /// `DocumentBrowserEntry` without the number even though the index has it).
    public func documentNumber(volumeId: String, documentId: String) throws -> String? {
        try fetchCache(volumeId: volumeId, documentId: documentId)?.documentNumber
    }

    /// A document's own calendar day as `document_dates` stores it, or `nil` when the document
    /// is not indexed, has no date, or has one coarser than a day (#1407 review, round 1).
    ///
    /// What `DecimalFileSegment.fileYear(from:documentDay:)` checks a date-form file year
    /// against: `relatedByDecimal` reads it for the anchor, and both Source Explorer twins read it
    /// for their basis line and Filing Period row, so the three check one stored day.
    func documentDay(volumeId: String, documentId: String) throws -> DecimalFileSegment.DocumentDay? {
        let stmt = try auxPrepare(
            "SELECT date_iso, date_precision FROM document_dates WHERE volume_id = ? AND document_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt) else { return nil }
        return DecimalFileSegment.DocumentDay(
            iso: auxColumnString(stmt, 0),
            precision: auxColumnString(stmt, 1).flatMap(DatePrecision.init(rawValue:)))
    }

    /// The classification marking the index stores for one document (`document_sources.classification`),
    /// or `nil` when the document has no source row or its row stores none.
    ///
    /// Both Source Explorer twins read it in `load()`, beside ``documentDay(volumeId:documentId:)``,
    /// for the marking a document of the 1932–1954 volumes prints in its opener rather than its note
    /// (index version 72), which the note they are given cannot show. One PRIMARY KEY seek.
    func storedClassification(volumeId: String, documentId: String) throws -> String? {
        let stmt = try auxPrepare(
            "SELECT classification FROM document_sources WHERE volume_id = ? AND document_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard try auxStep(stmt) else { return nil }
        return auxColumnString(stmt, 0)
    }

    /// The classification marking a surface shows for a document: the one its source note prints, read
    /// from the note the surface holds, else the one the index stores (``storedClassification(volumeId:documentId:)``,
    /// `IndexedSearchRow.classification`).
    ///
    /// The note comes first because it is what every surface showed before index version 72, from the
    /// same function the index stores it by, so a document whose note prints a marking shows what it did.
    /// The stored value answers where the note prints none: since 72, the marking the document prints in
    /// its opener, which the volumes covering 1932–1954 use and the note cannot show. No document prints
    /// one in both places, so the two never disagree in the corpus as published; that held again when
    /// the note's reading came to read past sentence 2 (#1856, index version 73). Because the note is
    /// read here, a surface shows a marking the reading newly finds before the index is rebuilt.
    ///
    /// - Parameters:
    ///   - sourceNote: The document's source note as the surface holds it, or `nil`.
    ///   - stored: The value the index stores for the document, or `nil`.
    /// - Returns: The marking ("Secret; Priority"), or `nil` when neither gives one.
    public nonisolated static func classificationMarking(sourceNote: String?, stored: String?) -> String? {
        if let sourceNote, let marking = SourceNoteParser.classificationMarking(fromSourceNote: sourceNote) {
            return marking
        }
        guard let stored, !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return stored
    }

    /// The stored printed document numbers (`document_cache.document_number` — the document
    /// div's trimmed `@n`) for a batch of documents, keyed `"volumeId/documentId"` (#1406).
    ///
    /// The batched sibling of ``documentNumber(volumeId:documentId:)``, for the export paths that
    /// cite many documents at once — a trip packet, a collection's documents, excerpts and
    /// generated blocks. It returns what the index STORES, verbatim: deciding whether that is a
    /// number to cite (`373a`, `ETA–1`) or the editors' bracketed description of an unnumbered
    /// document is `CitableDocumentNumber.resolve`'s job, not this query's (and so is an empty
    /// value, which it treats as no number). A document that is not indexed, or whose number is
    /// NULL, is absent from the result.
    ///
    /// Row-value `IN` over the table's `(volume_id, document_id)` key, 500 keys per statement —
    /// the same shape as ``candidateRecords(forKeys:)``.
    public func documentNumbersByKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: String] {
        guard !docs.isEmpty else { return [:] }
        var result: [String: String] = [:]
        for start in stride(from: 0, to: docs.count, by: 500) {
            let chunk = docs[start..<min(start + 500, docs.count)]
            let placeholders = Array(repeating: "(?, ?)", count: chunk.count)
                .joined(separator: ", ")
            let sql = """
                SELECT volume_id, document_id, document_number
                FROM document_cache
                WHERE (volume_id, document_id) IN (\(placeholders))
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var position: Int32 = 1
            for doc in chunk {
                sqlite3_bind_text(stmt, position, doc.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, position + 1, doc.documentId, -1, SQLITE_TRANSIENT_IP)
                position += 2
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let volumeId = auxColumnString(stmt, 0),
                      let documentId = auxColumnString(stmt, 1),
                      let number = auxColumnString(stmt, 2) else { continue }
                result["\(volumeId)/\(documentId)"] = number
            }
        }
        return result
    }

    /// The stored heading and dateline (`document_cache.header` and `dateline`) for a batch of documents, keyed
    /// `"volumeId/documentId"`: what a Chicago or Turabian note names a document by (L43; `FRUSNoteHead`).
    ///
    /// A collection's citations read the index's two strings for every document they cite, its documents, its
    /// passages' documents, its *See also* targets and its blocks' rows alike, so that one document is cited in one
    /// form wherever it is cited, and a preview capped at its first documents cites the rest as the export does.
    /// A document that is not indexed is absent, and its note begins at its volume.
    ///
    /// Row-value `IN` over the table's `(volume_id, document_id)` key, 500 keys per statement, as
    /// ``documentNumbersByKey(_:)``.
    public func documentHeadingsByKey(
        _ docs: [(volumeId: String, documentId: String)]
    ) throws -> [String: (header: String, dateline: String?)] {
        guard !docs.isEmpty else { return [:] }
        var result: [String: (header: String, dateline: String?)] = [:]
        for start in stride(from: 0, to: docs.count, by: 500) {
            let chunk = docs[start..<min(start + 500, docs.count)]
            let placeholders = Array(repeating: "(?, ?)", count: chunk.count)
                .joined(separator: ", ")
            let sql = """
                SELECT volume_id, document_id, header, dateline
                FROM document_cache
                WHERE (volume_id, document_id) IN (\(placeholders))
                """
            let stmt = try auxPrepare(sql)
            defer { sqlite3_finalize(stmt) }
            var position: Int32 = 1
            for doc in chunk {
                sqlite3_bind_text(stmt, position, doc.volumeId, -1, SQLITE_TRANSIENT_IP)
                sqlite3_bind_text(stmt, position + 1, doc.documentId, -1, SQLITE_TRANSIENT_IP)
                position += 2
            }
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let volumeId = auxColumnString(stmt, 0),
                      let documentId = auxColumnString(stmt, 1) else { continue }
                result["\(volumeId)/\(documentId)"] = (auxColumnString(stmt, 2) ?? "", auxColumnString(stmt, 3))
            }
        }
        return result
    }

    /// Applies column assignments to a single `document_cache` row, skipping the
    /// write entirely when every assigned column already holds its new value.
    ///
    /// The `SET` list is built from `assignments` (column names are compile-time
    /// constants at every call site, never user input). Naming only the columns
    /// being changed matters: the FTS5 sync triggers are `AFTER UPDATE OF <cols>`,
    /// so a summary/note write re-tokenizes only `user_content`, and a tags-only
    /// write touches no FTS5 index at all.
    ///
    /// The value guard (`col IS NOT ?` disjunction — `IS NOT` so NULLs compare
    /// correctly) makes redundant writes match zero rows, so no trigger fires and
    /// no text is re-tokenized. This is what lets the boot-time SwiftData → index
    /// sync replay every stored summary and note each launch at negligible cost:
    /// in the steady state every statement is a no-op.
    ///
    /// Logs a warning when the document is not in the cache at all (the write is
    /// then a no-op, matching the previous fetch-then-update behaviour).
    // MARK: - Classification overrides (#279 / W-4)

    /// Applies the user's document-classification overrides into
    /// `document_cache.is_editorial_note` — the ONE seam every consumer reads live (search
    /// and its type filter, facets, browse, chronology, related documents, cross-references,
    /// the Zotero export), so one pass here honors an override everywhere with no
    /// per-consumer change.
    ///
    /// Value-guarded per row, so the boot replay is nearly free in the steady state; the
    /// column is UNINDEXED in FTS5, so the update fires no trigger and needs none
    /// (`updateCacheColumns` documents the same rule for the summary/note columns). A row
    /// whose volume is not indexed is a SILENT no-op — the override reactivates when the
    /// volume indexes, per the `PersonClusterOverride` rule — so no warning probe here.
    ///
    /// Callers: the launch replay (after the summary/note replay), the per-volume replay
    /// after `indexVolume` completes (a re-index restores the parsed TEI value by design —
    /// the upsert keeps propagating upstream fixes for every non-overridden document — so
    /// the override must be re-asserted), and the override store's persist-and-apply tail.
    /// The override set cached on this actor for the per-volume replay after `indexVolume`
    /// — refreshed by every whole-set `applyClassificationOverrides` call (boot, and the
    /// store's persist-and-apply tail). A synced override arriving from another device
    /// mid-session reaches this cache at the next boot replay.
    private var classificationOverrides: [DocumentClassificationOverrideData] = []

    public func applyClassificationOverrides(
        _ overrides: [DocumentClassificationOverrideData],
        volumeId: String? = nil
    ) throws {
        let relevant: [DocumentClassificationOverrideData]
        if let volumeId {
            relevant = overrides.filter { $0.volumeId == volumeId }
        } else {
            classificationOverrides = overrides
            relevant = overrides
        }
        guard !relevant.isEmpty else { return }
        let sql = """
            UPDATE document_cache SET is_editorial_note = ?
            WHERE volume_id = ? AND document_id = ? AND is_editorial_note != ?
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for override in relevant {
            sqlite3_reset(stmt)
            sqlite3_clear_bindings(stmt)
            sqlite3_bind_int(stmt, 1, override.isEditorialNote ? 1 : 0)
            sqlite3_bind_text(stmt, 2, override.volumeId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(stmt, 3, override.documentId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_int(stmt, 4, override.isEditorialNote ? 1 : 0)
            try auxStep(stmt)
        }
    }

    /// One document's EFFECTIVE editorial-note flag — the indexed value with any override
    /// already applied (the replay writes overrides into the column, so this is one read).
    /// `nil` when the document is not indexed on this device.
    ///
    /// The document views resolve the flag here rather than trusting their in-flight
    /// `DocumentBrowserEntry`, whose `isEditorialNote` defaults to `false` at many
    /// construction sites — so this read also repairs the badge's pre-existing
    /// inconsistency at those sites.
    public func effectiveIsEditorialNote(volumeId: String, documentId: String) throws -> Bool? {
        let stmt = try auxPrepare(
            "SELECT is_editorial_note FROM document_cache WHERE volume_id = ? AND document_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return sqlite3_column_int(stmt, 0) != 0
    }

    /// One document's cached header line, for a human-readable label where only the
    /// `(volumeId, documentId)` anchor is stored (the classification-corrections list).
    /// `nil` when the document is not indexed or its header is empty.
    public func documentHeader(volumeId: String, documentId: String) throws -> String? {
        let stmt = try auxPrepare(
            "SELECT header FROM document_cache WHERE volume_id = ? AND document_id = ?")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_IP)
        guard sqlite3_step(stmt) == SQLITE_ROW,
              let cString = sqlite3_column_text(stmt, 0) else { return nil }
        let header = String(cString: cString).trimmingCharacters(in: .whitespacesAndNewlines)
        return header.isEmpty ? nil : header
    }

    private func updateCacheColumns(
        volumeId: String,
        documentId: String,
        label: String,
        assignments: [(column: String, value: String?)]
    ) throws {
        let setList = assignments.map { "\($0.column) = ?" }.joined(separator: ", ")
        let changedList = assignments.map { "\($0.column) IS NOT ?" }.joined(separator: " OR ")
        let sql = """
            UPDATE document_cache SET \(setList)
            WHERE volume_id = ? AND document_id = ? AND (\(changedList))
            """
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        var bind: Int32 = 1
        for assignment in assignments {
            auxBindOptional(stmt, bind, assignment.value)
            bind += 1
        }
        sqlite3_bind_text(stmt, bind, volumeId, -1, SQLITE_TRANSIENT_IP)
        bind += 1
        sqlite3_bind_text(stmt, bind, documentId, -1, SQLITE_TRANSIENT_IP)
        bind += 1
        for assignment in assignments {
            auxBindOptional(stmt, bind, assignment.value)
            bind += 1
        }
        try auxStep(stmt)

        if sqlite3_changes(auxDb) == 0 {
            // Zero changes means either "already current" (fine, common during the
            // boot sync) or "document not indexed" (worth a warning). Distinguish
            // with a cheap primary-key existence probe.
            let probe = try auxPrepare(
                "SELECT 1 FROM document_cache WHERE volume_id = ? AND document_id = ?")
            defer { sqlite3_finalize(probe) }
            sqlite3_bind_text(probe, 1, volumeId, -1, SQLITE_TRANSIENT_IP)
            sqlite3_bind_text(probe, 2, documentId, -1, SQLITE_TRANSIENT_IP)
            if sqlite3_step(probe) != SQLITE_ROW {
                logger.warning("\(label, privacy: .public): \(volumeId, privacy: .public)/\(documentId, privacy: .public) not in cache")
            }
        }
    }

    // MARK: - Raw SQLite Helpers

    private func inTransaction(_ body: () throws -> Void) throws {
        try auxExec("BEGIN")
        do {
            try body()
            try auxExec("COMMIT")
        } catch {
            try? auxExec("ROLLBACK")
            throw error
        }
    }

    /// Runs `body` inside a `BEGIN`/`COMMIT` unless `externalTx` is `true`,
    /// in which case the caller is responsible for the surrounding transaction.
    ///
    /// Used by `auxInsert*` helpers so they can be called both standalone (with
    /// their own transaction) and from within the single outer transaction in
    /// `storeIndexData` without nesting `BEGIN` inside an active `BEGIN`.
    @inline(__always)
    private func withTransactionIfNeeded(_ externalTx: Bool, body: () throws -> Void) throws {
        if externalTx { try body() }
        else          { try inTransaction(body) }
    }

    private func auxExec(_ sql: String) throws {
        var errmsg: UnsafeMutablePointer<CChar>?
        let rc = sqlite3_exec(auxDb, sql, nil, nil, &errmsg)
        guard rc == SQLITE_OK else {
            let msg = errmsg.map { String(cString: $0) } ?? "unknown"
            sqlite3_free(errmsg)
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
    }

    private func auxPrepare(_ sql: String) throws -> OpaquePointer {
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(auxDb, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            throw IndexingError.sqliteError(code: rc, message: msg)
        }
        if let statementTrace, let text = sqlite3_sql(s) { statementTrace.prepared(String(cString: text)) }
        return s
    }

    @discardableResult
    private func auxStep(_ stmt: OpaquePointer) throws -> Bool {
        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW  { return true  }
        if rc == SQLITE_DONE { return false }
        let msg = auxDb.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
        throw IndexingError.sqliteError(code: rc, message: msg)
    }

    private func auxBindOptional(_ stmt: OpaquePointer, _ col: Int32, _ value: String?) {
        if let v = value { sqlite3_bind_text(stmt, col, v, -1, SQLITE_TRANSIENT_IP) }
        else              { sqlite3_bind_null(stmt, col) }
    }

    private func auxBindOptionalInt(_ stmt: OpaquePointer, _ col: Int32, _ value: Int?) {
        if let v = value { sqlite3_bind_int64(stmt, col, Int64(v)) }
        else             { sqlite3_bind_null(stmt, col) }
    }

    private func auxColumnString(_ stmt: OpaquePointer, _ col: Int32) -> String? {
        guard let ptr = sqlite3_column_text(stmt, col) else { return nil }
        return String(cString: ptr)
    }

    private func auxColumnIntOptional(_ stmt: OpaquePointer, _ col: Int32) -> Int? {
        guard sqlite3_column_type(stmt, col) != SQLITE_NULL else { return nil }
        return Int(sqlite3_column_int64(stmt, col))
    }

    /// Runs a single-column, single-row integer query on the auxiliary connection.
    private func auxScalarInt(_ sql: String) throws -> Int {
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        guard try auxStep(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }
}

// MARK: - Combined Search Types

/// One row from the combined corpus + user-content search query
/// (`IndexingPipeline.searchDocuments`).
///
/// Carries every field `SearchService` needs to build a `SearchResult` — display
/// text, the unstemmed body for snippet generation, the canonical ISO date, and
/// flags — so a search completes in a single SQL round-trip.
public struct IndexedSearchRow: Sendable {
    /// Document identifier (e.g. `"d1"`), unique within its volume.
    public let documentId: String
    /// Volume this document belongs to.
    public let volumeId: String
    /// Printed document number, if present.
    public let documentNumber: String?
    /// Original (unstemmed) document header.
    public let header: String
    /// Original dateline, if present.
    public let dateline: String?
    /// Source note, if present.
    public let sourceNote: String?
    /// Full plain-text body — used by `SearchService` to build context snippets.
    public let bodyText: String
    /// Space-separated subject tag IDs, if any. **Inert since Session 09** (the
    /// document-level subject taxonomy was retired) — non-nil only on rows indexed
    /// before the retirement; new/re-indexed rows are NULL.
    public let subjectTagIds: String?
    /// Space-separated user tag IDs, if any.
    public let userTagIds: String?
    /// Whether this document is a FRUS editorial note.
    public let isEditorialNote: Bool
    /// Whether this document is promoted front matter (preface, introduction, …).
    public let isFrontMatter: Bool
    /// Canonical ISO 8601 date from `document_dates`, if known.
    public let dateISO: String?
    /// BM25 relevance score (lower = more relevant). When the document matched in
    /// both FTS5 tables, this is the better of the two scores.
    public let score: Double
    /// The latest day of the row's date (`document_dates.date_iso_max`), if known (index version
    /// 70). A section's row is dated by the span of its documents, and Search draws the span.
    public var dateISOMax: String? = nil
    /// The row's date precision as stored (`day`, `month`, `year`), if known.
    public var datePrecision: String? = nil
    /// The classification marking the index stores for the document (`document_sources.classification`),
    /// if any: the source note's, or since index version 72 the one its opener prints where the note
    /// prints none. A row shows it through `IndexingPipeline.classificationMarking(sourceNote:stored:)`.
    public var classification: String? = nil
}

/// Structured filters applied inside the SQL of
/// `IndexingPipeline.searchDocuments` / `searchDocumentsCount`.
/// The live-versus-reclaimable split of the search index file.
///
/// Produced by ``IndexingPipeline/indexPageStatistics()``. The distinction matters because the
/// filesystem reports the *file*, which after a few reindexes can be substantially larger than the
/// data inside it — see that method for the measured example.
///
/// Version history:
///   1.0 — build 37: initial implementation
/// How an archival candidate pool is cut down to its limit (#645).
///
/// The archival queries `ORDER BY (volume_id, document_id)` and then `LIMIT`, which for a container
/// larger than the pool keeps whichever documents sort first — an alphabetical accident. That is
/// **correct** for a finding aid, where the list is the collection and there is nothing to be
/// relevant *to*, and wrong for the similarity axis, where the pool exists so the scorers can
/// promote a document the generator ranked low. A scorer can only promote a document that is in
/// the pool.
///
/// Measured on the owner's index: Nixon's NSC Files hold 7,056 documents across 67 volumes, and the
/// first 120 reach **five** of them. Lot 54 D 270 holds 1,063 across 5 volumes, and the first 120
/// are distributed 1 / 24 / 95 / 0 / 0 — the 434 documents in `frus1946v10` are unreachable by any
/// scorer, for any anchor, ever.
///
/// ## Inside a volume (#1643)
/// Both orderings are about VOLUMES: which of them a cut reaches. Inside a volume the queries
/// put documents in number order since #1643 (`IndexingPipeline.relatedDocumentOrderSQL`), where
/// they had them in the text order of their ids, `d292` before `d73`. That changes neither
/// ordering's reach. It changes which of a volume's documents a cut keeps: the lowest-numbered,
/// where it kept the first in text order (`d1`, `d10`, `d100`).
///
/// Version history:
///   1.0 — #645: initial implementation
///   1.1 — 2026-10-12: #1643 — "Inside a volume"; no case and no caller changes
public enum RelatedPoolOrdering: Sendable {

    /// Keep the query's own order: volumes by id, and each volume's documents by number. The
    /// default, and the right answer for every anchorless finding-aid caller.
    case alphabetical

    /// Round-robin across volumes, so the pool is a *representative* slice of the container rather
    /// than its alphabetical head.
    ///
    /// Only `archivalNeighbors(forVolumeId:documentId:)` asks for this — the one path with an
    /// anchor to be relevant to.
    case stratified
}

public struct IndexPageStatistics: Sendable, Equatable {

    /// The whole index file, as the filesystem sees it.
    public let fileBytes: Int

    /// Pages on SQLite's freelist — space a compaction would return to the filesystem.
    public let reclaimableBytes: Int

    /// Pages holding actual data.
    public var liveBytes: Int { max(0, fileBytes - reclaimableBytes) }

    /// Reclaimable space as a fraction of the file, `0...1`. Zero when the file is empty.
    public var reclaimableFraction: Double {
        fileBytes > 0 ? Double(reclaimableBytes) / Double(fileBytes) : 0
    }

    /// Creates the split.
    public init(fileBytes: Int, reclaimableBytes: Int) {
        self.fileBytes = fileBytes
        self.reclaimableBytes = min(max(0, reclaimableBytes), max(0, fileBytes))
    }
}

// MARK: - SearchStatementStop

/// The two moments a search statement reports to `IndexingPipeline`'s test hook (#1680): prepared and
/// bound, before its first step; and run to its end, not stopped by the progress handler.
enum SearchStatementMoment: Sendable {
    /// The statement is prepared and bound, and SQLite has not yet run it.
    case prepared
    /// The statement ran to its end: the progress handler did not stop it.
    case ranToItsEnd
}

/// What stops a search statement when the task running it is cancelled (#1680).
///
/// ## Why
/// A search that a later one replaced used to run its statements to the end, so the search that
/// replaced it waited on the pipeline for all of them: 0.5 to 0.9 s with warm pages at iPhone and
/// iPad's 1,000 rows, 1.0 to 4.1 s at the Mac's 7,500, about 8 s with cold pages and 134 s behind
/// `=government`, measured over a full index (`Planning/Issue-1648-Stopping-A-Replaced-Search-2026-10-15.md`).
/// A cancellation check between `sqlite3_step` calls cannot help, because the first step is most of
/// the work: the ranking pass scores and sorts every match before the first row comes back.
///
/// ## How
/// `auxDb` carries one progress handler, which SQLite calls every ``instructionsBetweenChecks``
/// virtual-machine instructions while a statement runs. It stops the statement, which then returns
/// `SQLITE_INTERRUPT`, only when both hold:
/// - the statement runs inside ``isArmed``, which `IndexingPipeline.stoppingWhenCancelled(_:)` binds
///   around `searchDocuments`' and `searchDocumentsCount`'s own statement, and nothing else binds;
/// - the task that runs it is cancelled.
///
/// A statement that ends before the handler's next call, one too short to reach it or one cancelled
/// in its last stretch, is not stopped; `stoppingWhenCancelled(_:)` drops its answer instead.
///
/// The arming is a task-local value rather than a flag on the pipeline because a handler belongs to
/// a connection, not to a statement. The pipeline's `nonisolated` reads step on this connection from
/// other threads, and indexing writes on it from the actor; none of them may be stopped by a
/// search's cancellation. A task-local is read in the context of whatever is stepping, so any other
/// statement, in another task or in none, finds it unset. Measured over the full index on a
/// connection opened as this one is: an armed statement stopped within 0.3 to 1.5 ms of its task's
/// cancellation (2 to 13 ms inside an exact-word filter, whose one function call can take that long);
/// the same statement unarmed in a cancelled task, and on a thread outside any task, ran to its end;
/// and the handler cost nothing measurable.
///
/// A connection has one progress handler, and registering another replaces this one, silently ending
/// the stop. Register no other on `auxDb`.
///
/// Version history:
///   1.0 — #1680: initial implementation
enum SearchStatementStop {

    /// Whether the statement now running on this task may be stopped by its cancellation. Bound only
    /// by `IndexingPipeline.stoppingWhenCancelled(_:)`.
    @TaskLocal static var isArmed = false

    /// How many virtual-machine instructions SQLite runs between two calls of the handler: about one
    /// call every 33 µs in a common word's ranking pass, measured, at no measurable cost.
    static let instructionsBetweenChecks: Int32 = 1_000

    /// Registers the handler on `handle`. Called once, where the pipeline opens its connection, for
    /// the read-write open and the read-only one alike.
    static func install(on handle: OpaquePointer) {
        sqlite3_progress_handler(handle, instructionsBetweenChecks, { _ in
            SearchStatementStop.isArmed && Task.isCancelled ? 1 : 0
        }, nil)
    }
}

/// The statements a pipeline prepared and ran while a test traced it
/// (`IndexingPipeline.setStatementTraceForTesting(_:)`, S17a): each as SQLite expanded it with its bound
/// values, in the order they began. A statement SQLite runs inside another, as FTS5 runs its own, was not
/// prepared by the pipeline, and is left out.
final class StatementTraceForTesting: @unchecked Sendable {
    private let lock = NSLock()
    private var preparedText: Set<String> = []
    private var ran: [String] = []

    /// The statements, as they ran.
    var statements: [String] {
        lock.lock()
        defer { lock.unlock() }
        return ran
    }

    /// Notes a statement the pipeline prepared, by its text.
    func prepared(_ sql: String) {
        lock.lock()
        defer { lock.unlock() }
        preparedText.insert(sql)
    }

    /// Records a statement that began, if the pipeline prepared one of its text.
    func began(_ sql: String, expanded: String) {
        lock.lock()
        defer { lock.unlock() }
        if preparedText.contains(sql) { ran.append(expanded) }
    }
}

// MARK: - ParseWorkTally

/// What a volume's parse spent on two costs of a re-index (L91, #2118), counted for a test: the source
/// notes `SourceNoteParser` read, the `xs:dateTime` values the date rule read through a formatter
/// (`IndexingPipeline.isoInstant`), and the formatters built to read them.
///
/// A test binds one with `ParseWorkTally.$current.withValue(_:operation:)` around an index of a volume.
/// Nothing else binds one, so a parse no test watches reads a task-local for each note and value and
/// counts nothing. A volume's parse runs in the task that indexes it (`indexVolume(_:)`) or in a child
/// of that task (`indexAllVolumes()`'s group), and both read the value bound there.
///
/// Version history:
///   1.0 — L91 (#2118): initial implementation
final class ParseWorkTally: @unchecked Sendable {

    /// The tally the current task counts into, when a test bound one.
    @TaskLocal static var current: ParseWorkTally?

    /// Guards the counts: `indexAllVolumes()` parses its volumes in child tasks, at once on the Mac.
    private let lock = NSLock()
    private var notes = 0
    private var instants = 0
    private var formatters = 0

    /// The source notes parsed with `SourceNoteParser`.
    var sourceNotesParsed: Int { locked { notes } }
    /// The values the date rule read through a formatter.
    var instantsRead: Int { locked { instants } }
    /// The `ISO8601DateFormatter`s built to read them.
    var formattersBuilt: Int { locked { formatters } }

    /// Counts a source note parsed.
    func countSourceNoteParsed() { locked { notes += 1 } }
    /// Counts a value the date rule read through a formatter.
    func countInstantRead() { locked { instants += 1 } }
    /// Counts a formatter built for the date rule.
    func countFormatterBuilt() { locked { formatters += 1 } }

    /// `body`, run holding the lock.
    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }
}

// MARK: - ISOInstantReader

/// The two formatters the date rule reads an `xs:dateTime` with (`IndexingPipeline.isoInstant`),
/// built once for the process (L91, #2118).
///
/// Until L91 the rule built an `ISO8601DateFormatter` for each value it read, twice for most
/// documents, which was 14% of a volume's parse. Measured on the M5 MacBook Air over the 309,447
/// distinct values the corpus's dated attributes hold, a read took 127 µs through a new formatter
/// and 47 µs through a kept one, which answered every value as the new one did. A kept formatter
/// still costs that much because Foundation copies its ICU formatter for each parse.
///
/// `Date.ISO8601FormatStyle`, which is `Sendable`, read the same values in 0.6 µs, but not as this
/// rule reads them. It refused the one value the corpus pads with spaces, a chapter's, which the
/// parser does not hand the rule; and outside the corpus it read a 60th second, which the formatter
/// refuses, and rounded a fraction finer than a millisecond otherwise. The formatters read as the
/// rule always has, by construction, so the rule keeps them, by L91's choice.
///
/// One reader serves every parse, and the Mac parses four volumes at once, so it reads behind a
/// lock: `ISO8601DateFormatter` documents no thread safety, as `DateFormatter` does. Neither
/// formatter's options change after it is built.
///
/// Version history:
///   1.0 — L91 (#2118): initial implementation
final class ISOInstantReader: @unchecked Sendable {

    /// The one reader every parse shares.
    static let shared = ISOInstantReader()

    /// Guards both formatters.
    private let lock = NSLock()
    /// Reads a value with whole seconds and an offset: `1962-10-22T00:17:00-04:00`, `…T05:17:00Z`.
    private let wholeSeconds: ISO8601DateFormatter
    /// Reads one with fractional seconds: `1962-10-22T05:17:00.250Z`.
    private let fractionalSeconds: ISO8601DateFormatter

    private init() {
        wholeSeconds = Self.formatter([.withInternetDateTime])
        fractionalSeconds = Self.formatter([.withInternetDateTime, .withFractionalSeconds])
    }

    /// A formatter with `options`, counted for a test (`ParseWorkTally`).
    private static func formatter(_ options: ISO8601DateFormatter.Options) -> ISO8601DateFormatter {
        ParseWorkTally.current?.countFormatterBuilt()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = options
        return formatter
    }

    /// The instant `raw` names, read with whole seconds and then with fractional seconds, as the
    /// rule read it with one formatter whose options it changed between the two; `nil` when
    /// neither reads it.
    func instant(_ raw: String) -> Date? {
        lock.lock()
        defer { lock.unlock() }
        return wholeSeconds.date(from: raw) ?? fractionalSeconds.date(from: raw)
    }
}

// MARK: - SearchUserSource

/// Where a search reads its user half (FRUS Explorer Light, S17a): the notes and summaries its words
/// match, the tags its filter, its rows and its tag counts read, and the notes' and summaries' text its
/// exact-word filter reads.
///
/// The app keeps that half in the index beside the corpus, in `user_content` and in `document_cache`'s
/// `summary_text`, `note_text` and `user_tag_ids`, which its writers keep level with its store. A host
/// that serves one index to many researchers keeps each one's half in a store of its own and attaches
/// it to the index's connection (`IndexingPipeline(readingIndexAt:fts5Store:resources:volumesDirectory:userStore:)`),
/// where each search reads one user's rows of it. Either way the corpus half is the index's.
///
/// Version history:
///   1.0 — FRUS Explorer Light S17a: initial implementation
public enum SearchUserSource: Sendable, Hashable {

    /// The index's own `user_content` table and `document_cache` columns: the app's search, whose
    /// statements are the same text as before this type existed. The default everywhere.
    case index

    /// One user's rows of the store attached as `IndexingPipeline.attachedUserStoreSchema`, each joined
    /// to the index's row of the same `(volume_id, document_id)`:
    /// - `user_search`, an FTS5 table whose indexed columns are `user_content`'s, `summary_text` and
    ///   `note_text`, with the corpus's tokenizer, beside `user_id`, `volume_id` and `document_id`,
    ///   unindexed: one row of a user's text for each document, the text the app's writers put in the
    ///   index's columns;
    /// - `tag_assignments`, a table of `user_id`, `volume_id`, `document_id` and `tag_id`: one row for
    ///   each tag a user put on a document, as the app's `DocumentTagAssignment`.
    case attachedStore(userId: String)
}

public struct SearchSQLFilters: Sendable {
    /// Restrict results to these volume IDs. `nil` (or empty) = all volumes.
    public var volumeIds: [String]?
    /// Restrict results to this explicit set of `"volumeId/documentId"` keys (Project History
    /// scope, #377 Phase 2). `nil` (or empty) = no document-set restriction.
    public var documentIds: [String]?

    /// Restrict results to documents carrying this subject bucket — a position in
    /// ``SubjectBucketVocabulary`` (#308 subject results facet).
    ///
    /// ## Why this is a filter field and not a `documentIds` list
    /// Every other facet narrows through a field that already existed, and this one deliberately
    /// does not. Resolving a bucket to its documents and passing them as `documentIds` would work
    /// on paper and has a hard cliff: the largest bucket holds 65,958 documents, `documentIds`
    /// binds one SQL parameter per id, and SQLite's `SQLITE_MAX_VARIABLE_NUMBER` is 32,766. The
    /// failure would appear only on broad searches over big buckets — the exact case the facet is
    /// for. As a predicate it is one integer, whatever the bucket's size.
    public var subjectBucket: Int?

    /// Restrict to documents carrying this subject — a position in the artifact's vocabulary,
    /// already resolved from `SearchParameters.subjectRef` by `SearchService.makeFilters` (#1022).
    /// `-1` matches nothing, which is what a retired ref resolves to.
    public var subjectRef: Int?

    /// **Exclude** this explicit set of `"volumeId/documentId"` keys (Project Focus "only new"
    /// option, #377 Phase 2b). `nil` (or empty) = exclude nothing.
    public var excludeDocumentIds: [String]?
    /// Restrict results to documents whose date range overlaps this range.
    /// Undated documents are excluded when non-nil.
    public var dateRange: DateRange?
    /// Restrict results to documents whose **start year** is one of these (#775).
    ///
    /// `nil` = no year gate. An **empty array matches nothing** — see the predicate in
    /// `filterConditions` for why this convention and not `volumeIds`'.
    public var yearKeys: [String]?
    /// When `false`, front-matter documents are excluded.
    public var includeFrontMatter: Bool
    /// Restrict results to documents mentioning this person ref.
    public var personRef: String?
    /// Restrict results to documents mentioning any member of this person rollup (cross-corpus).
    public var personRollupId: Int?
    /// Subject tag IDs. **Inert since Session 09** — the document-level subject
    /// taxonomy was retired, so these no longer contribute a WHERE condition; the
    /// field survives for `SearchParameters`/`SavedSearch` plumbing stability.
    public var subjectTagIds: [String]
    /// User tag IDs that must all be present (AND).
    public var userTagIds: [String]
    /// Editorial-note / primary-document type filter.
    public var documentTypeFilter: DocumentTypeFilter

    /// Words the researcher marked exact with `=`, which must appear **literally** —
    /// not merely as a stem-mate — in at least one searched column (Q-3b).
    ///
    /// The stemmed MATCH has already narrowed the candidate set to a superset of these,
    /// so this is a post-filter, applied in SQL rather than in Swift precisely so that
    /// `searchDocumentsCount` sees it too. A count that ignored it would be a silent lie
    /// about a number the researcher is about to publish.
    public var exactTerms: [String]

    /// The `document_cache` columns the query actually searched, which are the columns
    /// an exact term may satisfy.
    ///
    /// Scope-dependent: a search with summaries off must not be rescued by a literal
    /// match inside a summary the query never looked at.
    public var exactColumns: [String]

    /// Where the user half is read: the notes and summaries the search's words match, the tags
    /// `userTagIds` and a row name, and the user's columns among `exactColumns` (S17a). Not a filter
    /// itself: it decides where the filters on the user half look. `.index` by default, as the app reads.
    public var userSource: SearchUserSource

    public init(
        volumeIds: [String]? = nil,
        documentIds: [String]? = nil,
        subjectBucket: Int? = nil,
        subjectRef: Int? = nil,
        excludeDocumentIds: [String]? = nil,
        dateRange: DateRange? = nil,
        yearKeys: [String]? = nil,
        includeFrontMatter: Bool = true,
        personRef: String? = nil,
        personRollupId: Int? = nil,
        subjectTagIds: [String] = [],
        userTagIds: [String] = [],
        documentTypeFilter: DocumentTypeFilter = .all,
        exactTerms: [String] = [],
        exactColumns: [String] = [],
        userSource: SearchUserSource = .index
    ) {
        self.volumeIds = volumeIds
        self.documentIds = documentIds
        self.subjectBucket = subjectBucket
        self.subjectRef = subjectRef
        self.excludeDocumentIds = excludeDocumentIds
        self.dateRange = dateRange
        self.yearKeys = yearKeys
        self.includeFrontMatter = includeFrontMatter
        self.personRef = personRef
        self.personRollupId = personRollupId
        self.subjectTagIds = subjectTagIds
        self.userTagIds = userTagIds
        self.documentTypeFilter = documentTypeFilter
        self.exactTerms = exactTerms
        self.exactColumns = exactColumns
        self.userSource = userSource
    }
}

// MARK: - Private Data Structures

private struct DocumentSourceRow: Sendable {
    let volumeId: String
    let documentId: String
    let repository: String?
    let recordGroup: String?
    let lotFile: String?
    let seriesName: String?
    let citationEra: String
    let rawText: String
    /// Classification markings the source note prints (frus-sources sentence model), e.g.
    /// `"Secret; Nodis"`: its first sentence after the citation that passes the marking gates
    /// (`SourceNoteParser.classificationMarking(fromSourceNote:)`, which reads past sentence 2
    /// since index version 73), else, since 72, the marking the document prints in its opener.
    /// `nil` when neither gives one.
    var classification: String? = nil
    /// Canonical compact lot key (`SourceNoteParser.lotFileNorm`, e.g. `"64D199"`),
    /// set for lot-bearing rows only (Source Explorer Phase 2; the Phase 3 matcher
    /// reads it for single-equality neighbor lookups).
    var lotFileNorm: String? = nil
    /// Canonical decimal / subject-numeric class location
    /// (`SourceNoteParser.decimalClassKey`, e.g. `"POL 27 ARAB-ISR"`, `"788.5"`), set
    /// for central-files-shaped citations only — the same normal form
    /// `volume_sources.decimal_class` stores, so front-matter class leaves resolve
    /// neighbors with an indexed lookup (Source Explorer Phase 3 verification).
    var decimalClass: String? = nil
    /// Canonical CIA Job key (`SourceNoteParser.jobNumberNorm`, e.g. `"79R01012A"`), set for
    /// `.ciaCollection` rows only (#808). The corpus spells one job up to four dash-split
    /// ways; this is the column the neighbour join lands on, because `lot_file` holds the
    /// RAW spelling by design and a raw join returns a fraction of each collection.
    var jobNumberNorm: String? = nil
}

private struct VolumeSourceRow: Sendable {
    let volumeId: String
    let repository: String?
    let recordGroup: String?
    let lotFile: String?
    /// Canonical compact lot key (`SourceNoteParser.lotFileNorm`), matching
    /// `document_sources.lot_file_norm`.
    let lotFileNorm: String?
    let seriesName: String?
    /// Decimal / subject-numeric class-leaf location key (doc-side verbatim normal form).
    let decimalClass: String?
    /// The raw CIA Job number (#733), formatting and dash variant preserved.
    let jobNumber: String?
    /// Canonical compact job key (`SourceNoteParser.jobNumberNorm`). Deliberately its own
    /// column rather than `lot_file_norm`: a job number is not a lot key, and `lot_file_norm`
    /// is what the bundled lot resolver looks up.
    let jobNumberNorm: String?
    let entryText: String
    let kind: String
    let depth: Int
    let isHeading: Bool
    let sortOrder: Int
    /// The editors' description of this collection, where the encoding separates the two
    /// (#668). See `VolumeSourceEntry.note`.
    let note: String?
}

private struct VolumeIndexData: Sendable {
    let volumeId: String
    let crossReferences: [CrossReferenceRow]
    let pageRanges: [PageRangeRow]
    let documentDates: [DocumentDateRow]
    let documentCache: [DocumentCacheRow]
    /// R-5 P1: the per-document hashes the store pass compares against the previous index.
    var documentRevisions: [DocumentRevisionRow] = []
    let personMentions: [PersonMentionRow]
    /// Decision 172, index version 76: each document's linked terms, with the parts that link each
    /// (decision 188), stored as `term_mentions`.
    let termMentions: [TermMentionRow]
    /// F7, index version 76: the page each division begins on, stored as `division_start_pages`.
    let divisionStartPages: [DivisionStartPageRow]
    /// #2075, index version 77: what holds each page break the page index cannot name by its
    /// number, stored as `page_break_holders`.
    let pageBreakHolders: [PageBreakHolderRow]
    let persons: [PersonRow]
    /// The volumes whose persons lists this volume's refs point into — non-empty only when the
    /// volume parsed no list of its own (`parseAndExtract`). Stored as `person_list_sources`.
    let personListSources: [String]
    let terms: [TermRow]
    let documentSources: [DocumentSourceRow]
    let externalCitations: [ExternalCitationRow]
    let volumeSources: [VolumeSourceRow]
    /// JSON-encoded `VolumeStructure` for the Browser cache, or `nil` if encoding failed.
    let structureJSON: String?
    /// The file the volume was indexed from (#1909), stored with `structureJSON` on the row that
    /// records the pass finished.
    let file: IndexedVolumeFile
}

/// The file a volume was indexed from: the git blob SHA-1 of the bytes its store pass parsed, and
/// how many there were (#1909, index version 75).
///
/// Kept on the volume's `volume_structures` row, as `file_blob_sha1` and `file_size_bytes`. That
/// row is the record that the volume's last store pass finished (#1566): the pass removes it before
/// it writes anything and writes it, with this record, last. So a record names the file of a pass
/// that finished, a pass cut short leaves none, re-indexing the volume replaces it, and removing
/// the volume removes it. An index from before version 75 holds none.
///
/// `blobSHA1` is `VolumeUpdateChecker.gitBlobSHA1(for:)` of those bytes: the form GitHub's contents
/// API reports for a file in a repository, and what the corrections check computes for a file on
/// disk. So a host that hashes a TEI file the same way can tell, without parsing it, whether it is
/// the file an index was built from: FRUS Explorer Light's import of an export re-parses only the
/// volumes whose file differs. A volume with no record is compared as one whose file differs.
///
/// Read with `IndexingPipeline.indexedVolumeFiles()` and `indexedVolumeFile(forVolumeId:)`, through
/// any of the pipeline's opens.
///
/// Version history:
///   1.0 — 2026-11-17 (#1909): initial implementation
public struct IndexedVolumeFile: Sendable, Equatable, Hashable {
    /// The volume's id.
    public let volumeId: String
    /// The git blob SHA-1 of the bytes the volume was indexed from, as 40 lowercase hexadecimal
    /// digits.
    public let blobSHA1: String
    /// How many bytes the volume was indexed from: the file's size.
    public let sizeBytes: Int

    /// A record of the file `volumeId` was indexed from.
    public init(volumeId: String, blobSHA1: String, sizeBytes: Int) {
        self.volumeId = volumeId
        self.blobSHA1 = blobSHA1
        self.sizeBytes = sizeBytes
    }
}

/// One archival unit a document's footnote points at, as a reader sees it (#784).
///
/// The public read shape of `external_citations`. It carries no document counts and joins to no
/// provenance figure on purpose: a citation here means an editor *mentioned* an archive, and the
/// moment that is added to a "documents from this collection" total the two claims are one wrong
/// number — which is precisely what #783 removed.
public struct ExternalCitation: Sendable, Equatable, Identifiable {
    /// `"lotFile"`, `"presidentialLibrary"`, `"centralFileClass"` (#834) — a decimal class, or from
    /// index version 76 a subject-numeric file of 1963–73, which ``decimalClass``'s form tells
    /// apart — or, from version 76, `"centralForeignPolicyFile"` (decision 191).
    public let anchor: String
    /// The repository, when the citation names one.
    public let repository: String?
    /// The collection within that repository.
    public let collection: String?
    /// The lot number as printed.
    public let lotFile: String?
    /// Canonical compact lot key, matching `document_sources.lot_file_norm`.
    public let lotFileNorm: String?
    /// Box or folder inside the unit.
    public let fileId: String?
    /// Whether an `Ibid.` supplied the unit.
    public let inherited: Bool
    /// The clause the citation was read from.
    public let rawText: String
    /// Which body footnote of the document carried it, from zero.
    ///
    /// A reading POSITION among the notes the harvest keeps, which is not the number the volume
    /// printed — see `noteLabel`.
    public let noteOrdinal: Int
    /// The central-file class named, for a `centralFileClass` citation (#834) — `763.72`, or from
    /// index version 76 a subject-numeric designator, `POL 27 VIET S` (decision 191).
    /// `CollectionKeying.isSubjectNumericClass` tells the two filing systems apart.
    public let decimalClass: String?
    /// The label the VOLUME printed for the citing note — the trimmed `@n`, `nil` when the volume
    /// printed none (#1322).
    ///
    /// Three things a caller must know. It is **not** derivable from `noteOrdinal`: measured over
    /// the corpus, `noteOrdinal + 1` equals the printed label for 92,275 of 469,188 body notes,
    /// because numbering runs chapter-continuously in pre-1950 volumes, restarts inside
    /// attachments, and is sometimes a symbol (`*`, `†`). It is **not unique** within a document —
    /// 6,912 documents repeat a label among their body notes — so it says what the page shows,
    /// never which note. And `nil` carries two meanings: the volume printed no number, or the row
    /// was written before index v53 and has not been re-parsed.
    public let noteLabel: String?
    /// Which citation within its note this is, from zero — the `citation_index` column (#1390).
    ///
    /// A note may name several units, and it may name the SAME unit twice: `frus1952-54v02p1`
    /// d41's footnote 2 cites lot 66 D 95 in two separate parentheticals ("Record of Actions",
    /// "NSC Record of Actions"). None of the fields `id` was built from before #1390 — the note
    /// and the unit — tells those two apart. Their `rawText` does, but a clause is no key: a note
    /// can repeat one word for word (`frus1952-54v04` d90's footnote 1 cites "S/S–OCB files, lot
    /// 62 D 430, “Rio Conference”" twice), and only this index separates those. The column has
    /// been stored since #784, as part of the table's primary key; neither reader selected it
    /// until #1390, so reading it needs no index bump.
    public let citationIndex: Int

    /// Unique within one document's list.
    ///
    /// **`citationIndex` is what makes it unique (#1390).** `(noteOrdinal, citationIndex)` is the
    /// table's primary key within a document, so two rows read from the index can never share it.
    /// Before #1390 the id was the note plus the unit fields, and two citations of one lot in one
    /// note — d41's footnote 2 — produced the same string: duplicate `Identifiable` keys, which a
    /// `ForEach` warns about and SwiftUI does not promise to draw as separate rows. The Mac's
    /// `VStack` drew d41's two rows; the iOS Source Explorer is a `Form`, where a duplicate can show
    /// as a missing row instead. This comment used to call that id "stable within one document's
    /// list"; it was stable and not unique.
    ///
    /// The unit fields stay in the key for citations built in memory rather than read from the
    /// index, whose `citationIndex` defaults to zero: without them two such citations of different
    /// units in one note — two central-file classes, say, which carry no lot and share a repository —
    /// would collide again. `decimalClass` in particular must stay, for that reason. No app code
    /// builds a citation in memory today — both index readers pass the stored column — so this is
    /// a guard for tests and for the next caller, and `ExternalCitationTests`'
    /// `unitFieldsSeparateCitationsBuiltInMemory` pins each of the four fields.
    public var id: String {
        "\(noteOrdinal)|\(citationIndex)|\(lotFileNorm ?? "")|\(repository ?? "")|\(collection ?? "")|\(decimalClass ?? "")"
    }

    /// The unit's display label — the lot number, or the collection under its repository.
    public var displayLabel: String {
        // The class first: a class row's `repository` is "Department of State" like every lot's, so
        // falling through would label `763.72` as the department and lose the only identifying
        // thing about it.
        if let decimalClass, !decimalClass.isEmpty { return decimalClass }
        if let lotFile, !lotFile.isEmpty { return "Lot \(lotFile)" }
        // Decision 191: the file's own name, which the row keeps out of `collection` so that no
        // authority join can claim it; its film number is `fileId`, drawn beside it.
        if anchor == FootnoteArchivalCitation.Anchor.centralForeignPolicyFile.rawValue {
            return Self.centralForeignPolicyFileName
        }
        let parts = [repository, collection].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? rawText : parts.joined(separator: ", ")
    }

    /// The Central Foreign Policy File's name, as its citations print it: the label of a
    /// `centralForeignPolicyFile` row (decision 191). A proper name, like a row's repository.
    public static let centralForeignPolicyFileName = "Central Foreign Policy File"

    /// The anchors the Archives Visit packet's pointed-at channel leaves out: from index version 76 the
    /// Central Foreign Policy File (decision 191), whose rows name no collection and would all key to
    /// one "Department of State" target. The central-file class, deferred by #784's own scope, was left
    /// out too until L63 (decision 235), and is a target now, keyed as a source note's class is.
    /// `TripPacketBuilder`, the plan editor's per-seed counts, Source Explorer's Add to Archives Visit
    /// (`SourceExplorerResolution.packetPointers`) and `IndexingPipeline.externalCitationSparsity()` read
    /// the channel through this one list, so the packet, its counts and its sparsity caption describe
    /// the same citations.
    public static let anchorsOutsideThePacket = ["centralForeignPolicyFile"]

    /// Whether the Archives Visit packet's pointed-at channel takes this citation: a lot, a library or
    /// a central-file class one (``anchorsOutsideThePacket``).
    public var isInPacketChannel: Bool { !Self.anchorsOutsideThePacket.contains(anchor) }

    /// Creates a citation.
    ///
    /// `citationIndex` defaults to zero for citations built in memory; both index readers pass the
    /// stored column.
    public init(anchor: String, repository: String?, collection: String?, lotFile: String?,
                lotFileNorm: String?, fileId: String?, inherited: Bool, rawText: String,
                noteOrdinal: Int, decimalClass: String? = nil, noteLabel: String? = nil,
                citationIndex: Int = 0) {
        self.anchor = anchor
        self.repository = repository
        self.collection = collection
        self.lotFile = lotFile
        self.lotFileNorm = lotFileNorm
        self.fileId = fileId
        self.inherited = inherited
        self.rawText = rawText
        self.noteOrdinal = noteOrdinal
        self.decimalClass = decimalClass
        self.noteLabel = noteLabel
        self.citationIndex = citationIndex
    }
}

/// One archival unit an editorial footnote points at — a row of `external_citations` (#784).
///
/// Deliberately **not** a `DocumentSourceRow`: that type is one-per-document and means *where this
/// document came from*. This means *where the editor said something else lives*, there may be many
/// per document, and it must never be counted as provenance.
private struct ExternalCitationRow: Sendable {
    let volumeId: String
    let documentId: String
    /// Position of the citing note among the document's body footnotes, from zero.
    let noteOrdinal: Int
    /// The label the VOLUME printed for that note, or `nil` when it printed none (#1322).
    ///
    /// Not derivable from `noteOrdinal`: the two are different numbering systems, and the
    /// difference between them varies by volume, by document and within a document.
    let noteLabel: String?
    /// Position of this citation within that note, from zero — a note may name several units.
    let citationIndex: Int
    /// `FootnoteArchivalCitation.Anchor.rawValue`.
    let anchor: String
    let repository: String?
    let collection: String?
    let lotFile: String?
    /// Canonical compact lot key (`SourceNoteParser.lotFileNorm`), matching
    /// `document_sources.lot_file_norm` so both tables answer on one key.
    let lotFileNorm: String?
    /// Box or folder inside the unit, when the footnote named one.
    let fileId: String?
    /// Whether an `Ibid.` supplied the unit rather than a phrase in this clause.
    let inherited: Bool
    /// The clause the citation was read from — the sentence a reader wants to see.
    let rawText: String
    /// The central-file class this citation names (#834), when it names one — `763.72`. Mutually
    /// exclusive with the unit columns in practice: a row is either a lot/library citation or a
    /// class one, distinguished by `anchor`.
    let decimalClass: String?
}

private struct PersonMentionRow: Sendable {
    let volumeId: String
    let documentId: String
    let personRef: String
}

/// One `division_start_pages` row: the page a division begins on (F7, index version 76).
private struct DivisionStartPageRow: Sendable {
    let volumeId: String
    /// The division's `xml:id`.
    let divisionId: String
    /// Its place among the volume's divisions, in the order they open.
    let order: Int
    /// The page, numbered as `page_ranges` numbers one (``IndexingPipeline/pageRangeRow(volumeId:documentId:pageNumber:isStart:)``).
    let page: PageRangeRow
}

/// One `page_break_holders` row: a page break the page index cannot name by its number, and what
/// holds it (#2075, index version 77).
private struct PageBreakHolderRow: Sendable {
    let volumeId: String
    /// The break's `xml:id`, or `""`.
    let pageId: String
    /// The division, document or editorial note that holds it.
    let holderId: String
    /// Its place among the volume's recorded breaks, in the order the volume prints them.
    let order: Int
    /// The page, numbered as `page_ranges` numbers one (``IndexingPipeline/pageRangeRow(volumeId:documentId:pageNumber:isStart:)``).
    let page: PageRangeRow
}

/// One `term_mentions` row: a document that links a term of its volume's list (decision 172).
private struct TermMentionRow: Sendable {
    let volumeId: String
    let documentId: String
    /// The term's id in the volume's list (`terms.ref`), as ``IndexingPipeline/normalizeTermRef(_:)`` reads it.
    let termRef: String
    /// The parts of the document that link it, OR'd together (decision 188).
    let parts: TermMentionParts
}

private struct PersonRow: Sendable {
    let volumeId: String
    let ref: String
    let name: String
    let description: String?
    let role: String?
    let startYear: Int?
    let endYear: Int?
}

/// Aggregated metadata for one person-rollup row, computed from a cluster's members (Phase 2).
private struct RollupAggregate {
    let canonicalName: String
    let namekey: String
    let description: String?
    let role: String?
    let startYear: Int?
    let endYear: Int?
    let volumeCount: Int
}


extension IndexingPipeline {

    /// Corpus-wide glossary lookup (#265).
    ///
    /// - Parameters:
    ///   - query: A term or fragment. Empty returns the most widely defined terms, which is what
    ///     makes the surface useful before the user has typed anything.
    ///   - limit: Maximum terms returned.
    /// - Returns: Matching terms, each with its distinct definitions.
    ///
    /// Ranking puts an **exact match first**, then prefix matches, then contains — someone typing
    /// "NSC" wants NSC, not "NSC Action No." above it. Within a rank, terms that more volumes
    /// define come first, because breadth is the best available proxy for "this is the one you
    /// meant" in a glossary with no frequency data of its own.
    ///
    /// **One row per glossary entry, counted in Swift (#1582).** Every figure the sheet prints is a
    /// number of VOLUMES, and a term's volumes can be counted once across its wordings only from
    /// the volumes themselves. Until #1582 the SQL grouped by `(term, definition)` and handed back
    /// a count per wording, from which no per-term count can be recovered: `assemble` used the
    /// widest wording's, which read 82 for `EUR` where 231 volumes define it.
    public func glossaryLookup(query: String, limit: Int = 60) async throws -> [GlossaryEntry] {
        let trimmed = Self.collapsingXMLWhitespace(query)
        let sql: String
        var binds: [String] = []
        if trimmed.isEmpty {
            sql = "SELECT term, definition, volume_id FROM terms"
        } else {
            // LIKE is case-insensitive for ASCII in SQLite, which is what an abbreviation lookup
            // needs (`nsc` finds `NSC`). Each space in the query matches any run of characters,
            // because a stored term keeps the line break and indentation of its TEI source where
            // the reader types one space; `assemble` then keeps only the terms that hold the query
            // as typed.
            sql = """
                SELECT term, definition, volume_id
                FROM terms WHERE term LIKE ? ESCAPE '\\'
                """
            binds = ["%" + trimmed.split(separator: " ").map { Self.escapeLike(String($0)) }
                .joined(separator: "%") + "%"]
        }
        let stmt = try auxPrepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (i, value) in binds.enumerated() {
            sqlite3_bind_text(stmt, Int32(i + 1), value, -1, SQLITE_TRANSIENT_IP)
        }
        var rows: [(term: String, definition: String, volume: String)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append((
                auxColumnString(stmt, 0) ?? "",
                auxColumnString(stmt, 1) ?? "",
                auxColumnString(stmt, 2) ?? ""
            ))
        }
        return Self.assemble(rows: rows, query: trimmed, limit: limit)
    }

    /// Escapes LIKE wildcards so a user typing `%` searches for a percent sign.
    static func escapeLike(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
    }

    /// `text` with each run of XML whitespace (space, tab, line feed, carriage return) as one
    /// space, and none at either end.
    ///
    /// The terms parser trims a term and its definition and keeps what lies between, so a wording
    /// the TEI source wraps is stored with its line break and indentation: 49,517 of the 66,203
    /// stored definitions hold one, and 198 terms. Read as stored, the same wording wrapped at
    /// another word is another wording, and the row prints the break. A no-break space is not
    /// folded: it is a character the editors wrote, not the file's layout.
    static func collapsingXMLWhitespace(_ text: String) -> String {
        // "\r\n" is one Character, so it is named beside its two halves.
        let whitespace: Set<Character> = [" ", "\t", "\n", "\r", "\r\n"]
        return text.split(whereSeparator: { whitespace.contains($0) }).joined(separator: " ")
    }

    /// Groups glossary rows into entries, counts their volumes and ranks them. Pure, so the
    /// counting and the ranking can be tested without a database.
    ///
    /// - Parameters:
    ///   - rows: One row per glossary entry of a volume: the term and definition as stored, and
    ///     the volume. A row given twice counts once.
    ///   - query: What the reader typed, or empty. A term that does not hold it, compared without
    ///     case and with whitespace collapsed, is left out.
    ///   - limit: Maximum terms returned.
    static func assemble(
        rows: [(term: String, definition: String, volume: String)],
        query: String,
        limit: Int
    ) -> [GlossaryEntry] {
        let lowered = collapsingXMLWhitespace(query).lowercased()
        // term → wording → the volumes whose glossary gives it
        var byTerm: [String: [String: Set<String>]] = [:]
        for row in rows {
            let term = collapsingXMLWhitespace(row.term)
            let wording = collapsingXMLWhitespace(row.definition)
            guard !term.isEmpty, !wording.isEmpty else { continue }
            guard lowered.isEmpty || term.lowercased().contains(lowered) else { continue }
            byTerm[term, default: [:]][wording, default: []].insert(row.volume)
        }
        var entries: [GlossaryEntry] = []
        entries.reserveCapacity(byTerm.count)
        for (term, wordings) in byTerm {
            var variants: [GlossaryEntry.Variant] = []
            // The union, not the widest wording's count and not the sum (#1582): a term's wordings
            // sit mostly in different volumes, so the widest undercounts (2,888 of 10,641 terms),
            // and a volume whose glossary gives two wordings is in the sum twice (95 terms).
            var volumes: Set<String> = []
            for (wording, itsVolumes) in wordings {
                variants.append(GlossaryEntry.Variant(definition: wording,
                                                      volumeCount: itsVolumes.count,
                                                      sampleVolumeId: itsVolumes.min() ?? ""))
                volumes.formUnion(itsVolumes)
            }
            variants.sort { (a: GlossaryEntry.Variant, b: GlossaryEntry.Variant) -> Bool in
                if a.volumeCount != b.volumeCount { return a.volumeCount > b.volumeCount }
                return a.definition < b.definition
            }
            entries.append(GlossaryEntry(term: term, variants: variants, volumeCount: volumes.count))
        }
        func rank(_ term: String) -> Int {
            let t = term.lowercased()
            if lowered.isEmpty { return 1 }
            if t == lowered { return 0 }
            if t.hasPrefix(lowered) { return 1 }
            return 2
        }
        return entries
            .sorted {
                let (a, b) = (rank($0.term), rank($1.term))
                if a != b { return a < b }
                if $0.volumeCount != $1.volumeCount { return $0.volumeCount > $1.volumeCount }
                return $0.term.localizedCaseInsensitiveCompare($1.term) == .orderedAscending
            }
            .prefix(limit)
            .map { $0 }
    }
}

// MARK: - Glossary lookup (#265)

/// One abbreviation as the corpus defines it, with every distinct definition the editors gave.
///
/// The shape is the finding. FRUS's glossaries are per-volume and the editors did not standardise
/// them: measured over a full index (313 volumes with a glossary, 2026-10-09), **`EUR` carries 16
/// distinct definitions across 231 volumes** and `USUN` 14 across 207. A corpus-wide glossary that
/// showed one answer per abbreviation would be picking one editor's wording and hiding the others,
/// so a result carries its variants. (The figures were 30 and 25 until #1582, when a wording the
/// TEI source wraps at another word stopped counting as another wording.)
///
/// Version history:
///   1.0 — Session 2026-08-10: #265 (F-11)
///   1.1 — Session 2026-10-09: #1582 — `volumeCount` is the number of volumes that define the
///          term, where it was the widest wording's count; a term and a wording are read with the
///          source's line breaks and indentation folded to one space
public struct GlossaryEntry: Sendable, Identifiable, Equatable {

    /// One wording, and how widely it is used.
    public struct Variant: Sendable, Equatable {
        /// The definition as a volume's glossary gives it, each run of whitespace as one space.
        public let definition: String
        /// How many volumes use this wording.
        public let volumeCount: Int
        /// A volume that uses it, so a reader can go and see it in context.
        public let sampleVolumeId: String
    }

    /// The abbreviation or term.
    public let term: String
    /// Distinct definitions, most widely used first.
    public let variants: [Variant]
    /// How many volumes' glossaries define this term, each counted once whatever its wording.
    public let volumeCount: Int

    public var id: String { term }

    /// The wording to show when only one line fits.
    public var primaryDefinition: String? { variants.first?.definition }

    /// `true` when the editors did not agree on one wording — the case a single-answer glossary
    /// would hide.
    public var isContested: Bool { variants.count > 1 }
}

private struct TermRow: Sendable {
    let volumeId: String
    let ref: String
    let term: String
    let definition: String?
}

struct CrossReferenceRow: Sendable {
    let sourceVolumeId: String
    let sourceDocumentId: String
    let targetVolumeId: String?
    let targetDocumentId: String
    let referenceType: String?
    let context: String?
    /// For a reference to a printed page inside a footnote, what the footnote names
    /// (`PageCitationHint(noteChildren:)`), which decides among several documents beginning on the
    /// page (#1509). Not stored: `resolvePageBasedCrossReferences` reads it in the same pass.
    var citing: PageCitationHint? = nil
    /// For a reference to a printed page of ANOTHER volume, its printed form
    /// (`PageReferenceForm.form(ofPageReferenceAt:in:)`), which rule C reads (A18b). Not stored:
    /// `resolveCrossVolumePageReferences` reads it in the same pass.
    var pageForm: PageReferenceForm? = nil
    /// What the row becomes once the broken-reference pass has read its raw target (#1613), or
    /// `nil` for a row stored as it is collected. Not stored: `settleCrossReferenceTargets` reads
    /// it in the same pass.
    var settled: SettledCrossReferenceTarget? = nil
}

/// What a cross-reference that names no document is stored as (#1613, index version 66).
///
/// Until 66 the index stored every `<ref>` by the text after its `#`, or by its whole target when
/// it had none, as the id of a document. Three kinds of target name no document that way:
/// - a footnote (`#d748fn3`, `frus1955-57v09#d12fn3`): 17,087 rows in a full index at version 65,
///   each naming a note of a document that exists. `CrossReferenceStore.inboundEdges` matches the
///   id exactly and its rankings refuse `*fn*`, so a document cited through one of its notes
///   gained nothing from it.
/// - a whole volume (`frus1961-63v05`): 6,944 rows, each drawn in a document's graph as a
///   placeholder document named after the volume, in the reader's own volume.
/// - a web or mail address: 80 and 46 rows. These are not collected at all
///   (`IndexingPipeline.crossReferenceRow`).
///
/// The rows are inserted raw and settled afterwards, because
/// `IndexingPipeline.markBrokenCrossReferences` matches a row by its raw target, as it does before
/// a page reference is resolved. A row that pass marked broken keeps its raw target.
enum SettledCrossReferenceTarget: Sendable, Equatable {
    /// A reference to a footnote: `target_document_id` becomes the document that holds the note,
    /// which is where the reader's link goes (#988).
    case document(String)
    /// A reference to a whole volume: `target_volume_id` becomes the volume and
    /// `target_document_id` the empty string, so the volume-to-volume counts take it and no
    /// document-level query does.
    case volume(String)

    /// What `destination`'s row settles as, or `nil` when it is stored as collected. An index
    /// entry's reference (`#in2`) is stored as collected, under the item's id, as it was when the
    /// grammar read it as a document: `CrossReferenceStore` already keeps `in[0-9]*` targets out of
    /// its rankings, so the rows and the index version do not move. A page of the front matter
    /// (`#pg_III`, L39) is stored as collected too, as it was when the grammar read it as nothing,
    /// and so is a page break named by its id (`#pg-seq-299-chart-1`, #2075).
    init?(_ destination: CrossRefDestination) {
        switch destination {
        case .footnote(_, let documentId, _): self = .document(documentId)
        case .volume(let volumeId):           self = .volume(volumeId)
        case .document, .indexEntry, .page, .romanPage, .pageAnchor, .external, .unresolved: return nil
        }
    }
}

/// One `page_ranges` row: a `<pb>` inside a document, or (`isStart`) the page the document begins
/// on (#1503). Built by `IndexingPipeline.pageRangeRow(volumeId:documentId:pageNumber:isStart:)`.
struct PageRangeRow: Sendable {
    /// The volume.
    let volumeId: String
    /// The document the break is inside, or the document that begins on the page.
    let documentId: String
    /// The document's own `xml:id`, as on every row since the table was built — no section grouping.
    let sectionId: String
    /// `"arabic"`, `"roman"`, `"prefixed"`, `"unparseable"` or `"other-pagination"` (#1511).
    let pageNumberType: String
    /// The page number, for an arabic or roman page.
    let pageNumberInt: Int?
    /// The `@n` as written.
    let pageNumberRaw: String
    /// Whether this row is the page the document begins on rather than a break inside it (#1503).
    var isStart: Bool = false
}

/// One structured `document_sources` row: the archival-provenance fields the indexer
/// parsed from a document's source note (Session 130 tables), returned by
/// `IndexingPipeline.documentSourcesByKey` for the collections Sources & Archives block.
///
/// Version history:
///   1.0 — Authoring Phase 6 (blocks): initial implementation
///   1.1 — L54: ``decimalClass``, which Sources & Archives groups a central file by
public struct DocumentArchivalSource: Sendable {
    /// The document's volume.
    public let volumeId: String
    /// The document's id within the volume.
    public let documentId: String
    /// The holding repository, when parsed.
    public let repository: String?
    /// The NARA record-group number, when parsed.
    public let recordGroup: String?
    /// The lot-file citation, when parsed.
    public let lotFile: String?
    /// The series/collection name, when parsed.
    public let seriesName: String?
    /// The raw source-note text.
    public let rawText: String
    /// The parser's own classification of the citation form (`decimal`, `cfpf`, `lot_file`,
    /// `named_series`, `foreign`, `published`, `structured`) — already stored on
    /// `document_sources` and, until #830 T-2, never selected back out.
    ///
    /// The trip packet needs it: `SourceProvenanceCategory.from(citationEra:repository:)` is how a
    /// citation becomes a provenance category, and the category is what decides which facility
    /// serves it. Deriving that from the parsed fields instead would be a second classifier that
    /// could disagree with the one the indexer used.
    public let citationEra: String?
    /// The central file's class the row stores (`decimal_class`, L54): `861.00`, `POL 27 VIET S`; `nil` where the
    /// store pass read none.
    public let decimalClass: String?

    /// Creates a structured source row.
    public init(volumeId: String, documentId: String, repository: String?,
                recordGroup: String?, lotFile: String?, seriesName: String?, rawText: String,
                citationEra: String? = nil, decimalClass: String? = nil) {
        self.volumeId = volumeId
        self.documentId = documentId
        self.repository = repository
        self.recordGroup = recordGroup
        self.lotFile = lotFile
        self.seriesName = seriesName
        self.rawText = rawText
        self.citationEra = citationEra
        self.decimalClass = decimalClass
    }
}

/// Full date metadata for a single document, returned by
/// `IndexingPipeline.dateMetadataByDocumentKey`.
///
/// Carries the stored `[dateISO, dateISOMax]` interval plus the original `precision`
/// and `certainty` (both `nil` for rows indexed before version 9) so date-based UI can
/// render and place dates at their true granularity.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public struct DocumentDateMetadata: Sendable {
    /// Earliest bound (`date_iso`), normalized to `yyyy-MM-dd`.
    public let dateISO: String
    /// Latest bound (`date_iso_max`), normalized to `yyyy-MM-dd`; `nil` for legacy rows.
    public let dateISOMax: String?
    /// Original granularity of the source date; `nil` when unknown / heuristic-derived.
    public let precision: DatePrecision?
    /// Nature of the source date; `nil` for legacy rows.
    public let certainty: DateCertainty?

    public init(dateISO: String, dateISOMax: String?, precision: DatePrecision?, certainty: DateCertainty?) {
        self.dateISO = dateISO
        self.dateISOMax = dateISOMax
        self.precision = precision
        self.certainty = certainty
    }
}

private struct DocumentDateRow: Sendable {
    let volumeId: String
    let documentId: String
    /// Earliest bound of the document date range, normalized to `yyyy-MM-dd`.
    /// Stored in the `date_iso` column (name preserved for schema compatibility).
    let dateISOMin: String?
    /// Latest bound of the document date range, normalized to `yyyy-MM-dd`.
    /// Stored in the `date_iso_max` column added in version 5.
    let dateISOMax: String?
    /// Original granularity of the source date (`day`/`month`/`year`), stored in
    /// `date_precision`. `nil` when the date came from the plain-text heuristic.
    let precision: String?
    /// Nature of the source date (`exact`/`range`/`approximate`/`textOnly`), stored in
    /// `date_certainty`. `nil` when no date could be extracted.
    let certainty: String?
}

/// One document's two content hashes at index time (Volume-Update-Annotation-Integrity P1).
///
/// **Two hashes, because they answer two questions.** `contentHash` is over the exact strings
/// `document_cache` stores — header, dateline, source note, body text — and moves for any change a
/// reader can see, footnotes and source notes included. `bodyHash` is `renderingVersion` in the
/// render-node space, the same 16-hex value every `DocumentHighlight` carries; it moves only when
/// highlight offsets can have moved. Reporting only the first over-warns; only the second is blind
/// to exactly the corrections — a citation, a source note — a researcher's note is most likely to
/// be about.
///
/// Version history:
///   1.0 — R-5 P1: initial implementation
struct DocumentRevisionRow: Sendable {
    let volumeId: String
    let documentId: String
    /// SHA-256 hex over header ⟂ dateline ⟂ sourceNote ⟂ bodyText, `\u{1F}`-separated.
    let contentHash: String
    /// `ASTToRenderNodeConverter.renderingVersion` for this document — the highlight coordinate space.
    let bodyHash: String
}

struct DocumentCacheRow: Sendable {
    let volumeId: String
    let documentId: String
    let documentNumber: String?
    let header: String
    let dateline: String?
    let sourceNote: String?
    let bodyText: String
    let subjectTagIds: String?
    let userTagIds: String?
    let summaryText: String?
    let noteText: String?
    let isEditorialNote: Bool
    /// `true` when the document was promoted from a prose-only front-matter structural
    /// section (preface, introduction, prefatoryNote, terms, etc.).
    let isFrontMatter: Bool
    /// The pre-1906 despatch/instruction serial printed above the document (#965), as the post
    /// numbered it — `74`, `25½`, `4 (Greek Series)`. `nil` for every document that prints none,
    /// which is the overwhelming majority: the serial is a pre-decimal-file convention.
    let despatchSerial: String?
    /// The document's place in its volume, from 0: its position in the parse's list of the
    /// volume's rows, the order a fresh index writes them in (#1978, index version 76). Written by
    /// every store pass, which a row's rowid is not, so a volume lists in its file's order however
    /// long the library has kept it. `nil` for a row read back by ``IndexingPipeline/fetchCache``,
    /// which does not read it.
    var documentOrder: Int? = nil
    /// Whether the Office marks the dateline's date as an apparent typo
    /// (``IndexingPipeline/extractDatelineApparentTypo(from:)``, #2071, index version 78). `false` for a row read
    /// back by ``IndexingPipeline/fetchCache``, which does not read it.
    var datelineApparentTypo: Bool = false
}

// MARK: - IndexingError

/// Errors thrown by `IndexingPipeline`.
public enum IndexingError: Error, Sendable {
    /// The volume XML file was not found in the volumes directory.
    case volumeNotFound(volumeId: String)
    /// The SQLite database could not be opened at the given path.
    case databaseOpenFailed(message: String)
    /// A SQLite operation returned a non-OK result code.
    case sqliteError(code: Int32, message: String)
}
