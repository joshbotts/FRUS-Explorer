# Testing FRUS Explorer 1.1.1 (Mac)

**Second early build of 1.1.1,** the update to 1.1 (1865).

**First launch re-indexes your library once,** from 1.1 or earlier, not from 1866: several minutes for the whole series, at full speed behind other windows, except in Low Power Mode. You can read meanwhile.

## New since 1.1 (1865)

- **Windows:** the main window comes back where you left it, and so do the others if your Mac keeps windows when you quit. The first time you open this build, some may not, or may open at their usual size and place.
- **Search's Person filter,** under **Advanced…**, finds each person in every volume that names them, however it spells the name. A search you saved by typing a name may ask once which person you meant.
- **Longer lists:** a search lists up to 15,000 results, where 1.1 stopped at 7,500, the best matches first while the rest loads. A working corpus holds 15,000 documents too.
- **Stricter matches:** an exact phrase no longer runs from a document's heading into its text. Under **Type**, *Primary documents* is now **Documents only**, and leaves out the front matter a volume's editors wrote. A search you saved can find fewer documents.
- **Research rail:** **On the Map** opens any of the three series maps on your document, and **Meanwhile** opens Chronology on the documents dated within a week of it.
- **Archives** has new figures: a document is filed by the archive its source note names first, the list of collections has fewer doubles and no published books, and **Flows** counts references to a page.
- **Source Explorer** goes by a letter's dateline to find its film, for letters up to August 14, 1906, and says which cables the Department of State still holds.
- **Archives Visits** call a lot file by the name *FRUS* prints, and list every document behind a target.
- **Word clouds** of a range of dates count every document in it, which can take a few minutes the first time.
- **Collections:** **Sort by Date** says what moved, and can be undone. *Documents Cited, Not Included* links to history.state.gov.
- **Deletes ask first** for a prompt, a working corpus or a saved search.
- **Years and presidents:** a volume counts under the years in its title. A document from a day two presidents shared counts under the one in office when it was written.
- **Plainer wording** in Settings, Archives and Analytics: tell us where it reads oddly.

**Fixed since 1.1 (1865):** many things, in every window.

**Two things to check from 1.0 and 1.1:**
- Save again any figure, table or cloud you cite. Some numbers were wrong or partial, above all with **Occurrences** in Corpus Analytics, with **Distinctive** words, or over a long range of dates.
- On iPhone and iPad, **Cancel** replaced your NARA key with what you had typed, and iCloud can bring that to your Mac. If NARA searches fail, enter your key again.

## What to test

1. **The re-index:** how long did it take, on which Mac? Then, does Search find a word from one of your own notes?
2. **Person:** the main window names the new filter. Choose **Open Search**, then under **Advanced…** type *Kennedy* and choose John F. Kennedy. Are the results his?
3. **Long lists:** search for *treaty*. How soon do the first results come, and the rest? Choose **Save as Working Corpus…**. Does it reach your other devices?
4. **Windows:** move the main window, quit, and open the app again. Is it where you left it? Are the others, if they come back?
5. **Saves:** save a collection's export over an older file. Lock that file in the Finder and save again. Does the app say why it can't, and is the old file whole?
6. **NARA:** with a key, search the catalog from Source Explorer, and open another document before the answer comes. Is anything from the first left under the second?
7. **Your longest collection:** in its settings, type a new name quickly. Does every letter show? Then drag a row. Does it move?

Report macOS version, window, clicks, expected, actual and a document id. Thanks!
