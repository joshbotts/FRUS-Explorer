// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - LaterNames

/// What the State Department's filing manuals of 1950, 1955 and 1960 call the files that ``PairedHeadings`` doesn't reach: those on one
/// country, of conferences and organizations, of official visits, of the Department itself, and of cultural programs (row L215).
///
/// ## Typed from the pages
/// The three are scans. A program read them in September and took `795.00`, the Korean War's file, for "Korea — Amusements", from their
/// alphabetical index (#1250). These names are typed from the pages of the classes themselves, whose printed numbers stand beside each
/// table. The index was read for four sets of initials alone, a line at a time.
///
/// ## Only what a file is cited by
/// Each manual prints about a thousand headings in these classes. Those here are the ones that *FRUS* cites, each held against its documents. A
/// number they don't have reads as its country alone, and as nothing in a class that isn't arranged by country. A few are left out
/// because their only documents have a misprinted number: `815.3` is `315.3` with its first figure wrong, and *Manufacturing* isn't what
/// those are about.
///
/// ## The words are the manuals'
/// A heading that runs on into a list is cut. The owner approved each name, those that aren't the manual's own words among them.
///
/// ## Three manuals, and two of them in one schedule
/// The Department revised its manual of 1950 on January 1, 1955, and one schedule covers both. Classes 3, 4 and 9 were renumbered:
/// transportation was 5 and is 7, where science had been. So what holds in all ten years is the schedule's, and what holds in one part
/// of them is an ``DecimalClassLabels/Schedule/Edition``'s. ``names(for:)`` splits them, so that a name typed in the wrong place can't be in both.
///
/// ## Numbers with a country in them
/// A key of ``Names/forms`` is written as the manuals write it, with `**` for one country and `##` for the other: `7**.563##` is a
/// country's bases in another. In its name `**` and `##` are the countries, "the ##" is one with the article it takes, and what stands
/// in brackets is left out where the country in it is 00, The World.
///
/// The handbook of 1960 turned some of these round: `711.56396` is a base of the United States in the Philippines, and `737.56361` one
/// in Cuba of the Soviet Union. Where the clerks went on as before, or a name would say the wrong thing of a file that both kinds of
/// years cite, the two countries are named side by side.
///
/// Version history:
///   1.0 — 2026-12-31 (row L215, the owner's answer 1113)
enum LaterNames {

    /// The manuals after the one of 1910.
    enum Manual: CaseIterable { case of1950, of1955, of1960 }

    /// The names of one manual, or those of a schedule's years.
    struct Names: Equatable {
        /// `classDigit` → (the figures after ONE country → the heading), as `DecimalClassLabels.Schedule.subjects` has them.
        var subjects: [String: [String: String]] = [:]
        /// `classDigit` → (the figures after a SECOND country → the heading), as `pairSubjects` has them.
        var pairSubjects: [String: [String: String]] = [:]
        /// A whole number → its name. One that ends in a dash has it whatever initials follow, or none, and one that ends in a space
        /// whatever name does: `123 Heath, Donald R`.
        var headings: [String: String] = [:]
        /// A number with a country in it, as the manuals write it → the name it makes.
        var forms: [String: String] = [:]
    }

    // MARK: What each schedule takes

    /// The names of a schedule: what holds in all of its years, and what holds in one part of them.
    ///
    /// - Parameter id: The schedule's id.
    /// - Returns: The names, with no edition for a schedule that one manual covers, and none at all for 1910–49.
    static func names(for id: String) -> (all: Names, editions: [DecimalClassLabels.Schedule.Edition]) {
        switch id {
        case "1950-1959":
            let first = names(of: .of1950), second = names(of: .of1955), both = common(first, second)
            return (both, [edition(1950, 1954, "adopted 1 January 1950", minus(first, both)),
                           edition(1955, 1959, "adopted 1 January 1950, revised 1 January 1955", minus(second, both))])
        case "1960-1963": return (names(of: .of1960), [])
        default: return (Names(), [])
        }
    }

    /// All of one manual's names.
    static func names(of manual: Manual) -> Names {
        let parts = switch manual {
        case .of1950: [shared, firstTwo, first]
        case .of1955: [shared, firstTwo, laterTwo, second]
        case .of1960: [shared, laterTwo, third]
        }
        return parts.reduce(into: Names()) { out, part in
            for (digit, rows) in part.subjects { out.subjects[digit, default: [:]].merge(rows) { $1 } }
            for (digit, rows) in part.pairSubjects { out.pairSubjects[digit, default: [:]].merge(rows) { $1 } }
            out.headings.merge(part.headings) { $1 }
            out.forms.merge(part.forms) { $1 }
        }
    }

    /// The names that two manuals give alike.
    private static func common(_ a: Names, _ b: Names) -> Names {
        both(a, b) { rows, others in rows.filter { others[$0.key] == $0.value } }
    }

    /// The names of `a` that `b` doesn't have.
    private static func minus(_ a: Names, _ b: Names) -> Names {
        both(a, b) { rows, others in rows.filter { others[$0.key] == nil } }
    }

    /// `a` with `keep` asked of each of its tables, beside `b`'s, and no table left empty.
    private static func both(_ a: Names, _ b: Names, keep: ([String: String], [String: String]) -> [String: String]) -> Names {
        func byClass(_ x: [String: [String: String]], _ y: [String: [String: String]]) -> [String: [String: String]] {
            x.reduce(into: [:]) { out, row in
                let kept = keep(row.value, y[row.key] ?? [:])
                if !kept.isEmpty { out[row.key] = kept }
            }
        }
        return Names(subjects: byClass(a.subjects, b.subjects), pairSubjects: byClass(a.pairSubjects, b.pairSubjects),
                     headings: keep(a.headings, b.headings), forms: keep(a.forms, b.forms))
    }

    private static func edition(_ start: Int, _ end: Int, _ day: String, _ names: Names) -> DecimalClassLabels.Schedule.Edition {
        .init(startYear: start, endYear: end,
              source: "Records Codification Manual, Department of State (\(day)) (National Archives and Records Administration)",
              subjects: names.subjects, pairSubjects: names.pairSubjects, ownHeadings: names.headings, forms: names.forms)
    }

    // MARK: In all three manuals

    /// What the three give alike.
    private static let shared = Names(
        subjects: ["7": politics, "8": economy],
        headings: visitsAndDepartment.merging(conferences) { $1 },
        forms: [
            // Class 7: 1950's pages 32 to 34, 1955's 37 to 39, 1960's 43 to 45.
            "7**.041##": "** — Misuse of flag by nationals of the ##",
            "7**.553##": "** — Admission of nationals of the ## to military schools",
            "7**.58##": "** and ## — Military personnel and equipment",
            // The clerks kept the old order for America's own bases abroad, and the new one for those they filed under the other country.
            "711.563##": "United States — Bases[ in the ##]", "7**.56311": "** — Bases of the United States",
            // Class 8: 1950's pages 35, 36 and 44, 1955's 41, 42 and 48, 1960's 47, 48 and 54.
            "8**.051##": "** and ## — Investment of capital", "8**.18##": "** — Immigration[ from the ##]",
            "8**.474##": "** — Felicitations[ from the ##]",
            // Class 0: 1950's page 3, 1955's 4, 1960's 4.
            "031.**##": "Scientific expeditions of the **[ to the ##]", "033.**##": "Visits of officials of the **[ to the ##]",
            // Class 5: 1950's page 29, 1955's 33, 1960's 37.
            "5**.##": "** — Cultural and informational activities[ in the ##]",
            "5**.##2": "** — Distribution of cultural and educational material[ in the ##]",
            "5**.##3": "** and ## — Exchange of students and professors", "5**.##4": "** — Radiobroadcasting[ to the ##]",
            "5**.##41": "** — Material from the ## for the “Voice of America”", "5**.##5": "** — Motion pictures[ in the ##]",
            // Class 6: 1950's page 30, 1955's 35, 1960's 39.
            "601.**": "Diplomatic service of the **", "601.**##": "Diplomatic representation of the ** in the ##",
            "601.00##": "Diplomatic corps in the ##", "602.**##": "Consular representation of the ** in the ##",
            "602.00##": "Consular body in the ##",
            "603.**##": "Representation of United States interests by the ** in the ##",
            "607.**##": "Relations of diplomatic and consular officers of the ** and the ##",
        ])

    /// Class 7, internal political and national defense affairs: 1950's pages 32 to 34, 1955's 37 to 39, 1960's 43 to 45.
    private static let politics = [
        "00": "Political affairs", "001": "Communism. Bolshevism", "002": "Fascism. Nazism", "003": "Socialism",
        "02": "Government. Recognition", "02A": "Advisors", "021": "Mandates. Trusteeships", "022": "Territory",
        "0221": "Territory occupied by foreign military forces", "03": "Constitution", "04": "Flag",
        "07": "Political rights. Suffrage. Freedom of speech. Human rights", "08": "Citizenship",
        "1": "Executive branch of government", "11": "Chief Executive", "12": "Vice president", "13": "Cabinet. Ministry",
        "14": "Civil service. Salaries. Retirement", "2": "Legislative branch of government", "21": "Legislative proceedings. Debates",
        "3": "Judicial branch of government", "31": "National courts", "32": "Court proceedings. Judgments", "33": "Jurisdiction of courts",
        "34": "Laws. Statutes. Ordinances. Decrees",
        // The two with initials are the manuals' index's: "Aid Program (MAP)" and "(MSP)", under "Military" (1950's page 82, 1955's 146).
        "5": "National defense", "5-MAP": "Military Aid Program", "5-MSP": "Mutual Security Program",
        "51": "Fortifications. Defenses", "52": "Intelligence activities. Subversive activities", "521": "Biographical data",
        "54": "Maneuvers. Target practice. Troop movements", "55": "Army, Navy and Air Force organization", "551": "Military personnel",
        "5511": "Enlistment. Conscription. Draft", "56": "Military equipment and supplies", "561": "Armaments. Ordnance",
        "5611": "Atomic weapons", "5612": "Guided missiles. Supersonic weapons. Rockets", "5614": "Small arms. Bombs. Grenades. Rifles",
        "562": "Military ships and aircraft", "5621": "Naval vessels", "5622": "Military aircraft",
        "563": "Military, naval and air force bases", "58": "Military missions", "59": "Civil defenses", "6": "Stockpiling",
    ]

    /// Class 8, internal economic, industrial and social affairs: 1950's pages 35 to 45, 1955's 41 to 49, 1960's 47 to 55.
    private static let economy = [
        // `00-R` is "Marshall Plan" in the index of 1950 (its page 80), and the other three initials are the documents' own.
        "00": "Economic matters", "00A": "Economic adviser", "00-FA": "Foreign aid", "00-PC": "Peace Corps",
        "00-TA": "Technical assistance", "00R": "Economic recovery aid", "002": "Conservation of natural resources",
        "01": "Cost of living. Retail prices. Black markets", "02": "Housing. Rents. Building construction", "03": "Food conditions",
        "04": "Fuel conditions", "05": "Capital", "052": "Cooperative systems. Rural credits", "053": "Corporations",
        "054": "Monopolies. Cartels. Trusts", "06": "Labor conditions", "06M": "Migratory labor", "061": "Hours. Wages",
        "062": "Labor organizations. Unions. Strikes", "10": "Financial matters", "11": "Taxation", "112": "Income tax",
        "13": "Monetary system. Coinage. Currency", "131": "Foreign exchange. Exchange rates", "14": "Banks. Banking", "16": "Lands",
        "18": "Immigration. Emigration", "181": "Residence, trade and travel of aliens. Foreign visas. Tourism",
        "19": "Industrial matters. Nationalization", "191": "Expositions. Exhibitions", "20": "Agriculture",
        "211": "Soil conservation. Drainage. Reclamation. Irrigation", "23": "Field crops", "231": "Grains", "2311": "Wheat", "2317": "Rice",
        "232": "Fibers", "2321": "Cotton", "2327": "Abaca", "2333": "Coffee", "235": "Sugar-yielding plants", "2376": "Bananas. Plantains",
        "2391": "Forestry", "2395": "Rubber", "245": "Fisheries", "246": "Whaling", "25": "Mines. Mining", "2542": "Copper",
        "2543": "Lead", "2544": "Tin", "2545": "Zinc", "2546": "Uranium. Other atomic minerals", "2547": "Other base metals",
        "2552": "Coal", "2553": "Petroleum", "2562": "Sulphur", "2564": "Sodium nitrate. Saltpeter", "2569": "Bauxite",
        "26": "Engineering. Architecture", "2612": "Roads. Highways. Bridges",
        "2614": "Public utilities. Electricity. Water. Gas. Power dams", "2615": "Sewerage. Disposal plants",
        "311": "Meat and slaughterhouse products. Meat packing", "316": "Beverages", "318": "Sugar and related products",
        "324": "Rubber manufactures", "33": "Iron and steel and related industries", "331": "Iron and steel. Steel mill products",
        "3313": "Foundry and machine shop products", "3314": "Scrap metal", "3333": "Aircraft", "392": "Paper",
        "3932": "Fuels and petroleum products. Refinery products", "394": "Metal manufactures", "3972": "Fertilizers",
        "40": "Social matters", "401": "Population", "41": "People", "411": "Race problems. Displaced persons. Refugees",
        "413": "Religion. Church", "421": "Historical relics. Manuscripts", "422": "Monuments, statues, memorials",
        "424": "Commemorative celebrations", "43": "Education", "452": "Motion pictures", "46": "Societies",
        "482": "Audience with the chief executive or sovereign", "49": "Calamities. Disasters. Relief measures",
        "50": "Public order, safety and health", "501": "National and state police", "511": "Police organization", "53": "Traffic in narcotics",
        "55": "Public health. Diseases",
    ]

    /// Classes 0 and 1: 1950's pages 2 to 8, 1955's 3 to 11, 1960's 3 to 10.
    private static let visitsAndDepartment = [
        "023.1": "Foreign Relations of the United States", "032 ": "Visits of unofficial persons",
        // The manual of 1955: "033.1100 - add first two letters of surname of individual". These three are those with a gloss in the
        // volumes' own lists of sources, or with 47 documents.
        "033.1100-NI": "Visits of Vice President Nixon", "033.1100-JO": "Visits of Vice President Johnson",
        "033.1100-KE": "Visits of Attorney General Kennedy", "101": "White House. Executive offices",
        "100.4-": "Inter-agency boards and committees", "100.4-OCB": "Operations Coordinating Board", "100.4-PSB": "Psychological Strategy Board",
        "102": "Executive departments", "102.2": "Department of Defense", "102.201": "Joint Chiefs of Staff",
        "102.202": "Department of Defense — Personnel", "102.21": "Department of the Army", "102.23": "Department of the Air Force",
        "102.6": "Department of Agriculture", "102.602": "Department of Agriculture — Personnel", "102.7": "Department of Commerce",
        // The agencies' own initials, from the list in the manual of 1950 (its pages 53 to 67), but for the last three, which are later.
        "103.AEC": "Atomic Energy Commission", "103.02-AEC": "Atomic Energy Commission", "103.ECA": "Economic Cooperation Administration",
        "103.02-ECA": "Economic Cooperation Administration", "103.XMB": "Export-Import Bank", "103.02-XMB": "Export-Import Bank",
        "103.GSA": "General Services Administration", "103.MSA": "Mutual Security Agency", "103.FOA": "Foreign Operations Administration",
        "103.02-FOA": "Foreign Operations Administration", "103.USIA": "United States Information Agency",
        "103.02-USIA": "United States Information Agency",
        "110": "Department of State", "112": "Department of State — Budget. Appropriations", "113": "Department of State — Personnel",
        "110.11-": "Secretary of State", "110.11-AC": "Secretary of State Acheson", "110.11-DU": "Secretary of State Dulles",
        "110.11-HE": "Secretary of State Herter", "110.11-RU": "Secretary of State Rusk", "110.12-": "Under Secretary of State",
        "110.13-": "Deputy Under Secretary of State", "110.14-": "Counselor of the Department of State", "110.15-": "Assistant Secretary of State",
        "110.17-": "Special assistants to the Secretary of State", "110.4-": "Department of State — Bureaus, offices, and divisions",
        "110.402-ICA": "Department of State — Bureaus, offices, and divisions",
        "116.32": "Department of State — Couriers", "117.2": "Department of State — Relations with the Department of Defense",
        "117.3": "Department of State — Relations with the Department of Justice",
        "117.ECA": "Department of State — Relations with the Economic Cooperation Administration", "123 ": "Foreign Service personnel",
        // Class 7's two letters after the Chief Executive's number are his, as the Secretary's are.
        "711.11-TR": "United States — President Truman", "711.11-EI": "United States — President Eisenhower",
        "711.11-KE": "United States — President Kennedy",
        // Misprinted numbers, by what their documents are. The first two are the conferences of 1954 at Geneva and of 1960 at Washington.
        // The other three, Honduras's land reform, C-47s for Indochina and a satellite, keep their country alone.
        "396.1-GB": "International conferences at Geneva", "396.1W": "International conferences at Washington",
        "715.04": "Honduras", "751G.5822": "Indo China", "902.802": "Antarctic",
    ]

    /// Class 3, conferences and organizations, where the three agree: 1950's pages 20 to 24, 1955's 23 to 28, 1960's 25 to 32.
    ///
    /// `398.10` has its name whatever initials follow. The 18 documents of `398.10-GDC` are on the contracts with West Germany, where a
    /// note in frus1952-54v07p1 has the talks on Germany's debts, so nothing says what the letters stand for.
    private static let conferences = [
        "320": "United Nations General Assembly", "330": "United Nations Security Council", "340": "Economic and Social Council",
        "350": "Trusteeship Council",
        "396.1": "International conferences", "396.1-AN": "International conferences at Ankara", "396.1-AT": "International conferences at Athens",
        "396.1-BA": "International conferences at Bangkok", "396.1-BO": "International conferences at Bonn",
        "396.1-CA": "International conferences at Canberra", "396.1-CO": "International conferences at Copenhagen",
        "396.1-GE": "International conferences at Geneva", "396.1-IS": "International conferences at Istanbul",
        "396.1-KA": "International conferences at Karachi", "396.1-LO": "International conferences at London",
        "396.1-MA": "International conferences at Manila", "396.1-MO": "International conferences at Moscow",
        "396.1-NE": "International conferences at New York", "396.1-OS": "International conferences at Oslo",
        "396.1-PA": "International conferences at Paris", "396.1-TE": "International conferences at Tehran",
        "396.1-VI": "International conferences at Vienna", "396.1-WA": "International conferences at Washington",
        "396.1-WE": "International conferences at Wellington",
        "397.5-IA": "Inter-American Defense Board", "397.5611": "International conferences — Atomic weapons",
        "397.5611-GE": "International conferences at Geneva — Atomic weapons",
        "398.00": "International conferences — Economic matters", "398.00-LO": "International economic conferences at London",
        "398.00-PA": "International economic conferences at Paris", "398.00-WA": "International economic conferences at Washington",
        "398.051": "Special United Nations Fund for Economic Development", "398.051-IFC": "International Finance Corporation",
        "398.06-ILO": "International Labor Organization", "398.10-": "International conferences — Financial matters",
        "398.13": "International Monetary Fund", "398.14": "International Bank for Reconstruction and Development",
        "398.18-ICEM": "Intergovernmental Committee for European Migration", "398.2311": "International Wheat Council",
        "398.235": "International Sugar Council", "398.2395": "Rubber Study Group", "398.2395-CO": "Rubber Study Group",
        "398.2395-LO": "Rubber Study Group", "398.2544": "Tin Study Group",
        "398.43-UNESCO": "United Nations Educational, Scientific and Cultural Organization", "398.55-WHO": "World Health Organization",
        "399.10": "International conferences — Postal matters", "399.10-UPU": "Universal Postal Union",
    ]

    // MARK: Until 1959

    /// What the manuals of 1950 and 1955 share, and the handbook of 1960 gives another number or another order.
    private static let firstTwo = Names(
        subjects: ["8": ["2351": "Sugar cane", "57": "Charities. Philanthropic organizations"]],
        headings: [
            "310": "United Nations", "310.1": "United Nations — Charter. Amendments", "310.2": "United Nations — Membership of states",
            "310.5": "United Nations — Periodic summary telegrams from the United States Mission", "315": "United Nations — Administration. Secretariat",
            "315.2": "United Nations — Budget. Contributions. Accounts", "315.3": "United Nations — Personnel",
            "315.4": "United Nations — Privileges and immunities", "315.41": "United Nations — Accreditation of personnel and press correspondents",
            "315.8": "United Nations — Seal. Flag", "315.91": "United Nations — Press and publications activities",
            // In use before the manual that prints them: the Fourth Committee's by 1951, and the Disarmament Commission's from its first year.
            "320.14": "United Nations General Assembly — Fourth Committee: Trusteeship", "330.13": "Disarmament Commission",
            "330.1": "United Nations Security Council — Commissions and committees",
            "340.210": "Economic Commission for Latin America", "340.240": "Economic Commission for Europe",
            "340.290": "Economic Commission for Asia and the Far East", "353": "International Court of Justice",
            "361": "Organization of American States", "361.01": "Pan American Union", "362": "Inter-American Conference",
            "363": "Meeting of Consultation of Ministers of Foreign Affairs", "363.1": "Inter-American Peace Committee",
            "365": "Inter-American Economic and Social Council",
            "398.571": "International conferences — Red Cross", "398.571-TO": "International conferences at Toronto — Red Cross",
        ],
        forms: [
            "310.3**": "United Nations — Delegation[ of the **]",
            "7**.01##": "** — Agents[ in the ##]", "7**.52##": "** — Intelligence activities[ in the ##]", "7**.563##": "** — Bases[ in the ##]",
        ])

    // MARK: 1950 to 1954

    /// What the manual of 1950 has alone.
    private static let first = Names(
        subjects: [
            // Class 8: pages 38 and 44.
            "8": ["24222": "Sheep. Goats. Wool", "4614": "Societies: Other organizations"],
            // Class 9, communications, transportation and science: pages 46 to 50.
            "9": ["00": "Communications", "20": "Telegraph. Cable", "30": "Telephone", "40": "Radio. Radiobroadcasting", "44": "Television",
                  "50": "Transportation", "51": "Land transportation", "512": "Railroad. Railways", "52": "Air transportation",
                  "521": "Air transportation: Laws and regulations", "523": "Air transportation: Accidents",
                  "524": "Airports. Landing fields", "53": "Water transportation. Merchant vessels", "5301": "Rivers and canals",
                  "531": "Water transportation: Laws and regulations", "532": "Water transportation: Concessions. Contracts. Subsidies. Rates",
                  "534": "Movements of vessels", "536": "Documentation and inspection of vessels", "537": "Sale, charter, and registration of vessels",
                  "541": "Harbors. Docks. Ports", "542": "Aids and menaces to navigation", "60": "Public press", "61": "Newspapers",
                  "62": "Newsgathering agencies", "7138": "Atomic and molecular physics", "729": "Geophysics"],
        ],
        // Class 4, trade: pages 25 to 27. Class 6: page 31.
        pairSubjects: [
            "4": ["12": "Attitude of the trade in importing country", "212": "Preparation of invoices", "231": "Free entry for officials",
                  "234": "Smuggling", "3": "Import tariff", "31": "Trade relations", "4": "Food and drug regulations",
                  "82": "Licensed shipments of arms", "83": "Unlawful or illegal shipments of arms"],
            "6": ["92": "Double taxation"],
        ],
        headings: [
            // Class 1: pages 6 to 10.
            "103.1": "National Security Council", "103.11": "Central Intelligence Agency", "103.11-NIS": "National Intelligence Survey",
            "110.22-": "Bureau of Near Eastern, South Asian and African Affairs", "110.24-": "Bureau of Inter-American Affairs",
            "120.43": "Foreign Service — Conferences", "124.05": "American embassies and legations — Administration",
            // The cities' numbers are in the manuals' lists of consulates, after the countries'.
            "125.115H": "American consulate at Accra", "125.225H3": "American consulate at Bratislava — Personnel",
            "125.456": "American consulate at Hanoi", "125.714": "American consulate at Peiping",
            "125.7141": "American consulate at Peiping — Buildings and premises", "125.7146": "American consulate at Peiping — Correspondence. Records",
            "125.824": "American consulate at Salisbury", "125.8245": "American consulate at Salisbury — Administration",
            // Class 3: pages 20 to 24. The manual's own hand has "AB Peace Observation" and "AC Collective Measures" beside `320.2`, and
            // the documents say what AA and AK were: the relief agency for Palestine, and the committee on Korea of 1951. It prints "UN
            // Commission on India and Pakistan" and "UN Conciliation Commission on Palestine", and the volumes the commissions' own names.
            "320.1": "United Nations General Assembly — Main committees", "320.2": "United Nations General Assembly — Other committees and commissions",
            "320.2-AA": "United Nations Relief and Works Agency for Palestine", "320.2-AB": "Peace Observation Commission",
            "320.2-AC": "Collective Measures Committee", "320.22": "International Law Commission", "330.11": "United Nations Atomic Energy Commission",
            "330.12": "Commission for Conventional Armaments", "340.1-AG": "Human Rights Commission", "340.1-AGB": "Commission on the Status of Women",
            "357.AA": "Good Offices Committee for Indonesia", "357.AB": "United Nations Commission for India and Pakistan",
            "357.AC": "United Nations Conciliation Commission for Palestine", "357.AD": "United Nations Commission on Korea",
            "357.AE": "United Nations Special Committee on the Balkans", "357.AG": "United Nations Advisory Council for Libya",
            "357.AH": "United Nations Commission for Eritrea", "357.AK": "Good Offices Committee for Korea",
            "394.31": "General Agreement on Tariffs and Trade", "396.1-BE": "International conferences at Berlin",
            "396.1-ISG": "Intergovernmental Study Group on Germany", "398.00-BA": "International economic conferences at Baguio",
            "398.00-MO": "International economic conferences at Moscow",
            "398.18-BR": "International conferences at Brussels — Immigration. Emigration",
            "398.18-PICMME": "Provisional Intergovernmental Committee for the Movement of Migrants from Europe",
            "398.254": "International conferences — Base metals", "399.40": "International conferences — Radio. Radiobroadcasting",
            "399.50-JO": "International conferences at Johannesburg — Transportation",
            // Class 5: page 29. Class 6: page 30.
            "501": "Radio bulletin. Wireless bulletin", "601.01": "Diplomatic representation — Right of residence, transit",
        ],
        forms: [
            // Class 1: pages 8 to 10. An attaché's third figure is his Department's, in the list of the executive departments (page 5).
            "120.2**": "Special missions[ to the **]", "120.321**": "Army attachés in the **", "120.322**": "Naval attachés in the **",
            "120.323**": "Air attachés in the **", "120.43**": "Foreign Service — Conferences[ in the **]",
            "122.**": "American diplomatic and consular representation in the **", "124.**": "American embassy or legation in the **",
            "124.**2": "American embassy or legation in the ** — Property. Equipment. Supplies",
            "124.**3": "American embassy or legation in the ** — Personnel", "124.**4": "American embassy or legation in the ** — Accounts",
            "124.**5": "American embassy or legation in the ** — Administration",
            "300.1**": "International conferences — Participation of the **",
            "5**.##21": "** — Magazines, books, and newspapers[ in the ##]",
            "9**.52##": "** and ## — Air transportation", "9**.53##": "** and ## — Water transportation",
            "9**.62##": "** and ## — Newsgathering agencies",
        ])

    // MARK: From 1955

    /// What the revision of 1955 and the handbook of 1960 share.
    private static let laterTwo = Names(
        subjects: [
            // Class 8: 1955's pages 43 and 48, 1960's 48 and 54.
            "8": ["1901": "Atomic energy for peaceful purposes", "432": "Advanced education", "433": "Technical, commercial, and agricultural education"],
            // Class 9: 1955's pages 51 to 53, 1960's 57 to 59. `802` is in the archivists' hand in the first and printed in the second.
            "9": ["00": "Communications", "20": "Telegraph. Cable", "30": "Telephone", "40": "Radio. Radiobroadcasting", "50": "Television",
                  "60": "Public press", "61": "Newspapers", "62": "Newsgathering agencies", "71": "Land transportation",
                  "712": "Railroad. Railways", "72": "Air transportation", "721": "Air transportation: Laws and regulations",
                  "723": "Air transportation: Accidents", "724": "Airports. Landing fields", "73": "Water transportation. Merchant vessels",
                  "7301": "Rivers and canals", "733": "Water transportation: Accidents", "734": "Harbors. Docks. Ports",
                  "739": "Sale, charter, and registration of vessels", "74": "Navigation", "741": "Aids and menaces to navigation",
                  "753": "Merchant marine schools and academies", "802": "Space travel and artificial satellites",
                  "8137": "Nuclear physics and nuclear chemistry", "8138": "Atomic and molecular physics"],
        ],
        headings: [
            // Class 1: 1955's pages 5 to 11, 1960's 5 to 10.
            "101.2": "National Security Council", "101.21": "Central Intelligence Agency", "101.21-NIS": "National Intelligence Survey",
            "110.10": "Department of State — Organization. Functions. Rules. Regulations", "120.14": "Foreign Service — Conferences",
            "120.15": "Special missions", "120.171": "Foreign Service — Relations with other branches of the government",
            "120.201": "Foreign Service — Administration. Conduct of office",
            "120.303": "Foreign Service — Education. Training. Language program",
            "122.22111": "American consulate at Bombay — Military guards. Armed guards", "122.4912": "American consulate at Jerusalem — Administration",
            "122.536H2": "American consulate at Leopoldville — Administration", "122.536H3": "American consulate at Leopoldville — Personnel",
            "122.6424": "American consulate at Nairobi — Accounts", "122.732P": "American consulate at Poznan",
            "122.824": "American consulate at Salisbury", "122.954": "American consulate at Tunis",
            "122.9542": "American consulate at Tunis — Administration",
            // Class 3: 1955's pages 27 and 28, 1960's 31 and 32. `399.731` and `399.829` are named by their documents: a conference on
            // the laws of water transportation, and one that began with geophysics.
            "394.41": "General Agreement on Tariffs and Trade", "397.022": "International conferences — Territory",
            "397.022-IA": "Inter-American conferences — Territory", "398.1901": "International conferences — Atomic energy",
            "398.1901-GE": "International conferences at Geneva — Atomic energy", "398.1901-IAEA": "International Atomic Energy Agency",
            "398.245": "International conferences — Fisheries", "398.245-RO": "International conferences at Rome — Fisheries",
            "399.40": "International Frequency Registration Board", "399.731": "Law of the Sea", "399.829": "Conference on Antarctica",
        ],
        forms: [
            // Class 7: 1955's page 38, 1960's 44.
            "7**.54##": "** and ## — Overflights and naval movements",
            // Class 8: in the archivists' hand on 1955's page 41, dated January 26, 1956, and printed on 1960's 47.
            "8**.00##": "** and ## — Economic aid or relations",
            // Class 9: 1955's pages 51 and 52, 1960's 57 and 58.
            "9**.11##": "** and ## — Transportation of mail", "9**.21##": "** and ## — Telegraph and cable communication",
            "9**.62##": "** and ## — Newsgathering agencies", "9**.71##": "** and ## — Land transportation",
            "9**.712##": "** and ## — Rail transportation", "9**.72##": "** and ## — Air transportation",
            "9**.73##": "** and ## — Water transportation",
            // Class 1: 1955's pages 9 and 10, 1960's 9 and 10.
            "120.14**": "Foreign Service — Conferences[ in the **]", "120.15**": "Special missions[ to the **]",
            "120.1621**": "Army attachés in the **", "120.1622**": "Naval attachés in the **", "120.1623**": "Air attachés in the **",
            "120.2**": "Foreign Service in the **", "121.**": "American embassy or legation in the **",
            "121.**2": "American embassy or legation in the ** — Administration", "121.**3": "American embassy or legation in the ** — Personnel",
            "121.**5": "American embassy or legation in the ** — Buildings and premises",
        ])

    // MARK: 1955 to 1959

    /// What the revision of 1955 has alone.
    private static let second = Names(
        // Class 4: pages 29 to 31. Class 6: page 36.
        pairSubjects: [
            "4": ["12": "Attitude of the trade in importing country", "212": "Preparation of invoices", "31": "Free entry for officials",
                  "34": "Smuggling", "4": "Import tariff", "41": "Trade relations", "82": "Licensed shipments of arms",
                  "83": "Unlawful or illegal shipments of arms"],
            "6": ["92": "Financial treaties and agreements"],
        ],
        // Class 3: pages 23 to 26.
        headings: [
            "320.11": "United Nations General Assembly — First Committee: Political and Security",
            "320.13": "United Nations General Assembly — Third Committee: Social, Humanitarian and Cultural",
            "320.15": "United Nations General Assembly — Fifth Committee: Administrative and Budgetary",
            "320.31": "International Law Commission", "320.51": "United Nations Conciliation Commission for Palestine",
            "320.511": "United Nations Relief and Works Agency for Palestine",
            "330.153": "United Nations Security Council — India-Pakistan question", "340.31": "Economic and Social Council — Technical Assistance Committee",
            "340.4": "Economic and Social Council — Ad hoc committees", "340.53": "United Nations Children’s Fund",
        ],
        forms: [
            "320.57**": "United Nations[ — Matters relating to the **]", "340.31**": "Technical assistance of the United Nations[ to the **]",
        ])

    // MARK: 1960 to 1963

    /// What the handbook of 1960 has alone.
    private static let third = Names(
        subjects: ["9": ["63": "Censorship of newspapers, books, and other printed material"]],
        // Class 4: pages 33 to 35.
        pairSubjects: [
            "4": ["12": "Attitude of the trade in importing country", "4": "Import tariff", "82": "Licensed shipments of arms",
                  "83": "Unlawful or illegal shipments of arms"],
        ],
        // Class 3: pages 25 to 32. Under 371 to 379 the handbook adds the figures of the other classes, without a country: `371.707` is
        // `7**.07`, human rights.
        headings: [
            "301": "United Nations", "303": "United Nations — Membership of states", "310": "United Nations — Administration. Secretariat",
            "321.4": "United Nations General Assembly — Fourth Committee: Trusteeship",
            "321.5": "United Nations General Assembly — Fifth Committee: Administrative and Budgetary",
            "324.8411": "United Nations High Commissioner’s Office for Refugees", "341.7": "Human Rights Commission",
            "341.9": "Narcotic Drugs Commission", "342.40": "Economic Commission for Europe", "345.2": "Narcotic Drug Supervisory Body",
            "371.04": "Meeting of Consultation of Ministers of Foreign Affairs", "371.041": "Inter-American Peace Committee",
            "371.05": "Council of the Organization of American States", "371.0521": "Council of the Organization of American States",
            "371.707": "Organization of American States — Human rights", "371.7553": "Organization of American States — Military schools",
            "371.8": "Inter-American Economic and Social Council", "371.814": "Organization of American States — Banks. Banking",
            "374.800": "European regional organizations — Economic matters", "375": "North Atlantic Treaty Organization",
            "375.42": "Western European regional organizations — Customs unions",
            "375.700": "Western European regional organizations — Political affairs", "375.75": "North Atlantic Treaty Organization — National defense",
            "375.75611": "North Atlantic Treaty Organization — Atomic weapons",
            "375.800": "Western European regional organizations — Economic matters", "378": "Central Treaty Organization (Baghdad Pact)",
            "378.75": "Central Treaty Organization (Baghdad Pact) — National defense", "379": "Southeast Asia Treaty Organization",
            "396.1-BE": "International conferences at Belgrade", "396.12-GE": "International conferences at Geneva — Limitation of arms",
        ],
        forms: [
            "325.**": "United Nations[ — Matters relating to the **]", "332.**": "United Nations Security Council[ — Matters relating to the **]",
            "343.1**": "Technical assistance of the United Nations[ to the **]",
            "7**.01##": "** — Agents[ of the ##]", "7**.52##": "** — Intelligence activities[ of the ##]", "7**.563##": "** — Bases[ of the ##]",
        ])
}
