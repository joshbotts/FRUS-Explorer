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
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - CloudWordSearch

/// What a word of a cloud is searched for and charted as (row L194, the owner's answers 1017 and 1024).
///
/// A cloud counts a word under its base form: *said* counts as *say*, and *people* as *person*. The search index keeps a word's
/// regular endings together, *says* and *saying* with *say*, but it keeps *said* apart. So a search for the cloud's own word
/// missed much of what the cloud had counted. In a working corpus of 282 documents on the Berlin airlift the cloud counts *say*
/// in 164 of them, and a search for *say* found 109. This gives the search every form that the cloud counts: **say OR said**.
///
/// A name is the other way about. A cloud of people, places or organizations counts names as they're printed, and a name of
/// several words was searched as words that need only be in the same document: *West Berlin* found 176 documents where the
/// cloud counts 82. It goes in quotation marks.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public enum CloudWordSearch {

    /// The query that finds what a cloud counts under a word, in the syntax that Search and Corpus Analytics both read.
    ///
    /// - Parameters:
    ///   - term: The word, as the cloud lists it.
    ///   - lens: The cloud's lens. One of names counts them as printed, and no other form.
    ///   - countsBaseForms: Whether the cloud counted words under their base forms. On a device whose language analysis has no
    ///     dictionary forms it counts them as printed, and *said* is a word of its own there.
    /// - Returns: The query: *say OR said*, *"West Berlin"*, or the word itself.
    public static func query(for term: String, lens: WordCloudLens, countsBaseForms: Bool = true) -> String {
        if term.contains(where: \.isWhitespace) {
            return "\"\(term.replacingOccurrences(of: "\"", with: " "))\""
        }
        guard !lens.isEntity, countsBaseForms, let others = otherForms[term.lowercased()] else { return term }
        return ([term] + others).joined(separator: " OR ")
    }

    /// The forms that the index keeps apart from a base form, by the base form, the commonest first.
    ///
    /// **A form is here where it finds more of what the clouds count than it adds.** Every such form of 290 words was measured
    /// over six clouds of 2,167 documents in all, three working corpora and a volume each of 1865, 1919 and 1969–1976: how many
    /// documents it finds that the cloud counted under the base form and that the base form misses, against how many it finds
    /// that the cloud didn't count. *Said* finds 371 and 1. *Later* finds 111 and 184, so *late* has *latest* alone, and *won*
    /// and *lives* are out as well. *Proceeding* is out because it finds *proceedings* too (answer 1017).
    ///
    /// The words are those of Apple's language analysis, which now and then takes one for another: it reads *broken* as a form of
    /// *brake*. The cloud's word is then *brake*, and these are the forms it counted.
    static let otherForms: [String: [String]] = {
        var forms: [String: [String]] = [:]
        for entry in table.split(separator: ";") {
            let words = entry.split(whereSeparator: \.isWhitespace).map(String.init)
            if let base = words.first { forms[base] = Array(words.dropFirst()) }
        }
        return forms
    }()

    /// The table: a base form and its other forms to an entry.
    private static let table = """
        add added; ample ampler; analysis analyses; angry angrier; appendix appendices; arise arose arisen; atlas atlases;
        bad worst; bear borne; beat beaten; become became; befall befallen; begin began begun; big biggest; bland blander;
        blow blown blew; bluff bluffing; bold bolder; brake broken broke; brief briefer briefest; bright brightest; bring brought;
        broad broader broadest; build built; businessman businessmen; buy bought; calm calmer; catch caught; caucasus caucasia;
        chairman chairmen; cheap cheapest cheaper; child children; choice choicest; choose chosen chose; clear clearest;
        cling clung; close closest; come came; congressman congressmen; countenance countenanced; counterbalance counterbalanced;
        countryman countrymen; crisis crises; criterion criteria; cry cries; curriculum curricula; dark darker; deal dealt;
        deep deepest deeper; desideratum desiderata; die died dying; dire direst; draw drawn drew; drink drank; drive drove;
        dwell dwelt; early earlier earliest; easy easier easiest; eat eaten; egg egging; englishman englishmen; evidence evidenced;
        exceed exceeding; experience experienced; fall fallen; far further; fast faster fastest; fee feed; feed fed; fight fought;
        fine finest finer; fireman firemen; firm firmer; flee fled; fling flung; fly flew flown flies; focus focused foci;
        foot feet; forbear forborne; forbid forbidden forbade; foresee foreseen foresaw; forget forgotten forgot; foul foulest;
        frank frankest; free freed freest; freedman freedmen; freeman freemen; freeze frozen; frenchman frenchmen;
        friendly friendlier friendliest; full fullest; gentleman gentlemen; get got gotten; give given gave; grave gravest;
        grow grew grown; half halves; hang hung; happy happier; hard harder hardest; harsh harsher; healthy healthier; hear heard;
        heavy heavier heaviest; hide hidden hid; high highest higher; hold held; holy holiest; hypothesis hypotheses;
        interfere interfering; irishman irishmen; keep kept; kind kindest; know known knew; large larger largest; late latest;
        lay laid; lead led; leave left; lend lent; lengthy lengthier; less least; lie lies lying lain; lira lire;
        long-standing longstanding; longshoreman longshoremen; lose lost; low lowest; maharaja maharajah; man men; mean meant;
        meet met; merchantman merchantmen; mild mildest milder; minus minuses; mislead misled; mistake mistaken;
        misunderstand misunderstood; monsieur messieurs; narrow narrowest; near nearest nearer; newsman newsmen; noble noblest;
        nucleus nuclei; overcome overcame; overfly overflown; overrun overran; overtake overtook; overthrow overthrown overthrew;
        pay paid; persevere persevered; person people; phenomenon phenomena; plus pluses; ply plied; poor poorer poorest;
        prejudice prejudicing; pressman pressmen; profound profoundest; prove proven; pure purest; quick quicker quickest;
        quiet quieter; re-examine reexamine; rebuff rebuffed; rebuild rebuilt; redo redone; remote remotest; repay repaid;
        rich richer richest; rise risen; risky riskier riskiest; rough roughest; run ran; sacrifice sacrificed; sad saddest;
        safe safer safest; say said; seaman seamen; see seen; seek sought; self selves; sell sold; send sent; shake shaken shook;
        shoot shot; short shorter shortest; show shown; simple simpler simplest; sing sang sung; sink sunk sank; sit sat;
        slight slightest; slow slower; small smaller smallest; soft softer softest; soon sooner soonest; sow sown; speak spoke;
        speed sped; speedy speedier; spend spent; spokesman spokesmen; spring sprung; spy spies; stable stabler; staff staffing;
        stand stood; statesman statesmen; steady steadier; steal stolen; stern sterner; stick stuck; strict strictest stricter;
        strike struck; string strung; strive striven strove; strong stronger strongest; subtle subtler; succeed succeeded;
        sue sued; surplus surpluses; sweep swept; swing swung; take taken took; teach taught; tear torn tore; tehran teheran;
        tell told; think thought; throw thrown threw; tie ties tying; tight tightest tighter; tough tougher toughest;
        tradesman tradesmen; true truest; try tried; turkistan turkestan; undergo undergone underwent; understand understood;
        undertake undertaken undertook; uphold upheld; vast vaster; wake woken; warm warmest; weak weaker weakest; wear wore worn;
        wharf wharves; wide wider widest; wife wives; wise wiser wisest; withdraw withdrew; withhold withheld; woman women;
        workman workmen; worthy worthier; write written wrote; young younger
        """
}
