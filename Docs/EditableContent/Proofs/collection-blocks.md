# Proof: a collection's generated blocks

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the blocks a collection's author adds after its documents, in each of its exports: a block's title, its line, and its rows, in situations where the blocks print their sentences. A row's second text follows it after two spaces, as Word prints it; the web page sets it in a smaller, gray type.

Taken as given: the eight telegrams of 1946, vol. VI, that Run 1 of Wave 6 prep read (documents 470, 473 to 477, 480 and 486), with what the index at version 76 stores for them; the bundled file of what each volume's editors annotated (`volume-annotations-index.json`); in the Chronology, documents that its fixture cites as "v1 d1.", whose dates and presidents are the app's; and, in the Persons Index's rule, the ten people the index at version 78 tags in document 19 of 1955–1957, vol. VI. The last situation's collection is laid out as one of 24 documents was, and its tag is made up.

Not shown: the Bibliography, whose rows are citations alone, and the rows of Sources & Archives, which list what the source notes give. The Persons Index's rows are in the last situation.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. Documents Cited, Not Included, over the eight telegrams

The documents and pages the telegrams cite, each followed by the telegram citing it.

### The block

> Documents Cited, Not Included

¶1 · `collection.generated.documentsCited`

> - _FRUS_, 1943, vol. III, pp. 531, 532, 542 and 543.
>   - _FRUS_, 1946, vol. VI, doc. 475.
> - _Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, eds. Rogers P. Churchill and William Slany (Washington, D.C.: Government Printing Office, 1969), Document 463.
>   - _FRUS_, 1946, vol. VI, doc. 470.
> - _Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, eds. Rogers P. Churchill and William Slany (Washington, D.C.: Government Printing Office, 1969), Document 530.
>   - _FRUS_, 1946, vol. VI, doc. 486.

¶2 · no key: values only

## 2. A page that several documents begin on

A collection of document 669 of 1946, vol. VI, whose note cites page 931, where documents 659 and 660 begin.

### The block

> Documents Cited, Not Included

¶1 · `collection.generated.documentsCited`

> - _FRUS_, 1946, vol. VI, p. 931.  Documents 659 and 660 begin on this page. The note does not say which one the editors meant.
>   - _FRUS_, 1946, vol. VI, doc. 669.

¶2 · `collection.generated.documentsCited.begins.many`

## 3. The line of coverage

Blocks whose volumes' editors annotated nothing they list: the line says so in place of a row.

### The Persons Index over the eight telegrams

> Persons Index

¶1 · `collection.generated.personsIndex`

> The editors did not tag people in this collection’s one volume, so no one is listed.

¶2 · `collection.coverage.people.none.oneVolume`

### The Persons Index over the telegrams and a document of 1952–1954, vol. I, part 1

> Persons Index

¶1 · `collection.generated.personsIndex`

> The editors tagged people in none of this collection’s volumes, so no one is listed.

¶2 · `collection.coverage.people.none`

### Sources & Archives over two documents of 1898

> Sources & Archives

¶1 · `collection.generated.archivalSources`

> The editors did not write source notes in this collection’s one volume, so no source is listed.

¶2 · `collection.coverage.sourceNotes.none.oneVolume`

## 4. Abbreviations & Terms over the eight telegrams

Each term the telegrams link, in the volume's own words, with the documents that use it.

### The block

> Abbreviations & Terms

¶1 · `collection.generated.abbreviations`

> - AP  Associated Press — Document 477
> - Dept  Department (usually the Department of State) — Documents 470, 475, 477, 486
> - Politburo  the Political Bureau of the Central Committee of the All Union Communist Party (of Bolsheviks) — Documents 473, 474, 486
> - Sov  Soviet — Document 480
> - UNO  United Nations Organization — Documents 474, 475, 480

¶2 · no key: values only

## 5. A block with nothing to list

A collection of one telegram, whose notes name no archival file and which carries none of your tags.

### Archival Files Cited

> Archival Files Cited

¶1 · `collection.generated.archivalFilesCited`

> This list names the archival files that the documents’ footnotes cite. They are lot files, presidential library collections, the Department’s central files (by decimal number to 1963, and by subject from 1963 to 1973), and the Central Foreign Policy File (from 1973). A subject file cited without a number, such as POL US–USSR, is not listed. A file is listed wherever a footnote cites it, even when the document itself was printed from that file.

¶2 · `collection.generated.archivalFilesCited.line.kinds` · `collection.generated.archivalFilesCited.line.unread` · `collection.generated.archivalFilesCited.line.ownFile`

> - None of this collection’s documents has anything to list here.

¶3 · `collection.generated.emptyRow`

### The Thematic Index

> Thematic Index

¶1 · `collection.generated.thematicIndex`

> - None of this collection’s documents has anything to list here.

¶2 · `collection.generated.emptyRow`

## 6. The Chronology across presidents

Six documents: one of December 1860, four of 1881, one of them dated on the day Garfield died, and one undated.

### The block

> Chronology

¶1 · `collection.generated.chronology`

> FRUS Explorer lists each document under the president in office on the first day it is dated. A document dated on the day the presidency changed, or to a span of a month or less that includes it, goes under the president in office when it was written. If the document does not show when that was, it goes under the president who held office for most of that working day or span.

¶2 · `collection.generated.chronology.line` · `collection.generated.chronology.line.sharedDays`

> - Before March 4, 1861
>   - December 1, 1860  v1 d1.
> - Rutherford B. Hayes, 1877–1881
>   - March 1881 – September 1881  v1 d2.
> - James A. Garfield, 1881
>   - July 2, 1881  v1 d3.
>   - September 19, 1881  v1 d4.
> - Chester A. Arthur, 1881–1885
>   - September 20, 1881  v1 d5.
> - Undated
>   - v1 d6.

¶3 · `collection.generated.chronology.before` · `collection.generated.chronology.undated`

## 7. The Note on the Text

Four telegrams as their author set them: two retitled, one summarized, one listed by its citation, two with headnotes, two quoted passages, and two labels reworded.

### The block

> Note on the Text

¶1 · `collection.generated.noteOnTheText`

> This note numbers the documents as the contents list does, not as their volumes do.

¶2 · `collection.note.numbers.contents`

> This collection’s author set the titles of documents 1 and 3; under each, the _As published:_ line shows the document’s heading as its volume printed it. The author also set the date line under the title of document 1.

¶3 · `collection.note.titles.some` · `collection.note.dateLines.one`

> Apple Intelligence summarized document 2; the summary stands in place of its text. Document 4 is listed by its citation alone. Footnotes’ text is left out of document 3; their numbers remain in the text. The archival source note of document 4 is left out.

¶4 · `collection.note.summaries.one` · `collection.note.citations.one` · `collection.note.footnotes.some` · `collection.note.sourceNotes.one`

> Apple Intelligence wrote the headnote to document 1. Jane Doe wrote the headnote to document 3.

¶5 · `collection.note.headnotes.appleIntelligence.one` · `collection.note.headnotes.person.one`

> The 2 passages quoted in this collection are excerpts from their cited documents, with any omission marked. FRUS Explorer looks for each in its document’s text, allowing for differences of spacing, quotation marks, dashes, and capitals, and for the omissions marked, but not for any difference of wording.

¶6 · `collection.note.excerpts.many`

> These labels use the collection author’s own words in place of FRUS Explorer’s defaults: _Commentary_ for Research Note and _Works Cited_ for Bibliography.

¶7 · `collection.note.labels.some`

## 8. The Persons Index's rule, where it leaves no one

Four documents: three of 1946, vol. VI, whose editors tagged no one, and document 19 of 1955–1957, vol. VI, in which the editors tagged ten people, each of them once.

### The block

> Persons Index

¶1 · `collection.generated.personsIndex`

> The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed.

¶2 · `collection.coverage.people.some.one`

> - In a collection of four or more documents, FRUS Explorer lists only the people the editors tagged in at least two of them. No one in this collection is tagged in more than one.

¶3 · `collection.generated.personsIndex.belowThreshold`

## 9. A collection across volumes, without numbers of its own and with them

A collection of 24 documents, in five of which the editors tagged Jimmy Carter: the collection's 10th to 12th, its 23rd and its 24th. Two of them carry a tag of its author's. First the lists name each document by its volume's number; then the collection numbers its documents itself, and its Note on the Text is the four telegrams' again.

### The Persons Index

> Persons Index

¶1 · `collection.generated.personsIndex`

> - Carter, Jimmy  President — Documents 152 (1977–1980, vol. XVII, pt. 3); 181 (1977–1980, vol. VIII); 96 (1977–1980, vol. I); 115, 123 (1977–1980, vol. XI, pt. 1)

¶2 · no key: values only

### The Thematic Index

> Thematic Index

¶1 · `collection.generated.thematicIndex`

> - Summits
>   - Document 152 (1977–1980, vol. XVII, pt. 3)
>   - Document 181 (1977–1980, vol. VIII)

¶2 · no key: values only

### The Persons Index, the documents numbered

> Persons Index

¶1 · `collection.generated.personsIndex`

> - Carter, Jimmy  President — Items 10–12, 23, 24

¶2 · no key: values only

### The Thematic Index, the documents numbered

> Thematic Index

¶1 · `collection.generated.thematicIndex`

> - Summits
>   - Item 10 (_FRUS_, 1977–1980, vol. XVII, pt. 3, doc. 152)
>   - Item 11 (_FRUS_, 1977–1980, vol. VIII, doc. 181)

¶2 · no key: values only

### The Note on the Text, the documents numbered

> Note on the Text

¶1 · `collection.generated.noteOnTheText`

> This collection numbers its documents in its own order, as _Item 1_, _Item 2_, and so on. A number after _Document_ or _doc._ is the document’s number in its volume.

¶2 · `collection.note.numbers.own`

> This collection’s author set the titles of Items 1 and 3; under each, the _As published:_ line shows the document’s heading as its volume printed it. The author also set the date line under the title of Item 1.

¶3 · `collection.note.titles.some` · `collection.note.dateLines.one`

> Apple Intelligence summarized Item 2; the summary stands in place of its text. Item 4 is listed by its citation alone. Footnotes’ text is left out of Item 3; their numbers remain in the text. The archival source note of Item 4 is left out.

¶4 · `collection.note.summaries.one` · `collection.note.citations.one` · `collection.note.footnotes.some` · `collection.note.sourceNotes.one`

> Apple Intelligence wrote the headnote to Item 1. Jane Doe wrote the headnote to Item 3.

¶5 · `collection.note.headnotes.appleIntelligence.one` · `collection.note.headnotes.person.one`
