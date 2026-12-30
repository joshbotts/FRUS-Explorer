// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SummarizationRequest

/// Input to a single `SummarizationProvider.summarize` call.
///
/// For short documents, `chunks` contains one element (the full body text).
/// For long documents chunked by `SummarizationService`, each element is one chunk.
/// On a synthesis pass, `chunks` contains the per-chunk partial summaries;
/// `isSynthesisPass` distinguishes this from a normal content call.
///
/// Version history:
///   1.0 — Session 19: initial implementation
struct SummarizationRequest: Sendable {
    let documentId: String
    let volumeId: String
    /// Pre-chunked text pieces. Single element for short documents.
    let chunks: [String]
    /// `true` when this call combines partial chunk summaries into a final result.
    let isSynthesisPass: Bool
}

// MARK: - SummarizationResult

/// Output from a single `SummarizationProvider.summarize` call.
///
/// `wasChunked` is always `false` from the provider's perspective. Providers process
/// one request at a time and have no knowledge of chunking. `SummarizationService`
/// sets `GeneratedSummary.wasChunked = true` when it applied the chunking pipeline.
///
/// Version history:
///   1.0 — Session 19: initial implementation
struct SummarizationResult: Sendable {
    let text: String
    let responseFormat: ResponseFormat
    /// Always `false` from a provider; `SummarizationService` sets the final flag.
    let wasChunked: Bool
}

// MARK: - SummarizationPromptSnapshot

/// A `Sendable` value capturing the fields needed from `SummarizationPrompt`.
///
/// `SummarizationPrompt` is a SwiftData `@Model` class and not `Sendable`. Callers
/// on the `@MainActor` (or wherever the prompt is accessible) create a snapshot before
/// crossing into any actor boundary. This lets `SummarizationService` and
/// `SummarizationProvider` implementations remain purely actor-isolated without
/// holding a non-`Sendable` reference to the SwiftData model.
///
/// Version history:
///   1.0 — Session 19: initial implementation
struct SummarizationPromptSnapshot: Sendable {
    let id: UUID
    let promptText: String
    let responseFormat: ResponseFormat

    init(from prompt: SummarizationPrompt) {
        id = prompt.id
        promptText = prompt.promptText
        responseFormat = prompt.responseFormat
    }

    init(id: UUID, promptText: String, responseFormat: ResponseFormat) {
        self.id = id
        self.promptText = promptText
        self.responseFormat = responseFormat
    }
}

// MARK: - SummarizationError

/// Errors that can occur during summarization.
///
/// Version history:
///   1.0 — Session 19: initial implementation
///   1.1 — Session 32: added `Equatable` conformance (with manual `==`) to support
///          equality checks in unit tests without exposing associated values
///   1.2 — #1765: `contentRefused`, the model's guardrails or refusal in a sentence a reader can act
///          on, where the framework's own text (*The model's safety guardrails were triggered.*) reached
///          the reader as it was
///   1.3 — 2026-10-31: a structured prompt's refusal no longer says the model holds structured prompts
///          to stricter rules: they are answered as plain text on the same guardrails since that day
///   1.4 — 2026-11-01: `answerOverranWindow`, an answer that ran past the model's window, which
///          `SummarizationService` asks for once more
///   1.5 — L20 (#1920, HCD-5): `providerUnavailable` says why (`AppleIntelligenceAvailability`)
///   1.6 — 2026-12-29 (row L198, issue 2403; the owner's answer 978): `sentence(for:)`, what a reader is told of any summary
///          that fails, where the framework's own text reached them; and `notSaved`
enum SummarizationError: Error, ReadableError, Equatable {
    /// The device does not have Apple Intelligence hardware or model assets available.
    case providerUnavailable
    /// The document contains no extractable text.
    case emptyDocumentText
    /// The synthesis pass after chunking failed.
    case synthesisFailed(underlying: Error)
    /// The summary was written and couldn't be saved (row L198): the save's error.
    case notSaved(underlying: Error)
    /// The on-device model would not summarize this content: its guardrails stopped the request, or it
    /// declined to answer (#1765). `structured` says the prompt asked for a structured answer; a
    /// structured answer that lacks one of its fields' headings, as a refusal written as the answer
    /// does, is thrown as this too (`AppleIntelligenceProvider.structuredJSON(fromAnswer:schema:)`).
    /// The model's own explanation of a refusal is not quoted (the owner's decision of 2026-10-31): it
    /// is a second model call, and for the Long Telegram it read *I've already explained…*.
    case contentRefused(structured: Bool)
    /// The model's answer ran past the window it shares with the prompt, where the prompt fitted
    /// (2026-11-01). The provider throws it in place of the framework's error once the answer is written,
    /// and `SummarizationService` asks for that one answer once more; when the second runs past the
    /// window too, the summary fails with this. The framework's error is left as it is when the prompt
    /// itself was over the window (`AppleIntelligenceProvider.answerOverranWindow(promptTokens:contextSize:)`).
    case answerOverranWindow

    static func == (lhs: SummarizationError, rhs: SummarizationError) -> Bool {
        switch (lhs, rhs) {
        case (.providerUnavailable, .providerUnavailable): return true
        case (.emptyDocumentText, .emptyDocumentText): return true
        case (.synthesisFailed, .synthesisFailed): return true
        case (.notSaved, .notSaved): return true
        case (.answerOverranWindow, .answerOverranWindow): return true
        case let (.contentRefused(lhsStructured), .contentRefused(rhsStructured)):
            return lhsStructured == rhsStructured
        default: return false
        }
    }

    var errorDescription: String? {
        switch self {
        case .providerUnavailable:
            // L20 (#1920, HCD-5): why, where turning it on or waiting would do; read as the error is
            // shown, so it says what holds then.
            return AppleIntelligenceAvailability.current.unavailableSentence(
                notEligible: String(
                    localized: "summ.error.unavailable",
                    defaultValue: "Apple Intelligence is not available on this device."
                ))
        case .emptyDocumentText:
            return String(
                localized: "summ.error.empty",
                defaultValue: "The document contains no text to summarize."
            )
        case .synthesisFailed(let underlying):
            // The same whichever pass met it: which pass it was is no use to the reader.
            return (underlying as? any ReadableError)?.errorDescription ?? Self.sentence(forModel: underlying)
        case .notSaved:
            return String(
                localized: "summ.error.notSaved",
                defaultValue: "The app couldn’t save the summary. Make sure this device has free space, then try again."
            )
        case .contentRefused(let structured):
            if structured {
                let standardName = String(localized: "prompt.template.standard.name",
                                          defaultValue: "Standard Summary")
                return String(
                    localized: "summ.error.refused.structured",
                    defaultValue: "Apple Intelligence declined to summarize this document with a structured prompt. A plain-text prompt such as “\(standardName)” may succeed."
                )
            }
            return String(
                localized: "summ.error.refused",
                defaultValue: "Apple Intelligence declined to summarize this document. Its on-device safety rules stopped the request; nothing is wrong with the document or the app."
            )
        case .answerOverranWindow:
            return String(
                localized: "summ.error.answerOverran",
                defaultValue: "Apple Intelligence wrote more than it can hold while summarizing this document, and did again when asked once more. Summarizing it again may succeed."
            )
        }
    }

    var errorBeneath: (any Error)? {
        switch self {
        case .synthesisFailed(let underlying), .notSaved(let underlying): return underlying
        case .providerUnavailable, .emptyDocumentText, .contentRefused, .answerOverranWindow: return nil
        }
    }

    // MARK: What a reader is told

    /// What a reader is told of a summary that failed: under a document, in the review of a changed one, and beside a
    /// collection's headnote.
    ///
    /// Until row L198 (issue 2403) an error of the framework's own reached them as it was: "Exceeded rate limit", or two
    /// lines that ask them to observe a property of its session.
    static func sentence(for error: any Error) -> String {
        FailureWords.sentence(for: error, "Writing a summary") { _ in sentence(forModel: error) }
    }

    /// The sentence for an error of Apple Intelligence's own, by what a reader can do about it.
    private static func sentence(forModel error: any Error) -> String {
        switch AppleIntelligenceProvider.lack(in: error) {
        case .model:
            return AppleIntelligenceAvailability.modelNotReadySentence
        case .language:
            return String(
                localized: "summ.error.language",
                defaultValue: "Apple Intelligence can’t summarize this document, because it doesn’t support the document’s language or this device’s."
            )
        case .room:
            return String(
                localized: "summ.error.promptTooLong",
                defaultValue: "This prompt and this document together are too long for Apple Intelligence. Choose a shorter prompt, then try again."
            )
        case nil:
            return String(
                localized: "summ.error.unfinished",
                defaultValue: "Apple Intelligence couldn’t finish this summary. Try again in a moment."
            )
        }
    }
}
