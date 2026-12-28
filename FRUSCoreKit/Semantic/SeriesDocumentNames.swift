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

/// The name historians use for a document, which the series' graph of cross-references gives it (row L189, the owner's
/// answer 760): "Atlantic Charter", of 1941.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation
public struct SeriesDocumentName: Equatable, Sendable {
    /// The document's volume.
    public let volumeID: String
    /// Its id within the volume.
    public let documentID: String
    /// The name, without its year.
    public let name: String
    /// The year the text is known by. It can come before the volume's date for the document: the Hay–Bunau-Varilla Treaty
    /// is of 1903, and the volume of 1904 prints its proclamation.
    public let year: Int
    /// The start of the heading the document must still carry, without its number, or `""` where the volume prints none.
    public let heading: String

    /// The name as a label and a table give it: "Atlantic Charter, 1941".
    public var title: String { name + ", " + String(year) }
}

/// The documents that historians call by a name, and the names (row L189, the owner's answer 760).
///
/// **One table for the app, the web edition and the website's pictures.** It is source and not a bundled file, because the
/// kit reads no bundle; `tools/series-maps/maps_names.py` reads the same lines out of this file.
///
/// ## What earns a name
///
/// - **The document's own text holds what is named.** A volume's page can be cited for a treaty that it prints under a
///   letter, and the link then goes to the letter: `frus1906p2` d569 is cited by 42 documents for the Act of Algeciras, and
///   holds none of it. Such a document keeps its volume and its number. One name stands on a note: `frus1917Supp02v01`
///   d350, a telegram about Turkey, has the Balfour Declaration in its first footnote, and seven documents cite it for that.
/// - **A document about it is not it.** The *Sonnenfeldt Doctrine* is `frus1969-76v38p1` d68, which gives his remarks, and
///   not d73, the talk in which he said that the press had them wrong.
/// - **Someone uses the name.** A numbered paper goes by its number, as the *NSC 68* that it is called.
/// - **Read alone, it says whose it is, and which.** *Cable 243* is *State Department Cable 243*, and the *Taylor Report on
///   Vietnam* isn't his report on the Bay of Pigs, which the series calls *Taylor Report* oftener. The owner settled the list
///   by this rule (answers 955 and 958), and approves each change to it.
/// - **The year is the text's own.**
///
/// ## How a line reads
///
/// `volume document | name | year | the start of its heading`, with `-` where the volume prints no heading. The corpus suite
/// `SeriesDocumentNamesCorpusTests` holds each heading to its volume, its spaces and capitals aside, and so does the
/// website's tool before it draws. Review the table when the Office corrects a volume that it names
/// (`tools/series-maps/README.md`).
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation, the ten names of `maps_graph.py`'s `HUBS` among them
public enum SeriesDocumentNames {

    /// The name of a document, or `nil` for one that has none.
    ///
    /// - Parameters:
    ///   - volumeID: Its volume.
    ///   - documentID: Its id within the volume.
    /// - Returns: The name.
    public static func name(volumeID: String, documentID: String) -> SeriesDocumentName? {
        byDocument[volumeID + " " + documentID]
    }

    /// Every name, in the table's order.
    public static let all: [SeriesDocumentName] = table.split(separator: "\n").compactMap { parse(String($0)) }

    /// The names by "volume document".
    private static let byDocument = Dictionary(all.map { ($0.volumeID + " " + $0.documentID, $0) },
                                               uniquingKeysWith: { first, _ in first })

    /// Reads one line of the table.
    ///
    /// - Parameter line: The line.
    /// - Returns: The name, or `nil` for a line that is not one, which `SeriesDocumentNamesTests` finds by the count.
    static func parse(_ line: String) -> SeriesDocumentName? {
        let fields = line.components(separatedBy: " | ").map { $0.trimmingCharacters(in: .whitespaces) }
        guard fields.count == 4, let year = Int(fields[2]), !fields[1].isEmpty else { return nil }
        let document = fields[0].split(separator: " ")
        guard document.count == 2 else { return nil }
        return SeriesDocumentName(volumeID: String(document[0]), documentID: String(document[1]), name: fields[1],
                                  year: year, heading: fields[3] == "-" ? "" : fields[3])
    }

    /// The table. Keep it in the volumes' order, and one document to a line.
    static let table = """
    frus1871 d257 | Treaty of Washington | 1871 | Treaty between the United States and Great Britain.
    frus1878 d515 | Treaty of San Stefano | 1878 | Mr. Maynard to Mr. Evarts
    frus1878 d523 | Treaty of Berlin | 1878 | Mr. Maynard to Mr. Evarts.
    frus1898 d711a | Peace protocol with Spain | 1898 | -
    frus1898 d712a | Treaty of Paris | 1898 | -
    frus1899 d91 | Open Door note to Germany | 1899 | Mr. Hay to Mr. White.
    frus1899 d103 | Open Door note to Russia | 1899 | Mr. Hay to Mr. Tower.
    frus1900 d343 | Open Door circular | 1900 | Mr. Hay to Mr. Herdliska.
    frus1901 d233 | Hay–Pauncefote Treaty | 1901 | message from the president of the united states
    frus1901China d179 | Boxer Protocol | 1901 | PROTOCOLE FINAL.
    frus1903 d93 | Commercial Treaty with China | 1903 | By the President of the United States of America.
    frus1903 d340 | Reciprocity Treaty with Cuba | 1902 | By the President of the United States of America
    frus1903 d691 | Treaty with Spain | 1902 | By the President of the United States of America.
    frus1904 d207 | Treaty of Relations with Cuba | 1903 | By the President of the United States of America.
    frus1904 d542 | Hay–Bunau-Varilla Treaty | 1903 | By the President of the United States of America.
    frus1905 d915 | Treaty of Portsmouth | 1905 | Ambassador Meyer to the Secretary of State.
    frus1907p1 d263 | Dominican Customs Convention | 1907 | By the President or the United States of America.
    frus1907p2 d508b | Hague Convention on Pacific Settlement | 1907 | -
    frus1907p2 d508e | Hague Convention on Land War | 1907 | -
    frus1907p2 d508f | Hague Convention on Neutrals in Land War | 1907 | -
    frus1907p2 d508i | Hague Convention on Maritime Warfare | 1907 | -
    frus1907p2 d508j | Hague Convention on Capture at Sea | 1907 | -
    frus1907p2 d508k | Hague Convention on Neutrals in Naval War | 1907 | -
    frus1908 d487 | Root–Takahira Agreement | 1908 | The Japanese Ambassador to the Secretary of State.
    frus1910 d621 | Boundary Waters Treaty | 1909 | By the President of the United States of America.
    frus1911 d312 | North Pacific Fur Seal Convention | 1911 | By the President of the United States of America.
    frus1911 d313 | Pecuniary Claims Agreement with Britain | 1910 | -
    frus1911 d414 | Commercial Treaty with Japan | 1911 | By the President of the United States of America.
    frus1912 d306 | International Opium Convention | 1912 | International Opium Convention.
    frus1914 d460 | Bryan peace treaty with Great Britain | 1914 | By the President of the United States of America
    frus1915 d42 | Bryan peace treaty with China | 1914 | By the President of the United States of America.
    frus1915 d143 | Bryan Note on China | 1915 | The Secretary of State to Ambassador Guthrie
    frus1915 d153 | Sino-Japanese treaties | 1915 | Chargé Wheeler to the Secretary of State.
    frus1915 d379 | Bryan peace treaty with France | 1914 | By the President of the United States of America.
    frus1915Supp d195 | British Order in Council | 1915 | The Ambassador in Great Britain (Page) to the Secretary of
    frus1916 d362 | Treaty with Haiti | 1915 | By the President of the United States of America
    frus1916 d1255 | Bryan–Chamorro Treaty | 1914 | By the President of the United States of America
    frus1916Supp d131 | German peace note | 1916 | The Secretary of State to Diplomatic Representatives in
    frus1916Supp d337 | Sussex Pledge | 1916 | The Ambassador in Germany (Gerard) to the Secretary of State
    frus1917 d322 | Lansing–Ishii Agreement | 1917 | The Secretary of State to the Japanese Ambassador on
    frus1917 d881 | Danish West Indies Convention | 1916 | Convention Between the United States and Denmark for the
    frus1917 d1144 | Mexican Constitution | 1917 | Mr. Parker, representing American interests, to the
    frus1917-72PubDipv08 d154 | NSDM 143 | 1971 | National Security Decision Memorandum 143
    frus1917Supp01v01 d22 | “Peace without Victory” speech | 1917 | Address of the President of the United States to the
    frus1917Supp01v01 d158 | Zimmermann telegram | 1917 | The Ambassador in Great Britain (Page) to the Secretary of
    frus1917Supp01v01 d231 | Wilson’s war message | 1917 | Address of the President of the United States Delivered at
    frus1917Supp02v01 d350 | Balfour Declaration | 1917 | The Ambassador in Great Britain (Page) to the Secretary of
    frus1918Russiav01 d443 | Treaty of Brest-Litovsk | 1918 | The Consul General at Moscow (Summers) to the Secretary of
    frus1918Russiav02 d345 | Wilson’s aide-mémoire on Siberia | 1918 | The Secretary of State to the Allied Ambassadors
    frus1918Supp01v01 d5 | Fourteen Points | 1918 | Address of the President of the United States Delivered at
    frus1918Supp01v01 d59 | Wilson’s Four Principles | 1918 | Address of the President of the United States Delivered at
    frus1918Supp01v01 d206 | Wilson’s Four Ends | 1918 | Address of President Wilson Delivered at Mount Vernon, July
    frus1918Supp01v01 d258 | Wilson’s Five Particulars | 1918 | Address of President Wilson, Opening the Campaign for the
    frus1918Supp01v01 d385 | Lansing Note | 1918 | The Secretary of State to the Swiss Minister (Sulzer)
    frus1918Supp01v01 d768 | Treaty of Bucharest | 1918 | The Minister in Rumania (Vopicka) to the Secretary of State
    frus1919Parisv02 d1 | Armistice with Germany | 1918 | Terms of the Armistice With Germany, Signed November 11
    frus1919Parisv02 d110 | Armistice with Austria-Hungary | 1918 | Terms of the Armistice With Austria-Hungary, Signed
    frus1919Parisv02 d162 | Armistice with Bulgaria | 1918 | The Bulgarian Armistice Convention, Signed September 29
    frus1920v01 d174 | St. Germain Arms Convention | 1919 | Convention for the Control of the Trade in Arms and
    frus1920v01 d564 | China Consortium Agreement | 1920 | The American Group to the Under Secretary of State (Davis)
    frus1920v02 d196 | Commercial Treaty with Ethiopia | 1914 | Treaty of Commerce between the United States of America and
    frus1920v03 d526 | Colby Note | 1920 | The Secretary of State to the Italian Ambassador (Avezzana)
    frus1921v02 d33 | Treaty of Berlin | 1921 | Treaty between the United States of America and Germany
    frus1921v02 d844 | Treaty with Siam | 1920 | Treaty and Protocol between the United States of America
    frus1922v01 d15 | Four-Power Treaty | 1921 | Treaty between the United States of America, the British
    frus1922v01 d77 | Five-Power Treaty | 1922 | Treaty between the United States of America, the British
    frus1922v01 d78 | Submarine and Gas Treaty | 1922 | Treaty between the United States of America, the British
    frus1922v01 d84 | Nine-Power Treaty | 1922 | Treaty between the United States of America, Belgium, the
    frus1922v01 d85 | Chinese Customs Tariff Treaty | 1922 | Treaty between the United States of America, Belgium, the
    frus1922v01 d86 | Washington Conference resolutions | 1922 | Texts of Resolutions Adopted by the Conference
    frus1922v01 d241 | Tacna–Arica Protocol | 1922 | Protocol and Supplementary Act Signed at Washington by the
    frus1922v02 d531 | Yap Treaty | 1922 | Convention between the United States of America and Japan
    frus1923v01 d191 | Gondra Treaty | 1923 | Treaty between the United States of America and Other
    frus1923v02 d28 | Treaty with Germany | 1923 | Treaty between the United States of America and Germany
    frus1923v02 d114 | Wadsworth Agreement | 1923 | The Assistant Secretary of the Treasury (Wadsworth) to the
    frus1923v02 d492 | General Claims Convention with Mexico | 1923 | General Claims Convention between the United States of
    frus1923v02 d493 | Special Claims Convention with Mexico | 1923 | Special Claims Convention between the United States of
    frus1923v02 d966 | Lausanne treaties with Turkey | 1923 | The Minister in Switzerland (Grew) to the Secretary of State
    frus1924v01 d99 | Liquor Treaty with Great Britain | 1924 | Convention between the United States of America and Great
    frus1924v01 d614 | Dominican Customs Convention | 1924 | Convention between the United States of America and the
    frus1924v01 d674 | Syria–Lebanon Mandate Convention | 1924 | Convention between the United States of America and France
    frus1924v02 d174 | Palestine Mandate Convention | 1924 | Convention between the United States of America and Great
    frus1925v01 d49 | Geneva arms convention and gas protocol | 1925 | The Minister in Switzerland (Gibson) to the Secretary of
    frus1925v02 d58 | Treaty with Estonia | 1925 | Treaty Between the United States of America and Estonia and
    frus1925v02 d304 | Treaty with Hungary | 1925 | Treaty Between the United States of America and Hungary
    frus1926v01 d116 | International Sanitary Convention | 1926 | Convention Between the United States and Other Powers
    frus1926v02 d622 | Treaty with El Salvador | 1926 | Treaty Between the United States of America and the
    frus1927v01 d235 | Radiotelegraph Convention | 1927 | Radiotelegraph Convention Between the United States of
    frus1927v02 d404 | Kellogg’s China statement | 1927 | The Secretary of State to the Chargé in China (Mayer)
    frus1927v03 d122 | Treaty with Honduras | 1927 | Treaty Between the United States of America and Honduras
    frus1927v03 d327 | Tipitapa agreement | 1927 | The Personal Representative of the President of the United
    frus1928v01 d133 | Kellogg–Briand Pact | 1928 | Treaty Between the United States and Other Powers, Signed
    frus1928v01 d271 | Import and Export Prohibitions Convention | 1927 | International Convention and Protocol for the Abolition of
    frus1928v01 d364 | Havana Convention on commercial aviation | 1928 | Convention Regarding Commercial Aviation, Signed at Habana
    frus1928v02 d443 | Tariff Treaty with China | 1928 | Treaty Regulating Tariff Relations Between the United
    frus1928v02 d721 | Arbitration Treaty with Denmark | 1928 | Treaty Between the United States of America and Denmark
    frus1928v02 d799 | Arbitration Treaty with France | 1928 | Treaty Between the United States of America and France
    frus1928v02 d838 | Arbitration Treaty with Germany | 1928 | Arbitration Treaty Between the United States of America and
    frus1928v03 d566 | Treaty with Norway | 1928 | Treaty and Additional Article Between the United States of
    frus1929v01 d215 | Geneva Convention on the Wounded and Sick | 1929 | International Convention for the Amelioration of the
    frus1929v01 d216 | Geneva Convention on Prisoners of War | 1929 | International Convention Relative to the Treatment of
    frus1929v01 d511 | Inter-American Conciliation Convention | 1929 | General Convention of Inter-American Conciliation, Signed
    frus1929v01 d512 | Inter-American Arbitration Treaty | 1929 | General Treaty of Inter-American Arbitration, Signed at
    frus1929v03 d913 | Commercial Treaty with Turkey | 1929 | Treaty of Commerce and Navigation Between the United States
    frus1930v01 d106 | London Naval Treaty | 1930 | Treaty for the Limitation and Reduction of Naval Armament
    frus1930v03 d248 | Tripartite Convention on Iraq | 1930 | Convention and Protocol Between the United States of
    frus1930v03 d637 | Military Service Treaty with Norway | 1930 | Treaty Between the United States of America and Norway
    frus1931-41v01 d57 | Stimson Doctrine | 1932 | The Secretary of State to the Ambassador in Japan (Forbes)
    frus1931-41v01 d62 | Stimson’s letter to Borah | 1932 | The Secretary of State to the Consul General at Shanghai
    frus1931-41v01 d92 | Tangku Truce | 1933 | The Truce Agreement Between the Chinese and Japanese
    frus1931-41v01 d158 | League resolution on Manchuria | 1932 | Resolution Adopted by the Assembly of the League of Nations
    frus1931-41v01 d163 | Shanghai Truce Agreement | 1932 | Agreement Concerning the Definitive Cessation of
    frus1931-41v01 d164 | Amau Statement | 1934 | The Ambassador in Japan (Grew) to the Secretary of State
    frus1931-41v01 d242 | Hull’s statement of principles | 1937 | Statement by the Secretary of State
    frus1931-41v01 d283 | Quarantine Speech | 1937 | Address Delivered by President Roosevelt at Chicago on
    frus1931-41v01 d332 | Konoye statement | 1938 | Statement by the Japanese Prime Minister (Prince Konoye)
    frus1931-41v02 d73 | Japan’s treaty with the Wang regime | 1940 | Treaty and Agreements Between Japan and the Wang Ching-wei
    frus1931-41v02 d92 | Anti-Comintern Pact | 1936 | The Chargé in Japan (Dickover) to the Secretary of State
    frus1931-41v02 d93 | Italy’s accession to the Anti-Comintern Pact | 1937 | Protocol Concluded by Italy, Germany, and Japan at Borne
    frus1931-41v02 d100 | Tripartite Pact | 1940 | Summary of the Three-Power Pact Between Japan, Germany, and
    frus1931-41v02 d185 | Freezing order against Japan | 1941 | Executive Order No, 8832, Signed by President Roosevelt
    frus1931-41v02 d241 | U.S.–Japanese Draft Understanding | 1941 | Proposal Presented to the Department of State Through the
    frus1931-41v02 d403 | Japan’s Proposal B | 1941 | Draft Proposal Handed by the Japanese Ambassador (Nomura)
    frus1931-41v02 d409 | Hull Note | 1941 | Document Handed by the Secretary of State to the Japanese
    frus1931v01 d537 | Narcotics Limitation Convention | 1931 | International Convention for Limiting the Manufacture and
    frus1931v02 d286 | Hoover–Laval statement | 1931 | Joint Statement by President Hoover and Prime Minister Laval
    frus1931v02 d1027 | Treaty with Poland | 1931 | Treaty Between the United States of America and Poland
    frus1931v02 d1103 | Treaty with Turkey | 1931 | Treaty Between the United States of America and the Turkish
    frus1932v01 d631 | Madrid Telecommunication Convention | 1932 | Convention Between the United States of America and Other
    frus1932v04 d271 | Japan–Manchukuo Protocol | 1932 | The Japan-“Manchoukuo” Protocol of September 15, 1932
    frus1932v05 d163 | Chaco Declaration of August 3 | 1932 | The Representatives of Nineteen American Republics
    frus1933v01 d118 | Roosevelt’s Appeal to the Nations | 1933 | President Roosevelt to Various Chiefs of State
    frus1933v04 d134 | Montevideo Convention | 1933 | Convention on Rights and Duties of States, Signed at
    frus1933v04 d141 | Saavedra Lamas Treaty | 1933 | Anti-War Treaty on Nonaggression and Conciliation, Signed
    frus1933v05 d205 | Trade Agreement with Colombia | 1933 | Reciprocal Trade Agreement Between the United States of
    frus1933v05 d682 | Haitianization Agreement | 1933 | Agreement Between the United States of America and Haiti
    frus1934v05 d154 | Trade Agreement with Cuba | 1934 | Reciprocal Trade Agreement Between the United States of
    frus1934v05 d170 | Treaty of Relations with Cuba | 1934 | Treaty of Relations Between the United States of America
    frus1937v01 d712 | Hull’s statement of principles | 1937 | Statement by the Secretary of State
    frus1939v05 d60 | Declaration of Panama | 1939 | Declaration of Panamá
    frus1941-43 d416 | Casablanca final report | 1943 | Final Report of the Combined Chiefs of Staff to the
    frus1941v01 d372 | Atlantic Charter | 1941 | Joint Statement by President Roosevelt and Prime Minister
    frus1941v04 d771 | Soviet–Japanese Neutrality Pact | 1941 | The Ambassador in the Soviet Union (Steinhardt) to the
    frus1942v01 d18 | Declaration by United Nations | 1942 | Declaration by United Nations
    frus1942v02 d454 | Clark–Darlan Agreement | 1942 | Agreement Between General Mark Clark and Admiral François
    frus1943 d150 | Trident final report | 1943 | Report of the Combined Chiefs of Staff to President
    frus1943 d523 | Quadrant final report | 1943 | The Combined Chiefs of Staff to President Roosevelt and
    frus1943CairoTehran d181 | Moscow secret protocol | 1943 | Most Secret Protocol of the Moscow Conference
    frus1943CairoTehran d343 | Cairo Declaration | 1943 | Final Text of the Communiqué
    frus1943CairoTehran d419 | Tehran Declaration on Iran | 1943 | The Declaration on Iran
    frus1943v01 d456 | London Declaration on looted property | 1943 | Inter-Allied Declaration Against Acts of Dispossession
    frus1943v01 d684 | Moscow protocol | 1943 | Protocol, Signed at Moscow, November 1, 1943
    frus1943v04 d432 | Tehran Declaration on Iran | 1943 | Declaration Regarding Iran, December 1, 1943
    frus1944Quebec d299 | Hyde Park aide-mémoire | 1944 | Aide-Mémoire Initialed by President Roosevelt and Prime
    frus1944v01 d506 | Dumbarton Oaks Proposals | 1944 | Press Release Issued by the Department of State, October 9
    frus1944v02 d885 | Combined Development Trust Agreement | 1944 | Agreement Between the United States and the United Kingdom
    frus1945-50Intel d292 | NSC 10/2 | 1948 | National Security Council Directive on Office of Special
    frus1945-50Intel d358 | Dulles–Jackson–Correa Report | 1949 | Report From the Intelligence Survey Group to the National
    frus1945-50Intel d384 | NSC 50 | 1949 | Report by Secretary of State Acheson and Secretary of
    frus1945-50Intel d423 | NSCID 5 | 1947 | National Security Council Intelligence Directive No. 5
    frus1945-50Intel d432 | NSCID 1 | 1950 | National Security Council Intelligence Directive No. 1
    frus1945-50Intel d435 | NSCID 9 | 1950 | National Security Council Intelligence Directive No. 9
    frus1945Berlinv01 d282 | Austrian Control Agreement | 1945 | European Advisory Commission Agreement
    frus1945Berlinv02 d1382 | Potsdam Declaration | 1945 | Proclamation
    frus1945Berlinv02 d1383 | Potsdam protocol | 1945 | Protocol of the Proceedings of the Berlin Conference
    frus1945Berlinv02 d1384 | Potsdam communiqué | 1945 | Communiqué
    frus1945Berlinv02 d1416 | Yalta protocol | 1945 | Protocol of the Proceedings of the Yalta Conference
    frus1945Berlinv02 d1417 | Yalta communiqué | 1945 | Communiqué Issued at the End of the Yalta Conference
    frus1945Malta d108 | London Protocol on zones | 1944 | Protocol Between the United States, the United Kingdom, and
    frus1945Malta d174 | Tito–Šubašić Agreement | 1944 | The Ambassador Near the Yugoslav Government in London
    frus1945Malta d500 | Yalta communiqué | 1945 | Communiqué Issued at the End of the Conference
    frus1945Malta d501 | Yalta protocol | 1945 | Protocol of Proceedings
    frus1945Malta d502 | Yalta reparation protocol | 1945 | Protocol on German Reparation
    frus1945Malta d503 | Yalta agreement on the Far East | 1945 | Agreement Regarding Entry of the Soviet Union Into the War
    frus1945v02 d28 | Truman–Attlee–King memorandum | 1945 | Memorandum by President Truman, the British Prime Minister
    frus1945v02 d268 | Moscow Agreement | 1945 | The Ambassador in the Soviet Union (Harriman) to the Acting
    frus1945v03 d351 | JCS 1067 | 1945 | Directive to Commander in Chief of United States Forces of
    frus1946v06 d475 | Long Telegram | 1946 | The Chargé in the Soviet Union (Kennan) to the Secretary of
    frus1946v09 d25 | China cease-fire agreement | 1946 | Memorandum by the Committee of Three to Generalissimo
    frus1946v09 d100 | China’s Military Reorganization Agreement | 1946 | Basis for Military Reorganization and for the Integration
    frus1947v03 d140 | Marshall Plan speech | 1947 | Press Release Issued by the Department of State, June 4
    frus1947v05 d24 | British aide-mémoire on Greece | 1947 | The British Embassy to the Department of State
    frus1948v01p2 d27 | NSC 14/1 | 1948 | Report to the President by the National Security Council
    frus1948v01p2 d28 | NSC 20 | 1948 | Report to the National Security Council by the Secretary of
    frus1948v01p2 d40 | NSC 20/2 | 1948 | Report to the National Security Council by the Department
    frus1948v01p2 d41 | NSC 30 | 1948 | Report to the National Security Council by the Executive
    frus1948v01p2 d60 | NSC 20/4 | 1948 | Report to the President by the National Security Council
    frus1948v01p2 d66 | Atomic modus vivendi | 1948 | Minutes of the Meeting of the Combined Policy Committee, at
    frus1948v02 d208 | London Agreements on Germany | 1948 | Report of the London Conference on Germany
    frus1948v03 d106 | Vandenberg Resolution | 1948 | Senate Resolution 239 (Vandenberg Resolution), June 11, 1948
    frus1948v04 d306 | NSC 15/1 | 1948 | Report by the National Security Council
    frus1948v06 d584 | NSC 13/1 | 1948 | Note by the NSC Acting Executive Secretary (Lay) to the
    frus1948v06 d588 | NSC 13/2 | 1948 | Note by the NSC Executive Secretary (Souers) to President
    frus1949v03 d66 | Washington Agreements on Germany | 1949 | List of Papers Agreed by the Foreign Ministers of France
    frus1949v03 d141 | Petersberg Protocol | 1949 | The United States High Commissioner for Germany (McCloy) to
    frus1949v03 d522 | Paris CFM communiqué | 1949 | Communiqué of the Sixth Session of the Council of Foreign
    frus1949v04 d144 | North Atlantic Treaty | 1949 | Text of Treaty Signed at Washington, April 4, 1949
    frus1949v04 d325 | NSC 19/5 | 1949 | Memorandum by the Executive Secretary of the National
    frus1949v05 d17 | NSC 58/2 | 1949 | Report to the President by the National Security Council
    frus1949v06 d133 | NSC 42/1 | 1949 | Report by the National Security Council to the President
    frus1949v07p2 d70 | NSC 13/3 | 1949 | Report by the National Security Council on Recommendations
    frus1949v07p2 d97 | NSC 49 | 1949 | Note by the Executive Secretary (Souers) to the National
    frus1949v07p2 d387 | NSC 48/2 | 1949 | Memorandum by the Executive Secretary of the National
    frus1949v09 d291 | NSC 37 | 1948 | Note by the Executive Secretary of the National Security
    frus1949v09 d310 | NSC 37/2 | 1949 | Note by the Executive Secretary of the National Security
    frus1949v09 d314 | NSC 37/3 | 1949 | Note by the Executive Secretary of the National Security
    frus1949v09 d790 | NSC 41 | 1949 | Note by the Executive Secretary of the National Security
    frus1950-55Intel d2 | NSC 59/1 | 1950 | National Security Council Report
    frus1950-55Intel d42 | NSC 10/4 | 1951 | Note From the Executive Secretary of the National Security
    frus1950-55Intel d90 | NSC 10/5 | 1951 | Note From the Executive Secretary of the National Security
    frus1950-55Intel d171 | NSC 5412 | 1954 | Note From the Executive Secretary of the National Security
    frus1950-55Intel d192 | Doolittle Report | 1954 | Report by the Special Study Group
    frus1950-55Intel d255 | NSCID 5 (revised) | 1951 | National Security Council Intelligence Directive No. 5
    frus1950v01 d85 | NSC 68 | 1950 | A Report to the National Security Council by the Executive
    frus1950v01 d121 | NSC 73/4 | 1950 | Report by the National Security Council
    frus1950v01 d129 | NSC 68/2 | 1950 | Report to the National Security Council by the Executive
    frus1950v01 d144 | NSC 68/3 | 1950 | Report to the National Security Council by the Executive
    frus1950v01 d148 | NSC 68/4 | 1950 | Report to the President by the National Security Council
    frus1950v01 d210 | NSC 56/2 | 1950 | Report by the National Security Council to the President
    frus1950v04 d1 | NSC 15/3 | 1950 | Report by the National Security Council to the President
    frus1950v04 d109 | NSC 91/1 | 1950 | Note by the Executive Secretary of the National Security
    frus1950v04 d760 | NSC 18/4 | 1949 | Report by the National Security Council to the President
    frus1950v05 d73 | Tripartite Declaration | 1950 | The Acting Secretary of State to Certain Diplomatic and
    frus1950v05 d627 | O’Keefe Report | 1950 | Report of the Joint United States Survey Group to Saudi
    frus1950v06 d240 | NSC 37/10 | 1950 | Memorandum by the Executive Secretary (Lay) to the National
    frus1950v06 d480 | NSC 64 | 1950 | Report to the National Security Council by the Department
    frus1950v06 d841 | Bell Report | 1950 | Report to the President by the United States Economic
    frus1950v06 d851 | NSC 84/2 | 1950 | Statement of Policy Proposed by the National Security
    frus1950v07 d119 | Truman’s Korea statement | 1950 | Statement Issued by the President
    frus1950v07 d130 | UN resolution on Korea, June 27 | 1950 | Resolution Adopted by the United Nations Security Council
    frus1950v07 d505 | NSC 81/1 | 1950 | Report by the National Security Council to the President
    frus1951-54Iran d6 | NSC 107 | 1951 | Draft Statement of Policy Proposed by the National Security
    frus1951-54Iran d35 | NSC 107/2 | 1951 | Note by the Acting Executive Secretary of the National
    frus1951-54Iran d147 | NSC 136/1 | 1952 | Statement of Policy Proposed by the National Security
    frus1951-54IranEd2 d6 | NSC 107 | 1951 | Draft Statement of Policy Proposed by the National Security
    frus1951-54IranEd2 d35 | NSC 107/2 | 1951 | Note by the Acting Executive Secretary of the National
    frus1951-54IranEd2 d147 | NSC 136/1 | 1952 | Statement of Policy Proposed by the National Security
    frus1951v01 d4 | NSC 100 | 1951 | Report to the National Security Council by the Chairman of
    frus1951v01 d38 | NSC 114/1 | 1951 | Report to the President by the National Security Council
    frus1951v01 d51 | NSC 114/2 | 1951 | Report to the National Security Council by the Acting
    frus1951v01 d131 | NSC 112 | 1951 | Report to the National Security Council “by the Secretaries
    frus1951v01 d357 | NSC 104 | 1951 | Memorandum by the Executive Secretary of the National
    frus1951v01 d368 | NSC 104/2 | 1951 | Draft Statement of Policy Proposed by the National Security
    frus1951v03p1 d452 | EDC interim report | 1951 | Interim Report of the Delegations to the Conference for the
    frus1951v03p1 d661 | Tripartite Declaration on European Unity | 1951 | Declaration of the Foreign Ministers of France, the United
    frus1951v04p1 d240 | NSC 67/3 | 1951 | Statement of Policy Proposed by the National Security
    frus1951v04p1 d380 | NSC 72/6 | 1951 | Statement of Policy Proposed by the National Security
    frus1951v05 d20 | NSC 47/5 | 1951 | Statement of Policy Proposed by the National Security
    frus1951v06p1 d12 | NSC 48/5 | 1951 | Report to the National Security Council by the Executive
    frus1951v06p2 d103 | NSC 98/1 | 1951 | Note by the Executive Secretary (Lay) to the National
    frus1951v07p1 d56 | NSC 101 | 1951 | Memorandum by the Executive Secretary of the National
    frus1951v07p1 d120 | UN Resolution 498 (V) | 1951 | Resolution 498 (V), Adopted by the United Nations General
    frus1951v07p1 d860 | NSC 118/2 | 1951 | Memorandum by the Executive Secretary of the National
    frus1951v07p2 d301 | UN Resolution 500 (V) | 1951 | Resolution 500 (V), Adopted by the United Nations General
    frus1952-54v01p1 d53 | NSC 5415 | 1954 | Note by the Executive Secretary of the National Security
    frus1952-54v01p1 d214 | NSC 5434/1 | 1954 | Report to the National Security Council by the NSC Planning
    frus1952-54v01p2 d49 | NSC 152/2 | 1953 | Report to the National Security Council by the Executive
    frus1952-54v01p2 d64 | NSC 97/6 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v01p2 d101 | NSC 5417/1 | 1954 | Interim Statement of Policy by the National Security Council
    frus1952-54v01p2 d114 | NSC 152/3 | 1954 | Report by the Executive Secretary of the National Security
    frus1952-54v02p1 d10 | NSC 114/3 | 1952 | Report to the National Security Council by the Executive
    frus1952-54v02p1 d29 | NSC 135/3 | 1952 | Report to the National Security Council by the Executive
    frus1952-54v02p1 d59 | NSC 149/2 | 1953 | Report to the National Security Council by the Executive
    frus1952-54v02p1 d74 | NSC 153/1 | 1953 | Report to the National Security Council by the Executive
    frus1952-54v02p1 d101 | NSC 162/2 | 1953 | Report to the National Security Council by the Executive
    frus1952-54v02p1 d124 | NSC 5422/2 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v02p2 d67 | Oppenheimer panel report | 1953 | Report by the Panel of Consultants of the Department of
    frus1952-54v02p2 d370 | Jackson Committee report | 1953 | Report to the President by the President’s Committee on
    frus1952-54v04 d3 | NSC 144/1 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v04 d12 | NSC 5432/1 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v05p2 d89 | NSC 5433/1 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v05p2 d135 | London Final Act | 1954 | Final Act of the Nine-Power Conference Held in London
    frus1952-54v06p1 d488 | Potomac Charter | 1954 | Declaration by President Eisenhower and Prime Minister
    frus1952-54v06p2 d776 | NSC 5411/2 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v07p1 d51 | General Treaty with West Germany | 1952 | Convention on Relations Between the Three Powers and the
    frus1952-54v07p1 d65 | Stalin Note | 1952 | The Soviet Ministry for Foreign Affairs to the Embassy of
    frus1952-54v07p1 d510 | Eden Plan | 1954 | Proposal of the British Delegation
    frus1952-54v07p2 d538 | Allied Declaration on Berlin | 1952 | Declaration on Berlin
    frus1952-54v07p2 d547 | NSC 132/1 | 1952 | Report to the National Security Council by the Executive
    frus1952-54v07p2 d600 | NSC 5404/1 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v07p2 d895 | NSC 164/1 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v08 d51 | NSC 174 | 1953 | Report to the National Security Council by the National
    frus1952-54v08 d70 | NSC 143 | 1953 | Memorandum by the President to the Executive Secretary of
    frus1952-54v08 d80 | NSC 143/2 | 1953 | Report to the National Security Council by the Executive
    frus1952-54v08 d583 | “Chance for Peace” speech | 1953 | Address by President Eisenhower, April 16, 1953
    frus1952-54v09p1 d145 | NSC 155/1 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v09p1 d219 | NSC 5428 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v10 d7 | NSC 107 | 1951 | Draft Statement of Policy, Proposed by the National
    frus1952-54v10 d32 | NSC 107/2 | 1951 | Statement of Policy Proposed by the National Security
    frus1952-54v10 d240 | NSC 136/1 | 1952 | Statement of Policy Proposed by the National Security
    frus1952-54v10 d403 | NSC 5402 | 1954 | Statement of Policy by the National Security Council
    frus1952-54v11p2 d622 | NSC 5409 | 1954 | Draft Statement of Policy Proposed by the National Security
    frus1952-54v12p1 d9 | NSC 124 | 1952 | Report to the National Security Council by the Executive
    frus1952-54v12p1 d36 | NSC 124/2 | 1952 | Report to the National Security Council by the Executive
    frus1952-54v12p1 d132 | NSC 5405 | 1954 | Report to the National Security Council by the Executive
    frus1952-54v12p1 d150 | NSC 5416 | 1954 | Memorandum by the Secretary of Defense (Wilson) to the
    frus1952-54v12p1 d312 | NSC 5429/2 | 1954 | Note to the National Security Council by the Executive
    frus1952-54v12p1 d428 | NSC 5429/5 | 1954 | Note to the National Security Council by the Executive
    frus1952-54v12p2 d255 | NSC 171/1 | 1953 | Memorandum by the Executive Secretary (Lay) to the National
    frus1952-54v13p1 d509 | NSC 5405 | 1954 | Report to the National Security Council by the Executive
    frus1952-54v14p1 d11 | NSC 128 | 1952 | Memorandum by the Acting Secretary of Defense (Foster) to
    frus1952-54v14p1 d149 | NSC 166/1 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v14p1 d150 | NSC 146/2 | 1953 | Statement of Policy by the National Security Council
    frus1952-54v14p2 d588 | NSC 125/2 | 1952 | Note by the Executive Secretary (Lay) to the National
    frus1952-54v14p2 d657 | NSC 125/6 | 1953 | Note by the Acting Executive Secretary (Gleason) to the
    frus1952-54v15p1 d437 | NSC 147 | 1953 | Note by the Executive Secretary (Lay) to the National
    frus1952-54v15p2 d597 | NSC 154 | 1953 | Draft Statement of Policy Proposed by the National Security
    frus1952-54v15p2 d674 | NSC 157/1 | 1953 | Report by the National Security Council
    frus1952-54v15p2 d699 | NSC 156/1 | 1953 | Report by the National Security Council Planning Board to
    frus1952-54v15p2 d805 | NSC 170/1 | 1953 | Report by the Executive Secretary (Lay) to the National
    frus1952-54v16 d1035 | Geneva cease-fire agreement on Vietnam | 1954 | Agreement on the Cessation of Hostilities in Vietnam
    frus1952-54v16 d1038 | Geneva Final Declaration | 1954 | The Final Declaration on Indochina
    frus1955-57v02 d12 | NSC 5503 | 1955 | National Security Council Report
    frus1955-57v02 d56 | Formosa Resolution | 1955 | Joint Resolution by the Congress
    frus1955-57v03 d268 | Dulles’s China speech | 1957 | Address by the Secretary of State, San Francisco, June 28
    frus1955-57v05 d221 | Open Skies proposal | 1955 | Telegram From the Delegation at the Geneva Conference to
    frus1955-57v05 d257 | Geneva Directive | 1955 | Directive of the Heads of Government of the Four Powers to
    frus1955-57v06 d16 | NSC 5613/1 | 1956 | National Security Council Report
    frus1955-57v08 d5 | NSC 5701 | 1957 | National Security Council Report
    frus1955-57v15 d223 | Dulles’s Omega memorandum | 1956 | Memorandum From the Secretary of State to the President
    frus1955-57v17 d78 | U.S. aide-mémoire to Israel, February 11 | 1957 | Aide-Mémoire From the Department of State to the Israeli
    frus1955-57v18 d19 | Nixon’s Africa report | 1957 | Report by the Vice President
    frus1955-57v18 d24 | NSC 5719/1 | 1957 | National Security Council Report
    frus1955-57v18 d36 | NSC 5614/1 | 1956 | National Security Council Report
    frus1955-57v19 d6 | NSC 5501 | 1955 | National Security Council Report
    frus1955-57v19 d9 | Killian Report | 1955 | Report by the Technological Capabilities Panel of the
    frus1955-57v19 d66 | NSC 5602/1 | 1956 | National Security Council Report
    frus1955-57v19 d120 | NSC 5707/8 | 1957 | National Security Council Report
    frus1955-57v20 d14 | NSC 5507/2 | 1955 | National Security Council Report
    frus1955-57v21 d7 | NSC 5506 | 1955 | National Security Council Report
    frus1955-57v21 d119 | NSC 5612/1 | 1956 | National Security Council Report
    frus1955-57v22 d95 | NSC 5518 | 1955 | National Security Council Report
    frus1955-57v23p1 d28 | NSC 5516/1 | 1955 | National Security Council Report
    frus1955-57v23p2 d24 | NSC 5514 | 1955 | National Security Council Report
    frus1955-57v23p2 d196 | NSC 5702 | 1957 | National Security Council Report
    frus1955-57v24 d3 | NSC 5502/1 | 1955 | National Security Council Report
    frus1955-57v24 d94 | NSC 5508/1 | 1955 | National Security Council Report
    frus1955-57v24 d104 | NSC 5607 | 1956 | National Security Council Report
    frus1955-57v24 d308 | NSC 5718/1 | 1957 | National Security Council Report
    frus1955-57v24 d320 | NSC 5510/1 | 1955 | National Security Council Report
    frus1955-57v25 d80 | NSC 5608/1 | 1956 | National Security Council Report
    frus1955-57v25 d128 | Dulles’s Dallas speech | 1956 | Address by the Secretary of State Before the Dallas Council
    frus1955-57v26 d270 | NSC 5601 | 1956 | National Security Council Report
    frus1958-60v02 d269 | NSC 5804/1 | 1958 | National Security Council Report
    frus1958-60v03 d24 | NSC 5810/1 | 1958 | National Security Council Report
    frus1958-60v03 d70 | NSC 5906/1 | 1959 | National Security Council Report
    frus1958-60v05 d11 | NSC 5902/1 | 1959 | National Security Council Report
    frus1958-60v06 d481 | Covert action program against Castro | 1960 | Paper Prepared by the 5412 Committee
    frus1958-60v07p2 d45 | De Gaulle’s directorate memorandum | 1958 | Letter From President de Gaulle to President Eisenhower
    frus1958-60v10p1 d6 | NSC 5811/1 | 1958 | National Security Council Report
    frus1958-60v10p2 d46 | NSC 5808/1 | 1958 | National Security Council Report
    frus1958-60v10p2 d120 | NSC 5805 | 1958 | National Security Council Report
    frus1958-60v12 d5 | NSC 5801/1 | 1958 | National Security Council Report
    frus1958-60v12 d51 | NSC 5820/1 | 1958 | National Security Council Report
    frus1958-60v12 d257 | NSC 5821/1 | 1958 | National Security Council Report
    frus1958-60v13 d268 | NSC 5911/1 | 1959 | National Security Council Report
    frus1958-60v14 d8 | NSC 5818 | 1958 | National Security Council Report
    frus1958-60v14 d22 | NSC 6001 | 1960 | National Security Council Report
    frus1958-60v14 d27 | NSC 6005/1 | 1960 | National Security Council Report
    frus1958-60v15 d6 | NSC 5909/1 | 1959 | National Security Council Report
    frus1958-60v16 d12 | NSC 5809 | 1958 | National Security Council Report
    frus1958-60v16 d65 | NSC 6012 | 1960 | National Security Council Report
    frus1958-60v18 d237 | NSC 5817 | 1958 | National Security Council Report
    frus1961-63v01 d1 | Counterinsurgency Plan for Vietnam | 1961 | Paper Prepared by the Country Team Staff Committee
    frus1961-63v01 d42 | Gilpatric report on Vietnam | 1961 | Memorandum From the Deputy Secretary of Defense (Gilpatric)
    frus1961-63v01 d210 | Taylor Report on Vietnam | 1961 | Letter From the President’s Military Representative
    frus1961-63v03 d281 | State Department Cable 243 | 1963 | Telegram From the Department of State to the Embassy in
    frus1961-63v06 d67 | Kennedy’s letter of October 27 | 1962 | Telegram From the Department of State to the Embassy in the
    frus1961-63v08 d68 | NSAM 124 | 1962 | National Security Action Memorandum No. 124
    frus1961-63v08 d105 | NSAM 182 | 1962 | National Security Action Memorandum No. 182
    frus1961-63v10 d291 | Lansdale’s Cuba Project | 1962 | Program Review by the Chief of Operations, Operation
    frus1961-63v11 d84 | Khrushchev’s letter of October 26 | 1962 | Telegram From the Embassy in the Soviet Union to the
    frus1961-63v11 d91 | Khrushchev’s letter of October 27 | 1962 | Message From Chairman Khrushchev to President Kennedy
    frus1961-63v11 d95 | Kennedy’s letter of October 27 | 1962 | Telegram From the Department of State to the Embassy in the
    frus1961-63v11 d102 | Khrushchev’s letter of October 28 | 1962 | Message From Chairman Khrushchev to President Kennedy
    frus1961-63v11 d277 | NSAM 220 | 1963 | National Security Action Memorandum No. 220
    frus1961-63v16 d250 | NSAM 98 | 1961 | National Security Action Memorandum No. 98
    frus1961-63v21 d123 | NSAM 102 | 1961 | National Security Action Memorandum No. 102
    frus1961-63v22 d256 | NSAM 151 | 1962 | National Security Action Memorandum No. 151
    frus1961-63v22 d352 | NSAM 133 | 1962 | National Security Action Memorandum No. 133
    frus1961-63v23 d287 | NSAM 179 | 1962 | National Security Action Memorandum No. 179
    frus1961-63v25 d144 | Kennedy’s USIA mission statement | 1963 | Memorandum From President Kennedy to the Director of the
    frus1964-68v01 d84 | McNamara’s report of March 16 | 1964 | Memorandum From the Secretary of Defense (McNamara) to the
    frus1964-68v01 d87 | NSAM 288 | 1964 | National Security Action Memorandum No. 288
    frus1964-68v01 d345 | NSAM 314 | 1964 | National Security Action Memorandum No. 314
    frus1964-68v02 d242 | NSAM 328 | 1965 | National Security Action Memorandum No. 328
    frus1964-68v04 d102 | NSAM 343 | 1966 | National Security Action Memorandum No. 343
    frus1964-68v12 d30 | NSAM 294 | 1964 | National Security Action Memorandum No. 294
    frus1964-68v13 d65 | NSAM 322 | 1964 | National Security Action Memorandum No. 322
    frus1964-68v13 d159 | NSAM 345 | 1966 | National Security Action Memorandum No. 345
    frus1964-68v17 d4 | NSAM 304 | 1964 | National Security Action Memorandum No. 304
    frus1964-68v19 d542 | UN Resolution 242 | 1967 | United Nations Security Council Resolution 242
    frus1964-68v24 d586 | NSAM 295 | 1964 | National Security Action Memorandum No. 295
    frus1964-68v26 d29 | NSAM 278 | 1964 | National Security Action Memorandum No. 278
    frus1964-68v33 d5 | NSAM 277 | 1964 | National Security Action Memorandum No. 277
    frus1964-68v33 d56 | NSAM 341 | 1966 | National Security Action Memorandum No. 341
    frus1964-68v34 d82 | NSAM 342 | 1966 | National Security Action Memorandum No. 342
    frus1969-76v01 d29 | Nixon Doctrine | 1969 | Editorial Note
    frus1969-76v01 d60 | Nixon’s first foreign policy report | 1970 | Report by President Nixon to the Congress
    frus1969-76v01 d116 | Basic Principles of U.S.–Soviet Relations | 1972 | Paper Agreed Upon by the United States and the Soviet Union
    frus1969-76v02 d11 | NSDM 2 | 1969 | National Security Decision Memorandum 2
    frus1969-76v02 d13 | NSDM 4 | 1969 | National Security Decision Memorandum 4
    frus1969-76v02 d71 | NSDM 4 (revised) | 1969 | National Security Decision Memorandum 4 (Revised)
    frus1969-76v02 d79 | NSDM 26 | 1969 | National Security Decision Memorandum 26
    frus1969-76v02 d151 | NSDM 112 | 1971 | National Security Decision Memorandum 112
    frus1969-76v04 d136 | NSDM 76 | 1970 | National Security Decision Memorandum 76
    frus1969-76v04 d299 | NSDM 15 | 1969 | National Security Decision Memorandum 15
    frus1969-76v05 d312 | NSSM 107 | 1970 | National Security Study Memorandum 107
    frus1969-76v06 d4 | NSSM 1 | 1969 | National Security Study Memorandum 1
    frus1969-76v07 d25 | NSSM 99 | 1970 | National Security Study Memorandum 99
    frus1969-76v17 d14 | NSDM 17 | 1969 | National Security Decision Memorandum 17
    frus1969-76v17 d203 | Shanghai Communiqué | 1972 | Joint Statement Following Discussions With Leaders of the
    frus1969-76v19p1 d2 | NSSM 27 | 1969 | National Security Study Memorandum 27
    frus1969-76v19p1 d4 | NSSM 34 | 1969 | National Security Study Memorandum 34
    frus1969-76v19p1 d96 | NSDM 113 | 1971 | National Security Decision Memorandum 113
    frus1969-76v19p1 d132 | NSDM 161 | 1972 | National Security Decision Memorandum 161
    frus1969-76v19p1 d133 | NSSM 154 | 1972 | National Security Study Memorandum 154
    frus1969-76v19p2 d13 | NSDM 13 | 1969 | National Security Decision Memorandum 13
    frus1969-76v19p2 d94 | NSDM 130 | 1971 | National Security Decision Memorandum 130
    frus1969-76v20 d10 | NSSM 51 | 1969 | National Security Study Memorandum 51
    frus1969-76v21 d46 | NSSM 97 | 1970 | National Security Study Memorandum 97
    frus1969-76v21 d175 | NSDM 93 | 1970 | National Security Decision Memorandum 93
    frus1969-76v22 d95 | NSDM 302 | 1975 | National Security Decision Memorandum 302
    frus1969-76v23 d58 | Rogers Plan | 1969 | Paper Prepared in the Department of State
    frus1969-76v24 d91 | NSDM 92 | 1970 | National Security Decision Memorandum 92
    frus1969-76v24 d120 | NSDM 186 | 1972 | National Security Decision Memorandum 186
    frus1969-76v26 d226 | Sinai II Agreement | 1975 | Egyptian-Israeli Disengagement Agreement
    frus1969-76v27 d115 | NSDM 292 | 1975 | National Security Decision Memorandum 292
    frus1969-76v28 d6 | NSSM 39 | 1969 | National Security Study Memorandum 39
    frus1969-76v28 d23 | NSDM 38 | 1970 | National Security Decision Memorandum 38
    frus1969-76v29 d170 | NSDM 173 | 1972 | National Security Decision Memorandum 173
    frus1969-76v29 d262 | NSDM 34 | 1969 | National Security Decision Memorandum 34
    frus1969-76v30 d33 | NSSM 215 | 1975 | National Security Study Memorandum 215
    frus1969-76v32 d68 | NSDM 51 | 1970 | National Security Decision Memorandum 51
    frus1969-76v32 d100 | NSDM 74 | 1970 | National Security Decision Memorandum 74
    frus1969-76v32 d171 | NSDM 117 | 1971 | National Security Decision Memorandum 117
    frus1969-76v32 d243 | NSDM 158 | 1972 | National Security Decision Memorandum 158
    frus1969-76v32 d316 | ABM Treaty | 1972 | Treaty Between the United States and the Soviet Union
    frus1969-76v32 d317 | SALT I Interim Agreement | 1972 | Interim Agreement Between the United States and the Soviet
    frus1969-76v33 d7 | NSDM 197 | 1972 | National Security Decision Memorandum 197
    frus1969-76v33 d23 | NSDM 213 | 1973 | National Security Decision Memorandum 213
    frus1969-76v33 d91 | Vladivostok aide-mémoire | 1974 | Aide-Mémoire
    frus1969-76v33 d93 | NSDM 285 | 1975 | National Security Decision Memorandum 285
    frus1969-76v34 d2 | NSSM 3 | 1969 | National Security Study Memorandum 3
    frus1969-76v34 d39 | NSDM 16 | 1969 | National Security Decision Memorandum 16
    frus1969-76v34 d42 | NSSM 69 | 1969 | National Security Study Memorandum 69
    frus1969-76v34 d56 | NSDM 27 | 1969 | National Security Decision Memorandum 27
    frus1969-76v34 d139 | NSDM 53 | 1970 | National Security Decision Memorandum 53
    frus1969-76v35 d21 | NSDM 230 | 1973 | National Security Decision Memorandum 230
    frus1969-76v35 d31 | NSDM 242 | 1974 | National Security Decision Memorandum 242
    frus1969-76v35 d102 | NSSM 246 | 1976 | National Security Study Memorandum 246
    frus1969-76v36 d171 | NSSM 174 | 1973 | National Security Study Memorandum 174
    frus1969-76v37 d93 | NSSM 237 | 1976 | National Security Study Memorandum 237/Council on
    frus1969-76v38p1 d8 | “Year of Europe” speech | 1973 | Address by the President’s Assistant for National Security
    frus1969-76v38p1 d68 | Sonnenfeldt Doctrine | 1975 | Telegram From the Department of State to All European
    frus1969-76v38p2 d70 | Executive Order 11905 | 1976 | Executive Order 11905
    frus1969-76v38p2 d103 | Stanton Panel report | 1975 | Report of the Panel on International Information
    frus1969-76v39 d21 | NSSM 92 | 1970 | National Security Study Memorandum 92
    frus1969-76v39 d357 | NSDM 284 | 1975 | National Security Decision Memorandum 284
    frus1969-76v40 d136 | NSDM 91 | 1970 | National Security Decision Memorandum 91
    frus1969-76v40 d225 | NSDM 106 | 1971 | National Security Decision Memorandum 106
    frus1969-76v40 d285 | NSDM 125 | 1971 | National Security Decision Memorandum 125
    frus1969-76v41 d25 | NSSM 84 | 1969 | National Security Study Memorandum 84
    frus1969-76v41 d30 | NSSM 88 | 1970 | National Security Study Memorandum 88
    frus1969-76v41 d31 | NSSM 90 | 1970 | National Security Study Memorandum 90
    frus1969-76v41 d153 | NSDM 103 | 1971 | National Security Decision Memorandum 103
    frus1969-76v41 d154 | NSDM 104 | 1971 | National Security Decision Memorandum 104
    frus1969-76ve01 d237 | NSDM 70 | 1970 | National Security Decision Memorandum 70
    frus1969-76ve01 d375 | NSDM 62 | 1970 | National Security Decision Memorandum 62
    frus1969-76ve01 d390 | NSSM 125 | 1971 | National Security Study Memorandum 125
    frus1969-76ve01 d405 | NSDM 122 | 1971 | National Security Decision Memorandum 122
    frus1969-76ve02 d165 | NSDM 35 | 1969 | National Security Decision Memorandum 35
    frus1969-76ve02 d202 | NSDM 78 | 1970 | National Security Decision Memorandum 78
    frus1969-76ve02 d263 | NSSM 157 | 1972 | National Security Study Memorandum 157
    frus1969-76ve03 d5 | NSDM 225 | 1973 | National Security Decision Memorandum 225
    frus1969-76ve03 d9 | NSDM 240 | 1973 | National Security Decision Memorandum 240
    frus1969-76ve03 d14 | NSDM 260 | 1974 | National Security Decision Memorandum 260
    frus1969-76ve03 d18 | NSDM 288 | 1975 | National Security Decision Memorandum 288
    frus1969-76ve03 d25 | NSDM 320 | 1976 | National Security Decision Memorandum 320
    frus1969-76ve04 d97 | NSDM 92 | 1970 | National Security Decision Memorandum 92
    frus1969-76ve05p1 d26 | NSSM 11 | 1969 | National Security Study Memorandum 11
    frus1969-76ve05p2 d5 | NSSM 87 | 1970 | National Security Study Memorandum 87
    frus1969-76ve05p2 d132 | NSSM 160 | 1972 | National Security Study Memorandum 160
    frus1969-76ve07 d10 | NSSM 26 | 1969 | National Security Study Memorandum 26
    frus1969-76ve07 d275 | NSSM 156 | 1972 | National Security Study Memorandum 156
    frus1969-76ve09p1 d19 | NSSM 185 | 1973 | National Security Study Memorandum 185
    frus1969-76ve09p2 d18 | NSSM 198 | 1974 | National Security Study Memorandum 198
    frus1969-76ve09p2 d25 | NSSM 238 | 1976 | National Security Study Memorandum 238
    frus1969-76ve10 d1 | NSSM 15 | 1969 | National Security Study Memorandum 15
    frus1969-76ve10 d32 | NSSM 108 | 1970 | National Security Study Memorandum 108
    frus1969-76ve10 d111 | NSDM 160 | 1972 | National Security Decision Memorandum 160
    frus1969-76ve10 d536 | NSDM 64 | 1970 | National Security Decision Memorandum 64
    frus1969-76ve10 d549 | NSDM 115 | 1971 | National Security Decision Memorandum 115
    frus1969-76ve10 d555 | NSDM 131 | 1971 | National Security Decision Memorandum 131
    frus1969-76ve11p1 d1 | NSSM 173 | 1973 | National Security Study Memorandum 173
    frus1969-76ve11p1 d433 | NSDM 221 | 1973 | National Security Decision Memorandum 221
    frus1969-76ve12 d2 | NSSM 171 | 1973 | National Security Study Memorandum 171, Washington
    frus1969-76ve12 d23 | NSSM 235 | 1976 | National Security Study Memorandum 235, Washington, January
    frus1969-76ve12 d323 | NSSM 180 | 1973 | National Security Study Memorandum 180, Washington, May 1
    frus1969-76ve14p1 d113 | NSSM 200 | 1974 | National Security Study Memorandum 200, Washington, April
    frus1969-76ve14p1 d122 | NSDM 314 | 1975 | National Security Decision Memorandum 314, Washington
    frus1969-76ve14p2 d18 | NSDM 235 | 1973 | National Security Decision Memorandum 235
    frus1969-76ve14p2 d29 | NSSM 192 | 1974 | National Security Study Memorandum 192
    frus1969-76ve14p2 d50 | NSSM 202 | 1974 | National Security Study Memorandum 202
    frus1969-76ve14p2 d53 | NSDM 255 | 1974 | National Security Decision Memorandum 255
    frus1969-76ve15p1 d8 | NSDM 212 | 1973 | National Security Decision Memorandum 212/Council on
    frus1969-76ve15p1 d10 | NSDM 247 | 1974 | National Security Decision Memorandum 247/Council on
    frus1969-76ve15p2 d69 | NSDM 293 | 1975 | National Security Decision Memorandum 293
    frus1969-76ve15p2 d288 | NSDM 298 | 1975 | National Security Decision Memorandum 298
    frus1969-76ve15p2Ed2 d8 | NSSM 170 | 1973 | National Security Study Memorandum 170
    frus1969-76ve15p2Ed2 d69 | NSDM 293 | 1975 | National Security Decision Memorandum 293
    frus1969-76ve15p2Ed2 d330 | NSDM 299 | 1975 | National Security Decision Memorandum 299
    frus1977-80v01 d40 | Carter’s Notre Dame address | 1977 | Address by President Carter
    frus1977-80v01 d87 | Carter’s Annapolis speech | 1978 | Address by President Carter
    frus1977-80v01 d138 | Carter Doctrine | 1980 | Address by President Carter on the State of the Union
    frus1977-80v02 d46 | PRM-28 | 1977 | Presidential Review Memorandum/NSC–28
    frus1977-80v02 d119 | PD-30 | 1978 | Presidential Directive/NSC–30
    frus1977-80v04 d4 | PRM-10 | 1977 | Presidential Review Memorandum/NSC–10
    frus1977-80v04 d31 | PD-18 | 1977 | Presidential Directive/NSC–18
    frus1977-80v04 d91 | PD-41 | 1978 | Presidential Directive/NSC-41
    frus1977-80v08 d120 | U.S.–Soviet statement on the Middle East | 1977 | Telegram From Secretary of State Vance’s Delegation to
    frus1977-80v13 d24 | PRM-24 | 1977 | Presidential Review Memorandum/NSC 24
    frus1977-80v13 d171 | Normalization communiqué with China | 1978 | Backchannel Message From Secretary of State Vance and the
    frus1977-80v17p2 d11 | PRM-36 | 1978 | Presidential Review Memorandum/NSC–36
    frus1977-80v20 d16 | PD-21 | 1977 | Presidential Directive/NSC–21
    frus1977-80v21 d8 | Clifford’s Cyprus report | 1977 | Report by the President’s Personal Emissary to Greece
    frus1977-80v23 d9 | PD-6 | 1977 | Presidential Directive/NSC–6
    frus1977-80v24 d1 | PRM-17 | 1977 | Presidential Review Memorandum/NSC–17
    frus1977-80v26 d70 | PD-15 | 1977 | Presidential Directive/NSC–15
    frus1977-80v26 d259 | PRM-12 | 1977 | Presidential Review Memorandum/NSC–12
    frus1977-80v26 d271 | PD-13 | 1977 | Presidential Directive/NSC–13
    frus1977-80v26 d317 | PRM-15 | 1977 | Presidential Review Memorandum/NSC–15
    frus1977-80v27 d94 | PD-9 | 1977 | Presidential Directive/NSC 9
    frus1977-80v28 d7 | PD-2 | 1977 | Presidential Directive/NSC–2
    frus1977-80v28 d59 | PD-17 | 1977 | Presidential Directive/NSC–17
    frus1981-88v01 d69 | “Zero Option” speech | 1981 | Remarks by President Reagan
    frus1981-88v01 d99 | Reagan’s Eureka College speech | 1982 | Address by President Reagan
    frus1981-88v01 d104 | Reagan’s Westminster Address | 1982 | Address by President Reagan Before the British Parliament
    frus1981-88v01 d116 | Reagan Plan | 1982 | Address by President Reagan to the Nation
    frus1981-88v01 d145 | “Star Wars” speech | 1983 | Address by President Reagan to the Nation
    frus1981-88v01 d182 | Reagan’s “Ivan and Anya” speech | 1984 | Address by President Reagan to the Nation and Other
    frus1981-88v01 d303 | Reagan’s Brandenburg Gate speech | 1987 | Remarks by President Reagan
    frus1981-88v03 d260 | NSDD 75 | 1983 | National Security Decision Directive 75
    frus1981-88v04 d348 | NSDD 153 | 1985 | National Security Decision Directive 153
    frus1981-88v10 d18 | NSDD 54 | 1982 | National Security Decision Directive 54
    frus1981-88v11 d19 | NSDD 33 | 1982 | National Security Decision Directive 33
    frus1981-88v11 d24 | NSDD 36 | 1982 | National Security Decision Directive 36
    frus1981-88v11 d29 | NSDD 44 | 1982 | National Security Decision Directive 44
    frus1981-88v11 d36 | NSDD 53 | 1982 | National Security Decision Directive 53
    frus1981-88v11 d53 | NSDD 78 | 1983 | National Security Decision Directive 78
    frus1981-88v38 d143 | NSDD 96 | 1983 | National Security Decision Directive 96
    frus1981-88v41 d140 | NSDD 20 | 1982 | National Security Decision Directive 20
    frus1981-88v41 d168 | NSDD 43 | 1982 | National Security Decision Directive 43
    frus1981-88v41 d218 | NSSD 1–84 | 1984 | National Security Study Directive 1–84
    frus1981-88v41 d236 | NSDD 156 | 1985 | National Security Decision Directive 156
    frus1981-88v44p1 d47 | NSDD 173 | 1985 | National Security Decision Directive 173
    frus1981-88v44p1 d51 | NSDD 178 | 1985 | National Security Decision Directive 178
    frus1981-88v44p1 d76 | NSDD 192 | 1985 | National Security Decision Directive 192
    frus1981-88v44p1 d108 | NSDD 227 | 1986 | National Security Decision Directive 227
    frus1981-88v44p1 d152 | NSDD 250 | 1986 | National Security Decision Directive 250
    frus1981-88v44p1 d218 | NSDD 261 | 1987 | National Security Decision Directive 261
    frus1981-88v44p1 d272 | NSDD 312 | 1988 | National Security Decision Directive 312
    frus1989-92v31 d10 | NSR 14 | 1989 | National Security Review 14
    frus1989-92v31 d119 | NSD 40 | 1990 | National Security Directive 40
    """
}
