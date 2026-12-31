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

extension CorpusAnalyticsExport {

    // MARK: - CountedSet

    /// The set of documents that a chart counts, as the chart's saved files name it (row L194, the owner's answer 1023): one
    /// of the reader's own, or the documents a search looked in.
    ///
    /// Its sentences are the maps' for the same sets (`SemanticMapPlateScope`), so that a reader who saves a map and a chart
    /// of one working corpus finds it named alike in both.
    ///
    /// Version history:
    ///   1.0 — 2026-12-30: row L194
    public struct CountedSet: Equatable, Sendable {

        /// The kind of set, or `nil` for the documents a search looked in.
        let kind: ReaderSetRecord.Kind?
        /// Its name, as its scope's button has it.
        let name: String
        /// How many of its documents the chart counts: those in volumes the device has indexed.
        let counted: Int
        /// How many documents it names.
        let total: Int
        /// What narrowed the search whose documents these are, in the log's words, the set it was inside first; empty for one
        /// of the reader's sets.
        let narrowedBy: [String]

        /// One of the reader's sets.
        ///
        /// - Parameters:
        ///   - reading: What the set came to on this device.
        ///   - name: Its name.
        public init(_ reading: CorpusAnalyticsSetReading, name: String) {
            kind = reading.kind
            self.name = name
            counted = reading.documents.count
            total = reading.total
            narrowedBy = []
        }

        /// The documents a search looked in.
        ///
        /// - Parameters:
        ///   - search: The search.
        ///   - reading: What its documents came to.
        ///   - resources: The host's data files, which name a subject area.
        ///   - locale: The locale that writes the days and groups the counts.
        public init(search: AnalyticsSearchScope, reading: CorpusAnalyticsSetReading, resources: IndexingResources,
                    locale: Locale = .autoupdatingCurrent) {
            kind = nil
            name = AnalyticsSearchHandoff.searchScopeName
            counted = reading.documents.count
            total = reading.total
            var phrases: [String] = []
            if let documents = search.documents {
                phrases.append(CountCopy.phrase(
                    documents.count,
                    one: String(localized: "analytics.export.set.search.inside.documents.one",
                                defaultValue: "inside a set of %@ document"),
                    many: String(localized: "analytics.export.set.search.inside.documents.many",
                                 defaultValue: "inside a set of %@ documents"),
                    locale: locale))
            } else if let kind = search.set?.kind, let name = search.setName {
                phrases.append(Self.inside(kind, name: name))
            }
            narrowedBy = phrases + SearchScopeSignature.narrowingPhrases(of: search.filters, resources: resources, locale: locale)
        }

        /// The set a search was inside, among what narrowed it.
        private static func inside(_ kind: ReaderSetRecord.Kind, name: String) -> String {
            switch kind {
            case .workingCorpus:
                String(format: String(localized: "analytics.export.set.search.inside.workingCorpus %@",
                                      defaultValue: "inside the working corpus “%@”"), name)
            case .collection:
                String(format: String(localized: "analytics.export.set.search.inside.collection %@",
                                      defaultValue: "inside the collection “%@”"), name)
            case .savedSearch:
                String(format: String(localized: "analytics.export.set.search.inside.savedSearch %@",
                                      defaultValue: "inside the saved search “%@”"), name)
            case .tag:
                String(format: String(localized: "analytics.export.set.search.inside.tag %@",
                                      defaultValue: "inside the tag “%@”"), name)
            }
        }

        /// What the figure's facts line calls the set: its name, as the maps' does, or for a search what it is.
        var factsName: String {
            kind == nil ? String(localized: "analytics.export.set.search.facts",
                                 defaultValue: "The documents a search looked in") : name
        }

        /// What the method calls the set, after "Scope:".
        var scopeStatement: String {
            switch kind {
            case .workingCorpus:
                String(format: String(localized: "analytics.export.set.scope.workingCorpus %@",
                                      defaultValue: "the working corpus “%@”"), name)
            case .collection:
                String(format: String(localized: "analytics.export.set.scope.collection %@",
                                      defaultValue: "the collection “%@”"), name)
            case .tag:
                String(format: String(localized: "analytics.export.set.scope.tag %@", defaultValue: "the tag “%@”"), name)
            case .savedSearch:
                String(format: String(localized: "analytics.export.set.scope.savedSearch %@",
                                      defaultValue: "the saved search “%@”"), name)
            case nil:
                String(localized: "analytics.export.set.scope.search", defaultValue: "the documents a search looked in")
            }
        }

        /// What the counts cover, in the method.
        ///
        /// - Parameters:
        ///   - indexedVolumeCount: How many volumes the device has indexed, which is all that a saved search reaches.
        ///   - locale: The locale that groups the counts.
        /// - Returns: The sentences, which open "Corpus:".
        func corpusStatement(indexedVolumeCount: Int, locale: Locale) -> String {
            guard let kind else {
                return SemanticMapPlateScope.insideQuotes(String(
                    format: String(localized: "analytics.export.set.corpus.search %@",
                                   defaultValue: "Corpus: counts cover the %@."), searchedDocuments(locale: locale)))
            }
            let set = SemanticMapPlateScope.set(kind, name: name)
            if kind == .savedSearch {
                return String(format: String(localized: "analytics.export.set.corpus.savedSearch %@ %@",
                                             defaultValue: "Corpus: counts cover the %1$@ in the %2$@ indexed on this device."),
                              set.documents(counted, locale: locale), CountCopy.volumes(indexedVolumeCount, locale: locale))
            }
            guard counted < total else {
                return String(format: counted == 1
                    ? String(localized: "analytics.export.set.corpus.whole.one %@",
                             defaultValue: "Corpus: counts cover the %@ and nothing else. It is in a volume indexed on this device.")
                    : String(localized: "analytics.export.set.corpus.whole %@",
                             defaultValue: "Corpus: counts cover the %@ and nothing else. All of them are in volumes indexed on this device."),
                    set.documents(counted, locale: locale))
            }
            return SemanticMapPlateScope.insideQuotes(String(format: total - counted == 1
                ? String(localized: "analytics.export.set.corpus.partial.one %@ %@",
                         defaultValue: "Corpus: counts cover %1$@ of the %2$@. The other one is in a volume this device has not indexed.")
                : String(localized: "analytics.export.set.corpus.partial %@ %@",
                         defaultValue: "Corpus: counts cover %1$@ of the %2$@. The others are in volumes this device has not indexed."),
                counted.formatted(.number.locale(locale)), set.documents(total, locale: locale)))
        }

        /// The sentence a figure gains under a set.
        ///
        /// - Parameter locale: The locale that groups the counts.
        /// - Returns: "This figure only counts the 282 documents in the working corpus “Berlin airlift.”"
        func plateSentence(locale: Locale) -> String {
            let documents = kind.map { SemanticMapPlateScope.set($0, name: name).documents(total, locale: locale) }
                ?? searchedDocuments(locale: locale)
            return SemanticMapPlateScope.insideQuotes(counted < total
                ? String(format: String(localized: "analytics.plate.corpus.set.partial %@ %@",
                                        defaultValue: "This figure only counts %1$@ of the %2$@, the ones in volumes this device has indexed."),
                         counted.formatted(.number.locale(locale)), documents)
                : String(format: String(localized: "analytics.plate.corpus.set %@",
                                        defaultValue: "This figure only counts the %@."), documents))
        }

        /// The documents a search looked in, counted, with what narrowed it: "35 documents that a search looked in: inside the
        /// working corpus “Berlin airlift,” dated June 24, 1948, to May 12, 1949".
        private func searchedDocuments(locale: Locale) -> String {
            let documents = CountCopy.documents(counted, locale: locale)
            guard let first = narrowedBy.first else {
                return String(format: String(localized: "analytics.export.set.search.documents %@",
                                             defaultValue: "%@ that a search looked in"), documents)
            }
            // The set's name is quoted, and it's the first of them, so only the comma after it goes inside a mark.
            let rest = narrowedBy.dropFirst().joined(separator: ", ")
            let phrases = rest.isEmpty ? first : SemanticMapPlateScope.insideQuotes(first + ",") + " " + rest
            return String(format: String(localized: "analytics.export.set.search.documents.narrowed %@ %@",
                                         defaultValue: "%1$@ that a search looked in: %2$@"), documents, phrases)
        }
    }
}
