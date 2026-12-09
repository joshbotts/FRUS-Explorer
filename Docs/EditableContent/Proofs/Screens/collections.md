# Proof: Collections

<!-- Written by ScreenProofTests (FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ScreenProofTests`, which rewrites it. -->

What a reader reads in Collections built from counts and states: the list's banner and counts, a collection's preview, Add Documents, the picker that adds documents from Search or the reader, and the sentence that says what an export will hold.

Taken as given: the project, the collections, their counts and the reader's choices below.

Every text here was built under one fixed host: FRUS Explorer 1.1, in English (United States). Under each quotation are its number in its section (¶), what it is on the screen, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone. “No key found” marks text built from values alone, or from a string with no key of its own.

## 1. The collections list

The active project is “Berlin Crisis, 1961”. The list shows every project's collections, then only the project's, with four others hidden, then one, then none.

> Showing collections from every project, including ones outside “Berlin Crisis, 1961”.

¶1 · the banner over the list · `collections.filterBanner.showingAll`

> Showing collections for “Berlin Crisis, 1961” — 4 other collections hidden.

¶2 · the banner over the list · `collections.filterBanner.filtered.withHidden`

> Showing collections for “Berlin Crisis, 1961” — 1 other collection hidden.

¶3 · the banner over the list · no key found

> Showing collections for “Berlin Crisis, 1961”.

¶4 · the banner over the list · `collections.filterBanner.filtered.noHidden`

> 24 documents

¶5 · a collection's row · `collections.row.count` · `count.documents.many`

> 1 document

¶6 · a collection's row · `count.documents.one`

> 0 documents

¶7 · a collection's row · `collections.row.count` · `count.documents.many`

## 2. A collection's preview

The preview of a collection of 1,250 documents, which draws the first 20 until the reader asks for all, and some of whose volumes are not on the device.

> 3 volumes not downloaded

¶1 · the bar over the preview · `collection.preview.missingVolumes`

> 3 volumes are not available for download

¶2 · the bar over the preview, for volumes no longer offered · `collection.preview.volumesUnavailable`

> 1 volume not downloaded

¶3 · the bar over the preview · no key found

> 1 volume is not available for download

¶4 · the bar over the preview, for volumes no longer offered · `collection.preview.volumesUnavailable`

> Showing first 20 of 1,250 documents

¶5 · under the documents drawn · `collection.preview.capNotice` · `collections.row.count` · `count.documents.many`

## 3. Add Documents

The reader adds documents to a collection from a search or a list of citations. The add button with none chosen, then 1, then 12, and what follows:

> Add 0 Document(s)

¶1 · the add button · `collection.addDocs.add %lld`

> Add 1 Document(s)

¶2 · the add button · `collection.addDocs.add %lld`

> Add 12 Document(s)

¶3 · the add button · `collection.addDocs.add %lld`

> Added 1 document

¶4 · the message after adding · `collection.addDocs.addedToast.one`

> Added 12 documents

¶5 · the message after adding · `collection.addDocs.addedToast %lld` · `collections.row.count` · `count.documents.many`

> 9 of 12 resolved

¶6 · the citations' tally, 9 of 12 found · `collection.addDocs.citations.resolvedHeader %1$lld %2$lld`

> · 3 to review

¶7 · beside it, with 3 to choose between · `collection.addDocs.citations.needReview %lld`

## 4. Adding to a collection from Search or the reader

The picker opens over one document, then over 12 chosen in Search, and adds them to “Reading list”.

| What it is | Its text | Keys |
| --- | --- | --- |
| the picker's title, over one document | Add to Collection | `collection.picker.nav.title` |
| the mark on a collection that holds the document | Already here | `collection.picker.alreadyIn.mark` |
| the alert's title when nothing was added | Not Added | `collection.picker.addFailed.title` |

> Add 12 Documents to Collection

¶1 · the picker's title, over 12 documents · `collection.picker.title.documents.many`

> Already in this collection

¶2 · what VoiceOver says of that mark · `collection.picker.alreadyIn.a11y`

> Added to “Reading list”

¶3 · what VoiceOver says after the choice · `collection.picker.announce.added`

> Already in “Reading list”

¶4 · what VoiceOver says after the choice · `collection.picker.announce.alreadyIn`

> This is a smart collection. Its documents come from its saved search, so nothing can be added to it by hand.

¶5 · the alert's message, over a smart collection · `collection.picker.addFailed.smart`

> A collection takes up to 1,000 documents at a time, and 1,204 documents were chosen.

¶6 · the alert's message, over the limit · `collection.picker.addFailed.overLimit %@ %@` · `collections.row.count`

> The collection could not be saved, so nothing was added. The library could not be saved.

¶7 · the alert's message, when the collection could not be saved · `collection.picker.addFailed.save %@`

## 5. Exporting a collection

The sentence over the export's formats says what the chosen format will hold. A collection file holds the collection itself; BibTeX and Zotero, its citations; a PDF, a web page and Word, its text.

> This collection has no documents.

¶1 · a collection with no documents · `export.sentence.noDocuments`

> An editable copy of this collection and its 24 documents.

¶2 · a collection file · `export.sentence.native.many %@` · `collections.row.count` · `count.documents.many`

> A citation for each of 24 documents.

¶3 · BibTeX or Zotero · `collections.row.count` · `count.documents.many` · `export.sentence.citations.many %@`

> A citation for each of 24 documents, with your notes.

¶4 · BibTeX or Zotero, with the reader's notes · `collections.row.count` · `count.documents.many` · `export.sentence.citations.many %@` · `export.sentence.with %1$@ %2$@` · `export.sentence.notes`

> An editable copy of this collection and its 1 document.

¶5 · a collection file · `collections.row.count` · `export.sentence.native.one %@` · `count.documents.one`

> A citation for 1 document.

¶6 · BibTeX or Zotero · `collections.row.count` · `count.documents.one` · `export.sentence.citations.one %@`

> A citation for 1 document, with your notes.

¶7 · BibTeX or Zotero, with the reader's notes · `collections.row.count` · `count.documents.one` · `export.sentence.citations.one %@` · `export.sentence.with %1$@ %2$@` · `export.sentence.notes`

> The full text of 24 documents.

¶8 · a PDF, a web page or Word, every document in full · `collections.row.count` · `count.documents.many` · `export.sentence.full.many %@`

> Passages chosen from each of 24 documents.

¶9 · every document in chosen passages · `collections.row.count` · `count.documents.many` · `export.sentence.passages.many %@`

> Passages chosen from 1 document.

¶10 · one document in chosen passages · `collections.row.count` · `count.documents.one` · `export.sentence.passages.one %@`

> A summary of each of 24 documents.

¶11 · every document as a summary · `collections.row.count` · `count.documents.many` · `export.sentence.summaries.many %@`

> A summary of 1 document.

¶12 · one document as a summary · `collections.row.count` · `count.documents.one` · `export.sentence.summaries.one %@`

> A citation for each of 24 documents.

¶13 · every document as a citation · `collections.row.count` · `count.documents.many` · `export.sentence.citations.many %@`

> 24 documents: 12 in full, 6 in selected passages, 4 as summaries, and 2 as citations.

¶14 · documents printed four ways · `collections.row.count` · `count.documents.many` · `export.sentence.mixed.full %@` · `export.sentence.mixed.passages %@` · `export.sentence.mixed.summaries.many %@` · `export.sentence.mixed.citations.many %@`

> 2 documents: 1 in full and 1 as a summary.

¶15 · documents printed two ways · `collections.row.count` · `count.documents.many` · `export.sentence.mixed %1$@ %2$@` · `export.sentence.mixed.full %@` · `export.sentence.mixed.summaries.one %@`

> 3 documents: 1 in full, 1 as a summary, and 1 as a citation.

¶16 · documents printed three ways, one each · `collections.row.count` · `count.documents.many` · `export.sentence.mixed %1$@ %2$@` · `export.sentence.mixed.full %@` · `export.sentence.mixed.summaries.one %@` · `export.sentence.mixed.citations.one %@`

> The full text of 24 documents, with headnotes for 20 of 24, your notes, your highlights, and a word-cloud overview.

¶17 · every document in full, with headnotes, notes, highlights and the word cloud · `collections.row.count` · `count.documents.many` · `export.sentence.full.many %@` · `export.sentence.headnotes %1$@ %2$@` · `export.sentence.notes` · `export.sentence.highlights` · `collection.export.summary.wordCloud`

> The full text of 1 document, with its headnote.

¶18 · one document in full, with its headnote · `collections.row.count` · `count.documents.one` · `export.sentence.full.one %@` · `export.sentence.with %1$@ %2$@` · `export.sentence.headnote.one`

> The full text of 1 document, with no stored headnote.

¶19 · one document in full, whose headnote is not stored · `collections.row.count` · `count.documents.one` · `export.sentence.full.one %@` · `export.sentence.with %1$@ %2$@` · `export.sentence.headnote.none`

When the device cannot write the summaries an export asks for, the sheet adds a sentence of its own; it is still in `CollectionExportSheet`, since it reads the app's Apple Intelligence state.
