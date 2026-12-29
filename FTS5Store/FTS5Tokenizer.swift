// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

// MARK: - Porter Stemmer
//
// Reference: M.F. Porter, "An Algorithm for Suffix Stripping", Program 14(3) 1980.
// https://tartarus.org/martin/PorterStemmer/
//
// The Porter stemmer reduces English words to their stem form so that morphological
// variants of a query term match the same index entries. For example:
//   "negotiations" → "negoti"
//   "negotiated"   → "negoti"
//   "negotiate"    → "negoti"
//
// ## Role of this stemmer (since the Session 2026-06-09 redesign)
//
// Index- and query-side stemming is performed by SQLite's built-in
// `porter unicode61` FTS5 tokenizer — no application-layer stemming touches the
// text that reaches the database in either direction.
//
// This Swift implementation remains for one job: **finding, in a document's text, the
// words that a search found**. The index can say which documents hold a stem and at
// which word, but a result's passage, the concordance and Collocates need the text around it,
// so `KeywordMatcher` reads the text again and stems its words here, after the search returns.
//
// ## It gives SQLite's answer, for every word (row L185)
//
// Until 2026-12-28 this was a version of its own, and differed. Its measure counted a vowel at
// the end of what it measured, where Porter's counts a vowel only with the consonant after it; and
// where the longest ending a word has couldn't be taken off, it went on to a shorter one. So it cut too
// much: "statement" became "state", and a search for one lined up and highlighted the other. It gave
// 3,520 of the 337,565 different words in FRUS another stem than the index has.
//
// It's now `fts5_tokenize.c`'s own rules, step by step. Two of them aren't in the 1980 paper: *-logi*
// becomes *-log*, and *-bli* becomes *-ble* whatever stands before it. `PorterStemmerParityTests` asks
// SQLite's tokenizer the same questions, so a change to either shows.

/// Reduces an English word to its Porter stem, as SQLite's `porter` tokenizer does.
///
/// Input is a word as the tokenizer hands it over: lowercased, with its accents taken off.
///
/// Version history:
///   1.0 — Session 03: initial implementation
///   2.0 — 2026-12-28 (row L185): SQLite's own rules, so that a word has the stem the index holds it by; it reads bytes, as
///          SQLite does, and takes about a tenth of the time
public struct PorterStemmer {

    private init() {}

    /// The stem of `word`: the term the index holds it by.
    public static func stem(_ word: String) -> String {
        var letters = Array(word.utf8)
        stem(&letters)
        return String(decoding: letters, as: UTF8.self)
    }

    /// Reduces `word`, a word's UTF-8 bytes, to its stem where it stands.
    private static func stem(_ word: inout [UInt8]) {
        // SQLite passes a word this short or this long on as it is.
        guard (3...64).contains(word.count) else { return }
        step1a(&word)
        step1b(&word)
        if word.last == y, holdsVowel(word, upTo: word.count - 1) { word[word.count - 1] = UInt8(ascii: "i") }
        apply(step2, to: &word, measureOver: 0)
        apply(step3, to: &word, measureOver: 0)
        apply(step4, to: &word, measureOver: 1)
        step5(&word)
    }

    // MARK: - The conditions

    private static let e = UInt8(ascii: "e"), l = UInt8(ascii: "l"), s = UInt8(ascii: "s"), t = UInt8(ascii: "t"),
                       y = UInt8(ascii: "y"), z = UInt8(ascii: "z")

    /// Whether `letter` is *a*, *e*, *i*, *o* or *u*.
    private static func isVowel(_ letter: UInt8) -> Bool {
        letter == UInt8(ascii: "a") || letter == e || letter == UInt8(ascii: "i") || letter == UInt8(ascii: "o")
            || letter == UInt8(ascii: "u")
    }

    /// Whether `letter` is a consonant where it stands: any that's no vowel, but for a *y* that follows a consonant.
    private static func isConsonant(_ letter: UInt8, afterConsonant: Bool) -> Bool {
        letter == y ? !afterConsonant : !isVowel(letter)
    }

    /// The measure of the first `count` letters of `word`: how many times a run of vowels has a consonant after it.
    private static func measure(_ word: [UInt8], upTo count: Int) -> Int {
        var measure = 0, afterConsonant = false, afterVowel = false
        for letter in word[..<count] {
            let isConsonant = isConsonant(letter, afterConsonant: afterConsonant)
            if isConsonant, afterVowel { measure += 1 }
            afterConsonant = isConsonant
            afterVowel = !isConsonant
        }
        return measure
    }

    /// Whether the first `count` letters of `word` hold a vowel, as a *y* is anywhere but at the start.
    private static func holdsVowel(_ word: [UInt8], upTo count: Int) -> Bool {
        word[..<count].indices.contains { isVowel(word[$0]) || ($0 > 0 && word[$0] == y) }
    }

    /// Whether the first `count` letters of `word` end in a consonant, a vowel and a consonant, the last of them not *w*, *x* or
    /// *y*: *hop*, which takes back the *e* that *hoping* lost.
    private static func endsInShortSyllable(_ word: [UInt8], upTo count: Int) -> Bool {
        guard count > 2 else { return false }
        let last = word[count - 1]
        guard last != UInt8(ascii: "w"), last != UInt8(ascii: "x"), last != y else { return false }
        // Whether each of the last three is a consonant, which a *y* leaves to the letters before it.
        var kinds = (false, false, false)
        for letter in word[..<count] { kinds = (kinds.1, kinds.2, isConsonant(letter, afterConsonant: kinds.2)) }
        return kinds == (true, false, true)
    }

    // MARK: - The steps

    /// Plurals: *caresses* to *caress*, *ponies* to *poni*, *cats* to *cat*.
    private static func step1a(_ word: inout [UInt8]) {
        let count = word.count
        guard word[count - 1] == s else { return }
        if word[count - 2] == e {
            let isSses = count > 4 && word[count - 4] == s && word[count - 3] == s
            let isIes = count > 3 && word[count - 3] == UInt8(ascii: "i")
            word.removeLast(isSses || isIes ? 2 : 1)
        } else if word[count - 2] != s {
            word.removeLast()
        }
    }

    /// *-eed*, *-ed* and *-ing*: *agreed* to *agree*, *plastered* to *plaster*, *hopping* to *hop*, *filing* to *file*.
    private static func step1b(_ word: inout [UInt8]) {
        if ends(word, in: "eed") {
            if measure(word, upTo: word.count - 3) > 0 { word.removeLast() }
            return
        }
        let ending = ends(word, in: "ed") ? 2 : ends(word, in: "ing") ? 3 : 0
        guard ending > 0, holdsVowel(word, upTo: word.count - ending) else { return }
        word.removeLast(ending)
        let count = word.count
        if ends(word, in: "at") || ends(word, in: "bl") || ends(word, in: "iz") {
            word.append(e)
        } else if count > 1, let last = word.last, last == word[count - 2], !isVowel(last), last != l, last != s, last != z {
            word.removeLast()
        } else if measure(word, upTo: count) == 1, endsInShortSyllable(word, upTo: count) {
            word.append(e)
        }
    }

    /// Takes the ending of `step` that `word` has, if what stands before it has a measure over `least`.
    private static func apply(_ step: [[Ending]], to word: inout [UInt8], measureOver least: Int) {
        let count = word.count
        guard count > 1, let ending = step[Int(word[count - 2])].first(where: { ends(word, in: $0.letters) }) else { return }
        let before = count - ending.letters.count
        guard ending.after.isEmpty || ending.after.contains(word[before - 1]), measure(word, upTo: before) > least
        else { return }
        word.replaceSubrange(before..., with: ending.becomes)
    }

    /// A last *e*, and one of a last two *l*s: *probate* to *probat*, *rate* as it is, *controll* to *control*.
    private static func step5(_ word: inout [UInt8]) {
        if word.last == e {
            let before = word.count - 1, measure = measure(word, upTo: before)
            if measure > 1 || (measure == 1 && !endsInShortSyllable(word, upTo: before)) { word.removeLast() }
        }
        let count = word.count
        if count > 1, word[count - 1] == l, word[count - 2] == l, measure(word, upTo: count - 1) > 1 { word.removeLast() }
    }

    // MARK: - The endings

    /// An ending that a step takes off or changes.
    private struct Ending: Sendable {
        /// The ending.
        let letters: [UInt8]
        /// What stands in its place.
        let becomes: [UInt8]
        /// The letters one of which must stand before it, or none where any may.
        let after: [UInt8]
    }

    private static let step2 = endings([
        ("ational", "ate"), ("tional", "tion"), ("enci", "ence"), ("anci", "ance"), ("izer", "ize"), ("logi", "log"),
        ("bli", "ble"), ("alli", "al"), ("entli", "ent"), ("eli", "e"), ("ousli", "ous"), ("ization", "ize"),
        ("ation", "ate"), ("ator", "ate"), ("alism", "al"), ("iveness", "ive"), ("fulness", "ful"), ("ousness", "ous"),
        ("aliti", "al"), ("iviti", "ive"), ("biliti", "ble"),
    ])

    private static let step3 = endings([
        ("ical", "ic"), ("ness", ""), ("icate", "ic"), ("iciti", "ic"), ("ful", ""), ("ative", ""), ("alize", "al"),
    ])

    private static let step4 = endings([
        ("al", ""), ("ance", ""), ("ence", ""), ("er", ""), ("ic", ""), ("able", ""), ("ible", ""), ("ant", ""),
        ("ement", ""), ("ment", ""), ("ent", ""), ("ion", ""), ("ou", ""), ("ism", ""), ("ate", ""), ("iti", ""),
        ("ous", ""), ("ive", ""), ("ize", ""),
    ])

    /// A step's endings, listed by the last letter but one of each, by which SQLite looks them up. The first that a word has is
    /// the one that counts, whether or not its condition holds: *element* ends in *-ement*, which it keeps, and so never
    /// loses its *-ment*.
    private static func endings(_ pairs: [(letters: String, becomes: String)]) -> [[Ending]] {
        var byLetter = [[Ending]](repeating: [], count: 256)
        for (letters, becomes) in pairs {
            let ending = Ending(letters: Array(letters.utf8), becomes: Array(becomes.utf8), after: letters == "ion" ? [s, t] : [])
            byLetter[Int(ending.letters[ending.letters.count - 2])].append(ending)
        }
        return byLetter
    }

    /// Whether `word` ends in `ending`, with something before it.
    private static func ends(_ word: [UInt8], in ending: [UInt8]) -> Bool {
        guard word.count > ending.count else { return false }
        let start = word.count - ending.count
        return ending.indices.allSatisfy { word[start + $0] == ending[$0] }
    }

    private static func ends(_ word: [UInt8], in ending: StaticString) -> Bool {
        let length = ending.utf8CodeUnitCount
        guard word.count > length else { return false }
        let start = word.count - length
        return (0..<length).allSatisfy { word[start + $0] == ending.utf8Start[$0] }
    }
}
