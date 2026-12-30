// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DisplayGroup

/// Documents and pages that a cross-reference graph draws as one circle, because the canvas has no room for each of them
/// (row L190, #2427).
///
/// The network groups them by volume and, where that's still too many, by the volumes' years
/// (``CrossReferenceGraphDisplay/groupedDisplay(nodes:edges:grouping:openKeys:)``); the timeline by date
/// (``CrossReferenceGraphDisplay/dateGroupedDisplay(nodes:edges:dateValues:canvasWidth:canvasHeight:openKeys:domain:)``). The graph
/// itself keeps every document, and so do the reference list, VoiceOver and the graph's saves.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation, in place of the volume clusters of a graph with more than 30 direct
///          references and the timeline's date clusters
public struct DisplayGroup: Equatable, Sendable {

    /// What the documents are to the one at the graph's center, which gives the circle its color. Documents of two kinds never
    /// share a group.
    public enum Relation: String, CaseIterable, Sendable {
        /// They cite it.
        case inbound
        /// It cites them.
        case outbound
        /// They're two hops from it or more.
        case extended
    }

    /// What the documents have in common.
    public enum Basis: Equatable, Sendable {
        /// Their volume, by its name: "FRUS, 1951, vol. I".
        case volume(String)
        /// The years of their volumes: "1951", "1952–1954".
        case years(String)
        /// Their own dates: "1949–1950", "Jan–Aug 1950".
        case dates(String)
    }

    /// What the documents are to the one at the center.
    public let relation: Relation
    /// What they have in common.
    public let basis: Basis
    /// The documents and pages, by their nodes' keys.
    public let memberKeys: [String]
    /// How many of them are documents.
    public let documentCount: Int
    /// How many are pages, which name no one document (`DisplayNode.isPageNode`).
    public let pageCount: Int

    /// How many documents and pages the group stands for.
    public var count: Int { documentCount + pageCount }

    /// What the group's documents have in common, by itself: "FRUS, 1951, vol. I", "1952–1954", "Jan–Aug 1950".
    public var name: String {
        switch basis {
        case .volume(let name), .years(let name), .dates(let name): name
        }
    }

    /// Whether the group is one of dates, which only a timeline draws.
    public var isOfDates: Bool { if case .dates = basis { true } else { false } }

    /// The group of `members`, which share `basis` and are of `relation`.
    init(relation: Relation, basis: Basis, members: [DisplayNode]) {
        self.relation = relation
        self.basis = basis
        memberKeys = members.map(\.id)
        pageCount = members.count(where: \.isPageNode)
        documentCount = members.count - pageCount
    }

    // MARK: Words

    /// "844 documents and 98 pages": documents and pages counted in one phrase, the pages left out where there are none, and
    /// the documents likewise.
    ///
    /// - Parameters:
    ///   - documents: How many documents.
    ///   - pages: How many pages.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The phrase.
    public static func countPhrase(documents: Int, pages: Int, locale: Locale = .autoupdatingCurrent) -> String {
        let documentPhrase = CountCopy.documents(documents, locale: locale)
        guard pages > 0 else { return documentPhrase }
        let pagePhrase = CountCopy.phrase(pages,
                                          one: String(localized: "graph.groups.pages.one %@", defaultValue: "%@ page"),
                                          many: String(localized: "graph.groups.pages.many %@", defaultValue: "%@ pages"),
                                          locale: locale)
        guard documents > 0 else { return pagePhrase }
        return String(format: String(localized: "graph.groups.documentsAndPages %@ %@", defaultValue: "%1$@ and %2$@"),
                      documentPhrase, pagePhrase)
    }

    /// The line above a graph drawn in groups: "844 documents and 98 pages, in groups. Select one to open it." (the owner's
    /// answer 1014).
    ///
    /// - Parameters:
    ///   - documents: How many documents the canvas draws, alone or in a group.
    ///   - pages: How many pages.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The line.
    public static func note(documents: Int, pages: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "graph.groups.note %@", defaultValue: "%@, in groups. Select one to open it."),
               countPhrase(documents: documents, pages: pages, locale: locale))
    }

    /// The group in words, for a panel: "115 documents and 4 pages from FRUS, 1951, vol. I", "306 documents and 20 pages from the
    /// volumes of 1952–1954", "150 documents and 22 pages, 1949–1950".
    ///
    /// - Parameter locale: The locale that groups the counts.
    /// - Returns: The words.
    public func title(locale: Locale = .autoupdatingCurrent) -> String {
        let counted = Self.countPhrase(documents: documentCount, pages: pageCount, locale: locale)
        switch basis {
        case .volume(let name):
            return String(format: String(localized: "graph.group.volume %@ %@", defaultValue: "%1$@ from %2$@"), counted, name)
        case .years(let years):
            return String(format: String(localized: "graph.group.years %@ %@", defaultValue: "%1$@ from the volumes of %2$@"),
                          counted, years)
        case .dates(let dates):
            return String(format: String(localized: "graph.group.dates %@ %@", defaultValue: "%1$@, %2$@"), counted, dates)
        }
    }

    /// The group's label on the canvas, line by line, its name above and its count last: "1951", "vol. I", "119 docs".
    ///
    /// - Parameter locale: The locale that groups the count.
    /// - Returns: The lines, two or more.
    public func labelLines(locale: Locale = .autoupdatingCurrent) -> [String] {
        let name = switch basis {
        case .volume(let name): GraphNodeLabels.volumeNameLines(name, yearsApart: true)
        case .years(let years): [years]
        case .dates(let dates): [dates]
        }
        return name + [CountCopy.docs(count, locale: locale)]
    }
}

// MARK: - GraphGrouping

/// How far the network draws a graph's documents in groups, the finest first (row L190, #2427): only as far as the canvas needs.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
public enum GraphGrouping: Int, CaseIterable, Comparable, Sendable {
    /// Every document is a circle of its own.
    case none
    /// The documents two hops away or more are grouped by volume.
    case fartherByVolume
    /// So are the direct references, those that cite and those that are cited apart.
    case byVolume
    /// The farther documents are grouped by their volumes' years, and the direct references by volume.
    case fartherByYears
    /// All are grouped by their volumes' years.
    case byYears

    public static func < (a: GraphGrouping, b: GraphGrouping) -> Bool { a.rawValue < b.rawValue }

    /// Whether documents of `relation` are grouped by volume, by years or not at all.
    fileprivate func basis(for relation: DisplayGroup.Relation) -> (byVolume: Bool, byYears: Bool) {
        let isFarther = relation == .extended
        return (byVolume: self >= (isFarther ? .fartherByVolume : .byVolume),
                byYears: self >= (isFarther ? .fartherByYears : .byYears))
    }
}

// MARK: - The groups

/// What the canvas draws of a graph it has no room for (row L190, #2427), over the nodes and edges as built
/// (``buildDisplayNodesAndEdges(graph:centralKey:downloadedVolumeIds:volumeName:)``, ``attachingUnits(_:to:edges:)``).
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation; the timeline's grouping by date was `dateClusteredDisplay`
extension CrossReferenceGraphDisplay {

    /// A graph as the canvas draws it: some documents in groups, the rest as they were.
    public struct GroupedDisplay: Sendable {
        /// The nodes drawn, groups among them.
        public let nodes: [DisplayNode]
        /// The edges between them: a group's stand for every reference its documents make or take.
        public let edges: [DisplayEdge]
        /// The groups the reader opened, of those this display would draw closed.
        public let openGroups: Set<String>
        /// On a timeline, the documents of those groups, which stand by themselves at their dates.
        public internal(set) var openedDocuments: Set<String> = []

        /// Whether the graph is in groups, open ones included, which the line above it says.
        public var isInGroups: Bool { !openGroups.isEmpty || nodes.contains { $0.group != nil } }
    }

    // MARK: How far to group

    /// The side of the square of canvas each circle has, at or above which a network is drawn whole. Where circles have 60 to 75
    /// points a side, half of them have room for a name, and below that fewer (measured 2026-12-29 over 95 graphs of the series).
    public static let roomToStandAlone: Double = 60

    /// The side each circle has once a graph is in groups: more than ``roomToStandAlone``, since a group's label is of three
    /// lines.
    static let roomInGroups: Double = 70

    /// The margin the network layout keeps from the canvas's edges, inside which its circles share the room.
    public static let networkMargin: Double = 32

    /// The side of the square of canvas each of `circles` has.
    static func room(for circles: Int, canvasWidth: Double, canvasHeight: Double) -> Double {
        let width = max(canvasWidth - 2 * networkMargin, 1), height = max(canvasHeight - 2 * networkMargin, 1)
        return (width * height / Double(max(circles, 1))).squareRoot()
    }

    /// How far the network groups a graph on a canvas: not at all where every circle has ``roomToStandAlone``, and otherwise as
    /// finely as gives each ``roomInGroups``, or as far as grouping goes.
    ///
    /// Give it the canvas without the line that says the graph is in groups, or the line could decide whether it's shown.
    ///
    /// - Parameters:
    ///   - nodes: The graph's nodes as built, with their archival nodes.
    ///   - edges: The edges built with them.
    ///   - canvasWidth: The canvas's width.
    ///   - canvasHeight: The canvas's height.
    /// - Returns: The grouping.
    public static func grouping(nodes: [DisplayNode], edges: [DisplayEdge],
                                canvasWidth: Double, canvasHeight: Double) -> GraphGrouping {
        if room(for: nodes.count, canvasWidth: canvasWidth, canvasHeight: canvasHeight) >= roomToStandAlone { return .none }
        let archival = archivalNodes(edges: edges, nodes: nodes)
        for grouping in GraphGrouping.allCases.dropFirst() {
            let sets = documentSets(nodes: nodes, grouping: grouping, openKeys: []).sets
            let grouped = sets.reduce(0) { $0 + $1.members.count }
            let hidden = sets.reduce(0) { $0 + $1.members.reduce(0) { $0 + (archival[$1.id]?.count ?? 0) } }
            let circles = nodes.count - grouped - hidden + sets.count
            if room(for: circles, canvasWidth: canvasWidth, canvasHeight: canvasHeight) >= roomInGroups { return grouping }
        }
        return .byYears
    }

    // MARK: By volume and by years

    /// A graph's network with its documents in groups as far as `grouping` says.
    ///
    /// - A set of one document stays that document.
    /// - Opening a group of years draws its volumes' groups in its place, and opening a volume's draws its documents. A group of
    ///   years whose documents are all of one volume is that volume's, since there'd be nothing else to open it into.
    /// - An archival node is drawn while the document whose footnote cites it is.
    /// - A group's edges stand for every reference its documents make or take, and carry no footnote's text.
    ///
    /// The output is the same for the same input.
    ///
    /// - Parameters:
    ///   - nodes: The graph's nodes as built, with their archival nodes.
    ///   - edges: The edges built with them.
    ///   - grouping: How far to group (``grouping(nodes:edges:canvasWidth:canvasHeight:)``).
    ///   - openKeys: The groups the reader opened, by their nodes' keys.
    /// - Returns: The display.
    public static func groupedDisplay(nodes: [DisplayNode], edges: [DisplayEdge], grouping: GraphGrouping,
                                      openKeys: Set<String> = []) -> GroupedDisplay {
        guard grouping != .none else { return GroupedDisplay(nodes: nodes, edges: edges, openGroups: []) }
        let (sets, open) = documentSets(nodes: nodes, grouping: grouping, openKeys: openKeys)
        let drawn = drawing(sets.map { (key: $0.key, group: $0.group, members: $0.members) }, over: nodes, edges: edges,
                            keepingText: false)
        return GroupedDisplay(nodes: drawn.nodes, edges: drawn.edges, openGroups: open)
    }

    /// The closed groups to open, the outermost first, for the document `nodeKey` to be drawn by itself: its volumes' years, then
    /// its volume.
    ///
    /// - Parameters:
    ///   - nodeKey: The document's node key.
    ///   - nodes: The graph's nodes as built.
    ///   - grouping: How far the network is grouped.
    ///   - openKeys: The groups that are open already.
    /// - Returns: The groups' keys, none for a document that's drawn by itself.
    public static func groupKeys(holding nodeKey: String, nodes: [DisplayNode], grouping: GraphGrouping,
                                 openKeys: Set<String>) -> [String] {
        var keys: [String] = []
        while keys.count < 2, let set = documentSets(nodes: nodes, grouping: grouping, openKeys: openKeys.union(keys)).sets
            .first(where: { $0.members.contains { $0.id == nodeKey } }) {
            keys.append(set.key)
        }
        return keys
    }

    /// A set of documents that a grouping draws as one circle.
    private struct DocumentSet {
        let key: String
        let group: DisplayGroup
        let members: [DisplayNode]
    }

    /// The sets of two documents or more that `grouping` makes of `nodes` with `openKeys` opened, by relation and then by key; and
    /// which of `openKeys` this grouping would draw closed.
    private static func documentSets(nodes: [DisplayNode], grouping: GraphGrouping,
                                     openKeys: Set<String>) -> (sets: [DocumentSet], open: Set<String>) {
        var byVolume: [String: [DisplayNode]] = [:], byYears: [String: [DisplayNode]] = [:]
        var relations: [String: DisplayGroup.Relation] = [:], open = Set<String>()
        func add(_ node: DisplayNode, to key: String, _ relation: DisplayGroup.Relation, _ sets: inout [String: [DisplayNode]]) {
            sets[key, default: []].append(node)
            relations[key] = relation
        }
        for node in nodes {
            guard let relation = relation(of: node), let volumeId = node.volumeId else { continue }
            let basis = grouping.basis(for: relation)
            if basis.byYears, let years = volumeYears(of: volumeId) {
                add(node, to: "years/\(relation.rawValue)/\(years)", relation, &byYears)
            } else if basis.byVolume {
                add(node, to: "volume/\(relation.rawValue)/\(volumeId)", relation, &byVolume)
            }
        }
        // Years the reader opened, and those of one volume, give their documents to their volumes.
        for (key, members) in byYears {
            let isOpen = openKeys.contains(key) && members.count > 1
            let isOneVolume = Set(members.map(\.volumeId)).count == 1
            guard isOpen || isOneVolume, let relation = relations[key] else { continue }
            if isOpen, !isOneVolume { open.insert(key) }
            for node in members { add(node, to: "volume/\(relation.rawValue)/\(node.volumeId ?? "")", relation, &byVolume) }
            byYears[key] = nil
        }
        for (key, members) in byVolume where openKeys.contains(key) {
            if members.count > 1 { open.insert(key) }
            byVolume[key] = nil
        }
        let sets = byYears.merging(byVolume) { first, _ in first }.compactMap { key, members -> DocumentSet? in
            guard members.count > 1, let relation = relations[key], let volumeId = members[0].volumeId else { return nil }
            let basis: DisplayGroup.Basis = key.hasPrefix("years/")
                ? .years(FRUSShortCitation.years(fromSubseries: volumeYears(of: volumeId) ?? volumeId))
                : .volume(members[0].volumeName ?? volumeId)
            return DocumentSet(key: key, group: DisplayGroup(relation: relation, basis: basis, members: members), members: members)
        }
        let order = DisplayGroup.Relation.allCases
        return (sets.sorted {
            let a = order.firstIndex(of: $0.group.relation) ?? 0, b = order.firstIndex(of: $1.group.relation) ?? 0
            return a != b ? a < b : $0.key < $1.key
        }, open)
    }

    /// What a document is to the one at the center, or `nil` for the center itself, an archival node and a group.
    private static func relation(of node: DisplayNode) -> DisplayGroup.Relation? {
        switch node.kind {
        case .inbound: .inbound
        case .outbound: .outbound
        case .extended: .extended
        case .central, .group, .unit, .centralFileClass: nil
        }
    }

    /// The years a volume's id opens with, as the catalog writes a subseries: `frus1952-54v02p1` → "1952-54". `nil` for an id that
    /// opens with none, a side-loaded volume's.
    private static func volumeYears(of volumeId: String) -> String? {
        volumeId.prefixMatch(of: /frus([0-9]{4}(?:-[0-9]{2})?)/).map { String($0.1) }
    }

    /// Each document's archival nodes, by the document's key: the ones whose edge comes from it.
    private static func archivalNodes(edges: [DisplayEdge], nodes: [DisplayNode]) -> [String: [String]] {
        let archival = Set(nodes.lazy.filter(\.terminatesWalk).map(\.id))
        guard !archival.isEmpty else { return [:] }
        var byDocument: [String: [String]] = [:]
        for edge in edges where archival.contains(edge.target) { byDocument[edge.source, default: []].append(edge.target) }
        return byDocument
    }

    /// `nodes` and `edges` with each of `groups` drawn as one node, after the documents and before the archival nodes. The
    /// archival nodes of a group's documents go with them, and the edges between two of its documents.
    ///
    /// - Parameter keepingText: Whether a group's edges carry its documents' footnotes, as a timeline's do.
    private static func drawing(_ groups: [(key: String, group: DisplayGroup, members: [DisplayNode])], over nodes: [DisplayNode],
                                edges: [DisplayEdge], keepingText: Bool) -> (nodes: [DisplayNode], edges: [DisplayEdge]) {
        guard !groups.isEmpty else { return (nodes, edges) }
        let archival = archivalNodes(edges: edges, nodes: nodes)
        var groupOf: [String: String] = [:], hidden = Set<String>()
        for group in groups {
            for member in group.members {
                groupOf[member.id] = group.key
                hidden.insert(member.id)
                hidden.formUnion(archival[member.id] ?? [])
            }
        }
        let kept = nodes.filter { !hidden.contains($0.id) }
        let circles = groups.map {
            DisplayNode(id: $0.key, kind: .group($0.group), metadata: nil, isDownloaded: $0.members.allSatisfy(\.isDownloaded),
                        degree: $0.members.map(\.degree).min() ?? 1)
        }

        // One edge for each two circles, whatever the edges it stands for, so that `DisplayEdge.id` stays unique.
        struct Joined { var type: ReferenceType; var contexts: [String] = []; var count = 0; var degree = Int.max }
        var joined: [String: Joined] = [:], order: [(id: String, source: String, target: String)] = []
        var drawnEdges: [DisplayEdge] = []
        for edge in edges {
            let source = groupOf[edge.source] ?? edge.source, target = groupOf[edge.target] ?? edge.target
            guard source != target, !hidden.contains(target) else { continue }
            guard source != edge.source || target != edge.target else {
                drawnEdges.append(edge)
                continue
            }
            let id = "\(source)->\(target)"
            if joined[id] == nil { order.append((id, source, target)) }
            var join = joined[id] ?? Joined(type: edge.referenceType)
            join.count += edge.referenceCount
            join.degree = min(join.degree, edge.degree)
            if keepingText { join.contexts.append(contentsOf: edge.contexts) }
            if edge.referenceType != .editorialNote { join.type = .footnote }
            joined[id] = join
        }
        drawnEdges += order.compactMap { entry in
            joined[entry.id].map {
                DisplayEdge(source: entry.source, target: entry.target, referenceType: $0.type, contexts: $0.contexts,
                            referenceCount: $0.count, degree: $0.degree == .max ? 1 : $0.degree)
            }
        }
        return (kept.filter { !$0.terminatesWalk } + circles + kept.filter(\.terminatesWalk), drawnEdges)
    }

    // MARK: By date, on the timeline

    /// The least documents a timeline draws as one: fewer, and each keeps its own place.
    static let leastInDateGroup = 4

    /// The width of timeline a group of dates gathers: the documents that would stand within it are drawn as one.
    static let dateGroupWidth: Double = 52

    /// A graph's timeline with the documents that would lie on one another in groups by date (Session 162, and row L190).
    ///
    /// Dated documents are swept in the order of their dates, and those within ``dateGroupWidth`` of the first of them make a
    /// group, where there are ``leastInDateGroup`` or more. **The documents that cite the one at the center, those it cites and
    /// the farther ones are swept apart**, so a group has one color and the direct references aren't lost among the rest: until
    /// row L190 one group could hold all three, and "542 docs · Feb 1952" held documents of November 1950 to December 1953. A
    /// group is named for the span of its dates. Its documents' archival nodes go with them, where they stayed behind and
    /// filled the Undated column.
    ///
    /// Positions are the timeline's own (``timelineLayout(nodes:edges:dateValues:centralKey:canvasWidth:canvasHeight:domain:)``): the
    /// same span of dates, over a plot that ends short of the Undated band. The band holds what's left in it, so its width
    /// depends on the groups and theirs on it: the sweep runs again until the band stays as wide.
    ///
    /// Groups in `openKeys` are left open, and the others are as they are with none open. The output is the same for the same
    /// input.
    ///
    /// - Parameters:
    ///   - nodes: The graph's nodes as built, with their archival nodes.
    ///   - edges: The edges built with them.
    ///   - dateValues: Each node's date value (``buildDateValues(for:)``).
    ///   - canvasWidth: The canvas's width.
    ///   - canvasHeight: The canvas's height, which with the width sets the band's.
    ///   - openKeys: The groups the reader opened, by their nodes' keys.
    ///   - domain: The brushed range, or `nil` for the whole span. A document outside it is in no group.
    /// - Returns: The display, and each group's place on the axis: the middle of its documents' dates, by their mean.
    public static func dateGroupedDisplay(
        nodes: [DisplayNode],
        edges: [DisplayEdge],
        dateValues: [String: TimeInterval],
        canvasWidth: Double,
        canvasHeight: Double,
        openKeys: Set<String>,
        domain: ClosedRange<TimeInterval>? = nil
    ) -> (display: GroupedDisplay, groupDateValues: [String: TimeInterval]) {
        let whole = GroupedDisplay(nodes: nodes, edges: edges, openGroups: [])
        /// A node's date, or `nil` where it has none or the brushed range leaves it out.
        func date(_ node: DisplayNode) -> TimeInterval? {
            guard let value = dateValues[node.id] else { return nil }
            if let domain, !domain.contains(value) { return nil }
            return value
        }
        let all = nodes.compactMap(date)
        guard let first = domain?.lowerBound ?? all.min(), let last = domain?.upperBound ?? all.max(), last > first else {
            return (whole, [:])
        }
        /// The dated documents of one relation to the center, in the order of their dates.
        func documents(_ relation: DisplayGroup.Relation) -> [DatedDocument] {
            var documents: [DatedDocument] = []
            for node in nodes where Self.relation(of: node) == relation {
                if let value = date(node) { documents.append(DatedDocument(node: node, date: value)) }
            }
            return documents.sorted { a, b in a.date != b.date ? a.date < b.date : a.node.id < b.node.id }
        }
        let dated = DisplayGroup.Relation.allCases.map { (relation: $0, documents: documents($0)) }
        let spans = SpanNames()
        let padLeading: Double = 56
        var margin = undatedBand(count: undatedNodes(nodes: nodes.filter { !$0.terminatesWalk }, edges: [], dateValues: dateValues,
                                                     domain: domain).count,
                                 canvasWidth: canvasWidth, canvasHeight: canvasHeight).trailingMargin
        var groups: [(key: String, group: DisplayGroup, members: [DisplayNode], date: TimeInterval)] = []
        for _ in 0..<4 {
            let plotWidth = max(canvasWidth - padLeading - margin, 1)
            func x(_ date: TimeInterval) -> Double { (date - first) / (last - first) * plotWidth }
            groups = []
            for (relation, documents) in dated {
                var start = 0
                while start < documents.count {
                    var end = start + 1
                    while end < documents.count, x(documents[end].date) - x(documents[start].date) <= dateGroupWidth { end += 1 }
                    let swept = documents[start..<end], members = swept.map { $0.node }
                    start = end
                    guard members.count >= leastInDateGroup, let earliest = swept.first, let latest = swept.last else { continue }
                    let group = DisplayGroup(relation: relation, basis: .dates(spans.name(from: earliest.date, to: latest.date)), members: members)
                    groups.append(("dates/\(relation.rawValue)/\(earliest.node.id)", group, members,
                                   swept.reduce(0) { $0 + $1.date } / Double(swept.count)))
                }
            }
            let drawn = drawing(groups.map { (key: $0.key, group: $0.group, members: $0.members) }, over: nodes, edges: edges, keepingText: true)
            let dates = dateValues.merging(groups.map { ($0.key, $0.date) }) { date, _ in date }
            let parked = undatedNodes(nodes: drawn.nodes, edges: drawn.edges, dateValues: dates, domain: domain)
            let next = undatedBand(count: parked.count, canvasWidth: canvasWidth, canvasHeight: canvasHeight).trailingMargin
            if next == margin { break }
            margin = next
        }
        // The groups are settled closed, as the reader sees them, and then those they opened are open. An opened group's archival
        // nodes can widen the band, and a sweep over what it left would gather other documents and close the group again.
        let open = groups.filter { openKeys.contains($0.key) }, closed = groups.filter { !openKeys.contains($0.key) }
        let drawn = drawing(closed.map { (key: $0.key, group: $0.group, members: $0.members) }, over: nodes, edges: edges, keepingText: true)
        return (GroupedDisplay(nodes: drawn.nodes, edges: drawn.edges, openGroups: Set(open.map(\.key)),
                               openedDocuments: Set(open.flatMap { $0.members.map(\.id) })),
                Dictionary(closed.map { ($0.key, $0.date) }, uniquingKeysWith: { first, _ in first }))
    }

    /// A document and its date on the timeline.
    private struct DatedDocument {
        let node: DisplayNode
        let date: TimeInterval
    }

    /// Names the spans of a timeline's groups: "Feb 1950", "Jan–Aug 1950", "1949–1950".
    ///
    /// Its formatters are made once for all the groups of a layout, since a drag of the brush lays the timeline out at every step.
    struct SpanNames {
        private let calendar = Calendar(identifier: .gregorian)
        private let year = SpanNames.formatter("y"), month = SpanNames.formatter("MMM"), monthAndYear = SpanNames.formatter("MMM y")

        private static func formatter(_ template: String) -> DateFormatter {
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.setLocalizedDateFormatFromTemplate(template)
            return formatter
        }

        /// The name of the span from `first` to `last`, in the process's locale and time zone.
        func name(from first: TimeInterval, to last: TimeInterval) -> String {
            let (a, b) = (Date(timeIntervalSinceReferenceDate: first), Date(timeIntervalSinceReferenceDate: last))
            guard calendar.component(.year, from: a) == calendar.component(.year, from: b) else {
                return "\(year.string(from: a))–\(year.string(from: b))"
            }
            guard calendar.component(.month, from: a) == calendar.component(.month, from: b) else {
                return "\(month.string(from: a))–\(monthAndYear.string(from: b))"
            }
            return monthAndYear.string(from: a)
        }
    }

    // MARK: The way back to the center

    /// The line that leads each circle back to the one at the center: for every node, the node one step nearer that its
    /// strongest tie joins it to (row L190).
    ///
    /// Only these lines pull in the network past one hop, and only these keep their strength in a graph drawn in groups. A
    /// graph of groups has a line between nearly every two of them, and when each pulled, the groups drew one another into a
    /// knot around the center.
    ///
    /// Nodes are taken in steps out from the center. In each step the node with the fewest ways back goes first, and takes the
    /// one that bears the fewest others for its strength, so that the circles spread around the nodes they hang from.
    ///
    /// - Parameters:
    ///   - nodes: The nodes drawn.
    ///   - edges: The edges between them.
    ///   - centralKey: The central document's node key.
    /// - Returns: The node each one leads to, by its key. The central document has none, and neither has a node with no way back,
    ///   which a graph built whole doesn't hold.
    public static func leads(nodes: [DisplayNode], edges: [DisplayEdge], centralKey: String) -> [String: String] {
        let index = Dictionary(nodes.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let center = index[centralKey] else { return [:] }
        // Each node's neighbors, in the order of the edges, with how many references join the two either way.
        var ties = [[(neighbor: Int, strength: Int)]](repeating: [], count: nodes.count)
        var slots = [[Int: Int]](repeating: [:], count: nodes.count)
        for edge in edges {
            guard let a = index[edge.source], let b = index[edge.target], a != b else { continue }
            for (from, to) in [(a, b), (b, a)] {
                if let slot = slots[from][to] {
                    ties[from][slot].strength += edge.referenceCount
                } else {
                    slots[from][to] = ties[from].count
                    ties[from].append((to, edge.referenceCount))
                }
            }
        }
        var leads: [String: String] = [:]
        var load = [Int](repeating: 0, count: nodes.count)
        var reached: Set<Int> = [center]
        var step = [center]
        /// Whether a node goes to `a` before `b`: the least burdened for its strength, and then the strongest.
        func isBetter(_ a: (node: Int, strength: Int), than b: (node: Int, strength: Int)) -> Bool {
            // load / strength, compared without dividing.
            let x = load[a.node] * b.strength, y = load[b.node] * a.strength
            return x != y ? x < y : a.strength > b.strength
        }
        while !step.isEmpty {
            var found: [Int] = []
            var ways: [Int: [(node: Int, strength: Int)]] = [:]
            for node in step {
                for tie in ties[node] where !reached.contains(tie.neighbor) {
                    if ways[tie.neighbor] == nil { found.append(tie.neighbor) }
                    ways[tie.neighbor, default: []].append((node, tie.strength))
                }
            }
            // The fewest ways back first, and the first found among equals.
            let choices = found.map { ways[$0]?.count ?? 0 }
            let order = found.indices.sorted { choices[$0] != choices[$1] ? choices[$0] < choices[$1] : $0 < $1 }
            for node in order.map({ found[$0] }) {
                guard var best = ways[node]?.first else { continue }
                for way in ways[node] ?? [] where isBetter(way, than: best) { best = way }
                load[best.node] += 1
                leads[nodes[node].id] = nodes[best.node].id
            }
            reached.formUnion(found)
            step = order.map { found[$0] }
        }
        return leads
    }
}
