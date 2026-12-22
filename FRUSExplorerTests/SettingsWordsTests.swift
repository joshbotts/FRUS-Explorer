// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - ResearchSettingsWordsTests (L174)

/// Texts of Settings → Research that depend on what the app knows (the owner's answer 811). A batch run's are
/// `BatchRunReceiptTests`', and the lists of recorded sessions `ResearchLoggingGateTests`'.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("Research's texts hold what they say (L174)")
struct ResearchSettingsWordsTests {

    /// It read "3", or "3 · 1 partly indexed", which counted a corpus with nothing indexed as well.
    @Test("The row of working corpora says what it counts, and how many aren't fully indexed")
    func corpora() {
        #expect(WorkingCorporaRow.detail(count: 1, notFullyIndexed: 0) == "1 corpus")
        #expect(WorkingCorporaRow.detail(count: 3, notFullyIndexed: 0) == "3 corpora")
        #expect(WorkingCorporaRow.detail(count: 3, notFullyIndexed: 1) == "3 corpora · 1 not fully indexed")
    }
}

// MARK: - ClassificationQuestionTests (L174)

/// The question the Research rail asks before a classification correction, and before FRUS's classification is restored
/// (the owner's answer 800).
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("A classification correction and its undoing ask questions of their own (L174)")
struct ClassificationQuestionTests {

    @Test("Only a correction says that it can be undone, and where", arguments: [true, false])
    func undoing(hasOtherWindows: Bool) {
        let correction = ClassificationQuestion.message(restores: false, hasOtherWindows: hasOtherWindows)
        let restoring = ClassificationQuestion.message(restores: true, hasOtherWindows: hasOtherWindows)
        #expect(correction.contains("You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search."))
        #expect(!restoring.contains("You can restore"), "it's what the reader is doing")
        #expect(correction.contains("The charts in the FRUS Research Guide won’t."), "#279: what can't follow a correction is said")
    }

    @Test("Only a device where the app can have other windows is told about them", arguments: [true, false])
    func otherWindows(restores: Bool) {
        let sentence = "Other open windows show the change when you reopen them."
        #expect(ClassificationQuestion.message(restores: restores, hasOtherWindows: true).contains(sentence))
        #expect(!ClassificationQuestion.message(restores: restores, hasOtherWindows: false).contains("window"))
    }
}
