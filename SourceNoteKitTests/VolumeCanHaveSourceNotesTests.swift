// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// Which volumes' notes can be source notes (the owner's answer 795): the rule the index, the files made from the
/// volumes, and the page share. Every id but the last test's is a volume's own.
@Suite("Which volumes' notes can be source notes")
struct VolumeCanHaveSourceNotesTests {

    @Test("In a volume of 1906 or earlier, no note is a source note",
          arguments: ["frus1861", "frus1864p1", "frus1865p4", "frus1872p2v5", "frus1894Nicaragua", "frus1902app1",
                      "frus1906p1", "frus1906p2"])
    func earlyVolumesHaveNone(volumeId: String) {
        #expect(!SourceNoteParser.volumeCanHaveSourceNotes(volumeId))
    }

    @Test("In a volume of 1907 or later, a note can be one",
          arguments: ["frus1907p1", "frus1907p2", "frus1908", "frus1914Supp", "frus1917-72PubDipv06",
                      "frus1945v04", "frus1981-88v16"])
    func laterVolumesCan(volumeId: String) {
        #expect(SourceNoteParser.volumeCanHaveSourceNotes(volumeId))
    }

    @Test("An id that gives no year is taken for a later volume's",
          arguments: ["", "frus", "frusmap", "a-local-volume"])
    func anIdWithoutAYear(volumeId: String) {
        #expect(SourceNoteParser.volumeYear(ofVolumeId: volumeId) == nil)
        #expect(SourceNoteParser.volumeCanHaveSourceNotes(volumeId))
    }
}
