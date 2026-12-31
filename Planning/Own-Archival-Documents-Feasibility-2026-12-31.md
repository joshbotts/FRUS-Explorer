# Your own archival documents beside FRUS: a feasibility assessment, 2026-12-31

**Question (the owner's).** Could a later FRUS Explorer, or a companion app, let researchers work with documents they collected in archives alongside the published volumes? Assume the documents arrive as PDFs, some with a text layer and some without, and never as TEI. Assume Apple Intelligence on the device, and an API to a stronger model that the reader runs locally or through a cloud provider.

**Status:** an assessment. Nothing is built or scheduled, and §10 lists what is the owner's to decide.

**What it rests on.** The code, read at `70d8742`; this repository's earlier measurements, cited where used; and Apple's and the providers' documentation, read on 2026-12-31 (§11). Nothing was built or run: the session's container has no Xcode, no Swift and no device. **[E]** marks this memo's own estimates.

---

## 1. In brief

**It is feasible, and most of the hard parts exist.** What is missing is ordinary app work (a PDF library, a page reader, text recognition), one design rule that has to be right from the start, and two measurements nobody has made.

| Capability | Feasible? | What it depends on |
|---|---|---|
| Import PDFs; read, search, note, tag and collect them | **Yes** | New storage and a new reader. No AI needed |
| Read scans that have no text | **Yes for clean typing. Unknown for carbons, telegrams and handwriting** | Spike 1 (§9) |
| Tie a document to its file, and to the FRUS documents from that file | **Yes, and strongest before 1964** | The archival code that exists |
| Say whether FRUS printed a document | **Likely** | Spike 2 |
| Search both by meaning with one question | **Yes, in two lists** | The encoder that exists |
| Summarize and extract on the device | **Yes, a page or so at a time** | The 4–8K window |
| Compare many documents with FRUS and draft findings | **Yes, with a connected model** | The reader's key, consent, and checked quotations |

**Recommendations:**
1. **Build it in FRUS Explorer, not as a companion,** but as a package target of its own, so it can be lifted out later (§7).
2. **Give the reader's documents their own index.** Never put them in FRUS's (§3).
3. **Build the FRUS connections before the cloud models.** Other apps already chat with PDFs. No other app is known to hold what this one knows about the Department's files (§5).
4. **Run three spikes first** (§9). Two are measurements that could change the plan, and none touches the shipped app.

## 2. What carries over, and what doesn't

**Carries over:**
- **The archival grammar.** `SourceNoteKit` parses lot files, decimal and subject-numeric classes, and collections. A reader's "RG 59, Central Files, 611.41/3–1250" is the same grammar as a source note's. It leaves 2.8% of 267,663 FRUS source notes unrecognized (`SourceNoteKit/eval-report.txt`).
- **The semantic space.** The on-device encoder embeds any prefixed text up to 2,048 tokens (`SemanticQueryEncoder.encode(_:)`), and the kernel ranks FRUS against any vector (`hammingCandidates(queryBits:)`). The ADST pilot embedded 121 passages taken from PDFs into this space, and one question then searched both corpora (`ADST-Oral-History-Plan-2026-11-03.md` §6.6).
- **Full-text search.** `FTS5Store` takes a schema and a database URL, so a second index needs no second engine.
- **Annotations.** Notes, tags, highlights and collection entries hold a document as two strings, `volumeId` and `documentId`. They could name a reader's document with no new iCloud field.
- **Archives Visits.** A plan already lists what to pull, by lot, class and collection. That is a ready-made place to file what comes back.
- **Quotation checking.** `ExcerptVerifier` tests a quotation against a document's text.
- **Consent and keys.** The Privacy Policy already has *Services you connect yourself*, and the Keychain holds the NARA and Zotero keys.

**Doesn't:**
- **The reader.** It draws TEI. A PDF needs a page view with its text beside it.
- **The citation.** `CitationFormatter` cites FRUS. An archival citation needs its own form: item, date, folder, box, series, record group, repository.
- **The AI layer.** `SummarizationProvider` says a new provider changes no call site. In fact nine call sites pass `AppleIntelligenceProvider.shared` by name, the protocol takes text and never images, and `GeneratedSummary` has no field for which model wrote it. Exports credit "Apple Intelligence (on-device)" in fixed words. The new field needs a CloudKit deploy.
- **Side-loading.** It accepts TEI alone (`SideloadValidator`).

## 3. The rule to get right first: a separate index

| Option | For | Against |
|---|---|---|
| **A.** Turn PDFs into TEI and side-load them as a volume | Nearly free. Search, reader, notes and exports should work at once | The page image is lost, the document is cited as FRUS, and all of B's faults apply |
| **B.** New rows in FRUS's index | One query, one ranked list | It changes every FRUS figure |
| **C. A separate database, searched beside FRUS (recommended)** | FRUS's figures stay right. It can be deleted, backed up and re-read by itself | Search must run twice and show two lists |

**Why not B.** 66 files name the index's document table, and 75 lines of code in the app and the kit count rows in SQL. The app's figures are trusted because each says what it counted (`.claude/rules/copy.md`, *A claim to the whole series*). One reader's 3,000 photographs of a single lot file would skew term frequency, keyness, person counts, provenance charts and search ranking, and nothing on screen would show it.

**C is also what the ADST plan reached** for oral histories: one encoder, a funnel for each corpus, and two lanes by default, because scores from two corpora are not on one scale. If ADST agrees to that plan, both features need the same second-corpus search. Build it once.

**A is still useful, as a prototype** (Spike 3): in the isolated Mac check copy, a script's TEI would show what mixed research feels like before anything is designed.

**Identity.** Key a document by a hash of its PDF's bytes, under a volume prefix that no FRUS volume uses. The same file is then the same document on each device, wherever it is kept.

**Storage:**
- **Sync the small things:** metadata, the reader's corrected text, notes. New record types need a CloudKit deploy.
- **Don't sync the PDFs through the app.** At 0.3–3 MB a page [E], 5,000 pages is 1.5–15 GB, against 5 GB of free iCloud storage. Let the reader name a folder, which may itself be in iCloud Drive.
- **Vectors are negligible:** about 3 MB for 5,000 passages.

## 4. From PDF to usable text

1. **Use the text layer only after testing it.** A scanner's own OCR can be poor. Compare it with a fresh reading of a sample page before trusting it.
2. **Recognize the rest on the device** with Apple's Vision: free, private and offline. It returns lines with positions and takes a list of custom words, which the app can fill from its own person, place and class data.
3. **Offer a stronger model for pages that fail,** chosen by the reader page by page or in a batch.
4. **Keep every version** (the PDF's, Vision's, the model's, the reader's own), with the page image always beside the text.

**The main risk is a fluent error.** Old OCR fails visibly, as `tlie`. A language model fails invisibly, with a plausible word, date or name the page doesn't have. So a model's transcription is labelled as one, differences from Vision's reading are marked, and a quotation from an uncorrected page says so when it is exported.

**Accuracy is unmeasured.** No published test of Apple's Vision on typed archival pages was found. A 2026 study of typed folklore records found vision models had the lowest error rates and Tesseract was especially weak on faint pages. That points to the fallback in step 3, but doesn't size it.

**Splitting and describing are the real labor.** One PDF may hold a whole folder of 40 documents. Two things keep that bearable:
- **Description by batch.** Everything in an import inherits its repository, record group, series and box, taken from the Archives Visit target it answers.
- **Suggested splits and fields** (date, from, to, subject, file number, classification), which the reader confirms. An unconfirmed field is shown as a suggestion and never exported as fact.

## 5. What only this app can do: connect the documents to FRUS

In order of value for effort:

1. **The same file.** A decimal number stamped on a telegram leads to FRUS documents drawn from that class. 196,142 of 263,644 source notes carry a class key (`collection-usage-index.json`). The link is strongest where the central files dominate: 97.2% of source notes for 1906–39, 86.9% for 1940–51 and 41.5% for 1961–63. From 1964 it moves to presidential libraries (50.1%) and other NARA collections (24.8%), where the match is a collection and looser.
2. **Cited but not printed.** FRUS footnotes make 47,986 references to decimal files and 8,459 to lot files (`external-citation-index.json`). A reader may be holding a document that an editor cited and left out. This is probably the most exciting result the feature could give, and the index for it exists.
3. **Printed or not.** Date, file number, people and text together should find a document's printed twin. Then the app can show what the editors omitted. Spike 2 measures it.
4. **Near in time and meaning.** *FRUS documents from this week that read like this one.* The FRUS side covers the whole series, because its sign bits ship with the app. **These are candidates, not matches:** in the ADST pilot a passage's cited document was in the top 10 for only 12 of 77. A contemporary telegram should do better than a recollection, but that is untested.
5. **People.** Weakest. On the project's 64-document gold set, Apple's tagger with the project's filter found names at 0.81 precision and 0.63 recall, counting partial overlaps, and on clean text. Suggest, never assert.

## 6. Which model does what

| Work | On the device | Apple's Private Cloud Compute | The reader's own model, local or cloud |
|---|---|---|---|
| Recognize text | Vision, by default | Not needed | Pages that fail |
| Fields from one page | Yes | Yes | Yes |
| Summary of one document | Yes, in chunks | Better: 32K window | Yes |
| Compare a folder with FRUS | No: 4–8K window | A few documents | **Yes: this is what it's for** |
| Embedding | Yes, the app's encoder | No | **Never:** another model's vectors are in another space |

**Four findings shape this:**

- **Private Cloud Compute is the option the question didn't name, and it suits most readers best.** It needs no key, no account and no payment to a provider. Apple gives it at no API cost to developers in the Small Business Program with under 2 million first-time downloads. It needs iOS or macOS 27, a device that runs Apple Intelligence and an entitlement Apple must grant, and each reader has a daily limit. **An API key is a real barrier for historians,** since a ChatGPT or Claude subscription is generally not API access.
- **Two small adapters reach the providers named.** One speaks Anthropic's API. The other speaks the OpenAI-compatible form, which OpenAI, LM Studio and Ollama serve and Google offers for Gemini. OS 27's `LanguageModel` protocol is the elegant route, and Anthropic ships a package for it. But the app supports iOS 26, the package offers no batches, and it would be the project's first outside source dependency. Use Apple's framework for Apple's models, and the app's own adapters for the rest.
- **The on-device model needs the handling already learned here.** Guided generation was declined for most FRUS documents (38 of 270 succeeded). The same fields asked for as headings in plain text succeeded in 108 of 108 (`AppleIntelligenceProvider`).
- **Local models are a Mac feature first.** On the Mac the server is on the same machine. An iPhone or iPad must reach one across the network, which needs a permission prompt and a transport-security setting the app doesn't declare. An LM Studio bug report says images sent this way were refused; whether it is fixed wasn't checked.

**Cost is small.** For 1,000 page images transcribed at list price, at up to 1,568 image tokens a page, with 400 prompt and 800 output tokens [E], and before any thinking tokens:

| Anthropic tier | Cost |
|---|---|
| Haiku | about $0.60 |
| Sonnet | about $12 |
| Opus | about $24 |

OpenAI's and Google's prices weren't checked. Show an estimate before every batch. Embedding 5,000 pages takes about 6 minutes at the M5 Air's measured harvest rate; an iPhone's rate is unmeasured.

**The rule for any comparison.** Each claim carries a quotation from each side, and the app checks both with `ExcerptVerifier` before showing it. An unverified claim is marked or dropped. This works the same with every provider. Anthropic's own citations can't be combined with its structured output.

## 7. In the app, or a companion?

| | In FRUS Explorer (recommended) | A companion app |
|---|---|---|
| FRUS index, 310 MB encoder, volumes | Already there | Downloaded again, or shared by an app group |
| Notes, collections, projects | One set | Two sets, or two apps writing one iCloud store, which risks readers' data |
| "Data Not Collected", and "nothing leaves your device" | Must be reworded | FRUS Explorer's stay as they are |
| Complexity | More in an app that is already large | Contained |
| Audience | FRUS researchers | Could be any archival researcher |

**The value is in the connection, and the connection needs both sides in one place.** Build it as `ArchiveKit`, a package target with the web edition's rules (Foundation, no app types), and keep it off until the reader adds a first document.

**Two things would change this answer:**
- readers want it for research that never touches FRUS;
- the privacy wording turns out to matter more to the owner than the integration.

**A third route deserves a look before Phase 1: importing from tools researchers already use.** DEVONthink 4 connects to Claude, ChatGPT, Gemini and local models. Tropy was built for historians' archive photographs. Competing with either on document management would be a mistake. Importing their folders and metadata would not.

## 8. Rights, privacy and Apple

- **These documents aren't FRUS.** FRUS is public domain. A reader's scans may be under copyright, a donor's deed or a reading room's terms, and may name living people. The app can't know, so nothing is ever sent without the reader's act.
- **Apple requires it too.** Guideline 5.1.2(i) asks for clear disclosure and explicit permission before personal data goes to third-party AI. Ask once per provider, name it, and show what will be sent.
- **The Privacy Policy, the App Store label and the manuals' "no document text leaves your device" need review.** The label may be able to stay, since the developer receives nothing, but Apple's page doesn't address a service the reader connects. Treat it as open.
- **Exports need a new default.** The copy of the index and the research JSON were designed for public-domain text. A reader's documents stay out unless chosen.
- **A shared collection must not carry someone's scans unasked.**

## 9. Order of work

**Spikes first, with thresholds set before scoring:**

| Spike | What it does | What it decides |
|---|---|---|
| **1. Reading** | About 200 pages: clean typing, carbons, telegrams, stamps, handwriting. Vision, Private Cloud Compute, one local model and three cloud models, scored on characters **and on dates and file numbers** | Whether the device is enough, and how prominent connected models must be |
| **2. Matching** | NARA's own scans of documents FRUS printed, whose source notes give the right answer free, plus unprinted ones from the same files | Whether *Printed in FRUS* can be claimed, or only suggested |
| **3. Prototype** | A script turns one real research folder into TEI for the Mac check copy | Whether the owner would actually use it |

**Then, if they pass:**

| Phase | Contents | Size [E] |
|---|---|---|
| **1. Library** | Import, recognition, page reader, description by batch, own index, second list in Search, notes and tags | 8–12 rows |
| **2. Connections** | Same file, cited but not printed, printed or not, near in meaning, Archives Visit filing | 5–7 rows |
| **3. Connected models** | Private Cloud Compute, two adapters, consent, cost, transcription, checked comparisons | 6–8 rows |
| **4. Out again** | Archival citations, collections, exports, Zotero, the analysis guide | 4–6 rows |

A row is the plan of record's unit. The whole is about 23–33 rows, against the 24 the current version was planned with: **one full version's work, or two smaller ones.** Phases 1 and 2 are useful with no AI at all. That is the right place to stop and ask readers.

**The risks that could sink it,** in order:
1. **Description is too much work,** so the library fills with unlabelled PDFs. Batch description and Archives Visits are the answer. Spike 3 tests it.
2. **Fluent transcription errors reach a footnote** (§4).
3. **An older copy of the app on another device** meets notes about documents it doesn't know. That needs a designed answer before the first record syncs.
4. **It grows into a document manager.** Hold each addition to one test: does it connect to FRUS?

## 10. The owner's decisions

1. Run the three spikes, or stop here? *Recommended: run them. They need sample pages the owner can share, and a Mac.*
2. In the app, or a companion? *Recommended: in the app, separable.*
3. May the app send a reader's documents to a cloud model at all, with consent? It changes a public promise. *Recommended: yes, off until connected.*
4. Request Apple's Private Cloud Compute entitlement now? It needs Small Business Program enrollment. *Recommended: yes. It commits to nothing.*
5. Should the ADST plan and this share one second-corpus design? *Recommended: yes.*

## 11. Sources

Read on 2026-12-31. Items marked † were seen only as search results.

- Apple: [What's new in iOS 27](https://developer.apple.com/ios/whats-new/); [`LanguageModel`](https://developer.apple.com/documentation/foundationmodels/languagemodel); [Private Cloud Compute eligibility](https://developer.apple.com/private-cloud-compute/) and [its guide](https://developer.apple.com/documentation/foundationmodels/adding-server-side-intelligence-with-private-cloud-compute) (32K window, daily limit, 4–8K on the device); [`RecognizeTextRequest`](https://developer.apple.com/documentation/vision/recognizetextrequest); [`NSAllowsLocalNetworking`](https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowslocalnetworking); [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/); [App privacy details](https://developer.apple.com/app-store/app-privacy-details/).
- Anthropic: [Claude for Foundation Models](https://platform.claude.com/docs/en/cli-sdks-libraries/libraries/apple-foundation-models) (beta); [PDF support](https://platform.claude.com/docs/en/build-with-claude/pdf-support). Prices are the claude-api skill's, cached on 2026-12-10.
- OpenAI-compatible servers: [Ollama](https://docs.ollama.com/api/openai-compatibility)†; [LM Studio](https://lmstudio.ai/docs/developer/openai-compat/structured-output)† and [its image report](https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues/968)†; [Gemini through Google Cloud](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/start/openai)†, whose page describes Google Cloud sign-in, so a plain Gemini key's route is still to be checked.
- Recognition: [OCR of typed Slovene folklore records](https://link.springer.com/article/10.1007/s10032-026-00612-7)†.
- Other tools: [DEVONthink 4](https://devontechnologies.com/apps/devonthink/new)†; [Tropy](https://tropy.org/)†. Tropy's own documentation couldn't be reached, so its current PDF and transcription features are unconfirmed.
