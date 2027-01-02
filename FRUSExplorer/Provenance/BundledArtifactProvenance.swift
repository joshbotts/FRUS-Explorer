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

import Foundation

/// Where each bundled artifact's data came from, computed from the inputs its generator declares.
///
/// **The tier is derived, not assigned, and that is the load-bearing property of the whole wave.**
/// Every generator states its inputs in an `Env:` line in `CLAUDE.md` and reads them from its
/// runner; ``BundledArtifactProvenanceTests`` walks the generator sources and fails when a
/// generator gains a data input this table does not account for. A design where a human assigned
/// tiers by judgement would rot within two waves — this one cannot drift silently.
///
/// ## The rule
///
/// A derivation is **Tier 1** iff its transitive input closure is a subset of
/// {FRUS TEI, `manifest.json`, `administrations.json`, `presidential-handovers.json`} **and** the
/// fields it actually reads were untouched by any other source.
///
/// `administrations.json` is in that set by owner decision: it is a calendar of who held office on
/// which date, a public-record constant rather than a dataset that could disagree with FRUS. The
/// document data behind the administration profiles is entirely FRUS's own editorial
/// `frus:doc-dateTime` bounds.
///
/// `presidential-handovers.json` joined it by owner decision too (decision 1151, row L168): the hour
/// each term ended, which completes that calendar, and which president the documents of those days
/// belong to, settled by reading the documents. So the profiles' chip stays "FRUS text".
///
/// ## Why the closure is per FIELD, not per file
///
/// The first draft of this wave's plan tiered `collection-authority.json` as a file — its closure
/// includes NARA's catalogue — and so labelled the whole archival-analytics family Tier 2. That is
/// **wrong**, and the measurement is unambiguous: `naId` and `catalogURL` appear **nowhere** under
/// `FRUSExplorer/Analytics/`, the generator touches the NARA resolver on exactly one line filling
/// exactly one field, and `AuthorityLookup` keys on `id`, `name`, `aliases` and `bySegment` — all
/// FRUS-derived. A per-file rule would have told a reader their largest analytics surface was
/// NARA-dependent when it never reads a NARA value, understating what they may claim. That is the
/// opposite of this wave's purpose and worse than saying nothing.
///
/// So rows carry ``Entry/readsOnlyFRUSFields``: the artifact is Tier 2 as a file, and the values
/// the app reads out of it are Tier 1.
///
/// Version history:
///   1.0 — PV-0: initial implementation
///   1.1 — 2026-12-22: L168 — `presidential-handovers.json`, an input of the profiles and a row of its own
///   1.2 — 2026-12-28: L187 — `EXTERNAL_CITATION_INDEX`, an input of the subject-numeric labels
///   1.3 — 2026-12-31: L215 — `DECIMAL_LABELS`, an input of the flow index, which tells the two files of a number apart by it
enum BundledArtifactProvenance {

    /// One artifact's provenance, and the declaration the test checks it against.
    struct Entry: Sendable {
        /// The generator's directory prefix, e.g. `"ResolvedEdgeIndex"` for
        /// `ResolvedEdgeIndexGeneratorCore`. The test walks that directory's sources.
        let generator: String
        /// The data inputs the generator reads. Config, output paths and cache directories are
        /// not data and are excluded — see ``BundledArtifactProvenance/dataInputs``.
        let declaredInputs: Set<String>
        /// What a reader may claim from this artifact's values.
        let source: ProvenanceSource
        /// Set when the artifact's *file* has a non-FRUS input but the *fields the app reads* do
        /// not — the §1a case. `source` then describes what the app reads, not what the file is.
        let readsOnlyFRUSFields: String?

        init(generator: String, inputs: Set<String>, source: ProvenanceSource,
             readsOnlyFRUSFields: String? = nil) {
            self.generator = generator
            self.declaredInputs = inputs
            self.source = source
            self.readsOnlyFRUSFields = readsOnlyFRUSFields
        }
    }

    /// The environment variables that name a DATA input, as opposed to an output path, a cache
    /// directory, a mode flag or a reproducibility stamp.
    ///
    /// The test extracts these names from generator sources, so a generator that starts reading a
    /// new one fails until this table accounts for it. Adding a name here without adding it to the
    /// rows that read it is therefore also a failure — which is the point.
    static let dataInputs: Set<String> = [
        "VOLUMES_DIR", "MANIFEST", "ADMINISTRATIONS", "HANDOVERS",
        "CENTRAL_FILES_INDEX", "COLLECTION_AUTHORITY", "VOLUME_SOURCES_INDEX",
        "HARVEST_DIR", "CATALOG_API_KEY", "CURATED_LOTS", "CITATIONS_CSV",
        "DECIMAL_LABELS", "SCHEDULE_DIR", "COLLECTION_USAGE_INDEX", "EXTERNAL_CITATION_INDEX",
        "DOCUMENT_SUBJECTS",
        "PEOPLE_DATA_DIR", "PERSONS_COMPLETE", "MERGE_AUDIT_CSV", "POCOM_DIR", "AUTHORITY_INDEX",
        "LEXICONS", "STOPWORDS", "STORE", "LAYOUT_DIR",
        // The series maps tool's data, which SeriesMapsGenerator packs (#2119, row L76).
        "SERIES_MAPS_DATA",
    ]

    /// The inputs that keep a derivation in Tier 1.
    static let frusOnlyInputs: Set<String> = ["VOLUMES_DIR", "MANIFEST", "ADMINISTRATIONS", "HANDOVERS"]

    /// Every bundled artifact the app reads, by filename.
    ///
    /// Config payloads that carry no corpus data — `tei-rendering-config.json`,
    /// `word-cloud-lexicons.json`, `word-cloud-stopwords.json` — are absent on purpose: they
    /// cannot carry a claim into a footnote, so they have no provenance to state. They appear as
    /// *inputs* to the rows that use them.
    static let table: [String: Entry] = [
        // ── Tier 1: the volumes and nothing else ────────────────────────────────────────────
        "manifest.json": .init(
            generator: "Manifest", inputs: [], source: .frusText),
        "broken-refs-index.json": .init(
            generator: "CrossRefValidation", inputs: ["VOLUMES_DIR", "MANIFEST"], source: .frusText),
        "resolved-edge-index.json": .init(
            generator: "ResolvedEdgeIndex", inputs: ["VOLUMES_DIR", "MANIFEST"], source: .frusText),
        // A18b: the same run writes the page map, from a full index it builds of the same volumes.
        "cited-page-map.json": .init(
            generator: "ResolvedEdgeIndex", inputs: ["VOLUMES_DIR", "MANIFEST"], source: .frusText),
        // The editors' annotations design (2026-11-06): what each volume's editors annotated, counted
        // from a full index of the same volumes built through the kit's pipeline and one SAX pass
        // over their TEI. Since 2026-11-08 (schema version 2) the pass also counts the editors'
        // bracketed omissions and reads each volume's publication year from its header: the same
        // inputs, so the same tier.
        "volume-annotations-index.json": .init(
            generator: "VolumeAnnotationsIndex", inputs: ["VOLUMES_DIR", "MANIFEST"], source: .frusText),
        "source-provenance-index.json": .init(
            generator: "SourceProvenanceIndex", inputs: ["VOLUMES_DIR", "MANIFEST"], source: .frusText),
        "administration-profiles-index.json": .init(
            generator: "AdministrationProfilesIndex", inputs: ["VOLUMES_DIR", "ADMINISTRATIONS", "HANDOVERS"],
            source: .frusText),
        // L168: the days two presidents share, kept by hand, so no generator declares inputs for it.
        "presidential-handovers.json": .init(
            generator: "PresidentialHandovers", inputs: [], source: .frusText,
            readsOnlyFRUSFields: """
                Which president each document of a shared day belongs to was settled by reading the \
                document. The hour each term ended is FRUS's own where it prints one, and otherwise \
                public record, as the dates of the terms in administrations.json are; each names its source.
                """),

        // ── Tier 1 by FIELD, Tier 2 as a file — the §1a case ────────────────────────────────
        "collection-usage-index.json": .init(
            generator: "CollectionUsageIndex",
            inputs: ["VOLUMES_DIR", "MANIFEST", "COLLECTION_AUTHORITY"], source: .frusText,
            readsOnlyFRUSFields: "Counts FRUS documents into authority clusters keyed on identity, aliases and volume lists — all read from FRUS front matter. The authority's NARA identifiers are not read here."),
        "provenance-flow-index.json": .init(
            generator: "ProvenanceFlowIndex",
            inputs: ["VOLUMES_DIR", "MANIFEST", "COLLECTION_AUTHORITY", "DECIMAL_LABELS"], source: .frusText,
            readsOnlyFRUSFields: "Edges between archival units named in FRUS's own cross-references; the units are authority clusters read by identity, never by NARA identifier, and central files by the numbers FRUS prints. The State Department's filing manuals say only which of those numbers had two meanings, and are two files."),

        // ── Tier 2: NARA's catalogue ────────────────────────────────────────────────────────
        // Twelve of its rolls have no title in the Catalog, and their days are from the University of Colorado's list of the film
        // (`CountryRoll.datesFrom`, row L214). The roll's own line in Source Explorer says so, which is where a reader meets them.
        "central-files-index.json": .init(
            generator: "CentralFilesIndex",
            inputs: ["HARVEST_DIR", "CATALOG_API_KEY", "CURATED_LOTS", "CITATIONS_CSV",
                     "VOLUME_SOURCES_INDEX", "COLLECTION_AUTHORITY"],
            source: .naraCatalog),
        "collection-authority.json": .init(
            generator: "CollectionAuthority",
            inputs: ["VOLUMES_DIR", "CENTRAL_FILES_INDEX", "VOLUME_SOURCES_INDEX"],
            source: .naraCatalog),
        "volume-sources-index.json": .init(
            generator: "VolumeSourcesIndex",
            inputs: ["VOLUMES_DIR", "CENTRAL_FILES_INDEX", "CATALOG_API_KEY"], source: .naraCatalog),
        "lot-claimants-index.json": .init(
            generator: "LotClaimantsIndex", inputs: ["HARVEST_DIR", "CENTRAL_FILES_INDEX"],
            source: .naraCatalog),
        "series-facts-index.json": .init(
            generator: "SeriesFactsIndex",
            inputs: ["HARVEST_DIR", "CENTRAL_FILES_INDEX", "VOLUME_SOURCES_INDEX"],
            source: .naraCatalog),
        // #1203. Harvest-only like its neighbours, and the one bundled artifact NO app code
        // reads — it ships for analysis against the JSON, so its provenance row is the only
        // place in the app that accounts for it at all.
        "accession-series-index.json": .init(
            generator: "AccessionSeriesIndex", inputs: ["HARVEST_DIR"], source: .naraCatalog),
        "digitized-ranges-index.json": .init(
            generator: "DigitizedRangeIndex", inputs: ["HARVEST_DIR"], source: .naraCatalog),
        "roll-scans-index.json": .init(
            generator: "DigitizedRangeIndex", inputs: ["HARVEST_DIR"], source: .naraCatalog),
        "presidential-library-catalog.json": .init(
            generator: "PresidentialLibraryCatalog", inputs: ["CATALOG_API_KEY"], source: .naraCatalog),

        // ── Tier 2: the State Department's classification schedule ──────────────────────────
        "decimal-class-labels.json": .init(
            generator: "DecimalClassLabel", inputs: ["SCHEDULE_DIR"], source: .stateDeptSchedule),
        // Its sibling for the filing system that REPLACED the decimal file in 1963. It declares
        // the usage index beside the manuals because that is a real input, not a convenience: the
        // floor the build refuses on is the schedule's measured reach over the corpus, since every
        // way this parse breaks shows up as a collapse in reach rather than as an error.
        // DECIMAL_LABELS is a real input, not a convenience: since #1254 the country element is
        // resolved against a UNION of the handbook's own appendix and the decimal schedules'
        // country tables, because neither list alone covers the corpus's tails. Both sources are
        // the same Department's own vocabulary, so the tier is unchanged.
        // EXTERNAL_CITATION_INDEX since L187 (#2362): the files that footnotes cite are looked up as
        // well as those the source notes do. It says which endings are asked for, as the usage index
        // does, and gives no name, so the tier is unchanged again.
        "subject-numeric-labels.json": .init(
            generator: "SubjectNumericLabel",
            inputs: ["SCHEDULE_DIR", "COLLECTION_USAGE_INDEX", "EXTERNAL_CITATION_INDEX", "DECIMAL_LABELS"],
            source: .stateDeptSchedule),
        "external-citation-index.json": .init(
            generator: "ExternalCitationIndex",
            inputs: ["VOLUMES_DIR", "MANIFEST", "COLLECTION_AUTHORITY", "DECIMAL_LABELS"],
            source: .stateDeptSchedule),

        // ── Tier 2: the Office of the Historian's own datasets ──────────────────────────────
        "person-authority-index.json": .init(
            generator: "PersonAuthorityIndex",
            inputs: ["PEOPLE_DATA_DIR", "PERSONS_COMPLETE", "MERGE_AUDIT_CSV"],
            source: .ohPeopleRegister),
        "pocom-index.json": .init(
            generator: "POCOMIndex", inputs: ["POCOM_DIR", "AUTHORITY_INDEX"],
            source: .ohPeopleRegister),
        "document-subject-index.json": .init(
            generator: "DocumentSubjectIndex", inputs: ["DOCUMENT_SUBJECTS"], source: .ohSubjects),
        "volume-subject-profiles-index.json": .init(
            generator: "VolumeSubjectProfiles", inputs: ["DOCUMENT_SUBJECTS", "MANIFEST"],
            source: .ohSubjects),
        // One entry is not the Office's published taxonomy: `lgbtq-rights`, which the Office's TEI carries
        // on four volumes and its taxonomy file holds only inside a comment, is added by the generator's
        // committed overlay as "LGBTQ Rights" (`TaxonomyOverlay`, #1622, decision 39). The tag is still the
        // Office's subject, so the row's source stands.
        "volume-tag-taxonomy.json": .init(
            generator: "Taxonomy", inputs: [], source: .ohSubjects),

        // ── Tier 3: made here ───────────────────────────────────────────────────────────────
        "cloud-vectors-core.json": .init(
            generator: "CloudVectors", inputs: ["VOLUMES_DIR", "MANIFEST", "LEXICONS", "STOPWORDS"],
            source: .appWordLists),
        "cloud-vectors-volumes.json": .init(
            generator: "CloudVectors", inputs: ["VOLUMES_DIR", "MANIFEST", "LEXICONS", "STOPWORDS"],
            source: .appWordLists),
        "keyness-baseline.json": .init(
            generator: "CloudVectors", inputs: ["VOLUMES_DIR", "MANIFEST", "LEXICONS", "STOPWORDS"],
            source: .appWordLists),
        // The same reference counted as printed (#1608), out of the same run and the same inputs.
        "keyness-baseline-printed.json": .init(
            generator: "CloudVectors", inputs: ["VOLUMES_DIR", "MANIFEST", "LEXICONS", "STOPWORDS"],
            source: .appWordLists),
        "semantic-vectors-index.json": .init(
            generator: "SemanticVectors",
            inputs: ["STORE", "MANIFEST", "LEXICONS", "STOPWORDS", "LAYOUT_DIR"], source: .appModel),
        "semantic-map-index.json": .init(
            generator: "SemanticVectors",
            inputs: ["STORE", "MANIFEST", "LEXICONS", "STOPWORDS", "LAYOUT_DIR"], source: .appModel),
        // #2119 (row L76): the series maps' index, which covers its three binaries as the map's index
        // covers `semantic-map.bin`. The tool's data reaches the packer as a directory of its own,
        // so the row names that input and says why its values are the volumes'.
        "series-maps-index.json": .init(
            generator: "SeriesMaps", inputs: ["SERIES_MAPS_DATA"], source: .frusText,
            readsOnlyFRUSFields: """
                tools/series-maps reads each document's days and every link from the volumes alone, \
                and a page of another volume from resolved-edge-index.json, itself read from the \
                volumes; the layout is drawn from those links and days. The semantic map's regions \
                colour only the tool's images: its indexes give the files their row order and their \
                pin, and put no value of their own into them.
                """),
    ]

    /// **No bundled artifact carries a hand-curated archival identifier, and this is where that
    /// was got wrong.**
    ///
    /// PV-0 shipped a `carriesCuratedResolutions` set naming four artifacts, on the stated ground
    /// that `curated-lot-resolutions.json` "folds into `central-files-index.json` at generation
    /// time and leaves no marker". **The opposite is true and the app already enforced it.**
    /// `curated-lot-resolutions.json` says of itself that its rows are "deliberately NOT written
    /// into central-files-index.json, volume-sources-index.json, or collection-authority.json —
    /// those bundles feed surfaces that cannot express doubt", and two non-vacuous assertions in
    /// `CuratedLotResolutionsTests` hold the line: `curatedLotsAreNotInCentralFilesIndex` and
    /// `curatedLotsHaveNoAuthorityNAID`. The other two artifacts named are built *from*
    /// central-files, so they inherit the exclusion.
    ///
    /// The consequence was a false sentence in every collection export containing an
    /// archival-sources block — see `CollectionColophon.sourceLines(for:embedsWordCloud:)`. The property is gone
    /// rather than emptied: an always-empty set invites a caller to reinstate the same claim.
    ///
    /// Curated outcomes are real and they are rendered — by `SourceExplorerView.curatedLotSection`
    /// and its Mac twin, which already carry a `ConfidenceChip` and say in prose that the match
    /// "was made by collection name, not by a catalog control number". Q-3's disclosure is
    /// therefore satisfied where the doubt exists, and nowhere else.

    /// What a reader may claim from an artifact's values, or `nil` when it is not in the table.
    static func source(ofArtifact filename: String) -> ProvenanceSource? {
        table[filename]?.source
    }
}
