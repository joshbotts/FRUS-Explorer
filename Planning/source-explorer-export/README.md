# `source-explorer-export/` — the export of 2026-12-28, at row L187

`source-explorer-export-summary.json` and `source-explorer-export-sample.json` are the committed part of a
`SourceExplorerExportGenerator` run (#335), made for row L187 of the plan of record from 2026-12-26 (#2430)
with the stamp `GENERATED_DATE=2026-12-28`, at `d3880178e`. They replace L105's export of 2026-12-05 (#2071),
which replaced L31's of 2026-11-26 (#1975, #1976, #1974), which replaced the snapshot of 2026-07-29, which
nothing had kept current and which recorded nothing of the indexes it read.

**What it read.** The corpus at `~/Development/frus` `e971439bc` (R10c's); the 553 volumes of
`FRUSExplorer/Resources/manifest.json` (191 files of the corpus are outside it and skipped); and the bundled
`central-files-index.json`, `volume-sources-index.json` and `collection-authority.json`. L187 dates 77 rolls of
the central-files index's country series again, which the export never reads: it takes the index's lots and its
Numerical File, which that change leaves as they were. 263,644 records, one for each source note.

**What moved at L187, and why.** A control of the unchanged generator at `873e9ec48` (the rows before L187),
over the same inputs with the same stamp, came first. Against it, #2430 moves 329 records and nothing else:
- **327 of 1910 lose `numericalFileCoverageGap`.** Each cites the decimal file (`File No. 835.415A/97.`), but for
  one whose number is of neither kind (`frus1913` d1524, `File No. 1755.4/22.`). The export asked the year alone, so it
  reported a gap in the Numerical File's rolls, which never held them. It asks both views' rule now, SourceNoteKit's
  `NumericalFileCitation.isNumericalFile(year:fileIdentifier:)`. Twelve records keep the field, and none of the sample's does.
- **2 gain their roll:** `frus1907p1` d406 and d407, of 1904 and 1905, which cite `File No. 2160.`, a case filed later
  (`resolvedVolumeSources` → `resolvedNumericalFile`).

**The control is not L105's export, and could not be:** rows since changed the parser and the archival indexes (L128,
L159, L171, L175 and L182 among them), and none made the export again. It has 263,644 records where L105's had
264,736. Of the 1,092 gone, 1,082 are dated before 1900: a volume of 1906 or earlier prints no source notes (L171).
`unrecognized` falls from 2,140 to 1,032 and `presidentialLibrary` rises from 29,230 to 30,309, and
`resolvedAuthorityOnly`, an outcome that L105's had none of, has 342.

**A record's year, since L31,** is the one Source Explorer gives the document (#1976, decision 175): its
dateline's, by the one rule the app reads a dateline by (#1975), else the document's own date as the index
stores it. The generator parses each volume with FRUSCoreKit, as the index does, and asks the kit for the
year (`SourceExplorerDocumentContext.year(of:)`); until L31 it read the first four digits of
`frus:doc-dateTime-min`. The year opens the 1906–1910 Numerical File's window, with the form of the number in 1910
and before 1906 since L187, and files the record under its decade. **The Numerical File's case number, since L31,** is read by the kit's rule (SourceNoteKit's
`NumericalFileCitation`, #1974), so a citation in the decimal file's form names no case and lists no roll.
**Since L105** (#2071) the kit reads a dateline's year as misprinted, and gives the Office's, where the Office
marks the dateline's date as an apparent typo, or where the dateline prints a year ten or more years outside
its volume's while the Office's year falls inside them.

**What moved at L105, and why.** A control of the unchanged generator at `6f075b0a` (`v2` with R10c), over
the same inputs with L31's stamp, came first. It is not L31's export, and could not be: L72 (`e09f2f4c`,
index version 77) taught the decimal-class reader its one spelling after L31, so 88 records move strategy
(`unrecognized` 2,222 → 2,140) and 45 of the sample's 1,324 change their `decimalClass` (`514.2A2a` →
`514.2A2A`, `123G98` → `123.G98`). Against the control, #2071 moves 30 records' years and nothing else, 15 of
them across a decade, each a document whose dateline the rule reads as misprinted: `frus1949v09` d28 from
1919 to 1949, `frus1929v02` d1030 from 1829 to 1929, and `frus1914Supp` d483 from 2014 to 1914, which empties
the decade of 2010. One record's outcome moves with its year: `frus1910` d91, whose File No. 21614/4 is in
the Numerical File's roll 21588–21650 again, which L31 had taken from it by its dateline's 1914
(`resolvedVolumeSources` → `resolvedNumericalFile`). The 30 are the documents the rule moves that carry a
source note; the other 12 of its 42 have no record.

**What moved at L31, and why.** A control of the unchanged generator at `bbe6686c`, over the same inputs with the
same stamp, came first, so that each issue's count is its own and not #1854's (L26 gave the export 138 more
notes, and four months of the corpus and the indexes moved the rest):
- the control against the July snapshot: 264,736 records where it had 264,464, and 553 volumes where it had
  552; `resolvedVolumeSources` 198,886 → 199,700, `resolvedLotBundle` 8,974 → 9,057, `liveRouteOnly`
  41,071 → 40,611, `noResolution` 12,750 → 12,585, `resolvedNumericalFile` 2,783 both;
- #1975 alone moves no record: the export read no dateline before #1976;
- #1976: 141 records change year, 23 of them decade: 127 to the year their dateline prints, 11 to the editors' bracketed year, and 3 to the index's own day where `frus:doc-dateTime-min`'s first four digits are the year before (#1326's instant). Two of them cross the 1906–1910 window: `frus1910` d91 leaves it for its dateline's 1914 and loses its roll, and `frus1914` d602 enters it at its dateline's 1907, where its decimal citation `711.654` read as case 711;
- #1974: 335 records lose a wrong case's rolls for the coverage gap and resolve through the volume-sources index instead: the 334 decimal-form citations in the window at the control's years, and `frus1914` d602, which #1976 brought into it.

At L31 every record's year is the year Source Explorer hydrates for its document from a full v76 index of the
same corpus: 264,736 of 264,736, where at the control 157 differed and 8,033 had none in Source Explorer.

**What is here, and what is not.** `source-explorer-export.json`, the full export (about 180 MB), is
gitignored and exists only on the machine that last ran the generator. Re-run the generator rather than build
anything from a kept copy: it is offline and deterministic, and the authority's ids do not survive between
its runs (the rule in the runbook's `CollectionUsageIndexGenerator` entry). The run's inputs, environment and
measured figures are in `Planning/Generators-Runbook.md`, under `SourceExplorerExportGenerator`.

**The two ranked lists are not the generator's.** `missed-lots-ranked.tsv` (2026-07-29, #563) and
`library-collections-ranked.tsv` (2026-08-05, #691) are curation worklists that sessions built from the
export of their day, the first by the `jq` recipe in `Planning/Completed/352-lot-resolution-runbook.md`; no
recipe for the second was recorded. They rank lot files and library collections, which no change of L31,
L105 or L187 reaches, and they were not rebuilt, so they describe the export of their own dates.
