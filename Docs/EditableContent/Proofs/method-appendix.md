# Proof: the method appendix

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a researcher gets when an export lists the searches behind it, in the three places it prints: the research export's query log, as Markdown and as CSV, and the appendix that a collection's PDF and Word exports print. The trail is the appendix suite's own fixture (`QueryMethodAppendixFixtureTests.appendix()`): a project's searches, among them one over a working corpus of 1,200 documents and three by meaning, the last of them as FRUS Explorer 1.0 and 1.1 recorded it.

Each paragraph is a block of the text between blank lines. The collection's appendix prints one line to a paragraph, and the CSV prints as one block.

Taken as given: the searches the trail records, with their counts and times, and the day the fixture made the appendix (October 25, 2026, not the proofs' export day); the subject vocabulary, which the package's run does not read, so a scope prints its subject as recorded.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. A project's trail

Every search the fixture records, in one export.

### The query log, as Markdown (frus-query-log.md)

> # Method appendix: the search log

¶1 · `appendix.title`

> **Project:** Grain and the Cold War
> **Research question:** How did grain shipments shape alliance politics, 1948–1955?
> **Generated:** FRUS Explorer 1.1, October 25, 2026 at 2:30 PM
> **Searches:** 8

¶2 · no key: values only

> | Executed | Query | Results | Volumes indexed | Scope |
> | --- | --- | ---: | ---: | --- |
> | 10/20/2026, 9:15 AM | Berlin airlift | 212 | 553 | searched document text, summaries, research notes, and front matter; dated June 1, 1948, to May 31, 1949 |
> | 10/21/2026, 4:40 PM | wheat \| embargo | at least 7,500 | 553 | in the working corpus “Grain diplomacy”; searched document text; any term matches; 1,200 documents |
> | 10/22/2026, 11:05 AM | "offset agreement" | 0 | 553 | searched document text, summaries, research notes, and front matter; years 1951, 1953; 2 volumes; 2 of your tags; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; filtered by one volume’s code for a person, which can miss that person in other volumes and include other people; phrase search; your tags limited to one project |
> | 10/23/2026, 8:00 AM | how did the embassy respond to the embargo | 100 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; ranked inside a set of 212 documents, not across the whole series; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; inside the results of a keyword search for “wheat shipments” (212 documents) |
> | 10/23/2026, 8:30 AM | a question nobody asked | 0 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches |
> | 10/23/2026, 9:10 AM | why did the price of wheat rise | 100 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; its filters, if any, were not recorded |
> | 10/24/2026, 1:20 PM | Bevin | 37 | 12 | searched document text and front matter; subject Collective Security; words matched by their beginnings; with excluded terms |
> | — | Kennan | 41 (as reported) | — | not recorded |

¶3 · `appendix.scope.corpus %@` · `appendix.scope.mode.or` · `appendix.scope.userTags %lld` · `appendix.scope.type.documents.noEditorsFrontMatter` · `appendix.scope.person.ref` · `appendix.scope.project` · `appendix.scope.semantic` · `appendix.scope.semantic.within %@` · `appendix.scope.base.keywords %@ %@` · `appendix.scope.type.documents.noEditorialNotes` · `appendix.scope.semantic.filters.askedOf.many` · `appendix.scope.semantic.filters.unrecorded` · `appendix.scope.prefix` · `appendix.scope.excluded`

> ## How much of each working corpus you examined
> - Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found.
> - Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched
> - Grain diplomacy: Saved 1,200 of 40,000 matches
> - Research logging is off, so the count of documents opened may be lower than the number you opened.

¶4 · `appendix.coverage.heading` · `appendix.coverage.preamble.project` · `engagement.coverage %@ %@` · `engagement.breakdown %@ %@ %@` · `engagement.caveat.loggingOff`

> ## How to read this table
> - Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.
> - One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none.
> - Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.
> - One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts.
> - One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others.

¶5 · `appendix.method.heading` · `appendix.caveat.snapshot.v2` · `appendix.caveat.zero.one` · `appendix.caveat.semantic.many %@` · `appendix.caveat.floor.one` · `appendix.caveat.unrecorded.one`

> ## Where this came from
> - FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
> - FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.

¶6 · no key: values only

> Text from Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶7 · `appendix.attribution`

### The query log, as CSV (frus-query-log.csv)

> #,"Method appendix: the search log"
> #
> #,"Project: Grain and the Cold War"
> #,"Research question: How did grain shipments shape alliance politics, 1948–1955?"
> #,"Generated: FRUS Explorer 1.1, October 25, 2026 at 2:30 PM"
> #,"Searches: 8"
> #
> #,"How much of each working corpus you examined"
> #,"Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found."
> #,"Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched"
> #,"Grain diplomacy: Saved 1,200 of 40,000 matches"
> #,"Research logging is off, so the count of documents opened may be lower than the number you opened."
> #
> #,"How to read this table"
> #,"Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count."
> #,"One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none."
> #,"Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent."
> #,"One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts."
> #,"One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others."
> #
> #,"Where this came from"
> #,"FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it."
> #,"FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record."
> #
> #,"Text from Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain)."
> executed_at,query,count_basis,match_count,loaded_count,fetch_limit,reported_count,indexed_volume_count,working_corpus,project_id,scope_signature,rendered_expression
> 2026-10-20T09:15:00Z,"Berlin airlift",exact,212,212,,,553,"",00000000-0000-0000-0000-00000000F001,"mode=and;dates=1948-06-01..1949-05-31;years=any;vols=none;docs=none;exdocs=none;subj=any;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=0;excl=0;text=1;summ=1;notes=1;front=1;proj=none","""berlin"" AND ""airlift"""
> 2026-10-21T16:40:00Z,"wheat | embargo",floor,,7500,7500,,553,"Grain diplomacy",00000000-0000-0000-0000-00000000F001,"mode=or;dates=none;years=any;vols=none;docs=1200/fa817d16ee49;exdocs=none;subj=any;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=0;excl=0;text=1;summ=0;notes=0;front=0;proj=none",""
> 2026-10-22T11:05:00Z,"""offset agreement""",exact,0,0,,,553,"",00000000-0000-0000-0000-00000000F001,"mode=and;dates=none;years=1951,1953;vols=2/3b84192e2ca1;docs=none;exdocs=none;subj=any;stags=empty;utags=2/56b91a1c7d24;type=documents;person=ref:c3d6e9883529;phrase=1;prefix=0;excl=0;text=1;summ=1;notes=1;front=1;edfront=0;proj=00000000-0000-0000-0000-00000000F001",""
> 2026-10-23T08:00:00Z,"how did the embassy respond to the embargo",exact,100,100,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device;docs=212/24278308390c;filters=set;type=documents;edfront=0;base=keywords:212:%22wheat%20shipments%22",""
> 2026-10-23T08:30:00Z,"a question nobody asked",exact,0,0,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device;filters=set;years=1973;type=documents;top=100",""
> 2026-10-23T09:10:00Z,"why did the price of wheat rise",exact,100,100,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device",""
> 2026-10-24T13:20:00Z,"Bevin",complete,37,37,,,12,"",00000000-0000-0000-0000-00000000F002,"mode=and;dates=none;years=any;vols=none;docs=none;exdocs=none;subj=any;topic=collective-security:Collective%20Security;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=1;excl=1;text=1;summ=0;notes=0;front=1;proj=none","""bevin"" negoti* NOT ""attlee"""
> ,"Kennan",unrecorded,,,,41,,"",,"",""

¶1 · `appendix.title` · `appendix.coverage.heading` · `appendix.coverage.preamble.project` · `engagement.coverage %@ %@` · `engagement.breakdown %@ %@ %@` · `engagement.caveat.loggingOff` · `appendix.method.heading` · `appendix.caveat.snapshot.v2` · `appendix.caveat.zero.one` · `appendix.caveat.semantic.many %@` · `appendix.caveat.floor.one` · `appendix.caveat.unrecorded.one` · `appendix.attribution`

### A collection's method appendix (PDF and Word)

> Method appendix: the search log

¶1 · `appendix.title`

> — Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.

¶2 · `appendix.caveat.snapshot.v2`

> — One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none.

¶3 · `appendix.caveat.zero.one`

> — Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.

¶4 · `appendix.caveat.semantic.many %@`

> — One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts.

¶5 · `appendix.caveat.floor.one`

> — One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others.

¶6 · `appendix.caveat.unrecorded.one`

> How much of each working corpus you examined

¶7 · `appendix.coverage.heading`

> Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found.

¶8 · `appendix.coverage.preamble.project`

> Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched

¶9 · `engagement.coverage %@ %@` · `engagement.breakdown %@ %@ %@`

> Grain diplomacy: Saved 1,200 of 40,000 matches

¶10 · no key: values only

> Research logging is off, so the count of documents opened may be lower than the number you opened.

¶11 · `engagement.caveat.loggingOff`

> Where this came from

¶12 · no key: values only

> FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.

¶13 · no key: values only

> FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.

¶14 · no key: values only

> 10/20/2026, 9:15 AM · “Berlin airlift” · 212 results · 553 volumes indexed · searched document text, summaries, research notes, and front matter; dated June 1, 1948, to May 31, 1949

¶15 · no key: values only

> 10/21/2026, 4:40 PM · “wheat | embargo” · at least 7,500 results · 553 volumes indexed · in the working corpus “Grain diplomacy”; searched document text; any term matches; 1,200 documents

¶16 · `appendix.line.results.floor.many` · `appendix.scope.corpus %@` · `appendix.scope.mode.or`

> 10/22/2026, 11:05 AM · “"offset agreement"” · 0 results · 553 volumes indexed · searched document text, summaries, research notes, and front matter; years 1951, 1953; 2 volumes; 2 of your tags; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; filtered by one volume’s code for a person, which can miss that person in other volumes and include other people; phrase search; your tags limited to one project

¶17 · `appendix.scope.userTags %lld` · `appendix.scope.type.documents.noEditorsFrontMatter` · `appendix.scope.person.ref` · `appendix.scope.project`

> 10/23/2026, 8:00 AM · “how did the embassy respond to the embargo” · 100 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; ranked inside a set of 212 documents, not across the whole series; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; inside the results of a keyword search for “wheat shipments” (212 documents)

¶18 · `appendix.scope.semantic` · `appendix.scope.semantic.within %@` · `appendix.scope.type.documents.noEditorsFrontMatter` · `appendix.scope.base.keywords %@ %@`

> 10/23/2026, 8:30 AM · “a question nobody asked” · 0 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches

¶19 · `appendix.scope.semantic` · `appendix.scope.type.documents.noEditorialNotes` · `appendix.scope.semantic.filters.askedOf.many`

> 10/23/2026, 9:10 AM · “why did the price of wheat rise” · 100 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; its filters, if any, were not recorded

¶20 · `appendix.scope.semantic` · `appendix.scope.semantic.filters.unrecorded`

> 10/24/2026, 1:20 PM · “Bevin” · 37 results · 12 volumes indexed · searched document text and front matter; subject Collective Security; words matched by their beginnings; with excluded terms

¶21 · `appendix.scope.prefix` · `appendix.scope.excluded`

> — · “Kennan” · 41 results (as reported) · not recorded

¶22 · no key: values only
