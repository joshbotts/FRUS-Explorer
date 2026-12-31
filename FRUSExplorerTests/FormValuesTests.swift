// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - FormValuesTests

/// What a form saves of the record that it was opened on, and what it follows while it stands open (L212): ``FormText``,
/// ``FormList``, and the forms that hold them. A research note's editor has its own tests, and `AnOpenFormTests` hosts the views.
///
/// Version history:
///   1.0 — L212: initial implementation
@Suite("L212: a form saves what was changed in it, and leaves the rest as another device has it")
@MainActor
struct FormValuesTests {

    @Test("A project's form saves the text that was changed in it, and leaves the other as another device has it")
    func aProjectsFormSavesWhatWasChanged() {
        let project = Project(name: "Berlin", researchQuestion: "Why then?")
        var name = FormText(project.name), question = FormText(project.researchQuestion ?? "")
        project.name = "Berlin and Vienna"
        question.text = " Why in August? \n"
        ProjectEditorView.write(name: name, researchQuestion: question, to: project)
        #expect(project.name == "Berlin and Vienna", "a name changed on another device went back")
        #expect(project.researchQuestion == "Why in August?")

        name.text = "Vienna"
        question = FormText("Why in August?")
        question.text = " "
        ProjectEditorView.write(name: name, researchQuestion: question, to: project)
        #expect(project.name == "Vienna" && project.researchQuestion == nil)
        // A space at the end is no change: the text is stored without it.
        name = FormText("Vienna")
        name.text = "Vienna "
        #expect(!name.isChanged)

        // While the form stands open, a text that nobody changed in it follows the project, and one that somebody did stays.
        name.follow("Vienna, 1961")
        #expect(name.text == "Vienna, 1961" && !name.isChanged)
        name.text = "Geneva"
        name.follow("Vienna, June 1961")
        #expect(name.text == "Geneva" && name.isChanged)
    }

    @Test("A list is saved as what was added to it and taken away, in the order the record has it")
    func aList() {
        let applied = { FormList.applying($0 as [String], since: $1, to: $2) }
        // Another device added c.
        #expect(applied(["a", "b"], ["a"], ["a", "c"]) == ["a", "c", "b"])
        // Taken away here, and by another device.
        #expect(applied([], ["a"], ["a", "c"]) == ["c"] && applied(["a", "b"], ["a", "b"], ["b"]) == ["b"])
        // Added in both places, once.
        #expect(applied(["a", "c"], ["a"], ["c", "a"]) == ["c", "a"])
        #expect(applied(["a"], ["a"], ["c", "a"]) == ["c", "a"], "a list that nobody changed here")
    }

    /// A prompt of the reader's, structured, as a form took it.
    private static func prompt() -> (prompt: SummarizationPrompt, opening: PromptEditorView.Instructions) {
        let schema = StructuredSummarySchema(fields: [.init(name: "Topic", description: "")])
        let prompt = SummarizationPrompt(name: "Trade", promptText: "Name the topic.", responseFormat: .structured(schema: schema),
                                         isStandard: false, schema: schema)
        return (prompt, .init(text: prompt.promptText, format: prompt.responseFormat))
    }

    @Test("A summary prompt's form saves the name or the instructions, whichever was changed, and the instructions whole")
    func aPrompt() {
        let (prompt, opening) = Self.prompt()
        var name = FormText(prompt.name)
        // Another device renamed it. Here the text was changed.
        prompt.name = "Trade and aid"
        let changed = PromptEditorView.instructions(text: " Name the topic and the country. ",
                                                    fields: [EditableField(name: "Topic", description: ""),
                                                             EditableField(name: " ", description: "with no name")])
        PromptEditorView.write(name: name, instructions: changed, since: opening, to: prompt)
        #expect(prompt.name == "Trade and aid" && prompt.promptText == "Name the topic and the country.")
        #expect(prompt.schema?.fields.map(\.name) == ["Topic"] && prompt.responseFormat == changed.format)

        // Another device made it prose. Here the name was changed.
        prompt.promptText = "In a sentence."
        prompt.responseFormat = .general
        prompt.schema = nil
        name.text = "Trade in 1949"
        PromptEditorView.write(name: name, instructions: opening, since: opening, to: prompt)
        #expect(prompt.name == "Trade in 1949" && prompt.promptText == "In a sentence." && prompt.schema == nil)
        #expect(PromptEditorView.instructions(text: "x", fields: nil).format == .general)
    }

    @Test("A tag's form saves its name where it was changed there, and leaves one that another device gave it")
    func aTag() {
        let tag = UserTag(name: "Airlift")
        var name = FormText(tag.name)
        tag.name = "Berlin airlift"
        TagEditorView.write(name, to: tag)
        #expect(tag.name == "Berlin airlift", "a name given on another device went back")
        name.text = " Vittles "
        TagEditorView.write(name, to: tag)
        #expect(tag.name == "Vittles")
        name = FormText(tag.name)
        name.text = " "
        TagEditorView.write(name, to: tag)
        #expect(tag.name == "Vittles", "a tag with no name can't be told from another")
    }

    @Test("Letting go of one of a project's sliders saves its weight, and leaves the others as another device has them")
    func aLeadsSlider() {
        let project = Project(name: "Berlin")
        // The page drew the first of these. Another device has given the project the second since.
        project.leadAxisWeights = "crossReference:0.9"
        project.leadAxisWeights = "crossReference:0.9,dateProximity:0.1"
        #expect(ProjectLeadsService.setWeight(0.4, for: .subseries, of: project))
        let weights = ProjectLeadsService.effectiveWeights(for: project)
        #expect(weights[.crossReference] == 0.9 && weights[.dateProximity] == 0.1 && weights[.subseries] == 0.4)
        // Let go where it stood.
        let stored = project.leadAxisWeights
        #expect(!ProjectLeadsService.setWeight(0.4, for: .subseries, of: project) && project.leadAxisWeights == stored)
    }

    @Test("Turning one of a visit packet's switches leaves the others as another device has set them")
    func aPacketsSwitches() {
        /// How often a switch has saved.
        final class Saves { var count = 0 }
        let plan = ArchiveVisitPlan(name: "Berlin blockade"), saves = Saves()
        let targets = TripPacketSheet.including(\.includeTargets, of: plan) { saves.count += 1 }
        let guidance = TripPacketSheet.including(\.includeCitationCrib, of: plan) { saves.count += 1 }
        #expect(targets.wrappedValue && !guidance.wrappedValue)
        plan.deliverables = ArchiveVisitDeliverables(includeLinks: false, includeCitationCrib: true)
        #expect(guidance.wrappedValue, "the switch doesn't show what another device set")
        targets.wrappedValue = false
        #expect(plan.deliverables == ArchiveVisitDeliverables(includeLinks: false, includeTargets: false, includeCitationCrib: true))
        #expect(saves.count == 1)
    }

    /// Who deletes a record while a form stands open on it.
    enum Deleter: String, CaseIterable, Sendable {
        /// Another device, by way of iCloud.
        case anotherDevice
        /// Another window here.
        case anotherWindow

        /// Deletes `record`, the one of its kind that `two` stores and the screens hold, and saves.
        @MainActor
        func delete<Model: PersistentModel>(_ record: Model, of two: TwoWriters) throws {
            switch self {
            case .anotherDevice:
                try two.elsewhere(.anotherContainer) { context, _, _ in
                    for row in try context.fetch(FetchDescriptor<Model>()) { context.delete(row) }
                }
            case .anotherWindow:
                two.screens.delete(record)
                try two.screens.save()
            }
            #expect(try ModelContext(try TwoWriters.open(two.url)).fetchCount(FetchDescriptor<Model>()) == 0, "nothing was deleted")
        }
    }

    @Test("A scope deleted while its form stands open is kept where something was changed in it, with its id and day, and only there",
          arguments: Deleter.allCases, [true, false])
    func aScopeDeletedUnderItsForm(by deleter: Deleter, changed: Bool) throws {
        let two = try TwoWriters([]), context = two.screens
        let scope = CustomVolumeScope(name: "Berlin", volumeIds: ["frus1961-63v14"])
        context.insert(scope)
        try context.save()
        let name = FormText(scope.name), opening = Set(scope.volumeIds), opened = (id: scope.id, createdAt: scope.createdAt)
        try deleter.delete(scope, of: two)

        let chosen = changed ? opening.union(["frus1961-63v15"]) : opening
        #expect(try CustomScopeEditorView.write(name: name, volumeIds: chosen, since: opening, to: scope, openedAs: opened,
                                                in: context) == changed)
        try context.save()
        let store = ModelContext(try TwoWriters.open(two.url)), stored = try store.fetch(FetchDescriptor<CustomVolumeScope>())
        #expect(stored.map(\.volumeIds) == (changed ? [["frus1961-63v14", "frus1961-63v15"]] : []))
        #expect(stored.allSatisfy { $0.id == opened.id && $0.createdAt == opened.createdAt && $0.name == "Berlin" })
    }

    @Test("A scope's form adds and takes away what was chosen in it, and leaves the rest as another device has it")
    func aScopesForm() throws {
        let two = try TwoWriters([]), context = two.screens
        let scope = CustomVolumeScope(name: "Berlin", volumeIds: ["frus1961-63v14", "frus1961-63v15"])
        context.insert(scope)
        try context.save()
        let name = FormText(scope.name), opening = Set(scope.volumeIds), opened = (id: scope.id, createdAt: scope.createdAt)
        scope.name = "Berlin and Vienna"
        scope.volumeIds.append("frus1961-63v05")
        #expect(try CustomScopeEditorView.write(name: name, volumeIds: ["frus1961-63v14", "frus1961-63v06"], since: opening, to: scope,
                                                openedAs: opened, in: context))
        #expect(scope.volumeIds == ["frus1961-63v05", "frus1961-63v06", "frus1961-63v14"] && scope.name == "Berlin and Vienna")
        #expect(try context.fetchCount(FetchDescriptor<CustomVolumeScope>()) == 1)
    }

    @Test("A summary prompt deleted while its form stands open is kept where something was changed in it, with its id and day, and only there",
          arguments: Deleter.allCases, [true, false])
    func aPromptDeletedUnderItsForm(by deleter: Deleter, changed: Bool) throws {
        let two = try TwoWriters([]), context = two.screens, (prompt, opening) = Self.prompt()
        context.insert(prompt)
        try context.save()
        let name = FormText(prompt.name), opened = (id: prompt.id, createdAt: prompt.createdAt)
        try deleter.delete(prompt, of: two)

        var instructions = opening
        if changed { instructions.text = "Name the topic and the country." }
        PromptEditorView.save(name: name, instructions: instructions, since: opening, onto: prompt, openedAs: opened, in: context)
        try context.save()
        let store = ModelContext(try TwoWriters.open(two.url)), stored = try store.fetch(FetchDescriptor<SummarizationPrompt>())
        #expect(stored.map(\.promptText) == (changed ? ["Name the topic and the country."] : []))
        #expect(stored.allSatisfy {
            $0.id == opened.id && $0.createdAt == opened.createdAt && $0.name == "Trade" && !$0.isStandard
                && $0.schema?.fields.map(\.name) == ["Topic"]
        })
    }

    @Test("A record may be read until it's deleted here, and a form doesn't read it after")
    func aRecordThatIsGone() throws {
        let container = try ModelContainer.makeTestContainer(), context = container.mainContext
        let scope = CustomVolumeScope(name: "Berlin", volumeIds: ["frus1961-63v14"])
        #expect(scope.whileReadable == nil, "a draft is in no context")
        context.insert(scope)
        try context.save()
        #expect(scope.whileReadable?.name == "Berlin")
        context.delete(scope)
        #expect(scope.whileReadable == nil)
        try context.save()
        #expect(scope.whileReadable == nil)
    }

    /// The sheet's function is the view's own, so it's read: it asks whether the field holds something not yet committed, and what
    /// it took from another device isn't written again.
    @Test("A visit packet's topic field follows the plan's topic, and writes only a topic that the plan doesn't have")
    func aPacketsTopic() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/TripPacket/TripPacketSheet.swift")
        let sheet = try String(contentsOf: file, encoding: .utf8).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        for part in [".onChange(of: plan.inquiryText) { _, stored in followTopic(stored) }",
                     "private func followTopic(_ stored: String?) { guard !TripPacketTopicSentence.isUncommitted(draft: topicDraft, "
                         + "edited: model?.topicSentence.edited) else { return } topicDraft = stored ?? \"\" }",
                     "if plan.inquiryText != topic { plan.inquiryText = topic try? modelContext.save() }"] {
            #expect(sheet.contains(part), "the packet's sheet no longer has: \(part)")
        }
        // The rule it asks: what the sheet has committed is what the plan has, and anything else is the reader's.
        #expect(!TripPacketTopicSentence.isUncommitted(draft: "", edited: nil))
        #expect(!TripPacketTopicSentence.isUncommitted(draft: "The airlift", edited: "The airlift"))
        #expect(TripPacketTopicSentence.isUncommitted(draft: "The airlift, 1948", edited: "The airlift"))
    }
}
