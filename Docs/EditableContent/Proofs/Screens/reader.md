# Proof: The reader

<!-- Written by ScreenProofTests (FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ScreenProofTests`, which rewrites it. -->

What a reader reads in a document's reader built from its state: a document whose volume is not on the device, a cross-reference into a volume not downloaded, a person's count of mentions, the tag picker as it tags several documents at once, and the cross-reference graph when it can't read the index.

Taken as given: the volume, the counts and the reader's choices below.

Every text here was built under one fixed host: FRUS Explorer 1.1, in English (United States). Under each quotation are its number in its section (¶), what it is on the screen, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone. “No key found” marks text built from values alone, or from a string with no key of its own.

## 1. A document whose volume is not on the device

A link, a search result or a collection opens document 42 of frus1961-63v14, and the volume is not downloaded. The sentence names the volume by its short citation. A document in a volume the app's catalogue doesn't list has a sentence of its own, since the app can't download one.

> This document is in FRUS, 1961–1963, vol. XIV, which isn’t on this device. Download the volume in Browse to read it.

¶1 · the sentence in place of the document · `document.volumeMissing.detail`

> The app can’t download this document’s volume, because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.

¶2 · the sentence in place of a document in a volume the app's catalogue doesn't list · `document.volumeMissing.notListed`

## 2. A cross-reference into a volume that is not downloaded

The reader follows a cross-reference to a document in frus1961-63v14, which is not downloaded.

> The linked document is in FRUS, 1961–1963, vol. XIV, which isn’t downloaded yet. Download the volume to open the document, or view how the two documents connect.

¶1 · the message · `document.crossref.download.message %@`

> The app can’t download the linked document’s volume, frus1961-63v99, because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.

¶2 · the message for frus1961-63v99, which the app's catalogue doesn't list · `document.crossref.notListed.message`

## 3. A person in the document

The people the document names, each with the count of indexed documents that mention them.

> Mentioned in 1 indexed document

¶1 · under a person's name · `document.persons.mentionCount.one`

> Mentioned in 37 indexed documents

¶2 · under a person's name · `document.persons.mentionCount.many`

> Mentioned in 1,204 indexed documents

¶3 · under a person's name · `document.persons.mentionCount.many`

## 4. Tagging several documents at once

The tag picker opens over 12 documents chosen in Search, and then over one. Each tag's row says how many of them already carry it.

> Tag 12 Documents

¶1 · the picker's title · `tags.picker.adding.title.many %@`

> Tag 1 Document

¶2 · the picker's title · `tags.picker.adding.title.one %@`

> The tags you choose are added to every document, and each keeps the tags it already has.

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

> You chose 1,204 documents, but you can tag only 1,000 at a time.

¶8 · the alert's message, over the limit · `tags.picker.addFailed.overLimit %@ %@`

> The app couldn’t read or save the tags, so no document was tagged. Try again in a moment.

¶9 · the alert's message, when the tags could not be saved · `tags.picker.addFailed.save.v2`

## 5. The cross-reference graph, when it can't read the index

The graph of the document's cross-references, or of its volume's, opens while the index can't be read: SQLite reports the file locked, or the index can't be opened. Its title is the view's own, *The Graph Didn’t Load*. The network of people has the same title.

> The app couldn’t read the cross-references from this device’s index. Try again in a moment, or index the volume again if this keeps happening.

¶1 · under the title, when a read fails · `crossReference.error.read`

> The app couldn’t open this device’s index to read the cross-references. Try again in a moment, or index the volume again if this keeps happening.

¶2 · under the title, when the index can't be opened · `crossReference.error.open`

> The app couldn’t read the people in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.

¶3 · under the title of the network of people · `personMention.error.read`
