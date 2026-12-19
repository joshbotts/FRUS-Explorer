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

// MARK: - LibraryPlace

/// Where a host's volumes are, for the kit's sentences that say so (#2197).
///
/// The app holds the volumes a reader downloaded, on the reader's own device, and its sentences say "this device" and
/// "you have not downloaded". A host that serves its volumes from a server to every reader, as the web edition does,
/// holds every volume it serves, and those sentences are false there. A host passes `.server` wherever the kit takes a
/// place, and the kit prints its server sentence in place of the device's: "indexed on this server", "this server does
/// not serve".
///
/// Each server sentence has a key of its own, written beside the device's, with an EditableContent block, so the copy
/// rules and the owner govern both. Every member that takes a place has a form without one, which prints the device's
/// sentence, so the app passes nothing new and prints what it printed.
///
/// Where a place is taken:
/// - Related Documents' Beyond your library sentence: `RelatedDocumentsCounts.offIndexCaption(documents:volumes:isCapped:place:locale:)`;
/// - the semantic map's availability lens (`SemanticMapLens`' `displayName(for:)`, `legend(for:)`,
///   `plateColoring(for:)` and `plateColorSentence(for:)`), and the map's and the series maps' exports
///   (`SemanticMapExport.provenance`, `SeriesMapsExport.chronologyProvenance` and `graphProvenance`);
/// - an analytics export's host and indexed volumes (`AnalyticsProvenance.Host.place`,
///   `AnalyticsProvenance.IndexedVolumes.place`), and the corpus lines of About the Series' and the archival
///   dashboards' exports, which take a `place:` of their own;
/// - a working corpus's coverage (`WorkingCorpusResolution.coverageDescription(for:)`) and its save's statement
///   (`WorkingCorpusCapture.statement(coverage:notes:place:locale:)`), and the word cloud's coverage caveat;
/// - the method appendix's host (`QueryMethodAppendix.Host.place`);
/// - a collection's page (`CollectionItemHTMLRenderer.place`) and its word cloud (`CollectionWordCloud.place`);
/// - the Archives Visit packet (`TripPacketExporter.place`).
///
/// The notes on words counted or compared as printed keep the device's words in either place.
///
/// Version history:
///   1.0 — 2026-12-19 (#2197): initial implementation, for the web edition
public enum LibraryPlace: Sendable, Hashable, CaseIterable {
    /// The reader's own device, which holds the volumes the reader downloaded: the app's.
    case device
    /// A server, which holds every volume it serves to its readers: the web edition's.
    case server
}
