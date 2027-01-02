// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - CentralFilesDatelineTests

/// The four kinds of pre-1906 letter that Source Explorer placed wrongly or not at all (#2316), and the letters near
/// them that the rules must leave alone.
///
/// Every letter is copied from an index of the whole series, and is answered from the central files' index and the
/// register of chiefs of mission that the app ships. The same rules were measured over all 39,273 documents that the
/// pre-1906 section checks; the plan's record of row L163 has the counts.
struct CentralFilesDatelineTests {

    /// A letter as the index holds it, with the rolls it belongs on.
    struct Letter: Sendable, CustomTestStringConvertible {
        /// Its volume and document.
        let id: String
        /// Its header, which says who wrote to whom.
        let header: String
        /// Its dateline.
        let dateline: String
        /// Its chapter titles, from the root.
        let path: [String]
        /// The geo key its rolls are found by, or none where Source Explorer should have no answer.
        let geoKey: String
        /// The NAID of the last of its rolls.
        let roll: String
        /// The day the index gives it, where its dateline prints none.
        let indexed: String?

        init(_ id: String, _ header: String, _ dateline: String, _ path: [String],
             _ geoKey: String = "", _ roll: String = "", indexed: String? = nil) {
            (self.id, self.header, self.dateline, self.path) = (id, header, dateline, path)
            (self.geoKey, self.roll, self.indexed) = (geoKey, roll, indexed)
        }

        var testDescription: String { id }
    }

    /// Source Explorer's answers for a letter.
    private func homes(of letter: Letter) throws -> [CentralFilesResolution] {
        CentralFilesClassifier.documentHomes(
            header: letter.header, dateline: letter.dateline, sectionPath: letter.path,
            index: try #require(CentralFilesIndexStore.shared), roster: .bundled,
            rollDates: letter.indexed.map { .indexed(from: $0, through: $0) })
    }

    /// Each answer in a line: the series, how sure it is, the country, and the last of its rolls.
    private func answers(for letter: Letter) throws -> [String] {
        try homes(of: letter).map { home in
            let found = home.classification
            return line(found.category, found.confidence, found.geoKeys.first ?? "", home.rolls.last?.naId ?? "")
        }
    }

    /// The line `answers(for:)` gives for an answer.
    private func line(_ category: CentralFilesSeriesCategory, _ confidence: CentralFilesConfidence,
                      _ geoKey: String, _ roll: String) -> String {
        "\(category) \(confidence) \(geoKey) \(roll)"
    }

    // MARK: Kind 2: a U.S. mission in a form the list lacked

    /// One letter for each of the 62 forms that 141 datelines in 47 volumes print: the abbreviations, the French, and
    /// the misprints. Most had been read as letters from somewhere abroad, and guessed to be despatches at Possible.
    static let unlistedMissionForms: [(letter: String, header: String, dateline: String, chapter: String)] = [
        ("frus1902 d507", "Mr. Reid to Mr. Hay.", "American Special Embassy, Brook House, London, July 14, 1902.", "Great Britain"),
        ("frus1902 d493", "Mr. Choate to Mr. Hay.", "American, Embassy, London, July 10, 1902.", "Great Britain"),
        ("frus1870 d196", "Mr. Bancroft to Mr. Fish.", "American-Legation, Berlin, July 2, 1870. (Received July 21, 1870.)", "[Correspondence relating to the proposed international gold coinage.]"),
        ("frus1905 d473", "Minister Powell to the Secretary of State.", "Amreican Legation, Port au Prince, March 21, 1905.", "Haiti"),
        ("frus1897 d136", "Mr. Porter to Mr. Sherman.", "Embassy of the United State, Paris, November 20, 1897.", "France"),
        ("frus1900 d619", "Mr. White to Mr. Hay.", "Embassy of the United Statee, Berlin, April 30, 1900.", "Germany"),
        ("frus1903 d446", "Mr. White to Mr. Hay.", "Embassy of the Unted States, London, December 24, 1902.", "Great Britain"),
        ("frus1895p1 d305", "Mr. Eustis to Mr. Olney.", "Embassy of United States, Paris, November 7, 1895. (Received November 19.)", "France"),
        ("frus1894app1 d182", "Mr. Bayard to Mr. Gresham.", "Embassy op the United States, London, April 11, 1894. (Received April 23.)", "II. Enforcement of regulations respecting fur seals"),
        ("frus1900 d405", "Mr. Jackson to Mr. Hay.", "Embassy or the United States, Berlin, August 23, 1900.", "China"),
        ("frus1899 d587", "Mr. Peirce to Mr. Hay.", "Emrassy of the United States, St. Petersburg, November 23, 1898.", "Russia"),
        ("frus1863p1 d151", "Mr. Adams to Mr. Seward.", "L egation of the United States, London, April 9, 1863.", "Great Britain."),
        ("frus1865p2 d352", "Mr. Bigelow to Mr. Seward", "Legatici of the United States, Paris, February 7, 1865.", "France."),
        ("frus1867p2 d114", "Mr. Asboth to Mr. Seward", "Legatioin of the United States, Buenos Ayres, May 27, 1867.", "Argentine Republic."),
        ("frus1866p1 d328", "Mr. Bigelow to Mr. Seward", "Legation des Etats Unis, Paris, le November 30, 1866.", "Mexico"),
        ("frus1879 d163", "No. 141. Mr. Cramer to Mr. Evarts.", "Legation gf the United States, Copenhagen, November 21, 1878. (Received December 13.)", "Denmark."),
        ("frus1875v02 d123", "No. 422. Mr. Foster to Mr. Fish.", "Legation o the United States, Mexico, March 23, 1875. (Received July 22.)", "Mexico."),
        ("frus1892 d325", "Mr. Smith to Mr. Blaine.", "Legation of the Ignited States, St. Petersburg, April 12, 1892. (Received April 28.)", "Russia"),
        ("frus1866p2 d341", "Mr. Riotte to Mr. Seward.", "Legation of the U S. of America, Costa Rica, San José, December 10, 1865.", "Costa Rica."),
        ("frus1888p1 d66", "No. 66. Mr. Hall to Mr. Bayard.", "Legation of the U. S. in Central America, Guatemala, September 27, 1887. (Received October 14.)", "Central America"),
        ("frus1864p4 d102", "Mr. Motley to Mr. Seward.", "Legation of the U. S. of America at Vienna, October 26, 1863.", "Austria."),
        ("frus1867p1 d543", "Mr. Bancroft to Mr. Seward.", "Legation of the Unied States, Berlin, November 1, 1867.", "Prussia."),
        ("frus1888p1 d686", "No. 684. Mr. Thompson to Mr. Bayard.", "Legation of the United Btates, Port au Prince, Hayti, November 25, 1888. (Received December 10.)", "Hayti"),
        ("frus1886 d393", "No. 388. Mr. Strobel to Mr. Bayard.", "Legation of the United Smates, Madrid, September 8, 1886. (Received September 27.)", "Spain"),
        ("frus1887 d243", "No. 243. Mr. McLane to Mr. Bayard.", "Legation of the United Spates, Paris, May 12, 1887. (Received May 27.)", "France"),
        ("frus1868p2 d509", "Mr. Hovey to Mr. Seward.", "Legation of the United Staes, Lima, Peru, August 28, 1868.", "Peru."),
        ("frus1883 d462", "No. 463. Mr. Phelps to Mr. Frelinghuysen.", "Legation of the United Stages, Lima, December 23, 1883. (Received January 26.)", "Peru."),
        ("frus1866p2 d260", "Mr. Kirk to Mr. Seward.", "Legation of the United State, Buenos Ayres, July 7, 1866.", "Argentine Republic."),
        ("frus1878 d93", "No. 88. Mr. Holcombe to Mr. Evarts.", "Legation of the United State s Peking, June 24, 1878. (Received September 2.)", "China."),
        ("frus1865p4 d825", "Mr. Harvey to Mr. Seward.", "Legation of the United Stated, Lisbon, April 28, 1865.", "Portugal"),
        ("frus1871 d160", "Mr. Washburne to Mr. Fish", "Legation of the United, States, Paris, June 15, 1871. (Received June 29.)", "France."),
        ("frus1871 d112", "Mr. Washburne to Mr. Fish", "Legation of the United-States, Paris, January 23, 1871. (Received February 17.)", "France."),
        ("frus1864p2 d102", "Mr. Adams to Mr. Seward.", "Legation of the United. States, London, August 18, 1864.", "Great Britain. (Continued.)"),
        ("frus1872p1 d253", "No. 253. Mr. Turner to Mr. Fish.", "Legation of the United’ States, . Monrovia, Liberia, October 25, 1871. (Received Nov. 27.)", "Liberia."),
        ("frus1878 d37", "No. 32. Mr. Kasson to Mr. Evarts.", "Legation of the United’States, Vienna, June 5, 1878. (Received June 20.)", "Austria-Hungary."),
        ("frus1864p4 d341", "Mr. Marsh to Mr. Seward.", "Legation of the Unitee States, Turin, July 20, 1863.", "Italy."),
        ("frus1866p2 d256", "Mr. Kirk to Mr. Seward.", "Legation of the Untted States, Buenos Ayrcs, May 12, 1866.", "Argentine Republic."),
        ("frus1866p3 d213", "Mr. Burton to Mr. Seward", "Legation of the Utited States, Bogota, November 20, 1866.", "United States of Colombia."),
        ("frus1872p1 d280", "No. 280. Mr. Nelson to Mr. Fish.", "Legation of the. United States, Mexico, January 9, 1872. (Received January 29.)", "Mexico."),
        ("frus1863p2 d395", "Mr. Pruyn to Mr. Seward", "Legation of this United States in Japan, Yokohama, June 24, 1863.", "Japan."),
        ("frus1866p1 d13", "Mr. Adams to Mr. Seward.", "Legation of tue United States, London, December 14, 1865.", "Great Britain."),
        ("frus1862 d633", "Mr. Morris to Mr. Seward.", "Legation of United States of America, Constantinople, October 16, 1862.", "Turkey."),
        ("frus1864p4 d214", "Mr. Sanford to Mr. Seward.", "Legation of. the United States, Brussels, February 2, 1864.", "Belgium."),
        ("frus1867p1 d183", "Mr. Adams to Lord Stanley", "Legation ofthe United States, London, November 20, 1867.", "Great Britain."),
        ("frus1888p2 d308", "No. 1021. Mr. Winchester to Mr. Bayard.", "Legation on the United States, Berne, October 17, 1887. (Received October 29.)", "Switzerland"),
        ("frus1870 d12", "Mr. Geo. H. Yeaman to Mr. Fish.", "Legation op the United States, Copenhagen, July 26, 1870.", "Denmark."),
        ("frus1872p1 d439", "No. 440. Mr. Andrews to Mr. Fish.", "Legation or the United States, Stockholm, April 8, 1872. (Received April 25.)", "Sweden and Norway."),
        ("frus1873p1v1 d11", "No. 9. Mr. White to Mr. Fish.", "Legation to the Argentine Republic, Buenos Ayre, May 14, 1873. (Received June 21.)", "III.—Argentine Republic."),
        ("frus1864p2 d64", "Mr. Adams to Mr. Seward.", "Legation to the United States. London, July 7, 1864.", "Great Britain. (Continued.)"),
        ("frus1866p1 d484", "Mr. Motley to Mr. Seward.", "Legation, of the United States, Vienna, April 10, 1866.", "Austria."),
        ("frus1890 d294", "Mr. Snowden to Mr. Blaine.", "Legationof the United States, Athens, January 24, 1890. (Received February 15.)", "Greece."),
        ("frus1865p4 d1026", "Mr. Morris to Mr. Hunter.", "Legaton of the United States of America, Constantinople, May 3, 1865.", "Turkey"),
        ("frus1866p1 d276", "Mr. Bigelow to Mr. Seward", "Legtion of the United States, Paris, April 28, 1866.", "France."),
        ("frus1866p1 d101", "Mr. Adams to Mr. Seward.", "Ligation of the United States, London, May 25, 1866.", "Great Britain."),
        ("frus1874 d77", "No. 75. Mr. Williamson to Mr. Fish.", "United Spates Legation in Central America, Amapala, Honduras, Nov. 5, 1873. (Received Dec. 2.)", "Central American States."),
        ("frus1865p2 d444", "Mr. Bigelow to Mr. Seward", "United Staites Legation, Paris, October 6, 1865.", "France."),
        ("frus1872p1 d22", "No. 22. Mr. Clapp to Mr. Hunter", "United Stated Legation., Buenos Ayres, August 10, 1872. (Received September 23.)", "Argentine Republic."),
        ("frus1900 d373", "Mr. Porter to the Secretary of State.", "United States Embassy to France, Paris, September 12, 1900.", "China"),
        ("frus1903 d195", "Mr. Beaupré to Mr. Hay.", "United States Legatinon, Bogotá, October 10, 1903. (Received October 14, 2.59 p.m.)", "Colombia"),
        ("frus1867p1 d364", "Mr. Ewing to Mr. Seward", "United States Légation, The Hague, June 30, 1867.", "The Netherlands."),
        ("frus1874 d209", "No. 207. Mr. Wing to Mr. Fish.", "United States. Legation, Quito, Ecuador, December 6, 1873. (Received December 30.)", "Ecuador."),
        ("frus1872p1 d419", "No. 420. Mr. Adee to Mr. Fish.", "United-States Legation to Spain, Madrid, April 22, 1872. (Received May 9.)", "Spain."),
    ]

    @Test("A U.S. mission's dateline is its despatch, Likely, in every form the volumes print (#2316)",
          arguments: unlistedMissionForms)
    func everyMissionFormIsADespatch(_ letter: String, _ header: String, _ dateline: String, _ chapter: String) {
        let classified = CentralFilesClassifier.classify(header: header, dateline: dateline, chapterCountry: chapter)
        #expect(classified.map(\.category) == [.despatches], "\(letter): \(classified)")
        #expect(classified.first?.confidence == .high, "\(letter): \(classified)")
    }

    /// An unlisted form is read only where it opens the dateline. A foreign legation accredited here prints the same
    /// words after its own name, and a letter that reached our embassy prints them in its receipt.
    @Test("The words of a U.S. mission's name after another nation's, or in a receipt, name no U.S. mission", arguments: [
        // frus1865p3 d454
        "Mexican Legation to the United States of America, Washington, October 25, 1865.",
        // frus1864p3 d304
        "Legation of France to the United States, New York, November 12, 1864.",
        // frus1899 d90
        "Foreign Affairs [, undated]. (Received at United States embassy at Paris December 16, 1899.)",
    ])
    func anotherNationsMissionIsNotOurs(_ dateline: String) {
        #expect(!CentralFilesClassifier.isUSMissionDateline(dateline.lowercased()))
    }

    // MARK: Kind 3: whose mission the dateline names

    /// Notes that a chapter's title gave to another country, to our own minister there, or to no one: Romero's in the
    /// French legation's chapter; four legations whose names hold ours; four in a chapter on another country, or on
    /// Central America; Reyes's on a special mission of his own; and two in chapters that name no country. And two of
    /// Central American legations that have rolls of their own, in chapters whose titles name another state first: the roll
    /// that all five share comes after (#2358).
    static let notesByTheirDateline = [
        Letter("frus1865p3 d456", "Mr. Romero to Mr. Seward",
               "Mexican Legation to the United States of America, New York, November 20, 1865.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "mexico", "188143736"),
        Letter("frus1871 d73", "Mr. Perez to Mr. Fish",
               "Legation of the United States of Colombia, Washington, D. C., February 7, 1871. (Received February 7.)",
               ["Colombia."], "colombia", "188104484"),
        Letter("frus1891 d39", "Senhor Mendonça to Mr. Blaine.",
               "Legation of the United States of Brazil, Washington, January 31, 1891.",
               ["Brazil", "Correspondence with the Legation of Brazil at Washington."], "brazil", "188038330"),
        Letter("frus1885 d702", "Mr. Soteldo to Mr. Bayard.",
               "Legation of the United States of Venezuela, Washington, April 2, 1885. (Received April 3.)",
               ["Venezuela", "Correspondence with the Legation of Venezuela at Washington."], "venezuela", "188286326"),
        Letter("frus1867p2 d382", "Mr. Romero to Mr. Seward",
               "Mexican Legation of the United States of America, Washington, April 13, 1867.",
               ["Correspondence.", "Mexico.", "Correspondence with the Mexican legation."], "mexico", "188145211"),
        Letter("frus1865p3 d425", "Mr. de Geofroy to Mr. Seward",
               "Legation of France to the United States, Washington, January 12, 1865.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "france", "188123754"),
        Letter("frus1870 d216", "Baron Gerolt to Mr. Fish.",
               "Legation of the North German Union, Washington, February 25, 1870. (Received February 26.)",
               ["IV.—Miscellaneous correspondence relating to foreign affairs.", "China."], "germany", "188183361"),
        Letter("frus1891 d80", "Señor Guirola to Mr. Blaine.",
               "Legation of the Republic of Salvador, Washington, February 3, 1891. (Received February 4.)",
               ["Central America", "Correspondence with the Legation of Salvador at Washington."], "el salvador", "188253623"),
        Letter("frus1898 d1048", "Mr. Gana to Mr. Sherman.",
               "Legation of Chile, Washington, February, 17, 1898.",
               ["Spain", "Messages of condolence"], "chile", "188236569", indexed: "1898-02-17"),
        Letter("frus1903 d319", "General Reyes to Mr. Hay.",
               "Legation of Colombia on Special Mission, Washington, December 23, 1903.",
               ["Colombia", "Relations of the United States with Colombia and the Republic of Panama"], "colombia", "188107012"),
        Letter("frus1894app1 d180", "Sir Julian Pauncefote to Mr. Gresham.",
               "British Embassy, Washington, April 11, 1894.",
               ["II. Enforcement of regulations respecting fur seals"], "great britain", "188087522"),
        Letter("frus1898 d1180", "Mr. Hoshí to Mr. Day.",
               "Legation of Japan, Washington, July 19, 1898.",
               ["Miscellaneous", "Entrance of neutral men-of-war into blockaded ports"], "japan", "187991984"),
        Letter("frus1862 d717", "Mr. Molina to Mr. Seward.",
               "Legation of Nicaragua, Washington, October 9, 1862.",
               ["Correspondence.", "Costa Rica, Nicaragua, and Honduras."], "nicaragua", "188251400"),
        Letter("frus1896 d74", "Mr. Calvo to Mr. Olney.",
               "Legation of Costa Rica, Washington, May 1, 1896.",
               ["Costa Rica", "Arbitration of the boundary dispute between Nicaragua and Costa Rica"], "costa rica", "188255399"),
    ]

    @Test("A foreign legation's note is its own country's, whatever chapter it's printed in (#2316)",
          arguments: notesByTheirDateline)
    func aLegationsNoteIsItsOwnCountrys(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .high, letter.geoKey, letter.roll)])
    }

    /// Despatches printed in a chapter on another country, the first six in a form the list lacked, or in one whose
    /// title gives no country that the despatch rolls are filed under.
    static let despatchesByTheirDateline = [
        Letter("frus1865p3 d697", "Mr. Motley to Mr. Seward",
               "Legation of the U. S. of America at Vienna, November 24, 1863.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "austria", "189206565"),
        Letter("frus1866p1 d328", "Mr. Bigelow to Mr. Seward",
               "Legation des Etats Unis, Paris, le November 30, 1866.",
               ["Correspondence.", "Mexico"], "france", "188691160"),
        Letter("frus1900 d373", "Mr. Porter to the Secretary of State.",
               "United States Embassy to France, Paris, September 12, 1900.",
               ["China", "Negotiations of the Powers for the restoration of order in China.", "France."], "france", "188720529"),
        Letter("frus1900 d405", "Mr. Jackson to Mr. Hay.",
               "Embassy or the United States, Berlin, August 23, 1900.",
               ["China", "Negotiations of the Powers for the restoration of order in China.", "Germany."], "germany", "188854817"),
        Letter("frus1900 d434", "Mr. Choate to Mr. Hay.",
               "United States Embassy, London, August 27, 1900.",
               ["China", "Negotiations of the Powers for the restoration of order in China.", "Great Britain."], "great britain", "188590864"),
        Letter("frus1900 d454", "Mr. Iddings to Mr. Hay.",
               "United States Embassy, Rome, July 3, 1900.",
               ["China", "Negotiations of the Powers for the restoration of order in China.", "Italy."], "italian states", "189016783"),
        Letter("frus1865p3 d345", "Mr. Bigelow to Mr. Seward",
               "Legation of the United States, Paris, February 17, 1865.",
               ["Correspondence.", "Mexico."], "france", "188687931"),
        Letter("frus1865p3 d744", "Mr. Motley to Mr. Seward",
               "United States Legation, Vienna, February 27, 1866.",
               ["Correspondence.", "Mexico.", "Austrian troops for Mexico."], "austria", "189207646"),
        Letter("frus1898 d716", "Mr. Bryan to Mr. Sherman.",
               "Legation of the United States, Petropolis, April 29, 1898.",
               ["Spain", "Proclamations and decrees of neutrality"], "brazil", "188343694"),
        Letter("frus1894app1 d9", "Mr. Sill to Mr. Gresham.",
               "Legation of the United States, Seoul, Korea, May 17, 1894. (Received June 12.)",
               ["I. Chinese-Japanese war"], "korea", "188408828"),
        Letter("frus1864p4 d166", "Mr. Judd to Mr. Seward.",
               "United States Legation, Berlin, April 7, 1864.",
               ["Correspondence.", "Prussia."], "germany", "188815981"),
        Letter("frus1877 d10", "No. 10. Mr. Osborn to Mr. Evarts.",
               "United States Legation, Buenos Ayres, May 9, 1877. (Received June 25.)",
               ["CorrespondenceArgentine Republic."], "argentina", "188926683"),
        Letter("frus1905 d55", "Minister Bryan to the Acting Secretary of State.",
               "American Legation, Lisbon, Portugal, July 5, 1905.",
               ["CircularsCorrespondence", "Death of Secretary of State John Hay"], "portugal", "188808230"),
    ]

    @Test("A U.S. mission's letter is its own post's despatch, whatever chapter it's printed in (#2316)",
          arguments: despatchesByTheirDateline)
    func aMissionsLetterIsItsOwnPostsDespatch(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.despatches, .high, letter.geoKey, letter.roll)])
    }

    /// The Archives files our mission to the Papal States and the one to Italy together, under the Italian States, and
    /// their rolls overlap by date.
    @Test("A despatch from Rome before 1868 is on the Papal States' roll, and one from Florence on Italy's (#2316)")
    func romeAndFlorenceHaveRollsOfTheirOwn() throws {
        let rome = Letter("frus1867p1 d635", "Mr. King to Mr. Seward.",
               "Legation of the United States, Rome, July 2, 1867.",
               ["Correspondence.", "Rome."], "italian states", "189003384")
        #expect(try homes(of: rome).map { $0.rolls.map(\.naId) } == [["188998931", "189003384"]])
        let florence = Letter("frus1866p2 d105", "Mr. Marsh to Mr. Seward.",
               "Legation of the United States, Florence, May 28, 1866.",
               ["Correspondence.", "Italy."], "italian states", "189004153")
        #expect(try homes(of: florence).map { $0.rolls.map(\.naId) } == [["188998931", "189004153"]])
        #expect(try homes(of: florence).first?.classification.confidence == .high)
    }

    /// A mission to Bolivia that wrote from Lima, and a telegram from Guatemala that went by way of the City of Mexico:
    /// the first place a dateline names is the mission's.
    @Test("A U.S. mission that names a second country keeps its own (#2316)", arguments: [
        Letter("frus1880 d67", "No. 67. Mr. Adams to Mr. Evarts.",
               "Legation of the United States to Bolivia, Lima, Peru, June 14, 1880. (Received July 29.)",
               ["Bolivia"], "bolivia", "189318424"),
        Letter("frus1890 d75", "Mr. Mizner to Mr. Blaine.",
               "Legation of the United States, Guatemala, August 27, 1890. (City of Mexico, August 28, 1890.)",
               ["Central America."], "central america", "188478673"),
    ])
    func aMissionsFirstPlaceIsItsOwn(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.despatches, .high, letter.geoKey, letter.roll)])
    }

    /// Its own chapter makes a legation's note no less sure than another chapter does: from New York, from Newport,
    /// with no place, from Washington in Spanish, for two legations at once, from Mexico itself, and a telegram the
    /// Chilean minister handed over. The third from the end is Venezuela's, whose name held ours.
    @Test("In its own chapter too, a letter from the legation its dateline names is its note, Likely (#2316)", arguments: [
        Letter("frus1881 d487", "No. 483. Señor Navarro to Mr. Evarts.",
               "Legation of Mexico, New York, November 15, 1880. (Received November 17.)",
               ["Mexico", "Correspondence with the legation of Mexico at Washington."], "mexico", "188149369"),
        Letter("frus1881 d12", "No. 12. Mr. Carrié to Mr. Blaine.",
               "Argentine Legation, New York, November 28, 1881. (Received November 29.)",
               ["Argentine Republic.", "Correspondence with the legation of the Argentine Republic at Washington."], "argentina", "188024118"),
        Letter("frus1891 d512", "Sir Julian Pauncefote to Mr. Wharton.",
               "British Legation, Newport, R. I., August 8, 1891.",
               ["Great Britain", "Correspondence with the British Legation at Washington."], "great britain", "188084788"),
        Letter("frus1865p2 d128", "Mr. Burnley to Mr. Seward",
               "British Legation, February 17, 1865.",
               ["Correspondence.", "Correspondence with British legation."], "great britain", "188064340"),
        Letter("frus1881 d120", "No. 120. Mr. Martinez to Mr. Blaine.",
               "Legacion de Chile, Washington, October 28, 1881.",
               ["Chili", "Correspondence with the legation of Chili at Washington."], "chile", "188235142"),
        Letter("frus1866p2 d541", "Mr. Barreda and Mr. Buruaga to Mr. Seward.",
               "Legations of Peru and Chili, New York, June 7, 1866.",
               ["Correspondence.", "Peruvian legation."], "peru", "188261284"),
        Letter("frus1868p2 d602", "Señor Ribas to Mr. Seward.",
               "Legation of the United States of Venezuela, West Camp, Ulster Co., N. Y., July 24, 1868.",
               ["Correspondence.", "Venezuela.", "Legation of Venezuela."], "venezuela", "188284516"),
        Letter("frus1884 d265", "No. 265. Mr. Romero to Mr. Frelinghuysen.",
               "Legation of Mexico in the United States, Mexico, June 12, 1884. (Received June 16.)",
               ["Mexico.", "Correspondence with the legation of Mexico at Washington."], "mexico", "188153647"),
        Letter("frus1891 d299", "Copy of telegram handed to the Second Assistant Secretary of State by the Chilean minister at Washington.",
               "Legation of Chile, April 2, 1891.",
               ["Chile", "Correspondence with the Legation of Chile at Washington."], "chile", "188235852"),
    ])
    func aLegationsNoteInItsOwnChapter(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .high, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "The dateline names a foreign legation or embassy, so this is a note from that mission.")
    }

    /// Neither a paper the British legation passed on nor the German embassy's memorandum says who wrote to whom, so
    /// each rests on its chapter. So does a letter from the British legation at Lima, which wrote Lord Stanley and not
    /// the Department.
    @Test("In a legation's chapter, a paper with no sender, or from its country's legation elsewhere, stays Possible", arguments: [
        Letter("frus1865p2 d289", "[Untitled]",
               "[Communicated by the British legation June 14, 1865, and referred to in the preceding note.]",
               ["Correspondence.", "Correspondence with British legation."], "great britain", "188065083"),
        Letter("frus1894app1 d737", "Memorandum.",
               "German Embassy, January 24, 1894.",
               ["VI. Affairs in the Samoan Islands", "Correspondence Between the Department of State and the German Embassy."], "germany", "188191359"),
        Letter("frus1868p1 d187", "Mr. Jorningham to Lord Stanley",
               "British Legation, Lima, January 27, 1868.",
               ["Correspondence.", "British legation."], "great britain", "188067949"),
    ])
    func aLegationsOwnChapterStillDecides(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .medium, letter.geoKey, letter.roll)])
    }

    // MARK: Kind 1: a dateline that names no place abroad

    /// A date alone, or with the day of the week; no date; a telegram's; a lodge's year of light; an office here; and
    /// towns here, with their state and without.
    static let noPlaceAbroad = [
        Letter("frus1906p1 d18", "Mr. Adee to Duke de Arcos.",
               "August 5, 1901.",
               ["Argentine Republic", "Treaty between Argentina and Spain dispensing with authentication of signatures of letters rogatory"]),
        Letter("frus1865p4 d632", "Municipal Council of Toronto",
               "Tuesday, April 18, 1865.",
               ["Great Britain and dependencies"]),
        Letter("frus1865p4 d75", "Corps Legislatif, Deputies of the Left",
               "undated",
               ["France"], indexed: "1865-04-30"),
        Letter("frus1864p4 d51", "The extradition of Colonel Arguelles.",
               "[undated.]",
               ["Correspondence.", "Spain."], indexed: "1864-06-01"),
        Letter("frus1864p1 d180", "Laird Brothers to her Majesty’s Foreign Office.",
               "[Telegram. — October 29, 1863.]",
               ["Correspondence.", "Great Britain.", "Correspondence between Her Majesty’s Government and Messrs. Laird Brothers."]),
        Letter("frus1865p4 d92", "Toleration and Progress Lodge",
               "24th day of the 3d month, in the year of light 5865",
               ["France"], indexed: "1865-06-18"),
        Letter("frus1863p2 d601", "Mr. Coffey to Mr. Seward.",
               "Attorney General’s Office, July 27, 1863.",
               ["Selections from consular correspondence.", "Great Britain."]),
        Letter("frus1886 d258", "No. 254. Messrs. Cushing and McKenney to Mr. Bayard.",
               "Portland, Me., July 3, 1886. [Received July—.]",
               ["Great Britain", "Selections from Correspondence of the Department of State with parties interested in American Fishing Vessels Molested in Canadian Waters."]),
        Letter("frus1867p1 d26", "Mr. O’Connell to Mr. Seward.",
               "Lafayette, Indiana, November 10, 1866.",
               ["Correspondence.", "Great Britain."]),
    ]

    @Test("A dateline that names no place, or one in the United States, is no guess at a despatch (#2316)",
          arguments: noPlaceAbroad)
    func noPlaceAbroadIsNoDespatch(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [])
    }

    /// The letters nearest those: Newport in Wales, which names no country, an embassy that names no place, and a
    /// letter to our minister at Buenos Ayres from a citizen there.
    @Test("A letter from abroad is still guessed to be a despatch", arguments: [
        Letter("frus1865p4 d527", "Watch Committee of the Corporation of Newport",
               "Newport, May 2, 1865",
               ["Great Britain and dependencies"], "great britain", "188541930"),
        Letter("frus1901 d228", "Mr. White to Mr. Hay.",
               "Embassy, December 20, 1901.",
               ["Great Britain", "Award by Great Britain of £600 to Charles Lillywhite, a naturalized United States citizen, on account of his arrest, false imprisonment, and deportation from New Zealand to England"], "great britain", "188593484"),
        Letter("frus1865p4 d17", "Mr. Tomas Guido to Mr. Kirk.",
               "Buenos Ayres, May 30, 1865.",
               ["Argentine Republic"], "argentina", "188924704"),
    ])
    func aPlaceAbroadIsStillAGuess(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.despatches, .medium, letter.geoKey, letter.roll)])
    }

    /// A summer address that names no Washington, in chapters on its own country, on another, and on none.
    @Test("A foreign legation's note from its summer address is its note, and says why (#2316)", arguments: [
        Letter("frus1906p1 d19", "Duke de Arcos to Mr. Hay.",
               "Legation of Spain, Manchester, Mass., August 7, 1901.",
               ["Argentine Republic", "Treaty between Argentina and Spain dispensing with authentication of signatures of letters rogatory"], "spain", "188223756"),
        Letter("frus1898 d296", "Sir Julian Pauncefote to Mr. Day.",
               "British Embassy, New London, Conn., July 25, 1898.",
               ["Great Britain", "Settlement of Bering claims award"], "great britain", "188091702"),
        Letter("frus1898 d1172", "Mr. Brun to Mr. Day.",
               "Danish Legation, Bar Harbor, Me., July 20, 1898.",
               ["Miscellaneous", "Entrance of neutral men-of-war into blockaded ports"], "denmark", "188111714"),
        Letter("frus1902 d685", "Signor Mayor des Plan dies to Mr. Hay.",
               "Royal Embassy of Italy, Manchester, Mass., September 5, 1902.",
               ["Italy", "Accident to President Roosevelt."], "italy", "188013602"),
    ])
    func aLegationsSummerAddress(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .high, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "The dateline names a foreign legation or embassy, so this is a note from that mission.")
    }

    /// Burlingame wrote from New York, on leave, and Noyes's telegram names no place.
    @Test("A letter to the Secretary by the U.S. minister of its chapter's country is his despatch (#2316)", arguments: [
        (letter: Letter("frus1866p1 d387", "Mr. Burlingame to Mr. Seward",
               "New York, February 28, 1866.",
               ["Correspondence.", "China."], "china", "189031839"),
         minister: "Anson Burlingame, U.S. Envoy Extraordinary and Minister Plenipotentiary to China (1861–1867)"),
        (letter: Letter("frus1878 d122", "No. 117. Mr. Noyes to Mr. Evarts.",
               "[Telegram.—Received May 31, 1878.]",
               ["France."], "france", "188700819"),
         minister: "Edward F. Noyes, U.S. Envoy Extraordinary and Minister Plenipotentiary to France (1877–1881)"),
    ])
    func aMinisterAwayFromHisPost(_ letter: Letter, _ minister: String) throws {
        #expect(try answers(for: letter) == [line(.despatches, .high, letter.geoKey, letter.roll)])
        let home = try #require(try homes(of: letter).first)
        #expect(home.chiefOfMission != nil)
        #expect(home.classification.rationale == "From \(minister), to the Department of State: a despatch.")
    }

    /// The register lists neither the minister, Campbell, nor his secretary, Plumb. The French held the City of Mexico,
    /// so they wrote from New York and New Orleans. frus1867p2 prints one of Campbell's `to Mr, Seward`.
    @Test("The U.S. legation to Mexico's letters from New Orleans stay its despatches, and say why (#2316)", arguments: [
        Letter("frus1866p3 d12", "Mr. Plumb to Mr. Seward",
               "New York, November 10, 1866.",
               ["Correspondence.", "Mexico."], "mexico", "189113792"),
        Letter("frus1867p2 d222", "Mr. Campbell to Mr. Seward",
               "New Orleans, December 24, 1866.",
               ["Correspondence.", "Mexico."], "mexico", "189113792"),
        Letter("frus1867p2 d245", "Mr. Campbell to Mr, Seward",
               "New Orleans, February 9, 1867.",
               ["Correspondence.", "Mexico."], "mexico", "189113792"),
    ])
    func theLegationToMexicoInNewOrleans(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.despatches, .medium, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "The U.S. legation to Mexico was in the United States when this was written, so this is likely its despatch.")
    }

    // MARK: Kind 4: letters written away from the legation

    /// Envoys at a summer house, at a hotel, and on the road, and one who gave no place.
    @Test("In its chapter, an envoy's letter to the Secretary is the legation's note, wherever he wrote it (#2316)",
          arguments: [
        Letter("frus1867p1 d503", "Count Wydenbruck to Mr. Seward,.",
               "Oakland, Maryland, June 20, 1867.",
               ["Correspondence.", "Austria.", "Correspondence with the Austrian legation."], "austria", "188028365"),
        Letter("frus1868p2 d522", "Mr. Garcia to Mr. Seward.",
               "Clarendon Hotel, New York, February 27, 1868.",
               ["Correspondence.", "Peru.", "Peruvian legation."], "peru", "188262104"),
        Letter("frus1888p1 d562", "No. 562. Sir L. S. Sackville West to Mr. Bayard.",
               "March 20, 1888. (Received March 21.)",
               ["Great Britain", "Correspondence with the Legation of Great Britain at Washington"], "great britain", "188082901"),
        Letter("frus1864p3 d291", "Mr. Geofroy to Mr. Seward",
               "Montreal, Canada, September 23, 1864.",
               ["Correspondence.", "French legation."], "france", "188122854"),
        Letter("frus1889 d90", "Mr. Chang Yen Hoon to Mr. Bayard.",
               "Havana, February 16, 1889.",
               ["China", "Correspondence with the Legation of China at Washington."], "china", "188238103"),
    ])
    func anEnvoyAwayFromWashington(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .medium, letter.geoKey, letter.roll)])
    }

    /// frus1865p3 prints our own ministers' despatches with the French legation's notes: nineteen of Dayton's from
    /// Paris, one of Corwin's from Mexico, and one whose header gives the office alone.
    @Test("In a legation's chapter, a U.S. minister's letter is his own post's despatch (#2316)")
    func aUSMinistersLetterInALegationsChapter() throws {
        let dayton = Letter("frus1865p3 d638", "Mr. Dayton to Mr. Seward",
               "Paris, November 27, 1863.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "france", "188687259")
        #expect(try answers(for: dayton) == [line(.despatches, .high, dayton.geoKey, dayton.roll)])
        #expect(try homes(of: dayton).first?.classification.rationale
                == "From William L. Dayton, U.S. Envoy Extraordinary and Minister Plenipotentiary to France (1861–1864), to the Department of State: a despatch.")
        // Volume 28. Volume 27, whose title misprints its last day as `May 1S, 1861`, was offered beside it until row L175.
        let corwin = Letter("frus1865p3 d520", "Mr. Corwin to Mr. Seward",
               "Mexico, June 29, 1861.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "mexico", "189113067")
        #expect(try answers(for: corwin) == [line(.despatches, .high, corwin.geoKey, corwin.roll)])
        let unnamed = Letter("frus1865p3 d586", "The United States Minister in Paris to the Minister of Foreign Affairs.",
               "Paris, September 12, 1865.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."], "france", "188688720")
        #expect(try answers(for: unnamed) == [line(.despatches, .medium, unnamed.geoKey, unnamed.roll)])
    }

    /// The Attorney General, a member of the public, a senator, the U.S. attorney at New York, and Santa Anna in exile
    /// all wrote to the Secretary, and a foreign minister's telegram to his own legation reached him.
    @Test("In a legation's chapter, a letter by someone else isn't the legation's note", arguments: [
        Letter("frus1865p3 d469", "Mr. Speed to Mr. Seward",
               "Attorney General’s Office, October 21, 1865.",
               ["Correspondence.", "Mexico.", "Correspondence with French legation."]),
        Letter("frus1868p1 d204", "Maria Lynch to Mr. Seward",
               "72 West Twelfth Street, Chicago, Illinois, November 30, 1868.",
               ["Correspondence.", "British legation."]),
        Letter("frus1867p1 d343", "Messrs. Conness and Houiday to Mr. F. W. Seward",
               "San Francisco, Cal., May 15, 1867.",
               ["Correspondence.", "Russia", "Correspondence with the Russian legation."]),
        Letter("frus1863p1 d509", "Mr. Smith to Mr. Seward.",
               "New York, May 8, 1863.",
               ["Correspondence.", "British legation."]),
        Letter("frus1866p3 d83", "Señor de Santa Anna to Mr. Seward",
               "New York, June 26, 1866.",
               ["Correspondence.", "Correspondence with the Mexican legation."]),
        Letter("frus1891 d334", "Translation of telegrams from minister for foreign relations of Chile to Chilean minister, delivered to Mr. Blaine by Señor Montt, January 15.",
               "Santiago, January 14, 1892.",
               ["Chile", "Correspondence with the Legation of Chile at Washington."]),
    ])
    func someoneElsesLetterIsNoNote(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [])
    }

    // MARK: Venezuela's last roll of notes

    /// NARA's title for the roll has lost the last digit of its first year: `Apr. 2, 189&-Aug. 11, 1906`. Read with the
    /// end's year, it held no letter from before April 1906, so none of these six had a note's roll to go to. Four were
    /// answered, wrongly, with our own minister's despatches from Caracas.
    @Test("Venezuela's notes of 1898 to 1905 are on the roll that begins in 1896", arguments: [
        Letter("frus1898 d1144", "Mr. Andrade to Mr. Sherman.",
               "Legation of the United States of Venezuela, Washington, April 23, 1898.",
               ["Venezuela", "War with Spain"], "venezuela", "188288899"),
        Letter("frus1898 d1145", "Mr. Andrade to Mr. Sherman.",
               "Legation of the United States of Venezuela, Washington, April 25, 1898.",
               ["Venezuela", "War with Spain"], "venezuela", "188288899"),
        Letter("frus1898 d1146", "Mr. Andrade to Mr. Adee.",
               "Legation of the United States of Venezuela, Washington, April 28, 1898.",
               ["Venezuela", "War with Spain"], "venezuela", "188288899"),
        Letter("frus1898 d1188", "Señor Andrade to Mr. Day.",
               "Legation of the United States of Venezuela, Washington, July 16, 1898.",
               ["Miscellaneous", "Entrance of neutral men-of-war into blockaded ports"], "venezuela", "188288899"),
        Letter("frus1900 d1074", "Señor Pulido to Mr. Adee.",
               "Legation of the United States of Venezuela, Washington, September 17, 1900.",
               ["Venezuela", "Condolences on Galveston disaster"], "venezuela", "188288899"),
        Letter("frus1905 d66", "The Venezuelan Chargé to the Acting Secretary of State.",
               "Legation of the United States of Venezuela, Washington, D. C., July 1, 1905.",
               ["CircularsCorrespondence", "Death of Secretary of State John Hay"], "venezuela", "188288899"),
    ])
    func venezuelasLastRollOfNotes(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .high, "venezuela", "188288899")])
    }

    // MARK: Central America's rolls (#2358)

    /// The Archives files the despatches from the five states under Central America, a roll to a mission, and a title says whose. Each of
    /// these had every mission's roll for its day, but for Baker's and Merry's of 1896 and 1898, which had Guatemala's alone. Their own is
    /// one of twelve that the Catalog calls `No Title`. They had none from row L187, until another library's list gave the twelve their
    /// days (row L214). Merry's of 1902 had with Guatemala's the roll of his one despatch of December 8, 1900, which had no last day, and is
    /// offered to no later letter now.
    @Test("A despatch from a Central American state is on its own mission's roll, and on no other's (#2358)", arguments: [
        // A minister to each state: `1/Costa Rica/C. N. Riotte/June 13, 1861/…`, and `2/Costa Rica/…`.
        (Letter("frus1862 d704", "Mr. Riotte to Mr. Seward.",
                "Legation of the United States of America, Costa Rica, San Jose, September 14, 1862.",
                ["Correspondence.", "Costa Rica."]), ["188459305"]),
        (Letter("frus1865p4 d57", "Mr. Riotte to Mr. Hunter.",
                "Legation of the United States, San José, May 22, 1865.",
                ["Costa Rica"]), ["188459818"]),
        // One to all five, whose rolls name none: the second names two states after its dates, `…/Gautemala, Vol. 6./and/Nicaragua, Vol. 13, Follows`.
        (Letter("frus1891 d56", "Mr. Pacheco to Mr. Blaine.",
                "Legation of the United States in Central America, Guatemala, March 11, 1891. (Received March 27.)",
                ["Central America"]), ["188479576"]),
        // Then one to Guatemala and Honduras, here at El Salvador's port, and one to the other three.
        (Letter("frus1893 d187", "Mr. Young to Mr. Gresham.",
                "Legation of the United States, Guatemala and Honduras, La Libertad, November 9, 1893. (Received November 10.)",
                ["Central America", "Guatemala and Honduras."]), ["188480760"]),
        (Letter("frus1894app1 d285", "Mr. Balcer to Mr. Gresham.",
                "United States Legation, Bluefields, May 2, 1894. (Received May 11, 1894.)",
                ["III. Mosquito Territory, affairs at Bluefields"]), ["188494087"]),
        (Letter("frus1896 d357", "Mr. Baker, chargé, to Mr. Olney.",
                "Legation of the United States, Managua, Nicaragua, September 7, 1896. (Received Sept. 22.)",
                ["Nicaragua and Salvador", "Political union of Honduras, Nicaragua, and Salvador"]), ["188496204"]),
        (Letter("frus1896 d359", "Mr. Baker, chargé, to Mr. Olney.",
                "Managua, October 15, 1896.",
                ["Nicaragua and Salvador", "Political union of Honduras, Nicaragua, and Salvador"]), ["188496204"]),
        (Letter("frus1898 d725", "Mr. Merry to Mr. Moore.",
                "Legation of the United States (Central America), San Jose, Costa Rica, May 14, 1898.",
                ["Spain", "Proclamations and decrees of neutrality"]), ["188497271"]),
        (Letter("frus1902 d797", "Mr. Merry to Mr. Hay.",
                "Legation of the United States, San Jose, February 20, 1902.",
                ["Nicaragua, Costa Rica, and Salvador", "Protection of Danish interests in Salvador by United States officials."]), ["188501478"]),
        (Letter("frus1902 d816", "President Regalado to President Roosevelt.",
                "San Salvador, September 10, 1902.",
                ["Nicaragua, Costa Rica, and Salvador", "Accident to President Roosevelt."]), ["188501932"]),
        // The minister's letters from San Salvador are printed in the chapter on Guatemala and Honduras, whose rolls aren't his.
        (Letter("frus1906p1 d676", "Minister Merry to the Secretary of State.",
                "San Salvador, July 6, 1906.",
                ["Guatemala and Honduras", "War in Central America and mediation of United States and Mexico"]), ["188503534"]),
        // A letter of the day itself would have it, with the untitled rolls of that day and of its months.
        (Letter("not a letter of the volumes", "Mr. Merry to Mr. Hay.",
                "Legation of the United States, San José, Costa Rica, December 8, 1900.",
                ["Nicaragua, Costa Rica, and Salvador"]), ["188499873", "188500518", "188501086"]),
    ] as [(Letter, [String])])
    func aStatesOwnMission(_ letter: Letter, _ rolls: [String]) throws {
        #expect(try homes(of: letter).flatMap { $0.rolls.map(\.naId) }.sorted() == rolls)
    }

    /// The untitled rolls run by day like any other, so a chapter's letters from elsewhere met them. The one from Augusta is an arbitrator's
    /// award, and an exile's from Panama had El Salvador's roll until then.
    @Test("In a Central American chapter, a letter from another country, or from the United States, is on no mission's roll (L214)", arguments: [
        Letter("frus1906p1 d680", "Minister Thompson to the Secretary of State.",
               "Mexico, July 12, 1906.",
               ["Guatemala and Honduras", "War in Central America and mediation of United States and Mexico"]),
        Letter("frus1900 d962", "[Untitled]",
               "Augusta, Ga., June 16, 1900.",
               ["Nicaragua, Salvador, and Costa Rica", "Award of Arbitrator."]),
        Letter("frus1894 d563", "Mr. Carlos Ezeta to Mr. Gresham.",
               "Panama, June 15, 1894.",
               ["Salvador", "Extradition of General Ezeta"]),
    ])
    func aLetterFromElsewhereInAStatesChapter(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [])
    }

    /// A chapter on one of the five states found no roll, since none is filed under a state but five of notes. What the Department
    /// wrote is on the joint rolls, *Central American States*.
    @Test("In a chapter on a Central American state, a letter is on Central America's roll (#2358)", arguments: [
        (Letter("frus1866p2 d438", "Mr. Seward to Mr. Rousseau.",
                "Department of State, Washington, October 10, 1866.",
                ["Correspondence.", "Honduras."], "honduras", "149296525"), CentralFilesSeriesCategory.instructions, CentralFilesConfidence.high),
        (Letter("frus1881 d388", "No. 384. Mr. Blaine to Señor Montúfar.",
                "Department of State, Washington, October 31, 1881.",
                ["Correspondence with the Legation of Guatemala at Washington"], "guatemala", "216902456"), .notesTo, .medium),
        (Letter("frus1881 d389", "No. 385. Señor Montúfar to Mr. Blaine.",
                "Washington, November 2, 1881.",
                ["Correspondence with the Legation of Guatemala at Washington"], "guatemala", "188247804"), .notesFrom, .medium),
    ] as [(Letter, CentralFilesSeriesCategory, CentralFilesConfidence)])
    func aStatesChapter(_ letter: Letter, _ category: CentralFilesSeriesCategory, _ confidence: CentralFilesConfidence) throws {
        #expect(try answers(for: letter) == [line(category, confidence, letter.geoKey, letter.roll)])
    }

    /// Two of the three letters of those chapters that a foreign ministry wrote at home: no legation's, and no one's on these rolls.
    @Test("A foreign ministry's letter from its own capital has no roll here (#2358)", arguments: [
        Letter("frus1881 d385", "No. 381. Señor Montúfar to Mr. Blaine.",
               "Department of Foreign Relations of Guatemala, Guatemala, July 20, 1881. (Received October 20.)",
               ["Correspondence with the Legation of Guatemala at Washington"]),
        Letter("frus1891 d86", "Señor Galindo to Mr. Blaine.",
               "Ministry of Foreign Affairs, San Salvador, August 8, 1891. (Received August 8.)",
               ["Central America", "Correspondence with the Legation of Salvador at Washington."]),
    ])
    func aForeignMinistrysLetter(_ letter: Letter) throws {
        #expect(try answers(for: letter) == [])
    }

    // MARK: Envoys who name no legation (#2358)

    /// An envoy's note may say no more than the city and the day. In his legation's chapter the chapter says whose it is. In these he was
    /// answered with nothing, and Romero's, printed with the French legation's notes, with France's roll.
    @Test("A foreign envoy's letter that names no legation is his country's note, and says why (#2358)", arguments: [
        (Letter("frus1861 d100", "Lord Lyons to Mr. Seward.",
                "Washington, October 17, 1861.",
                ["Instructions and despatches", "Great Britain"], "great britain", "188052974"), "Great Britain"),
        (Letter("frus1862 d537", "Mr. Van Limburg to Mr. Seward.",
                "Detroit, July 19, 1862.",
                ["Correspondence.", "Netherlands."], "netherlands", "188170038"), "the Netherlands"),
        (Letter("frus1862 d541", "Mr. Van Limburg to Mr. Seward.",
                "Sharon Springs, August 22, 1862.",
                ["Correspondence.", "Netherlands."], "netherlands", "188170038"), "the Netherlands"),
        (Letter("frus1894app1 d120", "Sir Julian Pauncefote to Mr. Gresham.",
                "Newport, October 11, 1893.",
                ["II. Enforcement of regulations respecting fur seals"], "great britain", "188087522"), "Great Britain"),
        (Letter("frus1865p3 d478", "Mr. Romero to Mr. Seward",
                "Washington, July 31, 1865.",
                ["Correspondence.", "Mexico.", "Correspondence with French legation."], "mexico", "188142848"), "Mexico"),
        // To the Assistant Secretary, and one whose header says whose minister he was.
        (Letter("frus1876 d249", "No. 239. Mr. Shishkin to Mr. Cadwalader.",
                "Washington, July 6, 1876. (Received July 6.)",
                ["Russia."], "russia", "188019694"), "Russia"),
        (Letter("frus1872p2v1 d266", "Mr. Garcia, Peruvian minister, to Mr. Seward, Secretary of State.",
                "Clarendon Hotel, New York, May 8, 1868.",
                ["The counter case of the United States presented to the tribunal of arbitration, at Geneva, under the provisions of the Treaty of Washington, with an appendix containing additional documents, correspondence, and evidence. April 15, 1871.",
                 "Additional documents, correspondence, and evidence accompanying counter case of the United States",
                 "[713] *Correspondence relative to the Monitors Catawba and Oneota, at New Orleans."], "peru", "188262104"), "Peru"),
    ] as [(Letter, String)])
    func anEnvoyWhoNamesNoLegation(_ letter: Letter, _ country: String) throws {
        #expect(try answers(for: letter) == [line(.notesFrom, .medium, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "The writer represented \(country) in Washington at the time, so this is a note from that mission.")
    }

    /// The Secretary of the Navy of 1893 to 1897 had a British chargé's name, and Mr. Hauge had given up his post when his country gave
    /// up its union with Norway. Siam's foreign minister was at Bangkok, and Japan's wrote to its minister here, who handed the telegram
    /// on. (`Mr. Smith` of New York is above.)
    @Test("A letter by a man of an envoy's name, or by an envoy no longer, is no note (#2358)", arguments: [
        Letter("frus1894Nicaragua d35", "No. 35. Mr. Herbert to Mr. Gresham.",
               "Navy Department, Washington, April 21, 1894.",
               ["Affairs at Bluefields"]),
        Letter("frus1905 d944", "Mr. Hauge, late Chargé d’Affaires of Sweden and Norway, to the Secretary of State.",
               "Bar Harbor, Me., July 12, 1905.",
               ["Sweden and Norway", "Dissolution of the Union between the Kingdoms of Sweden and Norway"]),
        Letter("frus1877 d282", "No. 282. The Siamese Minister of Foreign Affairs to Mr. Fish.",
               "Bangkok, May 30, 1876. (Received July 28.)",
               ["Siam"]),
        Letter("frus1904 d415",
               "[Telegram received by the Japanese minister from his Government on February 7, 1904. Handed to the Secretary of State.]",
               "[undated]",
               ["Japan", "Protection of Japanese interests in Russia"]),
    ])
    func noEnvoysLetter(_ letter: Letter) throws {
        #expect(try !answers(for: letter).contains { $0.hasPrefix("\(CentralFilesSeriesCategory.notesFrom)") })
        #expect(CentralFilesClassifier.envoy(writing: letter.header, dateline: letter.dateline, rollDates: nil) == nil)
    }

    // MARK: Whom the Department wrote to (row L214)

    /// The Department's letters are in two series, and the app offered both for each of these but the third, which had none, and by the
    /// chapter's country: Mr. Day's to the British ambassador had Spain's two rolls, and Mr. Seward's to Mexico's minister France's.
    @Test("The Department's letter to a foreign envoy in Washington is a note to his mission, and says why (L214)", arguments: [
        (Letter("frus1861 d101", "Mr. Seward to Lord Lyons.",
                "Department of State, Washington, October 18, 1861.",
                ["Instructions and despatches", "Great Britain"], "great britain", "216910011"), "Great Britain"),
        (Letter("frus1898 d921", "Mr. Day to Sir Julian Pauncefote.",
                "Department of State, Washington, July 26, 1898.",
                ["Spain", "Protection by British consul at Habana of American missionary property"], "great britain", "216915172"), "Great Britain"),
        (Letter("frus1872p2v2 d258", "No. 123. Mr. Fish to Sir E. Thornton.",
                "Washington, October 22, 1872.",
                ["Correspondence respecting the Geneva arbitration and the proposed supplemental Article to the Treaty.",
                 "Correspondence respecting the Geneva arbitration."], "great britain", "216912058"), "Great Britain"),
        (Letter("frus1905 d908", "The Secretary of State to the Japanese Minister.",
                "Department of State, Washington, October 16, 1905.",
                ["Russia", "Negotiations for peace between Japan and Russia"], "japan", "216918894"), "Japan"),
        (Letter("frus1865p3 d460", "Mr. Seward to Mr. Romero",
                "Department of State, Washington, December 10, 1865.",
                ["Correspondence.", "Mexico.", "Correspondence with French legation."], "mexico", "216919370"), "Mexico"),
    ] as [(Letter, String)])
    func aLetterToAnEnvoy(_ letter: Letter, _ country: String) throws {
        #expect(try answers(for: letter) == [line(.notesTo, .medium, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "This went to someone who represented \(country) in Washington at the time, so it’s a note to that mission.")
    }

    /// Reginald Tower had charge of the British embassy at times from 1897 to 1899, when Charlemagne Tower was our minister to Austria and
    /// then to Russia. The header has the surname alone.
    @Test("A letter to an envoy whose name one of our own ministers has that day keeps both readings (L214)")
    func anEnvoyAndAMinisterOfOneName() throws {
        let tower = Letter("frus1899 d292", "Mr. Hay to Mr. Tower.", "Department of State, Washington, September 6, 1899.",
                           ["Great Britain", "Modus vivendi fixing a provisional boundary line between the Territory of Alaska and the Dominion of Canada about the head of Lynn Canal"])
        #expect(CentralFilesClassifier.envoy(addressedIn: tower.header, dateline: tower.dateline, rollDates: nil)?.country == "Great Britain")
        #expect(try homes(of: tower).map(\.classification.category) == [.instructions, .notesTo])
        #expect(try homes(of: tower).allSatisfy { $0.classification.confidence == .medium })
    }

    /// 1,157 letters in these chapters were offered as instructions as well, since the country's own chapter stands above and was read
    /// first. The volumes print other letters there too: to our minister in Paris, to the Attorney General, and to a lawyer in New York.
    @Test("In a legation's chapter, the Department's letter is a note to it, but for those that went to someone else (L214)", arguments: [
        (Letter("frus1887 d218", "No. 218. Mr. Bayard to Mr. Perez.",
                "Department of State, Washington, D. C., July 30, 1887.",
                ["Costa Rica", "Correspondence with the legation of Costa Rica at Washington."], "costa rica", "216902456"),
         CentralFilesSeriesCategory.notesTo, CentralFilesConfidence.medium),
        (Letter("frus1865p3 d738", "Mr. Seward to Mr. Bigelow",
                "Department of State, Washington, March 23, 1866.",
                ["Correspondence.", "Mexico.", "Correspondence with French legation."], "france", "149305317"), .instructions, .high),
        (Letter("frus1865p3 d468", "Mr. Seward to Mr. Speed",
                "Department of State, Washington, October 2, 1865.",
                ["Correspondence.", "Mexico.", "Correspondence with French legation."], "", "29753641"), .domesticLetters, .medium),
    ] as [(Letter, CentralFilesSeriesCategory, CentralFilesConfidence)])
    func theDepartmentInALegationsChapter(_ letter: Letter, _ category: CentralFilesSeriesCategory, _ confidence: CentralFilesConfidence) throws {
        #expect(try answers(for: letter) == [line(category, confidence, letter.geoKey, letter.roll)])
    }

    /// A lawyer of New York: neither a note nor an instruction, nor one of the letters to officials that Domestic Letters holds.
    @Test("A letter to a private citizen in a legation's chapter has no roll (L214)")
    func aLetterToACitizen() throws {
        let citizen = Letter("frus1865p3 d543", "The Secretary of State to Clarence A. Seward", "Department of State, Washington, November 1, 1865.",
                             ["Correspondence.", "Mexico.", "Correspondence with French legation."])
        #expect(try answers(for: citizen) == [])
    }

    // MARK: Berlin before the Empire (row L214)

    /// The Archives files the instructions to our ministers at Berlin under the German States until July 1869, and the notes to Prussia's
    /// envoy under Prussia. So in a chapter on Prussia an instruction was taken for a note, and in the one on North Germany had no roll.
    @Test("An instruction to our minister at Berlin is one, whatever its chapter calls the country (L214)", arguments: [
        (Letter("frus1862 d442", "Mr. Seward to Mr. Judd.",
                "Department of State, Washington, January 8, 1862.",
                ["Correspondence.", "Prussia."], "prussia", "149308193"), "Norman B. Judd", "Prussia (1861–1865)"),
        // On either of two volumes: the German States' ends on July 23, 1869, and Germany's begins on August 7, 1868.
        (Letter("frus1868p2 d58", "Mr. Seward to Mr. Bancroft.",
                "Department of State, Washington, September 14, 1868.",
                ["Correspondence.", "North German Union.", "Prussia."], "prussia", "149308501"), "George Bancroft", "Prussia (1867–1871)"),
        (Letter("frus1870 d132", "Mr. Davis to Mr. Bancroft.",
                "Department of State, Washington, August 9, 1870.",
                ["I. Papers relating to the Franco-German War.", "North Germany."], "germany", "149308501"),
         "George Bancroft", "North Germany (1867–1871)"),
    ] as [(Letter, String, String)])
    func anInstructionToBerlin(_ letter: Letter, _ minister: String, _ post: String) throws {
        #expect(try answers(for: letter) == [line(.instructions, .high, letter.geoKey, letter.roll)])
        #expect(try homes(of: letter).first?.classification.rationale
                == "From the Department of State to \(minister), U.S. Envoy Extraordinary and Minister Plenipotentiary to \(post): an instruction.")
    }

    /// Kreismann had charge of the legation while its minister was away, so the register of ministers hasn't his name.
    @Test("Berlin's other letters are on its own rolls too (L214)")
    func berlinsOtherLetters() throws {
        let kreismann = Letter("frus1864p4 d143", "Mr. Seward to Mr. Kreismann.", "Department of State, Washington, September 21, 1863.",
                               ["Correspondence.", "Prussia."])
        #expect(try answers(for: kreismann) == [line(.instructions, .medium, "prussia", "149308193"), line(.notesTo, .medium, "prussia", "216907003")])
        let gerolt = Letter("frus1861 d11", "Mr. Seward to Baron Gerolt.", "Department of State, Washington, July 16, 1861.",
                            ["Instructions and despatches", "Prussia"])
        #expect(try answers(for: gerolt) == [line(.notesTo, .medium, "germany", "216907003")])
        #expect(try homes(of: gerolt).first?.classification.rationale.contains("represented Prussia in Washington") == true)
        let wright = Letter("frus1866p2 d3", "Mr. Wright to Mr. Seward.", "Legation of the United States, January 20, 1866.",
                            ["Correspondence.", "Prussia."])
        #expect(try answers(for: wright) == [line(.despatches, .high, "prussia", "188815981")])
        let schlözer = Letter("frus1872p1 d145", "No. 145. Mr. Fish to Mr. Schlözer.", "Department of State, Washington, November 2, 1872.",
                              ["Correspondence", "German Legation in Washington."])
        #expect(try answers(for: schlözer) == [line(.notesTo, .medium, "germany", "216907271")])
    }
}
