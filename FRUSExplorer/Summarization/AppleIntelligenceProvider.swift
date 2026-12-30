// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import FoundationModels
import OSLog

// MARK: - AppleIntelligenceProvider

/// Default `SummarizationProvider` backed by Apple Intelligence (on-device LLM).
///
/// ## Availability
/// `isAvailable` reflects `SystemLanguageModel.default.isAvailable` at call time.
/// Devices without Apple Intelligence hardware return `false`; the app hides all
/// summarization entry points in that case. No API key or network connection required.
///
/// ## Context window
/// The model states its window as `SystemLanguageModel.contextSize`, and it differs by device: 8,192
/// tokens on this project's M5 Mac under macOS 27.2 (variant "AFM 3 Core Advanced"), and the same in the
/// app on the iOS 27.0 simulator, which runs the Mac's model; 4,096 on every device before iOS and
/// macOS 27 (the SDK's back-deployed answer). A command-line tool spawned in that simulator read 0, and
/// still answered a prompt of 7,414 tokens. Apple's forum reply on thread 843063 puts the iPhone 17
/// Pro, 17 Pro Max and Air on the advanced model under iOS 27 and the iPhone 15 Pro and 16 on a 3B model
/// with 4K. `contextWindowTokenLimit` is three quarters of that window, read at each request, and never
/// below 3,072 or above 6,144 (``tokenLimit(forContextSize:)``): 6,144 on an 8K model, 3,072 on any
/// other. It bounds the prompt only. The window holds the prompt and the answer together, so the other
/// quarter is the answer's room, and an answer that runs past it throws
/// `LanguageModelError.contextSizeExceeded` once it is written.
///
/// ## An answer past the window (2026-11-01)
/// The framework throws the same error for a prompt over the window and for an answer that ran past
/// it. ``summarize(request:prompt:)`` throws `SummarizationError.answerOverranWindow` for the second,
/// which `SummarizationService` asks for once more, and leaves the first as it is
/// (``answerOverranWindow(promptTokens:contextSize:)``). Measured on the Mac under macOS 27.2:
/// - a prompt of 13,194 tokens was refused in 0.1 s, as `contextSizeExceeded(8192, 13248)`, its own
///   count with the chat template's 54;
/// - a prompt of 8,023 failed after 11.1 s, as `contextSizeExceeded(8192, 8194)`, the window and the
///   answer's first tokens past it.
///
/// No answer length is capped (`GenerationOptions.maximumResponseTokens`; the owner's decision of
/// 2026-11-01). A capped answer comes back cut with no error, and only iOS and macOS 27 report its
/// length. A Meeting Record capped at 200 tokens kept all four headings, its last field cut
/// mid-sentence, and `StructuredSectionAnswer` would have read it as whole. Caps of 1,024 tokens for
/// plain text and 3,072 for a structured answer would have saved about 1% of the time measured.
///
/// Measured 2026-10-31 on the Mac, against 3,072: 22 long documents, 1870 to 1988, under the Standard
/// Summary and the Meeting Record, one run of each at each limit. 6,144 took 31% less time and made half
/// the model calls, and its summaries named as much of each document: of eight equal parts, a Meeting
/// Record kept 7.5 against 7.1, and a Standard Summary 1.9 for each hundred words against 1.8. 7,168 lost
/// one run when an answer ran past the window. `Planning/DEVELOPMENT-PLAN.md` has the measurement.
/// The service's estimate of a text's tokens is ``SummarizationService/estimateTokens(_:)``.
///
/// ## Structured output
/// A `.structured` prompt's answer is generated as plain text, its fields asked for as Markdown headings
/// in the session's instructions, and read back into the JSON object stored as
/// `GeneratedSummary.responseText`: a string per field, keyed by the field's name
/// (`StructuredSectionAnswer`, 2026-10-31). Until then it was guided generation over a
/// `DynamicGenerationSchema`, which the on-device model declined for most FRUS documents (38 of 270
/// in the measurement `StructuredSectionAnswer` records, against 108 of 108 as plain text).
///
/// ## Guardrails (#1765)
/// Every prompt runs on Apple's `permissiveContentTransformations` guardrails (``model``), the mode
/// Apple gives for transforming supplied text, summarizing included. Under the default guardrails the
/// Standard Summary of the Long Telegram (`frus1946v06/d475`) failed in 3 of 3 runs on a Mac under
/// macOS 27.2, at its third or fourth chunk of five; under the permissive ones it summarized in 3 of 3,
/// and fourteen other documents of the volume summarized under both (2026-10-31; the owner chose the
/// permissive mode that day for plain-text prompts). A structured prompt kept the default guardrails
/// while it was guided generation, since Apple's mode behaves as the default for any answer that is not
/// a `String`; as plain text it takes the permissive mode too, and the owner chose that the same day.
/// When the model still declines, ``summarize(request:prompt:)`` throws
/// `SummarizationError.contentRefused` in place of the framework's error, so every surface that prints
/// the failure reads a sentence a reader can act on.
///
/// Version history:
///   1.0 — Session 19: initial implementation
///   1.1 — #1765: plain-text prompts on the permissive guardrails; a guardrail stop or refusal is
///          thrown as `SummarizationError.contentRefused`
///   1.2 — 2026-10-31: a structured prompt is answered as plain text under headings on the permissive
///          guardrails and read back into its fields, where guided generation was declined
///   1.3 — 2026-10-31: `contextWindowTokenLimit` is three quarters of the model's stated window, from
///          3,072 to 6,144, where it was 3,072 on every device; the window is logged once a launch
///   1.4 — 2026-11-01: an answer that ran past the window, where the prompt fitted, is thrown as
///          `SummarizationError.answerOverranWindow`
///   1.5 — L20 (#1920, HCD-5): `AppleIntelligenceAvailability`, beside it in this file, says why it is
///          unavailable; `isAvailable` is unchanged
actor AppleIntelligenceProvider: SummarizationProvider {

    // MARK: - Shared Instance

    static let shared = AppleIntelligenceProvider()
    private init() {}

    /// The log the provider writes the model's window to, once a launch.
    private static let log = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "Summarization")

    /// Whether this launch has logged the model's window.
    private var hasLoggedContextSize = false

    // MARK: - SummarizationProvider

    /// The prompt budget for one request: three quarters of the model's stated window, from 3,072 to
    /// 6,144 (see header comment). The first read of a launch logs the window it was taken from.
    var contextWindowTokenLimit: Int {
        let contextSize = Self.model.contextSize
        let limit = Self.tokenLimit(forContextSize: contextSize)
        if !hasLoggedContextSize {
            hasLoggedContextSize = true
            Self.logContextSize(contextSize, limit: limit)
        }
        return limit
    }

    /// The least prompt budget: the one the app used on every device until 2026-10-31, kept for a
    /// 4,096-token window and for a window the model states as 0 (as one process in the iOS 27.0
    /// simulator read it) or anything under 4,096.
    static let minimumTokenLimit = 3_072

    /// The greatest prompt budget: three quarters of 8,192, the largest window measured. A larger window
    /// is held to it until it is measured too.
    static let maximumTokenLimit = 6_144

    /// The prompt budget for a model whose window is `contextSize` tokens: three quarters of it, from
    /// ``minimumTokenLimit`` to ``maximumTokenLimit``.
    static func tokenLimit(forContextSize contextSize: Int) -> Int {
        min(maximumTokenLimit, max(minimumTokenLimit, contextSize / 4 * 3))
    }

    /// Logs the model's window, its variant where the system names one, and the budget taken from it,
    /// so a device's figure can be read from its log.
    private static func logContextSize(_ contextSize: Int, limit: Int) {
        var variant = "unnamed"
        if #available(iOS 27.0, macOS 27.0, *) {
            variant = model.variant.displayName
        }
        log.notice("On-device model: \(variant, privacy: .public), context \(contextSize, privacy: .public) tokens, prompt budget \(limit, privacy: .public)")
    }

    /// `nonisolated` so DocumentView can read this from the `@MainActor` without an
    /// `await`. `SystemLanguageModel.default.isAvailable` is a safe synchronous read;
    /// no actor state is mutated here.
    nonisolated var isAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    func summarize(
        request: SummarizationRequest,
        prompt: SummarizationPromptSnapshot
    ) async throws -> SummarizationResult {
        guard isAvailable else { throw SummarizationError.providerUnavailable }

        let body = request.chunks.joined(separator: "\n\n")
        let promptText = prompt.promptText
            .replacingOccurrences(of: "{{DOCUMENT}}", with: body)

        let text: String
        do {
            switch prompt.responseFormat {
            case .general:
                text = try await generalResponse(promptText: promptText)
            case .structured(let schema):
                text = try await structuredResponse(promptText: promptText, schema: schema)
            }
        } catch {
            if await answerRanPastTheWindow(error, promptText: promptText) {
                throw SummarizationError.answerOverranWindow
            }
            let structured: Bool
            if case .structured = prompt.responseFormat { structured = true } else { structured = false }
            throw Self.translatingRefusal(error, structured: structured)
        }

        return SummarizationResult(
            text: text,
            responseFormat: prompt.responseFormat,
            wasChunked: false   // SummarizationService sets the final wasChunked flag
        )
    }

    // MARK: - Guardrails

    /// The on-device model every prompt runs on, under Apple's `permissiveContentTransformations`
    /// guardrails (#1765).
    ///
    /// It is Apple's mode for turning supplied text into text, such as summarizing an article: a request
    /// that generates a `String` does not throw a guardrail violation in it, though the model may still
    /// decline by writing a refusal as its answer. Every prompt generates a `String` since 2026-10-31,
    /// a structured one included (``structuredJSON(fromAnswer:schema:)``). Under the default
    /// guardrails the same plain-text answers under headings summarized 52 of 54 documents; the two
    /// stops were the classifier's, one of them on the Long Telegram's fourth chunk.
    static var model: SystemLanguageModel {
        SystemLanguageModel(guardrails: .permissiveContentTransformations)
    }

    // MARK: - Structured answers

    /// The JSON a structured summary stores, read from the model's answer under `schema`'s headings
    /// (`StructuredSectionAnswer`).
    ///
    /// Throws `SummarizationError.contentRefused(structured: true)` when a field's heading is missing:
    /// a refusal written as the answer has none, and storing it would put the refusal in the summary.
    /// None of the 441 answers of the two full runs of 2026-10-31 (297 on the permissive guardrails,
    /// 144 on the default) lacked a heading.
    static func structuredJSON(fromAnswer answer: String, schema: StructuredSummarySchema) throws -> String {
        guard let values = StructuredSectionAnswer.values(in: answer, schema: schema) else {
            throw SummarizationError.contentRefused(structured: true)
        }
        return StructuredSectionAnswer.jsonString(values, schema: schema)
    }

    // MARK: - Refusals

    /// `error` as `SummarizationError.contentRefused` when it is the model's guardrails stopping the
    /// request or the model declining to answer, and `error` unchanged otherwise (#1765).
    ///
    /// Both error families are read: an app built with the iOS and macOS 27 SDKs is thrown the new
    /// `LanguageModelError` on those systems (measured on macOS 27.2: a guardrail stop arrived as
    /// `LanguageModelError.guardrailViolation`, which `GenerationError` does not match) and the
    /// deprecated `LanguageModelSession.GenerationError` under iOS and macOS 26. A refusal's own
    /// explanation is not asked for (`SummarizationError.contentRefused`).
    static func translatingRefusal(_ error: any Error, structured: Bool) -> any Error {
        if #available(iOS 27.0, macOS 27.0, *), let modelError = error as? LanguageModelError {
            switch modelError {
            case .guardrailViolation, .refusal:
                return SummarizationError.contentRefused(structured: structured)
            default:
                return error
            }
        }
        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .guardrailViolation, .refusal:
                return SummarizationError.contentRefused(structured: structured)
            default:
                return error
            }
        }
        return error
    }

    // MARK: - What the model lacks (row L198)

    /// What stopped the model for good, in either error family, where trying again in a moment won't do.
    enum Lack {
        /// Its files aren't on the device yet.
        case model
        /// It doesn't support the document's language, or the device's.
        case language
        /// The prompt and the document are over the window they share. A long document is cut into parts that fit beside the
        /// prompt, so it's the prompt that has to be shorter.
        case room
    }

    /// What `error` says the model lacks, or `nil` for one that may pass: too many requests, one already being answered, or a
    /// wait that ran out.
    static func lack(in error: any Error) -> Lack? {
        if isContextOverflow(error) { return .room }
        if #available(iOS 27.0, macOS 27.0, *) {
            if let modelError = error as? LanguageModelError, case .unsupportedLanguageOrLocale = modelError { return .language }
            if let systemError = error as? SystemLanguageModel.Error, case .assetsUnavailable = systemError { return .model }
        }
        switch error as? LanguageModelSession.GenerationError {
        case .unsupportedLanguageOrLocale: return .language
        case .assetsUnavailable: return .model
        default: return nil
        }
    }

    // MARK: - An answer past the window

    /// Whether `error` is the model's window overflowing, in either error family: iOS and macOS 27's
    /// `LanguageModelError.contextSizeExceeded`, or 26's `GenerationError.exceededContextWindowSize`.
    static func isContextOverflow(_ error: any Error) -> Bool {
        if #available(iOS 27.0, macOS 27.0, *), let modelError = error as? LanguageModelError,
           case .contextSizeExceeded = modelError {
            return true
        }
        if let generationError = error as? LanguageModelSession.GenerationError,
           case .exceededContextWindowSize = generationError {
            return true
        }
        return false
    }

    /// Whether a window overflow was the answer's: true when the prompt's own count is under the window.
    ///
    /// A prompt over the window is refused before any answer is written, so a prompt under it means the
    /// answer ran on. The count leaves out the chat template's 54 tokens and a structured prompt's
    /// instructions, about 100 more. Only a prompt within those few tokens of the window could be
    /// misread, and the budget keeps prompts well short of it: the largest of the 2026-10-31 sweep's
    /// chunks was 5,961 tokens at 6,144 and 2,935 at 3,072, under three quarters of their windows. With
    /// no count (`promptTokens` nil, before iOS and macOS 26.4), or no window stated (0), the overflow is
    /// taken as the answer's. A wrong guess costs one more refusal, measured at 0.1 s.
    static func answerOverranWindow(promptTokens: Int?, contextSize: Int) -> Bool {
        guard let promptTokens, contextSize > 0 else { return true }
        return promptTokens < contextSize
    }

    /// Whether `error` is an answer that ran past the window: a window overflow where the prompt,
    /// counted by the model (iOS and macOS 26.4 and later), is under the window.
    private func answerRanPastTheWindow(_ error: any Error, promptText: String) async -> Bool {
        guard Self.isContextOverflow(error) else { return false }
        var promptTokens: Int?
        if #available(iOS 26.4, macOS 26.4, *) {
            promptTokens = try? await Self.model.tokenCount(for: promptText)
        }
        return Self.answerOverranWindow(promptTokens: promptTokens, contextSize: Self.model.contextSize)
    }

    // MARK: - Private

    private func generalResponse(promptText: String) async throws -> String {
        let session = LanguageModelSession(model: Self.model)
        let response = try await session.respond(to: promptText)
        return response.content
    }

    /// The prompt's own text as the request, its fields as headings in the session's instructions.
    private func structuredResponse(
        promptText: String,
        schema: StructuredSummarySchema
    ) async throws -> String {
        let session = LanguageModelSession(model: Self.model,
                                           instructions: StructuredSectionAnswer.instructions(for: schema))
        let response = try await session.respond(to: promptText)
        return try Self.structuredJSON(fromAnswer: response.content, schema: schema)
    }
}

// MARK: - AppleIntelligenceAvailability

/// Why Apple Intelligence can or cannot summarize on this device, and what a surface says when it
/// cannot (L20, #1920, HCD-5).
///
/// Until L20 every surface read `SystemLanguageModel.default.isAvailable` alone, so a device that
/// runs Apple Intelligence with it switched off, or whose model was still downloading, was told
/// "Apple Intelligence is not available on this device": a dead end, where a setting or a wait would
/// do. The seven surfaces that said so take their sentence from ``unavailableSentence(notEligible:consequence:)``:
/// the iPhone and iPad rail's summary (`panel.summary.unavailable`), the Mac rail's
/// (`summary.unavailable.explanation`), both Settings ▸ Summarization panes
/// (`settings.summarization.availability.unavailable`), a batch run's blocker
/// (`bg.summarizer.blocked.model`), the summarizer's error (`summ.error.unavailable`) and a
/// collection headnote's Regenerate (`collection.inspector.headnote.regen.unavailable`).
///
/// A device that cannot run Apple Intelligence keeps each surface's sentence as it was; so does a
/// reason this SDK does not name, since nothing is known of what would help.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-5): initial implementation
enum AppleIntelligenceAvailability: Equatable, Sendable {

    /// Apple Intelligence can summarize here.
    case available
    /// The device can run Apple Intelligence, and it is switched off in Settings.
    case notEnabled
    /// The device can run Apple Intelligence, and its model is not ready yet: still downloading, as a
    /// rule, which the system does by itself as the network, the battery and the load allow.
    case modelNotReady
    /// The device cannot run Apple Intelligence, or the system gives a reason this SDK does not name.
    case notEligible

    /// The system's answer now: a live read, which no view observes, so a surface reads it as it draws.
    static var current: AppleIntelligenceAvailability {
        AppleIntelligenceAvailability(SystemLanguageModel.default.availability)
    }

    /// Reads the system's answer.
    ///
    /// - Parameter availability: `SystemLanguageModel`'s availability.
    init(_ availability: SystemLanguageModel.Availability) {
        switch availability {
        case .available:
            self = .available
        case .unavailable(let reason):
            switch reason {
            case .appleIntelligenceNotEnabled: self = .notEnabled
            case .modelNotReady: self = .modelNotReady
            case .deviceNotEligible: self = .notEligible
            @unknown default: self = .notEligible
            }
        }
    }

    /// Whether Apple Intelligence can summarize here.
    var isAvailable: Bool { self == .available }

    /// What a surface says when Apple Intelligence cannot summarize here.
    ///
    /// - Parameters:
    ///   - notEligible: The surface's own sentence for a device that cannot run Apple Intelligence,
    ///     the one every reason had until L20. It is also what an available device is told, which a
    ///     surface asks only when something else is missing, as a headnote's Regenerate does.
    ///   - consequence: What the surface adds after the reason when Apple Intelligence is switched
    ///     off or not ready, where its own sentence said more than the reason; `nil` when it did not.
    /// - Returns: For a device that is not eligible, `notEligible`; switched off, where to turn it on;
    ///   not ready, to try again later; each of the last two followed by `consequence`.
    func unavailableSentence(notEligible: String, consequence: String? = nil) -> String {
        let reason: String
        switch self {
        case .available, .notEligible: return notEligible
        case .notEnabled: reason = Self.notEnabledSentence
        case .modelNotReady: reason = Self.modelNotReadySentence
        }
        guard let consequence else { return reason }
        return reason + " " + consequence
    }

    /// The reason given when Apple Intelligence is switched off, with where to turn it on.
    static let notEnabledSentence: String = {
        #if os(macOS)
        String(localized: "ai.availability.notEnabled.mac",
               defaultValue: "Apple Intelligence is turned off on this Mac. Turn it on in System Settings → Apple Intelligence & Siri to generate summaries here.")
        #else
        String(localized: "ai.availability.notEnabled",
               defaultValue: "Apple Intelligence is turned off on this device. Turn it on in Settings → Apple Intelligence & Siri to generate summaries here.")
        #endif
    }()

    /// The reason given when Apple Intelligence's model is not ready.
    static let modelNotReadySentence = String(localized: "ai.availability.modelNotReady",
        defaultValue: "Apple Intelligence is not ready on this device yet: its model may still be downloading. Try again later.")
}
