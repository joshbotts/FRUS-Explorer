# Testing FRUS Explorer 1.1.1 (iOS)

**Second early build of 1.1.1,** the update to 1.1 (1865).

**First launch re-indexes your library once,** from 1.1 or earlier, not from 1866: for the whole series, about 13 minutes on a recent iPhone or iPad. Leave FRUS Explorer open: the screen stays awake, and you can read meanwhile.

## New since 1.1 (1865)

- **Search's Person filter,** in **Filters**, finds each person in every volume that names them, however it spells the name. A search you saved by typing a name may ask once which person you meant.
- **Longer lists:** a search lists up to 15,000 results, up from 1,000, best matches first while the rest loads. A working corpus holds as many, up from 7,500.
- **Stricter matches:** an exact phrase no longer runs from a document's heading into its text, and **Documents only** leaves out the front matter a volume's editors wrote. A search you saved can find fewer documents.
- **Facets** opens over a Meaning search's results too, from the binoculars menu.
- **Research rail:** **On the Map** opens a series map on your document, and **Meanwhile** opens Chronology on the documents within a week of it.
- **Series Maps:** **Dates** colors only the documents dated between two days you pick.
- **Archives** has new figures: a document is filed by the archive its source note names first, the list of collections has fewer doubles and no published books, and **Flows** counts references to a page.
- **Source Explorer** finds a letter's film by its dateline, up to August 14, 1906, and says which cables the Department of State still holds.
- **Archives Visits** call a lot file by the name *FRUS* prints, and list every document behind a target.
- **Word clouds** of a range of dates count every document in it, which can take a few minutes the first time.
- **Collections:** **Sort by Date** says what moved, and can be undone. *Documents Cited, Not Included* links to history.state.gov.
- **Deletes ask first** when you swipe a tag, project, prompt, working corpus or saved search.
- **Years and presidents:** a volume counts under the years in its title. A document from a day two presidents shared counts under the one in office when it was written.
- **iPad windows** come back on what you opened them for. The first time, one may come back on Browse.
- **Plainer wording** in Settings, Archives and Analytics: tell us where it reads oddly.

**Fixed:** many things, on every tab.

**Two things to check from 1.0 and 1.1:**
- Save again any figure, table or cloud you cite. Some numbers were wrong or partial, above all with **Occurrences** in Corpus Analytics, with **Distinctive** words, or over a long range of dates.
- In Settings, **Cancel** replaced your NARA key with what you had typed. If NARA searches fail, enter your key again.

## What to test

1. **The re-index:** how long did it take, and on which device? Then, does Search find a word from one of your own notes?
2. **Person:** a row on Browse names the new filter. Choose **Open Search**, then in **Filters** type *Kennedy* and choose John F. Kennedy. Are the results his?
3. **Long lists:** search for *treaty*. How soon do the first results come, and the rest? Choose **Save as Working Corpus…**, then open it in Browse. Does it open at once?
4. **A long cloud:** in Chronology, show 1961 to 1963, then **This Range** ▸ **Word Cloud for this range**. How long does it take, and does your device get hot?
5. **Series Maps:** in **Dates**, pick the days of an event you know. Do the maps show what you expect? Does **On the Map** show a document on all three?
6. **Films:** open a letter of spring 1906, then **Sources**. Does a film listed cover its date?
7. **iPad:** open **Meanwhile** from a document, and restart the iPad with its window open. Does it come back on the same days?
8. **Typing:** in your longest collection's settings, type a new name quickly. Does every letter show at once?

Report device, iOS version, taps, expected, actual and a document id. Thanks!
