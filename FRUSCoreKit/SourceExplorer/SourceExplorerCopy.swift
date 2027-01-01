// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app target, where the import is
// compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - SourceExplorerCopy

/// The sentences of Source Explorer whose words follow what a source note gives, each with the rule that chooses it.
///
/// Both Source Explorer views print them, and each view kept a copy of its own until row L175: the Mac's had drifted from the
/// iPhone's in seven places, and no test could ask for a form that a private view builder chose. The rules are here, in one
/// place, so the views only draw, and `SourceExplorerCopyTests` drives every form.
///
/// **A sentence that points at a row "above" is chosen by whether the row is there.** The request under a central file said
/// "give them the decimal file number above" on documents whose note gives no number.
///
/// Version history:
///   1.0 — 2026-12-23: row L175 (the owner's answers 806 to 809)
///   1.1 — 2026-12-28 (row L187, the owner's answer 957): the days a roll covers, where its title in the Catalog misprints a year
///   1.2 — 2026-12-31 (row L214, the owner's answer 1106): the name and the days of a roll that the Catalog gives no title
public enum SourceExplorerCopy {

    // MARK: - What kind of source it is

    /// The Type row's value for a library's note: a presidential library, or any other library or archive.
    ///
    /// About 1,550 documents come from places the National Archives doesn't run, 1,086 of them from the Library of Congress and
    /// 246 from the National Defense University, and every one read "Presidential Library".
    public static func libraryTypeValue(repository: String) -> String {
        NARACustody.mayQueryCatalog(forRepository: repository)
            ? String(localized: "source.explorer.presLib.typeValue", defaultValue: "Presidential Library")
            : String(localized: "source.explorer.presLib.typeValue.other", defaultValue: "Library or Archive")
    }

    /// The label of the row that names the place: "Library" for a presidential library, "Repository" for any other.
    public static func libraryRowLabel(repository: String) -> String {
        NARACustody.mayQueryCatalog(forRepository: repository)
            ? String(localized: "source.explorer.presLib.library", defaultValue: "Library")
            : String(localized: "source.explorer.nara.repository", defaultValue: "Repository")
    }

    /// The Type row's value for a central file. The Paris Peace Conference's records aren't the Department's central files: the
    /// American commission kept a decimal file of its own, and 1,585 documents said otherwise.
    ///
    /// - Parameter recordGroup: The record group as the parser writes it (`RG-59`), shown as `RG 59`.
    public static func centralFilesTypeValue(recordGroup: String) -> String {
        if ParisPeaceRecords.applies(recordGroup: recordGroup) {
            return String(localized: "source.explorer.parisPeace.typeValue",
                          defaultValue: "Paris Peace Conference Records (RG 256)")
        }
        let group = recordGroup.replacingOccurrences(of: "RG-", with: "RG ")
        return String(localized: "source.explorer.centralFiles.typeValue", defaultValue: "State Dept. Central Files (\(group))")
    }

    /// The Type row's value for a lot file, by the record group its note gives: a post's own records are Record Group 84's.
    ///
    /// Not every lot is the Department's. Six notes at index version 81 give Record Group 330 or 383, of the Office of the Secretary
    /// of Defense and the Arms Control and Disarmament Agency, and the row called those lots State's (the owner's answer 842).
    ///
    /// - Parameter noteRecordGroup: The record group as the parser writes it (`RG-84`), or `nil`. Not the curated one, which is where
    ///   the National Archives keeps a lot now: the Council of Foreign Ministers' files, Lot M–88, are the Department's lot, in Record
    ///   Group 43.
    public static func lotFileTypeValue(noteRecordGroup: String?) -> String {
        switch noteRecordGroup?.replacingOccurrences(of: "RG-", with: "") {
        case "84":
            return String(localized: "source.explorer.lotFile.typeValueRG84", defaultValue: "State Dept. Post Records Lot File (RG 84)")
        case nil, "59":
            return String(localized: "source.explorer.lotFile.typeValue", defaultValue: "State Dept. Lot File")
        default:
            return String(localized: "source.explorer.lotFile.typeValueOther", defaultValue: "Lot File")
        }
    }

    /// The National Archives, as the Repository row names it.
    public static var nationalArchivesName: String {
        String(localized: "source.explorer.nara.repositoryName", defaultValue: "National Archives and Records Administration")
    }

    /// The CIA, as the Repository row names it.
    public static var ciaName: String {
        String(localized: "source.explorer.cia.repositoryName", defaultValue: "Central Intelligence Agency")
    }

    // MARK: - What to give an archivist

    /// Under a central file: what to send the National Archives with a request.
    ///
    /// The document's date was said to be in the source note, where 1.5% of the notes to the decimal file print one.
    ///
    /// - Parameter fileIdentifier: The number the row above shows, or `nil` where the app found none.
    public static func centralFilesRequest(fileIdentifier: String?) -> String {
        guard fileIdentifier != nil else {
            return String(localized: "source.explorer.centralFiles.cite.noNumber",
                          defaultValue: "The app found no file number in this source note. To request the original record from NARA, give them the whole note, the from/to information, and the document’s date.")
        }
        return String(localized: "source.explorer.centralFiles.cite.note",
                      defaultValue: "To request the original record from NARA, give them the file number above. Add any telegram serial number, the from/to information, and the document’s date. Archivists use these details to find the record within the file.")
    }

    /// Under a Subject-Numeric file: what to send the National Archives with a request. A note that gives no designation gets the
    /// central files' sentence for a note with no number.
    ///
    /// - Parameter designation: The designation the row above shows, or `nil` where the note gives none.
    public static func subjectNumericRequest(designation: String?) -> String {
        guard designation != nil else { return centralFilesRequest(fileIdentifier: nil) }
        return String(localized: "source.explorer.subjectNumeric.cite.note",
                      defaultValue: "To request the original record from NARA, you will need the file designation above and the block of years it was filed in (1963, 1964–66, 1967–69 or 1970–73). Add any telegram or airgram number, the from/to information, and the document’s date. NARA asks that a central-file citation name the file designation, not a folder or a box.")
    }

    // MARK: - The Central Foreign Policy File

    /// What Source Explorer says of a document in the Central Foreign Policy File: its type, whom to ask for it, and what the two
    /// resources under it hold.
    public struct ForeignPolicyFileText: Equatable, Sendable {
        /// The Type row's value.
        public let typeValue: String
        /// Whom to ask for the original record, and what to give them.
        public let request: String
        /// The line under the resources.
        public let resourcesNote: String
        /// Whether the button to the National Archives' AAD database shows: the database stops at 1979.
        public let offersAAD: Bool
    }

    /// The text for a document in the Central Foreign Policy File, by who holds it (``ForeignPolicyFileCustody``) and by whether
    /// the app shows a file identifier for it.
    ///
    /// - Parameters:
    ///   - custody: Who holds the document.
    ///   - fileIdentifier: The film number the row above shows, or `nil` where the app found none.
    public static func foreignPolicyFile(custody: ForeignPolicyFileCustody, fileIdentifier: String?) -> ForeignPolicyFileText {
        let hasNumber = fileIdentifier != nil
        let through1979 = String(localized: "source.explorer.cfpf.typeValue",
                                 defaultValue: "State Dept. Central Foreign Policy File (1973–1979)")
        switch custody {
        case .nationalArchives:
            return ForeignPolicyFileText(
                typeValue: through1979,
                request: hasNumber
                    ? String(localized: "source.explorer.cfpf.cite.note",
                             defaultValue: "To request the original record from NARA, give them the file identifier above. Add any telegram channel and serial numbers, the from/to information, and the document’s date.")
                    : String(localized: "source.explorer.cfpf.cite.noNumber",
                             defaultValue: "The app found no film number in this source note. To request the original record from NARA, give them the whole note, any telegram number, the from/to information, and the document’s date."),
                resourcesNote: String(localized: "source.explorer.cfpf.note",
                                      defaultValue: "CFPF records are available as printouts from microfilm (P-Reels and N-Reels) at NARA and as P-Reel index descriptions and electronic telegrams in the AAD database. No API key is required for either resource."),
                offersAAD: true)
        case .stateDepartmentByDate:
            return ForeignPolicyFileText(
                typeValue: String(localized: "source.explorer.cfpf.typeValue.from1980",
                                  defaultValue: "State Dept. Central Foreign Policy File (from 1980 on)"),
                request: hasNumber
                    ? String(localized: "source.explorer.cfpf.cite.from1980",
                             defaultValue: "NARA says that the Department of State still holds its central files from 1980 on. To see the original record, send the Department a request under the Freedom of Information Act. Give the file identifier above, any telegram number, the from/to information, and the document’s date.")
                    : String(localized: "source.explorer.cfpf.cite.from1980.noNumber",
                             defaultValue: "NARA says that the Department of State still holds its central files from 1980 on. To see the original record, send the Department a request under the Freedom of Information Act. Give the whole note, any telegram number, the from/to information, and the document’s date."),
                resourcesNote: String(localized: "source.explorer.cfpf.note.from1980",
                                      defaultValue: "NARA’s frequently asked questions say which parts of this file it holds, and where to send a request for the rest."),
                offersAAD: false)
        case .stateDepartmentByFilm:
            return ForeignPolicyFileText(
                typeValue: through1979,
                request: hasNumber
                    ? String(localized: "source.explorer.cfpf.cite.filmed1980",
                             defaultValue: "NARA sends requests for film numbers from P80 on to the Department of State. To see the original record, send the Department a request under the Freedom of Information Act. Give the file identifier above, any telegram number, the from/to information, and the document’s date.")
                    // Two documents print a misprinted number, which the app doesn't show, so nothing is above.
                    : String(localized: "source.explorer.cfpf.cite.filmed1980.noNumber",
                             defaultValue: "NARA sends requests for film numbers from P80 on to the Department of State. To see the original record, send the Department a request under the Freedom of Information Act. Give the whole note, any telegram number, the from/to information, and the document’s date."),
                resourcesNote: String(localized: "source.explorer.cfpf.note.filmed1980",
                                      defaultValue: "The AAD database has index entries for documents dated through 1979, so it may list this one. No API key is required for either resource."),
                offersAAD: true)
        }
    }

    /// The button to the National Archives' questions and answers about the file, which was called a research guide.
    public static var foreignPolicyFileQuestionsLabel: String {
        String(localized: "source.explorer.cfpf.faqLink", defaultValue: "CFPF Frequently Asked Questions (PDF)")
    }

    // MARK: - The CIA's records

    /// Under the button to CREST. The National Archives has a record group for the CIA, 263, and its catalog describes it: what
    /// is true is that the app doesn't search there.
    public static var ciaNote: String {
        String(localized: "source.explorer.cia.note",
               defaultValue: "The app doesn’t search the NARA Catalog for CIA records. The CREST database (cia.gov/readingroom) holds declassified CIA documents, including released operational files and historical collections.")
    }

    /// The button to CREST, which searches for the job where the note gives its number.
    public static func crestLabel(jobNumber: String?) -> String {
        jobNumber != nil
            ? String(localized: "source.explorer.cia.crestLink", defaultValue: "Search CIA CREST for This Job Number")
            : String(localized: "source.explorer.cia.crestLinkGeneral", defaultValue: "Browse CIA CREST Database")
    }

    // MARK: - The National Archives' finding aids by period

    /// Under the link to the National Archives' page for a filing period: what that page has. One sentence served all five pages,
    /// and fitted none of them.
    public static func findingAidsNote(for page: CentralFilesPage) -> String {
        switch page {
        case .countrySeries, .numericalFile:
            return String(localized: "source.explorer.decimalPeriod.hint.early",
                          defaultValue: "The linked NARA page describes the finding aids for this period.")
        case .decimalFile:
            return String(localized: "source.explorer.decimalPeriod.hint",
                          defaultValue: "The filing manual for this period is available on the linked NARA page, which also describes the purport indexes. Box lists are available on-site at the National Archives at College Park.")
        case .subjectNumericFile:
            return String(localized: "source.explorer.decimalPeriod.hint.subjectNumeric",
                          defaultValue: "The filing manuals for this period are available on the linked NARA page. Box lists are available on-site at the National Archives at College Park.")
        case .foreignPolicyFile:
            return String(localized: "source.explorer.decimalPeriod.hint.foreignPolicy",
                          defaultValue: "The linked NARA page covers the central files of 1973 to 1979, and says that the Department of State still holds later ones.")
        }
    }

    // MARK: - A document with no source note

    /// Where the Department filed a document of this year, for a document that prints no source note and that the app matched to no
    /// roll. `nil` after 1910, when a source note says it.
    public static func likelyFiling(year: Int?) -> String? {
        guard let year else { return nil }
        switch year {
        case ..<1906:
            return String(localized: "source.explorer.noNote.series.diplomatic",
                          defaultValue: "Until August 1906, the Department of State filed its diplomatic correspondence by country. Those records are at the National Archives, in Record Group 59.")
        case 1906...1910:
            return String(localized: "source.explorer.noNote.series.numerical",
                          defaultValue: "Until August 1906, the Department of State filed its diplomatic correspondence by country. From then to 1910, its main file was the Numerical File, arranged by case number. Both are at the National Archives, in Record Group 59.")
        default:
            return nil
        }
    }

    /// Over the digitized series the app matched to a document from before the Numerical File.
    public static var countrySeriesIntro: String {
        String(localized: "source.explorer.countrySeries.intro",
               defaultValue: "This document is older than the Department’s Numerical File, which began in August 1906. The app matched its dateline and FRUS chapter to the digitized series below, and says how likely each one is. Open a roll and look for the document’s date.")
    }

    /// Under a roll whose title in the NARA Catalog misprints a year: the days that it covers, or `nil` for any other roll (row
    /// L187).
    ///
    /// A page shows a roll by the Catalog's own title. General Read's letter from Athens of August 3, 1876 (`frus1876` d174) is on
    /// the roll titled `Feb. 26-Aug. 19, 1878`, so without this the reader is sent to a year that isn't the letter's, with nothing
    /// to say why. Most of these titles are plainer, such as `Aug. 24-Nov. 20, 1661`.
    ///
    /// A roll whose dates run backwards has none, whatever its mark: the generator couldn't tell which of its years is wrong, so
    /// neither can the page, and a range drawn from the two would hide it.
    ///
    /// - Parameters:
    ///   - roll: The roll.
    ///   - locale: The locale that names its days.
    /// - Returns: The sentences, or `nil`.
    public static func misprintedRollTitle(_ roll: CountryRoll, locale: Locale = .autoupdatingCurrent) -> String? {
        guard roll.titleMisprintsYear == true, let first = roll.startISO.flatMap(day(iso:)),
              let last = roll.endISO.flatMap(day(iso:)), first <= last else { return nil }
        return String(format: String(localized: "source.explorer.countrySeries.misprintedTitle %@",
                                     defaultValue: "The NARA Catalog’s title for this roll misprints a year. The roll covers %@."),
                      SemanticMapDateRange(first, last).name(locale: locale))
    }

    /// What a roll is called: its title in the NARA Catalog, or "Untitled roll" for one of the twelve that the Catalog gives none (row
    /// L214).
    public static func rollName(_ roll: CountryRoll) -> String {
        roll.isUntitled ? String(localized: "source.explorer.countrySeries.untitled.name", defaultValue: "Untitled roll") : roll.title
    }

    /// Under a roll that the NARA Catalog gives no title: the days it covers, and whose list says so, or `nil` for any other roll (row
    /// L214, the owner's answer 1106).
    ///
    /// - Parameters:
    ///   - roll: The roll.
    ///   - locale: The locale that names its days.
    /// - Returns: The sentences, or `nil`.
    public static func untitledRoll(_ roll: CountryRoll, locale: Locale = .autoupdatingCurrent) -> String? {
        guard roll.isUntitled, let list = roll.datesFrom, let first = roll.startISO.flatMap(day(iso:)),
              let last = roll.endISO.flatMap(day(iso:)) else { return nil }
        return String(format: String(localized: "source.explorer.countrySeries.untitled %@ %@",
                                     defaultValue: "The NARA Catalog gives this roll no title. It covers %1$@, by the %2$@’s list of the film."),
                      SemanticMapDateRange(first, last).name(locale: locale), list)
    }

    /// A day written `yyyy-MM-dd`, as days since January 1, 1970, or `nil` where it isn't one.
    private static func day(iso: String) -> Int32? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        return SeriesMapArtifacts.day(year: parts[0], month: parts[1], day: parts[2])
    }

    // MARK: - Digitized rolls and scans

    /// Over the rolls of the Numerical File that hold a file number.
    ///
    /// - Parameters:
    ///   - fileIdentifier: The file number as the note gives it.
    ///   - rollCount: How many rolls follow: one holds the file, and of several, one does.
    public static func numericalFileRolls(fileIdentifier: String, rollCount: Int) -> String {
        rollCount == 1
            ? String(localized: "source.explorer.numericalFile.found.one",
                     defaultValue: "This digitized roll holds File No. \(fileIdentifier). Its documents are filed in numeric order by case, so page through the images to find it.")
            : String(localized: "source.explorer.numericalFile.found.many",
                     defaultValue: "File No. \(fileIdentifier) is on one of these digitized rolls. Their documents are filed in numeric order by case, so page through the images to find it.")
    }

    /// Over the scans, where more than one covers the file.
    ///
    /// - Parameters:
    ///   - fileIdentifier: The file number as the note gives it.
    ///   - rangeCount: How many scanned ranges cover it, two or more.
    public static func overlappingScans(fileIdentifier: String, rangeCount: Int) -> String {
        let ranges = rangeCount.formatted()
        return String(localized: "source.explorer.scans.multiple",
                      defaultValue: "NARA’s scans overlap here, and \(ranges) of its scanned file ranges cover \(fileIdentifier). The narrowest comes first, because it’s the most specific.")
    }

    /// Where the National Archives has scanned part of a file's class, and not this file.
    ///
    /// - Parameters:
    ///   - fileIdentifier: The file number as the note gives it.
    ///   - decimalClass: The class it belongs to.
    ///   - rangeCount: How many ranges of the class are scanned.
    public static func classOnlyPartlyScanned(fileIdentifier: String, decimalClass: String, rangeCount: Int) -> String {
        CountCopy.phrase(
            rangeCount,
            one: String(localized: "source.explorer.scans.classOnly.one",
                        defaultValue: "NARA has scanned %1$@ file range in decimal class %2$@, but it doesn’t cover %3$@. This class is only partly scanned."),
            many: String(localized: "source.explorer.scans.classOnly.many",
                         defaultValue: "NARA has scanned %1$@ file ranges in decimal class %2$@, but none covers %3$@. This class is only partly scanned."),
            then: [decimalClass, fileIdentifier])
    }

    // MARK: - The NARA Catalog key

    /// What the key is for, in the three places that ask for one. It is needed for a lot, a library and a record group, and for
    /// any search a reader types, so naming two of them said too little.
    public static var keyNeeded: String {
        String(localized: "source.explorer.noKey.explanation",
               defaultValue: "A free API key is required to search the NARA Catalog. Add your key in Settings → Connections.")
    }

    // MARK: - Archival Neighbors

    /// Why Source Explorer lists no archival neighbors.
    public static func noNeighbors(_ state: SourceExplorerPanels.RelatedEmptyState) -> String {
        switch state {
        case .noNeighbors:
            return noOtherDocument
        case .subjectNumericNoNeighbors:
            return String(localized: "source.explorer.related.empty.subjectNumeric",
                          defaultValue: "This source note cites the Subject-Numeric File, and no other document in your indexed volumes cites the same file. You can index more volumes and look again.")
        case .subjectNumericUnkeyed:
            return String(localized: "source.explorer.related.empty.subjectNumeric.unkeyed",
                          defaultValue: "This source note cites the Subject-Numeric File, but not in a form the app can match to other documents.")
        case .unmatched:
            return String(localized: "source.explorer.related.empty.unmatched",
                          defaultValue: "The app can’t match this source note to other documents. It matches a lot number, a central-files number, a film number, a CIA job number, a series in a record group, or a library’s collection.")
        case .noSourceNote:
            return String(localized: "source.explorer.related.empty.noSourceNote",
                          defaultValue: "This document has no source note, so the app can’t match it to other documents.")
        }
    }

    /// A document the app can match, with no neighbor in the volumes the reader has indexed: Source Explorer's sentence, and the
    /// Archival Neighbors list's when it opens from a document.
    private static var noOtherDocument: String {
        String(localized: "source.explorer.related.empty.noNeighbors",
               defaultValue: "No other document in your indexed volumes cites this archival source. You can index more volumes and look again.")
    }

    /// Under Source Explorer's Archival Neighbors when the search index didn't answer. It said that no other document cites the
    /// source, which the app hadn't found out.
    public static var neighborsUnavailable: String {
        String(localized: "source.explorer.related.empty.failed",
               defaultValue: "The app couldn’t look for archival neighbors, because the search index didn’t answer. Close Source Explorer and open it again.")
    }

    /// Why an Archival Neighbors list is empty: the list opens from a document, or from a collection, a file class or a volume's
    /// sources, and either in every indexed volume or in a scope.
    public enum EmptyNeighborsList: Equatable, Sendable, CaseIterable {
        /// The document gives nothing to match on: it has no source note, or one that names nothing the app matches.
        case documentUnmatched
        /// The document can be matched, and no other one in the volumes asked shares its source.
        case document
        /// The list opened from a source and not from a document, and none in the volumes asked cites it.
        case source
        /// The search index didn't answer.
        case failed
    }

    /// The sentence of an empty Archival Neighbors list.
    ///
    /// - Parameters:
    ///   - reason: Why it is empty.
    ///   - isScoped: Whether the list looks in one volume or one subseries. A document with nothing to match on, and an index that
    ///     didn't answer, read the same in any scope.
    public static func emptyNeighborsList(_ reason: EmptyNeighborsList, isScoped: Bool) -> String {
        switch reason {
        case .documentUnmatched:
            return String(localized: "archivalNeighbors.empty.unmatched",
                          defaultValue: "The app can’t match this document to others. For that, it needs a source note with a lot number, a central-files number, a film number, a CIA job number, a series in a record group, or a library’s collection.")
        case .failed:
            return String(localized: "archivalNeighbors.empty.failed",
                          defaultValue: "The app couldn’t look for archival neighbors, because the search index didn’t answer. Close this list and open it again.")
        case .document where isScoped:
            return String(localized: "archivalNeighbors.empty.scoped.document",
                          defaultValue: "No other document in this scope cites this archival source. Choose All volumes to search everything you’ve indexed.")
        case .document:
            return noOtherDocument
        case .source where isScoped:
            return String(localized: "archivalNeighbors.empty.detail.scoped",
                          defaultValue: "No document in this scope cites this archival source. Choose All volumes to search everything you’ve indexed.")
        case .source:
            return String(localized: "archivalNeighbors.empty.detail",
                          defaultValue: "No document in your indexed volumes cites this archival source. You can index more volumes and look again.")
        }
    }

    /// Under a list that stops short of every document sharing the source, in Source Explorer and in the Archival Neighbors list,
    /// which sent the reader to Source Explorer for the rest. Both show the same thirty.
    ///
    /// - Parameter count: How many more there are.
    public static func neighborsNotShown(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "source.explorer.related.overflow.one",
                                     defaultValue: "Not shown: %@ more document that shares this source."),
                         many: String(localized: "source.explorer.related.overflow.many",
                                      defaultValue: "Not shown: %@ more documents that share this source."))
    }

    // MARK: - A lot the catalog doesn't list

    /// Under a series the app matched by a collection's name, since the National Archives' record doesn't list the lot.
    public static var possibleSeriesNote: String {
        String(localized: "source.explorer.curatedLot.possible.note",
               defaultValue: "Confirm the lot number with NARA before you cite this series.")
    }

    // MARK: - A lot the app's own records resolve

    /// Under a lot's series, where the record gives an entry number.
    public static var entryNumberNote: String {
        String(localized: "source.explorer.lotFile.cite.note",
               defaultValue: "When you ask NARA for the original records, give the HMS/MLR entry number with the lot number. NARA’s staff use it to find the series.")
    }

    /// Under every lot's series: what the match rests on, and that the record may have no scans.
    public static var lotSeriesNote: String {
        String(localized: "source.explorer.lotFile.bundled.note",
               defaultValue: "The app found this series by its lot number. NARA’s record describes the series as a whole, and may have no scans of its pages.")
    }
}
