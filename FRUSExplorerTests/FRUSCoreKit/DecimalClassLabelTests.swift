// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SourceNoteKit as a module of its own; Xcode compiles it into the app.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - DecimalClassLabelTests

/// The bundled class-label table, and the rule deciding when it is allowed to speak (#828).
@Suite("Archival analytics — decimal class labels")
struct DecimalClassLabelTests {

    /// The shipped artifact.
    private func table() throws -> DecimalClassLabelTable {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/decimal-class-labels.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(DecimalClassLabelTable.self, from: data)
    }

    @Test("The shipped table reads real corpus keys the way the schedule does")
    func realKeys() throws {
        let table = try table()
        let band0 = 1861...1947   // the era band #828 exists for

        // A relations class: two countries, from the same schedule.
        #expect(table.gloss(for: "793.94", coveringYears: band0) == "China and Japan")
        // An internal-affairs class: one country and a subject. The suffix `.51` LOOKS like a
        // country code (France) and must not be read as one — class 8 is not a relations class.
        #expect(table.gloss(for: "893.51", coveringYears: band0)?.hasPrefix("China —") == true)
        #expect(table.gloss(for: "893.51", coveringYears: band0)?.contains("France") == false, """
            Class 8 is Internal Affairs of States. Reading its suffix as a second nation invents \
            a relationship the citation does not claim.
            """)
        // A curated correction, and the inverted index form un-inverted.
        #expect(table.gloss(for: "812.00", coveringYears: band0)?.hasPrefix("Mexico") == true)
        #expect(table.gloss(for: "795.00", coveringYears: band0) == "Korea and The World", """
            NARA's table alphabetises, so it stores "World, The". Left as filed it read \
            "Korea and World, The".
            """)
    }

    /// A footnote's class is admitted when it composes under any of the schedules, not the
    /// 1910-1949 one alone (plan of record row L144; the owner's answer 701). Each key but the last
    /// composes only in a later schedule, one for each way that happens: a country code the
    /// 1910-1949 schedule lacks (`501.BB`, `frus1946v01` d3's note 4; `888.2553`, `frus1951-54Iran`
    /// d12's note 3; `702.022`, `frus1950v01` d329's note 1; `398.14`, `frus1950v02` d409's note 2)
    /// and its class 9 (`962A.7162B`, `frus1955-57v26` d141's note 3). The last composes in the
    /// 1910-1949 schedule alone and stays admitted, whatever the later ones say.
    @Test("A footnote's class composes under any schedule (L144)", arguments: [
        "501.BB", "888.2553", "702.022", "398.14", "962A.7162B", "674.00",
    ])
    func composesUnderAnySchedule(key: String) throws {
        #expect(try table().composes(key), "\(key) composes in one of the shipped schedules")
    }

    /// A key no schedule composes stays refused: no schedule has a class `A` or a country `ZZ`.
    @Test("A key no schedule composes stays refused (L144)")
    func composesUnderNoSchedule() throws {
        let table = try table()
        #expect(!table.composes("7ZZ.00"))
        #expect(!table.composes("A12.00"))
    }

    @Test("A span crossing the 1950 renumbering says what its manuals share")
    func renumberingBoundary() throws {
        let table = try table()
        // 1948–1960 covers both schedules, where the same digits mean different things: class 7 is
        // Political Relations before 1950 and Internal Political Affairs after. A key from that
        // band could be read either way, and the country is the same in both. Where the span says how many of
        // the documents are from each, most of them decide (`DecimalFileReadingTests`, row L215).
        #expect(table.gloss(for: "740.00", coveringYears: 1948...1960) == "Europe", """
            Labelling across the renumbering would be a confident guess, and a wrong gloss on an \
            archival citation is worse than a bare number — the reader cannot tell it is wrong.
            """)
        // 68 went from Greece to Yugoslavia, so there is nothing to share.
        #expect(table.gloss(for: "868.00", coveringYears: 1948...1960) == nil)
        // But a span ending before the boundary is fine, even though it opens long before the
        // decimal file existed: there are no decimal keys in 1861–1909 to mislabel.
        #expect(table.gloss(for: "793.94", coveringYears: 1861...1947) != nil, """
            Requiring containment at BOTH ends silenced the whole first era band — the one era \
            where the class lens IS the named archival record.
            """)
    }

    @Test("A span straddling two schedules names no country that only its last years give the number")
    func straddlingSpansAcrossTwoSchedules() throws {
        // An upper-bound-only test labels a span whose end lands inside a schedule, however far back
        // its evidence runs: 1945–1955 would read against the 1951–59 table, naming countries by
        // numbers half its documents predate. In a table of two small schedules, so that each number's
        // country is in plain sight.
        let json = """
        {"schemaVersion":1,"generated":"2026-08-11","provenance":"test","schedules":[
          {"id":"1910-1949","startYear":1910,"endYear":1949,"source":"test",
           "classes":{"8":"Internal Affairs of States"},"relationsClasses":["7"],
           "countryArrangedClasses":["6","7","8"],"countries":{"91":"Iran"},"subjects":{}},
          {"id":"1951-1959","startYear":1951,"endYear":1959,"source":"test",
           "classes":{"7":"Internal Political and National Defense Affairs"},
           "relationsClasses":["6"],"countryArrangedClasses":["3","4","5","6","7","8","9"],
           "countries":{"88":"Iran","91":"India"},"subjects":{}}]}
        """
        let table = try JSONDecoder().decode(DecimalClassLabelTable.self, from: Data(json.utf8))

        // Wholly inside one schedule or the other: both resolve, and to different countries,
        // which is the renumbering this table exists to keep apart.
        #expect(table.gloss(for: "891.00", coveringYears: 1930...1940) == "Iran")
        #expect(table.gloss(for: "888.00", coveringYears: 1955...1958) == "Iran")
        #expect(table.gloss(for: "891.00", coveringYears: 1955...1958) == "India")

        // Straddling. The upper bound sits squarely inside the later schedule.
        #expect(table.gloss(for: "891.00", coveringYears: 1945...1955) == nil, """
            Half this key's documents were filed before the renumbering. Reading it against the \
            schedule its last year falls in is exactly the confident guess era-scoping exists to \
            prevent, and only the span's LOWER bound can see it.
            """)
        // A number that the earlier one hasn't at all is the later one's (row L215).
        #expect(table.gloss(for: "888.00", coveringYears: 1945...1955) == "Iran")

        // And the clamp still holds at the bottom: 1861 is where the series opens, not the file.
        #expect(table.gloss(for: "891.00", coveringYears: 1861...1940) == "Iran", """
            The decimal file begins in 1910, so a span opening earlier carries no keys in those \
            years to mislabel. Literal containment here silenced the whole first era band.
            """)
        #expect(table.gloss(for: "891.00", coveringYears: 1861...1900) == nil, """
            A span that ends before the file opens holds no decimal keys at all, and the clamp \
            must not lift it into the first schedule.
            """)
    }

    @Test("The four glosses that shipped wrong are gone, and the good ones stayed")
    func retiredMislabels() throws {
        let table = try table()
        let schedule = try #require(table.schedules.first)
        let band0 = 1861...1947

        // `52` shipped as `Africa."` — the tail of the note *Formerly "German Southwest Africa."*
        // — glossing 1,761 documents with a fragment of prose. It is Spain.
        #expect(schedule.countries["52"] == "Spain")
        #expect(table.gloss(for: "852.00", coveringYears: band0)?.hasPrefix("Spain") == true)

        // `01` and `11h` were placed in the 1910–49 column by the `Discontinued ⇒ left-align`
        // rule, which reads an annotation written from the perspective of a column the text never
        // names. `01` glossed 4,513 documents as "Arctic", among them `501.BB` (1,628) — a United
        // Nations key that names no country at all.
        #expect(schedule.countries["01"] == nil, """
            A code the source does not place in this column must not appear in it. This one \
            reached more documents than any correct entry except the largest.
            """)
        #expect(schedule.countries["11h"] == nil)
        #expect(table.gloss(for: "501.BB", coveringYears: band0) == nil, """
            `501.BB` is a Class 5 United Nations key. Glossing it "Arctic" is the exact failure \
            this table is supposed to be incapable of.
            """)

        // `90c` merged two rows' names into "Azerbaijan Azores".
        #expect(schedule.countries["90c"]?.contains("Azores") != true)

        // And the entries that were right stayed right.
        for (code, name) in [("62", "Germany"), ("51", "France"), ("41", "Great Britain"),
                             ("65", "Italy"), ("93", "China")] {
            #expect(schedule.countries[code] == name, "\(code) regressed")
        }
    }

    /// The seven codes #1201 reported, and what became of each.
    ///
    /// **Five were one bug wearing three faces.** Rows were being lost, and whatever survived took
    /// the code by default: `Cook Islands` held 47h only because `New Zealand` never parsed, and
    /// `Ruthenia` held 60f because `Czechoslovakia` lost a shortest-name tie-break. The losses had
    /// three causes — a merged header line (`Country Country`), a note ending inside quotation
    /// marks (`"Australia."`), and single-column rows dropped as unplaceable when the note names
    /// the year that places them.
    @Test("The country codes #1201 reported resolve, or stay honestly silent")
    func reportedCountryCodes() throws {
        let schedule = try #require(try table().schedules.first)

        // Recovered by parsing, each from a complete row the scan had been throwing away.
        #expect(schedule.countries["54"] == "Switzerland")
        #expect(schedule.countries["43"] == "Newfoundland")
        #expect(schedule.countries["11b"] == "Philippines")

        // Recovered by parsing the row that had been losing to a survivor.
        #expect(schedule.countries["47h"] == "New Zealand", """
            47h glossed as "Cook Islands" because New Zealand's row was consumed by the preceding             note's closing quotation mark. Both are in the table; only one is the sovereign state.
            """)

        // Settled by curation, because the table names three claimants and no rule picks between
        // them — see `corrections["1910-1949"]["60f"]`.
        #expect(schedule.countries["60f"] == "Czechoslovakia", """
            60f carries `Czechoslovakia`, `Czecho-Slovak Republic` and `Ruthenia` in the table.             The shortest-name tie-break took the province over the state, and 82 documents on             `611.60F31` are US–Czechoslovak commerce.
            """)

        // **ANSWERED SINCE #1256, and how they were answered is the point.** Canada (42) and
        // Bulgaria (74) were the two codes #1201 recorded as structurally unanswerable: their
        // pages emit names and codes as separate blocks, so the TEXT LAYER settles no pairing and
        // the table stayed silent rather than guessing. The pairing was never missing from the
        // document — only from the projection of it the parser was reading. Reading the columns
        // by their own geometry supplies it, which is the clearest evidence the change is
        // recovering the source rather than inferring harder.
        #expect(schedule.countries["42"] == "Canada")
        #expect(schedule.countries["74"] == "Bulgaria")
    }

    /// The entries the column inference got wrong, now read off the page (#1256).
    ///
    /// Each of these was a plausible name in a wrong column, which is the failure mode that does
    /// not announce itself: a code in the wrong era still glosses, it just names another era's
    /// country.
    @Test("The codes the alignment rules misplaced now read out of their own column")
    func geometryFixesTheMisplacedCodes() throws {
        let table = try table()
        func schedule(_ id: String) throws -> DecimalClassLabelTable.Schedule {
            try #require(table.schedules.first { $0.id == id })
        }
        let fifties = try schedule("1950-1959")
        let sixties = try schedule("1960-1963")

        // FABRICATED CELLS. The document leaves Amhara's 1960–63 cell empty and gives 77 to the
        // Somali Republic, established July 1960; the right-alignment rule invented the entry.
        #expect(sixties.countries["77"] == "Somali Republic")
        // Trieste is printed in the 1910–49 column and was right-aligned into 1960–63, a column
        // whose span excludes its own stated year.
        #expect(sixties.countries["60s"] == nil)
        // 65d is a 1910–49 code that reached the 1950–59 table the same way.
        #expect(fifties.countries["65d"] == nil)

        // WELDED ROWS. `selectionsByLine()` returns some printed rows as one line beginning at the
        // name column, which minted names of no country at all.
        for schedule in table.schedules {
            for name in schedule.countries.values {
                #expect(name != "Niger, Republic of Nigeria")
                #expect(!name.contains("Bijagoz"))
            }
        }

        // THE TIE-BREAK reads the column span before the name length, so a head entry beats a
        // redirect row that merely has a shorter name.
        #expect(sixties.countries["75"] == "Ethiopia", "not Galla, which takes 75 only from 1960")
        #expect(fifties.countries["51f"] == "French India", "not Mahe, one of six claimants")
    }

    /// Egypt, Syria and the Republic of Guinea have their names after 1950 (decision 1157, the owner's answer 750).
    ///
    /// NARA's country table prints an asterisk on the three codes, and the generator read none of them as a code until
    /// then. So 1950–1959's file of the Suez Canal (`974.7301`) had no name, Egypt's with Israel (`674.84A`) had none
    /// either, and Great Britain's with Egypt (`641.74`) read as "Great Britain".
    @Test("Egypt's, Syria's and Guinea's files after 1950 are named (decision 1157)")
    func theStarredCodesHaveTheirNames() throws {
        let table = try table()
        func schedule(_ id: String) throws -> DecimalClassLabelTable.Schedule {
            try #require(table.schedules.first { $0.id == id })
        }
        for id in ["1950-1959", "1960-1963"] {
            let countries = try schedule(id).countries
            #expect(countries["74"] == "Egypt", "\(id)")
            #expect(countries["83"] == "Syria", "\(id)")
            #expect(countries["70b"] == "Guinea, Republic of", "\(id)")
        }
        // The codes meant other places before 1950, and still do.
        let early = try schedule("1910-1949").countries
        #expect(early["74"] == "Bulgaria")
        #expect(early["83"] == "Egypt")
        #expect(early["90d"] == "Syria")
        #expect(early["70b"] == nil)

        #expect(table.gloss(for: "674.84A", coveringYears: 1955...1957) == "Egypt and Israel")
        #expect(table.gloss(for: "974.7301", coveringYears: 1955...1957) == "Egypt — Rivers and canals")
        #expect(table.gloss(for: "641.74", coveringYears: 1955...1957) == "Great Britain and Egypt")
        // A footnote's class 9 is Egypt's alone, since only the later schedules have a class 9.
        #expect(table.composes("974.7301"))

        // Guinea's row no longer ends the name of the row above it, in any schedule.
        for schedule in table.schedules {
            for (code, others) in schedule.countryAlternates ?? [:] {
                #expect(!others.contains { $0.contains("(Portuguese) Guinea") }, "\(schedule.id) \(code): \(others)")
            }
        }
    }

    /// One code, several places — vended honestly (#1257).
    ///
    /// The Department filed a territory under the number of the power holding it, so a code
    /// carries a parent and its dependencies. Measured over the shipped corpus, a QUARTER of the
    /// documents a schedule can gloss sit on such a code, so the single name the table vends is an
    /// assertion it cannot support on its own.
    @Test("A shared code names its other places, and never itself")
    func sharedCodesCarryTheirOtherClaimants() throws {
        let table = try table()
        func schedule(_ id: String) throws -> DecimalClassLabelTable.Schedule {
            try #require(table.schedules.first { $0.id == id })
        }

        // THE CURATED HEAD TERMS. The tie-break takes the shortest name, which for these is a
        // constituent of one of its own co-claimants — a part standing for the whole.
        let early = try schedule("1910-1949")
        #expect(early.countries["11f"] == "Panama Canal Zone", "not Naos Island, which is in it")
        #expect(early.countries["51g"] == "Indo China", "not Annam, which is a region of it")
        #expect(early.countries["90f"] == "Saudi Arabia", "not Nejd, which is a region of it")
        #expect(try schedule("1960-1963").countries["91"] == "India",
                "not Mahe, a French enclave in it — 1,721 documents")
        // Three names carry 62a, and the Saar had the number from 1957 alone. Both later manuals head it so (row L187).
        for id in ["1950-1959", "1960-1963"] {
            #expect(try schedule(id).countries["62a"] == "Federal Republic of Germany",
                    "\(id): not the Saar Basin — 492 documents")
            #expect(try schedule(id).countryAlternates?["62a"] == ["Saar Basin", "West Germany"], "\(id)")
        }
        #expect(table.gloss(for: "762A.00", coveringYears: 1952...1954) == "Federal Republic of Germany — Political affairs")
        #expect(table.gloss(for: "662A.62B", coveringYears: 1960...1963) == "Federal Republic of Germany and East Germany")

        // AND THE DISCLOSURE. The name the tie-break displaced is still reachable.
        let alternates = try #require(early.countryAlternates?["11f"])
        #expect(alternates.contains("Naos Island"))
        #expect(alternates.contains("Culebra Island"))

        // A LIST NEVER CONTAINS THE NAME BESIDE IT. `displaced` is built during the tie-break,
        // before a curated correction can override the winner, so using it directly shipped
        // `11f = Panama Canal Zone (also: … Panama Canal Zone)`.
        for schedule in table.schedules {
            for (code, others) in schedule.countryAlternates ?? [:] {
                let vended = try #require(schedule.countries[code],
                                          "\(code) has alternates but no name of its own")
                #expect(!others.contains(vended), "\(code) lists its own vended name")
                #expect(!others.isEmpty)
                #expect(others == others.sorted(), "\(code) is unsorted, so a rebuild would differ")
            }
        }
    }

    /// The numbers whose shown name is the main one their own filing manual prints, and not the shortest (row L187, the
    /// owner's answer 953), each with the name it had until then.
    ///
    /// Every row is a number that a source note or a footnote cites under its schedule. Each manual lists its country
    /// numbers with the main name first: on pages 73 to 81 of the 1910–49 one, 1 to 6 of the 1950–59 one's list, and 63 to
    /// 68 of the 1960–63 one.
    static let manualNames: [(schedule: String, number: String, name: String, was: String)] = [
        ("1910-1949", "67n", "Palestine", "Israel"), ("1910-1949", "56d", "Netherlands Indies", "Indonesia"),
        ("1910-1949", "41d", "Ireland", "Eire"), ("1910-1949", "70", "Balkan States", "Macedonia"),
        ("1910-1949", "48a", "Union of South Africa", "British South Africa"),
        ("1910-1949", "56b", "Netherlands (Dutch) West Indies", "Aruba"), ("1910-1949", "51d", "French Guiana", "Inini"),
        ("1910-1949", "51a", "St. Pierre and Miquelon", "Miquelon"),
        ("1910-1949", "51t", "French West Africa and the Sahara", "Dahomey"),
        ("1910-1949", "65d", "Italian East Africa", "Galla"), ("1910-1949", "62s", "German East Africa", "Ruanda-Urundi"),
        ("1910-1949", "51u", "French Equatorial Africa", "Chad"), ("1910-1949", "65c", "Libya", "Barca"),
        ("1910-1949", "51l", "New Caledonia and dependencies", "Noumea"),
        ("1910-1949", "51v", "French Somali Coast and dependencies", "Issa"), ("1910-1949", "62p", "Togoland", "Little Popo"),
        ("1910-1949", "90i", "Trans-Jordan", "Jordan"), ("1910-1949", "53i", "Portuguese Guinea", "Bolama Island"),
        ("1910-1949", "59d", "Danish West Indies", "St. John Island"),
        ("1910-1949", "44g", "Trinidad and Tobago", "Tobago Island"), ("1910-1949", "46d", "Straits Settlements", "Malaya"),
        ("1950-1959", "86", "Arabia (Arab League)", "Arabia"), ("1950-1959", "86a", "Saudi Arabia", "Nejd"),
        ("1950-1959", "92", "Thailand", "Siam"), ("1950-1959", "45a", "Union of South Africa", "Natal"),
        ("1950-1959", "94c", "Ryukyu Islands", "Okinawa"), ("1950-1959", "49", "Czechoslovakia", "Ruthenia"),
        ("1950-1959", "56c", "Netherlands Miscellaneous Islands", "Bali"),
        ("1950-1959", "73", "Libya", "Barca"), ("1950-1959", "40a", "Ireland", "Eire"),
        ("1950-1959", "11c", "Puerto Rico", "Porto Rico"),
        ("1950-1959", "51t", "French West Africa and the Sahara", "Dahomey"),
        ("1950-1959", "77", "Italian Colonies in East Africa", "Galla"), ("1950-1959", "97", "Malaya", "Kedah"),
        ("1950-1959", "99", "Pacific Islands (Mandated)", "Samoa"), ("1950-1959", "56b", "Netherlands West Indies", "Aruba"),
        ("1950-1959", "45u", "Somaliland (protectorate)", "Somaliland (protectorate)(Brit ish)"),
        ("1950-1959", "53d", "Portuguese India", "Diu"), ("1950-1959", "78", "Tanganyika Territory", "Ruanda-Urundi"),
        ("1950-1959", "46c", "Aden (colony and protectorate)", "Perim"),
        ("1950-1959", "51u", "French Equatorial Africa", "Chad"), ("1950-1959", "71a", "French Zone of Morocco", "Morocco. French Zone"),
        ("1960-1963", "92", "Thailand", "Siam"), ("1960-1963", "98", "Republic of Indonesia", "Java"),
        ("1960-1963", "86a", "Saudi Arabia", "Nejd"), ("1960-1963", "86", "Arabia (Arab League)", "Arabia"),
        ("1960-1963", "53d", "Portuguese India", "Diu"), ("1960-1963", "45a", "Union of South Africa", "Natal"),
        ("1960-1963", "49", "Czechoslovakia", "Ruthenia"), ("1960-1963", "73", "Libya", "Barca"),
        ("1960-1963", "56c", "Netherlands Miscellaneous Islands", "Bali"),
        ("1960-1963", "70e", "Mali, Republic of or Federation of", "Dakar"),
        ("1960-1963", "94c", "Ryukyu Islands", "Okinawa"),
        ("1960-1963", "51t", "French West Africa and the Sahara", "Dahomey"),
    ]

    /// A number shows the main name its own filing manual prints, though it's an old one to a reader today: the file is the
    /// Department's, and its name is evidence (row L187, the owner's answer 953).
    ///
    /// The combined table that the generator reads has every name in one alphabet and doesn't say which is the main one, so
    /// the shortest was taken: `867N.01` read as Israel's, though the number is Palestine's in 1,252 documents, and
    /// Thailand's `792.00` of the 1950s as Siam's.
    @Test("A number shows the main name its own filing manual prints (row L187)")
    func aNumberShowsItsManualsMainName() throws {
        let table = try table()
        func schedule(_ id: String) throws -> DecimalClassLabelTable.Schedule {
            try #require(table.schedules.first { $0.id == id })
        }
        // What the new name says already isn't listed as another place: a part it names, or another spelling of it.
        let saidAlready: Set<String> = ["Miquelon", "Tobago Island", "Arabia", "Porto Rico", "Morocco. French Zone",
                                        "Somaliland (protectorate)(Brit ish)"]
        for row in Self.manualNames {
            let named = try schedule(row.schedule)
            #expect(named.countries[row.number] == row.name, "\(row.schedule) \(row.number), which read \(row.was)")
            let others = named.countryAlternates?[row.number] ?? []
            #expect(others.contains(row.was) == !saidAlready.contains(row.was),
                    "\(row.schedule) \(row.number) lists \(others)")
        }

        // As a reader meets them, in the class of a file.
        #expect(table.gloss(for: "867N.01", coveringYears: 1945...1949)?.hasPrefix("Palestine — ") == true)
        #expect(table.gloss(for: "856D.00", coveringYears: 1945...1949)?.hasPrefix("Netherlands Indies — ") == true)
        #expect(table.gloss(for: "684A.86", coveringYears: 1955...1957) == "Israel and Arabia (Arab League)")
        #expect(table.gloss(for: "611.86A", coveringYears: 1955...1957) == "United States and Saudi Arabia")
        #expect(table.gloss(for: "792.00", coveringYears: 1955...1957) == "Thailand — Political affairs")
        #expect(table.gloss(for: "745A.00", coveringYears: 1955...1957) == "Union of South Africa — Political affairs")

        // Another period's number for a place keeps that period's name.
        #expect(try schedule("1910-1949").countries["92"] == "Siam", "the manual of 1910–49 has no other name")
        #expect(try schedule("1950-1959").countries["56d"] == "Indonesia")
        #expect(try schedule("1950-1959").countries["84a"] == "Israel")
        // And where both names are the place's own, the shorter stays, though the manual prints the other first.
        #expect(try schedule("1910-1949").countries["95"] == "Korea", "its manual prints Chosen (Korea)")
        #expect(try schedule("1910-1949").countries["94a"] == "Taiwan", "its manual prints Formosa. Taiwan.")
    }

    @Test("The alternates come from the schedule the gloss came from")
    func alternatesFollowTheEra() throws {
        let table = try table()
        // `91` is Iran before the renumbering and India after it, and the claimant sets differ
        // with them. Asking with the wrong span would show one era's places beside another
        // era's name.
        #expect(table.alternates(for: "891.00", coveringYears: 1920...1930).contains("Persia"))
        #expect(table.alternates(for: "891.00", coveringYears: 1961...1963).contains("Mahe"))

        // A class that is not country-arranged never resolves a country at all — and the
        // fixture has to collide, or the guard is untested. Class 5 is NOT country-arranged
        // before 1950 but IS after it, and `11f` carries four claimants in every schedule, so
        // `511f.00` is refused here and answered on the other side of the renumbering. A key
        // like `501.BB`, whose digits name no shared code, would pass with the guard deleted.
        #expect(table.alternates(for: "511f.00", coveringYears: 1920...1930).isEmpty, """
            Class 5 is Protection of Interests before 1950, so `11f` is not a country number \
            here and must not be dressed as one.
            """)
        #expect(table.alternates(for: "511f.00", coveringYears: 1955...1958).contains("Naos Island"),
                "the control: the same digits ARE a country number once class 5 is country-arranged")
        // Outside every schedule there is nothing to say.
        #expect(table.alternates(for: "891.00", coveringYears: 1850...1860).isEmpty)
    }

    /// The rows recovered alongside them, so the fix is measured rather than asserted.
    @Test("The recovered rows are in, and nothing that was right was lost")
    func recoveredRows() throws {
        let schedule = try #require(try table().schedules.first)
        var found = 0
        for (code, name) in [("60i", "Estonia"), ("90i", "Jordan"), ("53k", "Principe"),
                             ("67k", "Crete"), ("50d", "Spitzbergen"), ("59d", "St. John Island")] {
            // 90i and 59d show their manual's main names since row L187, Trans-Jordan and the Danish West Indies, with the
            // recovered row among the others.
            let others = schedule.countryAlternates?[code] ?? []
            #expect(schedule.countries[code] == name || others.contains(name), "\(code) should have \(name)")
            found += 1
        }
        #expect(found == 6, "the recovery sweep ran over \(found) codes")

        // Crete, Spitzbergen and St. John Island each carry TWO 1910–49 codes because the file
        // renumbered mid-period. Both must resolve: the artifact maps code to name, so neither
        // pairing contradicts the other.
        #expect(schedule.countries["68c"] == "Crete")
        #expect(schedule.countries["57h"] == "Spitzbergen")
        // St. John's other code, `11g`, is now CURATED to the whole it is a part of (#1257) —
        // the recovered row is still there, as one of the three islands `11g` covers, and this
        // asserts the recovery rather than the tie-break's choice among them.
        #expect(schedule.countries["11g"] == "Virgin Islands (U.S.)")
        #expect(schedule.countryAlternates?["11g"]?.contains("St. John Island") == true)
        #expect(schedule.countryAlternates?["59d"]?.contains("St. John Island") == true)
    }

    @Test("Anything the table cannot place stays silent")
    func silence() throws {
        let table = try table()
        let band0 = 1861...1947
        // Class 1 is administration of the US government — `111.11` is not "country 11".
        #expect(table.gloss(for: "111.11", coveringYears: band0) == nil)
        // A country number the schedule does not carry.
        #expect(table.gloss(for: "799.1", coveringYears: band0) == nil)
        // Subject-numeric keys are a different filing system entirely.
        #expect(table.gloss(for: "POL 27 VIET S", coveringYears: band0) == nil)
        #expect(table.gloss(for: "", coveringYears: band0) == nil)
    }

    @Test("The class-8 tree reaches the subject, not just the top of its branch")
    func nestedSubjects() throws {
        let table = try table()
        let band0 = 1861...1947

        // The three keys behind the largest gains, each a file a reader would recognise. Before
        // the subdivision tree was parsed all three glossed as the bare country name.
        #expect(table.gloss(for: "812.6363", coveringYears: band0) == "Mexico — Petroleum", """
            419 documents. `.6363` sits under `.636 Carbon. Graphite` under `.63 Mines. Mining`, \
            and the manual states the class once at the top of that branch.
            """)
        #expect(table.gloss(for: "882.5048", coveringYears: band0)
            == "Liberia — Slavery. Compulsory labor. Peonage")
        #expect(table.gloss(for: "891.51A", coveringYears: band0) == "Iran — Financial adviser")

        // The subject keeps the manual's capitalisation. Lower-casing it was fine for 61 common
        // nouns and wrong for a tree full of proper ones.
        #expect(table.gloss(for: "838.00N", coveringYears: band0) == "Haiti — Nazi. Nazi activities")
        #expect(table.gloss(for: "811.142", coveringYears: band0) == "United States — Red Cross")
    }

    @Test("Nothing the scan mangled reached the table")
    func nestedParseDefectsAreAbsent() throws {
        let table = try table()
        let schedule = try #require(table.schedules.first)
        let subjects = try #require(schedule.subjects["8"])

        // Four entries with the facing column's note welded onto them by the text layer. The
        // manual prints `.541 Industrial property.` and a separate right-hand note reading
        // "** Country in which protection is sought. For treaties, conventions, arrangements,
        // ect., add country number ††, using smaller number of country for **."
        for suffix in ["541", "542", "543", "796104"] {
            #expect(subjects[suffix] == nil, """
                \(suffix) would ship the facing column. "Patents is sought" is confident nonsense, \
                and a reader cannot tell it from a label.
                """)
        }
        #expect(subjects["544"] == "Copyrights", "the same bleed, cut where the second column starts")

        // Route termini under `800.88 Foreign carrying trade` — subdivisions of country 00, The
        // World, not of the class.
        #expect(subjects["8810"] == nil)
        #expect(table.gloss(for: "862.8810", coveringYears: 1861...1947) == "Germany", """
            Inherited by the class this would read "Germany — North America". Unglossed suffixes \
            fall back to the country alone, which is what the key meant before #828 and is still \
            true of it.
            """)

        // Class 7's bare children belong to the whole numbers heading them (`701.01`), and class
        // 6's name a second country, so neither contributes a general suffix.
        #expect(schedule.subjects["7"] == nil, """
            `.01 Right of residence` sits under `701 Diplomatic representation`. Filed as a class-7 \
            subject it would gloss `761.01` as the Soviet Union's right of residence.
            """)
        #expect(schedule.subjects["6"]?.count == 1)
        #expect(subjects.keys.contains { $0.contains("†") } == false)
    }


    @Test("Over the shipped corpus, a whole era of keys stops rendering bare")
    func perKeyAttributionOverTheRealCorpus() throws {
        // The artifact tests above pin what the table SAYS; this one pins what the app does with
        // it, over the real usage index and the real manifest, through the same derivation the
        // chart draws. It exists because the rule it checks is invisible to every synthetic
        // fixture: the numbers only mean something against the corpus's actual coverage.
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(appBundledURL(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: url))
        let data = ArchivalCollectionsData.make(
            authority: [], usage: usage,
            coverage: ArchivalVolumeCoverage.map(from: entries))

        func glossed(_ band: ArchivalEraBand) -> [ArchivalRankingRow] {
            data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                         hidingUmbrella: false, limit: .max).rows.filter { $0.gloss != nil }
        }

        // Band 0 is the era the schedule covers outright, and it was already labelled.
        let band0 = glossed(ArchivalEraBand.all[0])
        #expect(band0.count > 3_000)
        #expect(band0.contains { $0.id == "812.6363" && $0.gloss == "Mexico — Petroleum" })

        // Band 1 spans 1948–1960 and is covered by NO schedule — 1948 sits in the 1910–49 table
        // and 1960 in the 1960–63 one, so the straddle rule refuses the band's own years exactly
        // as it did before those tables existed. Its keys are another matter: 310 of them are
        // cited only by volumes inside the 1910–49 file.
        let band1 = glossed(ArchivalEraBand.all[1])
        #expect(band1.count > 250, """
            The band-span rule labels zero rows here and always will; every row in this list is \
            one the per-key span rescued.
            """)
        #expect(band1.contains { $0.id == "862.00" && $0.gloss == "Germany — Political affairs" })
        // And those whose volumes' years reach two manuals read what the two agree on (row L188, the owner's answer 970), or are two files
        // with their years (row L215, answer 1122). Six of them are among the chart's twelve, and were bare numbers.
        let first = data.ranking(band: ArchivalEraBand.all[1], lens: .centralFileClasses, weight: .documents, hidingUmbrella: false).rows
        #expect(first.count == ArchivalCollectionsData.rowCap)
        for (key, name) in [("795.00", "Korea — Political affairs"), ("893.00", "China — Political affairs (1910–1949)"), ("740.5", "Europe — National defense"),
                            ("396.1-GE", "International conferences at Geneva"), ("320", "United Nations General Assembly")] {
            #expect(first.contains { $0.name == key && $0.gloss == name }, "\(first.map { "\($0.id) \($0.gloss ?? "bare")" })")
        }
        #expect(first.filter { $0.gloss == nil }.map(\.id) == ["501.BB", "501.BC"], "the United Nations until 1949, whose class the table hasn't")
        #expect(band1.count > 3_300, "\(band1.count): 3,442 of the era's 3,696 decimal files are named, and 2,933 of 3,643 were until row L215")
        #expect(band1.contains { $0.id == "400.116" && $0.gloss == "United States — Export trade" }, "two schedules (row L187)")
        #expect(band1.filter { $0.name == "868.00" }.map(\.gloss) == ["Greece — Political affairs (1910–1949)", "Yugoslavia — Economic matters (1950–1963)"],
                "Greece's number until 1949 and Yugoslavia's after")

        // Bands 2–4 open in 1961. All three labelled nothing while the file carried one decimal
        // schedule; band 2 labelled 448 once the 1950s and 1960s decimal schedules were parsed;
        // and #1211's two subject-numeric schedules took the three to 549 / 65 / 0. Re-measured
        // 2026-09-10, after #1254's country element, #1256's country-column rebuild and the
        // vol. XVI ingest: **599 / 69 / 0**, over 804 / 181 / 3 rows. Every one of those rows is
        // labelled out of the schedule governing its own citing volumes, never the band's — no
        // schedule of either filing system covers 1961–1968 or 1969–1976 outright.
        //
        // BAND 4'S ZERO IS THE GUARD AND IT HAS TO SURVIVE EVERY TABLE ADDED. It opens in 1977,
        // after the decimal file closed in 1963 and after the subject-numeric schedules end in
        // 1973, so a label there could only come from a rule reading a key against a nearby
        // schedule rather than against its own evidence.
        let laterCounts = (2...4).map { glossed(ArchivalEraBand.all[$0]).count }
        #expect(laterCounts[0] > 500, """
            Band 2 draws on both filing systems — the 1960–63 decimal schedule and the 1963 \
            subject-numeric one. Got \(laterCounts[0]).
            """)
        #expect(laterCounts[1] > 50, """
            Band 3 opens in 1969 and labelled nothing at all until the subject-numeric schedules \
            shipped; its rows are keys cited by volumes sitting inside 1964–1973. Got \
            \(laterCounts[1]).
            """)
        #expect(laterCounts[2] == 0, """
            Nothing after 1973 has a schedule in either filing system, so a gloss in band 4 could \
            only be a guess. Got \(laterCounts[2]).
            """)

        // Two keys in band 2 show the schedule is CHOSEN and not merely reached for, and neither
        // is reachable from the 1910–49 table this file used to hold alone. `51J` is a country
        // number that only the 1960–63 table has; and `611.61` reads as a PAIR only where class 6
        // is the relations class, which it is after the renumbering and is not before it — the
        // pre-1950 table answers "United States" and stops.
        let band2 = glossed(ArchivalEraBand.all[2])
        #expect(band2.contains { $0.id == "751J.00" && $0.gloss == "Laos — Political affairs" }, """
            Country 51J exists in the 1960–63 table and in neither earlier one, so this label \
            cannot be produced by reading the key against the wrong schedule.
            """)
        #expect(band2.contains {
            $0.id == "611.61"
                && $0.gloss == "United States and Union of Soviet Socialist Republics"
        }, """
            Class 6 is Commerce before 1950 and International Political Relations after, and only \
            the later reading takes the suffix as a second country.
            """)
    }

    /// Source with comment LINES removed, so prose about a call is never counted as the call.
    ///
    /// Line-granular on purpose: a full comment parser would need to handle block comments and
    /// string literals containing `//`, and all this scan needs is that a `///` or `//` line
    /// explaining why something is NOT called does not register as calling it.
    private static func codeOnly(_ source: String) -> String {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { line in
                let t = line.trimmingCharacters(in: .whitespaces)
                return !t.hasPrefix("//") && !t.hasPrefix("*")
            }
            .joined(separator: "\n")
    }

    #if !SWIFT_PACKAGE // its second half walks the app's sources (`AppSourceTree`, the test target's)
    @Test("The ranking hands every surface the same gloss, and nothing else looks the table up")
    func rankingCarriesTheGloss() throws {
        // The single injection point. Every surface that draws a class row — chart, uncapped
        // list, CSV, guide card — reaches it through `ranking`, so a row built here carrying both
        // the key and its reading is the whole guarantee.
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: url))
        let rows = ArchivalCollectionsData
            .make(authority: [], usage: usage,
                  coverage: ArchivalVolumeCoverage.map(from: entries))
            .ranking(band: ArchivalEraBand.all[0], lens: .centralFileClasses,
                     weight: .documents, hidingUmbrella: false, limit: .max).rows
        let row = try #require(rows.first { $0.id == "812.6363" })
        #expect(row.gloss == "Mexico — Petroleum")
        #expect(row.label == "812.6363", """
            The key survives beside the reading. A pull slip needs the number, and the gloss is \
            not unique — `.711` and `.731` are both "Laws and regulations".
            """)

        // The other half of "one label source" is a fact about the codebase rather than about a
        // row: nothing outside the derivation may reach the table, or a surface could quietly
        // grow a second, differently-scoped answer.
        // `FRUSExplorer/` and `FRUSCoreKit/`: the indexer that holds the table for `composes(_:)`,
        // and the table itself, are kit files.
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        var callers: [String] = []
        for url in AppSourceTree.swiftFiles(in: repoRoot) {
            guard let text = try? String(contentsOf: url, encoding: .utf8),
                  // The GLOSS specifically, not the store. #834 gave `IndexingPipeline` a second,
                  // unrelated use — `composes(_:)`, the indexing-time schedule check — and this
                  // test is about where the human-readable label is attached, not about who may
                  // touch the table. Widening it to any mention would have let a view attach its
                  // own gloss, which is the thing being prevented.
                  // CODE ONLY, comments stripped. #834's graph node carries a doc comment
                  // explaining why it deliberately does NOT gloss — naming
                  // `file(_:citedIn:)` to say so — which a raw scan counted as a call.
                  // A guard that reads an explanation of an absence as the thing being absent is
                  // the defect this repo keeps re-finding; the sibling scan in
                  // `HandoffVisibilityTests` strips comments for the same reason.
                  // The table is asked by `file(_:citedIn:)`, or by `file(_:in:)` for one of a number's two files. The
                  // call is looked for whole: the lot parser and `CentralFilePeriods` have a `citedIn:` too (row L215).
                  Self.codeOnly(text).range(of: #"\.file\([^\n]*, (?:citedIn|in): "#, options: .regularExpression) != nil
                      // #1254 gave the subject-numeric table its own composed reading; scanning
                      // for the decimal call alone would have left that one unguarded.
                      || Self.codeOnly(text).contains(".gloss(for:") || Self.codeOnly(text).contains(".leafGloss(for:"),
                  url.lastPathComponent != "DecimalClassLabelTable.swift",
                  url.lastPathComponent != "SubjectNumericLabelTable.swift"
            else { continue }
            callers.append(url.lastPathComponent)
        }
        // TWO CALL SITES, AND THE SECOND IS THE EXCEPTION THIS GUARD EXISTS TO MAKE VISIBLE.
        //
        // `ArchivalCollectionsData` glosses a key by the coverage of the volumes CITING it, which
        // is right everywhere a row stands for its own evidence. `ArchivesClassAxis` (#1255)
        // deliberately scopes differently: it asks each era's schedule what the key means under
        // THAT schedule, because its whole purpose is to show `POL 24` as SUBVERSION in one
        // section and SANCTIONS in the next. The citing-volume scoping structurally cannot answer
        // that question — it returns one reading per key.
        //
        // So the warning this assertion carried is now realised on purpose rather than avoided,
        // and the mitigation is that the class lens says which scoping it used in its own caption.
        // A THIRD caller still fails here, which is the point: the exception is named, not opened.
        //
        // THE THIRD, NAMED (L54): `CollectionGeneratedBlocks.classReading`, Sources & Archives' class in words in a
        // collection's export. It glosses a key over the years ITS GROUP'S DOCUMENTS were filed in, which is the citing
        // volumes' scoping at a document's grain, and a decimal group never crosses the renumbering of 1950, since the
        // block groups a class by the classification its year was filed under and prints that classification beside
        // the reading. It is in the kit's block, not a view, so every export format prints the same words.
        //
        // THE FOURTH, NAMED (row L188, the owner's answer 947): `CentralFileNames`, in the kit's `ArchivalFlowsData`, what Flows
        // between central files calls each. It scopes a key as the ranking does, by the volumes citing it, over the whole
        // series rather than one era, since Flows has no era. The page, its card and its saved table all read this one answer.
        #expect(callers.sorted() == ["ArchivalCollectionsData.swift", "ArchivalFlowsData.swift", "ArchivesClassAxis.swift",
                                     "CollectionGeneratedBlocks.swift"], """
            The table is looked up in \(callers.sorted()). Attached in a view instead, every other \
            surface — the CSV especially — would still ship bare numbers, and an unnamed second \
            call site could scope the lookup differently from the first without saying so.
            """)
    }
    #endif

    #if !SWIFT_PACKAGE // reads the app's views' source
    @Test("Every surface that shows a gloss also says when it is one of several")
    func disclosureFollowsTheGloss() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")
        var linked: [String] = []
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
        while let url = files?.nextObject() as? URL {
            guard url.pathExtension == "swift",
                  let text = try? String(contentsOf: url, encoding: .utf8),
                  Self.codeOnly(text).contains("GlossAlternatesLink(")
            else { continue }
            linked.append(url.lastPathComponent)
        }
        // The two surfaces that print a gloss where a reader can point at it. A third that grew
        // a gloss without the link would ship the tie-break's choice as the answer — which is
        // the whole thing #1257 exists to stop — so this fails rather than widens.
        // The third is Flows between central files (row L188): the card of a file has the link, and the diagram's block, which
        // is a button that opens the card, has room for the name alone.
        #expect(linked.sorted() == ["ArchivalAllUnitsSheet.swift", "ArchivalFlowsView.swift", "ArchivesBrowseView.swift"], """
            The link appears in \(linked.sorted()). Adding a gloss to a view without it asserts \
            `11g` is one island.
            """)

        // The chart is the named exception, and it is not an omission: a popover cannot hang off a
        // chart mark, nor off the name beside it (row L209). So what else the number names goes into the
        // spoken label and the chart's own table instead.
        let chart = try String(
            contentsOf: root.appendingPathComponent("Analytics/ArchivalAnalyticsView.swift"),
            encoding: .utf8)
        // The phrase itself lives in `ArchivalCounts`; the chart must still hand it the row.
        #expect(chart.contains("ArchivalCounts.alsoNames(row)"))
    }
    #endif

    @Test("A table names a file by its number and what it means, with what else its country's number names")
    func theTableCell() {
        func cell(_ gloss: String?, others: [String] = []) -> String {
            ArchivalCounts.tableLabel(of: ArchivalRankingRow(
                id: "k", label: "811g.00", name: "811g.00", category: .stateDepartment, value: 9, glossAlternates: others,
                countryNumber: others.isEmpty ? nil : "11G", gloss: gloss))
        }
        #expect(cell(nil) == "811g.00")
        #expect(cell("Virgin Islands (U.S.)") == "811g.00 — Virgin Islands (U.S.)")
        // A spreadsheet can't open a popover, so the count is written out: without it `11g` is one island.
        #expect(cell("Virgin Islands (U.S.)", others: ["St. Croix Island", "St. John Island", "St. Thomas Island"])
                == "811g.00 — Virgin Islands (U.S.) (11G also names 3 other places)")
        #expect(cell("Virgin Islands (U.S.)", others: ["St. John Island"]) == "811g.00 — Virgin Islands (U.S.) (11G also names St. John Island)")
    }

    #if !SWIFT_PACKAGE // reads the app's views' source
    @Test("The uncapped list and its CSV both carry the gloss")
    func listAndExport() throws {
        let sheet = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Analytics/ArchivalAllUnitsSheet.swift"),
            encoding: .utf8)
        #expect(sheet.contains("if let gloss = row.gloss"))
        // A spreadsheet of bare decimal numbers is the same problem one layer out from the screen, and one whose name leaves
        // out the other places is the same assertion the popover is there to stop. One function writes the cell for this table
        // and for the chart's own (row L209), and `theTableCell` holds its words.
        #expect(sheet.contains("rowCells: ranking.rows.map { row in") && sheet.contains("[ArchivalCounts.tableLabel(of: row), "))
        let view = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
            encoding: .utf8)
        #expect(view.contains("rowCells: ranking.rows.map { [ArchivalCounts.tableLabel(of: $0), "), """
            The chart shows what each number means, and the table saved from it had the number alone until row L209.
            """)
    }
    #endif

    // MARK: - The era contract as an OUTSIDE consumer sees it (#1204)

    /// The artifact's raw JSON, decoded the way a non-Swift consumer reads it.
    ///
    /// Deliberately NOT `DecimalClassLabelTable`: the app's decoder does not carry `coverage`, and
    /// the whole point of #1204 is what a consumer holding only the file can know. Reading it
    /// through the app's model would test the app, which was never the defect.
    private func rawArtifact() throws -> [String: Any] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/decimal-class-labels.json")
        let object = try JSONSerialization.jsonObject(with: try Data(contentsOf: url))
        return try #require(object as? [String: Any])
    }

    /// A hand composer that reads ONLY the JSON — the failing behaviour #1204 reports.
    ///
    /// This is the commercial-diplomacy run's move reproduced exactly: take `schedules[0]`, split
    /// the key, look the class digit up in `classes` and the rest in `countries`, and join them.
    /// It applies no era rule, because the artifact used to state none it could apply.
    private func composeIgnoringEra(_ key: String, _ artifact: [String: Any],
                                    scheduleId: String? = nil) -> String? {
        guard let schedules = artifact["schedules"] as? [[String: Any]] else { return nil }
        let match = schedules.first { schedule in
            guard let scheduleId else { return true }
            return schedule["id"] as? String == scheduleId
        }
        guard let table = match,
              let classes = table["classes"] as? [String: String],
              let countries = table["countries"] as? [String: String] else { return nil }
        let parts = key.split(separator: ".")
        let stem = parts.first.map(String.init) ?? key
        guard let digit = stem.first, let className = classes[String(digit)] else { return nil }
        let rest = stem.dropFirst().lowercased()
        var country: String?
        for length in [3, 2] where rest.count >= length && country == nil {
            country = countries[String(rest.prefix(length))]
        }
        guard let country else { return nil }
        // The suffix read as a SECOND country — the relations idiom the guide demonstrates with
        // `611.41: U.S.-U.K. relations`. A naive composer applies it wherever the suffix happens
        // to match a country number, which is how `.48` becomes "British Africa"; the schedule
        // says which classes have a second country (`relationsClasses`, and `pairClasses` since row
        // L209), but nothing in the file stops a consumer from reading one anywhere, and #1204's
        // report is that one did.
        if parts.count > 1, let second = countries[parts[1].lowercased()] {
            return "\(className) — \(country) and \(second)"
        }
        return "\(className) — \(country)"
    }

    /// The same composer, now applying what `coverage` states. This is the fix, exercised.
    private func composeUnderContract(_ key: String, year: Int,
                                      _ artifact: [String: Any]) -> String? {
        guard let coverage = artifact["coverage"] as? [String: Any],
              let spans = coverage["glossableYears"] as? [[String: Any]] else { return nil }
        // The contract is a date-to-table LOOKUP, not a date filter, which is why every span
        // carries a `scheduleId`. While the file held one schedule the two were the same thing.
        // They are not now: a consumer that gates on the year and then reads `schedules.first`
        // satisfies every in-span/out-of-span assertion and still answers a 1958 document out
        // of the pre-1950 country table, where 48 is British Africa rather than Poland.
        let governing = spans.first { span in
            guard let lo = span["startYear"] as? Int, let hi = span["endYear"] as? Int
            else { return false }
            return year >= lo && year <= hi
        }
        guard let scheduleId = governing?["scheduleId"] as? String else { return nil }
        return composeIgnoringEra(key, artifact, scheduleId: scheduleId)
    }

    /// The defect is real and reachable from the file alone — then the contract stops it.
    ///
    /// The FIRST expectation is the one that makes this test mean anything. #1204's own wording
    /// ("composing 411.48 with a 1958 date returns no gloss") was satisfied by the app with no fix: until row
    /// L209 the app refused class 4 of the 1910–49 schedule outright. A test
    /// written that way passed against the unfixed artifact and proved nothing. So this drives a
    /// hand composer instead — the actual failing consumer — and shows the wrong answer exists
    /// before showing it gone.
    ///
    /// ## What the contract means now that three schedules ship
    /// #1204 was written against a one-schedule file, where the contract could only be a date
    /// FILTER: in span, or no gloss. With 1950–59 and 1960–63 beside the original it is a
    /// date-to-table LOOKUP, and `411.48` is the key that shows the difference — country 48 is
    /// **British Africa** before the 1950 renumbering and **Poland** after it. A consumer that
    /// kept the filter reading passes #1204's own assertion for 1935, and hands a 1958 document
    /// a wrong country. The out-of-span case did not disappear; it moved to 1968, where the
    /// decimal file itself had been replaced by the subject-numeric system.
    @Test("A consumer composing straight from the file gets a wrong reading; the era contract withholds it")
    func eraContractStopsTheWrongGloss() throws {
        let artifact = try rawArtifact()

        // The hazard, demonstrated. If this ever returns nil the rest of the test is vacuous.
        let ungated = composeIgnoringEra("411.48", artifact)
        #expect(ungated == "Claims — United States and British Africa", """
            The wrong reading must still be reachable by ignoring the era, or this test would \
            pass against an artifact that had simply lost its class or country table. Got: \
            \(ungated ?? "nil")
            """)

        // Inside the first schedule's span the same key still composes, unchanged.
        #expect(composeUnderContract("411.48", year: 1935, artifact)
                    == "Claims — United States and British Africa",
                "the contract must gate on the year, not suppress the vocabulary")

        // 1958 is glossable and disagrees. This is the assertion the old filter reading could
        // not make: it is not that the key is withheld, but that it reads out of a different
        // table, and the difference is a country name a reader would take at face value.
        let inFiftyEight = composeUnderContract("411.48", year: 1958, artifact)
        #expect(inFiftyEight?.hasSuffix("United States and Poland") == true, """
            Country 48 is Poland from 1950. A consumer gating on the year and then reading \
            `schedules.first` answers "British Africa" here and looks correct. Got: \
            \(inFiftyEight ?? "nil")
            """)
        #expect(inFiftyEight != ungated, """
            The whole point of publishing `scheduleId` beside each span is that the two readings \
            differ. If they ever coincide this test has stopped exercising the lookup.
            """)

        // And outside every schedule there is still no gloss at all, at both ends.
        #expect(composeUnderContract("411.48", year: 1968, artifact) == nil, """
            The decimal file closes in 1963 — a 1968 document was filed under the \
            subject-numeric system, and no table here speaks for it.
            """)
        #expect(composeUnderContract("411.48", year: 1905, artifact) == nil,
                "the decimal file opens in 1910; nothing before it can be composed")
    }

    /// `coverage` must describe the schedules actually shipped, not a remembered list.
    @Test("The stated glossable years are exactly the shipped schedules' spans")
    func coverageMatchesTheShippedSchedules() throws {
        let artifact = try rawArtifact()
        let coverage = try #require(artifact["coverage"] as? [String: Any])
        let schedules = try #require(artifact["schedules"] as? [[String: Any]])
        let spans = try #require(coverage["glossableYears"] as? [[String: Any]])

        #expect(artifact["schemaVersion"] as? Int == 4, """
            The coverage block came with schema 2, the headings after a second country with 3, and the names of 1950 to 1963 with 4.
            """)
        #expect(coverage["keyOutsideGlossableYears"] as? String == "no-gloss", """
            The verdict is stated in a word so a consumer need not infer it. Changing the \
            spelling silently breaks every consumer branching on it.
            """)
        #expect(coverage["renumberedAt"] as? Int == 1950)

        // The clamp, published so a SPAN-gating consumer reproduces the app instead of
        // undercounting it. `file(_:citedIn:)` takes the earliest schedule's start as a floor and
        // reads a span from there, so the app DOES gloss a
        // volume covering 1861–1947; a consumer applying literal containment to `glossableYears`
        // refuses that volume, and the two then disagree about the era #828 exists for.
        let opensIn = try #require(coverage["decimalFileOpensIn"] as? Int)
        let earliest = try #require(schedules.compactMap { $0["startYear"] as? Int }.min())
        #expect(opensIn == earliest, """
            The published clamp must BE the app's floor, which is the earliest schedule's start \
            year — a constant that drifted from it would send a consumer somewhere the app does \
            not go.
            """)

        #expect(spans.count == schedules.count, """
            A schedule that shipped without a matching span would be glossable in fact and \
            ungovernable by the contract — the exact drift this block exists to prevent.
            """)
        for (span, schedule) in zip(spans, schedules) {
            #expect(span["scheduleId"] as? String == schedule["id"] as? String)
            #expect(span["startYear"] as? Int == schedule["startYear"] as? Int)
            #expect(span["endYear"] as? Int == schedule["endYear"] as? Int)
        }
    }

    /// The subject-numeric keys reach a label through the same single injection point, and read
    /// out of the edition that governs them.
    ///
    /// These keys are not a fringe of the class lens — measured, they are 1,362 leaves folding to
    /// 323 groups over 6,882 documents, and they dominate its later era bands — and every one of
    /// them rendered bare before #1211, because `DecimalClassLabelStore.gloss` refuses a key that
    /// opens with letters at two separate guards.
    @Test("A subject-numeric key reads out of the edition that governs it")
    func subjectNumericKeysReadFromTheirOwnEdition() throws {
        let table = try #require(SubjectNumericLabelStore.shared)

        // THE CASE THAT FORCES TWO SCHEDULES. The 1965 arrangement reused this designator for a
        // different subject and moved subversion to POL 23-7. POL carries about two thirds of the
        // corpus's subject-numeric documents, so a single merged table would mislabel the
        // most-cited category in the vocabulary.
        #expect(table.gloss(for: "POL 24", coveringYears: 1963...1963)
                    == "SUBVERSION. ESPIONAGE. SABOTAGE.")
        #expect(table.gloss(for: "POL 24", coveringYears: 1965...1968) == "SANCTIONS")

        // A span crossing the renumbering says nothing, exactly as the decimal table does across
        // 1950 — and this is the assertion that would fail first if the two schedules were ever
        // merged for coverage.
        #expect(table.gloss(for: "POL 24", coveringYears: 1963...1966) == nil, """
            1963 and 1964–1973 disagree about this designator, so a span holding both can only be \
            guessed at.
            """)

        // Outside the system entirely: the subject-numeric file opens in 1963 and these schedules
        // end in 1973.
        #expect(table.gloss(for: "POL 24", coveringYears: 1950...1955) == nil)
        #expect(table.gloss(for: "POL 24", coveringYears: 1975...1980) == nil)

        // The tail is NOT read, and a key carrying one still resolves to its group's subject —
        // the surface is what must print the rest, and the coverage note says so.
        #expect(table.gloss(for: "POL 27 VIET S", coveringYears: 1963...1963)
                    == "MILITARY OPERATIONS")
        #expect(table.coverage.note.contains("VIET S"), """
            The 90.4% of keys carrying a country tail is the caveat every surface owes a reader; \
            dropping it from the note would let a screen look complete while naming half the key.
            """)

        // AN ORGANIZATION FILE IS NOT A PRIMARY SUBJECT. `UN` has no outline in either handbook;
        // its file is arranged by the international-organizations instruction's list, under the
        // name the abbreviations appendix gives the prefix. Measured, reading that list lifted the
        // 1963 schedule from 5,727 to 6,091 of the corpus's 6,882 subject-numeric documents.
        #expect(table.gloss(for: "UN 6 CHICOM", coveringYears: 1963...1963)
                    == "United Nations — MEMBERSHIP. ASSOCIATION.")

        // AND THE GUARD ON IT. The list would fit these too, and both are real keys in the corpus:
        // `PSL 27 VIET S` is a one-character corruption of POL, and `NSSD 05-82` is a National
        // Security Study Directive, not a central-file class at all. Neither prefix is in the
        // handbook's abbreviations appendix, which is what refuses them.
        #expect(table.gloss(for: "PSL 27 VIET S", coveringYears: 1963...1963) == nil, """
            Without the appendix check this reads as whatever the administrative-subject list has \
            at 27, and looks like a finding rather than a corrupted key.
            """)
        #expect(table.gloss(for: "NSSD 05-82", coveringYears: 1963...1963) == nil)

        // A designator the outline carries and the list also carries must come from the OUTLINE.
        // `POL 6` is People. Biographic Data.; the list's 6 is Membership. Association.
        #expect(table.gloss(for: "POL 6", coveringYears: 1963...1963)?
                    .contains("Membership") == false)

        // THE COUNTRY ELEMENT, COMPOSED IN NARA'S FILING ORDER. A citation writes class, number,
        // country — `POL 27 VIET S` — while NARA files the records class, then country, then
        // number. The label follows the FILING, which is also the shape the decimal table's own
        // glosses take (`Mexico — Petroleum`), because there the two orders coincide.
        #expect(table.leafGloss(for: "POL 27 VIET S", coveringYears: 1963...1963)
                    == "Vietnam, South — MILITARY OPERATIONS")
        // The two spellings of one country read the same: the handbook prints `S VIET` and the
        // corpus writes `VIET S`, and 830 documents ride on them agreeing.
        #expect(table.leafGloss(for: "POL 27 S VIET", coveringYears: 1963...1963)
                    == table.leafGloss(for: "POL 27 VIET S", coveringYears: 1963...1963))
        // A key with no country element is not an omission — the handbooks keep general files for
        // each primary subject — so it reads as its subject alone.
        #expect(table.leafGloss(for: "POL 27", coveringYears: 1963...1963) == "MILITARY OPERATIONS")
        // And an organization file names the organization first, which is its filing level.
        #expect(table.leafGloss(for: "UN 6", coveringYears: 1963...1963)
                    == "United Nations — MEMBERSHIP. ASSOCIATION.")

        // And the injection point: the ranking hands the same reading to every surface that draws
        // a class row, which is what keeps one label source honest across two filing systems.
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(appBundledURL(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: url))
        let data = ArchivalCollectionsData.make(
            authority: [], usage: usage,
            coverage: ArchivalVolumeCoverage.map(from: entries))
        let rows = data.ranking(band: ArchivalEraBand.all[3], lens: .centralFileClasses,
                                weight: .documents, hidingUmbrella: false, limit: .max).rows
        #expect(rows.contains { CollectionKeying.isSubjectNumericClass($0.id) && $0.gloss != nil },
                "band 3's labelled rows are subject-numeric and must arrive through the ranking")
    }


    /// Each schedule ships the subjects that its manual was read well enough to state, and no others.
    ///
    /// Both later manuals also print an alphabetical INDEX that pairs a subject's name with a class reference
    /// (`Silk 8**.355`), which the subdivision-tree parser reads backwards: measured, 399 of 507 entries for 1950–59 and
    /// 205 of 311 for 1960–63 came out carrying a stray class reference, and `795.00` read as *Korea — Amusements
    /// 8\*\*.45*. So the parse of those two is refused whole. They shipped no subjects until row L215, which typed them
    /// from the manuals' pages (the owner's answer 1113).
    ///
    /// This is worth a test of its own because a wrong layer is INVISIBLE at every other surface: a key with no subject
    /// reads as its country, which is a correct answer, so a regression that shipped the index would show up as *better*
    /// coverage.
    @Test("The post-1950 schedules' subjects are the ones typed from the manuals' pages, and none is from their index (L215)")
    func laterSchedulesHaveTheTypedSubjectsAlone() throws {
        let artifact = try rawArtifact()
        let schedules = try #require(artifact["schedules"] as? [[String: Any]])
        #expect(schedules.count == 3, "1910–49, 1950–59, 1960–63")

        for schedule in schedules {
            let id = schedule["id"] as? String
            let subjects = try #require(schedule["subjects"] as? [String: [String: String]])
            let classes = try #require(schedule["classes"] as? [String: String])
            let countries = try #require(schedule["countries"] as? [String: String])
            let suffixes = subjects.values.reduce(0) { $0 + $1.count }

            // Every schedule states its classes and its countries, or it would not have shipped.
            #expect(classes.count >= 9, "\(id ?? "?") classes: \(classes.count)")
            #expect(countries.count >= 100, "\(id ?? "?") countries: \(countries.count)")

            if id == "1910-1949" {
                #expect(suffixes == 693, """
                    The subdivision tree the 1910–49 manual prints, unchanged by #1210. A drop \
                    here means the shared parse regressed while adding the later manuals.
                    """)
            } else {
                let editions = (schedule["editions"] as? [[String: Any]] ?? []).compactMap { $0["subjects"] as? [String: [String: String]] }
                let names = ([subjects] + editions).flatMap { $0.values.flatMap(\.values) }
                #expect(names.count == (id == "1950-1959" ? 191 : 169), "\(id ?? "?") has \(names.count) subjects, and not the ones typed for it")
                let marked = names.filter { $0.contains("*") || $0.contains(where: \.isNumber) }
                #expect(marked.isEmpty, """
                    \(marked.prefix(5)) carry a class reference, as the index's names do. It is being read as a \
                    subdivision table again, and the damage reads as a plausible gloss: Korea — Amusements 8**.45.
                    """)
                #expect(subjects["7"]?["00"] == "Political affairs", "what 795.00 is about")
            }
        }
    }

    /// Every year of the decimal file is either glossable or a recorded gap, and a gap carries
    /// the measurement that refused it.
    ///
    /// An omission that met every floor would be a schedule wrongly withheld, so the assertion is
    /// on the shortfall rather than on the presence of the row: recording the numbers is only
    /// worth anything if they actually explain the refusal.
    ///
    /// ## `notShipped` is empty today, and that is the claim being made
    /// It carried two rows while the 1950–59 and 1960–63 class tables were parsed short. Both are
    /// now read — the 1950–59 one off page geometry, because its `CLASSES OF RECORDS` block
    /// flattens two columns into unreadable text — so the refusal has nothing left to record. The
    /// test asserts the STRONGER thing an empty list has to earn: the shipped spans, on their
    /// own, tile 1910 through 1963 with no gap. An empty list beside an untiled span would be the
    /// silence #1204 is about, and only the tiling check can tell the two apart.
    @Test("Every year of the decimal file is glossable or a recorded gap, and a gap states its shortfall")
    func notShippedIsMeasuredAndComplete() throws {
        let artifact = try rawArtifact()
        let coverage = try #require(artifact["coverage"] as? [String: Any])
        let omissions = try #require(coverage["notShipped"] as? [[String: Any]])

        for omission in omissions {
            let parsed = try #require(omission["parsed"] as? [String: Int])
            let floors = try #require(omission["floors"] as? [String: Int])
            let short = ["classes", "subjects", "countries"].filter { axis in
                (parsed[axis] ?? 0) < (floors[axis] ?? 0)
            }
            // The shortfall is on CLASSES ALONE, and saying so is what makes the two numbers
            // legible. A mutation sweep transposed `parsed` and `floors` and a bare
            // "some axis falls short" assertion passed on the transposed data — countries read
            // 100 against 200 and subjects 20 against 507, so the row still looked refused while
            // every figure in it was the wrong way round.
            #expect(short == ["classes"], """
                \(omission["scheduleId"] ?? "?") must be refused on its class table and nothing \
                else — the country and subject tables clear their floors. Short on: \(short)
                """)
            // The floors are declared constants, identical for both refused schedules; the parsed
            // counts are this build's measurement and differ. Pinning both ways round is what
            // distinguishes them, because a transposition preserves neither.
            #expect(floors == ["classes": 10, "subjects": 20, "countries": 100],
                    "the declared floors moved — update the measurement, not just the assertion")
            #expect((parsed["classes"] ?? 0) < 10)
            #expect((parsed["subjects"] ?? 0) >= 20 && (parsed["countries"] ?? 0) >= 100,
                    "the non-class tables must still be the ones that pass, or the reason is stale")
            #expect((omission["reason"] as? String)?.isEmpty == false)
        }

        // Nothing between 1910 and 1963 is silently unaccounted for: every year is either
        // glossable or named as a gap. A year in neither list is the case a consumer cannot
        // reason about at all.
        let spans = try #require(coverage["glossableYears"] as? [[String: Any]])
        func span(_ row: [String: Any]) -> ClosedRange<Int>? {
            guard let lo = row["startYear"] as? Int, let hi = row["endYear"] as? Int, lo <= hi
            else { return nil }
            return lo...hi
        }
        func covered(_ year: Int) -> Bool {
            (spans + omissions).contains { span($0)?.contains(year) == true }
        }
        let uncovered = (1910...1963).filter { !covered($0) }
        #expect(uncovered.isEmpty, "years accounted for by neither a schedule nor a gap: \(uncovered)")

        // The stronger claim an empty `notShipped` has to earn. Without this the two states an
        // empty list can describe — nothing left to refuse, and the refusal stopped being
        // recorded — are indistinguishable from the file.
        if omissions.isEmpty {
            let glossable = (1910...1963).filter { year in
                spans.contains { span($0)?.contains(year) == true }
            }
            #expect(glossable.count == 54, """
                Nothing is refused, so the shipped schedules must themselves cover 1910–1963 \
                end to end. Covered years: \(glossable.count) of 54.
                """)
        }
    }

    // MARK: - The later schedules' class 3 and subject headings (L158)

    /// The keys L158 found read as places under the later schedules, each with the place it read as until then, and with what it has
    /// been called since row L215. The handbook of 1960 has no 310.2, which is 303 in it.
    ///
    /// Every key is one the source notes key in documents the schedule governs, on the index at version 79: `396.1-GE`
    /// in 884 of them, `320` in 857, `310.2` in 373, `394.31` in 252, `357.AB` in 166, `399.731` in 125, `601.6111` in
    /// 23, `603.4193` in 16, `501` in 4 and `602.0093` in 2.
    static let laterSchedulesNoPlace: [(key: String, years: ClosedRange<Int>, was: String, reads: String?)] = [
        ("396.1-GE", 1950...1959, "Philippines", "International conferences at Geneva"),
        ("396.1-GE", 1960...1963, "Philippines", "International conferences at Geneva"),
        ("320", 1950...1959, "South and Central America", "United Nations General Assembly"), ("310.2", 1960...1963, "Western Hemisphere", nil),
        ("357.AB", 1950...1959, "Norway", "United Nations Commission for India and Pakistan"),
        ("394.31", 1950...1959, "Japan", "General Agreement on Tariffs and Trade"), ("399.731", 1960...1963, "Samoa", "Law of the Sea"),
        ("601.6111", 1950...1959, "Outer Space", "Diplomatic representation of the Soviet Union in the United States"),
        ("601.6111", 1960...1963, "Outer Space", "Diplomatic representation of the Soviet Union in the United States"),
        ("602.0093", 1950...1959, "Antarctic", "Consular body in China"),
        ("603.4193", 1950...1959, "Arctic", "Representation of United States interests by Great Britain in China"),
        ("501", 1950...1959, "Outer Space", "Radio bulletin. Wireless bulletin"),
    ]

    /// Under the later schedules, a conference's file and a subject heading name no place (plan of record row L158; the
    /// owner's answer 703, decision 1109).
    ///
    /// Both later manuals, the Records Codification Manual of 1950 and the Records Classification Handbook of 1960–63,
    /// file class 3 by conference and organization, not by country: `310` is the United Nations, `320` its General
    /// Assembly, `357` the pacific settlement of disputes, and `39d` a conference on class d's subjects, so `396.1-GE`,
    /// the Geneva Conference of 1954, is a conference on class 6's. Read as a class and a country, as the table read
    /// every class from 3 to 9 until L158, `396` was the Philippines, `320` South and Central America, `310` the Western
    /// Hemisphere, `357` Norway, `394` Japan and `399` Samoa.
    ///
    /// In classes the manuals do arrange by country, they print a few numbers as subject headings, with the countries
    /// after the point. `601` is Diplomatic representation, so `601.6111` is the Soviet Union's in the United States,
    /// which the table read as class 6 and country 01, Outer Space. So `602`, Consular representation, read as the
    /// Antarctic, `603`, Representation of interests, as the Arctic, and the 1950 manual's `501`, General, as Outer
    /// Space. `400` is a subject heading too, a country's export trade, and names the exporter after its point
    /// (`exportTradeNamesTheExporter`). In classes 7 to 9 the same codes are
    /// places, and are still read as places: `702.022` is the Antarctic's territorial file (`frus1955-57v11`'s
    /// Antarctica chapter), `701.022` outer space's (`frus1958-60v02` d438) and `700.00` the World's.
    ///
    /// They had no name at all until row L215, which has the manuals' own for them.
    @Test("Under the later schedules, a conference's file and a subject heading have their own names, and no place's (L158, L215)")
    func laterSchedulesNameNoPlaceForAConferenceOrASubjectHeading() throws {
        let table = try table()
        for row in Self.laterSchedulesNoPlace {
            let gloss = table.gloss(for: row.key, coveringYears: row.years)
            #expect(gloss == row.reads, """
                \(row.key) over \(row.years) reads \(gloss ?? "nil"). Until L158 it read \(row.was), a place its \
                file is not about.
                """)
            let alternates = table.alternates(for: row.key, coveringYears: row.years)
            #expect(alternates.isEmpty, """
                \(row.key) over \(row.years) lists other places, \(alternates), beside a name that is no one place's.
                """)
        }

        // Where the same digits ARE a place, they are still read as one.
        #expect(table.gloss(for: "702.022", coveringYears: 1950...1959) == "Antarctic — Territory")
        #expect(table.gloss(for: "702.022", coveringYears: 1960...1963) == "Antarctic — Territory")
        #expect(table.gloss(for: "701.022", coveringYears: 1950...1959) == "Outer Space — Territory")
        #expect(table.gloss(for: "701.022", coveringYears: 1960...1963) == "Outer Space — Territory")
        #expect(table.gloss(for: "700.00", coveringYears: 1960...1963) == "The World — Political affairs")
        // And the classes the manuals arrange by country read as before: class 6 as a pair, class 7 by its country.
        #expect(table.gloss(for: "611.61", coveringYears: 1950...1959)
                    == "United States and Union of Soviet Socialist Republics")
        #expect(table.gloss(for: "751J.00", coveringYears: 1960...1963) == "Laos — Political affairs")
    }

    /// Every class under `400` that a source note or a footnote gives, with what it reads as (row L187, the owner's answer
    /// 934).
    ///
    /// Counted over index version 81: 38 source notes in the first fifteen classes, and 30 references of the footnotes',
    /// which add `400.129`, `.379`, `.549` and `.919`. The figures after the exporter's were read on the scans of both later
    /// manuals.
    static let exportTrade: [(key: String, years: ClosedRange<Int>, reads: String?)] = [
        ("400.0041", 1960...1963, "Trade relations"), ("400.0041", 1950...1959, nil),
        ("400.009", 1950...1959, "Export controls"),
        ("400.11", 1960...1963, "United States — Export trade"), ("400.116", 1950...1959, "United States — Export trade"),
        ("400.116", 1960...1963, "United States — Export trade"),
        ("400.117", 1950...1959, "United States — Export duties and subsidies"),
        ("400.118", 1950...1959, "United States — Arms traffic"), ("400.1183", 1950...1959, "United States — Arms traffic"),
        ("400.119", 1950...1959, "United States — Export controls"), ("400.119", 1960...1963, "United States — Export controls"),
        ("400.46D31", 1950...1959, "Bahrein Islands — Export trade"), ("400.46E9", 1950...1959, "Ceylon — Export controls"),
        ("400.509", 1950...1959, "Western Continental Europe — Export controls"),
        ("400.539", 1950...1959, "Portugal — Export controls"), ("400.56D9", 1950...1959, "Indonesia — Export controls"),
        ("400.62A9", 1950...1959, "Federal Republic of Germany — Export controls"),
        ("400.949", 1950...1959, "Japan — Export controls"),
        ("400.129", 1950...1959, "Mexico — Export controls"), ("400.379", 1950...1959, "Cuba — Export controls"),
        ("400.549", 1950...1959, "Switzerland — Export controls"), ("400.919", 1950...1959, "India — Export controls"),
    ]

    /// A file under `400` names its exporting country, which stands after the point, and never the importing side (the
    /// owner's answers 708 and 934).
    ///
    /// Both later manuals print `400.**`, "Export trade of country **", and note that in class 4 "the flow of trade is
    /// invariably toward the country first indicated". Until row L158 every such file read as *The World*, its `00`; from
    /// then until row L187 it had no name at all.
    @Test("A file under 400 names the country whose export trade it is, and its own measures over it (row L187)")
    func exportTradeNamesTheExporter() throws {
        let table = try table()
        for row in Self.exportTrade {
            #expect(table.gloss(for: row.key, coveringYears: row.years) == row.reads, "\(row.key) over \(row.years)")
        }
        // The exporter's code can be more than one place's, and the list beside the name is that code's.
        #expect(table.alternates(for: "400.379", coveringYears: 1950...1959) == ["Isle of Pines"])
        #expect(table.alternates(for: "400.119", coveringYears: 1950...1959).isEmpty)
        #expect(table.alternates(for: "400.009", coveringYears: 1950...1959).isEmpty,
                "the World's Universe stands beside no name")
        // A heading with no exporter has no name, and class 4 in the first schedule is Claims (row L209).
        #expect(table.gloss(for: "400", coveringYears: 1950...1959) == nil)
        #expect(table.gloss(for: "400.11", coveringYears: 1910...1949) == "The World and United States — Claims")
        // The rest of class 4 reads by its importing country and the exporting one (row L209).
        #expect(table.gloss(for: "411.4131", coveringYears: 1950...1959) == "United States and Great Britain")
    }

    /// Where a file's volumes reach both later schedules, the ranking of classes and Flows between files say what the two agree on
    /// (row L188), and there a file on export trade reads as it does under one of them.
    ///
    /// `400.119` is such a file over the whole series, and `400.116` in the era from 1948 to 1960. The two rows met here: one
    /// named these files by their exporter, and the other asked two manuals for the country before the point, which they lack.
    @Test("A file under 400 whose years reach both later schedules reads what the two agree on (rows L187 and L188)")
    func exportTradeUnderTwoManuals() throws {
        let table = try table(), both = 1950...1963
        #expect(table.gloss(for: "400.119", coveringYears: both) == "United States — Export controls")
        #expect(table.gloss(for: "400.116", coveringYears: 1958...1960) == "United States — Export trade")
        #expect(table.gloss(for: "400.1141", coveringYears: both) == "United States — Trade relations",
                "the handbook of 1960 alone reads the last two figures, so the number is its (row L215)")
        #expect(table.gloss(for: "400.009", coveringYears: both) == "Export controls", "every country's, so it names none")
        #expect(table.alternates(for: "400.379", coveringYears: both) == ["Isle of Pines"])
        #expect(table.alternates(for: "400.119", coveringYears: both).isEmpty)
        #expect(table.alternates(for: "400.009", coveringYears: both).isEmpty)
        // In the manual of 1910 to 1949 class 4 is claims, so a file whose years reach that one too stays a number.
        #expect(table.gloss(for: "400.119", coveringYears: 1948...1958) == nil)
    }

    /// The collection export's Sources & Archives block reads a class through the same table, over the years its
    /// group's documents were filed in (L54), so a conference's file and a subject heading print no place there either
    /// (L158), and their own names since row L215.
    @Test("A collection's Sources & Archives block names a conference's file and a subject heading as the table does (L158, L215)")
    func collectionClassReadingNamesNoPlaceUnderTheLaterSchedules() throws {
        let indexes = ArchivalIndexes(decimalClassLabels: try table())
        for row in Self.laterSchedulesNoPlace {
            let reading = CollectionGeneratedBlocks.classReading(row.key, filedIn: FileYears(row.years), indexes: indexes)
            #expect(reading == row.reads, "\(row.key) over \(row.years) prints \(reading ?? "nil"); it read \(row.was)")
        }
        #expect(CollectionGeneratedBlocks.classReading("702.022", filedIn: FileYears(1955...1957), indexes: indexes) == "Antarctic — Territory")
        // Each document has a say, by the year it was filed in: the letters were Berlin's in 1954, and Belgrade's in 1961.
        var years = FileYears(1961...1961)
        years.add(2, in: 1954...1954)
        #expect(CollectionGeneratedBlocks.classReading("396.1-BE", filedIn: years, indexes: indexes) == "International conferences at Berlin")
        #expect(CollectionGeneratedBlocks.classReading("974.7301", filedIn: FileYears(1956...1956), indexes: indexes) == "Egypt — Rivers and canals")
        #expect(CollectionGeneratedBlocks.classReading("974.7301", filedIn: FileYears(), indexes: indexes) == nil, "no year, no manual")
    }

    // MARK: - A head of 00 in a relations class (L158)

    /// The three citations whose head is 00 in a relations class and whose suffix is a country, each with the reading
    /// it had: `700.00` in `frus1938v01` d82 and `frus1948v04` d519, and `600.12` in `frus1958-60v03mSupp` d582, a
    /// memorandum of 1960 on the timing of a meeting of the UN Disarmament Commission.
    static let worldHeadWithASecondCountry: [(key: String, years: ClosedRange<Int>, was: String)] = [
        ("700.00", 1938...1938, "The World and The World"), ("700.00", 1948...1948, "The World and The World"),
        ("600.12", 1960...1960, "The World and Mexico"),
    ]

    /// A head of 00 in a relations class names no second country (plan of record row L158; the owner's answer 710).
    ///
    /// In a relations class, 7 under the 1910–1949 schedule and 6 under the later ones, a key names two countries,
    /// the second after the point. Code 00 is the World, so a head of 00 has no country to stand beside a second:
    /// `700.00` read as *The World and The World*, and `600.12`, very likely a shortened `600.0012`, the limitation of
    /// armaments, as *The World and Mexico*. Each now reads as its head does, *The World*, beside the head's own other
    /// names, and a collection's class reading prints the same. 00 after the point is still a country: 1,093
    /// citations in documents dated 1910 to 1963 read so, `711.00` as *United States and The World* among them.
    @Test("A head of 00 in a relations class names no second country (L158)")
    func aHeadOfTheWorldNamesNoSecondCountry() throws {
        let table = try table()
        let indexes = ArchivalIndexes(decimalClassLabels: table)
        for row in Self.worldHeadWithASecondCountry {
            let gloss = table.gloss(for: row.key, coveringYears: row.years)
            #expect(gloss == "The World", """
                \(row.key) over \(row.years) reads \(gloss ?? "nil"). Until L158 it read \(row.was): the World has \
                no second country to stand beside.
                """)
            let reading = CollectionGeneratedBlocks.classReading(row.key, filedIn: FileYears(row.years), indexes: indexes)
            #expect(reading == "The World",
                    "\(row.key) over \(row.years) prints \(reading ?? "nil"); it read \(row.was)")
        }
        #expect(table.alternates(for: "700.00", coveringYears: 1948...1948).isEmpty)
        #expect(table.alternates(for: "600.12", coveringYears: 1960...1960) == ["Universe"], """
            The other names are the head's code's, as they are for `600` itself (the owner's answer 709).
            """)

        // 00 after the point is still the second country.
        #expect(table.gloss(for: "711.00", coveringYears: 1910...1949) == "United States and The World")
        #expect(table.gloss(for: "740.00", coveringYears: 1910...1949) == "Europe and The World")
        #expect(table.gloss(for: "611.00", coveringYears: 1950...1959) == "United States and The World")
        #expect(table.gloss(for: "611.00", coveringYears: 1960...1963) == "United States and The World")
    }
}

// MARK: - PrimarySubjectFileLabelTests

/// What a file under the primary subject alone reads as (index version 69).
///
/// Until version 69 every Subject-Numeric key had a subject number, and the label table read a key
/// as its subject and its country. A citation that prints no number stores a class now (`POL
/// US-USSR`), its family is its head (`POL`), and the table has no subject to give either.
///
/// Version history:
///   1.0 — index version 69
@Suite("Archival analytics — files with no subject number (index version 69)")
struct PrimarySubjectFileLabelTests {

    @Test("A head with no number reads as what it is, in any years")
    func aHeadReadsAsFilesWithNoSubjectNumber() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        let phrase = "Files with no subject number"
        for head in ["POL", "AID (US)", "INCO-WOOL", "DEF (MLF)", "E", "FT"] {
            #expect(table.gloss(for: head, coveringYears: 1963...1963) == phrase, "\(head)")
        }
        // The phrase states the key's form, which no edition changes: a span that straddles the
        // two schedules, where a numbered key says nothing, still has it.
        #expect(table.gloss(for: "POL", coveringYears: 1963...1966) == phrase)
        #expect(table.gloss(for: "POL 24", coveringYears: 1963...1966) == nil)
        // A file is not a family: `gloss` names groups, and `POL US-USSR` is a leaf of `POL`.
        #expect(table.gloss(for: "POL US-USSR", coveringYears: 1963...1963) == nil)
        // A numbered family reads as it did.
        #expect(table.gloss(for: "POL 27", coveringYears: 1963...1963) == "MILITARY OPERATIONS")
        #expect(table.gloss(for: "AID (US) 15-4 UAR", coveringYears: 1963...1963)
                    == table.gloss(for: "AID (US) 15-4", coveringYears: 1963...1963))
    }

    @Test("A file with no number reads as its country alone, and a head as nothing")
    func aFileReadsAsItsArea() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        #expect(table.leafGloss(for: "POL US-USSR", coveringYears: 1963...1963)
                    == "United States and Union of Soviet Socialist Republics")
        #expect(table.leafGloss(for: "POL INDIA-PAK", coveringYears: 1965...1968) == "India and Pakistan")
        #expect(table.leafGloss(for: "POL GER W-US", coveringYears: 1965...1968)
                    == "West Germany and United States")
        // The country and nothing after it: there is no subject to add.
        #expect(table.leafGloss(for: "POL US-USSR", coveringYears: 1963...1963)?.contains(" — ") == false)
        // A head cited alone has neither country nor subject.
        #expect(table.leafGloss(for: "DEF (MLF)", coveringYears: 1965...1968) == nil)
        // A span reaching both editions reads the country, which the two list alike (A16,
        // decision 68); until A16 it said nothing, as a span outside the file still does.
        #expect(table.leafGloss(for: "POL US-USSR", coveringYears: 1963...1966)
                    == "United States and Union of Soviet Socialist Republics")
        #expect(table.leafGloss(for: "POL US-USSR", coveringYears: 1975...1980) == nil)
        // The division is the kit's, so the lookup is cut where the fold is.
        #expect(SubjectNumericLabelTable.tail(of: "POL US-USSR") == "US-USSR")
        #expect(SubjectNumericLabelTable.tail(of: "INCO-WOOL 17 US-JAPAN") == "US-JAPAN")
        #expect(SubjectNumericLabelTable.split("POL US-USSR") == nil)
        #expect(SubjectNumericLabelTable.split("INCO-WOOL 17 US-JAPAN")?.designator == "17")
    }

    /// A numbered key of a category with no outline is read through the organization branch,
    /// under the name the handbook's abbreviations appendix gives the prefix. A file with no
    /// number takes no such name. It was found on an iPhone: `AID` had no outline under
    /// 1964–1973 and its appendix entry was a piece of another line, so the row for
    /// frus1969-76ve07/d110's file read "programs in Spanish speaking countries). Aeronautics —
    /// India". The table has had `AID`'s outline for that schedule since #1644; the rule stands,
    /// and is held here on `NATO`.
    @Test("A file with no number takes no organization's name before its country")
    func aFileWithNoNumberTakesNoOrganizationsName() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        #expect(table.leafGloss(for: "AID (US) INDIA", coveringYears: 1965...1968) == "India")
        // The rule on a real organization, whose name the table has right. No file of the corpus
        // cites NATO without a number: the first key is constructed.
        #expect(table.leafGloss(for: "NATO US", coveringYears: 1965...1968) == "United States")
        // The control: with a number, the organization is named first, as it was.
        let numbered = try #require(table.leafGloss(for: "NATO 3 US", coveringYears: 1965...1968))
        #expect(numbered.hasPrefix("North Atlantic Treaty Organization — United States"), "got \(numbered)")
    }

    @Test("A post in parentheses is not read as a second country")
    func aPostIsNotASecondParty() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        #expect(SubjectNumericLabelTable.tail(of: "DEF 18-3 USSR (MO)") == "USSR")
        #expect(SubjectNumericLabelTable.tail(of: "DEF 18-3 SWITZ (GE)") == "SWITZ")
        // Moscow is in the USSR: the file reads as the USSR's.
        let moscow = try #require(table.leafGloss(for: "DEF 18-3 USSR (MO)", coveringYears: 1963...1963))
        #expect(moscow == table.leafGloss(for: "DEF 18-3 USSR", coveringYears: 1963...1963))
        #expect(moscow == "Union of Soviet Socialist Republics — Organizations & Conferences")
        // `(GE)` is Geneva. Read as part of the country element it is two tokens, and the table
        // holds `GER`: the file must not read as Switzerland and Germany.
        let geneva = table.leafGloss(for: "DEF 18-3 SWITZ (GE)", coveringYears: 1963...1963)
        #expect(geneva == table.leafGloss(for: "DEF 18-3 SWITZ", coveringYears: 1963...1963))
        #expect(geneva?.contains("Germany") != true, "got \(geneva ?? "nil")")
    }

    @Test("Over the shipped corpus, the files with no number are one family under their category")
    func theShippedRankingHoldsTheFamily() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(appBundledURL(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let data = ArchivalCollectionsData.make(
            authority: [], usage: usage, coverage: ArchivalVolumeCoverage.map(from: entries))
        // 1961–1968 is where the Subject-Numeric File's first years are.
        let rows = data.ranking(band: ArchivalEraBand.all[2], lens: .centralFileClasses, weight: .documents,
                                hidingUmbrella: false, limit: .max).rows
        let family = try #require(rows.first { $0.id == "POL" }, "no POL family in the 1961–1968 band")
        #expect(family.gloss == "Files with no subject number")
        #expect(family.isFamily)
        // 1,242 documents over the whole series on the index regenerated for version 69; most of
        // them in this band.
        #expect(family.value > 500, "the POL family counts \(family.value) documents")
        // Its leaves are files, each with a country and no number, and they add up to the row.
        #expect(family.leaves.count > 50, "\(family.leaves.count) leaves")
        #expect(family.leaves.allSatisfy { CollectionKeying.subjectNumericParts(of: $0.key)?.number == nil })
        #expect(family.leaves.allSatisfy { CollectionKeying.subjectNumericGroup($0.key) == "POL" })
        #expect(family.leaves.reduce(0) { $0 + $1.documents } == family.value)
        #expect(family.leaves.contains { $0.key == "POL US-USSR" })
        // And no numbered POL file is in it: `POL 27` is its own row, as it was.
        #expect(rows.contains { $0.id == "POL 27" })
        #expect(!family.leaves.contains { $0.key.hasPrefix("POL 27") })
        // No row of the ranking is a file with no number: each is in its family.
        let strays = rows.filter {
            guard let parts = CollectionKeying.subjectNumericParts(of: $0.id) else { return false }
            return parts.number == nil && parts.group != $0.id
        }
        #expect(strays.isEmpty, "ranked as rows of their own: \(strays.map(\.id))")
    }
}

// MARK: - SubjectNumericStraddleLabelTests

/// A span reaching both handbooks, and one running past the file's close (A16, #1691's third line:
/// the owner's decision 68 of 2026-10-19, and the ceiling decision of 2026-10-20).
///
/// Measured on the shipped usage index and manifest on 2026-10-20, through the same model the
/// ranking test below drives: in the 1961–1968 era 1,165 of 1,461 subject-numeric files were bare
/// because their family's volumes cross 1963 and 1964 (`POL 27`'s span 1961–1969), and in
/// 1969–1976 557 of 753 because theirs run past 1973 (`POL 27`'s 1968–1975). Under the rule
/// 1,402 and 706 read in words.
///
/// Version history:
///   1.0 — 2026-10-20 (A16)
@Suite("Archival analytics — a span across the two handbooks, and past 1973 (A16)")
struct SubjectNumericStraddleLabelTests {

    @Test("A span crossing 1963 and 1964 reads what both editions print alike")
    func aStraddlingSpanReadsWhereTheEditionsAgree() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        let straddle = 1961...1969   // `POL 27`'s citing volumes in the 1961–1968 era
        #expect(table.editions(coveringYears: straddle).map(\.id) == ["1963", "1964-1973"])

        // THE SUBJECT WHERE THE WORDS MATCH, in the later edition's spelling.
        #expect(table.gloss(for: "POL 27", coveringYears: straddle) == "MILITARY OPERATIONS")
        #expect(table.gloss(for: "POL 27-14", coveringYears: straddle) == "Truce. Cease-Fire. Armistice.")
        #expect(table.gloss(for: "POL 7", coveringYears: straddle) == "VISITS. MEETINGS.")
        // AND NOTHING WHERE THEY DIFFER: the cases the two schedules exist for.
        #expect(table.gloss(for: "POL 24", coveringYears: straddle) == nil,
                "SUBVERSION. ESPIONAGE. SABOTAGE. against SANCTIONS")
        #expect(table.gloss(for: "POL 23", coveringYears: straddle) == nil,
                "INTERNAL SECURITY against INTERNAL SECURITY. COUNTER-INSURGENCY.")
        #expect(table.gloss(for: "SOC 14-1", coveringYears: straddle) == nil,
                "Discrimination. Protection of Minorities. against General Policy.")
        // The same words through a space the scan broke or a letter it misread: `AV 15` is
        // `NON -SCHEDULED OPERATIONS` in 1963 and `NON-SCHEDULED OPERATIONS` in 1964–1973.
        #expect(table.gloss(for: "AV 15", coveringYears: straddle) == "NON-SCHEDULED OPERATIONS")
        #expect(SubjectNumericLabelTable.sameWords("NON -SCHEDULED OPERATIONS", "NON-SCHEDULED OPERATIONS"))
        #expect(SubjectNumericLabelTable.sameWords("Truce. Cease-Fire. Armistice.", "truce cease-fire armistice"))
        #expect(!SubjectNumericLabelTable.sameWords("MEETINGS", "MEETINGS. SESSIONS."))
        #expect(!SubjectNumericLabelTable.sameWords("LAWS", "LAW"))

        // THE COUNTRY ALWAYS, and the subject only where it matches.
        #expect(table.leafGloss(for: "POL 27 VIET S", coveringYears: straddle)
                    == "Vietnam, South — MILITARY OPERATIONS")
        #expect(table.leafGloss(for: "POL 24 VIET S", coveringYears: straddle) == "Vietnam, South")
        #expect(table.leafGloss(for: "POL 23 VIET S", coveringYears: straddle) == "Vietnam, South")
        #expect(table.leafGloss(for: "POL 27", coveringYears: straddle) == "MILITARY OPERATIONS")
        #expect(table.leafGloss(for: "POL 24", coveringYears: straddle) == nil)
        // An organization file: the list's 6 reads alike in both editions and its 3 does not.
        #expect(table.gloss(for: "UN 6 CHICOM", coveringYears: straddle)
                    == "United Nations — MEMBERSHIP. ASSOCIATION.")
        #expect(table.leafGloss(for: "UN 6 CHICOM", coveringYears: straddle)
                    == "United Nations — China (Communist) — MEMBERSHIP. ASSOCIATION.")
        #expect(table.gloss(for: "NATO 3", coveringYears: straddle) == nil, "MEETINGS against MEETINGS. SESSIONS.")
        #expect(table.leafGloss(for: "NATO 3 LUX", coveringYears: straddle)
                    == "North Atlantic Treaty Organization — Luxembourg")
        // A file with no number does not depend on the edition.
        #expect(table.gloss(for: "POL", coveringYears: straddle) == "Files with no subject number")
        #expect(table.leafGloss(for: "POL US-USSR", coveringYears: straddle)
                    == "United States and Union of Soviet Socialist Republics")
        // A span inside one edition reads as it did.
        #expect(table.gloss(for: "POL 24", coveringYears: 1963...1963) == "SUBVERSION. ESPIONAGE. SABOTAGE.")
        #expect(table.gloss(for: "POL 24", coveringYears: 1965...1968) == "SANCTIONS")
        #expect(table.leafGloss(for: "POL 24 VIET S", coveringYears: 1965...1968) == "Vietnam, South — SANCTIONS")
    }

    @Test("A span running past 1973 reads from the last edition, as one opening before 1963 reads from the first")
    func aSpanPastTheFileReadsFromTheLastEdition() throws {
        let table = try #require(SubjectNumericLabelStore.shared)
        #expect(table.systemClosesIn == 1973)
        #expect(table.editions(coveringYears: 1968...1975).map(\.id) == ["1964-1973"],
                "`POL 27`'s citing volumes in the 1969–1976 era")
        #expect(table.gloss(for: "POL 24", coveringYears: 1968...1975) == "SANCTIONS")
        #expect(table.gloss(for: "POL 23", coveringYears: 1969...1977)
                    == "INTERNAL SECURITY. COUNTER-INSURGENCY.")
        #expect(table.leafGloss(for: "POL 27 VIET S", coveringYears: 1969...1977)
                    == "Vietnam, South — MILITARY OPERATIONS")
        // Wholly after the file: nothing, as before.
        #expect(table.editions(coveringYears: 1975...1980).isEmpty)
        #expect(table.gloss(for: "POL 24", coveringYears: 1975...1980) == nil)
        #expect(table.leafGloss(for: "POL 27 VIET S", coveringYears: 1975...1980) == nil)
        // Wholly before it: nothing; opening before it: the first edition, as before.
        #expect(table.editions(coveringYears: 1950...1955).isEmpty)
        #expect(table.gloss(for: "POL 24", coveringYears: 1958...1963) == "SUBVERSION. ESPIONAGE. SABOTAGE.")
        // Both clamps at once: a span from before the file to after it reaches both editions.
        #expect(table.editions(coveringYears: 1960...1977).map(\.id) == ["1963", "1964-1973"])
        #expect(table.gloss(for: "POL 27", coveringYears: 1960...1977) == "MILITARY OPERATIONS")
        #expect(table.gloss(for: "POL 24", coveringYears: 1960...1977) == nil)
    }

    @Test("Over the shipped corpus, the 1961–1968 and 1969–1976 eras' families and files read in words")
    func theShippedRankingLabelsStraddlingFamilies() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(appBundledURL(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let data = ArchivalCollectionsData.make(
            authority: [], usage: usage, coverage: ArchivalVolumeCoverage.map(from: entries))

        // 1961–1968: `POL 27`'s volumes span 1961–1969, across the editions.
        let sixties = data.ranking(band: ArchivalEraBand.all[2], lens: .centralFileClasses,
                                   weight: .documents, hidingUmbrella: false, limit: .max).rows
        let operations = try #require(sixties.first { $0.id == "POL 27" })
        #expect(operations.gloss == "MILITARY OPERATIONS")
        let south = try #require(operations.leaves.first { $0.key == "POL 27 VIET S" })
        #expect(south.gloss == "Vietnam, South — MILITARY OPERATIONS")
        // `POL 23`'s volumes span the editions too, and the editions differ on it: the family
        // stays bare and its files read their country alone.
        let security = try #require(sixties.first { $0.id == "POL 23" })
        #expect(security.gloss == nil)
        #expect(security.leaves.contains { $0.key == "POL 23 VIET S" && $0.gloss == "Vietnam, South" })
        let sixtiesLeaves = sixties.filter { CollectionKeying.isSubjectNumericClass($0.id) }.flatMap(\.leaves)
        let sixtiesLabelled = sixtiesLeaves.filter { $0.gloss != nil }.count
        #expect(sixtiesLeaves.count > 1_300 && sixtiesLabelled > 1_300, """
            \(sixtiesLabelled) of \(sixtiesLeaves.count) files read in words in 1961–1968; 1,402 of \
            1,461 were modelled, and at most 296 could before A16
            """)

        // 1969–1976: `POL 27`'s volumes span 1968–1975, past the file's close.
        let seventies = data.ranking(band: ArchivalEraBand.all[3], lens: .centralFileClasses,
                                     weight: .documents, hidingUmbrella: false, limit: .max).rows
        let later = try #require(seventies.first { $0.id == "POL 27" })
        #expect(later.gloss == "MILITARY OPERATIONS")
        #expect(later.leaves.contains { $0.key == "POL 27 VIET S" && $0.gloss == "Vietnam, South — MILITARY OPERATIONS" })
        let seventiesLeaves = seventies.filter { CollectionKeying.isSubjectNumericClass($0.id) }.flatMap(\.leaves)
        let seventiesLabelled = seventiesLeaves.filter { $0.gloss != nil }.count
        #expect(seventiesLeaves.count > 650 && seventiesLabelled > 650, """
            \(seventiesLabelled) of \(seventiesLeaves.count) files read in words in 1969–1976; 706 of \
            753 were modelled, and at most 196 could before A16
            """)
    }
}
