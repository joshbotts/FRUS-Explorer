# Proof: The reader

<!-- Written by ScreenProofTests (FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ScreenProofTests`, which rewrites it. -->

What a reader reads in a document's reader built from its state: a document whose volume is not on the device, a cross-reference into a volume not downloaded, a person's count of mentions, and the tag picker as it tags several documents at once.

Taken as given: the volume, the counts and the reader's choices below.

Every text here was built under one fixed host: FRUS Explorer 1.1, in English (United States). Under each quotation are its number in its section (¶), what it is on the screen, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone. “No key found” marks text built from values alone, or from a string with no key of its own.

## 1. A document whose volume is not on the device

A link, a search result or a collection opens document 42 of frus1961-63v14, and the volume is not downloaded.

> This document is in frus1961-63v14, which is not on this device. Download the volume from the Browse tab to read it.

¶1 · the sentence in place of the document · `document.volumeMissing.detail`

## 2. A cross-reference into a volume that is not downloaded

The reader follows a cross-reference to a document in “Foreign Relations of the United States, 1961–1963, Volume XIV, Berlin Crisis, 1961–1962”, which is not downloaded.

> The linked document is in “Foreign Relations of the United States, 1961–1963, Volume XIV, Berlin Crisis, 1961–1962”, which isn’t downloaded yet. Download it to open the document, or view how it connects to this one.

¶1 · the message · `document.crossref.download.message %@`

## 3. A person in the document

The people the document names, each with the count of indexed documents that mention them.

> Mentioned in 1 indexed document

¶1 · under a person's name · `count.documents.one` · `document.persons.mentionCount`

> Mentioned in 37 indexed documents

¶2 · under a person's name · `count.documents.many` · `document.persons.mentionCount`

> Mentioned in 1,204 indexed documents

¶3 · under a person's name · `count.documents.many` · `document.persons.mentionCount`

## 4. Tagging several documents at once

The tag picker opens over 12 documents chosen in Search, and then over one. Each tag's row says how many of them already carry it.

> Tag 12 Documents

¶1 · the picker's title · `tags.picker.adding.title.many %@`

> Tag 1 Document

¶2 · the picker's title · `tags.picker.adding.title.one %@`

> Tags are added. A document keeps the tags it already has.

¶3 · under the list of tags · `tags.picker.adding.footer`

> Already has it

¶4 · a tag's row, 1 of 1 carrying it · `tags.picker.adding.carried.single`

> All 12 have it

¶5 · a tag's row, 12 of 12 carrying it · `tags.picker.adding.carried.all %@`

> 1 of 12 has it

¶6 · a tag's row, 1 of 12 carrying it · `tags.picker.adding.carried.one %@ %@`

> 5 of 12 have it

¶7 · a tag's row, 5 of 12 carrying it · `tags.picker.adding.carried.many %@ %@`

| What it is | Its text | Keys |
| --- | --- | --- |
| the alert's title when no tag was added | Not Tagged | `tags.picker.addFailed.title` |

> Up to 1,000 documents can be tagged at a time, and 1,204 documents were chosen.

¶8 · the alert's message, over the limit · `tags.picker.addFailed.overLimit %@ %@`

> The tags could not be read or saved, so no document was tagged. The library could not be saved.

¶9 · the alert's message, when the tags could not be saved · `tags.picker.addFailed.save %@`
